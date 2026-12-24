class_name BossChest
extends RefCounted
## The Bell Warden's chest (D143, D148, D158): a rare weapon and a rare armor roll separately, each miss
## raises its chance, a win resets it, and a clear that must win does. The misses are kept in the story's
## flags, which are saved.

const RARE := {
	"weapon": {"guardian": &"wpn_tidecrest_pike", "duelist": &"wpn_frostleaf", "easy": [8.0, 4.0, 10], "medium": [14.0, 7.0, 7], "hard": [20.0, 10.0, 5], "twice": 60},
	"armor": {"guardian": &"arm_sea_gate_bulwark", "duelist": &"arm_tidewalker_haori", "easy": [10.0, 5.0, 8], "medium": [17.0, 8.5, 6], "hard": [25.0, 12.5, 4], "twice": 40},
}
## What the story's first clear always holds: the woken weapon and the secondary that goes with it.
const FIRST := {"guardian": [&"wpn_t2_pike", &"sec_t2_kite"], "duelist": [&"wpn_t2_twin_blades", &"sec_t2_cedar_seal"]}


## {"chance": percent, "left": clears until it is certain, this one counted}
static func odds(what: String, difficulty: String) -> Dictionary:
	var row: Array = RARE[what][difficulty]
	var misses := int(Game.story.flags.get("miss_" + what, 0))
	var left := maxi(int(row[2]) - misses, 1)
	return {"chance": 100.0 if left == 1 else minf(float(row[0]) + float(row[1]) * misses, 100.0), "left": left}


static func odds_text(what: String, difficulty: String) -> String:
	var o := odds(what, difficulty)
	return "rare %s %s%%, certain within %d" % [what, str(snappedf(o.chance, 0.1)).trim_suffix(".0"), o.left]


## Rolls and hands everything over. Returns the lines to show, the best last.
static func open(difficulty: String, first: bool, rng: RandomNumberGenerator, give: Callable) -> Array[String]:
	var out: Array[String] = []
	var role := str(Game.story.flag("class"))
	if first:
		give.call(&"pot_hp_large")
		out.append(ItemDB.title(&"pot_hp_large"))
		for id: StringName in FIRST[role]:
			give.call(id)
			out.append(ItemDB.title(id))
	for what: String in ["armor", "weapon"]:
		var won: bool = rng.randf() * 100.0 < odds(what, difficulty).chance
		Game.story.flags["miss_" + what] = 0 if won else int(Game.story.flags.get("miss_" + what, 0)) + 1
		if not won:
			continue
		var id: StringName = RARE[what][role]
		if Game.story_gear.owns(id) or Game.story_bag.count(id) > 0:
			Game.story_progress.gain(0, RARE[what].twice)
			out.append("%s again: %d coins" % [ItemDB.title(id), RARE[what].twice])
		else:
			Game.story_bag.keep(id)
			Game.looted.emit(id, 1)
			out.append("RARE: %s" % ItemDB.title(id))
	return out
