extends RefCounted
## Loose moss: torn-off cushions and rolls of the coat, wherever it is seen off
## the stone (in the hand, on a blade, in the sack, in the air, in a heap).

const SIZE := 0.1                 # radius of a cushion at scale 1
static var _meshes := {}
static var _mats := {}

## The stuff itself. `dye` is the colour of its tips; moss green if left out.
static func stuff(dye := Color(0, 0, 0, 0), glow := 0.0, fine := 260.0) -> ShaderMaterial:
	var key := [dye, glow, fine]
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/pat.gdshader")
		if dye.a > 0.0:
			mat.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
		mat.set_shader_parameter("glow", glow)
		mat.set_shader_parameter("fine", fine)
		_mats[key] = mat
	return _mats[key]

## One of a few shapes. A plain one has far fewer triangles, for crowds of them.
static func shape(n: int, plain := false) -> ArrayMesh:
	n = posmod(n, 5)
	var key := "%d%s" % [n, plain]
	if not _meshes.has(key):
		var wide := func(way: Vector3) -> Vector3:     # pillows grown together over a flat, torn belly
			var a := atan2(way.z, way.x)
			var torn := 1.0 + 0.12 * sin(a * 2.0 + n * 1.7) + 0.08 * sin(a * 3.0 + n * 2.9) + 0.05 * sin(a * 7.0 + n)
			var out := Vector2(way.x, way.z)
			out = out.normalized() * pow(out.length(), 0.8) * torn
			var lumps := 0.5 + 0.5 * sin(out.x * 3.4 + n * 2.1) * cos(out.y * 3.1 + n * 1.3)
			var high := pow(absf(way.y), 0.75) * (0.52 + 0.28 * lumps) if way.y > 0.0 else -0.2 * absf(way.y)
			return Vector3(out.x, high, out.y) * SIZE
		_meshes[key] = build(wide, func(way: Vector3) -> float: return SIZE * (0.2 if way.y > -0.25 else -0.12), 10 if plain else 26, 6 if plain else 16, 4 if plain else 12)
	return _meshes[key]

## A strip of the coat rolled up by a blade, lying along x.
static func rolled() -> ArrayMesh:
	if not _meshes.has("roll"):
		var tube := func(way: Vector3) -> Vector3:
			var along := signf(way.x) * pow(absf(way.x), 0.7)
			var a := atan2(way.z, way.y)
			var thick := minf(Vector2(way.y, way.z).length() * 1.35, 1.0) * (0.62 + 0.09 * sin(along * 5.0 + 1.0) + 0.05 * sin(a * 3.0 + along * 4.0))
			# the loose edge of the mat still stands off it on one side
			thick += 0.16 * smoothstep(0.75, 1.0, cos(a - 0.6 - along * 0.35))
			return Vector3(along * 1.5 + 0.08 * sin(a * 2.0), cos(a) * thick + 0.10 * sin(along * 2.6), sin(a) * thick) * SIZE
		_meshes.roll = build(tube, func(way: Vector3) -> float: return SIZE * (0.2 if absf(way.x) < 0.9 else -0.08), 22, 18, 11)
	return _meshes.roll

## A closed shape in layers. `place` puts a direction on it; `pile` is how long
## the strands are there, or if below nothing, how long the bare roots.
static func build(place: Callable, pile: Callable, around: int, rows: int, layers: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array = []
	var normals: Array = []
	var ways: Array = []
	for j in rows + 1:
		for k in around + 1:
			var a := TAU * (k % around) / around
			var y := cos(PI * j / rows)
			var way := Vector3(cos(a) * sin(PI * j / rows), y, sin(a) * sin(PI * j / rows))
			ways.append(way)
			points.append(place.call(way))
			var side := Vector3(-sin(a), 0, cos(a))
			var down := way.cross(side)
			var step := 0.06
			var u: Vector3 = place.call((way + side * step).normalized()) - place.call((way - side * step).normalized())
			var v: Vector3 = place.call((way + down * step).normalized()) - place.call((way - down * step).normalized())
			var n := u.cross(v)
			normals.append((n if n.dot(way) > 0.0 else -n).normalized())
	for l in layers:
		for i in points.size():
			var way: Vector3 = ways[i]
			st.set_normal(normals[i])
			var long: float = pile.call(way)
			st.set_uv2(Vector2(float(l) / (layers - 1), absf(long)))
			st.set_color(Color(1, 1, 1, 1.0 if long > 0.0 else 0.0))
			st.add_vertex(points[i])
		for j in rows:
			for k in around:
				var i := l * points.size() + j * (around + 1) + k
				for m: int in [i, i + around + 1, i + 1, i + 1, i + around + 1, i + around + 2]:
					st.add_index(m)
	return st.commit()

## A single piece of it, ready to place.
static func piece(n: int, scale_ := 1.0, dye := Color(0, 0, 0, 0), glow := 0.0) -> Node3D:
	return _node(shape(n), stuff(dye, glow), scale_)

static func roll(scale_ := 1.0) -> Node3D:
	return _node(rolled(), stuff(), scale_)

static func _node(mesh: Mesh, mat: Material, scale_: float) -> Node3D:
	var out := Node3D.new()           # so that whoever holds it is free to scale it
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.scale = Vector3.ONE * scale_
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(node)
	return out

## The small ones that fly and lie about in numbers.
static func crumb(n := 0) -> ArrayMesh:
	var mesh := shape(n, true)
	if mesh.surface_get_material(0) == null:
		mesh.surface_set_material(0, stuff(Color(0, 0, 0, 0), 0.0, 170.0))
	return mesh
