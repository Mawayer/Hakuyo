# Run Godot on this pack's own stage, through the shared one-at-a-time lock. Usage: .\Godot.ps1 <godot arguments>
$ErrorActionPreference = 'Stop'
$env:APPDATA = Join-Path $PSScriptRoot 'qa'
$env:LOCALAPPDATA = $env:APPDATA
$env:TEMP = $env:APPDATA
$env:TMP = $env:APPDATA
$env:USERPROFILE = $env:APPDATA
$env:HAKUYO_GODOT_WAIT = '1200'
& "$PSScriptRoot\stage\tools\godot.ps1" --log-file "$PSScriptRoot\qa\godot.log" @args
exit $LASTEXITCODE
