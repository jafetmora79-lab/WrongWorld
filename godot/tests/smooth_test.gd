extends SceneTree
## Looking around, walking and the pace of the pictures. Run with --fixed-fps 144:
## a fast screen is where uneven steps show.

const SAVE := "user://smooth_test.json"
var game: Node
var failures := 0

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1

func wait(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	run()

func look(far: float) -> float:
	var was: float = game.player.rotation.y
	var e := InputEventMouseMotion.new()
	e.position = Vector2(640, 360)
	e.relative = Vector2(far, 0)
	e.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(e, true)
	return absf(game.player.rotation.y - was) / 0.0025

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = SAVE
	root.add_child(game)
	await wait(5)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	await wait(30)

	# the mouse
	check(absf(look(20.0) - 20.0) < 0.1, "a small movement turns you")
	OS.delay_msec(100)
	check(absf(look(600.0) - 600.0) < 0.1, "at ten pictures a second a quick one counts in full")
	OS.delay_msec(20)
	check(look(5000.0) == 0.0, "a leap no hand could make does not")
	game._tried_capture = true
	game._ask_time = 0.0
	await wait(200)
	check(game.player.free_look, "if the browser keeps the mouse, moving it still looks around")
	var facing: float = game.player.rotation.y
	game._cursor = Vector2(1278, 360)
	game._mouse_here = true
	await wait(72)
	check(facing - game.player.rotation.y > 0.4, "at the edge of the window you keep turning")
	game._mouse_here = false
	facing = game.player.rotation.y
	await wait(30)
	check(facing == game.player.rotation.y, "but not when the arrow has left it")
	game._ask_time = -1.0
	game.took_mouse()
	await wait(200)
	check(game.player.free_look, "Play and Resume are covered as well")
	game._tried_capture = false
	await wait(2)
	check(not game.player.free_look, "and no longer than needed")

	# walking on a fast screen
	game.player.global_position = Vector3(75, 0.2, 20)
	game.player.rotation.y = 0.0
	await wait(60)
	key(KEY_W, true)
	await wait(100)
	var steps := []
	var was: Vector3 = game.player.camera.global_position
	for i in 100:
		await process_frame
		await game.pace.get_tree().create_timer(0.0).timeout      # after everyone has moved
		var now: Vector3 = game.player.camera.global_position
		steps.append(Vector2(now.x - was.x, now.z - was.z).length())
		was = now
	key(KEY_W, false)
	steps.sort()
	check(steps[5] > steps[50] * 0.8 and steps[94] < steps[50] * 1.2, "every picture moves you as far as the last (%.3f to %.3f m)" % [steps[5], steps[94]])
	game.player.global_position += Vector3(20, 0, 0)
	await wait(1)
	check(game.player.camera.global_position.distance_to(game.player.global_position) < 1.8, "a leap to another place takes your eyes along at once")

	# the pace
	var pace: Node = game.pace
	pace.set_process(false)
	var feed := func(ms: float, seconds: float) -> void:
		for i in int(seconds * 1000.0 / ms):
			pace.note(ms)
	feed.call(16.7, 10.0)
	check(pace.step == 0, "at sixty nothing changes")
	feed.call(30.0, 3.0)
	check(pace.step > 0 and root.scaling_3d_scale < 0.95, "when it is slow the picture gives a little (%.2f)" % root.scaling_3d_scale)
	var there: int = pace.step
	feed.call(16.7, 60.0)
	check(pace.step < there, "and comes back when there is time to spare")
	feed.call(30.0, 60.0)
	check(pace.step == 0, "if drawing less does not help, the picture is left alone")
	game.Settings.now.steady = false
	pace._rest = 0.0
	feed.call(40.0, 5.0)
	check(pace.step == 0, "unless you turn it off")
	game.Settings.now.steady = true

	# what a picture costs in sums, on this machine
	game.set_process(false)
	var from := Time.get_ticks_usec()
	for i in 100:
		game._process(0.016)
	var each := (Time.get_ticks_usec() - from) / 100000.0
	check(each < 1.5, "the game thinks for %.2f ms a picture" % each)
	from = Time.get_ticks_usec()
	var first: Dictionary = game.hand.save_state()
	var slow := (Time.get_ticks_usec() - from) / 1000.0
	from = Time.get_ticks_usec()
	var second: Dictionary = game.hand.save_state()
	check(first == second and (Time.get_ticks_usec() - from) / 1000.0 < 1.0, "an unchanged giant is not packed twice (%.1f ms the first time)" % slow)
	var part: Dictionary = game.hand.parts.hand_r
	game.hand._clear(part, part.has.find(1))
	check(game.hand.save_state().hand_r != first.hand_r, "but every point you clean is saved")
	print("RESULT %d failures" % failures)
	quit(mini(failures, 1))
