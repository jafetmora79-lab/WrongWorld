extends Node3D
## The town wizard's moon sponge: the only thing that takes out an ancient sign.

var _suds := CPUParticles3D.new()

## Whole from the start: the window that shows it measures it before it stands anywhere.
func _init() -> void:
	var body := MeshInstance3D.new()
	body.mesh = _loaf()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.emission_enabled = true
	mat.emission = Color("2f7fae")
	mat.emission_energy_multiplier = 0.25
	body.material_override = mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color("eefaff")
	foam.roughness = 0.25
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 22:                         # froth along the working face
		var one := MeshInstance3D.new()
		one.mesh = ball
		one.material_override = foam
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := rng.randf() * TAU
		one.position = Vector3(cos(a) * 0.1, sin(a) * 0.065, -0.036 + rng.randf_range(-0.008, 0.008))
		one.scale = Vector3.ONE * rng.randf_range(0.009, 0.02)
		add_child(one)
	_suds.emitting = false
	_suds.amount = 46
	_suds.lifetime = 0.9
	_suds.local_coords = false
	_suds.mesh = ball
	_suds.material_override = foam
	_suds.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_suds.emission_sphere_radius = 0.4
	_suds.direction = Vector3.UP
	_suds.spread = 70.0
	_suds.gravity = Vector3(0, -2.2, 0)
	_suds.initial_velocity_min = 0.4
	_suds.initial_velocity_max = 1.6
	_suds.scale_amount_min = 0.02
	_suds.scale_amount_max = 0.07
	_suds.top_level = true
	add_child(_suds)

## Froth where the sponge meets the stone.
func suds(on: bool, at := Vector3.ZERO, out := Vector3.UP) -> void:
	_suds.emitting = on
	if on and _suds.is_inside_tree():
		_suds.global_position = at + out * 0.1
		_suds.direction = out

## A soft rounded block, pitted with holes.
static func _loaf() -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soft := func(v: float) -> float: return signf(v) * pow(absf(v), 0.5)
	var point := func(u: int, v: int) -> Vector3:
		var a := u * TAU / 48.0
		var b := v * PI / 26.0 - PI / 2.0
		var p := Vector3(soft.call(cos(b)) * soft.call(cos(a)) * 0.115, soft.call(cos(b)) * soft.call(sin(a)) * 0.075, soft.call(sin(b)) * 0.036)
		return p * (1.0 + noise.get_noise_3dv(p * 46.0) * 0.07)
	for v in 26:
		for u in 48:
			for k: Array in [[u, v], [u, v + 1], [u + 1, v + 1], [u, v], [u + 1, v + 1], [u + 1, v]]:
				var p: Vector3 = point.call(k[0], k[1])
				var hole := smoothstep(-0.95, -0.55, noise.get_noise_3dv(p * 46.0))
				st.set_color(Color("3a7fae").lerp(Color("9fdcf5"), hole).srgb_to_linear())
				st.set_smooth_group(0)
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	return st.commit()
