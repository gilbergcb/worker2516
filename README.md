# Worker2516

Serviço Windows para exportar dados do Oracle WinThor no layout M-TRIX.
O painel local permite executar exportações manuais, cadastrar agendamentos
diários por filial e fornecedor e consultar o histórico de gerações.

- Layout 11 nas versões 3.1./2 e 3.1./3
- Estoque, Produtos, Vendas, Clientes e Força de Vendas
- Fechamento de Estoque e Vendas por período
- Agendamentos e histórico no SQLite, com retenção de 45 dias para as execuções

## Executar em desenvolvimento

Em uma máquina Windows com o SDK .NET 10, execute na raiz do repositório:

```powershell
dotnet run --project Worker2516/Worker2516.csproj --no-launch-profile
```

Abra [o painel local](http://localhost:25160/). Na engrenagem, configure a
conexão com um Oracle Database compatível com o ODP.NET Core e uma conta com
acesso de leitura às tabelas usadas nas exportações. O painel aceita um alias
do `tnsnames.ora` ou um descritor Oracle completo. A senha é protegida pelo
DPAPI na conta Windows que executa o worker.

## Gerar o instalador

Com o SDK .NET 10 e o Inno Setup instalados, execute:

```powershell
.\Worker2516\installer\Build-Installer.ps1
```

O arquivo `dist\Worker2516-Setup-x64.exe` registra o serviço
`WinThor2516` com início automático e oferece atalhos opcionais para abrir
o painel e desinstalar. A instalação precisa de permissão de administrador.
Encerre a execução em console antes de instalar o serviço na mesma máquina.

No serviço, o banco fica em `%ProgramData%\WinThor2516\Servico\worker2516.sqlite`.
No primeiro início, o worker importa os agendamentos e os últimos resultados
que existirem no JSON legado da mesma pasta de dados. A conta do serviço
precisa de acesso à configuração Oracle e permissão de gravação na pasta de
saída.
