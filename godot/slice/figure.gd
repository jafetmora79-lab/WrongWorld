extends Node3D
## One body for everybody in the valley: the townsfolk, the wizard and the
## hunchback are all made here, out of the same parts, on the same bones.
## Every joint hangs straight down at rest, so a pose is just how far each one
## is turned, in degrees: x bends forward (arms: minus is up in front), z tips
## toward your left. "R" is their right hand, at -x; they look along +z.

const Kit := preload("res://slice/kit.gd")
const BONES := [["Hips", "", Vector3(0, 0.93, 0)], ["Spine", "Hips", Vector3(0, 1.0, 0)], ["Chest", "Spine", Vector3(0, 1.16, 0)], ["Neck", "Chest", Vector3(0, 1.37, 0)],
	["Head", "Neck", Vector3(0, 1.43, 0)], ["Lids", "Head", Vector3(0, 1.618, 0.108)], ["Mouth", "Head", Vector3(0, 1.532, 0.128)], ["Beard", "Head", Vector3(0, 1.51, 0.10)], ["Hat", "Head", Vector3(0, 1.84, -0.03)],
	["ArmR", "Chest", Vector3(-0.185, 1.29, 0)], ["ForeR", "ArmR", Vector3(-0.205, 1.03, 0)], ["HandR", "ForeR", Vector3(-0.21, 0.80, 0.01)],
	["ArmL", "Chest", Vector3(0.185, 1.29, 0)], ["ForeL", "ArmL", Vector3(0.205, 1.03, 0)], ["HandL", "ForeL", Vector3(0.21, 0.80, 0.01)],
	["ThighR", "Hips", Vector3(-0.095, 0.89, 0)], ["ShinR", "ThighR", Vector3(-0.1, 0.48, 0)], ["FootR", "ShinR", Vector3(-0.1, 0.09, -0.01)],
	["ThighL", "Hips", Vector3(0.095, 0.89, 0)], ["ShinL", "ThighL", Vector3(0.1, 0.48, 0)], ["FootL", "ShinL", Vector3(0.1, 0.09, -0.01)]]
const HEAD := Vector3(0, 1.60, 0)
const SKULL := Vector3(0.132, 0.168, 0.143)
const LINEN := Color("e4d9c0")
const LEATHER := Color("6e4a2e")
const BOOT := Color("4a3323")

const QUICK := {"Lids": 0.0, "Mouth": 0.0, "Beard": 0.55, "Hat": 0.6, "Head": 0.85, "HandR": 0.9, "HandL": 0.9}      # how fast each follows; the rest 1
const LOOSE := {"Beard": 0.35, "Hat": 0.40, "HandR": 0.55, "HandL": 0.55, "ForeR": 0.68, "ForeL": 0.68, "Head": 0.75}      # how far it swings past: less is more
const LEGS := ["ThighR", "ShinR", "FootR", "ThighL", "ShinL", "FootL"]
const CYCLE := 1.28               # metres to two steps, for someone of ordinary height
const DOWN := 0.60                # the share of a step a foot is on the ground

static var _ids := {}
static var _springs: Array = []  # [bone, its number, which of the kinds below]
static var _kinds: Array = []    # [speed, looseness]
static var _short := false        # cutting a tunic: the hem goes with the legs
static var _made := {}            # one mesh per look
## The people and creatures sculpted in Blender (assets/people/). False shows the ones made in code.
static var sculpted := true
static var _cast := {}            # name -> {mesh, skin, rests}
static var _old_skin: Skin

var skeleton := Skeleton3D.new()
var body := MeshInstance3D.new()
var prop := MeshInstance3D.new()  # what a sculpted one carries
var want := {}                    # this frame's pose, in degrees
var speaking := 0.0               # 0..1: how much the mouth is going
var _look := {}
var _key := ""
var _now := {}
var _blink := 2.0
var _time := 0.0

## The face: each -1 to 1, 0 as it was painted. Set after rest(), like a pose.
var brow := 0.0
var worry := 0.0
var smile := 0.0
var tired := 0.0                  # 0 awake, 1 eyes shut
## How this one goes about: `sway` side to side, `bounce`, `lean` forward in degrees, `swing` of the arms, `toes` turned out.
var gait := {"sway": 1.0, "bounce": 1.0, "lean": 0.0, "swing": 1.0, "toes": 6.0, "wide": 0.0, "cycle": CYCLE}

var _pace := {}                   # bone -> how fast it is turning, for the springs
var _paint: ShaderMaterial
var _face := [0.0, 0.0, 0.0, 0.0]
var _going := [0.0, 0.0, CYCLE]   # where in the step, how much of one, how long they are
var _planted := 1.0               # 1 the feet stand on the ground, 0 a pose has the legs
var _raised := Vector3.ZERO
var _lifted := Vector3.ZERO
var _legs := {}                   # how long they are
var _syllable := 0.0
var _syllable_in := 0.0
var _open := 0.0

## `look` describes them; `key` names the look, so it is only ever built once.
func build(look: Dictionary, key: String) -> void:
	_look = look
	_key = key
	if _ids.is_empty():
		for n in BONES.size():
			_ids[BONES[n][0]] = n
	for bone: Array in BONES:
		var n := skeleton.add_bone(bone[0])
		var from := Vector3.ZERO
		if bone[1] != "":
			skeleton.set_bone_parent(n, _ids[bone[1]])
			from = BONES[_ids[bone[1]]][2]
		skeleton.set_bone_rest(n, Transform3D(Basis(), bone[2] - from))
		skeleton.reset_bone_pose(n)
		if bone[0] == "Head":                    # tucked down into the collar
			skeleton.set_bone_pose_position(n, bone[2] - from - Vector3(0, 0.030, -0.006))
	add_child(skeleton)
	skeleton.add_child(body)
	skeleton.add_child(prop)
	for node: MeshInstance3D in [body, prop]:
		node.skeleton = NodePath("..")
		node.extra_cull_margin = 0.6
	wear()
	_time = randf() * 9.0
	for bone: Array in BONES:
		want[bone[0]] = Vector3.ZERO
		_now[bone[0]] = Vector3.ZERO
		_pace[bone[0]] = Vector3.ZERO

## Puts on the body there is for this look: the sculpted one, if there is one and
## it is wanted, or the one made here. The bones are the same; the joints move a little.
func wear() -> void:
	var name_: String = _look.get("model", "")
	var fresh := sculpted and name_ != ""
	prop.mesh = null
	for n in BONES.size():
		var bone: Array = BONES[n]
		var from: Vector3 = BONES[_ids[bone[1]]][2] if bone[1] != "" else Vector3.ZERO
		var rest_: Vector3 = _sculpt(name_).rests[bone[0]] if fresh else bone[2] - from
		skeleton.set_bone_rest(n, Transform3D(Basis(), rest_))
		skeleton.set_bone_pose_position(n, rest_ - (Vector3(0, 0.030, -0.006) if bone[0] == "Head" and not fresh else Vector3.ZERO))
	for side: String in ["R", "L"]:
		_legs[side] = [skeleton.get_bone_rest(_ids["Shin" + side]).origin.length(), skeleton.get_bone_rest(_ids["Foot" + side]).origin.length()]
	if body.mesh != null:
		body.set_surface_override_material(0, null)
	_paint = null
	if fresh:
		body.mesh = _cast[name_].mesh
		body.skin = _cast[name_].skin
		_paint = _cast[name_].paint.duplicate()
		_paint.set_shader_parameter("dye", _look.get("dye", 0.0))
		_paint.set_shader_parameter("cloth", _look.get("cloth", Vector2(0.0, 0.1)))
		_paint.set_shader_parameter("shade", _look.get("shade", 1.0))
		body.set_surface_override_material(0, _paint)
		var holds: String = _look.get("holds", "")
		if holds != "" and holds != _look.get("carries", ""):
			if not _made.has(holds):
				var kit := Kit.new(1)
				_make_holds(kit, holds)
				_made[holds] = kit.mesh(Kit.cloth())
			prop.mesh = _made[holds]
			prop.skin = _kit_skin()
		return
	if not _made.has(_key):
		_made[_key] = make(_look)
	body.mesh = _made[_key]
	body.skin = _kit_skin()

## Bound where the joints of the bodies made here are.
static func _kit_skin() -> Skin:
	if _old_skin == null:
		_old_skin = Skin.new()
		for n in BONES.size():
			_old_skin.add_bind(n, Transform3D(Basis(), -BONES[n][2]))
	return _old_skin

static func _sculpt(name_: String) -> Dictionary:
	if not _cast.has(name_):
		var scene: Node = load("res://assets/folk/%s.glb" % name_).instantiate()
		var bones: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var node: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var rests := {}
		for n in bones.get_bone_count():
			rests[bones.get_bone_name(n)] = bones.get_bone_rest(n).origin
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/person.gdshader")
		mat.set_shader_parameter("paint", load("res://assets/folk/%s.png" % name_))
		node.mesh.surface_set_material(0, mat)
		if bones.find_bone("Lids") >= 0:             # people; the creatures have faces of their own
			mat.set_shader_parameter("mouth", (bones.get_bone_rest(bones.find_bone("Mouth")).origin - bones.get_bone_rest(bones.find_bone("Lids")).origin).y)
		_cast[name_] = {"paint": mat, "mesh": node.mesh, "skin": node.skin, "rests": rests}
		scene.free()
	return _cast[name_]

func at(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_ids[bone]).origin

# ---------- posing ----------

## Start a frame: everything back to rest, breathing, the weight now on one leg and now on the other.
func rest(delta: float) -> void:
	_time += delta
	for bone: String in want:
		want[bone] = Vector3.ZERO
	brow = 0.0
	worry = 0.0
	smile = 0.0
	tired = 0.0
	_raised = Vector3.ZERO
	_lifted = Vector3.ZERO
	_going[1] = 0.0
	var breath := sin(_time * 1.7)
	want.Chest.x = breath * 1.3
	want.ArmR = Vector3(breath * 1.2, 0, -6.0 - breath * 0.8)
	want.ArmL = Vector3(breath * 1.2, 0, 6.0 + breath * 0.8)
	want.ForeR.x = -14.0
	want.ForeL.x = -14.0
	var on := smoothstep(-0.35, 0.35, sin(_time * 0.31 + sin(_time * 0.17) * 1.3)) * 2.0 - 1.0      # stands on the left, then on the right
	want.Hips.z = on * 2.6
	want.Hips.y = on * 3.0
	want.Spine.z = -on * 1.6
	want.Chest.z = -on * 1.9
	want.Chest.y = -on * 2.2
	want.Head = Vector3(sin(_time * 0.43) * 1.5, sin(_time * 0.31) * 5.0, on * 1.2 + sin(_time * 0.37) * 1.2)
	want.Beard.x = breath * 0.8 + 1.0
	_raised.x = on * 0.016
	_raised.y = -0.006

func add(pose: Dictionary, much := 1.0) -> void:
	for bone: String in pose:
		want[bone] += (pose[bone] as Vector3) * much

## `step` runs on with the ground covered, TAU to two steps; `stride` is 0 standing, 1 at a walk, more
## at a run; `cycle` is how far two steps go. The feet do the rest themselves (_stand).
func walk(step: float, stride: float, cycle := CYCLE) -> void:
	_going = [step, stride, cycle]
	var much := minf(stride, 1.0)
	var run := smoothstep(1.35, 2.2, cycle)
	var s := sin(step)
	var c := cos(step)
	want.Hips.z *= 1.0 - much
	want.Spine.z *= 1.0 - much
	want.Chest.y *= 1.0 - much
	want.Chest.z *= 1.0 - much
	for side in [-1.0, 1.0]:
		var name_ := "R" if side < 0.0 else "L"
		var f: float = s * side * gait.swing
		want["Arm" + name_] += Vector3(f * lerpf(26.0, 40.0, run) - 3.0, 0, 0) * much
		want["Fore" + name_] += Vector3(-6.0 - maxf(-f, 0.0) * 18.0 - 58.0 * run, 0, 0) * much
		want["Hand" + name_] += Vector3(-sin(step - 0.7) * side * 9.0, 0, 0) * much      # comes after
	# the hip drops on the side of the leg in the air, and the shoulders go the other way
	want.Hips += Vector3(2.0 + 5.0 * run, s * 7.0, -c * 3.4 * gait.sway) * much
	want.Spine += Vector3(gait.lean * 0.5 + 4.0 * run, -s * 3.0, c * 1.8 * gait.sway) * much
	want.Chest += Vector3(1.0 + gait.lean * 0.5 + 5.0 * run + absf(s) * 1.5, -s * 9.0, c * 2.6 * gait.sway) * much
	want.Head += Vector3(-2.0 - gait.lean * 0.7 - 7.0 * run - absf(c) * 1.6, s * 4.5, -c * 1.2 * gait.sway) * much
	want.Beard.x += absf(s) * 7.0 * much
	want.Hat.x += absf(c) * 6.0 * much
	_raised.x = lerpf(_raised.x, -c * 0.018 * gait.sway, much)
	_raised.y += (-0.034 - 0.012 * run + cos(step * 2.0) * (0.013 + 0.022 * run) * gait.bounce) * much

## Turn the face toward a place in the world, sharing it out along the back.
func look(spot: Vector3, much := 1.0) -> void:
	var to: Vector3 = global_basis.orthonormalized().inverse() * (spot - at("Head"))
	var side := clampf(rad_to_deg(atan2(to.x, to.z)), -70.0, 70.0) * much
	var nod := clampf(rad_to_deg(-atan2(to.y, Vector2(to.x, to.z).length())), -34.0, 28.0) * much
	want.Head += Vector3(nod * 0.75, side * 0.6, 0)
	want.Neck += Vector3(nod * 0.25, side * 0.2, 0)
	want.Chest.y += side * 0.15

## Every joint is on a spring: it sets off gently, goes a touch too far and comes back.
func settle(delta: float, quick := 9.0) -> void:
	if _springs.is_empty():
		for bone: String in want:
			if QUICK.get(bone, 1.0) > 0.0:
				var kind := [QUICK.get(bone, 1.0), LOOSE.get(bone, 0.82)]
				if not kind in _kinds:
					_kinds.append(kind)
				_springs.append([bone, _ids[bone], _kinds.find(kind)])
	var how: Array = []                           # what this moment does to each kind of spring
	for kind: Array in _kinds:
		var w: float = quick * 1.75 * kind[0]
		var loose: float = kind[1]
		var wd := w * sqrt(1.0 - loose * loose)
		var e := exp(-loose * w * delta)
		var c := cos(wd * delta)
		var s := sin(wd * delta) / wd
		how.append([e * (c + loose * w * s), e * s, -e * w * w * s, e * (c - loose * w * s)])
	for spring: Array in _springs:
		var bone: String = spring[0]
		var h: Array = how[spring[2]]
		var to: Vector3 = want[bone]
		var off: Vector3 = _now[bone] - to
		var v: Vector3 = _pace[bone]
		to += off * h[0] + v * h[1]
		_now[bone] = to
		_pace[bone] = off * h[2] + v * h[3]
		if _planted < 1.0 or not bone in LEGS:
			skeleton.set_bone_pose_rotation(spring[1], Quaternion.from_euler(to * (PI / 180.0)))
	_stand(delta)
	_feel(delta)

## The feet hold the ground while the body moves over them, and take steps when it goes
## somewhere. A pose that says where the legs go has its way.
func _stand(delta: float) -> void:
	var posed := false
	for bone: String in LEGS:
		posed = posed or want[bone] != Vector3.ZERO
	_planted = move_toward(_planted, 0.0 if posed else 1.0, delta * 5.0)
	var hips := skeleton.get_bone_rest(_ids.Hips).origin + _lifted + _raised * _planted
	skeleton.set_bone_pose_position(_ids.Hips, hips)
	if _planted <= 0.0:
		return
	var turn := Basis(skeleton.get_bone_pose_rotation(_ids.Hips))
	var home := skeleton.get_bone_rest(_ids.Hips).origin
	var stride: float = minf(_going[1], 1.0)
	var run := smoothstep(1.35, 2.2, _going[2])
	var down := lerpf(DOWN, 0.38, run)
	for side: String in ["R", "L"]:
		var out := -1.0 if side == "R" else 1.0
		var thigh := skeleton.get_bone_rest(_ids["Thigh" + side]).origin
		var ankle: Vector3 = home + thigh + skeleton.get_bone_rest(_ids["Shin" + side]).origin + skeleton.get_bone_rest(_ids["Foot" + side]).origin
		var pitch := 0.0
		ankle.x += out * (0.018 + gait.wide) * (1.0 - stride * 0.7)
		if stride > 0.0:
			# a foot is furthest ahead when the arm across from it is
			var at_ := fposmod(_going[0] / TAU + (0.25 if side == "R" else 0.75), 1.0)
			var far: float = _going[2] * down * 0.5
			var goes := 0.0
			var high := 0.0
			if at_ < down:                          # on the ground: straight back, as fast as he goes forward
				var u := at_ / down
				goes = far * (1.0 - 2.0 * u)
				pitch = -20.0 * (1.0 - smoothstep(0.0, 0.16, u)) * (1.0 - run) + 38.0 * smoothstep(0.62, 1.0, u)
			else:                                   # and swung forward again, low
				var u := (at_ - down) / (1.0 - down)
				goes = -far * cos(PI * u)
				high = sin(PI * u) * lerpf(0.055, 0.17, run) * gait.bounce + sin(PI * minf(u * 1.6, 1.0)) * 0.10 * run
				pitch = lerpf(38.0, -20.0 * (1.0 - run), smoothstep(0.0, 0.75, u))
			ankle.z += goes * stride
			ankle.y += (high + maxf(sin(deg_to_rad(pitch)), 0.0) * 0.125 + maxf(-sin(deg_to_rad(pitch)), 0.0) * 0.06) * stride
			pitch *= stride
		var hip := hips + turn * thigh
		var to := ankle - hip
		var a: float = _legs[side][0]
		var b: float = _legs[side][1]
		var long := clampf(to.length(), absf(a - b) + 0.12, (a + b) * 0.999)
		var bend := acos(clampf((a * a + long * long - b * b) / (2.0 * a * long), -1.0, 1.0))
		var knee := PI - acos(clampf((a * a + b * b - long * long) / (2.0 * a * b), -1.0, 1.0))
		var toes := Basis(Vector3.UP, deg_to_rad(out * gait.toes))
		var aim := Basis(Quaternion(Vector3.DOWN, to.normalized())) * toes * Basis(Vector3.RIGHT, -bend)
		var shin := aim * Basis(Vector3.RIGHT, knee)
		_blend("Thigh" + side, turn.inverse() * aim)
		_blend("Shin" + side, Basis(Vector3.RIGHT, knee))
		_blend("Foot" + side, shin.inverse() * toes * Basis(Vector3.RIGHT, deg_to_rad(pitch)))

func _blend(bone: String, way: Basis) -> void:
	var to := way.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(_ids[bone], to if _planted >= 1.0 else skeleton.get_bone_pose_rotation(_ids[bone]).slerp(to, smoothstep(0.0, 1.0, _planted)))

## Eyes, brows and mouth.
func _feel(delta: float) -> void:
	_blink -= delta
	if _blink < -0.16:
		_blink = randf_range(1.6, 5.5) if randf() > 0.18 else 0.12      # now and then twice
	var shut := 1.0 - absf(_blink + 0.08) / 0.08 if _blink < 0.0 else 0.0
	# speech comes in syllables of all sizes, with gaps for breath
	_syllable_in -= delta
	if _syllable_in <= 0.0:
		_syllable_in = randf_range(0.07, 0.17) if randf() > 0.10 else randf_range(0.2, 0.4)
		_syllable = randf_range(0.25, 1.0) if _syllable_in < 0.18 else 0.0
	_open = lerpf(_open, 0.12 + speaking * _syllable * 0.95, 1.0 - exp(-26.0 * delta))
	skeleton.set_bone_pose_scale(_ids.Mouth, Vector3(1.0 - speaking * _syllable * 0.18, _open, 1.0))
	var ease_ := 1.0 - exp(-10.0 * delta)
	var goal := [brow + speaking * _syllable * 0.35, worry, smile, tired]
	var moved := 0.0
	for n in 4:
		moved += absf(goal[n] - _face[n])
		_face[n] = lerpf(_face[n], goal[n], ease_)
	skeleton.set_bone_pose_rotation(_ids.Lids, Quaternion(Vector3.RIGHT, maxf(shut, _face[3]) * 1.15 + deg_to_rad(want.Lids.x)))
	if _paint != null and moved > 0.01:
		_paint.set_shader_parameter("brow", clampf(_face[0], -1.0, 1.2))
		_paint.set_shader_parameter("worry", clampf(_face[1], -1.0, 1.0))
		_paint.set_shader_parameter("smile", clampf(_face[2], -1.0, 1.0))

## The whole body lifted or lowered, in metres.
func lift(by: Vector3) -> void:
	_lifted = by

## Something to carry, on one of the bones. Returns the node to hang it from.
func grip(bone: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	skeleton.add_child(node)
	node.bone_name = bone
	return node

# ---------- what holds what ----------

static func _one(bone: String) -> Callable:
	var held := [PackedInt32Array([_ids[bone], 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0])]
	return func(_at: Vector3) -> Array: return held

static func _mix(a: String, b: String, w: float) -> Array:
	return [PackedInt32Array([_ids[a], _ids[b], 0, 0]), PackedFloat32Array([1.0 - w, w, 0, 0])]

static func _trunk(p: Vector3) -> Array:
	if p.y < 1.08:
		return _mix("Hips", "Spine", smoothstep(0.94, 1.08, p.y))
	if p.y < 1.33:
		return _mix("Spine", "Chest", smoothstep(1.08, 1.22, p.y))
	return _mix("Chest", "Neck", smoothstep(1.35, 1.40, p.y))

static func _arm(side: String) -> Callable:
	return func(p: Vector3) -> Array:
		if p.y > 1.18:
			return _mix("Arm" + side, "Chest", smoothstep(1.27, 1.36, p.y) * 0.5)
		if p.y > 0.90:
			return _mix("Fore" + side, "Arm" + side, smoothstep(0.98, 1.08, p.y))
		return _mix("Hand" + side, "Fore" + side, smoothstep(0.785, 0.815, p.y))

static func _leg(side: String) -> Callable:
	return func(p: Vector3) -> Array:
		if p.y > 0.7:
			return _mix("Thigh" + side, "Hips", smoothstep(0.82, 0.96, p.y))
		if p.y > 0.3:
			return _mix("Shin" + side, "Thigh" + side, smoothstep(0.42, 0.54, p.y))
		return _mix("Foot" + side, "Shin" + side, smoothstep(0.08, 0.15, p.y))

## Cloth from the waist down goes with whichever leg is under it.
static func _hem(p: Vector3) -> Array:
	var loose := smoothstep(0.92, 0.35, p.y) * 0.72 if not _short else smoothstep(0.93, 0.68, p.y) * 0.96
	var left := smoothstep(-0.16, 0.16, p.x)
	return [PackedInt32Array([_ids.Hips, _ids.ThighL, _ids.ThighR, 0]), PackedFloat32Array([1.0 - loose, loose * left, loose * (1.0 - left), 0])]

# ---------- making one ----------

## What a look may say: skin, hair, style (short swept wisps bun braid long curly),
## beard (none stubble short full long moustache), hat (none straw bonnet cap
## scarf hood wizard), dress (tunic dress robe coat), top, low, trim, apron,
## vest, girth, nose, old, child, holds (basket stick broom hoe), extra (satchel
## shawl scarf patches keys), hump, eyes.
static func make(look: Dictionary) -> ArrayMesh:
	var kit := Kit.new(hash(str(look)) % 9999)
	var skin: Color = look.get("skin", Color("e2b08c"))
	var g: float = look.get("girth", 1.0)
	_make_head(kit, look, skin)
	_make_hair(kit, look, skin)
	_make_hat(kit, look)
	_make_body(kit, look, skin, g)
	for side in ["R", "L"]:
		_make_arm(kit, look, skin, side, g)
		_make_leg(kit, look, side)
	_make_extras(kit, look, g)
	return kit.mesh(Kit.cloth())

static func _shade(colour: Color, by: float) -> Color:
	return Color(colour.r * by, colour.g * by, colour.b * by, colour.a)

static func _make_head(kit: Kit, look: Dictionary, skin: Color) -> void:
	kit.skin = _one("Head")
	var old: bool = look.get("old", false)
	var girl: bool = look.get("dress", "") == "dress"
	var nose: float = look.get("nose", 1.0)
	# where the face stands proud or falls in: [direction, how far, how wide]
	var bumps := [[Vector3(0.52, -0.28, 0.8), 0.010, 0.30], [Vector3(-0.52, -0.28, 0.8), 0.010, 0.30], [Vector3(0.38, 0.12, 0.92), -0.014, 0.20], [Vector3(-0.38, 0.12, 0.92), -0.014, 0.20],
		[Vector3(0, -0.72, 0.62), 0.012 if not girl else 0.006, 0.26], [Vector3(0, 0.33, 0.95), 0.006 if not girl else 0.002, 0.34], [Vector3(0, -0.38, 0.95), 0.006, 0.22],
		[Vector3(0.75, -0.6, 0.2), -0.010 if girl else 0.004, 0.4], [Vector3(-0.75, -0.6, 0.2), -0.010 if girl else 0.004, 0.4], [Vector3(0, 0.0, -1), 0.012, 0.6]]
	if look.get("jaw", false):                        # a chin they wrote songs about
		bumps.append_array([[Vector3(0, -0.80, 0.60), 0.016, 0.20], [Vector3(0.62, -0.66, 0.42), 0.013, 0.24], [Vector3(-0.62, -0.66, 0.42), 0.013, 0.24], [Vector3(0, -0.80, 0.62), -0.006, 0.05]])
	if old:
		bumps.append_array([[Vector3(0.6, -0.42, 0.7), -0.012, 0.16], [Vector3(-0.6, -0.42, 0.7), -0.012, 0.16]])
	if look.get("gaunt", false):
		bumps.append_array([[Vector3(0.62, -0.34, 0.7), -0.024, 0.22], [Vector3(-0.62, -0.34, 0.7), -0.024, 0.22], [Vector3(0.66, -0.02, 0.75), 0.012, 0.14], [Vector3(-0.66, -0.02, 0.75), 0.012, 0.14], [Vector3(0, -0.85, 0.5), 0.022, 0.2]])
	var blush := skin.lerp(Color("d2543f") if not look.has("gaunt") else Color("4a3a4c"), 0.34)
	var stubble: float = {"stubble": 0.45, "short": 0.95}.get(look.get("beard", "none"), 0.0)
	var hair: Color = look.get("hair", Color("3a2618"))
	var ways := []
	var grid := []
	for r in 21:
		var ring := PackedVector3Array()
		var row := []
		var up := -PI * 0.5 + PI * r / 20.0
		for s in 27:
			var a := TAU * (s % 26) / 26.0
			var way := Vector3(cos(up) * sin(a), sin(up), cos(up) * cos(a))
			var p := way * SKULL
			p.x *= 1.0 - smoothstep(0.0, -1.0, way.y) * 0.26         # narrower toward the chin
			for b: Array in bumps:
				var off := way.distance_to((b[0] as Vector3).normalized())
				p += way * float(b[1]) * exp(-off * off / (float(b[2]) * float(b[2])))
			ring.append(HEAD + p)
			row.append(way)
		grid.append(ring)
		ways.append(row)
	kit.surface(grid, func(r: int, c: int) -> Color:
		var way: Vector3 = ways[r][c]
		var out := skin
		for x in [-1.0, 1.0]:
			out = out.lerp(blush, 0.55 * exp(-pow(way.distance_to(Vector3(x * 0.56, -0.2, 0.8)) / 0.24, 2.0)))
			out = out.lerp(_shade(skin, 0.72), 0.5 * exp(-pow(way.distance_to(Vector3(x * 0.37, 0.12, 0.92)) / 0.2, 2.0)))
		if way.y < -0.05 and way.z > -0.1:
			out = out.lerp(hair, stubble * smoothstep(-0.12, -0.4, way.y) * smoothstep(-0.1, 0.25, way.z))
		return out)
	# nose: a bridge running down into a rounded tip
	var tip := HEAD + Vector3(0, -0.028, 0.150 + 0.018 * nose)
	kit.tube([HEAD + Vector3(0, 0.045, 0.128), HEAD + Vector3(0, 0.012, 0.142 + 0.006 * nose), tip + Vector3(0, 0.008, -0.004), tip + Vector3(0, -0.010, -0.010)], [0.010, 0.012, 0.017 * sqrt(nose), 0.006], 8, skin)
	kit.ball(Vector3(0.0185, 0.0165, 0.017) * sqrt(nose), tip + Vector3(0, -0.002, -0.004), skin.lerp(blush, 0.45), 9)
	for x in [-1.0, 1.0]:
		kit.ball(Vector3(0.011, 0.009, 0.012) * sqrt(nose), tip + Vector3(x * 0.014 * nose, -0.006, -0.012), skin.lerp(blush, 0.3), 7)
		# ears
		kit.ball(Vector3(0.014, 0.036, 0.024), HEAD + Vector3(x * 0.134, 0.004, -0.008), skin, 9)
		kit.ball(Vector3(0.008, 0.022, 0.013), HEAD + Vector3(x * 0.144, 0.004, -0.002), _shade(blush, 0.8), 7)
		# eyes: white, iris, pupil, and a spark
		var eye := Vector3(x * 0.0495, 1.618, 0.108)
		kit.ball(Vector3.ONE * 0.0265, eye, look.get("white", Color("f3eee4")), 12)
		var ahead := Vector3(-x * 0.07, 0.0, 1.0).normalized()
		kit.ball(Vector3(0.0128, 0.0138, 0.005), eye + ahead * 0.0235, look.get("eyes", Color("5a3a22")), 10)
		kit.ball(Vector3(0.0068, 0.0074, 0.004), eye + ahead * 0.0262, Color("15100e"), 8)
		kit.ball(Vector3.ONE * 0.0026, eye + ahead * 0.0288 + Vector3(0.004, 0.005, 0), Color(1, 1, 1, 0), 5)
		var brow := _shade(hair, 0.8) if not old else hair
		var thick := 0.0055 if girl else 0.0085
		var bend: float = look.get("frown", 0.0)
		kit.tube([Vector3(x * 0.020, 1.654 - bend * 0.012, 0.139), Vector3(x * 0.045, 1.664, 0.136), Vector3(x * 0.072, 1.658 + bend * 0.004, 0.122), Vector3(x * 0.084, 1.650, 0.110)], [thick * 0.8, thick, thick * 0.8, 0.002], 6, brow, 0.7)
		if girl:                                 # lashes
			kit.tube([eye + Vector3(-x * 0.022, 0.010, 0.017), eye + Vector3(0, 0.0165, 0.0235), eye + Vector3(x * 0.026, 0.012, 0.015)], [0.0015, 0.0026, 0.0026], 5, Color("2a1c18"))
	kit.skin = _one("Lids")
	for x in [-1.0, 1.0]:                        # a half shell over each eye, that rolls down to blink
		var shell := []
		for r in 7:
			var ring := PackedVector3Array()
			var up := PI * 0.5 * r / 6.0
			for s in 15:
				var a := TAU * (s % 14) / 14.0
				ring.append(Vector3(x * 0.0495, 1.618, 0.108) + Basis(Vector3.RIGHT, -0.42) * (Vector3(cos(up) * sin(a), sin(up), cos(up) * cos(a)) * 0.0288))
			shell.append(ring)
		kit.surface(shell, _shade(skin.lerp(blush, 0.25), 0.94))
	# the mouth: a line that smiles, and the dark that opens when they talk
	kit.skin = _one("Head")
	var smile: float = look.get("smile", 1.0)
	var lip := skin.lerp(Color("a83a34"), 0.55 if girl else 0.36)
	var line := []
	for n in 7:
		var u := n / 3.0 - 1.0
		line.append(Vector3(u * 0.034, 1.531 + u * u * 0.011 * smile, 0.1395 - u * u * 0.013))
	kit.tube(line, [0.002, 0.0042, 0.0052, 0.0054, 0.0052, 0.0042, 0.002], 6, lip)
	kit.skin = _one("Mouth")
	kit.ball(Vector3(0.021, 0.019, 0.006), Vector3(0, 1.527, 0.1395), Color("4a1816"), 10)
	kit.skin = _one("Neck")
	kit.tube([Vector3(0, 1.34, -0.008), Vector3(0, 1.41, 0.0), Vector3(0, 1.49, 0.008)], [0.062, 0.052, 0.056], 12, _shade(skin, 0.88))

## Hair is a cap over the skull that stops at the hairline.
static func _make_hair(kit: Kit, look: Dictionary, skin: Color) -> void:
	var hair: Color = look.get("hair", Color("3a2618"))
	var style: String = look.get("style", "short")
	kit.skin = _one("Head")
	var crown := 1.075 if style != "curly" else 1.13
	var covered: bool = look.get("hat", "none") != "none"
	if covered:
		crown = 1.03 if look.hat != "horns" else 1.055
	var grid := []
	for r in 14:
		var ring := PackedVector3Array()
		for s in 37:
			var a := TAU * (s % 36) / 36.0
			var front := 0.5 + 0.5 * cos(a)
			var low := lerpf(-0.62, 0.62, pow(front, 1.4))      # nape to brow
			low += 0.10 * exp(-pow((absf(wrapf(a, -PI, PI)) - 1.25) / 0.25, 2.0)) * -2.0   # sideburns
			var up := lerpf(low, PI * 0.5, maxf(r - 1, 0) / 12.0)
			var strand := 1.0 + 0.013 * sin(a * 18.0 + up * 5.0) + 0.011 * sin(a * 7.0 - up * 4.0)
			if style == "curly":
				strand += 0.035 * sin(a * 9.0) * sin(up * 9.0)
			var out := (crown if r > 0 else 0.98) * strand
			ring.append(HEAD + Vector3(cos(up) * sin(a), sin(up), cos(up) * cos(a)) * SKULL * out + Vector3(0, 0.0, -0.008))
		grid.append(ring)
	kit.surface(grid, func(r: int, c: int) -> Color: return _shade(hair, 0.82 + 0.10 * sin(c * 2.9) + 0.03 * r))
	match style:
		"swept":                                 # combed back from a high brow, down to the collar
			for n in 11:
				var a := lerpf(-1.5, 1.5, n / 10.0)
				var out := Vector3(sin(a) * 0.9, 0, cos(a))
				var round_ := sqrt(1.0 - pow(out.x * 0.75, 2.0))          # over the skull, not a box
				kit.tube([HEAD + Vector3(out.x * 0.122, 0.098 + 0.024 * cos(a), out.z * 0.098), HEAD + Vector3(out.x * 0.112, 0.172 * round_ - 0.004, out.z * 0.030), HEAD + Vector3(out.x * 0.118, 0.156 * round_ - 0.004, -0.062), HEAD + Vector3(out.x * 0.122, 0.02, -0.128), HEAD + Vector3(out.x * 0.105, -0.115 - 0.012 * (n % 3), -0.120)], [0.007, 0.022, 0.030, 0.032, 0.005], 6, _shade(hair, 0.88 + 0.07 * (n % 3)), 0.7)
		"wisps":                                 # not much, and none of it combed
			for n in 13:
				var a := n * 0.52 + 0.9
				var out := Vector3(sin(a), 0, cos(a))
				if out.z > 0.55:
					continue
				kit.tube([HEAD + out * 0.10 + Vector3(0, 0.10, 0), HEAD + out * 0.148 + Vector3(0, 0.02, 0), HEAD + out * 0.155 + Vector3(0, -0.09, 0), HEAD + out * (0.15 + 0.02 * (n % 2)) + Vector3(0, -0.17 - 0.03 * (n % 3), 0)], [0.022, 0.026, 0.016, 0.002], 6, _shade(hair, 0.85 + 0.09 * (n % 3)))
		"short" when not covered:                # a parting swept over the brow
			for n in 5:
				var x := 0.055 - n * 0.026
				kit.tube([HEAD + Vector3(0.05, 0.163, 0.03), HEAD + Vector3(x, 0.150, 0.095), HEAD + Vector3(x - 0.028, 0.105, 0.135)], [0.018, 0.022, 0.005], 6, _shade(hair, 0.9 + n * 0.05), 0.7)
		"waves":                                 # parted to one side, down to the shoulders, never out of place
			var part := HEAD + Vector3(0.036, 0.176, 0.0)
			for x in [-1.0, 1.0]:
				for n in 9:
					var f := n / 8.0
					var z := lerpf(0.070, -0.115, f)
					var wide := 1.0 - 0.42 * maxf(f - 0.55, 0.0) / 0.45
					var bob := 0.012 * sin(n * 2.1)
					_lock(kit, [part + Vector3(0, -0.004 - absf(z) * 0.10, z * 0.75), HEAD + Vector3(x * 0.080 * wide + 0.012, 0.150 - f * 0.012, z), HEAD + Vector3(x * 0.138 * wide, 0.082, z - 0.012), HEAD + Vector3(x * 0.156 * wide, 0.005, z - 0.026), HEAD + Vector3(x * 0.147 * wide, -0.066 + bob, z - 0.034), HEAD + Vector3(x * 0.163 * wide, -0.130 + bob, z - 0.030), HEAD + Vector3(x * 0.152 * wide, -0.185 + bob, z - 0.024), HEAD + Vector3(x * 0.176 * wide, -0.222 + bob, z - 0.018)],
						[0.010, 0.024, 0.027, 0.028, 0.027, 0.026, 0.017, 0.002], 9, _shade(hair, 0.90 + 0.13 * (n % 3) * 0.5 + 0.05 * float(n % 2)), 0.72)
			for n in 7:                              # and down the back
				var x := lerpf(-0.095, 0.095, n / 6.0)
				_lock(kit, [HEAD + Vector3(x * 0.5, 0.165, -0.060), HEAD + Vector3(x * 0.9, 0.085, -0.150), HEAD + Vector3(x, -0.02, -0.168), HEAD + Vector3(x * 1.05, -0.10, -0.150), HEAD + Vector3(x * 1.1, -0.17, -0.158), HEAD + Vector3(x * 1.2, -0.232 + 0.01 * (n % 2), -0.176)], [0.016, 0.029, 0.031, 0.029, 0.022, 0.002], 9, _shade(hair, 0.88 + 0.06 * (n % 3)), 0.7)
			for n in 4:                              # the front lifts off the brow and falls to one side
				var f := n / 3.0
				_lock(kit, [part + Vector3(0.006, 0.002, 0.050 - f * 0.03), HEAD + Vector3(0.004 - f * 0.02, 0.192 - f * 0.006, 0.112 - f * 0.035), HEAD + Vector3(-0.058 - f * 0.012, 0.172 + f * 0.006, 0.128 - f * 0.045), HEAD + Vector3(-0.112 - f * 0.006, 0.112 + f * 0.022, 0.096 - f * 0.045), HEAD + Vector3(-0.146, 0.040 + f * 0.02, 0.052 - f * 0.04)], [0.012, 0.024, 0.027, 0.022, 0.003], 9, _shade(hair, 1.08 - 0.07 * n), 0.75)
			for n in 2:
				_lock(kit, [part + Vector3(0.008, 0.0, 0.058 - n * 0.025), HEAD + Vector3(0.080, 0.158, 0.098 - n * 0.03), HEAD + Vector3(0.126, 0.095, 0.074 - n * 0.03), HEAD + Vector3(0.150, 0.020, 0.040 - n * 0.03)], [0.012, 0.022, 0.021, 0.003], 9, _shade(hair, 1.05 - 0.08 * n), 0.75)
		"bun":
			kit.ball(Vector3(0.062, 0.058, 0.058), HEAD + Vector3(0, 0.135, -0.125), hair, 12, 0.03)
			kit.tube([HEAD + Vector3(0.05, 0.115, -0.115), HEAD + Vector3(0, 0.095, -0.14), HEAD + Vector3(-0.05, 0.115, -0.115)], [0.008, 0.009, 0.008], 6, look.get("trim", LINEN))
			_locks(kit, hair, 3, 0.085, covered)
		"braid":
			for n in 8:
				kit.ball(Vector3(0.034 - n * 0.002, 0.030, 0.030), HEAD + Vector3(0.012 * (1 if n % 2 == 0 else -1), -0.09 - n * 0.042, -0.142 - sin(n * 0.42) * 0.028), _shade(hair, 0.9 + 0.12 * (n % 2)), 8)
			kit.ball(Vector3(0.026, 0.016, 0.026), HEAD + Vector3(0, -0.425, -0.15), look.get("trim", LINEN), 8)
			_locks(kit, hair, 3, 0.09, covered)
		"long":
			for n in 9:
				var a := lerpf(-2.05, 2.05, n / 8.0) + PI
				var out := Vector3(sin(a), 0, cos(a))
				kit.tube([HEAD + out * 0.115 + Vector3(0, 0.05, 0), HEAD + out * 0.142 + Vector3(0, -0.07, 0), HEAD + out * 0.145 + Vector3(0, -0.17, -0.005), HEAD + out * 0.125 + Vector3(0, -0.245 - 0.02 * (n % 3), 0.0)], [0.036, 0.044, 0.038, 0.006], 7, _shade(hair, 0.86 + 0.08 * (n % 3)))
			_locks(kit, hair, 4, 0.10, covered)
		"curly":
			for n in 26:
				var up := lerpf(-0.35, 1.25, fmod(n * 0.618, 1.0))
				var a := n * 2.4
				if cos(a) > 0.55 and up < 0.65 or covered:
					continue
				kit.ball(Vector3.ONE * kit.rng.randf_range(0.030, 0.042), HEAD + Vector3(cos(up) * sin(a), sin(up), cos(up) * cos(a)) * SKULL * 1.10, _shade(hair, kit.rng.randf_range(0.8, 1.15)), 7)
	_make_beard(kit, look, hair)

## One strand, bent smoothly through its points.
static func _lock(kit: Kit, path: Array, radii: Array, sides: int, paint: Variant, flat: float) -> void:
	var line := []
	var thick := []
	for n in path.size() - 1:
		for k in 3:
			var f := k / 3.0
			line.append((path[n] as Vector3).cubic_interpolate(path[n + 1], path[maxi(n - 1, 0)], path[mini(n + 2, path.size() - 1)], f))
			thick.append(lerpf(radii[n], radii[n + 1], f))
	line.append(path[-1])
	thick.append(radii[-1])
	kit.tube(line, thick, sides, paint, flat)

## Strands that frame the face.
static func _locks(kit: Kit, hair: Color, count: int, long: float, covered := false) -> void:
	if covered:
		return
	for x in [-1.0, 1.0]:
		for n in count:
			var f := float(n) / count
			kit.tube([HEAD + Vector3(x * 0.012, 0.166, 0.055 - f * 0.06), HEAD + Vector3(x * (0.075 + f * 0.02), 0.125 - f * 0.01, 0.105 - f * 0.06), HEAD + Vector3(x * (0.126 + f * 0.01), 0.055, 0.062 - f * 0.05), HEAD + Vector3(x * 0.136, 0.05 - long, 0.035 - f * 0.05)], [0.012, 0.025, 0.019, 0.004], 6, _shade(hair, 0.88 + 0.07 * n), 0.6)

static func _make_beard(kit: Kit, look: Dictionary, hair: Color) -> void:
	var kind: String = look.get("beard", "none")
	if kind in ["none", "stubble"]:
		return
	kit.skin = _one("Head")
	if kind == "goatee":                             # thin, oiled, to a point
		for x in [-1.0, 1.0]:
			kit.tube([Vector3(x * 0.004, 1.5515, 0.150), Vector3(x * 0.030, 1.545, 0.146), Vector3(x * 0.056, 1.520, 0.130), Vector3(x * 0.066, 1.478, 0.124)], [0.005, 0.0075, 0.0055, 0.001], 7, hair)
		kit.skin = func(p: Vector3) -> Array: return _mix("Head", "Beard", smoothstep(1.49, 1.38, p.y))
		for x in [-1.0, 0.0, 1.0]:
			kit.tube([Vector3(x * 0.018, 1.492, 0.128), Vector3(x * 0.020, 1.462, 0.138), Vector3(x * 0.012, 1.40, 0.142), Vector3(x * 0.003, 1.315, 0.158)], [0.012, 0.018, 0.012, 0.001], 8, _shade(hair, 1.0 + 0.25 * absf(x)))
		return
	if kind != "short":                              # a moustache, combed out to both sides
		for x in [-1.0, 1.0]:
			var droop := 0.035 if kind in ["long", "full"] else 0.004
			kit.tube([Vector3(x * 0.003, 1.5515, 0.150), Vector3(x * 0.026, 1.546, 0.1475), Vector3(x * 0.052, 1.5365 - droop * 0.4, 0.132), Vector3(x * 0.070, 1.545 - droop, 0.116)], [0.008, 0.0125, 0.010, 0.002], 7, _shade(hair, 1.05))
	if kind == "moustache":
		return
	# the beard proper: tufts in rows, from ear to ear, longest in the middle
	var long: float = {"short": 0.012, "full": 0.085, "long": 0.34}[kind]
	if kind == "short":
		return
	kit.skin = func(p: Vector3) -> Array: return _mix("Head", "Beard", smoothstep(1.52, 1.38, p.y))
	for row in 2 if kind != "long" else 3:
		for n in 13:
			var a := lerpf(-1.45, 1.45, n / 12.0)
			var middle := cos(a)
			var y := 1.560 - 0.075 * pow(maxf(middle, 0.0), 1.2) - row * 0.012
			var from := Vector3(sin(a) * 0.112, y, 0.012 + cos(a) * 0.112 + row * 0.006)
			var fall := (0.022 + long * pow(maxf(middle, 0.0), 1.6)) * kit.rng.randf_range(0.85, 1.12) * (1.0 - row * 0.12)
			var out := Vector3(sin(a), 0, cos(a))
			kit.tube([from + Vector3(0, 0.018, -0.006), from + out * 0.013 + Vector3(0, -fall * 0.3, 0), from * Vector3(1.0 - long * 1.4, 1, 1) + out * 0.012 + Vector3(0, -fall * 0.72, 0.008), from * Vector3(1.0 - long * 2.1, 1, 1) + Vector3(0, -fall, 0.004)], [0.012, 0.019 + long * 0.03, 0.015 + long * 0.035, 0.002], 6, _shade(hair, 0.84 + 0.09 * ((n + row) % 3)))

static func _make_hat(kit: Kit, look: Dictionary) -> void:
	var hat: String = look.get("hat", "none")
	if hat == "none":
		return
	var top: Color = look.get("hat_colour", look.get("top", LINEN))
	var trim: Color = look.get("trim", LINEN)
	kit.skin = _one("Head")
	kit.base = Kit.put(HEAD + Vector3(0, 0.06, -0.008), Vector3(-0.12, 0, 0))
	match hat:
		"straw":
			var straw := Color("cfab62")
			var weave := func(r: int, c: int) -> Color: return _shade(straw, 0.88 + 0.16 * ((r + c) % 2))
			kit.loft([[0.040, 0.10, 0.10, 0], [0.026, 0.27, 0.27, 0], [0.036, 0.285, 0.285, 0], [0.050, 0.20, 0.20, 0], [0.058, 0.152, 0.16, 0], [0.12, 0.143, 0.152, 0], [0.165, 0.118, 0.126, 0], [0.18, 0.06, 0.06, 0], [0.183, 0.001, 0.001, 0]], 30, weave, 0.018)
			kit.loft([[0.056, 0.157, 0.165, 0], [0.074, 0.157, 0.165, 0], [0.092, 0.152, 0.16, 0]], 24, trim)
		"bonnet":
			kit.loft([[-0.03, 0.152, 0.155, -0.02], [0.0, 0.172, 0.172, -0.02], [0.05, 0.168, 0.172, -0.025], [0.11, 0.14, 0.15, -0.03], [0.145, 0.08, 0.09, -0.035], [0.155, 0.001, 0.001, -0.035]], 26, LINEN, 0.02, 0.03)
			for n in 15:                             # a frill round the face
				var a := lerpf(-1.75, 1.75, n / 14.0)
				kit.ball(Vector3(0.022, 0.016, 0.014), Vector3(sin(a) * 0.168, 0.008 + 0.034 * cos(a), cos(a) * 0.162 - 0.012), Color("f0e8d6"), 7)
		"cap":
			kit.loft([[0.018, 0.146, 0.156, 0], [0.034, 0.158, 0.166, 0], [0.066, 0.178, 0.184, 0.004], [0.10, 0.160, 0.166, 0.004], [0.122, 0.09, 0.095, 0], [0.127, 0.001, 0.001, 0]], 26, top, 0.02)
			kit.loft([[0.016, 0.150, 0.160, 0], [0.030, 0.153, 0.163, 0], [0.044, 0.153, 0.163, 0]], 24, _shade(top, 0.7))
			kit.ball(Vector3.ONE * 0.014, Vector3(0, 0.13, 0), _shade(top, 0.7), 8)
			kit.ball(Vector3(0.12, 0.010, 0.065), Vector3(0, 0.022, 0.158), _shade(top, 0.8), 14)
		"scarf":                                     # tied under the chin
			kit.loft([[-0.12, 0.120, 0.10, -0.045], [-0.05, 0.158, 0.135, -0.03], [0.02, 0.163, 0.158, -0.015], [0.08, 0.140, 0.146, -0.014], [0.115, 0.08, 0.09, -0.016], [0.125, 0.001, 0.001, -0.016]], 26, func(r: int, c: int) -> Color: return trim if r == 2 and c % 3 == 0 else top, 0.012)
			for x in [-1.0, 1.0]:
				kit.tube([Vector3(x * 0.150, -0.03, 0.04), Vector3(x * 0.128, -0.12, 0.075), Vector3(x * 0.055, -0.205, 0.082), Vector3(0, -0.225, 0.078)], [0.020, 0.020, 0.016, 0.012], 7, _shade(top, 0.9), 0.6)
				kit.tube([Vector3(0, -0.222, 0.08), Vector3(x * 0.030, -0.262, 0.098), Vector3(x * 0.042, -0.30, 0.096)], [0.010, 0.017, 0.003], 6, top, 0.5)
		"horns":                                     # a cowl, an iron band, and what grows through it
			var hood := []
			for r in 15:
				var f := r / 14.0
				var up := lerpf(-1.05, PI * 0.5, f)
				var ring := PackedVector3Array()
				for s in 25:
					var open := lerpf(0.98, 0.30, smoothstep(0.45, 1.0, f))
					var a := lerpf(open, TAU - open, s / 24.0)
					var back := maxf(-cos(a), 0.0) * smoothstep(0.3, 1.0, f)
					ring.append(Vector3(cos(up) * sin(a) * 0.166, -0.062 + sin(up) * 0.196 + back * 0.03, cos(up) * cos(a) * 0.172 - 0.006 - back * 0.075))
				hood.append(ring)
			kit.surface(hood, func(r: int, c: int) -> Color: return trim if c in [0, 24] else _shade(top, 0.9 + 0.12 * sin(c * 1.7)), false)
			kit.loft([[0.030, 0.144, 0.156, 0], [0.032, 0.153, 0.166, 0], [0.058, 0.151, 0.164, 0], [0.060, 0.140, 0.152, 0]], 28, Color("3b3a42"))
			kit.ball(Vector3(0.016, 0.021, 0.010), Vector3(0, 0.046, 0.166), Color(1.0, 0.14, 0.10, 0.0), 8)
			for n in 7:
				var a := lerpf(-1.25, 1.25, n / 6.0)
				var tall := 0.055 + 0.045 * cos(a)
				kit.tube([Vector3(sin(a) * 0.150, 0.052, cos(a) * 0.162), Vector3(sin(a) * 0.158, 0.052 + tall, cos(a) * 0.168)], [0.013, 0.001], 5, Color("3b3a42"))
			for x in [-1.0, 1.0]:
				kit.tube([Vector3(x * 0.095, 0.075, 0.03), Vector3(x * 0.175, 0.125, 0.02), Vector3(x * 0.245, 0.215, -0.02), Vector3(x * 0.250, 0.325, -0.07), Vector3(x * 0.195, 0.420, -0.09), Vector3(x * 0.145, 0.465, -0.07)], [0.040, 0.038, 0.032, 0.023, 0.013, 0.001], 11,
					func(r: int, c: int) -> Color: return Color("4a4048") if (r * 3 + c) % 4 < 2 else Color("2a242b"))
		"wizard":                                    # a wide brim and a tall point that has given up halfway
			kit.loft([[0.034, 0.12, 0.125, 0], [0.004, 0.285, 0.285, 0], [0.016, 0.30, 0.30, 0], [0.034, 0.21, 0.21, 0], [0.050, 0.160, 0.168, 0]], 32, top, 0.03)
			kit.loft([[0.048, 0.165, 0.173, 0], [0.066, 0.168, 0.176, 0], [0.098, 0.160, 0.167, 0]], 28, trim)
			kit.box(Vector3(0.060, 0.056, 0.016), Kit.put(Vector3(0, 0.074, 0.176)), Color("d9ae45"), true)
			kit.box(Vector3(0.034, 0.030, 0.018), Kit.put(Vector3(0, 0.074, 0.177)), trim, true)
			var root := kit.base
			kit.skin = func(p: Vector3) -> Array: return _mix("Head", "Hat", smoothstep(1.77, 1.95, p.y))
			kit.base = root
			kit.tube([Vector3(0, 0.090, 0), Vector3(0, 0.17, -0.006), Vector3(0.008, 0.26, -0.028), Vector3(0.024, 0.345, -0.075), Vector3(0.046, 0.395, -0.145), Vector3(0.066, 0.385, -0.215), Vector3(0.076, 0.345, -0.262)], [0.163, 0.134, 0.106, 0.080, 0.053, 0.030, 0.004], 20,
				func(r: int, c: int) -> Color: return _shade(top, 0.94 + 0.07 * sin(c * 1.9 + r * 2.0)))
			kit.ball(Vector3.ONE * 0.020, Vector3(0.077, 0.335, -0.265), Color("d9ae45"), 9)
			for n in 5:                              # stitched stars
				var a := n * 1.26 + 0.4
				var h := 0.13 + 0.035 * (n % 3)
				var r := lerpf(0.150, 0.110, (h - 0.12) / 0.1)
				kit.ball(Vector3(0.011, 0.011, 0.005), Vector3(sin(a) * r, h, cos(a) * r - 0.006), Color("ecd58a"), 5)
	kit.base = Transform3D()

static func _make_body(kit: Kit, look: Dictionary, skin: Color, g: float) -> void:
	var top: Color = look.get("top", Color("a8483a"))
	var low: Color = look.get("low", Color("5a4a3c"))
	var trim: Color = look.get("trim", LINEN)
	var kind: String = look.get("dress", "tunic")
	var girl := kind == "dress"
	var folded := func(colour: Color) -> Callable:
		return func(r: int, c: int) -> Color: return _shade(colour, 0.93 + 0.09 * cos(c * 9.0 * TAU / 36.0) - 0.02 * (r % 2))
	kit.skin = _trunk
	var belly := maxf(g - 1.0, 0.0) * 0.16
	var chest := 0.018 if girl else 0.006
	kit.loft([[0.90, 0.170 * g, 0.138 * g, 0.004 + belly * 0.4], [0.97, 0.155 * g, 0.124 * g, 0.006 + belly * 0.6], [1.04, 0.158 * g, 0.124 * g, 0.006 + belly * 0.5], [1.12, 0.172 * (g + 1.0) * 0.5, 0.130 * (g + 1.0) * 0.5, 0.006 + chest * 0.6 + belly * 0.2],
		[1.20, 0.186, 0.134, 0.004 + chest], [1.265, 0.186, 0.124, -0.002 + chest * 0.4], [1.315, 0.158, 0.104, -0.006], [1.352, 0.114, 0.084, -0.006], [1.385, 0.074, 0.068, -0.004], [1.405, 0.058, 0.058, -0.004]], 28, top, 0.008)
	# a shirt showing at the neck
	kit.loft([[1.36, 0.104, 0.092, 0.004], [1.40, 0.071, 0.070, 0.002], [1.418, 0.074, 0.073, 0.003]], 18, LINEN if look.get("collar", true) else top)
	_short = kind == "tunic"
	kit.skin = _hem
	match kind:
		"dress", "robe":
			var wide := 1.0 if girl else 0.90
			var end := 0.10 if girl else 0.07
			kit.loft([[end + 0.01, 0.30 * wide, 0.27 * wide, 0], [end, 0.335 * wide * g, 0.30 * wide * g, 0], [end + 0.05, 0.332 * wide * g, 0.298 * wide * g, 0]], 36, _shade(trim, 0.9), 0.0, 0.05)
			kit.loft([[end + 0.045, 0.329 * wide * g, 0.295 * wide * g, 0], [0.30, 0.295 * wide * g, 0.262 * wide * g, 0], [0.52, 0.250 * wide * g, 0.218 * wide * g, 0], [0.72, 0.212 * g, 0.182 * g, 0.002], [0.86, 0.182 * g, 0.150 * g, 0.004 + belly * 0.4], [0.955, 0.158 * g, 0.127 * g, 0.006 + belly * 0.5]], 36, folded.call(low if girl else top), 0.006, 0.055)
		_:
			var end: float = 0.62 if kind == "tunic" else 0.40
			kit.loft([[end + 0.01, 0.20 * g, 0.175 * g, 0], [end, 0.232 * g, 0.205 * g, 0], [end + 0.03, 0.230 * g, 0.202 * g, 0]], 36, _shade(trim if kind == "coat" else top, 0.8), 0.0, 0.04)
			kit.loft([[end + 0.028, 0.229 * g, 0.201 * g, 0], [0.74, 0.208 * g, 0.180 * g, 0.002 + belly * 0.3], [0.86, 0.182 * g, 0.150 * g, 0.004 + belly * 0.4], [0.955, 0.158 * g, 0.127 * g, 0.006 + belly * 0.5]], 36, folded.call(top), 0.006, 0.045)
	# the belt, its buckle and the tongue hanging from it
	kit.skin = _trunk
	kit.loft([[0.945, 0.160 * g, 0.130 * g, 0.006 + belly * 0.6], [0.952, 0.168 * g, 0.138 * g, 0.006 + belly * 0.6], [0.988, 0.168 * g, 0.138 * g, 0.006 + belly * 0.6], [0.995, 0.158 * g, 0.128 * g, 0.006 + belly * 0.6]], 28, LEATHER if not look.get("sash", false) else trim)
	var z := 0.146 * g + belly * 0.6
	if not look.get("sash", false):
		for bar in [[Vector3(0.050, 0.010, 0.010), Vector3(0, 0.99, z)], [Vector3(0.050, 0.010, 0.010), Vector3(0, 0.950, z)], [Vector3(0.010, 0.050, 0.010), Vector3(-0.022, 0.97, z)], [Vector3(0.010, 0.050, 0.010), Vector3(0.022, 0.97, z)]]:
			kit.box(bar[0], Kit.put(bar[1]), Color("cba04a"), true)
	if look.has("vest"):                              # open down the front
		var vest: Color = look.vest
		for x in [-1.0, 1.0]:
			var grid := []
			for row in [[0.88, 0.186 * g, 0.156 * g, 0.34], [0.97, 0.170 * g, 0.140 * g, 0.36], [1.08, 0.176 * (g + 1.0) * 0.5, 0.142 * (g + 1.0) * 0.5, 0.40], [1.19, 0.197, 0.146, 0.52], [1.27, 0.196, 0.132, 0.70], [1.335, 0.150, 0.098, 0.90]]:
				var ring := PackedVector3Array()
				for s in 13:
					var a: float = lerpf(row[3], PI, s / 12.0) * x
					ring.append(Vector3(sin(a) * row[1], row[0], cos(a) * row[2] + 0.006 + belly * 0.5))
				if x < 0.0:
					ring.reverse()
				grid.append(ring)
			kit.surface(grid, vest, false)
			for n in 3:
				kit.ball(Vector3(0.008, 0.008, 0.005), Vector3(x * 0.075 * g, 0.93 + n * 0.075, 0.140 * g + belly * 0.5 - n * 0.002), Color("cba04a"), 7)
	elif not look.has("apron") and not girl:              # lacing
		for n in 4:
			var y := 1.17 + n * 0.042
			var front := 0.137 - n * n * 0.0052 + chest
			kit.tube([Vector3(-0.018, y, front), Vector3(0.018, y + 0.024, front - 0.004)], [0.003, 0.003], 5, LINEN)
			kit.tube([Vector3(0.018, y, front), Vector3(-0.018, y + 0.024, front - 0.004)], [0.003, 0.003], 5, LINEN)
	if look.has("apron"):
		var cloth: Color = look.apron
		kit.skin = func(p: Vector3) -> Array: return _hem(p) if p.y < 0.93 else _trunk(p)
		var grid := []
		var wide := 1.0 if girl else 0.8
		for row in [[0.30 if girl else 0.52, 0.31 if girl else 0.24, 0.62], [0.45 if girl else 0.60, 0.278 if girl else 0.226, 0.66], [0.62, 0.240 if girl else 0.220, 0.70], [0.78, 0.212 * g, 0.80], [0.90, 0.176 * g, 0.92], [0.965, 0.154 * g + belly * 0.5, 0.94], [1.06, 0.150 * g + belly * 0.4, 0.62], [1.18, 0.148 + chest, 0.54], [1.27, 0.134 + chest * 0.4, 0.52]]:
			var ring := PackedVector3Array()
			for s in 13:
				var a := lerpf(-row[2], row[2], s / 12.0)
				ring.append(Vector3(sin(a) * row[1] * 1.13, row[0], cos(a) * row[1] + 0.012 + (0.004 * cos(s * 1.9) if row[0] < 0.8 else 0.0)))
			grid.append(ring)
		kit.surface(grid, func(r: int, c: int) -> Color: return _shade(cloth, 0.86 if r == 0 or c == 0 or c == 12 else 0.97 + 0.04 * sin(c * 1.9)), false)
		kit.box(Vector3(0.12, 0.075, 0.01), Kit.put(Vector3(0.05, 0.72, (0.232 if girl else 0.226) * lerpf(1.0, g, 0.6)), Vector3(-0.12, 0.2, 0)), _shade(cloth, 0.9), true)
	if look.has("wart"):
		kit.skin = _one("Head")
		kit.ball(Vector3.ONE * 0.009, HEAD + Vector3(0.062, -0.035, 0.131), _shade(skin, 0.8), 7)
		kit.ball(Vector3.ONE * 0.007, HEAD + Vector3(-0.030, -0.105, 0.108), _shade(skin, 0.8), 7)
		kit.skin = _trunk
	if look.has("hump"):                              # one shoulder higher than the other
		kit.skin = _one("Chest")
		var hump: float = look.hump
		kit.ball(Vector3(0.215, 0.225, 0.19) * hump, Vector3(-0.075, 1.345, -0.125), _shade(top, 1.12), 22, 0.01)
		kit.box(Vector3(0.10, 0.10, 0.01), Kit.put(Vector3(-0.15, 1.522, -0.045), Vector3(-0.75, -0.3, 0.35)), Color("5d7382"), true)

static func _make_arm(kit: Kit, look: Dictionary, skin: Color, side: String, g: float) -> void:
	var x := -1.0 if side == "R" else 1.0
	var top: Color = look.get("sleeve", look.get("top", Color("a8483a")))
	var trim: Color = look.get("trim", LINEN)
	var kind: String = look.get("dress", "tunic")
	var a := Vector3(x * 0.172, 1.315, -0.004)
	var elbow := Vector3(x * 0.205, 1.03, 0)
	var wrist := Vector3(x * 0.21, 0.815, 0.008)
	kit.skin = _arm(side)
	var wide := kind == "robe"
	var rolled: bool = look.get("rolled", false)
	var thick := 1.0 + (g - 1.0) * 0.5
	kit.tube([a + Vector3(-x * 0.050, 0.034, 0), a + Vector3(-x * 0.034, 0.028, 0), a + Vector3(-x * 0.010, 0.008, 0), Vector3(x * 0.176, 1.285, -0.002), Vector3(x * 0.186, 1.23, 0), Vector3(x * 0.200, 1.12, -0.003), elbow + Vector3(0, 0.02, -0.004)], [0.012, 0.036, 0.055 * thick, 0.063 * thick, 0.063 * thick, 0.055 * thick, 0.051 * thick], 16, top)
	var skin_low := skin.lerp(Color("d2543f"), 0.16)
	if rolled:                                        # sleeves pushed up in two turns, forearm bare
		kit.tube([elbow + Vector3(0, 0.050, 0), elbow + Vector3(0, 0.040, 0), elbow + Vector3(0, 0.018, 0), elbow + Vector3(0, 0.008, 0)], [0.052, 0.061, 0.062, 0.054], 20, func(r: int, c: int) -> Color: return _shade(top, 0.80 if r == 3 else 0.94 + 0.05 * (c % 2)))
		kit.tube([elbow + Vector3(0, 0.012, 0), elbow + Vector3(0, 0.004, 0), elbow + Vector3(0, -0.022, 0), elbow + Vector3(0, -0.031, 0), elbow + Vector3(0, -0.028, 0)], [0.054, 0.065, 0.064, 0.057, 0.044], 20, func(r: int, c: int) -> Color: return _shade(top, 0.72 if r > 2 else 0.86 + 0.05 * (c % 2)))
		kit.tube([elbow, elbow + Vector3(x * 0.001, -0.045, 0.003), elbow + Vector3(x * 0.002, -0.10, 0.004), elbow + Vector3(x * 0.004, -0.16, 0.006), wrist + Vector3(0, 0.012, 0)], [0.042, 0.043, 0.039, 0.033, 0.0285], 14, func(r: int, _c: int) -> Color: return skin if r < 3 else skin.lerp(skin_low, 0.5))
		if kind == "dress":                           # beads
			for n in 16:
				var turn := TAU * n / 16.0
				kit.ball(Vector3.ONE * (0.0068 if n % 4 else 0.0085), wrist + Vector3(sin(turn) * 0.0335, 0.020 + cos(turn) * 0.003, cos(turn) * 0.0355), [Color("d9a441"), trim, Color("a8443a"), trim][n % 4], 7)
		else:                                         # a leather wrap, laced on the outside
			kit.tube([wrist + Vector3(0, 0.082, 0), wrist + Vector3(0, 0.080, 0), wrist + Vector3(0, 0.074, 0), wrist + Vector3(0, 0.046, 0), wrist + Vector3(0, 0.018, 0), wrist + Vector3(0, 0.012, 0), wrist + Vector3(0, 0.010, 0)], [0.036, 0.0405, 0.0415, 0.038, 0.0365, 0.0355, 0.029], 20,
				func(r: int, c: int) -> Color: return _shade(LEATHER, 1.45 if r in [1, 5] else 0.92 + 0.10 * absf(sin(c * 2.7 + r))))
			for n in 3:
				for way in [-1.0, 1.0]:
					var y := 0.024 + n * 0.018
					kit.tube([wrist + Vector3(x * 0.0385, y, -0.012 * way), wrist + Vector3(x * 0.0415, y + 0.008, 0), wrist + Vector3(x * 0.0395, y + 0.016, 0.012 * way)], [0.0022, 0.0024, 0.0022], 5, LINEN)
	elif wide:                                        # a wizard's sleeves open like bells
		kit.tube([elbow + Vector3(0, 0.03, 0), elbow + Vector3(0, -0.05, 0), elbow + Vector3(0, -0.13, -0.004), wrist + Vector3(0, 0.030, -0.011)], [0.053, 0.060, 0.078, 0.095], 24, func(_r: int, c: int) -> Color: return _shade(top, 0.95 + 0.07 * cos(c * TAU / 6.0)))
		# an embroidered hem: braid, diamonds, braid
		kit.tube([wrist + Vector3(0, 0.032, -0.011), wrist + Vector3(0, 0.030, -0.011), wrist + Vector3(0, 0.024, -0.011)], [0.093, 0.0985, 0.1000], 32, _shade(trim, 1.05))
		kit.tube([wrist + Vector3(0, 0.024, -0.011), wrist + Vector3(0, 0.014, -0.012), wrist + Vector3(0, 0.004, -0.012)], [0.0985, 0.1015, 0.1030], 32, func(r: int, c: int) -> Color: return trim if (c + r * 2) % 4 == 0 else _shade(top, 0.62))
		kit.tube([wrist + Vector3(0, 0.004, -0.012), wrist + Vector3(0, -0.003, -0.012), wrist + Vector3(0, -0.006, -0.012), wrist + Vector3(0, -0.001, -0.011)], [0.1050, 0.1060, 0.1020, 0.0970], 32, _shade(trim, 1.05))
		kit.tube([wrist + Vector3(0, -0.001, -0.011), wrist + Vector3(0, 0.045, -0.006), wrist + Vector3(0, 0.10, 0)], [0.097, 0.066, 0.040], 24, _shade(top.lerp(trim, 0.16), 0.75))
		kit.tube([elbow, wrist + Vector3(0, 0.05, 0), wrist + Vector3(0, 0.040, 0)], [0.038, 0.035, 0.036], 16, _shade(LINEN, 0.92))
		kit.tube([wrist + Vector3(0, 0.044, 0), wrist + Vector3(0, 0.041, 0), wrist + Vector3(0, 0.014, 0), wrist + Vector3(0, 0.008, 0), wrist + Vector3(0, 0.009, 0)], [0.034, 0.039, 0.0375, 0.034, 0.027], 20, func(r: int, c: int) -> Color: return _shade(LINEN, 0.80 if r == 1 else 0.96 + 0.05 * (c % 2)))
		kit.ball(Vector3(0.004, 0.006, 0.006), wrist + Vector3(x * 0.0385, 0.027, 0.004), Color("d9ae45"), 8)
	else:                                             # the sleeve gathers into a turned-back cuff
		kit.tube([elbow + Vector3(0, 0.03, 0), elbow + Vector3(0, -0.06, 0.002), wrist + Vector3(0, 0.085, 0.002), wrist + Vector3(0, 0.066, 0.001), wrist + Vector3(0, 0.054, 0)], [0.053, 0.050, 0.048, 0.050, 0.040], 20, func(r: int, c: int) -> Color: return _shade(top, 1.0 if r < 2 else 0.90 + 0.10 * (c % 2)))
		kit.tube([wrist + Vector3(0, 0.052, 0), wrist + Vector3(0, 0.057, 0), wrist + Vector3(0, 0.054, 0), wrist + Vector3(0, 0.049, 0)], [0.036, 0.043, 0.0475, 0.0480], 24, _shade(trim, 0.82))
		kit.tube([wrist + Vector3(0, 0.049, 0), wrist + Vector3(0, 0.034, 0), wrist + Vector3(0, 0.018, 0)], [0.0470, 0.0455, 0.0445], 24, func(_r: int, c: int) -> Color: return _shade(trim, 0.94 + 0.09 * (c % 2)))
		kit.tube([wrist + Vector3(0, 0.018, 0), wrist + Vector3(0, 0.012, 0), wrist + Vector3(0, 0.007, 0), wrist + Vector3(0, 0.008, 0), wrist + Vector3(0, 0.030, 0)], [0.0455, 0.0455, 0.0405, 0.0340, 0.0300], 24, func(r: int, _c: int) -> Color: return _shade(trim, 0.82 if r < 3 else 0.5))
		for n in 12:                                  # one row of stitches
			var turn := TAU * n / 12.0
			kit.box(Vector3(0.010, 0.0022, 0.002), Kit.put(wrist + Vector3(sin(turn) * 0.0468, 0.040, cos(turn) * 0.0468), Vector3(0, turn, 0)), _shade(top, 0.75), true)
		for y in [0.024, 0.033]:
			kit.ball(Vector3(0.0035, 0.0045, 0.0045), wrist + Vector3(x * 0.0462, y, -0.006), Color("d0a24c"), 8)
	# wrist and palm are one piece: narrow at the joint, broad over the knuckles
	kit.skin = _arm(side)
	kit.base = Kit.put(Vector3(x * 0.211, 0, 0.010))
	kit.loft([[0.718, 0.007, 0.018, 0.002], [0.724, 0.0165, 0.032, 0.002], [0.738, 0.0215, 0.0375, 0.002], [0.756, 0.0235, 0.0385, 0.002], [0.774, 0.0240, 0.0355, 0.001], [0.790, 0.0242, 0.0315, 0.0], [0.803, 0.0243, 0.0290, -0.001], [0.818, 0.0255, 0.0290, -0.002], [0.845, 0.0280, 0.0310, -0.003], [0.872, 0.0300, 0.0320, -0.003]], 18,
		func(r: int, _c: int) -> Color: return [skin_low, skin_low, skin_low, skin, skin, skin, _shade(skin, 0.90), skin, skin, _shade(skin, 0.8)][r])
	kit.base = Transform3D()
	kit.skin = _one("Hand" + side)
	var palm := Vector3(x * 0.211, 0.765, 0.012)
	for n in 4:
		var from := palm + Vector3(0, -0.026, 0.026 - n * 0.0175)
		var long: float = [0.054, 0.060, 0.056, 0.044][n]
		kit.tube([from, from + Vector3(0, -long * 0.5, 0.002), from + Vector3(-x * 0.010, -long * 0.85, 0.001), from + Vector3(-x * 0.020, -long, 0)], [0.0105, 0.0105, 0.0092, 0.003], 7, skin)
	kit.tube([palm + Vector3(0, 0.018, 0.026), palm + Vector3(-x * 0.008, -0.004, 0.048), palm + Vector3(-x * 0.014, -0.030, 0.056), palm + Vector3(-x * 0.016, -0.042, 0.055)], [0.013, 0.0125, 0.0105, 0.003], 7, skin)

static func _make_leg(kit: Kit, look: Dictionary, side: String) -> void:
	var x := -1.0 if side == "R" else 1.0
	var kind: String = look.get("dress", "tunic")
	var low: Color = look.get("low", Color("5a4a3c")) if kind in ["tunic", "coat"] else _shade(LINEN, 0.75)
	kit.skin = _leg(side)
	kit.tube([Vector3(x * 0.085, 0.95, 0), Vector3(x * 0.092, 0.82, 0), Vector3(x * 0.098, 0.64, 0.002), Vector3(x * 0.1, 0.49, 0.004), Vector3(x * 0.1, 0.36, -0.004), Vector3(x * 0.1, 0.28, -0.004)], [0.070, 0.088, 0.076, 0.064, 0.062, 0.054], 14, low)
	kit.tube([Vector3(x * 0.1, 0.07, -0.012), Vector3(x * 0.1, 0.15, -0.012), Vector3(x * 0.1, 0.27, -0.006), Vector3(x * 0.1, 0.355, -0.004), Vector3(x * 0.1, 0.36, -0.004), Vector3(x * 0.1, 0.34, -0.004)], [0.050, 0.047, 0.062, 0.071, 0.066, 0.056], 14, BOOT)
	kit.tube([Vector3(x * 0.1, 0.325, -0.004), Vector3(x * 0.1, 0.328, -0.004), Vector3(x * 0.1, 0.358, -0.004), Vector3(x * 0.1, 0.361, -0.004)], [0.066, 0.075, 0.077, 0.068], 14, _shade(BOOT, 1.45))
	kit.skin = _one("Foot" + side)
	kit.ball(Vector3(0.050, 0.052, 0.062), Vector3(x * 0.1, 0.056, -0.022), BOOT, 12)
	kit.ball(Vector3(0.053, 0.043, 0.085), Vector3(x * 0.102, 0.046, 0.068), BOOT, 14)
	kit.ball(Vector3(0.055, 0.013, 0.118), Vector3(x * 0.101, 0.012, 0.034), _shade(BOOT, 0.5), 14)

static func _make_extras(kit: Kit, look: Dictionary, g: float) -> void:
	var trim: Color = look.get("trim", LINEN)
	var extra: Array = look.get("extra", [])
	if "mole" in extra:                               # what is left of a wart
		kit.skin = _one("Head")
		kit.ball(Vector3.ONE * 0.0042, HEAD + Vector3(0.056, -0.050, 0.1255), Color("4a2a1e"), 7)
	if "cravat" in extra:
		kit.skin = _trunk
		for n in 3:
			kit.ball(Vector3(0.044 - n * 0.004, 0.024, 0.020), Vector3(0, 1.372 - n * 0.030, 0.092 + n * 0.014), _shade(LINEN, 1.05 - n * 0.03), 12, 0.03)
		kit.ball(Vector3(0.012, 0.014, 0.007), Vector3(0, 1.372, 0.114), Color("4fae6a"), 8)
	if "cape" in extra:                               # thrown back from the shoulders, lined with gold
		var cape: Color = look.get("cape", trim)
		kit.skin = func(p: Vector3) -> Array:
			return _mix("Hips", "Chest", smoothstep(0.75, 1.15, p.y))
		for lining in [false, true]:
			var grid := []
			for row in [[0.30, 0.330, 0.300, 1.62], [0.31, 0.325, 0.295, 1.62], [0.55, 0.292, 0.258, 1.64], [0.80, 0.262, 0.224, 1.68], [1.02, 0.240, 0.192, 1.74], [1.20, 0.236, 0.162, 1.66], [1.29, 0.216, 0.138, 1.46], [1.345, 0.150, 0.108, 1.22], [1.385, 0.092, 0.086, 1.05]]:
				var ring := PackedVector3Array()
				for s in 29:
					var a: float = lerpf(row[3], TAU - row[3], s / 28.0)
					var fold: float = 1.0 + 0.055 * cos(s * 1.55) * clampf((1.2 - row[0]) * 1.4, 0.0, 1.0)
					var thin := 0.004 if lining else 0.0
					ring.append(Vector3(sin(a) * (row[1] * fold - thin), row[0], cos(a) * (row[2] * fold - thin) - 0.004))
				if lining:
					ring.reverse()
				grid.append(ring)
			var tone: Color = trim if lining else cape
			kit.surface(grid, func(r: int, c: int) -> Color: return _shade(trim, 0.95) if r < 2 and not lining else _shade(tone, 0.90 + 0.10 * cos(c * 1.55)), false)
		for x in [-1.0, 1.0]:
			kit.skin = _one("Chest")
			kit.ball(Vector3(0.022, 0.022, 0.012), Vector3(x * 0.088, 1.345, 0.088), Color("d9ae45"), 10)
		kit.tube([Vector3(-0.088, 1.345, 0.096), Vector3(-0.04, 1.322, 0.122), Vector3(0.04, 1.322, 0.122), Vector3(0.088, 1.345, 0.096)], [0.005, 0.006, 0.006, 0.005], 6, Color("d9ae45"))
	if "satchel" in extra:
		kit.skin = _trunk
		kit.tube([Vector3(0.18 * g, 0.93, 0.03), Vector3(0.10, 1.10, 0.150), Vector3(-0.03, 1.25, 0.142), Vector3(-0.115, 1.35, 0.02), Vector3(-0.03, 1.25, -0.132), Vector3(0.10, 1.10, -0.138), Vector3(0.18 * g, 0.93, -0.03)], [0.016, 0.016, 0.016, 0.016, 0.016, 0.016, 0.016], 6, LEATHER, 0.4)
		kit.skin = _one("Hips")
		kit.box(Vector3(0.075, 0.17, 0.21), Kit.put(Vector3(0.235 * g, 0.83, 0), Vector3(0, 0, 0.12)), LEATHER, true)
		kit.box(Vector3(0.085, 0.10, 0.22), Kit.put(Vector3(0.240 * g, 0.875, 0), Vector3(0, 0, 0.12)), _shade(LEATHER, 1.2), true)
		kit.box(Vector3(0.012, 0.03, 0.03), Kit.put(Vector3(0.288 * g, 0.83, 0)), Color("cba04a"), true)
	if "pouch" in extra:
		kit.skin = _one("Hips")
		kit.ball(Vector3(0.045, 0.055, 0.035), Vector3(-0.125 * g, 0.885, 0.115 * g), LEATHER, 10, 0.04)
		kit.ball(Vector3(0.030, 0.012, 0.024), Vector3(-0.125 * g, 0.935, 0.115 * g), _shade(LEATHER, 1.3), 8)
	if "shawl" in extra:
		kit.skin = _trunk
		kit.loft([[1.10, 0.232, 0.176, 0.002], [1.115, 0.240, 0.184, 0.002], [1.21, 0.232, 0.168, 0], [1.30, 0.196, 0.130, -0.004], [1.36, 0.118, 0.096, -0.004], [1.385, 0.088, 0.082, -0.002]], 32, func(r: int, c: int) -> Color: return _shade(look.get("shawl", trim), 0.75 if r < 2 else 0.95 + 0.06 * (c % 2)), 0.012, 0.05)
	if "scarf" in extra:
		kit.skin = _trunk
		var ring := []
		for n in 13:
			var a := TAU * n / 12.0
			ring.append(Vector3(sin(a) * 0.092, 1.372 + cos(a) * -0.012, cos(a) * 0.088))
		kit.tube(ring, [0.029, 0.031, 0.029, 0.031, 0.029, 0.031, 0.029, 0.031, 0.029, 0.031, 0.029, 0.031, 0.029], 8, trim)
		kit.tube([Vector3(0.045, 1.36, 0.10), Vector3(0.060, 1.27, 0.150), Vector3(0.062, 1.16, 0.158), Vector3(0.058, 1.10, 0.158)], [0.026, 0.034, 0.036, 0.034], 8, trim, 0.35)
	if "patches" in extra:
		kit.skin = _hem
		for n in 3:
			var a: float = [0.6, -0.5, 1.4][n]
			var y: float = [0.70, 0.76, 0.80][n]
			var r := remap(y, 0.62, 0.95, 0.225, 0.165) * g
			kit.box(Vector3(0.062, 0.062, 0.008), Kit.put(Vector3(sin(a) * r, y, cos(a) * r * 0.88), Vector3(-0.25, a, 0.2 * n)), [Color("8a6a44"), Color("5d7382"), Color("9a5a44")][n], true)
	if "collar" in extra:                             # stands up behind the head in points
		kit.skin = _trunk
		var grid := []
		for r in 6:
			var f := r / 5.0
			var ring := PackedVector3Array()
			for s in 29:
				var a := lerpf(0.80, TAU - 0.80, s / 28.0)
				var point := absf(fmod(s / 4.0, 1.0) - 0.5) * 2.0
				var tall := (0.20 + 0.10 * maxf(-cos(a), 0.0)) * (0.62 + 0.38 * point)
				ring.append(Vector3(sin(a) * lerpf(0.105, 0.265, f), 1.330 + f * tall, cos(a) * lerpf(0.095, 0.20, f) - 0.012 - 0.03 * f))
			grid.append(ring)
		kit.surface(grid, func(r: int, _c: int) -> Color: return _shade(trim, 0.55 + 0.09 * r), false)
	if "cape" in extra:                               # to the heels, and torn there
		kit.skin = func(p: Vector3) -> Array: return _hem(p) if p.y < 0.93 else _trunk(p)
		var grid := []
		for r in 15:
			var f := r / 14.0
			var ring := PackedVector3Array()
			for s in 33:
				var a := lerpf(1.45, TAU - 1.45, s / 32.0)
				var rag := 0.20 * absf(sin(s * 2.3)) * absf(cos(s * 0.9)) + 0.05
				var y := lerpf(0.06 + rag, 1.345, f)
				var wide := lerpf(0.40, 0.175, pow(f, 0.7)) + 0.018 * sin(s * 1.55) * (1.0 - f)
				ring.append(Vector3(sin(a) * wide * 1.05, y, cos(a) * wide * lerpf(1.0, 0.75, f) - 0.03))
			grid.append(ring)
		kit.surface(grid, func(r: int, c: int) -> Color: return _shade(look.get("hat_colour", Color("3b2650")), 0.75 + 0.03 * r + 0.10 * sin(c * 1.55)), false)
	for side in ["R", "L"]:
		var x := -1.0 if side == "R" else 1.0
		if "pauldrons" in extra:
			kit.skin = _one("Arm" + side)
			for n in 3:
				kit.ball(Vector3(0.088 - n * 0.006, 0.045, 0.092 - n * 0.006), Vector3(x * (0.190 + n * 0.014), 1.335 - n * 0.040, -0.002), _shade(Color("45434f"), 1.1 - n * 0.14), 14)
			for n in 3:
				var way := Vector3(x * (0.55 + n * 0.25), 1.0 - n * 0.35, (n - 1) * 0.35).normalized()
				kit.tube([Vector3(x * 0.200, 1.345, 0) + way * 0.05, Vector3(x * 0.200, 1.345, 0) + way * (0.165 - n * 0.02)], [0.020, 0.001], 7, Color("2b2932"))
		if "claws" in extra:
			kit.skin = _one("Hand" + side)
			for n in 4:
				var long: float = [0.054, 0.060, 0.056, 0.044][n]
				var tip := Vector3(x * 0.191, 0.742 - long, 0.038 - n * 0.0175)
				kit.tube([tip + Vector3(x * 0.004, 0.010, 0), tip + Vector3(-x * 0.002, -0.014, 0.001), tip + Vector3(-x * 0.012, -0.036, 0.003)], [0.0085, 0.0062, 0.0006], 6, Color("1a1518"))
	_make_holds(kit, look.get("holds", ""))

## Something in the hand.
static func _make_holds(kit: Kit, holds: String) -> void:
	match holds:
		"basket":
			kit.skin = _one("ForeL")
			var at := Vector3(0.245, 0.80, 0.03)
			kit.base = Kit.put(at)
			kit.loft([[-0.12, 0.001, 0.001, 0], [-0.12, 0.095, 0.120, 0], [-0.06, 0.120, 0.150, 0], [0.0, 0.132, 0.165, 0], [0.012, 0.138, 0.172, 0], [0.012, 0.120, 0.150, 0], [-0.02, 0.115, 0.145, 0], [-0.02, 0.001, 0.001, 0]], 20, func(r: int, c: int) -> Color: return _shade(Color("a37c45"), 0.8 + 0.28 * ((r + c) % 2)))
			var hoop := []
			for n in 9:
				var a := PI * n / 8.0
				hoop.append(Vector3(0, sin(a) * 0.17, cos(a) * 0.162))
			kit.tube(hoop, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011], 6, Color("7d5a2c"))
			for n in 8:
				kit.ball(Vector3.ONE * 0.042, Vector3(sin(n * 2.4) * 0.065, 0.012, cos(n * 2.4) * 0.095), [Color("b83a2a"), Color("d39a34"), Color("7c9a3c")][n % 3], 8)
			kit.base = Transform3D()
		"stick":
			kit.skin = _one("HandR")
			kit.tube([Vector3(-0.205, 0.80, 0.02), Vector3(-0.200, 0.78, 0.075), Vector3(-0.205, 0.745, 0.06), Vector3(-0.21, 0.5, 0.075), Vector3(-0.214, 0.02, 0.10)], [0.014, 0.017, 0.016, 0.015, 0.011], 8, Color("5d422a"))
		"broom", "hoe":                              # upright in the right hand, through the fist
			kit.skin = _one("HandR")
			kit.tube([Vector3(-0.19, 1.25, 0.06), Vector3(-0.19, 0.7, 0.06), Vector3(-0.19, 0.10, 0.06)], [0.013, 0.015, 0.014], 8, Color("8a6a44"))
			if holds == "broom":
				kit.base = Kit.put(Vector3(-0.19, 0, 0.06))
				kit.loft([[-0.06, 0.105, 0.045, 0], [0.02, 0.095, 0.042, 0], [0.11, 0.050, 0.030, 0], [0.20, 0.018, 0.018, 0]], 16, Color("b8964e"), 0.03, 0.05)
				kit.base = Transform3D()
			else:
				kit.box(Vector3(0.15, 0.012, 0.13), Kit.put(Vector3(-0.19, 0.08, 0.13), Vector3(0.3, 0, 0)), Color("5b5f66"), true)
