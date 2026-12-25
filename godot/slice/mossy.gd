extends Node3D
## The town's houses have stood as long as he has lain there, and the moss has got to
## them too: roofs, walls and doorsteps. It is the same moss, cut by the same tools for
## the same magic. Nobody says so. Whoever tries it finds out: every family gives you
## something for it, and the empty cottage by the road (slice/cottage.gd) is yours.

const Kit := preload("res://slice/kit.gd")
const Growth := preload("res://slice/infestation.gd")
const Presents := preload("res://slice/presents.gd")
const Broom := preload("res://slice/broom.gd")
const Houses := preload("res://slice/houses.gd")
const Quality := preload("res://slice/quality.gd")
const WIDTH := 256
const CELL := 0.27                # metres between two points of the coat
const BUCKET := 1.0
const THICK := 0.55               # beside how it lies on him
const LAYERS := [0.0, 0.25, 0.5, 0.75, 1.0]
const PIES := 3                   # houses, before there is pie
const PIE := 120.0                # seconds
const BUILD := 90.0               # a house is clothed when you are this near
const NAMES := ["Thimble", "Barley", "Pocket", "Wren", "Applegarth", "Mossop", "Candler", "Nettle", "Bramble", "Tuck", "Kettle", "Fennel", "Hobbin", "Larkin", "Pudding", "Quill", "Ruddle", "Sorrel",
	"Tansy", "Underhill", "Varley", "Whistle", "Yarrow", "Acorn", "Bobbin", "Crumb", "Dapple", "Ember", "Figgis", "Gander", "Hazel", "Inkpen", "Jolly", "Kindle", "Lantern", "Marrow"]

var game: Node
var homes := {}                   # key -> {home, plan, has, health, left, all, image, pixels, texture, dirty, nodes, coat, paint}
var done: Array = []              # keys, in the order you finished them
var broom := false                # yours
var pie_day := -1.0               # seconds until the next pie, once there are any
var pie := {}                     # {node, at}
var last := ""                    # the house you were last at work on
var _since := 99.0
var _plans := {}                  # design -> the coat it could wear
var _kept := {}                   # key -> moss left, from a save, until that house is clothed
var _open_in := -1.0
var _gift := []
var _thank_in := -1.0
var _clean_now := {}
var _petals := CPUParticles3D.new()
var _noise := FastNoiseLite.new()
var _look_in := 0.0
var _hour := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	_noise.seed = 9
	_noise.frequency = 0.30
	_noise.fractal_octaves = 3
	for h: Dictionary in game.scenery.town.homes:
		var paint: ShaderMaterial = Kit.material(1.0).duplicate()
		var from_afar: ShaderMaterial = paint.duplicate()
		var one := {"home": h, "key": h.key, "paint": [paint, from_afar], "smoking": h.smokes}
		if h.near != null:
			h.near.material_override = paint
			h.far.material_override = from_afar
		homes[h.key] = one
		_plan(h)                                 # now, while everything loads: later it would be felt
		_shine(one)
	_build_petals()
	game.scenery.town.cottage.setup(game, self)

func name_of(key: String) -> String:
	return "Osric's cottage" if key == "cottage" else "The %ss' house" % NAMES[int(key) % NAMES.size()]

func clean(key: String) -> bool:
	return key in done

## 0..1
func share(key: String) -> float:
	if clean(key):
		return 1.0
	var one: Dictionary = homes[key]
	return 1.0 - one.left / maxf(one.all, 0.001) if one.has("coat") else 0.0

## The house whose moss you are at: told to the board for as long as you go on.
func working() -> bool:
	return last != "" and _since < 5.0

# ---------- how it grows ----------

## Where a coat can lie on one design: looked at from above and from its four sides,
## and a net of points laid over whatever is seen.
func _plan(h: Dictionary) -> Dictionary:
	if _plans.has(h.look):
		return _plans[h.look]
	var mesh: Mesh = h.mesh
	var stone := mesh.generate_triangle_mesh()
	var box := mesh.get_aabb().grow(0.5)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var quads := PackedInt32Array()
	var share_ := PackedFloat32Array()
	var rim := PackedByteArray()
	for way: Vector3 in [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var down := way == Vector3.DOWN
		var side := Vector3.RIGHT if absf(way.x) < 0.5 else Vector3.BACK
		var up := Vector3.BACK if down else Vector3.UP
		var wide := int(box.size.dot(side) / CELL) + 1
		var tall := int(box.size.dot(up) / (CELL * (0.72 if down else 1.0))) + 1
		var step := box.size.dot(up) / tall
		var ids := PackedInt32Array()
		ids.resize(wide * tall)
		ids.fill(-1)
		var start := box.position
		if way.x < 0 or down or way.z < 0:      # from the far side of the box, looking in
			start -= way * box.size.dot(-way)
		for v in tall:
			for u in wide:
				var from := start + side * (u + 0.5) * CELL + up * (v + 0.5) * step
				if not down and from.y < 0.12:
					continue
				var hit := stone.intersect_ray(from, way)
				if hit.is_empty():
					continue
				var n: Vector3 = hit.normal
				if n.dot(way) > 0.0:
					n = -n
				if (n.y >= 0.3) != down or -n.dot(way) < 0.28 or hit.position.y < (0.6 if down else 0.1):
					continue
				if h.has("door_box") and (h.door_box as AABB).has_point(hit.position):
					continue
				ids[v * wide + u] = points.size()
				points.append(hit.position)
				normals.append(Vector3.ZERO)
				share_.append(0.0)
				rim.append(0)
		for v in tall - 1:
			for u in wide - 1:
				var four := [ids[v * wide + u], ids[v * wide + u + 1], ids[(v + 1) * wide + u + 1], ids[(v + 1) * wide + u]]
				if four.min() < 0:
					continue
				var a := points[four[0]]
				var b := points[four[1]]
				var c := points[four[2]]
				var d := points[four[3]]
				if maxf(maxf(absf((a - b).dot(way)), absf((b - c).dot(way))), maxf(absf((c - d).dot(way)), absf((d - a).dot(way)))) > (0.62 if down else 0.36):
					continue
				var n := (c - a).cross(d - b)
				if n.dot(way) > 0.0:
					n = -n
					four.reverse()
				quads.append_array([four[0], four[2], four[1], four[0], four[3], four[2]])      # clockwise from outside
				var area := n.length() * 0.5
				for i: int in four:
					normals[i] += n
					share_[i] += area * 0.25
					rim[i] += 1
	var buckets := {}
	for i in points.size():
		normals[i] = normals[i].normalized() if normals[i] != Vector3.ZERO else Vector3.UP
		points[i] += normals[i] * 0.05           # clear of the edges of the tiles
		var cell := Vector3i((points[i] / BUCKET).floor())
		if not buckets.has(cell):
			buckets[cell] = PackedInt32Array()
		buckets[cell].append(i)
	_plans[h.look] = {"points": points, "normals": normals, "quads": quads, "share": share_, "rim": rim, "buckets": buckets, "stone": stone}
	return _plans[h.look]

## Which of it has grown over: no two houses the same way.
func _grown(h: Dictionary, plan: Dictionary) -> PackedByteArray:
	var has := PackedByteArray()
	has.resize(plan.points.size())
	var off := Vector3.ONE * (hash(h.key + "moss") % 1000)
	var lost := 0.30 if h.key == "cottage" else 0.0      # nobody has lived there for years
	var eaves: float = h.roof[0]
	for i in has.size():
		if plan.rim[i] < 4 or plan.share[i] <= 0.0:       # the edge of it always thins out to nothing
			continue
		var at: Vector3 = plan.points[i]
		var n: Vector3 = plan.normals[i]
		var want := lost
		if n.y > 0.3:
			want += 0.16
		else:
			want += -0.20 + 0.55 * smoothstep(1.7, 0.2, at.y) + 0.30 * smoothstep(1.0, 0.2, absf(eaves - at.y))
			var step: Vector3 = h.step
			if h.key != "cottage" and at.z > step.z - 0.4 and absf(at.x - step.x) < 0.8 and at.y < 2.7:
				continue                             # they do go in and out
		has[i] = int(_noise.get_noise_3dv(at + off) + want > 0.0)
	return has

func _clothe(one: Dictionary) -> void:
	var h: Dictionary = one.home
	var plan := _plan(h)
	var many: int = plan.points.size()
	var grown := _grown(h, plan)
	var has := grown.duplicate()
	var all := 0.0
	for i in many:
		all += plan.share[i] * grown[i]
	var part := 0.0
	if _kept.has(one.key):                       # as you left it
		var bits := Marshalls.base64_to_raw(_kept[one.key].bits)
		if int(_kept[one.key].many) == many and bits.size() == (many + 7) / 8:
			for i in many:
				has[i] = grown[i] & ((bits[i >> 3] >> (i & 7)) & 1)
		else:                                    # the house has been drawn anew since: as much of it, at least
			part = float(_kept[one.key].share)
			var gone := 0.0
			for i in many:
				if gone < part * all and has[i] == 1:
					has[i] = 0
					gone += plan.share[i]
		_kept.erase(one.key)
	one.has = has
	one.all = all
	one.left = 0.0
	one.health = PackedFloat32Array()
	one.health.resize(many)
	one.health.fill(1.0)
	one.pixels = PackedByteArray()
	one.pixels.resize(WIDTH * ceili(many / float(WIDTH)))
	for i in many:
		one.left += plan.share[i] * has[i]
		one.pixels[i] = 255 * has[i]
	one.image = Image.create_from_data(WIDTH, one.pixels.size() / WIDTH, false, Image.FORMAT_R8, one.pixels)
	one.texture = ImageTexture.create_from_image(one.image)
	one.dirty = false
	# only the squares with something on them are drawn
	var order := PackedInt32Array()
	for q in range(0, plan.quads.size(), 6):
		if has[plan.quads[q]] + has[plan.quads[q + 1]] + has[plan.quads[q + 2]] + has[plan.quads[q + 4]] > 0:
			order.append_array(plan.quads.slice(q, q + 6))
	var spots := PackedVector2Array()
	var coat := PackedVector2Array()
	var off := Vector3.ONE * (hash(one.key) % 700)
	for i in many:
		spots.append(Vector2(i % WIDTH, i / WIDTH))
		coat.append(Vector2(0.30, 1.0 if _noise.get_noise_3dv(plan.points[i] * 0.9 + off) > 0.34 else 0.0))
	one.cursed = coat
	one.nodes = []
	one.coat = true
	var root: Node3D = h.root
	if not order.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = plan.points
		arrays[Mesh.ARRAY_NORMAL] = plan.normals
		arrays[Mesh.ARRAY_TEX_UV] = spots
		arrays[Mesh.ARRAY_TEX_UV2] = coat
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		for s in LAYERS.size():
			var mat := ShaderMaterial.new()
			mat.shader = load("res://slice/shell.gdshader")
			mat.set_shader_parameter("mask", one.texture)
			mat.set_shader_parameter("layer", LAYERS[s])
			mat.set_shader_parameter("piled", THICK)
			mat.render_priority = LAYERS.size() - 1 - s
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.layers = 2
			if s % 2 == 1:                       # the layers between only show from close by
				Quality.plant(node, 0.0, 26.0)
			else:
				node.visibility_range_end = 62.0
			root.add_child(node)
			one.nodes.append(node)
	_shine(one)

## Clothes every house at once (they are otherwise done one at a time as you come near).
func clothe_all() -> void:
	for one: Dictionary in homes.values():
		if not one.has("coat") and not clean(one.key):
			_clothe(one)

## Its paint: moss seen from afar, bare walls under the coat close to, and light in the
## windows of a clean house.
func _shine(one: Dictionary) -> void:
	var left := 1.0 - share(one.key)
	one.paint[0].set_shader_parameter("growth", 0.0 if one.has("coat") or left <= 0.0 else 1.2)
	one.paint[1].set_shader_parameter("growth", 1.7 * left)
	for mat: ShaderMaterial in one.paint:
		mat.set_shader_parameter("lit", lerpf(1.15, 0.30, minf(left * 3.0, 1.0)))

# ---------- cleaning ----------

## Takes moss off any house in reach, by the rules of slice/giant.gd, and adds it to
## what this use has already got.
func scrape(centre: Vector3, radius: float, facing: Vector3, inside: Callable, bite: Dictionary, result: Dictionary) -> void:
	if not bite.is_empty() and bite.left <= 0.0:
		return
	var eye: Vector3 = bite.get("eye", Vector3.INF)
	var reached: Array = []
	for one: Dictionary in homes.values():
		if clean(one.key) or one.home.at.distance_to(centre) > radius + 13.0:
			continue
		if not one.has("coat"):
			_clothe(one)
		var space: Transform3D = one.home.root.global_transform
		var back := space.affine_inverse()
		var here := back * centre
		var turn := back.basis * facing
		var seen := back * eye if eye != Vector3.INF else Vector3.ZERO
		var plan: Dictionary = _plans[one.home.look]
		var low := Vector3i(((here - Vector3.ONE * radius) / BUCKET).floor())
		var high := Vector3i(((here + Vector3.ONE * radius) / BUCKET).floor())
		for x in range(low.x, high.x + 1):
			for y in range(maxi(low.y, 0), mini(high.y, 14) + 1):
				for z in range(low.z, high.z + 1):
					for i: int in plan.buckets.get(Vector3i(x, y, z), []):
						if one.has[i] == 0:
							continue
						var at: Vector3 = plan.points[i]
						var n: Vector3 = plan.normals[i]
						var gap := at.distance_to(here)
						if gap > radius or (n.dot(turn) < 0.1 and (eye == Vector3.INF or n.dot((seen - at).normalized()) < 0.08)):
							continue
						if inside.is_valid() and not inside.call(space * at):
							continue
						reached.append([gap + radius * game.hand.LOOSE_FIRST * one.health[i], one, i])
	if reached.is_empty():
		return
	if not bite.is_empty():
		reached.sort_custom(func(p, q): return p[0] < q[0])
	var hard: float = game.hand.hardness()
	for found: Array in reached:
		var one: Dictionary = found[1]
		var i: int = found[2]
		var plan: Dictionary = _plans[one.home.look]
		var much: float = plan.share[i]
		last = one.key
		_since = 0.0
		one.dirty = true
		if not bite.is_empty():
			if bite.left <= 0.0:
				break
			var cost := maxf(much, 0.001) * hard
			if bite.tool == "grab":
				cost = minf(cost, bite.size * 4.0)
			if bite.left < cost * one.health[i]:
				one.health[i] -= bite.left / cost
				bite.left = 0.0
				one.pixels[i] = int(120 + 135 * one.health[i])
				result.tough += 1
				break
			bite.left -= cost * one.health[i]
		_clear(one, i, much)
		result.area += much
		result.worth += much * Growth.TYPES[0].value
		if result.points.size() < 24 or randf() < 0.3:
			if result.points.size() >= 24:
				var k := randi() % 24
				result.points.remove_at(k)
				result.normals.remove_at(k)
				result.colours.remove_at(k)
			var space: Transform3D = one.home.root.global_transform
			result.points.append(space * plan.points[i])
			result.normals.append(space.basis * plan.normals[i])
			result.colours.append(one.cursed[i].y > 0.5)

func _clear(one: Dictionary, i: int, much: float) -> void:
	one.has[i] = 0
	one.pixels[i] = 0
	one.left = maxf(one.left - much, 0.0)

## You aim at what you see, not at the plain shape that keeps you out of it.
func refine(hit: Dictionary, eye: Vector3) -> Dictionary:
	if hit.is_empty() or not hit.collider.has_meta("home"):
		return hit
	var one: Dictionary = homes[hit.collider.get_meta("home")]
	if not _plans.has(one.home.look):
		return hit
	var space: Transform3D = one.home.root.global_transform
	var way: Vector3 = (hit.position - eye).normalized()
	var from: Vector3 = space.affine_inverse() * (hit.position - way * 0.25)
	var at: Dictionary = _plans[one.home.look].stone.intersect_ray(from, space.basis.inverse() * way)
	if at.is_empty() or from.distance_to(at.position) > 1.9:
		return hit
	var out := hit.duplicate()
	out.position = space * at.position
	var n: Vector3 = space.basis * at.normal
	if n.dot(way) > 0.0:
		n = -n
	if n.dot(-way) > 0.15:
		out.normal = n
	return out

# ---------- a house is clean ----------

func _finish(one: Dictionary) -> void:
	var rest: float = one.left
	for i in one.has.size():
		one.has[i] = 0
	one.left = 0.0
	done.append(one.key)
	game.earn(game.units(rest))
	for node: Node3D in one.nodes:
		node.queue_free()
	one.nodes = []
	_since = 0.0
	var h: Dictionary = one.home
	game.golden.over([h.near], 0.55)
	_gift = []
	_thank_in = game.golden.FILL            # the glow first, and all the rest as it bursts
	_clean_now = one
	game.save_game()

func _thank(one: Dictionary) -> void:
	_homely(one)
	var h: Dictionary = one.home
	_petals.global_position = h.root.global_transform * Vector3(0, h.roof[0] + 0.4, 0)
	_petals.emission_box_extents = Vector3(h.wide * 0.6, 0.3, h.deep * 0.6)
	_petals.global_rotation.y = h.turn
	_petals.restart()
	_petals.emitting = true
	game.sfx.play("chime", 1.1)
	for who: Node3D in game.scenery.town.folk:
		if who.global_position.distance_to(h.at) < 30.0:
			who.rejoice(randf_range(0.2, 1.4))
	if one.key == "cottage":
		game.sfx.play("buy", 0.8)
		_gift = [Presents.key(), "Osric's cottage", "The last cleaner lived here. The town says it is yours now: his racks are on the walls, waiting for your own things.", "The door is open."]
	else:
		var n: int = _families() - 1
		var gift := Presents.of(n)
		var purse: int = game.surprise.worth(25.0)
		game.magic += purse
		game.sfx.play("buy", 1.1)
		_gift = [Presents.build(n), gift.name, "\"%s\"\n%s" % [gift.says, "The %ss press it into your hands." % NAMES[int(one.key) % NAMES.size()]],
			"+%d magic. %s" % [purse, "It is in your cottage." if clean("cottage") else "It wants a home of your own."]]
		if _families() == PIES:
			_gift[3] += " And there will be pie for you on somebody's doorstep every morning."
			pie_day = 0.0
	game.say("%s is clean!" % name_of(one.key), 4.0)
	_open_in = 2.0

## Families you have helped.
func _families() -> int:
	return done.size() - int(clean("cottage"))

## A light in the window, smoke from the chimney and a wreath on the door.
func _homely(one: Dictionary) -> void:
	var h: Dictionary = one.home
	_shine(one)
	if not one.smoking:
		one.smoking = true
		game.scenery.town.smoke(h.root, h.smoke)
	if one.key == "cottage":
		return
	var kit := Kit.new(hash(one.key) % 100)
	for n in 16:
		var a := TAU * n / 16.0
		var at := Vector3(cos(a), sin(a), 0) * 0.27
		kit.ball(Vector3(0.075, 0.075, 0.05), at, kit.vary(Color("4f7f34"), 0.25), 6, 0.1)
		if n % 2 == 0:
			kit.ball(Vector3.ONE * 0.042, at + Vector3(0, 0, 0.05), Houses.BLOOMS[(n / 2 + hash(one.key)) % Houses.BLOOMS.size()], 6)
	kit.beam(Vector3(-0.02, -0.26, 0.05), Vector3(-0.1, -0.52, 0.04), 0.035, Color("d8433a"))
	kit.beam(Vector3(0.02, -0.26, 0.05), Vector3(0.09, -0.50, 0.04), 0.035, Color("d8433a"))
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.cloth())
	node.position = h.step + Vector3(0, 1.48, 0.21)
	node.visibility_range_end = 62.0
	h.root.add_child(node)

func _build_petals() -> void:
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.09, 0.07)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf.material = mat
	_petals.mesh = leaf
	_petals.emitting = false
	_petals.one_shot = true
	_petals.amount = 130
	_petals.lifetime = 3.4
	_petals.explosiveness = 0.75
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.direction = Vector3.UP
	_petals.spread = 70.0
	_petals.initial_velocity_min = 2.0
	_petals.initial_velocity_max = 5.0
	_petals.gravity = Vector3(0, -2.4, 0)
	_petals.damping_min = 0.8
	_petals.damping_max = 1.6
	_petals.angular_velocity_min = -260.0
	_petals.angular_velocity_max = 260.0
	_petals.particle_flag_rotate_y = true
	var tints := Gradient.new()
	tints.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	tints.colors = PackedColorArray([Color("ff9fc4"), Color("ffe07a"), Color("fff4e0"), Color("b8f08a")])
	tints.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_petals.color_initial_ramp = tints
	add_child(_petals)

# ---------- pie ----------

func _bake() -> void:
	var cosy := homes.values().filter(func(one): return clean(one.key) and one.key != "cottage")
	if cosy.is_empty():
		return
	var h: Dictionary = cosy[randi() % cosy.size()].home
	var node := Node3D.new()
	var kit := Kit.new(4)
	for n in 3:                                  # on a stool by the door
		var a := TAU * n / 3.0
		kit.beam(Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), Vector3(cos(a) * 0.11, 0.5, sin(a) * 0.11), 0.045, Houses.WOOD)
	kit.turned([Vector2(0, 0.49), Vector2(0.21, 0.49), Vector2(0.21, 0.54), Vector2(0, 0.54)], 16, Transform3D(), Houses.PALE)
	Presents.pie(kit, Vector3(0, 0.54, 0))
	var mesh := MeshInstance3D.new()
	mesh.mesh = kit.mesh(Kit.cloth())
	node.add_child(mesh)
	h.root.add_child(node)
	node.position = Vector3(h.step.x + 1.0, 0, h.step.z + 0.95)
	pie = {"node": node, "at": node.global_position}

func at_pie() -> bool:
	return not pie.is_empty() and pie.at.distance_to(game.player.global_position) < 2.3

func eat() -> void:
	pie.node.queue_free()
	pie = {}
	game.raid.thanks = minf(game.raid.thanks + PIE, game.raid.THANKS.y + PIE)
	game.sfx.play("plop", 0.9)
	game.sfx.play("chime", 1.5)
	game.say("Plum pie, still warm! Everything you pour gives more magic for a while.", 4.0)

# ---------- all the time ----------

func update(delta: float) -> void:
	_since += delta
	for one: Dictionary in homes.values():
		if one.get("dirty", false):
			one.dirty = false
			if clean(one.key):
				continue
			one.image.set_data(WIDTH, one.image.get_height(), false, Image.FORMAT_R8, one.pixels)
			one.texture.update(one.image)
			_shine(one)
			if one.left <= one.all * (1.0 - game.DONE_CLEAN):
				_finish(one)
	if _thank_in > 0.0:
		_thank_in -= delta
		if _thank_in <= 0.0:
			_thank(_clean_now)
	if _open_in > 0.0:
		_open_in -= delta
		if _open_in <= 0.0:
			if game.engaged() or game.turning >= 0 or game._ending != null:
				_open_in = 0.4
			else:
				game.reading.open(_gift[0], _gift[1], _gift[2], _gift[3], "Thank them" if last != "cottage" else "Go in")
				_gift = []
				if not broom and done.size() >= homes.size():
					broom = true
					game.save_game()
					_gift = [Broom.model(), "The Golden Broom", "Every house in the street is clean, and the whole town has put its savings together. It flies.", "Press B to get on and off. Look where you want to go. Space is up."]
					_open_in = 0.6
	game.scenery.town.cottage.update(delta)
	if pie_day >= 0.0 and pie.is_empty():
		var hour: float = game.day.hour
		if game.Settings.value("nights"):        # at sunrise
			if pie_day == 0.0 or _hour > 0.9 and hour < 0.5:
				pie_day = 1.0
				_bake()
		else:
			pie_day -= delta
			if pie_day <= 0.0:
				pie_day = game.day.LONG
				_bake()
	_hour = game.day.hour
	_look_in -= delta
	if _look_in <= 0.0:                          # one at a time, the nearest first
		_look_in = 0.05
		var best := {}
		var near := BUILD
		for one: Dictionary in homes.values():
			if one.has("coat") or clean(one.key):
				continue
			var gap: float = one.home.at.distance_to(game.player.global_position)
			if gap < near:
				near = gap
				best = one
		if not best.is_empty():
			_clothe(best)

func save_state() -> Dictionary:
	var part := _kept.duplicate()                # houses you have not been back to
	for one: Dictionary in homes.values():
		if clean(one.key) or not one.has("coat") or share(one.key) <= 0.0:
			continue
		var bits := PackedByteArray()
		bits.resize((one.has.size() + 7) / 8)
		for i in one.has.size():
			if one.has[i] == 1:
				bits[i >> 3] |= 1 << (i & 7)
		part[one.key] = {"many": one.has.size(), "share": share(one.key), "bits": Marshalls.raw_to_base64(bits)}
	return {"done": done, "part": part, "broom": broom, "pie": pie_day}

func load_state(data: Dictionary) -> void:
	done = data.get("done", []).duplicate()
	_kept = data.get("part", {}).duplicate()
	broom = data.get("broom", false)
	pie_day = float(data.get("pie", -1.0))
	for one: Dictionary in homes.values():
		if clean(one.key):
			_homely(one)
		elif one.has("coat"):                    # it was clothed before the save was read
			for node: Node3D in one.nodes:
				node.queue_free()
			one.erase("coat")
