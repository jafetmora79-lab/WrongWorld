extends Node3D
## What you see when a whole piece of him, or a house, is clean at last: gold runs over
## it, brims for a moment and bursts, and the last of the curse goes up in dark wisps.

const FILL := 1.0                 # seconds
const BURST := 1.1

var game: Node
var _running: Array = []          # {nodes, mats, age, sparks, wisps, lamp, burst}

func setup(owner_game: Node) -> void:
	game = owner_game

func busy() -> bool:
	return not _running.is_empty()

## Over these (MeshInstance3D). `shard` is how big the pieces are it breaks into.
func over(skins: Array, shard: float) -> void:
	var one := {"nodes": [], "mats": [], "age": 0.0, "burst": false}
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var box := AABB()
	for skin: MeshInstance3D in skins:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/golden.gdshader")
		mat.render_priority = 20
		var room := skin.mesh.get_aabb()
		mat.set_shader_parameter("low", room.position.y)
		mat.set_shader_parameter("high", room.end.y)
		mat.set_shader_parameter("shard", shard)
		mat.set_shader_parameter("far", shard * 2.4)
		var node := MeshInstance3D.new()
		node.mesh = skin.mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = shard * 3.0
		skin.add_child(node)
		one.nodes.append(node)
		one.mats.append(mat)
		var arrays := skin.mesh.surface_get_arrays(0)
		var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var out: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var here := skin.global_transform
		for n in 600 / skins.size():
			var i := randi() % from.size()
			var at := here * from[i]
			if at.y > 0.0:
				points.append(at)
				ways.append((here.basis * out[i]).normalized())
		box = here * room if box.size == Vector3.ZERO else box.merge(here * room)
	one.sparks = _cloud(points, ways, shard, false)
	one.wisps = _cloud(points, ways, shard, true)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffcf6a")
	lamp.omni_range = box.size.length() * 0.7 + 4.0
	lamp.light_energy = 0.0
	lamp.position = box.get_center() + Vector3(0, box.size.y * 0.5, 0)
	add_child(lamp)
	one.lamp = lamp
	_running.append(one)
	game.sfx.play("wave", 1.7, -4.0)

func _cloud(points: PackedVector3Array, ways: PackedVector3Array, size: float, dark: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.97 if not dark else 0.8
	p.amount = 90 if dark else 320
	p.lifetime = 2.4 if dark else 1.7
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * size * (1.5 if dark else 0.24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if dark else BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.width = 32
	spot.height = 32
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	mat.albedo_texture = spot
	dot.material = mat
	p.mesh = dot
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	p.emission_points = points
	p.emission_normals = ways
	p.direction = Vector3(0, 0, 1)
	p.spread = 25.0
	p.initial_velocity_min = size * (0.6 if dark else 2.5)
	p.initial_velocity_max = size * (1.4 if dark else 7.0)
	p.damping_min = size
	p.damping_max = size * 2.5
	p.gravity = Vector3(0, size * (1.6 if dark else -1.2), 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(0.22, 0.07, 0.32, 0.0), Color(0.24, 0.07, 0.38, 0.75), Color(0.3, 0.12, 0.4, 0.0)] if dark else [Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.74, 0.25, 0.9), Color(1.0, 0.5, 0.1, 0.0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func update(delta: float) -> void:
	for one: Dictionary in _running.duplicate():
		one.age += minf(delta, 0.05)
		var t: float = one.age
		var fly := clampf((t - FILL) / BURST, 0.0, 1.0)
		for mat: ShaderMaterial in one.mats:
			mat.set_shader_parameter("fill", smoothstep(0.0, FILL * 0.92, t))
			mat.set_shader_parameter("burst", 1.0 - pow(1.0 - fly, 1.5))
		one.lamp.light_energy = 1.6 * smoothstep(0.0, FILL, t) if fly <= 0.0 else 5.0 * pow(1.0 - fly, 2.0)
		if fly > 0.0 and not one.burst:
			one.burst = true
			one.sparks.emitting = true
			game.Controls.buzz(0.7, 0.4, 0.35)
			one.wisps.emitting = true
			game.sfx.play("thud", 1.7, -5.0)
			game.sfx.play("chime", 0.75)
			game.sfx.play("chime", 1.5, -3.0)
		if fly >= 1.0:
			for node: Node in one.nodes:
				if is_instance_valid(node):
					node.queue_free()
			one.nodes = []
			one.lamp.visible = false
		if t > FILL + 3.2:
			for node: Node in [one.sparks, one.wisps, one.lamp]:
				node.queue_free()
			_running.erase(one)
