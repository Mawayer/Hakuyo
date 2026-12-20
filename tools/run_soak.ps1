<#
.SYNOPSIS
  Standalone long-run stability check: headless autopilot soak + seeded random-input monkey
  across Wanderer, Guardian and Duelist (god mode on). Separate from quick_check.ps1 and CI.
  Runs through tools/godot.ps1 so the one-Godot lock and seeded import cache are respected.

.EXAMPLE
  .\tools\run_soak.ps1
  .\tools\run_soak.ps1 -SoakSeconds 300 -MonkeySeconds 120
#>
param(
    [int]$SoakSeconds = 90,
    [int]$MonkeySeconds = 60,
    [int]$QuitAfter = 36000
)

$ErrorActionPreference = 'Continue'
$godotRunner = Join-Path $PSScriptRoot 'godot.ps1'
if (-not (Test-Path $godotRunner)) {
    Write-Host '[soak] FAIL: tools/godot.ps1 not found.'
    exit 2
}

# A fresh worktree has no import cache, and godot.ps1 does not import: without this the run logs
# dozens of SCRIPT ERRORs for missing assets. --import is quick when the cache is already current.
Write-Host '[soak] Importing assets (quick when the cache is current)...'
& $godotRunner --headless --import | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "[soak] Import exited with code $($LASTEXITCODE) (continuing)." }

Write-Host "[soak] Running headless soak (${SoakSeconds}s autopilot + ${MonkeySeconds}s monkey, god mode on)..."
$bad = New-Object System.Collections.Generic.List[string]
$done = $false
$global:LASTEXITCODE = 1

& $godotRunner --headless --fixed-fps 60 --quit-after "$QuitAfter" -s tools/soak_check.gd '--' "--soak-seconds=$SoakSeconds" "--monkey-seconds=$MonkeySeconds" 2>&1 | ForEach-Object {
    $line = "$_"
    Write-Host $line
    if ($line -match 'SCRIPT ERROR|Parse Error|Failed to load|Failed loading resource|Cannot open file|\[soak\] FAIL') {
        $bad.Add($line)
    }
    if (-not $done -and $line -match '\[soak\] checks \d+ failed 0') {
        $done = $true
    }
}

$code = $LASTEXITCODE
if ($code -eq 0 -and $bad.Count -gt 0) {
    Write-Host "[soak] FAIL: Godot exited 0 but logged $($bad.Count) error line(s):"
    $bad | Select-Object -First 15 | ForEach-Object { Write-Host "  $_" }
    $code = 4
}
if ($code -eq 0 -and -not $done) {
    Write-Host '[soak] FAIL: soak_check.gd never printed its closing pass line.'
    $code = 5
}
if ($code -eq 0) {
    Write-Host '[soak] PASS: all stability checks passed.'
} else {
    Write-Host "[soak] FAIL: exit code $code."
}
exit $code
