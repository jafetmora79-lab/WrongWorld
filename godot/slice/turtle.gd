extends "res://slice/giant.gd"
## The Mountain Guardian: a stone turtle with a hillside for a shell, cut from the
## Meshy model by assets/prep_turtle.py. The model lies with everything stretched
## out; he starts with legs and head drawn in, and the wizard coaxes them out,
## which uncovers the parts that were hidden under the shell.

const LIMBS := {
	"leg_fr": {"out": Vector3(0.75, 0, -0.66), "slide": 12.0},
	"leg_fl": {"out": Vector3(-0.75, 0, -0.66), "slide": 12.0},
	"leg_br": {"out": Vector3(1, 0, 0), "slide": 8.5},
	"leg_bl": {"out": Vector3(-1, 0, 0), "slide": 8.5},
	"head": {"out": Vector3(0, 0, -1), "slide": 19.0},
}

var _rise := 0.0
var _top: Array = []             # how high the shell stands over each square metre
var _low := Vector2i.ZERO
var _size := Vector2i.ZERO

func _init() -> void:
	AREAS = [
		{"name": "Front right leg", "parts": ["leg_fr"], "turns": "leg_fr"},
		{"name": "Front left leg", "parts": ["leg_fl"], "turns": "leg_fl"},
		{"name": "Back right leg", "parts": ["leg_br"], "turns": "leg_br"},
		{"name": "Back left leg", "parts": ["leg_bl"], "turns": "leg_bl"},
		{"name": "Southern slope", "parts": ["shell_f"], "turns": ""},
		{"name": "Northern slope", "parts": ["shell_b"], "turns": ""},
		{"name": "Head", "parts": ["head"], "turns": "head"},
	]
	HEAD = 6

func title() -> String:
	return "The Mountain Guardian"

const HILL_GRIP := [327.0, 485.0, 485.0, 664.0, 1030.0, 1360.0, 2780.0]      # from tools/balance.py, as in giant.gd
const HILL_PIXIE_EASE := [10.4, 15.5, 15.5, 15.5, 15.5, 15.5, 18.7]

func hardness() -> float:
	return HILL_GRIP[mini(freed, HILL_GRIP.size() - 1)]

func pixie_ease() -> float:
	return HILL_PIXIE_EASE[mini(freed, HILL_PIXIE_EASE.size() - 1)]

func places() -> Dictionary:
	var cauldrons: Array = []
	for n in 12:
		var angle := TAU * n / 12.0 + 0.26
		cauldrons.append(Vector3(cos(angle) * 68.0, 0, sin(angle) * 88.0))
	cauldrons.append_array([Vector3(48, 0, 0), Vector3(-48, 0, 0), Vector3(25, 0, -62)])
	return {"stands": Stands.toward([Vector3(68, 0, -30), Vector3(62, 0, 9), Vector3(35, 0, 74), Vector3(-15, 0, 94), Vector3(-36, 0, 74), Vector3(-68, 0, 14), Vector3(-60, 0, -43), Vector3(-2, 0, -95)],
		[Vector3.ZERO, Vector3(35, 0, 9), Vector3(12, 0, 55), Vector3(0, 0, 76), Vector3(-12, 0, 55), Vector3(-36, 0, 14), Vector3(-34, 0, -36), Vector3(0, 0, -70)]), "start": Vector3(80, 0.1, -36), "wizard": Vector3(73.5, 0, -30), "cauldrons": cauldrons}

func _load_info() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/turtle/turtle.json"))
	_low = Vector2i(info.low[0], info.low[1])
	_size = Vector2i(info.size[0], info.size[1])
	# the lowest of each square and its neighbours, so that the foot of a ledge
	# does not count as lying under the ledge
	var top: Array = info.top
	_top = top.duplicate()
	for i in range(1, _size.x - 1):
		for j in range(1, _size.y - 1):
			var least := INF
			for x in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					least = minf(least, top[(i + x) * _size.y + j + z])
			_top[i * _size.y + j] = least

func _ready() -> void:
	super()
	_rock.set_shader_parameter("stone", load("res://assets/turtle/stone.jpg"))

## Every piece as it lies when drawn in.
func _mesh_arrays(label: String) -> Array:
	var scene: Node = load("res://assets/turtle/%s.glb" % label).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := source.mesh.surface_get_arrays(0)
	scene.free()
	if LIMBS.has(label):
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var back: Vector3 = LIMBS[label].out * LIMBS[label].slide
		for i in vertices.size():
			vertices[i] -= back
		arrays[Mesh.ARRAY_VERTEX] = vertices
	return arrays

func _under_shell(at: Vector3) -> bool:
	var i := floori(at.x) - _low.x
	var j := floori(at.z) - _low.y
	return i >= 0 and j >= 0 and i < _size.x and j < _size.y and at.y < _top[i * _size.y + j] - 1.0

## Nothing can be worked while it is still hidden under the shell.
func reachable(world: Vector3, normal: Vector3) -> bool:
	return world.y > 0.2 and normal.y > -0.45 and in_sight(world)

func in_sight(world: Vector3) -> bool:
	return not _under_shell(world - Vector3(0, _rise, 0))

func lies(a: int, side: int) -> String:
	return "" if AREAS[a].turns == "" else ["drawn in", "stretched out"][side]

# ---------- saves from before he had this shape ----------

const OLD_SHELL := Vector3(38, 30, 50)
const OLD_LIMBS := {
	"leg_fr": [Vector3(32, 6, -29), Vector3(10.5, 8.5, 21), Vector3(0.75, 0, -0.66)],
	"leg_fl": [Vector3(-32, 6, -29), Vector3(10.5, 8.5, 21), Vector3(-0.75, 0, -0.66)],
	"leg_br": [Vector3(32, 6, 29), Vector3(10.5, 8.5, 21), Vector3(0.75, 0, 0.66)],
	"leg_bl": [Vector3(-32, 6, 29), Vector3(10.5, 8.5, 21), Vector3(-0.75, 0, 0.66)],
	"head": [Vector3(0, 11, -47), Vector3(11, 10, 16), Vector3(0, 0, -1)],
}

func save_state() -> Dictionary:
	var data := super()
	data.shape = "2"
	return data

## The old pieces were stretched balls on a grid of angles. Each new point takes
## the state of the old point lying in the same direction from the piece's middle.
func _from_old_cut(data: Dictionary) -> Dictionary:
	if data.has("shape"):
		return data
	var out := data.duplicate()
	for label: String in parts:
		var dome := label.begins_with("shell")
		var around := 180 if dome else 68
		var up := 96 if dome else 48
		var raw := Marshalls.base64_to_raw(data.get(label, ""))
		if raw.is_empty():
			return data
		var old := raw.decompress((around + 1) * (up + 1), FileAccess.COMPRESSION_DEFLATE)
		if old.size() != (around + 1) * (up + 1):
			return data
		var part: Dictionary = parts[label]
		var box: AABB = part.box
		var has := PackedByteArray()
		has.resize(part.vertices.size())
		for i in part.vertices.size():
			var unit: Vector3
			if dome:
				unit = part.vertices[i] / OLD_SHELL
				unit.y = maxf(unit.y, 0.0)
			else:
				var way: Vector3 = OLD_LIMBS[label][2]
				unit = Basis(Vector3.UP, atan2(-way.x, -way.z)).inverse() * (part.vertices[i] - box.get_center()) / (OLD_LIMBS[label][1] as Vector3)
			unit = unit.normalized()
			var lat := asin(clampf(unit.y, -1.0, 1.0))
			var lon := atan2(unit.z, unit.x)
			var from := PI if label == "shell_b" else 0.0
			var sweep := PI if dome else TAU
			var low := 0.0 if dome else -PI / 2.0
			var column := clampi(roundi(fposmod(lon - from, TAU) / sweep * around), 0, around)
			var row := clampi(roundi((lat - low) / (PI / 2.0 - low) * up), 0, up)
			has[i] = old[row * (around + 1) + column]
		out[label] = Marshalls.raw_to_base64(has.compress(FileAccess.COMPRESSION_DEFLATE))
	return out

# ---------- how he moves ----------

func _turned(label: String, _part: Dictionary, at: Vector3, n: Vector3) -> Array:
	if not LIMBS.has(label):
		return []
	return [at + LIMBS[label].out * LIMBS[label].slide, n]

func _plan(label: String) -> Dictionary:
	if label.begins_with("shell"):
		return {"joints": [], "joint": 0.0, "crust": 0.36, "corrupt": 0.26}
	if label == "head":
		return {"joints": [], "joint": 0.0, "crust": 0.34, "corrupt": 0.34}
	return {"joints": [], "joint": 0.0, "crust": 0.32, "corrupt": 0.2}

func _rig(_label: String) -> Dictionary:
	return {}

func _build_upper() -> void:
	pass

# ---------- movement ----------

func can_turn(a: int) -> bool:
	return AREAS[a].turns != "" and total[a][1] > total[a][0] * 0.05

func _slide(label: String, f: float, lift := 0.0) -> void:
	var limb: Dictionary = LIMBS[label]
	parts[label].node.position = limb.out * limb.slide * smoothstep(0.0, 1.0, f) + Vector3(0, lift + _rise, 0)

func pose(a: int, f: float, rise := 0.0, twitch := 0.0) -> void:
	var label: String = AREAS[a].turns
	if label != "":
		_slide(label, f, rise * 9.0 + twitch * sin(_clock * 17.0) * 0.08)

func act_seconds(a: int) -> float:
	return 9.4 if a == HEAD else 8.0

## He works it out in two long pushes with a rest between, the hill lifting a little
## off the limb each time. His head looks slowly about before it lies down.
func perform(a: int, t: float, from: float, to: float) -> float:
	var label: String = AREAS[a].turns
	var one := Beat.ease_to(0.14, 0.42, t)
	var two := Beat.ease_to(0.46, 0.78, t)
	var heft := Beat.swell(0.1, 0.46, t) * 0.7 + Beat.swell(0.42, 0.86, t)
	var far := lerpf(from, to, 0.4 * one + 0.6 * two)
	pose(a, Beat.unsmooth(far), 0.0, Beat.swell(0.0, 0.2, t))
	var node: Node3D = parts[label].node
	node.position.y += 2.6 * Beat.ease_to(0.12, 0.3, t) * (1.0 - Beat.fall(0.7, 0.84, t)) + 0.3 * Beat.swell(0.84, 0.94, t)
	var box: AABB = parts[label].box
	var pivot: Vector3 = box.get_center() - LIMBS[label].out * box.size.length() * 0.3
	var look := 0.09 * (Beat.swell(0.4, 0.66, t) - Beat.swell(0.58, 0.86, t)) * (1.0 if a == HEAD else 0.35)
	var nod_ := 0.05 * heft if a == HEAD else 0.0
	var turned := Basis(Vector3.UP, look) * Basis(Vector3.RIGHT, nod_)
	node.transform = Transform3D(turned, node.position + pivot - turned * pivot)
	for shell: String in ["shell_f", "shell_b"]:
		parts[shell].node.position.y = _rise + 0.9 * heft
	return maxf(0.3 * Beat.swell(0.0, 0.18, t), clampf(heft, 0.0, 1.0))

func settle(a: int) -> void:
	parts[AREAS[a].turns].node.basis = Basis.IDENTITY
	for shell: String in ["shell_f", "shell_b"]:
		parts[shell].node.position.y = _rise
	pose(a, float(turns[a] % 2))

func moving(a: int) -> Array:
	return [AREAS[a].turns] if AREAS[a].turns != "" else []

func stir_pose(a: int, swell: float) -> void:
	if AREAS[a].turns != "":
		pose(a, float(turns[a] % 2), swell * 0.2, swell)
	else:
		parts[AREAS[a].parts[0]].node.position.y = _rise + swell * 0.9

func turn_requires(_a: int) -> Array:
	return []

func turn_words(a: int) -> Array:
	var what: String = "head" if a == HEAD else AREAS[a].name.to_lower()
	if settled_side(a) == 1:
		return ["Ask the wizard to let him draw in his %s" % what, "Wizard: \"Rest, old mountain. Draw in your %s...\"" % what, "He has drawn in his %s." % what]
	return ["Ask the wizard to coax out his %s" % what, "Wizard: \"Stretch, old mountain. Show me your %s...\"" % what,
		"His %s has come out. More of him to clean!" % what]

func watch_spot(a: int) -> Vector3:
	var centre_: Vector3 = centre(a)
	return Vector3(centre_.x + (34.0 if centre_.x >= 0.0 else -34.0), 0.1, centre_.z - 18.0)

func eyes() -> Array:
	var head: Dictionary = parts.head
	var out: Array = []
	for side: float in [-1.0, 1.0]:
		var best := Vector3(0, 0, INF)
		for v: Vector3 in head.vertices:
			if absf(v.x - side * 8.0) < 0.9 and absf(v.y - 9.5) < 0.9 and v.z < best.z:
				best = v
		out.append(head.node.global_transform * (best + Vector3(0, 0, 0.6)))
	return out

func eye_shape(open: float) -> Vector3:
	return Vector3(1.9, lerpf(0.02, 1.0, open), 0.9)

## He stands: the whole mountain rises from the valley floor.
func wake_pose(f: float) -> void:
	_rise = 5.0 * smoothstep(0.0, 1.0, f)
	for a in AREAS.size():
		for label: String in AREAS[a].parts:
			if LIMBS.has(label):
				_slide(label, float(turns[a] % 2))
				parts[label].node.position.y = _rise * (1.0 if label == "head" else 0.3)
			else:
				parts[label].node.position.y = _rise

func ending_views() -> Array:
	return [Vector3(26, 20, -114), Vector3(0, 12, -62), Vector3(130, 80, -130), Vector3(0, 20, 0)]

# ---------- what each region holds ----------

func features() -> Array:
	var out: Array = []
	for s: Array in [["leg_fr", "front right"], ["leg_fl", "front left"], ["leg_br", "back right"], ["leg_bl", "back left"]]:
		out.append(_f("heart_" + s[0], "heart", s[0], [Vector3(0.5, 0.95, 0.5)], "The root sign on his %s leg" % s[1], "The curse around it withers to plain roots.", 900))
		out.append(_f("joint_" + s[0], "joint", s[0], [Vector3(0.5, 0.8, 0.2)], "The sign on his %s knee" % s[1], "The joint grinds free.", 600))
	for s: Array in [["shell_f", "south"], ["shell_b", "north"]]:
		var z := 0.5 if s[0] == "shell_b" else 0.35
		out.append(_f("heart_" + s[0], "heart", s[0], [Vector3(0.22, 0.6, z)], "The %s slope's root sign" % s[1], "The curse around it withers to plain roots.", 1500))
		out.append(_f("chain_" + s[0], "chain", s[0], [Vector3(0.8, 0.5, z), Vector3(0.62, 0.8, z), Vector3(0.35, 0.8, z)], "The %s slope's binding signs" % s[1], "The mountain breathes easier.", 1500))
		out.append(_f("vents_" + s[0], "vent", s[0], [Vector3(0.85, 0.35, z), Vector3(0.15, 0.35, z)], "The %s slope's breathing signs" % s[1], "Warm air rushes out. Step on one and fly.", 700))
	out.append(_f("shrine", "lantern", "shell_f", [Vector3(0.44, 1.0, 0.04), Vector3(0.56, 1.0, 0.04), Vector3(0.5, 1.0, 0.14)], "The summit's flame signs", "The shrine's three lamps burn again.", 2500, {"perk": "magic"}))
	out.append(_f("eagle", "find", "shell_b", [Vector3(0.6, 0.95, 0.3)], "A nest of golden feathers", "You feel lighter on your feet.", 1200, {"perk": "walk"}))
	out.append(_f("anvil", "find", "shell_f", [Vector3(0.5, 0.35, 0.95)], "The first smith's hammer", "Your tools bite harder.", 1200, {"perk": "bite"}))
	out.append(_f("cart", "find", "leg_br", [Vector3(0.5, 0.9, 0.8)], "A pedlar's lost cart", "Its sacks fit inside yours.", 900, {"perk": "bag"}))
	out.append(_f("bell", "find", "leg_fl", [Vector3(0.5, 0.9, 0.8)], "A shepherd's bell", "The pixies come running.", 900, {"perk": "pixie"}))
	out.append(_f("face", "face", "head", [Vector3(0.22, 0.75, 0.2), Vector3(0.78, 0.75, 0.2), Vector3(0.5, 0.8, 0.12)], "The signs on his old face", "He opens one eye a crack, and closes it, content.", 2000))
	return out

func stirrings() -> Array:
	var out: Array = []
	for a in 4:
		out.append({"id": "stir_%d" % a, "area": a, "share": 0.5, "text": "A leg the size of a barn shifts in its sleep."})
	out.append({"id": "stir_south", "area": 4, "share": 0.4, "text": "The hillside heaves: he is breathing."})
	out.append({"id": "stir_north", "area": 5, "share": 0.4, "text": "Stones rattle down the slope as he sighs."})
	out.append({"id": "stir_head", "area": HEAD, "share": 0.5, "text": "His head stirs under the hill."})
	return out
