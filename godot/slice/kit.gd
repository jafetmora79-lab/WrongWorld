extends RefCounted
## Builds one mesh out of many small painted pieces: boards, stones, shingles,
## leaves. A whole house comes out as a single thing to draw.
## A colour's alpha is 1, or 0 where it glows.

static var _mats := {}

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
var uvs := PackedVector2Array()
var order := PackedInt32Array()
var base := Transform3D()         # everything is placed inside this
var rng := RandomNumberGenerator.new()
var plain := false                # leave out what cannot be seen from far off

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

static func leaves() -> ShaderMaterial:
	if not _mats.has("leaves"):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/plant.gdshader")
		_mats.leaves = mat
	return _mats.leaves

static func put(at: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), at)

func mesh(mat: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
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
	_corner(base * (middle - side + lift), n, colour, sway * 0.85)
	_corner(base * (at + way * long), n, Color(colour * 1.2, 1.0), sway)
	_corner(base * (middle + side + lift), n, Color(colour * 0.88, 1.0), sway * 0.85)
	order.append_array([k, k + 1, k + 2, k, k + 2, k + 3])

# ---------- plants, for the leaf material ----------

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
		leaf(from, way, out, long * rng.randf_range(0.7, 1.25), long * 0.5, Color(colour * tone, 1.0), 0.3 + h, (out + Vector3.UP * 0.6).normalized())

func fern(at: Vector3, tall: float, fronds: int, colour: Color) -> void:
	for f in fronds:
		var a := TAU * f / fronds + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var long := tall * rng.randf_range(0.8, 1.2)
		var before := at
		for s in range(1, 8):
			var t := s / 7.0
			var here := at + out * long * t * 0.95 + Vector3(0, long * (1.15 * t - 0.85 * t * t), 0)
			var way := (here - before).normalized()
			var side := way.cross(Vector3.UP).normalized()
			var size := long * 0.3 * sin(PI * (0.12 + t * 0.85)) + 0.02
			for turn in [-1.0, 1.0]:
				leaf(before, side * turn + way * 0.55, Vector3.UP, size, size * 0.42, Color(colour * lerpf(0.65, 1.2, t), 1.0), t)
			before = here

## Ivy over a wall. `at` is the foot of it, `right` along the wall, `out` off it.
func ivy(at: Vector3, right: Vector3, out: Vector3, wide: float, tall: float, count: int) -> void:
	for n in count:
		var u := rng.randf_range(-1.0, 1.0)
		var reach := tall * (0.55 + 0.3 * sin(u * 5.0 + wide * 3.0) + 0.2 * sin(u * 11.0)) * (1.0 - u * u * 0.6)
		var h := rng.randf() * reach
		var from := at + right * u * wide * 0.5 + Vector3(0, h, 0) + out * rng.randf_range(0.02, 0.1)
		var way := Vector3(0, -1, 0) + right * rng.randf_range(-0.8, 0.8) + out * rng.randf_range(0.15, 0.7)
		var tone := rng.randf_range(0.6, 1.2) * lerpf(0.75, 1.1, h / tall)
		leaf(from, way, out, rng.randf_range(0.13, 0.24), 0.17, Color(0.13 * tone, 0.24 * tone, 0.05 * tone), 0.12, (out + Vector3.UP * 0.5).normalized())
