$ErrorActionPreference = 'Stop'
$hostName = 'com.downloadbutler.host'
$extensionId = 'dgapakllfejieilepaagdcidcjempiml'
$source = Join-Path $PSScriptRoot 'download_butler_host.exe'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
    throw 'Missing download_butler_host.exe. Extract the Windows package or build it first.'
}
$folder = Join-Path $env:LOCALAPPDATA 'Download Butler\host'
New-Item -ItemType Directory -Force -Path $folder | Out-Null
$exe = Join-Path $folder 'download_butler_host.exe'
Copy-Item -LiteralPath $source -Destination $exe -Force
$manifest = Join-Path $folder "$hostName.json"
$data = @{
    name = $hostName
    description = 'Download Butler native helper'
    path = $exe
    type = 'stdio'
    allowed_origins = @("chrome-extension://$extensionId/")
}
[IO.File]::WriteAllText($manifest, ($data | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
foreach ($browser in @('Google\Chrome', 'Microsoft\Edge')) {
    $key = "HKCU:\Software\$browser\NativeMessagingHosts\$hostName"
    if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
    Set-Item -Path $key -Value $manifest
    Write-Host "Registered $key"
}
Write-Host 'Installed native helper. Load the extension folder at chrome://extensions.'
Write-Host 'Disable Ask where to save each file in Chrome and check the Download Butler popup.'
