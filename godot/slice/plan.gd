extends CanvasLayer
## Your first minutes in the valley: the town wizard tells you his plan. What he found in the
## moss, what the cauldrons are for (they appear here, and nowhere before), who sells tools,
## and who is to blame. Then he shows you the ropes: slice/tutorial.gd. Space skips it.

const Look := preload("res://slice/look.gd")
const Beat := preload("res://slice/beat.gd")
const Pat := preload("res://slice/pat.gd")
const LENGTH := 39.6
const CUTS := [0.0, 4.7, 10.2, 15.6, 21.0, 27.0, 30.9, 36.2]
const LINES := [
	[0.5, 4.0, "\"Ah, our new cleaner! You're smaller than I'd imagined.\nNever mind.\""],
	[5.0, 5.0, "\"Under all that moss sleeps our guardian. Nobody could wake him.\nSo I took a good, long look at the moss.\""],
	[10.5, 4.9, "\"And do you know what I found in it? Magic!\nHis magic. Every tuft is full of it.\""],
	[15.9, 4.8, "\"So we shan't throw it away. Oh, no.\nWe shall cook it!\""],
	[21.3, 5.5, "\"Moss goes in, magic comes out. And magic buys better tools,\nso the next bit of him is easier than the last.\""],
	[27.2, 3.5, "\"Bodkin sells those. Fair prices. Mostly.\""],
	[31.1, 4.9, "\"Clean our guardian from top to toe and he'll wake.\nThen we'll see about that dreadful tower.\""],
	[36.4, 3.1, "\"Right! His hand first. Come along, I'll show you the ropes.\""],
]
## The little noise that goes with a line, and whose: scripts/sfx.gd
const HUMS := {0.5: ["wizard", 0], 5.0: ["wizard", 1], 10.5: ["wizard", 4], 15.9: ["wizard", 2], 21.3: ["wizard", 3], 27.2: ["bodkin", 0], 31.1: ["wizard", 1], 36.4: ["wizard", 3]}
const POT := Vector3(63, 0, -17)            # the one he shows you
const BESIDE := Vector3(61.0, 0, -18.4)
const BOIL := 17.6                          # when the first one appears
const SHOW := {"ArmR": Vector3(-24, 0, -72), "ForeR": Vector3(-16, 0, -14), "HandR": Vector3(0, -50, 0), "ArmL": Vector3(-10, 0, 10), "ForeL": Vector3(-50, -40, 0)}
const HOLD := {"ArmR": Vector3(-44, 0, -20), "ForeR": Vector3(-66, 0, 0), "HandR": Vector3(-10, 80, 0), "ArmL": Vector3(-8, 0, 10), "ForeL": Vector3(-26, -30, 0)}
const POINT := {"ArmR": Vector3(-86, 0, -14), "ForeR": Vector3(-6, 0, 0), "ArmL": Vector3(-8, 0, 12), "ForeL": Vector3(-30, -30, 0)}

var game: Node
var time := 0.0
var _wizard: Node3D
var _camera := Camera3D.new()
var _shot := -1
var _told := {}
var _tuft: Node3D
var _glow := OmniLight3D.new()
var _specks := CPUParticles3D.new()
var _smoke := CPUParticles3D.new()
var _black := ColorRect.new()
var _line := Look.words("", 26, Look.bold())
var _name := Look.words("The wizard", 18, Look.title(), Color("9fc0ff"))
var _bars: Array = []
var _skip := Look.row(8)
var _hidden: Array = []
var _home := Vector3.ZERO

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 5
	_wizard = game.scenery.wizard
	_home = game.scenery.wizard_home
	_wizard.position = _home
	_build_screen()
	_camera.far = 900.0
	_camera.near = 0.03
	_camera.cull_mask &= ~game.MapView.PAINT
	add_child(_camera)
	_camera.make_current()
	_tuft = Pat.piece(1, 0.8)
	add_child(_tuft)
	_tuft.visible = false
	_glow.light_color = Color("8dff5a")
	_glow.omni_range = 4.0
	_glow.visible = false
	add_child(_glow)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.albedo_color = Color("b9ff7a")
	_puffs(_specks, game.scenery.ball(0.018), spark, 46, 1.4, 0.35, 0.9)
	_specks.emission_sphere_radius = 0.16
	_specks.one_shot = false
	var fog := StandardMaterial3D.new()
	fog.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fog.albedo_color = Color("d9f7c4")
	_puffs(_smoke, game.scenery.ball(0.22), fog, 34, 0.8, 1.6, 3.6)
	_smoke.explosiveness = 0.95
	_smoke.emission_sphere_radius = 0.5
	_gear(false)
	game.player.frozen = true
	game.hud.visible = false
	update(0.0)

func _puffs(p: CPUParticles3D, mesh: Mesh, mat: Material, many: int, life: float, slow: float, fast: float) -> void:
	p.mesh = mesh
	p.material_override = mat
	p.amount = many
	p.lifetime = life
	p.one_shot = true
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.direction = Vector3.UP
	p.spread = 80.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = slow
	p.initial_velocity_max = fast
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	add_child(p)

func _gear(there: bool) -> void:
	game.stands.visible = there
	for pot: Node3D in game.scenery.pots:
		pot.visible = there
		pot.scale = Vector3.ONE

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
		_bars.append(bar)
	var words := Look.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -112
	words.offset_bottom = -2
	for one: Label in [_name, _line]:
		one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(one)
	_line.add_theme_constant_override("line_spacing", -4)
	_skip.add_child(Look.key("Space", 14))
	_skip.add_child(Look.words("Skip", 16, null, Look.QUIET))
	root.add_child(_skip)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		finish()

func _once(key: String, now: bool) -> bool:
	if not now or _told.has(key):
		return false
	_told[key] = true
	return true

func _put(at: Vector3, toward: Vector3) -> void:
	_wizard.position = at
	_wizard.watch = toward
	_wizard._body.rotation.y = atan2(toward.x - at.x, toward.z - at.z)

func _view(f: float, a: Vector3, b: Vector3, at_a: Vector3, at_b: Vector3, fov: float) -> void:
	var s := smoothstep(0.0, 1.0, f)
	_camera.fov = fov
	_camera.look_at_from_position(a.lerp(b, s), at_a.lerp(at_b, s))

## A cauldron out of nothing.
func _pop(pot: Node3D, t: float) -> void:
	pot.visible = t > 0.0
	if t > 0.0:
		pot.scale = Vector3.ONE * maxf(game.stands.pop(t), 0.01)

func update(delta: float) -> void:
	delta = minf(delta, 0.1)
	time += delta
	var t := time
	var shot := 0
	for n in CUTS.size():
		if t >= CUTS[n]:
			shot = n
	var fresh := shot != _shot
	_shot = shot
	var till: float = CUTS[shot + 1] if shot + 1 < CUTS.size() else LENGTH
	var f := clampf((t - CUTS[shot]) / (till - CUTS[shot]), 0.0, 1.0)
	_talk(t)
	_play(shot, f, t - CUTS[shot], t, fresh)
	game.stands.update(delta)
	var shut := smoothstep(LENGTH - 0.6, LENGTH, t)
	_black.color.a = 1.0 - smoothstep(0.0, 0.7, t)
	_bars[0].offset_bottom = 56.0 * (1.0 - shut)
	_bars[1].offset_top = -112.0 * (1.0 - shut)
	_skip.modulate.a = 1.0 - shut
	if t >= LENGTH:
		finish()

func _talk(t: float) -> void:
	_line.text = ""
	for row: Array in LINES:
		if t >= row[0] and t < row[0] + row[1]:
			_line.text = row[2]
			if _once("said%s" % row[0], true) and HUMS.has(row[0]):      # he hums, you read
				game.sfx.grunt(HUMS[row[0]][0], 1.0, -2.0, HUMS[row[0]][1])
			_line.modulate.a = minf(minf((t - row[0]) / 0.3, (row[0] + row[1] - t) / 0.3), 1.0)
	_name.modulate.a = _line.modulate.a if _line.text != "" else 0.0

func _play(shot: int, f: float, s: float, t: float, fresh: bool) -> void:
	var speaking := 1.0 if _line.text != "" and _line.modulate.a >= 1.0 else 0.0
	var beat := sin(t * 9.0) * 0.6 + sin(t * 14.3 + 1.0) * 0.4
	var pose := {}
	var face := {"smile": 0.55, "brow": 0.35 + beat * 0.25, "worry": 0.0}
	var you: Vector3 = game.player.global_position
	match shot:
		0:      # you, from where you stand
			var ahead := ((you - _home) * Vector3(1, 0, 1)).normalized()
			if fresh:
				_put(_home, _home + ahead * 6.0)
			var hello := Beat.ease_to(0.4, 0.9, t) * (1.0 - Beat.ease_to(2.2, 2.7, t))
			pose = {"ArmR": Vector3(-12, 0, -122) * hello, "ForeR": Vector3(0, 0, -30 - sin(t * 11.0) * 22.0) * hello, "HandR": Vector3(0, -80, 0) * hello, "Head": Vector3(6.0 * Beat.ease_to(2.4, 3.0, t) + beat * 2.0, 0, 5)}
			face.smile = 1.0
			_view(f, _home + ahead * 3.6 + Vector3(0, 1.72, 0), _home + ahead * 2.7 + Vector3(0, 1.80, 0), _home + Vector3(0, 1.62, 0), _home + Vector3(0, 1.86, 0), 46.0)
		1:      # and who it is all about
			if fresh:
				_put(_home, Vector3(30, 0, -52))
			pose = SHOW.merged({"Head": Vector3(-6 + beat * 2.0, -16, 0)})
			_view(f, _home + Vector3(5.6, 1.5, -1.2), _home + Vector3(6.4, 2.3, -0.4), _home + Vector3(-1.0, 2.0, -0.4), _home + Vector3(-2.0, 3.0, -0.6), 58.0)
		2:      # what is in it
			if fresh:
				_put(_home, _home + Vector3(5, 0, -4))
			pose = HOLD.merged({"Head": Vector3(16.0 - 14.0 * Beat.ease_to(2.4, 3.0, s) + beat * 2.0, 0, 6)})
			face.brow = 0.9
			face.smile = lerpf(0.2, 1.0, Beat.ease_to(2.0, 2.6, s))
			var out := (Vector3(5, 0, -4)).normalized()
			_view(f, _home + out * 2.5 + Vector3(0.5, 1.75, 0.5), _home + out * 1.9 + Vector3(0.4, 1.80, 0.4), _home + Vector3(0, 1.62, 0), _home + Vector3(0, 1.68, 0), 42.0)
			if _once("tuft", s > 0.1):
				game.sfx.play("pull", 1.1, -5.0)
			if _once("magic", s > 2.1):
				game.sfx.play("chime", 0.9, -2.0)
				_specks.emitting = true
		3:      # his idea
			if fresh:
				_put(BESIDE, POT + Vector3(-0.2, 0, 0.6))
				_weed(POT, 5.5)
				_specks.emitting = false
			_view(f, POT + Vector3(-5.6, 2.3, -7.6), POT + Vector3(-4.6, 1.9, -6.4), POT + Vector3(-1.0, 1.5, 0), POT + Vector3(-0.8, 1.2, 0), 52.0)
			_wizard.acting = {}
			_wizard.evoke(clampf(remap(t, 15.6, 20.6, 0.05, 0.95), 0.0, 1.0), POT + Vector3(0, 1.2, 0))
		4:      # how it works
			if fresh:
				_put(BESIDE, POT)
			var over := Beat.ease_to(0.2, 0.8, s) * (1.0 - Beat.ease_to(1.7, 2.3, s))
			pose = HOLD.merged({"Head": Vector3(12 + beat * 2.0, 0, 0)}) if s < 2.0 else SHOW.merged({"Head": Vector3(beat * 2.0, 0, 0)})
			if s < 2.0:
				pose.ArmR = Vector3(-44 - 34 * over, 0, -12)
			_view(f, POT + Vector3(-0.6, 2.15, -4.0), POT + Vector3(-0.3, 1.75, -3.3), POT + Vector3(-0.8, 1.05, 0), POT + Vector3(-0.7, 1.15, 0), 50.0)
			if _once("pour", s > 0.7):
				game.scenery.pots[game.cauldrons.find(POT)].pour(func() -> Vector3: return _wizard.hand_at(1) + Vector3(0, 0.15, 0), 8.0)
			if _once("ripe", s > 2.6):
				game.sfx.play("cauldron", 1.0, -2.0)
				game.sfx.play("chime", 1.3, -3.0)
		5:      # where to spend it
			var stand: Vector3 = game.stands.spots[0][0]
			if fresh:
				_put(_home, stand)
				game.stands.visible = true
				game.stands.here = false
				game.stands._come(0)
			var front: Vector3 = game.stands.shop.global_basis.z.normalized()
			_view(f, stand + front * 6.0 + Vector3(0, 2.0, 0), stand + front * 5.0 + Vector3(0, 1.8, 0), stand + Vector3(0, 1.4, 0), stand + Vector3(0, 1.4, 0), 48.0)
			pose = SHOW
		6:      # and who is behind it
			_camera.fov = lerpf(46.0, 30.0, smoothstep(0.0, 1.0, f))
			var eye := Vector3(61.5, 5.5, -46.0)
			if fresh:
				game.tower.flare = 0.6
			_camera.look_at_from_position(eye, game.tower.global_position + Vector3(6, lerpf(12.0, 34.0, f), 0))
			if _once("far", s > 2.7):
				game.sfx.play("growl", 0.6, -13.0)
				game.sfx.play("rumble", 0.6, -12.0)
		7:      # off you go
			if fresh:
				_put(_home, you)
			pose = POINT.merged({"Head": Vector3(beat * 2.0, 0, 0)}) if s > 0.6 else {"Head": Vector3(0, 0, 0)}
			face.smile = 1.0
			# in behind your own eyes
			var mine: Transform3D = game.player.camera.global_transform
			var look: Vector3 = _home + Vector3(0, 1.7, 0)
			var ahead: Vector3 = mine.origin - mine.basis.z * 12.0
			var turn := smoothstep(0.55, 1.0, f)
			_camera.fov = lerpf(50.0, game.player.camera.fov, turn)
			_camera.look_at_from_position(mine.origin.lerp(_home + Vector3(3.4, 1.7, -2.6), 1.0 - smoothstep(0.35, 1.0, f)), look.lerp(ahead, turn))
	if shot != 3:
		face["pose"] = pose
		face["speaking"] = speaking
		_wizard.acting = face
	# the tuft in his hand, and what comes out of it
	_tuft.visible = shot == 2 or shot == 4 and s < 0.75
	_glow.visible = _tuft.visible
	if _tuft.visible:
		var ripe := Beat.ease_to(2.0, 2.8, s) if shot == 2 else 1.0
		var at: Vector3 = _wizard.hand_at(1) + Vector3(0, 0.17 + 0.05 * ripe + 0.02 * sin(t * 2.0), 0)
		_tuft.global_position = at
		_tuft.rotation.y = t * (0.3 + ripe)
		_glow.global_position = at + Vector3(0, 0.12, 0)
		_glow.light_energy = 0.55 * ripe
		_specks.global_position = at
	_cook(t)

## The first beside him, and then the others, all round the sleeper.
func _cook(t: float) -> void:
	if t < BOIL - 0.05 or _told.has("cooked"):
		return
	var late := 0
	for n in game.scenery.pots.size():
		var first: bool = game.cauldrons[n].distance_to(POT) < 0.5
		var after := 0.0 if first else 1.0 + late * 0.09
		late += int(not first)
		_pop(game.scenery.pots[n], t - BOIL - after)
	if _once("first", t >= BOIL):
		_smoke.global_position = POT + Vector3(0, 0.6, 0)
		_smoke.restart()
		_smoke.emitting = true
		game.sfx.play("plop", 0.6, 1.0)
		game.sfx.play("chime", 1.1, -3.0)
	for n in 4:
		if _once("more%d" % n, t >= BOIL + 1.0 + n * 0.3):
			game.sfx.play("plop", 0.9 + n * 0.12, -8.0)
	if t > BOIL + 1.0 + late * 0.09 + 0.5:
		_told["cooked"] = true
		_gear_pots()

func _gear_pots() -> void:
	for pot: Node3D in game.scenery.pots:
		pot.visible = true
		pot.scale = Vector3.ONE

func _weed(at: Vector3, far: float) -> void:
	for node: Node in get_tree().get_nodes_in_group("plants"):
		if node is Node3D and node.visible and Vector2(node.global_position.x - at.x, node.global_position.z - at.z).length() < far:
			node.visible = false
			_hidden.append(node)

## Everything where it belongs, however much of it you have seen.
func finish() -> void:
	if game.plan != self:
		return
	game.plan = null
	_gear(true)
	game.stands.here = true
	game.stands.shop.visible = true
	game.stands.settle()
	for node: Variant in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_wizard.acting = {}
	_wizard.position = _home
	_wizard.watch = game.player.global_position
	game.player.frozen = false
	game.player.camera.make_current()
	game._clicked = false
	game.save_game()
	queue_free()
