class_name Fx
## Short, deterministic cues. Allocate each waveform once, even on a retry.
const CUES := {
	"step": [126, 0.055, 0.65], "cut": [680, 0.12, 0.55], "throw": [830, 0.18, 0.22],
	"hurt": [240, 0.24, 0.25], "dash": [420, 0.14, 0.55], "lift": [420, 0.46, 0.09],
	"blast": [110, 0.34, 0.36], "charge": [880, 0.19, 0.02], "parry": [1400, 0.25, 0.02],
	"block": [490, 0.115, 0.1], "gong": [220, 1.24, 0.01], "lock": [550, 0.2, 0.03], "surf": [120, 0.71, 0.65],
	"note0": [330, 0.58, 0.0], "note1": [440, 0.58, 0.0], "note2": [554, 0.58, 0.0],
	"bloom": [784, 0.65, 0.008], "close": [210, 0.36, 0.09], "hoof": [76, 0.19, 0.12],
	"wing": [325, 0.36, 0.24], "cinder": [114, 0.18, 0.4], "draw": [452, 0.54, 0.045],
	"ebb": [724, 0.56, 0.03], "flow": [362, 0.54, 0.02], "clasp": [346, 0.86, 0.035],
	"palm": [62, 0.65, 0.22], "rob": [196, 1.05, 0.06], "tear": [104, 1.38, 0.20],
	"umbra": [92, 0.72, 0.02], "fuse": [294, 2.10, 0.0],
	"note3": [660, 0.58, 0.0], "awaken": [88, 1.25, 0.04], "win": [330, 1.7, 0.0],
}
static var sounds := {}
static var _hitstops := 0


static func hitstop(duration := 0.05) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_hitstops += 1
	Engine.time_scale = 0.05
	await tree.create_timer(duration, true, false, true).timeout
	_hitstops = maxi(_hitstops - 1, 0)
	if _hitstops == 0:
		Engine.time_scale = 1.0


static func shake(amount: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_viewport().get_camera_2d()
	if cam and cam.has_method("add_trauma"):
		cam.add_trauma(amount)


static func burst(parent: Node, at: Vector2, color: Color) -> void:
	var spark := ColorBurst.new()
	spark.position = at
	spark.color = color
	parent.add_child(spark)


static func sound(at: Node, kind: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not sounds.has(kind):
		sounds[kind] = _sample(kind)
	var voice := AudioStreamPlayer.new()
	voice.stream = sounds[kind]
	voice.volume_db = -17 if kind == "step" else -7
	at.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


static func _sample(kind: String) -> AudioStreamWAV:
	var spec: Array = CUES[kind]
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	var n := int(stream.mix_rate * spec[1])
	samples.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var pitch := -0.42
	if kind in ["lift", "charge", "draw"]:
		pitch = 0.35
	elif kind.begins_with("note") or kind in ["win", "gong", "awaken", "bloom"]:
		pitch = 0.0
	elif kind in ["flow", "umbra"]:
		pitch = 0.27
	elif kind in ["clasp", "fuse"]:
		pitch = 0
	for i in n:
		var t := float(i) / n
		var a := float(TAU * spec[0] * i / stream.mix_rate)
		var tone := sin(a * (1.0 + t * pitch))
		if pitch == 0:
			tone += sin(a * 2.005) * 0.37 + sin(a * 3.04) * 0.12
		if kind == "bloom":
			tone = 0.45 * (tone + sin(a*1.501)*0.9 + sin(a*2.0)*0.75)
		if kind == "gong":
			tone = 0.48 * (tone + sin(a*0.499) + sin(a*1.51)*0.4 + sin(a*2.73)*0.25)
		if kind == "win":
			tone += sin(a * 1.5) * 0.62 + sin(a * 1.25) * 0.3
		if kind == "fuse":
			tone = (sin(a) + sin(a*1.25)*smoothstep(0.03,0.1,t) + sin(a*1.5)*smoothstep(0.09,0.16,t) + sin(a*2.0)*smoothstep(0.15,0.23,t)) * 0.68
		elif kind == "clasp":
			tone = sin(a*0.5) + 0.68*sin(a*2.73) + 0.45*sin(a*4.11)
		elif kind in ["ebb", "flow", "rob"]:
			tone += 0.5*sin(a*1.5*(1.0+t*pitch)) + 0.29*sin(a*2.01)
		elif kind in ["palm", "tear", "umbra"]:
			tone += 0.65*sin(a*0.71) + 0.3*sin(a*1.93)
		if kind == "umbra":
			tone *= 0.42 + 0.58 * pow(cos(PI * (2.0*t + t*t)), 4)
		var value := lerpf(tone, rng.randf_range(-1, 1), spec[2])
		samples.encode_s16(i * 2, clampi(int(value * pow(1 - t, 2) * minf(1, i / 60.0) * 10500), -32768, 32767))
	stream.data = samples
	return stream
