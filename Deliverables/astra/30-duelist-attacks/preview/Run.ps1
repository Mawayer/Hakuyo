# Use the shared Godot runner. Hold the existing team lock without writing to it.
$ErrorActionPreference = 'Stop'
$lockPath = 'C:\AI PROJECTS 2027\Hakuyo-wt\.godot.lock'
if (!(Test-Path -LiteralPath $lockPath)) { throw 'Existing Hakuyo lock file required on this PC.' }
$lock = $null
Push-Location -LiteralPath $PSScriptRoot
try {
    for ($i=0; $i -lt 600; $i++) {
        try { $lock = [IO.File]::Open($lockPath, 'Open', 'Read', 'None') } catch [IO.IOException] {}
        if ($lock -and !(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue)) { break }
        if ($lock) { $lock.Dispose(); $lock=$null }
        if (!$i) { Write-Host 'Waiting for the other Godot session to close.' }
        Start-Sleep -Seconds 2
    }
    if (!$lock) { throw 'The shared Godot lock is busy.' }
    $env:HAKUYO_GODOT_HELD = "$PID"
    $env:HAKUYO_GODOT_LOCK = $lockPath
    $env:TEMP = $env:TMP = $env:APPDATA = $env:LOCALAPPDATA = "$PSScriptRoot\cache"
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 --log-file cache/session.log @args
    $code = $LASTEXITCODE
} finally {
    if ($lock) { $lock.Dispose() }
    Pop-Location
}
exit $code
