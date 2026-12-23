extends Node3D
## Day and night. One light does both jobs: it is the sun, sinks, and comes back
## as the moon. Nights are blue, never black: the moon is bright, you carry a
## little light of your own, windows and street lamps shine, and the moss glows,
## so what is left to clean is easier to find than by day.

const LONG := 900.0              # seconds from one sunrise to the next
const SUNSET := 0.68             # the share of that when the sun is up
const MORNING := 0.13
const AFTERNOON := 0.49          # the light for films, and for always day

## Every colour of the day, by how high the sun stands: [height, sun, how strong,
## light from all round, how strong, haze].
const LIGHTS := [
	[-0.30, "a9c2ff", 0.0, "6d86cc", 0.92, "33457a"],
	[-0.17, "ff8f5c", 0.0, "8c90ca", 1.16, "5a5282"],
	[0.00, "ff8a4e", 0.35, "b8a6cc", 1.42, "b07d86"],
	[0.12, "ff9d58", 1.45, "aea6cc", 1.22, "c89a90"],
	[0.32, "ffc383", 1.5, "95a2d0", 0.58, "b8a6b0"],
	[0.52, "ffd39a", 1.5, "93a6d6", 0.55, "a7a3b8"],
	[0.80, "ffe6c2", 1.45, "9db4de", 0.58, "a5b0c6"],
]

var game: Node
var hour := MORNING              # 0 sunrise, SUNSET sunset, 1 the next sunrise
var night := 0.0                 # 0 by day, 1 at night
var height := 0.5                # of the sun: 1 overhead, below 0 it is down
var held := -1.0                 # an hour it stands still at, for menu and films
var rush := 1.0
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _own := OmniLight3D.new()
var _flies := CPUParticles3D.new()
var _pools := StandardMaterial3D.new()
var _pool_node := MultiMeshInstance3D.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	for node in game.scenery.get_children():
		if node is WorldEnvironment:
			_env = node.environment
			_sky = _env.sky.sky_material
		elif node is DirectionalLight3D and _sun == null:
			_sun = node
	# your own light: a warm pool where you work
	_own.light_color = Color("ffd9a0")
	_own.omni_range = 17.0
	_own.omni_attenuation = 0.9
	_own.position = Vector3(0.4, 0.8, -2.2)
	game.player.camera.add_child(_own)
	_build_flies()
	_build_pools()
	show_hour()

func _build_flies() -> void:
	var dot := QuadMesh.new()
	dot.size = Vector2(0.09, 0.09)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.albedo_texture = _blob(0.5)
	glow.vertex_color_use_as_albedo = true
	dot.material = glow
	_flies.mesh = dot
	_flies.amount = 46
	_flies.lifetime = 7.0
	_flies.local_coords = false
	_flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flies.emission_box_extents = Vector3(17, 1.3, 17)
	_flies.gravity = Vector3.ZERO
	_flies.direction = Vector3.UP
	_flies.spread = 180.0
	_flies.initial_velocity_min = 0.15
	_flies.initial_velocity_max = 0.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.35, 0.5, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(0, 0, 0, 0), Color("d8ff7a"), Color(0.5, 0.6, 0.15, 0.25), Color("e6ff8c"), Color(0.5, 0.6, 0.15, 0.3), Color(0, 0, 0, 0)])
	_flies.color_ramp = fade
	_flies.emitting = false
	add_child(_flies)

## A soft round spot of light.
func _blob(hard: float) -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, hard * 0.5, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(0.42, 0.42, 0.42), Color.BLACK])
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.width = 64
	spot.height = 64
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	return spot

## Light on the ground under every street lamp: painted, so a hundred cost nothing.
func _build_pools() -> void:
	var lamps: Array = game.scenery.town.lamps.duplicate() if game.scenery.town != null else []
	lamps.append(game.bench)
	var quad := PlaneMesh.new()
	quad.size = Vector2(13, 13)
	_pools.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pools.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pools.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_pools.albedo_texture = _blob(0.8)
	_pools.disable_fog = true
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = lamps.size()
	for n in lamps.size():
		many.set_instance_transform(n, Transform3D(Basis(), Vector3(lamps[n].x, 0.07 + n % 5 * 0.004, lamps[n].z)))
	_pool_node.multimesh = many
	_pool_node.material_override = _pools
	_pool_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool_node)

func update(delta: float) -> void:
	if held < 0.0 and game.Settings.value("nights"):
		hour = fposmod(hour + delta * rush / LONG, 1.0)
	show_hour()
	_flies.global_position = Vector3(game.player.global_position.x, 1.7, game.player.global_position.z)

## Where the sun stands at an hour, whether you can see it or not.
static func sun_at(h: float) -> Vector3:
	var s := h / SUNSET if h < SUNSET else 1.0 + (h - SUNSET) / (1.0 - SUNSET)
	var up := deg_to_rad(sin(PI * s) * (52.0 if s < 1.0 else 38.0))
	var yaw := deg_to_rad(60.0 + 240.0 * s) if s < 1.0 else deg_to_rad(300.0 + 120.0 * (s - 1.0))
	return Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up))

static func moon_at(h: float) -> Vector3:
	var s := clampf((h - SUNSET) / (1.0 - SUNSET), -0.2, 1.2)
	var up := deg_to_rad(24.0 + sin(PI * clampf(s, 0.0, 1.0)) * 32.0 - (maxf(-s, 0.0) + maxf(s - 1.0, 0.0)) * 260.0)
	var yaw := deg_to_rad(110.0 + 130.0 * s)
	return Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up))

func show_hour() -> void:
	var h := held if held >= 0.0 else hour if game.Settings.value("nights") else AFTERNOON
	var sun := sun_at(h)
	var moon := moon_at(h)
	height = sun.y
	night = smoothstep(0.02, -0.20, height)
	var a: Array = LIGHTS[0]
	var b: Array = LIGHTS[-1]
	for n in LIGHTS.size() - 1:
		if height >= LIGHTS[n][0] and height < LIGHTS[n + 1][0]:
			a = LIGHTS[n]
			b = LIGHTS[n + 1]
	var f := clampf((height - a[0]) / (b[0] - a[0]), 0.0, 1.0) if a != b and height > a[0] else 0.0
	if height >= LIGHTS[-1][0]:
		a = b
	elif height <= LIGHTS[0][0]:
		b = a
	var moonlight := smoothstep(-0.10, -0.26, height)
	var by_moon := height < -0.09
	_sun.light_color = Color("a9c2ff") if by_moon else Color(a[1]).lerp(Color(b[1]), f)
	_sun.light_energy = moonlight * 0.85 if by_moon else lerpf(a[2], b[2], f)
	_sun.visible = _sun.light_energy > 0.004
	var from := moon if by_moon else sun
	from.y = maxf(from.y, 0.13)                 # never quite flat: shadows would have no end
	_sun.look_at_from_position(from.normalized() * 50.0, Vector3.ZERO)
	_env.ambient_light_color = Color(a[3]).lerp(Color(b[3]), f)
	_env.ambient_light_energy = lerpf(a[4], b[4], f)
	_env.fog_light_color = Color(a[5]).lerp(Color(b[5]), f)
	_sky.set_shader_parameter("sun_way", sun)
	_sky.set_shader_parameter("moon_way", moon)
	RenderingServer.global_shader_parameter_set("night", night)
	_own.light_energy = night * 0.75
	_own.visible = night > 0.02
	_pools.albedo_color = Color(0.62, 0.36, 0.12) * night
	_pool_node.visible = night > 0.02
	_flies.emitting = night > 0.4
