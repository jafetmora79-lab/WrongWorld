extends "res://slice/giant.gd"
## The Mountain Guardian: a stone turtle with a hillside for a shell. Its shapes
## are built here in code. His legs and head start tucked under the shell, and the
## wizard coaxes them out, which uncovers the parts that were hidden.

const SHELL := Vector3(38, 30, 50)     # half width, height, half length
const RIM := 3.0
const LIMBS := {
	"leg_fr": {"at": Vector3(32, 6, -29), "size": Vector3(10.5, 8.5, 21), "out": Vector3(0.75, 0, -0.66), "slide": 11.0},
	"leg_fl": {"at": Vector3(-32, 6, -29), "size": Vector3(10.5, 8.5, 21), "out": Vector3(-0.75, 0, -0.66), "slide": 11.0},
	"leg_br": {"at": Vector3(32, 6, 29), "size": Vector3(10.5, 8.5, 21), "out": Vector3(0.75, 0, 0.66), "slide": 11.0},
	"leg_bl": {"at": Vector3(-32, 6, 29), "size": Vector3(10.5, 8.5, 21), "out": Vector3(-0.75, 0, 0.66), "slide": 11.0},
	"head": {"at": Vector3(0, 11, -47), "size": Vector3(11, 10, 16), "out": Vector3(0, 0, -1), "slide": 16.0},
}

var _rise := 0.0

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

func hardness(_a: int) -> float:
	return 4.5                   # mountain stone holds on far harder

func places() -> Dictionary:
	var cauldrons: Array = []
	for n in 12:
		var angle := TAU * n / 12.0 + 0.26
		cauldrons.append(Vector3(cos(angle) * 68.0, 0, sin(angle) * 80.0))
	cauldrons.append_array([Vector3(48, 0, 0), Vector3(-48, 0, 0), Vector3(0, 0, 62)])
	return {"bench": Vector3(68, 0, -30), "start": Vector3(80, 0.1, -36), "wizard": Vector3(73.5, 0, -30), "cauldrons": cauldrons}

func _load_info() -> void:
	pass

# ---------- what makes him a creature ----------

func _ready() -> void:
	super()
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("8a7358")
	stone.roughness = 0.9
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2a1d14")
	for label: String in LIMBS:
		var limb: Dictionary = LIMBS[label]
		var out: Vector3 = limb.out
		var side := out.cross(Vector3.UP)
		var node: Node3D = parts[label].node
		var turn := Basis(Vector3.UP, atan2(-out.x, -out.z))
		if label == "head":
			# heavy closed lids, a brow over each, and the line of his mouth
			for x: float in [-1.0, 1.0]:
				var at: Vector3 = limb.at + Vector3(x * 4.6, 5.6, -12.6)
				_lump(node, stone, at + Vector3(0, 1.1, 0), Vector3(3.4, 1.2, 2.0), Basis(Vector3.FORWARD, x * 0.2))
				_lump(node, dark, at + Vector3(0, -0.2, -0.3), Vector3(2.4, 0.28, 0.8), Basis(Vector3.FORWARD, -x * 0.12))
			_lump(node, dark, limb.at + Vector3(0, -2.2, -15.4), Vector3(6.0, 0.4, 1.0), Basis.IDENTITY)
		else:
			for k in [-1.0, 0.0, 1.0]:  # three blunt claws
				var at: Vector3 = limb.at + out * (limb.size.z - 0.8) + side * k * 5.0
				at.y = 1.4
				_lump(node, stone, at, Vector3(1.9, 1.9, 3.6), turn)

func _lump(parent: Node3D, mat: Material, at: Vector3, size: Vector3, turn: Basis) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 6
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = mat
	node.transform = Transform3D(turn.scaled_local(size), at)
	parent.add_child(node)

# ---------- shapes ----------

## A lumpy dome or boulder as mesh arrays. `half` keeps only one end of the shell.
func _mesh_arrays(label: String) -> Array:
	var dome := label.begins_with("shell")
	var size: Vector3 = SHELL if dome else LIMBS[label].size
	var centre: Vector3 = Vector3(0, RIM, 0) if dome else LIMBS[label].at
	var turn := Basis.IDENTITY
	if not dome:
		var out: Vector3 = LIMBS[label].out
		turn = Basis(Vector3.UP, atan2(-out.x, -out.z))
	var around := 180 if dome else 68
	var up := 96 if dome else 48
	var from := 0.0 if label != "shell_b" else PI
	var sweep := TAU if not dome else PI
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	var bumps := FastNoiseLite.new()
	bumps.seed = 21
	bumps.frequency = 0.11
	var low := 0.0 if dome else -PI / 2.0
	for j in up + 1:
		var lat := lerpf(low, PI / 2.0, float(j) / up)
		for i in around + 1:
			var lon := from + sweep * i / around
			var unit := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			var local: Vector3 = unit * size
			var normal: Vector3 = (unit / size).normalized()
			var world: Vector3 = centre + turn * local
			# great plates of stone, stepped so there are ledges to stand on
			var n := bumps.get_noise_3dv(world)
			var plate := floorf(n * 5.0) / 5.0
			var lift := (plate * 2.6 + bumps.get_noise_3dv(world * 3.5) * 0.35) * (1.0 - smoothstep(1.25, PI / 2.0, lat))
			world += turn * normal * lift
			vertices.append(world)
			normals.append(turn * normal)
			var crevice := clampf(1.0 - absf(fposmod(n * 5.0, 1.0) - 0.5) * 2.0, 0.0, 1.0)
			crevice = 1.0 - smoothstep(0.0, 0.3, crevice)
			var bare := 1.0 if dome and _in_tucked_limb(world) else 0.0
			var cursed := 1.0 if bumps.get_noise_3dv(world * 0.6 + Vector3.ONE * 33.0) > 0.18 else 0.0
			colours.append(Color(bare, crevice * 0.8, 0.22 + crevice * 0.18, cursed))
			uv.append(Vector2(lon * size.x, lat * size.y) * 0.05)
			ids.append(Vector2.ZERO)
	var row := around + 1
	for j in up:
		for i in around:
			var a := j * row + i
			indices.append_array([a, a + 1, a + row, a + 1, a + row + 1, a + row])
	if dome:  # the flat end where the two slopes meet is hidden inside the other
		pass
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = ids
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

func _in_tucked_limb(at: Vector3) -> bool:
	for label: String in LIMBS:
		var limb: Dictionary = LIMBS[label]
		var out: Vector3 = limb.out
		var local: Vector3 = Basis(Vector3.UP, atan2(-out.x, -out.z)).inverse() * (at - limb.at)
		if (local / limb.size).length() < 0.95:
			return true
	return false

func _under_shell(at: Vector3) -> bool:
	var p := Vector3(at.x / SHELL.x, maxf(at.y - RIM, 0.0) / SHELL.y, at.z / SHELL.z)
	return p.length() < 0.95

## Nothing can be worked while it is still hidden under the shell.
func reachable(world: Vector3, normal: Vector3) -> bool:
	return world.y > 0.2 and normal.y > -0.45 and not _under_shell(world - Vector3(0, _rise, 0))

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
		_slide(label, f, rise * 9.0 + twitch * sin(Time.get_ticks_msec() * 0.02) * 0.2)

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
	return ["Ask the wizard to coax out his %s" % what, "Wizard: \"Stretch, old mountain. Show me your %s...\"" % what,
		"His %s has come out. More of him to clean!" % what]

func watch_spot(a: int) -> Vector3:
	var centre_: Vector3 = centre(a)
	return Vector3(centre_.x + (34.0 if centre_.x >= 0.0 else -34.0), 0.1, centre_.z - 18.0)

func eyes() -> Array:
	var at: Vector3 = LIMBS.head.at + LIMBS.head.out * (LIMBS.head.slide + 11.5) + Vector3(0, 3.5, 0)
	return [at + Vector3(-3.5, 0, 0), at + Vector3(3.5, 0, 0)]

## He stands: the whole mountain rises from the valley floor.
func wake_pose(f: float) -> void:
	_rise = 9.0 * smoothstep(0.0, 1.0, f)
	for a in AREAS.size():
		for label: String in AREAS[a].parts:
			if LIMBS.has(label):
				_slide(label, float(turns[a] % 2))
				parts[label].node.position.y = _rise * 0.55
			else:
				parts[label].node.position.y = _rise

func ending_views() -> Array:
	return [Vector3(26, 30, -92), Vector3(0, 18, -40), Vector3(130, 80, -130), Vector3(0, 20, 0)]

# ---------- what each region holds ----------

func features() -> Array:
	var out: Array = []
	for s: Array in [["leg_fr", "front right"], ["leg_fl", "front left"], ["leg_br", "back right"], ["leg_bl", "back left"]]:
		out.append(_f("heart_" + s[0], "heart", s[0], [Vector3(0.5, 0.95, 0.5)], "Moss heart in his %s leg" % s[1], "The curse around it withers to plain roots.", 900))
		out.append(_f("joint_" + s[0], "joint", s[0], [Vector3(0.5, 0.8, 0.2)], "His %s knee" % s[1], "The joint grinds free.", 600))
	for s: Array in [["shell_f", "south"], ["shell_b", "north"]]:
		var z := 0.3 if s[0] == "shell_b" else 0.7
		out.append(_f("heart_" + s[0], "heart", s[0], [Vector3(0.22, 0.6, z)], "The %s slope's heart" % s[1], "The curse around it withers to plain roots.", 1500))
		out.append(_f("chain_" + s[0], "chain", s[0], [Vector3(0.75, 0.55, z), Vector3(0.5, 0.85, z), Vector3(0.3, 0.9, z)], "The %s slope's chain" % s[1], "The mountain breathes easier.", 1500))
		out.append(_f("vents_" + s[0], "vent", s[0], [Vector3(0.85, 0.35, z), Vector3(0.15, 0.35, z)], "The %s slope's breath" % s[1], "Warm air rushes out. Step on a pore and fly.", 700))
	out.append(_f("shrine", "lantern", "shell_f", [Vector3(0.4, 1.0, 0.95), Vector3(0.6, 1.0, 0.95), Vector3(0.5, 1.0, 0.8)], "The summit shrine", "Its three lamps burn again.", 2500, {"perk": "magic"}))
	out.append(_f("eagle", "find", "shell_b", [Vector3(0.6, 0.95, 0.3)], "A nest of golden feathers", "You feel lighter on your feet.", 1200, {"perk": "walk"}))
	out.append(_f("anvil", "find", "shell_f", [Vector3(0.7, 0.7, 0.4)], "The first smith's hammer", "Your tools bite harder.", 1200, {"perk": "bite"}))
	out.append(_f("cart", "find", "leg_br", [Vector3(0.5, 0.9, 0.8)], "A pedlar's lost cart", "Its sacks fit inside yours.", 900, {"perk": "bag"}))
	out.append(_f("bell", "find", "leg_fl", [Vector3(0.5, 0.9, 0.8)], "A shepherd's bell", "The pixies come running.", 900, {"perk": "pixie"}))
	out.append(_f("face", "face", "head", [Vector3(0.3, 0.8, 0.2), Vector3(0.7, 0.8, 0.2), Vector3(0.5, 0.9, 0.35)], "The old mountain's face", "He opens one eye a crack, and closes it, content.", 2000))
	return out

func stirrings() -> Array:
	var out: Array = []
	for a in 4:
		out.append({"id": "stir_%d" % a, "area": a, "share": 0.5, "text": "A leg the size of a barn shifts in its sleep."})
	out.append({"id": "stir_south", "area": 4, "share": 0.4, "text": "The hillside heaves: he is breathing."})
	out.append({"id": "stir_north", "area": 5, "share": 0.4, "text": "Stones rattle down the slope as he sighs."})
	out.append({"id": "stir_head", "area": HEAD, "share": 0.5, "text": "His head stirs under the hill."})
	return out
