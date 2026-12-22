extends Node3D
## The sleeping giant: stone regions cut from the Meshy model, the moss coat over
## them, and how his right hand turns. Moss state is kept per surface point, in each
## region's own space, so it stays put whatever pose he is in.
## Only the right hand can be cleaned in this slice; the rest wears its coat.

const REGIONS := ["hand_r", "hand_l", "forearm_r", "forearm_l", "upperarm_r", "upperarm_l", "leg_r", "leg_l", "torso", "head"]
const PLAYABLE := "hand_r"
const SHELLS := 8
const UNIT_AREA := 0.25          # square metres of coat in one "moss"
const BUCKET := 0.8
const WIDTH := 256
const FROM := Vector2(-70, -90)  # footprint, for the ground shading
const TO := Vector2(70, 90)
const CELLS := Vector2i(281, 361)

var parts: Array = []
var turned := 0.0                 # 0 palm up, 1 back of the hand up
var total := [0.0, 0.0]           # coat area on the palm and on the back
var left := [0.0, 0.0]
var wrist := Vector3.ZERO
var elbow := Vector3.ZERO
var _axis := Vector3.FORWARD      # from elbow to wrist
var _forearm := Node3D.new()      # pitches about the elbow
var _turner := Node3D.new()       # rolls about the wrist
var _rest_lift := 0.0             # keeps the turned hand from sinking
var _foot := PackedFloat32Array()
var _sprig: ArrayMesh
var _rock: ShaderMaterial

func _ready() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/giant.json"))
	wrist = Vector3(info.joints_right.wrist[0], info.joints_right.wrist[1], info.joints_right.wrist[2])
	elbow = Vector3(info.joints_right.elbow[0], info.joints_right.elbow[1], info.joints_right.elbow[2])
	_axis = (wrist - elbow).normalized()
	_forearm.position = elbow
	add_child(_forearm)
	_turner.position = wrist - elbow
	_forearm.add_child(_turner)
	_sprig = _make_sprig()
	_rock = ShaderMaterial.new()
	_rock.shader = load("res://slice/rock.gdshader")
	_rock.set_shader_parameter("stone", load("res://assets/giant/stone.jpg"))
	_foot.resize(CELLS.x * CELLS.y)
	_foot.fill(-1.0)
	for label in REGIONS:
		_add_part(label)
	_close_gaps()
	pose(0.0)

func _add_part(label: String) -> void:
	var scene: Node = load("res://assets/giant/%s.glb" % label).instantiate()
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var arrays := source.mesh.surface_get_arrays(0)
	scene.free()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var data: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var count := vertices.size()
	var coat := PackedVector2Array()
	for c in data:
		coat.append(Vector2(c.b, c.a))  # thickness, cursed

	# the hand and forearm hang from their joints; everything else lies still
	var node := Node3D.new()
	var origin := Vector3.ZERO
	if label == "hand_r":
		origin = wrist
		_turner.add_child(node)
	elif label == "forearm_r":
		origin = elbow
		_forearm.add_child(node)
	else:
		add_child(node)
	if origin != Vector3.ZERO:
		for i in count:
			vertices[i] -= origin
		arrays[Mesh.ARRAY_VERTEX] = vertices

	var stone := ArrayMesh.new()
	stone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = stone
	body_mesh.material_override = _rock
	node.add_child(body_mesh)

	var faces := PackedVector3Array()
	for i in indices:
		faces.append(vertices[i])
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(faces)
	shape.shape = concave
	body.add_child(shape)
	node.add_child(body)

	# how much surface each point stands for
	var area := PackedFloat32Array()
	area.resize(count)
	for t in range(0, indices.size(), 3):
		var a := vertices[indices[t]]
		var share := (vertices[indices[t + 1]] - a).cross(vertices[indices[t + 2]] - a).length() / 6.0
		for k in 3:
			area[indices[t + k]] += share

	# how far to raise the turned hand so that it does not sink
	if label == PLAYABLE:
		var flipped := Basis(_axis, PI)
		var lowest := INF
		for v in vertices:
			lowest = minf(lowest, (flipped * v).y + wrist.y)
		_rest_lift = maxf(-1.2 - lowest, 0.0)

	var part := {"name": label, "node": node, "origin": origin, "vertices": vertices, "normals": normals,
		"area": area, "coat": coat, "has": PackedByteArray(), "side": PackedByteArray(), "buckets": {},
		"dirty": false, "sprigs": {}}
	part.has.resize(count)
	part.side.resize(count)
	var pixels := PackedByteArray()
	pixels.resize(WIDTH * ceili(count / float(WIDTH)))
	for i in count:
		var at := vertices[i] + origin
		var n := normals[i]
		_stamp(at)
		# no moss on the cut faces or deep in the earth
		if data[i].r > 0.5 or at.y < -1.0:
			continue
		part.has[i] = 1
		pixels[i] = 255
		if label != PLAYABLE:
			continue
		# count it on the side where it can actually be reached
		var flipped := Basis(_axis, PI)
		var over := flipped * (at - wrist) + wrist + Vector3(0, _rest_lift, 0)
		var over_n := flipped * n
		var first := reachable(at, n)
		var second := reachable(over, over_n)
		if not first and not second:
			part.has[i] = 0
			pixels[i] = 0
			continue
		var side := 0 if first and (not second or n.y >= over_n.y) else 1
		part.side[i] = side
		total[side] += area[i]
		var cell := Vector3i((vertices[i] / BUCKET).floor())
		if not part.buckets.has(cell):
			part.buckets[cell] = PackedInt32Array()
		part.buckets[cell].append(i)
	left = total.duplicate()
	part.image = Image.create_from_data(WIDTH, pixels.size() / WIDTH, false, Image.FORMAT_R8, pixels)
	part.texture = ImageTexture.create_from_image(part.image)
	part.pixels = pixels

	_add_coat(part, arrays)
	_add_sprigs(part, data)
	parts.append(part)

## The same surface again, several times, each a little further out.
func _add_coat(part: Dictionary, arrays: Array) -> void:
	var shell := []
	shell.resize(Mesh.ARRAY_MAX)
	shell[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	shell[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	shell[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var lookup := PackedVector2Array()
	for i in part.vertices.size():
		lookup.append(Vector2(i % WIDTH, i / WIDTH))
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
	rng.seed = 100 + parts.size()
	var chosen: Array[int] = []
	for i in part.vertices.size():
		# thicker in crevices, sparse on open stone
		if part.has[i] and rng.randf() < 0.1 + data[i].g * 0.25:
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
	node.visibility_range_end = 110.0
	part.node.add_child(node)
	part.multimesh = mm

# ---------- posing ----------

## 0 is how he lies, 1 is turned over. `rise` 0..1 lifts the forearm off the ground.
func pose(f: float, rise := 0.0, twitch := 0.0) -> void:
	turned = f
	var out := _axis.cross(Vector3.UP).normalized()
	_forearm.basis = Basis(out, rise * 0.4)
	var roll := PI * f + twitch * sin(Time.get_ticks_msec() * 0.02) * 0.06
	_turner.basis = Basis(_axis, roll)
	_turner.position = wrist - elbow + Vector3(0, _rest_lift * smoothstep(0.0, 1.0, f), 0)

func settled_side() -> int:
	return 1 if turned > 0.5 else 0

# ---------- cleaning ----------

## Removes the coat around `centre` on surfaces facing like `facing`.
## Returns {area, points} for what actually came off. Nothing comes off through stone.
func scrape(centre: Vector3, radius: float, facing: Vector3, limit_area := INF) -> Dictionary:
	var result := {"area": 0.0, "points": [], "colours": []}
	for part in parts:
		if part.name != PLAYABLE:
			continue
		var space: Transform3D = part.node.global_transform
		var here: Vector3 = space.affine_inverse() * centre
		var turn: Vector3 = space.basis.inverse() * facing
		var low := Vector3i(((here - Vector3.ONE * radius) / BUCKET).floor())
		var high := Vector3i(((here + Vector3.ONE * radius) / BUCKET).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					for i in part.buckets.get(Vector3i(x, y, z), []):
						if not part.has[i] or result.area >= limit_area:
							continue
						var v: Vector3 = part.vertices[i]
						if v.distance_to(here) > radius or part.normals[i].dot(turn) < 0.1:
							continue
						var world: Vector3 = space * v
						if not reachable(world, space.basis * part.normals[i]):
							continue
						_clear(part, i)
						result.area += part.area[i]
						if result.points.size() < 12 and i % 5 == 0:
							result.points.append(world)
							result.colours.append(part.coat[i].y > 0.5)
	return result

## Moss against the ground or facing it cannot be worked on until he turns.
func reachable(world: Vector3, normal: Vector3) -> bool:
	return world.y > 0.2 and normal.y > -0.45

func _clear(part: Dictionary, i: int) -> void:
	part.has[i] = 0
	part.pixels[i] = 0
	part.dirty = true
	if part.name != PLAYABLE:
		return
	var side: int = part.side[i]
	left[side] = maxf(left[side] - part.area[i], 0.0)
	if part.sprigs.has(i):
		part.multimesh.set_instance_transform(part.sprigs[i], Transform3D(Basis().scaled(Vector3.ZERO), part.vertices[i]))

func _process(_delta: float) -> void:
	for part in parts:
		if part.dirty:
			part.dirty = false
			part.image.set_data(WIDTH, part.image.get_height(), false, Image.FORMAT_R8, part.pixels)
			part.texture.update(part.image)

func clean_share(side: int) -> float:
	return 1.0 - left[side] / maxf(total[side], 0.001)

## The last scraps drop off by themselves, so nobody has to hunt for them.
func shed(side: int) -> float:
	var area: float = left[side]
	for part in parts:
		if part.name != PLAYABLE:
			continue
		for i in part.vertices.size():
			if part.has[i] and part.side[i] == side:
				_clear(part, i)
	left[side] = 0.0
	return area

## The nearest spot still mossy on the side that is up, for pointing the way.
func find_moss(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for part in parts:
		if part.name != PLAYABLE:
			continue
		var space: Transform3D = part.node.global_transform
		for i in range(0, part.vertices.size(), 3):
			if part.has[i]:
				var world: Vector3 = space * part.vertices[i]
				if reachable(world, space.basis * part.normals[i]) and world.distance_squared_to(from) < best.distance_squared_to(from):
					best = world
	return best

# ---------- saving ----------

func _playable() -> Dictionary:
	return parts[REGIONS.find(PLAYABLE)]

func save_state() -> Dictionary:
	return {PLAYABLE: Marshalls.raw_to_base64(_playable().has.compress(FileAccess.COMPRESSION_DEFLATE))}

func load_state(data: Dictionary) -> bool:
	var part := _playable()
	var packed := Marshalls.base64_to_raw(data.get(PLAYABLE, ""))
	if packed.is_empty():
		return false
	var has := packed.decompress(part.has.size(), FileAccess.COMPRESSION_DEFLATE)
	if has.size() != part.has.size():
		return false
	for i in part.vertices.size():
		if part.has[i] and not has[i]:
			_clear(part, i)
	return true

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
