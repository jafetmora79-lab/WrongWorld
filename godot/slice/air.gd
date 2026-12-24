extends Node3D
## What hangs in the air of the valley: mist round him at first light, shafts of
## low sun, and pollen drifting by day. All of it is a handful of soft cards.

const Quality := preload("res://slice/quality.gd")
const CARD := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_%s;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strong = 0.0;
varying float seed;
varying float close;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	seed = NODE_POSITION_WORLD.x + INSTANCE_CUSTOM.x;
	vec3 mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - mid;
	vec3 up = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 side = normalize(cross(up, to));
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mid + side * VERTEX.x * size.x + up * VERTEX.y * size.y, 1.0)).xyz;
	close = smoothstep(4.0, 22.0, length(to));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
%s
	ALBEDO = tint.rgb;
	ALPHA = clamp(soft * strong * close * tint.a, 0.0, 1.0);
}"""
const MIST := """	float puff = noise(UV * vec2(5.0, 2.5) + vec2(TIME * 0.03 + seed, seed * 0.3)) * 0.65 + noise(UV * vec2(12.0, 6.0) - vec2(TIME * 0.05, seed)) * 0.35;
	float soft = pow(max(1.0 - dot(p, p), 0.0), 1.3) * smoothstep(0.18, 0.75, puff);"""
const SHAFT := """	float streak = 0.55 + 0.45 * noise(vec2(UV.x * 9.0 + seed, TIME * 0.06));
	float soft = pow(max(1.0 - p.x * p.x, 0.0), 1.6) * smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.55, UV.y) * streak;"""

var game: Node
var _mist := MultiMeshInstance3D.new()
var _shafts := MultiMeshInstance3D.new()
var _pollen := CPUParticles3D.new()
var _places: Array = []

func setup(owner_game: Node) -> void:
	game = owner_game
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var low := []                                    # along his flanks, where the ground stays cool
	for n in 400:
		if low.size() >= 34:
			break
		var at := Vector3(rng.randf_range(-85, 85), 0, rng.randf_range(-95, 80))
		var by_him := false
		for k in 6:
			by_him = by_him or game.hand.height(at.x + cos(k * 1.05) * 11.0, at.z + sin(k * 1.05) * 11.0) > 0.0
		if game.hand.height(at.x, at.z) > 0.0 or (not by_him and rng.randf() < 0.85):
			continue
		var tall := rng.randf_range(3.5, 7.5)
		low.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(20.0, 38.0), tall, 1)), at + Vector3(0, tall * 0.42, 0)))
	_cards(_mist, low, "mix", MIST)
	for n in 9:
		_places.append(Vector3(rng.randf_range(-60, 70), 0, rng.randf_range(-70, 60)))
	_cards(_shafts, _places.map(func(at: Vector3) -> Transform3D: return Transform3D(Basis(), at)), "add", SHAFT)
	_float_pollen()

func _cards(node: MultiMeshInstance3D, places: Array, mix_: String, shape: String) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CARD % [mix_, shape]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = places.size()
	for n in places.size():
		mm.set_instance_transform(n, places[n])
		mm.set_instance_custom_data(n, Color(n * 3.7, 0, 0))
	mm.custom_aabb = AABB(Vector3(-130, -5, -130), Vector3(260, 90, 260))
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)

func _float_pollen() -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2(0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = game.day._blob(0.6)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	dot.material = mat
	_pollen.mesh = dot
	_pollen.amount = 70
	_pollen.lifetime = 9.0
	_pollen.local_coords = false
	_pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pollen.emission_box_extents = Vector3(9, 2.2, 9)
	_pollen.gravity = Vector3.ZERO
	_pollen.direction = Vector3(1, 0.25, 0.3)
	_pollen.spread = 60.0
	_pollen.initial_velocity_min = 0.08
	_pollen.initial_velocity_max = 0.35
	_pollen.scale_amount_min = 0.5
	_pollen.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.9, 0.82, 0.5, 0.8), Color(0.9, 0.82, 0.5, 0.8), Color(0, 0, 0, 0)])
	_pollen.color_ramp = fade
	_pollen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pollen.emitting = false
	add_child(_pollen)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if game != null and camera != null:
		show_air(camera.global_position)

func show_air(eye: Vector3) -> void:
	var rich: bool = Quality.row().fronds > 0
	var high: float = game.day.height
	var hour: float = game.day.held if game.day.held >= 0.0 else game.day.hour
	var early: bool = hour < game.day.SUNSET * 0.5 or hour > 0.94
	# thick before sunrise, burnt off by mid morning; a breath of it at dusk
	var mist := smoothstep(-0.25, -0.02, high) * (1.0 - smoothstep(0.16, 0.44, high)) * (1.0 if early else 0.4)
	_mist.visible = mist > 0.01
	var mat: ShaderMaterial = _mist.material_override
	mat.set_shader_parameter("strong", mist * (0.5 if rich else 0.35))
	mat.set_shader_parameter("tint", (game.day._env.fog_light_color as Color).lerp(Color("fff0dc"), 0.45))
	var low := smoothstep(0.04, 0.14, high) * (1.0 - smoothstep(0.42, 0.62, high))
	_shafts.visible = low > 0.01 and rich
	if _shafts.visible:
		var way: Vector3 = game.day._sun.global_basis.z         # back up toward the sun
		way.y = maxf(way.y, 0.3)
		way = way.normalized()
		var side := way.cross(Vector3.UP).normalized()
		for n in _places.size():
			var long := 46.0 + (n % 3) * 12.0
			var size := Basis(side * (5.0 + (n % 4) * 2.6), way * long, side.cross(way))
			_shafts.multimesh.set_instance_transform(n, Transform3D(size, _places[n] + way * long * 0.42))
		_shafts.material_override.set_shader_parameter("strong", low * 0.2)
		_shafts.material_override.set_shader_parameter("tint", game.day._sun.light_color)
	_pollen.emitting = high > 0.1
	_pollen.global_position = eye + Vector3(0, 0.3, 0)
