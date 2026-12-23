class_name InventoryTip
extends Control
## The card beside what the mouse is on: what it is, what it gives and how that compares with the piece
## he wears. While something is dragged it is the picture under the mouse instead.

const WIDE := 348.0
const PAD := 20.0
const LABELS := {"hp": "HP", "mp": "MP", "def": "DEF", "crit_rate": "Crit", "crit_damage": "Crit damage", "guard_mult": "Guard"}

var window: InventoryWindow
var lines: Array[Dictionary] = []  ## what is written, for the tests: {text, value, diff, ...}
var _spot := {}
var _drawn := []
var _at := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func refresh(mouse: Vector2) -> void:
	_spot = window.page.hot if window.drag.is_empty() and window.asking.is_empty() else {}
	lines = describe(_spot)
	_at = mouse
	var state := [window.drag.get("id"), mouse if not window.drag.is_empty() else Vector2.ZERO, _spot.get("rect"), str(lines)]
	if state != _drawn:
		_drawn = state
		queue_redraw()


## A piece's stats as the player reads them; the shield's defense is part of DEF.
static func shown_stats(id: StringName) -> Dictionary:
	var s := ItemDB.stats(id)
	var out := {}
	for stat: String in LABELS:
		var v := float(s.get("defense", 0)) + float(s.get("shield_defense", 0)) if stat == "def" else float(s.get(stat, 0))
		if stat == "guard_mult" and v > 0.0:
			v -= 1.0  # shown as what it adds
		if absf(v) > 0.0001:
			out[stat] = v
	return out


static func stat_text(stat: String, v: float) -> String:
	if stat in ["crit_rate", "crit_damage", "guard_mult"]:
		return "%+d%%" % roundi(v * 100.0)
	return "%+d" % roundi(v)


static func describe(s: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind: String = s.get("kind", "")
	if not s.has("id"):
		if kind == "gear" or kind == "look":
			out.append({"title": ItemDB.SLOT_NAMES[s.key], "color": HudKit.MUTED})
			out.append({"text": "Nothing worn" if kind == "gear" else "No look: your gear shows"})
		elif kind == "eye":
			out.append({"title": "Helmet on the hero", "color": HudKit.PAPER})
			out.append({"text": "Hides only the helmet's look. Its stats stay."})
		return out
	var id: StringName = s.id
	var r := ItemDB.row(id)
	var type := ItemDB.type(id)
	var key := HudKit.key_caption(Controls.key_label(&"use_potion"))
	out.append({"title": r.name, "color": ItemDB.rarity_color(id) if type == "gear" else HudKit.PAPER})
	if type == "gear":
		out.append({"sub": "%s  ·  Tier %d %s" % [ItemDB.rarity(id).capitalize(), ItemDB.tier(id), ItemDB.SLOT_NAMES[ItemDB.slot(id)]]})
		# a piece for a later level compares too: that is when he decides whether to keep it
		var compares: bool = kind == "cell" and ItemDB.role_of(id) == Game.hero_role()
		var worn: StringName = Game.gear().item_in(ItemDB.slot(id)) if compares else &""
		var mine := shown_stats(id)
		var his := shown_stats(worn) if worn != &"" else {}
		for stat: String in LABELS:
			if mine.has(stat) or his.has(stat):
				var diff: float = float(mine.get(stat, 0.0)) - float(his.get(stat, 0.0))
				out.append({"stat": LABELS[stat], "value": stat_text(stat, mine.get(stat, 0.0)) if mine.has(stat) else "–",
						"diff": "" if not compares else ("same" if absf(diff) < 0.0001 else stat_text(stat, diff)), "up": diff > 0.0})
		if mine.is_empty() and his.is_empty():
			out.append({"text": "Your class's first weapon. It adds no stats." if ItemDB.tier(id) <= 1 else "A new look for now: it adds no stats yet."})
		if compares:
			out.append({"text": "Compared with %s" % ItemDB.title(worn) if worn != &"" else "Nothing worn there now", "dim": true})
	else:
		out.append({"sub": "%s look" % ItemDB.SLOT_NAMES[ItemDB.slot(id)] if type == "cosmetic" else ItemDB.TYPE_NAMES[type]})
	if r.get("text"):
		out.append({"text": r.text})
	if kind == "cell" and type == "gear" and Game.wear_problem(id) != "":
		out.append({"text": Game.wear_problem(id), "color": HudKit.ROSE})
	if r.has("unusable"):
		out.append({"text": r.unusable, "color": HudKit.ROSE})
	if kind == "card" and s.locked:
		out.append({"text": "From: %s" % r.source, "color": HudKit.GOLD})
	if type == "quest":
		out.append({"text": "Can't be sold or thrown away.", "dim": true})
	var price := ItemDB.sell_price(id)
	if price > 0 and kind == "cell":
		out.append({"coins": price * int(s.get("n", 1)), "each": price if s.get("n", 1) > 1 else 0})
	var how := ""
	match [kind, type]:
		["cell", "gear"]: how = "Right-click to wear" if Game.wear_problem(id) == "" else ""
		["cell", "potion"]: how = "Right-click to drink   ·   %s %s" % [key, "to unpin" if Game.bag().potion_pin == id else "to keep it on %s" % key]
		["cell", "food"]: how = "Right-click to eat"
		["gear", "gear"]:
			how = "Right-click to take off"
			if ItemDB.slot(id) == &"weapon" or (ItemDB.slot(id) == &"shield" and ItemDB.role_of(id) == &"guardian"):
				how = "Can be swapped, not taken off"
		["look", "cosmetic"]: how = "Right-click to take off"
	if how != "":
		out.append({"text": how, "color": HudKit.GOLD, "how": true})
	return out


func _draw() -> void:
	if not window.drag.is_empty():
		var r := Rect2(_at - Vector2(56, 56), Vector2(112, 112))
		InventoryPage.draw_item(self, window.drag.id, Rect2(r.position + Vector2(4, 7), r.size), Color(0, 0, 0, 0.45))
		InventoryPage.draw_item(self, window.drag.id, r)
		return
	if lines.is_empty():
		return
	# measured first: the card is as tall as its lines
	var tall := PAD * 2.0 - 6.0
	for l in lines:
		l["h"] = _height(l)
		tall += l.h
	var spot: Rect2 = _spot.rect
	var x := spot.end.x + 14.0
	if x + WIDE > 1900.0:
		x = spot.position.x - WIDE - 14.0
	var card := Rect2(x, clampf(spot.position.y - 8.0, 20.0, 1060.0 - tall), WIDE, tall).abs()
	card.position = card.position.round()
	draw_rect(Rect2(card.position + Vector2(5, 7), card.size), Color(0, 0, 0, 0.45))
	draw_rect(card, Color("1b151ef7"))
	draw_rect(card, HudKit.DARK, false, 4.0)
	draw_rect(card.grow(-3.0), HudKit.STITCH, false, 2.0)
	draw_rect(Rect2(card.position + Vector2(4, 4), Vector2(WIDE - 8.0, 5.0)), Color(lines[0].get("color", HudKit.STITCH), 0.85))
	var words := HudKit.Words.new()
	var left := card.position.x + PAD
	var right := card.end.x - PAD
	var y := card.position.y + PAD
	for l in lines:
		var mid: float = y + l.h * 0.5
		if l.has("title"):
			words.add(l.title, Vector2(left, mid), 24, l.color, 0, true, 0, WIDE - PAD * 2.0)
		elif l.has("sub"):
			words.add(l.sub, Vector2(left, mid - 4.0), 17, HudKit.MUTED, 0, false, 0, WIDE - PAD * 2.0)
		elif l.has("stat"):
			words.add(l.stat, Vector2(left, mid), 19, HudKit.MUTED)
			words.add(l.value, Vector2(left + 190.0, mid), 20, HudKit.PAPER, 2, true)
			if l.diff != "":
				words.add(l.diff, Vector2(right, mid), 18, HudKit.DIM if l.diff == "same" else (HudKit.JADE if l.up else HudKit.ROSE), 2, true)
		elif l.has("coins"):
			HudKit.picture(self, HudKit.COIN, Vector2(left + 11.0, mid), 24.0)
			words.add("Sells for %d%s" % [l.coins, "  (%d each)" % l.each if l.each > 0 else ""], Vector2(left + 29.0, mid), 17, HudKit.MUTED)
		else:
			var color: Color = l.get("color", HudKit.DIM if l.get("dim", false) else HudKit.PAPER)
			draw_multiline_string(HudKit.body, Vector2(left, y + 4.0 + HudKit.body.get_ascent(17)), l.text, HORIZONTAL_ALIGNMENT_LEFT, WIDE - PAD * 2.0, 17, -1, color)
		y += l.h
	words.draw(self)


static func _height(l: Dictionary) -> float:
	if l.has("title"):
		return 32.0
	if l.has("text"):
		return HudKit.body.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, WIDE - PAD * 2.0, 17).y + 9.0
	return 28.0
