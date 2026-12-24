class_name HudReticle
extends Control
## The over-the-shoulder crosshair: a dot and a faint ring that opens while attacking or blocking.

var _spread := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_busy(busy: bool, dt: float) -> void:
	var next := move_toward(_spread, 1.0 if busy else 0.0, dt * 8.0)
	if next != _spread:
		_spread = next
		queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 4.0, Color(HudKit.DARK, 0.6))
	draw_circle(Vector2.ZERO, 2.5, HudKit.PAPER)
	var r := 11.0 + 4.0 * _spread
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(HudKit.DARK, 0.35), 3.5, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(HudKit.PAPER, 0.6), 1.5, true)
