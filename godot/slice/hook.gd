extends Node3D
## The grappling hook in use: whirled round on its rope, thrown, biting into the stone,
## and you hauling yourself in hand over hand. The body's own flight along the rope is
## in slice/climber.gd; this is all that you see and hear of it.
## Tap Q and it goes at once; hold it and you go on whirling until you let go.

const Kit := preload("res://slice/kit.gd")

enum {IDLE, SPIN, THROW, FLY, BITE, HAUL, BACK, AWAY}
const REACH := 60.0
const SPUN := 0.55                # seconds of whirling, at the least
const LEAVES := 0.17              # when in the throw it leaves the hand
const BITES := 0.20               # seconds before the rope is taut and you are off
const HAND := 0.72                # its size in your hand; it is drawn bigger far off
const LOOPS := 6
const MIDDLE := Vector3(0.36, 0.03, -0.66)      # what it is whirled round, before the camera

var game: Node
var state := IDLE
var bites := 0                    # how often it has caught, ever
var _time := 0.0
var _turn := 0.0                  # radians it has been whirled
var _fast := 0.0
var _swished := 0
var _to := Vector3.ZERO           # where it is going
var _face := Vector3.UP
var _holds := false               # there is stone there to hold on to
var _goes := Vector3.ZERO         # where you will be drawn
var _from := Transform3D()
var _seen_at := 1.0               # its size out there: big enough to make out
var _long := 0.3                  # seconds of the flight
var _hook := Node3D.new()
var _coil := Node3D.new()
var _ropes: Array = []            # [from the back hand to the front one, and on to the hook]
var _blur := MeshInstance3D.new()
var _chips := CPUParticles3D.new()
var _dust := CPUParticles3D.new()
var _hands: Array = [{}, {}]      # each eased, so nothing ever jumps
var _in := 0.0                    # how far the hands have come up to it
var _grip := 0.0                  # through the hand over hand
var _gripped := 0
var _kick := 0.0                  # the picture widens with the speed
var _wide := false

# ---------- what it is made of ----------

static func metal() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = load("res://assets/finish/metal.png")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/finish/metal_bump.png")
	mat.normal_scale = 0.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 5.0
	mat.metallic = 0.35
	mat.roughness = 0.32
	return mat

## Four barbed prongs on a shank. The rope is tied to the ring at its foot, which is
## the middle of the model; the crown is up.
static func model() -> Node3D:
	var kit := Kit.new(3)
	var steel := Color("8d99a8")
	var edge := Color("dfe8f0")
	var brass := Color("d9a441")
	kit.tube([Vector3(0, 0.03, 0), Vector3(0, 0.15, 0), Vector3(0, 0.315, 0)], [0.016, 0.0145, 0.019], 12, steel)
	var ring: Array = []
	for n in 15:
		ring.append(Vector3(cos(n * TAU / 14.0) * 0.029, sin(n * TAU / 14.0) * 0.029 + 0.004, 0))
	kit.tube(ring, ring.map(func(_p): return 0.0088), 8, steel.darkened(0.15))
	kit.turned([Vector2(0.0, 0.035), Vector2(0.024, 0.038), Vector2(0.027, 0.052), Vector2(0.020, 0.066), Vector2(0.0, 0.068)], 14, Transform3D(), brass)
	kit.turned([Vector2(0.0, 0.255), Vector2(0.025, 0.257), Vector2(0.036, 0.275), Vector2(0.038, 0.300), Vector2(0.030, 0.328), Vector2(0.014, 0.346), Vector2(0.0, 0.352)], 16, Transform3D(), brass)
	for n in 4:
		var a := n * TAU / 4.0 + PI * 0.25
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var path: Array = []
		var radii: Array = []
		for k in 11:                             # up out of the crown, over, and down
			var t := k / 10.0
			var turn := lerpf(PI * 0.86, -0.20, t)
			path.append(out * (0.098 + cos(turn) * 0.090) + Vector3(0, 0.285 + sin(turn) * 0.075 - t * t * 0.055, 0))
			radii.append(lerpf(0.0165, 0.0105, t))
		kit.tube(path, radii, 10, steel)
		var tip: Vector3 = path[-1]
		var down: Vector3 = (tip - path[-2] as Vector3).normalized().lerp(Vector3(0, -1, 0), 0.5).normalized()
		var thin := down.cross(side).normalized() * 0.0085
		var point := tip + down * 0.095
		for s: float in [-1.0, 1.0]:             # a ground spearhead, with its barbs swept back
			var barb := tip + side * s * 0.034 - down * 0.012
			var ridge := tip + down * 0.010
			for f: float in [-1.0, 1.0]:
				if s * f > 0.0:
					kit.triangle(point, ridge + thin * f, barb, edge)
					kit.triangle(barb, ridge + thin * f, tip - down * 0.004, steel)
				else:
					kit.triangle(point, barb, ridge + thin * f, edge)
					kit.triangle(barb, tip - down * 0.004, ridge + thin * f, steel)
	var node := MeshInstance3D.new()
	var mat := metal()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.mesh = kit.mesh(mat)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := Node3D.new()
	root.add_child(node)
	# the rope is bound on over the ring
	var bound := Kit.new(5)
	for n in 4:
		bound.turned([Vector2(0.011, -0.040 - n * 0.013), Vector2(0.0185, -0.034 - n * 0.013), Vector2(0.011, -0.028 - n * 0.013)], 12, Transform3D(), bound.vary(Color("d29f55")))
	bound.tube([Vector3(0, -0.03, 0.0), Vector3(0.0, -0.022, 0.014), Vector3(0, -0.024, 0.0)], [0.012, 0.012, 0.012], 8, Color("d29f55"))
	var knot := MeshInstance3D.new()
	knot.mesh = bound.mesh(Kit.cloth())
	knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(knot)
	return root

## A few loops of rope, hanging from the hand at the top of them.
static func coil(loops := LOOPS, wide := 0.105) -> Node3D:
	var root := Node3D.new()
	for n in loops:
		var kit := Kit.new(n + 2)
		var path: Array = []
		var off := (n - (loops - 1) * 0.5) * 0.021
		var r := wide + 0.008 * sin(n * 2.3)
		for k in 25:
			var a := k * TAU / 24.0 + PI * 0.5
			path.append(Vector3(cos(a) * r * 0.86, sin(a) * r * 1.12 - r * 1.12, off + sin(a * 2.0 + n) * 0.006))
		kit.tube(path, path.map(func(_p): return 0.0125), 8, func(row: int, c: int) -> Color: return Color("dba75a").darkened(0.25 if (row + c) % 4 == 0 else 0.0))
		var node := MeshInstance3D.new()
		node.mesh = kit.mesh(Kit.cloth())
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

## As it stands in Bodkin's shop and on your own rack: leaning in its coil of rope.
static func display() -> Node3D:
	var root := Node3D.new()
	var it := model()
	it.scale = Vector3.ONE * 1.25
	it.position = Vector3(0, 0.05, 0)
	it.rotation = Vector3(-0.12, 0.35, 0.10)
	root.add_child(it)
	var rope := coil(5, 0.15)
	rope.rotation = Vector3(PI * 0.5, 0, 0)
	rope.position = Vector3(0, 0.05, 0.168)
	root.add_child(rope)
	return root

func setup(owner_game: Node) -> void:
	game = owner_game
	top_level = true
	add_child(_hook)
	_hook.add_child(model())
	add_child(_coil)
	_coil.add_child(coil())
	var unit := _unit()
	for n in 2:
		var rope := MeshInstance3D.new()
		rope.mesh = unit
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/rope.gdshader")
		rope.material_override = mat
		rope.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rope)
		_ropes.append(rope)
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * 2.0
	_blur.mesh = disc
	var mist := ShaderMaterial.new()
	mist.shader = load("res://shaders/swoosh.gdshader")
	_blur.material_override = mist
	_blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blur)
	_build_chips()
	visible = false

## One metre of straight rope along z, for the shader to bend.
static func _unit() -> ArrayMesh:
	const RINGS := 72
	const SIDES := 8
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var uv := PackedVector2Array()
	var order := PackedInt32Array()
	for r in RINGS + 1:
		for s in SIDES + 1:
			var a := s * TAU / SIDES
			at.append(Vector3(cos(a), sin(a), float(r) / RINGS))
			out.append(Vector3(cos(a), sin(a), 0))
			uv.append(Vector2(float(s) / SIDES, float(r) / RINGS))
			if r < RINGS and s < SIDES:
				var i := r * (SIDES + 1) + s
				order.append_array([i, i + 1, i + SIDES + 1, i + 1, i + SIDES + 2, i + SIDES + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = out
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_chips() -> void:
	var kit := Kit.new(2)
	kit.ball(Vector3(0.07, 0.05, 0.06), Vector3.ZERO, Color("d8b98c"), 5, 0.3)
	_chips.mesh = kit.mesh(Kit.cloth())
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.9
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 1.0])
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	mat.albedo_texture = soft
	puff.material = mat
	_dust.mesh = puff
	for p: CPUParticles3D in [_chips, _dust]:
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.15
		p.spread = 55.0
		add_child(p)
	_chips.amount = 26
	_chips.lifetime = 1.1
	_chips.initial_velocity_min = 2.0
	_chips.initial_velocity_max = 6.5
	_chips.gravity = Vector3(0, -14, 0)
	_chips.angular_velocity_min = -500.0
	_chips.angular_velocity_max = 500.0
	_chips.particle_flag_rotate_y = true
	_chips.scale_amount_min = 0.35
	_chips.scale_amount_max = 1.3
	_dust.amount = 12
	_dust.lifetime = 0.9
	_dust.initial_velocity_min = 0.6
	_dust.initial_velocity_max = 2.4
	_dust.damping_min = 1.0
	_dust.damping_max = 2.0
	_dust.gravity = Vector3(0, 0.3, 0)
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([Color(0.86, 0.78, 0.62, 0.55), Color(0.86, 0.80, 0.68, 0.0)])
	_dust.color_ramp = fade

# ---------- using it ----------

func busy() -> bool:
	return state != IDLE

## Q goes down.
func begin() -> void:
	if state == HAUL:                            # enough: let go and fly on
		game.player.let_go()
		return
	if state != IDLE and state != AWAY:
		return
	if state == IDLE:
		_in = 0.0
		_hands = [{}, {}]
	_enter(SPIN)
	_turn = 2.2
	_fast = 4.0
	_swished = 0

func stop() -> void:
	if state == HAUL:
		game.player.let_go()
	state = IDLE
	visible = false
	_in = 0.0
	_widen(0.0)

func _enter(what: int) -> void:
	state = what
	_time = 0.0

## Where it will go: taken as it leaves the hand, so you may still aim while whirling.
func _take_aim() -> void:
	var camera: Camera3D = game.player.camera
	var hit: Dictionary = game.look_at_point(REACH)
	_holds = not hit.is_empty() and hit.position.y >= 1.0
	if hit.is_empty():                           # into the air: out, and it falls short
		_to = camera.global_position + game.aim_direction() * 34.0 - Vector3(0, 5, 0)
		_face = Vector3.UP
	else:
		_to = hit.position
		_face = hit.normal
	_goes = _to + _face * 0.8 - Vector3(0, 0.9, 0)
	_from = _hook.global_transform
	_seen_at = clampf(_from.origin.distance_to(_to) * 0.07, 1.0, 2.4)
	_long = clampf(_from.origin.distance_to(_to) / 72.0, 0.16, 0.8)

func update(delta: float) -> void:
	if state == IDLE:
		return
	if game.engaged() or game.turning >= 0 or game._ending != null or game.player.frozen:
		stop()
		return
	delta = minf(delta, 0.05)
	_time += delta
	visible = true
	_in = move_toward(_in, 0.0 if state == AWAY else 1.0, delta / 0.16)
	match state:
		SPIN:
			_fast = move_toward(_fast, 19.0, delta * 38.0)
			_turn += _fast * delta
			var round_ := int(_turn / TAU)
			if round_ > _swished:
				_swished = round_
				game.sfx.play("swish", 0.75 + _fast * 0.018, -3.0)
			# it leaves at the top of its swing, and only once you let go of the key
			if _time > SPUN and not game.Controls.held("hook") and fposmod(_turn, TAU) > 0.9 and fposmod(_turn, TAU) < 2.4:
				_enter(THROW)
		THROW:
			if _time >= LEAVES:
				_take_aim()
				_enter(FLY)
				game.sfx.play("swish", 0.62)
				game.sfx.play("zip", clampf(0.55 / _long, 0.7, 1.7))
		FLY:
			if _time >= _long:
				if _holds:
					_bite()
				else:
					game.sfx.play("clank", 1.5, -9.0)
					_from = _hook.global_transform
					_enter(BACK)
		BITE:
			if _time >= BITES:
				game.player.pull(_goes, _to)
				_grip = 0.0
				_gripped = 0
				_enter(HAUL)
		HAUL:
			_grip += delta * (1.5 + game.player.velocity.length() * 0.045)
			if int(_grip * 2.0) > _gripped:
				_gripped = int(_grip * 2.0)
				game.sfx.play("root", 1.5, -8.0)
			if game.player.state != game.player.PULL:
				_from = _hook.global_transform
				game.sfx.play("swish", 0.9, -5.0)
				_enter(BACK)
		BACK:
			if _time >= _home():
				game.sfx.play("clank", 1.7, -12.0)
				_enter(AWAY)
		AWAY:
			if _in <= 0.0:
				state = IDLE
				visible = false
	_widen(clampf((game.player.velocity.length() - 8.0) / 26.0, 0.0, 1.0) * 11.0 if state == HAUL else 0.0)

func _home() -> float:
	return clampf(_from.origin.distance_to(game.player.camera.global_position) / 60.0, 0.24, 0.6)

func _bite() -> void:
	bites += 1
	game.Controls.buzz(0.2, 0.8, 0.12)
	_enter(BITE)
	for p: CPUParticles3D in [_chips, _dust]:
		p.global_position = _to + _face * 0.2
		p.direction = _face
		p.restart()
		p.emitting = true
	game.sfx.play("clank", 1.0)
	game.sfx.play("thud", 1.9, -9.0)

## The picture opens up as you fly.
func _widen(much: float) -> void:
	_kick = lerpf(_kick, much, 0.16) if state != IDLE else 0.0
	if _kick > 0.05 or _wide:
		_wide = _kick > 0.05
		game.player.camera.fov = float(game.Settings.value("view")) + (_kick if _wide else 0.0)

# ---------- hands ----------

## The rope before you: where it leaves your hands for the hook, in the camera's space.
func _line() -> Vector3:
	var way: Vector3 = (game.cleaning.arms.global_transform.affine_inverse() * _hook.global_position).normalized()
	var off := Vector3.FORWARD.angle_to(way)
	if off > 0.45:                               # you look elsewhere: your hands stay before you
		way = Vector3.FORWARD.slerp(way, 0.45 / off) if off < 3.0 else Vector3.FORWARD
	return way

const CHEST := Vector3(0.05, -0.36, -0.22)

## Called for each arm by slice/arms.gd, with the pose it would have had.
func pose(base: Dictionary, i: int, side: float) -> void:
	var goal := {}
	var quick := 20.0
	var right := i == 1
	match state:
		SPIN:
			if right:                            # the wrist leads it round
				var lead := _turn + 0.7
				goal = {"at": MIDDLE + _plane() * Vector3(cos(lead), sin(lead), 0) * 0.045, "out": Vector3(-0.35, 0.75, -0.55), "face": Vector3(-0.75, -0.15, -0.6), "curl": 0.88, "spread": 0.0}
				quick = 34.0
			else:
				goal = _holding(side)
		THROW:
			if right:
				var whip := smoothstep(0.08, LEAVES, _time)
				goal = {"at": Vector3(0.44, 0.10, -0.42).lerp(Vector3(0.16, 0.06, -0.92), whip), "out": Vector3(-0.1, 0.95, 0.15).lerp(Vector3(-0.1, 0.35, -1.0), whip), "face": Vector3(-0.3, 0.1, -0.9).lerp(Vector3(-0.1, -0.9, -0.4), whip), "curl": lerpf(0.88, 0.25, whip), "spread": 0.2 * whip}
				quick = 40.0
			else:
				goal = _holding(side)
		FLY:
			if right:                            # open, the rope running out through it
				goal = {"at": Vector3(0.30, -0.13, -0.80), "out": Vector3(-0.25, 0.35, -0.95), "face": Vector3(-0.4, -0.8, -0.35), "curl": 0.34, "spread": 0.25}
			else:
				goal = _holding(side)
		BITE, HAUL:
			var way := _line()
			var p := fposmod(_grip + (0.0 if right else 0.5), 1.0)
			var s := 0.0
			var lift := 0.0
			var shut := 0.9
			if state == BITE:                    # both take hold, and lean back on it
				s = (0.62 if right else 0.40) - 0.06 * smoothstep(0.08, BITES, _time)
			elif p < 0.58:                       # it pulls,
				s = lerpf(0.68, 0.24, smoothstep(0.0, 1.0, p / 0.58))
			else:                                # lets go, and reaches for more
				var back := (p - 0.58) / 0.42
				s = lerpf(0.24, 0.68, smoothstep(0.0, 1.0, back))
				lift = sin(back * PI)
				shut = 0.9 - 0.65 * lift
			var over := Vector3(-side * 0.35, -0.75, -0.35).normalized()      # the palm comes down on the rope
			goal = {"at": CHEST + way * s - over * 0.035 + Vector3(side * 0.10, 0.03, 0.0) * lift, "out": way * 0.55 + Vector3(-side * 0.75, 0.22, 0.0), "face": over, "curl": shut, "spread": 0.0}
			quick = 26.0
		BACK:
			if right:                            # up to catch it
				goal = {"at": Vector3(0.22, -0.04, -0.68), "out": Vector3(-0.3, 0.75, -0.5), "face": Vector3(-0.45, -0.1, -0.85), "curl": lerpf(0.1, 0.85, smoothstep(0.8, 1.0, _time / _home())), "spread": 0.5}
			else:
				goal = _holding(side)
		AWAY:
			goal = {"at": Vector3(side * 0.30, -0.72, -0.40), "out": Vector3(-side * 0.2, 0.2, -0.9), "face": Vector3(-side * 0.6, -0.6, -0.4), "curl": 0.8, "spread": 0.0}
	if _hands[i].is_empty():
		_hands[i] = goal
	else:
		game.cleaning.arms._toward(_hands[i], goal, 1.0 - exp(-quick * _delta))
	game.cleaning.arms._toward(base, _hands[i], smoothstep(0.0, 1.0, _in))

func _holding(side: float) -> Dictionary:
	return {"at": Vector3(side * 0.27, -0.20, -0.62), "out": Vector3(0.55, 0.25, -0.85), "face": Vector3(0.55, -0.6, 0.35), "curl": 0.86, "spread": 0.0}

var _delta := 0.016

## The plane it is whirled in: across your view, and leaning.
static func _plane() -> Basis:
	return Basis.from_euler(Vector3(-0.35, -0.62, 0.0))

## After the arms have moved: everything else goes where the hands are.
func follow(delta: float) -> void:
	_delta = minf(delta, 0.05)
	if state == IDLE:
		return
	var eye: Transform3D = game.cleaning.arms.global_transform
	var hand: Vector3 = _hands[1].at + (_hands[1].face as Vector3).normalized() * 0.035 if not _hands[1].is_empty() else MIDDLE
	var other: Vector3 = _hands[0].at + (_hands[0].face as Vector3).normalized() * 0.035 if not _hands[0].is_empty() else MIDDLE
	# how far the hands are up to it, for what they hold too
	var low := Vector3(0, -0.6 * (1.0 - smoothstep(0.0, 1.0, _in)), 0)
	var front := eye * (hand + low)
	var rear := eye * (other + low)
	var slack := 0.10
	var whip := 0.0
	var waves := 2.0
	var hang := 0.0
	var tail_shown := true
	var size := HAND
	match state:
		SPIN:
			var plane := _plane()
			var out := plane * Vector3(cos(_turn), sin(_turn), 0)
			var far := lerpf(0.10, 0.21, smoothstep(4.0, 15.0, _fast))
			_hook.global_transform = eye * Transform3D(_upright(out, plane.z), MIDDLE + low + out * far)
		THROW:
			var whipped := smoothstep(0.05, LEAVES, _time)
			var at := hand + Vector3(0.10, 0.20, 0.16).lerp(Vector3(-0.02, 0.10, -0.24), whipped)
			_hook.global_transform = _hook.global_transform.interpolate_with(eye * Transform3D(_upright(Vector3(0.1, 0.9, 0.3).lerp(Vector3(-0.05, 0.25, -1.0), whipped), Vector3.RIGHT), at), 1.0 - exp(-34.0 * _delta))
		FLY:
			var s := clampf(_time / _long, 0.0, 1.0)
			var gap := _from.origin.distance_to(_to)
			var end := _seat()
			var before := _hook.global_position
			var at := _from.origin.lerp(end.origin, s) + Vector3(0, gap * 0.05 * sin(s * PI), 0)
			var way := at - before if at.distance_to(before) > 0.01 else end.origin - _from.origin
			_hook.global_transform = Transform3D(_upright(way.normalized(), Vector3.RIGHT) * Basis(Vector3.UP, _time * 13.0), at)
			var run := front.distance_to(at)     # only what is out can snake
			whip = minf(run * 0.07, 0.6) * (1.0 - s * 0.7)
			waves = 1.0 + run * 0.10
			hang = gap * 0.02
			slack = 0.14
		BITE, HAUL:
			var taut := 1.0 if state == HAUL else smoothstep(0.02, BITES * 0.8, _time)
			var seat := _seat()
			# it skids, then digs in
			seat.origin += _face * 0.25 * (1.0 - taut) + Vector3(0, 0.12 * (1.0 - taut), 0)
			_hook.global_transform = seat
			whip = 0.10 * exp(-7.0 * _time) if state == BITE else 0.05 * exp(-3.0 * _time) + 0.006
			waves = 3.0
			hang = (1.0 - taut) * 0.7
			tail_shown = state == HAUL
			slack = 0.0
			front = eye * (CHEST + _line() * 0.70)
			rear = eye * CHEST
		BACK:
			var s := clampf(_time / _home(), 0.0, 1.0)
			var end := eye * (hand + Vector3(0, 0.03, -0.02))
			var gap := _from.origin.distance_to(end)
			_hook.global_transform = Transform3D(_from.basis.orthonormalized() * Basis(Vector3.RIGHT, s * s * TAU * 1.5), _from.origin.lerp(end, s * s * (3.0 - 2.0 * s)) + Vector3(0, sin(s * PI) * minf(gap * 0.10, 2.0), 0))
			var run := front.distance_to(_hook.global_position)
			whip = minf(run * 0.05, 0.6)
			waves = 1.0 + run * 0.08
			hang = gap * 0.06 * (1.0 - s)
		AWAY:
			_hook.global_transform = eye * Transform3D(_upright(Vector3(0.1, -0.95, -0.2), Vector3.RIGHT), hand + Vector3(0, -0.03, 0))
	# small in the hand, and big enough to make out when it is far away
	var out_there := clampf(eye.origin.distance_to(_hook.global_position) / 8.0, 0.0, 1.0)
	size = _seen_at if state == BITE or state == HAUL else HAND if state in [SPIN, THROW, AWAY] else lerpf(HAND, _seen_at, out_there)
	var there := _hook.global_position
	_hook.global_basis = _hook.global_basis.orthonormalized() * size
	_rope(_ropes[1], front, there - _hook.global_basis.y * 0.06, whip, waves, hang, eye.origin)
	_rope(_ropes[0], rear, front, 0.0, 1.0, slack, eye.origin)
	_ropes[0].visible = tail_shown
	# the coil in the other hand runs out as the hook flies
	_coil.visible = state != HAUL and state != BITE
	if _coil.visible:
		_coil.global_transform = eye * Transform3D(Basis.from_euler(Vector3(0.15, 0.9, 0.0)), other + low + Vector3(0, 0.02, 0))
		var out := front.distance_to(there)
		var left := clampi(ceili(LOOPS * (1.0 - out / 40.0)), 1, LOOPS) if state != SPIN else LOOPS
		for n in LOOPS:
			_coil.get_child(0).get_child(n).visible = n < left
	var plane := _plane()
	_blur.visible = state == SPIN and _fast > 7.0
	if _blur.visible:
		_blur.global_transform = eye * Transform3D(plane * Basis.from_scale(Vector3.ONE * 0.50), MIDDLE + low)
		_blur.material_override.set_shader_parameter("at", _turn)
		_blur.material_override.set_shader_parameter("strength", 0.42 * smoothstep(7.0, 18.0, _fast))

func _rope(rope: MeshInstance3D, from: Vector3, to: Vector3, whip: float, waves: float, hang: float, _seen: Vector3) -> void:
	var mat: ShaderMaterial = rope.material_override
	mat.set_shader_parameter("from", from)
	mat.set_shader_parameter("to", to)
	mat.set_shader_parameter("whip", whip)
	mat.set_shader_parameter("waves", waves)
	mat.set_shader_parameter("sag", hang)
	mat.set_shader_parameter("phase", _time * 26.0)
	mat.set_shader_parameter("thick", 0.010)

## How it sits once it has caught: its crown over the edge, its shank along the rope.
func _seat() -> Transform3D:
	var pulled: Vector3 = (game.player.camera.global_position - _to).normalized()
	var shank := -pulled.lerp(_face, 0.25).normalized()
	var size := _seen_at
	return Transform3D(_upright(shank, _face.cross(shank) + Vector3(0.01, 0, 0)), _to + _face * (0.22 + 0.10 * size) - shank * 0.40 * size)

## Its crown (+y) that way.
static func _upright(up: Vector3, near: Vector3) -> Basis:
	var y := up.normalized()
	var x := near - y * near.dot(y)
	x = x.normalized() if x.length() > 0.05 else (Vector3.RIGHT - y * y.x if absf(y.x) < 0.9 else Vector3.BACK - y * y.z).normalized()
	return Basis(x, y, x.cross(y))
