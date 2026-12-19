class_name Ambience
extends Node

var ocean: AudioStreamPlayer
var steps: Array[AudioStreamPlayer] = []
var splash_player: AudioStreamPlayer
var _plips: Array[AudioStreamPlayer] = []
var _layers: Array[AudioStreamPlayer] = []
var muted := false
var _primed := false


func _ready() -> void:
	ocean = AudioStreamPlayer.new()
	ocean.stream = load("res://assets/audio/ocean_loop.ogg")
	ocean.volume_db = -14.0
	if ocean.stream != null:
		ocean.stream.loop = true
	add_child(ocean)
	for n in ["step_sand_0", "step_grass_0", "step_wood_0", "step_water_0"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.ogg" % n)
		p.volume_db = -8.0
		add_child(p)
		steps.append(p)
	# 0 is the sink. 1..8 climb a major scale, one degree per skip.
	for i in 9:
		var p := AudioStreamPlayer.new()
		p.stream = _plip_wav(i)
		p.volume_db = -7.0 if i > 0 else -11.0
		add_child(p)
		_plips.append(p)
	for kind in ["sand", "grass", "wood"]:
		var layer := AudioStreamPlayer.new()
		layer.stream = _foot_wav(kind)
		layer.volume_db = -12.0
		add_child(layer)
		_layers.append(layer)
	splash_player = _plips[1]


func start() -> void:
	if ocean.stream != null and not ocean.playing and not muted:
		ocean.play()


func prime() -> void:
	# First play() of a step or a plip used to stall a later frame.
	if _primed:
		return
	_primed = true
	var players: Array[AudioStreamPlayer] = []
	players.append_array(steps)
	players.append_array(_plips)
	players.append_array(_layers)
	for p in players:
		if p.stream == null:
			continue
		var db := p.volume_db
		p.volume_db = -80.0
		p.play()
		p.volume_db = db


func splash(skip: int = 1) -> void:
	if muted or _plips.is_empty():
		return
	var i := 0 if skip <= 0 else clampi(skip, 1, _plips.size() - 1)
	var p := _plips[i]
	if p.stream == null:
		return
	p.play()


func _plip_wav(index: int) -> AudioStreamWAV:
	var rate := 22050
	var sink := index == 0
	var dur := 0.18 if sink else 0.050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + index
	# F5 and up the major scale. Skip 1 is F5, skip 8 is the octave.
	var semis := [0, 2, 4, 5, 7, 9, 11, 12]
	var freq := 698.46 * pow(2.0, float(semis[clampi(index - 1, 0, semis.size() - 1)]) / 12.0)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var s := 0.0
		if sink:
			# A short click, then a soft splash tail. Not a low thud.
			var attack := clampf(t / 0.002, 0.0, 1.0)
			var click := sin(t * TAU * 1860.0) * exp(-t * 260.0) * 0.42
			var body := sin(t * TAU * 280.0) * exp(-t * 16.0) * 0.16
			var wash := (rng.randf() * 2.0 - 1.0) * exp(-t * 11.0) * 0.38
			s = (click + body + wash) * attack
		else:
			var u := t / dur
			var glide := freq * (1.0 + 0.045 * u)
			phase += TAU * glide / float(rate)
			var attack := clampf(t / 0.0028, 0.0, 1.0)
			var env := attack * exp(-t * 48.0)
			var tone := sin(phase) * 0.70
			var click := (rng.randf() * 2.0 - 1.0) * exp(-t * 240.0) * 0.42
			s = (tone + click) * env
		var v := int(clampf(s, -1.0, 1.0) * 26000.0)
		data[i * 2] = v & 255
		data[i * 2 + 1] = (v >> 8) & 255
	return _wav(rate, data)


func _foot_wav(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.09
	var freq := 140.0
	var noise_w := 0.35
	var tone_w := 0.4
	var decay := 28.0
	if kind == "wood":
		dur = 0.045
		freq = 680.0
		noise_w = 0.12
		tone_w = 0.7
		decay = 55.0
	elif kind == "grass":
		dur = 0.08
		freq = 95.0
		noise_w = 0.18
		tone_w = 0.45
		decay = 24.0
	else:
		dur = 0.11
		freq = 120.0
		noise_w = 0.62
		tone_w = 0.16
		decay = 16.0
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + kind.length()
	for i in n:
		var t := float(i) / float(rate)
		var env := exp(-t * decay)
		var s := sin(t * TAU * freq) * tone_w + (rng.randf() * 2.0 - 1.0) * noise_w
		s *= env
		var v := int(clampf(s, -1.0, 1.0) * 24000.0)
		data[i * 2] = v & 255
		data[i * 2 + 1] = (v >> 8) & 255
	return _wav(rate, data)


func _wav(rate: int, data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func foot(kind: String) -> void:
	if muted:
		return
	var i := 0
	var pitch := 0.82
	var layer := 0
	if kind == "grass":
		i = 1
		pitch = 0.94
		layer = 1
	elif kind == "wood":
		i = 2
		pitch = 1.16
		layer = 2
	elif kind == "water":
		i = 3
		pitch = 1.0
		layer = -1
	if i < steps.size() and steps[i].stream != null:
		steps[i].pitch_scale = pitch
		steps[i].play()
	if layer >= 0 and layer < _layers.size() and _layers[layer].stream != null:
		_layers[layer].play()
