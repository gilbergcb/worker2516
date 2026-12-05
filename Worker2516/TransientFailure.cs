using System.ComponentModel;
using System.Net.Sockets;
using Oracle.ManagedDataAccess.Client;

// Decide se uma falha de exportação é passageira (rede ou banco fora do ar) e vale uma nova tentativa
// automática. Erros de configuração, como senha errada, CNPJ ausente ou falta de permissão na pasta,
// continuariam falhando e por isso não são repetidos.
static class TransientFailure
{
    // Queda de conexão, banco iniciando ou parando, listener indisponível e tempo esgotado.
    static readonly HashSet<int> OracleCodes =
    [
        1012, 1013, 1033, 1034, 1089, 1090, 1092, 3113, 3114, 3135, 3136,
        12152, 12153, 12157, 12170, 12500, 12514, 12516, 12518, 12519, 12520, 12521, 12526, 12527, 12528,
        12537, 12541, 12543, 12545, 12547, 12560, 12570, 12571, 12582, 25408, 50000
    ];

    // Códigos Win32 de rede: caminho ou nome de rede indisponível, servidor sem resposta, tempo esgotado.
    static readonly HashSet<int> NetworkCodes = [51, 53, 59, 64, 67, 121, 1222, 1231, 1232, 1236, 1311];

    public static bool Matches(Exception error)
    {
        for (Exception? current = error; current is not null; current = current.InnerException)
        {
            switch (current)
            {
                case ExportOutputException { Unreachable: true }:
                case OracleException oracle when OracleCodes.Contains(oracle.Number):
                case TimeoutException:
                case SocketException:
                case OperationCanceledException:
                case Win32Exception win32 when NetworkCodes.Contains(win32.NativeErrorCode):
                    return true;
                case IOException io when (io.HResult & 0xFFFF0000) == 0x80070000
                    && NetworkCodes.Contains(io.HResult & 0xFFFF):
                    return true;
            }
        }
        return false;
    }
}
