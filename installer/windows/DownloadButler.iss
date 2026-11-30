#define AppVersion "0.9.2"
[Setup]
AppId=DownloadButler.Windows
AppName=Download Butler
AppVersion={#AppVersion}
AppPublisher=Download Butler
DefaultDirName={localappdata}\Download Butler
DisableDirPage=yes
UsePreviousAppDir=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
MinVersion=10.0
UninstallDisplayName=Download Butler
OutputDir=..\..\installer-output
OutputBaseFilename=Download-Butler-Setup-{#AppVersion}-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
InfoAfterFile=after-install.txt
CloseApplications=no

[Files]
Source: "..\..\native-host\download_butler_host.py"; DestDir: "{app}\host"; Flags: ignoreversion
Source: "..\..\native-host\download_butler_host_v03.py"; DestDir: "{app}\host"; Flags: ignoreversion
Source: "..\..\extension\*"; DestDir: "{app}\extension"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\WINDOWS.md"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
Root: HKCU; Subkey: "Software\Google\Chrome\NativeMessagingHosts\com.downloadbutler.host"; ValueType: string; ValueName: ""; ValueData: "{app}\host\com.downloadbutler.host.json"; Flags: uninsdeletevalue uninsdeletekeyifempty
Root: HKCU; Subkey: "Software\Microsoft\Edge\NativeMessagingHosts\com.downloadbutler.host"; ValueType: string; ValueName: ""; ValueData: "{app}\host\com.downloadbutler.host.json"; Flags: uninsdeletevalue uninsdeletekeyifempty

[Run]
Filename: "{code:ChromeExecutable}"; Parameters: "chrome://extensions"; Description: "Open Chrome extension setup"; Flags: postinstall nowait skipifsilent; Check: ChromeAvailable
Filename: "{win}\explorer.exe"; Parameters: """{app}\extension"""; Description: "Open the installed extension folder"; Flags: postinstall nowait skipifsilent

[InstallDelete]
Type: files; Name: "{app}\host\download_butler_host.exe"

[UninstallDelete]
Type: files; Name: "{app}\host\download_butler_host.cmd"
Type: files; Name: "{app}\host\__pycache__\download_butler_host.*.pyc"
Type: dirifempty; Name: "{app}\host\__pycache__"
Type: files; Name: "{app}\host\com.downloadbutler.host.json"
Type: dirifempty; Name: "{app}\host"

[Code]
var
  PythonExe: String;

function ValidPython(Candidate: String): Boolean;
var
  ExitCode: Integer;
begin
  Result := False;
  if (Candidate = '') or not FileExists(Candidate) then Exit;
  { Ignore Store execution aliases; never launch an installer implicitly. }
  if Pos('\microsoft\windowsapps\', Lowercase(Candidate)) > 0 then Exit;
  if Exec(Candidate, '-E -s -c "import sys, tkinter; sys.exit(0 if sys.version_info >= (3, 12) else 1)"',
      '', SW_HIDE, ewWaitUntilTerminated, ExitCode) then
    Result := ExitCode = 0;
end;

function FindRegisteredPython(Root: Integer): String;
var
  Tags: TArrayOfString;
  I: Integer;
  Key, Candidate, Folder: String;
begin
  Result := '';
  if not RegGetSubkeyNames(Root, 'Software\Python\PythonCore', Tags) then Exit;
  for I := 0 to GetArrayLength(Tags) - 1 do
  begin
    Key := 'Software\Python\PythonCore\' + Tags[I] + '\InstallPath';
    Candidate := '';
    if not RegQueryStringValue(Root, Key, 'ExecutablePath', Candidate) then
      if RegQueryStringValue(Root, Key, '', Folder) then
        Candidate := AddBackslash(Folder) + 'python.exe';
    if ValidPython(Candidate) then
    begin
      Result := Candidate;
      Exit;
    end;
  end;
end;

function InitializeSetup: Boolean;
begin
  PythonExe := FindRegisteredPython(HKCU);
  if (PythonExe = '') and IsWin64 then PythonExe := FindRegisteredPython(HKLM64);
  if PythonExe = '' then PythonExe := FindRegisteredPython(HKLM32);
  if PythonExe = '' then
  begin
    PythonExe := FileSearch('python.exe', GetEnv('PATH'));
    if not ValidPython(PythonExe) then PythonExe := '';
  end;
  Result := PythonExe <> '';
  if not Result then
    SuppressibleMsgBox('Download Butler needs Python 3.12 or newer with Tcl/Tk installed.' + #13#10 +
      'Install Python from https://www.python.org/downloads/windows/ using the default options, then run Setup again.',
      mbError, MB_OK, IDOK)
  else
    Log('Using installed Python: ' + PythonExe);
end;

function ChromeExecutable(Param: String): String;
var
  Path: String;
begin
  Result := '';
  if RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe', '', Path) and FileExists(Path) then
    Result := Path
  else if RegQueryStringValue(HKLM32, 'Software\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe', '', Path) and FileExists(Path) then
    Result := Path
  else if IsWin64 and RegQueryStringValue(HKLM64, 'Software\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe', '', Path) and FileExists(Path) then
    Result := Path
  else if FileExists(ExpandConstant('{localappdata}\Google\Chrome\Application\chrome.exe')) then
    Result := ExpandConstant('{localappdata}\Google\Chrome\Application\chrome.exe')
  else if FileExists(ExpandConstant('{commonpf64}\Google\Chrome\Application\chrome.exe')) then
    Result := ExpandConstant('{commonpf64}\Google\Chrome\Application\chrome.exe')
  else if FileExists(ExpandConstant('{commonpf32}\Google\Chrome\Application\chrome.exe')) then
    Result := ExpandConstant('{commonpf32}\Google\Chrome\Application\chrome.exe');
end;

function ChromeAvailable: Boolean;
begin
  Result := ChromeExecutable('') <> '';
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  LauncherPath, ManifestPath, Json, Batch, Interpreter: String;
begin
  if CurStep = ssPostInstall then
  begin
    LauncherPath := ExpandConstant('{app}\host\download_butler_host.cmd');
    Interpreter := PythonExe;
    StringChangeEx(Interpreter, '%', '%%', True);
    Batch := '@echo off' + #13#10 + 'setlocal DisableDelayedExpansion' + #13#10 +
      'chcp 65001 >nul' + #13#10 + '"' + Interpreter + '" -E -s -B "%~dp0download_butler_host_v03.py"' + #13#10;
    if not SaveStringToFile(LauncherPath, UTF8Encode(Batch), False) then
      RaiseException('Could not create the Python native messaging launcher.');
    ManifestPath := ExpandConstant('{app}\host\com.downloadbutler.host.json');
    StringChangeEx(LauncherPath, '\', '\\', True);
    Json := '{"name":"com.downloadbutler.host",' +
      '"description":"Download Butler native helper",' +
      '"path":"' + LauncherPath + '","type":"stdio",' +
      '"allowed_origins":["chrome-extension://dgapakllfejieilepaagdcidcjempiml/"]}';
    if not SaveStringToFile(ManifestPath, UTF8Encode(Json), False) then
      RaiseException('Could not create the native messaging manifest.');
  end;
end;
