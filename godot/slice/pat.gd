extends RefCounted
## Loose moss: torn-off cushions and rolls of the coat, wherever it is seen off
## the stone (in the hand, on a blade, in the sack, in the air, in a heap).

const SIZE := 0.1                 # radius of a cushion at scale 1
static var _meshes := {}
static var _mats := {}

## The stuff itself. `dye` is the colour of its tips; moss green if left out.
static func stuff(dye := Color(0, 0, 0, 0), glow := 0.0) -> ShaderMaterial:
	var key := [dye, glow]
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/pat.gdshader")
		if dye.a > 0.0:
			mat.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
		mat.set_shader_parameter("glow", glow)
		_mats[key] = mat
	return _mats[key]

## One of a few shapes. A plain one has far fewer fronds, for crowds of them.
static func shape(n: int, plain := false) -> ArrayMesh:
	n = posmod(n, 5)
	var key := "%d%s" % [n, plain]
	if not _meshes.has(key):
		var lump := func(way: Vector3) -> Vector3:     # a torn-off pad: lumpy above, ragged round the edge
			var a := atan2(way.z, way.x)
			var torn := 1.0 + 0.20 * sin(a * 2.0 + n * 1.7) + 0.13 * sin(a * 3.0 + n * 2.9) + 0.08 * sin(a * 7.0 + n)
			var out := Vector2(way.x, way.z) * torn
			var lumps := 0.5 + 0.5 * sin(out.x * 4.1 + n * 2.1) * cos(out.y * 3.7 + n * 1.3)
			return Vector3(out.x, way.y * ((0.42 + 0.42 * lumps) if way.y > 0.0 else 0.36) + 0.10 * sin(a + n), out.y) * SIZE
		_meshes[key] = build(lump, func(way: Vector3) -> float: return smoothstep(-0.25, -0.65, way.y), 260 if plain else 2800, 2.1 if plain else 1.0, n, 2 if plain else 3)
	return _meshes[key]

## A strip of the coat rolled up by a blade, lying along x.
static func rolled() -> ArrayMesh:
	if not _meshes.has("roll"):
		var tube := func(way: Vector3) -> Vector3:
			var along := signf(way.x) * pow(absf(way.x), 0.8)
			var a := atan2(way.z, way.y)
			var thick := minf(Vector2(way.y, way.z).length() * 1.2, 1.0) * (0.52 + 0.12 * sin(along * 5.0 + 1.0) + 0.07 * sin(a * 3.0 + along * 4.0))
			# the loose edge of the mat still stands off it on one side
			thick += 0.18 * smoothstep(0.7, 1.0, cos(a - 0.6 - along * 0.35))
			return Vector3(along * 1.5 + 0.10 * sin(a * 2.0), cos(a) * thick + 0.10 * sin(along * 2.6), sin(a) * thick) * SIZE
		_meshes.roll = build(tube, func(way: Vector3) -> float: return maxf(smoothstep(0.8, 0.95, absf(way.x)), 0.12), 3200, 1.0, 9)
	return _meshes.roll

## A dark tangle with `count` fronds on it. `place` puts a direction on the shape;
## `dead` is the share of brown there; `long` stretches the fronds.
static func build(place: Callable, dead: Callable, count: int, long: float, seed_: int, steps := 3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle: Vector3 = (place.call(Vector3.UP) + place.call(Vector3.DOWN)) * 0.5
	var around := 14
	var rows := 8
	for j in rows + 1:
		for k in around + 1:
			var a := TAU * (k % around) / around
			var way := Vector3(cos(a) * sin(PI * j / rows), cos(PI * j / rows), sin(a) * sin(PI * j / rows))
			st.set_normal(way)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2(0, 1))
			st.set_color(Color(1, 1, 1, 1.0 - dead.call(way)))
			st.add_vertex(middle + (place.call(way) - middle) * 0.76)
	for j in rows:
		for k in around:
			var i := j * (around + 1) + k
			for m: int in [i, i + around + 1, i + 1, i + 1, i + around + 1, i + around + 2]:
				st.add_index(m)
	var at := (rows + 1) * (around + 1)
	for n in count:
		var y := 1.0 - 2.0 * (n + 0.5) / count
		var turn := n * 2.39996 + rng.randf() * 0.5
		var way := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var down := way.cross(side)
		var root: Vector3 = place.call(way)
		root += (root - middle) * rng.randf_range(-0.06, 0.10)      # some sit deep, some stand out: no smooth outline
		var u: Vector3 = place.call((way + side * 0.08).normalized()) - place.call((way - side * 0.08).normalized())
		var v: Vector3 = place.call((way + down * 0.08).normalized()) - place.call((way - down * 0.08).normalized())
		var normal := u.cross(v).normalized()
		if normal.dot(way) < 0.0:
			normal = -normal
		var brown: float = dead.call(way)
		var is_dead := rng.randf() < maxf(brown, 0.05)
		# it lies along the surface, whichever way it likes, and curls up at the tip
		var spin := rng.randf() * TAU
		var lie := (u.normalized() * cos(spin) + v.normalized() * sin(spin))
		lie = (lie - normal * lie.dot(normal)).normalized()
		var length := rng.randf_range(0.012, 0.024) * long * (1.35 if absf(way.y) < 0.3 else 1.0)
		var width := length * rng.randf_range(0.17, 0.27)
		var rise := rng.randf_range(0.3, 1.5)
		if is_dead and brown > 0.5 and rng.randf() < 0.14:       # a root, long and thin
			length *= 1.9
			width *= 0.22
			rise = 1.3
		var across := lie.cross(normal)
		across = (across + normal * rng.randf_range(-0.5, 0.5)).normalized() * width
		# hollows are darker than the tops of the lumps
		var lit := 0.5 + 0.5 * sin(root.x * 75.0 + seed_) * cos(root.z * 68.0 + seed_ * 2.0)
		var tint := rng.randf_range(0.80, 1.15) * lerpf(0.58, 1.18, lit)
		var shade := Color(tint * rng.randf_range(0.82, 1.25), tint, tint * rng.randf_range(0.7, 1.2), 0.0 if is_dead else 1.0)
		var bend := rng.randf_range(-0.6, 1.3)
		var spot := root - normal * 0.003
		for s in steps + 1:
			var f := float(s) / steps
			for e: float in [-1.0, 1.0]:
				st.set_normal((normal + lie * 0.35 * f).normalized())
				st.set_uv(Vector2(0.5 + e * 0.5, f))
				st.set_uv2(Vector2(0.25 + 0.75 * f, 0))
				st.set_color(shade)
				st.add_vertex(spot + across * e)
			spot += (lie + normal * (rise + bend * (f - 0.33))).normalized() * length / steps
		for s in steps:
			for m: int in [0, 1, 2, 2, 1, 3]:
				st.add_index(at + s * 2 + m)
		at += steps * 2 + 2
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
		mesh.surface_set_material(0, stuff())
	return mesh
