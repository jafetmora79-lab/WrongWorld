extends Node3D
## Permanent companions. Each flies to real moss it can see, scrubs that patch
## until it is clean, and moves on; you get the magic as they go. How much they
## lift is worked out from what you have bought for them. The courier carries your
## bag to the cauldron.

const Giant := preload("res://slice/giant.gd")
const COURIER_EVERY := 20.0
const LIFT := 0.6                 # square metres of soft moss a second, for one plain pixie
const BEAT := 0.45               # seconds between armfuls
const PATCH := 1.25

var game: Node
var list: Array = []              # {node, target, normal, work, on, dust}
var courier: Node3D
var cleaned := 0.0                # units the pixies have ever taken
var _courier_in := COURIER_EVERY
var _courier_time := -1.0
var _think := 0.0
var _scene: PackedScene = preload("res://assets/items/pixie.glb")

func setup(owner_game: Node) -> void:
	game = owner_game

static func count(owned: Dictionary) -> int:
	if not owned.has("pixie1"):
		return 0
	return 10 if owned.has("swarm2") else 7 if owned.has("swarm") else 3 if owned.has("pixies") else 1

static func load_of(owned: Dictionary) -> float:
	return (1.4 if owned.has("mitts1") else 1.0) * (1.3 if owned.has("mitts2") else 1.0) * (1.25 if owned.has("mitts3") else 1.0) * (1.25 if owned.has("mitts4") else 1.0) * (1.25 if owned.has("mitts5") else 1.0)

static func pace(owned: Dictionary) -> float:
	return (1.3 if owned.has("wings1") else 1.0) * (1.3 if owned.has("bright") else 1.0) * (1.3 if owned.has("wings3") else 1.0)

## Soft moss a second from all of them together, while they are at it.
func rate(owned: Dictionary) -> float:
	return count(owned) * _each(owned) / Giant.UNIT_AREA

## The same, of the moss as it holds on to him now.
func lifts(owned: Dictionary) -> float:
	return rate(owned) * game.hand.pixie_ease() / game.hand.hardness()

func _each(owned: Dictionary) -> float:
	return LIFT * load_of(owned) * pace(owned) * game.bonus("pixie") * (2.0 if owned.has("elders") else 1.0)

func wanted() -> int:
	return count(game.owned)

func reset_targets() -> void:
	for pixie in list:
		_leave(pixie)

func _leave(pixie: Dictionary) -> void:
	pixie.target = Vector3.INF
	pixie.work = 0.0
	pixie.on = 0.0

func update(delta: float) -> void:
	while list.size() < wanted():
		var node := _spawn()
		list.append({"node": node, "target": Vector3.INF, "normal": Vector3.UP, "work": 0.0, "on": 0.0, "dust": _dust(node)})
	_courier(delta)
	_think -= delta
	var time := Time.get_ticks_msec() * 0.001
	var player: Node3D = game.player
	var quick := pace(game.owned)
	var speed := 11.0 * quick
	for n in list.size():
		var pixie: Dictionary = list[n]
		var node: Node3D = pixie.node
		if pixie.target == Vector3.INF and game.turning < 0 and _think <= 0.0:
			_pick(n, pixie)
			_think = 0.08 if pixie.target != Vector3.INF else 0.25      # looking is dear: do not hurry when there is nothing
		var busy: bool = pixie.target != Vector3.INF
		var goal: Vector3 = player.global_position + Vector3(cos(time + n) * 2.5, 2.8 + sin(time * 3.0 + n) * 0.3, sin(time + n) * 2.5)
		if busy:
			goal = pixie.target + pixie.normal * 0.55
		var there: bool = busy and node.position.distance_to(goal) < 1.6
		if there:                                # round and round the patch, dipping in
			var side: Vector3 = pixie.normal.cross(Vector3.UP if absf(pixie.normal.y) < 0.9 else Vector3.RIGHT).normalized()
			var a: float = time * 5.5 * quick + n * 1.7
			goal += (side * cos(a) + pixie.normal.cross(side) * sin(a)) * 0.6 - pixie.normal * absf(sin(a * 1.5)) * 0.25
		# up and over rather than through him
		if node.position.distance_to(goal) > 1.6 and not game.ray(node.position, node.position.move_toward(goal, 1.5)).is_empty():
			node.position.y += speed * delta
		else:
			var was := node.position
			node.position = node.position.move_toward(goal, speed * delta)
			var way := node.position - was
			if Vector2(way.x, way.z).length() > 0.01:
				node.rotation.y = lerp_angle(node.rotation.y, atan2(way.x, way.z), 1.0 - exp(-10.0 * delta))
		pixie.dust.emitting = busy
		if not there:
			pixie.on += delta if busy else 0.0
			if pixie.on > 7.0:                   # cannot get there: try somewhere else
				_leave(pixie)
			continue
		pixie.on = 0.0
		pixie.work += delta * quick
		if pixie.work >= BEAT:
			pixie.work -= BEAT
			_armful(pixie)

func _armful(pixie: Dictionary) -> void:
	var size: float = _each(game.owned) * BEAT / pace(game.owned) * game.hand.pixie_ease()
	var got: Dictionary = game.scrape(pixie.target, PATCH, pixie.normal, Callable(), {"left": size, "size": size, "tool": "pixie"})
	if got.area > 0.0:
		cleaned += game.units(got.area)
		game.earn(game.units(got.worth))
		var arms: WeakRef = weakref(pixie.node)            # into its own arms, for as long as it is there
		var last: Vector3 = pixie.target
		game.fly_moss(game.units(got.worth), got, pixie.target, func() -> Vector3: return arms.get_ref().global_position if arms.get_ref() != null else last, 0.32)
	if got.area >= size * 0.5 or got.tough > 0:
		return
	# clean: along to the moss beside it, or off to look for more
	var a: int = game.current_area()
	var next: Array = game.hand.moss_near(a, pixie.target, 4.0, pixie.normal, _free.bind(pixie)) if game.area_open(a) else []
	if next.is_empty():
		_leave(pixie)
	else:
		pixie.target = next[0]
		pixie.normal = next[1]

## No two on the same patch.
func _free(spot: Vector3, me: Dictionary) -> bool:
	for other: Dictionary in list:
		if not is_same(other, me) and other.target != Vector3.INF and other.target.distance_to(spot) < PATCH * 1.2:
			return false
	return true

## Real moss that a pixie can fly to in a straight line from where it is looking.
func _pick(n: int, pixie: Dictionary) -> void:
	var player: Node3D = game.player
	var greater: bool = game.owned.has("greater")
	var a: int = game.current_area()
	if not game.area_open(a):
		return
	var spread := 16.0 if greater else 7.0
	var around := player.global_position + Vector3(cos(n * 2.4 + randf() * 6.0) * spread, randf_range(0.0, 7.0), sin(n * 2.4 + randf() * 6.0) * spread)
	var spot: Vector3 = game.hand.find_moss(a, around)
	if spot == Vector3.INF or spot.distance_to(player.global_position) > (90.0 if greater else 30.0):
		return
	if not _free(spot, pixie):
		return
	# it must be visible from outside: probe from a few sides, never through stone
	for from: Vector3 in [spot + Vector3.UP * 3.0, spot + (player.global_position + Vector3.UP * 2.0 - spot).normalized() * 3.0, pixie.node.position]:
		var hit: Dictionary = game.ray(from, from.lerp(spot, 1.1))
		if not hit.is_empty() and hit.position.distance_to(spot) < 0.7:
			pixie.target = hit.position
			pixie.normal = hit.normal
			return

func _courier(delta: float) -> void:
	if not game.owned.has("courier"):
		return
	if courier == null:
		courier = _spawn()
		courier.scale = Vector3.ONE * 1.4
	var home: Vector3 = game.player.global_position + Vector3(0, 3.2, 0)
	if _courier_time < 0.0:
		courier.position = courier.position.move_toward(home, 20.0 * delta)
		_courier_in -= delta
		if _courier_in <= 0.0 and game.sack >= 1.0:
			_courier_time = 0.0
			_courier_in = COURIER_EVERY
			game.deposit(false)
		return
	# off to the nearest cauldron and back, for show: the delivery is already made
	_courier_time += delta
	var to: Vector3 = game.nearest_cauldron(game.player.global_position) + Vector3(0, 2, 0)
	courier.position = courier.position.move_toward(to if _courier_time < 1.5 else home, 30.0 * delta)
	if _courier_time > 3.0:
		_courier_time = -1.0

func _spawn() -> Node3D:
	var node: Node3D = _scene.instantiate()
	node.scale = Vector3.ONE * 1.8
	node.position = game.player.position + Vector3(0, 2.5, 0)
	add_child(node)
	return node

## Glitter they leave on the way to work.
func _dust(node: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.7
	p.local_coords = false
	p.mesh = game.scenery.ball(0.022)
	p.material_override = game.scenery._mat(Color("bff4ff"), 0.3, 2.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.08
	p.gravity = Vector3(0, -0.8, 0)
	p.initial_velocity_max = 0.3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	node.add_child(p)
	return p
