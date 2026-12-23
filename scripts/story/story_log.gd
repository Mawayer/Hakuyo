class_name StoryLog
extends RefCounted
## Where the hero is in the story: his name, the quests under way and their steps, and every small thing
## that was done or decided (flags). It knows data/region1/quests.json and nothing of the scene: the world
## tells it what happened (happen) and does what a step or a talk asks for.
##
## Quests go by their short key (q1 to q5, s1 to s8); PlayerProgress keeps the finished ones by full id.
##
## Conditions, in talks and on spots, are words joined by commas, all of which must hold, each with "!" in
## front for not: active:q1 · done:q1 · open:s2 (can be taken now) · step:q1:tags · flag:x · level:3 · class
## · has:item_id

signal changed
signal started(key: String)
signal stepped(key: String)  ## a step of this quest was finished
signal finished(key: String)

var hero_name := ""
var flags := {}  ## name -> true, or a word or number
var active := {}  ## key -> {"step": int, "seen": {what: times}}
var tracked := ""  ## the quest the tracker shows
## Whether something is so already (a camp down, a lantern lit) when a step starts waiting for it.
var known := func(_what: String, _n: int) -> bool: return false


static func table() -> Dictionary:
	return DataDB.table(&"region1/quests").quests


static func quest(key: String) -> Dictionary:
	return table().get(key, {})


func is_new() -> bool:
	return hero_name == "" and active.is_empty() and flags.is_empty()


func is_active(key: String) -> bool:
	return active.has(key)


func is_done(key: String) -> bool:
	return String(quest(key).get("id", "?")) in Game.story_progress.quests


func can_start(key: String) -> bool:
	var q := quest(key)
	if q.is_empty() or is_active(key) or is_done(key):
		return false
	return Game.story_progress.level >= int(q.get("level", 1)) and holds(q.get("needs", ""))


func start(key: String) -> bool:
	if not can_start(key):
		return false
	active[key] = {"step": 0, "seen": {}}
	if tracked == "" or String(quest(key).kind) == "story":
		tracked = key
	started.emit(key)
	_look_around(key)
	changed.emit()
	return true


## A step begins: what it waits for may have been done before.
func _look_around(key: String) -> void:
	for g: Dictionary in step(key).goals:
		var what: String = g.what
		if (what.begins_with("flag:") and flags.has(what.trim_prefix("flag:"))) or known.call(what, int(g.get("n", 1))):
			active[key].seen[what] = int(g.get("n", 1))
	_try_step(key)


func step(key: String) -> Dictionary:
	if not active.has(key):
		return {}
	var steps: Array = quest(key).steps
	return steps[clampi(active[key].step, 0, steps.size() - 1)]


func step_id(key: String) -> String:
	return step(key).get("id", "")


## How far each part of the step is: [{what, label, have, want}].
func parts(key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if active.has(key):
		for g: Dictionary in step(key).goals:
			var want := int(g.get("n", 1))
			out.append({"what": g.what, "label": g.get("label", ""), "have": mini(int(active[key].seen.get(g.what, 0)), want), "want": want})
	return out


## Something happened in the world ("clear:1A", "talk:haru", "lit:L1", "got:qitem_ferry_tag"). Every quest
## whose step waits for it moves on. True when one did.
func happen(what: String, n := 1) -> bool:
	var moved := false
	for key: String in active.keys():
		if parts(key).any(func(g: Dictionary) -> bool: return g.what == what and g.have < g.want):
			active[key].seen[what] = int(active[key].seen.get(what, 0)) + n
			moved = true
			_try_step(key)
	if moved:
		changed.emit()
	return moved


func _try_step(key: String) -> void:
	if parts(key).any(func(g: Dictionary) -> bool: return g.have < g.want):
		return
	if int(active[key].step) < (quest(key).steps as Array).size() - 1:
		active[key].step = int(active[key].step) + 1
		active[key].seen = {}
		stepped.emit(key)
		_look_around(key)


## The last step's parts are all done: only the turn-in is left.
func is_ready(key: String) -> bool:
	return active.has(key) and int(active[key].step) == (quest(key).steps as Array).size() - 1 \
			and parts(key).all(func(g: Dictionary) -> bool: return g.have >= g.want or String(g.what).begins_with("talk:"))


## Pays the quest and closes it. The world hands over its items.
func finish(key: String) -> bool:
	if not is_ready(key) or not Game.complete_quest(quest(key).id):
		return false
	active.erase(key)
	if tracked == key:
		tracked = "" if active.is_empty() else active.keys()[0]
	finished.emit(key)
	changed.emit()
	return true


func flag(id: String) -> Variant:
	return flags.get(id, false)


func set_flag(id: String, value: Variant = true) -> void:
	if flags.get(id) != value:
		flags[id] = value
		happen("flag:" + id)
		changed.emit()


func track(key: String) -> void:
	if active.has(key):
		tracked = key
		changed.emit()


func holds(condition: String) -> bool:
	for word in condition.split(",", false):
		word = word.strip_edges()
		var want := not word.begins_with("!")
		if _holds_one(word.trim_prefix("!")) != want:
			return false
	return true


func _holds_one(word: String) -> bool:
	var p := word.split(":")
	var arg := p[1] if p.size() > 1 else ""
	match p[0]:
		"active": return is_active(arg)
		"done": return is_done(arg)
		"open": return can_start(arg)
		"ready": return is_ready(arg)
		"step": return is_active(arg) and step_id(arg) == p[2]
		"flag": return str(flags.get(arg, "")) == p[2] if p.size() > 2 else (flags.has(arg) and str(flags[arg]) not in ["", "false", "0"])
		"level": return Game.story_progress.level >= int(arg)
		"class": return flags.has("class") if arg == "" else str(flags.get("class", "")) == arg
		"has": return Game.story_bag.count(StringName(arg)) > 0
	push_error("[StoryLog] unknown condition %s" % word)
	return false


## Text with the name in it. {half} is the tag's: the last half rubbed away, a short name only its last letter.
func fill(text: String) -> String:
	return text.replace("{Name}", hero_name).replace("{half}", half_name())


func half_name() -> String:
	var keep := hero_name.length() - 1 if hero_name.length() <= 3 else ceili(hero_name.length() / 2.0)
	return hero_name.left(keep) + "—".repeat(hero_name.length() - keep)


func to_save() -> Dictionary:
	return {"name": hero_name, "flags": flags.duplicate(), "active": active.duplicate(true), "tracked": tracked}


func from_save(data: Dictionary) -> void:
	hero_name = data.name if data.get("name") is String else ""
	flags = {}
	var kept := PlayerProgress._dict(data.get("flags"))
	for id: Variant in kept:
		if kept[id] is bool or kept[id] is String or kept[id] is float or kept[id] is int:
			flags[str(id)] = kept[id]
	active = {}
	var going := PlayerProgress._dict(data.get("active"))
	for key: Variant in going:
		if key is String and not quest(key).is_empty() and going[key] is Dictionary and not is_done(key):
			var seen := {}
			for what: Variant in PlayerProgress._dict(going[key].get("seen")):
				seen[str(what)] = int(PlayerProgress._number(going[key].seen[what]))
			active[key] = {"step": clampi(int(PlayerProgress._number(going[key].get("step"))), 0, (quest(key).steps as Array).size() - 1), "seen": seen}
	tracked = data.tracked if data.get("tracked") is String and active.has(data.tracked) else ("" if active.is_empty() else active.keys()[0])
	changed.emit()
