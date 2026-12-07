using System.Text.Json;
using Microsoft.Data.Sqlite;

sealed record RunState(string Status, DateTime? At, string[] Files, DateOnly? LastScheduled);
sealed record ScheduleEntry(Guid Id, Settings Settings, ExportFiles Files);
enum ScheduleRemoval { Removed, NotFound, Running }

[System.Runtime.Versioning.SupportedOSPlatform("windows")]
sealed class ExportWorker(ILogger<ExportWorker> log, OracleSettings oracleSettings, NetworkShares shares, ExportStore store) : BackgroundService
{
    static readonly string SupplierLayoutsPath = Path.Combine(ExportStore.Data, "supplier-layouts.json");
    static readonly RunState EmptyState = new("Aguardando configuração", null, [], null);
    readonly object gate = new();
    ScheduleEntry[] schedules = store.LoadSchedules();
    Dictionary<int, string> supplierLayouts = Read<Dictionary<int, string>>(SupplierLayoutsPath, new());
    Dictionary<Guid, RunState> history = store.LatestBySchedule();
    RunState status = store.Latest() ?? EmptyState;
    Job? pending;
    ExportProgress? progress;
    bool busy;
    Guid? runningSchedule;

    // Intervalos entre as novas tentativas de um agendamento que falhou por rede ou banco indisponível.
    static readonly TimeSpan[] RetryDelays = [TimeSpan.FromMinutes(5), TimeSpan.FromMinutes(15), TimeSpan.FromMinutes(30)];
    static int MaxAttempts => RetryDelays.Length + 1;
    readonly Dictionary<Guid, Retry> retries = ResumeInterrupted(store, log);

    sealed record Job(Settings Settings, DateTime Start, DateTime Date, ExportFiles Files, Guid? ScheduleId = null, int Attempt = 1);
    sealed record Retry(int Attempt, DateTime Next, DateTime Start, DateTime Date, DateOnly Day);

    // Ao iniciar, retoma as novas tentativas pendentes de hoje: execuções agendadas interrompidas pela parada
    // do serviço e falhas passageiras que já tinham tentativa marcada. Nenhuma roda antes de um minuto.
    static Dictionary<Guid, Retry> ResumeInterrupted(ExportStore store, ILogger log)
    {
        var today = DateOnly.FromDateTime(DateTime.Today);
        var resumed = new Dictionary<Guid, Retry>();
        try
        {
            foreach (var run in store.UnfinishedToday(today))
            {
                if (run.ScheduleId is not Guid id || run.From is not DateOnly from || run.To is not DateOnly to
                    || run.Attempt >= MaxAttempts || (run.Outcome == "failed" && run.RetryAt is null))
                    continue;
                var soon = DateTime.Now.AddMinutes(1);
                var next = run.RetryAt is DateTime at && at > soon ? at : soon;
                resumed[id] = new(run.Attempt + 1, next,
                    from.ToDateTime(TimeOnly.MinValue), to.ToDateTime(TimeOnly.MinValue), today);
                log.LogWarning("Nova tentativa do agendamento {ScheduleId} ({Attempt} de {Max}) retomada para {Next:HH:mm}"
                    + " após o reinício do serviço.", id, run.Attempt + 1, MaxAttempts, next);
            }
        }
        catch (SqliteException error)
        {
            log.LogError(error, "Não foi possível verificar execuções interrompidas.");
        }
        return resumed;
    }

    public object Snapshot()
    {
        lock (gate)
        {
            var layouts = new Dictionary<int, string>(supplierLayouts);
            foreach (var entry in schedules)
                if (Settings.SupportsLayout(entry.Settings.LayoutVersion))
                    layouts.TryAdd(entry.Settings.Supplier, entry.Settings.LayoutVersion);
            return new
            {
                settings = schedules.FirstOrDefault()?.Settings ?? Settings.Empty,
                schedules = schedules.Select(entry => new
                {
                    entry.Id,
                    entry.Settings,
                    entry.Files,
                    lastRun = history.GetValueOrDefault(entry.Id),
                    retry = retries.GetValueOrDefault(entry.Id) is { } retry
                        ? new { at = retry.Next, attempt = retry.Attempt, max = MaxAttempts }
                        : null
                }).ToArray(),
                supplierLayouts = layouts,
                status,
                progress,
                busy
            };
        }
    }

    // Pastas de saída dos agendamentos ativos, para o painel conferir se estão acessíveis.
    public string[] Outputs()
    {
        lock (gate)
            return schedules.Where(entry => entry.Settings.Enabled && entry.Settings.Valid)
                .Select(entry => entry.Settings.Output.TrimEnd('\\'))
                .Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
    }

    public void RememberSupplierLayout(int supplier, string layoutVersion)
    {
        lock (gate)
        {
            if (supplierLayouts.GetValueOrDefault(supplier) == layoutVersion) return;
            var updated = new Dictionary<int, string>(supplierLayouts) { [supplier] = layoutVersion };
            Write(SupplierLayoutsPath, updated);
            supplierLayouts = updated;
        }
    }

    public ScheduleEntry? Save(Settings value, ExportFiles files, Guid? id)
    {
        lock (gate)
        {
            if (id is not null && !schedules.Any(entry => entry.Id == id))
                return null;
            var entry = new ScheduleEntry(id ?? Guid.NewGuid(), value, files);
            var updated = id is null ? schedules.Append(entry).ToArray()
                : schedules.Select(existing => existing.Id == id ? entry : existing).ToArray();
            store.SaveSchedule(entry);
            schedules = updated;
            return entry;
        }
    }

    public ScheduleRemoval Remove(Guid id)
    {
        lock (gate)
        {
            var entry = schedules.FirstOrDefault(schedule => schedule.Id == id);
            if (entry is null) return ScheduleRemoval.NotFound;
            if (runningSchedule == id) return ScheduleRemoval.Running;
            store.DeleteSchedule(id);
            schedules = schedules.Where(schedule => schedule.Id != id).ToArray();
            retries.Remove(id);
            history.Remove(id);
            log.LogInformation("Agendamento {ScheduleId} excluído pelo painel. Filial {Branch}, fornecedor {Supplier}, horário {Time}.",
                id, entry.Settings.Branch, entry.Settings.Supplier, entry.Settings.Time);
            return ScheduleRemoval.Removed;
        }
    }

    public bool Queue(Settings value, DateTime start, DateTime date, ExportFiles files)
    {
        lock (gate)
        {
            if (busy || pending is not null) return false;
            pending = new(value, start, date, files);
            return true;
        }
    }

    protected override async Task ExecuteAsync(CancellationToken stop)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(1));
        var lastPrune = DateOnly.FromDateTime(DateTime.Today);
        while (await timer.WaitForNextTickAsync(stop))
        {
            Job? job;
            DateOnly? scheduled = null;
            var now = DateTime.Now;
            var today = DateOnly.FromDateTime(now);
            if (today != lastPrune)
            {
                lastPrune = today;
                try
                {
                    store.Prune(today);
                    lock (gate)
                    {
                        history = store.LatestBySchedule();
                        status = store.Latest() ?? EmptyState;
                    }
                }
                catch (SqliteException error)
                {
                    log.LogError(error, "Não foi possível aplicar a retenção do histórico.");
                }
            }
            lock (gate)
            {
                job = pending;
                pending = null;
                if (job is null)
                {
                    foreach (var (retryId, retry) in retries.Where(entry => now >= entry.Value.Next)
                                 .OrderBy(entry => entry.Value.Next).ToArray())
                    {
                        retries.Remove(retryId);
                        // Usa a configuração atual do agendamento, caso a pasta ou o fornecedor tenham sido corrigidos.
                        var entry = schedules.FirstOrDefault(schedule => schedule.Id == retryId);
                        if (entry is null || !entry.Settings.Enabled || !entry.Settings.Valid) continue;
                        job = new(entry.Settings, retry.Start, retry.Date, entry.Files, retryId, retry.Attempt);
                        scheduled = retry.Day;
                        break;
                    }
                }
                if (job is null)
                {
                    var due = schedules.Where(entry => entry.Settings.Enabled && entry.Settings.Valid
                            && history.GetValueOrDefault(entry.Id)?.LastScheduled != today
                            && TimeOnly.FromDateTime(now) >= TimeOnly.Parse(entry.Settings.Time))
                        .OrderBy(entry => entry.Settings.Time, StringComparer.Ordinal).FirstOrDefault();
                    if (due is not null)
                    {
                        var yesterday = now.Date.AddDays(-1);
                        job = new(due.Settings, yesterday, yesterday, due.Files, due.Id);
                        scheduled = today;
                    }
                }
                if (job is null) continue;
                busy = true;
                runningSchedule = job.ScheduleId;
                progress = ExportProgress.Start(job.Files);
                status = new("Em execução", now, [], scheduled);
                if (job.ScheduleId is Guid id)
                    history[id] = status;
            }

            var run = new RunLog(job.Settings.Branch, job.Settings.Supplier, DateOnly.FromDateTime(job.Start),
                DateOnly.FromDateTime(job.Date), now, job.ScheduleId, job.ScheduleId is null ? "manual" : "scheduled",
                job.Files, "running", status, [], job.Attempt);
            long? runId = null;
            try
            {
                runId = store.BeginRun(run);
                log.LogInformation("Início da exportação {Source} (execução {RunId}, tentativa {Attempt} de {Max})."
                    + " Filial {Branch}, fornecedor {Supplier},"
                    + " período {From:dd/MM/yyyy} a {To:dd/MM/yyyy}, arquivos {Files}, pasta de saída {Output}.",
                    run.Source, runId, job.Attempt, job.ScheduleId is null ? 1 : MaxAttempts,
                    job.Settings.Branch, job.Settings.Supplier, job.Start, job.Date, job.Files, job.Settings.Output);
                var result = await OracleExport.RunComparison(oracleSettings, job.Settings, shares, job.Start, job.Date, job.Files, stop, ReportProgress);
                log.LogInformation("Fim da exportação (execução {RunId}, tentativa {Attempt}): {Status} Arquivos: {Generated}.",
                    runId, job.Attempt, result.Status, string.Join(", ", result.Files));
                Finish(runId, run with
                {
                    State = new(result.Status, DateTime.Now, result.Files, scheduled),
                    Outcome = result.Files.Length == 0 ? "empty" : result.WithoutData.Length > 0 ? "partial" : "success",
                    WithoutData = result.WithoutData
                }, success: true);
            }
            catch (Exception error) when (!stop.IsCancellationRequested)
            {
                ExportProgress? step;
                lock (gate) step = progress;
                log.LogError(error,
                    "Falha na exportação {Source} (execução {RunId}). Filial {Branch}, fornecedor {Supplier}, layout {Layout},"
                    + " período {From:dd/MM/yyyy} a {To:dd/MM/yyyy}, arquivos {Files}, pasta de saída {Output}."
                    + " Etapa: {Phase} {File} ({Index} de {Total}). Conta do serviço: {Account}.",
                    run.Source, runId, job.Settings.Branch, job.Settings.Supplier, job.Settings.LayoutVersion,
                    job.Start, job.Date, job.Files, job.Settings.Output,
                    step?.Phase, step?.File, step?.Index, step?.Total,
                    System.Security.Principal.WindowsIdentity.GetCurrent().Name);
                var message = error switch
                {
                    Oracle.ManagedDataAccess.Client.OracleException oracleError => $"Falha Oracle: {Short(oracleError.Message)}",
                    ExportOutputException or ShareConnectionException or InvalidDataException or InvalidOperationException => error.Message,
                    SqliteException => "Não foi possível registrar a execução no SQLite.",
                    System.Security.Cryptography.CryptographicException => "Reconfigure a senha Oracle na conta Windows que executa o worker.",
                    _ => $"Falha na execução ({error.GetType().Name}: {Short(error.Message)})"
                };
                var where = step?.File is { } file ? $" Etapa: {step.Phase} · {file}." : "";
                message += $"{where} Detalhes no log: {FileLoggerProvider.Folder}";
                DateTime? retryAt = null;
                if (job.ScheduleId is Guid scheduleId)
                {
                    if (job.Attempt < MaxAttempts && TransientFailure.Matches(error))
                    {
                        var next = DateTime.Now + RetryDelays[job.Attempt - 1];
                        retryAt = next;
                        lock (gate)
                            retries[scheduleId] = new(job.Attempt + 1, next, job.Start, job.Date,
                                scheduled ?? DateOnly.FromDateTime(now));
                        message += $" Nova tentativa automática às {next:HH:mm} ({job.Attempt + 1} de {MaxAttempts}).";
                        log.LogWarning("Falha passageira na execução {RunId}; nova tentativa ({Attempt} de {Max}) às {Next:HH:mm}.",
                            runId, job.Attempt + 1, MaxAttempts, next);
                    }
                    else if (job.Attempt > 1)
                        message += $" Tentativa {job.Attempt} de {MaxAttempts}"
                            + (job.Attempt < MaxAttempts ? "; a falha não é passageira e não será repetida." : "; tentativas automáticas esgotadas.");
                }
                Finish(runId, run with { State = new(message, DateTime.Now, [], scheduled), Outcome = "failed", RetryAt = retryAt });
            }
            catch (OperationCanceledException) when (stop.IsCancellationRequested)
            {
                Finish(runId, run with
                {
                    State = new("Execução interrompida pelo encerramento do serviço.", DateTime.Now, [], scheduled),
                    Outcome = "interrupted"
                });
            }
            finally
            {
                lock (gate)
                {
                    busy = false;
                    runningSchedule = null;
                }
            }
        }
    }

    static string Short(string text)
    {
        text = text.ReplaceLineEndings(" ").Trim();
        return text.Length <= 300 ? text : text[..300] + "…";
    }

    void ReportProgress(ExportProgress value)
    {
        lock (gate) progress = value;
    }

    void Finish(long? runId, RunLog run, bool success = false)
    {
        var value = run.State;
        if (runId is long id)
        {
            try { store.FinishRun(id, run); }
            catch (SqliteException error)
            {
                log.LogError(error, "Não foi possível gravar o resultado da execução.");
                value = value with { Status = value.Status + " O histórico não pôde ser atualizado." };
            }
        }
        lock (gate)
        {
            status = value;
            if (progress is { } current)
                progress = success
                    ? new(value.Files.Length == 0 ? "Nenhum arquivo gerado" : "Exportação concluída",
                        null, current.Total, current.Total, 100)
                    : current with { Phase = "Exportação interrompida" };
            if (run.ScheduleId is Guid scheduleId)
                history[scheduleId] = value;
        }
    }

    static T Read<T>(string path, T fallback) where T : class =>
        File.Exists(path) ? JsonSerializer.Deserialize<T>(File.ReadAllText(path)) ?? fallback : fallback;

    static void Write<T>(string path, T value)
    {
        Directory.CreateDirectory(ExportStore.Data);
        var temp = path + ".tmp";
        File.WriteAllText(temp, JsonSerializer.Serialize(value));
        File.Move(temp, path, true);
    }
}



