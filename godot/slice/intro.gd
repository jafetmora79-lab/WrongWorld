extends CanvasLayer
## The opening film, before the first game. What is told, and when, is in slice/tale.gd;
## slice/film.gd plays it with the real valley, giant and people; here are its words, its
## bars and black, the title, and leaving it. Space skips it at any moment, and it ends
## behind your own eyes.
##
## To see it again while working on it: start the game with FILM=1 in the environment, or
## FILM=<scene> to begin at a scene ("FILM=curse"). In the test build, F9 plays it over
## whatever you are doing, and 1 to 7 jump to a scene while it runs.

signal over

const Beat := preload("res://slice/beat.gd")
const Look := preload("res://slice/look.gd")
const Tale := preload("res://slice/tale.gd")
const Film := preload("res://slice/film.gd")
static var LENGTH := Tale.length()

var game: Node
var time := 0.0
var waiting := true              # on the title, until the first click (browsers keep silent until then)
var tune := "title"              # the piece slice/music.gd should play
var film := Film.new()
var _start := Look.row(10)
var _skip := Look.row(8)
var _bars: Array = []
var _line := Look.words("", 28, Look.bold())
var _title := Look.picture("logo", 900, 183)
var _black := ColorRect.new()
var _teller := AudioStreamPlayer.new()
var _spoken := ""

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 5
	_build_screen()
	_teller.bus = "Sound"
	_teller.volume_db = 3.0
	add_child(_teller)
	game.player.frozen = true
	add_child(film)
	film.setup(game)
	update(0.0)

func _build_screen() -> void:
	var root := Control.new()
	root.theme = Look.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for low in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		bar.offset_top = -96 if low else 0
		bar.offset_bottom = 0 if low else 56
		_bars.append(bar)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.add_theme_constant_override("line_spacing", 0)
	root.add_child(_line)
	root.add_child(_title)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -96
	_line.offset_bottom = -4
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.offset_left = -450.0
	_title.offset_right = 450.0
	_title.offset_top = -92.0
	_title.offset_bottom = 92.0
	_skip.add_child(Look.key("Space", 14))
	_skip.add_child(Look.words("Skip", 16, null, Look.QUIET))
	root.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_start.add_child(Look.key("Click", 20))
	_start.add_child(Look.words("to begin", 24, Look.bold()))
	root.add_child(_start)
	_start.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_start.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_start.offset_top += 110
	_start.offset_bottom += 110

func begin() -> void:
	waiting = false

## Jumps to a scene, by its name or number (1 to 7).
func jump(where: Variant) -> void:
	for n in Tale.SCENES.size():
		if str(where) == Tale.SCENES[n].name or str(where) == str(n + 1):
			begin()
			time = Tale.start(n)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if waiting:
			begin()
		else:
			finish()
	elif OS.has_feature("demo") and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_7:
		get_viewport().set_input_as_handled()
		jump(event.physical_keycode - KEY_0)

func update(delta: float) -> void:
	if not waiting:
		time += minf(delta, 0.1)      # a slow frame never swallows a line
	var now := Tale.at(time)
	film.play_at(now[0], now[1], delta)
	_hear(now[0], now[1], delta)
	_write(now[0], now[1])
	if time >= LENGTH:
		finish()

## The piece this moment asks for: the last cue passed, in this scene or one before it.
func _hear(scene: int, t: float, delta: float) -> void:
	if waiting:
		return
	var found := false
	for n in range(scene, -1, -1):
		var cues: Array = Tale.SCENES[n].music
		for k in range(cues.size() - 1, -1, -1):
			if n < scene or t >= cues[k][0]:
				tune = cues[k][1]
				found = true
				break
		if found:
			break
	if Tale.SCENES[scene].name == "title":
		tune = "reveal"
	game.music.under = move_toward(game.music.under, 0.26 if _teller.playing else 1.0, delta * 2.0)
	film.hush = game.music.under

func _write(scene: int, t: float) -> void:
	_start.visible = waiting
	_skip.visible = not waiting
	if waiting:
		_title.modulate.a = 1.0
		_title.visible = true
		_black.color.a = 0.45
		_start.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
		return
	var it: Dictionary = Tale.SCENES[scene]
	_line.text = ""
	for row: Array in it.lines:
		if t >= row[0] and t < row[0] + row[1]:
			_line.text = row[2]
			_line.modulate.a = minf(minf((t - row[0]) / 0.4, (row[0] + row[1] - t) / 0.35), 1.0)
			if _spoken != row[3]:
				_spoken = row[3]
				var voice := Tale.voice(row[3])
				if voice != null:
					_teller.stream = voice
					_teller.play()
	var last: bool = it.name == "title"
	_title.modulate.a = smoothstep(0.35, 1.3, t) * (1.0 - smoothstep(3.7, 4.4, t)) if last else 0.0
	_title.visible = _title.modulate.a > 0.0
	_title.pivot_offset = Vector2(450, 92)
	_title.scale = Vector2.ONE * lerpf(0.94, 1.0, Beat.ease_to(0.3, 1.8, t))
	# out of the dark, and a short dip into it between most scenes
	var black := 1.0 - smoothstep(0.0, 1.0, t / it.black) if it.black > 0.0 else 0.0
	if scene + 1 < Tale.SCENES.size() and Tale.SCENES[scene + 1].black > 0.0:
		black = maxf(black, smoothstep(it.seconds - 0.35, it.seconds, t))
	_black.color.a = black
	var slide := smoothstep(it.seconds - 1.6, it.seconds - 0.2, t) if last else 0.0
	_bars[0].offset_bottom = 56.0 * (1.0 - slide)
	_bars[1].offset_top = -96.0 * (1.0 - slide)
	_skip.modulate.a = 1.0 - slide

## Everything back the way the game expects it.
func finish() -> void:
	if game.intro != self:
		return
	game.intro = null
	film.clear()
	game.music.under = 1.0
	game.player.frozen = false
	if time < LENGTH and DisplayServer.get_name() != "headless":
		_soften()
	over.emit()
	queue_free()

## Skipped: the dark lifts quickly, instead of one picture jumping to the next.
func _soften() -> void:
	var over_all := CanvasLayer.new()
	over_all.layer = 6
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_all.add_child(dark)
	game.add_child(over_all)
	var fade := over_all.create_tween()
	fade.tween_property(dark, "color:a", 0.0, 0.6)
	fade.tween_callback(over_all.queue_free)
