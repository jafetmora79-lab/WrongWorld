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
var _run := AudioStreamPlayer.new()
var _over := AudioStreamPlayer.new()
var _loops := {}

func _ready() -> void:
	for one: AudioStreamPlayer in [_run, _over]:
		one.bus = "Sound"
		add_child(one)
	for tool_: String in RUNS:
		for sound: String in [tool_, RUNS[tool_].over]:
			if not _loops.has(sound):
				var wav: AudioStreamWAV = load("res://assets/voices/%s.wav" % sound)
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
				_loops[sound] = wav

## `work`: 0 nothing to do, 1 moss coming off, or water meeting stone.
func run(tool_: String, work: float) -> void:
	if tool_ != id:
		id = tool_
		loud = 0.0
		over = 0.0
		_run.stream = _loops[id]
		_over.stream = _loops[RUNS[id].over]
	_asked = HOLD
	_work = work
	if not _run.playing:
		_run.volume_db = -80.0
		_over.volume_db = -80.0
		_run.play(randf() * 1.5)
		_over.play(randf() * 1.5)

func _process(delta: float) -> void:
	if not _run.playing:
		return
	delta = minf(delta, 0.05)
	_asked -= delta
	var on := _asked > 0.0
	var how: Dictionary = RUNS[id]
	loud = move_toward(loud, 1.0 if on else 0.0, delta / (how.up if on else how.down))
	over = lerpf(over, _work if on else 0.0, 1.0 - exp(-9.0 * delta))
	if loud <= 0.0:
		_run.stop()
		_over.stop()
		id = ""
		return
	_run.pitch_scale = lerpf(how.low, 1.0, loud) * lerpf(1.0, how.load, over)
	_run.volume_db = linear_to_db(maxf(pow(loud, 1.3) * lerpf(0.75, 1.0, over), 0.0001))
	_over.volume_db = linear_to_db(maxf(loud * over * 0.9, 0.0001))
