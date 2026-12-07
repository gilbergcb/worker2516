if (args.Length == 2 && args[0] == "--verify-reference")
{
    ReferenceCheck.Run(args[1]);
    return;
}

if (args.Length == 3 && args[0] == "--compare-export")
{
    ReferenceCheck.Compare(args[1], args[2]);
    return;
}

if (args.Length == 2 && args[0] == "--verify-additional-layout")
{
    AdditionalReferenceCheck.Run(args[1]);
    return;
}

if (args.Length == 3 && args[0] is "--compare-five" or "--compare-closing")
{
    Environment.ExitCode = BatchComparison.Check(args[1], args[2], args[0] == "--compare-closing") ? 0 : 1;
    return;
}

var builder = WebApplication.CreateBuilder(new WebApplicationOptions
{
    Args = args,
    ContentRootPath = AppContext.BaseDirectory
});
builder.WebHost.ConfigureKestrel(server => server.ListenLocalhost(builder.Configuration.GetValue<int?>("WorkerPort") ?? 25160));
builder.Services.AddWindowsService(options => options.ServiceName = "WinThor2516");
builder.Logging.AddProvider(new FileLoggerProvider());
builder.Services.AddSingleton<OracleSettings>();
builder.Services.AddSingleton<NetworkShares>();
builder.Services.AddSingleton<ExportStore>();
builder.Services.AddSingleton<ExportWorker>();
builder.Services.AddHostedService(provider => provider.GetRequiredService<ExportWorker>());
builder.Services.AddSingleton<ServiceHealth>();
var app = builder.Build();
app.Use(async (context, next) =>
{
    if (context.Request.Host.Host is not ("localhost" or "127.0.0.1" or "[::1]"))
    {
        context.Response.StatusCode = 400;
        return;
    }
    if (HttpMethods.IsPost(context.Request.Method) && context.Request.Headers.TryGetValue("Origin", out var origin)
        && !string.Equals(origin, $"{context.Request.Scheme}://{context.Request.Host}", StringComparison.OrdinalIgnoreCase))
    {
        context.Response.StatusCode = 403;
        return;
    }
    await next();
});
app.UseDefaultFiles();
// O painel muda a cada versão instalada: o navegador revalida em vez de reaproveitar a cópia antiga.
app.UseStaticFiles(new StaticFileOptions
{
    OnPrepareResponse = context => context.Context.Response.Headers.CacheControl = "no-cache"
});
app.MapGet("/api/status", (ExportWorker worker) => worker.Snapshot());
app.MapGet("/api/health", (ServiceHealth health) => health.Current());
app.MapPost("/api/health/refresh", (ServiceHealth health) => health.Current(refresh: true));
app.MapGet("/api/log", (int? lines) => ServiceLog.Tail(lines ?? 40));
app.MapGet("/api/history", (ExportStore store, long? branch, int? supplier, DateOnly? from, DateOnly? to,
    bool? byReference, int? page) =>
{
    var end = to ?? DateOnly.FromDateTime(DateTime.Today);
    var start = from ?? DateOnly.FromDayNumber(Math.Max(0, end.DayNumber - 6));
    if (start > end || branch is <= 0 or > 9999999999 || supplier is <= 0 || page is <= 0)
        return Results.BadRequest("Informe filtros válidos e uma data inicial até a data final.");
    return Results.Ok(store.Find(branch, supplier, start, end, byReference ?? false, page ?? 1));
});
app.MapGet("/api/oracle/today", async (OracleSettings settings, CancellationToken cancellation) =>
{
    using var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancellation);
    deadline.CancelAfter(TimeSpan.FromSeconds(5));
    try
    {
        await using var connection = settings.OpenConfigured();
        await connection.OpenAsync(deadline.Token);
        await using var command = connection.CreateCommand();
        command.CommandTimeout = 5;
        command.CommandText = "SELECT TRUNC(SYSDATE) FROM DUAL";
        if (await command.ExecuteScalarAsync(deadline.Token) is DateTime date)
            return Results.Ok(new { date = DateOnly.FromDateTime(date), source = "oracle" });
    }
    catch (Exception error) when (error is Oracle.ManagedDataAccess.Client.OracleException or
        InvalidOperationException or IOException or UnauthorizedAccessException or
        System.Security.Cryptography.CryptographicException or OperationCanceledException)
    {
    }
    return Results.Ok(new { date = DateOnly.FromDateTime(DateTime.Today), source = "windows" });
});
app.MapPost("/api/supplier-layouts", (SupplierLayoutInput input, ExportWorker worker) =>
{
    if (input.Supplier <= 0 || !Settings.SupportsLayout(input.LayoutVersion))
        return Results.BadRequest("Informe um fornecedor e um layout válido.");
    try
    {
        worker.RememberSupplierLayout(input.Supplier, input.LayoutVersion!);
        return Results.NoContent();
    }
    catch (Exception error) when (error is IOException or UnauthorizedAccessException)
    {
        return Results.Problem("O serviço não conseguiu guardar o layout do fornecedor.");
    }
});
app.MapPost("/api/schedules", (ScheduleInput input, ExportWorker worker) =>
{
    if (input.Settings is null || !input.Settings.Valid)
        return Results.BadRequest("Informe filial, fornecedor, horário e pasta absoluta.");
    if (!TrySelectFiles(input.Files, out var files))
        return Results.BadRequest("Selecione pelo menos um arquivo válido.");
    var saved = worker.Save(input.Settings, files, input.Id);
    return saved is null ? Results.NotFound("Agendamento não encontrado.") : Results.Ok(saved);
});
app.MapPost("/api/schedules/remove", (ScheduleRemovalInput input, ExportWorker worker) =>
{
    try
    {
        return worker.Remove(input.Id) switch
        {
            ScheduleRemoval.Removed => Results.NoContent(),
            ScheduleRemoval.Running => Results.Conflict("Este agendamento está em execução. Aguarde o término para excluir."),
            _ => Results.NotFound("Agendamento não encontrado.")
        };
    }
    catch (Microsoft.Data.Sqlite.SqliteException)
    {
        return Results.Problem("O serviço não conseguiu excluir o agendamento.");
    }
});
app.MapPost("/api/run", (ManualRun input, ExportWorker worker) =>
{
    if (input.Settings is null || !input.Settings.Valid || input.Date == default || input.Date.Date > DateTime.Today)
        return Results.BadRequest("Informe filial, fornecedor, pasta absoluta e uma data final até hoje.");
    if (input.Closing && input.Start is null)
        return Results.BadRequest("Informe a data inicial para o fechamento.");
    var start = input.Start?.Date ?? input.Date.Date;
    if (start > input.Date.Date)
        return Results.BadRequest("A data inicial deve ser anterior ou igual à data final.");
    var files = input.Closing ? ExportFiles.Closing : input.Full ? ExportFiles.All : ExportFiles.Catalog;
    if (input.Files is not null && !TrySelectFiles(input.Files, out files))
        return Results.BadRequest("Selecione pelo menos um arquivo válido.");
    return worker.Queue(input.Settings, start, input.Date.Date, files) ? Results.Accepted() : Results.Conflict("Já há uma execução em andamento.");
});
app.MapGet("/api/oracle", (OracleSettings settings) => settings.View());
app.MapGet("/api/lookups/{source}", (string source, string? q, OracleSettings settings, CancellationToken cancellation) =>
    OracleLookups.Search(settings, source, q, cancellation));
app.MapPost("/api/oracle/aliases", (OracleInput input) => OracleSettings.Aliases(input.TnsDirectory));
app.MapPost("/api/oracle", (OracleInput input, OracleSettings settings) =>
{
    try { settings.Save(input); return Results.Ok(); }
    catch (InvalidDataException e) { return Results.BadRequest(e.Message); }
    catch (Exception e) when (e is IOException or UnauthorizedAccessException or System.Security.Cryptography.CryptographicException)
    { return Results.Problem("A conta Windows do worker não conseguiu proteger ou salvar a credencial."); }
});
app.MapPost("/api/oracle/test", async (OracleInput input, OracleSettings settings, CancellationToken cancellation) =>
{
    try
    {
        await using var connection = new Oracle.ManagedDataAccess.Client.OracleConnection(settings.Build(input));
        using var deadline = CancellationTokenSource.CreateLinkedTokenSource(cancellation);
        deadline.CancelAfter(TimeSpan.FromSeconds(15));
        await connection.OpenAsync(deadline.Token);
        return Results.Ok(new { version = connection.ServerVersion });
    }
    catch (InvalidDataException e) { return Results.BadRequest(e.Message); }
    catch (Oracle.ManagedDataAccess.Client.OracleException e)
    {
        return Results.BadRequest(e.Number switch
        {
            3134 => "ORA-03134. Esta versão do Oracle requer um conector diferente.",
            12154 => "ORA-12154. Confira o alias e a pasta do tnsnames.ora ou informe o descritor Oracle completo.",
            _ => $"Falha de conexão Oracle ORA-{e.Number:00000}."
        });
    }
    catch (OperationCanceledException) { return Results.BadRequest("Tempo de conexão esgotado."); }
    catch (System.Security.Cryptography.CryptographicException) { return Results.BadRequest("Digite novamente a senha nesta conta Windows."); }
});
app.MapGet("/api/network-shares", (NetworkShares shares) => shares.View());
app.MapPost("/api/network-shares", (ShareInput input, NetworkShares shares) =>
{
    try { shares.Save(input); return Results.Ok(shares.View()); }
    catch (InvalidDataException e) { return Results.BadRequest(e.Message); }
    catch (System.Security.Cryptography.CryptographicException) { return Results.BadRequest("Digite novamente a senha deste compartilhamento."); }
    catch (Exception e) when (e is IOException or UnauthorizedAccessException)
    { return Results.Problem("A conta Windows do worker não conseguiu proteger ou salvar a credencial."); }
});
app.MapPost("/api/network-shares/test", (ShareInput input, NetworkShares shares) =>
{
    try { shares.Test(input); return Results.Ok(); }
    catch (InvalidDataException e) { return Results.BadRequest(e.Message); }
    catch (ShareConnectionException e) { return Results.BadRequest(e.Message); }
    catch (System.Security.Cryptography.CryptographicException) { return Results.BadRequest("Digite novamente a senha deste compartilhamento."); }
});
app.MapPost("/api/network-shares/remove", (ShareInput input, NetworkShares shares) =>
{
    try { return shares.Remove(input.Share) ? Results.Ok(shares.View()) : Results.NotFound("Compartilhamento não encontrado."); }
    catch (Exception e) when (e is IOException or UnauthorizedAccessException)
    { return Results.Problem("A conta Windows do worker não conseguiu atualizar as credenciais."); }
});
app.Run();

static bool TrySelectFiles(ExportFiles[]? requested, out ExportFiles files)
{
    files = ExportFiles.None;
    if (requested is null || requested.Length == 0 || requested.Any(file => file is not
        (ExportFiles.Stock or ExportFiles.Products or ExportFiles.Sales or ExportFiles.Clients or ExportFiles.SalesForce)))
        return false;
    files = requested.Aggregate(ExportFiles.None, (selection, file) => selection | file);
    return true;
}

record SupplierLayoutInput(int Supplier, string? LayoutVersion);
record ScheduleInput(Guid? Id, Settings Settings, ExportFiles[] Files);
record ScheduleRemovalInput(Guid Id);
record ManualRun(Settings Settings, DateTime Date, DateTime? Start = null, bool Full = true, bool Closing = false, ExportFiles[]? Files = null);















