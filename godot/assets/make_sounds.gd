extends SceneTree
## Makes every sound effect once and keeps them in assets/sounds.res:
##     godot --headless --path godot -s res://assets/make_sounds.gd

const RATE := 22050
const PLUCKS := 6
## Sounds heard thousands of times in a game: [no brighter than this many hertz,
## no louder than this, where 1 is as loud as can be].
const SOFT := {
	"pull": [900.0, 0.10], "root": [700.0, 0.11], "crack": [1300.0, 0.12], "scrape": [1200.0, 0.11],
	"brush": [1400.0, 0.06], "scrub": [1000.0, 0.07], "whirr": [500.0, 0.06], "spray": [1600.0, 0.06], "vacuum": [600.0, 0.07],
	"wave": [700.0, 0.16], "plop": [1200.0, 0.14], "cauldron": [1200.0, 0.14], "rake": [900.0, 0.10],
	# rarer, so they may stand out, but never enough to make anyone jump
	"chime": [4000.0, 0.12], "buy": [3000.0, 0.12], "quake": [2500.0, 0.38], "thud": [1500.0, 0.34],
	"bell": [1500.0, 0.11], "wings": [320.0, 0.12], "growl": [420.0, 0.11],
	"clank": [2400.0, 0.15], "swish": [900.0, 0.09], "zip": [1300.0, 0.07],
	"roar": [620.0, 0.24], "flame": [620.0, 0.17],
}
var _sounds := {}

func _init() -> void:
	seed(5)
	_sounds["pull"] = _noise(0.13, 0.35, 0.5)
	_sounds["rake"] = _noise(0.28, 0.12, 0.35)
	_sounds["cauldron"] = _tones([180.0, 240.0, 320.0, 260.0, 420.0], 0.09)
	_sounds["buy"] = _tones([520.0, 660.0, 880.0], 0.08)
	_sounds["scrape"] = _noise(0.35, 0.55, 0.3)
	_sounds["brush"] = _noise(0.09, 0.7, 0.18)
	_sounds["scrub"] = _noise(0.24, 0.45, 0.25)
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
	_sounds["bell"] = _bell(2.6)
	_sounds["wings"] = _noise(0.42, 0.05, 0.6)
	_sounds["growl"] = _growl(1.1)
	_sounds["roar"] = _growl(2.6)
	_sounds["flame"] = _noise(3.0, 0.16, 0.8)
	for n in PLUCKS:
		_sounds["rip%d" % n] = _pluck(n)
	_sounds["plop"] = _plop(0.2)
	_sounds["chime"] = _tones([392.0, 523.0, 659.0, 784.0, 1046.0], 0.14)
	_sounds["clank"] = _clank(0.55)
	_sounds["swish"] = _swish(0.26)
	_sounds["zip"] = _zip(0.5)
	for sound: String in SOFT:
		_sounds[sound] = _soften(_sounds[sound], SOFT[sound][0], SOFT[sound][1])
	var kept := Resource.new()
	kept.set_meta("sounds", _sounds)
	ResourceSaver.save(kept, "res://assets/sounds.res", ResourceSaver.FLAG_COMPRESS)
	print("saved ", _sounds.size())
	quit()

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

## Iron biting into stone: a dull knock with a short ring to it.
func _clank(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var last := 0.0
	for i in int(length * RATE):
		var t := float(i) / RATE
		var ring := 0.0
		for part: Array in [[523.0, 0.5, 9.0], [1247.0, 0.35, 13.0], [1903.0, 0.22, 18.0], [2710.0, 0.10, 26.0]]:
			ring += sin(TAU * part[0] * t) * part[1] * exp(-part[2] * t)
		last = lerpf(last, randf_range(-1.0, 1.0), 0.35)
		samples.append((ring * 0.6 + last * exp(-45.0 * t) + sin(TAU * 150.0 * t) * exp(-28.0 * t) * 0.8) * minf(t * 900.0, 1.0) * (1.0 - t / length))
	return _wav(samples)

## Something whirled past your ear: it swells and is gone.
func _swish(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var last := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		last = lerpf(last, randf_range(-1.0, 1.0), 0.05 + 0.16 * sin(t * PI))
		samples.append(last * pow(sin(t * PI), 2.0))
	return _wav(samples)

## Rope running out through a hand.
func _zip(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var last := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		last = lerpf(last, randf_range(-1.0, 1.0), 0.30)
		samples.append(last * minf(t * 10.0, 1.0) * (1.0 - t) * (0.6 + 0.4 * sin(TAU * 70.0 * t * length)))
	return _wav(samples)

## A handful of damp moss coming loose: a muffled rustle with a soft little
## bump under it. Quiet, because you hear it all game long.
func _pluck(n: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + n
	var length := rng.randf_range(0.17, 0.24)
	var tufts: Array = []            # two or three small rustles running together
	for k in rng.randi_range(2, 3):
		tufts.append([rng.randf_range(0.1, 0.5), rng.randf_range(0.12, 0.22), rng.randf_range(0.5, 1.0)])
	var note := rng.randf_range(95.0, 125.0)
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		var swell := 0.0
		for tuft: Array in tufts:
			swell += tuft[2] * exp(-pow((t - tuft[0]) / tuft[1], 2.0))
		var body := sin(TAU * note * (1.0 - 0.25 * t) * i / RATE) * 0.1 * exp(-t * 7.0)
		samples.append((rng.randf_range(-1.0, 1.0) * swell * 0.6 + body) * smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.55, t))
	return _soften(_wav(samples), rng.randf_range(650.0, 950.0), 0.09)

## Takes the hiss off a sound and sets how loud its loudest moment is.
func _soften(sound: AudioStreamWAV, brightest: float, peak: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var keep := 1.0 - exp(-TAU * brightest / RATE)
	var a := 0.0
	var b := 0.0
	var top := 0.0001
	for i in sound.data.size() / 2:
		a += (sound.data.decode_s16(i * 2) / 32767.0 - a) * keep
		b += (a - b) * keep
		samples.append(b)
		top = maxf(top, absf(b))
	for i in samples.size():
		samples[i] *= peak / top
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

## The town bell, a long way off.
func _bell(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for i in int(length * RATE):
		var s := float(i) / RATE
		var out := 0.0
		for part: Array in [[1.0, 1.0, 1.4], [2.0, 0.5, 2.2], [2.41, 0.35, 3.2], [3.02, 0.2, 4.5]]:
			out += sin(TAU * 233.0 * part[0] * s) * part[1] * exp(-s * part[2])
		samples.append(out * 0.4 * minf(s * 200.0, 1.0) * smoothstep(length, length - 0.4, s))
	return _wav(samples)

## Stone in the throat.
func _growl(length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var angle := 0.0
	var low := 0.0
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / count
		angle += TAU * lerpf(104.0, 58.0, t) / RATE
		low = lerpf(low, randf_range(-1.0, 1.0), 0.08)
		samples.append((sin(angle) + sin(angle * 2.0) * 0.4 + low * 1.5) * (0.6 + 0.4 * sin(TAU * 23.0 * i / RATE)) * sin(PI * t) * 0.4)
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
