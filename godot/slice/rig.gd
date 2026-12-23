extends RefCounted
## Poses a rigged figure from code. A turn is given in the figure's own upright
## axes (his left +x, up +y, forward +z), on top of whatever his parent bone does,
## so "nod" is always a turn about x however the bone itself happens to lie.

var skeleton: Skeleton3D
var ids := {}                    # short bone name -> index
var _now := {}                   # index -> the turn it has now

func _init(root: Node) -> void:
	skeleton = root.find_children("*", "Skeleton3D", true, false)[0]
	for b in skeleton.get_bone_count():
		ids[skeleton.get_bone_name(b).trim_prefix("mixamorig_").trim_prefix("mixamorig:")] = b

func rest(name_: String) -> Transform3D:
	return skeleton.get_bone_global_rest(ids[name_])

static func degrees(x: float, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))

## A turn in upright axes as the bone's own rotation.
func local(b: int, turn: Quaternion) -> Quaternion:
	var parent := skeleton.get_bone_parent(b)
	var above := skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	return above.inverse() * turn * skeleton.get_bone_global_rest(b).basis.get_rotation_quaternion()

func set_turn(name_: String, turn: Quaternion) -> void:
	_now[ids[name_]] = turn
	skeleton.set_bone_pose_rotation(ids[name_], local(ids[name_], turn))

## Eases a bone toward a turn; `quick` is how eagerly (per second).
func ease_turn(name_: String, turn: Quaternion, quick: float, delta: float) -> void:
	var before: Quaternion = _now.get(ids[name_], Quaternion.IDENTITY)
	set_turn(name_, before.slerp(turn, 1.0 - exp(-quick * delta)))

# ---------- hands ----------

## Which way the fingers point and the palm faces, at rest.
func palm(side: String) -> Array:
	var wrist := rest(side + "Hand").origin
	var out := (rest(side + "HandMiddle1").origin - wrist).normalized()
	var across := rest(side + "HandIndex1").origin - rest(side + "HandPinky1").origin
	var face := out.cross(across).normalized()
	return [out, face if face.z > 0.0 else -face]

## 0 is an open hand, 1 a fist.
func curl(side: String, amount: float, spread := 0.0) -> void:
	var p := palm(side)
	var axis: Vector3 = (p[0] as Vector3).cross(p[1]).normalized()
	var fan: Vector3 = p[1]
	var way := 1.0 if side == "Left" else -1.0
	var k := 0
	for finger in ["Index", "Middle", "Ring", "Pinky"]:
		var late := clampf(amount * 1.15 - k * 0.04, 0.0, 1.0)
		var wide := Quaternion(fan, way * spread * [0.22, 0.06, -0.1, -0.26][k])
		set_turn(side + "Hand" + finger + "1", wide * Quaternion(axis, late * 1.25))
		set_turn(side + "Hand" + finger + "2", Quaternion(axis, late * 1.45))
		k += 1
	# the thumb swings from where it lies to rest over the closed fingers
	var root := rest(side + "HandThumb1").origin
	var lies := (rest(side + "HandThumb2").origin - root).normalized()
	var middle := rest(side + "HandMiddle1").origin
	var goal := (middle + (p[1] as Vector3) * middle.distance_to(rest(side + "Hand").origin) * 0.45 - root).normalized()
	var hinge := lies.cross(goal).normalized()
	var swing := lies.angle_to(goal)
	set_turn(side + "HandThumb1", Quaternion(hinge, swing * (amount * 1.1 - spread * 0.2)))
	set_turn(side + "HandThumb2", Quaternion(hinge, amount * 0.7))
