extends Node3D
## The pressure sprayers' water: one hard, straight jet like a beam, bursting where
## it hits. The great one is the same, but far thicker.

const SPEED := 110.0              # metres a second, as it opens

var power := 0.0
var reach := 0.0                  # how far the front of the water has come
var _clock := 0.0
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _crash: MeshInstance3D
var _mist := CPUParticles3D.new()
var _drops := CPUParticles3D.new()

func _ready() -> void:
	top_level = true
	visible = false
	_core = _part(_grid(24, 20), "res://slice/jet.gdshader")
	_halo = _part(_core.mesh, "res://slice/jet.gdshader")
	_halo.material_override.set_shader_parameter("halo", 1.0)
	_halo.material_override.render_priority = -1
	_crash = _part(_grid(52, 6), "res://slice/crash.gdshader")
	_crash.top_level = true
	# a cloud of fine spray hangs where it hits
	var soft := Gradient.new()
	soft.offsets = [0.0, 1.0]
	soft.colors = [Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)]
	var disc := GradientTexture2D.new()
	disc.gradient = soft
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = disc
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	var puff := QuadMesh.new()
	puff.material = mat
	_mist.mesh = puff
	_mist.amount = 16
	_mist.lifetime = 0.7
	_mist.gravity = Vector3(0, 1.4, 0)
	_mist.damping_min = 3.0
	_mist.damping_max = 5.0
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.2, 1.0]
	fade.colors = [Color(0.92, 0.98, 1, 0.0), Color(0.92, 0.98, 1, 0.5), Color(0.92, 0.98, 1, 0.0)]
	_mist.color_ramp = fade
	# and hard drops are thrown off it
	var drop := CapsuleMesh.new()
	drop.radius = 0.011
	drop.height = 0.11
	drop.radial_segments = 5
	drop.rings = 1
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.albedo_color = Color(0.74, 0.92, 1.0, 0.75)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = wet
	_drops.mesh = drop
	_drops.amount = 90
	_drops.lifetime = 0.42
	_drops.gravity = Vector3(0, -14, 0)
	_drops.particle_flag_align_y = true
	for p: CPUParticles3D in [_mist, _drops]:
		p.emitting = false
		p.local_coords = false
		p.top_level = true
		p.spread = 68.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)

func _part(mesh: Mesh, shader: String) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-4, -4, -70), Vector3(8, 8, 76))
	add_child(node)
	return node

static func _grid(sides: int, rings: int) -> ArrayMesh:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings + 1:
		for side in sides + 1:
			tool_.set_uv(Vector2(float(side) / sides, float(ring) / rings))
			tool_.set_normal(Vector3.UP)
			tool_.add_vertex(Vector3.ZERO)
	for ring in rings:
		for side in sides:
			var a := ring * (sides + 1) + side
			for i: int in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]:
				tool_.add_index(i)
	return tool_.commit()

func shoot(delta: float, on: bool, landed: bool, from: Vector3, to: Vector3, face: Vector3, great: bool) -> void:
	power = move_toward(power, 1.0 if on else 0.0, delta * (14.0 if on else 9.0))
	visible = power > 0.01
	if not visible:
		reach = 0.0
		_mist.emitting = false
		_drops.emitting = false
		return
	_clock = fmod(_clock + delta, 100.0)
	var far := maxf(from.distance_to(to), 0.2)
	reach = minf(reach + SPEED * delta, far)
	var way := (to - from) / far if from != to else Vector3.FORWARD
	global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT), from)
	var thick := 0.105 if great else 0.045
	for node: MeshInstance3D in [_core, _halo]:
		var mat: ShaderMaterial = node.material_override
		mat.set_shader_parameter("near_", thick)
		mat.set_shader_parameter("end_", thick * (1.0 + reach * (0.24 if great else 0.2)))
		mat.set_shader_parameter("far", reach)
		mat.set_shader_parameter("clock", _clock)
		mat.set_shader_parameter("power", power)
		mat.set_shader_parameter("rim", Vector3(0.10, 0.80, 1.0) if great else Vector3(0.22, 0.60, 1.0))
	var hits := landed and on and reach >= far - 0.01
	var size := (2.1 if great else 1.2) * clampf(0.6 + far * 0.05, 0.7, 1.8)
	_crash.visible = hits
	_mist.emitting = hits
	_drops.emitting = hits
	if not hits:
		return
	var at := to - way * minf(0.95, far * 0.3) + face * 0.3     # on top of the moss, not down in it
	var open := (face * 0.6 - way).normalized()                 # the crown opens half toward you
	_crash.global_transform = Transform3D(Basis.looking_at(-open, Vector3.UP if absf(open.y) < 0.98 else Vector3.RIGHT), at)
	_crash.material_override.set_shader_parameter("size", size)
	_crash.material_override.set_shader_parameter("clock", _clock)
	_crash.material_override.set_shader_parameter("power", power)
	for p: CPUParticles3D in [_mist, _drops]:
		p.global_position = at
		p.direction = (face - way * 0.4).normalized()
		p.emission_sphere_radius = size * 0.3
	_mist.scale_amount_min = size * 0.8
	_mist.scale_amount_max = size * 1.3
	_mist.initial_velocity_min = 1.5
	_mist.initial_velocity_max = 4.0 * size
	_drops.scale_amount_min = 0.7
	_drops.scale_amount_max = 1.3 + size * 0.5
	_drops.initial_velocity_min = 3.0
	_drops.initial_velocity_max = 7.0 + size * 3.0
