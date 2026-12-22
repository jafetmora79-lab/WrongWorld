extends Node3D
## The sleeping giant, lying on his back, and the coat of cursed moss on him.
## His body is a height field made from rounded limbs, so all of it can be walked on.

const CELL := 0.7
const FROM := Vector2(-46, -34)
const TO := Vector2(46, 150)
const SPACING := 0.72
const CHUNK := 14.0
const BUCKET := 2.0

var _limbs: Array = []           # [a, b, radius_a, radius_b, height_a, height_b]
var _nx := 0
var _nz := 0
var _heights := PackedFloat32Array()

var positions := PackedVector3Array()
var here: Array[bool] = []
var remaining := 0
var tuft_mesh: ArrayMesh
var _chunk_of: Array[MultiMesh] = []
var _slot_of := PackedInt32Array()
var _buckets := {}

func _ready() -> void:
	_shape_body()
	_sample_heights()
	_build_stone()
	_build_moss()
	_build_face()

func _limb(a: Vector2, b: Vector2, ra: float, rb: float, ha: float, hb: float) -> void:
	_limbs.append([a, b, ra, rb, ha, hb])

func _shape_body() -> void:
	# fingertips of his right hand are at z = 0; his head is far away at z = 125
	for side in [-1.0, 1.0]:
		var x: float = side * 29.0
		var fingers := [[-5.4, 3.0, 1.9], [-1.8, 0.0, 2.1], [1.9, 0.8, 2.0], [5.4, 4.0, 1.8]]
		for f in fingers:
			_limb(Vector2(x + f[0] * 1.15, f[1]), Vector2(x + f[0] * 0.75, 15), f[2] * 0.85, f[2], 1.6, 2.6)
		_limb(Vector2(x - side * 7.0, 13), Vector2(x - side * 11.0, 7), 2.6, 1.9, 2.2, 1.5)   # thumb
		_limb(Vector2(x, 17), Vector2(x, 23), 8.0, 7.0, 3.8, 3.6)                              # palm
		_limb(Vector2(x, 27), Vector2(x * 0.96, 52), 5.2, 6.8, 3.4, 5.4)                       # forearm
		_limb(Vector2(x * 0.96, 52), Vector2(x * 0.72, 86), 6.8, 8.0, 5.4, 7.5)                # upper arm
		_limb(Vector2(x * 0.72, 88), Vector2(side * 9.0, 92), 9.5, 10.0, 8.5, 10.0)            # shoulder
		_limb(Vector2(side * 9.0, 46), Vector2(side * 11.0, 14), 9.5, 6.5, 7.5, 5.0)           # thigh
		_limb(Vector2(side * 11.0, 14), Vector2(side * 12.0, -18), 6.5, 4.6, 5.0, 3.4)         # shin
		_limb(Vector2(side * 12.0, -21), Vector2(side * 14.0, -27), 5.5, 4.5, 4.5, 5.5)        # foot
	_limb(Vector2(0, 46), Vector2(0, 66), 17, 16, 9.0, 8.5)      # hips and belly
	_limb(Vector2(0, 70), Vector2(0, 92), 18, 20, 9.5, 14.0)     # chest
	_limb(Vector2(0, 98), Vector2(0, 108), 7, 7, 8.0, 8.0)       # neck
	_limb(Vector2(0, 118), Vector2(0, 130), 13, 12, 15.0, 14.0)  # head
	_limb(Vector2(0, 117), Vector2(0, 124), 2.0, 3.0, 22.0, 19.0) # nose
	for side in [-1.0, 1.0]:
		_limb(Vector2(side * 2.5, 126.5), Vector2(side * 8.0, 125), 2.3, 1.7, 20.0, 17.0)  # brows
		_limb(Vector2(side * 3.8, 121.8), Vector2(side * 6.2, 121.6), 2.3, 2.1, 17.6, 16.6) # eyelids
		_limb(Vector2(side * 1.2, 117), Vector2(side * 2.4, 116.6), 1.5, 1.1, 17.2, 15.5)   # nostrils
		_limb(Vector2(side * 8.5, 118), Vector2(side * 6.5, 115), 3.5, 2.5, 14.8, 13.8)     # cheeks
	_limb(Vector2(-3.4, 112.2), Vector2(3.4, 112.2), 1.4, 1.4, 17.4, 17.4)                # upper lip
	_limb(Vector2(-2.8, 109.4), Vector2(2.8, 109.4), 1.5, 1.5, 16.2, 16.2)                # lower lip

func _raw_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 0.0
	for l in _limbs:
		var a: Vector2 = l[0]
		var ab: Vector2 = l[1] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var r := lerpf(l[2], l[3], t)
		var d := p.distance_to(a + ab * t)
		if d < r:
			var h: float = lerpf(l[4], l[5], t) * pow(1.0 - pow(d / r, 2.0), 0.7)
			# smooth joins between limbs
			var k := 0.9
			var mix := maxf(k - absf(best - h), 0.0) / k
			best = maxf(best, h) + (mix * mix * k * 0.25 if best > 0.3 and h > 0.3 else 0.0)
	return best

func _sample_heights() -> void:
	_nx = int((TO.x - FROM.x) / CELL) + 1
	_nz = int((TO.y - FROM.y) / CELL) + 1
	_heights.resize(_nx * _nz)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.11
	noise.fractal_octaves = 4
	for j in _nz:
		for i in _nx:
			var x := FROM.x + i * CELL
			var z := FROM.y + j * CELL
			var h := _raw_height(x, z)
			if h > 0.0:
				# his face is smooth so that it reads clearly
				h += noise.get_noise_2d(x, z) * minf(h * 0.3, 0.7) * (0.12 if _face_is_here(x, z) else 1.0)
			_heights[j * _nx + i] = h if h > 0.05 else -0.4

func height(x: float, z: float) -> float:
	var fx := clampf((x - FROM.x) / CELL, 0.0, _nx - 1.001)
	var fz := clampf((z - FROM.y) / CELL, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var top := lerpf(_heights[j * _nx + i], _heights[j * _nx + i + 1], fx - i)
	var bottom := lerpf(_heights[(j + 1) * _nx + i], _heights[(j + 1) * _nx + i + 1], fx - i)
	return lerpf(top, bottom, fz - j)

func normal(x: float, z: float) -> Vector3:
	var e := 0.5
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

func _build_stone() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in _nz:
		for i in _nx:
			# darken creases: points lower than their surroundings see less sky
			var around := 0.0
			for o in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2)]:
				around += _heights[clampi(j + o.y, 0, _nz - 1) * _nx + clampi(i + o.x, 0, _nx - 1)]
			var shade := clampf(1.0 - (around / 8.0 - _heights[j * _nx + i]) * 0.55, 0.45, 1.0)
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(Vector3(FROM.x + i * CELL, _heights[j * _nx + i], FROM.y + j * CELL))
	for j in _nz - 1:
		for i in _nx - 1:
			var a := j * _nx + i
			if maxf(maxf(_heights[a], _heights[a + 1]), maxf(_heights[a + _nx], _heights[a + _nx + 1])) <= 0.0:
				continue
			for v in [a, a + 1, a + _nx + 1, a, a + _nx + 1, a + _nx]:
				st.add_index(v)
	st.generate_normals()
	var mesh := st.commit()
	var body := MeshInstance3D.new()
	body.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/stone.gdshader")
	body.material_override = mat
	add_child(body)
	body.create_trimesh_collision()

## A soft cushion of moss: a lumpy dome covered in tiny fronds.
func _make_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var around := 9
	var rings := [[0.56, -0.05, 0.5], [0.45, 0.13, 0.78], [0.25, 0.25, 1.0]]
	var points := []
	for r in rings:
		var ring := []
		for k in around:
			var angle := k * TAU / around + rng.randf_range(-0.15, 0.15)
			var out: float = r[0] * rng.randf_range(0.85, 1.15)
			ring.append([Vector3(cos(angle) * out, r[1] * rng.randf_range(0.75, 1.25), sin(angle) * out), r[2]])
		points.append(ring)
	var top := [Vector3(0, 0.3, 0), 1.08]
	var faces := []
	for level in 2:
		for k in around:
			var n := (k + 1) % around
			faces.append([points[level][k], points[level][n], points[level + 1][n]])
			faces.append([points[level][k], points[level + 1][n], points[level + 1][k]])
	for k in around:
		faces.append([points[2][k], points[2][(k + 1) % around], top])
	for face in faces:
		for corner in face:
			var at: Vector3 = corner[0]
			st.set_color(Color.WHITE * float(corner[1]))
			st.set_uv(Vector2(0, clampf(at.y * 2.0, 0.0, 1.0)))
			st.set_normal((at + Vector3(0, 0.22, 0)).normalized())
			st.add_vertex(at)
	# fuzz
	for n in 34:
		var angle := rng.randf() * TAU
		var spread := sqrt(rng.randf()) * 0.46
		var root := Vector3(cos(angle) * spread, 0.3 - spread * spread * 1.3, sin(angle) * spread)
		var lean := Vector3(cos(angle), 0, sin(angle)) * spread * 0.22
		var tip := root + lean + Vector3.UP * rng.randf_range(0.03, 0.09)
		var side := Vector3(-sin(angle), 0, cos(angle)) * rng.randf_range(0.03, 0.055)
		var shade := rng.randf_range(0.9, 1.25)
		for corner in [[root - side, 0.8], [root + side, 0.8], [tip, 1.35]]:
			st.set_color(Color.WHITE * (corner[1] * shade))
			st.set_uv(Vector2(0, 1.0))
			st.set_normal((root + Vector3(0, 0.4, 0)).normalized())
			st.add_vertex(corner[0])
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/moss.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh

func _face_is_here(x: float, z: float) -> bool:
	return z > 112.0 and z < 130.0 and absf(x) < 9.5

func _build_moss() -> void:
	tuft_mesh = _make_tuft()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var patches := FastNoiseLite.new()
	patches.seed = 9
	patches.frequency = 0.07
	var chunks := {}
	var x := FROM.x + 1.0
	while x < TO.x - 1.0:
		var z := FROM.y + 1.0
		while z < TO.y - 1.0:
			var px := x + rng.randf_range(-0.2, 0.2)
			var pz := z + rng.randf_range(-0.2, 0.2)
			var py := height(px, pz)
			var up := normal(px, pz)
			if py > 0.45 and up.y > 0.35 and not _face_is_here(px, pz):
				var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)
				var size := rng.randf_range(0.9, 1.3)
				var cursed := patches.get_noise_2d(px, pz) > 0.18
				var colour := Color(0.20, 0.12, 0.28) if cursed else Color(0.12, 0.23, 0.055)
				colour = colour.lerp(Color(0.36, 0.22, 0.42) if cursed else Color(0.30, 0.37, 0.08), rng.randf() * 0.7)
				var key := Vector2i(floori(px / CHUNK), floori(pz / CHUNK))
				if not chunks.has(key):
					chunks[key] = []
				var at := Vector3(px, py, pz)
				chunks[key].append([positions.size(), Transform3D(basis.scaled_local(Vector3.ONE * size), at), colour])
				var bucket := Vector2i(floori(px / BUCKET), floori(pz / BUCKET))
				if not _buckets.has(bucket):
					_buckets[bucket] = PackedInt32Array()
				_buckets[bucket].append(positions.size())
				positions.append(at)
				here.append(true)
			z += SPACING
		x += SPACING
	remaining = positions.size()
	_chunk_of.resize(positions.size())
	_slot_of.resize(positions.size())
	for key in chunks:
		var list: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = tuft_mesh
		mm.instance_count = list.size()
		for slot in list.size():
			var entry: Array = list[slot]
			mm.set_instance_transform(slot, entry[1])
			mm.set_instance_color(slot, entry[2])
			_chunk_of[entry[0]] = mm
			_slot_of[entry[0]] = slot
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func _build_face() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("241d19")
	dark.roughness = 1.0
	# lash lines and the line between the lips, drawn as smooth ribbons
	for line in [[-5.0, 121.3, 2.7, -0.9, 0.5], [5.0, 121.3, 2.7, -0.9, 0.5], [0.0, 110.8, 4.6, 0.55, 0.4]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for n in 33:
			var t := n / 16.0 - 1.0
			var x: float = line[0] + t * line[2]
			var z: float = line[1] + (1.0 - t * t) * line[3]
			var width: float = line[4] * (1.0 - t * t * 0.85)
			for side in [-1.0, 1.0]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x, height(x, z + side * width) + 0.2, z + side * width))
		var node := MeshInstance3D.new()
		node.mesh = st.commit()
		var two_sided := dark.duplicate()
		two_sided.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = two_sided
		add_child(node)

## 1 where he lies, fading out around him. The ground uses it for soft contact shade.
func shade_map() -> ImageTexture:
	var img := Image.create(_nx, _nz, false, Image.FORMAT_L8)
	for j in _nz:
		for i in _nx:
			img.set_pixel(i, j, Color.WHITE if _heights[j * _nx + i] > 0.0 else Color.BLACK)
	img.resize(_nx / 6, _nz / 6, Image.INTERPOLATE_BILINEAR)
	img.resize(_nx, _nz, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)

## Indices of the tufts still attached within `radius` of `centre`, nearest first.
func nearest(centre: Vector3, radius: float, limit: int) -> Array:
	var found := []
	var low := Vector2i(floori((centre.x - radius) / BUCKET), floori((centre.z - radius) / BUCKET))
	var high := Vector2i(floori((centre.x + radius) / BUCKET), floori((centre.z + radius) / BUCKET))
	for bx in range(low.x, high.x + 1):
		for bz in range(low.y, high.y + 1):
			for i in _buckets.get(Vector2i(bx, bz), []):
				if here[i]:
					var d := positions[i].distance_squared_to(centre)
					if d < radius * radius:
						found.append([d, i])
	found.sort_custom(func(a, b): return a[0] < b[0])
	return found.slice(0, maxi(limit, 0)).map(func(f): return f[1])

## The tuft closest to the middle of the view, or -1.
func aimed(eye: Vector3, direction: Vector3, reach: float) -> int:
	var best := -1
	var best_score := 0.86
	for i in nearest(eye, reach, 400):
		var to: Vector3 = positions[i] - eye
		var d := to.length()
		var score := to.dot(direction) / d - d * 0.01
		if score > best_score:
			best = i
			best_score = score
	return best

func remove(i: int) -> void:
	if here[i]:
		here[i] = false
		remaining -= 1
		_chunk_of[i].set_instance_transform(_slot_of[i], Transform3D(Basis().scaled(Vector3.ZERO), positions[i]))

func clean_fraction() -> float:
	return 1.0 - float(remaining) / positions.size()
