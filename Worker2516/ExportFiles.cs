using System.Text.Json.Serialization;

[Flags]
[JsonConverter(typeof(JsonStringEnumConverter<ExportFiles>))]
enum ExportFiles
{
    None = 0,
    Stock = 1,
    Products = 2,
    Sales = 4,
    Clients = 8,
    SalesForce = 16,
    Catalog = Stock | Products,
    Closing = Stock | Sales,
    All = Catalog | Sales | Clients | SalesForce
}
