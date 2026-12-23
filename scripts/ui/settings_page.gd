class_name SettingsPage
extends Control
## The pause card's settings. Each row: a name, a slider and its value, and a line that says what it does.
## Game keeps the values (user://settings.cfg).

signal closed

const PANEL := Rect2(560, 654, 800, 146)
const LEFT := 610.0

var shake: HSlider


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	shake = HudKit.slider(380.0)
	shake.position = Vector2(850, 684)
	shake.value_changed.connect(func(v: float) -> void:
		Game.set_camera_shake(v)
		queue_redraw())
	add_child(shake)
	var back := HudKit.button("Back", 280.0)
	back.position = Vector2(820, 812)
	back.pressed.connect(close)
	add_child(back)


func open() -> void:
	shake.set_value_no_signal(Game.camera_shake)
	visible = true
	queue_redraw()


func close() -> void:
	visible = false
	closed.emit()


func _draw() -> void:
	HudKit.frame(self, &"panel", PANEL, 26.0)
	var y := shake.position.y + shake.size.y * 0.5
	HudKit.text(self, "Camera shake", Vector2(LEFT, y), 28, HudKit.PAPER, 0, true)
	HudKit.text(self, "%d%%" % roundi(Game.camera_shake * 100.0), Vector2(PANEL.end.x - 50, y), 28, HudKit.GOLD, 2, true)
	HudKit.text(self, "How far a hit moves and zooms the camera. At 0% it stays still.", Vector2(LEFT, y + 52), 21, HudKit.MUTED)
