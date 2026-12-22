extends SceneTree
## godot --headless --path godot -s res://tests/selftest.gd

var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func seconds(t: float) -> void:
	await create_timer(t).timeout

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func _initialize() -> void:
	var started := Time.get_ticks_msec()
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await wait(20)
	var giant = game.giant
	var player = game.player
	check(true, "built in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	check(giant.positions.size() > 8000, "the giant wears %d tufts" % giant.positions.size())

	# walk up a finger onto the palm
	player.position = Vector3(-31, 0.1, -8)
	player.rotation.y = PI
	key(KEY_W, true)
	await seconds(4.0)
	key(KEY_W, false)
	await wait(20)
	check(player.position.y > 2.0, "walked onto the hand, height %.1f at z %.0f" % [player.position.y, player.position.z])

	player.camera.rotation.x = -0.75
	await wait(2)
	game.pull()
	check(game.sack == 1, "bare hand takes one (%d)" % game.sack)
	game.magic = 100000
	game.upgrade()
	game.upgrade()
	await seconds(0.3)
	game.pull()
	check(game.sack == 5, "handfuls take four (%d)" % game.sack)
	game.upgrade()
	game.upgrade()
	check(game.raking(), "the wooden rake follows the armfuls")
	await wait(5)
	game.stroke()
	await seconds(1.0)
	check(game.heaps.size() == 1 and game.heaps[0].count > 5, "a stroke leaves a heap of %d" % (game.heaps[0].count if game.heaps.size() else 0))
	var gap: float = game.heaps[0].at.distance_to(player.global_position)
	check(gap < 2.6, "the heap ends at your feet (%.1f m)" % gap)

	var carried: int = game.heaps[0].count
	var before: int = game.magic
	game.heaps[0].at = game.Scenery.CAULDRONS[0] + Vector3(2, 0, 0)
	await wait(5)
	check(game.heaps.is_empty() and game.magic == before + carried, "a cauldron takes the heap")

	game.upgrade()
	game.upgrade()
	var left: int = giant.remaining
	await seconds(4.0)
	check(game.pixies.size() == 3 and giant.remaining < left, "pixies cleaned %d" % (left - giant.remaining))
	game.upgrade()
	game.upgrade()
	check(game.tool == 8, "the washer is last")
	left = giant.remaining
	for n in 10:
		game.wash()
		await seconds(0.12)
	check(left - giant.remaining > 40, "the washer blasted %d" % (left - giant.remaining))
	# aiming: look straight at tufts from a few steps away
	var tried := 0
	var good := 0
	for i in range(0, giant.positions.size(), 97):
		if not giant.here[i] or not giant.showing(i):
			continue
		var target: Vector3 = giant.centre_of(i)
		var eye: Vector3 = target + giant.normal(target.x, target.z) * 3.0 + Vector3(0.3, 0.8, -0.6)
		var direction: Vector3 = eye.direction_to(target)
		var got: int = giant.aimed(eye, direction, 8.0)
		tried += 1
		if got >= 0:
			var to: Vector3 = giant.centre_of(got) - eye
			if (to - direction * to.dot(direction)).length() < 0.5:
				good += 1
	check(good >= tried * 0.98, "what you aim at is what you get (%d of %d)" % [good, tried])

	# with an unlocked mouse, the cursor decides
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(100, 100)
	game._input(motion)
	check(game.aim_direction().angle_to(-player.camera.global_basis.z) > 0.2, "an unlocked mouse aims where the cursor is")

	# the wizard turns a hand
	var list: Array = game.turnable()
	check(list.size() == 7, "seven parts can be turned")
	var hand: int = list[0]
	var arm_cost: int = game.turn_cost(list[1])
	check(game.turn_cost(list[6]) > arm_cost and arm_cost > game.turn_cost(hand), "bigger parts need more power")
	game.power = 100000
	game.ask(0)
	check(game.turning < 0, "a mossy hand will not turn")
	for i in giant.positions.size():
		if giant.part_of[i] == hand and giant.coat_of[i] == 0:
			giant.remove(i)
	game.ask(0)
	check(game.turning == hand, "a clean hand starts to turn")
	await seconds(5.6)
	var side: Array = giant.side_count(hand)
	check(giant.parts[hand].turned and side[0] == side[1] and side[1] > 100, "it shows a fresh coat of %d" % side[0])
	for p in list:
		if not giant.parts[p].turned:
			giant.finish_roll(p)
	for i in giant.positions.size():
		if giant.showing(i):
			giant.remove(i)
	check(game.ready_to_wake(), "then he can be woken")
	game.ask(7)
	check(game.awake, "he wakes")
	quit(1 if failures else 0)
