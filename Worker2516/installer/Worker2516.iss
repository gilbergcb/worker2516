[Setup]
AppId={{AE39710D-4A73-4212-A7BF-88F47E9F2516}
AppName=Exportações WinThor 2516
AppVersion=1.0.0
DefaultDirName={autopf}\WinThor2516
UsePreviousAppDir=yes
DisableDirPage=auto
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=Worker2516-Setup-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\Worker2516.exe

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Messages]
SelectDirBrowseLabel=Para escolher outra pasta, clique em (...). Depois, clique em Avançar.

[Tasks]
Name: "shortcut"; Description: "Criar atalhos para o painel e para a desinstalação no menu Iniciar"

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Dirs]
Name: "{commonappdata}\WinThor2516\Servico"; Flags: uninsneveruninstall
Name: "{commonappdata}\WinThor2516\Servico\Exportacoes"; Flags: uninsneveruninstall

[Icons]
Name: "{commonprograms}\WinThor 2516\Abrir painel"; Filename: "http://localhost:25160/"; Tasks: shortcut
Name: "{commonprograms}\WinThor 2516\Desinstalar"; Filename: "{uninstallexe}"; Tasks: shortcut

[Run]
Filename: "http://localhost:25160/"; Description: "Abrir o painel para configurar a conexão Oracle e os agendamentos"; Flags: postinstall shellexec skipifsilent

[Code]
const
  ServiceName = 'WinThor2516';
  ServiceKey = 'SYSTEM\CurrentControlSet\Services\WinThor2516';
  ServiceStopped = 1;

type
  TServiceStatus = record
    ServiceType, CurrentState, ControlsAccepted, Win32ExitCode,
      ServiceSpecificExitCode, CheckPoint, WaitHint: LongWord;
  end;

function OpenSCManager(MachineName, DatabaseName, Access: LongWord): LongWord;
  external 'OpenSCManagerW@advapi32.dll stdcall';
function OpenService(Manager: LongWord; Name: string; Access: LongWord): LongWord;
  external 'OpenServiceW@advapi32.dll stdcall';
function QueryServiceStatus(Service: LongWord; var Status: TServiceStatus): Boolean;
  external 'QueryServiceStatus@advapi32.dll stdcall';
function CloseServiceHandle(Handle: LongWord): Boolean;
  external 'CloseServiceHandle@advapi32.dll stdcall';

procedure ChooseInstallFolder(Sender: TObject);
var
  Folder: string;
begin
  Folder := WizardForm.DirEdit.Text;
  if BrowseForFolder('Selecione a pasta de instalação', Folder, False) then
    WizardForm.DirEdit.Text := Folder;
end;

procedure InitializeWizard;
begin
  WizardForm.DirBrowseButton.Caption := '...';
  WizardForm.DirBrowseButton.Hint := 'Selecionar a pasta de instalação';
  WizardForm.DirBrowseButton.ShowHint := True;
  WizardForm.DirBrowseButton.OnClick := @ChooseInstallFolder;
end;

function WorkerCommand: string;
begin
  Result := AddQuotes(ExpandConstant('{app}\Worker2516.exe'));
end;

function ServiceExists: Boolean;
begin
  Result := RegKeyExists(HKLM, ServiceKey);
end;

function OwnsService: Boolean;
var
  ImagePath: string;
begin
  Result := RegQueryStringValue(HKLM, ServiceKey, 'ImagePath', ImagePath) and
    (CompareText(RemoveQuotes(ImagePath), RemoveQuotes(WorkerCommand)) = 0);
end;

procedure RunSystemTool(FileName, Parameters: string);
var
  ExitCode: Integer;
begin
  if not Exec(ExpandConstant('{sys}\') + FileName, Parameters, '', SW_HIDE,
      ewWaitUntilTerminated, ExitCode) then
    RaiseException('Não foi possível executar ' + FileName + '. Erro ' + IntToStr(ExitCode) + '.');
  if ExitCode <> 0 then
    RaiseException(FileName + ' retornou o código ' + IntToStr(ExitCode) + '.');
end;

procedure StopWorker;
var
  Manager, Service: LongWord;
  Status: TServiceStatus;
  Attempt, ExitCode: Integer;
begin
  Manager := OpenSCManager(0, 0, 1);
  if Manager = 0 then
    RaiseException('Não foi possível acessar o gerenciador de serviços do Windows.');
  try
    Service := OpenService(Manager, ServiceName, 4);
    if Service = 0 then
      RaiseException('Não foi possível consultar o serviço WinThor2516.');
    try
      if not QueryServiceStatus(Service, Status) then
        RaiseException('Não foi possível consultar o estado do serviço WinThor2516.');
      if Status.CurrentState = ServiceStopped then
        Exit;
      { Aguarda a parada mesmo quando outra operação já enviou o comando. }
      Exec(ExpandConstant('{sys}\sc.exe'), 'stop ' + ServiceName, '', SW_HIDE,
        ewWaitUntilTerminated, ExitCode);
      for Attempt := 1 to 120 do
      begin
        if QueryServiceStatus(Service, Status) and (Status.CurrentState = ServiceStopped) then
          Exit;
        Sleep(500);
      end;
      RaiseException('O serviço WinThor2516 não parou em 60 segundos.');
    finally
      CloseServiceHandle(Service);
    end;
  finally
    CloseServiceHandle(Manager);
  end;
end;

function PanelAnswers: Boolean;
var
  Http: Variant;
  StatusCode: Integer;
  Body: string;
begin
  Result := False;
  try
    Http := CreateOleObject('WinHttp.WinHttpRequest.5.1');
    Http.SetProxy(1);
    Http.SetTimeouts(500, 500, 500, 500);
    Http.Open('GET', 'http://localhost:25160/api/status', False);
    Http.Send('');
    StatusCode := Http.Status;
    Body := Http.ResponseText;
    Result := (StatusCode = 200) and (Pos('"busy":', Body) > 0);
  except
    Result := False;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): string;
begin
  Result := '';
  try
    if ServiceExists then
    begin
      if not OwnsService then
        RaiseException('Já existe um serviço WinThor2516 em outra pasta.');
      StopWorker;
    end;
    if PanelAnswers then
      RaiseException('O painel já está aberto na porta 25160. Encerre a instância em execução e tente novamente.');
  except
    Result := GetExceptionMessage;
  end;
end;

procedure StartWorker;
var
  Attempt: Integer;
begin
  RunSystemTool('sc.exe', 'start ' + ServiceName);
  for Attempt := 1 to 30 do
  begin
    if PanelAnswers then
      Exit;
    Sleep(500);
  end;
  RaiseException('O painel não respondeu em http://localhost:25160/. Verifique a porta e o Visualizador de Eventos.');
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  DataPath, ErrorMessage: string;
  Created: Boolean;
begin
  if CurStep <> ssPostInstall then
    Exit;
  DataPath := ExpandConstant('{commonappdata}\WinThor2516\Servico');
  Created := False;
  try
    if not ServiceExists then
    begin
      RunSystemTool('sc.exe', 'create ' + ServiceName +
        ' binPath= "' + '\"' + RemoveQuotes(WorkerCommand) + '\"' + '"' +
        ' start= auto obj= "NT AUTHORITY\LocalService" DisplayName= "Exportações WinThor 2516"');
      Created := True;
    end;
    RunSystemTool('sc.exe', 'sidtype ' + ServiceName + ' unrestricted');
    RunSystemTool('icacls.exe', AddQuotes(DataPath) + ' /grant "NT SERVICE\WinThor2516:(OI)(CI)M"');
    if not RegWriteMultiStringValue(HKLM, ServiceKey, 'Environment',
        'WINTHOR2516_DATA=' + DataPath + #0 +
        'WINTHOR2516_CREDENTIALS=' + DataPath + #0) then
      RaiseException('Não foi possível salvar os caminhos de dados do serviço.');
    StartWorker;
  except
    ErrorMessage := GetExceptionMessage;
    if Created then
    begin
      try
        StopWorker;
        RunSystemTool('sc.exe', 'delete ' + ServiceName);
      except
        Log(GetExceptionMessage);
      end;
    end;
    RaiseException(ErrorMessage);
  end;
end;

function InitializeUninstall: Boolean;
begin
  Result := False;
  try
    if ServiceExists then
    begin
      if not OwnsService then
        RaiseException('O serviço WinThor2516 aponta para outra pasta.');
      StopWorker;
      RunSystemTool('sc.exe', 'delete ' + ServiceName);
    end;
    Result := True;
  except
    MsgBox(GetExceptionMessage, mbError, MB_OK);
  end;
end;
