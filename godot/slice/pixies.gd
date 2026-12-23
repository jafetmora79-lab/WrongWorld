extends Node3D
## Permanent companions. They fly to real moss they can see, work on it, and you
## get the magic. The courier carries your bag to the cauldron.

const Giant := preload("res://slice/giant.gd")
const COURIER_EVERY := 20.0

var game: Node
var list: Array = []              # {node, target, normal, work}
var courier: Node3D
var cleaned := 0.0                # units the pixies have ever taken
var _courier_in := COURIER_EVERY
var _courier_time := -1.0
var _think := 0.0
var _scene: PackedScene = preload("res://assets/items/pixie.glb")

func setup(owner_game: Node) -> void:
	game = owner_game

func wanted() -> int:
	var owned: Dictionary = game.owned
	if not owned.has("pixie1"):
		return 0
	return 7 if owned.has("swarm") else 3 if owned.has("pixies") else 1

func reset_targets() -> void:
	for pixie in list:
		pixie.target = Vector3.INF
		pixie.work = 0.0

func update(delta: float) -> void:
	while list.size() < wanted():
		list.append({"node": _spawn(), "target": Vector3.INF, "normal": Vector3.UP, "work": 0.0})
	_courier(delta)
	_think -= delta
	var time := Time.get_ticks_msec() * 0.001
	var player: Node3D = game.player
	var speed := 16.0 if game.owned.has("bright") else 10.0
	for n in list.size():
		var pixie: Dictionary = list[n]
		var node: Node3D = pixie.node
		if pixie.target == Vector3.INF and game.turning < 0 and _think <= 0.0:
			_pick(n, pixie)
			_think = 0.15
		var goal: Vector3 = pixie.target + pixie.normal * 0.8 if pixie.target != Vector3.INF \
			else player.global_position + Vector3(cos(time + n) * 2.5, 2.8 + sin(time * 3.0 + n) * 0.3, sin(time + n) * 2.5)
		# up and over rather than through him
		if node.position.distance_to(goal) > 1.0 and not game.ray(node.position, node.position.move_toward(goal, 1.5)).is_empty():
			node.position.y += speed * delta
		else:
			node.position = node.position.move_toward(goal, speed * delta)
		if pixie.target == Vector3.INF or node.position.distance_to(goal) > 0.5:
			pixie.flown = pixie.get("flown", 0.0) + delta if pixie.target != Vector3.INF else 0.0
			if pixie.flown > 7.0:                # cannot get there: try somewhere else
				pixie.target = Vector3.INF
				pixie.flown = 0.0
			continue
		pixie.flown = 0.0
		# a little dance while it scrubs
		node.rotation.y += delta * 14.0
		pixie.work += delta
		if pixie.work >= (1.0 if game.owned.has("bright") else 2.0):
			var got: Dictionary = game.scrape(pixie.target, 0.75, pixie.normal, Callable(), {"left": (0.18 if game.owned.has("bright") else 0.14) * game.bonus("pixie") * (2.0 if game.owned.has("elders") else 1.0), "size": 0.2, "tool": "pixie"})
			if got.area > 0.0:
				cleaned += game.units(got.area)
				game.earn(game.units(got.worth))
				game.throw_bits(pixie.target, pixie.normal, got)
			pixie.work = 0.0
			pixie.target = Vector3.INF

## Real moss that a pixie can fly to in a straight line from where it is looking.
func _pick(n: int, pixie: Dictionary) -> void:
	var player: Node3D = game.player
	var greater: bool = game.owned.has("greater")
	var a: int = game.current_area()
	if not game.area_open(a):
		return
	var spread := 16.0 if greater else 9.0
	var around := player.global_position + Vector3(cos(n * 2.4 + randf() * 6.0) * spread, randf_range(0.0, 7.0), sin(n * 2.4 + randf() * 6.0) * spread)
	var spot: Vector3 = game.hand.find_moss(a, around)
	if spot == Vector3.INF or spot.distance_to(player.global_position) > (90.0 if greater else 30.0):
		return
	if game.owned.has("swarm"):
		for other in list:
			if other != pixie and other.target != Vector3.INF and other.target.distance_to(spot) < 1.6:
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
