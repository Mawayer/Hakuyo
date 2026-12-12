extends Node
## Global game services (autoload "Game").
## Step 1: command-line screenshot, F11 fullscreen, F12 screenshot.
## Later steps add pause, restart, debug keys, quality and benchmark here.

const SCREENSHOT_DIR := "user://screenshots"

var _cli_screenshot_path := ""
var _cli_screenshot_delay := 1.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			_cli_screenshot_path = arg.get_slice("=", 1)
		elif arg.begins_with("--screenshot-delay="):
			_cli_screenshot_delay = float(arg.get_slice("=", 1))
	if _cli_screenshot_path != "":
		_take_cli_screenshot.call_deferred()


func _take_cli_screenshot() -> void:
	await get_tree().create_timer(_cli_screenshot_delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var err := save_screenshot(_cli_screenshot_path)
	print("[Game] CLI screenshot -> %s (err %d)" % [_cli_screenshot_path, err])
	get_tree().quit(0 if err == OK else 1)


func save_screenshot(path: String = "") -> Error:
	var img := get_viewport().get_texture().get_image()
	if path == "":
		DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		path = "%s/shot_%s.png" % [SCREENSHOT_DIR, stamp]
	var err := img.save_png(path)
	if err == OK:
		print("[Game] Screenshot saved: %s" % ProjectSettings.globalize_path(path))
	return err


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F11:
			_toggle_fullscreen()
		KEY_F12:
			save_screenshot()


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
