extends Node3D
## Plays the opening film with the real valley, giant and people. slice/tale.gd says how
## long each scene and shot lasts; here is what happens in them. Every scene begins from
## a set stage, so any of them can be played alone, and `clear()` puts the world back
## exactly as it was, whenever it is asked.

const Beat := preload("res://slice/beat.gd")
const Tale := preload("res://slice/tale.gd")
const Kit := preload("res://slice/kit.gd")
const Craft := preload("res://slice/craft.gd")
const Folk := preload("res://slice/folk.gd")
const Wizard := preload("res://slice/wizard.gd")
const Gargoyle := preload("res://slice/gargoyle.gd")
const Village := preload("res://slice/village.gd")
const Paper := preload("res://slice/paper.gd")
const Town := preload("res://slice/town.gd")
const Trees := preload("res://slice/trees.gd")

const TALL := 74.9               # from his soles to where he turns, standing
const RIDGE := Vector3(118, 0, -192)
const CURSE := Color("b44dff")
const WAVE := {"ArmR": Vector3(-12, 0, -128), "ForeR": Vector3(0, 0, -26), "HandR": Vector3(0, -80, 0)}
const GIVE := {"ArmR": Vector3(-88, 0, 4), "ForeR": Vector3(-14, 0, 0), "Chest": Vector3(6, 0, 0)}
const CARRY := {"ArmR": Vector3(-34, 0, 4), "ForeR": Vector3(-72, 14, 0), "ArmL": Vector3(-34, 0, -4), "ForeL": Vector3(-72, -14, 0)}
const READ := {"ArmR": Vector3(-34, 0, -2), "ForeR": Vector3(-66, 10, 0), "ArmL": Vector3(-34, 0, 2), "ForeL": Vector3(-66, -10, 0), "Head": Vector3(20, 0, 0)}
const CHIN := {"ArmR": Vector3(-34, 0, 4), "ForeR": Vector3(-118, 26, 0), "ArmL": Vector3(-14, 0, -12), "ForeL": Vector3(-60, -56, 0)}
const CALL := {"ArmR": Vector3(-62, 0, -22), "ForeR": Vector3(-112, 26, 0), "ArmL": Vector3(-62, 0, 22), "ForeL": Vector3(-112, -26, 0), "Head": Vector3(-20, 0, 0), "Chest": Vector3(-8, 0, 0)}

var game: Node
var camera := Camera3D.new()
var _scene := -1
var _shot := -1
var _env: Environment
var _sun: DirectionalLight3D
var _was := {}
var _told := {}
var _eyes: Array = []
var _cast: Array = []            # who and what is on stage in this scene only
var _old_town: Node3D            # the village before the curse
var _villain: Wizard
var _pets: Array = []
var hush := 1.0                  # how loud the world is while somebody tells the tale
var _boots := Node3D.new()
var _wood := Node3D.new()
var _map: SubViewport
var _map_sheet: MeshInstance3D
var _mark := 0.0                 # how much of his tower is drawn on the map
var _beam := MeshInstance3D.new()
var _glow := OmniLight3D.new()
var _weather := {}
var _flock := MultiMeshInstance3D.new()
var _shake := 0.0
var _haze := 0.0                 # how thick the air is; thinner for the views from far off
var _hidden: Array = []          # plants that stood in front of something
var _moss_now := -1.0
var _spot := Vector3.ZERO        # where this scene's little thing is
var _air := {}
var _players: Array = []
var _no_shade: ImageTexture
var _stones: Array = []          # what he is made of

func setup(owner_game: Node) -> void:
	game = owner_game
	for node in game.scenery.get_children():
		if node is WorldEnvironment:
			_env = node.environment
		elif node is DirectionalLight3D and _sun == null:
			_sun = node
	var ground: ShaderMaterial = game.scenery.ground_material
	var wizard: Node3D = game.scenery.wizard
	_was = {"sky": _env.background_energy_multiplier, "fog": _env.fog_density, "over": _env.fog_sky_affect, "far": _sun.directional_shadow_max_distance,
		"shade": ground.get_shader_parameter("shade_map"), "sat": game.hand._sat, "place": game.hand.transform, "wizard": wizard.position, "watch": wizard.watch,
		"seen": {}, "arms": game.cleaning.arms.visible, "eye": game.player.camera.transform}
	for part: Dictionary in game.hand.parts.values():
		for node: Node3D in part.shells + part.get("ball_shells", []) + [part.sprig_node]:
			_was.seen[node] = node.visible
	for f: Dictionary in game.features.list:
		for p: Dictionary in f.points:
			for node: Variant in [p.veil, p.sign]:
				if node != null:
					_was.seen[node] = node.visible
	for one: Dictionary in game.mossy.homes.values():
		for node: Variant in one.get("nodes", []):
			if node is Node3D:
				_was.seen[node] = node.visible
	var head: Node3D = game.hand.parts.head.node
	for at: Vector3 in game.hand.eyes():
		_eyes.append(game.scenery.part(game.scenery.ball(1.0), game.scenery._mat(Color("ffe08a"), 0.3, 3.0), head.global_transform.affine_inverse() * at, head))
	_no_shade = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_L8))
	_stones = [game.hand._rock]
	for part: Dictionary in game.hand.parts.values():
		if part.has("stone"):
			_stones.append(part.stone)
	camera.far = 900.0
	camera.near = 0.03
	camera.cull_mask &= ~game.MapView.PAINT
	add_child(camera)
	camera.make_current()
	_old_town = Village.new()
	_old_town.only_show = true
	add_child(_old_town)
	_old_town.setup(game)
	_old_town.grow(99, true)
	for body: CollisionObject3D in _old_town.find_children("*", "CollisionObject3D", true, false):
		body.collision_layer = 0                 # only to look at
	_build_beam()
	_build_ridge()
	_build_weather()
	_build_flock()
	for n in 5:
		var player := AudioStreamPlayer.new()
		player.bus = "Sound"
		add_child(player)
		_players.append(player)

# ---------- the pieces of the set ----------

func _build_beam() -> void:
	var ray := CylinderMesh.new()
	ray.top_radius = 1.0
	ray.bottom_radius = 0.10
	ray.height = 1.0
	_beam.mesh = ray
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(CURSE, 0.75)
	light.disable_fog = true
	_beam.material_override = light
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	var core := MeshInstance3D.new()
	core.mesh = ray
	core.material_override = light.duplicate()
	core.material_override.albedo_color = Color(1.0, 0.86, 1.0, 0.9)
	core.scale = Vector3(0.4, 1.0, 0.4)
	_beam.add_child(core)
	_glow.light_color = CURSE
	_glow.omni_range = 46.0
	_glow.light_energy = 0.0
	add_child(_glow)

## A shelf of rock on the hill south of the village, and the villain on it.
func _build_ridge() -> void:
	var kit := Kit.new(31)
	kit.coarse = true
	var foot: float = game.scenery.upland(RIDGE.x, RIDGE.z)
	var top := foot + 5.0
	for bit: Array in [[Vector3(0, -3.6, 0), Vector3(4.6, 3.0, 4.2)], [Vector3(-3.4, -3.2, -1.6), Vector3(3.6, 2.6, 3.0)], [Vector3(3.2, -3.0, -2.2), Vector3(3.8, 2.4, 3.2)],
			[Vector3(-1.4, -4.8, 2.6), Vector3(4.2, 3.2, 3.4)], [Vector3(4.4, -1.5, -4.4), Vector3(2.6, 3.0, 2.4)], [Vector3(-5.2, -1.4, -4.6), Vector3(2.0, 2.6, 2.2)]]:
		kit.ball(bit[1], Vector3(0, top, 0) + bit[0], kit.vary(Color("7d766f"), 0.1), 11, 0.09)
	kit.turned([Vector2(2.7, -1.8), Vector2(2.9, -0.7), Vector2(2.6, -0.08), Vector2(2.2, 0.0), Vector2(0, 0.01)], 22, Kit.put(Vector3(0, top, 0)), Color("87807a"))
	var rock := MeshInstance3D.new()
	rock.mesh = kit.mesh(Kit.material(0.6))
	rock.position = Vector3(RIDGE.x, 0, RIDGE.z)
	add_child(rock)
	var rng := RandomNumberGenerator.new()       # the edge of the wood behind him
	rng.seed = 14
	var stands := [[], []]
	var behind := Vector3(RIDGE.x - 46.0, 0, RIDGE.z + 52.0).normalized()
	for n in 90:
		var way := behind.rotated(Vector3.UP, rng.randf_range(-0.95, 0.95))
		var at := RIDGE + way * lerpf(13.0, 62.0, sqrt(rng.randf()))
		at.y = game.scenery.upland(at.x, at.z) - 0.6
		stands[int(n % 4 == 3)].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.45)), at), Color(1, 1, 1).darkened(rng.randf() * 0.35)])
	for kind in 2:
		var stand: MultiMeshInstance3D = game.scenery._stand(Trees.make(Trees.OAK if kind == 1 else Trees.SPRUCE, 5, 1), stands[kind], RIDGE)
		stand.reparent(_wood)
	add_child(_wood)
	_villain = Wizard.new()
	_villain.tint = CURSE
	_villain.look = Wizard.EVIL
	_villain.size = Vector3(1.24, 1.46, 1.24)
	_villain.position = Vector3(RIDGE.x, top, RIDGE.z)
	add_child(_villain)
	for side in [-1.0, 1.0]:                     # what his robe hides
		var c := Craft.new()
		c.use("leather")
		c.tube([Vector3(0, 0.10, -0.12), Vector3(0, 0.085, 0.04), Vector3(0, 0.07, 0.17), Vector3(0, 0.075, 0.27), Vector3(0, 0.135, 0.36)], [0.10, 0.092, 0.075, 0.045, 0.008], 16, Color("2a2024"))
		c.box(Vector3(0.17, 0.035, 0.40), Kit.put(Vector3(0, 0.018, 0.06)), Color("16110f"))
		c.use("metal")
		c.box(Vector3(0.20, 0.05, 0.05), Kit.put(Vector3(0, 0.13, 0.055)), Color("a9343c"))
		var boot := c.node()
		_boots.add_child(boot)
		boot.position = Vector3(side * 0.17, 0, 0.27 + side * 0.05)
		boot.rotation.y = side * 0.16
	_villain.add_child(_boots)
	_map = Paper.picture(Vector2i(640, 480), _draw_map, 8)
	add_child(_map)
	_map_sheet = Paper.sheet(Vector2(0.84, 0.63), _map, 0.05)
	add_child(_map_sheet)
	var paper: StandardMaterial3D = _map_sheet.material_override
	paper.emission_enabled = true                # the last of the sun shines through it
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.35

## The valley as he sees it from the ridge: far things at the top.
func _draw_map(page: Control) -> void:
	var on := func(x: float, z: float) -> Vector2: return Vector2(remap(x, 128.0, -128.0, 20.0, 620.0), remap(z, 92.0, -168.0, 52.0, 462.0))
	var ink := Color(Paper.INK, 0.85)
	for n in 17:                                 # the ranges all round
		var x := 24.0 + n * 37.0
		var tall := 20.0 + 13.0 * absf(sin(n * 2.1))
		page.draw_polyline(PackedVector2Array([Vector2(x - 17, 58), Vector2(x - 2, 58 - tall), Vector2(x + 16, 58)]), ink, 2.5, true)
		page.draw_line(Vector2(x - 2, 58 - tall), Vector2(x + 3, 54), Color(ink, 0.35), 2.0, true)
	for path: Array in game.scenery.town.paths:
		var line := PackedVector2Array()
		var road: Curve3D = path[0]
		var gone := 0.0
		while gone < road.get_baked_length():
			var at := road.sample_baked(gone)
			line.append(on.call(at.x, at.z))
			gone += 6.0
		if line.size() > 1:
			page.draw_polyline(line, Color(0.45, 0.28, 0.12, 0.55), 4.0, true)
	for home: Dictionary in game.scenery.town.homes:
		var at: Vector2 = on.call(home.at.x, home.at.z)
		page.draw_rect(Rect2(at - Vector2(5, 1), Vector2(10, 7)), Color("9a5a38"))
		page.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -1), at + Vector2(0, -8), at + Vector2(7, -1)]), ink)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for n in 90:                                 # woods, wherever there is nothing else
		var at := Vector3(rng.randf_range(-122, 122), 0, rng.randf_range(-160, 88))
		if game.scenery.town.built(at, 5.0) or game.scenery.town.worn(at.x, at.z) > 0.0 or absf(at.x) < 66.0 and absf(at.z) < 82.0:
			continue
		var p: Vector2 = on.call(at.x, at.z)
		page.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 4), p + Vector2(0, -9), p + Vector2(5, 4)]), Color(0.29, 0.37, 0.16, 0.75))
	# "everything the light touches"
	var edge := PackedVector2Array()
	for n in 61:
		var a := TAU * n / 60.0
		edge.append(Vector2(320, 262) + Vector2(cos(a) * 292.0, sin(a) * 192.0) * (1.0 + 0.015 * sin(a * 9.0)))
	var red := Color("a01c1c")
	page.draw_polyline(edge.slice(0, maxi(2, int(61 * clampf(_mark * 4.0, 0.0, 1.0)))), red, 4.0, true)
	Paper.write(page, "MINE", 215, 52, true, Color(red, clampf(_mark * 5.0 - 1.0, 0.0, 1.0)))
	var here: Vector2 = on.call(Town.SQUARE.x, Town.SQUARE.z)
	if _mark > 0.45:                             # and the tower, over the village square
		var up := clampf((_mark - 0.45) / 0.4, 0.0, 1.0)
		var tall := 92.0 * up
		page.draw_colored_polygon(PackedVector2Array([here + Vector2(-15, 10), here + Vector2(-10, 10 - tall), here + Vector2(10, 10 - tall), here + Vector2(15, 10)]), Color(red, 0.85))
		if up >= 1.0:
			page.draw_colored_polygon(PackedVector2Array([here + Vector2(-17, -82), here + Vector2(0, -118), here + Vector2(17, -82)]), red)
			page.draw_circle(here + Vector2(0, -56), 5.0, Paper.PAGE)
	if _mark > 0.85:
		page.draw_arc(here + Vector2(0, -30), 66.0, -1.2, -1.2 + TAU * clampf((_mark - 0.85) / 0.15, 0.01, 1.0), 40, red, 5.0, true)

func _build_weather() -> void:
	var stuff := func(colour: Color, size: Vector2, sides := 4) -> Mesh:
		var quad := QuadMesh.new()
		quad.size = size
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = colour
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a drop across the lens
		mat.distance_fade_min_distance = 2.5
		mat.distance_fade_max_distance = 7.0
		quad.material = mat
		if sides == 4:
			return quad
		var tool_ := SurfaceTool.new()           # a flake is round, a leaf runs to a point at both ends
		tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := func(k: int) -> Vector3:
			var a := TAU * k / sides
			return Vector3(cos(a) * size.x, sin(a) * size.y * (1.0 if sides == 6 else absf(sin(a))), 0) * 0.5
		for k in sides:
			for v: Vector3 in [Vector3.ZERO, rim.call(k), rim.call(k + 1)]:
				tool_.set_color(Color.WHITE)
				tool_.add_vertex(v)
		var mesh := tool_.commit()
		mesh.surface_set_material(0, mat)
		return mesh
	for kind: String in ["rain", "leaves", "snow", "petals"]:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.local_coords = false
		p.amount = {"rain": 700, "leaves": 150, "snow": 650, "petals": 130}[kind]
		p.lifetime = {"rain": 1.0, "leaves": 4.0, "snow": 4.0, "petals": 4.5}[kind]
		p.preprocess = p.lifetime
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(22, 9, 13)
		p.direction = Vector3(0.25, -1, 0.1)
		p.spread = 4.0 if kind == "rain" else 35.0
		p.gravity = Vector3(0, -2, 0) if kind == "rain" else Vector3(0.6, -0.5, 0.2)
		p.initial_velocity_min = 24.0 if kind == "rain" else 1.0
		p.initial_velocity_max = 30.0 if kind == "rain" else 2.6
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match kind:
			"rain": p.mesh = stuff.call(Color(0.80, 0.90, 1.0, 0.42), Vector2(0.018, 1.1))
			"snow": p.mesh = stuff.call(Color(1, 1, 1, 0.9), Vector2(0.075, 0.075), 6)
			"leaves": p.mesh = stuff.call(Color.WHITE, Vector2(0.24, 0.13), 10)
			"petals": p.mesh = stuff.call(Color.WHITE, Vector2(0.13, 0.09), 10)
		if kind == "rain":
			p.particle_flag_align_y = true
		else:
			p.angle_max = 360.0
			p.angular_velocity_min = -160.0
			p.angular_velocity_max = 160.0
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.4
			(p.mesh.surface_get_material(0) as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		if kind == "leaves" or kind == "petals":
			var mix_ := Gradient.new()
			mix_.set_color(0, Color("d8641e") if kind == "leaves" else Color("ffd3e2"))
			mix_.set_color(1, Color("e8b02c") if kind == "leaves" else Color("fff3f0"))
			p.color_initial_ramp = mix_
		add_child(p)
		_weather[kind] = p

func _rain_down(kind: String) -> void:
	for one: String in _weather:
		var p: CPUParticles3D = _weather[one]
		var on := one == kind
		if on != p.emitting:
			p.emitting = on
			p.visible = on
			if on:
				p.global_position = camera.global_position - camera.global_basis.z * (15.0 if one == "rain" else 25.0) + Vector3(0, 9, 0)
				p.restart()

## Birds that leave the trees when he falls.
func _build_flock() -> void:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, 0.35), Vector3(-0.95, 0.42, -0.1), Vector3(0, 0, -0.25), Vector3(0, 0, 0.35), Vector3(0, 0, -0.25), Vector3(0.95, 0.42, -0.1),
			Vector3(0.10, 0, 0.45), Vector3(-0.10, 0, 0.45), Vector3(0, 0.05, -0.55)]:
		tool_.set_normal(Vector3.UP)
		tool_.add_vertex(v)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("8e99bd")
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool_.commit()
	many.instance_count = 34
	_flock.multimesh = many
	_flock.material_override = dark
	_flock.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	_flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flock)

func _fly(from: Vector3, s: float) -> void:
	_flock.visible = s > 0.0
	if s <= 0.0:
		return
	for n in 34:
		var late := maxf(s - 0.02 * n, 0.0)
		var way := Vector3(sin(n * 2.4) * 0.8 + 0.5, 0.75 + 0.35 * sin(n * 1.7), cos(n * 2.4) * 0.6 - 0.5).normalized()
		var at := from + Vector3(sin(n * 5.1) * 9.0, sin(n * 3.3) * 2.0, cos(n * 4.3) * 7.0) + way * (late * 15.0 + 3.0 * late * late)
		var flat := (way * Vector3(1, 0, 1)).normalized()
		var turn := Basis(Vector3.UP.cross(flat), Vector3.UP, flat)
		_flock.multimesh.set_instance_transform(n, Transform3D(turn * Basis.from_scale(Vector3(1.0, sin(late * 24.0 + n) * 1.5, 1.0) * (1.0 if late > 0.0 else 0.001)), at))

# ---------- small things people hold ----------

static func cup() -> Node3D:
	var c := Craft.new()
	var cream := Color("f1e7d2")
	c.use("wood")                                # on the good tray
	c.turned([Vector2(0.0, -0.09), Vector2(0.17, -0.09), Vector2(0.20, -0.012), Vector2(0.205, 0.012), Vector2(0.19, 0.012), Vector2(0.18, 0.0), Vector2(0, 0.0)], 36, Transform3D(), Color("9a6a3e"))
	c.use("glaze")
	c.turned([Vector2(0.028, 0.0), Vector2(0.075, 0.006), Vector2(0.088, 0.016), Vector2(0.085, 0.019), Vector2(0.03, 0.010), Vector2(0, 0.010)], 28, Transform3D(), cream)
	c.turned([Vector2(0.024, 0.012), Vector2(0.026, 0.02), Vector2(0.041, 0.040), Vector2(0.047, 0.066), Vector2(0.048, 0.092), Vector2(0.044, 0.092), Vector2(0.042, 0.066), Vector2(0.030, 0.034), Vector2(0, 0.030)], 28, Transform3D(), cream)
	c.turned([Vector2(0.0485, 0.080), Vector2(0.0495, 0.084), Vector2(0.0485, 0.088)], 28, Transform3D(), Color("3f6d9d"))
	c.turned([Vector2(0.086, 0.0165), Vector2(0.0885, 0.0185), Vector2(0.086, 0.0205)], 28, Transform3D(), Color("3f6d9d"))
	c.tube([Vector3(0.046, 0.078, 0), Vector3(0.068, 0.080, 0), Vector3(0.078, 0.062, 0), Vector3(0.068, 0.043, 0), Vector3(0.043, 0.042, 0)], [0.005, 0.0055, 0.0055, 0.0055, 0.005], 8, cream)
	c.turned([Vector2(0.0435, 0.083), Vector2(0, 0.083)], 24, Transform3D(), Color("8a4a1e"))
	return c.node()

static func flower() -> Node3D:
	var c := Craft.new()
	c.use("leaf")
	c.tube([Vector3(0, -0.20, 0), Vector3(0.012, -0.10, 0), Vector3(0, 0, 0)], [0.005, 0.004, 0.004], 6, Color("5d8a35"))
	c.blade(Vector3(0.008, -0.13, 0), Vector3(0.8, 0.6, 0), Vector3(-0.6, 0.8, 0), 0.08, 0.03, Color("6a9a3c"))
	c.flower(Vector3.ZERO, Vector3(0, 1, 0.5).normalized(), 0.15, Color("f29ab4"), 7)
	return c.node()

static func rake() -> Node3D:
	var c := Craft.new()
	c.use("wood")
	c.tube([Vector3(0, 0.03, 0.95), Vector3(0.02, 0.05, 0.3), Vector3(-0.05, 0.02, -0.25), Vector3(0.05, 0.03, -0.75)], [0.019, 0.019, 0.017, 0.018], 8, Color("a9794a"))
	c.beam(Vector3(-0.30, 0.03, -0.80), Vector3(0.34, 0.03, -0.74), 0.05, Color("8a5f3c"))
	for n in 8:                                  # what were its teeth
		var x := -0.27 + n * 0.082
		c.beam(Vector3(x, 0.025, -0.78), Vector3(x + 0.05 * sin(n * 2.3), 0.012, -0.97 - 0.04 * cos(n * 3.1)), 0.02, Color("6e4a2e"))
	return c.node()

## A pair of boots, soles toward +z, toes up: somebody is still in them.
static func boots() -> Node3D:
	var out := Node3D.new()
	for side in [-1.0, 1.0]:
		var c := Craft.new()
		c.use("leather")
		var hide := Color("7a4a2a") if side < 0.0 else Color("74462a")
		c.tube([Vector3(0, 0.0, -0.62), Vector3(0, 0.0, -0.28), Vector3(0, 0.0, -0.08), Vector3(0, 0.03, 0.03)], [0.085, 0.080, 0.070, 0.066], 14, hide)
		c.tube([Vector3(0, -0.03, 0.02), Vector3(0, 0.07, 0.035), Vector3(0, 0.17, 0.03), Vector3(0, 0.235, 0.015)], [0.058, 0.064, 0.060, 0.030], 14, hide.lightened(0.05))
		c.tube([Vector3(0, 0.0, -0.31), Vector3(0, 0.0, -0.25)], [0.092, 0.092], 14, hide.darkened(0.25))
		c.box(Vector3(0.125, 0.33, 0.03), Kit.put(Vector3(0, 0.085, 0.10)), Color("2e2018"))
		c.box(Vector3(0.12, 0.10, 0.05), Kit.put(Vector3(0, -0.03, 0.125)), Color("2e2018"))
		c.use("metal")
		c.box(Vector3(0.05, 0.035, 0.012), Kit.put(Vector3(0, 0.092, -0.28)), Color("c9a24a"))
		var boot := c.node()
		boot.position.x = side * 0.13
		boot.rotation.z = -side * 0.22
		out.add_child(boot)
	return out

# ---------- directing ----------

func _someone(n: int, at: Vector3, toward: Vector3, mood := "act", holds := "", again := 0) -> Folk:
	var one := Folk.new()
	one.game = game
	one.be(n, holds, again)
	one.position = at
	one.stand_at = at
	one.rotation.y = atan2(toward.x - at.x, toward.z - at.z)
	one.facing_spot = toward
	one.mood = mood
	add_child(one)
	_cast.append(one)
	return one

func _stage(what: Node3D, at: Vector3, turn := 0.0) -> Node3D:
	add_child(what)
	what.position = at
	what.rotation.y = turn
	_cast.append(what)
	return what

func _pet(at: Vector3, orders: Array) -> Gargoyle:
	var one := Gargoyle.new()
	add_child(one)
	one.scale = Vector3.ONE * 1.5
	one.position = at
	one.orders = orders
	_cast.append(one)
	_pets.append(one)
	return one

func _empty_stage() -> void:
	for one: Node in _cast:
		if is_instance_valid(one):
			one.queue_free()
	_cast.clear()
	_pets.clear()

## Says it once, when the shot is that old.
func _once(id: String, due: bool) -> bool:
	if not due or _told.has(id):
		return false
	_told[id] = true
	return true

## A sound of the film's own.
func play(sound: String, pitch := 1.0, softer := 0.0) -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			player.stream = load("res://assets/film/%s.ogg" % sound)
			player.pitch_scale = pitch
			player.volume_db = softer + linear_to_db(lerpf(0.55, 1.0, hush))
			player.play()
			return player
	return null

func _breathe_air(wanted: Dictionary, delta: float) -> void:
	for kind: String in wanted:
		if not _air.has(kind) and wanted[kind] > 0.0:
			var player := AudioStreamPlayer.new()
			player.stream = load("res://assets/film/%s.ogg" % kind)
			player.stream.loop = true
			player.bus = "Sound"
			player.volume_db = -60.0
			add_child(player)
			player.play()
			_air[kind] = {"player": player, "loud": 0.0}
	for kind: String in _air:
		var one: Dictionary = _air[kind]
		one.loud = move_toward(one.loud, wanted.get(kind, 0.0), delta * 0.8)
		one.player.volume_db = linear_to_db(maxf(one.loud * hush, 0.0005))

## Nothing growing in front of a small thing.
func _weed(at: Vector3, far: float) -> void:
	for node: Node in get_tree().get_nodes_in_group("plants"):
		if node is Node3D and node.visible and Vector2(node.global_position.x - at.x, node.global_position.z - at.z).length() < far:
			node.visible = false
			_hidden.append(node)

## Nobody who merely lives here in front of the camera.
func _make_way(at: Vector3, far: float, all := true) -> void:
	for one: Node3D in game.scenery.town.folk:
		if one.visible and one.global_position.distance_to(at) < far and (all or one.mood != "sweep"):
			one.visible = false
			_hidden.append(one)

func _grow_back() -> void:
	for node: Variant in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()

func _hour(h: float) -> void:
	game.day.held = h
	game.day.show_hour()

func _season(autumn: float, snow: float) -> void:
	RenderingServer.global_shader_parameter_set("season", Vector2(autumn, snow))

## 0 clear, 1 heavy cloud: grey light, no sun to speak of.
func _cloud(f: float, grey := Color("76808e")) -> void:
	_env.background_energy_multiplier = lerpf(_was.sky, 0.55, f)
	_env.fog_sky_affect = lerpf(_was.over, 0.85, f)
	_env.fog_density = lerpf(_haze, 0.0030, f)
	if f > 0.0:
		_env.fog_light_color = _env.fog_light_color.lerp(grey, f)
		_env.ambient_light_color = _env.ambient_light_color.lerp(grey.lightened(0.35), f * 0.7)
		_sun.light_energy *= 1.0 - 0.8 * f

## How much of the moss has grown: 0 none, 1 all of it.
func _moss(f: float) -> void:
	if f == _moss_now:
		return
	_moss_now = f
	for node: Variant in _was.seen:
		if is_instance_valid(node):
			node.visible = _was.seen[node] and f >= 1.0
	for part: Dictionary in game.hand.parts.values():
		for shell: MeshInstance3D in part.shells + part.get("ball_shells", []):
			shell.visible = _was.seen[shell] and f > 0.0
			(shell.material_override as ShaderMaterial).set_shader_parameter("grown", f)      # also those only drawn close to

## The curse in the cracks of him: where it struck, and how far it has got.
func _cracks(at: Vector3, far: float) -> void:
	for mat: ShaderMaterial in _stones:
		mat.set_shader_parameter("curse", Vector4(at.x, at.y, at.z, far))

## The signs alone, burning on bare stone.
func _signs(on: bool) -> void:
	for f: Dictionary in game.features.list:
		for p: Dictionary in f.points:
			if p.sign != null and _was.seen.has(p.sign):
				p.sign.visible = on and _was.seen[p.sign]

## The village as it was before the curse, or as it is.
func _before(yes: bool) -> void:
	game.tower.visible = not yes
	_old_town.visible = yes
	game.village.visible = not yes
	game.mossy.show_bare(yes)
	for key: Variant in Kit._mats:
		if key is Vector2:
			Kit._mats[key].set_shader_parameter("growth", 0.0 if yes else key.x)
	game.scenery.ground_material.set_shader_parameter("shade_map", _no_shade if yes else _was.shade)

## The cauldrons and Bodkin's stands: they are the wizard's idea, and he shows it to you himself (slice/plan.gd).
func _gear(there: bool) -> void:
	game.stands.visible = there
	for pot: Node3D in game.scenery.pots:
		pot.visible = there

func _eyes_open(open: float) -> void:
	for eye: Node3D in _eyes:
		eye.scale = game.hand.eye_shape(open)
		eye.visible = open > 0.03

func _loose() -> void:
	var hand: Node3D = game.hand
	hand.reach("r", Vector3.ZERO, 0.0)
	hand.reach("l", Vector3.ZERO, 0.0)
	hand._lean = 0.0
	hand._nod = 0.0
	hand._heave = 0.0
	hand._shrug = {"r": 0.0, "l": 0.0}
	for side in ["r", "l"]:
		if hand.parts["hand_" + side].has("bend"):
			hand.curl("hand_" + side, 0.0, 0.0)

func _stand(yaw: float) -> void:
	game.hand.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, TALL, -4))

func _lie() -> void:
	game.hand.transform = _was.place

func _face() -> Vector3:
	return (_eyes[0].global_position + _eyes[1].global_position) * 0.5

## The highest stone over a place, on one piece of him.
func _top(label: String, x: float, z: float) -> float:
	var part: Dictionary = game.hand.parts[label]
	var space: Transform3D = part.node.global_transform
	var near: Array = []
	var out := 0.0
	for v: Vector3 in part.vertices:
		var at := space * v
		if absf(at.x - x) < 0.8 and absf(at.z - z) < 0.8:
			near.append(at)
			out = maxf(out, at.y)
	var best := INF
	var high := out
	for at: Vector3 in near:
		var off := Vector2(at.x - x, at.z - z).length()
		if at.y > high - 1.0 and off < best:
			best = off
			out = at.y
	return out

## One move of the camera, from one view to another.
func _view(f: float, from: Vector3, from_b: Vector3, to: Vector3, to_b: Vector3, fov: float, fov_b := -1.0) -> void:
	var s := Beat.ease_to(-0.18, 1.18, f)        # already moving at the cut, and still at the next
	s = clampf((s - Beat.ease_to(-0.18, 1.18, 0.0)) / (Beat.ease_to(-0.18, 1.18, 1.0) - Beat.ease_to(-0.18, 1.18, 0.0)), 0.0, 1.0)
	camera.fov = lerpf(fov, fov_b if fov_b > 0.0 else fov, s)
	_aim(from.lerp(from_b, s), to.lerp(to_b, s))

func _aim(from: Vector3, to: Vector3) -> void:
	var t := Time.get_ticks_msec() * 0.001
	from += Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), sin(t * 27.0 + 2.0)) * _shake * _shake * 0.5
	camera.look_at_from_position(from, to)

# ---------- every frame ----------

## `t` seconds into scene `n`. Gives back nothing: it only shows.
func play_at(n: int, t: float, delta: float) -> void:
	var scene: Dictionary = Tale.SCENES[n]
	if n != _scene:
		_scene = n
		for player: AudioStreamPlayer in _players:       # nothing of the last scene talks into this one
			if player.playing:
				var ebb := create_tween()
				ebb.tween_property(player, "volume_db", -50.0, 0.7)
				ebb.tween_callback(player.stop)
		_shot = -1
		_told.clear()
		_empty_stage()
		_loose()
		_shake = 0.0
		_flock.visible = false
		_beam.visible = false
		_glow.light_energy = 0.0
		_rain_down("")
		_season(0.0, 0.0)
		_haze = _was.fog * (0.45 if scene.name in ["nap", "title"] else 1.0)
		_cloud(0.0)
		_grow_back()
		_cracks(Vector3.ZERO, 0.0)
		_villain.visible = scene.name in ["map", "curse"]
		_wood.visible = _villain.visible
		_map_sheet.visible = scene.name == "map"
		_villain.acting = {"pose": {}}
		_sun.directional_shadow_max_distance = _was.far
		_hands_away()
		game.board.wanted.visible = false
		var wizard: Node3D = game.scenery.wizard
		wizard.acting = {}
		wizard.watch = _was.watch
		wizard.position = _was.wizard
		_before(n <= 3)
		_gear(false)
		call("_set_" + scene.name)
	var shot := Tale.shot(n, t)
	var from: float = scene.shots[shot]
	var till: float = scene.shots[shot + 1] if shot + 1 < scene.shots.size() else scene.seconds
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	call("_run_" + scene.name, shot, clampf((t - from) / (till - from), 0.0, 1.0), t - from, t, delta, shot != _shot)
	_shot = shot
	_breathe_air(scene.air, delta)

# 1. He stands between the village and what comes over the mountains.

func _set_guardian() -> void:
	_moss(0.0)
	_hour(0.075)
	_eyes_open(1.0)
	_sun.directional_shadow_max_distance = maxf(_was.far, 190.0)
	game.hand.sit(0.0)
	_stand(0.42)
	var street: Curve3D = game.scenery.town.street
	for row: Array in [[2, 81.0, 1.1, 1.0], [6, 101.0, 1.5, -1.0], [9, 94.0, 2.0, 1.0]]:
		var one := _someone(row[0], street.sample_baked(row[1]), Vector3.ZERO, "walk", "", 2)
		one.way = street
		one.along = row[1]
		one.aside = row[2]
		one.pace = absf(one.pace) * row[3]
	for row: Array in [[0, Vector3(29.3, 0, -112.5)], [3, Vector3(29.7, 0, -111.3)], [5, Vector3(31.0, 0, -111.2)], [8, Vector3(31.4, 0, -109.9)]]:
		_someone(row[0], row[1], Vector3(20, 0, -112), "act", "", 3)
	for n in 4:
		_pet(Vector3(-128 - n * 7, 92 + (n % 2) * 9, -62 - n * 6), [{"do": "circle", "at": Vector3(-96 - n * 5, 98 + (n % 3) * 5, -48 - n * 6), "wide": 5.0 + n, "time": 99.0, "from": n * 1.6}])

func _run_guardian(shot: int, f: float, s: float, t: float, _delta: float, fresh: bool) -> void:
	_hour(0.075 + t * 0.0012)
	var hand: Node3D = game.hand
	var up := Beat.ease_to(6.9, 9.6, t)
	hand.reach("l", Vector3(-38, 58, 44), up, 0.0)
	hand._shrug.l = 0.1 * up
	hand._nod = 0.03 + sin(t * 0.7) * 0.01
	hand.sit(0.0)
	if shot >= 1 and _once("rumble", true):
		game.sfx.play("rumble", 0.55, -2.0)
		_shake = 0.42
		for one: Node3D in _cast:
			if one is Folk and one.mood == "act":
				one.facing_spot = Vector3(-6, 95, -4)
				var back := {"Head": Vector3(-7, 0, 0), "Chest": Vector3(-6, 0, 0)}      # all the way back
				one.acting = {"brow": 0.9, "smile": 0.35, "look": _face(), "pose": back}
	match shot:
		0:      # down the street, as if you lived there
			var street: Curve3D = game.scenery.town.street
			var at := street.sample_baked(lerpf(71.0, 80.0, f)) + Vector3(0.5, 1.62, 0.3)
			if fresh:
				_make_way(street.sample_baked(78.0), 12.0, false)
			_view(f, at, at, street.sample_baked(95.0) + Vector3(0, 1.9, 0), street.sample_baked(103.0) + Vector3(0, 2.1, 0), 55.0)
		1:      # they feel it before they see it
			_make_way(Vector3(30, 0, -110.5), 8.0)
			for n in 3:                              # nor of those who walked through the first shot
				_cast[n].visible = false
			_view(f, Vector3(27.2, 1.15, -107.6), Vector3(27.5, 1.1, -107.9), Vector3(30.6, 1.35, -112.0), Vector3(30.6, 1.5, -112.0), 42.0)
		2:      # up, and up
			var s_ := Beat.ease_to(0.05, 0.8, f)
			camera.fov = lerpf(56.0, 74.0, s_)
			var high := deg_to_rad(lerpf(4.0, 34.0, s_))        # the head goes back, and back
			_aim(Vector3(35.4, 1.5, -116.0), Vector3(35.4, 1.5, -116.0) + Vector3(-0.31 * cos(high), sin(high), 0.96 * cos(high)))
		3:      # what they see of him
			var eye := Vector3(-112, 100, -98)
			_view(f, eye, eye + Vector3(3, 0.5, 2), Vector3(-18, 101, -10), Vector3(-16, 101, -9), 62.0)
			if fresh:
				for n in _pets.size():
					_pets[n].position = eye + Vector3(16 + n * 5, -2.5 + n * 2.4, 14 + (n % 2) * 9 - n * 2.0)
					_pets[n].orders = [{"do": "circle", "at": _pets[n].position, "wide": 2.6, "time": 99.0, "from": n * 1.6}]
			if s > 0.75:
				for n in _pets.size():
					if not _pets[n].scared and s > 0.75 + n * 0.12:
						_pets[n].scare(Vector3(0, 80, 0))
			if _once("wings", s > 0.8):
				game.sfx.play("growl", 1.5, -7.0)
				game.sfx.play("wings", 1.0, -3.0)

# 2. Tea.

func _set_tea() -> void:
	_moss(0.0)
	_lie()
	_hour(0.40)
	_eyes_open(1.0)
	game.hand.sit(1.0)
	_someone(1, Vector3(53.4, 0, -60.2), Vector3(0, 0, -10), "act", "", 2).acting = {"pose": WAVE, "smile": 1.0, "look": _face()}
	_someone(10, Vector3(52.0, 0, -61.0), Vector3(0, 0, -10), "act", "", 2).acting = {"pose": {}, "smile": 0.8, "look": _face()}
	# a child at his fingertip
	var part: Dictionary = game.hand.parts.hand_r
	var space: Transform3D = part.node.global_transform
	var tip := Vector3(0, 0, 99)
	for v: Vector3 in part.vertices:
		var at := space * v
		if at.y > 0.7 and at.y < 1.5 and at.z < tip.z:
			tip = at
	_spot = tip
	_weed(tip, 14.0)
	var child := _someone(Folk.CHILDREN[0], Vector3(tip.x + 0.35, 0, tip.z - 0.75), tip, "act", "", 1)
	child.acting = {"pose": GIVE, "smile": 1.0, "brow": 0.4, "look": tip}
	var bloom := flower()
	child.grip("HandR").add_child(bloom)
	_told["bloom"] = bloom
	bloom.position = Vector3(0, -0.12, 0.05)
	# and a level place on the back of his hand
	var best := -INF
	for i in range(0, part.vertices.size(), 3):
		var n: Vector3 = (space.basis * part.normals[i]).normalized()
		var at: Vector3 = space * part.vertices[i]
		var worth := n.y * 10.0 - absf(at.y - 8.0) * 0.35 - at.z * 0.05
		if n.y > 0.9 and worth > best:
			best = worth
			_told["cup"] = at
	var place: Vector3 = _told.get("cup", tip)
	place.y = _top("hand_r", place.x, place.z)
	_told["cup"] = place
	_stage(cup(), place + Vector3(0, 0.05, 0), 0.7)
	var side := place + Vector3(-0.75, 0, 0.35)
	side.y = _top("hand_r", side.x, side.z)
	_someone(4, side, place + Vector3(6, 0, -10), "act", "", 2).acting = {"pose": {"ArmR": Vector3(4, 0, -4), "ArmL": Vector3(4, 0, 4)}, "smile": 1.0, "brow": 0.6}

func _run_tea(shot: int, f: float, s: float, t: float, _delta: float, _fresh: bool) -> void:
	var hand: Node3D = game.hand
	hand._nod = 0.04 + 0.03 * sin(t * 0.6) - 0.10 * Beat.ease_to(6.0, 7.4, t) + 0.05 * Beat.swell(7.2, 8.6, t)
	hand._lift = 0.006 + 0.006 * sin(t * 1.1)
	var hello := Beat.ease_to(0.3, 1.5, t) * (1.0 - Beat.ease_to(2.9, 3.6, t))        # he waves back
	hand.reach("l", Vector3(-41 + 5.0 * sin(t * 3.4), 74, -24), hello, 0.0, Vector3(95, -50, -45))       # his palm to the people on the road
	hand._shrug.l = 0.08 * hello
	hand.curl("hand_r", 0.55 * Beat.swell(4.9, 7.2, t), 0.0, Vector3.UP)
	hand.sit(1.0)
	_eyes_open(lerpf(0.95, 0.42, Beat.ease_to(6.5, 7.3, t)) * (1.0 - 0.9 * Beat.swell(7.4, 7.9, t)))
	match shot:
		0:      # he is simply there, the way a hill is there
			_view(f, Vector3(58.6, 0.95, -69.4), Vector3(58.2, 1.05, -68.9), Vector3(25, 20, -22), Vector3(24, 23, -21), 72.0)
		1:      # a flower
			var bloom: Node3D = _told.bloom
			var toward: Vector3 = ((camera.global_position - bloom.global_position) * Vector3(1, 0, 1)).normalized()
			var stalk := (Vector3.UP * 0.82 + toward * 0.57).normalized()
			var across := Vector3.UP.cross(toward).normalized()
			bloom.global_basis = Basis(across, stalk, across.cross(stalk)).scaled(Vector3.ONE * 1.35)
			_view(f, Vector3(_spot.x + 3.3, 1.0, _spot.z - 1.5), Vector3(_spot.x + 2.8, 1.05, _spot.z - 1.4), Vector3(_spot.x + 0.1, 1.0, _spot.z - 0.35), Vector3(_spot.x, 1.1, _spot.z - 0.25), 46.0)
		2:      # and what he thinks of it
			var face := _face()
			_view(f, face + Vector3(25, -14, -44), face + Vector3(20, -12, -37), face + Vector3(0, -4, 0), face + Vector3(0, -3.5, 0), 46.0)
		3:      # the biggest cup they had
			var place: Vector3 = _told.cup
			var back := Beat.ease_to(0.55, 2.35, s)
			var far := 0.62 * pow(44.0 / 0.62, back)
			var way := Vector3(0.62, lerpf(0.42, 0.30, back), -0.78).normalized()
			camera.fov = lerpf(34.0, 50.0, back)
			_aim(place + Vector3(0, 0.05, 0) + way * far, place + Vector3(0, 0.05, 0)+ Vector3(0, 3.0, 0) * Beat.ease_to(0.7, 1.0, back))
			if _once("clink", s > 0.05):
				play("tea")

# 3. A man with plans.

func _set_map() -> void:
	_moss(0.0)
	_lie()
	_hour(0.615)
	_eyes_open(0.8)
	game.hand.sit(1.0)
	_sun.directional_shadow_max_distance = maxf(_was.far, 110.0)
	_villain.watch = Vector3(46, 18, -52)
	_villain.acting = {"pose": READ, "smile": 0.5, "brow": 0.3, "worry": -0.6}
	_mark = 0.0
	_map.render_target_update_mode = SubViewport.UPDATE_ONCE

func _hold_map() -> void:
	var a := _villain.hand_at(0)
	var b := _villain.hand_at(1)
	var ahead := _villain._body.global_basis.z.normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var normal := (-ahead * 0.62 + Vector3.UP * 0.78).normalized()       # tipped toward his eyes
	var upward := normal.cross(right).normalized()
	_map_sheet.global_transform = Transform3D(Basis(right, upward, normal), (a + b) * 0.5 + upward * 0.16 + normal * 0.03)

func _run_map(shot: int, f: float, s: float, t: float, _delta: float, _fresh: bool) -> void:
	_hour(0.615 + t * 0.0022)
	game.hand._nod = 0.05 + 0.03 * sin(t * 0.5)
	game.hand._lift = 0.006 + 0.006 * sin(t * 1.1)
	game.hand.sit(1.0)
	var him := _villain.global_position
	var ahead: Vector3 = ((_villain.watch - him) * Vector3(1, 0, 1)).normalized()
	var side := ahead.cross(Vector3.UP)
	var up := Beat.ease_to(8.5, 9.4, t)                  # he looks up
	var fall := Beat.ease_to(11.9, 12.7, t)              # and it goes out of his face
	var pose := READ.duplicate()
	pose.Head = Vector3(20, 0, 0).lerp(Vector3(-6, 14, 0), up) + Vector3(0, sin(t * 0.8) * 5.0, 0) * (1.0 - up)
	if shot == 2:                                        # over the top of it, at what will be his
		pose.Head = Vector3(6, 0, 0)
	_villain.acting = {"pose": pose, "smile": lerpf(1.0 if shot >= 2 else 0.5, -1.0, fall), "brow": lerpf(0.45 if shot == 2 else 0.1, 1.0, fall), "worry": lerpf(-0.7, 0.7, fall)}
	_villain.visible = shot != 3
	_boots.rotation.y = _villain._body.rotation.y
	_boots.get_child(0).rotation.x = -0.22 * maxf(sin(t * 9.0), 0.0) * smoothstep(1.7, 1.2, t)     # he is in a hurry
	_hold_map()
	if _once("paper", t > 1.6):
		play("paper")
	match shot:
		0:      # boots, and a hem
			_view(f, him + ahead * 1.9 + side * 0.9 + Vector3(0, 0.24, 0), him + ahead * 2.1 + side * 0.8 + Vector3(0, 0.50, 0), him + ahead * 0.4 + Vector3(0, 0.12, 0), him + ahead * 0.2 + Vector3(0, 0.62, 0), 34.0)
		1:      # hands
			_view(f, him + ahead * 1.75 + side * 0.9 + Vector3(0, 1.62, 0), him + ahead * 1.65 + side * 0.65 + Vector3(0, 1.75, 0), him + ahead * 0.3 + Vector3(0, 1.45, 0), him + ahead * 0.3 + Vector3(0, 1.58, 0), 42.0)
		2:      # and a face that has thought about this
			_view(f, him + ahead * 2.7 - side * 0.55 + Vector3(0, 1.95, 0), him + ahead * 2.15 - side * 0.35 + Vector3(0, 2.1, 0), him + Vector3(0, 2.28, 0), him + Vector3(0, 2.34, 0), 36.0)
		3:      # the plan
			var drawn := Beat.ease_to(0.2, 0.9, s) * 0.4 + 0.45 * Beat.ease_to(1.2, 2.0, s) + 0.15 * Beat.ease_to(2.3, 2.8, s)
			if absf(drawn - _mark) > 0.004:
				_mark = drawn
				_map.get_child(0).queue_redraw()
				_map.render_target_update_mode = SubViewport.UPDATE_ONCE
			var middle := _map_sheet.global_position
			var out := _map_sheet.global_basis.z.normalized()
			camera.fov = 62.0
			var eye := middle + out * lerpf(0.42, 0.36, smoothstep(0.0, 1.0, f)) + _map_sheet.global_basis.x * lerpf(-0.04, -0.09, smoothstep(0.0, 1.0, f)) - _map_sheet.global_basis.y * lerpf(0.02, 0.055, smoothstep(0.0, 1.0, f))
			camera.look_at_from_position(eye, eye - out, _map_sheet.global_basis.y)
			if _once("scratch", s > 0.2) or _once("scratch2", s > 1.2) or _once("scratch3", s > 2.3):
				play("paper", 1.35, -5.0)
		4:      # one thing is not on it
			_view(f, him - ahead * 2.5 + side * 1.0 + Vector3(0, 2.55, 0), him - ahead * 2.3 + side * 0.95 + Vector3(0, 2.6, 0), Vector3(16, 37, -10), Vector3(14, 41, -8), 31.0)
		5:
			_view(f, him + ahead * 2.1 - side * 0.3 + Vector3(0, 2.15, 0), him + ahead * 1.95 - side * 0.28 + Vector3(0, 2.2, 0), him + Vector3(0, 2.36, 0), him + Vector3(0, 2.36, 0), 34.0)

# 4. The curse.

func _chest() -> Vector3:
	return game.hand._upper.body.global_transform * Vector3(0, 21, 20)

## Standing on his heels just where they lie when he is on his back, turned by `yaw`. `down` 0
## is upright, 1 is flat: he goes over his heels and into the very place where you clean him.
const HEELS := Vector3(0, 0, -74.9)

func _topple(down: float, yaw: float) -> void:
	game.hand.transform = _was.place * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0 * (1.0 - down)), HEELS) * Transform3D(Basis.IDENTITY, -HEELS)

## Between his palms, where the curse is caught.
func _palms() -> Vector3:
	var out := Vector3.ZERO
	for label in ["hand_r", "hand_l"]:
		var part: Dictionary = game.hand.parts[label]
		if not _told.has(label):
			var middle := Vector3.ZERO
			for v: Vector3 in part.vertices:
				middle += v / part.vertices.size()
			_told[label] = middle
		out += part.node.global_transform * (_told[label] as Vector3) * 0.5
	return out

## A cloud of its own from under these pieces of him, whatever else is still in the air.
func _dust_under(labels: Array) -> void:
	var low := PackedVector3Array()
	for label: String in labels:
		var part: Dictionary = game.hand.parts[label]
		var space: Transform3D = part.node.global_transform
		for i in range(0, part.vertices.size(), 23):
			var at: Vector3 = space * part.vertices[i]
			if at.y < 5.0:
				low.append(Vector3(at.x, maxf(at.y * 0.2, 0.4), at.z))
	if low.is_empty():
		return
	var cloud: CPUParticles3D = game.quake._burst.duplicate()
	cloud.emission_points = low
	game.quake.add_child(cloud)
	cloud.restart()
	_cast.append(cloud)

func _set_curse() -> void:
	_moss(0.0)
	_hour(0.80)
	_eyes_open(0.9)
	_sun.directional_shadow_max_distance = maxf(_was.far, 190.0)
	game.hand.sit(0.0)
	_topple(0.0, FACING)
	_villain.watch = _chest()
	_palms()
	game.quake.start(["torso", "head", "upperarm_r", "upperarm_l"].map(func(n: String) -> Dictionary: return game.hand.parts[n]))
	game.quake.update(1.0, 0.0)

const FACING := -0.55              # toward the ridge
const HIPS_DOWN := 16.8           # when he sits down in the grass
const BACK_DOWN := 18.5           # and when his back lies in it

func _run_curse(shot: int, f: float, s: float, t: float, delta: float, _fresh: bool) -> void:
	_hour(0.80)
	var hand: Node3D = game.hand
	# he throws up both hands, and holds it off, and holds it off
	var up := Beat.ease_to(3.6, 5.3, t)
	var pressed := Beat.ease_to(5.4, 10.4, t)                       # it drives his hands back at him
	var tired := Beat.ease_to(10.0, 13.4, t)                        # and then they are too heavy
	var rest := Beat.ease_to(14.6, BACK_DOWN, t)
	var push := (sin(t * 9.0) * 0.5 + sin(t * 14.3) * 0.35) * smoothstep(5.3, 5.8, t) * (1.0 - smoothstep(9.6, 10.8, t))
	for side in ["r", "l"]:
		var x := 1.0 if side == "r" else -1.0
		var high := Vector3(14, 46, 45) if side == "r" else Vector3(-13, 43, 38)
		var held := high + Vector3(x * 2.0, -9.0, -2.0) * pressed + Vector3(0, push, push * 0.5 * x)
		var low := Vector3(x * 44.0, 25, 4)
		hand.reach(side, held.lerp(low, tired), up * (1.0 - rest), 0.0)
		hand._shrug[side] = 0.0
	# back a little when it strikes, then reeling, then over
	var sway := 0.035 * Beat.ease_to(5.35, 6.1, t) - 0.02 * Beat.ease_to(6.4, 9.0, t) + 0.025 * Beat.swell(9.6, 12.4, t)
	var over := clampf((t - 12.3) / (HIPS_DOWN - 12.3), 0.0, 1.0)
	over = over * over * (1.9 - 0.9 * over)
	var laid := Beat.ease_to(HIPS_DOWN - 0.6, BACK_DOWN, t)
	_topple(lerpf(sway * (1.0 - over), 1.0, over), FACING * (1.0 - Beat.ease_to(10.4, 14.0, t)))
	hand._nod = -0.10 * Beat.ease_to(10.2, 12.4, t) * (1.0 - laid) + 0.05 * Beat.swell(6.0, 9.6, t)
	hand._lean = 0.0
	hand._sit_to(0.42 * Beat.ease_to(12.6, HIPS_DOWN, t) * (1.0 - laid) + 0.012 * Beat.swell(BACK_DOWN, BACK_DOWN + 0.9, t))
	_moss(0.55 * Beat.ease_to(6.4, 12.4, t) + 0.449 * Beat.ease_to(12.0, 18.4, t))
	_signs(t > 6.2)
	_cracks(_palms() if t < 10.0 else _chest(), 125.0 * Beat.ease_to(5.3, 12.0, t) if t < 15.5 else 0.0)
	_env.ambient_light_energy *= 2.0 if shot == 5 else 1.5
	if _once("shade", t > BACK_DOWN - 0.3):
		game.scenery.ground_material.set_shader_parameter("shade_map", _was.shade)
	# his eyes go like a candle in a draught
	var lit := 0.9 - 0.5 * Beat.ease_to(7.4, 9.0, t) + 0.55 * Beat.swell(9.0, 9.7, t)
	if t > 7.8 and t < 10.4:
		lit *= 0.55 + 0.45 * signf(sin(t * 23.0) + sin(t * 37.0) * 0.8)
	_eyes_open(clampf(lit * (1.0 - Beat.ease_to(12.8, 15.2, t)), 0.0, 1.0))
	if t > 2.4 and t < 10.0:
		_villain.evoke(clampf((t - 2.4) / 7.6, 0.0, 0.76), _chest())
	_beam.visible = t > 4.7 and t < 10.1
	_glow.light_energy = 0.0
	if shot == 1:                                # his own magic lights his face
		_glow.global_position = _villain.global_position + _villain._body.global_basis.z.normalized() * 2.6 + Vector3(0, 1.2, 0)
		_glow.light_energy = 1.1
	if _beam.visible:
		var from: Vector3 = (_villain.hand_at(0) + _villain.hand_at(1)) * 0.5
		var way := (_palms() - from) * clampf((t - 4.7) / 0.7, 0.01, 1.0)
		var thick := 0.95 + sin(t * 40.0) * 0.2 + sin(t * 63.0) * 0.1
		thick *= maxf(1.0 - smoothstep(9.5, 10.1, t), 0.02)
		_beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(thick, way.length(), thick)), from + way * 0.5)
		_glow.global_position = _palms() + way.normalized() * -9.0
		_glow.light_energy = 5.0 * smoothstep(5.3, 5.7, t) * (0.8 + 0.2 * sin(t * 29.0))
	elif t > 10.0 and t < 13.0:
		_glow.light_energy = 2.0 * smoothstep(13.0, 10.1, t)
	if _once("gather", t > 2.6):
		game.sfx.play("rumble", 1.2, -8.0)
	if _once("curse", t > 4.7):
		play("curse", 1.0, -7.0)
	if _once("strike", t > 5.4):
		game.sfx.play("thud", 1.2, -9.0)
		_shake = 0.5
	if _once("groan", t > 9.8):
		game.sfx.play("breath", 0.4, -5.0)
	if _once("going", t > HIPS_DOWN - 3.65):         # it swells all the way to the ground
		_told["fall"] = play("fall", 1.0, -11.0)
	if _told.get("fall") != null and t < HIPS_DOWN + 0.3:      # under the teller first, then all of it
		(_told.fall as AudioStreamPlayer).volume_db = lerpf(-11.0, -3.0, smoothstep(HIPS_DOWN - 0.9, HIPS_DOWN - 0.1, t))
	if t > 12.6 and t < HIPS_DOWN:
		_shake = maxf(_shake, 0.75 * over)
	game.quake.update(delta, 0.6 if t > 12.8 and t < BACK_DOWN else 0.0)
	if _once("sits", t > HIPS_DOWN - 0.05):          # his legs and hips: that is the most of him
		play("hit", 1.0, 0.0)
		_shake = 1.7
		_dust_under(["leg_r", "leg_l", "foot_r", "foot_l"])
	if _once("landed", t > BACK_DOWN - 0.25):
		game.quake.land()
		play("hit", 0.84, -1.5)
		_shake = 1.25
		play("flock", 1.0, -4.0)
	_fly(Vector3(52, 5, -42), t - BACK_DOWN + 0.3)
	if _once("snore", t > 19.5):
		play("snore", 1.0, -9.0)
	match shot:
		0:      # everybody is in bed
			_view(f, Vector3(44.0, 1.6, -132.0), Vector3(43.4, 1.9, -130.4), Vector3(8.0, 58, -76), Vector3(8.0, 70, -76), 78.0)
		1:      # nearly everybody
			var him := _villain.global_position
			var ahead: Vector3 = ((_chest() - him) * Vector3(1, 0, 1)).normalized()
			var side := ahead.cross(Vector3.UP)
			_view(f, him + ahead * 4.2 + side * 1.5 + Vector3(0, 0.7, 0), him + ahead * 3.5 + side * 1.2 + Vector3(0, 0.7, 0), him + Vector3(0, 2.0, 0), him + Vector3(0, 2.3, 0), 46.0)
		2:      # across the whole sleeping valley
			var him := _villain.global_position
			var way: Vector3 = ((_chest() - him) * Vector3(1, 0, 1)).normalized()
			var side := way.cross(Vector3.UP)
			_view(f, him - way * 5.6 - side * 2.4 + Vector3(0, 2.6, 0), him - way * 6.4 - side * 2.0 + Vector3(0, 2.9, 0), him + way * 60.0 + Vector3(0, 24, 0), him + way * 60.0 + Vector3(0, 25.5, 0), 62.0)
		3:      # it takes hold
			var at := _chest()
			var out: Vector3 = ((_villain.global_position - at) * Vector3(1, 0, 1)).normalized()
			var by := out.cross(Vector3.UP)
			_view(f, at + out * 88.0 + by * 52.0 + Vector3(0, -8, 0), at + out * 76.0 + by * 47.0 + Vector3(0, 2, 0), at + out * 10.0 + Vector3(0, 8, 0), at + out * 8.0 + Vector3(0, 12, 0), 60.0)
		4:
			var face := _face()
			var out: Vector3 = ((_villain.global_position - face) * Vector3(1, 0, 1)).normalized()
			var by := out.cross(Vector3.UP)
			_view(f, face + out * 62.0 - by * 10.0 + Vector3(0, -22, 0), face + out * 56.0 - by * 14.0 + Vector3(0, -20, 0), face + Vector3(0, -8, 0), face + Vector3(0, -8, 0), 50.0)
		5:      # and down he goes, slowly, the way hills do things
			var along := Vector3(0, 72, -66).lerp(Vector3(5, 9, 6), Beat.ease_to(12.6, BACK_DOWN, t))
			_view(clampf((t - 12.6) / 7.4, 0.0, 1.0), Vector3(158, 40, -96), Vector3(94, 32, -52), along, along, 66.0, 60.0)

# 5. The years.

func _set_nap() -> void:
	_lie()
	_moss(0.7)
	_eyes_open(0.0)
	game.hand.sit(0.0)
	for n in 3:
		var a := n * TAU / 3.0
		_pet(Vector3(74 + cos(a) * 24.0, 27 + n * 4, -80 + sin(a) * 24.0), [{"do": "circle", "at": Vector3(74, 27 + n * 4, -80), "wide": 22.0 + n * 5.0, "time": 99.0, "from": a}])

## What the sky does while the years go by, `s` seconds into them.
func _years(s: float) -> void:
	var kind := ""
	var cloud := 0.0
	var autumn := 0.0
	var snow := 0.0
	var hour := 0.42
	if s < 1.7:                                  # days, and nights between them
		hour = fposmod(0.30 + s / 0.85, 1.0)
	else:
		hour = lerpf(0.16, 0.56, fposmod(s - 1.7, 1.425) / 1.425)
	if s >= 1.55 and s < 3.0:
		kind = "rain"
		cloud = Beat.ease_to(1.5, 1.9, s) * (1.0 - Beat.ease_to(2.7, 3.05, s))
	elif s >= 3.0 and s < 4.55:
		kind = "leaves"
	elif s >= 4.4 and s < 6.0:
		kind = "snow"
		cloud = 0.75 * Beat.ease_to(4.4, 4.8, s) * (1.0 - Beat.ease_to(5.6, 6.0, s))
	elif s >= 6.0:
		kind = "petals"
	autumn = Beat.ease_to(2.7, 3.4, s) * (1.0 - Beat.ease_to(4.9, 5.4, s))
	snow = Beat.ease_to(4.4, 5.1, s) * (1.0 - Beat.ease_to(5.7, 6.4, s))
	_hour(hour)
	_season(autumn, snow)
	_cloud(cloud, Color("76808e") if kind == "rain" else Color("b9c4d6"))
	_rain_down(kind)

func _run_nap(shot: int, f: float, s: float, t: float, delta: float, fresh: bool) -> void:
	var hand: Node3D = game.hand
	hand.breathe(pow(0.5 - 0.5 * cos(TAU * t / 5.0), 1.4))
	_moss(1.0 if t > 6.4 else snappedf(lerpf(0.70, 0.99, t / 6.4), 0.004))
	var wizard: Node3D = game.scenery.wizard
	if fresh and shot > 0:
		_rain_down("")
		_season(0.0, 0.0)
		_cloud(0.0)
	_breathe_air({"rain": 1.0 if t > 1.4 and t < 2.5 else 0.0}, delta)
	match shot:
		0:      # one place, and everything that passes over it
			camera.fov = 47.0
			_aim(Vector3(118, 47, -146), Vector3(26, 3, -38))
			_years(s * 7.4 / 6.3)
		1:      # what stands on the mountain now
			_hour(0.655)
			_cloud(0.55, Color("5b4a78"))
			if fresh:
				_empty_stage()
				var out: Vector3 = game.tower.mouth()
				for n in 5:
					_pet(out + Vector3(n * 5.0 - 10.0, 3.0 * (n % 2), -n * 7.0), [{"do": "go", "speed": 25.0, "at": Vector3(44 + n * 9.0, 66 + n % 3 * 9.0, -120)}])
				game.tower.flare = 1.0
			camera.fov = lerpf(44.0, 40.0, f)
			_aim(Vector3(33.5, 9.0, -128.0).lerp(Vector3(33.0, 10.0, -130.0), f), game.tower.global_position + Vector3(8, 30, 0))
			if _once("wings", s > 0.5):
				game.sfx.play("wings", 0.8, -5.0)
		2:      # who is in charge now
			if fresh:
				_empty_stage()
				for row: Array in [[Vector3(72.5, 0, -61.5), 2.16], [Vector3(90, 0, -61), 2.2], [Vector3(71, 0, -83), 0.6]]:
					var at: Vector3 = row[0] + Vector3(-2.5, 0, -2.1)
					var hit: Dictionary = game.ray(at + Vector3(0, 25, 0), at)
					var perch: Vector3 = (hit.position if not hit.is_empty() else at + Vector3(0, 2.2, 0)) + Vector3(0, 0.42, 0)
					_pet(perch, [{"do": "perch", "at": perch, "time": 99.0, "turn": row[1]}])
				_someone(2, Vector3(74.0, 0, -65.2), Vector3(72, 0, -62), "cower", "", 2)
				_someone(9, Vector3(73.1, 0, -66.2), Vector3(72, 0, -62), "cower", "", 2)
			_hour(0.655)
			_cloud(0.72, Color("5b4a78"))
			_view(f, Vector3(77.2, 1.15, -68.4), Vector3(76.6, 1.1, -67.9), Vector3(70.8, 2.2, -63.4), Vector3(70.6, 2.5, -63.4), 48.0)
			if _once("growl", s > 0.3):
				game.sfx.play("growl", 0.9, -5.0)
				game.sfx.play("wings", 0.9, -4.0)
		3:      # our own wizard, thinking
			if fresh:
				_empty_stage()
				_cloud(0.0)
				_hour(0.36)
				wizard.position = Vector3(50.4, 0, -28.6)
				wizard.watch = Vector3(49.2, 0, -20)
				wizard._body.rotation.y = 0.0
			var at := Vector3(50.4, 0, -28.6)
			wizard.acting = {"pose": CHIN.merged({"Head": Vector3(8, sin(t * 1.3) * 12.0, sin(t * 0.9) * 5.0)}, true), "brow": 0.6, "worry": 0.5, "smile": 0.1}
			_view(f, at + Vector3(3.5, 1.5, -0.4), at + Vector3(3.1, 1.6, 0.0), at + Vector3(-0.5, 1.5, 1.0), at + Vector3(-0.4, 1.6, 0.9), 50.0)
		4:      # and asking him nicely
			var at := Vector3(43.5, 0, 57.0)
			if fresh:
				_weed(at, 16.0)
				wizard.position = at
				wizard.watch = Vector3(20, 0, 54)
				wizard._body.rotation.y = -PI * 0.5
			var shout := s < 1.0
			wizard.acting = {"pose": CALL if shout else {"ArmR": Vector3(-6, 0, -8), "ArmL": Vector3(-6, 0, 8), "Head": Vector3(-6 + 16.0 * smoothstep(1.4, 2.0, s), 0, 0), "Beard": Vector3(-34.0 * Beat.swell(0.9, 2.2, s), 0, 0), "Hat": Vector3(-16.0 * Beat.swell(0.9, 2.2, s), 0, 0)},
				"speaking": 1.0 if shout else 0.0, "brow": 0.9 if shout else 0.2, "worry": 0.2 if shout else 0.8, "smile": 0.2 if shout else -0.7}
			camera.fov = 58.0
			_aim(at + Vector3(3.3, 1.5, -2.2), at + Vector3(-6.0, 4.4, -0.2))
			if _once("snore2", s > 0.75):
				play("snore", 1.12, -7.0)
		5:      # an earlier volunteer
			if fresh:
				var x := 49.0
				var z := -30.0
				while z < 0.0 and hand.height(x, z) <= 0.0:
					z += 0.25
				_spot = Vector3(x, 0, z - 0.1)
				_weed(_spot, 16.0)
				_told["boots"] = _stage(boots(), _spot + Vector3(0, 0.10, -0.02), PI)
				_stage(rake(), _spot + Vector3(1.05, 0.02, -0.75), 0.75)
			_hour(0.40)
			camera.fov = 44.0
			_aim(_spot + Vector3(0.95, 0.95, -2.9), _spot + Vector3(0.50, 0.26, -0.1))
			var pair: Node3D = _told.boots
			var kick := Beat.swell(1.75, 2.0, s) + 0.8 * Beat.swell(2.05, 2.3, s)
			pair.get_child(0).rotation.x = -0.32 * kick

# 6. You.

func _set_hero() -> void:
	_lie()
	_moss(1.0)
	_hour(0.135)
	_eyes_open(0.0)
	game.hand.sit(0.0)
	game.board.wanted.visible = true
	_told["home"] = game.board.wanted.transform
	var street: Curve3D = game.scenery.town.street
	for row: Array in [[4, 62.0, 1.4], [1, 71.0, 1.7]]:
		var one := _someone(row[0], street.sample_baked(row[1]) + Vector3(-row[2], 0, 0.8), street.sample_baked(52.0), "act", "", 2)
		one.acting = {"pose": {}, "brow": 0.7, "worry": 0.2, "smile": 0.2}
		one.facing_spot = street.sample_baked(48.0)
	var walker := _someone(6, street.sample_baked(78.0), Vector3.ZERO, "walk", "", 3)
	walker.way = street
	walker.along = 80.0
	walker.aside = 1.3
	walker.pace = -absf(walker.pace)

func _hands_away() -> void:
	game.cleaning.arms.visible = false
	game.player.camera.transform = _was.eye

func _hands(poses: Array) -> void:
	var arms: Node3D = game.cleaning.arms
	arms.visible = true
	game.player.camera.global_transform = camera.global_transform
	for clump: Node3D in arms._clumps:
		clump.visible = false
	arms.sack.visible = false
	for i in 2:
		arms._place("Left" if i == 0 else "Right", -1.0 if i == 0 else 1.0, poses[i])

static func _mix(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var out := {}
	for key: String in a:
		out[key] = lerp(a[key], b[key], f)
	return out

func _run_hero(shot: int, f: float, s: float, t: float, _delta: float, _fresh: bool) -> void:
	_hour(0.135 + t * 0.0006)
	var arms: Node3D = game.cleaning.arms
	var board: Node3D = game.board
	var sheet: MeshInstance3D = board.wanted
	var rest := [arms._at_rest(-1.0), arms._at_rest(1.0)]
	var low := [arms._at_rest(-1.0), arms._at_rest(1.0)]
	for i in 2:
		low[i].at += Vector3((-1.0 if i == 0 else 1.0) * 0.08, -0.24, 0.12)
	var step := t * 7.4
	match shot:
		0:      # up the street with nothing in your pockets
			var street: Curve3D = game.scenery.town.street
			var along := lerpf(43.0, 51.5, f)
			var at := street.sample_baked(along) + Vector3(0.3, 1.62 - absf(sin(step * 0.5)) * 0.035, 0)
			var to := street.sample_baked(along + 13.0) + Vector3(sin(t * 0.7) * 1.2, 1.75 + 0.3 * sin(t * 0.9), 0)
			to.y += 5.2 * (1.0 - Beat.ease_to(1.3, 3.0, s))      # first of all you see that tower
			camera.fov = 58.0
			_aim(at + Vector3(sin(step * 0.5) * 0.02, 0, 0), to)
			for i in 2:
				rest[i].at += Vector3((-1.0 if i == 0 else 1.0) * 0.02, -0.01 - absf(sin(step * 0.5)) * 0.018, sin(step * 0.5 + i * PI) * 0.07)
			_hands(rest)
			if _once("step%d" % int(step / PI), sin(step * 0.5) != 0.0):
				game.sfx.play("root", 0.6, -17.0)
		1:      # one among several
			var face: Vector3 = board.global_basis.z.normalized()
			var right: Vector3 = board.global_basis.x.normalized()
			var middle: Vector3 = board.to_global(_told.home.origin)
			var near := Beat.ease_to(0.0, 4.4, s)
			var read := Beat.ease_to(5.35, 6.3, s)        # it comes to you
			var fold := Beat.ease_to(7.1, 8.0, s)         # and goes down again
			var eye := middle + face * lerpf(2.5, 1.02, near) + right * lerpf(0.5, 0.02, near) + Vector3(0, lerpf(0.10, 0.02, near) + 0.008 * sin(t * 1.7), 0)
			camera.fov = lerpf(50.0, 46.0, near)
			var look := (middle + Vector3(0, -0.02, 0)).lerp(middle + Vector3(0, -0.72, 0), fold * (1.0 - Beat.ease_to(9.0, 9.7, s)))
			_aim(eye, look)
			var space := camera.global_transform
			# your right hand goes out to it, tears it off its nail and holds it up
			var out := Beat.ease_to(4.3, 5.1, s)
			var hang: Transform3D = board.global_transform * (_told.home as Transform3D)
			var held := space * Transform3D(Basis.from_euler(Vector3(-0.06, -0.04, 0.03)), Vector3(0.0, 0.045, -0.90))
			var away := space * Transform3D(Basis.from_euler(Vector3(-0.9, -0.3, -0.25)), Vector3(0.42, -0.95, -0.62))
			sheet.global_transform = hang.interpolate_with(held, read).interpolate_with(away, fold)
			sheet.scale = Vector3.ONE
			var corner: Vector3 = space.affine_inverse() * (sheet.global_transform * Vector3(0.205, -0.19, 0.0))
			var pinch := {"at": corner + Vector3(0.035, -0.035, 0.03), "out": Vector3(-0.35, 0.75, -0.55), "face": Vector3(-0.55, 0.05, -0.8), "curl": 0.42, "spread": 0.1}
			var down := Beat.ease_to(7.4, 8.0, s)
			var right_hand := _mix(_mix(low[1], pinch, out), low[1], down)
			# the other comes up empty, and stays empty
			var open := {"at": Vector3(-0.13, -0.17, -0.58), "out": Vector3(0.22, 0.42, -0.88), "face": Vector3(0.12, 0.93, 0.36), "curl": 0.12 + 0.35 * Beat.swell(8.6, 9.5, s), "spread": 0.5}
			var other := open.duplicate()
			for key: String in ["at", "out", "face"]:
				other[key] = (open[key] as Vector3) * Vector3(-1, 1, 1)
			other.at.y -= 0.015
			var shown := 1.0 - Beat.ease_to(9.25, 9.7, s)
			_hands([_mix(low[0], open, Beat.ease_to(7.3, 8.2, s) * shown), _mix(right_hand, other, Beat.ease_to(7.95, 8.6, s) * shown)])
			if _once("pluck", s > 5.3):
				play("paper", 0.9, 2.0)
			if _once("fold", s > 7.2):
				play("paper", 1.1, -5.0)
		2:      # what the job is
			_hands_away()
			sheet.visible = false
			var middle: Vector3 = board.to_global(_told.home.origin)
			var face: Vector3 = board.global_basis.z.normalized()
			var eye := middle + face * 1.15 + Vector3(0, 0.1, 0)
			var rise := Beat.ease_to(-0.35, 2.3, s) - Beat.ease_to(-0.35, 2.3, 0.0)
			rise /= 1.0 - Beat.ease_to(-0.35, 2.3, 0.0)
			camera.fov = lerpf(46.0, 70.0, rise)
			# back from the board first, then up and over the top of it
			var end := middle + face * 3.6 + Vector3(0, 5.4, 0)
			var by := middle + face * 3.8 + Vector3(0, 0.6, 0)
			_aim(eye.lerp(by, rise).lerp(by.lerp(end, rise), rise), middle.lerp(Vector3(17, 17, 10), Beat.ease_to(0.0, 0.85, rise)))
			if _once("breath", s > 1.2):
				game.sfx.play("breath", 0.45)

# 7. The name of the game, and in behind your own eyes.

func _set_title() -> void:
	_lie()
	_moss(1.0)
	_hour(0.145)
	_eyes_open(0.0)
	game.hand.sit(0.0)

func _run_title(shot: int, f: float, s: float, _t: float, _delta: float, _fresh: bool) -> void:
	var from := Vector3(80, 50, -112)
	var to := Vector3(8, 7, 0)
	if shot == 0:
		if _once("snore", s > 1.6):
			play("snore", 0.94, -6.0)
		_view(f, from, from + Vector3(-5, -2, 6), to, to, 50.0)
		return
	from += Vector3(-5, -2, 6)
	var eye: Transform3D = game.player.camera.global_transform
	var into := Beat.ease_to(0.0, 1.0, f)
	camera.fov = lerpf(50.0, game.player.camera.fov, into)
	var way := from.lerp(eye.origin, into) + Vector3(0, 5.0 * sin(PI * into), 0)
	camera.look_at_from_position(way, to.lerp(eye.origin - eye.basis.z * 30.0, Beat.ease_to(0.0, 0.85, f)))

# ---------- putting it all back ----------

func clear() -> void:
	_grow_back()
	_empty_stage()
	_loose()
	_lie()
	_before(false)
	_gear(true)
	_season(0.0, 0.0)
	_env.background_energy_multiplier = _was.sky
	_env.fog_density = _was.fog
	_env.fog_sky_affect = _was.over
	_sun.directional_shadow_max_distance = _was.far
	game.day.held = -1.0
	game.day.show_hour()
	_moss_now = -1.0
	_moss(1.0)
	_cracks(Vector3.ZERO, 0.0)
	game.hand._lift = 0.0
	game.hand.sit(_was.sat)
	for p: CPUParticles3D in [game.quake._stones, game.quake._dirt, game.quake._haze, game.quake._ground, game.quake._burst]:
		p.emitting = false
	for eye: Node in _eyes:
		eye.queue_free()
	_eyes.clear()
	var wizard: Node3D = game.scenery.wizard
	wizard.acting = {}
	wizard.position = _was.wizard
	wizard.watch = _was.watch
	game.board.wanted.visible = false
	if _told.has("home"):
		game.board.wanted.transform = _told.home
	game.player.camera.transform = _was.eye
	game.cleaning.arms.visible = _was.arms
	game.player.camera.make_current()
