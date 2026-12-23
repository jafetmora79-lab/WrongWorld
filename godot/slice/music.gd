extends Node
## Plays the right piece for the moment and slides from one to the next. By day
## and by night a piece plays once and then the valley has a while to itself.

const PIECES := ["title", "day", "night", "raid", "spell", "dragon"]
const SLIDE := 3.0               # seconds from one piece to the next
const REST := Vector2(35.0, 70.0)

var game: Node
var piece := ""                  # what the moment asks for
var playing := ""                # what is heard (empty while it rests)
var _streams := {}
var _voices: Array = []          # {player, loud, to, left}
var _rest := 0.0
var _turns := 0

func setup(owner_game: Node) -> void:
	game = owner_game
	process_mode = PROCESS_MODE_ALWAYS
	for one: String in PIECES:
		_streams[one] = load("res://assets/music/%s.ogg" % one)
		_streams[one].loop = true
	for n in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = -80.0
		add_child(player)
		_voices.append({"player": player, "loud": 0.0, "to": 0.0, "left": 0.0})

func wanted() -> String:
	if game.rescue != null:
		return "dragon"
	if game.menu.at_title() or game.intro != null or game._ending != null:
		return "title"
	if game.spell != null:
		return "spell"
	if game.raid.active:
		return "raid"
	return "night" if game.day.night > 0.5 else "day"

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	var want := wanted()
	if want != piece:
		piece = want
		_rest = 0.0
		_start(want)
	elif playing == "":
		_rest -= delta
		if _rest <= 0.0:
			_turns += 1
			_start("title" if want == "day" and _turns % 3 == 2 else want)   # now and then the full tune
	for voice: Dictionary in _voices:
		var player: AudioStreamPlayer = voice.player
		if not player.playing:
			continue
		voice.loud = move_toward(voice.loud, voice.to, delta / SLIDE)
		player.volume_db = linear_to_db(maxf(sin(voice.loud * PI / 2.0), 0.0001))
		voice.left -= delta
		if voice.to > 0.0 and voice.left < SLIDE and piece in ["day", "night"]:
			voice.to = 0.0
			playing = ""
			_rest = randf_range(REST.x, REST.y)
		if voice.loud <= 0.0 and voice.to <= 0.0:
			player.stop()

func _start(what: String) -> void:
	if playing == what:
		return
	playing = what
	var free: Dictionary = _voices[0] if _voices[0].loud <= _voices[1].loud else _voices[1]
	for voice: Dictionary in _voices:
		voice.to = 0.0
	free.player.stream = _streams[what]
	free.loud = 0.0
	free.to = 1.0
	free.left = _streams[what].get_length()
	free.player.volume_db = -80.0
	free.player.play()
