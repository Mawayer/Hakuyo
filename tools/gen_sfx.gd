extends SceneTree
## Generates the placeholder sound effects into assets/sfx/*.wav (run once, headless):
##   Godot --headless --path . -s res://tools/gen_sfx.gd
## Replace any file with a real sound of the same name; the game only knows event names.

const RATE := 22050
var _seed := 1


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/sfx"))
	_save("swing", _whoosh(0.17, 2600.0, 900.0, 0.55))
	_save("swing_heavy", _mix([_whoosh(0.26, 1800.0, 500.0, 0.7), _tone(0.2, 140.0, 90.0, 0.25, 0.0)]))
	_save("hit", _mix([_tone(0.13, 150.0, 55.0, 0.9, 0.0), _noise_burst(0.035, 0.6)]))
	_save("hit_crit", _mix([_tone(0.15, 170.0, 60.0, 0.9, 0.0), _noise_burst(0.04, 0.6), _bell([1900.0, 2850.0], 0.35, 0.35)]))
	_save("block", _mix([_bell([820.0, 1270.0, 2010.0], 0.28, 0.45), _noise_burst(0.03, 0.5)]))
	_save("perfect", _mix([_bell([1320.0, 1980.0, 2640.0, 3960.0], 0.7, 0.5), _noise_burst(0.02, 0.4)]))
	_save("dodge", _whoosh(0.22, 1200.0, 400.0, 0.5))
	_save("hurt", _mix([_tone(0.18, 110.0, 50.0, 0.8, 0.0), _noise_burst(0.12, 0.35)]))
	_save("monster_windup", _tone(0.6, 180.0, 460.0, 0.35, 9.0))
	_save("monster_swipe", _whoosh(0.2, 1500.0, 600.0, 0.6))
	_save("monster_death", _mix([_tone(0.8, 420.0, 70.0, 0.6, 6.0), _noise_tail(0.7, 0.25)]))
	_save("hero_death", _mix([_tone(1.0, 300.0, 55.0, 0.6, 0.0), _noise_tail(0.6, 0.2)]))
	_save("skill_q", _mix([_whoosh(0.3, 3000.0, 700.0, 0.6), _bell([1500.0, 2250.0], 0.4, 0.25)]))
	_save("skill_e", _mix([_whoosh(0.18, 2200.0, 1500.0, 0.6), _tone(0.15, 160.0, 60.0, 0.6, 0.0)]))
	_save("skill_r", _mix([_tone(0.7, 80.0, 38.0, 1.0, 0.0), _noise_tail(0.6, 0.55), _bell([660.0, 990.0], 0.5, 0.2)]))
	_save("no_mana", _mix([_square(0.07, 190.0, 0.3, 0.0), _square(0.07, 150.0, 0.3, 0.1)]))
	_save("respawn", _tone(0.5, 200.0, 640.0, 0.35, 4.0))
	print("[gen_sfx] done")
	quit()


func _rand() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff) * 2.0 - 1.0


func _env(t: float, dur: float, attack := 0.005) -> float:
	if t < attack:
		return t / attack
	return pow(1.0 - clampf((t - attack) / maxf(dur - attack, 0.001), 0.0, 1.0), 2.0)


## Band-limited noise whose brightness sweeps from f0 to f1 (one-pole low-pass on noise).
func _whoosh(dur: float, f0: float, f1: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var fc := lerpf(f0, f1, u)
		var a := 1.0 - exp(-TAU * fc / RATE)
		lp += a * (_rand() - lp)
		lp2 += 0.5 * a * (lp - lp2)
		var env := sin(PI * pow(u, 0.6))
		out[i] = (lp - lp2) * 2.2 * env * amp
	return out


## Sine with a pitch glide (f0 -> f1) and optional tremolo.
func _tone(dur: float, f0: float, f1: float, amp: float, trem_hz: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / dur)
		ph += TAU * f / RATE
		var trem := 1.0 if trem_hz <= 0.0 else 0.75 + 0.25 * sin(TAU * trem_hz * t)
		out[i] = sin(ph) * _env(t, dur) * amp * trem
	return out


func _square(dur: float, f: float, amp: float, delay: float) -> PackedFloat32Array:
	var n := int((dur + delay) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE - delay
		if t < 0.0:
			continue
		out[i] = (1.0 if sin(TAU * f * t) > 0.0 else -1.0) * _env(t, dur, 0.002) * amp
	return out


## Inharmonic partials = metallic clank / chime.
func _bell(freqs: Array, dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		for k in freqs.size():
			s += sin(TAU * freqs[k] * t) * exp(-t * (6.0 + k * 3.0))
		out[i] = s / freqs.size() * amp * minf(t / 0.002, 1.0)
	return out


func _noise_burst(dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = _rand() * _env(float(i) / RATE, dur, 0.001) * amp
	return out


func _noise_tail(dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		lp += 0.15 * (_rand() - lp)
		out[i] = lp * 2.5 * _env(float(i) / RATE, dur, 0.01) * amp
	return out


func _mix(parts: Array) -> PackedFloat32Array:
	var n := 0
	for p in parts:
		n = maxi(n, p.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for p in parts:
		for i in p.size():
			out[i] += p[i]
	return out


func _save(name: String, samples: PackedFloat32Array) -> void:
	var peak := 0.0001
	for s in samples:
		peak = maxf(peak, absf(s))
	var gain := minf(0.9 / peak, 4.0)
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	var err := wav.save_to_wav("res://assets/sfx/%s.wav" % name)
	print("[gen_sfx] %s.wav %s" % [name, "ok" if err == OK else "error %d" % err])
