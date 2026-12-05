using System.Globalization;
using System.Runtime.Versioning;
using System.Text;
using System.Text.RegularExpressions;

record HealthCheck(string Name, bool Ok, string Message);
record HealthReport(DateTime At, HealthCheck Oracle, HealthCheck[] Folders);

// Estado do Oracle e das pastas de saída para o painel. A verificação roda em segundo plano e o
// resultado fica guardado por um minuto, para o painel não abrir uma conexão a cada atualização.
[SupportedOSPlatform("windows")]
sealed class ServiceHealth(OracleSettings oracle, NetworkShares shares, ExportWorker worker)
{
    static readonly TimeSpan MaxAge = TimeSpan.FromMinutes(1);
    static readonly TimeSpan FolderTimeout = TimeSpan.FromSeconds(20);
    readonly object gate = new();
    HealthReport? report;
    Task? checking;

    public object Current(bool refresh = false)
    {
        lock (gate)
        {
            if ((refresh || report is null || DateTime.Now - report.At > MaxAge) && checking is not { IsCompleted: false })
                checking = Task.Run(Check);
            return new { report, checking = checking is { IsCompleted: false } };
        }
    }

    async Task Check()
    {
        var folders = worker.Outputs();
        var checks = await Task.WhenAll(folders.Select(CheckFolder).Prepend(CheckOracle()));
        lock (gate) report = new(DateTime.Now, checks[0], checks[1..]);
    }

    async Task<HealthCheck> CheckOracle()
    {
        try
        {
            using var deadline = new CancellationTokenSource(TimeSpan.FromSeconds(15));
            await using var connection = oracle.OpenConfigured();
            await connection.OpenAsync(deadline.Token);
            return new("Oracle", true, "Conectado");
        }
        catch (Oracle.ManagedDataAccess.Client.OracleException error)
        {
            return new("Oracle", false, $"ORA-{error.Number:00000}");
        }
        catch (OperationCanceledException)
        {
            return new("Oracle", false, "Tempo de conexão esgotado");
        }
        catch (InvalidOperationException error)
        {
            return new("Oracle", false, error.Message);
        }
        catch (System.Security.Cryptography.CryptographicException)
        {
            return new("Oracle", false, "Senha precisa ser salva de novo");
        }
    }

    async Task<HealthCheck> CheckFolder(string folder)
    {
        var check = Task.Run(() =>
        {
            try
            {
                shares.ConnectFor(folder);
                return Directory.Exists(folder)
                    ? new HealthCheck(folder, true, "Acessível")
                    : new HealthCheck(folder, false, "Pasta não encontrada ou sem acesso");
            }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException or InvalidDataException)
            {
                return new HealthCheck(folder, false, error.Message);
            }
        });
        return await Task.WhenAny(check, Task.Delay(FolderTimeout)) == check
            ? await check
            : new HealthCheck(folder, false, "O servidor não respondeu");
    }
}

record LogEntry(string Time, string Level, string Source, string Message, string? Detail);

// Últimas linhas do log do dia, agrupando as linhas de exceção com a entrada a que pertencem.
static partial class ServiceLog
{
    const int TailBytes = 256 * 1024;

    public static LogEntry[] Tail(int count)
    {
        var path = Path.Combine(FileLoggerProvider.Folder, $"worker2516-{DateTime.Now:yyyyMMdd}.log");
        if (!File.Exists(path)) return [];
        string text;
        try
        {
            using var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
            stream.Seek(Math.Max(0, stream.Length - TailBytes), SeekOrigin.Begin);
            using var reader = new StreamReader(stream, Encoding.UTF8);
            text = reader.ReadToEnd();
        }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException)
        {
            return [];
        }

        var entries = new List<LogEntry>();
        var detail = new StringBuilder();
        foreach (var line in text.Split('\n'))
        {
            var match = Header().Match(line.TrimEnd('\r'));
            if (match.Success)
            {
                Close();
                var source = match.Groups["source"].Value;
                entries.Add(new(match.Groups["time"].Value, match.Groups["level"].Value,
                    source[(source.LastIndexOf('.') + 1)..], match.Groups["message"].Value, null));
            }
            else if (entries.Count > 0 && line.Trim().Length > 0 && detail.Length < 4000)
                detail.AppendLine(line.TrimEnd('\r'));
        }
        Close();
        return entries.TakeLast(Math.Clamp(count, 1, 200)).ToArray();

        void Close()
        {
            if (detail.Length > 0 && entries.Count > 0)
                entries[^1] = entries[^1] with { Detail = detail.ToString().TrimEnd() };
            detail.Clear();
        }
    }

    [GeneratedRegex(@"^\d{4}-\d{2}-\d{2} (?<time>\d{2}:\d{2}:\d{2})\.\d{3} \[(?<level>[^\]]+)\] (?<source>[^:]+): (?<message>.*)$")]
    private static partial Regex Header();
}
