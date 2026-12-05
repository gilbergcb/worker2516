using System.Numerics;

sealed record ExportProgress(string Phase, string? File, int Index, int Total, int Percent)
{
    public static ExportProgress Start(ExportFiles files) =>
        new("Validando filial e fornecedor", null, 0, BitOperations.PopCount((uint)files), 0);
}
