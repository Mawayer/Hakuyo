class_name DeathCard
extends Control
## "You fell", over a dimmed field.

var _loss := 0
var lines: Array[String] = []  ## under it: how far a boss fell, and a tip

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c0d1a8c"))
	HudKit.title_card(self, "You fell", &"restart", "Rise again")
	if _loss > 0:
		HudKit.text(self, "%s EXP lost" % Game.exp_text(_loss), Vector2(960, 672), 26, HudKit.ROSE, 1, true, 7)
	for i in lines.size():
		HudKit.text(self, lines[i], Vector2(960, 726 + i * 40), 26, HudKit.PAPER, 1, false, 7, 1500.0)

## EXP the death took, in hundredths.
func set_loss(exp_c: int) -> void:
	if exp_c != _loss:
		_loss = exp_c
		queue_redraw()
