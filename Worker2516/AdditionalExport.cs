using System.Text;
using System.Globalization;
using Oracle.ManagedDataAccess.Client;
using Oracle.ManagedDataAccess.Types;

static class AdditionalExport
{
    static readonly CultureInfo Culture = CultureInfo.InvariantCulture;

    public static async Task<List<string>> Sales(OracleConnection connection, string branch, int principal,
        string branchDocument, string supplierDocument, DateTime start, DateTime end, bool layout2, CancellationToken stop)
    {
        var format = AdditionalLayout.Sales;
        var records = new List<string> { format.RenderHeader(supplierDocument) };
        foreach (var query in new[] { "sales-invoices", "sales-cancellations", "sales-returns" })
        {
            await using var command = connection.CreateCommand();
            command.CommandText = LoadSql(query);
            if (query != "sales-cancellations")
                command.Parameters.Add("layout2", OracleDbType.Int32).Value = layout2 ? 1 : 0;
            command.BindByName = true;
            command.CommandTimeout = 120;
            command.Parameters.Add("branch", OracleDbType.Varchar2).Value = branch;
            command.Parameters.Add("branchDocument", OracleDbType.Varchar2).Value = branchDocument;
            command.Parameters.Add("principal", OracleDbType.Int32).Value = principal;
            command.Parameters.Add("startDate", OracleDbType.Date).Value = start.Date;
            command.Parameters.Add("endDate", OracleDbType.Date).Value = end.Date.AddDays(1).AddSeconds(-1);
            await using var reader = await command.ExecuteReaderAsync(stop);
            while (await reader.ReadAsync(stop))
            {
                string Text(int col) => Convert.ToString(reader.GetValue(col), Culture) ?? "";
                var corporate = Corporate(Text(19), Text(2));
                records.Add(format.Render([
                    Text(1), corporate ? Text(2) : "", Text(3), Text(4), Text(5),
                    reader.IsDBNull(6) ? "0" : Text(6), Number(reader, 7).ToString("00000000000000.0000", Culture),
                    Number(reader, 8).ToString("00000.00", Culture), Text(9), Text(10),
                    Text(11), corporate ? Text(12) : "", Text(13), Text(14) + Text(15),
                    Text(16), Number(reader, 17).ToString("00000.00", Culture), Text(18)
                ]));
            }
        }
        return records;
    }

    public static async Task<(List<string> Clients, List<string> SalesForce)> CustomersAndSellers(
        OracleConnection connection, string branch, int principal, string branchDocument, string supplierDocument,
        DateTime start, DateTime end, bool includeClients, bool includeSalesForce, CancellationToken stop, Action<string> preparing)
    {
        if (includeClients) preparing("Clientes");
        var clients = !includeClients ? [] : await Read("customers", AdditionalLayout.Clients, (reader, text) =>
        {
            var corporate = Corporate(text(16), text(2));
            string Visible(int col, int width) => corporate ? text(col, width) : "";
            return [
                text(1,14), Visible(2,18), Visible(3,40), Visible(4,40), Visible(5,30), Visible(6,9),
                text(7,30), text(8,2), "", Visible(9,20), Visible(10,20), "", Visible(11,18),
                text(12,20), text(14,10), Number(reader, 15).ToString("000.00", Culture)
            ];
        });
        if (includeSalesForce) preparing("Força de Vendas");
        var sellers = !includeSalesForce ? [] : await Read("sales-force", AdditionalLayout.SalesForce, (reader, text) =>
        {
            var corporate = Corporate(text(9), text(2));
            string Visible(int col, int width) => corporate ? text(col, width) : "";
            return [
                text(1,14), Visible(2,18), text(3,13), Visible(4,50),
                text(5,13), Visible(6,50), text(7,20), Visible(8,50)
            ];
        });
        return (clients, sellers);

        async Task<List<string>> Read(string query, AdditionalLayout.RecordFormat format,
            Func<OracleDataReader, FieldReader, string[]> map)
        {
            var records = new List<string> { format.RenderHeader(supplierDocument) };
            await using var command = connection.CreateCommand();
            command.CommandText = LoadSql(query);
            command.BindByName = true;
            command.CommandTimeout = 120;
            command.Parameters.Add("branch", OracleDbType.Varchar2).Value = branch;
            command.Parameters.Add("branchDocument", OracleDbType.Varchar2).Value = branchDocument;
            command.Parameters.Add("principal", OracleDbType.Int32).Value = principal;
            command.Parameters.Add("historyStart", OracleDbType.Date).Value = start.Date.AddDays(-90);
            command.Parameters.Add("startDate", OracleDbType.Date).Value = start.Date;
            command.Parameters.Add("endDate", OracleDbType.Date).Value = end.Date.AddDays(1).AddSeconds(-1);
            await using var reader = await command.ExecuteReaderAsync(stop);
            while (await reader.ReadAsync(stop))
                records.Add(format.Render(map(reader, Text)));
            return records;

            string Text(int col, int width = int.MaxValue)
            {
                var value = (Convert.ToString(reader.GetValue(col), Culture) ?? "")
                    .Replace('\r', ' ').Replace('\n', ' ').Replace('\t', ' ').Trim();
                value = string.Concat(value.Normalize(NormalizationForm.FormD)
                    .Where(character => CharUnicodeInfo.GetUnicodeCategory(character) != UnicodeCategory.NonSpacingMark));
                value = value.Replace('º', ' ').Replace('°', ' ').Replace((char)39, ' ');
                return value[..Math.Min(width, value.Length)];
            }
        }
    }

    // Uma divisão no Oracle pode trazer até 40 dígitos, e o decimal do .NET só comporta 28 com segurança:
    // GetDecimal falharia com OverflowException, então o excesso é arredondado antes da conversão.
    static decimal Number(OracleDataReader reader, int col) =>
        OracleDecimal.SetPrecision(reader.GetOracleDecimal(col), 28).Value;

    delegate string FieldReader(int col, int width = int.MaxValue);
    static bool Corporate(string type, string document) => type == "J" || (type.Length == 0 && document.Length == 14);

    public static async Task<List<string>> Catalog(OracleConnection connection, bool stock, string branch,
        int principal, string branchDocument, DateTime date, CancellationToken stop)
    {
        await using var command = connection.CreateCommand();
        command.BindByName = true;
        command.CommandTimeout = 120;
        command.CommandText = LoadSql(stock ? "stock" : "products");
        command.Parameters.Add("branch", OracleDbType.Varchar2).Value = branch;
        command.Parameters.Add("principal", OracleDbType.Int32).Value = principal;
        command.Parameters.Add("stockDate", OracleDbType.Date).Value = date.Date;
        if (stock) command.Parameters.Add("branchDocument", OracleDbType.Varchar2).Value = branchDocument;

        var records = new List<string>();
        await using var reader = await command.ExecuteReaderAsync(stop);
        while (await reader.ReadAsync(stop))
        {
            string Text(int index) => Convert.ToString(reader.GetValue(index), Culture) ?? "";
            records.Add(stock
                ? Layout.Stock(Text(1), Text(2), Number(reader, 3), Text(6), Text(4), Text(5))
                : Layout.Product(string.Concat(Text(1).Where(char.IsAsciiDigit)), Text(2), Text(3),
                    Text(5), Text(7), Text(8).Replace((char)39, ' '), Text(10)));
        }
        return records;
    }

    static string LoadSql(string name)
    {
        var assembly = typeof(AdditionalExport).Assembly;
        using var stream = assembly.GetManifestResourceStream($"Worker2516.Sql.{name}.sql")
            ?? throw new InvalidOperationException($"Consulta de exportação indisponível: {name}.");
        using var reader = new StreamReader(stream);
        return reader.ReadToEnd();
    }
}













