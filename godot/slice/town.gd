extends Node3D
## The town at his feet: one road from the workshop, past the square, down a
## crooked street of houses and out of the valley, with a lane off it. It has
## been a year or two since anyone felt like mending anything.

const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Folk := preload("res://slice/folk.gd")
const Trees := preload("res://slice/trees.gd")
const Hen := preload("res://slice/hen.gd")
const Cottage := preload("res://slice/cottage.gd")

const SQUARE := Vector3(81, 0, -72)
const STREET := [Vector3(62, 0, -64), Vector3(61, 0, -80), Vector3(53, 0, -98), Vector3(34, 0, -111), Vector3(8, 0, -118), Vector3(-22, 0, -117),
	Vector3(-52, 0, -112), Vector3(-88, 0, -124), Vector3(-130, 0, -152)]
const FROM := Vector2(-112, -178)    # the ground the road map covers
const SIZE := Vector2(226, 168)
const CELL := 0.5

var scenery: Node3D
var street := Curve3D.new()
var lane := Curve3D.new()
var branch := Curve3D.new()
var paths: Array = []                # [curve, half width, cobbled]
var homes: Array = []                # {at, turn, wide, deep}: where the houses stand
var cottage := Cottage.new()         # and the empty one by the road, the last of them
var trees: Array = []                # where the town's own trees stand
var hens: Array = []
var folk: Array = []
var playground := Vector3.INF         # where the children run: nothing is planted there
var _worn := {}                      # how many there are of each already
var lamps: Array = []

var _map: Image
var _cells := Vector2i(SIZE / CELL)
var _start := Vector3.ZERO

func setup(owner_scenery: Node3D, start: Vector3) -> void:
	scenery = owner_scenery
	_start = start
	var first := [start + Vector3(-7, 0, 3), start + Vector3(0, 0, -7)]
	street = _curve(first + STREET)
	lane = _curve([Vector3(20, 0, -118), Vector3(23, 0, -131), Vector3(15, 0, -147), Vector3(12, 0, -176)])
	branch = _curve([Vector3(61.5, 0, -70), Vector3(71, 0, -72.5), SQUARE + Vector3(0, 0, -3.4), Vector3(97, 0, -70), Vector3(113, 0, -76)])
	paths = [[street, 2.5, 0.0], [lane, 1.9, 0.0], [branch, 2.2, 0.0],
		[_curve([Vector3(6, 0, -118), Vector3(3, 0, -102), Vector3(0.5, 0, -87)]), 1.1, 0.0],
		[_curve([Cottage.AT + Vector3(12.5, 0, 1.5), Cottage.AT + Vector3(8.5, 0, 0.4), Cottage.AT + Vector3(5.0, 0, 0)]), 0.8, 0.0],
		[_curve([Vector3(61, 0, -61), Vector3(48, 0, -57), Vector3(38, 0, -51)]), 1.2, 0.0]]

func _curve(spots: Array) -> Curve3D:
	var out := Curve3D.new()
	out.bake_interval = 0.5
	for n in spots.size():
		var ease_: Vector3 = (spots[mini(n + 1, spots.size() - 1)] - spots[maxi(n - 1, 0)]) * 0.17
		out.add_point(spots[n], -ease_, ease_)
	return out

func _ready() -> void:
	_paint_roads()
	_place_homes()
	_furnish()
	_people()

# ---------- the road ----------

func _paint_roads() -> void:
	_map = Image.create(_cells.x, _cells.y, false, Image.FORMAT_RGB8)
	for path: Array in paths:
		var points: PackedVector3Array = path[0].get_baked_points()
		for n in range(0, points.size(), 2):
			# cobbled through the middle of town, bare earth beyond
			var stone := smoothstep(60.0, 30.0, points[n].distance_to(Vector3(20, 0, -114))) if path[0] == street else 0.0
			stone = maxf(stone, smoothstep(17.0, 9.0, points[n].distance_to(SQUARE)))
			_dab(points[n], path[1] * 1.45, stone, false)
	_dab(SQUARE, 9.0, 1.0, true)
	_dab(_start + Vector3(-8, 0, 4), 6.0, 0.0, true)
	scenery.ground_material.set_shader_parameter("road_map", ImageTexture.create_from_image(_map))
	scenery.ground_material.set_shader_parameter("road_from", FROM)
	scenery.ground_material.set_shader_parameter("road_size", SIZE)

func _dab(at: Vector3, r: float, stone: float, yard: bool) -> void:
	var low := Vector2i(((Vector2(at.x - r, at.z - r) - FROM) / CELL).floor())
	var high := Vector2i(((Vector2(at.x + r, at.z + r) - FROM) / CELL).ceil())
	for j in range(maxi(low.y, 0), mini(high.y, _cells.y - 1) + 1):
		for i in range(maxi(low.x, 0), mini(high.x, _cells.x - 1) + 1):
			var d := Vector2(FROM.x + (i + 0.5) * CELL - at.x, FROM.y + (j + 0.5) * CELL - at.z).length() / r
			if d >= 1.0:
				continue
			var c := _map.get_pixel(i, j)
			if yard:
				c.b = maxf(c.b, minf((1.0 - d) * 2.4, 1.0))
			else:
				c.r = maxf(c.r, 1.0 - d)
			c.g = maxf(c.g, stone)
			_map.set_pixel(i, j, c)

## How trodden the ground is there, 0 to 1.
func worn(x: float, z: float) -> float:
	var i := int((x - FROM.x) / CELL)
	var j := int((z - FROM.y) / CELL)
	if _map == null or i < 0 or j < 0 or i >= _cells.x or j >= _cells.y:
		return 0.0
	var c := _map.get_pixel(i, j)
	return maxf(c.r, c.b)

## Is there a house, or its doorstep, within `room` of here?
func built(at: Vector3, room := 0.0) -> bool:
	for h: Dictionary in homes:
		var p: Vector3 = (h.at - at) * Basis(Vector3.UP, h.turn)
		if absf(p.x) < h.wide * 0.5 + room and absf(p.z) < h.deep * 0.5 + room:
			return true
	return at.distance_to(SQUARE) < 21.0 + room

# ---------- the houses ----------

func _place_homes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var models := []                         # eight designs, each used a few times
	for k in 8:
		var wide: float = [5.4, 6.6, 5.0, 7.4, 5.8, 6.2, 4.8, 6.8][k]
		var deep: float = [4.6, 5.0, 4.4, 5.2, 4.8, 4.6, 4.4, 5.0][k]
		var kit := Kit.new(k + 11)
		var leafy := Kit.new(k + 31)
		var smoke := Houses.home(kit, leafy, wide, deep, 2 if k in [1, 4, 6] else 1, k)
		var far := Kit.new(k + 11)
		far.plain = true
		Houses.home(far, null, wide, deep, 2 if k in [1, 4, 6] else 1, k)
		models.append({"wide": wide, "deep": deep, "far": far.mesh(Kit.material(1.0)), "house": kit.mesh(Kit.material(1.0)), "ivy": leafy.mesh(Kit.leaves()), "smoke": smoke, "roof": kit.get_meta("roof"), "door": kit.get_meta("door"), "front": kit.get_meta("front"), "blocks": kit.blocks, "climb": _climbing(kit.get_meta("roof"), wide, deep), "look": k})
	var next := 0
	for path: Array in [[street, 40.0, 205.0, 2.5], [lane, 7.0, 47.0, 1.9]]:
		for side in [1.0, -1.0]:
			var along: float = path[1]
			while along < path[2]:
				var model: Dictionary = models[next % 8]
				var here: Vector3 = path[0].sample_baked(along)
				var ahead: Vector3 = (path[0].sample_baked(along + 1.0) - here).normalized()
				var out: Vector3 = ahead.cross(Vector3.UP) * side
				var at: Vector3 = here + out * (path[3] + 2.3 + model.deep * 0.5 + rng.randf_range(0.0, 1.8))
				var turn := atan2(-out.x, -out.z) + rng.randf_range(-0.08, 0.08)
				if _free(at, turn, model.wide, model.deep):
					_home(model, at, turn, next)
					next += 1
					along += model.wide + rng.randf_range(2.6, 5.0)
				else:
					along += 1.5
	add_child(cottage)
	cottage.build()
	homes.append(cottage.home())

func _free(at: Vector3, turn: float, wide: float, deep: float) -> bool:
	if at.z > -88.0 or at.distance_to(SQUARE) < 24.0 or at.x < -72.0:
		return false
	for c: Vector3 in scenery.cauldrons:
		if c.distance_to(at) < 8.0:
			return false
	for x in [-0.55, 0.0, 0.55]:
		for z in [-0.6, 0.0, 0.62]:
			var p := at + Basis(Vector3.UP, turn) * Vector3(x * wide, 0, z * deep)
			if worn(p.x, p.z) > 0.05:
				return false
	for h: Dictionary in homes:
		if h.at.distance_to(at) < (h.wide + wide) * 0.5 + 1.6:
			return false
	return true

func _home(model: Dictionary, at: Vector3, turn: float, n: int) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = turn
	add_child(root)
	for mesh: Mesh in [model.house, model.ivy, model.far]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh == model.far:
			node.visibility_range_begin = 62.0
			var shade: MeshInstance3D = node.duplicate()     # the plain one throws the shadow for both
			shade.visibility_range_begin = 0.0
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			root.add_child(shade)
		else:
			node.visibility_range_end = 62.0
		root.add_child(node)
	Kit.harden(root, model.blocks).set_meta("home", str(n))
	var climb := Kit.harden(root, [[model.climb, Transform3D()]])      # and what sticky boots hold on to
	climb.collision_layer = 256                 # HOUSE in slice/climber.gd
	climb.set_meta("home", str(n))
	homes.append({"key": str(n), "look": model.look, "mesh": model.house, "near": root.get_child(0), "far": root.get_child(3), "smoke": model.smoke, "smokes": n % 3 == 0, "step": Vector3(model.door, 0.45, model.deep * 0.5), "at": at, "turn": turn, "wide": model.wide, "deep": model.deep, "root": root, "roof": model.roof, "front": model.front, "door": root.transform * Vector3(model.door, 0, model.deep * 0.5 + 0.7)})
	if n % 3 == 0:
		smoke(root, model.smoke)

## The whole of a house as one shape, its walls leaning out to the eaves, so that
## you can climb past them and on to the roof.
func _climbing(roof: Array, wide: float, deep: float) -> ConvexPolygonShape3D:
	var corners := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			corners.append(Vector3(x * (wide * 0.5 + 0.15), 0, z * (deep * 0.5 + 0.15)))
			corners.append(Vector3(x * (wide * 0.5 + 0.75), roof[0] - 0.55, z * (roof[1] * 0.5 + 0.6)))
		corners.append(Vector3(x * (wide * 0.5 + 0.75), roof[0] + roof[2] + 0.1, 0))
	var form := ConvexPolygonShape3D.new()
	form.points = corners
	return form

func smoke(root: Node3D, at: Vector3) -> void:
	var puffs := CPUParticles3D.new()
	puffs.position = at
	puffs.amount = 9
	puffs.lifetime = 7.0
	puffs.preprocess = 7.0
	puffs.mesh = scenery.ball(0.35)
	puffs.mesh.radial_segments = 8
	puffs.mesh.rings = 5
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puffs.material_override = mat
	puffs.direction = Vector3(0.35, 1, 0.1)
	puffs.spread = 9.0
	puffs.gravity = Vector3(0.05, 0.03, 0)
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 0.9
	var swell := Curve.new()
	swell.max_value = 4.0
	swell.add_point(Vector2(0, 0.5))
	swell.add_point(Vector2(1, 3.4))
	puffs.scale_amount_curve = swell
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.15, 1.0]
	fade.colors = [Color(0.7, 0.68, 0.7, 0.0), Color(0.72, 0.70, 0.72, 0.22), Color(0.8, 0.78, 0.8, 0.0)]
	puffs.color_ramp = fade
	puffs.visibility_range_end = 170.0
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(puffs)

# ---------- everything lying about ----------

func _furnish() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for n in homes.size():
		var h: Dictionary = homes[n]
		var kit := Kit.new(n + 200)
		var leafy := Kit.new(n + 300)
		var w: float = h.wide * 0.5
		var d: float = h.deep * 0.5
		var inside := Transform3D(Basis(Vector3.UP, h.turn), h.at)
		if n % 2 == 0:
			Houses.logs(kit, Kit.put(Vector3(-w - 0.62, 0, -d * 0.45), Vector3(0, PI * 0.5, 0)), d * 1.0)
		else:
			var z := d - (2.4 if _front(h, w) > 0.0 else 0.6)      # not where the tower stands
			Houses.barrel(kit, Vector3(w + 0.62, 0, z))
			Houses.barrel(kit, Vector3(w + 0.66, 0, z - 0.85), 0.85)
			Houses.crate(kit, Vector3(w + 0.62, 0, z - 1.7), 0.6, Color("b8452f") if n % 4 == 1 else Color(0, 0, 0, 0))
		var bed := -w * 0.62 if n % 2 == 1 else w * 0.62      # flowers under the window
		for k in 9:
			var at := Vector3(bed + (k - 4) * 0.16, 0.0, d + _front(h, bed + (k - 4) * 0.16) + 0.24 + 0.09 * (k % 2))
			leafy.fern(at, 0.17, 4, Color(0.18, 0.33, 0.08))
			leafy.ball(Vector3(0.045, 0.035, 0.045), at + Vector3(0, 0.20 + 0.04 * (k % 3), 0), Houses.BLOOMS[(n + k) % Houses.BLOOMS.size()], 6)
		if n % 3 == 1 and h.key != "cottage":
			var x := -w * 0.55 if n % 2 == 0 else w * 0.5
			Houses.seat(kit, Kit.put(Vector3(x, 0, d + 0.75 + _front(h, x))))
		# a garden behind, if the ground there is free
		var back := inside * Vector3(0, 0, -d - 4.5)
		if worn(back.x, back.z) < 0.02 and not built(back, 2.6):
			var deep := 7.0
			var a := Vector3(-w - 0.6, 0, -d)
			var b := Vector3(-w - 0.6, 0, -d - deep)
			var c := Vector3(w + 0.6, 0, -d - deep)
			var e := Vector3(w + 0.6, 0, -d)
			Houses.fence(kit, a, b)
			Houses.fence(kit, b, c, 0.14)
			Houses.fence(kit, c, e)
			if n % 3 == 0:
				Houses.washing(kit, Vector3(-w + 0.4, 0, -d - 4.6), Vector3(w - 0.4, 0, -d - 5.2))
			elif n % 3 == 1:
				Houses.plot(kit, leafy, Kit.put(Vector3(0, 0, -d - 4.0)), h.wide - 0.8, 4.4)
			else:
				Houses.hay(kit, Vector3(w * 0.4, 0, -d - 4.6))
				trees.append([inside * Vector3(-w * 0.5, 0, -d - 4.6), 0.85, Trees.APPLE if n % 2 == 0 else Trees.BLOSSOM])
			if n % 3 == 0:
				trees.append([inside * Vector3(w * 0.7, 0, -d - 6.0), 0.7, Trees.BLOSSOM if n % 2 == 0 else Trees.APPLE])
		_add(kit, leafy, inside, 75.0)
	# along the street
	var kit := Kit.new(400)
	var chunk := 0
	var along := 8.0
	var side := 1.0
	while along < 200.0:
		var here := street.sample_baked(along)
		var ahead := (street.sample_baked(along + 1.0) - here).normalized()
		var out := ahead.cross(Vector3.UP) * side
		var at := here + out * 3.3
		if worn(at.x, at.z) < 0.35 and not built(at, 0.2) and here.distance_to(_start) > 9.0:
			Houses.lantern(kit, at, atan2(-out.x, -out.z))
			lamps.append(at)
		along += 15.0
		side = -side
		chunk += 1
		if chunk % 4 == 0:
			_add(kit, null, Transform3D(), 130.0)
			kit = Kit.new(400 + chunk)
	_add(kit, null, Transform3D(), 130.0)
	kit = Kit.new(460)
	Houses.signpost(kit, Vector3(65, 0, -66.3), [Vector3(1, 0, -0.3), Vector3(-0.1, 0, -1), Vector3(-0.8, 0, 0.6)])
	Houses.cart(kit, Kit.put(Vector3(66.2, 0, -90), Vector3(0, 0.5, 0)))
	Houses.hay(kit, Vector3(69.5, 0, -93), 0.9)
	Houses.hay(kit, Vector3(71.8, 0, -95), 1.15)
	_add(kit, null, Transform3D(), 130.0)
	for spot in [[Vector3(67.5, 0, -58), 0.95, Trees.BIRCH], [Vector3(107.5, 0, -82), 1.3, Trees.OAK], [Vector3(99, 0, -58), 0.95, Trees.POPLAR], [Vector3(70, 0, -101), 1.1, Trees.OAK], [Vector3(-6, 0, -106), 0.8, Trees.OAK], [Vector3(-64, 0, -106), 1.0, Trees.OAK], [Vector3(38, 0, -98), 0.95, Trees.BLOSSOM],
			[Vector3(103, 0, -62), 1.0, Trees.POPLAR], [Vector3(106, 0, -67), 0.9, Trees.POPLAR], [Vector3(75, 0, -94), 1.0, Trees.BLOSSOM]]:
		if worn(spot[0].x, spot[0].z) < 0.02 and (not built(spot[0], 1.5) or spot[0].distance_to(SQUARE) < 40.0):
			trees.append(spot)

	# and wherever the street has room beside it
	var rows := RandomNumberGenerator.new()
	rows.seed = 21
	for step in 60:
		var by := 30.0 + step * 3.2
		var here := street.sample_baked(by)
		var out := (street.sample_baked(by + 1.0) - here).normalized().cross(Vector3.UP) * (1.0 if step % 2 == 0 else -1.0)
		var at := here + out * rows.randf_range(5.2, 7.5)
		if at.z > -86.0 or worn(at.x, at.z) > 0.02 or built(at, 2.2) or trees.any(func(t): return t[0].distance_to(at) < 6.5) or lamps.any(func(l): return l.distance_to(at) < 2.6):
			continue
		trees.append([at, rows.randf_range(0.7, 0.95), [Trees.POPLAR, Trees.BLOSSOM, Trees.BIRCH, Trees.APPLE, Trees.OAK][step % 5]])

## How far the front of a house stands out at `x` along it.
func _front(h: Dictionary, x: float) -> float:
	return h.front[2] if x > h.front[0] and x < h.front[1] else 0.0

func _add(kit: Kit, leafy: Kit, at: Transform3D, seen: float) -> void:
	Kit.harden(self, kit.blocks, at)
	for pair in [[kit, Kit.material(1.0)], [leafy, Kit.leaves()]]:
		if pair[0] == null or pair[0].points.is_empty():
			continue
		var node := MeshInstance3D.new()
		node.mesh = pair[0].mesh(pair[1])
		node.transform = at
		node.visibility_range_end = seen
		if pair[0] == leafy:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# ---------- the people ----------

func _people() -> void:
	for n in 11:                             # out walking
		var one := _person(n, Vector3.ZERO)
		one.mood = "walk"
		one.way = [street, street, branch, street, lane][n % 5]
		one.along = one.way.get_baked_length() * (0.12 + 0.76 * fmod(n * 0.37, 1.0))
		one.aside = 0.7 + 0.5 * (n % 3)
		one.pace *= 1.0 if n % 2 == 0 else -1.0
		one.position = one.way.sample_baked(one.along)
	for n in 3:                              # stopped for a word
		var here := street.sample_baked([24.0, 88.0, 126.0][n])
		var ahead := (street.sample_baked([25.0, 89.0, 127.0][n]) - here).normalized()
		var middle := here + ahead.cross(Vector3.UP) * (2.9 if n % 2 == 0 else -2.9)
		for s in [-1.0, 1.0]:
			var one := _person(20 + n * 2 + int(s > 0.0), middle + ahead * 0.55 * s)
			one.mood = "chat"
			one.facing_spot = middle - ahead * 0.55 * s + Vector3(0, 1.5, 0)

	_chores()

## People and hens about their own houses, on the side nearest the road.
func _chores() -> void:
	var sitters := [0, 8, 2, 10]
	for n in homes.size():
		var h: Dictionary = homes[n]
		var inside := Transform3D(Basis(Vector3.UP, h.turn), h.at)
		var w: float = h.wide * 0.5
		var d: float = h.deep * 0.5
		var one: Node3D = null
		var on := -w * 0.55 if n % 2 == 0 else w * 0.5
		if n % 6 == 1:                           # on the bench by the door
			one = _person(sitters[(n / 6) % 4], inside * Vector3(on, 0, d + 0.78 + _front(h, on)))
			one.mood = "sit"
			one.facing_spot = Vector3(0, 30, 0)
		elif n % 6 == 3:                         # sweeping the step
			one = _person([4, 7, 13, 11][(n / 6) % 4], inside * Vector3(w * 0.3, 0, d + 1.3 + _front(h, w * 0.3)), "broom")
			one.mood = "sweep"
		elif n % 6 == 4:                         # hoeing between the rows, where there is a garden
			var back := inside * Vector3(0, 0, -d - 4.5)
			if worn(back.x, back.z) < 0.02 and not built(back, 2.6):
				one = _person([8, 10, 0, 2][(n / 6) % 4], inside * Vector3(0.4, 0.05, -d - 4.4), "hoe")
				one.mood = "hoe"
		if one != null:
			one.rotation.y = h.turn + (0.35 if one.mood == "sweep" else 0.0)
		if n % 4 == 0:
			for k in 3:
				var hen := Hen.new()
				hen.game = scenery.get_parent()
				hen.home = inside * Vector3(w * 0.4, 0, d + 1.9)
				hen.position = hen.home + Vector3(k * 0.7 - 0.7, 0, 0.3 * k)
				hen.hatch(n + k)
				add_child(hen)
				hens.append(hen)
	# two children, on the first clear bit of grass beside the street
	for along in range(30, 190, 4):
		var here := street.sample_baked(along)
		var out := (street.sample_baked(along + 1.0) - here).normalized().cross(Vector3.UP)
		for side: float in [1.0, -1.0]:
			var middle := here + out * side * 6.5
			if worn(middle.x, middle.z) < 0.05 and not built(middle, 3.2):
				playground = middle
				for k in 2:
					var one := _person(Folk.CHILDREN[k], middle)
					one.mood = "play"
					one.facing_spot = middle
					one.along = k * 2.2
				return

func _person(n: int, at: Vector3, holds := "") -> Node3D:
	var one := Folk.new()
	one.game = scenery.get_parent()
	var k: int = n % Folk.KINDS
	one.be(n, holds, _worn.get(k, 0))
	_worn[k] = _worn.get(k, 0) + 1
	one.position = at
	add_child(one)
	folk.append(one)
	return one
