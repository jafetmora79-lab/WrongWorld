extends SceneTree
## Input-driven test of the whole game:
##   godot --headless --path godot -s res://tests/game_test.gd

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
	game.save_path = "user://game_test.json"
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
	var part: Dictionary = game.hand.parts.hand_r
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
	return game.hand.parts.hand_r.has.count(1)

func all_moss() -> int:
	var n := 0
	for part in game.hand.parts.values():
		n += part.has.count(1)
	return n

## Cleans an area's side the quick way: each spot from its own front.
func clean(a: int, side: int, share: float) -> void:
	for label in game.hand.AREAS[a].parts:
		var part: Dictionary = game.hand.parts[label]
		var held: Transform3D = part.node.global_transform
		for i in part.vertices.size():
			if i % 200 == 0 and game.hand.clean_share(a, side) >= share:
				return
			if part.has[i] and part.side[i] == side:
				game.hand.scrape(held * part.vertices[i], 1.2, held.basis * part.normals[i])

func ask_wizard_with_key() -> void:
	game.player.position = game.scenery.wizard_home + Vector3(0, 0.1, -2.0)
	game.player.velocity = Vector3.ZERO
	await wait(5)
	await tap(KEY_E)

## So that two tools can be compared on the same moss.
func snapshot() -> Array:
	var moss := {}
	for label in game.hand.parts:
		moss[label] = game.hand.parts[label].has.duplicate()
	return [moss, game.hand.left.duplicate(true)]

func restore(state: Array) -> void:
	for label in game.hand.parts:
		game.hand.parts[label].has = state[0][label].duplicate()
	game.hand.left = state[1].duplicate(true)

func no_pixies() -> void:
	for pixie in game._pixies:
		pixie.node.free()
	game._pixies.clear()

## Look from `eye` at the first spot of an area that can be seen, using tool `n`.
func use_tool(n: int, a: int, hold_frames: int) -> int:
	game.tool = n
	game.sack = 0.0
	game._show_tool()
	no_pixies()
	var part: Dictionary = game.hand.parts[game.hand.AREAS[a].parts[0]]
	var held: Transform3D = part.node.global_transform
	for i in range(0, part.vertices.size(), 11):
		var at: Vector3 = held * part.vertices[i]
		var nn: Vector3 = held.basis * part.normals[i]
		if not part.has[i] or nn.y < 0.6:
			continue
		var stand := at + Vector3(nn.x, 0, nn.z) * 3.0 + Vector3(2.5, 1.5, 0)
		game.player.position = stand
		game.player.velocity = Vector3.ZERO
		game.player.frozen = true
		await wait(2)
		face(at)
		game.player.camera.look_at(at)
		var hit: Dictionary = game.look_at_point(20.0)
		if hit.is_empty() or hit.position.distance_to(at) > 1.0:
			continue
		var before := all_moss()
		var centre: Vector2 = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
		game._tried_capture = true
		mouse(true, centre)
		await wait(hold_frames)
		mouse(false, centre)
		await wait(10)
		game.player.frozen = false
		return before - all_moss()
	game.player.frozen = false
	return -1

func run() -> void:
	await start()
	var hand = game.hand
	# the middle of the screen, in window pixels, which is what real mouse events carry
	var centre: Vector2 = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
	var spent := 0
	for tool_ in game.TOOLS:
		spent += tool_.price
	var moss := 0.0
	var turning_power := 0
	for a in hand.AREAS.size():
		moss += (hand.total[a][0] + hand.total[a][1]) * 4.0
		if hand.can_turn(a):
			turning_power += game.turn_cost(a)
	check(spent < moss * 0.7, "all tools cost %d of %d moss: it can never soft-lock" % [spent, moss])
	check(turning_power < moss * 0.3, "all turns need %d power" % turning_power)
	for a in hand.AREAS.size():
		if hand.can_turn(a):
			check(game.turn_cost(a) < hand.total[a][0] * 4.0 * game.FIRST_TURN_CLEAN, "%s: cleaning enough to turn also pays for it" % hand.AREAS[a].name)
	check(hand.overall() == 0.0, "he starts fully covered")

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
	var part: Dictionary = hand.parts.hand_r
	var space0: Transform3D = part.node.global_transform
	for i in part.vertices.size():
		if part.has[i] and (space0.basis * part.normals[i]).y < -0.6:
			under.append(i)
	for x in range(36, 62, 3):
		for z in range(-22, 3, 3):
			hand.scrape(Vector3(x, 0.5, z), 2.5, Vector3.DOWN)
	check(under.size() > 100 and under.all(func(i): return part.has[i] == 1), "moss facing the ground stays for later (%d points)" % under.size())

	# the head waits for the end
	var head_before: int = hand.parts.head.has.count(1)
	for y in range(10, 36, 4):
		game.scrape(Vector3(0, y, 55), 12.0, Vector3.UP)
	check(hand.parts.head.has.count(1) == head_before, "his head cannot be cleaned yet")

	# turning with the wizard
	clean(0, 0, 0.75)
	check(hand.clean_share(0, 0) >= 0.7, "the palm can be 70%% cleaned (%d%%)" % (hand.clean_share(0, 0) * 100))
	game.power = 0
	for pile in game.piles:
		pile.node.queue_free()
	game.piles.clear()
	await ask_wizard_with_key()
	check(game.turning < 0, "too little power: he does not move")
	game.power = 5000
	var kept := moss_count()
	var cost: int = game.turn_cost(0)
	await ask_wizard_with_key()
	check(game.turning == 0 and game.power == 5000 - cost, "the wizard starts the turn and takes %d power" % cost)
	await wait(int(game.TURN_SECONDS * 60) + 30)
	check(game.turning < 0 and hand.settled_side(0) == 1, "the hand has turned over")
	check(moss_count() == kept, "no moss was gained or lost by turning")
	var lowest := INF
	var space: Transform3D = part.node.global_transform
	for v in part.vertices:
		lowest = minf(lowest, (space * v).y)
	check(lowest > -2.0, "the turned hand does not sink into the ground (%.1f)" % lowest)
	target = await find_target(5.0)
	check(target != Vector3.INF, "the fresh side can be reached")

	# the other limbs turn too, and only the moving part moves
	for a in [1, 2, 3, 4, 5]:
		var label: String = hand.AREAS[a].turns
		var moving: Dictionary = hand.parts[label]
		var was: Transform3D = moving.node.global_transform
		var chest: Transform3D = hand.parts.torso.node.global_transform
		var count := all_moss()
		game.power = 10000
		game.turn(a)
		await wait(int(game.TURN_SECONDS * 60) + 30)
		var now: Transform3D = moving.node.global_transform
		var low_was := INF
		var low_now := INF
		for v in moving.vertices:
			low_was = minf(low_was, (was * v).y)
			low_now = minf(low_now, (now * v).y)
		check(hand.settled_side(a) == 1 and not now.is_equal_approx(was) and hand.parts.torso.node.global_transform == chest
			and low_now > low_was - 1.0 and all_moss() == count, "%s turns cleanly (lowest %.1f -> %.1f)" % [hand.AREAS[a].name, low_was, low_now])

	# long aims must not pass through him
	var from := Vector3(30.24, 16.04, 11.56)
	var toward := from.direction_to(Vector3(29.84, 12.89, 10.58))
	var near: Dictionary = game.ray(from, from + toward * 10.0)
	var far: Dictionary = game.ray(from, from + toward * 60.0)
	check(not near.is_empty() and not far.is_empty() and near.position.distance_to(far.position) < 0.1, "a long aim hits the same stone as a short one")

	# every late tool cleans, with real mouse input
	var names := {6: "vacuum", 7: "collector", 10: "rune washer", 11: "wide washer", 12: "storm staff", 13: "ancient staff"}
	var got := {}
	for n in names:
		var money: int = game.magic
		var state := snapshot()
		got[n] = await use_tool(n, 6, 45)
		restore(state)
		check(got[n] > 0, "%s cleans the chest (%d points)" % [names[n], got[n]])
		if n >= 7:
			check(game.magic > money, "%s sends the moss straight to the cauldrons" % names[n])
	check(got[11] > got[10] and got[13] > got[12], "each wider tool clears more than the one before")
	var money: int = game.magic
	game.tool = 5
	game._show_tool()
	game.player.position = Vector3(0, 30, 10)
	await wait(90)
	var before_rake := all_moss()
	game.stroke()
	await wait(70)
	check(all_moss() < before_rake and game.magic > money and game.piles.is_empty(), "the enchanted rake needs no piles")

	# pixies help on their own
	no_pixies()
	game.tool = 9
	game._show_tool()
	game.player.position = Vector3(0, 30, 10)
	var before_pixies := all_moss()
	await wait(300)
	check(game._pixies.size() >= 9 and all_moss() < before_pixies, "nine pixies clean on their own (%d points in 5 s)" % (before_pixies - all_moss()))
	no_pixies()
	game.tool = 1
	game._show_tool()

	# saving
	game.autosave = true
	check(game.save_game(), "the game saves")
	var shares := []
	for a in hand.AREAS.size():
		shares.append(hand.area_share(a))
	var had := [game.tool, game.magic, game.power, hand.turns.duplicate()]
	game.free()
	await wait(3)
	await start()
	game.autosave = true
	check(game.load_game(), "the save loads")
	hand = game.hand
	check(range(8).all(func(a): return absf(hand.area_share(a) - shares[a]) < 0.001), "cleaning in every area survives loading")
	check([game.tool, game.magic, game.power, hand.turns] == had, "tool, money and poses survive loading")
	var broken := FileAccess.open("user://game_test.json", FileAccess.WRITE)
	broken.store_string("{not json")
	broken.close()
	DirAccess.remove_absolute("user://game_test.json.bak")
	game.free()
	await wait(3)
	await start()
	game.autosave = true
	check(not game.load_game() and not game.autosave and FileAccess.get_file_as_string("user://game_test.json") == "{not json",
		"an unreadable save is left alone, not overwritten")
	hand = game.hand

	# the whole journey to the end
	for a in hand.AREAS.size():
		if a == hand.HEAD:
			check(game.head_open(), "with everything else restored, the head opens")
		for side in (2 if hand.can_turn(a) else 1):
			if side == 1:
				game.power = 100000
				game.turn(a)
				await wait(int(game.TURN_SECONDS * 60) + 30)
			clean(a, side, game.DONE_CLEAN)
			await wait(5)
		check(game.done(a), "%s can be finished" % hand.AREAS[a].name)
	check(game.rewards == 5 and game.player.glide and game.player.jump > 8.0, "all five movement rewards arrive")
	check(hand.overall() > 0.999 and game.ready_to_wake(), "he is completely clean")

	# rewards in use
	game.player.frozen = false
	game.player.position = game.CAULDRONS[0] + Vector3(2, 0.2, 0)
	await wait(10)
	await tap(KEY_3)
	check(game.player.position.distance_to(game.CAULDRONS[4]) < 4.0, "rune travel crosses the valley")
	game.player.position = Vector3(0, 0.2, -95)
	game.player.velocity = Vector3.ZERO
	face(Vector3(14, 8, -70))
	game.player.camera.look_at(Vector3(14, 6, -73))
	await wait(3)
	await tap(KEY_Q)
	var high := 0.0
	for i in 90:
		await physics_frame
		high = maxf(high, game.player.position.y)
	check(high > 4.0, "the grappling rune pulls you up onto him (%.1f m)" % high)

	await ask_wizard_with_key()
	check(game.awake and game._ending != null, "the wizard wakes him")
	await wait(16 * 60)
	check(game._end_panel.visible, "the ending is shown")
	await tap(KEY_E)
	check(game._ending == null and not game.player.frozen, "then you can walk the restored world")

	DirAccess.remove_absolute("user://game_test.json")
	DirAccess.remove_absolute("user://game_test.json.bak")
	print("RESULT %d failures" % failures)
	quit(failures)
