class_name PotionSlot
extends Control
## The potion the G key would drink now, left of the skill bar: how many are left and the wait
## after one. Grey when the bag has none. Its count and key share one text size: a size is a draw call.

const WIDE := 104.0
const TILE := 76.0
const GAP := 14.0  ## from the belt's gem

## What is drawn now; the tests read these.
var id := &""
var count := 0
var cd_left := 0.0
var pinned := false
var key_text := ""
var _flash := 0.0
var _drawn := []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(WIDE, SkillBar.BELT.y)


func tick(hero: Hero, belt: Rect2, dt: float) -> void:
	position = Vector2(belt.position.x - GAP - WIDE, belt.position.y)
	var b := Game.bag()
	id = b.pick_potion(hero.max_hp - hero.hp, hero.max_hp)
	count = b.count(id) if id != &"" else 0
	pinned = id != &"" and id == b.potion_pin
	_flash = 1.0 if cd_left > 0.0 and hero.potion_cd <= 0.0 else maxf(_flash - dt / 0.35, 0.0)
	cd_left = hero.potion_cd
	key_text = Controls.key_label(&"use_potion")
	var state := [id, count, pinned, key_text, ceili(cd_left * 10.0), roundi(_flash * 12.0), Input.is_action_pressed(&"use_potion")]
	if state != _drawn:
		_drawn = state
		queue_redraw()


func _draw() -> void:
	HudKit.frame(self, &"strap", Rect2(Vector2.ZERO, size), 20.0)
	var r := Rect2((WIDE - TILE) * 0.5, 20.0, TILE, TILE)
	InventoryPage.draw_slot(self, r.grow(5.0))
	var give := 4.0 if not _drawn.is_empty() and _drawn[6] else 0.0
	InventoryPage.draw_item(self, id if id != &"" else &"pot_hp_small", r.grow(7.0 - give),
			Color(0.42, 0.4, 0.48, 0.7) if count == 0 else (Color(0.85, 0.83, 0.9) if cd_left > 0.0 else Color.WHITE))
	var words := HudKit.Words.new()
	if _flash > 0.0:
		draw_rect(r.grow(-2.0), Color(HudKit.PAPER, 0.5 * _flash))
	if cd_left > 0.0:
		SkillBar.draw_sweep(self, r, cd_left / float(DataDB.table(&"items").potion_cooldown), Color("0b0c1758"))
		words.add(SkillBar.seconds_text(cd_left), r.get_center() - Vector2(0, 6), 25, HudKit.PAPER, 1, true, 8)
	words.add(str(count), Vector2(r.end.x - 5.0, r.position.y + 14.0), 18, HudKit.PAPER if count > 0 else HudKit.ROSE, 2, true, 8)
	HudKit.keycap(self, Vector2(WIDE * 0.5, SkillBar.TOP - SkillBar.BELT.x + SkillBar.TILE + 4.0), key_text,
			HudKit.GOLD if pinned else (HudKit.PAPER if count > 0 else HudKit.DIM), 18, WIDE - 12.0, words)
	words.draw(self)
