class_name BossPiece
extends HudPiece
## The boss's panel, top centre, while there is one.

var panel := BossPanel.new()
var title: Label
var bar: HudBar


func _init() -> void:
	super(&"boss", Vector2(960, 26))
	panel.position = Vector2(581, 26)
	panel.size = Vector2(758, 97)
	panel.visible = false
	add_child(panel)
	title = HudKit.label(28)
	title.position = Vector2(84, 10)
	title.size = Vector2(590, 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(title)
	bar = HudBar.make(panel, Rect2(28, 56, 702, 21), HudKit.BOSS)


## Another boss, or none.
func take(boss: Monster) -> void:
	panel.visible = boss != null
	if boss:
		bar.notch = float(boss.call("phase2_hp_frac"))
		bar.snap(boss.hp / maxf(boss.max_hp, 1.0))
		show_boss(boss)


func show_boss(boss: Monster) -> void:
	var called := String(boss.call("boss_display_name"))
	if title.text != called:
		title.text = called
	var frac := boss.hp / maxf(boss.max_hp, 1.0)
	bar.set_value(frac)
	panel.set_percent(ceili(clampf(frac, 0.0, 1.0) * 100.0))
	panel.modulate.a = 0.35 if boss.state == Monster.State.DEAD else 1.0


## The boss's panel; its name and bar are children.
class BossPanel extends Control:
	var _percent := 100

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_percent(p: int) -> void:
		if p != _percent:
			_percent = p
			queue_redraw()

	func _draw() -> void:
		HudKit.frame(self, &"panel", Rect2(Vector2.ZERO, size), 20.0)
		HudKit.picture(self, HudKit.BELL, Vector2(48, 30), 48.0)
		var words := HudKit.Words.new()
		words.add("%d%%" % _percent, Vector2(size.x - 32, 29), 22, HudKit.GOLD, 2, true)
		HudBar.paint_all(self, words)
		words.draw(self)
