extends SceneTree
## Offline synthesis. Run with Godot --headless --script tools/ferry_audio.gd.
const RATE := 24000
func _initialize() -> void:
	var bell := PackedFloat32Array()
	bell.resize(RATE*2)
	tone(bell,0.0,440.0,2.0,0.54,2.4)
	save("bell",bell)
	var score := PackedFloat32Array()
	score.resize(RATE*32)
	var melody := [74,76,81,79,76,74,69,67, 62,69,72,74,76,72,69,67, 74,76,81,86,83,81,79,76, 74,69,67,64,62,57,60,64]
	for i in 32:
		if i%8 != 7:
			tone(score,i+(.44 if i%4==2 else .06),hz(melody[i]),3.1,0.15,1.7)
		if i%4==0:
			var n: int = [38,34,36,33,38,43,36,33][i/4]
			for j in 3:
				tone(score,i+j*0.52,hz(n+[0,12,19][j]),5.2,0.125,0.92)
		if i%4==3: tone(score,i+.53,hz(melody[i]+12),1.8,0.044,2.6)
	for i in score.size():
		var t := i/float(RATE)
		score[i] += (sin(TAU*73*t)+0.4*sin(TAU*110*t))*0.032*(0.65+0.35*sin(t*TAU/8.0))
	save("dusk",score)
	quit()

func hz(key: int) -> float:
	return 440.0*pow(2.0,(key-69.0)/12.0)

func tone(out: PackedFloat32Array, start: float, f: float, duration: float, vol: float, decay: float) -> void:
	for i in int(RATE*duration):
		var t := i/float(RATE)
		var a := TAU*f*t
		var env := minf(1,t*150.0)*minf(1,(duration-t)*12.0)*exp(-t*decay)
		out[(int(start*RATE)+i)%out.size()] += vol*env*(sin(a)+0.33*sin(a*2.013)+0.21*sin(a*3.002)+0.19*sin(a*4.91)*exp(-t*7.0))

func save(id: String, samples: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size()*2)
	for i in samples.size(): bytes.encode_s16(i*2,int(clampf(samples[i],-1,1)*32000))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = bytes
	stream.save_to_wav("res://assets/sfx/ferry_"+id+".wav")

