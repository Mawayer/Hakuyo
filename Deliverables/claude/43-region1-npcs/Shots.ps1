# QA pictures: every townsperson in both cameras -> shots/<id>-iso.png, <id>-ots.png. Extra arguments pass through.
Set-Location $PSScriptRoot
& .\Godot.ps1 --resolution 1920x1080 --disable-vsync res://region1/walk.tscn '--' --npc-shots @args
