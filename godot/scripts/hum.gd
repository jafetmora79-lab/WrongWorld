extends Node
## Tools that run rather than strike: motors, suction, water. Each has a loop of its own
## that starts up, runs for as long as you hold, and dies away; and a second one laid over
## it for what it is doing: grit under a brush, moss in the pipe, water on the stone.
## Say run() every frame it is in use.

## over: the second loop; up, down: seconds to start and to stop; low: the pitch it starts from; load: what work does to its pitch
const RUNS := {
	"rotary": {"over": "grit", "up": 0.30, "down": 0.45, "low": 0.55, "load": 0.93},
	"rotary2": {"over": "grit", "up": 0.35, "down": 0.60, "low": 0.60, "load": 0.96},
	"vacuum": {"over": "gobble", "up": 0.30, "down": 0.50, "low": 0.60, "load": 0.92},
	"cyclone": {"over": "gobble", "up": 0.45, "down": 0.70, "low": 0.50, "load": 0.92},
	"sprayer": {"over": "splash", "up": 0.07, "down": 0.14, "low": 0.90, "load": 1.0},
	"sprayer2": {"over": "splash", "up": 0.09, "down": 0.18, "low": 0.88, "load": 1.0},
	"star_sprayer": {"over": "splash", "up": 0.09, "down": 0.35, "low": 0.90, "load": 1.0},
}
const HOLD := 0.1                 # it is still in use this long after the last word of it

var id := ""
var loud := 0.0                   # 0 still, 1 running
var over := 0.0                   # the same for what it is doing
var _asked := 0.0
var _work := 0.0
var _voices: Array = []           # two of them: {sound, players, turn, next, pitch, loud}
var _loops := {}

func _ready() -> void:
	for n in 2:
		var voice := {"sound": "", "players": [], "turn": 0, "next": 0.0}
		for k in 2:
			var one := AudioStreamPlayer.new()
			one.bus = "Sound"
			add_child(one)
			voice.players.append(one)
		_voices.append(voice)
	for tool_: String in RUNS:
		for sound: String in [tool_, RUNS[tool_].over]:
			if not _loops.has(sound):
				_loops[sound] = load("res://assets/voices/%s.wav" % sound)

## `work`: 0 nothing to do, 1 moss coming off, or water meeting stone.
func run(tool_: String, work: float) -> void:
	if tool_ != id:
		id = tool_
		loud = 0.0
		over = 0.0
		stop()
		_voices[0].sound = id
		_voices[1].sound = RUNS[id].over
	_asked = HOLD
	_work = work

func stop() -> void:
	for voice: Dictionary in _voices:
		voice.sound = ""
		for one: AudioStreamPlayer in voice.players:
			one.stop()

func running() -> bool:
	return id != ""

## Each copy swells and fades by itself; the next begins in the middle of it.
func _keep_on(voice: Dictionary, pitch: float, how_loud: float, delta: float) -> void:
	var long: float = _loops[voice.sound].get_length()
	var first: bool = not (voice.players[0].playing or voice.players[1].playing)
	voice.next -= delta * pitch
	if first or voice.next <= 0.0:
		voice.turn = 1 - voice.turn
		voice.next = long * (0.12 if first else 0.5)
		var one: AudioStreamPlayer = voice.players[voice.turn]
		one.stream = _loops[voice.sound]
		one.play(long * 0.38 if first else 0.0)      # the first is heard at once
	for one: AudioStreamPlayer in voice.players:
		one.pitch_scale = pitch
		one.volume_db = linear_to_db(maxf(how_loud, 0.0001))

func _process(delta: float) -> void:
	if id == "":
		return
	delta = minf(delta, 0.05)
	_asked -= delta
	var on := _asked > 0.0
	var how: Dictionary = RUNS[id]
	loud = move_toward(loud, 1.0 if on else 0.0, delta / (how.up if on else how.down))
	over = lerpf(over, _work if on else 0.0, 1.0 - exp(-9.0 * delta))
	if loud <= 0.0:
		stop()
		id = ""
		return
	_keep_on(_voices[0], lerpf(how.low, 1.0, loud) * lerpf(1.0, how.load, over), pow(loud, 1.3) * lerpf(0.75, 1.0, over), delta)
	_keep_on(_voices[1], 1.0, loud * over * 0.9, delta)
