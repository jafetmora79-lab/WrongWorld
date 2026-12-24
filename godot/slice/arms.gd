extends Node3D
## The player's arms: rigged, with sleeves and fingers that close. They pull moss
## off by the handful, pour it into the cauldron and hold whatever tool is out.
## Everything here is in the camera's space: -z ahead, +x to the right.

const Rig := preload("res://slice/rig.gd")
const Sack := preload("res://slice/sack.gd")
## Emptying the sack, in seconds: the first heave, each heave, and when in it the moss leaves.
const HEAVE_AT := 0.52
const HEAVE := 0.40
const THROWN := 0.13

const SIZE := 0.82
const REACH := 0.98              # how far ahead a hand can go
const ELBOW := Vector3(0.44, -0.74, 0.02)   # the forearm comes from here
const SHOULDER := Vector3(0.42, -0.62, 0.34)
const BARE := 0.055              # wrist showing beyond the cuff
const CONTACT := 0.26            # share of a grab before the fingers close on it
## Where the hands go on each kind of tool, in the tool's space: palm, the way the
## fingers point, the way the palm faces, how tightly it closes. Right, then left.
const GRIPS := {
	"sponge": [[Vector3(0.0, -0.02, 0.075), Vector3(-0.3, 1.0, 0.0), Vector3(0, 0, -1), 0.22]],
	"scraper": [[Vector3(0, 0.0, 0.1), Vector3(-0.55, 0.05, -0.8), Vector3(0, -1, 0), 0.85]],
	# the wide blade wants the other hand on its back
	"wide": [[Vector3(0, 0.0, 0.09), Vector3(-0.45, 0.05, -0.85), Vector3(0, -1, 0), 0.85],
		[Vector3(-0.15, 0.012, -0.235), Vector3(0.30, -0.18, -0.93), Vector3(0, -1, -0.2), 0.10]],
	"brush": [[Vector3(0, 0.075, 0.03), Vector3(-0.1, -0.1, -1), Vector3(0, -1, 0), 0.4]],
	"rotary": [[Vector3(0, 0.08, 0.03), Vector3(-0.2, -0.1, -1), Vector3(0, -1, 0), 0.55],
		[Vector3(-0.15, -0.06, 0.02), Vector3(0.1, 0.0, -1), Vector3(1, 0, 0), 0.35]],
	"vacuum": [[Vector3(0.0, 0.19, 0.04), Vector3(-0.5, 0, -0.85), Vector3(0, -1, 0), 0.9],
		[Vector3(-0.15, -0.06, -0.12), Vector3(0.45, 0, -0.9), Vector3(0.8, 0.6, 0), 0.3]],
	"cyclone": [[Vector3(0.235, 0.05, 0.06), Vector3(-0.15, 0.55, -0.8), Vector3(-1, -0.1, 0), 0.45],
		[Vector3(-0.17, -0.12, -0.08), Vector3(0.35, 0.2, -0.9), Vector3(0.75, 0.6, 0), 0.4]],
	"sprayer": [[Vector3(0.02, -0.08, 0.1), Vector3(0, 0.1, -1), Vector3(-1, 0, 0), 0.85],
		[Vector3(-0.02, -0.03, -0.18), Vector3(0.5, 0, -0.85), Vector3(0.3, 1, 0), 0.6]],
	"staff": [[Vector3(0.03, -0.1, 0), Vector3(-0.15, 0.0, -1), Vector3(-1, 0, 0), 0.95]],
}

var game: Node
var gloved := false
var _rig: Rig
var _palms := {}
var _clumps: Array = []          # what each hand holds: [left, right]
var _grabs: Array = []           # {side, age, length, at (world), normal, amount, landed}
var _next_side := 1
var _pour := -1.0                # seconds into a pour, or -1
var _pour_length := 1.0
var _heaves := 1
var sack := Sack.new()
var _swing := 0.0
var _skin := ShaderMaterial.new()
var _gloves := MeshInstance3D.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	_dress()
	for i in 2:
		var clump := make_clump(game.hand._sprig, 34, i)
		clump.visible = false
		add_child(clump)
		_clumps.append(clump)
	sack.setup(game.hand._sprig)
	sack.visible = false
	add_child(sack)

func _dress() -> void:
	var scene: Node3D = load("res://assets/wizard/arms.glb").instantiate()
	add_child(scene)
	scene.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * SIZE)
	_rig = Rig.new(scene)
	for side in ["Left", "Right"]:
		_palms[side] = _rig.palm(side)
	_skin.shader = load("res://slice/sleeve.gdshader")
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var paint: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		_skin.set_shader_parameter("paint", paint.albedo_texture)
		mesh.mesh = _measured(mesh)
		mesh.material_override = _skin
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.extra_cull_margin = 4.0
	# real gloves over them, on the same bones (assets/wizard/make_gloves.py)
	var worn: Node3D = load("res://assets/wizard/gloves.glb").instantiate()
	var from: MeshInstance3D = worn.find_children("*", "MeshInstance3D", true, false)[0]
	_gloves.mesh = from.mesh
	_gloves.skin = from.skin
	worn.free()
	var leather := ShaderMaterial.new()
	leather.shader = load("res://slice/gloves.gdshader")
	_gloves.material_override = leather
	_gloves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gloves.extra_cull_margin = 4.0
	_gloves.visible = false
	_rig.skeleton.add_child(_gloves)
	_gloves.skeleton = NodePath("..")

## The same mesh, with every point also knowing where it lies along its forearm,
## so the cuffs can be woven round the wrist and not across the paint.
static func _measured(node: MeshInstance3D) -> ArrayMesh:
	var arrays := node.mesh.surface_get_arrays(0)
	var skeleton: Skeleton3D = node.get_node(node.skeleton)
	var binds: Array = []
	for i in node.skin.get_bind_count():
		var name_ := String(node.skin.get_bind_name(i))
		if name_ == "" and node.skin.get_bind_bone(i) >= 0:
			name_ = skeleton.get_bone_name(node.skin.get_bind_bone(i))
		if name_.ends_with("ForeArm"):
			binds.append(node.skin.get_bind_pose(i))
	var at := PackedFloat32Array()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var p: Vector3 = binds[0] * v
		var q: Vector3 = binds[1] * v
		if q.length_squared() < p.length_squared():
			p = q
		at.append_array([p.x, p.y, p.z])
	arrays[Mesh.ARRAY_CUSTOM0] = at
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	out.surface_set_material(0, node.mesh.surface_get_material(0))
	return out

## A round tuft of moss: a dark heart with short shoots all over it.
static func make_tuft(sprig: Mesh, seed_: int, radius: float) -> Node3D:
	var tuft := make_clump(sprig, 40, seed_)
	var mm := tuft.multimesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + seed_
	for n in mm.instance_count:
		var y := 1.0 - 2.0 * (n + 0.5) / mm.instance_count
		var a := n * 2.39996
		var way := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.99 else Basis(Vector3.RIGHT, PI)
		mm.set_instance_transform(n, Transform3D(turn.scaled(Vector3.ONE * radius * rng.randf_range(2.2, 3.6)), way * radius * 0.7))
		mm.set_instance_color(n, Color(0.10, 0.22, 0.04).lerp(Color(0.38, 0.48, 0.10), rng.randf()) if n % 7 else Color(0.20, 0.13, 0.05))
	var heart := SphereMesh.new()
	heart.radius = radius
	heart.height = radius * 1.8
	heart.radial_segments = 10
	heart.rings = 6
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.13, 0.20, 0.05)
	dark.roughness = 1.0
	var node := MeshInstance3D.new()
	node.mesh = heart
	node.material_override = dark
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tuft.add_child(node)
	return tuft

## A torn handful: shoots pointing every way, with dark roots beneath.
static func make_clump(sprig: Mesh, count: int, seed_: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sprig
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_
	for n in count:
		var way := Vector3(rng.randfn(), rng.randfn() + 0.5, rng.randfn()).normalized()
		var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.99 else Basis(Vector3.RIGHT, PI)
		mm.set_instance_transform(n, Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.32, 0.6)), way * rng.randf_range(0.0, 0.045)))
		var roots := way.y < -0.15
		mm.set_instance_color(n, Color(0.13, 0.08, 0.04) if roots else Color(0.10, 0.22, 0.04).lerp(Color(0.36, 0.46, 0.09), rng.randf()))
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func set_gloves(on: bool) -> void:
	gloved = on
	_gloves.visible = on
	_skin.set_shader_parameter("gloved", 1.0 if on else 0.0)

func reset() -> void:
	_grabs.clear()
	for clump: Node3D in _clumps:
		clump.visible = false

## One hand goes out to a spot in the world, closes on it and tears it away.
## Returns how long until the fingers close.
func grab(at: Vector3, normal: Vector3, wait: float) -> float:
	var length := clampf(wait * 2.0, 0.3, 0.72)
	_grabs = _grabs.filter(func(g): return g.side != _next_side)
	_grabs.append({"side": _next_side, "age": 0.0, "length": length, "at": at, "normal": normal, "amount": 0.0})
	_next_side = 1 - _next_side
	return length * CONTACT

## What the newest grab came away with, 0..1 of a full handful.
func filled(amount: float) -> void:
	if not _grabs.is_empty():
		_grabs[-1].amount = amount

## More in the bag takes more heaves.
static func heaves(amount: float) -> int:
	return 1 if amount < 15.0 else 2 if amount < 60.0 else 3

func pour(amount: float, bag: String) -> void:
	_pour = 0.0
	_heaves = heaves(amount)
	_pour_length = HEAVE_AT + _heaves * HEAVE + 0.62
	sack.dress(bag)
	_move_sack()
	reset()

func pouring() -> bool:
	return _pour >= 0.0

## Where moss leaves the hands, in the world.
func mouth() -> Vector3:
	return sack.mouth()

func update(delta: float, tool_node: Node3D, kind: String) -> void:
	if _pour >= 0.0:
		_pour += delta
		if _pour > _pour_length:
			_pour = -1.0
			sack.visible = false
		else:
			_move_sack()
	var speed: float = Vector2(game.player.velocity.x, game.player.velocity.z).length() if game.player.is_on_floor() else 0.0
	_swing += delta * clampf(speed, 0.0, 14.0) * 0.95
	var sway := minf(speed / 7.0, 1.3)
	var t := Time.get_ticks_msec() * 0.001
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var breath := Vector3(0, sin(t * 1.7 + i) * 0.006, 0)
		var step := Vector3(sin(_swing) * 0.012 * sway, -absf(sin(_swing)) * 0.018 * sway, sin(_swing + i * PI) * 0.035 * sway)
		var pose := _at_rest(side)
		pose.at += breath + step
		_clumps[i].visible = false
		if _pour >= 0.0:
			_pose_pour(pose, i, side)
		elif kind == "grab":
			for g: Dictionary in _grabs:
				if g.side == i:
					_pose_grab(pose, g, i, side)
		else:
			var grips: Array = GRIPS.get(kind, [])
			var n := 1 - i   # the right hand is listed first
			if n < grips.size() and tool_node != null:
				var grip: Array = grips[n]
				var turn: Basis = tool_node.basis.orthonormalized()
				pose.at = tool_node.transform * (grip[0] as Vector3 + (tool_node.get_meta("slide", Vector3.ZERO) if n == 1 else Vector3.ZERO))
				pose.out = turn * (grip[1] as Vector3)
				pose.face = turn * (grip[2] as Vector3)
				pose.curl = grip[3]
				pose.spread = 0.0
			else:            # nothing for it to do: down by your side
				pose.at += Vector3(side * 0.08, -0.22, 0.12)
		_place("Left" if i == 0 else "Right", side, pose)
	for g in _grabs:
		g.age += delta
	_grabs = _grabs.filter(func(g): return g.age < g.length)

func _at_rest(side: float) -> Dictionary:
	return {"at": Vector3(side * 0.23, -0.30, -0.6), "out": Vector3(-side * 0.22, 0.5, -0.95), "face": Vector3(-side * 0.3, -0.75, -0.55), "curl": 0.16, "spread": 0.5}

func _toward(pose: Dictionary, goal: Dictionary, f: float) -> void:
	for key in ["at", "out", "face"]:
		pose[key] = (pose[key] as Vector3).lerp(goal[key], f)
	for key in ["curl", "spread"]:
		pose[key] = lerpf(pose[key], goal[key], f)

func _pose_grab(pose: Dictionary, g: Dictionary, i: int, side: float) -> void:
	var f: float = g.age / g.length
	var spot: Vector3 = global_transform.affine_inverse() * (g.at as Vector3)
	var way := spot.normalized()
	# if you have already looked away, the hand still stays in front of you
	var off := Vector3.FORWARD.angle_to(way)
	if off > 0.4:
		way = Vector3.FORWARD.slerp(way, 0.4 / off) if off < 3.0 else Vector3.FORWARD
	var far := spot.length()
	var out := way * clampf(far - 0.06, 0.55, REACH) + Vector3(side * 0.05, -0.02, 0)
	var bend := Vector3(side * 0.15, 0.35, 0.0)
	var reached := {"at": out, "out": way * 0.6 + bend * 2.4, "face": Vector3(-side * 0.2, -0.25, -1.0), "curl": 0.02, "spread": 1.0}
	var gripped := {"at": out + way * 0.05, "out": way * 0.7 + Vector3(-side * 0.1, 0.6, 0), "face": Vector3(-side * 0.35, -0.6, -0.8), "curl": 0.75, "spread": 0.0}
	# torn up and back with a twist of the wrist
	var torn := {"at": Vector3(side * 0.17, -0.14, -0.56), "out": Vector3(-side * 0.55, 0.55, -0.8), "face": Vector3(-side * 0.75, 0.25, 0.6), "curl": 0.72, "spread": 0.0}
	var bagged := {"at": Vector3(side * 0.3, -0.62, -0.3), "out": Vector3(-side * 0.2, -0.75, -0.6), "face": Vector3(-side * 0.4, -0.4, 0.8), "curl": 0.1, "spread": 0.6}
	_toward(pose, reached, ease(clampf(f / 0.2, 0.0, 1.0), 0.45))
	if g.amount > 0.0 or f <= CONTACT:
		_toward(pose, gripped, smoothstep(0.18, 0.32, f))
	else:
		gripped.curl = 0.35
		_toward(pose, gripped, smoothstep(0.18, 0.32, f))
	if g.amount <= 0.0 and f > CONTACT:   # nothing there: a brush of the fingers, and back
		_toward(pose, _at_rest(side), smoothstep(0.36, 0.8, f))
		return
	var pull := clampf((f - 0.36) / 0.2, 0.0, 1.0)
	_toward(pose, torn, 1.0 - pow(1.0 - pull, 3.0))   # it holds, then gives all at once
	if f > 0.32 and f < 0.42 and g.amount > 0.0:         # straining against the roots
		pose.at += Vector3(sin(f * 330.0) * 0.006, 0, 0.02 * (f - 0.32) / 0.1)
	_toward(pose, bagged, smoothstep(0.68, 0.84, f))
	if f > 0.86:
		_toward(pose, _at_rest(side), smoothstep(0.86, 1.0, f))
	var clump: Node3D = _clumps[i]
	if g.amount > 0.0 and f > CONTACT and f < 0.9:
		clump.visible = true
		var held := _held_at(pose, 0.035)
		# from further off than an arm's length, it flies the rest of the way to you
		var fly := smoothstep(0.32, 0.46, f) if far > REACH + 0.2 else 1.0
		clump.position = spot.lerp(held, fly) + Vector3(0, sin(fly * PI) * 0.25 if far > REACH + 0.2 else 0.0, 0)
		var size: float = lerpf(0.55, 0.95, g.amount) * smoothstep(CONTACT, 0.4, f) * (1.0 - smoothstep(0.82, 0.9, f))
		clump.basis = Basis.from_euler(Vector3(f * 2.0, side * f * 3.0, 0.3)).scaled(Vector3.ONE * maxf(size, 0.01))

## Both hands on the sack: up from your hip, over, and heaved empty.
func _pose_pour(pose: Dictionary, _i: int, side: float) -> void:
	var held := sack.transform.basis.orthonormalized()
	if side > 0.0:                               # one hand under it, pushing
		pose.at = sack.position + held * Vector3(0.055, -0.20, -0.035)
		pose.out = held * Vector3(-0.9, 0.25, 0.55)
		pose.face = held * Vector3(-0.2, 1.0, 0.25)
		pose.curl = 0.3
	else:                                        # the other holds the neck
		pose.at = sack.position + held * Vector3(-sack.half_width() * 0.78, 0.055, 0.045)
		pose.out = held * Vector3(0.25, 0.75, 0.55)
		pose.face = held * Vector3(1.0, -0.1, -0.35)
		pose.curl = 0.5
	pose.spread = 0.2

## Where the sack is `_pour` seconds in. Every heave winds up, then throws.
func _move_sack() -> void:
	var t := _pour
	var over := HEAVE_AT + _heaves * HEAVE
	var lift := 1.0 - pow(1.0 - clampf(t / 0.34, 0.0, 1.0), 3.0)
	var tip := smoothstep(0.27, HEAVE_AT + 0.06, t)
	var away := smoothstep(over + 0.26, _pour_length, t)
	var at := Vector3(0.16, -0.98, -0.42).lerp(Vector3(0.10, -0.31, -0.70), lift).lerp(Vector3(0.19, -0.13, -0.72), tip)
	var lean := lerpf(0.25, -0.12, lift)
	lean = lerpf(lean, -1.45, tip)
	var roll := lerpf(-0.4, 0.0, lift)
	var yaw := 0.95 * tip                        # turned aside, so you see what comes out
	if t > HEAVE_AT and t < over:
		var p := fmod(t - HEAVE_AT, HEAVE) / HEAVE
		var n := int((t - HEAVE_AT) / HEAVE)
		var throw := -0.42 * sin(p / 0.26 * PI) if p < 0.26 else pow(sin((p - 0.26) / 0.74 * PI), 0.75)
		at += Vector3(-0.13, 0.05, -0.10) * throw
		lean -= 0.62 * throw
		roll += (0.10 if n % 2 == 0 else -0.10) * throw
	elif t >= over:                              # the last crumbs
		var p := clampf((t - over) / 0.26, 0.0, 1.0)
		var shake := sin(p * PI * 5.0) * (1.0 - p * 0.4)
		at += Vector3(0, 0.05 * sin(p * PI) + shake * 0.022, -0.05 * sin(p * PI))
		lean -= 0.75 * sin(minf(p * 1.3, 1.0) * PI * 0.5) * (1.0 - away) + shake * 0.07
	at = at.lerp(Vector3(0.2, -1.0, -0.4), away)
	lean = lerpf(lean, 0.3, away)
	yaw *= 1.0 - away
	sack.transform = Transform3D(Basis.from_euler(Vector3(lean, yaw, roll)), at)
	# it empties with every throw
	var left := 1.0
	for n in _heaves:
		left -= smoothstep(0.0, 0.17, t - HEAVE_AT - n * HEAVE - THROWN) / _heaves
	sack.fill(left)
	sack.visible = true

func _held_at(pose: Dictionary, off: float) -> Vector3:
	return pose.at + (pose.face as Vector3).normalized() * off + (pose.out as Vector3).normalized() * 0.03

static func _turn(from_a: Vector3, from_b: Vector3, to_a: Vector3, to_b: Vector3) -> Basis:
	var frame := func(a: Vector3, b: Vector3) -> Basis:
		var x := a.normalized()
		var z := x.cross(b).normalized()
		return Basis(x, z.cross(x), z)
	return frame.call(to_a, to_b) * (frame.call(from_a, from_b) as Basis).transposed()

## Puts one hand exactly where it is wanted and hangs the arm behind it.
func _place(name_: String, side: float, pose: Dictionary) -> void:
	var skeleton := _rig.skeleton
	var into := skeleton.global_transform.affine_inverse() * global_transform
	var straight := into.basis.orthonormalized()
	var out0: Vector3 = _palms[name_][0]
	var face0: Vector3 = _palms[name_][1]
	var out := straight * (pose.out as Vector3).normalized()
	var face := straight * (pose.face as Vector3).normalized()
	var hand_rest := _rig.rest(name_ + "Hand")
	var fore_rest := _rig.rest(name_ + "ForeArm")
	var upper_rest := _rig.rest(name_ + "Arm")
	var turn := _turn(out0, face0, out, face)
	var middle := (_rig.rest(name_ + "HandMiddle1").origin - hand_rest.origin) * 0.6
	var wrist: Vector3 = into * (pose.at as Vector3) - turn * middle
	var back: Vector3 = into * (ELBOW * Vector3(side, 1, 1))
	var length := fore_rest.origin.distance_to(hand_rest.origin)
	var along := (wrist - back).normalized()
	var elbow := wrist - along * (length + BARE)
	var fore0 := (hand_rest.origin - fore_rest.origin).normalized()
	var fore := _turn(fore0, face0, along, face)
	var upper0 := (fore_rest.origin - upper_rest.origin).normalized()
	# the sleeve runs all the way back to the shoulder, however far the hand goes
	var shoulder: Vector3 = into * (SHOULDER * Vector3(side, 1, 1))
	var upper_way := (elbow - shoulder).normalized()
	var upper := _turn(upper0, face0, upper_way, face)
	var set_ := func(bone: String, basis_: Basis, at: Vector3) -> void:
		skeleton.set_bone_global_pose(_rig.ids[bone], Transform3D(basis_, at))
	set_.call(name_ + "Arm", upper * upper_rest.basis, shoulder)
	set_.call(name_ + "ForeArm", fore * fore_rest.basis, elbow)
	set_.call(name_ + "Hand", turn * hand_rest.basis, wrist)
	_rig.curl(name_, pose.curl, pose.spread)
