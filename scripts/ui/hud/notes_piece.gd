class_name NotesPiece
extends HudPiece
## Short lines at the top centre: a note for a moment, and the weapon waking.

const Y := 104.0
const Y_BOSS := 160.0  ## under the boss panel

var note: Label
var awaken: Label
var _note_t := 0.0
var _awaken_t := 0.0


func _init() -> void:
	super(&"notes", Vector2(960, Y))
	note = _line(Y, 26, HudKit.PAPER)
	awaken = _line(Y + 38.0, 36, HudKit.GOLD)
	bounds = func() -> Rect2: return Rect2(560, note.position.y, 800, 88) if _note_t > 0.0 or _awaken_t > 0.0 else Rect2()


func _line(y: float, font_size: int, color: Color) -> Label:
	var l := HudKit.label(font_size, color, 9)
	l.position = Vector2(0, y)
	l.size = Vector2(1920, font_size + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	add_child(l)
	return l


func say(text: String, secs := 2.0) -> void:
	note.text = text
	_note_t = secs


func woke(awakened: bool) -> void:
	_awaken_t = 2.6 if awakened else 0.0
	if awakened:
		awaken.text = "Weapon awakened   +15% ATK"
	else:
		awaken.modulate.a = 0.0


func tick(delta: float, boss_up: bool) -> void:
	if _note_t > 0.0:
		_note_t = maxf(_note_t - delta, 0.0)
		note.modulate.a = clampf(_note_t / 0.4, 0.0, 1.0)
	if _awaken_t > 0.0:
		_awaken_t = maxf(_awaken_t - delta, 0.0)
		awaken.modulate.a = clampf(_awaken_t / 0.5, 0.0, 1.0)
	note.position.y = Y_BOSS if boss_up else Y
	awaken.position.y = note.position.y + 38.0
