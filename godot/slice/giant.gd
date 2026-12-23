extends Node3D
## The sleeping giant: stone regions cut from the Meshy model, the moss coat over
## them, and how his hands, arms and legs turn. Moss state is kept per surface
## point, in each region's own space, so it stays put whatever pose he is in.

signal found(area: int, at: Vector3)  # something lay under the moss here

const Growth := preload("res://slice/infestation.gd")

const SHELLS := 8
const UNIT_AREA := 0.25          # square metres of coat in one "moss"
const BUCKET := 1.5
const WIDTH := 256
const FROM := Vector2(-70, -90)  # footprint, for the ground shading
const TO := Vector2(70, 90)
const CELLS := Vector2i(281, 361)

const AREAS := [
	{"name": "Right hand", "parts": ["hand_r"], "turns": "hand_r"},
	{"name": "Left hand", "parts": ["hand_l"], "turns": "hand_l"},
	{"name": "Right arm", "parts": ["forearm_r", "upperarm_r"], "turns": "forearm_r"},
	{"name": "Left arm", "parts": ["forearm_l", "upperarm_l"], "turns": "forearm_l"},
	{"name": "Right leg", "parts": ["leg_r", "foot_r"], "turns": "leg_r"},
	{"name": "Left leg", "parts": ["leg_l", "foot_l"], "turns": "leg_l"},
	{"name": "Chest and belly", "parts": ["torso"], "turns": ""},
	{"name": "Head", "parts": ["head"], "turns": ""},
]
const HEAD := 7

var parts := {}                  # name -> Dictionary
var total: Array = []            # per area: [coat area on side 0, on side 1]
var left: Array = []
var turns: Array = []            # per area: how often it has turned
var joints := {}
var _foot := PackedFloat32Array()
var _rings := {}                 # joint -> {centre, normal}: where the pieces meet
var _sprig: ArrayMesh
var _rock: ShaderMaterial
var _finds := {}                 # part name -> vertex hiding something
var _noise := FastNoiseLite.new()

func _ready() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/giant.json"))
	for key in ["wrist", "elbow"]:
		var at: Array = info.joints_right[key]
		joints[key + "_r"] = Vector3(at[0], at[1], at[2])
		joints[key + "_l"] = Vector3(-at[0], at[1], at[2])
	for key: String in info.rings:
		var c: Array = info.rings[key].centre
		var n: Array = info.rings[key].normal
		_rings[key] = {"centre": Vector3(c[0], c[1], c[2]), "normal": Vector3(n[0], n[1], n[2])}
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
	_close_gaps()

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

func _add_part(label: String, area_index: int) -> void:
	var scene: Node = load("res://assets/giant/%s.glb" % label).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := source.mesh.surface_get_arrays(0)
	scene.free()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var data: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var count := vertices.size()
	var ids := PackedInt32Array()  # which source point each vertex is; -1 on cut faces
	for tag: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
		ids.append(roundi(tag.x) + roundi(tag.y) * 256 - 1)
	var coat := PackedVector2Array()
	for c in data:
		coat.append(Vector2(c.b, c.a))  # thickness, cursed

	var part := {"name": label, "area_index": area_index, "has": PackedByteArray(), "side": PackedByteArray(),
		"buckets": {}, "dirty": false, "sprigs": {}, "origin": Vector3.ZERO, "rig": _rig(label)}
	var node := Node3D.new()
	var flip := Basis.IDENTITY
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
		flip = part.droop[0] * Basis(rig.axis, PI)
		arrays[Mesh.ARRAY_VERTEX] = vertices
	part.node = node

	var stone := ArrayMesh.new()
	stone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = stone
	body_mesh.material_override = _rock
	node.add_child(body_mesh)

	var faces := PackedVector3Array()
	var low := Vector3.ONE * INF
	var high := -low
	for i in indices:
		faces.append(vertices[i])
		low = low.min(vertices[i])
		high = high.max(vertices[i])
	part.box = AABB(low, high - low)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(faces)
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
	part.normals = normals
	part.share = share
	part.coat = coat
	part.ids = ids
	part.has.resize(count)
	part.side.resize(count)
	var pixels := PackedByteArray()
	pixels.resize(WIDTH * ceili(count / float(WIDTH)))
	var find_vertex := -1
	var kind := PackedByteArray()
	kind.resize(count)
	var health := PackedFloat32Array()
	health.resize(count)
	health.fill(1.0)
	if Growth.LAYOUT.has(label):
		for i in count:
			kind[i] = Growth.kind_at(vertices[i] + part.origin, data[i].g, Growth.LAYOUT[label], _rings, _noise)
	part.kind = kind
	part.health = health
	for i in count:
		var at: Vector3 = vertices[i] + part.origin
		var n := normals[i]
		_stamp(at)
		# no moss on the cut faces, or deep in the earth on stone that never turns up
		var turns_over: bool = not part.rig.is_empty() and part.rig.roll
		if data[i].r > 0.5 or (at.y < -1.0 and not turns_over):
			continue
		# count it on the side where it can actually be reached
		var first := reachable(at, n)
		var second := false
		var over_n := Vector3.DOWN
		if not part.rig.is_empty() and part.rig.roll:
			over_n = flip * n
			second = reachable(flip * vertices[i] + part.origin, over_n)
		if not first and not second:
			continue
		var side := 0 if first and (not second or n.y >= over_n.y) else 1
		part.has[i] = 1
		pixels[i] = 255
		part.side[i] = side
		total[area_index][side] += share[i]
		var cell := Vector3i((vertices[i] / BUCKET).floor())
		if not part.buckets.has(cell):
			part.buckets[cell] = PackedInt32Array()
		part.buckets[cell].append(i)
		if find_vertex < 0 and side == 0 and n.y > 0.9 and i > count / 3 and at.y > 2.0:
			find_vertex = i
	if find_vertex >= 0 and not _finds.values().any(func(f): return f[0] == area_index):
		_finds[label] = [area_index, find_vertex]
	part.image = Image.create_from_data(WIDTH, pixels.size() / WIDTH, false, Image.FORMAT_R8, pixels)
	part.texture = ImageTexture.create_from_image(part.image)
	part.pixels = pixels
	_add_coat(part, arrays)
	_add_sprigs(part, data)
	parts[label] = part

## The same surface again, several times, each a little further out.
func _add_coat(part: Dictionary, arrays: Array) -> void:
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
	for s in SHELLS:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/shell.gdshader")
		mat.set_shader_parameter("mask", part.texture)
		mat.set_shader_parameter("layer", float(s) / (SHELLS - 1))
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.node.add_child(node)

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
		if part.has[i] and part.kind[i] != Growth.HARD and rng.randf() < 0.1 + data[i].g * 0.25:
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
	part.node.add_child(node)
	part.multimesh = mm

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
	for name_ in moving(a):
		var rig: Dictionary = parts[name_].rig
		parts[name_].lifter.basis = Basis(rig.axis.cross(Vector3.UP).normalized(), rise * rig.rise)
	var part: Dictionary = parts[label]
	var rig: Dictionary = part.rig
	# the way a real limb rolls: the top of it goes in toward his body, so the
	# right side and the left side mirror each other (turning back unwinds it)
	var inward := -signf(rig.pivot.x) * signf(-rig.axis.z)
	part.roll.basis = Basis(part.droop[1], part.droop[2] * smoothstep(0.0, 1.0, f)) * Basis(rig.axis, inward * PI * f + twitch * sin(Time.get_ticks_msec() * 0.02) * 0.06)

## Everything that moves when an area turns: the piece that spins, and whatever
## swings up with it so no joint comes apart.
func moving(a: int) -> Array:
	var label: String = AREAS[a].turns
	if label.begins_with("hand"):
		return [label, label.replace("hand", "forearm")]
	if label.begins_with("forearm"):
		return [label, label.replace("forearm", "hand")]
	if label.begins_with("leg"):
		return [label, label.replace("leg", "foot")]
	return []

# ---------- cleaning ----------

## Removes the coat around `centre` on surfaces facing like `facing`.
## Returns {area, points, colours} for what actually came off.
## `inside` can narrow the shape: it gets a world position and says yes or no.
## `bite` is {left, tool}: the square metres this use can still lift, shared by
## every call of the same use. Nearest comes off first and tough growth costs
## more. Without a bite everything in reach comes off.
func scrape(centre: Vector3, radius: float, facing: Vector3, allowed := Callable(), inside := Callable(), bite := {}) -> Dictionary:
	var result := {"area": 0.0, "worth": 0.0, "points": [], "colours": [], "tough": 0, "kind": 0}
	var reached: Array = []  # [distance, part, vertex]
	for part in parts.values():
		if allowed.is_valid() and not allowed.call(part.area_index):
			continue
		var space: Transform3D = part.node.global_transform
		var here: Vector3 = space.affine_inverse() * centre
		if not part.box.grow(radius).has_point(here):
			continue
		var turn: Vector3 = space.basis.inverse() * facing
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
						if gap > radius or part.normals[i].dot(turn) < 0.1:
							continue
						var world: Vector3 = space * v
						if not reachable(world, space.basis * part.normals[i]) or (inside.is_valid() and not inside.call(world)):
							continue
						reached.append([gap, part, i])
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
			var cost: float = clampf(part.share[i], 0.001, 1.2) * Growth.TYPES[k].toughness / liked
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
		if result.points.size() < 12 and i % 5 == 0:
			result.points.append(part.node.global_transform * part.vertices[i])
			result.colours.append(part.coat[i].y > 0.5)
	return result

## Moss against the ground or facing it cannot be worked on until he turns.
func reachable(world: Vector3, normal: Vector3) -> bool:
	return world.y > 0.2 and normal.y > -0.45

func _clear(part: Dictionary, i: int, quiet := false) -> void:
	part.has[i] = 0
	part.pixels[i] = 0
	part.dirty = true
	var a: int = part.area_index
	var side: int = part.side[i]
	left[a][side] = maxf(left[a][side] - part.share[i], 0.0)
	if part.sprigs.has(i):
		part.multimesh.set_instance_transform(part.sprigs[i], Transform3D(Basis().scaled(Vector3.ZERO), part.vertices[i]))
	if not quiet and _finds.has(part.name) and _finds[part.name][1] == i:
		found.emit(a, part.node.global_transform * part.vertices[i])

func _process(_delta: float) -> void:
	for part in parts.values():
		if part.dirty:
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

## Share of the coat already gone from around one point of a piece.
func cleared_around(label: String, i: int, reach: float) -> float:
	var part: Dictionary = parts[label]
	var all := 0.0
	var gone := 0.0
	for j in part.vertices.size():
		if part.share[j] > 0.0 and part.side[j] == part.side[i] and part.vertices[j].distance_to(part.vertices[i]) < reach and part.normals[j].dot(part.normals[i]) > 0.3:
			all += part.share[j]
			if not part.has[j]:
				gone += part.share[j]
	return gone / maxf(all, 0.001)

func centre(a: int) -> Vector3:
	var sum := Vector3.ZERO
	for label in AREAS[a].parts:
		var part: Dictionary = parts[label]
		sum += part.node.global_transform * part.box.get_center()
	return sum / AREAS[a].parts.size()

# ---------- saving ----------

func save_state() -> Dictionary:
	var data := {"buried": "1", "cut": "2"}  # which rules this save was made under
	for label in parts:
		data[label] = Marshalls.raw_to_base64(parts[label].has.compress(FileAccess.COMPRESSION_DEFLATE))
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
				_clear(part, i, true)
	return true

## Saves from before the joints were recut list moss against the old pieces.
## Carry each entry over to the point of the new piece that stands where it did.
func _from_old_cut(data: Dictionary) -> Dictionary:
	if data.has("cut"):
		return data
	var points: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/moss_points.json"))
	var moss := {}  # source point -> still mossy
	for label: String in data:
		var table: Dictionary = points.old
		if label.begins_with("leg_") and not data.has("foot_" + label.right(1)):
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
