class_name HeroPiece
extends HudPiece
## The hero's panel, top left: portrait, class, level, HP and the Guardian's guard.

const ROLES := ["", "Wanderer", "Guardian", "Duelist"]
const LOW_HP := 0.25  ## the HP bar's rim beats from here down

var frame := Frame.new()
var hp: HudBar
var guard: HudBar


func _init() -> void:
	super(&"hero", Vector2(48, 33))
	add_child(frame)
	hp = HudBar.make(frame, Rect2(100, 52, 330, 28), HudKit.HP, "HP")
	guard = HudBar.make(frame, Rect2(100, 90, 330, 18), HudKit.GUARD, "Guard")
	guard.lingers = false


func tick(now: Now, dt: float) -> void:
	var hero := now.hero
	if hero:
		hp.set_value(hero.hp / hero.max_hp)
		hp.set_readout("%d / %d" % [ceili(hero.hp), ceili(hero.max_hp)])
		hp.urgent = not now.dead and hero.hp / hero.max_hp <= LOW_HP
		var shield := hero.has_shield_equipped()  # no shield, no block (D103)
		if guard.visible != shield:
			guard.visible = shield
			frame.queue_redraw()
		frame.set_state(ROLES[hero.role], hero.weapon_awakened and hero.role != Hero.Role.FISTS, shield, now.level)
		if shield:
			var left := hero.guard_meter / maxf(hero.guard_max, 0.01)
			guard.set_value(left)
			guard.set_readout("%d%%" % roundi(left * 100.0))
			guard.set_broken(hero.guard_broken, Game.tuning.guard_reblock_frac)
	hp.tick(dt)
	guard.tick(dt)


## Where the next piece under it may begin.
func bottom() -> float:
	return maxf(frame.position.y + frame.size.y, Frame.TAG_BOTTOM) + 12.0


## The hero's leather panel: portrait, class and an awakened weapon. The bars sit on it.
class Frame extends Control:
	const SHORT := 100.0
	const TALL := 126.0  ## with the guard bar
	const TAG_AT := Vector2(22, 121)  ## the level, under the portrait
	const TAG_BOTTOM := 168.0  ## on screen
	var _role := "Wanderer"
	var _level := 1
	var _awakened := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(76, 33)
		size = Vector2(455, SHORT)

	## True when the height or the text changed.
	func set_state(role: String, awakened: bool, guard: bool, level: int) -> bool:
		var tall := TALL if guard else SHORT
		if role == _role and awakened == _awakened and size.y == tall and level == _level:
			return false
		_level = level
		_role = role
		_awakened = awakened
		size.y = tall
		queue_redraw()
		return true

	func _draw() -> void:
		HudKit.frame(self, &"panel", Rect2(Vector2.ZERO, size), 22.0)
		HudKit.picture(self, HudKit.PORTRAIT, Vector2(21, 63), 138.0)
		var words := HudKit.Words.new()
		words.add(_role, Vector2(100, 26), 27, HudKit.PAPER, 0, true)
		if _awakened:
			var x := 431.0 - HudKit.width("Awakened", 19, true)
			HudKit.picture(self, HudKit.GEM, Vector2(x - 14, 26), 20.0)
			words.add("Awakened", Vector2(431, 26), 19, HudKit.GOLD, 2, true)
		HudBar.paint_all(self, words)
		HudKit.tag(self, TAG_AT, 80.0, "Lv. %d" % _level, HudKit.GOLD, 18, words)
		words.draw(self)
