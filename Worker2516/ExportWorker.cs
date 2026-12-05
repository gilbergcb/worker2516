using System.Text.Json;
using Microsoft.Data.Sqlite;

sealed record RunState(string Status, DateTime? At, string[] Files, DateOnly? LastScheduled);
sealed record ScheduleEntry(Guid Id, Settings Settings, ExportFiles Files);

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

    sealed record Job(Settings Settings, DateTime Start, DateTime Date, ExportFiles Files, Guid? ScheduleId = null);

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
                    lastRun = history.GetValueOrDefault(entry.Id)
                }).ToArray(),
                supplierLayouts = layouts,
                status,
                progress,
                busy
            };
        }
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
                progress = ExportProgress.Start(job.Files);
                status = new("Em execução", now, [], scheduled);
                if (job.ScheduleId is Guid id)
                    history[id] = status;
            }

            var run = new RunLog(job.Settings.Branch, job.Settings.Supplier, DateOnly.FromDateTime(job.Start),
                DateOnly.FromDateTime(job.Date), now, job.ScheduleId, job.ScheduleId is null ? "manual" : "scheduled",
                job.Files, "running", status, []);
            long? runId = null;
            try
            {
                runId = store.BeginRun(run);
                log.LogInformation("Início da exportação {Source} (execução {RunId}). Filial {Branch}, fornecedor {Supplier},"
                    + " período {From:dd/MM/yyyy} a {To:dd/MM/yyyy}, arquivos {Files}, pasta de saída {Output}.",
                    run.Source, runId, job.Settings.Branch, job.Settings.Supplier, job.Start, job.Date, job.Files, job.Settings.Output);
                var result = await OracleExport.RunComparison(oracleSettings, job.Settings, shares, job.Start, job.Date, job.Files, stop, ReportProgress);
                log.LogInformation("Fim da exportação (execução {RunId}): {Status} Arquivos: {Generated}.",
                    runId, result.Status, string.Join(", ", result.Files));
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
                Finish(runId, run with { State = new(message, DateTime.Now, [], scheduled), Outcome = "failed" });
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
                lock (gate) busy = false;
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



