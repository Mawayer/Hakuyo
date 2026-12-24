class_name LoadingCard
extends CanvasLayer
## A dark card with the name of the place, over a scene that is still being made. queue_free() lifts it.


func _init(title: String) -> void:
	layer = 50
	var cover := ColorRect.new()
	cover.color = Color("112934")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.draw.connect(func() -> void: HudKit.text(cover, title, Vector2(960, 540), 44, HudKit.PAPER, 1, true))
	add_child(cover)
