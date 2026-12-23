extends RefCounted
## The bag, worn gear, looks, potions, drops and their save, for core_check.gd: rules only, no screen.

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
	await _arena_gear(host, hero)
	_potions(hero)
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
		for f: String in [look.get("prop", "")] + look.get("pads", []):
			ok = ok and (f == "" or ResourceLoader.exists("res://assets/props/%s/%s.glb" % [f, f]))
		if not ok:
			odd.append(key)
	_check.call(odd.is_empty(), "every item row is whole and its look is in the project (%s)" % [odd])
	var full := ItemDB.total([&"arm_t2_guardian_helmet", &"arm_t2_guardian_armor", &"arm_t2_guardian_gloves", &"arm_t2_guardian_boots", &"sec_t2_kite"])
	_check.call(full.hp == 27.0 and full.defense == 2.0 and full.shield_defense == 3.0 and is_equal_approx(full.crit_rate, 0.02) and is_equal_approx(full.guard_mult, 1.1),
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
	_check.call(b.pick_potion(8.0) == &"pot_hp_small" and b.pick_potion(11.0) == &"pot_hp_medium" and b.pick_potion(26.0) == &"pot_hp_large" and b.pick_potion(300.0) == &"pot_hp_large",
			"G picks the smallest potion that covers what is missing")
	b.pin_potion(&"pot_seafoam_draught")
	_check.call(b.pick_potion(40.0) == &"pot_seafoam_draught", "a pinned one goes first")
	b.remove(&"pot_seafoam_draught", 2)
	_check.call(b.pick_potion(40.0) == &"pot_hp_large" and b.potion_pin == &"pot_seafoam_draught", "until it runs out, and the pin stays for the next")


func _wardrobe() -> void:
	var w := Wardrobe.new()
	_check.call(w.is_unlocked(&"cos_castaway") and not w.wear(&"cos_pine_cape") and w.item_in(&"cape") == &"", "a new hero has only his castaway clothes")
	_check.call(w.unlock(&"cos_pine_cape") and not w.unlock(&"cos_pine_cape") and w.wear(&"cos_pine_cape"), "a look unlocks once, then it can be worn")
	w.take_off(&"cape")
	_check.call(w.item_in(&"cape") == &"" and w.is_unlocked(&"cos_pine_cape"), "taking it off keeps it")
	_check.call(Wardrobe.all().size() == 8, "there are 8 looks")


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
	_check.call(hero.max_hp == 100.0 and hero.effective_defense() == Game.tuning.hero_base_defense + 4.0, "the arena Guardian starts at his 100 HP and DEF 5")
	_check.call(Game.equip_cell(_find(b, &"arm_t1_duelist_armor")) == "Only for the Duelist", "a Guardian can't wear the Duelist's armor")
	hero.hp = 60.0
	for slot: String in ["helmet", "armor", "gloves", "boots"]:
		Game.equip_cell(_find(b, StringName("arm_t1_guardian_" + slot)))
	_check.call(hero.max_hp == 111.0 and hero.effective_defense() == 5.0 and is_equal_approx(hero.crit_rate, Game.tuning.crit_chance + 0.01) and hero.hp == 60.0,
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
	Game.equip_cell(_find(b, &"sec_t1_driftwood_knot"))
	_check.call(hero.max_mp == Hero.MP_MAX + 2.0 and hero.max_hp == 101.0 and not hero.has_shield_equipped(), "his charm gives HP and MP and is no shield")
	_check.call(Game.take_off(&"shield") == "" and b.count(&"sec_t1_driftwood_knot") == 1 and hero.max_hp == 100.0, "and it comes off")
	hero.switch_class(Hero.Role.FISTS)
	_check.call(Game.gear().worn().is_empty() and hero.max_hp == 100.0 and Game.equip_cell(_find(b, &"arm_t2_guardian_boots")) != "", "bare fists wear nothing")
	hero.switch_class(Hero.Role.LANCER)
	_check.call(Game.gear().item_in(&"shield") == &"sec_t2_kite" and Game.gear().item_in(&"armor") == &"arm_t1_guardian_armor", "back to Guardian: his pieces are back on")

	# the F3 gear switch stands for a whole set
	var panel := host.get_tree().get_first_node_in_group("arena_stats_panel")
	panel.set_gear_tier(3)
	_check.call(hero.max_hp == 145.0 and hero.effective_defense() == 7.0, "the F3 gear switch leaves worn pieces out (%s)" % hero.max_hp)
	panel.set_gear_tier(-1)
	_check.call(hero.max_hp > 111.0 and hero.effective_defense() == 5.0, "and puts them back (%s HP)" % hero.max_hp)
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


func _potions(hero: Hero) -> void:
	SaveManager.restore({})
	hero.switch_class(Hero.Role.LANCER)
	hero.reset_arena_stats()
	var b := Game.arena_bag
	hero.potion_cd = 0.0
	_check.call(hero.use_potion() == "HP is already full" and b.count(&"pot_hp_small") == 10, "at full HP G wastes nothing")
	hero.hp = 70.0
	_check.call(hero.use_potion() == "" and hero.hp == 100.0 and b.count(&"pot_hp_large") == 2, "30 HP short: G drinks the large one (%s)" % hero.hp)
	hero.hp = 95.0
	_check.call(hero.use_potion(&"pot_hp_small").begins_with("Next potion") and b.count(&"pot_hp_small") == 10 and hero.potion_cd == 10.0, "10 s between potions, whichever")
	hero._tick_supplies(10.0)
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
	_check.call(hero.max_hp == 51.0 and hero.shield_defense_bonus == 3.0, "in the story the first kite gives its own +1 HP and +3 DEF (%s, %s)" % [hero.max_hp, hero.shield_defense_bonus])
	_check.call(Game.equip_cell(_find(b, &"arm_t2_guardian_armor")) == "Needs level 4" and Game.equip_cell(_find(b, &"arm_t1_guardian_armor")) == "", "Tier 2 waits for level 4, Tier 1 doesn't")
	_check.call(hero.max_hp == 55.0, "level 1 with Tier 1 armor: 55 HP")
	Game.story_progress.gain(80000)
	_check.call(hero.max_hp == 63.0 and hero.hp == 63.0, "a level adds its whole 8 HP over the gear (%s/%s)" % [hero.hp, hero.max_hp])
	var up := float(PlayerProgress.row(4).base_hp) - float(PlayerProgress.row(2).base_hp)
	Game.story_progress.gain(PlayerProgress.start_c(4) - Game.story_progress.exp_c)
	_check.call(hero.max_hp == 63.0 + up and Game.equip_cell(_find(b, &"arm_t2_guardian_armor")) == "", "two levels at once add both, and Tier 2 opens")
	_check.call(Game.unlock_cosmetic(&"cos_dusk_outfit") and Game.story_wardrobe.wear(&"cos_dusk_outfit") and not Game.story_wardrobe.wear(&"cos_pine_cape"), "looks open one by one in the story")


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
