extends Node3D
## One cauldron: the pot, its green brew, and the show when moss goes in. Clumps
## arc into the brew one after another, each with its own splash, and the last
## one makes the whole pot swell and throw up a burst of green magic.

const Arms := preload("res://slice/arms.gd")
const TOP := 3.0                 # height of the brew, before the pot is shrunk
const FLIGHT := 0.42
const BETWEEN := 0.075

signal landed(share: float, last: bool)

var _pot := Node3D.new()
var _surface := ShaderMaterial.new()
var _glow := OmniLight3D.new()
var _splash := CPUParticles3D.new()
var _burst := CPUParticles3D.new()
var _ring: MeshInstance3D
var _flying: Array = []          # {node, from, to, wait, age, spin}
var _count := 1
var _energy := 0.0
var _ripple := 9.0
var _swell := 0.0                # the final surge, 1 falling to 0
var _bump := 0.0

func build(scenery: Node, size: float) -> void:
	_pot.scale = Vector3.ONE * size
	add_child(_pot)
	var iron: StandardMaterial3D = scenery._mat(Color("23222b"), 0.35)
	iron.metallic = 0.6
	var belly: MeshInstance3D = scenery.part(scenery.ball(1.7), iron, Vector3(0, 1.75, 0), _pot)
	belly.scale.y = 0.85
	var rim := TorusMesh.new()
	rim.inner_radius = 1.05
	rim.outer_radius = 1.5
	scenery.part(rim, iron, Vector3(0, 2.95, 0), _pot)
	for n in 3:
		var angle := n / 3.0 * TAU
		scenery.part(scenery.cylinder(0.2, 0.1, 0.8, 8), iron, Vector3(cos(angle) * 0.9, 0.35, sin(angle) * 0.9), _pot)
	_surface.shader = load("res://slice/brew.gdshader")
	var disc := CylinderMesh.new()
	disc.top_radius = 1.14
	disc.bottom_radius = 1.14
	disc.height = 0.05
	disc.radial_segments = 28
	disc.rings = 1
	disc.cap_bottom = false
	var plane := PlaneMesh.new()     # finely divided, so it can ripple
	plane.size = Vector2(1.62, 1.62)
	plane.subdivide_width = 14
	plane.subdivide_depth = 14
	scenery.part(disc, _surface, Vector3(0, TOP - 0.04, 0), _pot)
	scenery.part(plane, _surface, Vector3(0, TOP, 0), _pot)
	var slime: StandardMaterial3D = scenery._mat(Color("6fe03a"), 0.3, 1.6)
	var bubbles := CPUParticles3D.new()
	bubbles.position = Vector3(0, TOP + 0.05, 0)
	bubbles.amount = 18
	bubbles.lifetime = 2.4
	bubbles.mesh = scenery.ball(0.14)
	bubbles.material_override = slime
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.8
	bubbles.direction = Vector3.UP
	bubbles.spread = 12.0
	bubbles.gravity = Vector3(0, 0.6, 0)
	bubbles.initial_velocity_min = 0.3
	bubbles.initial_velocity_max = 1.1
	bubbles.scale_amount_min = 0.4
	bubbles.scale_amount_max = 1.2
	_pot.add_child(bubbles)
	_glow.position = Vector3(0, 2.2, 0)
	_glow.light_color = Color("7dff4a")
	_glow.light_energy = 0.8
	_glow.omni_range = 5.0
	add_child(_glow)
	for p: CPUParticles3D in [_splash, _burst]:
		p.emitting = false
		p.one_shot = true
		p.position = Vector3(0, TOP * size, 0)
		p.material_override = slime
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.direction = Vector3.UP
		add_child(p)
	_splash.mesh = scenery.ball(0.035)
	_splash.amount = 22
	_splash.lifetime = 0.6
	_splash.explosiveness = 0.95
	_splash.emission_sphere_radius = 0.12
	_splash.spread = 38.0
	_splash.initial_velocity_min = 1.6
	_splash.initial_velocity_max = 3.6
	_splash.gravity = Vector3(0, -11, 0)
	_burst.mesh = scenery.ball(0.045)
	_burst.amount = 90
	_burst.lifetime = 1.5
	_burst.explosiveness = 0.7
	_burst.emission_sphere_radius = 0.4
	_burst.spread = 24.0
	_burst.initial_velocity_min = 2.5
	_burst.initial_velocity_max = 7.0
	_burst.gravity = Vector3(0, -4.0, 0)
	_burst.scale_amount_min = 0.4
	_burst.scale_amount_max = 1.6
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	_burst.scale_amount_curve = fade
	_splash.scale_amount_curve = fade
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	_ring = scenery.part(ring, slime, Vector3(0, TOP * size, 0), self)
	_ring.visible = false
	set_process(false)

## Throws `amount` moss in from a point in the world. Returns how long it takes.
func pour(from: Callable, amount: float, sprig: Mesh, delay := 0.3) -> float:
	_count = clampi(int(amount / 3.0), 5, 16)
	for n in _count:
		var clump := Arms.make_clump(sprig, 14, n)
		clump.visible = false
		clump.top_level = true
		add_child(clump)
		var off := Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		_flying.append({"node": clump, "from": from, "start": Vector3.INF, "to": global_position + _splash.position + off, "wait": delay + n * BETWEEN,
			"age": 0.0, "spin": Vector3(randf_range(-9, 9), randf_range(-9, 9), 0), "last": n == _count - 1, "size": randf_range(1.0, 1.7)})
	set_process(true)
	return delay + _count * BETWEEN + FLIGHT

func _process(delta: float) -> void:
	for clump: Dictionary in _flying.duplicate():
		clump.wait -= delta
		if clump.wait > 0.0:
			continue
		if clump.start == Vector3.INF:
			clump.start = clump.from.call()
		clump.age += delta
		var f: float = clump.age / FLIGHT
		var node: Node3D = clump.node
		node.visible = true
		node.global_position = (clump.start as Vector3).lerp(clump.to, f) + Vector3(0, sin(f * PI) * 0.55, 0)
		node.basis = Basis.from_euler(clump.spin * clump.age).scaled(Vector3.ONE * clump.size)
		if f >= 1.0:
			_land(clump)
			node.queue_free()
			_flying.erase(clump)
	_ripple += delta
	_energy = maxf(_energy - delta * 0.45, 0.0)
	_bump = move_toward(_bump, 0.0, delta * 5.0)
	_swell = maxf(_swell - delta * 0.9, 0.0)
	_surface.set_shader_parameter("energy", _energy)
	_surface.set_shader_parameter("ripple", _ripple)
	_glow.light_energy = 0.8 + _energy * 0.9 + _swell * 2.0
	_glow.omni_range = 5.0 + _swell * 5.0
	# the pot squats as each clump lands, and springs back
	var squash := _bump * 0.05 - sin((1.0 - _swell) * 22.0) * 0.09 * _swell
	_pot.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * _pot_size()
	if _swell > 0.0:
		var out := 1.0 - _swell
		_ring.visible = true
		_ring.scale = Vector3(0.5 + out * 2.6, 0.6 * _swell + 0.01, 0.5 + out * 2.6)
		_ring.position.y = _splash.position.y + out * 0.7
	else:
		_ring.visible = false
	if _flying.is_empty() and _energy <= 0.0 and _swell <= 0.0:
		_pot.scale = Vector3.ONE * _pot_size()
		set_process(false)

func _pot_size() -> float:
	return _splash.position.y / TOP

func _land(clump: Dictionary) -> void:
	_ripple = 0.0
	_bump = 1.0
	_energy = minf(_energy + 1.6 / _count, 1.0)
	var off: Vector3 = ((clump.to as Vector3) - global_position) / _pot_size()
	_surface.set_shader_parameter("where", Vector2(off.x, off.z))
	_splash.restart()
	_splash.emitting = true
	if clump.last:
		_swell = 1.0
		_energy = 1.0
		_burst.restart()
		_burst.emitting = true
	landed.emit(1.0 / _count, clump.last)
