extends Node3D
## A patch of the giant: a rounded stone mound under a coat of cursed moss.

const HALF := Vector2(11.0, 14.0)
const STEP := 0.55
const COLOURS := [Color("5f8a3a"), Color("537c35"), Color("6d9440"), Color("6d5288"), Color("5c4677")]

var positions := PackedVector3Array()
var here: Array[bool] = []
var remaining := 0
var tuft_mesh: ArrayMesh
var _moss := MultiMeshInstance3D.new()

static func height(x: float, z: float) -> float:
	var r := 1.0 - pow(x / HALF.x, 2) - pow(z / HALF.y, 2)
	if r <= 0.0:
		return -2.0
	return -2.0 + 5.0 * sqrt(r) + 0.18 * sin(x * 1.3) * cos(z * 1.1)

static func normal(x: float, z: float) -> Vector3:
	var e := 0.1
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

func _ready() -> void:
	_build_stone()
	_build_moss()

func _build_stone() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var cell := 0.7
	var x := -HALF.x
	while x < HALF.x:
		var z := -HALF.y
		while z < HALF.y:
			var corners := [Vector2(x, z), Vector2(x + cell, z), Vector2(x + cell, z + cell), Vector2(x, z + cell)]
			var top := corners.map(func(c): return height(c.x, c.y))
			if top.max() > -0.5:
				for i in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(Vector3(corners[i].x, top[i], corners[i].y))
			z += cell
		x += cell
	st.generate_normals()
	var stone := MeshInstance3D.new()
	stone.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8f8478")
	mat.roughness = 1.0
	stone.material_override = mat
	add_child(stone)
	stone.create_trimesh_collision()

func _build_moss() -> void:
	tuft_mesh = _make_tuft()
	var spots: Array[Transform3D] = []
	var x := -HALF.x
	while x < HALF.x:
		var z := -HALF.y
		while z < HALF.y:
			var px := x + randf_range(-0.15, 0.15)
			var pz := z + randf_range(-0.15, 0.15)
			var py := height(px, pz)
			if py > 0.15:
				var up := normal(px, pz)
				var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, randf() * TAU)
				var at := Vector3(px, py, pz) + up * 0.06
				spots.append(Transform3D(basis.scaled_local(Vector3.ONE * randf_range(0.85, 1.25)), at))
				positions.append(at)
			z += STEP
		x += STEP
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tuft_mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		var purple := sin(positions[i].x * 0.45) + cos(positions[i].z * 0.38) > 0.7
		mm.set_instance_color(i, COLOURS[3 + i % 2] if purple else COLOURS[i % 3])
		here.append(true)
	remaining = spots.size()
	_moss.multimesh = mm
	add_child(_moss)

func _make_tuft() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.45
	sphere.height = 0.36
	sphere.radial_segments = 6
	sphere.rings = 2
	var st := SurfaceTool.new()
	st.create_from(sphere, 0)
	st.deindex()
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mesh.surface_set_material(0, mat)
	return mesh

## Indices of the tufts still attached within `radius` of `centre`, nearest first.
func nearest(centre: Vector3, radius: float, limit: int) -> Array:
	var found := []
	for i in positions.size():
		if here[i]:
			var d := positions[i].distance_squared_to(centre)
			if d < radius * radius:
				found.append([d, i])
	found.sort_custom(func(a, b): return a[0] < b[0])
	return found.slice(0, maxi(limit, 0)).map(func(f): return f[1])

## The tuft closest to the middle of the view, or -1.
func aimed(eye: Vector3, direction: Vector3, reach := 4.8) -> int:
	var best := -1
	var best_score := 0.88
	for i in positions.size():
		if not here[i]:
			continue
		var to := positions[i] - eye
		var d := to.length()
		if d > reach:
			continue
		var score := to.dot(direction) / d - d * 0.012
		if score > best_score:
			best = i
			best_score = score
	return best

func remove(i: int) -> void:
	if here[i]:
		here[i] = false
		remaining -= 1
		_moss.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), positions[i]))

func clean_fraction() -> float:
	return 1.0 - float(remaining) / positions.size()
