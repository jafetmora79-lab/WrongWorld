extends Node3D
## What comes off him while he moves: stones, clods of earth, dust from the joints
## and the ground, and the burst when the limb comes down.

const SHED := 4                   # streams falling from the moving stone

var _stones: CPUParticles3D
var _dirt: CPUParticles3D
var _haze: CPUParticles3D
var _ground: CPUParticles3D
var _burst: CPUParticles3D
var _points := PackedVector3Array()   # surface of the moving pieces, in their own space
var _owners: Array = []               # [node, first, count]
var _refill := 0.0
var _dust_texture: GradientTexture2D

func _ready() -> void:
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 0.75))
	soft.set_color(1, Color(1, 1, 1, 0.0))
	_dust_texture = GradientTexture2D.new()
	_dust_texture.gradient = soft
	_dust_texture.fill = GradientTexture2D.FILL_RADIAL
	_dust_texture.fill_from = Vector2(0.5, 0.5)
	_dust_texture.fill_to = Vector2(0.5, 0.0)
	_stones = _solid(170, 2.6, 1.3, Color(0.42, 0.33, 0.24), 0.45, 1.8)
	_dirt = _solid(700, 2.2, 0.45, Color(0.19, 0.11, 0.05), 0.5, 1.6)
	_haze = _dust(140, 3.0, 7.0, Color(0.55, 0.45, 0.32, 0.7))
	_ground = _dust(170, 3.2, 12.0, Color(0.50, 0.40, 0.28, 0.5))
	_burst = _dust(200, 3.5, 13.0, Color(0.56, 0.46, 0.33, 0.42))
	var billow := Curve.new()                    # it wells up from the ground and thins out
	billow.add_point(Vector2(0.0, 0.25))
	billow.add_point(Vector2(0.35, 0.8))
	billow.add_point(Vector2(1.0, 1.0))
	_burst.scale_amount_curve = billow
	_burst.one_shot = true
	_burst.explosiveness = 0.92
	_burst.initial_velocity_min = 4.0
	_burst.initial_velocity_max = 13.0
	_burst.spread = 85.0

func _solid(amount: int, life: float, size: float, colour: Color, small: float, big: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()  # few sides: it reads as a lump of rock
	mesh.radius = size * 0.5
	mesh.height = size * 0.8
	mesh.radial_segments = 5
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.gravity = Vector3(0, -16, 0)
	p.direction = Vector3.DOWN
	p.spread = 60.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 3.5
	p.angle_max = 360.0
	p.scale_amount_min = small
	p.scale_amount_max = big
	return _set_up(p)

func _dust(amount: int, life: float, size: float, colour: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _dust_texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.gravity = Vector3(0, -0.6, 0)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	p.color_ramp = fade
	return _set_up(p)

func _set_up(p: CPUParticles3D) -> CPUParticles3D:
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = PackedVector3Array([Vector3.ZERO])
	add_child(p)
	return p

## `pieces` are the giant's parts that are about to move.
func start(pieces: Array) -> void:
	_points.clear()
	_owners.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for part: Dictionary in pieces:
		var first := _points.size()
		for n in 300:
			_points.append(part.vertices[rng.randi() % part.vertices.size()])
		_owners.append([part.node, first, 300])
	_refill = 0.0
	for p: CPUParticles3D in [_stones, _dirt, _haze, _ground]:
		p.emitting = true

## `strength` is 0 to 1: how hard he is moving right now.
func update(delta: float, strength: float) -> void:
	_refill -= delta
	if _refill > 0.0:
		return
	_refill = 0.12
	# where the moving stone is at this moment
	var world := PackedVector3Array()
	var low := PackedVector3Array()
	for owner_ in _owners:
		var space: Transform3D = owner_[0].global_transform
		for i in range(owner_[1], owner_[1] + owner_[2]):
			var at: Vector3 = space * _points[i]
			if at.y > 0.3:
				world.append(at)
			if at.y < 4.0:
				low.append(Vector3(at.x, maxf(at.y * 0.2, 0.3), at.z))
	for p: CPUParticles3D in [_stones, _dirt, _haze]:
		p.speed_scale = 1.0
		p.emitting = strength > 0.05 and not world.is_empty()
		if not world.is_empty():
			p.emission_points = world
	_ground.emitting = strength > 0.05 and not low.is_empty()
	if not low.is_empty():
		_ground.emission_points = low

## The limb lands.
func land() -> void:
	for p: CPUParticles3D in [_stones, _dirt, _haze, _ground]:
		p.emitting = false
	var low := PackedVector3Array()
	for owner_ in _owners:
		var space: Transform3D = owner_[0].global_transform
		for i in range(owner_[1], owner_[1] + owner_[2]):
			var at: Vector3 = space * _points[i]
			if at.y < 5.0:
				low.append(Vector3(at.x, maxf(at.y * 0.2, 0.4), at.z))
	if not low.is_empty():
		_burst.emission_points = low
		_burst.restart()
