class_name SkillCatalog
extends RefCounted
## Every skill in one table: its class, key, text and what unlocks it. The skill window (K), the
## skill bar and the unlock check all read it, so a skill that should open later is one edit here:
## `unlock` &"start", &"quest" (`req` = quest number) or &"level" (`req` = level).

const EVERY_CLASS := -1
const GLYPH_SLOTS := 2  ## small per-skill changes, planned for later (skill window, glyph bay)

## In the order the window lists them. `cd` is the skill's key in Hero.flow, `combo_cd` the
## cooldown right after a full combo (`combo_share`: as a share of `cd`, and the cast is fast
## too), `cost` the MP cost's key.
const SKILLS := {
	&"fist_combo": {"role": 1, "name": "Fist Combo", "action": &"attack", "hint": "Right, left, then a rising right.",
			"unlock": &"start"},
	&"wanderer_roll": {"role": 1, "name": "Roll", "action": &"dash", "hint": "Roll clear of a blow.",
			"cd": "fists_roll_cd", "unlock": &"start"},

	&"thrust": {"role": 2, "name": "Thrust", "action": &"attack", "hint": "Three thrusts. The third speeds up Shieldquake.",
			"unlock": &"quest", "req": 2},
	&"guard": {"role": 2, "name": "Guard", "action": &"block", "hint": "Plant the shield and stop blows from the front.",
			"note": "Uses the guard bar", "unlock": &"quest", "req": 2},
	&"step_back": {"role": 2, "name": "Step Back", "action": &"step_back", "hint": "Hop back without turning.",
			"cd": "backstep_cd", "unlock": &"quest", "req": 2},
	&"shieldquake": {"role": 2, "name": "Shieldquake", "action": &"crescent", "hint": "Leap, slam the shield, stun everyone near.",
			"cd": "slam_cd", "note": "Fast after a combo", "unlock": &"quest", "req": 2},
	&"breakthrough": {"role": 2, "name": "Breakthrough", "action": &"counter", "hint": "Charge in, then thrust three times.",
			"cd": "rush_cd", "note": "Speeds up Shieldquake", "unlock": &"quest", "req": 2},
	&"guardians_roar": {"role": 2, "name": "Guardian's Roar", "action": &"skill_r", "hint": "Strike and taunt everyone around you.",
			"cd": "roar_cd", "combo_cd": "roar_combo_cd", "unlock": &"quest", "req": 2},
	&"shield_bash": {"role": 2, "name": "Shield Bash", "action": &"class_skill", "hint": "Answer a block: stun, then push with the pike.",
			"cd": "bash_cd", "note": "After a block", "unlock": &"quest", "req": 2},

	&"blade_combo": {"role": 3, "name": "Blade Combo", "action": &"attack", "hint": "Three cuts. The third speeds up Crystal Flurry.",
			"unlock": &"quest", "req": 2},
	&"dash": {"role": 3, "name": "Dash", "action": &"roll", "hint": "Roll through a blow, and through enemies.",
			"cd": "sword_roll_cd", "charges": "sword_rolls", "unlock": &"quest", "req": 2},
	&"crystal_flurry": {"role": 3, "name": "Crystal Flurry", "action": &"crescent", "hint": "Ten rapid cuts, then a fan that always crits.",
			"cd": "cross_cd", "combo_share": "cross_combo_cd", "unlock": &"quest", "req": 2},
	&"passing_cut": {"role": 3, "name": "Passing Cut", "action": &"counter", "hint": "Run in and cut twice.",
			"cd": "twin_rush_cd", "note": "Speeds up Flurry", "unlock": &"quest", "req": 2},
	&"blade_spiral": {"role": 3, "name": "Blade Spiral", "action": &"skill_r", "hint": "Two full turns with both blades out.",
			"cd": "spin_cd", "combo_cd": "spin_combo_cd", "cost": "spin_cost", "unlock": &"quest", "req": 2},
	&"leaping_slash": {"role": 3, "name": "Leaping Slash", "action": &"class_skill", "hint": "Cut all round in the air, then strike on landing.",
			"cd": "leap_cd", "unlock": &"quest", "req": 2},

	&"quickening": {"role": EVERY_CLASS, "name": "Quickening", "action": &"speed_burst", "hint": "Attacks and skills go 30% faster.",
			"cd": "quickening_cd", "lasts": "quickening_time", "unlock": &"quest", "req": 2},
}


static func has(id: StringName) -> bool:
	return SKILLS.has(id)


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


## What a locked skill waits for.
static func unlock_text(id: StringName) -> String:
	var s: Dictionary = SKILLS[id]
	match s.unlock:
		&"quest": return "Complete Quest %d" % s.req
		&"level": return "Reach level %d" % s.req
	return ""


## [the figure on the right of a row, the small line under it], from the hero's live numbers.
static func format_meta(id: StringName, flow: Dictionary) -> Array[String]:
	var s: Dictionary = SKILLS[id]
	var note: String = s.get("note", "")
	if id == &"guard":
		return ["Hold", note]
	if not s.has("cd"):
		return ["Basic", note]
	var main := seconds(float(flow[s.cd]))
	if s.has("cost"):
		main = "%d MP  ·  %s" % [roundi(float(flow[s.cost])), main]
	if s.has("combo_cd"):
		note = "%s after a combo" % seconds(float(flow[s.combo_cd]))
	if s.has("combo_share"):
		note = "Fast, %s after a combo" % seconds(float(flow[s.cd]) * float(flow[s.combo_share]))
	if s.has("lasts"):
		note = "Lasts %s" % seconds(float(flow[s.lasts]))
	if s.has("charges"):
		note = "%d charges" % roundi(float(flow[s.charges]))
	return [main, note]


static func seconds(t: float) -> String:
	return "%s s" % (str(roundi(t)) if is_equal_approx(t, roundf(t)) else "%.1f" % t)
