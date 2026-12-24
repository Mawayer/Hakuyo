extends Node
## Global game services (autoload "Game"):
## tuning access + live reload, quality presets, render-scale cap, pause,
## debug toggles, screenshots, perf overlay, shared toon/outline materials.

signal tuning_reloaded
signal debug_draw_changed(enabled: bool)
signal quality_changed(quality: int)
## A short on-screen note (the HUD shows it for a moment), e.g. after a quick-tune key.
signal note_posted(text: String)
## The hero where the player is now reached a new level.
signal hero_leveled(level: int)
## Something worth keeping happened: SaveManager writes the slot.
signal save_wanted
## The hero where the player is now changed a worn piece or a look.
signal gear_changed
## A kill put this in his bag, or would have if there were room.
signal looted(id: StringName, n: int)
signal bag_full(id: StringName)

enum Quality { LOW, MEDIUM }

const TUNING_PATH := "res://config/tuning.tres"
const SCREENSHOT_DIR := "user://screenshots"
const Equipment := preload("res://scripts/core/equipment.gd")
const TOON_SHADER := preload("res://shaders/toon.gdshader")
const OUTLINE_SHADER := preload("res://shaders/outline.gdshader")

var tuning: CombatTuning
var quality := Quality.MEDIUM
var debug_draw := false
## True when launched for automated capture/benchmark: no focus-loss pause.
var automated := false
## The old controls: the mouse aims attacks and skills (F10 or --mouse-aim). Off, the hero faces
## the WASD direction only. The tools that aim the hero through aim_override turn it on.
var mouse_facing := false
## Hybrid (the default, with mouse_facing off): a skill turns the hero to the cursor as it
## is cast. Off: skills go the facing way too (WASD only).
var cast_to_cursor := true
## --tera-cam: start on the over-the-shoulder camera (V switches in game).
var start_ots_camera := false

const SETTINGS := "user://settings.cfg"
var combo_hint := true  ## see set_combo_hint
var camera_shake := 1.0  ## see set_camera_shake
var music_volume := 1.0  ## see set_music_volume
var fight_camera := true  ## see set_fight_camera
var strafe_facing := true  ## see set_strafe_facing
## The toon shader that also marks its pixels in the stencil buffer. The hero wears it, so an enemy winding up
## behind him can show through him and nothing else (shaders/seen_through.gdshader).
var hero_toon_shader := _marked(TOON_SHADER)

## The class the arena starts on: 1 fists (default), 2 Lancer (`--pike`), 3 Swordsman.
var start_class := 1
## Arena boss mode: `--boss` spawns Boss 1 (The Bell Warden, 2,700 HP preset by default).
var start_boss := false
var boss_hp_override := -1.0
## Arena companion mode: `--shiori` spawns Shiori (AI follower healer, combinable with --boss).
var start_shiori := false

## Stats edited in the arena panel (F3): slot -> {stat: value}. Memory only, so it lasts
## until the game closes, across restarts.
var arena_stats := {}
var arena_stats_open := false
## The story hero's gear: nothing at a new game (D82), filled by grant_item().
var story_gear := Equipment.new()
## The combat arena's own gear (D81): both equipped, and nothing done here reaches the story.
var arena_gear := Equipment.new()
## Bags and looks, split the same way.
var story_bag := Inventory.new()
var arena_bag := Inventory.new()
var story_wardrobe := Wardrobe.new()
var arena_wardrobe := Wardrobe.new()
var loot_rng := RandomNumberGenerator.new()
## Level, EXP and coins, split like the gear: the story hero's, and the arena's own (D81).
var story_progress := PlayerProgress.new()
## Region 1's story: his name, quests under way, and what was done and decided.
var story := StoryLog.new()
## While he lives a statue's memory he carries its weapons; his own gear waits here, and is what gets saved.
var kept_gear: Equipment
## A scene or a talk that needs him still: no walking, no evading, no attacks.
var hero_held := false
var arena_progress := PlayerProgress.new()
var last_death_loss := 0  ## EXP the last death took, in hundredths, for the death card
var quests_done := 0  ## the number of the last finished story quest
var arena_gear_tier := -1  ## the F3 panel's gear switch (D151): 0 to 3, or -1 for the arena's own stats
var arena_gear_role := -1  ## the class those gear stats were put on for: they outlive the hero on a restart
## Skill id -> bool, over the rules below, for the tests.
var skill_unlock_overrides := {}
## F3 "Skill locks": the arena opens skills by its own level too, to try the unlock order there.
var arena_skill_locks := false
var _mouse_blockers := {}

var outline_material: ShaderMaterial
var _toon_materials: Array[WeakRef] = []

var _cli_screenshot_path := ""
var _cli_screenshot_delay := 1.5

var _overlay_layer: CanvasLayer
var _perf_label: Label
var _pause_panel: Control
var _quit_button: Button
var _place_button: Button
var _settings_button: Button
var settings_page: SettingsPage
var _save_failed := false
var _perf_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg in ["--mouse-aim", "--measure-hits", "--gait-check", "--benchmark", "--autopilot"]:
			mouse_facing = true
	_load_tuning()
	arena_wardrobe.all_open = true
	reset_arena_kit()
	for w: Wardrobe in [story_wardrobe, arena_wardrobe]:
		w.changed.connect(func() -> void:
			if w == wardrobe():
				gear_changed.emit())
	for p: PlayerProgress in [story_progress, arena_progress]:
		p.leveled_up.connect(_on_leveled_up.bind(p))
	outline_material = ShaderMaterial.new()
	outline_material.shader = OUTLINE_SHADER
	_build_overlay()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			_cli_screenshot_path = arg.get_slice("=", 1)
			automated = true
		elif arg.begins_with("--screenshot-delay="):
			_cli_screenshot_delay = float(arg.get_slice("=", 1))
		elif arg == "--low":
			quality = Quality.LOW
		elif arg == "--pike":  # the arena starts on the Lancer (pike and shield) instead of fists
			start_class = 2
		elif arg == "--boss":
			start_boss = true
		elif arg == "--shiori":
			start_shiori = true
		elif arg == "--tera-cam":
			start_ots_camera = true
		elif arg.begins_with("--boss-hp="):
			boss_hp_override = float(arg.get_slice("=", 1))
		elif arg == "--debug":
			debug_draw = true
		elif arg == "--benchmark" or arg == "--autopilot":
			automated = true
			var bm: Node = load("res://scripts/core/benchmark.gd").new()
			bm.set("measure", arg == "--benchmark")
			add_child.call_deferred(bm)
		elif arg in ["--class-check", "--class-film", "--core-check", "--view-check", "--boss-check", "--shiori-check", "--hud-film", "--gear-film", "--hero-film", "--story-check", "--gate-check", "--cave-run", "--story-film"]:
			automated = true
			var runner := "res://tools/%s.gd" % arg.trim_prefix("--").replace("-", "_")
			add_child.call_deferred(load(runner).new())
		elif arg.begins_with("--visual-film"):
			automated = true
			add_child.call_deferred(load("res://tools/visual_film.gd").new())
		elif arg == "--measure-hits" or arg == "--gait-check":
			automated = true
			add_child.call_deferred(load("res://scripts/core/measure_hits.gd").new())
		elif arg == "--bake-moves":
			automated = true
			add_child.call_deferred(load("res://tools/pose_baker.gd").new())
		elif arg == "--bake-clips":
			automated = true
			add_child.call_deferred(load("res://tools/clip_baker.gd").new())
	strafe_facing = not automated  # a bot walks and strikes with keys alone; its cursor points nowhere
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		combo_hint = bool(cfg.get_value("ui", "combo_hint", str(cfg.get_value("ui", "chain_prompt_mode", "")) != "off"))  # the old setting
		camera_shake = clampf(float(cfg.get_value("camera", "shake", 1.0)), 0.0, 1.0)
		fight_camera = bool(cfg.get_value("camera", "fight_view", true))
		strafe_facing = bool(cfg.get_value("controls_mode", "strafe_facing", true))
		Controls.load_saved(cfg)
		music_volume = clampf(float(cfg.get_value("audio", "music", 1.0)), 0.0, 1.0)
	get_tree().root.size_changed.connect(_apply_render_scale)
	_apply_quality()
	if _cli_screenshot_path != "":
		_take_cli_screenshot.call_deferred()


## 0 keeps the camera still on every hit, 1 is the full push, shake and zoom. Saved for the next launch,
## except in automated runs.
func set_camera_shake(amount: float) -> void:
	camera_shake = clampf(amount, 0.0, 1.0)
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("camera", "shake", camera_shake)
		cfg.save(SETTINGS)


## 0 is no music, 1 is as it was mixed. Saved like the shake.
func set_music_volume(amount: float) -> void:
	music_volume = clampf(amount, 0.0, 1.0)
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("audio", "music", music_volume)
		cfg.save(SETTINGS)


## Whether the view over the shoulder steps back in a fight (D197). Saved like the shake.
func set_fight_camera(on: bool) -> void:
	fight_camera = on
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("camera", "fight_view", on)
		cfg.save(SETTINGS)


## Whether the hero watches the pointer while he walks in the combat stance (D227); off, he faces the way he walks.
## Saved like the shake.
func set_strafe_facing(on: bool) -> void:
	strafe_facing = on
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("controls_mode", "strafe_facing", on)
		cfg.save(SETTINGS)


## Whether the skill bar lights up the next skill of an open combo (D208). Saved for the next launch, except
## in automated runs.
func set_combo_hint(on: bool) -> void:
	combo_hint = on
	if not automated:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS)
		cfg.set_value("ui", "combo_hint", on)
		cfg.save(SETTINGS)
	note_posted.emit("Combo hint: %s" % ("on" if on else "off"))


# ---------------------------------------------------------------- tuning
func _load_tuning() -> void:
	var res := ResourceLoader.load(TUNING_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res is CombatTuning:
		tuning = res
	else:
		push_warning("[Game] %s missing or invalid - using defaults." % TUNING_PATH)
		tuning = CombatTuning.new()


func reload_tuning() -> void:
	_load_tuning()
	_apply_quality()
	tuning_reloaded.emit()
	print("[Game] tuning.tres reloaded")


# ---------------------------------------------------------------- materials
## Creates a per-actor toon material. Flash/dissolve are per-instance uniforms.
func make_toon_material(albedo: Texture2D = null, color := Color.WHITE, hero := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = hero_toon_shader if hero else TOON_SHADER
	mat.set_shader_parameter("albedo_color", color)
	if albedo:
		mat.set_shader_parameter("albedo_texture", albedo)
	mat.next_pass = outline_material if quality != Quality.LOW else null
	_toon_materials.append(weakref(mat))
	return mat


static func _marked(shader: Shader) -> Shader:
	var out := Shader.new()
	out.code = shader.code.replace("render_mode ", "#define HERO\nstencil_mode write, compare_always, 1;\nrender_mode ")
	return out


# ---------------------------------------------------------------- quality
func set_quality(q: int) -> void:
	quality = q
	_apply_quality()
	quality_changed.emit(quality)


func _apply_quality() -> void:
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == Quality.LOW else Viewport.MSAA_2X
	var alive: Array[WeakRef] = []
	for w in _toon_materials:
		var mat := w.get_ref() as ShaderMaterial
		if mat:
			mat.next_pass = outline_material if quality != Quality.LOW else null
			alive.append(w)
	_toon_materials = alive
	_apply_render_scale()


func _apply_render_scale() -> void:
	var vp := get_viewport()
	var win_h := float(maxi(DisplayServer.window_get_size().y, 1))
	var cap := clampf(float(tuning.max_render_height) / win_h, 0.25, 1.0)
	var factor := tuning.low_render_scale if quality == Quality.LOW else 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(minf(cap, 1.0) * factor, 0.25, 1.0)


func quality_name() -> String:
	return "Low" if quality == Quality.LOW else "Medium"


# ---------------------------------------------------------------- gear
## The gear in use where the hero is now. The hero picks a change up on his next free tick.
func gear() -> Equipment:
	return arena_gear if in_arena() else story_gear


## A weapon (the sword or the pike) is equipped. The name is older than the pike.
func has_sword() -> bool:
	return gear().item_in(Equipment.WEAPON) != &""


## The equipped weapon's prop section in assets.cfg (prop_sword, prop_pike), or &"".
func weapon_prop() -> StringName:
	return Equipment.PROP_OF.get(ItemDB.role_of(gear().item_in(Equipment.WEAPON)), &"")


func has_shield() -> bool:
	return gear().item_in(Equipment.SHIELD) != &""


## For a story quest: gives the item and, the first time, equips it. The piece of his class it takes the
## place of goes to the bag.
func grant_item(id: StringName) -> void:
	var slot := ItemDB.slot(id)
	var old := story_gear.item_in(slot)
	story_gear.grant(id)
	if old != &"" and story_gear.item_in(slot) != old and ItemDB.role_of(old) == ItemDB.role_of(id):
		story_gear.release(old)
		story_bag.keep(old)
	gear_changed.emit()


## Puts an owned item in its slot.
func equip_item(id: StringName) -> bool:
	return gear().equip(id)


## A new game: nothing owned, every slot empty.
func reset_story_gear() -> void:
	story_gear = Equipment.new()


func bag() -> Inventory:
	return arena_bag if in_arena() else story_bag


func wardrobe() -> Wardrobe:
	return arena_wardrobe if in_arena() else story_wardrobe


## The class the hero starts a scene with: the arena's launch flag, or the one chosen at the shrine.
func first_role() -> int:
	if in_arena():
		return start_class
	return {"guardian": Hero.Role.LANCER, "duelist": Hero.Role.SWORDSMAN}.get(str(story.flag("class")), Hero.Role.FISTS)


## The class as the item table spells it; bare fists are "".
static func role_name(role: int) -> StringName:
	return {Hero.Role.LANCER: &"guardian", Hero.Role.SWORDSMAN: &"duelist"}.get(role, &"")


func hero_role() -> StringName:
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	return role_name(hero.role) if hero else &""


## What the worn gear gives. shield_defense is the whole bonus of a carried shield. In the arena the
## lent first weapon and shield are part of its fixed 100 HP and DEF 5 (D90), so there the shield gives
## no HP, and its defense makes room for the armor's until the plan's totals (D151) are met. The F3 gear
## switch stands for a whole set, so it leaves what is worn out.
func gear_totals() -> Dictionary:
	if not in_arena():
		return ItemDB.total(gear().worn())
	var out := ItemDB.total(gear().worn() if arena_gear_tier < 0 else [])
	if arena_gear_tier < 0 and gear().item_in(Equipment.SHIELD) == Equipment.BUCKLER:
		out.hp -= float(ItemDB.stats(Equipment.BUCKLER).hp)
	out.shield_defense = maxf(out.shield_defense, tuning.hero_shield_defense_bonus - out.defense)
	return out


## Why the hero can't wear this now, or "" when he can. Levels don't count in the arena.
func wear_problem(id: StringName) -> String:
	var role := ItemDB.role_of(id)
	if role != &"" and role != hero_role():
		return "Only for the %s" % String(role).capitalize()
	if not in_arena() and progress().level < int(ItemDB.row(id).get("level", 1)):
		return "Needs level %d" % int(ItemDB.row(id).level)
	return ""


## Wears the piece in a bag cell; what it replaces takes that cell. Returns why not, or "".
func equip_cell(at: int) -> String:
	var b := bag()
	if at < 0 or at >= b.cells.size() or b.cells[at].is_empty():
		return "Nothing there"
	var id: StringName = b.cells[at].id
	if not Equipment.is_gear(id):
		return "Can't be worn"
	var problem := wear_problem(id)
	if problem != "":
		return problem
	var old := gear().put_on(id)
	b.cells[at] = {} if old == &"" else {"id": old, "n": 1}
	b.changed.emit()
	gear_changed.emit()
	return ""


## Takes a worn piece off into the bag: into cell `to` when it is free, or in trade for a piece of the
## same slot lying there. A class never lets go of its weapon, nor the Guardian of his shield.
func take_off(slot: StringName, to := -1) -> String:
	var id := gear().item_in(slot)
	if id == &"":
		return "Nothing there"
	var b := bag()
	if to >= 0 and to < b.cells.size() and not b.cells[to].is_empty():
		if ItemDB.slot(b.cells[to].id) == slot and Equipment.is_gear(b.cells[to].id):
			return equip_cell(to)
		to = -1
	if slot == Equipment.WEAPON or (slot == Equipment.SHIELD and ItemDB.role_of(id) == &"guardian"):
		return "Swap it for another, he never goes without"
	if to < 0 or to >= b.slots():
		to = b.first_free()
	if to < 0:
		return "Your bag is full"
	b.cells[to] = {"id": gear().take_off(slot), "n": 1}
	b.changed.emit()
	gear_changed.emit()
	return ""


## Opens a look for the story hero: a boss's, a request's or the shop's.
func unlock_cosmetic(id: StringName) -> bool:
	if not story_wardrobe.unlock(id):
		return false
	save_wanted.emit()
	return true


## The arena's own things at a new game: both classes' first weapons and Tier 1 sets, and supplies.
func reset_arena_kit() -> void:
	arena_gear.from_save({})
	arena_gear.grant(Equipment.SWORD)
	arena_gear.grant(Equipment.PIKE, false)  # the Guardian's weapon (switch_class equips it)
	arena_gear.grant(Equipment.BUCKLER)
	arena_wardrobe.from_save({})
	arena_bag.from_save({})
	for it: Array in [[&"pot_hp_small", 10], [&"pot_hp_medium", 5], [&"pot_hp_large", 3], [&"pot_seafoam_draught", 5], [&"food_salted_pine_skewer", 3]]:
		arena_bag.add(it[0], it[1])
	for role: String in ["guardian", "duelist"]:
		for slot: String in ["helmet", "armor", "gloves", "boots"]:
			arena_bag.add(StringName("arm_t1_%s_%s" % [role, slot]))
	arena_bag.add(&"sec_t1_driftwood_knot")
	arena_bag.sort()


## After loading: a class that came back without a weapon or shield gets its first ones again.
func fill_arena_starters() -> void:
	for id: StringName in [Equipment.SWORD, Equipment.PIKE, Equipment.BUCKLER]:
		if not arena_gear.has_for(ItemDB.slot(id), ItemDB.role_of(id)):
			arena_gear.grant(id, false)


## F3 "Arena supplies": every bag upgrade, full supplies, and everything the class can wear that has a look
## of its own: Tiers 1 and 2, the rares and every weapon. The other class's loose pieces make room; they come
## back when it asks.
func arena_supplies() -> void:
	for up: Dictionary in DataDB.table(&"items").bag.upgrades:
		arena_bag.add_upgrade(up.id)
	for it: Array in [[&"pot_hp_small", 20], [&"pot_hp_medium", 20], [&"pot_hp_large", 10], [&"pot_seafoam_draught", 10], [&"food_salted_pine_skewer", 5]]:
		arena_bag.add(it[0], maxi(it[1] - arena_bag.count(it[0]), 0))
	var role := hero_role()
	if role != &"":
		for i in arena_bag.cells.size():
			var there: StringName = arena_bag.cells[i].get("id", &"")
			if Equipment.is_gear(there) and ItemDB.role_of(there) != role:
				arena_bag.cells[i] = {}
		for id in Loot.arena_pool(role):
			if arena_bag.count(id) == 0 and not arena_gear.owns(id) and arena_bag.add(id) > 0:
				note_posted.emit("Your bag is full")
				return
	note_posted.emit("Arena supplies added")


# ---------------------------------------------------------------- level, EXP and coins
func in_arena() -> bool:
	return get_tree().get_first_node_in_group("combat_arena") != null


## The level, EXP and coins in play where the hero is now.
func progress() -> PlayerProgress:
	return arena_progress if in_arena() else story_progress


## HP before gear: the level's in the story, fixed in the arena so its fights stay comparable.
func hero_base_hp() -> float:
	return tuning.hero_max_hp if in_arena() else float(PlayerProgress.row(story_progress.level).base_hp)


## The hit all of his damage numbers are written for: level 1's 3 to 7 with a first weapon's +1 to +2.
const FIRST_HIT := 6.5


## What level and weapon make of every hit (D193): 1.0 at level 1 with a first weapon. The arena stays at level 1's,
## so its fights stay comparable, but a better weapon counts there; its F3 gear switch leaves the worn one out.
func damage_growth() -> float:
	return growth_at(1 if in_arena() else story_progress.level, &"" if in_arena() and arena_gear_tier >= 0 else gear().item_in(Equipment.WEAPON))


static func growth_at(level: int, weapon := &"") -> float:
	var at := PlayerProgress.row(level)
	return ((float(at.weapon_min) + float(at.weapon_max)) * 0.5 + ItemDB.weapon_hit(weapon)) / FIRST_HIT


func on_monster_killed(m: Monster) -> void:
	if m.has_meta("memory"):  # it fell a long time ago
		return
	var p := progress()
	var had := Vector2i(p.exp_c, p.coins)
	if m.clears_dungeon != &"":
		var bosses := p.clears.size()
		p.clear_dungeon(m.clears_dungeon, m.difficulty)
		if p.clears.size() > bosses:
			note_posted.emit("+1 skill point")
		save_wanted.emit()
	else:
		p.reward_kill(m.reward_tier, m.reward_kind(), randf(), m.kill_exp_mult)
		for drop in Loot.roll(m.reward_tier, m.reward_kind(), hero_role(), loot_rng):
			pick_up(drop.id, drop.n)
	var got := p.exp_c - had.x
	if got > 0:
		Fx.text(m.global_position + Vector3(0, 0.75, 0), "+%s EXP" % exp_text(got), HudKit.GOLD, 0.8, 1.1)


## Puts found things in the bag. What doesn't fit is lost until there are drops on the ground.
func pick_up(id: StringName, n := 1) -> void:
	var left := bag().add(id, n)
	if left < n:
		looted.emit(id, n - left)
	if left > 0:
		bag_full.emit(id)


## Hands a quest's EXP and coins over, once. The story's quests also open skills.
func complete_quest(id: String) -> bool:
	if not story_progress.complete_quest(id):
		return false
	quests_done = maxi(quests_done, story_progress.story_quests_done())
	save_wanted.emit()
	return true


func on_hero_died() -> void:
	last_death_loss = progress().lose_on_death()
	save_wanted.emit()


func _on_leveled_up(level: int, p: PlayerProgress) -> void:
	if p == progress():
		hero_leveled.emit(level)
	save_wanted.emit()


## Hundredths as the player reads them: 1310, 0.2, 1.5.
static func exp_text(exp_c: int) -> String:
	return HudKit.number(exp_c / 100) if exp_c % 100 == 0 else str(exp_c / 100.0)


# ---------------------------------------------------------------- skills
## The combat arena keeps every skill of the class open (D81) unless arena_skill_locks is on; elsewhere
## SkillCatalog says when each opens. Bare fists never have Quickening.
func is_skill_unlocked(id: StringName, role: int) -> bool:
	if not SkillCatalog.has(id):
		return true
	if id == &"quickening" and role == Hero.Role.FISTS:
		return false
	if skill_unlock_overrides.has(id):
		return skill_unlock_overrides[id]
	if in_arena():
		return not arena_skill_locks or arena_progress.level >= SkillCatalog.unlock_level(id)
	return skill_quests() >= SkillCatalog.unlock_quest(id) and story_progress.level >= SkillCatalog.unlock_level(id)


## The story quests that count for skills. Quest 2's class is his from the moment he takes up the weapon,
## and he borrows one in the statues' memories, both before the quest is handed in.
func skill_quests() -> int:
	return maxi(quests_done, 2) if kept_gear != null or str(story.flag("class")) in ["guardian", "duelist"] else quests_done


## The campaign calls these when the hero walks into a dungeon and when a shrine brings him back;
## today the arena's boss fight is the one dungeon.
func on_dungeon_entered(hero: Hero) -> void:
	hero.reset_quickening()


func on_shrine_respawn(hero: Hero) -> void:
	hero.reset_quickening()


# ---------------------------------------------------------------- input
## A UI panel under the mouse claims the mouse buttons, so clicking it doesn't attack.
func register_mouse_blocker(id: StringName, blocked: bool) -> void:
	if blocked:
		_mouse_blockers[id] = true
	else:
		_mouse_blockers.erase(id)


func is_mouse_locked() -> bool:
	return not _mouse_blockers.is_empty()


## A screen over the whole view (the skill window or the inventory) takes the skill keys too; a panel
## under the mouse takes only the mouse buttons.
func is_modal_open() -> bool:
	return get_tree().get_nodes_in_group("modal_window").any(func(w: Node) -> bool: return w.visible)


## One screen at a time: closes every other one.
func close_modals(but: Node = null) -> void:
	for w in get_tree().get_nodes_in_group("modal_window"):
		if w != but and w.visible:
			w.close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if settings_page.visible:
			show_settings(false)
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_toggle"):
		toggle_camera()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("restart"):
		var hero := get_tree().get_first_node_in_group("hero")
		if hero and hero.state == hero.State.DEAD:
			restart()
			return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			var lab := get_tree().get_first_node_in_group("movement_lab")
			if lab:
				lab.toggle()
		KEY_F2:
			debug_draw = not debug_draw
			debug_draw_changed.emit(debug_draw)
		KEY_F3:
			# the combat arena has the stats panel (with its own perf lines); elsewhere read-only perf
			var panel := get_tree().get_first_node_in_group("arena_stats_panel")
			if panel:
				_perf_label.visible = false
				panel.toggle()
			else:
				_perf_label.visible = not _perf_label.visible
		KEY_F4:
			set_quality(Quality.MEDIUM if quality == Quality.LOW else Quality.LOW)
		KEY_F6:
			reload_tuning()
		KEY_F7:
			for m in get_tree().get_nodes_in_group("enemy"):
				m.passive = not m.passive
				print("[Game] monster passive: %s" % m.passive)
		KEY_F8:
			var hero := get_tree().get_first_node_in_group("hero")
			if hero:
				hero.god_mode = not hero.god_mode
				print("[Game] god mode: %s" % hero.god_mode)
		KEY_F9:
			for m in get_tree().get_nodes_in_group("enemy"):
				m.respawn()
		KEY_F10:
			if is_ots():
				note_posted.emit("Aim modes apply to the isometric camera (V to switch)")
			else:
				cycle_aim_mode()
		KEY_F11:
			_toggle_fullscreen()
		KEY_F12:
			save_screenshot()
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var step := 0.1 if key.physical_keycode == KEY_BRACKETRIGHT else -0.1
			tuning.move_speed = snappedf(clampf(tuning.move_speed + step, 1.0, 6.0), 0.05)
			_sync_lab()
			note_posted.emit("Move speed %.2f m/s   ( [ slower  ] faster;  F1 > Save keeps it )" % tuning.move_speed)


func _sync_lab() -> void:
	var lab := get_tree().get_first_node_in_group("movement_lab")
	if lab and lab.has_method("_sync_from_tuning"):
		lab._sync_from_tuning()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not automated:
		Controls.release_all()
		set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Engine.time_scale = 1.0


# ---------------------------------------------------------------- camera and cursor
func _camera_rig() -> Node:
	return get_tree().get_first_node_in_group("camera_rig")


func is_ots() -> bool:
	var rig := _camera_rig()
	return rig != null and rig.is_ots()


func toggle_camera() -> void:
	var rig := _camera_rig()
	if rig == null or get_tree().paused or rig.talking():
		return
	rig.toggle_mode()
	note_posted.emit("Camera: over the shoulder  (%s back)" % HudKit.key_caption(Controls.key_label(&"camera_toggle")) if rig.is_ots() else "Camera: isometric")


## True while free_look is held (D227): in either camera the mouse turns the view round the hero, who goes on as he was.
func free_look_wanted() -> bool:
	if not Input.is_action_pressed("free_look") or get_tree().paused or hero_held or is_modal_open():
		return false
	var rig := _camera_rig()
	return rig != null and not rig.talking()


## True while the mouse turns the camera, over the shoulder or with free_look held: not paused, and no panel open
## (holding camera_turn turns it with one open). Nothing frees the cursor but Esc and the windows.
func mouse_look_wanted() -> bool:
	if free_look_wanted():
		return true
	if not is_ots() or get_tree().paused:
		return false
	if is_modal_open():
		return false  # it covers the view: nothing to turn
	if Input.is_action_pressed("camera_turn"):
		return true
	for group in [&"movement_lab", &"arena_stats_panel", &"monster_spawner"]:
		var panel := get_tree().get_first_node_in_group(group)
		if panel and panel.visible:
			return false
	return true


## Where the cursor was when camera_turn or free_look took it (INF = it did not).
var _cursor_was := Vector2.INF


## The one owner of the mouse mode. Automated runs and an unfocused window never capture.
func _sync_mouse_mode() -> void:
	var capture := mouse_look_wanted() and not automated and DisplayServer.window_is_focused()
	if capture and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		var rig := _camera_rig()
		rig.ignore_next_motion()
		_cursor_was = get_viewport().get_mouse_position() if Input.is_action_pressed("camera_turn") or free_look_wanted() else Vector2.INF
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not capture and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _cursor_was != Vector2.INF:  # back to the slider it left, not to the window's centre
			Input.warp_mouse(get_viewport().get_screen_transform() * _cursor_was)
			_cursor_was = Vector2.INF


# ---------------------------------------------------------------- restart
func restart() -> void:
	TimeManager.clear_all()
	set_paused(false)
	hero_held = false
	get_tree().reload_current_scene()


## To another scene: the island, the cave or the combat arena.
func travel(scene: String) -> void:
	TimeManager.clear_all()
	set_paused(false)
	hero_held = false
	_mouse_blockers.clear()
	save_wanted.emit()
	get_tree().change_scene_to_file.call_deferred(scene)


# ---------------------------------------------------------------- pause
func is_pause_shown() -> bool:
	return _pause_panel.visible


func toggle_pause() -> void:
	set_paused(not get_tree().paused)


func set_paused(p: bool) -> void:
	get_tree().paused = p
	_pause_panel.visible = p
	_save_failed = false
	_quit_button.text = "Save & Quit"
	_place_button.text = "Play the story" if in_arena() else "Go to the arena"
	show_settings(false)
	if p:
		Controls.release_all()


# ---------------------------------------------------------------- overlay
func _build_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_perf_label = Label.new()
	_perf_label.position = Vector2(1500, 20)
	_perf_label.size = Vector2(400, 160)
	_perf_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ls := LabelSettings.new()
	ls.font_size = 22
	ls.font_color = Color(1, 1, 1)
	ls.outline_size = 6
	ls.outline_color = Color(0.1, 0.05, 0.15, 0.9)
	_perf_label.label_settings = ls
	_perf_label.visible = false
	_overlay_layer.add_child(_perf_label)

	_pause_panel = ColorRect.new()
	(_pause_panel as ColorRect).color = Color("0c0d1a99")
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_panel.draw.connect(_draw_pause)
	_pause_panel.visible = false
	_overlay_layer.add_child(_pause_panel)
	_quit_button = HudKit.button("Save & Quit", 280.0)
	_quit_button.position = Vector2(820, 668)
	_quit_button.pressed.connect(_on_quit_pressed)
	_pause_panel.add_child(_quit_button)
	_place_button = HudKit.button("Play the story", 280.0)
	_place_button.position = Vector2(820, 740)
	_place_button.pressed.connect(func() -> void: travel("res://scenes/dusk_coast.tscn" if in_arena() else "res://scenes/main.tscn"))
	_pause_panel.add_child(_place_button)
	_settings_button = HudKit.button("Settings", 280.0)
	_settings_button.position = Vector2(820, 812)
	_settings_button.pressed.connect(show_settings.bind(true))
	_pause_panel.add_child(_settings_button)
	settings_page = SettingsPage.new()
	settings_page.closed.connect(show_settings.bind(false))
	_pause_panel.add_child(settings_page)


## Turns the pause card to its settings and back.
func show_settings(on: bool) -> void:
	if on:
		settings_page.open()
	elif settings_page.visible:
		settings_page.close()  # comes back here through its signal
		return
	_quit_button.visible = not on
	_settings_button.visible = not on
	_place_button.visible = not on and kept_gear == null  # not out of a memory, with its borrowed weapon
	_pause_panel.queue_redraw()


## A save that fails keeps the game open; a second click leaves without it.
func _on_quit_pressed() -> void:
	if _save_failed:
		get_tree().quit()
	elif not SaveManager.save_and_quit():
		show_save_failed()


## The pause card says the save failed; quitting from here leaves without it.
func show_save_failed() -> void:
	set_paused(true)
	_save_failed = true
	_quit_button.text = "Not saved. Quit anyway?"
	_quit_button.queue_redraw()


func is_save_failed_shown() -> bool:
	return _save_failed and is_pause_shown()


func _draw_pause() -> void:
	if settings_page.visible:
		HudKit.title_card(_pause_panel, "Settings", &"pause", "Back")
	else:
		HudKit.title_card(_pause_panel, "Paused", &"pause", "Resume")


func _process(delta: float) -> void:
	_sync_mouse_mode()
	if not _perf_label.visible:
		return
	_perf_timer -= delta / maxf(Engine.time_scale, 0.001)
	if _perf_timer > 0.0:
		return
	_perf_timer = 0.25
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var frame_ms := 1000.0 / maxf(fps, 1.0)
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_perf_label.text = "%d FPS  (%.1f ms)\ndraw calls %d\ntriangles %d\nquality %s  scale %.2f" % [
		fps, frame_ms, draws, tris, quality_name(), get_viewport().scaling_3d_scale]


# ---------------------------------------------------------------- screenshots
func _take_cli_screenshot() -> void:
	await get_tree().create_timer(_cli_screenshot_delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var err := save_screenshot(_cli_screenshot_path)
	print("[Game] CLI screenshot -> %s (err %d)" % [_cli_screenshot_path, err])
	Engine.time_scale = 1.0
	get_tree().quit(0 if err == OK else 1)


## F10: hybrid -> WASD only -> full mouse aim -> hybrid.
func cycle_aim_mode() -> void:
	if mouse_facing:
		mouse_facing = false
		cast_to_cursor = true
		note_posted.emit("Aim: hybrid (WASD faces, skills go to the cursor)")
	elif cast_to_cursor:
		cast_to_cursor = false
		note_posted.emit("Aim: WASD only")
	else:
		mouse_facing = true
		note_posted.emit("Aim: full mouse (old controls)")


func save_screenshot(path: String = "") -> Error:
	var img := get_viewport().get_texture().get_image()
	if path == "":
		DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		path = "%s/shot_%s.png" % [SCREENSHOT_DIR, stamp]
	else:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	if err == OK:
		print("[Game] Screenshot saved: %s" % ProjectSettings.globalize_path(path))
	return err


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
