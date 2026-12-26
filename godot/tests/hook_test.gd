extends SceneTree
## The grappling hook: whirl, throw, bite, haul, home again; misses, letting go, looks.

var game: Node
var failures := 0

func _init() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failures += 0 if ok else 1

func wait(n: int) -> void:
	for i in n:
		await process_frame

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func place(from: Vector3, at: Vector3) -> void:
	game.player.let_go()
	game.player.velocity = Vector3.ZERO
	game.player.global_position = from
	var to := at - (from + Vector3(0, 1.65, 0))
	game.player.rotation.y = atan2(-to.x, -to.z)
	game.player.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(4)

## Goes on until it is back in your hands; returns the states it went through.
func follow(most := 400) -> Array:
	var seen: Array = []
	for n in most:
		await process_frame
		if seen.is_empty() or seen[-1] != game.hook.state:
			seen.append(game.hook.state)
		if game.hook.state == game.hook.IDLE:
			break
	return seen

func run() -> void:
	seed(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://hook_test.json"
	root.add_child(game)
	await wait(4)
	game.tutorial.skip()
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	game.surprise.on = false
	await wait(4)
	var hook: Node3D = game.hook
	var you: CharacterBody3D = game.player
	var from := Vector3(0, 0.2, -98)
	var at := Vector3(14, 8, -72)

	await place(from, at)
	game.grapple()
	check(not hook.busy(), "without one nothing happens")
	game.owned["climb1"] = true
	game.owned["grapple"] = true
	game.owned["brush"] = true
	game.tool = 4
	game.refresh()
	await wait(4)

	# ---- a tap ----
	key(KEY_Q, true)
	await wait(2)
	key(KEY_Q, false)
	check(hook.state == hook.SPIN and hook.visible, "Q: it is whirled round")
	await wait(20)
	var moss: float = game.hand.overall()
	check(game.cleaning.held.position.y < -0.5, "the tool goes down")
	check(you.global_position.distance_to(from) < 0.6, "you stay where you are until it holds")
	var target: Vector3 = game.look_at_point(60.0).position
	var high := 0.0
	var fastest := 0.0
	var worst := 0.0                             # the rope must always end at the hook
	var states: Array = [hook.SPIN]
	var began := 0
	var bend := 0.0
	var last_hand: Vector3 = hook._hands[1].at
	for n in 400:
		await process_frame
		if states[-1] != hook.state:
			states.append(hook.state)
			if hook.state == hook.HAUL:
				began = n
		if hook.state == hook.IDLE:
			break
		high = maxf(high, you.global_position.y)
		fastest = maxf(fastest, you.velocity.length() if hook.state == hook.HAUL else 0.0)
		var end: Vector3 = hook._ropes[1].material_override.get_shader_parameter("to")
		worst = maxf(worst, end.distance_to(hook._hook.global_position) / hook._hook.scale.x)
		bend = maxf(bend, last_hand.distance_to(hook._hands[1].at))
		last_hand = hook._hands[1].at
		if hook.state == hook.BITE and hook._time > 0.1:
			check(hook._hook.global_position.distance_to(target) < 1.6, "it bites where you aimed") if began == 0 else null
			began = -1
	check(states == [hook.SPIN, hook.THROW, hook.FLY, hook.BITE, hook.HAUL, hook.BACK, hook.AWAY, hook.IDLE], "whirl, throw, flight, bite, haul, home, away %s" % [states])
	check(high > 4.0 and you.global_position.distance_to(target) < 3.5, "you end up there (%.1f m from it, %.1f m up)" % [you.global_position.distance_to(target), high])
	check(fastest > 18.0 and fastest < 40.0, "faster and faster (%.0f m a second)" % fastest)
	check(worst < 0.2, "the rope is tied to it all the while")
	check(bend < 0.22, "no hand ever jumps (%.2f m at most)" % bend)
	check(is_equal_approx(you.camera.fov, float(game.Settings.value("view"))), "the picture is as it was")
	check(game.cleaning.arms.busy_with == null and is_zero_approx(game.cleaning.held.position.y), "and the tool is back in your hands")
	check(is_equal_approx(moss, game.hand.overall()), "it takes no moss")
	check(you.state == you.CLIMB or you.is_on_floor(), "the boots hold on (%d)" % you.state)

	# ---- wherever you throw it, you arrive and hold on ----
	for spot: Array in [[Vector3(30, 0.2, -60), Vector3(13, 9, -40)], [Vector3(30, 0.2, 0), Vector3(5, 9, 0)], [Vector3(-45, 0.2, 20), Vector3(-5, 12, 20)], [Vector3(-50, 0.2, -30), Vector3(-13, 5, -30)]]:
		await place(spot[0], spot[1])
		game.grapple()
		await follow()
		await wait(20)
		check(you.state == you.CLIMB, "you hold on at %s" % you.global_position.snapped(Vector3.ONE))

	# ---- held ----
	await place(from, at)
	key(KEY_Q, true)
	await wait(120)
	check(hook.state == hook.SPIN, "held, it goes on whirling")
	key(KEY_Q, false)
	await wait(40)
	check(hook.state != hook.SPIN, "let go, it flies")
	# ---- letting go on the way ----
	for n in 200:
		await process_frame
		if hook.state == hook.HAUL and hook._time > 0.4:
			break
	key(KEY_SPACE, true)
	await wait(3)
	key(KEY_SPACE, false)
	check(you.state == you.WALK and you.velocity.length() > 5.0, "Space lets go, and you fly on")
	await follow()
	check(not hook.busy(), "it comes home by itself")

	# ---- the sky, and the ground ----
	for miss: Vector3 in [Vector3(0, 60, -100), Vector3(1, 0, -105)]:
		await place(from, miss)
		game.grapple()
		var went := await follow()
		check(went.has(hook.BACK) and not went.has(hook.HAUL) and you.global_position.distance_to(from) < 1.0, "nothing to hold: it comes back and you stay")

	# ---- something else comes up meanwhile ----
	await place(from, at)
	game.grapple()
	await wait(10)
	hook.stop()
	await wait(3)
	check(not hook.busy() and not hook.visible and game.cleaning.arms.busy_with == null, "it can be put away at any moment")

	# ---- on the shelf ----
	var ware: Node3D = load("res://slice/wares.gd").make("grapple", game)
	var size: Vector3 = ware.get_meta("size")
	check(size.length() > 0.4 and size.length() < 1.0, "Bodkin sells the same hook %s" % size)
	print("RESULT %d failures" % failures)
	quit(1 if failures else 0)
