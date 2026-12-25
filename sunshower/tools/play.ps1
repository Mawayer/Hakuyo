<#
.SYNOPSIS
  Plays Sunshower (the sunshower/ project), one Godot at a time like everything else here (tools/godot_lock.ps1).
  run_sunshower.bat calls this. Options for the game go after '--'.
#>
# No param() block on purpose: every argument goes to Godot.
$project = Split-Path $PSScriptRoot -Parent
$repo = Split-Path $project -Parent
. (Join-Path $repo 'tools\godot_lock.ps1')
$godot = Get-GodotPath
if (-not $godot) {
    Write-Host '[sunshower] Godot 4.8 not found. Set GODOT_PATH at the top of run_sunshower.bat.'
    exit 2
}
# a new copy, or one that was updated, needs its pictures and models prepared once
$stamp = Join-Path $project '.godot\sunshower_ready.txt'
$now = (& git -C $repo rev-parse 'HEAD:sunshower' 2>$null | Out-String).Trim()
$was = if (Test-Path $stamp) { (Get-Content $stamp -Raw).Trim() } else { '' }
try { $lock = Enter-GodotLock -Project $project -What "sunshower $args" }
catch { Write-Host "[sunshower] $_"; exit 6 }
$code = 1
try {
    if (-not $was -or $was -ne $now) {
        Write-Host '[sunshower] Preparing the game (only the first time, and after an update). This can take a minute...'
        & $godot --path $project --headless --import | Out-Null
        if ($LASTEXITCODE -eq 0) { Set-Content -Path $stamp -Value $now -Encoding ascii }
    }
    $global:LASTEXITCODE = 1
    & $godot --path $project @args | Write-Output
    $code = $LASTEXITCODE
}
finally { Exit-GodotLock $lock }
exit $code
