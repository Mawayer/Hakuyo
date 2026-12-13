<#
.SYNOPSIS
  Run the game's --autotest in the worktree this script lives in. Exit code 0 = all checks passed.

  Godot is found from $env:GODOT_PATH, then the path the .bat files use, then "godot" on PATH.
  A fresh worktree has no .godot/ cache, so the assets are imported first (about a minute).
  The autotest opens a game window; don't touch it until it closes.

.EXAMPLE
  .\tools\run_autotest.ps1
  .\tools\run_autotest.ps1 -ExtraArgs '--resolution','1920x1080'
#>
param(
    # Godot options placed before "--" (for example --resolution 1920x1080).
    [string[]]$ExtraArgs = @()
)

# Godot writes warnings to stderr; with 'Stop', a 2>&1 run would end on the first one. The exit code decides.
$ErrorActionPreference = 'Continue'
$project = Split-Path $PSScriptRoot -Parent

$candidates = @(
    $env:GODOT_PATH,
    'C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe'
) | Where-Object { $_ -and (Test-Path $_ -PathType Leaf) }
$godot = $candidates | Select-Object -First 1
if (-not $godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { $godot = $cmd.Source }
}
if (-not $godot) {
    Write-Error 'Godot 4.8 not found. Set $env:GODOT_PATH to the Godot console .exe.'
    exit 2
}

if (-not (Test-Path (Join-Path $project '.godot'))) {
    Write-Host '[autotest] First run in this worktree: importing assets...'
    & $godot --headless --path $project --import
    if ($LASTEXITCODE -ne 0) { Write-Host "[autotest] Import exited with code $LASTEXITCODE (continuing)." }
}

Write-Host "[autotest] $godot --path $project $ExtraArgs -- --autotest"
# If Godot fails to start, $LASTEXITCODE keeps its old value: preset it to a failure.
$global:LASTEXITCODE = 1
& $godot --path $project @ExtraArgs -- --autotest
$code = $LASTEXITCODE

if ($code -eq 0) { Write-Host '[autotest] PASS: all checks passed.' }
else { Write-Host "[autotest] FAIL: Godot exited with code $code. Read the output above." }
exit $code
