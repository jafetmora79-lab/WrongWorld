extends Node3D
## Sky, light, land, the village, and the cauldrons around the giant.

const CAULDRONS := [Vector3(-38, 0, -4), Vector3(-43, 0, 55), Vector3(-30, 0, 108), Vector3(38, 0, -4), Vector3(43, 0, 55), Vector3(30, 0, 108), Vector3(0, 0, -30)]

const Quality := preload("res://slice/quality.gd")
const Brew := preload("res://slice/brew.gd")
const Wizard := preload("res://slice/wizard.gd")
const CAULDRON_SIZE := 0.48

var ground_material: ShaderMaterial
var town: Node3D                 # give one before adding this, or get a scatter of plain houses
var thicket: Node3D              # and what has grown up since
var wizard := Wizard.new()
var pots: Array = []             # one per cauldron, in the same order
# set these before adding the node, to lay out a smaller scene
var cauldrons: Array = CAULDRONS
var wizard_home := CAULDRONS[0] + Vector3(2.4, 0, 0.6)
var clearing := Rect2(-58, -100, 116, 258)  # no forest inside this
var village_offset := Vector3.ZERO
var meadow := Rect2i(-5, -4, 10, 15)         # in 16 m blocks

func _ready() -> void:
	_sky_and_light()
	_land()
	for at in cauldrons:
		_cauldron(at)
	_wizard(wizard_home)
	if town != null:
		add_child(town)
	else:
		_village()
	_forest()

func _mat(colour: Color, rough := 0.95, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = rough
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat

func part(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node

func cylinder(top: float, bottom: float, height: float, sides := 20) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return mesh

func ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh

func _solid(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, height * 0.5, 0)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	add_child(body)

func _sky_and_light() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED   # nothing here mirrors the sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93a6d6")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color("a7a3b8")
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, -128, 0)
	sun.light_color = Color("ffd39a")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)

func _land() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	ground_material = ShaderMaterial.new()
	ground_material.shader = load("res://shaders/ground.gdshader")
	part(plane, ground_material, Vector3.ZERO, ground)
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_mountains(250.0, 40.0, Color("263b39"), 1)
	_mountains(350.0, 90.0, Color("3d476b"), 2)

## A ring of jagged ridges around the valley, with snow on the high peaks.
func _mountains(radius: float, tall: float, colour: Color, seed_value: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	noise.fractal_octaves = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var around := 180
	var rows := [[-30.0, 0.0], [-12.0, 0.45], [0.0, 1.0], [25.0, 0.1]]
	var point := func(k: int, row: int) -> Vector3:
		var angle := TAU * (k % around) / around
		var peak := tall * (0.55 + noise.get_noise_2d(cos(angle) * 6.0, sin(angle) * 6.0) * 1.1)
		var wobble := noise.get_noise_2d(cos(angle) * 14.0 + row * 9.0, sin(angle) * 14.0)
		var r: float = radius + rows[row][0] + wobble * 16.0
		var h: float = maxf(peak * rows[row][1] * (1.0 + wobble * 0.5), 0.0) - (2.0 if row == 0 else 0.0)
		return Vector3(cos(angle) * r, h, 55.0 + sin(angle) * r)
	for k in around:
		for row in rows.size() - 1:
			var a: Vector3 = point.call(k, row)
			var b: Vector3 = point.call(k + 1, row)
			var c: Vector3 = point.call(k + 1, row + 1)
			var d: Vector3 = point.call(k, row + 1)
			for v in [a, b, c, a, c, d]:
				var snow := smoothstep(tall * 0.78, tall * 0.95, v.y) if tall > 60.0 else 0.0
				st.set_color(colour.lerp(Color("aeb4cc"), snow))
				st.add_vertex(v)
	st.generate_normals()
	var mat := _mat(Color.WHITE, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(st.commit(), mat, Vector3.ZERO)

## Called once the giant exists: shade around him, then plants wherever he is not.
func dress(giant: Node3D) -> void:
	ground_material.set_shader_parameter("shade_map", giant.shade_map())
	ground_material.set_shader_parameter("map_from", giant.FROM)
	ground_material.set_shader_parameter("map_size", giant.TO - giant.FROM)
	if thicket != null:
		thicket.grow()
	_meadow(giant)

func _blades(colour: Color, count: int, tall: float, width: float, spread: float, head := Color(0, 0, 0, 0)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = count
	for n in count:
		var angle := rng.randf() * TAU
		var root := Vector3(cos(angle), 0, sin(angle)) * sqrt(rng.randf()) * spread
		var tip := root + Vector3(rng.randf_range(-0.15, 0.15), tall * rng.randf_range(0.6, 1.2), rng.randf_range(-0.15, 0.15))
		var side := Vector3(-sin(angle), 0, cos(angle)) * width
		for corner in [[root - side, colour * 0.55, 0.0], [root + side, colour * 0.55, 0.0], [tip, colour * 1.25, 1.0]]:
			st.set_color(corner[1])
			st.set_uv(Vector2(0, corner[2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(corner[0])
		if head.a > 0.0 and n % 3 == 0:  # a flower on this stem
			var s := 0.05
			for corner in [Vector3(-s, 0, 0), Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(-s, 0, 0), Vector3(s, 0, 0), Vector3(0, 0, s)]:
				st.set_color(head)
				st.set_uv(Vector2(0, 1.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(tip + corner)
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh

## A low mat of clover with a few white heads.
func _clover() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for n in 34:
		var a := n * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * sqrt(n / 34.0) * 0.55 + Vector3(0, rng.randf_range(0.05, 0.11), 0)
		var green := Color(0.10, 0.25, 0.05) * rng.randf_range(0.8, 1.35)
		if n % 9 == 4:
			at.y += 0.06
			for c in 5:
				var d := TAU * c / 5.0
				var e := TAU * (c + 1) / 5.0
				for v in [Vector3(cos(d) * 0.03, 0, sin(d) * 0.03), Vector3(0, 0.05, 0), Vector3(cos(e) * 0.03, 0, sin(e) * 0.03)]:
					st.set_color(Color(0.80, 0.74, 0.76))
					st.set_uv(Vector2(0, 0.4))
					st.set_normal(Vector3.UP)
					st.add_vertex(at + v)
			continue
		for leaf in 3:
			var d := a + TAU * leaf / 3.0
			var out := Vector3(cos(d), 0.12, sin(d)) * rng.randf_range(0.055, 0.075)
			var side := Vector3(-sin(d), 0, cos(d)) * 0.034
			for v in [[Vector3.ZERO, 0.6], [out * 0.75 + side, 1.0], [out, 1.25], [Vector3.ZERO, 0.6], [out, 1.25], [out * 0.75 - side, 1.0]]:
				st.set_color(green * v[1])
				st.set_uv(Vector2(0, 0.25))
				st.set_normal(Vector3.UP)
				st.add_vertex(at + v[0])
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh

## Grass and flowers, in blocks so that far ones are not drawn.
func _meadow(giant: Node3D) -> void:
	var grass := _blades(Color(0.22, 0.36, 0.08), 26, 0.34, 0.022, 0.75)
	var thin := _blades(Color(0.22, 0.36, 0.08), 8, 0.36, 0.045, 0.8)      # the same patch from far off
	var clover := _clover()
	var flowers := [
		_blades(Color(0.14, 0.28, 0.05), 9, 0.6, 0.025, 0.45, Color(1.0, 0.85, 0.2)),
		_blades(Color(0.14, 0.28, 0.05), 9, 0.55, 0.025, 0.45, Color(0.95, 0.95, 0.9)),
		_blades(Color(0.14, 0.28, 0.05), 9, 0.65, 0.025, 0.45, Color(0.9, 0.3, 0.25))]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var patch := 16.0
	for bx in range(meadow.position.x, meadow.end.x):
		for bz in range(meadow.position.y, meadow.end.y):
			var lists := [[], [], [], [], []]
			var x := bx * patch
			while x < (bx + 1) * patch:
				var z := bz * patch
				while z < (bz + 1) * patch:
					var at := Vector3(x + rng.randf_range(-0.6, 0.6), 0, z + rng.randf_range(-0.6, 0.6))
					z += 1.25
					if giant.height(at.x, at.z) > 0.0 or _near_cauldron(at):
						continue
					if town != null:
						if rng.randf() < town.worn(at.x, at.z) * 2.6 or town.built(at):
							continue
						at.y = thicket.ground(at.x, at.z) - 0.02
					var kind := 0
					if rng.randf() < 0.07:
						kind = 1 + absi(floori(at.x / 9.0) + floori(at.z / 7.0)) % 3
					var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.35))
					lists[kind].append(Transform3D(basis, at))
					if posmod(int(at.x * 7.0) * 31 + int(at.z * 7.0), 5) == 0 and sin(at.x * 0.31) * sin(at.z * 0.27) > 0.15:
						lists[4].append(Transform3D(Basis(Vector3.UP, at.x * 9.0).scaled(Vector3.ONE * (0.8 + fmod(absf(at.z), 0.5))), at + Vector3(0.5, 0, 0.35)))
				x += 1.25
			for kind in 5:
				if lists[kind].is_empty():
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = grass if kind == 0 else clover if kind == 4 else flowers[kind - 1]
				mm.instance_count = lists[kind].size()
				var centre := Vector3((bx + 0.5) * patch, 0, (bz + 0.5) * patch)
				for i in lists[kind].size():
					var t: Transform3D = lists[kind][i]
					t.origin -= centre
					mm.set_instance_transform(i, t)
				var node := MultiMeshInstance3D.new()
				node.multimesh = mm
				node.position = centre
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
				Quality.plant(node, 0.0, [36.0, 70.0, 70.0, 70.0, 30.0][kind])
				if kind == 0:
					Quality.plant(Quality.again(node, lists[0], thin), 36.0, 85.0)

func _near_cauldron(at: Vector3) -> bool:
	for c in cauldrons:
		if at.distance_to(c) < 1.4:
			return true
	return false

func _cauldron(at: Vector3) -> void:
	# modelled at full size, then shrunk to about waist height
	var pot := Brew.new()
	pot.position = at
	add_child(pot)
	pot.build(self, CAULDRON_SIZE)
	pots.append(pot)
	_solid(at, 1.95 * CAULDRON_SIZE, 2.65 * CAULDRON_SIZE)

## He keeps his own origin, so that he can move from cauldron to cauldron.
func _wizard(at: Vector3) -> void:
	wizard.position = at
	add_child(wizard)

## Little houses by his feet: they show how big he is.
func _village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var walls := [_mat(Color("e4d2b0")), _mat(Color("cdb693")), _mat(Color("d9c7bd"))]
	var roofs := [_mat(Color("a4432f")), _mat(Color("7d3b4e")), _mat(Color("4d5d73"))]
	for n in 26:
		var at := village_offset + Vector3(rng.randf_range(-48, 48), 0, rng.randf_range(-92, -46))
		var house := Node3D.new()
		house.position = at
		house.rotation.y = rng.randf_range(-0.5, 0.5)
		add_child(house)
		var box := BoxMesh.new()
		box.size = Vector3(4, 2.8, 3.4)
		part(box, walls[n % 3], Vector3(0, 1.4, 0), house)
		var roof := PrismMesh.new()
		roof.size = Vector3(4.6, 2.0, 3.9)
		part(roof, roofs[(n / 3) % 3], Vector3(0, 3.8, 0), house)
		var window := BoxMesh.new()
		window.size = Vector3(0.7, 0.8, 0.1)
		part(window, _mat(Color("ffd27a"), 0.4, 1.5), Vector3(-1.0, 1.5, 1.72), house)
		var wood := _mat(Color("5a3a26"))
		for x in [-1.98, 0.0, 1.98]:
			var beam := BoxMesh.new()
			beam.size = Vector3(0.16, 2.8, 0.08)
			part(beam, wood, Vector3(x, 1.4, 1.72), house)
		var door := BoxMesh.new()
		door.size = Vector3(0.8, 1.5, 0.12)
		part(door, wood, Vector3(0.9, 0.75, 1.72), house)
		var chimney := BoxMesh.new()
		chimney.size = Vector3(0.55, 1.6, 0.55)
		part(chimney, _mat(Color("6f625c")), Vector3(1.2, 4.0, -0.4), house)
		var solid := StaticBody3D.new()
		for size: Vector3 in [Vector3(4.2, 3.0, 3.7), Vector3(4.6, 2.0, 3.9)]:
			var shape := CollisionShape3D.new()
			if size.y > 2.5:
				shape.shape = BoxShape3D.new()
				shape.shape.size = size
			else:
				shape.shape = roof.create_convex_shape()
			shape.position.y = 1.5 if size.y > 2.5 else 3.8
			solid.add_child(shape)
		house.add_child(solid)

## Rough-edged foliage: stacked cones for pines, clustered balls for broad trees.
func _crown(pine: bool, seed_value: int, far := false) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 1.3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var shapes := []
	if pine:
		for tier in 4:
			shapes.append([cylinder(0.0, 2.4 - tier * 0.42, 2.6, 6 if far else 11), Vector3(0, 2.4 + tier * 1.35, 0)])
	else:
		for blob in [[Vector3(0, 4.4, 0), 2.1], [Vector3(1.3, 3.6, 0.4), 1.5], [Vector3(-1.2, 3.8, -0.5), 1.6], [Vector3(0.2, 5.8, -0.2), 1.4]]:
			var sphere := ball(blob[1])
			sphere.radial_segments = 7 if far else 11
			sphere.rings = 3 if far else 6
			shapes.append([sphere, blob[0]])
	for shape in shapes:
		var arrays: Array = shape[0].get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in arrays[Mesh.ARRAY_INDEX]:
			var v: Vector3 = vertices[i]
			var at: Vector3 = v * (1.0 + noise.get_noise_3dv(v + shape[1]) * 0.45) + shape[1]
			var shade := clampf(0.45 + (v.y + 1.3) * 0.28, 0.4, 1.15)
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(at)
	st.generate_normals()
	var mesh := st.commit()
	var mat := _mat(Color.WHITE, 1.0)
	mat.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, mat)
	return mesh

func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var stem := cylinder(0.25, 0.5, 3.2, 8)
	stem.material = _mat(Color("4a3122"))
	var post := cylinder(0.25, 0.5, 3.2, 4)
	post.rings = 1
	stem.rings = 1
	post.material = stem.material
	var crowns := [_crown(true, 1), _crown(true, 2), _crown(false, 3)]
	var far_crowns := [_crown(true, 1, true), _crown(true, 2, true), _crown(false, 3, true)]
	var reach := clearing.grow(30.0)      # nobody walks further than this
	var tints := [Color("24452e"), Color("35532b"), Color("597232")]
	var spots := [[], [], []]
	var total := 0
	var clumps := FastNoiseLite.new()
	clumps.seed = 6
	clumps.frequency = 0.02
	while total < (780 if town != null else 700):
		var at := Vector3(rng.randf_range(-200, 200), 0, rng.randf_range(-190 if town != null else -150, 270))
		if clearing.has_point(Vector2(at.x, at.z)) or clumps.get_noise_2d(at.x, at.z) < -0.05 or town != null and town.worn(at.x, at.z) > 0.0:
			continue
		spots[2 if clumps.get_noise_2d(at.z, at.x) > 0.2 else rng.randi() % 2].append(at)
		total += 1
	var own: Array = town.trees if town != null else []      # the town's, broad and kept
	for tree: Array in own:
		spots[2].push_front(tree[0])
		_solid(tree[0], 0.45, 4.0)
	# in blocks, so that woods behind you, or beyond the reach of a shadow, cost nothing
	for kind in 3:
		var blocks := {}
		for i in spots[kind].size():
			var size: float = own[own.size() - 1 - i][1] if kind == 2 and i < own.size() else rng.randf_range(0.7, 1.6)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			var at: Vector3 = spots[kind][i]
			var key := Vector2i(floori(at.x / 50.0), floori(at.z / 50.0))
			if not blocks.has(key):
				blocks[key] = []
			blocks[key].append([at, basis, size, tints[kind].lightened(rng.randf() * 0.18).srgb_to_linear()])
		for key: Vector2i in blocks:
			var middle := Vector3(key.x + 0.5, 0, key.y + 0.5) * 50.0
			var close := reach.has_point(Vector2(middle.x, middle.z))
			for top in [false, true]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = top
				mm.mesh = (crowns if close else far_crowns)[kind] if top else stem if close else post
				mm.instance_count = blocks[key].size()
				for i in blocks[key].size():
					var tree: Array = blocks[key][i]
					mm.set_instance_transform(i, Transform3D(tree[1], tree[0] - middle + (Vector3.ZERO if top else Vector3(0, 1.6 * tree[2], 0))))
					if top:
						mm.set_instance_color(i, tree[3])
				var node := MultiMeshInstance3D.new()
				node.multimesh = mm
				node.position = middle
				if not close:
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
