using System.IO.Compression;
using System.Text;

static class AdditionalReferenceCheck
{
    public static void Run(string source)
    {
        using var archive = File.Exists(source) ? ZipFile.OpenRead(source) : null;
        foreach (var format in AdditionalLayout.All)
        {
            var bytes = archive is null
                ? File.ReadAllBytes(Directory.GetFiles(source, format.Prefix + "*.txt").Single())
                : ReadEntry(archive, format.Prefix);
            if (bytes.Any(value => value >= 128))
                throw new InvalidDataException($"A referência de {format.Prefix} contém bytes fora de ASCII.");
            var lines = Encoding.ASCII.GetString(bytes).Split("\r\n");
            var header = lines[0];
            if (header.Length != 22 || !header.StartsWith(format.Header, StringComparison.Ordinal)
                || !header[8..].All(char.IsAsciiDigit))
                throw new InvalidDataException($"Cabeçalho inválido em {format.Prefix}.");

            var details = lines.Skip(1).Select(line => format.Render(format.Read(line)));
            var generated = Layout.Encode(details.Prepend(format.RenderHeader(header[8..])));
            if (!bytes.AsSpan().SequenceEqual(generated))
                throw new InvalidDataException($"Diferença de formatação na referência de {format.Prefix}.");
            Console.WriteLine($"{format.Prefix}: {lines.Length - 1} detalhes de {format.RowWidth} bytes conferidos.");
        }
    }

    static byte[] ReadEntry(ZipArchive archive, string prefix)
    {
        var entry = archive.Entries.Single(item =>
            item.Name.StartsWith(prefix, StringComparison.OrdinalIgnoreCase)
            && item.Name.EndsWith(".txt", StringComparison.OrdinalIgnoreCase));
        using var input = entry.Open();
        using var content = new MemoryStream();
        input.CopyTo(content);
        return content.ToArray();
    }
}
