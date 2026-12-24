extends RefCounted
## Builds one mesh out of many small painted pieces: boards, stones, shingles,
## leaves. A whole house comes out as a single thing to draw.
## A colour's alpha is 1, or 0 where it glows.

static var _mats := {}

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var uvs := PackedVector2Array()
var cards := PackedVector2Array()  # (1 + along, across) on a spray of leaves, nothing elsewhere
var coarse := false               # fewer and bigger leaves: for plants seen from far off
var order := PackedInt32Array()
## For a body: given a place, returns [four bones, four weights].
var skin := Callable()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var base := Transform3D()         # everything is placed inside this
var rng := RandomNumberGenerator.new()
var plain := false                # leave out what cannot be seen from far off
var blocks: Array = []            # [Shape3D, Transform3D]: what you cannot walk through
var posts := false                # thick beams are solid too

func _init(seed_value := 1) -> void:
	rng.seed = seed_value

## `growth`: how much moss has got to it.
static func material(growth := 1.0, grain := 1.0) -> ShaderMaterial:
	var key := Vector2(growth, grain)
	if not _mats.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/town.gdshader")
		mat.set_shader_parameter("growth", growth)
		mat.set_shader_parameter("grain", grain)
		_mats[key] = mat
	return _mats[key]

## For things that move: the grain is their own, not the world's.
static func cloth() -> ShaderMaterial:
	if not _mats.has("cloth"):
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()                # the same, but cloth has an inside
		mat.shader.code = (load("res://shaders/town.gdshader") as Shader).code.replace("render_mode ", "render_mode cull_disabled, ")
		mat.set_shader_parameter("growth", 0.0)
		mat.set_shader_parameter("grain", 0.42)
		mat.set_shader_parameter("own", 1.0)
		_mats.cloth = mat
	return _mats.cloth

static func leaves() -> ShaderMaterial:
	if not _mats.has("leaves"):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/plant.gdshader")
		_mats.leaves = mat
	return _mats.leaves

static func put(at: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), at)

## Something solid, drawn elsewhere.
func block(size: Vector3, where: Transform3D) -> void:
	var form := BoxShape3D.new()
	form.size = size
	blocks.append([form, base * where])

## The same, round: standing on `at`.
func round_block(radius: float, tall: float, at: Vector3) -> void:
	var form := CylinderShape3D.new()
	form.radius = radius
	form.height = tall
	blocks.append([form, base * put(at + Vector3(0, tall * 0.5, 0))])

func hull(corners: PackedVector3Array) -> void:
	var form := ConvexPolygonShape3D.new()
	form.points = corners
	blocks.append([form, base])

## Makes all of it solid, as one body.
static func harden(root: Node3D, solids: Array, at := Transform3D()) -> StaticBody3D:
	if solids.is_empty():
		return null
	var body := StaticBody3D.new()
	body.transform = at
	for pair: Array in solids:
		var shape := CollisionShape3D.new()
		shape.shape = pair[0]
		shape.transform = pair[1]
		body.add_child(shape)
	root.add_child(body)
	return body

func mesh(mat: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	if not cards.is_empty():
		cards.resize(points.size())
		arrays[Mesh.ARRAY_TEX_UV2] = cards
	if not bones.is_empty():
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	if not points.is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, mat)
	return out

## The same colour, a little lighter or darker each time.
func vary(colour: Color, by := 0.12) -> Color:
	var f := 1.0 + rng.randf_range(-by, by)
	return Color(minf(colour.r * f, 1.0), minf(colour.g * f, 1.0), minf(colour.b * f, 1.0), colour.a)

func _corner(at: Vector3, normal: Vector3, colour: Color, sway := 0.0) -> void:
	points.append(at)
	normals.append(normal)
	colours.append(colour)
	if skin.is_valid():
		var held: Array = skin.call(at)
		bones.append_array(held[0])
		weights.append_array(held[1])
		uvs.append(Vector2(at.x + at.z * 0.7, at.y))      # the grain stays put on moving cloth
	else:
		uvs.append(Vector2(0, sway))

## Corners run counter-clockwise as you look at the face.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	a = base * a
	b = base * b
	c = base * c
	d = base * d
	var n := (b - a).cross(c - a).normalized()
	var k := points.size()
	for at in [a, b, c, d]:
		_corner(at, n, colour)
	order.append_array([k, k + 2, k + 1, k, k + 3, k + 2])

func triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	a = base * a
	b = base * b
	c = base * c
	var n := (b - a).cross(c - a).normalized()
	var k := points.size()
	for at in [a, b, c]:
		_corner(at, n, colour)
	order.append_array([k, k + 2, k + 1])

const SIDES := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.RIGHT, Vector3.UP],
	[Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK]]

func box(size: Vector3, where: Transform3D, colour: Color, under := false) -> void:
	var t := base * where
	var h := size * 0.5
	for f in 6 if under else 5:
		var n: Vector3 = SIDES[f][0]
		var u: Vector3 = SIDES[f][1]
		var v: Vector3 = SIDES[f][2]
		var out := (t.basis * n).normalized()
		var k := points.size()
		for s in [-u - v, u - v, u + v, v - u]:
			_corner(t * ((n + s) * h), out, colour)
		order.append_array([k, k + 2, k + 1, k, k + 3, k + 2])

## A beam from one place to another.
func beam(from: Vector3, to: Vector3, thick: float, colour: Color, deep := 0.0) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.BACK).normalized()
	var t := Transform3D(Basis(side, way, side.cross(way)), (from + to) * 0.5)
	box(Vector3(thick, from.distance_to(to), deep if deep > 0.0 else thick), t, colour, true)
	if posts and thick > 0.1:
		block(Vector3(thick, from.distance_to(to), deep if deep > 0.0 else thick), t)

## A shape turned on a lathe: `profile` is (radius, height) from the bottom up.
func turned(profile: Array, sides: int, where: Transform3D, colour: Color, squash := Vector2.ONE, rough := 0.0) -> void:
	var t := base * where
	var k := points.size()
	var rows := profile.size()
	var flat := Vector3(squash.x, 1, squash.y)
	for r in rows:
		var before: Vector2 = profile[maxi(r - 1, 0)]
		var after: Vector2 = profile[mini(r + 1, rows - 1)]
		var slope := (after - before).normalized()
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			var ring := Vector3(sin(a), 0, cos(a))
			var at: Vector3 = ring * profile[r].x + Vector3(0, profile[r].y, 0)
			if rough > 0.0:
				at *= 1.0 + sin(a * 3.0 + r * 1.7 + rough * 90.0) * rough + sin(a * 5.0 + r * 3.1) * rough * 0.6
			var n := (ring * slope.y - Vector3.UP * slope.x) / flat
			_corner(t * (at * flat), (t.basis * n).normalized(), colour)
	for r in rows - 1:
		for s in sides:
			var a := k + r * (sides + 1) + s
			var b := a + sides + 1
			order.append_array([a, b + 1, a + 1, a, b, b + 1])

func ball(radius: Vector3, at: Vector3, colour: Color, sides := 10, rough := 0.0) -> void:
	var profile := []
	for r in 7:
		var a := PI * r / 6.0 - PI * 0.5
		profile.append(Vector2(cos(a), sin(a)))
	turned(profile, sides, Transform3D(Basis.from_scale(radius), at), colour, Vector2.ONE, rough)

## A smooth skin over a grid of points: rows from the bottom up, each running
## round once from +z toward +x. `paint` is a colour, or (row, column) -> colour.
func surface(grid: Array, paint: Variant, closed := true) -> void:
	var k := points.size()
	var rows := grid.size()
	var cols: int = grid[0].size()
	for r in rows:
		for c in cols:
			var before := c - 1
			var after := c + 1
			if closed:
				before = cols - 2 if c == 0 else c - 1
				after = 1 if c == cols - 1 else c + 1
			var across: Vector3 = grid[r][mini(after, cols - 1)] - grid[r][maxi(before, 0)]
			var up: Vector3 = grid[mini(r + 1, rows - 1)][c] - grid[maxi(r - 1, 0)][c]
			var n := across.cross(up)
			if n.length_squared() < 1e-12:       # a pole: borrow from the row beside it
				var other := 1 if r == 0 else rows - 2
				var middle := Vector3.ZERO
				for p: Vector3 in grid[other]:
					middle += p / cols
				n = grid[r][c] - middle
			_corner(base * (grid[r][c] as Vector3), (base.basis * n).normalized(), paint.call(r, c) if paint is Callable else paint)
	for r in rows - 1:
		for c in cols - 1:
			var a := k + r * cols + c
			var b := a + cols
			order.append_array([a, b + 1, a + 1, a, b, b + 1])

## Rings of an oval body: each row is [height, half width, half depth, forward].
func loft(rows: Array, sides: int, paint: Variant, wrinkle := 0.0, folds := 0.0) -> void:
	var grid := []
	for r in rows.size():
		var ring := PackedVector3Array()
		var low := 1.0 - float(r) / rows.size()      # folds open out toward the hem
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			var f := 1.0 + sin(a * 3.0 + r * 1.9) * wrinkle + cos(a * 9.0) * folds * low
			ring.append(Vector3(sin(a) * rows[r][1] * f, rows[r][0], cos(a) * rows[r][2] * f + rows[r][3]))
		grid.append(ring)
	surface(grid, paint)

## A round bar along a path. `radii` has one number per point.
func tube(path: Array, radii: Array, sides: int, paint: Variant, flat := 1.0) -> void:
	var grid := []
	var v := Vector3.ZERO
	var last := Vector3.ZERO
	for r in path.size():
		var way: Vector3 = (path[mini(r + 1, path.size() - 1)] - path[maxi(r - 1, 0)]).normalized()
		if v == Vector3.ZERO:
			v = Vector3.BACK if absf(way.z) < 0.8 else Vector3.UP
		v = (v - way * v.dot(way)).normalized()
		var u := way.cross(v)
		if last.dot(u) < 0.0:                    # doubling back inside itself: do not twist
			u = -u
		last = u
		var ring := PackedVector3Array()
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			ring.append(path[r] + (u * sin(a) + v * cos(a) * flat) * float(radii[r]))
		grid.append(ring)
	surface(grid, paint)

## One leaf, folded along its rib. `sway` is how much the wind has of it.
func leaf(at: Vector3, way: Vector3, up: Vector3, long: float, wide: float, colour: Color, sway := 0.0, light := Vector3.ZERO) -> void:
	way = way.normalized()
	var side := way.cross(up)
	side = side.normalized() * wide * 0.5 if side.length() > 0.01 else Vector3.RIGHT * wide * 0.5
	var middle := at + way * long * 0.45
	var lift := side.cross(way).normalized() * wide * 0.18
	var n := (base.basis * (light if light != Vector3.ZERO else up)).normalized()
	var k := points.size()
	_corner(base * at, n, Color(colour * 0.7, 1.0), sway * 0.7)
	if wide > long * 0.38 and not coarse:        # a broad leaf: round shoulders and a point
		var low := at + way * long * 0.24
		var high := at + way * long * 0.62
		_corner(base * (low - side * 0.9 + lift), n, Color(colour * 0.92, 1.0), sway * 0.8)
		_corner(base * (high - side * 0.88 + lift), n, Color(colour * 1.08, 1.0), sway * 0.9)
		_corner(base * (at + way * long), n, Color(colour * 1.2, 1.0), sway)
		_corner(base * (high + side * 0.88 + lift), n, Color(colour * 0.92, 1.0), sway * 0.9)
		_corner(base * (low + side * 0.9 + lift), n, Color(colour * 0.78, 1.0), sway * 0.8)
		order.append_array([k, k + 1, k + 2, k, k + 2, k + 3, k, k + 3, k + 4, k, k + 4, k + 5])
		return
	_corner(base * (middle - side + lift), n, colour, sway * 0.85)
	_corner(base * (at + way * long), n, Color(colour * 1.2, 1.0), sway)
	_corner(base * (middle + side + lift), n, Color(colour * 0.88, 1.0), sway * 0.85)
	order.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

# ---------- plants, for the leaf material ----------

## A twig with leaves up both sides, on one bent card: the leaf material cuts it out.
func spray(at: Vector3, way: Vector3, up: Vector3, long: float, wide: float, colour: Color, sway := 0.0, light := Vector3.UP) -> void:
	way = way.normalized()
	var side := way.cross(up)
	side = side.normalized() * wide * 0.5 if side.length() > 0.01 else Vector3.RIGHT * wide * 0.5
	var over := side.cross(way).normalized()
	var n := (base.basis * light).normalized()
	var k := points.size()
	cards.resize(k)                              # whatever came before was no card
	var rows := 2 if coarse else 3
	for r in rows:
		var t := float(r) / (rows - 1)
		var middle := at + way * long * t - over * long * 0.22 * t * t      # it hangs over at the end
		for s in [-1.0, 1.0]:
			_corner(base * (middle + side * s - over * wide * 0.10), n, Color(colour * lerpf(0.72, 1.15, t), 1.0), sway * lerpf(0.7, 1.0, t))
			cards.append(Vector2(1.0 + t, s))
	for r in rows - 1:
		var a := k + r * 2
		order.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])

## The same card, cut into a bough of needles.
func needles(at: Vector3, way: Vector3, up: Vector3, long: float, wide: float, colour: Color, sway := 0.0, light := Vector3.UP) -> void:
	spray(at, way, up, long, wide, colour, sway, light)
	for n in range(cards.size() - (4 if coarse else 6), cards.size()):
		cards[n].x += 2.0

## A dome of leaves with shadow inside it.
func bush(at: Vector3, size: Vector3, count: int, colour: Color, long: float, flower := Color(0, 0, 0, 0)) -> void:
	for n in 5:
		var a := TAU * n / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var k := points.size()
		for c in [[-side, 0.0], [side, 0.0], [out * 0.2, 0.8]]:
			_corner(base * (at + (out * 0.25 + c[0] * 0.75) * size + Vector3(0, c[1] * size.y, 0)), Vector3.UP, Color(colour * 0.3, 1.0))
		order.append_array([k, k + 1, k + 2])
	var bigger := 1.75 if coarse else 1.0
	count = int(count * (0.3 if coarse else 0.85))
	for n in count:
		var h := rng.randf()
		var a := n * 2.39996 + rng.randf() * 0.5
		var flat := sqrt(1.0 - h * h)
		var out := Vector3(cos(a) * flat, h, sin(a) * flat)
		var lump := 0.86 + 0.16 * sin(a * 3.0 + size.x * 9.0) + rng.randf_range(-0.12, 0.1)
		var from := at + out * size * lump * 0.86
		var way := (out + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.35, 0.7), rng.randf_range(-0.6, 0.6))).normalized()
		var tone := lerpf(0.5, 1.2, h) * rng.randf_range(0.8, 1.2)
		if flower.a > 0.0 and n % 7 == 0:
			for p in 4:
				leaf(from + out * 0.05, Vector3(cos(p * 1.57), 0.4, sin(p * 1.57)), out, long * 0.42, long * 0.4, flower, h, out)
			continue
		spray(from - way * long * 0.3, way, out, long * bigger * rng.randf_range(1.0, 1.6), long * bigger * 0.95, Color(colour * tone, 1.0), 0.3 + h, (out + Vector3.UP * 0.6).normalized())

func fern(at: Vector3, tall: float, fronds: int, colour: Color) -> void:
	for f in fronds:
		var a := TAU * f / fronds + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var long := tall * rng.randf_range(0.8, 1.2)
		var before := at
		var steps := 3 if coarse else 7
		for s in range(1, steps + 1):
			var t := float(s) / steps
			var here := at + out * long * t * 0.95 + Vector3(0, long * (1.15 * t - 0.85 * t * t), 0)
			var way := (here - before).normalized()
			var side := way.cross(Vector3.UP).normalized()
			var size := long * 0.3 * sin(PI * (0.12 + t * 0.85)) + 0.02
			for turn in [-1.0, 1.0]:
				leaf(before, side * turn + way * 0.55, Vector3.UP, size, size * (0.8 if coarse else 0.42), Color(colour * lerpf(0.65, 1.2, t), 1.0), t)
			before = here

## Ivy over a wall. `at` is the foot of it, `right` along the wall, `out` off it.
func ivy(at: Vector3, right: Vector3, out: Vector3, wide: float, tall: float, count: int, bloom := Color(0, 0, 0, 0)) -> void:
	for n in count:
		var u := rng.randf_range(-1.0, 1.0)
		var reach := tall * (0.55 + 0.3 * sin(u * 5.0 + wide * 3.0) + 0.2 * sin(u * 11.0)) * (1.0 - u * u * 0.6)
		var h := rng.randf() * reach
		var from := at + right * u * wide * 0.5 + Vector3(0, h, 0) + out * rng.randf_range(0.05, 0.14)
		var way := Vector3(0, rng.randf_range(-1.0, 0.5), 0) + right * rng.randf_range(-0.9, 0.9) + out * rng.randf_range(0.05, 0.35)
		var tone := rng.randf_range(0.7, 1.25) * lerpf(0.75, 1.15, h / tall)
		spray(from, way, out, rng.randf_range(0.34, 0.55), 0.32, Color(0.17 * tone, 0.31 * tone, 0.06 * tone), 0.10, (out + Vector3.UP * 0.5).normalized())
		if bloom.a > 0.0 and n % 2 == 0:
			for p in 5:
				leaf(from + out * 0.12, right * cos(p * 1.257) + Vector3(0, sin(p * 1.257), 0), out, 0.085, 0.08, Color(bloom.srgb_to_linear() * rng.randf_range(0.85, 1.15), 1.0), 0.1, out)
