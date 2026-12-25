extends SceneTree
## A player-like bot plays from a new game with no cheats: real keys and mouse,
## walking everywhere, buying in a sensible order. Prints when each thing is bought.
##   godot --headless --path godot --fixed-fps 60 -s res://tests/playthrough.gd -- [minutes]

const Upgrades := preload("res://slice/upgrades.gd")
const PLAN := ["quick1", "sprint", "cloth_bag", "climb1", "gloves", "boots", "flow1", "scraper", "pixie1",
	"backpack", "burst1", "quick2", "mitts1", "wide_scraper", "wings1", "clover1", "climb2", "pixies",
	"backpack2", "spice1", "legs", "portable", "brush", "mitts2", "sprint2", "rotary", "flow2",
	"climb3", "bright", "backpack3", "rotary2", "dexterity", "grapple", "burst2", "vacuum", "courier",
	"spider", "cyclone", "spice2", "bottomless", "sprayer", "cloak", "swarm", "sprayer2", "wind_boots",
	"compression", "mitts3", "wind_staff", "connection", "greater", "levitation", "ancient_staff"]

var game: Node
var frames := 0
var limit := 0
var plan_at := 0
var travel_frames := 0
var work_frames := 0
var deposits := 0
var skipped: Dictionary = {}      # spots that could not be reached
var climbing_on_purpose := false
var climbs := 0

func _initialize() -> void:
	run()

func minutes() -> float:
	return frames / 3600.0

func step(n := 1) -> void:
	for i in n:
		await physics_frame
		frames += 1

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

## Turn at a human pace: at most 4 radians a second.
func aim(at: Vector3) -> void:
	for i in 40:
		var eye: Vector3 = game.player.camera.global_position
		var to := at - eye
		var yaw := atan2(-to.x, -to.z)
		var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4)
		var dy := wrapf(yaw - game.player.rotation.y, -PI, PI)
		var dp: float = pitch - game.player.camera.rotation.x
		game.player.rotation.y += clampf(dy, -0.07, 0.07)
		game.player.camera.rotation.x += clampf(dp, -0.07, 0.07)
		if absf(dy) < 0.07 and absf(dp) < 0.07:
			return
		await step()

## Walk (run, once bought) until within `near` of a point on the map.
func go(to: Vector3, near: float, give_up := 25.0) -> bool:
	var player: Node3D = game.player
	var last := player.position
	var tried := 0
	var side := 0
	for i in int(give_up * 60.0):
		var gap := Vector2(to.x - player.position.x, to.z - player.position.z)
		if gap.length() <= near:
			break
		player.rotation.y = atan2(-gap.x, -gap.y) + (side * 1.2 if tried > 0 else 0.0)
		player.camera.rotation.x = 0.0
		key(KEY_W, true)
		key(KEY_SHIFT, game.owned.has("sprint"))
		if player.state == 1 and not climbing_on_purpose:  # come off what is in the way
			key(KEY_SPACE, true)
		await step()
		key(KEY_SPACE, false)
		travel_frames += 1
		if i % 45 == 44:
			if player.position.distance_to(last) < 0.8:
				# blocked: jump and try to get round
				side = 1 if tried % 4 < 2 else -1
				tried += 1
				var what := []
				for k in player.get_slide_collision_count():
					var hit: KinematicCollision3D = player.get_slide_collision(k)
					if hit.get_normal().y < 0.6:
						what.append("%s %s at %s" % [hit.get_collider().get_parent().name, hit.get_collider().get_child(0).shape.get_class() if hit.get_collider().get_child(0) is CollisionShape3D else "", hit.get_collider().global_position.round()])
				print("BLOCKED at %.1f min, %s on the way to %s, state %d: %s" % [game.play_time / 60.0 if "play_time" in game else 0.0, player.position.round(), to.round(), player.state, what])
				key(KEY_SPACE, true)
				await step(8)
				key(KEY_SPACE, false)
			elif tried > 0 and i % 90 == 89:
				tried = 0
			last = player.position
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	return Vector2(to.x - player.position.x, to.z - player.position.z).length() <= near + 0.5

## The nearest moss that someone standing on the ground could see and reach.
func pick_spot() -> Dictionary:
	var best := {}
	var from: Vector3 = game.player.position
	var reach: float = game.cleaning.spec().reach
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var options: Array = []
	for a in game.hand.AREAS.size():
		if a == game.hand.HEAD:
			continue
		for label: String in game.hand.AREAS[a].parts:
			var part: Dictionary = game.hand.parts[label]
			var held: Transform3D = part.node.global_transform
			for i in range(0, part.vertices.size(), 5):
				if not part.has[i] or skipped.has([label, i / 60]):
					continue
				var at: Vector3 = held * part.vertices[i]
				var n: Vector3 = held.basis * part.normals[i]
				var out := Vector3(n.x, 0, n.z)
				if at.y < 0.4 or at.y > 3.6 or n.y < -0.35 or out.length() < 0.2:
					continue
				options.append([at.distance_squared_to(from), at, out.normalized(), [label, i / 60]])
	options.sort_custom(func(x, y): return x[0] < y[0])
	for option in options.slice(0, 1500):
		var at: Vector3 = option[1]
		var stand: Vector3 = at + option[2] * minf(2.2, reach - 1.5)
		stand.y = 0.1
		# the standing place must be open and see the moss
		var eye := stand + Vector3(0, 1.6, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, eye.lerp(at, 1.15), 2)
		var hit := space.intersect_ray(q)
		var up := PhysicsRayQueryParameters3D.create(stand, stand + Vector3(0, 1.7, 0), 2)
		up.hit_back_faces = true
		# and the walk there must be clear: a person would go round, the bot cannot
		var clear := true
		var side := (stand - from).cross(Vector3.UP).normalized() * 0.45
		for off: Vector3 in [side, -side]:
			var path := PhysicsRayQueryParameters3D.create(Vector3(from.x, 0.7, from.z) + off, Vector3(stand.x, 0.7, stand.z) + off)
			path.exclude = [game.player.get_rid()]
			clear = clear and space.intersect_ray(path).is_empty()
		if clear and not hit.is_empty() and hit.position.distance_to(at) < 0.5 and space.intersect_ray(up).is_empty():
			return {"at": at, "stand": stand, "id": option[3]}
	return best

## With gloves: head for the nearest moss anywhere on him, up and over.
func high_spot() -> Dictionary:
	var best := {}
	var from: Vector3 = game.player.position
	var nearest := INF
	for label: String in game.hand.parts:
		if label == "head":
			continue
		var part: Dictionary = game.hand.parts[label]
		var held: Transform3D = part.node.global_transform
		for i in range(0, part.vertices.size(), 9):
			if not part.has[i] or skipped.has([label, i / 90]):
				continue
			var n: Vector3 = held.basis * part.normals[i]
			var at: Vector3 = held * part.vertices[i]
			if n.y < 0.5 or at.distance_squared_to(from) >= nearest:
				continue
			nearest = at.distance_squared_to(from)
			best = {"at": at, "stand": at, "id": [label, i / 90]}
	return best

func work() -> void:
	var spot := pick_spot()
	climbing_on_purpose = spot.is_empty() and game.owned.has("climb1")
	if climbing_on_purpose:
		spot = high_spot()
		climbs += 1
	if spot.is_empty():
		skipped.clear()
		print("NOTE no reachable spot at %.1f min, going back" % minutes())
		key(KEY_R, true)  # the game's own "back to the start"
		await step(3)
		key(KEY_R, false)
		await step(30)
		return
	var from_at: Vector3 = game.player.position
	var t0 := frames
	var ok: bool = await go(spot.stand, 2.5 if climbing_on_purpose else 0.6, 20.0 if climbing_on_purpose else 12.0)
	if OS.get_environment("WHY") != "" and frames < 18000:
		print("GO %s from %v to %v  %.1fs  ended %v" % [ok, from_at.round(), spot.stand.round(), (frames - t0) / 60.0, game.player.position.round()])
	if not ok:
		skipped[spot.id] = true
		return
	await aim(spot.at)
	# pick everything that can be seen from here, one look and click at a time
	var holds: bool = game.owned.has("quick1") or game.tool > 0
	var dry := 0
	var picks := 0
	while dry < 6 and picks < 90 and game.bag_room() >= 1.0:
		var at := visible_moss()
		if at == Vector3.INF:
			break
		if holds:
			mouse(true)
		await aim(at)
		await step(8)  # find the next tuft
		work_frames += 8
		var before: float = game.sack + game.magic
		if not holds:
			mouse(true)
			await step(3)
			mouse(false)
		await step(int(game.cleaning.wait_time() * 60.0) + 1)
		picks += 1
		dry = dry + 1 if game.sack + game.magic - before < 0.5 else 0
	mouse(false)
	if OS.get_environment("WHY") != "" and frames < 18000:
		print("PICKED %d, bag %d, total %d" % [picks, int(game.sack), game.magic])
	if picks < 3 or dry >= 6:
		skipped[spot.id] = true

## Moss within reach that the eye can see, nearest to where you are looking.
func visible_moss() -> Vector3:
	var camera: Camera3D = game.player.camera
	var eye := camera.global_position
	var reach: float = game.cleaning.spec().reach
	var look := -camera.global_basis.z
	var options: Array = []
	for part in game.hand.parts.values():
		var held: Transform3D = part.node.global_transform
		if part.name == "head" or not part.box.grow(reach).has_point(held.affine_inverse() * eye):
			continue
		for i in range(0, part.vertices.size(), 3):
			if not part.has[i]:
				continue
			var at: Vector3 = held * part.vertices[i]
			var n: Vector3 = held.basis * part.normals[i]
			if eye.distance_to(at) < reach - 0.3 and game.hand.reachable(at, n) and n.dot(eye - at) > 0.0:
				options.append([look.angle_to(at - eye), at])
	options.sort_custom(func(x, y): return x[0] < y[0])
	for option in options.slice(0, 25):
		var at: Vector3 = option[1]
		var hit: Dictionary = game.ray(eye, eye.lerp(at, 1.1))
		if not hit.is_empty() and hit.position.distance_to(at) < 0.5:
			return at
	return Vector3.INF

func buy_menu(id: String) -> void:
	var up := Upgrades.find(id)
	if not game.workshop_seen:
		await go(game.keeper.to_global(Vector3(0.3, 0, 2.3)), 1.0)
		await aim(game.bench + Vector3(0, 1.2, 0))
		key(KEY_E, true)
		await step(3)
		key(KEY_E, false)
	else:
		key(KEY_TAB, true)
		await step(3)
		key(KEY_TAB, false)
	await step(3)
	game.shop.show_category(Upgrades.group_of(id))
	if game.shop.counter.active:
		game.shop.counter.open_group(Upgrades.group_of(id))
		game.shop.counter.pick(id)
	await step(40)  # reading the card
	var button: Button = game.shop.counter.buy if game.shop.counter.active else game.shop.buttons.get(id)
	if button != null and not button.disabled:
		button.pressed.emit()
	await step(20)
	key(KEY_TAB, true)
	await step(3)
	key(KEY_TAB, false)
	await step(3)
	if game.owned.has(id):
		print("BOUGHT %-14s at %5.1f min   (%d magic left, %d%% restored)" % [id, minutes(), game.magic, int(game.hand.overall() * 100)])
		plan_at += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	limit = int(float(args[0] if args.size() > 0 else "30") * 3600.0)
	seed(1)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	root.add_child(game)
	await step(5)
	mouse(true)
	await step(3)
	mouse(false)
	var mark := 5.0
	while frames < limit and plan_at < PLAN.size():
		if game.can_buy(PLAN[plan_at]):
			await buy_menu(PLAN[plan_at])
		elif game.bag_room() < 1.0:
			if game.owned.has("portable"):
				key(KEY_C, true)
				await step(3)
				key(KEY_C, false)
			else:
				await go(game.nearest_cauldron(game.player.position), 3.0)
				key(KEY_E, true)
				await step(3)
				key(KEY_E, false)
				await step(100)
			deposits += 1
		else:
			await work()
		if minutes() >= mark:
			print("AT %4.1f min: %d magic earned, %d deposits, walking %d%% of the time" % [mark, game.magic, deposits, 100 * travel_frames / maxi(frames, 1)])
			mark += 5.0
	print("climbing trips %d, highest tool %d" % [climbs, game.tool])
	print("END %.1f min, %d of %d planned, %d magic earned, walking %d%%" % [minutes(), plan_at, PLAN.size(), game.magic, 100 * travel_frames / maxi(frames, 1)])
	quit()
