class_name PlayerProgress
extends RefCounted
## One hero's level, EXP, coins, finished quests and cleared dungeons. The story hero has one and
## so does the combat arena (Game.progress() picks). Every number comes from data/: levels, monsters,
## quests and dungeons.
##
## EXP is one running total in HUNDREDTHS (exp_c), because a tenth of a 2 EXP monster is 0.2. The
## level follows from the total and is never stored on its own.

const DIFFICULTIES: Array[String] = ["easy", "medium", "hard"]  ## a dungeon's, as data/dungeons.json has them

const MAX_RANK := 5  ## points one skill can take

signal leveled_up(level: int)
signal gained(exp_c: int, coins: int)

var exp_c := 0
var level := 1
var level_before := 1  ## the level the last level-up started from: one kill can be worth several
var coins := 0
var quests: Array[String] = []  ## ids of the finished quests
var ranks := {}  ## skill id -> the points in it (D226)
var clears := {}  ## dungeon id -> the DIFFICULTIES cleared


# ---------------------------------------------------------------- the curve
static func max_level() -> int:
	return (DataDB.table(&"levels").levels as Array).size()


## A level's row in data/levels.json.
static func row(at_level: int) -> Dictionary:
	return DataDB.table(&"levels").levels[clampi(at_level, 1, max_level()) - 1]


## The total (hundredths) at which a level starts.
static func start_c(at_level: int) -> int:
	var sum := 0
	for i in range(1, clampi(at_level, 1, max_level())):
		sum += int(row(i).exp_to_next) * 100
	return sum


static func level_at(total_c: int) -> int:
	var at := 1
	while at < max_level() and total_c >= start_c(at + 1):
		at += 1
	return at


## This level's bar in hundredths: x of y. At the cap y is 0.
func bar_c() -> Vector2i:
	return Vector2i(exp_c - start_c(level), int(row(level).exp_to_next) * 100)


# ---------------------------------------------------------------- gaining
func gain(add_c: int, add_coins := 0) -> void:
	add_c = maxi(add_c, 0)
	add_coins = maxi(add_coins, 0)
	if add_c == 0 and add_coins == 0:
		return
	var was := level
	var before := exp_c
	exp_c = mini(exp_c + add_c, start_c(max_level()))
	level = level_at(exp_c)
	coins += add_coins
	if exp_c > before or add_coins > 0:
		gained.emit(exp_c - before, add_coins)  # what was taken: nothing at the cap
	if level > was:
		level_before = was
		leveled_up.emit(level)


## Pays coins out. False, and nothing taken, when there aren't enough.
func spend(n: int) -> bool:
	if n < 0 or coins < n:
		return false
	coins -= n
	return true


## The share of a monster's EXP, in percent, for a hero this many levels above it.
static func gap_percent(above: int) -> int:
	for step: Dictionary in DataDB.table(&"levels").progression.level_gap:
		if not step.has("up_to") or above <= int(step.up_to):
			return int(step.percent)
	return 0


static func _scaled(exp_points: float) -> int:
	return roundi(exp_points * 100.0 * float(DataDB.table(&"levels").progression.exp_multiplier))


## What a kill pays a hero of this level: [EXP in hundredths, coins]. `roll` (0 to 1) decides the coins.
static func kill_reward(tier: StringName, kind: StringName, hero_level: int, roll: float, exp_mult := 1.0) -> Array[int]:
	var t: Dictionary = DataDB.table(&"monsters").tiers.get(String(tier), {})
	var k: Dictionary = DataDB.table(&"monsters").kinds.get(String(kind), {})
	if t.is_empty() or k.is_empty():
		push_error("[PlayerProgress] unknown monster tier %s or kind %s" % [tier, kind])
		return [0, 0]
	var share := gap_percent(hero_level - int(t.level)) / 100.0
	var pays := int(k.coin_chance) >= 100 or roll * 100.0 < float(k.coin_chance)  # randf() can be 1.0
	return [_scaled(float(t.exp) * float(k.exp_mult) * exp_mult * share), int(t.coins) * int(k.coin_mult) if pays else 0]


func reward_kill(tier: StringName, kind: StringName, roll := randf(), exp_mult := 1.0) -> void:
	var pay := kill_reward(tier, kind, level, roll, exp_mult)
	gain(pay[0], pay[1])


## Pays a quest once. False when it is unknown or already paid.
func complete_quest(id: String) -> bool:
	var quest: Dictionary = DataDB.table(&"quests").quests.get(id, {})
	if quest.is_empty():
		push_error("[PlayerProgress] unknown quest %s" % id)
		return false
	if id in quests:
		return false
	quests.append(id)
	gain(_scaled(float(quest.rewards.exp)), int(quest.rewards.coins))
	return true


## The number of the last story quest done; it opens skills.
func story_quests_done() -> int:
	var last := 0
	for id in quests:
		last = maxi(last, int(DataDB.table(&"quests").quests.get(id, {}).get("order", 0)))
	return last


## A dungeon's boss fell: the clear EXP the first time only, its coins every time.
func clear_dungeon(id: String, difficulty := "easy") -> void:
	var dungeon: Dictionary = DataDB.table(&"dungeons").dungeons.get(id, {})
	if dungeon.is_empty():
		push_error("[PlayerProgress] unknown dungeon %s" % id)
		return
	var done: Array = clears.get(id, [])
	var pay := int(dungeon[difficulty].coins)
	if difficulty not in done:
		pay += int(dungeon[difficulty].first_coins)
	var first := done.is_empty()
	if difficulty not in done:
		clears[id] = done + [difficulty]
	gain(_scaled(float(dungeon.clear_exp)) if first else 0, pay)


# ---------------------------------------------------------------- losing
## Takes this level's death loss, never past the start of the level. Returns what went (hundredths).
func lose_on_death() -> int:
	var lost := mini(int(row(level).death_loss) * 100, exp_c - start_c(level))
	exp_c -= lost
	return lost


## For testing (the F3 panel): the start of a level, with no level-up fanfare.
func set_level(to: int) -> void:
	level = clampi(to, 1, max_level())
	exp_c = start_c(level)
	_trim_ranks()


# ---------------------------------------------------------------- skill points
## One for every level after the first and one for every boss's first clear, whatever the difficulty.
func points_earned() -> int:
	return level - 1 + clears.size()


func rank(id: StringName) -> int:
	return int(ranks.get(String(id), 0))


## Each class spends the same points on its own skills; the story's hero has only one class.
func points_left(role: int) -> int:
	return maxi(points_earned() - _spent(role), 0)


func _spent(role: int) -> int:
	var sum := rank(&"quickening")
	for id in SkillCatalog.skills_for_role(role):
		sum += rank(id)
	return sum


## Puts a point into a skill. False when there is none, or the skill is full.
func strengthen(id: StringName, role: int) -> bool:
	if not SkillCatalog.can_grow(id) or rank(id) >= MAX_RANK or points_left(role) < 1:
		return false
	ranks[String(id)] = rank(id) + 1
	return true


## Takes a point back out.
func weaken(id: StringName) -> bool:
	if rank(id) < 1:
		return false
	ranks[String(id)] = rank(id) - 1
	if rank(id) == 0:
		ranks.erase(String(id))
	return true


## A class that has more points in its skills than it earned gets all of them back.
func _trim_ranks() -> void:
	for role: int in [Hero.Role.LANCER, Hero.Role.SWORDSMAN]:
		if _spent(role) > points_earned():
			for id in SkillCatalog.skills_for_role(role):
				ranks.erase(String(id))
			ranks.erase("quickening")


# ---------------------------------------------------------------- saving
## "level" is there for people reading the file; loading goes by "exp".
func to_save() -> Dictionary:
	return {
		"hero": {"level": level, "exp": exp_c / 100.0, "coins": coins},
		"quests": {"completed": quests.duplicate()},
		"dungeons": {"cleared": clears.duplicate(true)},
		"skills": {"points": ranks.duplicate()},
	}


## Reads what to_save() wrote. Missing or odd parts count as nothing done.
func from_save(data: Dictionary) -> void:
	var hero := _dict(data.get("hero"))
	exp_c = clampi(roundi(_number(hero.get("exp")) * 100.0), 0, start_c(max_level()))
	level = level_at(exp_c)
	coins = maxi(int(_number(hero.get("coins"))), 0)
	quests.clear()
	var done: Variant = _dict(data.get("quests")).get("completed")
	if done is Array:
		for id: Variant in done:
			if id is String and id not in quests:
				quests.append(id)
	clears.clear()
	var cleared := _dict(_dict(data.get("dungeons")).get("cleared"))
	for id: Variant in cleared:
		if cleared[id] is Array:
			clears[id] = DIFFICULTIES.filter(func(d: String) -> bool: return d in cleared[id])
	ranks.clear()
	var points := _dict(_dict(data.get("skills")).get("points"))
	for id: Variant in points:
		var n := clampi(int(_number(points[id])), 0, MAX_RANK)
		if id is String and n > 0 and SkillCatalog.can_grow(StringName(id)):
			ranks[id] = n
	_trim_ranks()


static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _number(value: Variant) -> float:
	return float(value) if value is float or value is int else 0.0
