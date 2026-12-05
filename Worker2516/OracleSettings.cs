using System.Runtime.Versioning;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.Win32;
using Oracle.ManagedDataAccess.Client;

record OracleInput(string? TnsDirectory, string? Alias, string? User, string? Password);

[SupportedOSPlatform("windows")]
sealed class OracleSettings
{
    readonly string file = Path.Combine(
        Environment.GetEnvironmentVariable("WINTHOR2516_CREDENTIALS") ??
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "WinThor2516"),
        "oracle.json");

    public object View()
    {
        var saved = Read();
        var directories = Detect().ToArray();
        var directory = saved?.Directory ?? directories.FirstOrDefault() ?? "";
        return new
        {
            directory, directories, aliases = Aliases(directory), alias = saved?.Alias ?? "LOCAL",
            user = saved?.User ?? "", hasPassword = saved is not null,
            driver = "ODP.NET Core", minimumDatabase = "19c"
        };
    }

    public static string[] Aliases(string? path)
    {
        if (string.IsNullOrWhiteSpace(path) || !Path.IsPathFullyQualified(path)) return [];
        try
        {
            var file = Path.Combine(path, "tnsnames.ora");
            if (!File.Exists(file)) return [];
            return Regex.Matches(File.ReadAllText(file), @"(?m)^\s*([A-Za-z0-9][\w.-]*)\s*=\s*\(")
                .Select(m => m.Groups[1].Value).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
        }
        catch (IOException) { return []; }
        catch (UnauthorizedAccessException) { return []; }
    }

    public string Build(OracleInput input)
    {
        var alias = input.Alias?.Trim();
        var user = input.User?.Trim();
        var directory = input.TnsDirectory?.Trim() ?? "";
        if (string.IsNullOrEmpty(user) || string.IsNullOrEmpty(alias))
            throw new InvalidDataException("Informe o usuário e um alias TNS ou descritor Oracle.");
        var isDescriptor = Regex.IsMatch(alias, @"^\(\s*DESCRIPTION(?:_LIST)?\s*=", RegexOptions.IgnoreCase);
        if (!isDescriptor && !Aliases(directory).Contains(alias, StringComparer.OrdinalIgnoreCase))
            throw new InvalidDataException("Informe a pasta do tnsnames.ora e um alias existente nessa pasta, ou use um descritor Oracle.");
        if (directory.Length > 0 && !Path.IsPathFullyQualified(directory))
            throw new InvalidDataException("Informe o caminho completo da pasta do tnsnames.ora.");

        var password = input.Password;
        if (string.IsNullOrEmpty(password))
        {
            var existing = Read();
            if (existing is null || !string.Equals(existing.Alias, alias, StringComparison.OrdinalIgnoreCase)
                || !string.Equals(existing.Directory, directory, StringComparison.OrdinalIgnoreCase)
                || !string.Equals(existing.User, user, StringComparison.Ordinal))
                throw new InvalidDataException("Digite a senha para esta conexão.");
            password = Decrypt(existing.Password);
        }
        var builder = new OracleConnectionStringBuilder
        {
            DataSource = alias, UserID = user, Password = password, ConnectionTimeout = 10
        };
        if (directory.Length > 0)
            builder["Tns_Admin"] = directory;
        return builder.ConnectionString;
    }

    public OracleConnection OpenConfigured()
    {
        var saved = Read();
        if (saved is not null) return new OracleConnection(Build(new(saved.Directory, saved.Alias, saved.User, null)));
        var legacy = Environment.GetEnvironmentVariable("WINTHOR2516_ORACLE");
        if (!string.IsNullOrWhiteSpace(legacy)) return new OracleConnection(legacy);
        throw new InvalidOperationException("Configure a conexão Oracle no painel.");
    }

    public void Save(OracleInput input)
    {
        var connection = new OracleConnectionStringBuilder(Build(input));
        var encrypted = ProtectedData.Protect(Encoding.UTF8.GetBytes(connection.Password), null, DataProtectionScope.CurrentUser);
        var record = new SavedOracle(input.TnsDirectory?.Trim() ?? "", input.Alias!.Trim(), input.User!.Trim(), Convert.ToBase64String(encrypted));
        Directory.CreateDirectory(Path.GetDirectoryName(file)!);
        var temp = file + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temp, JsonSerializer.Serialize(record));
            File.Move(temp, file, true);
        }
        finally { File.Delete(temp); }
    }

    SavedOracle? Read() => File.Exists(file) ? JsonSerializer.Deserialize<SavedOracle>(File.ReadAllText(file)) : null;

    static string Decrypt(string value) => Encoding.UTF8.GetString(
        ProtectedData.Unprotect(Convert.FromBase64String(value), null, DataProtectionScope.CurrentUser));

    static IEnumerable<string> Detect()
    {
        var directories = new List<string?> { Environment.GetEnvironmentVariable("TNS_ADMIN") };
        foreach (var registry in new[] { RegistryView.Registry64, RegistryView.Registry32 })
        {
            using var machine = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, registry);
            using var oracle = machine.OpenSubKey(@"SOFTWARE\Oracle");
            if (oracle is null) continue;
            foreach (var name in oracle.GetSubKeyNames())
            {
                using var home = oracle.OpenSubKey(name);
                directories.Add(home?.GetValue("TNS_ADMIN") as string);
                if (home?.GetValue("ORACLE_HOME") is string root)
                    directories.Add(Path.Combine(root, "network", "admin"));
            }
        }
        directories.AddRange((Environment.GetEnvironmentVariable("PATH") ?? "").Split(Path.PathSeparator)
            .Where(path => !string.IsNullOrWhiteSpace(path))
            .Select(path => Path.Combine(Path.GetDirectoryName(path.TrimEnd('\\')) ?? path, "network", "admin")));
        directories.AddRange([
            @"C:\oracle\product\19.0.0\client_1\network\admin",
            @"C:\instantclient_12_1\network\admin",
            @"C:\instantclientx64\instantclient_23_0\network\admin"]);
        return directories.OfType<string>().Where(p => Path.IsPathFullyQualified(p) && File.Exists(Path.Combine(p, "tnsnames.ora")))
            .Distinct(StringComparer.OrdinalIgnoreCase).OrderByDescending(p => Aliases(p).Contains("LOCAL", StringComparer.OrdinalIgnoreCase));
    }

    sealed record SavedOracle(string Directory, string Alias, string User, string Password);
}
