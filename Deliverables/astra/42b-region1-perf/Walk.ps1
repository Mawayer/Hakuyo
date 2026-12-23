# Run in the isolated, already imported Pack 42b performance snapshot.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$env:APPDATA = Join-Path $PSScriptRoot 'qa'
$env:LOCALAPPDATA = $env:APPDATA
$env:TEMP = $env:APPDATA
$env:TMP = $env:APPDATA
$env:USERPROFILE = $env:APPDATA
$env:HAKUYO_GODOT_WAIT = '1200'
while (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) {
    Write-Host 'Waiting for the other Godot session...'
    Start-Sleep -Seconds 5
}
& "$PSScriptRoot\stage\tools\godot.ps1" --log-file "$PSScriptRoot\qa\walk.log" --resolution 1920x1080 --disable-vsync res://region1/walk.tscn
exit $LASTEXITCODE

