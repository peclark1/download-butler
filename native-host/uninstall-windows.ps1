$ErrorActionPreference = 'Stop'
$hostName = 'com.downloadbutler.host'
$folder = Join-Path $env:LOCALAPPDATA 'Download Butler\host'
$manifest = Join-Path $folder "$hostName.json"
foreach ($browser in @('Google\Chrome', 'Microsoft\Edge')) {
    $key = "HKCU:\Software\$browser\NativeMessagingHosts\$hostName"
    if ((Test-Path -LiteralPath $key) -and ((Get-Item -LiteralPath $key).GetValue('') -eq $manifest)) {
        Remove-Item -LiteralPath $key
    }
}
foreach ($name in @('download_butler_host.exe', "$hostName.json")) {
    $path = Join-Path $folder $name
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
}
Write-Host 'Native helper uninstalled. Download state and files have been preserved.'
