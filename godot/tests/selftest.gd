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

func _initialize() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await wait(20)
	var mound = game.mound
	var player = game.player
	check(mound.positions.size() > 1000, "moss coat has %d tufts" % mound.positions.size())

	# walk onto the mound
	player.position = Vector3(0, 0.1, 17.0 - 2.5)
	var walk := InputEventKey.new()
	walk.physical_keycode = KEY_W
	walk.pressed = true
	Input.parse_input_event(walk)
	await wait(90)
	walk = walk.duplicate()
	walk.pressed = false
	Input.parse_input_event(walk)
	await wait(20)
	check(player.position.y > 2.0, "walked up the mound to height %.1f" % player.position.y)

	player.camera.rotation.x = -0.8
	await wait(2)
	game.pull()
	check(game.sack == 1, "one pull takes one tuft (%d)" % game.sack)
	game.magic = 2000
	game.buy(0)
	await wait(20)
	game.pull()
	check(game.sack == 4, "grip takes three (%d)" % game.sack)
	game.buy(2)
	check(game.raking, "buying the rake equips it")
	await wait(20)
	game.rake()
	check(game.heap_size > 0, "rake builds a heap (%d)" % game.heap_size)

	var before: int = game.magic
	player.position = game.CAULDRON_AT + Vector3(0, 0.1, 2.5)
	await wait(3)
	check(game.sack == 0 and game.magic == before + 4, "the cauldron takes the sack")
	before = game.magic
	var carried: int = game.heap_size
	game._heap.position = game.CAULDRON_AT + Vector3(1, 0, 0)
	await wait(3)
	check(game.heap_size == 0 and game.magic == before + carried, "the cauldron takes the heap")
	quit(1 if failures else 0)
