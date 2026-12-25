extends CanvasLayer
## What wakes him. The last of the curse is off and the town wizard speaks the
## words, but the evil wizard's dragon comes over the mountains first. It burns
## roofs, turns on the people, and a hand of stone comes down between them.
## It plays through the waking's own camera; afterwards the waking goes on as it
## always did. Space skips it. Nothing you own is touched and the fires go out.

const Look := preload("res://slice/look.gd")
const Box := preload("res://slice/speech_box.gd")
const Dragon := preload("res://slice/dragon.gd")
const LENGTH := 50.0
const CUTS := [0.0, 4.0, 8.0, 12.5, 16.0, 20.0, 25.0, 29.0, 33.0, 37.0, 42.0, 44.5]
const OPEN := 17.6               # his eyes
const FIRE := 20.4               # at the people
const LAND := 21.4               # his hand
const HIT := 32.0
const LINES := [
	[0.4, 3.8, "Wizard: \"It is done. Wake, old friend. Your town has missed you.\""],
	[5.0, 7.8, "Wizard: \"...What is that?\""],
	[8.6, 12.2, "Wizard: \"His dragon! It felt the curse break!\""],
	[13.0, 15.8, "Wizard: \"Old friend... please. Now!\""],
	[26.4, 28.4, "\"NO.\""],
	[45.8, 49.2, "\"Good morning.\""],
]
const SIZE := 4.4
const CROWD := Vector3(37, 0, -56)
const HOVER := Vector3(61, 25, -90)
const SHIELD := Vector3(45, 9.5, -67)
const FACE := Vector3(2, 60, -62)          # where the dragon is when he hits it
const GONE := Vector3(400, 150, -190)      # and where it ends up

var game: Node
var time := 0.0
var dragon := Dragon.new()
var _fire := CPUParticles3D.new()
var _wash := CPUParticles3D.new()        # where the flames break on his hand
var _breath := CPUParticles3D.new()
var _dust := CPUParticles3D.new()
var _light := OmniLight3D.new()
var _roofs: Array = []                   # {at, flames, smoke, from}
var _star := MeshInstance3D.new()
var _told := {}
var _last := Vector3.ZERO
var _black := ColorRect.new()
var _white := ColorRect.new()
var _line := Look.words("", 27, Look.bold())
var _words := Box.new(700.0)      # the wizard's own box
var _skip := Look.row(8)
var _shake := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 5
	_build_screen()
	add_child(dragon)
	dragon.scale = Vector3.ONE * SIZE
	_particles(_fire, 300, 1.25, 5.2, [Color(1.0, 0.86, 0.50, 0.0), Color(1.0, 0.72, 0.28, 0.75), Color(1.0, 0.36, 0.06, 0.60), Color(0.45, 0.07, 0.02, 0.0)], true)
	_fire.spread = 7.0
	_fire.scale_amount_curve = _grows(0.42, 1.5)
	_particles(_wash, 170, 0.9, 6.5, [Color(1.0, 0.75, 0.3, 0.7), Color(1.0, 0.42, 0.08, 0.55), Color(0.4, 0.06, 0.02, 0.0)], true)
	_wash.spread = 88.0
	_wash.initial_velocity_min = 9.0
	_wash.initial_velocity_max = 24.0
	_wash.scale_amount_curve = _grows(0.5, 1.4)
	_particles(_breath, 190, 2.0, 11.0, [Color(0.85, 0.93, 1.0, 0.0), Color(0.88, 0.95, 1.0, 0.20), Color(0.9, 0.95, 1.0, 0.0)], false)
	_breath.spread = 9.0
	_breath.scale_amount_curve = _grows(0.3, 1.8)
	_particles(_dust, 130, 2.6, 9.0, [Color(0.80, 0.63, 0.48, 0.55), Color(0.72, 0.56, 0.44, 0.0)], false)
	_dust.one_shot = true
	_dust.explosiveness = 0.94
	_dust.direction = Vector3.UP
	_dust.spread = 86.0
	_dust.initial_velocity_min = 5.0
	_dust.initial_velocity_max = 17.0
	_dust.damping_min = 5.0
	_dust.damping_max = 9.0
	_light.light_color = Color("ff9a3c")
	_light.omni_range = 60.0
	_light.light_energy = 0.0
	add_child(_light)
	var homes: Array = game.scenery.town.homes
	for row in [[Vector3(37, 0, -100), 9.5], [Vector3(44, 0, -95), 10.1], [Vector3(50, 0, -89), 10.7], [Vector3(61, 0, -100), 11.2]]:
		var near: Dictionary = homes[0]
		for h: Dictionary in homes:
			if h.at.distance_squared_to(row[0]) < near.at.distance_squared_to(row[0]):
				near = h
		var top: Vector3 = near.at + Vector3(0, near.roof[0] + near.roof[2] * 0.62, 0)
		var flames := CPUParticles3D.new()
		_particles(flames, 46, 0.95, 2.7, [Color(1.0, 0.80, 0.35, 0.85), Color(1.0, 0.40, 0.07, 0.7), Color(0.4, 0.06, 0.02, 0.0)], true)
		var smoke := CPUParticles3D.new()
		_particles(smoke, 26, 3.4, 4.2, [Color(0.10, 0.08, 0.10, 0.0), Color(0.12, 0.10, 0.12, 0.55), Color(0.2, 0.18, 0.2, 0.0)], false)
		smoke.scale_amount_curve = _grows(0.5, 1.7)
		for p: CPUParticles3D in [flames, smoke]:
			p.global_position = top
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(2.0, 0.7, 2.0)
			p.direction = Vector3.UP
			p.spread = 14.0
			p.initial_velocity_min = 2.5
			p.initial_velocity_max = 5.5
			p.gravity = Vector3(0, 3.0, 0)
		_roofs.append({"at": top, "flames": flames, "smoke": smoke, "from": row[1]})
	var quad := QuadMesh.new()
	quad.size = Vector2(34, 34)
	var twinkle := ShaderMaterial.new()
	twinkle.shader = Shader.new()
	twinkle.shader.code = game.Beauty.TWINKLE
	_star.mesh = quad
	_star.material_override = twinkle
	_star.visible = false
	add_child(_star)
	game.raid.flock.map(func(g): g.queue_free())
	game.raid.flock.clear()
	game.hand.sit(1.0)
	game.hand.wake_pose(0.0)
	_mood("watch")
	update(0.0)

func _build_screen() -> void:
	var root := Control.new()
	root.theme = Look.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row in [[_white, Color("ffe9c0")], [_black, Color.BLACK]]:
		row[0].color = row[1]
		row[0].color.a = 0.0
		row[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(row[0])
		row[0].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for low in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		bar.offset_top = -92 if low else 0
		bar.offset_bottom = 0 if low else 64
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_line)
	root.add_child(_words)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_top = -92
	_line.offset_bottom = 0
	_skip.add_child(Look.key("Space", 14))
	_skip.add_child(Look.words("Skip", 16, null, Look.QUIET))
	root.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _grows(from: float, to: float) -> Curve:
	var curve := Curve.new()
	curve.max_value = 2.0
	curve.add_point(Vector2(0, from))
	curve.add_point(Vector2(1, to))
	return curve

## Soft round puffs: `bright` ones add their light, the others cover.
func _particles(p: CPUParticles3D, amount: int, life: float, size: float, colours: Array, bright: bool) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bright else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = bright
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 0.9))
	soft.set_color(1, Color(1, 1, 1, 0.0))
	var spot := GradientTexture2D.new()
	spot.gradient = soft
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(0.5, 0.02)
	mat.albedo_texture = spot
	quad.material = mat
	p.mesh = quad
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.gravity = Vector3.ZERO
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array(range(colours.size()).map(func(n): return float(n) / (colours.size() - 1)))
	fade.colors = PackedColorArray(colours)
	p.color_ramp = fade
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		finish()

func _once(sound: String, at: float, pitch := 1.0, softer := 0.0) -> void:
	var key := "%s%s" % [sound, at]
	if time >= at and not _told.has(key):
		_told[key] = true
		game.sfx.play(sound, pitch, softer)

## True once, the first time the scene gets that far.
func _first(what: String, at: float) -> bool:
	if time < at or _told.has(what):
		return false
	_told[what] = true
	return true

func _mood(mood: String) -> void:
	for one: Node3D in game._villagers + game.scenery.town.folk:
		one.mood = mood

func update(delta: float) -> void:
	delta = minf(delta, 0.1)
	time += delta
	var t := time
	# the darkest hour, then the first light behind him, then the sun
	game.day.held = fposmod(lerpf(0.945, 0.975, smoothstep(0.0, 25.0, t)) + 0.027 * smoothstep(27.0, 36.0, t) + 0.065 * smoothstep(36.0, 47.0, t), 1.0)
	_giant(t)
	_fly(t, delta)
	_burn(t)
	if _first("talk", 0.3):
		game.scenery.wizard.talk(3.4)
	if _first("fear", 9.0):
		_mood("cower")
	if _first("wonder", 23.6):
		_mood("watch")
	if _first("joy", 33.0):
		_mood("cheer")
	_once("bell", 6.0, 1.0, -3.0)
	_once("roar", 5.4, 0.8, -8.0)
	_once("bell", 7.5, 1.0, -3.0)
	_once("roar", 9.0, 0.95)
	_once("flame", 9.4)
	_once("wings", 11.0, 0.7)
	_once("roar", 13.2, 0.75)
	_once("wings", 14.4, 0.6)
	_once("chime", OPEN, 0.5)
	_once("rumble", OPEN - 0.6, 0.6)
	_once("flame", FIRE)
	_once("thud", LAND, 0.7)
	_once("quake", LAND + 0.3, 1.1, -8.0)
	_once("flame", 22.6, 0.9)
	_once("rumble", 26.3, 0.5)
	_once("roar", 29.3, 1.0)
	_once("wave", 31.2, 0.5)
	_once("thud", HIT, 0.9)
	_once("roar", HIT + 0.25, 1.5, -5.0)
	_once("bell", 35.9, 3.0, 4.0)
	_once("breath", 37.5, 0.5)
	_once("wave", 38.3, 0.4)
	_once("chime", 42.2, 0.9)
	_once("breath", 45.4, 0.6)
	if t >= LAND and t - delta < LAND and delta > 0.0:
		_puff(SHIELD * Vector3(1, 0, 1) + Vector3(0, 1.5, 0))
		_shake = 1.0
	if t >= HIT and t - delta < HIT and delta > 0.0:
		_dust.initial_velocity_min = 16.0
		_dust.initial_velocity_max = 44.0
		_dust.spread = 180.0
		_dust.damping_min = 14.0
		_dust.damping_max = 22.0
		_puff(dragon.global_position)
		_shake = 1.3
	_shake = maxf(_shake - delta * 1.1, 0.0)
	_film(t)
	_write(t)
	if t >= LENGTH:
		finish()

func _puff(at: Vector3) -> void:
	_dust.global_position = at
	_dust.restart()

func _giant(t: float) -> void:
	var hand: Node3D = game.hand
	var open := smoothstep(OPEN, OPEN + 0.7, t)
	open *= 1.0 - 0.92 * pow(sin(PI * clampf((t - 46.9) / 0.5, 0.0, 1.0)), 2.0)   # one slow blink, at you
	for eye: MeshInstance3D in game._eyes:
		eye.scale = hand.eye_shape(open)
		eye.visible = open > 0.03
	# he sleeps, looks up, bends over the town, blows, and sits back in the sun
	var lean := 0.62 * smoothstep(19.6, LAND, t) * (1.0 - smoothstep(25.2, 28.0, t)) + 0.16 * smoothstep(25.2, 28.0, t) * (1.0 - smoothstep(34.0, 37.0, t))
	lean += 0.42 * smoothstep(37.2, 38.4, t) * (1.0 - smoothstep(41.2, 43.4, t)) - 0.12 * sin(PI * smoothstep(36.4, 38.0, t))
	hand._lean = lean
	hand._nod = 0.07 * smoothstep(OPEN - 0.8, OPEN + 1.2, t) - 0.08 * smoothstep(19.6, LAND, t) * (1.0 - smoothstep(25.2, 27.0, t)) + sin(t * 0.8) * 0.015
	# his right hand comes down over them; it stays until the dragon has turned
	var guard := smoothstep(19.9, LAND, t) * (1.0 - smoothstep(25.6, 28.4, t))
	var high := Vector3(36, 62, -62).lerp(SHIELD, pow(smoothstep(20.4, LAND, t), 1.6))
	hand.reach("r", high, guard)
	# the left one goes back, and round
	var arm := smoothstep(28.6, 30.6, t) * (1.0 - smoothstep(33.6, 36.4, t))
	var a := lerpf(0.0, 1.0, smoothstep(30.7, HIT + 0.05, t)) + 0.65 * smoothstep(HIT + 0.05, HIT + 0.9, t)
	var back := Vector3(-84, 66, -8)
	hand.reach("l", back.lerp(FACE + Vector3(-4, 0, 0), a) + Vector3(0, 0, -26.0 * sin(PI * minf(a, 1.0))), arm)
	hand.sit(1.0)

func _fly(t: float, delta: float) -> void:
	var at := Vector3.ZERO
	var way := Vector3.ZERO                      # which way it faces, if not the way it goes
	var bank := 0.0
	dragon.visible = t >= CUTS[1] and (t < 16.0 or t >= 20.0) and t < 36.0
	dragon.limp = 0.0
	dragon.sweep = 0.0
	dragon.jaw = 0.0
	dragon.beat = 4.6
	dragon.much = 0.85
	dragon.watch = Vector3.INF
	if t < 8.0:
		var f := (t - 4.0) / 4.0
		at = Vector3(-90, 120, -330).lerp(Vector3(16, 62, -165), f)
		dragon.jaw = _pulse(t, 5.4, 7.0)
	elif t < 12.5:                               # low over the roofs
		var f := (t - 8.0) / 4.5
		at = Vector3(-34, 36, -150).lerp(Vector3(96, 27, -76), f) - Vector3(0, 9.0 * sin(PI * f), 0)
		dragon.beat = 3.4
		dragon.much = 0.55
		dragon.jaw = _pulse(t, 8.7, 11.5)
		dragon.watch = at + Vector3(20, -22, 12)
		bank = -0.25 * sin(PI * f)
	elif t < 25.0:                               # it hangs in the air over them
		var draw := smoothstep(14.4, 15.8, t) if t < 16.0 else 1.0
		at = HOVER + Vector3(sin(t * 0.9) * 1.2, sin(t * 1.3) * 1.0 + 9.0 * (1.0 - smoothstep(12.5, 14.4, t)), 0)
		way = (CROWD - HOVER) * Vector3(1, 0, 1) + Vector3(0, 21.0, 0)
		dragon.beat = 6.2
		dragon.watch = CROWD + Vector3(0, 2, 0) if t < 23.9 else game.hand.centre(game.hand.HEAD)
		dragon.jaw = maxf(_pulse(t, 13.0, 14.2), 0.35 * draw) if t < 16.0 else _pulse(t, FIRE - 0.3, 23.8)
	elif t < 29.0:                               # it looks up. And up.
		at = HOVER + Vector3(sin(t * 0.9) * 1.0, sin(t * 1.3) * 0.8 + 3.0, 0)
		way = (Vector3(5, 0, -20) - HOVER) * Vector3(1, 0, 1) + Vector3(0, 26, 0)
		dragon.beat = 6.5
		dragon.watch = game.hand.centre(game.hand.HEAD)
	elif t < HIT:                                # round, and straight at his face
		var f := (t - 29.0) / (HIT - 29.0)
		at = _curve([Vector3(66, 34, -98), Vector3(92, 56, -150), Vector3(44, 74, -158), FACE], f)
		dragon.beat = 7.0
		dragon.jaw = maxf(_pulse(t, 29.2, 30.4), smoothstep(31.2, 31.9, t))
		dragon.sweep = 0.35 * smoothstep(31.0, 31.9, t)
		dragon.watch = game.hand.centre(game.hand.HEAD) if f > 0.5 else Vector3.INF
	else:                                        # and away, over the mountains
		var f := (t - HIT) / 4.0
		at = FACE.lerp(GONE, f * f * 0.35 + f * 0.65) + Vector3(0, 34.0 * sin(PI * f), 0)
		dragon.limp = 1.0
		dragon.sweep = 0.3
	if way == Vector3.ZERO:
		way = at - _last if delta > 0.0 and at.distance_to(_last) < 40.0 and at.distance_to(_last) > 0.001 else Vector3(0.6, -0.1, 0.8)
	_last = at
	dragon.global_position = at
	var basis_ := Basis.looking_at(way.normalized(), Vector3.UP, true) * Basis(Vector3.BACK, bank)
	if t >= HIT:                                 # head over tail
		var tumble := (t - HIT) * 5.2
		basis_ = Basis(Vector3(0.5, 0.2, 0.84).normalized(), tumble) * Basis(Vector3(0.9, 0.3, -0.3).normalized(), tumble * 0.7) * Basis.looking_at(Vector3(0, 0.1, 1), Vector3.UP, true)
	dragon.global_basis = basis_.scaled(Vector3.ONE * SIZE)
	dragon.update(delta)
	# a last glint, far away
	var f := (t - 35.6) / 1.1
	_star.visible = f > 0.0 and f < 1.0
	if _star.visible:
		_star.global_position = GONE
		_star.look_at(game._ending.global_position, Vector3.UP, true)
		_star.rotate_object_local(Vector3.BACK, f * 1.2)
		_star.scale = Vector3.ONE * maxf(sin(f * PI), 0.001)

static func _pulse(t: float, from: float, to: float) -> float:
	return smoothstep(from, from + 0.35, t) * (1.0 - smoothstep(to - 0.35, to, t))

static func _curve(p: Array, f: float) -> Vector3:
	return (p[0] as Vector3).bezier_interpolate(p[1], p[2], p[3], f)

func _burn(t: float) -> void:
	var mouth := dragon.mouth()
	var goal := Vector3.INF
	if t > 9.0 and t < 11.4:
		goal = Vector3(dragon.global_position.x + 9.0, 5.0, dragon.global_position.z + 5.0)
	elif t > FIRE and t < 23.7:
		goal = CROWD.lerp(SHIELD + Vector3(1.5, 1, -1.5), smoothstep(LAND - 0.35, LAND, t))
	_fire.emitting = goal != Vector3.INF
	if _fire.emitting:
		_fire.global_position = mouth.origin
		_fire.direction = mouth.origin.direction_to(goal)
		var speed := mouth.origin.distance_to(goal) / _fire.lifetime
		_fire.initial_velocity_min = speed * 0.92
		_fire.initial_velocity_max = speed * 1.05
	_wash.emitting = t > LAND + 0.1 and t < 24.0
	var out := (HOVER - SHIELD).normalized()
	_wash.global_position = SHIELD + out * 7.0
	_wash.direction = out
	var hot := _pulse(t, 9.0, 11.6) + _pulse(t, FIRE, 24.0)
	_light.global_position = mouth.origin.lerp(goal, 0.6) + Vector3(0, 3, 0) if goal != Vector3.INF else _light.global_position
	_light.light_energy = hot * 5.0 * (0.9 + 0.1 * sin(t * 13.0))
	# the roofs, until he blows them out
	for n in _roofs.size():
		var roof: Dictionary = _roofs[n]
		var out_at := 39.4 + n * 0.35
		roof.flames.emitting = t > roof.from and t < out_at
		roof.smoke.emitting = t > roof.from + 0.4 and t < out_at + 0.8
		roof.flames.direction = Vector3.UP if t < 38.6 else Vector3(0.75, 0.5, -0.8)
		roof.smoke.direction = roof.flames.direction
	_breath.emitting = t > 38.0 and t < 41.2
	if _breath.emitting:
		var from := lips()
		var to := Vector3(48, 6, -95)
		_breath.global_position = from
		_breath.direction = from.direction_to(to)
		var speed := from.distance_to(to) / _breath.lifetime * 1.15
		_breath.initial_velocity_min = speed * 0.9
		_breath.initial_velocity_max = speed * 1.1

## Just in front of his mouth.
func lips() -> Vector3:
	var between := eyes_middle()
	var head: Basis = game.hand.parts.head.node.global_basis.orthonormalized()
	return between + head * Vector3(0, 3.0, -8.0)

func eyes_middle() -> Vector3:
	return (game._eyes[0].global_position + game._eyes[1].global_position) * 0.5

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
	var here: Vector3 = dragon.global_position
	match shot:
		0:   # the wizard says the words
			var him: Vector3 = game.scenery.wizard.global_position + game.scenery.wizard._stroll
			var out: Vector3 = ((game.start - him) * Vector3(1, 0, 1)).normalized()
			from = him + out * lerpf(4.4, 3.4, s) + Vector3(0, 1.8, 0)
			to = him + Vector3(0, 1.6, 0)
			fov = 48.0
			game.scenery.wizard.watch = from
		1:   # over the heads of the crowd: something is coming
			from = Vector3(48, 2.7, -44).lerp(Vector3(47, 2.5, -46), s)
			to = Vector3(30, 8, -110).lerp(Vector3(20, 28, -140), smoothstep(0.1, 0.7, f))
		2:   # from the street, as it goes over
			from = Vector3(72, 3.0, -80).lerp(Vector3(70, 3.4, -78), s)
			to = Vector3(20, 22, -118).lerp(Vector3(58, 17, -98), s)
			fov = 66.0
		3:   # what the crowd sees
			from = Vector3(29.5, 2.1, -49.0).lerp(Vector3(30.3, 1.9, -50.0), s)
			to = HOVER + Vector3(-3, -7, 4)
			fov = 62.0
		4:   # his face
			var face := eyes_middle()
			from = face + Vector3(24, -10, -40).lerp(Vector3(15, -6, -29), s)
			to = face + Vector3(0, -2, 0)
			fov = 46.0
		5:   # between the fire and the people
			from = Vector3(60, 4.4, -43).lerp(Vector3(56, 3.4, -43), s)
			to = Vector3(46, 14, -68).lerp(Vector3(44, 9.5, -65), s)
			fov = 62.0
		6:   # over its shoulder, up at him
			from = here + Vector3(17, 1, -32).lerp(Vector3(15, -3, -29), s)
			to = Vector3(20, 58, -30)
			fov = 64.0
		7:   # the whole of him, and the swing
			from = Vector3(88, 44, -128).lerp(Vector3(74, 46, -132), s)
			to = Vector3(14, 64, -45)
			fov = 66.0
		8:   # there it goes
			from = Vector3(-14, 48, -112)
			to = here.lerp(GONE, smoothstep(34.2, 35.6, t))
			fov = lerpf(50.0, 40.0, s)
		9:   # he leans down and blows out the fires
			from = Vector3(72, 13, -126).lerp(Vector3(69, 12, -124), s)
			to = Vector3(30, 27, -70)
			fov = 66.0
		10:  # the people, with him behind them
			from = Vector3(43.5, 1.7, -70.5).lerp(Vector3(42.5, 1.9, -69.5), s)
			to = Vector3(27, 17, -34)
			fov = 66.0
		11:  # his face in the morning sun
			var face := eyes_middle()
			from = face + Vector3(20, -7, -38).lerp(Vector3(13, -4, -30), s)
			to = face + Vector3(0, -3, 0)
			fov = 48.0
	if _shake > 0.0:
		var much := _shake * _shake * (0.35 if shot in [5, 6] else 0.9)
		from += Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), sin(t * 41.0 + 2.0)) * much
	var camera: Camera3D = game._ending
	camera.fov = fov
	camera.look_at_from_position(from, to)

func _write(t: float) -> void:
	_line.text = ""
	var wise := []
	for row: Array in LINES:
		if t >= row[0] and t < row[1]:
			if row[2].begins_with("Wizard:"):
				wise = row
			else:
				_line.text = row[2]
				_line.modulate.a = minf(minf((t - row[0]) / 0.4, (row[1] - t) / 0.4), 1.0)
	if wise.is_empty():
		_words.visible = false
	else:
		if not _words.visible or _words.words() != Box.bare(wise[2]):
			_words.tell(wise[2])
		_words.modulate.a = minf(minf((t - wise[0]) / 0.3, (wise[1] - t) / 0.3), 1.0)
		_words.position = Vector2((_words.get_viewport_rect().size.x - _words.size.x) / 2.0, _words.get_viewport_rect().size.y - _words.size.y - 12.0)
	_line.add_theme_font_size_override("font_size", 46 if t > 26.0 and t < 29.0 else 27)
	# one swell of light as the blow lands, never a flicker
	_white.color.a = 0.55 * smoothstep(HIT - 0.12, HIT, t) * (1.0 - smoothstep(HIT, HIT + 0.9, t))
	var black := 1.0 - smoothstep(0.0, 0.5, t)
	for cut: float in [4.0, 16.0, 37.0, 42.0]:
		black = maxf(black, 1.0 - clampf(absf(t - cut) / 0.25, 0.0, 1.0))
	_black.color.a = maxf(black, smoothstep(LENGTH - 0.5, LENGTH, t))

func finish() -> void:
	if game.rescue != self:
		return
	game.rescue = null
	game.hand._lean = 0.0
	for side in ["r", "l"]:
		game.hand.reach(side, Vector3.ZERO, 0.0)
	_mood("cheer")
	game.day.held = -1.0
	game.day.hour = 0.05
	game.rescue_over()
	queue_free()
