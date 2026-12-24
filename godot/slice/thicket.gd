extends Node3D
## A year or two of nobody cutting anything back: bushes, ferns, brambles,
## saplings, mossy rocks, low rises in the ground, and what was left out in it.
## You can walk through all of it except the rocks.

const Kit := preload("res://slice/kit.gd")
const Quality := preload("res://slice/quality.gd")
const Houses := preload("res://slice/houses.gd")
const BLOCK := 24.0
const GREEN := Color(0.15, 0.27, 0.055)

var scenery: Node3D
var town: Node3D
var giant: Node3D
var clear_of: Array = []             # [place, room]: kept open
var rises: Array = []                # [middle, radius, height]

var _clumps := FastNoiseLite.new()

func setup(owner_scenery: Node3D, owner_town: Node3D, owner_giant: Node3D, keep: Array) -> void:
	scenery = owner_scenery
	town = owner_town
	giant = owner_giant
	clear_of = keep
	_clumps.seed = 31
	_clumps.frequency = 0.045
	_choose_rises()

## How high the ground stands there.
func ground(x: float, z: float) -> float:
	var out := 0.0
	for r: Array in rises:
		var d := Vector2(x - r[0].x, z - r[0].z).length()
		if d < r[1]:
			var big: float = (r[1] * r[1] + r[2] * r[2]) / (2.0 * r[2])
			out = maxf(out, sqrt(big * big - d * d) - big + r[2])
	return out

func _far_from_him(at: Vector3, room: float) -> bool:
	for n in 8:
		var a := TAU * n / 8.0
		if giant.height(at.x + cos(a) * room, at.z + sin(a) * room) > 0.0:
			return false
	return giant.height(at.x, at.z) <= 0.0

func _open(at: Vector3, room: float) -> bool:
	for c: Array in clear_of:
		if Vector2(at.x - c[0].x, at.z - c[0].z).length() < c[1] + room:
			return false
	for c: Vector3 in scenery.cauldrons:
		if Vector2(at.x - c.x, at.z - c.z).length() < 2.4 + room:
			return false
	return true

# ---------- the lie of the land ----------

func _choose_rises() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for n in 400:
		if rises.size() >= 22:
			break
		var at := Vector3(rng.randf_range(-92, 92), 0, rng.randf_range(-112, 92))
		var r := rng.randf_range(6.0, 11.0)
		var fits: bool = _far_from_him(at, r + 5.0) and _far_from_him(at, r * 0.5) and _open(at, r) and not town.built(at, r + 2.0)
		for k in 12:
			var edge := at + Vector3(cos(k * 0.5236), 0, sin(k * 0.5236)) * (r + 0.5)
			fits = fits and town.worn(edge.x, edge.z) < 0.05
		fits = fits and town.worn(at.x, at.z) < 0.05
		for other: Array in rises:
			fits = fits and other[0].distance_to(at) > other[1] + r + 1.0
		if fits:
			rises.append([at, r, r * rng.randf_range(0.10, 0.17)])

func _build_rises() -> void:
	for r: Array in rises:
		var big: float = (r[1] * r[1] + r[2] * r[2]) / (2.0 * r[2])
		var kit := Kit.new(1)
		var profile := []
		for n in 8:
			var d: float = r[1] * (1.0 - n / 7.0)
			profile.append(Vector2(d, sqrt(big * big - d * d) - big + r[2] + (-0.03 if n == 0 else 0.0)))
		kit.turned(profile, 28, Transform3D(), Color.WHITE)
		var node := MeshInstance3D.new()
		node.mesh = kit.mesh(scenery.ground_material)
		node.position = r[0]
		add_child(node)
		var body := StaticBody3D.new()       # the top of a great buried ball
		var shape := CollisionShape3D.new()
		var form := SphereShape3D.new()
		form.radius = big
		shape.shape = form
		body.position = r[0] + Vector3(0, r[2] - big, 0)
		body.add_child(shape)
		add_child(body)

# ---------- what grows ----------

func _plants(coarse := false) -> Array:
	var out := []
	var kinds := [
		func(k: Kit): k.bush(Vector3.ZERO, Vector3(0.95, 0.95, 0.9), 120, GREEN, 0.34),
		func(k: Kit): k.bush(Vector3.ZERO, Vector3(0.8, 0.75, 0.85), 100, Color(0.20, 0.31, 0.07), 0.29, Color(0.85, 0.45, 0.62)),
		func(k: Kit):                        # three together, like something that seeded itself
			k.bush(Vector3(-0.5, 0, 0.1), Vector3(0.8, 1.15, 0.8), 85, Color(0.11, 0.23, 0.07), 0.36)
			k.bush(Vector3(0.55, 0, -0.2), Vector3(0.75, 0.8, 0.7), 65, Color(0.14, 0.27, 0.06), 0.33)
			k.bush(Vector3(0.1, 0, 0.7), Vector3(0.55, 0.5, 0.5), 40, Color(0.18, 0.31, 0.06), 0.27),
		func(k: Kit): k.fern(Vector3.ZERO, 0.85, 9, Color(0.17, 0.31, 0.06)),
		_bramble,
		_sapling,
		_tall,
	]
	for n in kinds.size():
		var kit := Kit.new(n + 500)
		kit.coarse = coarse
		kinds[n].call(kit)
		out.append(kit.mesh(Kit.leaves()))
	return out

## Long arching canes with thorny leaves and berries.
func _bramble(k: Kit) -> void:
	for c in 11:
		var a := c * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var long := k.rng.randf_range(1.0, 1.7)
		var before := Vector3.ZERO
		for s in range(1, 9):
			var t := s / 8.0
			var here := out * long * t + Vector3(0, long * 1.9 * t * (1.0 - t * 0.92), 0)
			k.leaf(before, here - before, Vector3.UP, before.distance_to(here) * 1.15, 0.035, Color(0.20, 0.09, 0.05), t)
			for turn in [-1.0, 1.0]:
				k.leaf(here, out.cross(Vector3.UP) * turn + Vector3(0, 0.3, 0) + out * 0.3, Vector3.UP, 0.2, 0.13, k.vary(Color(0.14, 0.23, 0.06), 0.3), t)
			if s > 4 and k.rng.randf() < 0.4:
				for b in 3:
					k.leaf(here + Vector3(0, -0.02, 0), Vector3(cos(b * 2.1), -0.5, sin(b * 2.1)), Vector3.UP, 0.07, 0.07, Color(0.28, 0.03, 0.08), t)
			before = here

## A tree in its second summer.
func _sapling(k: Kit) -> void:
	var tip := Vector3(0.12, 2.5, 0.05)
	for turn in 3:
		k.leaf(Vector3.ZERO, tip, Vector3(cos(turn * 1.05), 0, sin(turn * 1.05)), tip.length(), 0.075, Color(0.22, 0.14, 0.08), 0.6)
	for b in 11:
		var h := lerpf(0.75, 2.4, b / 10.0)
		var a := b * 2.4
		var from := tip * (h / 2.5)
		var way := Vector3(cos(a), 0.65, sin(a)).normalized()
		var long := lerpf(0.75, 0.3, b / 10.0)
		k.leaf(from, way, Vector3.UP, long, 0.03, Color(0.22, 0.14, 0.08), 0.8)
		for n in 9:
			var at := from + way * long * (0.35 + 0.08 * n)
			k.leaf(at, way + Vector3(k.rng.randf_range(-1, 1), k.rng.randf_range(-0.5, 0.6), k.rng.randf_range(-1, 1)), Vector3.UP, 0.2, 0.12, k.vary(Color(0.24, 0.36, 0.08), 0.25), 1.0)

## Grass gone to seed, with thistles in it.
func _tall(k: Kit) -> void:
	for n in 34:
		var a := n * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * sqrt(n / 34.0) * 0.6
		var tall := k.rng.randf_range(0.55, 1.05)
		var way := Vector3(cos(a) * 0.25 + k.rng.randf_range(-0.12, 0.12), 1, sin(a) * 0.25)
		k.leaf(at, way, Vector3(cos(a * 1.7), 0, sin(a * 1.7)), tall, 0.035, k.vary(Color(0.30, 0.36, 0.11), 0.25), tall, Vector3.UP)
		if n % 3 == 0:
			k.leaf(at + way.normalized() * tall * 0.85, way, Vector3(sin(a), 0, cos(a)), 0.2, 0.055, Color(0.50, 0.42, 0.18), 1.0, Vector3.UP)

func _rocks() -> Array:
	var out := []
	for n in 3:
		var kit := Kit.new(n + 600)
		kit.ball(Vector3(0.8, 0.62, 0.7), Vector3(0, 0.25, 0), kit.vary(Color("7f7a70")), 11, 0.09 + n * 0.02)
		kit.ball(Vector3(0.42, 0.34, 0.4), Vector3(0.75, 0.1, 0.35), kit.vary(Color("8a8377")), 9, 0.12)
		if n == 1:
			kit.ball(Vector3(0.3, 0.22, 0.26), Vector3(-0.6, 0.06, 0.6), kit.vary(Color("76716a")), 8, 0.1)
		out.append(kit.mesh(Kit.material(1.0)))
	return out

func _mushrooms() -> ArrayMesh:
	var kit := Kit.new(610)
	for n in 6:
		var at := Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * 0.07 * n
		var s := kit.rng.randf_range(0.5, 1.0)
		kit.turned([Vector2(0.03, 0), Vector2(0.022, 0.13)], 7, Transform3D(Basis.from_scale(Vector3.ONE * s), at), Color("e6dcc6"))
		kit.turned([Vector2(0.03, 0.12), Vector2(0.10, 0.11), Vector2(0.085, 0.16), Vector2(0.04, 0.19), Vector2(0, 0.195)], 9, Transform3D(Basis.from_scale(Vector3.ONE * s), at), Color("b0522f") if n % 2 == 0 else Color("c98f4f"))
	return kit.mesh(Kit.material(0.0))

func grow() -> void:
	_build_rises()
	var plants := _plants()
	var sparse := _plants(true)
	var rocks := _rocks()
	var meshes := plants + rocks + [_mushrooms()]
	var spots := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var z := -170.0
	while z < 96.0:
		var x := -96.0
		while x < 112.0:
			var at := Vector3(x + rng.randf_range(-1.1, 1.1), 0, z + rng.randf_range(-1.1, 1.1))
			x += 2.2
			if giant.height(at.x, at.z) > 0.0 or town.worn(at.x, at.z) > 0.12:
				continue
			var thick := _clumps.get_noise_2d(at.x, at.z) * 0.6 + 0.5
			var by_him := not _far_from_him(at, 2.2)
			var verge: bool = town.worn(at.x + 1.6, at.z) + town.worn(at.x - 1.6, at.z) + town.worn(at.x, at.z + 1.6) + town.worn(at.x, at.z - 1.6) > 0.25
			var chance := clampf(thick * 0.85, 0.08, 0.8)
			if at.distance_to(town._start) < 40.0:     # you see this part first and most
				chance = minf(chance * 1.5 + 0.06, 0.85)
			if by_him:
				chance = maxf(chance, 0.55)
			elif verge:
				chance = maxf(chance * 0.7, 0.4)
			if rng.randf() > chance or not _open(at, 0.0) or town.built(at, 0.7) or town.trees.any(func(t): return t[0].distance_squared_to(at) < 2.6):
				continue
			var roll := rng.randf()
			var kind := 3
			var size := rng.randf_range(0.7, 1.25)
			if by_him:                       # low things only, so he can always be reached and seen
				kind = 3 if roll < 0.55 else 6 if roll < 0.8 else 1 if roll < 0.92 else 10
				size *= 0.72
			elif verge:
				kind = 6 if roll < 0.45 else 3 if roll < 0.65 else 1 if roll < 0.85 else 7 + rng.randi() % 3
				size *= 0.8
			elif thick > 0.5:
				kind = 0 if roll < 0.24 else 1 if roll < 0.38 else 2 if roll < 0.54 else 3 if roll < 0.7 else 4 if roll < 0.82 else 5 if roll < 0.9 else 7 + rng.randi() % 4
			else:
				kind = 6 if roll < 0.5 else 3 if roll < 0.7 else 0 if roll < 0.8 else 5 if roll < 0.84 else 7 + rng.randi() % 4
			var basis_ := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.85, 1.15), size))
			at.y = ground(at.x, at.z) - 0.03
			var key := Vector3i(floori(at.x / BLOCK), floori(at.z / BLOCK), kind)
			if not spots.has(key):
				spots[key] = []
			spots[key].append(Transform3D(basis_, at))
			if kind in [7, 8, 9] and size > 0.95 and _far_from_him(at, 9.0) and _far_from_him(at, 18.0):   # nothing to trip on where you work
				scenery._solid(at, 0.6 * size, 0.7 * size)
		z += 2.2
	for key: Vector3i in spots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key.z]
		mm.instance_count = spots[key].size()
		var middle := Vector3((key.x + 0.5) * BLOCK, 0, (key.y + 0.5) * BLOCK)
		for n in spots[key].size():
			var t: Transform3D = spots[key][n]
			t.origin -= middle
			mm.set_instance_transform(n, t)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = middle
		if not key.z in [2, 7, 8, 9]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var seen := 55.0 if key.z in [3, 6, 10] else 85.0
		if key.z in [0, 1, 2, 3]:                # simpler ones further off
			Quality.plant(node, 0.0, 34.0)
			Quality.plant(Quality.again(node, spots[key], sparse[key.z]), 34.0, seen)
		else:
			Quality.plant(node, 0.0, seen)
	_left_behind()

## What people put down and never came back for.
func _left_behind() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70
	var made := 0
	for n in 300:
		if made >= 11:
			break
		var at: Vector3 = Vector3(rng.randf_range(-88, 92), 0, rng.randf_range(-100, 88)) if made > 2 else town._start + Vector3(rng.randf_range(-16, 24), 0, rng.randf_range(-22, 26))
		if not _far_from_him(at, 5.0) or not _open(at, 3.0) or town.worn(at.x, at.z) > 0.0 or town.built(at, 4.0) or ground(at.x, at.z) > 0.0:
			continue
		var kit := Kit.new(n + 700)
		var leafy := Kit.new(n + 800)
		match made % 4:
			0:
				Houses.cart(kit, Transform3D(), true)
				leafy.bush(Vector3(0.7, 0, -0.9), Vector3(0.8, 0.7, 0.7), 110, GREEN, 0.24)
				leafy.fern(Vector3(-0.9, 0, 0.8), 0.7, 7, Color(0.18, 0.32, 0.07))
			1:                               # a field wall, half down
				for s in 4:
					Houses.stones(kit, Vector3(2.0, [1.0, 0.75, 0.32, 0.9][s], 0.55), Kit.put(Vector3((s - 1.5) * 2.0, 0, 0)), Color("85807a"), 0.55)
				for s in 7:
					kit.ball(Vector3(0.24, 0.18, 0.2), Vector3(rng.randf_range(0, 2.4), 0.1, rng.randf_range(0.4, 1.2)), kit.vary(Color("85807a"), 0.2), 7, 0.1)
				leafy.ivy(Vector3(-2.6, 0, 0.3), Vector3.RIGHT, Vector3.BACK, 2.6, 0.95, 150)
				leafy.bush(Vector3(2.9, 0, -0.7), Vector3(1.0, 0.9, 0.8), 140, Color(0.13, 0.25, 0.06), 0.25)
			2:                               # a fence nobody mended
				Houses.fence(kit, Vector3(-4, 0, 0), Vector3(4, 0, 0.6), 0.4)
				leafy.bush(Vector3(-2.2, 0, 0.3), Vector3(0.9, 0.85, 0.7), 130, GREEN, 0.25)
				_bramble(leafy)
			3:                               # a fallen trunk
				kit.turned([Vector2(0.34, -1.9), Vector2(0.36, -0.6), Vector2(0.31, 0.9), Vector2(0.27, 2.0), Vector2(0, 2.0)], 11, Kit.put(Vector3(0, 0.27, 0), Vector3(0, 0, PI * 0.5)), Color("5a4634"), Vector2.ONE, 0.03)
				kit.beam(Vector3(0.6, 0.4, 0), Vector3(0.9, 1.25, 0.35), 0.1, Color("5a4634"))
				for s in 5:
					leafy.fern(Vector3(rng.randf_range(-1.8, 1.8), 0, 0.45 * (1 if s % 2 == 0 else -1)), 0.55, 7, Color(0.17, 0.31, 0.06))
		town._add(kit, leafy, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), 110.0)
		made += 1
