<#
.SYNOPSIS
  Run the tests in the worktree this script lives in. Exit code 0 = all checks passed.

  -Quick: headless only (no window, the mouse is never touched), well under 2 minutes: the model
  budget, moves.res against config/hero_moves/*.cfg, the class checks, the core checks and the story of Region 1. Run it after
  every change. Without it, the windowed --view-check runs too: run that before a merge.

  Godot is found from $env:GODOT_PATH, then the path the .bat files use, then "godot" on PATH.
  The assets are imported first when .godot/ is missing or any asset's cache is missing (about a minute).
  The run also fails when Godot logs a script parse error or a failed resource load, even if it exits 0.
  The full run's --view-check opens a game window; don't touch it until it closes.

.EXAMPLE
  .\tools\run_autotest.ps1
  .\tools\run_autotest.ps1 -Quick
  .\tools\run_autotest.ps1 -ExtraArgs '--resolution','1920x1080'
#>
param(
    # Headless checks only.
    [switch]$Quick,
    # Godot options placed before "--" (for example --resolution 1920x1080).
    [string[]]$ExtraArgs = @()
)

# Godot writes warnings to stderr; with 'Stop', a 2>&1 run would end on the first one. The exit code decides.
$ErrorActionPreference = 'Continue'
$project = Split-Path $PSScriptRoot -Parent

. (Join-Path $PSScriptRoot 'godot_lock.ps1')
$godot = Get-GodotPath
if (-not $godot) {
    Write-Error 'Godot 4.8 not found. Set $env:GODOT_PATH to the Godot console .exe.'
    exit 2
}

# The import cache is stale when .godot/ is missing, or any asset's cached copy is missing
# (for example after pulling a PR that adds models or sounds). A stale cache makes the game
# fall back to placeholder capsules and break scripts that preload art, so import first.
# True when the folder, or one above it up to the project, has a .gdignore: Godot never imports it
# (for example a deliverable's own preview project).
function Test-GodotIgnored {
    param($Dir, [string]$Root)
    $d = $Dir
    while ($d -and $d.FullName.Length -ge $Root.Length) { if (Test-Path (Join-Path $d.FullName '.gdignore')) { return $true }; $d = $d.Parent }
    return $false
}

function Test-ImportCurrent {
    param([string]$Root)
    if (-not (Test-Path (Join-Path $Root '.godot'))) { return 'no .godot cache' }
    $skip = '[\\/](\.godot|\.git|assets[\\/]_scratch|assets[\\/]_rejected)[\\/]'
    $imports = Get-ChildItem -Path $Root -Recurse -Filter '*.import' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch $skip }
    foreach ($f in $imports) {
        if (Test-GodotIgnored -Dir $f.Directory -Root $Root) { continue }
        $m = Select-String -Path $f.FullName -Pattern '^path="res://(.godot/imported/[^"]+)"' | Select-Object -First 1
        if ($m -and -not (Test-Path (Join-Path $Root $m.Matches[0].Groups[1].Value))) {
            return "missing cache for $($f.Name)"
        }
    }
    $sources = Get-ChildItem -Path $Root -Recurse -File -Include '*.glb', '*.png', '*.wav', '*.ogg', '*.jpg' -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch $skip -and -not (Test-Path ($_.FullName + '.import')) -and -not (Test-Path (Join-Path $_.DirectoryName '.gdignore')) }
    foreach ($s in $sources) {
        if (-not (Test-GodotIgnored -Dir $s.Directory -Root $Root)) { return "no .import for $($s.Name)" }
    }
    return $null
}

# One Godot at a time: held until the last pass ends.
try { $lock = Enter-GodotLock -Project $project -What 'run_autotest.ps1' }
catch { Write-Host "[autotest] FAIL: $_"; exit 6 }
try {
Update-SeededImport -Godot $godot -Project $project
$stale = Test-ImportCurrent -Root $project
if ($stale) {
    Write-Host "[autotest] Import cache is stale ($stale): importing assets..."
    & $godot --headless --path $project --import | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Host "[autotest] Import exited with code $LASTEXITCODE (continuing)." }
    $stale = Test-ImportCurrent -Root $project
    if ($stale) { Write-Host "[autotest] FAIL: still stale after import ($stale)."; exit 3 }
}

# Fastest first, all headless but the last: model budget, moves.res, the clip bakes, the arena's classes
# (--class-check) and engine rules (--core-check), then, without -Quick, the windowed --view-check.
# A script that fails to load leaves the game running: --quit-after ends it, and a check pass must
# print its closing "checks N failed 0" line. Godot exits 0 even when a script
# fails to parse or a resource fails to load, so the output is scanned too: those lines fail the run.
function Invoke-Pass {
    param([string]$Label, [string[]]$GodotArgs, [string]$MustPrint = '')
    Write-Host "[autotest] $Label pass: $godot --path $project $GodotArgs"
    # If Godot fails to start, $LASTEXITCODE keeps its old value: preset it to a failure.
    $global:LASTEXITCODE = 1
    $bad = New-Object System.Collections.Generic.List[string]
    $done = $MustPrint -eq ''
    & $godot --path $project @GodotArgs 2>&1 | ForEach-Object {
        $line = "$_"
        Write-Host $line
        if ($line -match 'SCRIPT ERROR|\[bake\] STALE|\[clips\] .*STALE, run|Parse Error|Failed to load|Failed loading resource|Cannot open file|No vertices were added|\[06\] FAIL|\[core\] FAIL|\[boss\] FAIL|\[shiori\] FAIL|\[view\] FAIL|\[StoryCheck\] FAILED|\[GateCheck\] FAILED|\[(StoryWorld|StoryLog|SideQuests|LowWater|CaveTales|Roadside)\]') { $bad.Add($line) }
        if (-not $done -and $line -match $MustPrint) { $done = $true }
    }
    $code = $LASTEXITCODE
    if ($code -eq 0 -and $bad.Count -gt 0) {
        Write-Host "[autotest] FAIL: Godot exited 0 but logged $($bad.Count) error line(s):"
        $bad | Select-Object -First 15 | ForEach-Object { Write-Host "  $_" }
        $code = 4
    }
    if ($code -eq 0 -and -not $done) {
        Write-Host "[autotest] FAIL: the $Label pass never finished its checks."
        $code = 5
    }
    return $code
}

$passes = [ordered]@{
    models = @('--headless', '--fixed-fps', '60', '--quit-after', '600', '-s', 'tools/perf/model_report.gd')
    moves  = @('--headless', '--fixed-fps', '60', '--quit-after', '3600', '--', '--bake-moves', '--check-only')
    clips  = @('--headless', '--fixed-fps', '60', '--quit-after', '3600', '--', '--bake-clips', '--check-only')
    class  = @('--headless', '--fixed-fps', '60', '--quit-after', '72000', '--', '--class-check')
    core   = @('--headless', '--fixed-fps', '60', '--quit-after', '36000', '--', '--core-check')
    boss   = @('--headless', '--fixed-fps', '60', '--quit-after', '18000', '--', '--boss-check')
    shiori = @('--headless', '--fixed-fps', '60', '--quit-after', '18000', '--', '--shiori-check')
    story  = @('--headless', '--fixed-fps', '60', '--quit-after', '72000', 'res://scenes/dusk_coast.tscn', '--', '--story-check')
    gate   = @('--headless', '--fixed-fps', '60', '--quit-after', '36000', 'res://scenes/sea_gate.tscn', '--', '--gate-check')
}
if (-not $Quick) { $passes['view'] = $ExtraArgs + @('--quit-after', '36000', '--', '--view-check') }
$closing = @{ models = 'model\(s\) over budget'; moves = '\[bake\] check: .* matches the config'; clips = '\[clips\] check: \d+ libraries, 0 stale'; class = '\[06\] checks \d+ failed 0'; core = '\[core\] checks \d+ failed 0'; boss = '\[boss\] checks \d+ failed 0'; shiori = '\[shiori\] checks \d+ failed 0'; story = '\[StoryCheck\] \d+ passed, 0 failed'; gate = '\[GateCheck\] \d+ passed, 0 failed'; view = '\[view\] checks \d+ failed 0' }
$code = 0
foreach ($label in $passes.Keys) {
    $passCode = Invoke-Pass -Label $label -GodotArgs $passes[$label] -MustPrint "$($closing[$label])"
    if ($code -eq 0) { $code = $passCode }
}
if ($code -eq 0) { Write-Host '[autotest] PASS: all checks passed.' }
else { Write-Host "[autotest] FAIL: exit code $code. Read the output above." }
exit $code
}
finally { Exit-GodotLock $lock }
