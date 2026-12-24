extends Node
## Sound effects by event name (autoload "Sfx"). Files: assets/sfx/<event>.wav, or
## <event>_01.wav, _02.wav... for takes picked at random (never the same one twice
## running); replace any file to change the sound. A missing event plays nothing (one
## warning). Pooled players on the "SFX" bus, small random pitch variation.
## WAV, not OGG: an OGG sets up a decoder each time it starts, 0.55 ms on the very tick of a hit
## (tools/ogg_to_wav.gd converts one).

const DIR := "res://assets/sfx/"
const POOL := 14
const EVENTS := [
	"swing", "swing_heavy", "hit", "hit_crit", "block", "guard_break",
	"dash", "step_back", "footstep", "hurt", "hero_death", "respawn", "weapon_awaken",
	"skill_shieldquake", "skill_breakthrough", "skill_guardians_roar", "skill_shield_bash",
	"skill_crystal_flurry_cut", "skill_crystal_flurry_fan", "skill_passing_cut",
	"skill_blade_spiral", "skill_leaping_slash",
	"monster_windup", "monster_swipe", "monster_death",
	"boss_windup", "boss_reap", "boss_reap_last", "boss_lunge",  # tools/make_story_sounds.py
	"boss_bell_slam", "boss_claw_sweep", "boss_echoing_toll", "boss_echo_wave", "boss_phase2_toll",
	"crab_snap",
	"caster_windup", "summoner_windup", "shade_windup", "elite_windup", "crab_windup", "bolt_throw",  # tools/make_story_sounds.py
	"shiori_heal", "shiori_cleanse",
	"sea_toll", "sea_draw", "small_bell", "stone_hum", "lantern_catch",  # the story's (tools/make_story_sounds.py)
]
## Per-event volume trims (dB). The files are levelled alike, so what is not a hit or a
## skill sits under them here: movement, enemy cries, Shiori.
const VOLUME := {
	"block": -1.0, "swing_heavy": -2.0, "swing": -4.0, "hurt": -2.0,
	"dash": -5.0, "step_back": -4.0, "footstep": -15.0,
	"skill_crystal_flurry_cut": -7.0, "weapon_awaken": -2.0,
	"monster_windup": -6.0, "monster_swipe": -4.0, "monster_death": -3.0, "crab_snap": -4.0,
	"caster_windup": -7.5, "summoner_windup": -1.5, "shade_windup": -7.5, "elite_windup": -3.0, "crab_windup": -0.5, "bolt_throw": -3.5,
	"boss_windup": -5.0, "boss_reap": -1.5, "boss_reap_last": -2.5, "boss_lunge": -3.0, "boss_claw_sweep": -2.0, "boss_echoing_toll": -1.0, "boss_echo_wave": -4.0,
	"sea_toll": -4.0, "sea_draw": -13.0, "small_bell": -10.0, "stone_hum": -8.0, "lantern_catch": -8.0,
	"respawn": -6.0, "shiori_heal": -4.0, "shiori_cleanse": -6.0,
}

## The hero's and monsters' cries: F3 "Voices" mutes them (until the game closes).
const VOICES := ["hurt", "hero_death", "monster_windup", "elite_windup", "shade_windup", "monster_death"]

var voices_on := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _warned := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, -4.0)
	for e: String in EVENTS:
		var stream := _load_event(e)
		if stream:
			_streams[e] = stream
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)


## One file as it is; numbered takes wrapped in a randomizer.
func _load_event(event: String) -> AudioStream:
	for path: String in [DIR + event + ".wav", DIR + event + ".ogg"]:
		if ResourceLoader.exists(path):
			return load(path)
	var takes := AudioStreamRandomizer.new()
	var i := 1
	for kind: String in ["wav", "ogg"]:
		while ResourceLoader.exists("%s%s_%02d.%s" % [DIR, event, i, kind]):
			takes.add_stream(-1, load("%s%s_%02d.%s" % [DIR, event, i, kind]))
			i += 1
	return takes if takes.streams_count > 0 else null


## `from` starts that far into the file (s): a skill's sound whose blow is not at its start.
func play(event: StringName, _at := Vector3.ZERO, volume_db := 0.0, pitch_var := 0.08, from := 0.0) -> void:
	var s: AudioStream = _streams.get(String(event))
	if s == null:
		if not _warned.has(event):
			_warned[event] = true
			push_warning("[Sfx] no sound for '%s' (expected %s%s.wav)" % [event, DIR, event])
		return
	if not voices_on and String(event) in VOICES:
		return
	if event == &"sea_toll":
		Music.hush(s.get_length() * 0.6)
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.volume_db = volume_db + float(VOLUME.get(String(event), 0.0))
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play(from)

func _exit_tree() -> void:
	for player in _players:
		player.stop()
