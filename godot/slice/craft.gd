extends "res://slice/kit.gd"
## The same box of pieces for things you hold up and look at: rounder, with worn
## edges, and each part made of what it is made of: glazed clay, brass, wood, wool.

const FINISH := "res://assets/finish/%s.png"
## picture, tiles per metre, bump, roughness, metal, shine on top
const STUFFS := {
	"paint": ["", 1.0, 0.0, 0.62, 0.0, 0.0],
	"wood": ["wood", 5.0, 0.6, 0.55, 0.0, 0.15],
	"metal": ["metal", 5.0, 0.35, 0.26, 0.55, 0.0],
	"glaze": ["", 1.0, 0.0, 0.16, 0.0, 0.7],
	"clay": ["leather", 7.0, 0.5, 0.9, 0.0, 0.0],
	"leather": ["leather", 9.0, 0.5, 0.55, 0.0, 0.1],
	"cloth": ["weave", 9.0, 0.9, 0.95, 0.0, 0.0],
	"wool": ["weave", 11.0, 1.2, 1.0, 0.0, 0.0],
	"straw": ["wood", 12.0, 1.0, 0.85, 0.0, 0.0],
	"crust": ["leather", 6.0, 0.9, 0.7, 0.0, 0.0],
	"paper": ["leather", 5.0, 0.12, 0.92, 0.0, 0.0],
	"leaf": ["", 1.0, 0.0, 0.6, 0.0, 0.0],
	"glow": ["", 1.0, 0.0, 1.0, 0.0, 0.0],
}
const CREASE := 0.62              # radians: sharper than this is an edge, and gets worn round

static var _stuffs := {}

var stuff := "paint"
var by_colour := {}               # colour -> stuff, for things that only know their colours
var otherwise := "paint"
var tint := Callable()            # (row, side, colour) -> colour, for what is turned next
var detail := 4                   # steps in a curve
var _kept := {}

static func made_of(what: String) -> StandardMaterial3D:
	if _stuffs.has(what):
		return _stuffs[what]
	var kind: Array = STUFFS[what]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = kind[3]
	mat.metallic = kind[4]
	if kind[0] != "":
		if what != "metal":                      # brushed, but not grained like wood
			mat.albedo_texture = load(FINISH % kind[0])
		mat.normal_enabled = true
		mat.normal_texture = load(FINISH % (kind[0] + "_bump"))
		mat.normal_scale = kind[2]
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * kind[1]
	if kind[5] > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = kind[5]
		mat.clearcoat_roughness = 0.12
	if what in ["cloth", "wool"]:
		mat.rim_enabled = true
		mat.rim = 0.35
		mat.rim_tint = 0.8
	if what == "glow":
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stuffs[what] = mat
	return mat

func use(what: String) -> RefCounted:
	if what != stuff:
		_kept[stuff] = [points, normals, colours, uvs, order]
		var other: Array = _kept.get(what, [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()])
		points = other[0]
		normals = other[1]
		colours = other[2]
		uvs = other[3]
		order = other[4]
		stuff = what
	return self

func _pick(colour: Variant) -> void:
	if not by_colour.is_empty():
		use(by_colour.get(colour, otherwise) if colour is Color else otherwise)

## All of it as one thing to look at.
func node() -> Node3D:
	use("paint")
	_kept[stuff] = [points, normals, colours, uvs, order]
	var whole := ArrayMesh.new()
	for what: String in _kept:
		var part: Array = _kept[what]
		if part[0].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = part[0]
		arrays[Mesh.ARRAY_NORMAL] = part[1]
		arrays[Mesh.ARRAY_COLOR] = part[2]
		arrays[Mesh.ARRAY_TEX_UV] = part[3]
		arrays[Mesh.ARRAY_INDEX] = part[4]
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		whole.surface_set_material(whole.get_surface_count() - 1, made_of(what))
	var out := Node3D.new()
	var it := MeshInstance3D.new()
	it.mesh = whole
	out.add_child(it)
	return out

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	_pick(colour)
	super.quad(a, b, c, d, colour)

func triangle(a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	_pick(colour)
	super.triangle(a, b, c, colour)

## Lathe work with a soft edge wherever it turns a corner, and a true curve elsewhere.
func turned(profile: Array, sides: int, where: Transform3D, colour: Color, squash := Vector2.ONE, rough := 0.0) -> void:
	_pick(colour)
	var widest := 0.0
	for p: Vector2 in profile:
		widest = maxf(widest, p.x)
	sides = maxi(sides, 30 if widest > 0.06 else 20 if widest > 0.02 else 12)
	var ways: Array = []
	for r in profile.size() - 1:
		ways.append(((profile[r + 1] as Vector2) - profile[r]).normalized())
	var stops: Array = []                        # [point, which way the line runs there]
	for r in profile.size():
		var p: Vector2 = profile[r]
		if r == 0:
			stops.append([p, ways[0]])
		elif r == profile.size() - 1:
			stops.append([p, ways[-1]])
		else:
			var from: Vector2 = ways[r - 1]
			var to: Vector2 = ways[r]
			if absf(from.angle_to(to)) > CREASE:
				var worn := minf(0.005, 0.3 * minf(p.distance_to(profile[r - 1]), p.distance_to(profile[r + 1])))
				var way := (from + to).normalized() if (from + to).length() > 0.1 else from
				stops.append([p - from * worn, from])
				stops.append([p + (to - from) * worn * 0.25, way])
				stops.append([p + to * worn, to])
			else:
				stops.append([p, (from + to).normalized()])
	var rows: Array = [stops[0]]
	for r in range(1, stops.size()):
		var a: Array = stops[r - 1]
		var b: Array = stops[r]
		var gap: float = (a[0] as Vector2).distance_to(b[0])
		if gap > 0.008 and absf((a[1] as Vector2).angle_to(b[1])) > 0.08:
			for k in range(1, detail):
				var t := float(k) / detail
				var at: Vector2 = (a[0] as Vector2) * (2.0 * t * t * t - 3.0 * t * t + 1.0) + (b[0] as Vector2) * (3.0 * t * t - 2.0 * t * t * t) + (a[1] as Vector2) * gap * (t * t * t - 2.0 * t * t + t) + (b[1] as Vector2) * gap * (t * t * t - t * t)
				rows.append([Vector2(maxf(at.x, 0.0), at.y), (a[1] as Vector2).slerp(b[1], t)])
		rows.append(b)
	var space := base * where
	var flat := Vector3(squash.x, 1, squash.y)
	var k0 := points.size()
	for r in rows.size():
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			var ring := Vector3(sin(a), 0, cos(a))
			var at: Vector3 = ring * rows[r][0].x + Vector3(0, rows[r][0].y, 0)
			if rough > 0.0:
				at *= 1.0 + (sin(a * 3.0 + at.y * 40.0 + rough * 90.0) + sin(a * 5.0 + at.y * 23.0) * 0.6) * rough
			var n: Vector3 = (ring * rows[r][1].y - Vector3.UP * rows[r][1].x) / flat
			_corner(space * (at * flat), (space.basis * n).normalized(), tint.call(r, s, colour) if tint.is_valid() else colour)
	for r in rows.size() - 1:
		for s in sides:
			var a := k0 + r * (sides + 1) + s
			var b := a + sides + 1
			order.append_array([a, b + 1, a + 1, a, b, b + 1])

func ball(radius: Vector3, at: Vector3, colour: Color, sides := 10, rough := 0.0) -> void:
	_pick(colour)
	var big := maxf(radius.x, maxf(radius.y, radius.z))
	var rows := 14 if big > 0.05 else 10 if big > 0.02 else 6
	sides = maxi(sides, 26 if big > 0.05 else 16 if big > 0.02 else 9)
	var k := points.size()
	for r in rows + 1:
		var up := PI * r / rows - PI * 0.5
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			var out := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))
			var f := 1.0 + (sin(a * 3.0 + up * 4.0 + rough * 90.0) + sin(a * 5.0 + up * 7.0) * 0.6) * rough * cos(up)
			_corner(base * (at + out * radius * f), (base.basis * (out / radius)).normalized(), tint.call(r, s, colour) if tint.is_valid() else colour)
	for r in rows:
		for s in sides:
			var a := k + r * (sides + 1) + s
			var b := a + sides + 1
			order.append_array([a, b + 1, a + 1, a, b, b + 1])

func _face(a: int, b: int, c: int, out: Vector3) -> void:
	var over := (points[b] - points[a]).cross(points[c] - points[a]).dot(out) > 0.0
	order.append_array([a, c, b] if over else [a, b, c])

## A block whose edges have been handled for years.
func box(size: Vector3, where: Transform3D, colour: Color, _under := false) -> void:
	_pick(colour)
	var space := base * where
	var least := minf(size.x, minf(size.y, size.z))
	var worn := clampf(least * 0.2, 0.0006, 0.011)
	var half := size * 0.5
	var k := points.size()
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		for a in 3:
			var at := s * (half - Vector3.ONE * worn)
			at[a] = s[a] * half[a]
			var n := Vector3.ZERO
			n[a] = s[a]
			_corner(space * at, (space.basis * n).normalized(), colour)
	for a in 3:
		var u := 1 << ((a + 1) % 3)
		var v := 1 << ((a + 2) % 3)
		for side in 2:                           # the six faces
			var c := side << a
			var i := k + c * 3 + a
			var out := normals[i]
			_face(i, k + (c + u) * 3 + a, k + (c + u + v) * 3 + a, out)
			_face(i, k + (c + u + v) * 3 + a, k + (c + v) * 3 + a, out)
		for n in 4:                              # the twelve edges, along `a`
			var c := (u if n & 1 else 0) + (v if n & 2 else 0)
			var b1 := (a + 1) % 3
			var b2 := (a + 2) % 3
			var out := normals[k + c * 3 + b1] + normals[k + c * 3 + b2]
			var d := c + (1 << a)
			_face(k + c * 3 + b1, k + c * 3 + b2, k + d * 3 + b1, out)
			_face(k + d * 3 + b1, k + c * 3 + b2, k + d * 3 + b2, out)
	for c in 8:
		_face(k + c * 3, k + c * 3 + 1, k + c * 3 + 2, normals[k + c * 3] + normals[k + c * 3 + 1] + normals[k + c * 3 + 2])

## Thin ones are round.
func beam(from: Vector3, to: Vector3, thick: float, colour: Color, deep := 0.0) -> void:
	if deep == 0.0 and thick < 0.03:
		tube([from, to], [thick * 0.55, thick * 0.55], 8, colour)
	else:
		super.beam(from, to, thick, colour, deep)

## A bar along a curve, closed at its ends.
func tube(path: Array, radii: Array, sides: int, paint: Variant, flat := 1.0) -> void:
	_pick(paint)
	var line: Array = []
	var wide: Array = []
	var last := path.size() - 1
	var loop: bool = last > 2 and (path[0] as Vector3).distance_to(path[last]) < 0.001
	var steps := 4 if last > 1 and last < 10 and not paint is Callable else 1
	for r in last:
		var a: Vector3 = path[r]
		var b: Vector3 = path[r + 1]
		var before: Vector3 = path[r - 1] if r > 0 else path[last - 1] if loop else a * 2.0 - b
		var after: Vector3 = path[r + 2] if r + 2 <= last else path[1] if loop else b * 2.0 - a
		for k in steps:
			var t := float(k) / steps
			line.append(a.cubic_interpolate(b, before, after, t))
			wide.append(lerpf(radii[r], radii[r + 1], t))
	line.append(path[last])
	wide.append(radii[last])
	if not loop and not paint is Callable:
		for end in 2:
			var at: Vector3 = line[-1] if end == 0 else line[0]
			var way: Vector3 = (at - (line[-2] if end == 0 else line[1])).normalized()
			var r: float = wide[-1] if end == 0 else wide[0]
			for step: Array in [[0.7, 0.72], [1.0, 0.02]]:
				var over: Vector3 = at + way * minf(r * 0.5, 0.006) * step[0]
				if end == 0:
					line.append(over)
					wide.append(r * step[1])
				else:
					line.push_front(over)
					wide.push_front(r * step[1])
	super.tube(line, wide, maxi(sides, 8 if wide.max() < 0.008 else 12), paint, flat)

# ---------- small things there are many of ----------

## A thin bent leaf or petal: `cup` is how much it curls up at its end.
func blade(at: Vector3, way: Vector3, up: Vector3, long: float, wide: float, colour: Color, cup := 0.3, blunt := false) -> void:
	way = way.normalized()
	var side := way.cross(up).normalized()
	var over := side.cross(way).normalized()
	var shape: Array = [0.35, 0.95, 1.0, 0.62] if blunt else [0.25, 1.0, 0.72, 0.04]
	var grid: Array = []
	for r in 4:
		var t := r / 3.0
		var middle := at + way * long * t + over * long * cup * t * t
		var half: float = wide * 0.5 * shape[r]
		grid.append(PackedVector3Array([middle + side * half + over * half * 0.35, middle, middle - side * half + over * half * 0.35]))
	surface(grid, func(r: int, c: int) -> Color: return colour.darkened(0.24 - r * 0.08 + (0.06 if c == 1 else 0.0)), false)

func flower(at: Vector3, up: Vector3, size: float, colour: Color, petals := 7, heart := Color("f0b429")) -> void:
	up = up.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	for n in petals:
		var out := side.rotated(up, TAU * n / petals + 0.03 * n)
		blade(at + out * size * 0.16, out + up * 0.25, up, size * rng.randf_range(0.88, 1.05), size * 5.4 / petals, vary(colour, 0.08), 0.22, true)
	ball(Vector3.ONE * size * 0.27, at + up * size * 0.10, heart, 8)

func ring(at: Vector3, radius: float, thick: float, colour: Color, turn := Vector3.ZERO, squash := Vector2.ONE) -> void:
	var path: Array = []
	var t := put(at, turn)
	for n in 29:
		path.append(t * Vector3(cos(n * TAU / 28.0) * radius * squash.x, sin(n * TAU / 28.0) * radius * squash.y, 0))
	path[28] = path[0]
	tube(path, path.map(func(_p): return thick), 10, colour)
