extends Node3D
## The sleeping giant: stone regions cut from the Meshy model, the moss coat over
## them, and how his hands, arms and legs turn. Moss state is kept per surface
## point, in each region's own space, so it stays put whatever pose he is in.

const Stands := preload("res://slice/stands.gd")
const Growth := preload("res://slice/infestation.gd")
const MapView := preload("res://slice/map.gd")
const Beat := preload("res://slice/beat.gd")

const SHELLS := 8
const UNIT_AREA := 0.25          # square metres of coat in one "moss"
const BUCKET := 1.5
const WIDTH := 256
const FROM := Vector2(-70, -90)  # footprint, for the ground shading
const TO := Vector2(70, 90)
const CELLS := Vector2i(281, 361)

const GIANT_AREAS := [
	{"name": "Right hand", "parts": ["hand_r"], "turns": "hand_r"},
	{"name": "Left hand", "parts": ["hand_l"], "turns": "hand_l"},
	{"name": "Right arm", "parts": ["forearm_r", "upperarm_r"], "turns": "forearm_r"},
	{"name": "Left arm", "parts": ["forearm_l", "upperarm_l"], "turns": "forearm_l"},
	{"name": "Right leg", "parts": ["leg_r", "foot_r"], "turns": "leg_r"},
	{"name": "Left leg", "parts": ["leg_l", "foot_l"], "turns": "leg_l"},
	{"name": "Chest and back", "parts": ["torso"], "turns": "sit"},
	{"name": "Head", "parts": ["head"], "turns": ""},
]
const SIT := deg_to_rad(75.0)   # how far he sits up to show his back
## How each hand beds down into the earth, before and after it turns: rolled toward the
## thumb and tipped down at the fingers, in degrees, and sunk so many metres, so
## that nobody gets in underneath.
const BEDDED := [Vector3(4, -5, 0.8), Vector3(16, -8, 2.2)]
const HIPS := Vector3(0, 6.5, -13)
const NECK := Vector3(0, 10, 38)

var AREAS: Array = GIANT_AREAS
var HEAD := 7
var _upper := {}                 # "body", "head", "arm_r", "arm_l": what sits up
var _seats := {}                 # arm side -> [shoulder, hand] at rest
var _nod := 0.0                  # a passing lift of the head
var _sat := 0.0
var _heave := 0.0                # his chest rising with an effort, in radians
var _shrug := {"r": 0.0, "l": 0.0}   # a shoulder lifting the whole of its arm
var changes := 0                 # counts every point laid bare
var _clock := 0.0                # for trembling; it never leaps, even after a slow frame
var _lean := 0.0                 # once awake: how far he bends forward over the town
var _reach := {}                 # arm side -> {"to": where his hand goes, "much": 0..1, "twist": radians}

var parts := {}                  # name -> Dictionary
var total: Array = []            # per area: [coat area on side 0, on side 1]
var left: Array = []
var turns: Array = []            # per area: how often it has turned
var joints := {}
var _foot := PackedFloat32Array()
## The boxes that places on these pieces are given in. They grew or shrank when the
## inside of the forearm was given back to the arm; the places stay where they were.
const FRAMES := {
	"torso": [Vector3(-35.062, -3.863, -13.471), Vector3(69.301, 28.748, 53.006)],
	"forearm_r": [Vector3(-4.430, -10.432, -22.258), Vector3(19.606, 19.704, 24.706)],
	"forearm_l": [Vector3(-14.922, -10.423, -22.424), Vector3(19.252, 19.677, 24.822)],
}

var _rings := {}                 # joint -> {centre, normal}: where the pieces meet
var _sprig: ArrayMesh
var _rock: ShaderMaterial
var _noise := FastNoiseLite.new()
var _wet: Array = []             # places lately cleaned: where, and how wet
var _lift := 0.0                 # of his chest, while he breathes in

func _ready() -> void:
	_load_info()
	_sprig = _make_sprig()
	_noise.seed = 7
	_noise.frequency = 0.085
	_rock = ShaderMaterial.new()
	_rock.shader = load("res://slice/rock.gdshader")
	_rock.set_shader_parameter("stone", load("res://assets/giant/stone.jpg"))
	_foot.resize(CELLS.x * CELLS.y)
	_foot.fill(-1.0)
	for a in AREAS.size():
		total.append([0.0, 0.0])
		turns.append(0)
		for label in AREAS[a].parts:
			_add_part(label, a)
	left = total.duplicate(true)
	for part: Dictionary in parts.values():
		if part.has("knuckle"):
			_coat_knuckle(part)
	_build_upper()
	_close_gaps()

# ---------- what kind of guardian this is ----------

func title() -> String:
	return "The Forest Guardian"

## How hard the curse grips each area: the further into the job, the harder.
## How hard the moss holds on once so many whole parts are clean, whichever they are, so that
## you can take him in any order: the less the curse has left of him, the harder it grips.
## From tools/balance.py, to keep pace with the tools that open.
const GRIP := [1.0, 6.5, 15.6, 42.2, 42.2, 68.6, 113.0, 184.0]
## Pixies carry no runes: they are helped along, to stay as good beside you as ever.
const PIXIE_EASE := [1.4, 1.7, 2.5, 3.6, 3.8, 4.6, 8.5, 11.7]
var freed := 0                      # whole parts clean; the game keeps it up to date

const LOOSE_FIRST := 1.5

func hardness() -> float:
	return GRIP[mini(freed, GRIP.size() - 1)]

func pixie_ease() -> float:
	return PIXIE_EASE[mini(freed, PIXIE_EASE.size() - 1)]

func _load_info() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/giant.json"))
	for key in ["wrist", "elbow"]:
		var at: Array = info.joints_right[key]
		joints[key + "_r"] = Vector3(at[0], at[1], at[2])
		joints[key + "_l"] = Vector3(-at[0], at[1], at[2])
	for key: String in info.rings:
		var c: Array = info.rings[key].centre
		var n: Array = info.rings[key].normal
		_rings[key] = {"centre": Vector3(c[0], c[1], c[2]), "normal": Vector3(n[0], n[1], n[2])}
## Where things stand in this valley.
func places() -> Dictionary:
	return {"stands": Stands.toward([Vector3(43, 0, -34), Vector3(66, 0, 4), Vector3(34, 0, 60), Vector3(-6, 0, 86), Vector3(-32, 0, 60), Vector3(-66, 0, 6), Vector3(-46, 0, -36), Vector3(12, 0, -93)],
		[Vector3.ZERO, Vector3(40, 0, 0), Vector3(10, 0, 52), Vector3(-2, 0, 60), Vector3(-8, 0, 52), Vector3(-40, 0, 2), Vector3(-20, 0, -40), Vector3(4, 0, -70)]), "start": Vector3(55, 0.1, -39), "wizard": Vector3(48.5, 0, -34), "cauldrons": [
		Vector3(63, 0, -17), Vector3(32, 0, -18), Vector3(-63, 0, -17), Vector3(-32, 0, -18),
		Vector3(56, 0, 22), Vector3(-56, 0, 22), Vector3(46, 0, 48), Vector3(-46, 0, 48),
		Vector3(36, 0, -48), Vector3(-36, 0, -48), Vector3(0, 0, -84),
		Vector3(27, 0, -6), Vector3(-27, 0, -6), Vector3(21, 0, 12), Vector3(-21, 0, 12)]}  # the last four stand between arm and body

## Where a point of a piece ends up once it has moved, or nothing if it never does.
func _turned(label: String, part: Dictionary, at: Vector3, n: Vector3) -> Array:
	if label == "torso":
		var up := _about(HIPS, Basis(Vector3.RIGHT, -SIT))
		return [up * at, up.basis * n]
	if part.rig.is_empty() or not part.rig.roll:
		return []
	var flip: Basis = _bed(part, 1.0) * part.droop[0] * Basis(part.rig.axis, PI)
	return [flip * (at - part.origin) + part.origin + _sunk(part, 1.0), flip * n]

func _plan(label: String) -> Dictionary:
	return Growth.LAYOUT.get(label, {})

## Areas that must be restored before this one can move.
func turn_requires(a: int) -> Array:
	return [0, 1, 2, 3] if AREAS[a].turns == "sit" else []

## How a part lies: his hands show their palms or their backs, his limbs lie face up or
## face down, and his body shows chest or back.
func lies(a: int, side: int) -> String:
	var label: String = AREAS[a].turns
	if label == "" or label == "sit":
		return ""
	return ["palm up", "palm down"][side] if label.begins_with("hand") else ["face up", "face down"][side]

## The name of a part and the side of it you can work on now.
func full_name(a: int) -> String:
	if AREAS[a].turns == "sit":
		return ["Chest", "Back"][settled_side(a)]
	var how := lies(a, settled_side(a))
	return AREAS[a].name if how == "" or not can_turn(a) else "%s, %s" % [AREAS[a].name, how]

## What the wizard offers, says, and what you are told afterwards.
func turn_words(a: int) -> Array:
	if AREAS[a].turns == "sit":
		if settled_side(a) == 1:
			return ["Ask the wizard to lay him down", "Wizard: \"Lie back again, old friend. Rest...\"", "He lies down again."]
		return ["Ask the wizard to sit him up", "Wizard: \"Rise a little, old friend, and let us reach your back...\"",
			"He sits, fast asleep. His whole back is yours to clean!"]
	var what: String = AREAS[a].name.to_lower()
	var now := lies(a, 1 - settled_side(a))
	return ["Ask the wizard to turn his %s %s" % [what, now], "Wizard: \"Old friend, hear me in your dream. Turn your %s...\"" % what,
		"His %s lies %s now." % [what, now] + ("" if clean_share(a, 1 - settled_side(a)) >= 0.995 else " There is moss to clean!")]

## Where to stand to watch an area move.
func watch_spot(a: int) -> Vector3:
	if AREAS[a].turns == "sit":
		return Vector3(95, 0.1, -12)             # far enough back to see all of him rise
	var middle := centre(a)
	if AREAS[a].turns.begins_with("forearm"):    # long, and it swings toward you
		return Vector3(middle.x + 44.0 * signf(middle.x), 0.1, middle.z - 26.0)
	return Vector3(middle.x + (30.0 if middle.x >= 0.0 else -30.0), 0.1, middle.z - 18.0)

## The middle of each socket, in under the brow.
func eyes() -> Array:
	var head: Dictionary = parts.head
	var out: Array = []
	for x: float in [-3.3, 3.7]:         # his nose leans a little to one side
		var sum := Vector3.ZERO
		var n := 0
		for v: Vector3 in head.vertices:
			if absf(v.x - x) < 1.1 and absf(v.z - 54.0) < 0.9 and v.y > 8.0:
				sum += v
				n += 1
		out.append(head.node.global_transform * (sum / maxf(n, 1.0) + Vector3(0, 0.15, 0)))
	return out

## The size of an opening eye. He lies on his back, so his lids part along z.
func eye_shape(open: float) -> Vector3:
	return Vector3(1.6, 0.3, lerpf(0.02, 0.9, open))

func wake_pose(f: float) -> void:                # sitting up, he looks out over the town
	nod(lerpf(0.16, 0.07, _sat) * smoothstep(0.0, 1.0, f))

func ending_views() -> Array:
	var face: Vector3 = centre(HEAD)
	return [face + Vector3(14, 16, -46), face + Vector3(0, 2, 0), Vector3(140, 90, -130), Vector3(0, 30, 10)]

# ---------- building ----------

## How a piece moves, or an empty dictionary if it lies still. Every part rolls
## about the middle of the joint it is attached by, so the joint stays closed.
## `base` is where the limb swings up from, `roll` whether this piece spins.
func _rig(label: String) -> Dictionary:
	var side := label.right(1)
	if label.begins_with("hand") or label.begins_with("forearm"):
		var elbow: Vector3 = _rings["elbow_" + side].centre
		var wrist: Vector3 = _rings["wrist_" + side].centre
		var along := (wrist - elbow).normalized()
		if label.begins_with("forearm"):
			# down the middle of the arm, through both its joints
			return {"base": elbow, "pivot": elbow, "axis": along, "rise": 0.4, "roll": true}
		# square to the wrist, pointing out toward the fingers
		var out: Vector3 = _rings["wrist_" + side].normal
		return {"base": elbow, "pivot": wrist, "axis": out * signf(out.dot(along)), "rise": 0.4, "roll": true}
	if label.begins_with("leg") or label.begins_with("foot"):
		var hip: Vector3 = _rings["hip_" + side].centre
		var ankle: Vector3 = _rings["ankle_" + side].centre
		# the foot is lifted with its leg but never spins
		return {"base": hip, "pivot": hip if label.begins_with("leg") else ankle, "axis": (ankle - hip).normalized(),
			"rise": 0.14, "roll": label.begins_with("leg")}
	return {}

## A hand's fingers lie lower than its wrist, so once rolled over they would hang
## in the air. The wrist relaxes by this turn to lay them back on the ground.
func _droop(label: String, axis: Vector3, vertices: PackedVector3Array) -> Array:
	var bend := axis.cross(Vector3.UP).normalized()
	if not label.begins_with("hand"):
		return [Basis.IDENTITY, bend, 0.0]
	var middle := Vector3.ZERO
	for v in vertices:
		middle += v
	middle /= vertices.size()
	var turned := Basis(axis, PI) * middle
	var along := middle.dot(bend.cross(Vector3.UP))  # how far out from the wrist, level with the ground
	var out := turned.dot(bend.cross(Vector3.UP))
	var angle := atan2(middle.y, absf(along)) - atan2(turned.y, absf(out))
	# tipping up about `bend` raises whatever lies toward bend x up
	angle *= -signf(out)
	return [Basis(bend, angle), bend, angle]

static func _tilt(f: float) -> Vector3:
	return (BEDDED[0] as Vector3).lerp(BEDDED[1], smoothstep(0.0, 1.0, f))

func _sunk(part: Dictionary, f: float) -> Vector3:
	return Vector3(0, -_tilt(f).z, 0) if part.name.begins_with("hand") else Vector3.ZERO

## How a hand is tilted to lie in the ground; `f` as in pose().
func _bed(part: Dictionary, f: float) -> Basis:
	if not part.name.begins_with("hand"):
		return Basis.IDENTITY
	var out := Vector3(part.rig.axis.x, 0, part.rig.axis.z).normalized()
	var tilt := _tilt(f)
	var way := 1.0 if part.name.ends_with("r") else -1.0
	return Basis(out.cross(Vector3.UP), deg_to_rad(tilt.y)) * Basis(out, deg_to_rad(tilt.x) * way)

## His arm is cut from one stone along flat planes. Seen from above
## that is a clean seam, but once one of them has rolled over, whatever is wider
## than the other sticks out as a torn ledge. So both ends of a joint are worn
## round, down to the boulder between them, and look the same whichever way up they lie.
## Points only move: their number and order stay, so every save still fits.
const WORN := 5.0                 # how far up a piece it reaches, in metres
const JOINTS := {"wrist": {"across": 5.6, "of": ["hand", "forearm"], "ball": Vector3(6.4, 6.0, 4.4)},      # ball: across, up, along the arm
	"elbow": {"across": 6.2, "of": ["forearm", "upperarm", "torso"], "ball": Vector3(6.9, 6.7, 4.6)},
	"ankle": {"across": 8.4, "of": ["leg", "foot"], "ball": Vector3(8.9, 8.9, 5.0), "free": 14.0},
	"hip": {"across": 9.6, "of": ["leg", "torso"], "ball": Vector3(10.0, 9.6, 5.4), "free": 15.0}}
const TURNS_ON := {"hand": "wrist", "forearm": "elbow", "leg": "hip", "foot": "ankle"}

static func _joint_of(part: Dictionary) -> Dictionary:
	return JOINTS[TURNS_ON[part.name.get_slice("_", 0)]]

func _round_ends(label: String, vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, data: PackedColorArray) -> void:
	if _rings.is_empty():
		return
	for joint: String in JOINTS:
		if label.get_slice("_", 0) in JOINTS[joint].of:
			for side in ["r", "l"]:
				if label == "torso" or label.ends_with(side):
					_round_end(_rings[joint + "_" + side], JOINTS[joint].across, vertices, normals, indices, data, JOINTS[joint].get("free", 11.0))

func _round_end(ring: Dictionary, across: float, vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, data: PackedColorArray, free: float) -> void:
	var middle := Vector3.ZERO
	for v in vertices:
		middle += v
	var into: Vector3 = ring.normal * signf((middle / vertices.size() - ring.centre).dot(ring.normal))
	var moved := {}
	for i in vertices.size():
		var off: Vector3 = vertices[i] - ring.centre
		var deep := maxf(off.dot(into), 0.0)
		if deep >= WORN or off.length() > free + 5.0:
			continue
		var side := off - into * off.dot(into)
		var wide := side.length()
		if wide > across:
			# full strength at the cut, none further up, and none off to the side where it joins the body
			var worn := pow(1.0 - deep / WORN, 2.0) * (1.0 - smoothstep(free, free + 4.0, wide))
			vertices[i] += side / wide * ((across - wide) * worn + _noise.get_noise_3dv(vertices[i] * 6.0) * 0.5 * worn * minf(deep, 1.0))
			moved[i] = true
	# smooth light over the new shape: points in one place share a normal
	var sums := {}
	for t in range(0, indices.size(), 3):
		var a := indices[t]
		var b := indices[t + 1]
		var c := indices[t + 2]
		if data[a].r > 0.5 or not (moved.has(a) or moved.has(b) or moved.has(c)):
			continue
		var face := (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a])
		for v: int in [a, b, c]:
			var key := Vector3i((vertices[v] * 200.0).round())
			sums[key] = sums.get(key, Vector3.ZERO) + face
	for i: int in moved:
		var sum: Vector3 = sums.get(Vector3i((vertices[i] * 200.0).round()), Vector3.ZERO)
		if data[i].r < 0.5 and sum.length() > 0.0001:
			normals[i] = sum.normalized()

## The boulder his wrist or elbow turns on. It sits in the seam between two pieces,
## so however they settle there is stone behind the gap and not daylight.
func _add_knuckle(part: Dictionary) -> void:
	var node := _boulder(_joint_of(part).ball)
	node.basis = Basis.looking_at(part.rig.axis)
	node.position = part.rig.pivot - part.rig.base + _sunk(part, 0.0) * 0.5
	part.lifter.add_child(node)
	node.create_trimesh_collision()
	(node.get_child(0) as StaticBody3D).collision_layer = 2
	part.knuckle = node

func _boulder(size: Vector3) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radial_segments = 32
	ball.rings = 16
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tint := PackedColorArray()
	for i in points.size():
		normals[i] = (normals[i] / size).normalized()
		points[i] = points[i].normalized() * size
		tint.append(Color(0, 0.3, 0))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tint
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plain := Image.create(1, 1, false, Image.FORMAT_RGB8)
	plain.fill(Color(0.62, 0.62, 0.62))
	var rock := ShaderMaterial.new()
	rock.shader = _rock.shader
	rock.set_shader_parameter("stone", ImageTexture.create_from_image(plain))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = rock
	return node

## The boulders are mossed over like the rest of him. Nobody has to clean them:
## each point of one goes bare with the nearest points of the two pieces it joins.
func _coat_knuckle(part: Dictionary) -> void:
	var node: MeshInstance3D = part.knuckle
	var joint: Dictionary = _joint_of(part)
	var of: Array = joint.of.map(func(o: String) -> String: return o if o == "torso" else o + "_" + part.name.right(1))
	_coat_ball(part, node, Transform3D(Basis.IDENTITY, part.rig.base) * node.transform, joint.ball, of, part.rig.axis)

## Closes the slot at his groin, where two thin blades of stone stood apart. It is a
## stone like those in his joints; the moss shut in behind it goes with what covers it.
const GROIN := Vector3(0.0, 6.0, -13.2)
const GROIN_SIZE := Vector3(8.0, 8.2, 4.9)

func _add_groin() -> void:
	var part: Dictionary = parts.torso
	var node := _boulder(GROIN_SIZE)
	node.position = GROIN - part.origin
	part.node.add_child(node)
	node.create_trimesh_collision()
	(node.get_child(0) as StaticBody3D).collision_layer = 2
	part.knuckle = node
	_coat_ball(part, node, Transform3D(Basis.IDENTITY, GROIN), GROIN_SIZE, ["torso"], Vector3.ZERO)
	part.shut_in = []                            # [point, the nearest one in the open]
	var open_ := PackedInt32Array()
	var inside := PackedInt32Array()
	for i in part.vertices.size():
		var off: Vector3 = (part.vertices[i] + part.origin - GROIN) / GROIN_SIZE
		if part.has[i] and off.length() < 0.97:
			inside.append(i)
		elif part.has[i] and off.length() < 1.6:
			open_.append(i)
	for i in inside:
		var best := -1
		for o in open_:
			if part.side[o] == part.side[i] and (best < 0 or part.vertices[o].distance_squared_to(part.vertices[i]) < part.vertices[best].distance_squared_to(part.vertices[i])):
				best = o
		if best >= 0:
			part.shut_in.append(Vector2i(i, best))

func _coat_ball(part: Dictionary, node: MeshInstance3D, to_world: Transform3D, size: Vector3, of: Array, axis: Vector3) -> void:
	var middle := to_world.origin
	var close: float = maxf(81.0, pow(size.x + 2.6, 2.0))
	var ball := SphereMesh.new()
	ball.radial_segments = 20
	ball.rings = 11
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var lookup := PackedVector2Array()
	var coat := PackedVector2Array()
	for i in points.size():
		var way := points[i].normalized()
		points[i] = way * size
		normals[i] = (way / size).normalized()
		lookup.append(Vector2(i, 0))
		coat.append(Vector2(0.3, 0.0))
	part.over = []                               # [piece, for each point the vertex of that piece nearest to it]
	for label: String in of:
		var piece: Dictionary = parts[label]
		var near := PackedInt32Array()
		for i in piece.vertices.size():
			var off: Vector3 = piece.vertices[i] + piece.origin - middle
			if i % 2 == 0 and piece.share[i] > 0.0 and off.length_squared() < close and absf(off.dot(axis)) < 3.0 and piece.coat[i].x > 0.0:
				near.append(i)
		if near.is_empty():
			continue
		var nearest := PackedInt32Array()
		var gaps := PackedFloat32Array()
		for p in points:
			var at: Vector3 = to_world * p - piece.origin
			var best := -1
			var gap := INF
			for i in near:
				var d: float = piece.vertices[i].distance_squared_to(at)
				if d < gap:
					gap = d
					best = i
			nearest.append(best)
			gaps.append(gap)
		part.over.append([label, nearest, gaps])
	var shell := []
	shell.resize(Mesh.ARRAY_MAX)
	shell[Mesh.ARRAY_VERTEX] = points
	shell[Mesh.ARRAY_NORMAL] = normals
	shell[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	shell[Mesh.ARRAY_TEX_UV] = lookup
	shell[Mesh.ARRAY_TEX_UV2] = coat
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shell)
	part.ball_image = Image.create_empty(points.size(), 1, false, Image.FORMAT_R8)
	part.ball_mask = ImageTexture.create_from_image(part.ball_image)
	part.ball_shells = []
	for s in SHELLS:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/shell.gdshader")
		mat.set_shader_parameter("mask", part.ball_mask)
		mat.set_shader_parameter("layer", float(s) / (SHELLS - 1))
		mat.render_priority = SHELLS - 1 - s     # the outermost first: what it hides is never painted
		var coat_node := MeshInstance3D.new()
		coat_node.mesh = mesh
		coat_node.material_override = mat
		coat_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		coat_node.layers = 2
		node.add_child(coat_node)
		part.ball_shells.append(coat_node)
	var flat := _map_paint(mesh, part.ball_mask)
	node.add_child(flat)
	part.ball_shells.append(flat)
	_shade_knuckle(part)

func _shade_knuckle(part: Dictionary) -> void:
	for n in part.ball_image.get_width():
		var best: Array = part.over[0]           # whichever piece lies closest here
		for o: Array in part.over:
			if o[2][n] <= best[2][n]:
				best = o
		var mossy: bool = parts[best[0]].has[best[1][n]] == 1
		part.ball_image.set_pixel(n, 0, Color(1.0 if mossy else 0.0, 0, 0))
	part.ball_mask.update(part.ball_image)

func _add_part(label: String, area_index: int) -> void:
	var arrays := _mesh_arrays(label)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var data: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var count := vertices.size()
	_round_ends(label, vertices, normals, indices, data)
	var ids := PackedInt32Array()  # which source point each vertex is; -1 on cut faces
	for tag: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
		ids.append(roundi(tag.x) + roundi(tag.y) * 256 - 1)
	var coat := PackedVector2Array()
	for c in data:
		coat.append(Vector2(c.b, c.a))  # thickness, cursed

	var part := {"name": label, "area_index": area_index, "has": PackedByteArray(), "side": PackedByteArray(),
		"buckets": {}, "dirty": false, "sprigs": {}, "origin": Vector3.ZERO, "rig": _rig(label)}
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var node := Node3D.new()
	if part.rig.is_empty():
		add_child(node)
	else:
		# lifter (swings the limb up) > roll (spins about the joint)
		var rig: Dictionary = part.rig
		part.origin = rig.pivot
		part.lifter = Node3D.new()
		part.lifter.position = rig.base
		add_child(part.lifter)
		part.roll = Node3D.new()
		part.roll.position = rig.pivot - rig.base
		part.lifter.add_child(part.roll)
		part.roll.add_child(node)
		for i in count:
			vertices[i] -= part.origin
		part.droop = _droop(label, rig.axis, vertices)
		part.lain = _bed(part, 0.0)
		part.roll.basis = part.lain
		part.roll.position += _sunk(part, 0.0)
		if label.get_slice("_", 0) in TURNS_ON:
			_add_knuckle(part)
		arrays[Mesh.ARRAY_VERTEX] = vertices
	part.node = node

	var stone := ArrayMesh.new()
	stone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = stone
	body_mesh.material_override = _rock
	if label.begins_with("hand"):                    # its own, so it can move its fingers
		part.stone = _rock.duplicate()
		body_mesh.material_override = part.stone
	node.add_child(body_mesh)

	var faces := PackedVector3Array()
	var low := Vector3.ONE * INF
	var high := -low
	for i in indices:
		faces.append(vertices[i])
		low = low.min(vertices[i])
		high = high.max(vertices[i])
	part.box = AABB(low, high - low)
	part.frame = AABB(FRAMES[label][0], FRAMES[label][1]) if FRAMES.has(label) and not _rings.is_empty() else part.box
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(faces)
	concave.backface_collision = true                # solid from both sides: nobody drops through into him
	shape.shape = concave
	body.collision_layer = 2
	body.add_child(shape)
	node.add_child(body)

	# how much surface each point stands for
	var share := PackedFloat32Array()
	share.resize(count)
	for t in range(0, indices.size(), 3):
		var a := vertices[indices[t]]
		var piece := (vertices[indices[t + 1]] - a).cross(vertices[indices[t + 2]] - a).length() / 6.0
		for k in 3:
			share[indices[t + k]] += piece

	part.vertices = vertices
	if part.has("stone"):
		_plan_fingers(part)
	part.normals = normals
	part.share = share
	part.coat = coat
	part.ids = ids
	part.has.resize(count)
	part.side.resize(count)
	var pixels := PackedByteArray()
	pixels.resize(WIDTH * ceili(count / float(WIDTH)))
	var kind := PackedByteArray()
	kind.resize(count)
	var health := PackedFloat32Array()
	health.resize(count)
	health.fill(1.0)
	var plan := _plan(label)
	if not plan.is_empty():
		for i in count:
			kind[i] = Growth.kind_at(vertices[i] + part.origin, data[i].g, plan, _rings, _noise)
	part.kind = kind
	part.health = health
	var bed := _bed(part, 0.0)
	for i in count:
		var at: Vector3 = bed * vertices[i] + part.origin + _sunk(part, 0.0)
		var n := bed * normals[i]
		_stamp(at)
		# no moss on the cut faces, or deep in the earth on stone that never turns up
		var turned := _turned(label, part, vertices[i] + part.origin, normals[i])
		var turns_over := not turned.is_empty()
		if data[i].r > 0.5 or (at.y < -1.0 and not turns_over):
			continue
		# count it on the side where it can actually be reached
		var first := reachable(at, n)
		var second := false
		var over_n := Vector3.DOWN
		if turns_over:
			over_n = turned[1]
			second = reachable(turned[0], over_n)
		if not first and not second:
			continue
		var side := 0 if first and (label == "torso" or not second or n.y >= over_n.y) else 1
		part.has[i] = 1
		pixels[i] = 255
		part.side[i] = side
		total[area_index][side] += share[i]
		var cell := Vector3i((vertices[i] / BUCKET).floor())
		if not part.buckets.has(cell):
			part.buckets[cell] = PackedInt32Array()
		part.buckets[cell].append(i)
	part.image = Image.create_from_data(WIDTH, pixels.size() / WIDTH, false, Image.FORMAT_R8, pixels)
	part.texture = ImageTexture.create_from_image(part.image)
	part.pixels = pixels
	_add_coat(part, arrays)
	_add_sprigs(part, data)
	parts[label] = part

## The same surface again, several times, each a little further out.
func _coat_mesh(part: Dictionary) -> ArrayMesh:
	var arrays: Array = part.arrays
	var shell := []
	shell.resize(Mesh.ARRAY_MAX)
	shell[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	shell[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	shell[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var lookup := PackedVector2Array()
	for i in part.vertices.size():
		# the growth kind rides above the row number
		lookup.append(Vector2(i % WIDTH, i / WIDTH + 1000 * part.kind[i]))
	shell[Mesh.ARRAY_TEX_UV] = lookup
	shell[Mesh.ARRAY_TEX_UV2] = part.coat
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shell)
	return mesh

func _add_coat(part: Dictionary, arrays: Array) -> void:
	part.arrays = arrays
	part.shells = []
	var mesh := _coat_mesh(part)
	for s in SHELLS:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/shell.gdshader")
		mat.set_shader_parameter("mask", part.texture)
		mat.set_shader_parameter("layer", float(s) / (SHELLS - 1))
		mat.render_priority = SHELLS - 1 - s     # the outermost first: what it hides is never painted
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = 2  # the map leaves the moss out and paints its own
		part.node.add_child(node)
		part.shells.append(node)
	var flat := _map_paint(mesh, part.texture)
	part.node.add_child(flat)
	part.shells.append(flat)

## What only the map sees: red where moss grows, green where it is gone.
func _map_paint(mesh: Mesh, mask: Texture2D) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://slice/mapcoat.gdshader")
	paint.set_shader_parameter("mask", mask)
	var flat := MeshInstance3D.new()
	flat.mesh = mesh
	flat.material_override = paint
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flat.layers = MapView.PAINT
	return flat

func _mesh_arrays(label: String) -> Array:
	var scene: Node = load("res://assets/giant/%s.glb" % label).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := source.mesh.surface_get_arrays(0)
	scene.free()
	return arrays

## Little leaves and shoots standing out of the coat.
func _make_sprig() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for n in 7:
		var angle := rng.randf() * TAU
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x) * 0.028
		var root := out * rng.randf() * 0.07
		var mid := root + out * 0.07 + Vector3.UP * rng.randf_range(0.09, 0.2)
		var tip := mid + out * 0.08 + Vector3.UP * rng.randf_range(0.0, 0.07)
		for corner in [[root, 0.5], [mid - side, 1.0], [mid + side, 1.0], [mid - side, 1.0], [tip, 1.5], [mid + side, 1.0]]:
			st.set_color(Color.WHITE * float(corner[1]))
			st.set_normal((Vector3.UP * 2.0 + out).normalized())
			st.add_vertex(corner[0])
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mesh.surface_set_material(0, mat)
	return mesh

func _add_sprigs(part: Dictionary, data: PackedColorArray) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(part.name)
	var chosen: Array[int] = []
	for i in part.vertices.size():
		# thicker in crevices, sparse on open stone
		if part.has[i] and part.kind[i] < Growth.HARD and rng.randf() < 0.1 + data[i].g * 0.25:
			chosen.append(i)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _sprig
	mm.instance_count = chosen.size()
	for slot in chosen.size():
		var i := chosen[slot]
		var n: Vector3 = part.normals[i]
		var up := Basis(Quaternion(Vector3.UP, n.normalized())) if n.dot(Vector3.UP) > -0.99 else Basis(Vector3.RIGHT, PI)
		var at: Vector3 = part.vertices[i] + n * (part.coat[i].x * 0.6)
		mm.set_instance_transform(slot, Transform3D((up * Basis(Vector3.UP, rng.randf() * TAU)).scaled_local(Vector3.ONE * rng.randf_range(0.6, 1.3)), at))
		var colour := Color(0.11, 0.22, 0.04).lerp(Color(0.36, 0.45, 0.07), rng.randf())
		if part.coat[i].y > 0.5:
			colour = Color(0.18, 0.07, 0.26).lerp(Color(0.40, 0.20, 0.48), rng.randf())
		mm.set_instance_color(slot, colour)
		part.sprigs[i] = slot
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 130.0
	node.layers = 2
	part.node.add_child(node)
	part.multimesh = mm
	part.sprig_node = node

# ---------- posing ----------

func can_turn(a: int) -> bool:
	return AREAS[a].turns != "" and total[a][1] > total[a][0] * 0.1

func settled_side(a: int) -> int:
	return turns[a] % 2 if can_turn(a) else 0

## `f` rolls the area's turning part from 0 to 1, `rise` swings the limb up.
func pose(a: int, f: float, rise := 0.0, twitch := 0.0) -> void:
	var label: String = AREAS[a].turns
	if label == "":
		return
	if label == "sit":
		sit(f)
		return
	for name_ in moving(a):
		var rig: Dictionary = parts[name_].rig
		parts[name_].lifter.basis = Basis(rig.axis.cross(Vector3.UP).normalized(), rise * rig.rise)
	_spin(label, f, twitch * (sin(_clock * 17.0) + 0.6 * sin(_clock * 27.0 + 1.0)) * 0.014)

## Rolls one piece about its joint: `f` as in pose(), `more` radians on top.
func _spin(label: String, f: float, more := 0.0) -> void:
	var part: Dictionary = parts[label]
	var rig: Dictionary = part.rig
	# the way a real limb rolls: the top of it goes in toward his body, so the
	# right side and the left side mirror each other (turning back unwinds it)
	var inward := -signf(rig.pivot.x) * signf(-rig.axis.z)
	part.roll.position = rig.pivot - rig.base + _sunk(part, f)
	if part.has("knuckle"):
		part.knuckle.position = rig.pivot - rig.base + _sunk(part, f) * 0.5
	part.lain = _bed(part, f) * Basis(part.droop[1], part.droop[2] * smoothstep(0.0, 1.0, f)) * Basis(rig.axis, inward * (PI * f + more))
	part.roll.basis = part.get("wrist", Basis.IDENTITY) * part.lain

## Everything that moves when an area turns: the piece that spins, and whatever
## swings up with it so no joint comes apart.
func moving(a: int) -> Array:
	var label: String = AREAS[a].turns
	if label == "sit":
		return ["torso", "head", "upperarm_r", "upperarm_l"]
	if label.begins_with("hand"):
		return [label, label.replace("hand", "forearm")]
	if label.begins_with("forearm"):
		return [label, label.replace("forearm", "hand")]
	if label.begins_with("leg"):
		return [label, label.replace("leg", "foot")]
	return []

# ---------- the moves he makes when the wizard asks ----------

## Seconds a move takes: the bigger the part, the slower.
func act_seconds(a: int) -> float:
	var label: String = AREAS[a].turns
	return 10.0 if label == "sit" else 8.4 if label.begins_with("leg") else 7.8 if label.begins_with("forearm") else 7.2

## When its weight comes down, as a share of the whole move.
func act_lands(_a: int, _to: float) -> float:
	return 0.84

## The whole move from side `from` to side `to` (0 or 1), `t` going 0 to 1. He stirs
## and draws breath, winds up a little the wrong way, heaves, rolls, lets the weight
## drop, and settles. The rest of the limb, his shoulder, chest and head work along.
## Gives back how hard he is straining, 0 to 1.
func perform(a: int, t: float, from: float, to: float) -> float:
	var label: String = AREAS[a].turns
	var strain := maxf(0.3 * Beat.swell(0.0, 0.2, t), Beat.ease_to(0.12, 0.3, t) * (1.0 - Beat.ease_to(0.8, 0.88, t)))
	if label == "sit":
		_perform_sit(t, to)
		return strain
	var side := label.right(1)
	var up := Beat.ease_to(0.16, 0.44, t) * (1.0 - Beat.fall(0.62, 0.84, t)) + 0.045 * Beat.swell(0.84, 0.93, t)
	var wind := Beat.swell(0.16, 0.42, t)
	var way := signf(to - from)
	pose(a, lerpf(from, to, Beat.ease_to(0.32, 0.74, t)) - way * 0.035 * wind, up, Beat.swell(0.0, 0.24, t))
	_heave = 0.02 * Beat.swell(0.04, 0.62, t)
	_nod = 0.045 * Beat.swell(0.1, 0.55, t) - 0.03 * Beat.swell(0.8, 1.0, t)
	# what follows, and never at the same moment
	if label.begins_with("hand"):
		_shrug[side] = 0.035 * up
		_spin("forearm_" + side, _side_of("forearm_" + side), way * 0.3 * Beat.swell(0.3, 0.82, t))
		curl(label, 2.6 * Beat.swell(0.06, 0.66, t) + 0.7 * Beat.swell(0.8, 1.0, t), 0.0, Vector3.UP)
	elif label.begins_with("forearm"):
		_shrug[side] = 0.05 * up
		var hand := "hand_" + side
		_spin(hand, _side_of(hand), way * (0.32 * Beat.swell(0.38, 0.9, t) - 0.12 * Beat.swell(0.2, 0.44, t)))
		curl(hand, 1.6 * Beat.swell(0.14, 0.7, t) + 0.8 * Beat.swell(0.8, 1.0, t), 0.0, Vector3.UP)
	elif label.begins_with("leg"):               # his foot draws up as he strains and drops with the leg
		var foot: Dictionary = parts["foot_" + side]
		foot.roll.basis = Basis(foot.rig.axis.cross(Vector3.UP).normalized(), 0.2 * Beat.swell(0.12, 0.8, t) - 0.07 * Beat.swell(0.8, 1.0, t))
	sit(_sat)
	return strain

## Up: he lifts his head, tries, sinks back, and then heaves himself all the way.
## Down: he sways, goes over, and his back meets the ground. His head comes last.
func _perform_sit(t: float, to: float) -> void:
	var k := 0.0
	if to > 0.5:
		k = 0.13 * Beat.swell(0.12, 0.4, t) + Beat.ease_to(0.32, 0.84, t) + 0.03 * Beat.swell(0.76, 1.0, t)
		_nod = 0.13 * Beat.swell(0.04, 0.36, t) - 0.05 * Beat.swell(0.34, 0.8, t) + 0.1 * Beat.swell(0.72, 1.0, t)
	else:
		k = 1.0 + 0.04 * Beat.swell(0.06, 0.36, t) - Beat.fall(0.28, 0.84, t) + 0.02 * Beat.swell(0.84, 0.95, t)
		_nod = 0.09 * Beat.swell(0.2, 0.84, t) - 0.05 * Beat.swell(0.82, 1.0, t)
	_heave = 0.012 * Beat.swell(0.0, 0.3, t)
	_sit_to(k)

func _side_of(label: String) -> float:
	return float(settled_side(parts[label].area_index))

## The move is over: everything lies exactly where it rests.
func settle(a: int) -> void:
	_heave = 0.0
	_nod = 0.0
	_shrug = {"r": 0.0, "l": 0.0}
	for name_: String in moving(a):
		var part: Dictionary = parts[name_]
		if name_.begins_with("foot"):
			part.roll.basis = Basis.IDENTITY
		elif part.has("roll"):
			_spin(name_, _side_of(name_))
		if part.has("bend"):
			curl(name_, 0.0, 0.0)
	pose(a, float(turns[a] % 2))
	if not _upper.is_empty():
		sit(_sat)

# ---------- sitting up ----------

## Torso, head and arms hang from their own holders, so he can sit up whole.
func _build_upper() -> void:
	if not parts.has("torso"):
		return
	for key in ["body", "head", "arm_r", "arm_l"]:
		_upper[key] = Node3D.new()
		add_child(_upper[key])
	var holders := {"torso": "body", "head": "head"}
	for side in ["r", "l"]:
		for name_ in ["hand_", "forearm_", "upperarm_"]:
			holders[name_ + side] = "arm_" + side
	for label: String in holders:
		var part: Dictionary = parts[label]
		var top: Node3D = part.lifter if part.has("lifter") else part.node
		var at := top.transform
		remove_child(top)
		_upper[holders[label]].add_child(top)
		top.transform = at
	for side in ["r", "l"]:
		# the shoulder: the end of the upper arm furthest from the elbow
		var part: Dictionary = parts["upperarm_" + side]
		var elbow: Vector3 = _rings["elbow_" + side].centre
		var far := 0.0
		for v in part.vertices:
			far = maxf(far, v.distance_to(elbow))
		var sum := Vector3.ZERO
		var n := 0
		for v in part.vertices:
			if v.distance_to(elbow) > far - 5.0:
				sum += v
				n += 1
		_seats[side] = [sum / n, _rings["wrist_" + side].centre]
		var ball := _boulder(Vector3(9.4, 8.4, 8.4))   # stone behind the gap when his arm swings
		ball.position = _seats[side][0]
		_upper["arm_" + side].add_child(ball)
		part.knuckle = ball
		_coat_ball(part, ball, Transform3D(Basis.IDENTITY, ball.position), Vector3(9.4, 8.4, 8.4), ["upperarm_" + side, "torso"], Vector3.ZERO)
	_add_groin()

static func _about(pivot: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pivot) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)

## 0 lying, 1 sitting: his back comes up off the ground. His shoulders are one stone
## with his head, so it only ever nods a little: any more would tear his collar open.
func sit(f: float) -> void:
	_sat = f
	_hold(smoothstep(0.0, 1.0, f))

## The same by how far his back is up; a little past 1 is leaning forward.
func _sit_to(k: float) -> void:
	_sat = Beat.unsmooth(k)
	_hold(k)

func _hold(k: float) -> void:
	var body := _about(HIPS, Basis(Vector3.RIGHT, -SIT * k - _lean - _lift - _heave))
	_upper.body.transform = body
	_upper.head.transform = body * _about(NECK, Basis(Vector3.RIGHT, -_nod + _lean * 0.1 + (_lift + _heave) * 0.6))
	var loose := Basis(Vector3.RIGHT, -_lean - _lift - _heave)
	var upright := _about(HIPS, Basis(Vector3.RIGHT, -SIT) * loose)
	for side in ["r", "l"]:
		# from lying beside him to propping him up, in one steady swing
		var shoulder: Vector3 = _seats[side][0]
		var reach: Vector3 = _seats[side][1] - shoulder
		var up: Vector3 = body * shoulder
		var held := loose.slerp(_propped(shoulder, reach, upright), clampf(k, 0.0, 1.0))
		_bend_wrist(side, clampf(k, 0.0, 1.0))
		if _shrug[side] != 0.0:
			held = Basis(reach.cross(Vector3.UP).normalized(), _shrug[side]) * held
		if _reach.has(side):
			held = _reach_out(side, up, held)
		_upper["arm_" + side].transform = Transform3D(held, up) * Transform3D(Basis.IDENTITY, -shoulder)

## How an arm is held when he sits: down and out, with the hand on the ground.
func _propped(shoulder: Vector3, reach: Vector3, body: Transform3D) -> Basis:
	var up: Vector3 = body * shoulder
	var down := clampf((5.0 - up.y) / reach.length(), -1.0, 1.0)
	var out := Vector3(signf(shoulder.x) * 0.35, 0.0, -0.6).normalized() * sqrt(1.0 - down * down)
	var want := Vector3(out.x, down, out.z).normalized()
	return Basis(Quaternion((body.basis * reach).normalized(), want)) * body.basis

const WRIST := 10                 # steps from lying to sitting
var _wrists := {}                 # which way up a hand lies -> how far it bends at each step

## His wrist gives as he sits up, so that he leans on his fingers instead of
## driving them into the earth.
func _bend_wrist(side: String, k: float) -> void:
	var hand: Dictionary = parts["hand_" + side]
	var key := "%s%d" % [side, int(_side_of("hand_" + side))]
	if k > 0.0 and not _wrists.has(key):
		_wrists[key] = _plan_wrist(hand, side)
	var angle := 0.0
	if k > 0.0:
		var steps: PackedFloat32Array = _wrists[key]
		var x := k * WRIST
		var i := mini(int(x), WRIST - 1)
		angle = cubic_interpolate(steps[i], steps[i + 1], steps[maxi(i - 1, 0)], steps[mini(i + 2, WRIST)], x - i)
		if _reach.has(side):
			angle *= 1.0 - _reach[side].much
	hand.wrist = Basis(hand.droop[1], angle)
	hand.roll.basis = hand.wrist * hand.lain

## How far the hand must bend at each step for its lowest point to stay as deep in
## the ground as it lies now.
func _plan_wrist(hand: Dictionary, side: String) -> PackedFloat32Array:
	var shoulder: Vector3 = _seats[side][0]
	var reach: Vector3 = _seats[side][1] - shoulder
	var upright := _about(HIPS, Basis(Vector3.RIGHT, -SIT))
	var propped := _propped(shoulder, reach, upright)
	var points := PackedVector3Array()
	for i in range(0, hand.vertices.size(), 40):
		points.append(hand.lain * hand.vertices[i])
	var joint: Vector3 = hand.lifter.position + hand.roll.position
	var out := PackedFloat32Array()
	var bed := 0.0
	for n in WRIST + 1:
		var k := n / float(WRIST)
		var held := Basis.IDENTITY.slerp(propped, k)
		var at: Vector3 = _about(HIPS, Basis(Vector3.RIGHT, -SIT * k)) * shoulder + held * (joint - shoulder)
		if n == 0:
			bed = _lowest(points, held, at)
			out.append(0.0)
			continue
		var little := 0.0
		var much := 1.9
		for step in 9:
			var angle := (little + much) * 0.5
			if _lowest(points, held * Basis(hand.droop[1], angle), at) < bed:
				little = angle
			else:
				much = angle
		out.append(much)
	return out

static func _lowest(points: PackedVector3Array, turn_: Basis, at: Vector3) -> float:
	var low := INF
	for p in points:
		low = minf(low, (turn_ * p).y + at.y)
	return low

## Bends his elbow and turns the whole arm so the middle of his hand gets to a
## place, or as near as the arm is long.
func _reach_out(side: String, shoulder_now: Vector3, resting: Basis) -> Basis:
	var plan: Dictionary = _reach[side]
	var shoulder: Vector3 = _seats[side][0]
	var elbow: Vector3 = _rings["elbow_" + side].centre
	var hand: Dictionary = parts["hand_" + side]
	var palm := Vector3.ZERO
	for v: Vector3 in hand.vertices:
		palm += v / hand.vertices.size()
	palm = hand.origin + hand.roll.basis * palm
	var above := elbow - shoulder
	var below := palm - elbow
	var a := above.length()
	var b := below.length()
	var way: Vector3 = plan.to - shoulder_now
	# the last of his reach comes ever more slowly, or his elbow would snap straight
	var easy := a + b - 1.3
	var far := maxf(way.length(), absf(a - b) + 4.0)
	if far > easy:
		far = easy + 1.25 * (1.0 - exp((easy - far) / 1.25))
	var bend := acos(clampf((far * far - a * a - b * b) / (2.0 * a * b), -1.0, 1.0))
	var hinge := above.cross(Vector3.UP).normalized()
	var fold := Basis.IDENTITY.slerp(Basis(Quaternion(below.normalized(), above.normalized().rotated(hinge, bend))), plan.much)
	for label in ["forearm_", "hand_"]:
		parts[label + side].lifter.basis = fold
	var carried := (resting * (elbow + fold * below - shoulder)).normalized()
	# his left swings back and round, by way of a place out before him: the shortest turn
	# flips over as the hand passes right behind where the arm hangs
	var before := Vector3(signf(shoulder.x) * 0.6, 0.0, -0.8)
	var turned := Basis(Quaternion(carried, way.normalized()))
	if side == "l":
		turned = Basis(Quaternion(before, way.normalized())) * Basis(Quaternion(carried, before))
	var goal := Basis(way.normalized(), plan.get("twist", 0.0)) * turned * resting
	var arm := resting.orthonormalized().slerp(goal.orthonormalized(), plan.much)
	var toward: Vector3 = plan.get("palm", Vector3.ZERO)
	if toward != Vector3.ZERO:
		var along := (fold * below).normalized()
		var now := (fold * Vector3.UP).slide(along)              # he sleeps with his palms up
		var want := (arm.inverse() * toward).slide(along)
		var roll: float = now.signed_angle_to(want, along) * plan.much
		parts["forearm_" + side].lifter.basis = Basis(along, roll * 0.55) * fold
		parts["hand_" + side].lifter.basis = Basis(along, roll) * fold
	return arm

## `much` 0 puts the arm back where it rests. `palm` is where he shows his palm to:
## his forearm turns until it does, as in a wave.
func reach(side: String, to: Vector3, much: float, twist := 0.0, palm := Vector3.ZERO) -> void:
	if much <= 0.0:
		if _reach.erase(side):
			for label in ["forearm_", "hand_"]:
				parts[label + side].lifter.basis = Basis.IDENTITY
		return
	_reach[side] = {"to": to, "much": much, "twist": twist, "palm": palm}

## A sleeper's nod: the head lifts a little and settles.
func nod(angle: float) -> void:
	_nod = angle
	sit(_sat)

# ---------- what each region holds ----------

func _f(id: String, type: String, part: String, at: Array, name_: String, text: String, reward: int, extra := {}) -> Dictionary:
	var row := {"id": id, "type": type, "part": part, "at": at, "name": name_, "text": text, "reward": reward}
	row.merge(extra)
	return row

func features() -> Array:
	var out: Array = []
	for s: Array in [["r", "right", 0.0], ["l", "left", 1.0]]:
		var side: String = s[0]
		var word: String = s[1]
		# on the back of the hand where you walk: a finger, the knuckles, by the wrist. never under the thumb
		var signs := [Vector3(0.80, 0.8, 0.28), Vector3(0.50, 0.9, 0.52), Vector3(0.33, 0.9, 0.78)]
		if side == "l":
			signs = signs.map(func(v: Vector3) -> Vector3: return Vector3(1.0 - v.x, v.y, v.z))
		out.append(_f("chain_" + side, "chain", "hand_" + side, signs,
			"The binding signs on his %s hand" % word, "The last one breaks. His hand is free to turn.", 200))
		out.append(_f("wrist_" + side, "joint", "forearm_" + side, [Vector3(0.5, 0.85, 0.2)],
			"The sign on his %s wrist" % word, "The joint grinds free.", 150))
		out.append(_f("elbow_" + side, "joint", "upperarm_" + side, [Vector3(0.5, 0.85, 0.15)],
			"The sign on his %s elbow" % word, "The joint grinds free.", 200))
		out.append(_f("heart_thigh_" + side, "heart", "leg_" + side, [Vector3(0.5, 0.9, 0.7)],
			"The root sign on his %s thigh" % word, "The curse around it withers to plain roots.", 350))
		out.append(_f("heart_shin_" + side, "heart", "leg_" + side, [Vector3(0.5, 0.9, 0.25)],
			"The root sign on his %s shin" % word, "The curse around it withers to plain roots.", 350))
	out.append(_f("mark", "find", "forearm_r", [Vector3(0.5, 0.9, 0.5)], "A mason's mark", "Carved when he was young: your tools bite harder.", 250, {"perk": "bite"}))
	out.append(_f("horse", "find", "hand_l", [Vector3(0.5, 0.9, 0.2)], "A child's wooden horse", "The pixies are delighted with it.", 100, {"perk": "pixie"}))
	out.append(_f("clapper", "find", "forearm_l", [Vector3(0.5, 0.9, 0.55)], "The town's lost bell clapper", "The cauldrons ring with it: more magic.", 250, {"perk": "magic"}))
	out.append(_f("chisel", "find", "leg_r", [Vector3(0.7, 0.8, 0.45)], "An old stonemason's chisel", "Your tools bite harder.", 300, {"perk": "bite"}))
	out.append(_f("banner", "find", "leg_l", [Vector3(0.3, 0.8, 0.55)], "A banner from his last festival", "Cloth enough for a bigger bag.", 300, {"perk": "bag"}))
	out.append(_f("boot", "find", "foot_r", [Vector3(0.5, 0.9, 0.6)], "A pilgrim's boot", "Its twin fits you: you walk faster.", 200, {"perk": "walk"}))
	out.append(_f("letter", "find", "foot_l", [Vector3(0.5, 0.9, 0.6)], "A letter nobody delivered", "The town reads it aloud: more magic.", 200, {"perk": "magic"}))
	out.append(_f("lanterns", "lantern", "torso", [Vector3(0.12, 0.9, 0.85), Vector3(0.88, 0.9, 0.85), Vector3(0.5, 0.9, 0.92)],
		"The festival flame signs", "All three burn again, as they did on his feast day.", 600, {"perk": "magic"}))
	out.append(_f("vents", "vent", "torso", [Vector3(0.38, 0.95, 0.55), Vector3(0.62, 0.95, 0.55), Vector3(0.5, 0.95, 0.2)],
		"The breathing signs", "Air rushes out of the stone. Step on one and fly.", 300))
	out.append(_f("chain_of_office", "find", "torso", [Vector3(0.5, 0.9, 0.72)], "The mayor's chain of office", "The mayor gives you a deeper sack in thanks.", 400, {"perk": "bag"}))
	out.append(_f("seals", "seal", "torso", [Vector3(0.3, 0.1, 0.35), Vector3(0.7, 0.1, 0.45), Vector3(0.5, 0.1, 0.75)],
		"The evil wizard's seals on his back", "The last of the wizard's marks breaks. His head is all that holds him.", 900, {"side": 1}))
	out.append(_f("face", "face", "head", [Vector3(0.42, 0.9, 0.5), Vector3(0.58, 0.9, 0.5), Vector3(0.5, 0.95, 0.3)],
		"The signs on his face", "Eyes and mouth clear. He smiles in his sleep.", 500))
	out.append(_f("wand", "find", "head", [Vector3(0.5, 0.9, 0.75)], "A sliver of the evil wizard's wand", "Its power is yours now: your tools bite harder.", 500, {"perk": "bite"}))
	return out

## His stirrings: each happens once, when an area is this far done.
func stirrings() -> Array:
	return [
		{"id": "stir_hand_r", "area": 0, "share": 0.4, "text": "The ground shivers. His fingers lift: he can feel you working."},
		{"id": "stir_arm_r", "area": 2, "share": 0.45, "text": "His right arm shifts in his sleep."},
		{"id": "stir_arm_l", "area": 3, "share": 0.45, "text": "His left arm shifts in his sleep."},
		{"id": "stir_leg_r", "area": 4, "share": 0.5, "text": "He draws up his right leg, dreaming."},
		{"id": "stir_leg_l", "area": 5, "share": 0.5, "text": "He draws up his left leg, dreaming."},
		{"id": "stir_chest", "area": 6, "share": 0.4, "text": "He takes a long breath, and the whole valley hears it."},
		{"id": "stir_head", "area": HEAD, "share": 0.5, "text": "His head lifts from the earth a moment. He is nearly awake."},
	]

## A passing movement: `swell` goes 0 to 1 and back.
func stir_pose(a: int, swell: float) -> void:
	if a == HEAD:
		nod(swell * 0.12)
	elif AREAS[a].turns == "sit":
		_heave = swell * 0.02
		sit(_sat)
	elif AREAS[a].turns != "":
		pose(a, float(turns[a] % 2), swell * 0.11, swell)

## Rebuild a piece's coat after its growth has changed.
func rekind(label: String) -> void:
	var part: Dictionary = parts[label]
	var mesh: ArrayMesh = _coat_mesh(part)
	for node in part.shells:
		node.mesh = mesh

# ---------- cleaning ----------

## Removes the coat around `centre` on surfaces facing like `facing`.
## Returns {area, points, colours} for what actually came off.
## `inside` can narrow the shape: it gets a world position and says yes or no.
## `bite` is {left, tool}: the square metres this use can still lift, shared by
## every call of the same use. Nearest comes off first and tough growth costs
## more. Without a bite everything in reach comes off.
func scrape(centre: Vector3, radius: float, facing: Vector3, allowed := Callable(), inside := Callable(), bite := {}) -> Dictionary:
	var result := {"area": 0.0, "worth": 0.0, "points": [], "normals": [], "colours": [], "tough": 0, "kind": 0, "head": 0.0}
	var reached: Array = []  # [distance, part, vertex]
	var eye: Vector3 = bite.get("eye", Vector3.INF)      # what you can see from there counts, whichever way it faces
	var many := 0
	for part in parts.values():
		if allowed.is_valid() and not allowed.call(part.area_index):
			continue
		var space: Transform3D = part.node.global_transform
		var here: Vector3 = space.affine_inverse() * centre
		if not part.box.grow(radius).has_point(here):
			continue
		var turn: Vector3 = space.basis.inverse() * facing
		var seen: Vector3 = space.affine_inverse() * eye if eye != Vector3.INF else Vector3.ZERO
		var low := Vector3i(((here - Vector3.ONE * radius) / BUCKET).floor())
		var high := Vector3i(((here + Vector3.ONE * radius) / BUCKET).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					for i in part.buckets.get(Vector3i(x, y, z), []):
						if not part.has[i]:
							continue
						var v: Vector3 = part.vertices[i]
						var gap := v.distance_to(here)
						if gap > radius or (part.normals[i].dot(turn) < 0.1 and (eye == Vector3.INF or part.normals[i].dot((seen - v).normalized()) < 0.12)):
							continue
						var world: Vector3 = space * v
						if not workable(part, world, space.basis * part.normals[i]) or (inside.is_valid() and not inside.call(world)):
							continue
						# what is already loose comes off before anything new is begun, or a
						# moving brush would only wear everything thin and lift nothing
						reached.append([gap + radius * LOOSE_FIRST * part.health[i], part, i])
	if not bite.is_empty():
		reached.sort_custom(func(p, q): return p[0] < q[0])
	for found_ in reached:
		var part: Dictionary = found_[1]
		var i: int = found_[2]
		var k: int = part.kind[i]
		if not bite.is_empty():
			if bite.left <= 0.0:
				break
			var liked := Growth.LIKED if bite.tool in Growth.TYPES[k].likes else 1.0
			# a few points stand for wide flats: no single one may stall a tool
			var cost: float = clampf(part.share[i], 0.001, 1.2) * Growth.TYPES[k].toughness * hardness() / liked
			if bite.tool == "grab":  # a handful never takes more than four goes
				cost = minf(cost, bite.size * 4.0)
			var owing: float = cost * part.health[i]
			if bite.left < owing:
				# it thins and frays before it lets go
				part.health[i] -= bite.left / cost
				bite.left = 0.0
				part.pixels[i] = int(120 + 135 * part.health[i])
				part.dirty = true
				result.tough += 1
				result.kind = maxi(result.kind, k)
				break
			bite.left -= owing
		_clear(part, i)
		result.area += part.share[i]
		result.worth += part.share[i] * Growth.TYPES[k].value
		result.kind = maxi(result.kind, k)
		if part.area_index == HEAD:
			result.head += part.share[i]
		many += 1                                    # a fair sample of where it came from
		var slot: int = result.points.size() if result.points.size() < 24 else randi() % many
		if slot < 24:
			if slot == result.points.size():
				result.points.append(Vector3.ZERO)
				result.normals.append(Vector3.UP)
				result.colours.append(false)
			result.points[slot] = part.node.global_transform * part.vertices[i]
			result.normals[slot] = (part.node.global_transform.basis * part.normals[i]).normalized()
			result.colours[slot] = part.coat[i].y > 0.5
	if result.area > 0.0 and bite.get("tool", "") == "sprayer":      # only water makes him wet
		splash(centre)
	return result

## Moss against the ground or facing it cannot be worked on until he turns.
func reachable(world: Vector3, normal: Vector3) -> bool:
	return world.y > 0.2 and normal.y > -0.45

## What can be seen can be cleaned, whichever side it belongs to: undersides held off
## the ground, and the last of a flank down to where it meets the earth. Only what
## lies on the ground has to wait until he turns.
const LIFTED := 0.6
const FOOT := -0.4                # the coat is thick: roots just under the ground still show above it
func workable(_part: Dictionary, world: Vector3, normal: Vector3) -> bool:
	return in_sight(world) and (world.y > LIFTED or (world.y > FOOT and normal.y > -0.55))

## Not shut away under something (the turtle has a shell to hide things).
func in_sight(_world: Vector3) -> bool:
	return true

func _clear(part: Dictionary, i: int) -> void:
	part.has[i] = 0
	part.erase("packed")
	changes += 1
	part.pixels[i] = 0
	part.dirty = true
	var a: int = part.area_index
	var side: int = part.side[i]
	left[a][side] = maxf(left[a][side] - part.share[i], 0.0)
	if part.sprigs.has(i):
		part.multimesh.set_instance_transform(part.sprigs[i], Transform3D(Basis().scaled(Vector3.ZERO), part.vertices[i]))

## Takes the last moss off one side of an area.
func bare(a: int, side: int) -> void:
	for part: Dictionary in parts.values():
		if part.area_index == a:
			for i in part.has.size():
				if part.has[i] and part.side[i] == side:
					_clear(part, i)
	left[a][side] = 0.0                          # and no crumb of rounding

## Points the shaders along his fingers.
func _plan_fingers(part: Dictionary) -> void:
	var out: Vector3 = part.rig.axis.normalized()
	var far := 0.0
	for v: Vector3 in part.vertices:
		far = maxf(far, v.dot(out))
	part.bend = {"fingers": out, "across_hand": out.cross(Vector3.UP).normalized(), "finger_from": far * 0.45, "finger_to": far}

## Lifts the fingertips of a hand by up to `much` metres. Only a picture: the stone
## you stand on stays where it is, so it is done when nobody is near.
## `way` is where to, in the hand's own space; up toward the sky if not given.
func curl(label: String, much: float, when: float, way := Vector3.ZERO) -> void:
	var part: Dictionary = parts[label]
	var bend: Dictionary = part.bend.duplicate()
	bend.merge({"curl": much, "when": when, "lift": way if way != Vector3.ZERO else part.node.global_basis.inverse() * Vector3.UP})
	for mat: ShaderMaterial in [part.stone] + part.shells.slice(0, SHELLS).map(func(s): return s.material_override):
		for key: String in bend:
			mat.set_shader_parameter(key, bend[key])

## His chest rises with a breath, 0 to 1. Head and arms go with it.
func breathe(swell: float) -> void:
	if _upper.is_empty():
		return
	_lift = swell * 0.011
	sit(_sat)

## Washed stone is wet for a while.
func splash(at: Vector3) -> void:
	for w in _wet.size():
		if Vector3(_wet[w].x, _wet[w].y, _wet[w].z).distance_to(at) < 1.0:
			_wet[w].w = 1.0
			return
	_wet.push_front(Vector4(at.x, at.y, at.z, 1.0))
	if _wet.size() > 10:
		_wet.pop_back()

func _dry(delta: float) -> void:
	if _wet.is_empty():
		return
	for w in _wet.size():
		_wet[w].w -= delta / 13.0
	_wet = _wet.filter(func(w: Vector4) -> bool: return w.w > 0.0)
	var list := _wet.duplicate()
	while list.size() < 10:
		list.append(Vector4.ZERO)
	for mat: ShaderMaterial in [_rock] + parts.values().filter(func(p): return p.has("stone")).map(func(p): return p.stone):
		mat.set_shader_parameter("wet", list)
		mat.set_shader_parameter("wet_count", _wet.size())

func _process(delta: float) -> void:
	_clock += minf(delta, 0.05)
	_dry(delta)
	for part in parts.values():
		if part.has("over") and part.over.any(func(o): return parts[o[0]].dirty):
			_shade_knuckle(part)
	for part in parts.values():
		if part.dirty:
			for pair: Vector2i in part.get("shut_in", []):
				if part.has[pair.x] and not part.has[pair.y]:
					_clear(part, pair.x)
			part.dirty = false
			part.image.set_data(WIDTH, part.image.get_height(), false, Image.FORMAT_R8, part.pixels)
			part.texture.update(part.image)

func clean_share(a: int, side: int) -> float:
	return 1.0 - left[a][side] / maxf(total[a][side], 0.001)

## Restored share of one area, both sides.
func area_share(a: int) -> float:
	return 1.0 - (left[a][0] + left[a][1]) / maxf(total[a][0] + total[a][1], 0.001)

func overall() -> float:
	var all := 0.0
	var remaining := 0.0
	for a in AREAS.size():
		all += total[a][0] + total[a][1]
		remaining += left[a][0] + left[a][1]
	return 1.0 - remaining / all

## The last scraps drop off by themselves, so nobody has to hunt for them.
func shed(a: int, side: int) -> float:
	var area := 0.0
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		for i in part.vertices.size():
			if part.has[i] and part.side[i] == side:
				area += part.share[i] * Growth.TYPES[part.kind[i]].value
				_clear(part, i)
	left[a][side] = 0.0
	return area

## The nearest mossy spot of an area that can be worked right now.
## The nearest moss round about a spot: [place, normal], or nothing. Cheap.
func moss_near(a: int, from: Vector3, radius: float, facing: Vector3, free: Callable) -> Array:
	var best: Array = []
	var gap := radius
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		var space: Transform3D = part.node.global_transform
		var here: Vector3 = space.affine_inverse() * from
		var low := Vector3i(((here - Vector3.ONE * radius) / BUCKET).floor())
		var high := Vector3i(((here + Vector3.ONE * radius) / BUCKET).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					for i in part.buckets.get(Vector3i(x, y, z), []):
						if not part.has[i] or part.vertices[i].distance_to(here) >= gap:
							continue
						var world: Vector3 = space * part.vertices[i]
						var n: Vector3 = space.basis * part.normals[i]
						if n.dot(facing) > 0.3 and workable(part, world, n) and free.call(world):
							gap = part.vertices[i].distance_to(here)
							best = [world, n]
	return best

func find_moss(a: int, from: Vector3) -> Vector3:
	var best := Vector3.INF
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		var space: Transform3D = part.node.global_transform
		for i in range(0, part.vertices.size(), 3):
			if part.has[i]:
				var world: Vector3 = space * part.vertices[i]
				if reachable(world, space.basis * part.normals[i]) and world.distance_squared_to(from) < best.distance_squared_to(from):
					best = world
	return best

## Up to `many` places with moss still to clean, the nearest first and well apart.
func spots_left(a: int, from: Vector3, many: int, apart := 5.0) -> Array:
	var all: Array = []
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		var space: Transform3D = part.node.global_transform
		for i in range(0, part.vertices.size(), 2):
			if part.has[i]:
				var world: Vector3 = space * part.vertices[i]
				if reachable(world, space.basis * part.normals[i]):
					all.append([world.distance_squared_to(from), world])
	all.sort_custom(func(p, q): return p[0] < q[0])
	var out: Array = []
	for one: Array in all:
		if out.all(func(at: Vector3): return at.distance_to(one[1]) > apart):
			out.append(one[1])
			if out.size() == many:
				break
	return out

func centre(a: int) -> Vector3:
	var sum := Vector3.ZERO
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		sum += part.node.global_transform * part.box.get_center()
	return sum / AREAS[a].parts.size()

# ---------- saving ----------

func save_state() -> Dictionary:
	var data := {"buried": "1", "cut": "3"}  # which rules this save was made under
	for label in parts:
		var part: Dictionary = parts[label]
		if not part.has("packed"):               # only what changed since the last save is packed again
			part.packed = Marshalls.raw_to_base64(part.has.compress(FileAccess.COMPRESSION_DEFLATE))
		data[label] = part.packed
	return data

## All or nothing: a damaged save changes nothing.
func load_state(data: Dictionary) -> bool:
	data = _from_old_cut(data)
	var stored := {}
	for label in parts:
		var packed := Marshalls.base64_to_raw(data.get(label, ""))
		if packed.is_empty():
			return false
		var has := packed.decompress(parts[label].has.size(), FileAccess.COMPRESSION_DEFLATE)
		if has.size() != parts[label].has.size():
			return false
		stored[label] = has
	for label in parts:
		var part: Dictionary = parts[label]
		for i in part.vertices.size():
			# an older save says nothing about the coat under him: leave that alone
			if part.has[i] and not stored[label][i] and (data.has("buried") or (part.vertices[i] + part.origin).y >= -1.0):
				_clear(part, i)
	return true

## Saves from before the joints were recut list moss against the old pieces.
## Carry each entry over to the point of the new piece that stands where it did.
func _from_old_cut(data: Dictionary) -> Dictionary:
	if data.get("cut", "") == "3" or not parts.has("torso"):
		return data
	var second := data.has("cut")            # made while part of the forearm still lay with the body
	var points: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/moss_points%s.json" % ("2" if second else "")))
	var moss := {}  # source point -> still mossy
	for label: String in data:
		var table: Dictionary = points if second else points.old
		if not second and label.begins_with("leg_") and not data.has("foot_" + label.right(1)):
			table = points.old_whole
		if not table.has(label):
			continue
		var ids: Array = table[label]
		var raw := Marshalls.base64_to_raw(data[label]).decompress_dynamic(1 << 20, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() < ids.size():
			return data  # not a save of this giant: let the size check refuse it
		for i in ids.size():
			moss[int(ids[i])] = raw[i]
	var out := data.duplicate()
	for label: String in parts:
		if second and not points.has(label):
			continue                         # this piece is as it was
		var has := PackedByteArray()
		for id: int in parts[label].ids:
			has.append(moss.get(id, 1) if id >= 0 else 0)
		out[label] = Marshalls.raw_to_base64(has.compress(FileAccess.COMPRESSION_DEFLATE))
	return out

# ---------- ground contact ----------

func _stamp(at: Vector3) -> void:
	var i := clampi(int((at.x - FROM.x) / 0.5), 0, CELLS.x - 1)
	var j := clampi(int((at.z - FROM.y) / 0.5), 0, CELLS.y - 1)
	_foot[j * CELLS.x + i] = maxf(_foot[j * CELLS.x + i], at.y)

## Vertices are further apart than the cells, so fill the pinholes between them.
func _close_gaps() -> void:
	var before := _foot.duplicate()
	for j in range(1, CELLS.y - 1):
		for i in range(1, CELLS.x - 1):
			var k := j * CELLS.x + i
			if before[k] < 0.0:
				_foot[k] = maxf(maxf(before[k - 1], before[k + 1]), maxf(before[k - CELLS.x], before[k + CELLS.x]))

func height(x: float, z: float) -> float:
	var i := clampi(int((x - FROM.x) / 0.5), 0, CELLS.x - 1)
	var j := clampi(int((z - FROM.y) / 0.5), 0, CELLS.y - 1)
	return maxf(_foot[j * CELLS.x + i], 0.0)

func shade_map() -> ImageTexture:
	var img := Image.create(CELLS.x, CELLS.y, false, Image.FORMAT_L8)
	for j in CELLS.y:
		for i in CELLS.x:
			img.set_pixel(i, j, Color.WHITE if _foot[j * CELLS.x + i] > 0.0 else Color.BLACK)
	img.resize(CELLS.x / 6, CELLS.y / 6, Image.INTERPOLATE_BILINEAR)
	img.resize(CELLS.x, CELLS.y, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)
