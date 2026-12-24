extends Node3D
## One of Osric's lost things, wedged in a crevice of the stone and grown over.
## You can see its shape under the moss. Clean the moss off it, a few cushions
## at a time, and it can be picked up.

const Pat := preload("res://slice/pat.gd")
const Trinkets := preload("res://slice/trinkets.gd")
const BIG := 2.7                  # they are a third of a metre as made: this big, you notice them
const LAYER := 1 << 7             # you can aim at it, but not walk into it
const CUSHIONS := 15
const HOLD := 0.30                # a stroke takes off a handful; a tool that runs on, one after another

var cushions: Array = []
var thing: Node3D
var _since := 1.0
var _glint := CPUParticles3D.new()

func setup(shape: String, seed_: int, spark: Mesh, gold: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 31 + 5
	thing = Trinkets.build(shape)
	thing.scale = Vector3.ONE * BIG
	thing.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))
	add_child(thing)
	var mesh: Mesh = thing.get_child(0).mesh
	var box: AABB = mesh.get_aabb()
	var points := mesh.get_faces()
	var middle := box.get_center()
	# spread over it: each cushion goes to the place farthest from those already there
	var tries: Array = []
	for n in 260:
		var f := (rng.randi() % (points.size() / 3)) * 3
		tries.append((points[f] + points[f + 1] + points[f + 2]) / 3.0)
	var taken: Array = [tries[0]]
	while taken.size() < CUSHIONS:
		var best: Vector3 = tries[0]
		var gap := -1.0
		for p: Vector3 in tries:
			var d := INF
			for q: Vector3 in taken:
				d = minf(d, p.distance_squared_to(q))
			if d > gap:
				gap = d
				best = p
		taken.append(best)
	for n in taken.size():
		var at: Vector3 = taken[n]
		var pad := Pat.piece(n, rng.randf_range(1.3, 2.0))
		var out := (thing.basis * (at - middle)).normalized() if at.distance_to(middle) > 0.01 else Vector3.UP
		pad.position = thing.basis * at + out * 0.03
		pad.basis = Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, rng.randf() * TAU) if out.y > -0.98 else Basis(Vector3.RIGHT, PI)
		add_child(pad)
		cushions.append(pad)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	var hold := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = box.size.length() * BIG * 0.42
	hold.shape = ball
	hold.position = thing.basis * middle
	body.add_child(hold)
	add_child(body)
	_glint.mesh = spark
	_glint.material_override = gold
	_glint.amount = 5
	_glint.lifetime = 1.2
	_glint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_glint.emission_sphere_radius = 0.4
	_glint.gravity = Vector3(0, 0.5, 0)
	_glint.position = hold.position
	_glint.emitting = true                       # a wink of light gives it away
	add_child(_glint)

func middle_() -> Vector3:
	return _glint.global_position

func bare() -> bool:
	return cushions.is_empty()

func _process(delta: float) -> void:
	_since += delta

## A tool has been at this place. Gives back how many cushions came off.
func strip(at: Vector3) -> int:
	var many := mini(4 if _since > HOLD else 1, cushions.size())
	_since = 0.0
	cushions.sort_custom(func(p: Node3D, q: Node3D) -> bool: return p.global_position.distance_squared_to(at) < q.global_position.distance_squared_to(at))
	for n in many:
		cushions.pop_front().queue_free()
	if cushions.size() < 4:                      # the last rags fall off by themselves
		for pad: Node3D in cushions:
			pad.queue_free()
		cushions.clear()
		_glint.amount = 14
	return many
