# Walk Dusk Coast with the Pack 43 townsfolk in place. Waits its turn if another Godot is running.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
while (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue) {
    Write-Host 'Waiting for the other Godot session...'
    Start-Sleep -Seconds 5
}
& "$PSScriptRoot\Godot.ps1" --resolution 1920x1080 --disable-vsync res://region1/walk.tscn
exit $LASTEXITCODE
