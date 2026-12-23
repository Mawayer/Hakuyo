# Paired FPS test on the whole road, no FPS cap: each 4.2 m is walked with 42b's people, with nobody, and with Pack 43, back to back.
# .\Bench.ps1  Low -> qa/ab-low.csv      .\Bench.ps1 --high  High -> qa/ab-high.csv      then: python source/measure.py
Set-Location $PSScriptRoot
& .\Godot.ps1 --resolution 1920x1080 --disable-vsync res://region1/walk.tscn '--' --uncap --ab @args
