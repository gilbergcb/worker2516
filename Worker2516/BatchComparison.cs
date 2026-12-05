using System.Globalization;
using System.IO.Compression;
using System.Text;

static class BatchComparison
{
    public static bool Check(string reference, string generated, bool closing = false)
    {
        using var archive = File.Exists(reference) ? ZipFile.OpenRead(reference) : null;
        var passed = true;
        string[] prefixes = closing ? ["ESTOQUE", "VENDAS"] : ["CLIENTES", "VENDAS", "ESTOQUE", "PRODUTOS", "FORCAVENDAS"];
        foreach (var prefix in prefixes)
        {
            var expected = Read(reference, prefix, archive);
            var actual = Read(generated, prefix);
            var headerMatches = prefix == "PRODUTOS"
                ? ValidProductHeader(expected[0]) && ValidProductHeader(actual[0])
                : expected[0] == actual[0];
            var counts = expected.Skip(1).GroupBy(line => line).ToDictionary(group => group.Key, group => group.Count());
            var extra = 0;
            foreach (var line in actual.Skip(1))
            {
                if (counts.TryGetValue(line, out var remaining) && remaining > 0)
                    counts[line] = remaining - 1;
                else extra++;
            }
            var missing = counts.Values.Sum();
            var orderMatches = expected.Skip(1).SequenceEqual(actual.Skip(1));
            var ordered = prefix is "ESTOQUE" or "PRODUTOS";
            var matches = missing == 0 && extra == 0 && headerMatches && (!ordered || orderMatches);
            passed &= matches;
            Console.WriteLine($"{prefix}: {expected.Length - 1} linhas originais, {actual.Length - 1} geradas, " +
                $"{missing} originais sem par, {extra} geradas sem par; cabeçalho {(headerMatches ? "igual" : "divergente")}; " +
                $"ordem {(orderMatches ? "igual" : "diferente")}.");
        }

        return passed;
    }

    static bool ValidProductHeader(string header) =>
        header.Length == 19 && header.StartsWith("HCADPROD   ", StringComparison.Ordinal)
        && DateOnly.TryParseExact(header[11..], "yyyyMMdd", CultureInfo.InvariantCulture, DateTimeStyles.None, out _);

    static string[] Read(string location, string prefix, ZipArchive? archive = null)
    {
        byte[] bytes;
        if (archive is null)
            bytes = File.ReadAllBytes(Directory.GetFiles(location, prefix + "*.txt").Single());
        else
        {
            using var input = archive.Entries.Single(item => item.Name.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)
                && item.Name.EndsWith(".txt", StringComparison.OrdinalIgnoreCase)).Open();
            using var buffer = new MemoryStream();
            input.CopyTo(buffer);
            bytes = buffer.ToArray();
        }
        return Encoding.Latin1.GetString(bytes).Split("\r\n");
    }
}



