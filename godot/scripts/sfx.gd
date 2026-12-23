extends Node
## Placeholder sounds, synthesised at start so the project needs no audio files yet.

const RATE := 22050
var _players: Array[AudioStreamPlayer] = []
var _sounds := {}
var _next := 0

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sounds["pull"] = _noise(0.13, 0.35, 0.5)
	_sounds["rake"] = _noise(0.28, 0.12, 0.35)
	_sounds["cauldron"] = _tones([180.0, 240.0, 320.0, 260.0, 420.0], 0.09)
	_sounds["buy"] = _tones([520.0, 660.0, 880.0], 0.08)
	_sounds["scrape"] = _noise(0.35, 0.55, 0.3)
	_sounds["brush"] = _noise(0.09, 0.7, 0.18)
	_sounds["whirr"] = _tones([95.0, 118.0, 104.0], 0.04)
	_sounds["spray"] = _noise(0.2, 0.8, 0.22)
	_sounds["vacuum"] = _noise(0.25, 0.18, 0.25)
	_sounds["wave"] = _noise(0.8, 0.06, 0.6)
	_sounds["rumble"] = _noise(2.5, 0.015, 1.0)
	_sounds["breath"] = _noise(3.2, 0.03, 0.55)
	_sounds["quake"] = _quake(7.4)
	_sounds["thud"] = _boom(1.4)
	_sounds["crack"] = _noise(0.09, 0.8, 0.5)
	_sounds["root"] = _noise(0.2, 0.12, 0.7)
	_sounds["rip"] = _rip(0.3)
	_sounds["plop"] = _plop(0.2)
	_sounds["chime"] = _tones([392.0, 523.0, 659.0, 784.0, 1046.0], 0.14)

func play(sound: String, pitch := 1.0) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.9, 1.1)
	p.play()

## Filtered noise with a fast fade: a soft tearing or scraping sound.
func _noise(length: float, brightness: float, volume: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var last := 0.0
	var count := int(length * RATE)
	for i in count:
		last = lerpf(last, randf_range(-1.0, 1.0), brightness)
		var t := float(i) / count
		samples.append(last * volume * minf(t * 12.0, 1.0) * pow(1.0 - t, 2.0))
	return _wav(samples)

## Roots giving way: a run of small snaps that ends in one wet tear.
func _rip(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := 0.0
	var snap := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		if rng.randf() < lerpf(60.0, 260.0, t) / RATE:
			snap = rng.randf_range(0.5, 1.0)
		snap *= 0.994
		last = lerpf(last, rng.randf_range(-1.0, 1.0), lerpf(0.55, 0.25, t))
		samples.append(last * (snap * 0.9 + 0.25 * t) * minf(t * 20.0, 1.0) * minf((1.0 - t) * 4.0, 1.0))
	return _wav(samples)

## Something soft dropping into thick brew.
func _plop(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var angle := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		angle += TAU * lerpf(210.0, 620.0, t * t) / RATE
		samples.append(sin(angle) * 0.4 * pow(1.0 - t, 1.6) * minf(t * 30.0, 1.0))
	return _wav(samples)

## Seven seconds of the ground grinding: deep tones, grit and irregular knocks.
func _quake(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := 0.0
	var grit := 0.0
	var knock := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		var s := float(i) / RATE
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.025)
		grit = lerpf(grit, rng.randf_range(-1.0, 1.0), 0.35)
		if rng.randf() < 4.0 / RATE:
			knock = 1.0
		knock *= 0.9993
		var swell := minf(t * 7.0, 1.0) * minf((1.0 - t) * 5.0, 1.0)
		samples.append((low * 2.6 + sin(TAU * 38.0 * s) * 0.35 + sin(TAU * 57.0 * s) * 0.2 * low * 6.0 + grit * (0.1 + knock * 0.55)) * swell * 0.75)
	return _wav(samples)

## The limb coming to rest.
func _boom(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var low := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		low = lerpf(low, randf_range(-1.0, 1.0), 0.06)
		samples.append((low * 1.8 + sin(TAU * (48.0 - 22.0 * t) * i / RATE) * 0.8) * pow(1.0 - t, 2.5) * minf(t * 60.0, 1.0))
	return _wav(samples)

## A quick run of rising notes.
func _tones(notes: Array, length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for freq in notes:
		var count := int(length * RATE)
		for i in count:
			var t := float(i) / count
			samples.append(sin(TAU * freq * i / RATE) * 0.3 * sin(PI * t))
	return _wav(samples)

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
