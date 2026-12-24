extends Node
## Sound effects. They are synthesised by assets/make_sounds.gd and kept, because
## making them anew took longer than anything else in starting the game.

const PLUCKS := 6
var _players: Array[AudioStreamPlayer] = []
var _sounds := {}
var _next := 0
var _pluck_last := 0

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Sound"
		add_child(p)
		_players.append(p)
	_sounds = (load("res://assets/sounds.res") as Resource).get_meta("sounds")

## `softer` is in decibels, 0 or less: things far away.
func play(sound: String, pitch := 1.0, softer := 0.0) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	if sound == "rip":           # never the same handful twice running
		_pluck_last = (_pluck_last + 1 + randi() % (PLUCKS - 1)) % PLUCKS
		sound = "rip%d" % _pluck_last
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.92, 1.08)
	p.volume_db = softer
	p.play()
