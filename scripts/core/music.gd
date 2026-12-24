extends Node
## The music (autoload "Music", D220). A scene tells what fits the place he is in (follow); a fight and the Bell
## Warden come before that. One track plays at a time and the next fades in over it; a place's track goes on from
## where it was left, a fight's starts from its first bar.
## Files: assets/music/<track>.ogg. A track without a file is passed over for the next in the list, so a new one needs
## only its file: cut the loop with tools/music/loop_cut.py, make the OGG with tools/music/to_ogg.py, and give the
## import the loop and tempo that loop_cut prints.

const DIR := "res://assets/music/"
const TRACKS := ["dusk_coast", "village", "pine_shrine", "shipwreck", "shiori_theme", "tide_cave", "overland_combat",
		"cave_combat", "boss_warden_p1", "boss_warden_p2"]
const BUS := &"Music"
const BUS_DB := -6.0
## dB on top of the file: the Warden's wind-up is a low sound, and has to stand over his music.
const LEVEL := {"boss_warden_p1": -2.0, "boss_warden_p2": -2.0}
const FIGHTS := ["overland_combat", "cave_combat", "boss_warden_p1", "boss_warden_p2"]
## Beats of what is playing that the next one waits for, so that it comes in on one.
const ON_BEAT := {"overland_combat": 1, "cave_combat": 1, "boss_warden_p2": 4}
const FADE_FIGHT := 0.4  ## s, into a fight's track
const FADE_BOSS_OFF := 2.5  ## out of the Warden's
const FADE := 2.0
const AFTER_FIGHT := 4.0  ## s without a fight before its music ends
const STAY := 1.0  ## s in a new place before the music follows: no flapping on a border, or between two scenes
const LOST := 2.0  ## s without a scene that says what fits, before it goes quiet
const TALK_DB := -6.0  ## under a talk and the pause card
const DEAD_DB := -12.0
const HUSH_DB := -12.0  ## under the Warden's toll from far away
const DUCK_RATE := 24.0  ## dB a second

var now := ""  ## what plays, "" for silence
var duck := 0.0  ## dB
var _of: Node  ## the scene that says what fits
var _ask: Callable
var _players := {}  ## track -> its player, once it has a file
var _gain := {}  ## track -> 0 to 1
var _speed := {}  ## track -> how fast that changes, a second
var _fight := 0.0  ## s left of its music
var _place: Array[String] = []
var _next_place: Array[String] = []
var _held := 0.0  ## s that _next_place has held
var _wait := -1.0  ## s to the beat
var _alone := 0.0  ## s without such a scene
var _bus_db := INF
var _hush := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), Game.automated)
	for track: String in TRACKS:
		if ResourceLoader.exists(DIR + track + ".ogg"):
			add_track(track, load(DIR + track + ".ogg"))
	_set_bus()


func add_track(track: String, stream: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = BUS
	p.volume_db = -80.0
	add_child(p)
	_players[track] = p
	_gain[track] = 0.0
	_speed[track] = 1.0 / FADE


func has(track: String) -> bool:
	return _players.has(track)


## `ask` returns the tracks that fit where he is, best first; an empty list is silence. It counts while `of` lives.
func follow(of: Node, ask: Callable) -> void:
	_of = of
	_ask = ask


## Makes room for a sound that has to be heard alone.
func hush(seconds: float) -> void:
	_hush = maxf(_hush, seconds)


func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.001), 0.1)  # slow motion doesn't slow a fade, a long load doesn't cut it
	_hush = maxf(_hush - dt, 0.0)
	_choose(dt)
	for track: String in _players:
		_fade(track, dt)
	duck = move_toward(duck, _duck_wanted(), DUCK_RATE * dt)
	_set_bus()


# ---------------------------------------------------------------- what should play
func _choose(dt: float) -> void:
	var asked: Array[String] = []
	if is_instance_valid(_of) and _of.is_inside_tree():
		asked = _ask.call()
		_alone = 0.0
	else:
		_alone += dt
		if _alone < LOST:
			asked = _next_place
	if asked != _next_place:
		_next_place = asked
		_held = 0.0
	_held += dt
	if _held >= STAY or asked.is_empty():  # silence is asked for by a scene, and starts with it
		_place = _next_place
	var boss := _boss()
	if boss:
		_fight = 0.0
		_go(["boss_warden_p2", "boss_warden_p1"] if boss.phase == 2 else ["boss_warden_p1"], dt)
		return
	_fight = AFTER_FIGHT if _fighting() else maxf(_fight - dt, 0.0)
	var list: Array[String] = _place.duplicate()
	if _fight > 0.0:
		if "tide_cave" in list:
			list.push_front("overland_combat")
			list.push_front("cave_combat")
		else:
			list.push_front("overland_combat")
	_go(list, dt)


## The Warden in his fight: not at his rope, not on his knees, not gone.
func _boss() -> BossBellWarden:
	var b := get_tree().get_first_node_in_group(&"boss") as BossBellWarden
	return b if b and not b.waits and not b.kneeling and b.state != Monster.State.DEAD else null


## Someone is after him, and he has struck or been struck. A swing at the air is no fight.
func _fighting() -> bool:
	var hero := get_tree().get_first_node_in_group(&"hero") as Hero
	if hero == null or not hero.in_combat() or hero.state == Hero.State.DEAD:
		return false
	for e in get_tree().get_nodes_in_group(&"enemy"):
		var m := e as Monster
		if m and m.is_in_combat():
			return true
	return false


## The first of the list that has a file, on the beat if it asks for one.
func _go(list: Array, dt: float) -> void:
	var track := ""
	for t: String in list:
		if _players.has(t):
			track = t
			break
	if track == now:
		_wait = -1.0
		return
	if ON_BEAT.has(track) and now != "":
		if _wait < 0.0:
			_wait = _to_beat(_players[now], ON_BEAT[track])
		_wait -= dt
		if _wait > 0.0:
			return
	_wait = -1.0
	_switch(track)


func _to_beat(p: AudioStreamPlayer, beats: int) -> float:
	var s := p.stream as AudioStreamOggVorbis
	if s == null or s.bpm <= 0.0:
		return 0.0
	var long := 60.0 / s.bpm * beats
	return long - fmod(p.get_playback_position(), long)


func _switch(track: String) -> void:
	var speed := 1.0 / (FADE_FIGHT if track in FIGHTS else (FADE_BOSS_OFF if now.begins_with("boss") else FADE))
	for t: String in _players:
		_speed[t] = speed
	now = track
	if track == "":
		return
	var p: AudioStreamPlayer = _players[track]
	if p.stream_paused:
		p.stream_paused = false
	elif not p.playing:
		p.play()


# ---------------------------------------------------------------- how loud
func _fade(track: String, dt: float) -> void:
	var p: AudioStreamPlayer = _players[track]
	var to := 1.0 if track == now else 0.0
	if _gain[track] == to and (to == 1.0 or not p.playing or p.stream_paused):
		return
	_gain[track] = move_toward(_gain[track], to, _speed[track] * dt)
	# two tracks that cross keep the same loudness between them
	p.volume_db = maxf(linear_to_db(sin(_gain[track] * PI * 0.5)), -80.0) + float(LEVEL.get(track, 0.0))
	if _gain[track] == 0.0 and to == 0.0:
		if track in FIGHTS:
			p.stop()
		else:
			p.stream_paused = true


func _duck_wanted() -> float:
	var db := HUSH_DB if _hush > 0.0 else 0.0
	var hero := get_tree().get_first_node_in_group(&"hero") as Hero
	if hero and hero.state == Hero.State.DEAD:
		db = minf(db, DEAD_DB)
	var talk := get_tree().get_first_node_in_group(TalkBox.GROUP) as TalkBox
	if get_tree().paused or (talk and talk.visible):
		db = minf(db, TALK_DB)
	return db


func _set_bus() -> void:
	var db := maxf(BUS_DB + duck + linear_to_db(Game.music_volume), -80.0)
	if db != _bus_db:
		_bus_db = db
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), db)


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players.values():
		p.stop()
