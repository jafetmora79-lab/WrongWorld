extends Node3D
## Sky, light, land, the village, and the cauldrons around the giant.

const CAULDRONS := [Vector3(-38, 0, -4), Vector3(-43, 0, 55), Vector3(-30, 0, 108), Vector3(38, 0, -4), Vector3(43, 0, 55), Vector3(30, 0, 108), Vector3(0, 0, -30)]

const Quality := preload("res://slice/quality.gd")
const Trees := preload("res://slice/trees.gd")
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
const WOOD := 28.0                          # trees are drawn in blocks this wide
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
	_mountains()

const PEAKS_FROM := 226.0             # how far from the middle of the valley the hills begin
const PEAKS_TO := 452.0
var _ridges := FastNoiseLite.new()
var _swell := FastNoiseLite.new()

## The height of the land outside the valley: hills first, then the high range.
func upland(x: float, z: float) -> float:
	var r := Vector2(x, z - 55.0).length()
	var hills := smoothstep(PEAKS_FROM, 275.0, r) * (9.0 + 9.0 * _swell.get_noise_2d(x * 2.2, z * 2.2))
	var climb := pow(smoothstep(248.0, 392.0, r), 1.25)
	var sharp := 0.0
	for step in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9), Vector2.ZERO]:      # worn round, so none ends in a needle
		sharp += (_ridges.get_noise_2d(x + step.x, z + step.y) * 0.5 + 0.5) * 0.2         # crests like blown cloth, never cones
	var big := _swell.get_noise_2d(x * 0.75, z * 0.75) * 0.5 + 0.5
	var high := climb * (18.0 + 165.0 * sharp * sharp * (0.35 + big))
	return (hills + high) * (1.0 - 0.75 * smoothstep(400.0, PEAKS_TO, r)) - 1.5 * (1.0 - smoothstep(PEAKS_FROM, PEAKS_FROM + 8.0, r))

func _mountains() -> void:
	_ridges.seed = 12
	_ridges.frequency = 0.0068
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 5
	_ridges.fractal_gain = 0.42
	_swell.seed = 4
	_swell.frequency = 0.006
	var around := 480
	var deep := 34
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for row in deep + 1:
		var r := lerpf(PEAKS_FROM, PEAKS_TO, pow(float(row) / deep, 1.1))
		for k in around + 1:
			var a := TAU * (k % around) / around
			points.append(Vector3(cos(a) * r, 0, 55.0 + sin(a) * r))
			points[-1].y = upland(points[-1].x, points[-1].z)
	for row in deep + 1:
		for k in around + 1:
			var here := points[row * (around + 1) + k]
			var east := points[row * (around + 1) + (k + 1) % around] - points[row * (around + 1) + (k - 1 + around) % around]
			var out := points[mini(row + 1, deep) * (around + 1) + k] - points[maxi(row - 1, 0) * (around + 1) + k]
			var n := east.cross(out).normalized()
			normals.append(n if n.y > 0.0 else -n)
			# hollows are darker than crests
			var near := 0.0
			for by in [-3, 3]:
				near += points[row * (around + 1) + (k + by + around) % around].y * 0.25 + points[clampi(row + by / 2, 0, deep) * (around + 1) + k].y * 0.25
			var open := clampf(0.55 + (here.y - near) * 0.055, 0.0, 1.0)
			colours.append(Color(open, open, open))
	# in twelve pieces, so what is behind you is not drawn
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mountain.gdshader")
	for piece in 12:
		var order := PackedInt32Array()
		var used := PackedVector3Array()
		var used_n := PackedVector3Array()
		var used_c := PackedColorArray()
		var each := around / 12
		for row in deep + 1:
			for k in each + 1:
				var i := row * (around + 1) + piece * each + k
				used.append(points[i])
				used_n.append(normals[i])
				used_c.append(colours[i])
		for row in deep:
			for k in each:
				var i := row * (each + 1) + k
				order.append_array([i, i + each + 1, i + 1, i + 1, i + each + 1, i + each + 2])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = used
		arrays[Mesh.ARRAY_NORMAL] = used_n
		arrays[Mesh.ARRAY_COLOR] = used_c
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mat.render_priority = 0
		part(mesh, mat, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
			var turn := rng.randf() * TAU
			for k in 6:                         # five petals, and the yellow heart
				var out := Vector3(cos(turn + TAU * k / 5.0), 0, sin(turn + TAU * k / 5.0))
				var across := Vector3(-out.z, 0, out.x)
				var petal := [Vector3.ZERO, out * 0.036 + across * 0.019 + Vector3(0, 0.012, 0), out * 0.056 + Vector3(0, 0.010, 0),
					Vector3.ZERO, out * 0.056 + Vector3(0, 0.010, 0), out * 0.036 - across * 0.019 + Vector3(0, 0.012, 0)]
				if k == 5:
					petal = [Vector3(0.014, 0.010, 0), Vector3(0, 0.016, 0.014), Vector3(-0.014, 0.010, 0), Vector3(-0.014, 0.010, 0), Vector3(0, 0.016, -0.014), Vector3(0.014, 0.010, 0)]
				for i in 6:
					st.set_color(Color(0.62, 0.36, 0.05) if k == 5 else head * (0.72 if i % 3 == 0 else 1.0))
					st.set_uv(Vector2(0, 1.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(tip + petal[i])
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
				var rim := Vector3(cos(d), 0, sin(d)) * 0.025 + Vector3(0, 0.018, 0)
				var next := Vector3(cos(e), 0, sin(e)) * 0.025 + Vector3(0, 0.018, 0)
				# round like a button: green under, blushing at the rim, white on the crown
				for v in [[Vector3.ZERO, Color(0.16, 0.26, 0.09)], [rim, Color(0.58, 0.36, 0.42)], [next, Color(0.70, 0.52, 0.55)],
						[rim, Color(0.58, 0.36, 0.42)], [Vector3(0, 0.036, 0), Color(0.74, 0.70, 0.68)], [next, Color(0.70, 0.52, 0.55)]]:
					st.set_color(v[1])
					st.set_uv(Vector2(0, 0.4))
					st.set_normal(Vector3.UP)
					st.add_vertex(at + v[0])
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
		_blades(Color(0.14, 0.28, 0.05), 9, 0.6, 0.025, 0.45, Color(0.86, 0.62, 0.09)),
		_blades(Color(0.14, 0.28, 0.05), 9, 0.55, 0.025, 0.45, Color(0.80, 0.80, 0.77)),
		_blades(Color(0.14, 0.28, 0.05), 9, 0.65, 0.025, 0.45, Color(0.76, 0.22, 0.20))]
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

func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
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
		_solid(at, 0.4, 4.0)
		total += 1
	var own: Array = town.trees if town != null else []      # the town's, broad and kept
	for tree: Array in own:
		spots[2].push_front(tree[0])
		_solid(tree[0], 0.45, 4.0)
	# in blocks, so that woods behind you cost nothing, and simpler with every step away
	var meshes := []
	for kind in 6:
		meshes.append([])
		for fine in 3:
			meshes[kind].append(Trees.make(kind, kind + 3, fine))
	var shades := [Color(1, 1, 1), Color(1.18, 1.08, 0.85), Color(0.86, 0.95, 1.0), Color(1.05, 1.0, 0.9)]
	var blocks := {}
	for group in 3:
		for i in spots[group].size():
			var mine: bool = group == 2 and i < own.size()
			var at: Vector3 = spots[group][i]
			var size: float = own[own.size() - 1 - i][1] if mine else rng.randf_range(0.8, 1.6)
			var grove := clumps.get_noise_2d(at.x * 0.9 + 300.0, at.z * 0.9)       # like stands with like
			var kind: int = Trees.SPRUCE if group < 2 and grove < 0.22 else Trees.BIRCH if grove > 0.10 else Trees.OAK
			if mine:
				var asked: Array = own[own.size() - 1 - i]
				kind = asked[2] if asked.size() > 2 else Trees.OAK
			var key := [floori(at.x / WOOD), floori(at.z / WOOD), kind]
			if not blocks.has(key):
				blocks[key] = []
			var tall := size * rng.randf_range(0.92, 1.12)
			blocks[key].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, tall, size)), at), shades[rng.randi() % 4]])
	for key: Array in blocks:
		var middle := Vector3(key[0] + 0.5, 0, key[1] + 0.5) * WOOD
		_grove(meshes[key[2]], blocks[key], middle)
		var shade := _stand(meshes[key[2]][2], blocks[key], middle)      # the plain one throws the shadow for all three
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = 135.0

	# and up the first slopes, so the woods run into the hills
	var slopes := {}
	for n in 460:
		var a := rng.randf() * TAU
		var r := lerpf(PEAKS_FROM + 3.0, 292.0, rng.randf())
		var at := Vector3(cos(a) * r, 0, 55.0 + sin(a) * r)
		at.y = upland(at.x, at.z) - 0.6
		var key := Vector2i(floori(a / TAU * 34.0), 0 if clumps.get_noise_2d(at.x, at.z) < 0.12 else 1)
		if not slopes.has(key):
			slopes[key] = []
		var size := rng.randf_range(1.1, 2.1)
		slopes[key].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at), shades[rng.randi() % 4]])
	for key: Vector2i in slopes:
		var middle := Vector3.ZERO
		for tree: Array in slopes[key]:
			middle += tree[0].origin / slopes[key].size()
		_grove(meshes[Trees.SPRUCE if key.y == 0 else Trees.OAK], slopes[key], middle)

## A block of like trees, simpler with every step you are away from it.
func _grove(finenesses: Array, trees: Array, middle: Vector3) -> void:
	Quality.plant(_stand(finenesses[0], trees, middle), 0.0, 58.0)
	Quality.plant(_stand(finenesses[1], trees, middle), 58.0, 125.0)
	Quality.plant(_stand(finenesses[2], trees, middle), 125.0, 4000.0)

func _stand(mesh: Mesh, trees: Array, middle: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = trees.size()
	for i in trees.size():
		mm.set_instance_transform(i, trees[i][0].translated(-middle))
		mm.set_instance_color(i, trees[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.position = middle
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
