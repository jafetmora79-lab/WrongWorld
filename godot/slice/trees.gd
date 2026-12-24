extends RefCounted
## Trees with a trunk, boughs and leaves. Each kind is made in three finenesses:
## 0 to stand under, 1 for across a field, 2 for the far woods and for shadows.

const Kit := preload("res://slice/kit.gd")
enum {SPRUCE, OAK, BIRCH, POPLAR, APPLE, BLOSSOM}
const BARK := Color("7d5f45")
const PALE_BARK := Color("e2dccd")

static func make(kind: int, seed_value: int, fine: int) -> ArrayMesh:
	var wood := Kit.new(seed_value)
	var leafy := Kit.new(seed_value + 50)
	leafy.coarse = fine > 0
	match kind:
		SPRUCE: _spruce(wood, leafy, fine)
		OAK: _broad(wood, leafy, fine, {"tall": 2.6, "thick": 0.42, "boughs": 6, "spread": 2.5, "rise": 1.7, "clump": 1.55, "green": Color(0.20, 0.33, 0.065)})
		BIRCH: _birch(wood, leafy, fine)
		POPLAR: _poplar(wood, leafy, fine)
		APPLE: _broad(wood, leafy, fine, {"tall": 1.6, "thick": 0.25, "boughs": 5, "spread": 1.45, "rise": 1.0, "clump": 1.05, "green": Color(0.24, 0.38, 0.075), "fruit": Color(0.62, 0.05, 0.03)})
		BLOSSOM: _broad(wood, leafy, fine, {"tall": 1.7, "thick": 0.24, "boughs": 5, "spread": 1.5, "rise": 1.1, "clump": 1.05, "green": Color(0.85, 0.46, 0.56)})
	var out := wood.mesh(Kit.material(0.55))
	var leaves := leafy.mesh(Kit.leaves())
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leaves.surface_get_arrays(0))
	out.surface_set_material(1, Kit.leaves())
	return out

## A cloud of leaves round a dark middle. `heart` is the middle of the whole crown:
## light falls on the crown as one round thing.
static func _clump(k: Kit, at: Vector3, size: Vector3, green: Color, heart: Vector3, fine: int, count := 70, long := 0.62, flower := Color(0, 0, 0, 0)) -> void:
	var first := k.points.size()
	k.ball(size * (0.86 if fine == 2 else 0.80), at, green, 7 if fine > 0 else 9, 0.12 if fine == 2 else 0.05)
	for i in range(first, k.points.size()):
		var up := (k.points[i] - at).y / size.y
		var out := (k.points[i] - heart).normalized()
		k.normals[i] = (k.normals[i] * 0.6 + out * 0.6 + Vector3(0, 0.25, 0)).normalized()
		var tone := lerpf(0.42, 1.0, clampf(up * 0.5 + 0.5, 0.0, 1.0)) if fine == 2 else 0.42
		k.colours[i] = Color(green * tone, 1.0)
	var many: int = [count, int(count * 0.8), 20][fine]
	var bigger: float = [1.0, 1.12, 1.75][fine]
	for n in many:
		var h := 1.0 - 1.9 * (n + 0.5) / many        # evenly over the ball, but for its very foot
		var a := n * 2.39996 + k.rng.randf() * 0.4
		var flat := sqrt(maxf(1.0 - h * h, 0.0))
		var out := Vector3(cos(a) * flat, h, sin(a) * flat)
		var from := at + out * size * k.rng.randf_range(0.70, 0.92)
		var way := (out + Vector3(k.rng.randf_range(-0.7, 0.7), k.rng.randf_range(-0.55, 0.45), k.rng.randf_range(-0.7, 0.7))).normalized()
		var light := ((from - heart).normalized() + out * 0.5 + Vector3(0, 0.35, 0)).normalized()
		var tone := lerpf(0.62, 1.22, h * 0.5 + 0.5) * k.rng.randf_range(0.8, 1.2)
		k.spray(from - way * long * 0.25, way, out, long * bigger * k.rng.randf_range(0.9, 1.4), long * bigger * 0.95, Color(green * tone, 1.0), 0.6, light)
		if flower.a > 0.0 and fine < 2 and n % 13 == 0:
			var there := at + out * size * 1.02 - Vector3(0, 0.1, 0)
			k.ball(Vector3.ONE * (0.085 if fine == 0 else 0.11), there, k.vary(flower, 0.25), 6 if fine == 0 else 4)

## A bent trunk that flares into roots.
static func _trunk(k: Kit, foot: float, tip: float, tall: float, bend: Vector3, fine: int, bark: Color) -> void:
	var path := []
	var radii := []
	var steps: int = [7, 4, 2][fine]
	for n in steps + 1:
		var t := float(n) / steps
		path.append(bend * sin(t * PI * 0.8) + Vector3(0, tall * t - 0.1, 0))
		radii.append(lerpf(foot, tip, t) + foot * 0.55 * pow(1.0 - t, 5.0))
	k.tube(path, radii, [11, 7, 5][fine], func(r: int, c: int) -> Color: return Color(bark * (0.78 + 0.22 * float((r * 3 + c * 5) % 4) / 3.0), 1.0))
	if fine == 0:
		for n in 5:
			var a := n * 1.257 + k.rng.randf_range(-0.3, 0.3)
			var out := Vector3(cos(a), 0, sin(a))
			k.tube([out * foot * 0.5 + Vector3(0, foot * 1.3, 0), out * foot * 1.35 + Vector3(0, foot * 0.32, 0), out * foot * 2.5 - Vector3(0, 0.08, 0)], [foot * 0.42, foot * 0.34, foot * 0.10], 6, k.vary(bark, 0.1))

static func _broad(wood: Kit, leafy: Kit, fine: int, form: Dictionary) -> void:
	var bend: Vector3 = Vector3(wood.rng.randf_range(-0.2, 0.2), 0, wood.rng.randf_range(-0.2, 0.2)) * form.tall * 0.4
	_trunk(wood, form.thick, form.thick * 0.68, form.tall, bend, fine, BARK)
	var fork: Vector3 = bend * sin(PI * 0.8) + Vector3(0, form.tall - 0.15, 0)
	var heart: Vector3 = fork + Vector3(0, form.rise + 0.2, 0)
	var fruit: Color = form.get("fruit", Color(0, 0, 0, 0))
	for n in form.boughs:
		var a: float = TAU * n / form.boughs + wood.rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var far: float = form.spread * wood.rng.randf_range(0.82, 1.1)
		var up: float = form.rise * (0.45 if n % 2 == 0 else 1.0) * wood.rng.randf_range(0.85, 1.15)
		var end := fork + out * far * (0.78 if n % 2 == 1 else 1.0) + Vector3(0, up, 0)
		var size: float = form.clump * wood.rng.randf_range(0.88, 1.12)
		if fine < 2:
			wood.tube([fork - Vector3(0, 0.3, 0), fork + out * far * 0.42 + Vector3(0, up * 0.3, 0), end], [form.thick * 0.55, form.thick * 0.36, form.thick * 0.12], 7 if fine == 0 else 4, wood.vary(BARK, 0.1))
		if fine < 2 or n % 2 == 0 or form.boughs < 6:
			_clump(leafy, end, Vector3(size, size * 0.78, size), leafy.vary(form.green, 0.13), heart, fine, 74, form.clump * 0.42, fruit)
	var top: float = form.clump * 1.28
	_clump(leafy, heart + Vector3(0.1, form.rise * 0.42, -0.1), Vector3(top, top * 0.85, top), leafy.vary(form.green * 1.08, 0.05), heart, fine, 105, form.clump * 0.42, fruit)

static func _birch(wood: Kit, leafy: Kit, fine: int) -> void:
	var stems := 2 if wood.rng.randf() < 0.5 else 1
	for s in stems:
		var lean := Vector3(0.5 if s == 0 else -0.65, 0, 0.2 if s == 0 else -0.25)
		var tall := 5.6 if s == 0 else 4.7
		var path := []
		var radii := []
		var steps: int = [16, 5, 2][fine]
		for n in steps + 1:
			var t := float(n) / steps
			path.append(lean * (t * 0.5 + t * t) + Vector3(sin(t * 5.0) * 0.06, tall * t - 0.1, 0))
			radii.append(lerpf(0.19, 0.045, t) + 0.09 * pow(1.0 - t, 7.0))
		wood.tube(path, radii, [9, 6, 4][fine], func(r: int, c: int) -> Color:       # pale, with black scars
			return Color("4a4038") if fine == 0 and (r == 0 or (r * 7 + c * 3) % 11 < 2) else Color(PALE_BARK * (0.86 + 0.14 * float(c % 3) * 0.5), 1.0))
		var green := Color(0.38, 0.50, 0.09) if s == 0 else Color(0.44, 0.51, 0.10)
		var heart: Vector3 = path[-1] - Vector3(0, tall * 0.25, 0)
		for n in ([7, 7, 3][fine] as int):
			var t := lerpf(0.42, 1.0, float(n) / ([6, 6, 2][fine] as int))
			var a := n * 2.4 + s
			var on := lean * (t * 0.5 + t * t) + Vector3(0, tall * t, 0)
			var reach := 0.95 * sin(PI * clampf(1.12 - t, 0.0, 1.0)) + 0.1
			var at := on + Vector3(cos(a), 0.1, sin(a)) * reach
			var size := lerpf(0.95, 0.62, t) * (1.35 if fine == 2 else 1.0)
			if fine == 0:
				wood.tube([on - Vector3(0, 0.45, 0), at], [0.05, 0.015], 4, Color("6d6257"))
			_clump(leafy, at, Vector3(size * 0.92, size, size * 0.92), leafy.vary(green, 0.14), heart, fine, 44, 0.42)

static func _poplar(wood: Kit, leafy: Kit, fine: int) -> void:
	_trunk(wood, 0.26, 0.08, 6.4, Vector3(0.1, 0, 0.05), fine, BARK.lightened(0.1))
	for n in ([8, 8, 3][fine] as int):
		var t := float(n) / ([7, 7, 2][fine] as int)
		var size := 1.06 * sin(PI * (0.20 + t * 0.70)) + 0.14
		var a := n * 2.4
		var at := Vector3(cos(a) * 0.22, lerpf(1.7, 7.4, t), sin(a) * 0.22)
		_clump(leafy, at, Vector3(size, 1.05 if fine < 2 else 1.75, size), leafy.vary(Color(0.24, 0.39, 0.075), 0.1), Vector3(0, at.y - 0.3, 0), fine, 52, 0.46)

## Whorl on whorl of drooping boughs.
static func _spruce(wood: Kit, leafy: Kit, fine: int) -> void:
	var tall := 7.6
	wood.tube([Vector3(0, -0.1, 0), Vector3(0, 0.5, 0), Vector3(0.05, tall * 0.9, 0)], [0.40, 0.25, 0.03], [9, 6, 4][fine], BARK.darkened(0.15))
	var tiers: int = [15, 11, 6][fine]
	var green := Color(0.10, 0.235, 0.10)
	for n in tiers:
		var t := float(n) / (tiers - 1)
		var y := lerpf(1.25, tall - 0.55, pow(t, 0.92))
		var wide := lerpf(2.15, 0.34, pow(t, 0.85)) * leafy.rng.randf_range(0.92, 1.08)
		var deep: float = lerpf(1.5, 1.0, t) * [0.75, 1.0, 1.55][fine]
		var first := leafy.points.size()          # a dark skirt, so no sky shows through
		var skirt := wide * (0.50 if fine < 2 else 0.80)
		leafy.turned([Vector2(skirt, y - deep * 0.42), Vector2(skirt * 0.5, y + deep * 0.18), Vector2(0.03, y + deep * 0.75)], 9 if fine == 0 else 7, Transform3D(Basis(Vector3.UP, n * 0.7), Vector3.ZERO), green, Vector2.ONE, 0.05)
		for i in range(first, leafy.points.size()):
			var edge := Vector2(leafy.points[i].x, leafy.points[i].z).length() / maxf(skirt, 0.01)
			leafy.colours[i] = Color(green * (lerpf(0.55, 1.15, edge) if fine == 2 else 0.42), 1.0)
		var boughs: int = [maxi(int(wide * 9.0), 7), maxi(int(wide * 6.0), 6), 7][fine]
		for b in boughs:
			var a := TAU * b / boughs + n * 0.9 + leafy.rng.randf_range(-0.12, 0.12)
			var out := Vector3(cos(a), 0, sin(a))
			var long := wide * leafy.rng.randf_range(0.86, 1.12)
			var way := (out + Vector3(0, lerpf(-0.38, -0.62, t), 0)).normalized()
			var tone := leafy.rng.randf_range(0.8, 1.25)
			leafy.needles(Vector3(0, y + 0.12, 0) + out * long * 0.12, way, Vector3.UP, long * 0.95, long * lerpf(0.62, 0.9, t) * [1.0, 1.35, 1.7][fine], Color(green * tone, 1.0), 0.5 * t + 0.3, (out + Vector3(0, 0.75, 0)).normalized())
