using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

record ShareInput(string? Share, string? User, string? Password);

// Credenciais de compartilhamentos de rede usados como pasta de saída. O serviço roda como
// SERVIÇO LOCAL, que acessa a rede sem credenciais e não enxerga o Gerenciador de Credenciais
// do usuário; por isso o worker se conecta ao compartilhamento com a credencial salva aqui
// antes de gravar. A senha é protegida pelo DPAPI na conta que executa o worker.
[SupportedOSPlatform("windows")]
sealed partial class NetworkShares
{
    readonly object gate = new();
    readonly string file = Path.Combine(
        Environment.GetEnvironmentVariable("WINTHOR2516_CREDENTIALS") ??
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "WinThor2516"),
        "network-shares.json");

    public object[] View() => Read().Select(saved => (object)new { saved.Share, saved.User }).ToArray();

    public void Save(ShareInput input)
    {
        var (share, user, password) = Resolve(input);
        var encrypted = ProtectedData.Protect(Encoding.UTF8.GetBytes(password), null, DataProtectionScope.CurrentUser);
        lock (gate)
            Write(Read().Where(saved => !Same(saved.Share, share))
                .Append(new SavedShare(share, user, Convert.ToBase64String(encrypted))).ToArray());
    }

    public bool Remove(string? share)
    {
        lock (gate)
        {
            var saved = Read();
            var kept = saved.Where(entry => !Same(entry.Share, share ?? "")).ToArray();
            if (kept.Length == saved.Length) return false;
            Write(kept);
            return true;
        }
    }

    // Conecta com a credencial informada e confere se o compartilhamento responde.
    public void Test(ShareInput input)
    {
        var (share, user, password) = Resolve(input);
        Connect(share, user, password);
        if (!Directory.Exists(share))
            throw new InvalidDataException($"A conexão foi aceita, mas {share} não está acessível.");
    }

    // Conecta ao compartilhamento que contém a pasta de saída, se houver credencial salva para ele.
    // Retorna o usuário usado na conexão, ou null quando a pasta não tem credencial cadastrada.
    public string? ConnectFor(string folder)
    {
        var saved = Read().FirstOrDefault(entry => Same(entry.Share, folder.TrimEnd('\\'))
            || folder.StartsWith(entry.Share + "\\", StringComparison.OrdinalIgnoreCase));
        if (saved is null) return null;
        string password;
        try { password = Decrypt(saved.Password); }
        catch (CryptographicException)
        {
            throw new InvalidDataException(
                $"Digite novamente a senha do compartilhamento {saved.Share} no painel (engrenagem, Pasta de rede).");
        }
        Connect(saved.Share, saved.User, password);
        return saved.User;
    }

    (string Share, string User, string Password) Resolve(ShareInput input)
    {
        var share = input.Share?.Trim().TrimEnd('\\') ?? "";
        var user = input.User?.Trim() ?? "";
        if (!ShareFormat().IsMatch(share))
            throw new InvalidDataException(@"Informe o compartilhamento no formato \\servidor\compartilhamento.");
        if (user.Length == 0)
            throw new InvalidDataException(@"Informe o usuário, por exemplo SERVIDOR\usuario.");
        var password = input.Password;
        if (string.IsNullOrEmpty(password))
        {
            var existing = Read().FirstOrDefault(entry => Same(entry.Share, share));
            if (existing is null || !string.Equals(existing.User, user, StringComparison.OrdinalIgnoreCase))
                throw new InvalidDataException("Digite a senha deste compartilhamento.");
            password = Decrypt(existing.Password);
        }
        return (share, user, password);
    }

    static readonly HashSet<string> Opened = new(StringComparer.OrdinalIgnoreCase);

    static void Connect(string share, string user, string password)
    {
        var resource = new NetResource { Type = ResourceTypeDisk, RemoteName = share };
        var result = WNetAddConnection2(ref resource, password, user, 0);
        bool reopen;
        lock (Opened) reopen = result == ErrorSessionCredentialConflict && Opened.Contains(share);
        if (reopen)
        {
            // A conexão anterior deste worker usa outra credencial (por exemplo, a senha mudou): refaz com a salva.
            // Conexões que o worker não abriu, como unidades mapeadas do usuário, nunca são derrubadas.
            WNetCancelConnection2(share, 0, true);
            result = WNetAddConnection2(ref resource, password, user, 0);
        }
        if (result == 0)
            lock (Opened) Opened.Add(share);
        if (result != 0)
            throw new ShareConnectionException(share, user, new Win32Exception(result));
    }

    SavedShare[] Read() => File.Exists(file)
        ? JsonSerializer.Deserialize<SavedShare[]>(File.ReadAllText(file)) ?? []
        : [];

    void Write(SavedShare[] shares)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(file)!);
        var temp = file + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try
        {
            File.WriteAllText(temp, JsonSerializer.Serialize(shares));
            File.Move(temp, file, true);
        }
        finally { File.Delete(temp); }
    }

    static bool Same(string a, string b) => string.Equals(a, b, StringComparison.OrdinalIgnoreCase);

    static string Decrypt(string value) => Encoding.UTF8.GetString(
        ProtectedData.Unprotect(Convert.FromBase64String(value), null, DataProtectionScope.CurrentUser));

    [GeneratedRegex(@"^\\\\[^\\/:*?""<>|]+\\[^\\/:*?""<>|]+$")]
    private static partial Regex ShareFormat();

    sealed record SavedShare(string Share, string User, string Password);

    const int ResourceTypeDisk = 1;
    const int ErrorSessionCredentialConflict = 1219;

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct NetResource
    {
        public int Scope;
        public int Type;
        public int DisplayType;
        public int Usage;
        public string? LocalName;
        public string? RemoteName;
        public string? Comment;
        public string? Provider;
    }

    [DllImport("mpr.dll", EntryPoint = "WNetAddConnection2W", CharSet = CharSet.Unicode)]
    static extern int WNetAddConnection2(ref NetResource resource, string password, string user, int flags);

    [DllImport("mpr.dll", EntryPoint = "WNetCancelConnection2W", CharSet = CharSet.Unicode)]
    static extern int WNetCancelConnection2(string name, int flags, bool force);
}

sealed class ShareConnectionException(string share, string user, Win32Exception error)
    : IOException($"Não foi possível conectar a {share} com o usuário {user}: {error.Message} (código {error.NativeErrorCode}).", error);
