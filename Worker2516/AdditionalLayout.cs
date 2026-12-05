static class AdditionalLayout
{
    public static readonly RecordFormat Clients = new("CLIENTES", "HPDV10  ", [
        ("filial", 14), ("cliente", 18), ("nome", 40), ("endereço", 40), ("bairro", 30),
        ("CEP", 9), ("município", 30), ("UF", 2), ("reserva 1", 28), ("contato", 20), ("telefone", 20),
        ("reserva 2", 20), ("documento", 18), ("rota", 20), ("atividade", 10), ("representatividade", 6)
    ]);

    public static readonly RecordFormat SalesForce = new("FORCAVENDAS", "HFV10   ", [
        ("filial", 14), ("cliente", 18), ("gerente", 13), ("nome do gerente", 50),
        ("supervisor", 13), ("nome do supervisor", 50), ("vendedor", 20), ("nome do vendedor", 50)
    ]);

    public static readonly RecordFormat Sales = new("VENDAS", "HVENDA11", [
        ("filial", 14), ("cliente", 18), ("data", 8), ("nota", 20), ("código de barras", 14),
        ("sinal", 1), ("quantidade", 19), ("valor unitário", 8), ("vendedor", 20), ("reserva", 10),
        ("tipo", 1), ("CEP", 9), ("lote", 13), ("validade do lote", 8),
        ("pedido sugerido", 1), ("preço em dólar", 8), ("unidade", 4)
    ]);

    public static IEnumerable<RecordFormat> All => [Clients, SalesForce, Sales];

    public sealed record RecordFormat(string Prefix, string Header, (string Name, int Width)[] Fields)
    {
        public string RenderHeader(string supplierDocument) => Header + supplierDocument;
        public int RowWidth => 1 + Fields.Sum(definition => definition.Width);

        public string Render(string[] values)
        {
            if (values.Length != Fields.Length)
                throw new InvalidDataException($"Número de campos inválido em {Prefix}.");

            return "D" + string.Concat(values.Select((value, index) =>
            {
                var field = Fields[index];
                if (value.Length > field.Width || value.Any(char.IsControl))
                    throw new InvalidDataException($"Campo {field.Name} inválido em {Prefix}.");
                return value.PadRight(field.Width);
            }));
        }

        public string[] Read(string line)
        {
            if (line.Length != RowWidth || line[0] != 'D')
                throw new InvalidDataException($"Registro de largura inválida em {Prefix}.");

            var offset = 1;
            var values = new string[Fields.Length];
            for (var index = 0; index < Fields.Length; index++)
            {
                var width = Fields[index].Width;
                values[index] = line.Substring(offset, width).TrimEnd(' ');
                offset += width;
            }
            return values;
        }
    }
}




