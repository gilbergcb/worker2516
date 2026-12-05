using System.Globalization;
using System.Text;

// Grava o log do serviço em %ProgramData%\WinThor2516\Servico\logs\worker2516-AAAAMMDD.log.
// O serviço roda como LocalService e não consegue registrar uma origem no Visualizador de Eventos,
// então este arquivo é o "log do serviço" citado nas mensagens do painel.
sealed class FileLoggerProvider : ILoggerProvider
{
    public const int RetentionDays = 45;
    public static readonly string Folder = Path.Combine(ExportStore.Data, "logs");
    readonly object gate = new();
    DateOnly pruned;

    public ILogger CreateLogger(string category) => new FileLogger(this, category);

    public void Dispose() { }

    void Write(LogLevel level, string category, string message, Exception? error)
    {
        var now = DateTime.Now;
        var text = new StringBuilder()
            .Append(now.ToString("yyyy-MM-dd HH:mm:ss.fff", CultureInfo.InvariantCulture))
            .Append(" [").Append(Level(level)).Append("] ")
            .Append(category).Append(": ").Append(message).AppendLine();
        if (error is not null)
            text.Append(error).AppendLine();
        try
        {
            lock (gate)
            {
                Directory.CreateDirectory(Folder);
                File.AppendAllText(Path.Combine(Folder, $"worker2516-{now:yyyyMMdd}.log"), text.ToString(), Encoding.UTF8);
                Prune(DateOnly.FromDateTime(now));
            }
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException) { }
    }

    void Prune(DateOnly today)
    {
        if (pruned == today) return;
        pruned = today;
        var cutoff = today.AddDays(-RetentionDays).ToDateTime(TimeOnly.MinValue);
        foreach (var file in Directory.EnumerateFiles(Folder, "worker2516-*.log"))
            if (File.GetLastWriteTime(file) < cutoff)
                File.Delete(file);
    }

    static string Level(LogLevel level) => level switch
    {
        LogLevel.Critical => "CRIT",
        LogLevel.Error => "ERRO",
        LogLevel.Warning => "AVISO",
        LogLevel.Information => "INFO",
        _ => level.ToString().ToUpperInvariant()
    };

    sealed class FileLogger(FileLoggerProvider provider, string category) : ILogger
    {
        public IDisposable? BeginScope<TState>(TState state) where TState : notnull => null;

        public bool IsEnabled(LogLevel level) => level >= LogLevel.Information;

        public void Log<TState>(LogLevel level, EventId eventId, TState state, Exception? error,
            Func<TState, Exception?, string> formatter)
        {
            if (!IsEnabled(level)) return;
            provider.Write(level, category, formatter(state, error), error);
        }
    }
}
