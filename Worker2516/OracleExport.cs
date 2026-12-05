using System.Globalization;
using Oracle.ManagedDataAccess.Client;

record Settings(string Branch, int Supplier, string Time, string Output, bool Enabled, string Acronym = "", string LayoutVersion = "3.1./3")
{
    public static Settings Empty => new("", 0, "06:00", "", false);

    public static bool SupportsLayout(string? version) => version is "3.1./2" or "3.1./3";

    public bool Valid => SupportsLayout(LayoutVersion)
        && Branch is { Length: > 0 and <= 10 } && Branch.All(char.IsAsciiDigit)
        && (Acronym is null || (Acronym.Length <= 12 && Acronym.All(char.IsAsciiLetterOrDigit)))
        && Supplier > 0 && TimeOnly.TryParseExact(Time, "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out _)
        && !string.IsNullOrWhiteSpace(Output) && Path.IsPathFullyQualified(Output);
}

sealed class ExportOutputException(string message, Exception inner) : IOException(message, inner)
{
    // O compartilhamento de rede da pasta de saída não respondeu: o servidor pode estar fora do ar.
    public bool Unreachable { get; private init; }

    [System.Runtime.Versioning.SupportedOSPlatform("windows")]
    public static ExportOutputException For(string folder, Exception error, string? shareUser = null)
    {
        using var identity = System.Security.Principal.WindowsIdentity.GetCurrent();
        var account = identity.Name;
        var localService = identity.User?.IsWellKnown(System.Security.Principal.WellKnownSidType.LocalServiceSid) == true;
        var root = Path.GetPathRoot(folder) ?? "";
        var unc = folder.StartsWith(@"\\", StringComparison.Ordinal);
        // Sem credencial, o SERVIÇO LOCAL também não enxerga o compartilhamento; nesse caso vale a dica de credencial.
        if (unc && error is not UnauthorizedAccessException && (shareUser is not null || !localService) && !Directory.Exists(root))
            return new($"Não foi possível gravar na pasta de saída {folder}: o compartilhamento {root} não respondeu."
                + " Verifique se o servidor está ligado e acessível pela rede.", error) { Unreachable = true };
        if (shareUser is not null)
            return new($"Não foi possível gravar na pasta de saída {folder}: {error.Message} A conexão ao compartilhamento"
                + $" foi feita com o usuário {shareUser}; verifique se ele tem permissão de gravação nessa pasta.", error);
        var network = unc
            || (root.Length > 0 && Directory.Exists(root) && new DriveInfo(root).DriveType == DriveType.Network);
        var hint = root.Length == 3 && char.IsAsciiLetter(root[0]) && !Directory.Exists(root)
            ? $" A unidade {root[..2]} não existe para a conta {account}: unidades de rede mapeadas valem só para a"
              + @" sessão do usuário que as mapeou. Informe o caminho de rede (\\servidor\compartilhamento\pasta)"
              + " e garanta que a conta do serviço tenha permissão de gravação nele."
            : network && localService
                ? $" A conta {account} acessa a rede sem credenciais e não consegue gravar em compartilhamentos."
                  + " Cadastre a credencial do compartilhamento no painel (engrenagem, Pasta de rede)"
                  + " ou use uma pasta local."
                : $" Verifique se a conta {account} tem permissão de gravação na pasta.";
        return new($"Não foi possível gravar na pasta de saída {folder}: {error.Message}{hint}", error);
    }
}

sealed record ExportResult(string[] Files, string[] WithoutData)
{
    public string Status
    {
        get
        {
            var summary = Files.Length == 0 ? "Nenhum arquivo gerado" : "Exportação concluída";
            return WithoutData.Length == 0 ? summary : $"{summary}. Sem dados: {string.Join(", ", WithoutData)}.";
        }
    }
}

[System.Runtime.Versioning.SupportedOSPlatform("windows")]
static class OracleExport
{
    public static async Task<ExportResult> RunComparison(OracleSettings oracleSettings, Settings settings, NetworkShares shares, DateTime start, DateTime date, ExportFiles files, CancellationToken stop, Action<ExportProgress>? report = null)
    {
        var total = ExportProgress.Start(files).Total;
        var index = 0;
        void Preparing(string file)
        {
            index++;
            report?.Invoke(new("Gerando arquivo", file, index, total, (index - 1) * 70 / total));
        }

        await using var connection = oracleSettings.OpenConfigured();
        await connection.OpenAsync(stop);
        var principalCode = settings.Supplier;
        var info = await Query("""
            SELECT REGEXP_REPLACE(f.CGC, '[^0-9]'), REGEXP_REPLACE(principal.CGC, '[^0-9]'), principal.CODFORNEC
            FROM PCFILIAL f CROSS JOIN PCFORNEC s
            JOIN PCFORNEC principal ON principal.CODFORNEC = NVL(NULLIF(s.CODFORNECPRINC, 0), s.CODFORNEC)
            WHERE f.CODIGO = :branch AND s.CODFORNEC = :supplier
            """, r => (Branch: Text(r.GetValue(0)), Supplier: Text(r.GetValue(1)), Principal: r.GetInt32(2)), false);
        if (info.Count != 1 || info[0].Branch.Length != 14 || info[0].Supplier.Length != 14)
            throw new InvalidDataException("Filial e fornecedor precisam existir no Oracle e ter CNPJ válido.");

        principalCode = info[0].Principal;
        var layout2 = settings.LayoutVersion == "3.1./2";

        if (files.HasFlag(ExportFiles.Stock)) Preparing("Estoque");
        var stock = files.HasFlag(ExportFiles.Stock)
            ? await AdditionalExport.Catalog(connection, true, settings.Branch, principalCode, info[0].Branch, date, stop)
            : [];
        if (files.HasFlag(ExportFiles.Products)) Preparing("Produtos");
        var products = files.HasFlag(ExportFiles.Products)
            ? await AdditionalExport.Catalog(connection, false, settings.Branch, principalCode, info[0].Branch, date, stop)
            : [];
        var now = DateTime.Now;
        var outputs = new List<(string, byte[])>();
        var withoutData = new List<string>();
        if (files.HasFlag(ExportFiles.Stock))
            AddFile("Estoque", "ESTOQUE", stock.Count > 0, stock.Prepend(Layout.StockHeader(info[0].Supplier, date)));
        if (files.HasFlag(ExportFiles.Products))
            AddFile("Produtos", "PRODUTOS", products.Count > 0, products.Prepend(Layout.Branch(info[0].Branch)).Prepend(Layout.ProductHeader(now)));
        if (files.HasFlag(ExportFiles.Sales))
        {
            Preparing("Vendas");
            var sales = await AdditionalExport.Sales(connection, settings.Branch, principalCode, info[0].Branch,
                info[0].Supplier, start, date, layout2, stop);
            AddFile("Vendas", "VENDAS", sales.Count > 1, sales);
        }
        var clients = files.HasFlag(ExportFiles.Clients);
        var salesForce = files.HasFlag(ExportFiles.SalesForce);
        if (clients || salesForce)
        {
            var catalog = await AdditionalExport.CustomersAndSellers(connection, settings.Branch, principalCode,
                info[0].Branch, info[0].Supplier, start, date, clients, salesForce, stop, Preparing);
            if (clients)
                AddFile("Clientes", "CLIENTES", catalog.Clients.Count > 1, catalog.Clients);
            if (salesForce)
                AddFile("Força de Vendas", "FORCAVENDAS", catalog.SalesForce.Count > 1, catalog.SalesForce);
        }
        if (outputs.Count == 0)
            return new([], withoutData.ToArray());

        report?.Invoke(new("Gravando arquivos", settings.Output, 0, outputs.Count, 70));
        var shareUser = shares.ConnectFor(settings.Output);
        try { Directory.CreateDirectory(settings.Output); }
        catch (Exception error) when (error is IOException or UnauthorizedAccessException)
        {
            throw ExportOutputException.For(settings.Output, error, shareUser);
        }
        var staged = new List<(string Temp, string Final)>();
        var moved = new List<string>();
        try
        {
            foreach (var (name, bytes) in outputs)
            {
                var final = Path.Combine(settings.Output, name);
                var temp = final + "." + Guid.NewGuid().ToString("N") + ".tmp";
                report?.Invoke(new("Gravando arquivo", name, staged.Count + 1, outputs.Count, 70 + staged.Count * 20 / outputs.Count));
                staged.Add((temp, final));
                await File.WriteAllBytesAsync(temp, bytes, stop);
            }
            foreach (var (temp, final) in staged)
            {
                report?.Invoke(new("Finalizando arquivo", Path.GetFileName(final), moved.Count + 1, outputs.Count, 90 + moved.Count * 9 / outputs.Count));
                File.Move(temp, final);
                moved.Add(final);
            }
            return new(moved.ToArray(), withoutData.ToArray());
        }
        catch (Exception error)
        {
            foreach (var file in moved) File.Delete(file);
            if (error is IOException or UnauthorizedAccessException)
                throw ExportOutputException.For(settings.Output, error, shareUser);
            throw;
        }
        finally
        {
            foreach (var (temp, _) in staged) File.Delete(temp);
        }

        void AddFile(string label, string prefix, bool hasData, IEnumerable<string> records)
        {
            if (hasData)
                outputs.Add((Layout.Filename(prefix + settings.Acronym, now), Layout.Encode(records)));
            else
                withoutData.Add(label);
        }

        async Task<List<T>> Query<T>(string sql, Func<OracleDataReader, T> map, bool includeDate = true)
        {
            await using var command = connection.CreateCommand();
            command.BindByName = true;
            command.CommandTimeout = 120;
            command.CommandText = sql;
            command.Parameters.Add("branch", OracleDbType.Varchar2).Value = settings.Branch;
            command.Parameters.Add("supplier", OracleDbType.Int32).Value = principalCode;
            if (includeDate) command.Parameters.Add("stockDate", OracleDbType.Date).Value = date.Date;
            var rows = new List<T>();
            await using var reader = await command.ExecuteReaderAsync(stop);
            while (await reader.ReadAsync(stop)) rows.Add(map(reader));
            return rows;
        }
    }

    static string Text(object value) => Convert.ToString(value, CultureInfo.InvariantCulture) ?? "";
}




















