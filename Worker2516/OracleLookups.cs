using System.Globalization;
using System.Runtime.Versioning;
using Oracle.ManagedDataAccess.Client;

[SupportedOSPlatform("windows")]
static class OracleLookups
{
    public static async Task<IResult> Search(OracleSettings settings, string source, string? search, CancellationToken stop)
    {
        var term = (search ?? "").Trim();
        if (term.Length > 100) return Results.BadRequest("Use até 100 caracteres na pesquisa.");

        var sql = source switch
        {
            "branches" => """
                SELECT CODIGO, FANTASIA FROM (
                    SELECT CODIGO, FANTASIA FROM PCFILIAL
                    WHERE CODIGO <> '99'
                      AND (:query IS NULL OR INSTR(TO_CHAR(CODIGO), :query) = 1
                           OR INSTR(UPPER(FANTASIA), UPPER(:query)) > 0)
                    ORDER BY TO_NUMBER(CODIGO)
                ) WHERE ROWNUM <= 30
                """,
            "suppliers" => """
                SELECT CODFORNEC, FORNECEDOR FROM (
                    SELECT CODFORNEC, FORNECEDOR FROM PCFORNEC
                    WHERE REVENDA = 'S'
                      AND (:query IS NULL OR INSTR(TO_CHAR(CODFORNEC), :query) = 1
                           OR INSTR(UPPER(FORNECEDOR), UPPER(:query)) > 0)
                    ORDER BY FORNECEDOR, CODFORNEC
                ) WHERE ROWNUM <= 30
                """,
            _ => null
        };
        if (sql is null) return Results.NotFound();

        using var deadline = CancellationTokenSource.CreateLinkedTokenSource(stop);
        deadline.CancelAfter(TimeSpan.FromSeconds(10));
        try
        {
            await using var connection = settings.OpenConfigured();
            await connection.OpenAsync(deadline.Token);
            await using var command = connection.CreateCommand();
            command.BindByName = true;
            command.CommandTimeout = 8;
            command.CommandText = sql;
            command.Parameters.Add("query", OracleDbType.Varchar2).Value = term.Length == 0 ? DBNull.Value : term;
            await using var reader = await command.ExecuteReaderAsync(deadline.Token);
            var rows = new List<LookupItem>();
            while (await reader.ReadAsync(deadline.Token))
            {
                var code = Convert.ToString(reader.GetValue(0), CultureInfo.InvariantCulture) ?? "";
                var name = reader.IsDBNull(1) ? "" : reader.GetString(1);
                rows.Add(new(code, name));
            }
            return Results.Ok(rows);
        }
        catch (InvalidOperationException)
        {
            return Results.BadRequest("Configure a conexão Oracle pela engrenagem para pesquisar.");
        }
        catch (Exception error) when (error is OracleException or IOException or UnauthorizedAccessException
            or System.Security.Cryptography.CryptographicException or OperationCanceledException)
        {
            return Results.Problem("Não foi possível consultar o Oracle. Teste a conexão pela engrenagem.", statusCode: 503);
        }
    }

    sealed record LookupItem(string Code, string Name);
}
