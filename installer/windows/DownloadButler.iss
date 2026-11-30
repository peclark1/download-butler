#define AppVersion "0.9.1"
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
UninstallDisplayIcon={app}\host\download_butler_host.exe
OutputDir=..\..\installer-output
OutputBaseFilename=Download-Butler-Setup-{#AppVersion}-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
InfoAfterFile=after-install.txt
CloseApplications=no

[Files]
Source: "..\..\dist\download_butler_host.exe"; DestDir: "{app}\host"; Flags: ignoreversion
Source: "..\..\extension\*"; DestDir: "{app}\extension"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\WINDOWS.md"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
Root: HKCU; Subkey: "Software\Google\Chrome\NativeMessagingHosts\com.downloadbutler.host"; ValueType: string; ValueName: ""; ValueData: "{app}\host\com.downloadbutler.host.json"; Flags: uninsdeletevalue uninsdeletekeyifempty
Root: HKCU; Subkey: "Software\Microsoft\Edge\NativeMessagingHosts\com.downloadbutler.host"; ValueType: string; ValueName: ""; ValueData: "{app}\host\com.downloadbutler.host.json"; Flags: uninsdeletevalue uninsdeletekeyifempty

[Run]
Filename: "{code:ChromeExecutable}"; Parameters: "chrome://extensions"; Description: "Open Chrome extension setup"; Flags: postinstall nowait skipifsilent; Check: ChromeAvailable
Filename: "{win}\explorer.exe"; Parameters: """{app}\extension"""; Description: "Open the installed extension folder"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: files; Name: "{app}\host\com.downloadbutler.host.json"
Type: dirifempty; Name: "{app}\host"

[Code]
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
  ExePath, ManifestPath, Json: String;
begin
  if CurStep = ssPostInstall then
  begin
    ExePath := ExpandConstant('{app}\host\download_butler_host.exe');
    ManifestPath := ExpandConstant('{app}\host\com.downloadbutler.host.json');
    StringChangeEx(ExePath, '\', '\\', True);
    Json := '{"name":"com.downloadbutler.host",' +
      '"description":"Download Butler native helper",' +
      '"path":"' + ExePath + '","type":"stdio",' +
      '"allowed_origins":["chrome-extension://dgapakllfejieilepaagdcidcjempiml/"]}';
    if not SaveStringToFile(ManifestPath, UTF8Encode(Json), False) then
      RaiseException('Could not create the native messaging manifest.');
  end;
end;
