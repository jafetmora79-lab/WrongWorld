extends CanvasLayer
## The story before the first game: he watched over the town, a wizard cursed
## him, the moss grew and he fell asleep. It ends behind your own eyes. Space
## skips it. It uses the real valley and the real giant, and puts everything back.

signal over

const Beat := preload("res://slice/beat.gd")
const Look := preload("res://slice/look.gd")
const Wizard := preload("res://slice/wizard.gd")
const Gargoyle := preload("res://slice/gargoyle.gd")
const LENGTH := 43.0
## When each line is on screen: from, to, words.
const LINES := [
	[1.0, 6.4, "Long ago, a giant of stone watched over this valley."],
	[7.4, 12.6, "No storm and no army ever got past him, and the town loved him for it."],
	[13.6, 18.8, "Then came a wizard who wanted the valley for himself."],
	[20.4, 26.6, "He cut cursed signs into the stone. Evil moss grew out of them, and the giant fell asleep."],
	[32.2, 37.0, "Our own wizard can still speak to him in his dreams, but not through all that moss."],
	[37.8, 42.4, "So somebody has to clean him. That is you."],
]
const CUTS := [0.0, 7.0, 13.2, 20.0, 27.4, 31.8, 37.4]

var game: Node
var time := 0.0
var waiting := true              # on the title, until the first click (browsers keep silent until then)
var _start := Look.row(10)
var _skip := Look.row(8)
var _camera := Camera3D.new()
var _villain := Wizard.new()
var _pets: Array = []
var _beam := MeshInstance3D.new()
var _eyes: Array = []
var _bars: Array = []
var _line := Look.words("", 27, Look.bold())
var _title := Look.picture("logo", 900, 183)
var _black := ColorRect.new()
var _env: Environment
var _sun: DirectionalLight3D
var _was := {}
var _told := {}                  # sounds already made

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 5
	_build_screen()
	for node in game.scenery.get_children():
		if node is WorldEnvironment:
			_env = node.environment
		elif node is DirectionalLight3D and _sun == null:
			_sun = node
	game.day.held = game.day.AFTERNOON
	game.day.show_hour()
	_was = {"ambient": _env.ambient_light_color, "sky": _env.background_energy_multiplier, "sun": _sun.light_color, "energy": _sun.light_energy, "fog": _env.fog_light_color}
	for at: Vector3 in game.hand.eyes():
		var head: Node3D = game.hand.parts.head.node
		var eye: MeshInstance3D = game.scenery.part(game.scenery.ball(1.0), game.scenery._mat(Color("ffe08a"), 0.3, 3.0), head.global_transform.affine_inverse() * at, head)
		_eyes.append(eye)
	_villain.tint = Color("ff3a5a")
	_villain.look = Wizard.EVIL
	_villain.size = Vector3(1.24, 1.46, 1.24)
	add_child(_villain)
	_villain.position = Vector3(26, 32, -104)
	for n in 3:                              # his pets
		var one := Gargoyle.new()
		add_child(one)
		one.scale = Vector3.ONE * 1.5
		var a := n * TAU / 3.0
		one.position = _villain.position + Vector3(cos(a) * 9.0, 4.0 + n * 1.6, sin(a) * 9.0)
		one.orders = [{"do": "circle", "at": _villain.position + Vector3(0, 4.0 + n * 1.6, 0), "wide": 8.0 + n * 2.5, "time": 999.0, "from": a}]
		one.visible = false
		_pets.append(one)
	var ray := CylinderMesh.new()
	ray.top_radius = 0.5
	ray.bottom_radius = 0.12
	ray.height = 1.0
	_beam.mesh = ray
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(1.0, 0.12, 0.3, 0.8)
	_beam.material_override = light
	_beam.visible = false
	add_child(_beam)
	game._add_villagers(16)
	_camera.far = 900.0
	_camera.fov = 60.0
	_camera.cull_mask &= ~game.MapView.PAINT
	add_child(_camera)
	_camera.make_current()
	game.player.frozen = true
	_moss(0.0)
	game.hand.sit(1.0)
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
		bar.offset_top = -92 if low else 0
		bar.offset_bottom = 0 if low else 64
		_bars.append(bar)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_line)
	root.add_child(_title)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -92
	_line.offset_bottom = 0
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_skip.add_child(Look.key("Space", 14))
	_skip.add_child(Look.words("Skip", 16, null, Look.QUIET))
	root.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if waiting:
			begin()
		else:
			finish()

## How much of the moss has grown: 0 none, 1 all of it.
func _moss(f: float) -> void:
	for part: Dictionary in game.hand.parts.values():
		for shell: MeshInstance3D in part.shells + part.get("ball_shells", []):
			shell.visible = f > 0.0
			if shell.layers == 2:
				shell.material_override.set_shader_parameter("grown", f)
		part.sprig_node.visible = f >= 1.0
	for f_: Dictionary in game.features.list:
		for p: Dictionary in f_.points:
			if p.veil != null:
				p.veil.visible = f >= 1.0
			if p.sign != null:
				p.sign.visible = f >= 1.0

func _dark(f: float) -> void:
	_env.ambient_light_color = (_was.ambient as Color).lerp(Color("a48fd0"), f)
	_env.background_energy_multiplier = lerpf(_was.sky, 0.28, f)
	_env.fog_light_color = (_was.fog as Color).lerp(Color("3a2250"), f)
	_sun.light_color = (_was.sun as Color).lerp(Color("d3a8e0"), f)
	_sun.light_energy = lerpf(_was.energy, 0.95, f)

func _once(sound: String, at: float, pitch := 1.0) -> void:
	var key := "%s%s" % [sound, at]
	if time >= at and not _told.has(key):
		_told[key] = true
		game.sfx.play(sound, pitch)

func update(delta: float) -> void:
	if not waiting:
		time += minf(delta, 0.1)      # a slow frame never swallows a line
	var t := time
	# what happens
	_dark(smoothstep(13.0, 17.5, t) * (1.0 - smoothstep(26.0, 31.0, t)))
	var fall := clampf((t - 22.0) / 3.6, 0.0, 1.0)
	fall = Beat.fall(0.0, 1.0, fall) - 0.02 * Beat.swell(25.6, 26.4, t)   # down on his back, and one small bounce
	if t < 28.0:
		# he holds his head up to look over the valley, and it sinks as he goes
		game.hand._nod = (0.07 + sin(t * 0.5) * 0.03) * (1.0 - fall)
		game.hand._sit_to(1.0 - fall)
		_moss(clampf((t - 19.6) / 6.8, 0.0, 0.999))
	elif not _told.has("grown"):
		_told.grown = true
		game.hand._nod = 0.0
		game.hand.sit(0.0)
		_moss(1.0)
	var open := 1.0 - smoothstep(20.5, 23.5, t)
	open *= 1.0 - 0.92 * pow(sin(PI * clampf((t - 9.5) / 0.5, 0.0, 1.0)), 2.0)   # one slow blink
	for eye: MeshInstance3D in _eyes:
		eye.scale = game.hand.eye_shape(open)
		eye.visible = open > 0.03
	_villain.visible = t > 12.0 and t < 21.0
	for one: Node3D in _pets:
		one.visible = _villain.visible
		one.set_process(one.visible)
	if t > 13.2 and t < 15.4 and not _told.has("sneer"):
		_told.sneer = true
		_villain.talk(2.3)
	var chest: Vector3 = game.hand._upper.body.global_transform * Vector3(0, 17, 22)
	if t > 15.6 and t < 21.0:
		_villain.evoke(clampf((t - 15.6) / 5.6, 0.0, 0.76), chest)
	_villain.watch = chest
	_beam.visible = t > 17.0 and t < 20.0
	if _beam.visible:
		var from: Vector3 = (_villain.hand_at(0) + _villain.hand_at(1)) * 0.5
		var reach := clampf((t - 17.0) / 0.35, 0.02, 1.0)
		var way := (chest - from) * reach
		var thick := 1.0 + sin(t * 40.0) * 0.25
		_beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(thick, way.length(), thick)), from + way * 0.5)
	_once("chime", 0.6, 0.6)
	_once("breath", 7.6, 0.55)
	_once("wave", 13.3, 0.5)
	_once("rumble", 15.6, 0.7)
	_once("quake", 21.2, 0.8)
	_once("thud", 25.6, 0.7)
	_once("chime", 28.0, 0.75)
	_once("breath", 28.6, 0.5)
	if t > 31.8 and t < 37.4:
		game.scenery.wizard.watch = _camera.global_position
		if not _told.has("talk"):
			_told.talk = true
			game.scenery.wizard.talk(5.2)
	_film(t)
	_write(t)
	if t >= LENGTH:
		finish()

## Where the camera is and what it looks at.
func _film(t: float) -> void:
	var shot := 0
	for n in CUTS.size():
		if t >= CUTS[n]:
			shot = n
	var end: float = CUTS[shot + 1] if shot + 1 < CUTS.size() else LENGTH
	var f: float = (t - CUTS[shot]) / (end - CUTS[shot])
	var s := smoothstep(0.0, 1.0, f)
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var fov := 60.0
	match shot:
		0:   # from among the townsfolk, up at him
			from = Vector3(48, 2.3, -76).lerp(Vector3(44, 3.6, -72), s)
			to = Vector3(33, 3, -56).lerp(Vector3(6, 44, -12), smoothstep(0.3, 1.0, f))
		1:   # his face
			var face: Vector3 = (_eyes[0].global_position + _eyes[1].global_position) * 0.5
			from = face + Vector3(26, -8, -42).lerp(Vector3(17, -5, -32), s)
			to = face + Vector3(0, -3, 0)
			fov = 48.0
		2:   # over the evil wizard's shoulder
			var him: Vector3 = _villain.global_position
			var way: Vector3 = (Vector3(0, 46, -8) - him).normalized()
			if t < 15.7:                         # first, his face
				var ahead := (way * Vector3(1, 0, 1)).normalized()
				var near := smoothstep(13.2, 15.7, t)
				from = him + ahead * lerpf(3.7, 2.6, near) + ahead.cross(Vector3.UP) * lerpf(-1.3, -0.7, near) + Vector3(0, lerpf(1.5, 1.8, near), 0)
				to = him + Vector3(0, 2.28, 0)
				_camera.fov = 44.0
				_camera.look_at_from_position(from, to)
				return
			var side := way.cross(Vector3.UP).normalized()
			from = him - way * lerpf(4.6, 6.2, s) + side * lerpf(2.6, 1.7, s) + Vector3(0, 2.2, 0)
			to = him + way * 40.0 + Vector3(0, 2, 0) - side * 3.0
			fov = 55.0
		3:   # he goes down
			from = Vector3(98, 26, -58).lerp(Vector3(82, 34, -40), s)
			to = Vector3(0, 34, 0).lerp(Vector3(0, 8, 22), smoothstep(0.25, 0.8, f))
			var jolt := (1.0 - clampf((t - 25.6) / 1.2, 0.0, 1.0)) if t > 25.6 else smoothstep(21.5, 25.0, t) * 0.2
			from += Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), sin(t * 27.0 + 2.0)) * jolt * jolt * 0.5
		4:   # asleep, with the name of the game over him
			from = Vector3(74, 58, -96).lerp(Vector3(56, 50, -84), s)
			to = Vector3(0, 6, 8)
			fov = 52.0
		5:   # the town's own wizard
			var him: Vector3 = game.scenery.wizard.global_position + game.scenery.wizard._stroll
			var out: Vector3 = (game.start - him) * Vector3(1, 0, 1)
			out = out.normalized()
			from = him + out * lerpf(4.0, 3.4, s) + Vector3(0, 1.9, 0) + out.cross(Vector3.UP) * lerpf(-0.8, 0.2, s)
			to = him + Vector3(0, 1.55, 0)
			fov = 48.0
		6:   # down from the sky and in behind your own eyes
			var eye: Transform3D = game.player.camera.global_transform
			var into := smoothstep(0.0, 0.92, f)
			from = (eye.origin + Vector3(17, 21, -25)).lerp(eye.origin, into)
			to = Vector3(20, 8, 6).lerp(eye.origin - eye.basis.z * 20.0, into)
			fov = lerpf(60.0, game.player.camera.fov, into)
	_camera.fov = fov
	_camera.look_at_from_position(from, to)

func _write(t: float) -> void:
	_start.visible = waiting
	_skip.visible = not waiting
	if waiting:
		_title.modulate.a = 1.0
		_title.visible = true
		_black.color.a = 0.45
		_start.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
		return
	_line.text = ""
	for row: Array in LINES:
		if t >= row[0] and t < row[1]:
			_line.text = row[2]
			_line.modulate.a = minf(minf((t - row[0]) / 0.6, (row[1] - t) / 0.5), 1.0)
	_title.modulate.a = maxf(1.0 - t / 0.7, smoothstep(27.9, 28.9, t) * (1.0 - smoothstep(31.0, 31.7, t)))
	_title.visible = _title.modulate.a > 0.0
	# black at the start, and a short dip between some shots
	var black := 0.45 * (1.0 - smoothstep(0.0, 1.0, t))
	for cut: float in [7.0, 13.2, 27.4, 31.8]:
		black = maxf(black, 1.0 - clampf(absf(t - cut) / 0.35, 0.0, 1.0))
	_black.color.a = black
	var slide := smoothstep(LENGTH - 1.2, LENGTH, t)
	_bars[0].offset_bottom = 64.0 * (1.0 - slide)
	_bars[1].offset_top = -92.0 * (1.0 - slide)

## Everything back the way the game expects it.
func finish() -> void:
	if game.intro != self:
		return
	game.intro = null
	_dark(0.0)
	game.day.held = -1.0
	_moss(1.0)
	game.hand._nod = 0.0
	game.hand.sit(0.0)
	for eye in _eyes:
		eye.queue_free()
	for one: Node3D in game._villagers:
		one.queue_free()
	game._villagers.clear()
	game.player.frozen = false
	game.player.camera.make_current()
	over.emit()
	queue_free()
