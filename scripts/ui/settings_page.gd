class_name SettingsPage
extends Control
## The pause card's settings. Each row: a name, a slider or a switch, and a line that says what it does.
## Game keeps the values (user://settings.cfg).

signal closed

const PANEL := Rect2(560, 536, 800, 346)  ## under the card's title
const LEFT := 610.0

var music: HSlider
var shake: HSlider
var fight_view: Button


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	music = HudKit.slider(380.0)
	music.position = Vector2(850, 562)
	music.value_changed.connect(func(v: float) -> void:
		Game.set_music_volume(v)
		queue_redraw())
	add_child(music)
	shake = HudKit.slider(380.0)
	shake.position = Vector2(850, 664)
	shake.value_changed.connect(func(v: float) -> void:
		Game.set_camera_shake(v)
		queue_redraw())
	add_child(shake)
	fight_view = HudKit.button("On", 130.0)
	fight_view.position = Vector2(PANEL.end.x - 50 - 130, 764)
	fight_view.pressed.connect(func() -> void:
		Game.set_fight_camera(not Game.fight_camera)
		_show_values())
	add_child(fight_view)
	var back := HudKit.button("Back", 280.0)
	back.position = Vector2(820, 894)
	back.pressed.connect(close)
	add_child(back)


func open() -> void:
	_show_values()
	visible = true


func _show_values() -> void:
	music.set_value_no_signal(Game.music_volume)
	shake.set_value_no_signal(Game.camera_shake)
	fight_view.text = "On" if Game.fight_camera else "Off"
	queue_redraw()


func close() -> void:
	visible = false
	closed.emit()


func _draw() -> void:
	HudKit.frame(self, &"panel", PANEL, 26.0)
	var y := music.position.y + music.size.y * 0.5
	HudKit.text(self, "Music", Vector2(LEFT, y), 28, HudKit.PAPER, 0, true)
	HudKit.text(self, "%d%%" % roundi(Game.music_volume * 100.0), Vector2(PANEL.end.x - 50, y), 28, HudKit.GOLD, 2, true)
	HudKit.text(self, "How loud the music is. The sounds of a fight stay as they are.", Vector2(LEFT, y + 48), 21, HudKit.MUTED)
	y = shake.position.y + shake.size.y * 0.5
	HudKit.text(self, "Camera shake", Vector2(LEFT, y), 28, HudKit.PAPER, 0, true)
	HudKit.text(self, "%d%%" % roundi(Game.camera_shake * 100.0), Vector2(PANEL.end.x - 50, y), 28, HudKit.GOLD, 2, true)
	HudKit.text(self, "How far a hit moves and zooms the camera. At 0% it stays still.", Vector2(LEFT, y + 48), 21, HudKit.MUTED)
	y = fight_view.position.y + fight_view.size.y * 0.5
	HudKit.text(self, "Step back in fights", Vector2(LEFT, y), 28, HudKit.PAPER, 0, true)
	HudKit.text(self, "Over the shoulder, a fight moves the camera back and to the side.", Vector2(LEFT, y + 48), 21, HudKit.MUTED)
