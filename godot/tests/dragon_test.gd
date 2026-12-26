extends SceneTree
## The dragon and the waking: that it plays through, that his hand really is
## between the fire and the people, that everything is put back, and that a game
## closed half way through still has it to come.
##   godot --headless --path godot --fixed-fps 20 -s res://tests/dragon_test.gd

const SAVE := "user://dragon_test.json"
const Rescue := preload("res://slice/rescue.gd")

var game: Node
var failures := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	failures += int(not ok)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func start() -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	await wait(2)

func press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await wait(2)

func palm(side: String) -> Vector3:
	var hand: Dictionary = game.hand.parts["hand_" + side]
	var sum := Vector3.ZERO
	for v: Vector3 in hand.vertices:
		sum += v / hand.vertices.size()
	return hand.node.global_transform * sum

func run() -> void:
	for end in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + end):
			DirAccess.remove_absolute(SAVE + end)
	await start()
	game.magic = 321
	game._add_villagers(24)
	game.raid.begin()
	await wait(4)
	game.hand.turns[6] = 1
	game.hand.sit(1.0)
	var rest_r: Transform3D = game.hand._upper.arm_r.transform
	var rest_l: Transform3D = game.hand._upper.arm_l.transform
	game.save_game()
	game.wake()
	var film: Node = game.rescue
	check(game.awake and film != null and game.player.frozen and game._ending.current, "the words are said, and the dragon comes")
	check(game.music.wanted() == "dragon" and game.raid.flock.is_empty(), "with its own music, and no gargoyles in the way")
	check(not game.save_game() and not game.read_save(SAVE).lands["1"].awake, "until it is over he is not saved as awake")
	var seen := {}
	var fine := true
	var steepest := 0.0
	var white := 0.0
	var nearest_hit := INF
	while game.rescue != null and film.time < film.LENGTH - 0.3:
		await process_frame
		if game.rescue == null:
			break
		var t: float = film.time
		seen[int(t)] = true
		fine = fine and film.dragon.global_transform.is_finite() and game._ending.global_transform.is_finite() and game.hand._upper.arm_r.transform.is_finite() and game.hand._upper.arm_l.transform.is_finite()
		steepest = maxf(steepest, absf(film._white.color.a - white))
		white = film._white.color.a
		if t > 15.0 and not seen.has("fire"):
			seen.fire = true
			check(film._roofs.all(func(r): return r.flames.emitting), "four roofs burn")
			check(game._villagers.all(func(v): return v.mood == "cower"), "the people cower")
			check(not game._eyes[0].visible, "and he sleeps")
		if t > 19.0 and not seen.has("open"):
			seen.open = true
			check(game._eyes[0].visible and game._eyes[0].scale.z > 0.8, "his eyes open")
		if t > 22.5 and not seen.has("guard"):
			seen.guard = true
			var from: Vector3 = film.dragon.mouth().origin
			var to: Vector3 = film.CROWD + Vector3(0, 1.5, 0)
			var hand_at := palm("r")
			var off := hand_at.distance_to(Geometry3D.get_closest_point_to_segment(hand_at, from, to))
			check(off < 7.0 and hand_at.distance_to(film.SHIELD) < 3.0, "his hand is between the fire and the people (%.1f m off the line)" % off)
			check(film._fire.emitting and film._wash.emitting, "and the flames break on it")
		if t > 31.0 and t < 33.0:
			nearest_hit = minf(nearest_hit, palm("l").distance_to(film.dragon.global_position))
		if t > 42.0 and not seen.has("out"):
			seen.out = true
			check(film._roofs.all(func(r): return not r.flames.emitting) and not film.dragon.visible, "the dragon is gone and the fires are blown out")
			check(game._villagers.all(func(v): return v.mood == "cheer"), "and everyone cheers")
	check(seen.size() > 50 and fine, "every second of it plays (%d)" % seen.size())
	check(nearest_hit < 9.0, "his other hand does hit it (%.1f m from its middle)" % nearest_hit)
	check(steepest < 0.6 and white == 0.0, "one swell of light, at the blow")
	await wait(20)
	check(game.rescue == null and game._ending != null and game.music.wanted() == "title", "then the waking goes on")
	check(game.hand._upper.arm_r.transform.is_equal_approx(rest_r) and game.hand._upper.arm_l.transform.is_equal_approx(rest_l), "his arms are back where they rest")
	check(game.day.held < 0.0 and game.day.night < 0.1, "in the morning")
	await wait(150)
	check(game._end_panel.visible, "and the last words are shown")
	await wait(20)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	e.pressed = true
	Input.parse_input_event(e)
	await wait(180)                              # the view glides back to your own eyes
	check(game._ending == null and not game.player.frozen and game.player.camera.current, "E, and the valley is yours")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	game.save_game()
	check(game.magic >= 321 and game.read_save(SAVE).lands["1"].awake, "nothing is lost and he is awake for good")

	await start()
	check(game.awake and game._eyes.size() == 2 and game._eyes[0].visible and game.rescue == null, "next time you play he is still awake, eyes open")

	# closed in the middle of it
	game.awake = false
	game.save_game()
	game.wake()
	await wait(30)
	await start()
	check(not game.awake and game.rescue == null, "closed half way: it is still to come")
	game.wake()
	await wait(5)
	await press(KEY_SPACE)
	check(game.rescue == null and game._ending != null and game.awake, "Space skips it")
	check(game.read_save(SAVE).lands["1"].awake, "and he is awake all the same")
	check(game.hand._lean == 0.0 and game.hand._reach.is_empty(), "sitting as he should")

	# the test build's key
	await start()
	game.awake = false
	game.save_game()
	var before := FileAccess.get_file_as_string(SAVE)
	var demo: Node = load("res://slice/demo.gd").new()
	demo.game = game
	demo.dragon()
	await wait(5)
	game.rescue.finish()
	game.save_game()
	check(game.replay and JSON.parse_string(FileAccess.get_file_as_string(SAVE)).lands["1"].awake == false and before.length() > 0, "the test key shows it and keeps nothing")
	demo.free()

	# the other guardian wakes without it
	game.queue_free()
	await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.guardian = 2
	game.save_path = "user://none.json"
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.guardian = 2
	game.wake()
	check(game.rescue == null and game._ending != null, "the Mountain Guardian wakes in peace")
	print("RESULT %d failures" % failures)
	game.queue_free()
	await wait(2)
	quit(mini(failures, 1))
