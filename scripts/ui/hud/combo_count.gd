class_name ComboCount
extends Control
## The hits of the running combo, at the left: pops with each one, fades when the combo ends.

var count := 0
var _pop := 0.0
var _fade := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func set_count(n: int) -> void:
	if n >= 2:
		count = n
		_pop = 1.0
		_fade = 1.0
		queue_redraw()
	elif _fade > 0.0:
		_fade = minf(_fade, 0.999)  # let go: tick() takes it out

func tick(dt: float) -> void:
	if _fade <= 0.0:
		return
	if _fade < 1.0:
		_fade = maxf(_fade - dt * 4.0, 0.0)
	_pop = maxf(_pop - dt * 5.0, 0.0)
	visible = _fade > 0.0
	modulate.a = _fade
	scale = Vector2.ONE * (1.0 + 0.3 * _pop * _pop)

func _draw() -> void:
	HudKit.text(self, str(count), Vector2.ZERO, 64, HudKit.GOLD, 2, true, 12)
	HudKit.text(self, "HITS", Vector2(13, 16), 25, HudKit.PAPER, 0, true, 8)
