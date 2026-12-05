using System.Globalization;
using System.Text;

static class Layout
{
    const string DatePattern = "yyyyMMdd";

    static string Field(string value, int width)
    {
        value = value.Replace('\r', ' ').Replace('\n', ' ');
        return value[..Math.Min(value.Length, width)].PadRight(width);
    }

    public static string ProductHeader(DateTime date) => "HCADPROD   " + date.ToString(DatePattern, CultureInfo.InvariantCulture);
    public static string Branch(string cnpj) => "I" + Field(cnpj, 14);

    public static string StockHeader(string supplier, DateTime date) =>
        "HESTOQ11" + Field(supplier, 14) + date.ToString(DatePattern, CultureInfo.InvariantCulture);

    public static string Stock(string branch, string barcode, decimal quantity, string unit, string lot = "", string expiry = "00000000")
    {
        if (quantity < 0 || quantity >= 1_000_000_000_000_000m)
            throw new InvalidDataException("Quantidade fora da faixa do layout de Estoque.");
        return "E" + Field(branch, 14) + Field(barcode, 14)
            + quantity.ToString("000000000000000.0000", CultureInfo.InvariantCulture)
            + Field(lot, 20) + Field(expiry, 8) + Field(unit, 4);
    }

    public static string Product(string manufacturer, string supplier, string code, string barcode, string description, string section, string status) =>
        "V" + Field(manufacturer, 14) + "    " + Field(supplier, 30) + Field(code, 14)
        + Field("0" + barcode, 15) + "1" + Field(description, 100) + Field(section, 40)
        + new string(' ', 30) + Field(status, 1) + new string(' ', 27);

    public static string Filename(string prefix, DateTime timestamp) =>
        prefix + timestamp.ToString("ddMMyyyyHHmmssfff", CultureInfo.InvariantCulture) + ".txt";

    public static byte[] Encode(IEnumerable<string> records)
    {
        Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);
        return Encoding.GetEncoding(1252, EncoderFallback.ExceptionFallback, DecoderFallback.ExceptionFallback)
            .GetBytes(string.Join("\r\n", records));
    }
}






