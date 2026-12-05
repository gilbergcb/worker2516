using System.Globalization;

static class ReferenceCheck
{
    public static void Compare(string reference, string generated)
    {
        foreach (var prefix in new[] { "ESTOQUE", "PRODUTOS" })
        {
            var original = Directory.GetFiles(reference, prefix + "*.txt").Single();
            var result = Directory.GetFiles(generated, prefix + "*.txt").Single();
            if (Path.GetFileNameWithoutExtension(original)[..^17] != Path.GetFileNameWithoutExtension(result)[..^17])
                throw new InvalidDataException($"Prefixo ou sigla diferente em {prefix}.");

            var expected = File.ReadAllBytes(original);
            var actual = File.ReadAllBytes(result);
            if (prefix == "PRODUTOS" && expected.Length >= 19 && actual.Length >= 19)
            {
                ValidateGenerationDate(expected);
                ValidateGenerationDate(actual);
                expected.AsSpan(11, 8).CopyTo(actual.AsSpan(11, 8));
            }

            if (!expected.AsSpan().SequenceEqual(actual))
                throw new InvalidDataException($"Conteúdo divergente em {prefix} ({expected.Length} e {actual.Length} bytes).");
            Console.WriteLine($"{prefix}: {expected.Length} bytes conferidos, com ordem e quebras de linha.");
        }

        static void ValidateGenerationDate(byte[] content)
        {
            var date = System.Text.Encoding.ASCII.GetString(content, 11, 8);
            if (!DateTime.TryParseExact(date, "yyyyMMdd", CultureInfo.InvariantCulture, DateTimeStyles.None, out _))
                throw new InvalidDataException("Data de geração inválida no cabeçalho de Produtos.");
        }
    }

    public static void Run(string folder)
    {
        Check("ESTOQUE", rows => new[] { Layout.StockHeader(rows[0][8..22], Date(rows[0][22..])) }
            .Concat(rows.Skip(1).Select(r => Layout.Stock(r[1..15], r[15..29].TrimEnd(),
                decimal.Parse(r[29..49], CultureInfo.InvariantCulture), r[77..81].TrimEnd()))));
        Check("PRODUTOS", rows => new[] { Layout.ProductHeader(Date(rows[0][11..])), Layout.Branch(rows[1][1..]) }
            .Concat(rows.Skip(2).Select(r => Layout.Product(r[1..15], r[19..49].TrimEnd(),
                r[49..63].TrimEnd(), r[64..78].TrimEnd(), r[79..179].TrimEnd(), r[179..219].TrimEnd(), r[249..250]))));

        void Check(string prefix, Func<string[], IEnumerable<string>> render)
        {
            var path = Directory.GetFiles(folder, prefix + "*.txt").Order().First();
            var stem = Path.GetFileNameWithoutExtension(path);
            var timestamp = DateTime.ParseExact(stem[^17..], "ddMMyyyyHHmmssfff", CultureInfo.InvariantCulture);
            if (Layout.Filename(stem[..^17], timestamp) != Path.GetFileName(path))
                throw new InvalidDataException($"Nome diferente da amostra de {prefix}.");
            var bytes = File.ReadAllBytes(path);
            var rows = System.Text.Encoding.ASCII.GetString(bytes).Split("\r\n");
            if (!bytes.SequenceEqual(Layout.Encode(render(rows))))
                throw new InvalidDataException($"Conteúdo diferente da amostra de {prefix}.");
            Console.WriteLine($"{prefix}: {rows.Length} registros e {bytes.Length} bytes idênticos.");
        }

        static DateTime Date(string value) => DateTime.ParseExact(value, "yyyyMMdd", CultureInfo.InvariantCulture);
    }
}





