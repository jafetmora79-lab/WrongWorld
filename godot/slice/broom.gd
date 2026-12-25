extends Node3D
## The Golden Broom, the town's thanks for a whole clean street. B gets you on; you fly
## where you look (slice/climber.gd), and may go on working from up there.

const Kit := preload("res://slice/kit.gd")
const Craft := preload("res://slice/craft.gd")

var game: Node
var _dust := CPUParticles3D.new()
var _time := 0.0
var _in := 0.0

static func model() -> Node3D:
	var kit := Craft.new(8)
	kit.use("metal")
	var gold := Color("e8b84a")
	kit.tube([Vector3(0, 0.03, -0.95), Vector3(0.012, 0, -0.45), Vector3(-0.012, 0.01, 0.1), Vector3(0, 0, 0.55)], [0.020, 0.025, 0.026, 0.028], 10, gold)
	kit.ball(Vector3.ONE * 0.036, Vector3(0, 0.032, -0.97), Color("fff0b8"), 10)
	kit.use("cloth")
	for z in [0.52, 0.62, 0.70]:
		kit.turned([Vector2(0.03, -0.018), Vector2(0.052, 0), Vector2(0.03, 0.018)], 12, Kit.put(Vector3(0, 0, z), Vector3(PI * 0.5, 0, 0)), Color("b8433a"))
	kit.use("straw")
	for n in 46:
		var a := n * 2.4
		var r := 0.024 * sqrt(n)
		var from := Vector3(cos(a) * minf(r, 0.04), sin(a) * minf(r, 0.04), 0.52)
		kit.tube([from, Vector3(cos(a) * r * 0.95, sin(a) * r * 0.95, 0.82), Vector3(cos(a) * r * 0.72, sin(a) * r * 0.72, 1.12 + 0.05 * (n % 3))], [0.014, 0.017, 0.006], 5, kit.vary(Color("f2cf6e"), 0.16))
	var out: Node3D = kit.node()
	(out.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

func setup(owner_game: Node) -> void:
	game = owner_game
	game.player.camera.add_child(self)
	add_child(model())
	visible = false
	var dot := SphereMesh.new()
	dot.radius = 0.028
	dot.height = 0.056
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.material = mat
	_dust.mesh = dot
	_dust.amount = 60
	_dust.lifetime = 1.5
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.25
	_dust.gravity = Vector3(0, -1.0, 0)
	_dust.initial_velocity_max = 0.6
	_dust.spread = 180.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 1.0])
	fade.colors = PackedColorArray([Color("ffe08a"), Color(1.0, 0.7, 0.2, 0.0)])
	_dust.color_ramp = fade
	_dust.position = Vector3(0, 0, 1.1)
	_dust.emitting = false
	add_child(_dust)

func toggle() -> void:
	var you: CharacterBody3D = game.player
	if you.flying():
		you.let_go()
		game.sfx.play("wave", 0.9, -6.0)
	elif game.mossy.broom and game.turning < 0 and game._ending == null and not game.engaged() and not game.scenery.town.cottage.inside():
		you.fly()
		game.sfx.play("wave", 1.5)

## Both hands on the stick, as long as they have nothing better to do.
func held() -> bool:
	var arms: Node3D = game.cleaning.arms
	return _in > 0.0 and game.player.flying() and game.tool == 0 and arms._grabs.is_empty() and arms._pour < 0.0

func pose(base: Dictionary, i: int, side: float) -> void:
	var arms: Node3D = game.cleaning.arms
	var over := Vector3(-side * 0.30, -0.85, -0.25).normalized()      # the palms come down on it
	var at: Vector3 = arms.global_transform.affine_inverse() * global_transform * Vector3(0, 0.005, -0.50 if i == 1 else -0.23)
	arms._toward(base, {"at": at - over * 0.04, "out": Vector3(-side * 0.80, 0.18, -0.65), "face": over, "curl": 0.88, "spread": 0.0}, smoothstep(0.0, 1.0, _in))

func update(delta: float) -> void:
	var on: bool = game.player.flying() and not game.engaged() and game.turning < 0 and game._ending == null
	_in = move_toward(_in, 1.0 if on else 0.0, delta * 3.5)
	visible = _in > 0.0 and game._ending == null
	_dust.emitting = on and game.player.velocity.length() > 2.0
	if not visible:
		return
	_time += delta
	# under you, pointing where you go, and never quite still
	var local: Vector3 = game.player.camera.global_basis.inverse() * game.player.velocity
	position = position.lerp(Vector3(-local.x * 0.006, lerpf(-1.3, -0.53, smoothstep(0.0, 1.0, _in)) + sin(_time * 1.9) * 0.015, -0.55), 1.0 - exp(-9.0 * delta))
	rotation = Vector3(0.10 + clampf(local.y * 0.008, -0.12, 0.12), clampf(-local.x * 0.012, -0.2, 0.2), clampf(-local.x * 0.02, -0.35, 0.35) + sin(_time * 1.3) * 0.02)
