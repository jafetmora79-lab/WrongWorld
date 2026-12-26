extends Node
## Sound effects. They are synthesised by assets/make_sounds.gd and kept, because
## making them anew took longer than anything else in starting the game.

const PLUCKS := 6
## The voices of the tools (assets/make_voices.py), and how many of each there are.
const VOICES := {"brush_out": 3, "brush_back": 3, "scraper": 3, "wide": 3, "runed": 2, "fling": 3, "gloves": 4, "gulp": 4, "sponge": 4,
	"burst": 1, "wind_call": 1, "wind_cast": 1, "ancient_call": 1, "ancient_cast": 1, "sun_call": 1, "sun_cast": 1}
var _players: Array[AudioStreamPlayer] = []
var _sounds := {}
var _next := 0
var _last := {}                  # which of its variants a voice used last
var _pluck_last := 0

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Sound"
		add_child(p)
		_players.append(p)
	_sounds = (load("res://assets/sounds.res") as Resource).get_meta("sounds")
	for voice: String in VOICES:
		for n: int in VOICES[voice]:
			_sounds["%s%d" % [voice, n]] = load("res://assets/voices/%s%s.wav" % [voice, "" if VOICES[voice] == 1 else str(n)])

## `softer` is in decibels: below 0 for things far away.
func play(sound: String, pitch := 1.0, softer := 0.0) -> AudioStreamPlayer:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	if sound == "rip":           # never the same handful twice running
		_pluck_last = (_pluck_last + 1 + randi() % (PLUCKS - 1)) % PLUCKS
		sound = "rip%d" % _pluck_last
	if VOICES.has(sound):
		var many: int = VOICES[sound]
		var n: int = 0 if many == 1 else (int(_last.get(sound, 0)) + 1 + randi() % (many - 1)) % many
		_last[sound] = n
		sound = "%s%d" % [sound, n]
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.92, 1.08)
	p.volume_db = softer
	p.play()
	return p
