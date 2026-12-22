param([ValidateSet('play','check','capture','import')][string]$Mode = 'play')
$ErrorActionPreference = 'Stop'
$env:HAKUYO_GODOT_WAIT = '210'
$cacheDir = Join-Path $PSScriptRoot 'qa'
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
$env:APPDATA = $cacheDir
$env:LOCALAPPDATA = $cacheDir
$env:USERPROFILE = $cacheDir
$env:TMP = $cacheDir
$env:TEMP = $cacheDir
$wrapper = Join-Path $PSScriptRoot 'stage\tools\godot.ps1'
$log = Join-Path $cacheDir 'engine.log'
$projectCache = Join-Path $PSScriptRoot 'stage\.godot\imported'
function Invoke-HudPreview {
    & $wrapper --log-file $log @args
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ((Test-Path -LiteralPath $log) -and (Select-String -Path $log -Pattern '^(SCRIPT )?ERROR:' -Quiet)) {
        throw "Godot reported an error. See $log"
    }
}
if ($Mode -eq 'import' -or -not (Test-Path -LiteralPath $projectCache)) {
    Invoke-HudPreview --headless --import
}
switch ($Mode) {
    'play' { Invoke-HudPreview --resolution 1280x720 }
    'check' {
        Invoke-HudPreview --headless --quit-after 120 '--' --checks
        if (-not (Select-String -Path $log -Pattern 'HUD 38 behavioral checks PASS' -Quiet)) { throw 'Did not receive the test completion marker.' }
    }
    'capture' {
        Invoke-HudPreview --resolution 640x360 --position '4500,3100' --audio-driver Dummy --quit-after 180 '--' --capture
        if (@(Select-String -Path $log -Pattern '^Captured ').Count -ne 11) { throw 'Incomplete set of stills.' }
    }
}
