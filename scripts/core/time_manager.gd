extends Node
## One owner for Engine.time_scale (autoload "TimeManager").
## Systems push requests (hit stop, slow motion...). The highest priority wins;
## on equal priority the slowest scale wins. Every request expires in REAL time,
## so time can never stay frozen. Pause is handled by SceneTree.paused, not here.

const PRIO_SLOWMO := 10
const PRIO_HITSTOP := 20
const PRIO_DEATH := 30

var _requests := {}  # StringName -> {scale: float, priority: int, until_us: int, duration: float}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100


## duration_real: seconds of real (unscaled) time. <= 0 means "until clear()".
func request(id: StringName, scale: float, duration_real: float, priority: int) -> void:
	var until_us := -1
	if duration_real > 0.0:
		until_us = Time.get_ticks_usec() + int(duration_real * 1_000_000.0)
	_requests[id] = {"scale": maxf(scale, 0.0), "priority": priority, "until_us": until_us, "duration": duration_real}
	_apply()


func clear(id: StringName) -> void:
	if _requests.erase(id):
		_apply()


func clear_all() -> void:
	_requests.clear()
	Engine.time_scale = 1.0


func is_active(id: StringName) -> bool:
	return _requests.has(id)


func _process(_delta: float) -> void:
	if not _requests.is_empty():
		_apply()


func _apply() -> void:
	var now := Time.get_ticks_usec()
	var best_prio := -1
	var best_scale := 1.0
	for id in _requests.keys():
		var r: Dictionary = _requests[id]
		if r.until_us >= 0 and now >= r.until_us:
			_requests.erase(id)
			continue
		if r.priority > best_prio or (r.priority == best_prio and r.scale < best_scale):
			best_prio = r.priority
			best_scale = r.scale
	Engine.time_scale = best_scale if best_prio >= 0 else 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
