class_name Data
extends RefCounted
## Everything the game is made of that is only numbers and words.

const CALLINGS := {
	"duelist": {"name": "Duelist", "model": "hero", "tall": 1.55, "colour": Color("ff7fb4"), "attack": 1.0, "hp": 1.0, "defense": 1.0, "crit": 0.10, "cool": [7.0, 9.0, 4.5], "range": 2.6,
		"role": "Damage", "line": "Twin blades, never standing still. Cuts through whole packs and is gone before they turn.",
		"special": ["Passing Cut", "Flash through everything in your way. Two charges."],
		"q": ["Petal Storm", "Spin through the pack, drag them in, then burst them outward."],
		"e": ["Rising Moon", "Launch them, follow them up, and come down like a falling star."],
		"r": ["Thousand Petals", "Vanish into the crowd: thirteen cuts, then everything blooms."],
		"icons": {"strike": 7, "special": 11, "q": 12, "e": 9, "r": 10, "dash": 8}},
	"guardian": {"name": "Guardian", "model": "hero", "tall": 1.6, "colour": Color("ffc45a"), "attack": 0.92, "hp": 1.35, "defense": 1.5, "crit": 0.04, "cool": [7.0, 12.0, 1.0], "range": 3.2,
		"role": "Tank", "line": "Pike and kite. Stands where the blow falls, and throws it back.",
		"special": ["Kite Wall", "Hold: guard at once. Raise it just as a blow lands to turn it back on them."],
		"q": ["Breakthrough", "Charge behind the shield and carry them with you, then slam."],
		"e": ["Guardian's Roar", "Drag them to you, take their eyes, and shield everyone near."],
		"r": ["Mountainfall", "Leap out of sight and land like the mountain itself."],
		"icons": {"strike": 0, "special": 1, "q": 5, "e": 6, "r": 4, "dash": 2}},
	"caller": {"name": "Spirit Caller", "model": "shrine_maiden", "tall": 1.55, "colour": Color("7fe0ff"), "attack": 0.98, "hp": 0.9, "defense": 0.85, "crit": 0.08, "cool": [8.0, 13.0, 4.0], "range": 13.0,
		"role": "Healer and mage", "line": "Foxfire that finds its mark, storms of petals, and a moon to drop when words fail.",
		"special": ["Spirit Lance", "A line of light through everything ahead. Two charges."],
		"q": ["Sakura Tempest", "A whirl of petals that pulls them in and tears."],
		"e": ["Tide of Blessing", "Heal, shield and speed everyone near; push the rest away."],
		"r": ["Falling Moon", "Call down the moon."],
		"icons": {"strike": 16, "special": 17, "q": 18, "e": 19, "r": 20, "dash": 8}},
}

# ---------------------------------------------------------------- things to wear
const RARITY := ["Plain", "Verdant", "Amber", "Crimson", "Gilded"]
const RARITY_COLOUR := [Color("e9e4ee"), Color("6fdc8a"), Color("ffab4d"), Color("ff5c72"), Color("ffd75e")]
const RARITY_POWER := [1.0, 1.16, 1.34, 1.56, 1.85]
const SLOTS := ["weapon", "helmet", "armor", "gloves", "boots", "charm"]
const SLOT_NAME := {"weapon": "Weapon", "helmet": "Head", "armor": "Body", "gloves": "Hands", "boots": "Feet", "charm": "Charm"}
const SHARE := {"weapon": {"attack": 1.0}, "helmet": {"hp": 0.7, "defense": 0.8}, "armor": {"hp": 1.1, "defense": 1.3}, "gloves": {"attack": 0.30, "defense": 0.5}, "boots": {"hp": 0.6, "defense": 0.6}, "charm": {"attack": 0.22, "hp": 0.5}}
const LINES := ["crit", "crit_damage", "haste", "attack", "hp"]

## slot -> tier 1 to 5: [name, icon corner in ui/items.png, look]
const THINGS := {
	"duelist": {
		"weapon": [["Plain Twin Blades", [4, 820], {"weapon": "s1_driftwood_dual"}], ["First Light Twins", [140, 820], {"weapon": "s2_first_light_dual"}], ["Frostleaf Twins", [276, 820], {"weapon": "s3_frostleaf_dual"}], ["Shrine-Iron Twins", [412, 820], {"weapon": "s4_shrine_iron_dual"}], ["Cinder & Gale", [1228, 1092], {"weapon": "s5_cinder_dual", "weapon_left": "s5_gale_dual"}]],
		"helmet": [["Driftwood Headband", [412, 548], {"head": "hlm_driftwood_band"}], ["Cedar Circlet", [956, 548], {"head": "hlm_cedar_circlet"}], ["Cedar Circlet", [956, 548], {"head": "hlm_cedar_circlet"}], ["Open Crown", [140, 684], {"head": "hlm_shrine_crown"}], ["Stormlit Crown", [140, 684], {"head": "hlm_shrine_crown"}]],
		"armor": [["Skirmisher's Coat", [548, 548], {"chest": "fit_driftwood_skirmisher", "paint_a": "t1_duelist_armor"}], ["Cedar Gale", [1092, 548], {"chest": "fit_cedar_gale", "paint_a": "t2_duelist_armor"}], ["Tidewalker Haori", [684, 684], {"chest": "fit_tidewalker_haori", "paint_a": "rare_duelist_armor"}], ["Shrine Tempest", [276, 684], {"chest": "fit_shrine_tempest", "paint_a": "t3_duelist_armor"}], ["Stormlit Tempest", [276, 684], {"chest": "fit_shrine_tempest", "paint_a": "t3_duelist_armor"}]],
		"gloves": [["Driftwood Wraps", [684, 548], {"gloves": "glv_driftwood_wraps"}], ["Cedar Vambraces", [1228, 548], {"gloves": "glv_cedar_vambraces"}], ["Cedar Vambraces", [1228, 548], {"gloves": "glv_cedar_vambraces"}], ["Shrine-Iron Grips", [412, 684], {"gloves": "glv_shrine_grips"}], ["Stormlit Grips", [412, 684], {"gloves": "glv_shrine_grips"}]],
		"boots": [["Shin-Wraps", [820, 548], {"paint_b": "t1_duelist_boots"}], ["Cedar Tabi", [4, 684], {"paint_b": "t2_duelist_boots"}], ["Cedar Tabi", [4, 684], {"paint_b": "t2_duelist_boots"}], ["Shrine Striders", [548, 684], {"paint_b": "t3_duelist_boots"}], ["Stormlit Striders", [548, 684], {"paint_b": "t3_duelist_boots"}]]},
	"guardian": {
		"weapon": [["Weathered Pike", [820, 684], {"weapon": "p1_driftwood", "shield": "k1_driftwood"}], ["Dawnbell Pike", [956, 684], {"weapon": "p2_dawnbell", "shield": "k2_dawnbell"}], ["Tidecrest Pike", [1092, 684], {"weapon": "p3_tidecrest", "shield": "k2_dawnbell"}], ["Shrine-Iron Pike", [1228, 684], {"weapon": "p4_shrine_iron", "shield": "k3_shrine_iron"}], ["Stormfork", [1092, 1092], {"weapon": "p5_stormfork", "shield": "k3_shrine_iron"}]],
		"helmet": [["Driftwood Cap", [4, 412], {"head": "hlm_driftwood_cap"}], ["Cedar Kabuto", [548, 412], {"head": "hlm_cedar_kabuto"}], ["Cedar Kabuto", [548, 412], {"head": "hlm_cedar_kabuto"}], ["Crested Kabuto", [1092, 412], {"head": "hlm_shrine_kabuto"}], ["Stormlit Kabuto", [1092, 412], {"head": "hlm_shrine_kabuto"}]],
		"armor": [["Driftwood Guard", [140, 412], {"chest": "fit_driftwood_guard", "paint_a": "t1_guardian_armor"}], ["Cedar Bastion", [684, 412], {"chest": "fit_cedar_bastion", "paint_a": "t2_guardian_armor"}], ["Sea-Gate Bulwark", [276, 548], {"chest": "fit_sea_gate_bulwark", "paint_a": "rare_guardian_armor"}], ["Shrine-Iron Aegis", [1228, 412], {"chest": "fit_shrine_aegis", "paint_a": "t3_guardian_armor"}], ["Stormlit Aegis", [1228, 412], {"chest": "fit_shrine_aegis", "paint_a": "t3_guardian_armor"}]],
		"gloves": [["Driftwood Bracers", [276, 412], {"gloves": "glv_driftwood_bracers"}], ["Cedar Gauntlets", [820, 412], {"gloves": "glv_cedar_gauntlets"}], ["Cedar Gauntlets", [820, 412], {"gloves": "glv_cedar_gauntlets"}], ["Shrine-Iron Fists", [4, 548], {"gloves": "glv_shrine_fists"}], ["Stormlit Fists", [4, 548], {"gloves": "glv_shrine_fists"}]],
		"boots": [["Driftwood Greaves", [412, 412], {"paint_b": "t1_guardian_boots"}], ["Cedar Sabatons", [956, 412], {"paint_b": "t2_guardian_boots"}], ["Cedar Sabatons", [956, 412], {"paint_b": "t2_guardian_boots"}], ["Shrine Treads", [140, 548], {"paint_b": "t3_guardian_boots"}], ["Stormlit Treads", [140, 548], {"paint_b": "t3_guardian_boots"}]]},
	"caller": {
		"weapon": [["Driftwood Knot", [956, 820], {}], ["Cedar Seal", [1092, 820], {}], ["Tide-Etched Shard", [820, 140], {}], ["Shrine-Iron Talisman", [1228, 820], {}], ["Bell of the Dusk", [4, 276], {}]],
		"helmet": [["Woven Band", [412, 548], {}], ["Cedar Circlet", [956, 548], {}], ["Cedar Circlet", [956, 548], {}], ["Open Crown", [140, 684], {}], ["Stormlit Crown", [140, 684], {}]],
		"armor": [["Indigo Wave Cloth", [1228, 140], {}], ["Cedar Robe", [1092, 548], {}], ["Tidewalker Robe", [684, 684], {}], ["Shrine-Keeper's Coat", [548, 956], {}], ["Stormlit Vestment", [548, 956], {}]],
		"gloves": [["Prayer Wraps", [684, 548], {}], ["Cedar Sleeves", [1228, 548], {}], ["Cedar Sleeves", [1228, 548], {}], ["Shrine Sleeves", [412, 684], {}], ["Stormlit Sleeves", [412, 684], {}]],
		"boots": [["Straw Sandals", [820, 548], {}], ["Cedar Tabi", [4, 684], {}], ["Cedar Tabi", [4, 684], {}], ["Shrine Striders", [548, 684], {}], ["Stormlit Striders", [548, 684], {}]]},
}
const CHARMS := [["Charred Bead", [548, 140]], ["Braided Cord", [412, 276]], ["Censer Link", [684, 140]], ["Cedar Seal", [1092, 820]], ["Offering Bell", [4, 276]]]


## Makes one thing to wear. `ilvl` runs from 1 to about 60.
static func make_item(calling: String, slot: String, ilvl: int, rarity: int) -> Dictionary:
	var tier := clampi(int((ilvl - 1) / 10.0), 0, 4)
	var base: Array = CHARMS[tier] if slot == "charm" else THINGS[calling][slot][tier]
	var k: float = RARITY_POWER[rarity]
	var it := {"slot": slot, "calling": calling, "tier": tier, "rarity": rarity, "ilvl": ilvl, "name": base[0], "icon": base[1], "look": base[2] if base.size() > 2 else {}, "stats": {}, "new": true}
	var parts: Dictionary = SHARE[slot]
	if parts.has("attack"):
		it.stats["attack"] = roundf((42.0 + 6.6 * ilvl) * parts.attack * k * randf_range(0.95, 1.05))
	if parts.has("hp"):
		it.stats["hp"] = roundf((120.0 + 26.0 * ilvl) * parts.hp * k * randf_range(0.95, 1.05))
	if parts.has("defense"):
		it.stats["defense"] = roundf((5.0 + 1.35 * ilvl) * parts.defense * k * randf_range(0.95, 1.05))
	var lines := LINES.duplicate()
	lines.shuffle()
	for i in rarity:
		var l: String = lines[i]
		match l:
			"crit": it.stats[l] = it.stats.get(l, 0.0) + snappedf(randf_range(0.015, 0.03) + ilvl * 0.0003, 0.001)
			"crit_damage": it.stats[l] = it.stats.get(l, 0.0) + snappedf(randf_range(0.05, 0.10) + ilvl * 0.001, 0.01)
			"haste": it.stats[l] = it.stats.get(l, 0.0) + snappedf(randf_range(0.015, 0.03) + ilvl * 0.0002, 0.001)
			"attack": it.stats[l] = it.stats.get(l, 0.0) + roundf((6.0 + 1.0 * ilvl) * randf_range(0.8, 1.2))
			"hp": it.stats[l] = it.stats.get(l, 0.0) + roundf((40.0 + 9.0 * ilvl) * randf_range(0.8, 1.2))
	it["power"] = worth(it.stats)
	return it


static func worth(s: Dictionary) -> int:
	return int(s.get("attack", 0.0) * 1.0 + s.get("hp", 0.0) * 0.12 + s.get("defense", 0.0) * 1.5 + s.get("crit", 0.0) * 1400.0 + s.get("crit_damage", 0.0) * 340.0 + s.get("haste", 0.0) * 1500.0)


static func stat_line(k: String, v: float) -> String:
	match k:
		"attack": return "%d Attack" % int(v)
		"hp": return "%d Health" % int(v)
		"defense": return "%d Defense" % int(v)
		"crit": return "%.1f%% Crit chance" % (v * 100.0)
		"crit_damage": return "%d%% Crit damage" % roundi(v * 100.0)
		"haste": return "%.1f%% Haste" % (v * 100.0)
	return k


static func need(level: int) -> float:
	return 260.0 + 190.0 * level + 34.0 * level * level


# ---------------------------------------------------------------- monsters
## hp and damage are times the plain monster of its level. An attack: the clip and when it lands in it, the shape on
## the ground, its size, how near he must be, seconds of warning, how hard, how long until the next.
const MOBS := {
	"crab": {"name": "Shell Crab", "model": "breaker_crab", "tall": 1.15, "tint": Color(1.35, 1.25, 1.2), "radius": 1.15, "hp": 0.85, "speed": 5.4, "size": "small", "attacks": [
		{"clip": "attack", "at": 0.36, "shape": "round", "r": 2.3, "ahead": 1.9, "near": 3.6, "wind": 0.70, "dmg": 1.0, "cd": 1.5},
		{"clip": "attack", "at": 0.36, "shape": "lane", "w": 1.4, "long": 8.0, "near": 9.0, "far": 4.5, "wind": 0.85, "dmg": 1.1, "cd": 3.5, "rush": true}]},
	"shade": {"name": "Bound Shade", "model": "bound_shade", "tall": 1.9, "tint": Color(1.3, 1.25, 1.45), "radius": 0.7, "hp": 0.8, "speed": 6.6, "size": "small", "attacks": [
		{"clip": "attack", "at": 0.30, "shape": "fan", "r": 3.4, "deg": 110.0, "near": 3.2, "wind": 0.62, "dmg": 0.95, "cd": 1.3},
		{"clip": "attack", "at": 0.30, "shape": "lane", "w": 1.0, "long": 9.0, "near": 10.0, "far": 5.0, "wind": 0.70, "dmg": 1.0, "cd": 3.0, "rush": true}]},
	"tide": {"name": "Spring Monk", "model": "tide_elite", "tall": 2.5, "tint": Color(1.3, 1.75, 2.3), "radius": 1.0, "hp": 1.5, "speed": 5.0, "size": "large", "attacks": [
		{"clip": "attack", "at": 0.50, "shape": "round", "r": 3.4, "ahead": 2.0, "near": 4.4, "wind": 0.90, "dmg": 1.35, "cd": 2.0, "crack": true},
		{"clip": "attack", "at": 0.50, "shape": "bolts", "count": 5, "spread": 60.0, "near": 14.0, "far": 5.0, "wind": 0.80, "dmg": 0.7, "cd": 4.0}]},
	"blade": {"name": "Ash Blade", "model": "monster", "tall": 2.0, "tint": Color(2.3, 1.25, 1.2), "radius": 0.65, "hp": 1.0, "speed": 7.0, "size": "small", "attacks": [
		{"clip": "swipe", "at": 0.93, "shape": "fan", "r": 3.6, "deg": 130.0, "near": 3.3, "wind": 0.66, "dmg": 1.1, "cd": 1.4},
		{"clip": "swipe", "at": 0.93, "shape": "round", "r": 2.8, "near": 11.0, "far": 4.5, "wind": 0.80, "dmg": 1.25, "cd": 4.0, "leap": true}]},
	"ashcaller": {"name": "Ash Caster", "model": "cultist_caster", "tall": 2.05, "tint": Color(1.7, 1.2, 2.5), "radius": 0.65, "hp": 0.75, "speed": 5.6, "size": "small", "keeps": 11.0, "held": "cultist_staff", "attacks": [
		{"clip": "cast_bolt", "at": 0.35, "shape": "bolts", "count": 3, "spread": 26.0, "near": 17.0, "wind": 0.75, "dmg": 0.8, "cd": 2.4},
		{"clip": "cast_alt", "at": 1.1, "shape": "round", "r": 3.2, "near": 17.0, "wind": 1.1, "dmg": 1.3, "cd": 5.0, "on_him": true, "beam": true}]},
	"ringer": {"name": "Bell Ringer", "model": "cultist_summoner", "tall": 2.1, "tint": Color(1.45, 1.6, 1.25), "radius": 0.65, "hp": 1.1, "speed": 5.2, "size": "small", "keeps": 9.0, "held": "cultist_censer", "attacks": [
		{"clip": "summon_rite", "at": 0.9, "shape": "mend", "r": 11.0, "near": 18.0, "wind": 1.3, "dmg": 0.0, "cd": 8.0},
		{"clip": "cast_alt", "at": 1.1, "shape": "ripple", "r": 11.0, "near": 9.0, "wind": 0.95, "dmg": 1.0, "cd": 4.5}]},
	"kingcrab": {"name": "Old Copperback", "model": "breaker_crab", "tall": 4.2, "tint": Color(2.5, 1.5, 0.85), "radius": 3.7, "hp": 38.0, "speed": 6.4, "size": "boss", "line": "King of the Springs", "attacks": [
		{"clip": "attack", "at": 0.36, "shape": "round", "r": 5.5, "ahead": 5.0, "near": 8.0, "wind": 0.95, "dmg": 1.6, "cd": 1.0, "crack": true},
		{"clip": "attack", "at": 0.36, "shape": "lane", "w": 4.0, "long": 21.0, "near": 26.0, "far": 7.0, "wind": 1.15, "dmg": 1.9, "cd": 5.0, "rush": true},
		{"clip": "attack", "at": 0.36, "shape": "ripple", "r": 19.0, "near": 15.0, "wind": 1.1, "dmg": 1.3, "cd": 7.0, "count": 2},
		{"clip": "attack", "at": 0.36, "shape": "bolts", "count": 13, "spread": 200.0, "near": 25.0, "wind": 0.9, "dmg": 0.8, "cd": 6.0}]},
	"priest": {"name": "The Hollow Priest", "model": "boss_dungeon_1", "tall": 5.4, "tint": Color(2.3, 1.7, 2.1), "radius": 1.5, "hp": 46.0, "speed": 5.6, "size": "boss", "line": "Keeper of the Red Rite", "attacks": [
		{"clip": "swipe_attack", "at": 0.75, "shape": "fan", "r": 9.0, "deg": 150.0, "near": 7.5, "wind": 0.85, "dmg": 1.6, "cd": 1.0},
		{"clip": "red_slam", "at": 1.25, "shape": "round", "r": 7.0, "ahead": 4.0, "near": 9.0, "wind": 1.05, "dmg": 2.0, "cd": 5.0, "crack": true, "ripple": 17.0},
		{"clip": "swipe_attack", "at": 0.75, "shape": "rain", "r": 3.4, "near": 30.0, "wind": 1.0, "dmg": 1.3, "cd": 7.0, "count": 3},
		{"clip": "red_slam", "at": 1.25, "shape": "round", "r": 6.0, "near": 24.0, "far": 9.0, "wind": 1.0, "dmg": 1.8, "cd": 5.0, "leap": true, "crack": true},
		{"clip": "swipe_attack", "at": 0.75, "shape": "call", "of": "shade", "count": 3, "near": 40.0, "wind": 0.9, "dmg": 0.0, "cd": 24.0, "below": 0.7}]},
	"warden": {"name": "The Bell Warden", "model": "boss_bell_warden", "tall": 9.0, "tint": Color(1.75, 1.45, 1.7), "radius": 2.6, "hp": 300.0, "speed": 7.0, "size": "world", "line": "The one who rings the storm", "attacks": [
		{"clip": "claw_sweep", "at": 0.80, "shape": "fan", "r": 14.0, "deg": 170.0, "near": 12.0, "wind": 0.95, "dmg": 1.8, "cd": 1.0},
		{"clip": "twin_reap", "at": 0.85, "shape": "fan", "r": 14.0, "deg": 120.0, "near": 12.0, "wind": 0.95, "dmg": 1.6, "cd": 5.0, "again": 0.62},
		{"clip": "bell_slam", "at": 1.20, "shape": "round", "r": 9.5, "ahead": 6.0, "near": 14.0, "wind": 1.15, "dmg": 2.3, "cd": 5.0, "crack": true, "ripple": 26.0},
		{"clip": "lunge_charge", "at": 0.90, "shape": "lane", "w": 4.2, "long": 30.0, "near": 34.0, "far": 11.0, "wind": 1.15, "dmg": 2.2, "cd": 7.0, "rush": true},
		{"clip": "bell_toll", "at": 0.95, "shape": "ripple", "r": 30.0, "near": 40.0, "wind": 1.15, "dmg": 1.6, "cd": 13.0, "count": 3},
		{"clip": "bell_toll", "at": 0.95, "shape": "rain", "r": 4.0, "near": 40.0, "wind": 1.15, "dmg": 1.7, "cd": 11.0, "count": 5, "below": 0.72},
		{"clip": "bell_slam", "at": 1.20, "shape": "round", "r": 11.0, "near": 40.0, "far": 12.0, "wind": 1.25, "dmg": 2.4, "cd": 9.0, "leap": true, "crack": true, "ripple": 24.0, "below": 0.45}]},
}

static func mob_hp(level: int) -> float:
	return 1180.0 * pow(1.262, level - 1)


## How much harder each size hits. The great ones must be worth dodging: about three clean blows and he is down.
const BITE := {"small": 1.2, "large": 1.4, "boss": 2.1, "world": 2.3}


static func mob_hit(level: int) -> float:
	return 128.0 * pow(1.225, level - 1)


## camp -> what lives there: [kinds, how many, lowest level, highest]
const CAMPS := {
	"meadow_a": [["crab", "crab", "shade"], 7, 1, 3], "meadow_b": [["crab", "shade", "crab"], 7, 1, 3], "meadow_c": [["crab", "shade"], 7, 2, 4], "meadow_d": [["shade", "crab"], 7, 2, 4],
	"pools_a": [["tide", "crab", "shade", "crab"], 8, 3, 6], "pools_b": [["tide", "shade", "shade", "crab"], 8, 3, 6], "pools_c": [["tide", "crab", "shade", "tide"], 8, 4, 7], "pools_king": [["kingcrab"], 1, 5, 8],
	"maple_a": [["blade", "ashcaller", "blade", "blade"], 8, 5, 9], "maple_b": [["blade", "ashcaller", "blade", "ringer"], 8, 5, 9], "maple_c": [["blade", "blade", "ringer", "ashcaller"], 8, 6, 10], "maple_d": [["blade", "ashcaller", "blade"], 8, 6, 10], "ritual": [["priest"], 1, 7, 10],
}

const FROM := {"pools_king": 3, "ritual": 6}  ## which quest first brings a great one out

# ---------------------------------------------------------------- the way through it
const QUESTS := [
	{"title": "Claws in the Meadow", "say": "Haru", "text": "Crabs, right up on the path! Would you mind? You look quick.", "line": "Clear out the meadow", "kind": "kill", "of": ["crab", "shade"], "n": 8, "where": "meadow", "slot": "weapon"},
	{"title": "The Town under the Tree", "say": "Haru", "text": "Ride the wind column up and glide in. Ren keeps the gate; tell them I sent you.", "line": "Speak with Ren in the town", "kind": "talk", "of": ["ren"], "n": 1, "where": "ren", "slot": "armor"},
	{"title": "Steam and Shadows", "say": "Ren", "text": "Something has soured the hot springs. Two friends of mine will go with you.", "line": "Clear the hot springs", "kind": "kill", "of": ["tide", "crab", "shade"], "n": 18, "where": "pools", "slot": "helmet"},
	{"title": "Old Copperback", "say": "Ren", "text": "There he is, the old king. Watch for the ripples, and jump them.", "line": "Defeat Old Copperback", "kind": "kill", "of": ["kingcrab"], "n": 1, "where": "pools_king", "slot": "gloves"},
	{"title": "Lanterns on the Wind", "say": "Sachi", "text": "The sky lanterns still answer. Catch one and it carries you to the isles.", "line": "Ride sky lanterns", "kind": "zip", "of": [], "n": 3, "where": "lantern", "slot": "boots"},
	{"title": "Red Leaves, Black Robes", "say": "Issei", "text": "The robes are ringing for a storm up in the maples. Break up their camps.", "line": "Drive out the Ash Rite", "kind": "kill", "of": ["blade", "ashcaller", "ringer"], "n": 22, "where": "maple", "slot": "armor"},
	{"title": "The Hollow Priest", "say": "Issei", "text": "He is still singing in the circle. End the song.", "line": "Defeat the Hollow Priest", "kind": "kill", "of": ["priest"], "n": 1, "where": "ritual", "slot": "weapon"},
	{"title": "Nine Gates", "say": "Ren", "text": "The bell on the summit rang with nobody near it. Everyone is climbing. Go!", "line": "Climb to the summit", "kind": "reach", "of": [], "n": 1, "where": "summit", "slot": "charm"},
	{"title": "The Bell Warden", "say": "Ren", "text": "All of us, together. Do not let it finish the toll.", "line": "Defeat the Bell Warden", "kind": "kill", "of": ["warden"], "n": 1, "where": "warden", "slot": "weapon"},
	{"title": "When the Storm Comes Round", "say": "Ren", "text": "It will be back, and stronger. So will you.", "line": "Defeat the Bell Warden again, one storm higher", "kind": "kill", "of": ["warden"], "n": 1, "where": "warden", "slot": "", "again": true},
]

const NAMES := ["Mika", "Tobi", "Aoi", "Kuro", "Sora", "Nagi", "Hibiki", "Yuna", "Riku", "Momo", "Ittetsu", "Sen"]
const CHAT := {
	"idle": ["anyone up for the Warden later?", "that tree is unreal", "selling nothing, just standing here", "wind column by the bridge goes higher than you think", "glided off the summit all the way to the meadow, worth it",
		"hold space to glide btw", "who jumped into the clouds again", "need one more for Copperback", "best view is the isle above the springs", "got Crimson boots, I am never taking these off"],
	"join": ["hey! right behind you", "ready when you are", "lead the way"],
	"kill": ["nice", "clean!", "got them", "that spin though", "next!"],
	"low": ["careful!", "I've got you", "heal coming"],
	"boss": ["here we go", "jump the ripples!", "stay out of the red", "spread for the rain"],
	"win": ["GG!", "LET'S GO", "that was so good", "gg everyone", "what dropped??"],
	"level": ["grats!", "gz", "grats!!"],
	"fall": ["nooo", "get up!", "we've got this, get back in"],
}
