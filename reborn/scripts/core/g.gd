extends Node
## The game's shared state (autoload "G"): who is where, what the hero has, settings and the save.

signal note(text: String, colour: Color)
signal banner(title: String, line: String, colour: Color)
signal chat(who: String, text: String, colour: Color)

var world: World
var hero: Node3D
var cam: Node3D
var hud: Control
var game: Node
var args := {}
var automated := false


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	automated = args.has("shots") or args.has("check") or args.has("film") or args.has("sheet") or args.has("bench")
