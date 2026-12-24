extends RefCounted
## The bag, worn gear, looks, potions, drops, their save and the inventory window, for core_check.gd.

const Equip := preload("res://scripts/core/equipment.gd")
const TEST_SAVE := "user://core_check_bag.json"

var _check: Callable


func run(host: Node, hero: Hero) -> void:
	_check = host._check
	var kept := SaveManager.snapshot()
	_table()
	_bag()
	_wardrobe()
	_loot()
	_saves()
	var arena := host.get_tree().get_first_node_in_group("combat_arena")
	SaveManager.restore({})
	_rescues()
	await _arena_gear(host, hero)
	_swaps(hero)
	_potions(hero)
	await _looks(host, hero)
	_back(hero)
	await _window(host, hero)
	arena.remove_from_group("combat_arena")
	_story_gear(hero)
	arena.add_to_group("combat_arena")
	SaveManager.restore(kept)
	TimeManager.clear_all()
	hero.switch_class(hero.role)
	hero.reset_arena_stats()


func _table() -> void:
	var odd := []
	for key: String in ItemDB.items():
		var id := StringName(key)
		var r := ItemDB.row(id)
		var ok: bool = ItemDB.type(id) in ItemDB.TYPES and r.get("name", "") != "" and (r.icon as Array).size() == 2
		if ItemDB.type(id) == "gear":
			ok = ok and ItemDB.slot(id) in ItemDB.GEAR_SLOTS and ItemDB.role_of(id) in [&"guardian", &"duelist"] and ItemDB.stack(id) == 1 \
					and ItemDB.stats(id).keys().all(func(s: String) -> bool: return s in ItemDB.STATS)
		if ItemDB.type(id) == "cosmetic":
			ok = ok and ItemDB.slot(id) in ItemDB.COSMETIC_SLOTS and ItemDB.stats(id).is_empty()
		var look := ItemDB.look(id)
		var files: Array = [look.get("patch", "")] + (look.get("skin", {}) as Dictionary).values()
		for f: String in files:
			ok = ok and (f == "" or ResourceLoader.exists("res://assets/gear/%s.png" % f))
		for f: String in [look.get("prop", ""), look.get("fit", "")]:
			ok = ok and (f == "" or ResourceLoader.exists("res://assets/props/%s/%s.glb" % [f, f]))
		if not ok:
			odd.append(key)
	_check.call(odd.is_empty(), "every item row is whole and its look is in the project (%s)" % [odd])
	var full := ItemDB.total([&"arm_t2_guardian_helmet", &"arm_t2_guardian_armor", &"arm_t2_guardian_gloves", &"arm_t2_guardian_boots", &"sec_t2_kite"])
	_check.call(full.hp == 27.0 and full.defense == 2.0 and full.shield_defense == 2.0 and is_equal_approx(full.crit_rate, 0.02) and is_equal_approx(full.guard_mult, 1.1),
			"the Guardian's Tier 2 set adds up to the plan's +27 HP, +2 and +3 DEF, 2%% crit, 1.1x guard (%s)" % [full])
	_check.call(ItemDB.sell_price(&"pot_hp_large") == 5 and ItemDB.sell_price(&"junk_tide_etched_shard") == 8 and ItemDB.sell_price(&"qitem_ferry_tag") == 0,
			"a quarter back for a potion, its own price for salvage, nothing for a quest item")
	_check.call(InputMap.has_action(&"inventory") and Controls.key_label(&"inventory") == "I" and Controls.key_label(&"use_potion") == "G", "I and G are bound")


func _bag() -> void:
	var b := Inventory.new()
	_check.call(b.slots() == 20 and b.cells.size() == 20 and b.used() == 0, "a new bag has 20 empty slots")
	_check.call(b.add(&"pot_hp_small", 130) == 0 and b.used() == 2 and b.cells[0].n == 100 and b.cells[1].n == 30, "130 small potions are a stack of 100 and one of 30")
	_check.call(b.add(&"pot_hp_small", 80) == 0 and b.used() == 3 and b.count(&"pot_hp_small") == 210, "more go onto the open stack first")
	_check.call(b.remove(&"pot_hp_small", 115) and b.count(&"pot_hp_small") == 95 and b.used() == 1, "taking 115 empties the last stacks first")
	_check.call(not b.remove(&"pot_hp_small", 96) and b.count(&"pot_hp_small") == 95, "taking more than there are takes nothing")
	b.add(&"qitem_ferry_tag", 3)
	_check.call(b.used() == 1 and b.count(&"qitem_ferry_tag") == 3, "quest items take no slot")
	for i in 19:
		b.add(&"arm_t1_guardian_helmet")
	_check.call(b.used() == 20 and b.first_free() == -1 and b.add(&"arm_t1_guardian_boots") == 1 and b.count(&"arm_t1_guardian_boots") == 0, "a full bag says what it couldn't take")
	_check.call(b.add(&"pot_hp_small", 10) == 5 and b.count(&"pot_hp_small") == 100, "but still fills an open stack")
	_check.call(b.add(&"qitem_cargo_crate") == 0, "and always takes a quest item")
	_check.call(b.add_upgrade("bag_ferry_satchel") and b.slots() == 23 and not b.add_upgrade("bag_ferry_satchel") and not b.add_upgrade("bag_nope"), "the Ferry Satchel makes it 23, once")
	b.add_upgrade("bag_cedar_pack")
	b.add_upgrade("bag_keepers_trunk")
	_check.call(b.slots() == 29 and b.cells.size() == 29, "all three make it 29")

	b = Inventory.new()
	for it: Array in [[&"junk_charred_bead", 2], [&"arm_t1_guardian_boots", 1], [&"pot_hp_small", 60], [&"arm_t2_guardian_boots", 1], [&"mat_pine_wood", 1], [&"arm_sea_gate_bulwark", 1]]:
		b.add(it[0], it[1])
	b.cells[10] = {"id": &"pot_hp_small", "n": 30}
	b.sort()
	_check.call(b.cells.slice(0, 7).map(func(c: Dictionary) -> StringName: return c.get("id", &"")) == [&"arm_sea_gate_bulwark", &"arm_t2_guardian_boots", &"arm_t1_guardian_boots",
			&"pot_hp_small", &"mat_pine_wood", &"junk_charred_bead", &""] and b.cells[3].n == 90, "sorting goes by type, tier, rarity and joins split stacks")
	b.move(0, 12)
	_check.call(b.cells[0].is_empty() and b.cells[12].id == &"arm_sea_gate_bulwark", "a drag to an empty slot moves it")
	b.move(12, 1)
	_check.call(b.cells[1].id == &"arm_sea_gate_bulwark" and b.cells[12].id == &"arm_t2_guardian_boots", "a drag onto another item trades places")
	b.cells[15] = {"id": &"pot_hp_small", "n": 40}
	b.move(15, 3)
	_check.call(b.cells[3].n == 100 and b.cells[15].n == 30, "a drag onto the same item fills its stack")

	b = Inventory.new()
	_check.call(b.pick_potion(5.0) == &"", "no potion, nothing to pick")
	b.add(&"pot_seafoam_draught", 2)
	_check.call(b.pick_potion(5.0) == &"pot_seafoam_draught", "a draught when it is all there is")
	for id: StringName in [&"pot_hp_large", &"pot_hp_small", &"pot_hp_medium"]:
		b.add(id, 2)
	_check.call(b.pick_potion(8.0) == &"pot_hp_small" and b.pick_potion(31.0) == &"pot_hp_medium" and b.pick_potion(41.0) == &"pot_hp_large" and b.pick_potion(300.0) == &"pot_hp_large",
			"G picks the smallest potion that covers what is missing")
	_check.call(b.pick_potion(31.0, 145.0) == &"pot_hp_small", "which depends on his max HP")
	for row: Array in [[&"pot_hp_small", 22.0], [&"pot_hp_medium", 30.0], [&"pot_hp_large", 37.0], [&"pot_seafoam_draught", 30.0]]:
		_check.call(ItemDB.potion_heal(row[0], 74.0) == row[1], "%s heals %d of 74 HP" % row)
	b.pin_potion(&"pot_seafoam_draught")
	_check.call(b.pick_potion(40.0) == &"pot_seafoam_draught", "a pinned one goes first")
	b.remove(&"pot_seafoam_draught", 2)
	_check.call(b.pick_potion(41.0) == &"pot_hp_large" and b.potion_pin == &"pot_seafoam_draught", "until it runs out, and the pin stays for the next")


func _wardrobe() -> void:
	var w := Wardrobe.new()
	_check.call(w.is_unlocked(&"cos_castaway") and not w.wear(&"cos_dockworker_mantle") and w.item_in(&"cape") == &"", "a new hero has only his castaway clothes")
	_check.call(w.unlock(&"cos_dockworker_mantle") and not w.unlock(&"cos_dockworker_mantle") and w.wear(&"cos_dockworker_mantle"), "a look unlocks once, then it can be worn")
	w.take_off(&"cape")
	_check.call(w.item_in(&"cape") == &"" and w.is_unlocked(&"cos_dockworker_mantle"), "taking it off keeps it")
	_check.call(Wardrobe.all().size() == 7 and &"cos_pine_cape" not in Wardrobe.all(), "there are 7 looks, and the Pine Cape waits for its new design (D222)")
	w.from_save({"unlocked": ["cos_pine_cape", "cos_ferry_hat"], "worn": {"cape": "cos_pine_cape", "hat": "cos_ferry_hat"}})
	_check.call(w.worn_set() == {&"hat": &"cos_ferry_hat"} and not w.unlock(&"cos_pine_cape"), "a save from before opens without it and keeps the rest (%s)" % [w.worn_set()])


func _loot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var gear := 0
	var potions := 0
	var wrong := []
	for i in 20000:
		for d in Loot.roll(&"A", &"melee", &"duelist", rng):
			if ItemDB.type(d.id) == "gear":
				gear += 1
				if ItemDB.role_of(d.id) != &"duelist" or ItemDB.tier(d.id) != 1 or ItemDB.slot(d.id) == &"weapon":
					wrong.append(d.id)
			elif d.id == &"pot_hp_small":
				potions += 1
	_check.call(wrong.is_empty() and absf(gear / 200.0 - 3.0) < 0.5 and absf(potions / 200.0 - 8.0) < 0.8, "melee: 3%% gear, all the Duelist's own Tier 1, and 8%% small potions (%.1f%%, %.1f%%)" % [gear / 200.0, potions / 200.0])
	var got := []
	for i in 3000:
		got.append_array(Loot.roll(&"A", &"shade", &"guardian", rng))
	_check.call(got.is_empty(), "a Bound Shade drops nothing")
	for i in 3000:
		got.append_array(Loot.roll(&"A+", &"elite", &"", rng).filter(func(d: Dictionary) -> bool: return ItemDB.type(d.id) == "gear"))
	_check.call(got.is_empty(), "bare fists find no class gear")
	var odd := []
	for tier: String in DataDB.table(&"loot").tiers:
		for kind: String in DataDB.table(&"loot").tiers[tier]:
			for it: Dictionary in DataDB.table(&"loot").tiers[tier][kind].items:
				if not ItemDB.has(StringName(it.item)):
					odd.append(it.item)
	_check.call(odd.is_empty() and Loot.gear_pool(2, &"guardian").size() == 5, "every drop is a real item, five pieces to a tier's pool (%s)" % [odd])


func _saves() -> void:
	# a save from before there was a bag
	var old := {"schema_version": 1.0, "hero": {"exp": 900.0, "coins": 12.0, "level": 2.0}, "equipment": {"owned": ["item_t1_weapon_pike"], "equipped": {"weapon": "item_t1_weapon_pike"}},
			"arena": {"hero": {"exp": 0.0, "coins": 3.0}}}
	_wipe()
	_write(TEST_SAVE, old)
	Game.story_bag.add(&"pot_hp_large")
	_check.call(SaveManager.load_slot(TEST_SAVE) and SaveManager.notice == "" and Game.story_progress.coins == 12 and Game.story_gear.item_in(Equip.WEAPON) == Equip.PIKE,
			"a save from before the bag still loads")
	_check.call(Game.story_bag.used() == 0 and Game.arena_bag.count(&"pot_hp_small") == 10 and Game.arena_gear.owns(Equip.SWORD), "with an empty story bag and the arena's kit")

	Game.story_bag.add(&"pot_hp_small", 130)
	Game.story_bag.move(0, 9)
	Game.story_bag.add(&"arm_t2_duelist_armor")
	Game.story_bag.add(&"qitem_ferry_tag", 2)
	Game.story_bag.add_upgrade("bag_ferry_satchel")
	Game.story_bag.pin_potion(&"pot_hp_small")
	Game.story_gear.put_on(&"arm_t1_guardian_helmet")
	Game.story_wardrobe.unlock(&"cos_ferry_hat")
	Game.story_wardrobe.wear(&"cos_ferry_hat")
	Game.story_wardrobe.set_show_helmet(false)
	Game.arena_gear.wear_class(&"guardian")
	var full := SaveManager.snapshot()
	_check.call(full.arena.equipment.has("parked"), "the class not in play keeps its set in the save")
	_check.call(SaveManager.save_slot(TEST_SAVE) == OK, "it saves")
	SaveManager.restore({})
	_check.call(Game.story_bag.used() == 0 and Game.story_bag.slots() == 20 and not Game.story_wardrobe.is_unlocked(&"cos_ferry_hat") and Game.story_wardrobe.show_helmet, "a new game has none of it")
	_check.call(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full, "bag, places, upgrades, pin, quest items, worn gear and looks come back")
	_check.call(Game.story_bag.cells[9].n == 100 and Game.story_bag.slots() == 23 and Game.story_wardrobe.item_in(&"hat") == &"cos_ferry_hat", "each where it was")
	SaveManager.restore(full)
	_check.call(SaveManager.snapshot() == full, "and from memory too")

	SaveManager.save_slot(TEST_SAVE)  # so there is a backup
	var text := FileAccess.get_file_as_string(TEST_SAVE)
	for bad: Array in [["inventory", {"items": "none"}], ["inventory", 4], ["cosmetics", {"worn": []}], ["equipment", {"owned": [], "equipped": {}, "parked": 1}]]:
		for inside: bool in [false, true]:
			var damaged: Dictionary = JSON.parse_string(text)
			(damaged.arena if inside else damaged)[bad[0]] = bad[1]
			_write(TEST_SAVE, damaged)
			SaveManager.restore({})
			_check.call(SaveManager.load_slot(TEST_SAVE) and SaveManager.snapshot() == full, "%s%s as %s: the backup loads" % ["the arena's " if inside else "", bad[0], bad[1]])
	SaveManager.notice = ""

	# what this game doesn't know, or has more of than fits
	var b := Inventory.new()
	var many := []
	for i in 25:
		many.append({"item_id": "arm_t1_duelist_boots", "qty": 1.0, "cell": float(i)})
	b.from_save({"items": many + [{"item_id": "sword_of_later", "qty": 1.0}, {"item_id": "pot_hp_small", "qty": 250.0}, "odd", {"item_id": "pot_hp_small", "qty": -2.0}], "potion_pin": "nope"})
	_check.call(b.count(&"arm_t1_duelist_boots") == 25 and b.count(&"pot_hp_small") == 250 and b.potion_pin == &"" and b.first_free() == -1, "more than fits is kept, unknown and broken rows are left out")
	b.remove(&"arm_t1_duelist_boots", 25)
	_check.call(b.count(&"pot_hp_small") == 250, "and using some up loses nothing else")
	_wipe()


func _arena_gear(host: Node, hero: Hero) -> void:
	hero.switch_class(Hero.Role.LANCER)
	hero.reset_arena_stats()
	var b := Game.arena_bag
	_check.call(hero.max_hp == 100.0 and hero.effective_defense() == Game.tuning.hero_base_defense + 3.0, "the arena Guardian starts at his 100 HP and DEF 4")
	_check.call(Game.equip_cell(_find(b, &"arm_t1_duelist_armor")) == "Only for the Duelist", "a Guardian can't wear the Duelist's armor")
	hero.hp = 60.0
	for slot: String in ["helmet", "armor", "gloves", "boots"]:
		Game.equip_cell(_find(b, StringName("arm_t1_guardian_" + slot)))
	_check.call(hero.max_hp == 111.0 and hero.effective_defense() == 4.0 and is_equal_approx(hero.crit_rate, Game.tuning.crit_chance + 0.01) and hero.hp == 60.0,
			"Tier 1 on: +11 HP and 1%% crit, no healing (%s/%s, DEF %s)" % [hero.hp, hero.max_hp, hero.effective_defense()])
	hero.hp = 105.0
	for i in 3:
		Game.take_off(&"armor")
		Game.take_off(&"helmet")
		Game.equip_cell(_find(b, &"arm_t1_guardian_armor"))
		Game.equip_cell(_find(b, &"arm_t1_guardian_helmet"))
	_check.call(hero.max_hp == 111.0 and hero.hp <= 105.0, "taking gear off and on never heals (%s)" % hero.hp)
	hero.hp = hero.max_hp
	Game.take_off(&"armor")
	Game.equip_cell(_find(b, &"arm_t1_guardian_armor"))
	_check.call(hero.hp == 111.0, "a full hero stays full")
	_check.call(Game.take_off(&"weapon") != "" and Game.take_off(&"shield") != "" and Game.gear().item_in(&"weapon") == Equip.PIKE, "the pike and the shield can only be traded")

	Game.arena_supplies()
	_check.call(b.slots() == 29 and b.count(&"pot_hp_medium") == 20 and b.count(&"arm_sea_gate_bulwark") == 1, "Arena supplies: a 29-slot bag, potions and the Tier 2 set")
	var at := _find(b, &"sec_t2_kite")
	Game.equip_cell(at)
	_check.call(b.cells[at].id == Equip.BUCKLER and Game.gear().item_in(&"shield") == &"sec_t2_kite" and is_equal_approx(hero.guard_mult, Game.tuning.guard_meter_mult * 1.1), "a new shield puts the old one in its slot")
	hero.switch_class(Hero.Role.SWORDSMAN)
	_check.call(hero.max_hp == 100.0 and Game.gear().item_in(&"armor") == &"" and Game.gear().item_in(&"weapon") == Equip.SWORD, "the Duelist wears his own set")
	Game.arena_supplies()
	_check.call(b.count(&"arm_tidewalker_haori") == 1 and b.count(&"wpn_cinder_gale") == 1 and b.count(&"arm_sea_gate_bulwark") == 0, "Arena supplies are for the class that asks")
	Game.equip_cell(_find(b, &"sec_t1_driftwood_knot"))
	_check.call(hero.max_hp == 101.0 and hero.crit_damage > Game.tuning.crit_multiplier and not hero.has_shield_equipped(), "his charm gives HP and crit damage and is no shield")
	_check.call(Game.take_off(&"shield") == "" and b.count(&"sec_t1_driftwood_knot") == 1 and hero.max_hp == 100.0, "and it comes off")
	hero.switch_class(Hero.Role.FISTS)
	_check.call(Game.gear().worn().is_empty() and hero.max_hp == 100.0 and _find(b, &"arm_t2_duelist_boots") >= 0 and Game.equip_cell(_find(b, &"arm_t2_duelist_boots")) != "", "bare fists wear nothing")
	hero.switch_class(Hero.Role.LANCER)
	_check.call(Game.gear().item_in(&"shield") == &"sec_t2_kite" and Game.gear().item_in(&"armor") == &"arm_t1_guardian_armor", "back to Guardian: his pieces are back on")

	b.add(&"wpn_t2_pike")
	Game.equip_cell(_find(b, &"wpn_t2_pike"))
	_check.call(is_equal_approx(hero.effective_attack_mult(), 8.0 / 6.5), "in the arena a Tier 2 pike counts, the level doesn't (%.3f)" % hero.effective_attack_mult())
	Game.arena_gear_tier = 3
	_check.call(is_equal_approx(hero.effective_attack_mult(), 1.0), "the F3 gear switch leaves it out (%.3f)" % hero.effective_attack_mult())
	Game.arena_gear_tier = -1
	Game.equip_cell(_find(b, Equip.PIKE))
	b.remove(&"wpn_t2_pike")

	# the F3 gear switch stands for a whole set
	var panel := host.get_tree().get_first_node_in_group("arena_stats_panel")
	panel.set_gear_tier(3)
	_check.call(hero.max_hp == 145.0 and hero.effective_defense() == 6.0, "the F3 gear switch leaves worn pieces out (%s)" % hero.max_hp)
	panel.set_gear_tier(-1)
	_check.call(hero.max_hp > 111.0 and hero.effective_defense() == 4.0, "and puts them back (%s HP)" % hero.max_hp)
	Game.arena_stats.erase("hero")
	while b.first_free() >= 0:
		b.add(&"arm_t1_duelist_boots")
	_check.call(Game.take_off(&"boots") == "Your bag is full" and Game.gear().item_in(&"boots") != &"", "a full bag keeps the boots on")
	var full := []
	var on_full := func(id: StringName) -> void: full.append(id)
	Game.bag_full.connect(on_full)
	Game.pick_up(&"arm_t1_guardian_gloves")
	Game.bag_full.disconnect(on_full)
	_check.call(full == [&"arm_t1_guardian_gloves"], "a find with no room says so")
	await host._ticks(2)


## Taking gear off and on gives and takes nothing, whatever happens in between.
func _swaps(hero: Hero) -> void:
	Game.reset_arena_kit()
	hero.switch_class(Hero.Role.SWORDSMAN)
	hero.reset_arena_stats()
	var b := Game.arena_bag
	var on := func() -> void:
		for slot: String in ["helmet", "armor", "gloves", "boots"]:
			Game.equip_cell(_find(b, StringName("arm_t1_duelist_" + slot)))
	var off := func() -> void:
		for slot: StringName in [&"boots", &"helmet", &"gloves", &"armor"]:
			Game.take_off(slot)
	on.call()
	var most := hero.max_hp
	_check.call(hero.hp == most and most > 100.0, "a full hero is still full with a new set on (%s)" % most)
	hero.hp = most - 20.0
	off.call()
	hero.hp = hero.max_hp  # he drank
	on.call()
	_check.call(hero.hp == 100.0 and hero.max_hp == most, "off, a potion, on: only the potion healed (%s/%s)" % [hero.hp, hero.max_hp])
	for hp: float in [most - 2.0, most, 40.0]:
		hero.hp = hp
		for i in 3:
			off.call()
			on.call()
		_check.call(is_equal_approx(hero.hp, hp), "three swaps leave %s HP as it was (%s)" % [hp, hero.hp])


## Saves nobody should have, and gifts that find the slot taken.
func _rescues() -> void:
	var b := Inventory.new()
	b.from_save({"items": [{"item_id": "pot_hp_small", "qty": 1e15}, {"item_id": "arm_t1_guardian_boots", "qty": 1e7}, {"item_id": "nope", "qty": 3}]})
	_check.call(b.used() == 200, "an absurd count is cut, not looped over (%d cells)" % b.used())
	Game.arena_gear.from_save({})
	Game.fill_arena_starters()
	_check.call(Game.arena_gear.owns(Equip.SWORD) and Game.arena_gear.owns(Equip.PIKE) and Game.arena_gear.owns(Equip.BUCKLER), "an arena without weapons gets its first ones back")
	Game.arena_gear.put_on(&"sec_t2_kite")
	Game.arena_gear.release(Equip.BUCKLER)
	Game.fill_arena_starters()
	_check.call(not Game.arena_gear.owns(Equip.BUCKLER), "but no second shield")
	Game.story_gear.put_on(&"arm_t1_guardian_boots")
	Game.grant_item(&"arm_t2_guardian_boots")
	_check.call(Game.story_gear.item_in(&"boots") == &"arm_t2_guardian_boots" and Game.story_bag.count(&"arm_t1_guardian_boots") == 1 and not Game.story_gear.owns(&"arm_t1_guardian_boots"),
			"a gift goes on and the worn piece goes to the bag")
	SaveManager.restore({})


func _potions(hero: Hero) -> void:
	SaveManager.restore({})
	hero.switch_class(Hero.Role.LANCER)
	hero.reset_arena_stats()
	var b := Game.arena_bag
	hero.potion_cd = 0.0
	_check.call(hero.use_potion() == "HP is already full" and b.count(&"pot_hp_small") == 10, "at full HP G wastes nothing")
	hero.hp = 40.0
	_check.call(hero.use_potion() == "" and hero.hp == 65.0 and b.count(&"pot_hp_large") == 2, "60 HP short: G drinks the large one, and half of its 50% comes at once (%s)" % hero.hp)
	_check.call(hero.use_potion(&"pot_hp_small").begins_with("Next potion in 15") and b.count(&"pot_hp_small") == 10 and hero.potion_cd == 15.0, "15 s between potions, whichever")
	hero._tick_supplies(1.0)
	_check.call(is_equal_approx(hero.hp, 70.0), "then 5 HP a second (%s)" % hero.hp)
	hero.hp = 30.0  # hit meanwhile
	hero._tick_supplies(3.0)
	_check.call(is_equal_approx(hero.hp, 45.0) and is_equal_approx(hero.potion_left, 5.0), "a hit doesn't stop it (%s)" % hero.hp)
	hero._tick_supplies(3.0)
	_check.call(is_equal_approx(hero.hp, 50.0) and hero.potion_left == 0.0, "after 5 s it has given its other half and stops (%s)" % hero.hp)
	hero._tick_supplies(7.99)
	_check.call(hero.use_potion(&"pot_hp_small").begins_with("Next potion in 1 s"), "still waiting after 14.99 s")
	hero._tick_supplies(0.02)
	hero.hp = 98.0
	_check.call(hero.use_potion(&"pot_hp_small") == "" and hero.hp == hero.max_hp and hero.potion_left == 15.0, "the next one works after 15 s, and never passes full HP")
	hero.hp = 1.0
	hero.state = Hero.State.DEAD
	hero._tick_supplies(1.0)
	_check.call(hero.hp == 1.0, "nothing comes while he is dead")
	hero.state = Hero.State.MOVE
	hero.potion_cd = 0.0
	hero.hp = hero.max_hp
	hero.burn_time = 3.0
	_check.call(hero.use_potion(&"pot_seafoam_draught") == "" and not hero.has_burn(), "a draught puts out Burn, even at full HP")
	hero.combat_time = 5.0
	_check.call(hero.eat(&"food_salted_pine_skewer") == "Not in combat", "no meals in a fight")
	hero.combat_time = 0.0
	_check.call(hero.eat(&"food_salted_pine_skewer") == "" and hero.max_hp == 105.0 and hero.meal_left == 600.0, "a skewer: +5 max HP for 10 minutes")
	hero.meal_cd = 0.0
	hero.eat(&"food_salted_pine_skewer")
	_check.call(hero.max_hp == 105.0, "a second one doesn't add up")
	hero._tick_supplies(601.0)
	_check.call(hero.max_hp == 100.0 and hero.meal == &"", "and then it is over")
	_check.call(hero.use_item(&"item_checkpoint_scroll") != "", "the scroll waits for its shrines")


## What hangs on the model for what he wears.
func _looks(host: Node, hero: Hero) -> void:
	Game.reset_arena_kit()
	hero.switch_class(Hero.Role.LANCER)
	var b := Game.arena_bag
	var look: GearLook = hero.visual.gear_look
	var w := Game.arena_wardrobe
	Game.equip_cell(_find(b, &"arm_t1_guardian_helmet"))
	Game.equip_cell(_find(b, &"arm_t1_guardian_armor"))
	await host.get_tree().process_frame
	_check.call(look.pieces == {"head": "hlm_driftwood_cap", "chest": "fit_driftwood_guard"} and look.patches.size() == 1,
			"a helmet, a fitted chest and the armor's patch show (%s, %d patches)" % [look.pieces, look.patches.size()])
	await _sewn(host, look)
	_check.call(look._worn.get_node(look._worn.skeleton) == hero.visual.skeleton and look._worn.skin == look._body.skin, "what he wears bends with his own bones")
	_check.call(look._worn.visible and look._worn.mesh.get_surface_count() == 1 and _tris(look._worn.mesh) == 784 + 1198,
			"and is one mesh, so one draw (%d triangles)" % _tris(look._worn.mesh))
	_check.call(look._worn in hero.visual._geoms, "and flashes and fades with him")
	_check.call(_bones_agree(look), "every fitted piece was made for the bones he has, in the same order")
	_check.call(_stays_on_head(look), "the helmet goes where his head goes")
	_check.call(["hlm_driftwood_cap", "fit_driftwood_guard"].all(func(p: String) -> bool: return GearLook._scenes.has(p)), "what he wears was read ahead (%s)" % [GearLook._scenes.keys()])
	w.set_show_helmet(false)
	await _sewn(host, look)
	_check.call(look.pieces.keys() == ["chest"] and _tris(look._worn.mesh) == 1198, "the switch hides the helmet only")
	w.wear(&"cos_ferry_hat")
	_check.call(look.pieces.size() == 2, "a hat still shows with the helmet hidden")
	w.set_show_helmet(true)
	_check.call(look.pieces.size() == 2 and look.pieces.head == "cos_ferry_hat", "and stands in for the helmet when it is shown")
	w.wear(&"cos_dockworker_mantle")
	_check.call(look.pieces.size() == 3 and look.pieces.chest == "fit_driftwood_guard" + GearLook.UNDER_CAPE, "a cape lies over the shoulder plates (%s)" % [look.pieces])
	w.take_off(&"cape")
	w.wear(&"cos_dusk_outfit")
	_check.call(look.pieces.size() == 1 and look.patches.size() == 1, "an outfit covers the armor and its chest")
	w.wear(&"cos_dockworker_mantle")
	w.take_off(&"cape")
	await _sewn(host, look)
	_check.call(_tris(look._worn.mesh) == 672, "changed twice in one frame, he ends in the last look (%d triangles)" % _tris(look._worn.mesh))
	w.wear(&"cos_seam_weapon_skin")
	_check.call(not look.skin.is_empty(), "the weapon takes the skin")
	for slot in ItemDB.COSMETIC_SLOTS:
		w.take_off(slot)
	_check.call(look.pieces.size() == 2 and look.pieces.chest == "fit_driftwood_guard" and look.skin.is_empty(), "with every look off, the gear shows again")
	await _packs(host, hero)


## Waits until what he wears is sewn together (on a thread).
func _sewn(host: Node, look: GearLook) -> void:
	for i in 600:
		if not GearLook._sewing.has(look._key()):
			return
		await host.get_tree().process_frame


func _tris(mesh: Mesh) -> int:
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if mesh else 0


func _bones_agree(look: GearLook) -> bool:
	var own := look._body.skin
	for id: StringName in ItemDB.items():
		var fit: String = ItemDB.look(id).get("fit", "")
		if fit == "":
			continue
		var from: Node = (load(GearLook._file(fit)) as PackedScene).instantiate()
		var skin := (from.find_child(fit, true, false) as MeshInstance3D).skin
		var same := skin.get_bind_count() == own.get_bind_count()
		for i in own.get_bind_count() if same else 0:
			same = same and skin.get_bind_name(i) == own.get_bind_name(i) and skin.get_bind_pose(i).is_equal_approx(own.get_bind_pose(i))
		from.free()
		if not same:
			return false
	return true


## Every point of the helmet hangs on the head alone.
func _stays_on_head(look: GearLook) -> bool:
	var a := look._worn.mesh.surface_get_arrays(0)
	var head := look._bind_index("Head")
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var count := 0
	for i in uv.size():
		if uv[i].x < 0.5 and uv[i].y < 0.5:
			count += 1
			if a[Mesh.ARRAY_BONES][i * 4] != head or a[Mesh.ARRAY_WEIGHTS][i * 4] < 0.99:
				return false
	return count > 500 and look._body.skin.get_bind_name(head) == &"Head"


## Every weapon, shield and piece of armor of packs 39 and 40 goes on from the bag, shows, and has its leaves (D182).
func _packs(host: Node, hero: Hero) -> void:
	var look: GearLook = hero.visual.gear_look
	var v := hero.visual
	for role: int in [Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		Game.reset_arena_kit()
		hero.switch_class(role)
		var bad: Array[String] = []
		var worn := 0
		for id in Loot.arena_pool(Game.hero_role()):
			var want := ItemDB.look(id)
			if want.is_empty():
				continue
			if Game.gear().item_in(ItemDB.slot(id)) != id:
				if _find(Game.arena_bag, id) < 0:
					Game.arena_bag.add(id)
				if Game.equip_cell(_find(Game.arena_bag, id)) != "":
					bad.append("%s doesn't go on" % id)
					continue
			await host.get_tree().process_frame
			worn += 1
			var shown := true
			if want.has("model"):
				if ItemDB.slot(id) == &"shield":
					shown = _shows(v.shield_prop, want.model)
				else:
					shown = _shows(v._weapons[GearLook.section_of(id)][1], want.model)
					if role == Hero.Role.SWORDSMAN:
						shown = shown and _shows(v.twin_prop, want.get("left", want.model))
			if want.has("prop"):
				shown = shown and look.pieces.values().has(want.prop)
			if want.has("patch"):
				shown = shown and look.patches.has(want.patch)
			if want.has("fit"):
				shown = shown and look.pieces.values().has(want.fit)
			if not shown:
				bad.append("%s doesn't show" % id)
			if ItemDB.rarity(id) == "blank" and ItemDB.slot(id) == &"weapon" and look._leaves and look._leaves.held_count() > 0:
				bad.append("%s has leaves" % id)
			Game.arena_bag.cells.fill({})
		_check.call(bad.is_empty() and worn >= 11, "every %s piece of the packs goes on and shows (%d; %s)" % [Game.hero_role(), worn, ", ".join(bad)])

	# leaves: none for Blank, 3 round him for Verdant and 6 for Amber, and a few off the weapon
	var put := func(id: StringName) -> void:
		Game.arena_bag.cells.fill({})
		Game.arena_bag.add(id)
		Game.equip_cell(_find(Game.arena_bag, id))
	var count := func() -> Array: return [look._leaves.count() - look._leaves.held_count(), look._leaves.held_count()] if look._leaves else [0, 0]
	Game.reset_arena_kit()
	hero.switch_class(Hero.Role.SWORDSMAN)
	_check.call(count.call() == [0, 0], "Blank gear has no leaves %s" % [count.call()])
	put.call(&"arm_t2_duelist_armor")
	put.call(&"wpn_t2_twin_blades")
	_check.call(count.call() == [3, 1], "Verdant: 3 leaves round him, 1 off the blade %s" % [count.call()])
	put.call(&"arm_tidewalker_haori")
	put.call(&"wpn_cinder_gale")
	_check.call(count.call() == [6, 2], "Amber: 6 and 2 %s" % [count.call()])
	_check.call(v.trail_color(Color.BLACK) != v.trail_color(Color.BLACK, true), "Cinder and Gale trail their own colours")
	Game.arena_wardrobe.wear(&"cos_dusk_outfit")
	_check.call(count.call()[0] == 0, "an outfit hides the armor's leaves with the armor %s" % [count.call()])
	Game.arena_wardrobe.wear(&"cos_seam_weapon_skin")
	_check.call(count.call()[1] == 0 and not v.twin_prop.has_node("Look"), "a weapon skin hides the weapon's %s" % [count.call()])
	for slot in ItemDB.COSMETIC_SLOTS:
		Game.arena_wardrobe.take_off(slot)
	_check.call(count.call() == [6, 2] and v.twin_prop.has_node("Look"), "and they come back %s" % [count.call()])
	var back: Vector3 = v.back_pair[0].position
	Game.arena_wardrobe.wear(&"cos_dockworker_mantle")
	_check.call(v.back_pair[0].position.z < back.z, "what is on his back lies outside a cape")
	Game.arena_wardrobe.take_off(&"cape")
	_check.call(v.back_pair[0].position.is_equal_approx(back), "and goes back without one")
	Game.reset_arena_kit()


## The stowed pike stands upright on his back (D221), and the scarf's two tails end above his heels (D211).
func _back(hero: Hero) -> void:
	hero.switch_class(Hero.Role.LANCER)
	var v := hero.visual
	v.set_weapon_drawn(false)
	var sk := v.skeleton
	v.dress({}, {})
	var stand := func() -> Array:  # [its lower end from his spine, its way up from behind, where it passes the back of his head]
		var spine := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Spine"))).orthonormalized().affine_inverse()
		var head := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).orthonormalized().affine_inverse()
		var shaft := v.sheath_holder.global_transform
		var butt := shaft * v.butt_local
		var tip := shaft * v.blade_tip_local
		var a := head * butt
		var b := head * tip
		return [spine * butt, sk.global_basis.orthonormalized().inverse() * (tip - butt).normalized(), a.lerp(b, (0.1 - a.y) / (b.y - a.y))]
	var bare: Array = stand.call()
	_check.call(absf(bare[1].x) < 0.1 and bare[1].y > 0.88, "the pike stands upright on his back, head up %s" % bare[1])
	_check.call(absf(bare[0].x) < 0.08 and -bare[0].z > 0.13 and -bare[0].z < 0.17, "its lower end rests on the small of his back %s" % bare[0])
	_check.call(-bare[2].z > 0.285 and -bare[2].z < 0.32, "and its shaft on the back of his hair %s" % bare[2])
	var nod := sk.get_bone_pose_rotation(sk.find_bone("Head"))
	sk.set_bone_pose_rotation(sk.find_bone("Head"), nod * Quaternion(Vector3.RIGHT, -0.3))
	v._stand_weapon()
	var nodded: Array = stand.call()
	_check.call(nodded[2].distance_to(bare[2]) < 0.01 and nodded[0].distance_to(bare[0]) < 0.01, "it follows his head as he moves %s" % nodded[2])
	sk.set_bone_pose_rotation(sk.find_bone("Head"), nod)
	for worn: Array in [[&"helmet", &"arm_t1_guardian_helmet"], [&"helmet", &"arm_t2_guardian_helmet"], [&"helmet", &"arm_t3_guardian_helmet"], [&"hat", &"cos_ferry_hat"], [&"hat", &"cos_woven_rain_kasa"]]:
		var on := {worn[0]: worn[1]}
		v.dress(on if worn[0] == &"helmet" else {}, on if worn[0] == &"hat" else {})
		var out: Array = stand.call()
		_check.call(bare[2].z - out[2].z > 0.025 and absf(out[1].x) < 0.1, "%s: the pike makes room for it %s" % [worn[1], out[2]])
	v.dress({}, {&"cape": &"cos_dockworker_mantle"})
	_check.call(bare[0].z - stand.call()[0].z > 0.07, "and for a cape")
	v.dress({}, {})
	_check.call(stand.call()[2].distance_to(bare[2]) < 0.005, "and comes back without them")
	var low := 9.0
	var points := 0
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi == v.gear_look._worn:
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			var at := uv[i] * 1024.0
			if at.x > 641.0 and at.x < 1019.0 and at.y > 475.0 and at.y < 653.0:
				low = minf(low, arr[Mesh.ARRAY_VERTEX][i].y)
				points += 1
	_check.call(points >= 100 and low > 0.41, "the scarf's tails end above his heels (%d points, lowest %.3f m)" % [points, low])


func _shows(prop: Node3D, model: String) -> bool:
	if prop == null or prop.get_meta(&"model", "") != model:
		return false
	var seen := prop.get_children().filter(func(c: Node) -> bool: return c is Node3D and c.visible)
	return seen.size() == 1 and seen[0].name in [&"Look", &"TwinLook"]


func _mouse(win: InventoryWindow, at: Vector2, button: int, down: bool, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button as MouseButton
	e.pressed = down
	e.double_click = twice
	e.position = at
	win._on_gui_input(e)


func _middle(win: InventoryWindow, kind: String, key: Variant = null) -> Vector2:
	win.page.refresh(win.hero())
	return (win.page.spot(kind, key).rect as Rect2).get_center()


func _right(win: InventoryWindow, kind: String, key: Variant = null) -> void:
	_mouse(win, _middle(win, kind, key), MOUSE_BUTTON_RIGHT, true)


func _left(win: InventoryWindow, kind: String, key: Variant = null) -> void:
	var at := _middle(win, kind, key)
	_mouse(win, at, MOUSE_BUTTON_LEFT, true)
	_mouse(win, at, MOUSE_BUTTON_LEFT, false)
	win.page.refresh(win.hero())


func _drag(win: InventoryWindow, from: Vector2, to: Vector2) -> void:
	_mouse(win, from, MOUSE_BUTTON_LEFT, true)
	var m := InputEventMouseMotion.new()
	m.position = to
	m.relative = to - from
	win._on_gui_input(m)
	_mouse(win, to, MOUSE_BUTTON_LEFT, false)
	win.page.refresh(win.hero())


func _window(host: Node, hero: Hero) -> void:
	Game.reset_arena_kit()
	hero.switch_class(Hero.Role.LANCER)
	hero.potion_cd = 0.0
	var tree := host.get_tree()
	var win := tree.get_first_node_in_group("inventory_window") as InventoryWindow
	var skills := tree.get_first_node_in_group("skill_window") as SkillWindow
	var b := Game.arena_bag
	var gear := Game.gear()
	var saves := [0]
	var count := func() -> void: saves[0] += 1
	Game.save_wanted.connect(count)
	skills.open()
	host._send_key(KEY_I)
	await tree.process_frame
	await tree.process_frame
	_check.call(win.visible and not skills.visible and Game.is_modal_open() and not tree.paused, "I opens the inventory over a running game and shuts the skill window")
	host._send_key(KEY_ESCAPE)
	await tree.process_frame
	await tree.process_frame
	_check.call(not win.visible and not Game.is_modal_open() and not tree.paused and saves[0] == 0, "Esc shuts it without pausing, and nothing changed, so nothing is saved")
	win.open()
	var helmet := _find(b, &"arm_t1_guardian_helmet")
	_mouse(win, _middle(win, "cell", helmet), MOUSE_BUTTON_LEFT, true, true)
	_mouse(win, _middle(win, "cell", helmet), MOUSE_BUTTON_LEFT, false)
	_check.call(gear.item_in(&"helmet") == &"arm_t1_guardian_helmet" and b.cells[helmet].is_empty(), "a double click wears a helmet")
	_right(win, "cell", _find(b, &"arm_t1_guardian_armor"))
	_check.call(gear.item_in(&"armor") == &"arm_t1_guardian_armor", "a right click wears armor")
	var gloves := _find(b, &"arm_t1_guardian_gloves")
	_drag(win, _middle(win, "cell", gloves), _middle(win, "gear", &"boots"))
	_check.call(gear.item_in(&"gloves") == &"" and gear.item_in(&"boots") == &"" and win.page.message == "That goes in Gloves", "gloves don't go on his feet (%s)" % win.page.message)
	_drag(win, _middle(win, "cell", gloves), _middle(win, "gear", &"gloves"))
	_check.call(gear.item_in(&"gloves") == &"arm_t1_guardian_gloves", "dragged onto their slot they go on")
	_drag(win, _middle(win, "cell", _find(b, &"arm_t1_guardian_boots")), _middle(win, "stage"))
	_check.call(gear.item_in(&"boots") == &"arm_t1_guardian_boots", "boots dropped on the hero go on")
	_right(win, "cell", _find(b, &"arm_t1_duelist_armor"))
	_check.call(gear.item_in(&"armor") == &"arm_t1_guardian_armor" and win.page.message != "", "the Duelist's armor stays in the bag and says why (%s)" % win.page.message)
	_drag(win, _middle(win, "gear", &"boots"), _middle(win, "cell", 17))
	_check.call(gear.item_in(&"boots") == &"" and b.cells[17].get("id") == &"arm_t1_guardian_boots", "a worn piece goes to the slot it is dragged to")
	_right(win, "gear", &"weapon")
	_check.call(gear.item_in(&"weapon") != &"", "the weapon can't be taken off")
	var potion := _find(b, &"pot_hp_small")
	_drag(win, _middle(win, "cell", potion), _middle(win, "cell", 18))
	_check.call(b.cells[18].get("id") == &"pot_hp_small" and b.cells[potion].is_empty(), "a stack moves to an empty slot")
	win.page.hot = win.page.spot("cell", 18)
	hero.hp = hero.max_hp - 10.0
	win._pin()
	_check.call(b.potion_pin == &"pot_hp_small" and b.count(&"pot_hp_small") == 10, "the potion key over a potion keeps it on the key and drinks nothing")
	win.page.hot = win.page.spot("cell", 18)
	win._pin()
	_check.call(b.potion_pin == &"", "and again lets it go")
	hero.hp = hero.max_hp * 0.5
	var drunk := ItemDB.potion_heal(&"pot_hp_small", hero.max_hp) * 0.5
	_right(win, "cell", 18)
	_check.call(b.count(&"pot_hp_small") == 9 and is_equal_approx(hero.hp, hero.max_hp * 0.5 + drunk) and hero.potion_cd > 14.0, "a right click drinks one")
	_drag(win, _middle(win, "cell", 18), Vector2(40, 700))
	_check.call(win.asking.get("n") == 9 and b.count(&"pot_hp_small") == 9, "dragged out of the window it asks first")
	_left(win, "no")
	_check.call(win.asking.is_empty() and b.count(&"pot_hp_small") == 9, "Keep keeps it")
	_drag(win, _middle(win, "cell", 18), Vector2(40, 700))
	b.add(&"pot_hp_small", 2)
	_left(win, "yes")
	_check.call(b.count(&"pot_hp_small") == 2, "Throw away takes the nine it asked about, not two found meanwhile")
	b.remove(&"pot_hp_small", 2)
	var at := _middle(win, "cell", _find(b, &"food_salted_pine_skewer"))
	for how: String in ["close", "right"]:
		_mouse(win, at, MOUSE_BUTTON_LEFT, true)
		var m := InputEventMouseMotion.new()
		m.position = _middle(win, "stage")
		win._on_gui_input(m)
		win.page.hover(m.position)
		var inside: bool = win.page._throwing()
		win.page.hover(Vector2(40, 700))
		_check.call(not win.drag.is_empty() and not inside and win.page._throwing(), "a skewer hangs on the mouse, and only outside the window it says it would be thrown away")
		if how == "close":
			win.close()
			_check.call(saves[0] == 1, "closing after changes saves once (%d)" % saves[0])
			saves[0] = 0
		else:
			_mouse(win, m.position, MOUSE_BUTTON_RIGHT, true)
		_mouse(win, m.position, MOUSE_BUTTON_LEFT, false)
		_check.call(b.count(&"food_salted_pine_skewer") == 3 and hero.meal == &"", "%s lets go of it uneaten" % ("closing" if how == "close" else "a right click"))
		win.open()
	_left(win, "sort")
	var gap := false
	var tidy := true
	for c in b.cells:
		tidy = tidy and (c.is_empty() or not gap)
		gap = gap or c.is_empty()
	_check.call(tidy and ItemDB.type(b.cells[0].id) == "gear", "Sort puts gear first and closes the gaps")
	b.add(&"qitem_ferry_tag", 2)
	b.add(&"mat_crab_carapace", 4)
	_left(win, "tab", InventoryWindow.Tab.MATERIALS)
	_check.call(win.page.spots.filter(func(s: Dictionary) -> bool: return s.kind == "cell").all(func(s: Dictionary) -> bool: return ItemDB.type(s.id) in ["material", "salvage"]), "Materials shows only materials and salvage")
	_left(win, "tab", InventoryWindow.Tab.QUEST)
	_check.call(win.page.spot("quest", &"qitem_ferry_tag").get("n") == 2, "Quest items shows the two tags")
	_left(win, "tab", InventoryWindow.Tab.LOOKS)
	_right(win, "card", &"cos_ferry_hat")
	_check.call(Game.wardrobe().item_in(&"hat") == &"cos_ferry_hat", "a right click wears a look")
	_drag(win, _middle(win, "card", &"cos_dockworker_mantle"), _middle(win, "stage"))
	_check.call(Game.wardrobe().item_in(&"cape") == &"cos_dockworker_mantle", "so does dragging it onto the hero")
	_right(win, "look", &"hat")
	_check.call(Game.wardrobe().item_in(&"hat") == &"", "and a right click on its slot takes it off")
	_left(win, "eye")
	_check.call(not Game.wardrobe().show_helmet, "the helmet's switch hides it")
	_left(win, "tab", InventoryWindow.Tab.BAG)
	b.add(&"arm_sea_gate_bulwark")
	win.page.refresh(hero)
	var told := InventoryTip.describe(win.page.spot("cell", _find(b, &"arm_sea_gate_bulwark")))
	var hp_line: Array = told.filter(func(l: Dictionary) -> bool: return l.get("stat") == "HP")
	_check.call(hp_line.size() == 1 and hp_line[0].value == "+12" and hp_line[0].diff == "+8", "the card compares it with the worn piece (%s)" % [hp_line])
	win.page.tab = InventoryWindow.Tab.LOOKS
	win.page.queue_redraw()
	await tree.process_frame
	win.page.tab = InventoryWindow.Tab.BAG
	win.close()
	_check.call(saves[0] == 1, "and once more after the next changes (%d)" % saves[0])
	win.open()
	tree.get_first_node_in_group("monster_spawner").toggle()
	_check.call(not win.visible, "the spawner shuts it")
	win.open()
	_check.call(win.visible and not tree.get_first_node_in_group("monster_spawner").visible, "and it shuts the spawner")
	hero.state = Hero.State.DEAD
	await tree.process_frame
	await tree.process_frame
	_check.call(not win.visible, "it shuts when he falls")
	win.open()
	_check.call(not win.visible, "and doesn't open while he is down")
	hero.state = Hero.State.MOVE
	Game.save_wanted.disconnect(count)
	# the HUD's part
	var hud := tree.get_first_node_in_group("hud")
	hud._pickups.lines.clear()
	Game.pick_up(&"mat_crab_carapace", 2)
	Game.pick_up(&"mat_crab_carapace", 1)
	Game.pick_up(&"arm_t1_guardian_boots")
	_check.call(hud._pickups.lines.size() == 2 and hud._pickups.lines[0].n == 3, "what he picks up shows, the same thing on one line")
	while b.first_free() >= 0:
		b.add(&"arm_t1_guardian_boots")
	Game.pick_up(&"arm_t1_guardian_boots")
	_check.call(hud._pickups.lines[-1].lost, "a full bag says what stayed behind")
	b.from_save({})
	hud._potion_slot.tick(hero, Rect2(500, 904, 800, 124), 0.0)
	_check.call(hud._potion_slot.count == 0 and hud._potion_slot.id == &"", "no potions: the slot is empty")
	b.add(&"pot_hp_medium", 3)
	hud._potion_slot.tick(hero, Rect2(500, 904, 800, 124), 0.0)
	_check.call(hud._potion_slot.count == 3 and hud._potion_slot.id == &"pot_hp_medium" and hud._potion_slot.key_text == "G", "three medium potions wait on G")


func _story_gear(hero: Hero) -> void:
	SaveManager.restore({})
	Game.story_gear.grant(Equip.PIKE)
	Game.story_gear.grant(Equip.BUCKLER)
	hero.role = Hero.Role.LANCER
	Game.gear_changed.emit()
	hero._set_max_hp(hero.full_hp())
	hero.hp = hero.max_hp
	var b := Game.story_bag
	b.add(&"arm_t1_guardian_armor")
	b.add(&"arm_t2_guardian_armor")
	_check.call(hero.max_hp == 51.0 and hero.shield_defense_bonus == 2.0, "in the story the first kite gives its own +1 HP and +2 DEF (%s, %s)" % [hero.max_hp, hero.shield_defense_bonus])
	_check.call(Game.equip_cell(_find(b, &"arm_t2_guardian_armor")) == "Needs level 4" and Game.equip_cell(_find(b, &"arm_t1_guardian_armor")) == "", "Tier 2 waits for level 4, Tier 1 doesn't")
	_check.call(hero.max_hp == 55.0, "level 1 with Tier 1 armor: 55 HP")
	_check.call(is_equal_approx(hero.effective_attack_mult(), 1.0), "level 1 with the first pike hits at 100%% (%.3f)" % hero.effective_attack_mult())
	Game.story_progress.gain(80000)
	_check.call(hero.max_hp == 63.0 and hero.hp == 63.0, "a level adds its whole 8 HP over the gear (%s/%s)" % [hero.hp, hero.max_hp])
	var up := float(PlayerProgress.row(4).base_hp) - float(PlayerProgress.row(2).base_hp)
	Game.story_progress.gain(PlayerProgress.start_c(4) - Game.story_progress.exp_c)
	_check.call(is_equal_approx(hero.effective_attack_mult(), 9.0 / 6.5), "level 4 hits at 138%% (%.3f)" % hero.effective_attack_mult())
	b.add(&"wpn_t2_pike")
	var tip := InventoryTip.describe({"kind": "cell", "key": _find(b, &"wpn_t2_pike"), "id": &"wpn_t2_pike"})
	_check.call(tip.any(func(l: Dictionary) -> bool: return l.get("stat") == "ATK" and l.value == "+46%" and l.diff == "+23%"), "the Tier 2 pike's card: ATK +46%%, 23%% more than the first (%s)" % [tip])
	Game.equip_cell(_find(b, &"wpn_t2_pike"))
	_check.call(is_equal_approx(hero.effective_attack_mult(), 10.5 / 6.5), "and worn he hits at 162%% (%.3f)" % hero.effective_attack_mult())
	_check.call(hero.max_hp == 63.0 + up and Game.equip_cell(_find(b, &"arm_t2_guardian_armor")) == "", "two levels at once add both, and Tier 2 opens")
	_check.call(Game.unlock_cosmetic(&"cos_dusk_outfit") and Game.story_wardrobe.wear(&"cos_dusk_outfit") and not Game.story_wardrobe.wear(&"cos_dockworker_mantle"), "looks open one by one in the story")


static func _find(b: Inventory, id: StringName) -> int:
	for i in b.cells.size():
		if b.cells[i].get("id") == id:
			return i
	return -1


static func _write(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


static func _wipe() -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(TEST_SAVE.get_file()):
			DirAccess.remove_absolute("user://" + f)
