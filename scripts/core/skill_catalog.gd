class_name SkillCatalog
extends RefCounted
## Every skill in one table: its class, key, text and what unlocks it. The skill window (K), the
## skill bar and the unlock check all read it, so a skill that should open later is one edit here:
## `quest` = the story quest that has to be done, `level` = the level to reach (D172). Without either
## it is open from the start; with both, it needs both.

const EVERY_CLASS := -1
const GLYPH_SLOTS := 2  ## small per-skill changes, planned for later (skill window, glyph bay)

## In the order the window lists them. `cd` is the skill's key in Hero.flow, `combo_cd` the
## cooldown right after a full combo (`combo_share`: as a share of `cd`, and the cast is fast
## too). `grows` = the one number skill points strengthen, and by how much a point (D226). Points never
## change what a skill does; quests do.
const SKILLS := {
	&"fist_combo": {"role": 1, "name": "Fist Combo", "action": &"attack", "hint": "Right, left, then a rising right."},
	&"wanderer_roll": {"role": 1, "name": "Roll", "action": &"dash", "hint": "Roll clear of a blow.",
			"cd": "fists_roll_cd"},

	&"thrust": {"role": 2, "grows": ["damage", 0.04], "name": "Thrust", "action": &"attack", "hint": "Three thrusts. The third speeds up Shieldquake.",
			"quest": 2},
	&"guard": {"role": 2, "grows": ["guard bar", 0.04], "name": "Guard", "action": &"block", "hint": "Plant the shield and stop blows from the front.",
			"note": "Uses the guard bar", "quest": 2},
	&"step_back": {"role": 2, "grows": ["cooldown", -0.04], "name": "Step Back", "action": &"step_back", "hint": "Hop back without turning.",
			"cd": "backstep_cd", "quest": 2},
	&"shieldquake": {"role": 2, "grows": ["damage", 0.04], "name": "Shieldquake", "action": &"crescent", "hint": "Leap, slam the shield, stun everyone near.",
			"cd": "slam_cd", "note": "Fast after a combo", "quest": 2, "level": 2},
	&"breakthrough": {"role": 2, "grows": ["damage", 0.04], "name": "Breakthrough", "action": &"counter", "hint": "Charge in, then thrust three times.",
			"cd": "rush_cd", "note": "Speeds up Shieldquake", "quest": 2, "level": 4},
	&"guardians_roar": {"role": 2, "grows": ["taunt", 0.08], "name": "Guardian's Roar", "action": &"skill_r", "hint": "Every enemy around you turns on you.",
			"cd": "roar_cd", "combo_cd": "roar_combo_cd", "quest": 2, "level": 5},
	&"shield_bash": {"role": 2, "grows": ["damage", 0.04], "name": "Shield Bash", "action": &"shield_bash", "hint": "Answer a block: stun, then push with the pike.",
			"cd": "bash_cd", "note": "After a block", "quest": 2, "level": 3},

	&"blade_combo": {"role": 3, "grows": ["damage", 0.04], "name": "Blade Combo", "action": &"attack", "hint": "Three cuts. The third speeds up Crystal Flurry.",
			"quest": 2},
	&"dash": {"role": 3, "grows": ["cooldown", -0.04], "name": "Dash", "action": &"roll", "hint": "Roll through a blow, and through enemies.",
			"cd": "sword_roll_cd", "charges": "sword_rolls", "quest": 2},
	&"crystal_flurry": {"role": 3, "grows": ["damage", 0.04], "name": "Crystal Flurry", "action": &"crescent", "hint": "Ten rapid cuts, then a fan that always crits.",
			"cd": "cross_cd", "combo_share": "cross_combo_cd", "quest": 2, "level": 2},
	&"passing_cut": {"role": 3, "grows": ["damage", 0.04], "name": "Passing Cut", "action": &"counter", "hint": "Run in, cut twice and mark one enemy.",
			"cd": "twin_rush_cd", "note": "Speeds up Flurry", "quest": 2, "level": 4},
	&"blade_spiral": {"role": 3, "grows": ["damage", 0.04], "name": "Blade Spiral", "action": &"skill_r", "hint": "Two full turns with both blades out.",
			"cd": "spin_cd", "combo_cd": "spin_combo_cd", "quest": 2, "level": 3},
	&"leaping_slash": {"role": 3, "grows": ["damage", 0.04], "name": "Leaping Slash", "action": &"leaping_slash", "hint": "Cut all round in the air, then strike on landing.",
			"cd": "leap_cd", "quest": 2, "level": 5},

	&"quickening": {"role": EVERY_CLASS, "grows": ["duration", 0.04], "name": "Quickening", "action": &"speed_burst", "hint": "Attacks and skills go 30% faster; evades don't.",
			"cd": "quickening_cd", "lasts": "quickening_time", "quest": 2, "level": 5},
}


static func has(id: StringName) -> bool:
	return SKILLS.has(id)


## Whether skill points can go into it: the Wanderer's skills take none.
static func can_grow(id: StringName) -> bool:
	return has(id) and SKILLS[id].has("grows")


## What the points in a skill multiply its number by.
static func growth(id: StringName) -> float:
	return 1.0 + float(SKILLS[id].grows[1]) * Game.progress().rank(id) if can_grow(id) else 1.0


## "+8% damage", for this many points.
static func growth_text(id: StringName, points: int) -> String:
	return "%+d%% %s" % [roundi(float(SKILLS[id].grows[1]) * points * 100.0), SKILLS[id].grows[0]]


static func skill_name(id: StringName) -> String:
	return SKILLS[id].name


static func action(id: StringName) -> StringName:
	return SKILLS[id].action


## The class's own skills, in window order. Quickening is every class's, and has its own row.
static func skills_for_role(role: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in SKILLS:
		if SKILLS[id].role == role:
			out.append(id)
	return out


## The class's skill on an input action, or empty.
static func skill_on(input: StringName, role: int) -> StringName:
	for id: StringName in SKILLS:
		if SKILLS[id].action == input and SKILLS[id].role in [role, EVERY_CLASS]:
			return id
	return &""


static func unlock_level(id: StringName) -> int:
	return int(SKILLS[id].get("level", 1))


static func unlock_quest(id: StringName) -> int:
	return int(SKILLS[id].get("quest", 0))


## What a locked skill waits for: its quest first, then its level. The arena has no quests.
static func unlock_text(id: StringName) -> String:
	var by_level := unlock_level(id) > 1
	if unlock_quest(id) > 0 and (not by_level or not (Game.in_arena() or Game.skill_quests() >= unlock_quest(id))):
		return "Complete Quest %d" % unlock_quest(id)
	return "Reach level %d" % unlock_level(id) if by_level else ""


## The class's skills that open at this level, Quickening among them.
static func opens_at(level: int, role: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in SKILLS:
		if SKILLS[id].get("level", 0) == level and SKILLS[id].role in [role, EVERY_CLASS]:
			out.append(id)
	return out


## [the figure on the right of a row, the small line under it], from the hero's live numbers.
static func format_meta(id: StringName, flow: Dictionary) -> Array[String]:
	var s: Dictionary = SKILLS[id]
	var note: String = s.get("note", "")
	if id == &"guard":
		return ["Hold", note]
	if not s.has("cd"):
		return ["Basic", note]
	var main := seconds(float(flow[s.cd]) * (growth(id) if can_grow(id) and s.grows[0] == "cooldown" else 1.0))
	if s.has("combo_cd"):
		note = "%s after a combo" % seconds(float(flow[s.combo_cd]))
	if s.has("combo_share"):
		note = "Fast, %s after a combo" % seconds(float(flow[s.cd]) * float(flow[s.combo_share]))
	if s.has("lasts"):
		note = "Lasts %s" % seconds(float(flow[s.lasts]) * growth(id))
	if s.has("charges"):
		note = "%d charges" % roundi(float(flow[s.charges]))
	return [main, note]


static func seconds(t: float) -> String:
	return "%s s" % (str(roundi(t)) if is_equal_approx(t, roundf(t)) else "%.1f" % t)
