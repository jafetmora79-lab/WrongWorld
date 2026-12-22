extends SceneTree
## Input-driven test of the giant's hand slice:
##   godot --headless --path godot -s res://tests/slice_test.gd

var game: Node
var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _initialize() -> void:
	run()

func start() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://slice_test.json"
	root.add_child(game)
	await wait(5)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: int) -> void:
	key(code, true)
	await wait(3)
	key(code, false)
	await wait(3)

func mouse(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func face(to: Vector3) -> void:
	var from: Vector3 = game.player.global_position
	game.player.rotation.y = atan2(-(to.x - from.x), -(to.z - from.z))

## Stand where the player would, look at a mossy spot and return it.
func find_target(reach: float) -> Vector3:
	var part: Dictionary = game.hand.parts[0]
	var space: Transform3D = part.node.global_transform
	for i in range(0, part.vertices.size(), 7):
		var at: Vector3 = space * part.vertices[i]
		var n: Vector3 = space.basis * part.normals[i]
		if not part.has[i] or at.y < 0.8 or at.y > 3.5 or n.y < -0.1:
			continue
		var out := Vector3(n.x, 0, n.z).normalized()
		var stand := at + out * 2.5
		stand.y = 0.1
		if game.hand.height(stand.x, stand.z) > 0.5:
			continue
		game.player.position = stand
		game.player.velocity = Vector3.ZERO
		face(at)
		await wait(8)
		var eye: Vector3 = game.player.camera.global_position
		if eye.distance_to(at) > reach:
			continue
		game.player.camera.look_at(at)
		var hit: Dictionary = game.look_at_point(reach)
		if not hit.is_empty() and hit.position.distance_to(at) < 0.6:
			return at
	return Vector3.INF

func moss_count() -> int:
	return game.hand.parts[0].has.count(1)

func run() -> void:
	await start()
	var hand = game.hand
	# the middle of the screen, in window pixels, which is what real mouse events carry
	var centre: Vector2 = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
	check(hand.clean_share(0) == 0.0 and hand.clean_share(1) == 0.0, "he starts fully covered (%d m2 palm, %d m2 back)" % [hand.total[0], hand.total[1]])

	var before: Vector3 = game.player.position
	key(KEY_W, true)
	await wait(60)
	key(KEY_W, false)
	await wait(10)
	check(before.distance_to(game.player.position) > 4.0, "holding W walks (%.1f m in a second)" % before.distance_to(game.player.position))

	var target: Vector3 = await find_target(5.0)
	check(target != Vector3.INF, "moss can be reached from the ground")
	var mossy := moss_count()
	mouse(true, centre)   # the first click only asks for the mouse
	await wait(3)
	mouse(false, centre)
	await wait(3)
	mouse(true, centre)
	await wait(3)
	mouse(false, centre)
	await wait(30)
	check(game.sack > 0.0 and moss_count() < mossy, "a click pulls moss off (%d carried)" % game.sack)

	game.player.position = game.CAULDRONS[0] + Vector3(2.0, 0.1, 0)
	await wait(10)
	check(game.magic > 0 and game.power == game.magic, "the cauldron turns it into magic and power (%d)" % game.magic)

	game.magic = 40
	game.player.position = game.BENCH + Vector3(0, 0.1, -2.2)
	await wait(5)
	await tap(KEY_E)
	check(game.tool == 1 and game.magic == 10, "E at the bench buys the first upgrade")

	target = await find_target(5.0)
	mossy = moss_count()
	mouse(true, centre)
	await wait(90)
	mouse(false, centre)
	check(mossy - moss_count() > 8, "holding the button keeps pulling (%d points)" % (mossy - moss_count()))

	game.sack = 0.0
	game.player.position = game.RAMP_FOOT + Vector3(2.0, 0.1, 0)
	game.player.velocity = Vector3.ZERO
	game.player.camera.rotation = Vector3(-0.5, 0, 0)
	face(game.RAMP_HEAD)
	var top := 0.0
	key(KEY_W, true)
	for i in 260:
		await physics_frame
		top = maxf(top, game.player.position.y)
	key(KEY_W, false)
	await wait(40)
	check(top > 7.0, "you can walk up the scaffold (%.1f m high)" % top)
	check(game.player.position.y > 1.5, "and end up standing on his hand (at %v)" % game.player.position.round())

	game.magic = 2000
	await tap(KEY_F)
	await tap(KEY_F)
	check(game.tool == 3, "F buys the gloves and the wooden rake")
	mossy = moss_count()
	var strokes := 0
	for turn in 8:
		game.player.rotation.y += PI / 4.0
		await wait(2)
		mouse(true, centre)
		await wait(3)
		mouse(false, centre)
		await wait(60)
		strokes += 1
	var piled := 0.0
	for pile in game.piles:
		piled += pile.count
	check(mossy - moss_count() > 20 and piled > 5.0, "the rake drags moss into piles (%d points, %d in piles)" % [mossy - moss_count(), piled])

	# the ground side cannot be worked
	var under: Array = []
	var space0: Transform3D = hand.parts[0].node.global_transform
	for i in hand.parts[0].vertices.size():
		if hand.parts[0].has[i] and (space0.basis * hand.parts[0].normals[i]).y < -0.6:
			under.append(i)
	for x in range(36, 62, 3):
		for z in range(-22, 3, 3):
			hand.scrape(Vector3(x, 0.5, z), 2.5, Vector3.DOWN)
	check(under.size() > 100 and under.all(func(i): return hand.parts[0].has[i] == 1), "moss facing the ground stays for later (%d points)" % under.size())

	# clear enough of the palm the quick way, then ask for the turn with real keys
	for x in range(34, 62):
		for z in range(-24, 5):
			for y in range(14, -1, -2):
				if hand.clean_share(0) < 0.75:
					hand.scrape(Vector3(x, y, z), 1.5, Vector3.UP)
	check(hand.clean_share(0) >= 0.7, "the palm can be 70%% cleaned (%d%%)" % (hand.clean_share(0) * 100))
	game.power = 100
	game.player.position = game.scenery.wizard_home + Vector3(0, 0.1, -2.0)
	await wait(5)
	await tap(KEY_E)
	check(not game.turning, "too little power: he does not move")
	game.power = 700
	var kept := moss_count()
	var expected: int = game.power - game.TURN_COST
	for pile in game.piles:
		if pile.at.y > 0.5:
			expected += int(pile.count)
	await tap(KEY_E)
	check(game.turning and game.power == expected, "the wizard starts the turn, takes 600 power and saves the piles (%d)" % game.power)
	await wait(int(game.TURN_SECONDS * 60) + 30)
	check(not game.turning and hand.settled_side() == 1, "the hand has turned over")
	check(moss_count() == kept, "no moss was gained or lost by turning")
	var lowest := INF
	var space: Transform3D = hand.parts[0].node.global_transform
	for v in hand.parts[0].vertices:
		lowest = minf(lowest, (space * v).y)
	check(lowest > -2.5, "the turned hand does not sink into the ground (%.1f)" % lowest)
	target = await find_target(5.0)
	check(target != Vector3.INF, "the fresh side can be reached")

	# saving
	game.autosave = true
	check(game.save_game(), "the game saves")
	var shares := [hand.clean_share(0), hand.clean_share(1)]
	var had := [game.tool, game.magic, game.power]
	game.free()
	await wait(3)
	await start()
	game.autosave = true
	check(game.load_game(), "the save loads")
	hand = game.hand
	check(absf(hand.clean_share(0) - shares[0]) < 0.001 and absf(hand.clean_share(1) - shares[1]) < 0.001, "cleaning on both sides survives loading")
	check([game.tool, game.magic, game.power] == had and hand.settled_side() == 1, "tool, money and pose survive loading")
	game.autosave = false

	# asking again is free, so nothing is ever out of reach
	game.power = 0
	game.player.position = game.scenery.wizard_home + Vector3(0, 0.1, -2.0)
	await wait(5)
	await tap(KEY_E)
	check(game.turning, "turning back is free")
	await wait(int(game.TURN_SECONDS * 60) + 30)

	# finishing: the last scraps fall off by themselves
	for side in 2:
		hand.pose(float(side))
		game.turns = side
		await wait(3)
		# clean each spot from its own front, as a player facing it would
		var part: Dictionary = hand.parts[0]
		var held: Transform3D = part.node.global_transform
		for i in part.vertices.size():
			if part.has[i] and part.side[i] == side and not game.finished[side]:
				hand.scrape(held * part.vertices[i], 0.7, held.basis * part.normals[i])
			if i % 500 == 0 and hand.clean_share(side) >= game.DONE_CLEAN:
				break
		await wait(5)
		check(game.finished[side], "side %d can be finished (%d%%)" % [side, hand.clean_share(side) * 100])

	DirAccess.remove_absolute("user://slice_test.json")
	DirAccess.remove_absolute("user://slice_test.json.bak")
	print("RESULT %d failures" % failures)
	quit(failures)
