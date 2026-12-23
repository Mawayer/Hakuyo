extends SceneTree
## Turns the .ogg files of assets/sfx into .wav files with the same samples and removes the .ogg.
## Starting an OGG sets up a decoder (0.55 ms each, on the tick of a hit); a WAV starts in 0.04 ms.
## Music and other long, single sounds stay OGG.
## .\tools\godot.ps1 --headless -s tools/ogg_to_wav.gd     then: .\tools\godot.ps1 --headless --import

const DIR := "res://assets/sfx/"
const BLOCK := 1024


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var made := 0
	var seconds := 0.0
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() != "ogg":
			continue
		var from := load(DIR + f) as AudioStreamOggVorbis
		var got := _samples(from)
		var wav := _pack(got, roundi(from.packet_sequence.sampling_rate))
		if got.is_empty() or wav.save_to_wav(DIR + f.get_basename() + ".wav") != OK:
			push_error("[wav] %s could not be converted" % f)
			continue
		for old: String in [f, f + ".import"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + old))
		made += 1
		seconds += from.get_length()
		print("[wav] %s: %.3f s, %.3f s in the ogg, %s" % [f, wav.get_length(), from.get_length(), "stereo" if wav.stereo else "mono"])
	print("[wav] %d files, %.1f s" % [made, seconds])
	quit(0 if made > 0 else 1)


## Every sample as it is: asked for at the file's own rate, the mixer steps one sample at a time.
func _samples(from: AudioStreamOggVorbis) -> PackedVector2Array:
	var play := from.instantiate_playback()
	var step := AudioServer.get_mix_rate() / from.packet_sequence.sampling_rate
	var left := roundi(from.get_length() * from.packet_sequence.sampling_rate)
	var out := PackedVector2Array()
	play.start(0.0)
	while left > 0:
		var part := play.mix_audio(step, mini(left, BLOCK))
		if part.is_empty():
			break
		out.append_array(part)
		left -= part.size()
	play.stop()
	return out


func _pack(from: PackedVector2Array, rate: int) -> AudioStreamWAV:
	var wide := false
	for v in from:
		if absf(v.x - v.y) > 0.0001:
			wide = true
			break
	var data := PackedByteArray()
	data.resize(from.size() * (4 if wide else 2))
	for i in from.size():
		if wide:
			data.encode_s16(i * 4, roundi(clampf(from[i].x, -1.0, 1.0) * 32767.0))
			data.encode_s16(i * 4 + 2, roundi(clampf(from[i].y, -1.0, 1.0) * 32767.0))
		else:
			data.encode_s16(i * 2, roundi(clampf(from[i].x, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = wide
	wav.data = data
	return wav
