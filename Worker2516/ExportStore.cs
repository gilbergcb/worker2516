using System.Globalization;
using System.Text.Json;
using Microsoft.Data.Sqlite;

sealed record RunLog(string? Branch, int? Supplier, DateOnly? From, DateOnly? To, DateTime StartedAt,
    Guid? ScheduleId, string Source, ExportFiles? Requested, string Outcome, RunState State, string[] WithoutData,
    int Attempt = 1, DateTime? RetryAt = null);

sealed class ExportStore
{
    public const int RetentionDays = 45;
    public static readonly string Data = Environment.GetEnvironmentVariable("WINTHOR2516_DATA") ?? Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData), "WinThor2516");
    static readonly Guid LegacyId = new("00000000-0000-0000-0000-000000002516");
    readonly string connectionString = new SqliteConnectionStringBuilder
    {
        DataSource = Path.Combine(Data, "worker2516.sqlite"),
        DefaultTimeout = 5
    }.ToString();

    static ExportStore() => SQLitePCL.raw.SetProvider(new SQLitePCL.SQLite3Provider_winsqlite3());

    public ExportStore()
    {
        Directory.CreateDirectory(Data);
        using var db = Open();
        using var tx = db.BeginTransaction();
        using var version = Command(db, tx, "PRAGMA user_version");
        if (Convert.ToInt32(version.ExecuteScalar(), CultureInfo.InvariantCulture) == 0)
        {
            Execute(db, tx, """
                CREATE TABLE schedules (id TEXT NOT NULL UNIQUE, payload TEXT NOT NULL);
                CREATE TABLE runs (
                    id INTEGER PRIMARY KEY, run_day INTEGER NOT NULL, branch INTEGER, supplier INTEGER,
                    from_day INTEGER, to_day INTEGER, schedule_id TEXT, outcome TEXT NOT NULL, payload TEXT NOT NULL
                );
                CREATE INDEX runs_retention ON runs(run_day);
                CREATE INDEX runs_filters ON runs(branch, supplier, run_day);
                CREATE INDEX runs_schedule ON runs(schedule_id, id);
                """);
            ImportLegacy(db, tx);
            Execute(db, tx, "PRAGMA user_version = 1");
        }

        var interrupted = ReadRows<(long Id, RunLog Log)>(db, tx,
            "SELECT id, payload FROM runs WHERE outcome = 'running'",
            row => (row.GetInt64(0), Deserialize<RunLog>(row.GetString(1))));
        foreach (var (id, log) in interrupted)
        {
            var state = log.State with { Status = "Execução interrompida antes de registrar o resultado.", At = DateTime.Now };
            Update(db, tx, id, log with { Outcome = "interrupted", State = state });
        }
        Execute(db, tx, "DELETE FROM runs WHERE run_day < $cutoff", ("$cutoff", Cutoff(DateOnly.FromDateTime(DateTime.Today))));
        tx.Commit();
    }

    public ScheduleEntry[] LoadSchedules()
    {
        using var db = Open();
        return ReadRows(db, null, "SELECT payload FROM schedules ORDER BY rowid",
            row => Deserialize<ScheduleEntry>(row.GetString(0)));
    }

    public void SaveSchedule(ScheduleEntry entry)
    {
        using var db = Open();
        using var tx = db.BeginTransaction();
        SaveSchedule(db, tx, entry);
        tx.Commit();
    }

    // As execuções já registradas continuam no histórico até o fim da retenção.
    public void DeleteSchedule(Guid id)
    {
        using var db = Open();
        Execute(db, null, "DELETE FROM schedules WHERE id = $id", ("$id", id));
    }

    public RunState? Latest()
    {
        using var db = Open();
        return ReadRows(db, null, "SELECT payload FROM runs ORDER BY id DESC LIMIT 1",
            row => Deserialize<RunLog>(row.GetString(0)).State).FirstOrDefault();
    }

    public Dictionary<Guid, RunState> LatestBySchedule()
    {
        using var db = Open();
        return ReadRows(db, null, """
            SELECT schedule_id, payload FROM runs
            WHERE id IN (SELECT MAX(id) FROM runs WHERE schedule_id IS NOT NULL GROUP BY schedule_id)
            """, row => (Id: Guid.Parse(row.GetString(0)), State: Deserialize<RunLog>(row.GetString(1)).State))
            .ToDictionary(entry => entry.Id, entry => entry.State);
    }

    // Última execução de hoje de cada agendamento que terminou interrompida ou com falha, para retomar
    // as novas tentativas depois que o serviço reinicia.
    public RunLog[] UnfinishedToday(DateOnly today)
    {
        using var db = Open();
        return ReadRows(db, null, """
            SELECT payload FROM runs
            WHERE id IN (SELECT MAX(id) FROM runs WHERE schedule_id IS NOT NULL AND run_day = $day GROUP BY schedule_id)
              AND outcome IN ('interrupted', 'failed')
              AND schedule_id IN (SELECT id FROM schedules)
            """, row => Deserialize<RunLog>(row.GetString(0)), ("$day", today.DayNumber));
    }

    public long BeginRun(RunLog log)
    {
        using var db = Open();
        Insert(db, null, log);
        using var command = Command(db, null, "SELECT last_insert_rowid()");
        return (long)command.ExecuteScalar()!;
    }

    public void FinishRun(long id, RunLog log)
    {
        using var db = Open();
        Update(db, null, id, log);
    }

    public void Prune(DateOnly today)
    {
        using var db = Open();
        Execute(db, null, "DELETE FROM runs WHERE run_day < $cutoff", ("$cutoff", Cutoff(today)));
    }

    public static int Cutoff(DateOnly today) => today.DayNumber - RetentionDays + 1;

    public object Find(long? branch, int? supplier, DateOnly from, DateOnly to, bool byReference, int page)
    {
        const int pageSize = 25;
        using var db = Open();
        var rows = ReadRows(db, null, """
            SELECT payload FROM runs
            WHERE run_day >= $cutoff
              AND ($branch IS NULL OR branch = $branch)
              AND ($supplier IS NULL OR supplier = $supplier)
              AND (($reference = 0 AND run_day BETWEEN $from AND $to)
                OR ($reference = 1 AND from_day <= $to AND to_day >= $from))
            ORDER BY run_day DESC, id DESC LIMIT $limit OFFSET $offset
            """, row => Deserialize<RunLog>(row.GetString(0)),
            ("$cutoff", Cutoff(DateOnly.FromDateTime(DateTime.Today))), ("$branch", branch), ("$supplier", supplier),
            ("$reference", byReference ? 1 : 0), ("$from", from.DayNumber), ("$to", to.DayNumber),
            ("$limit", pageSize + 1), ("$offset", (page - 1L) * pageSize));
        return new { entries = rows.Take(pageSize).ToArray(), hasMore = rows.Length > pageSize };
    }

    static void ImportLegacy(SqliteConnection db, SqliteTransaction tx)
    {
        var schedules = ReadLegacy<ScheduleEntry[]>("schedules.json");
        if (schedules is null)
        {
            var legacy = ReadLegacy<Settings>("schedule.json");
            schedules = legacy is { Valid: true } ? [new(LegacyId, legacy, ExportFiles.Catalog)] : [];
        }
        foreach (var entry in schedules)
            SaveSchedule(db, tx, entry);

        var last = ReadLegacy<RunState>("state.json");
        var previous = ReadLegacy<Dictionary<Guid, RunState>>("schedule-runs.json") ?? [];
        if (previous.Count == 0 && schedules.Any(entry => entry.Id == LegacyId) && last?.LastScheduled is not null)
            previous[LegacyId] = last;

        var imported = previous.Select(entry => (Id: (Guid?)entry.Key, State: entry.Value)).ToList();
        if (last?.At is not null && !previous.Values.Any(state =>
            state.At == last.At && state.Status == last.Status && state.LastScheduled == last.LastScheduled))
            imported.Add((null, last));
        foreach (var (id, state) in imported.Where(entry => entry.State.At is not null).OrderBy(entry => entry.State.At))
        {
            var settings = schedules.FirstOrDefault(entry => entry.Id == id)?.Settings;
            Insert(db, tx, new(settings?.Branch, settings?.Supplier, null, null, state.At!.Value,
                id, "legacy", null, state.Status == "Em execução" ? "running" : "legacy", state, []));
        }
    }

    static T? ReadLegacy<T>(string name) where T : class
    {
        var path = Path.Combine(Data, name);
        return File.Exists(path) ? Deserialize<T>(File.ReadAllText(path)) : null;
    }

    static void SaveSchedule(SqliteConnection db, SqliteTransaction tx, ScheduleEntry entry)
    {
        var payload = JsonSerializer.Serialize(entry);
        if (Execute(db, tx, "UPDATE schedules SET payload = $payload WHERE id = $id",
                ("$id", entry.Id), ("$payload", payload)) == 0)
            Execute(db, tx, "INSERT INTO schedules (id, payload) VALUES ($id, $payload)",
                ("$id", entry.Id), ("$payload", payload));
    }

    static void Insert(SqliteConnection db, SqliteTransaction? tx, RunLog log) =>
        Execute(db, tx, """
            INSERT INTO runs (run_day, branch, supplier, from_day, to_day, schedule_id, outcome, payload)
            VALUES ($day, $branch, $supplier, $from, $to, $schedule, $outcome, $payload)
            """, ("$day", DateOnly.FromDateTime(log.StartedAt).DayNumber),
            ("$branch", long.TryParse(log.Branch, NumberStyles.None, CultureInfo.InvariantCulture, out var branch) ? branch : null),
            ("$supplier", log.Supplier), ("$from", log.From?.DayNumber), ("$to", log.To?.DayNumber),
            ("$schedule", log.ScheduleId), ("$outcome", log.Outcome), ("$payload", JsonSerializer.Serialize(log)));

    static void Update(SqliteConnection db, SqliteTransaction? tx, long id, RunLog log) =>
        Execute(db, tx, "UPDATE runs SET outcome = $outcome, payload = $payload WHERE id = $id",
            ("$outcome", log.Outcome), ("$payload", JsonSerializer.Serialize(log)), ("$id", id));

    SqliteConnection Open()
    {
        var db = new SqliteConnection(connectionString);
        try { db.Open(); return db; }
        catch { db.Dispose(); throw; }
    }

    static T Deserialize<T>(string json) => JsonSerializer.Deserialize<T>(json)
        ?? throw new InvalidDataException("Registro inválido na configuração ou no histórico do worker.");

    static int Execute(SqliteConnection db, SqliteTransaction? tx, string sql, params (string Name, object? Value)[] parameters)
    {
        using var command = Command(db, tx, sql, parameters);
        return command.ExecuteNonQuery();
    }

    static T[] ReadRows<T>(SqliteConnection db, SqliteTransaction? tx, string sql, Func<SqliteDataReader, T> read,
        params (string Name, object? Value)[] parameters)
    {
        using var command = Command(db, tx, sql, parameters);
        using var rows = command.ExecuteReader();
        var result = new List<T>();
        while (rows.Read()) result.Add(read(rows));
        return result.ToArray();
    }

    static SqliteCommand Command(SqliteConnection db, SqliteTransaction? tx, string sql, params (string Name, object? Value)[] parameters)
    {
        var command = db.CreateCommand();
        command.Transaction = tx;
        command.CommandText = sql;
        foreach (var (name, value) in parameters) command.Parameters.AddWithValue(name, value ?? DBNull.Value);
        return command;
    }
}
