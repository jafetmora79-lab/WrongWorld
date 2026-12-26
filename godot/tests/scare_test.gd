extends SceneTree
## Driving gargoyles off with water and staffs, the honey cake, and the rain potion.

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

func use(id: String) -> void:
	for n in game.TOOLS.size():
		if game.TOOLS[n].id == id:
			game.tool = n
	game.owned[id] = true

func aim(at: Vector3) -> void:
	var eye: Vector3 = game.player.camera.global_position
	var to := at - eye
	game.player.rotation.y = atan2(-to.x, -to.z)
	game.player.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

## Every one of them held in the aim, one after another, for so many seconds at most.
func hunt(seconds: float) -> void:
	for n in int(seconds * 20):
		var up: Array = game.raid.flock.filter(func(g): return not g.scared)
		if up.is_empty() or not game.raid.active:
			break
		up.sort_custom(func(a, b): return a.global_position.distance_squared_to(game.player.global_position) < b.global_position.distance_squared_to(game.player.global_position))
		aim(up[0].global_position)
		game.cleaning.update(0.05, n % 30 == 0, true, true)
		await process_frame

func run() -> void:
	seed(5)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://scare_test.json"
	root.add_child(game)
	await wait(4)
	game.tutorial.skip()
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	game.surprise.on = false
	game.day.held = 0.42
	game.player.set_physics_process(false)
	game.player.position = Vector3(52, 0.2, -84)
	await wait(6)
	var raid: Node3D = game.raid

	# ---- small tools do nothing ----
	check(raid.can_scare() == "", "to begin with there is nothing they fear")
	game.owned["brush"] = true
	check(raid.can_scare() == "", "nor is it a brush")
	raid.begin()
	use("brush")
	await hunt(12.0)
	check(raid.sent == 0, "a brush does not impress them")
	while raid.active:
		await process_frame
	check(raid.thanks == 0.0 and game.bonus("magic") == 1.0, "and nobody brings cake")
	await wait(60)

	for hen_: Node3D in game.scenery.town.hens:  # the one they took is back
		hen_.visible = true
		hen_.set_process(true)

	# ---- water ----
	use("sprayer")
	check(raid.can_scare() == "water", "a pressure sprayer is another matter")
	raid.begin()
	var first: Node3D = raid.flock[0]
	var many: int = raid.flock.size()
	raid.soak(first, 0.2)
	check(not first.scared, "a splash is not enough")
	var before: float = game.hand.overall()
	await hunt(100.0)
	check(raid.sent == many, "water in the face drives them off, all %d (%d)" % [many, raid.sent])
	var took: float = raid._time
	while raid.active:
		await process_frame
	check(raid._time < 100.0 and took < 90.0, "and the raid is over sooner (%.0f s)" % took)
	check(raid.stolen.is_empty() and game.scenery.town.hens.all(func(h): return h.visible), "every hen is still here")
	check(game.hand.overall() - before < 0.05, "it cleans nothing much by the way")
	check(raid.thanks > 170.0 and is_equal_approx(game.bonus("magic"), 1.25), "the town brings honey cake: %d s of 25%% more" % raid.thanks)
	await wait(120)
	check(game.scenery.town.folk.any(func(f): return f._glad > 0.0 or f._glad_in > 0.0), "and is very glad")
	raid.thanks = 0.05
	await wait(5)
	check(game.bonus("magic") == 1.0, "until it is eaten")

	# ---- a staff ----
	game.owned.erase("sprayer")
	use("wind_staff")
	raid.begin()
	var thief: Node3D = raid.flock[1]
	var hen: Node3D = game.scenery.town.hens[0]
	thief.carrying = hen
	raid.stolen.append(hen)
	hen.set_process(false)
	thief.global_position = game.player.camera.global_position + Vector3(0, 6, -20)
	raid.flock[2].global_position = thief.global_position + Vector3(2, 1, 0)
	thief.set_process(false)
	raid.flock[2].set_process(false)
	game.player.position = Vector3(52, 40, -84)      # above the roofs and the trees
	thief.global_position = game.player.camera.global_position + Vector3(0, 6, -20)
	raid.flock[2].global_position = thief.global_position + Vector3(2, 1, 0)
	aim(thief.global_position)
	await wait(1)
	raid.blast(36.0)
	check(thief.scared and raid.flock[2].scared and not raid.flock[0].scared, "a gust takes those in front of you, and only those")
	check(thief.carrying == null and raid.stolen.is_empty() and hen.visible, "a hen is let go")
	thief.set_process(true)
	raid.flock[2].set_process(true)
	await hunt(3.0)
	for one: Node3D in raid.flock:                # the rest have had enough of waiting
		if not one.scared:
			one.gone = true
	while raid.active:
		await process_frame
	check(raid.thanks >= 60.0 and raid.thanks < 180.0, "driving off some is worth a piece (%d s)" % raid.thanks)

	# ---- the potion ----
	var s: Node = game.surprise
	s.make_rain()
	check(s._bottle == null, "no potion, no rain")
	game.owned["rain"] = true
	var dry: float = game.cleaning.bite().size
	s.make_rain()
	check(s._bottle != null and not s.raining(), "up goes the bottle")
	await wait(30)
	check(s.raining() and s._shower.emitting and is_equal_approx(game.cleaning.bite().size, dry * 2.0), "it rains, and every tool bites twice as hard")
	s.begin("rain")
	check(is_equal_approx(game.cleaning.bite().size, dry * 2.0), "rain on rain is no wetter")
	s._end()
	s.make_rain()
	check(s._bottle == null, "the bottle has to fill first")
	await wait(42 * 20)
	check(not s.raining() and not s._shower.emitting and s.rain_in > 180.0, "then it stops")
	var kept: Dictionary = s.save_state()
	s.rain_in = 0.0
	s.load_state(kept)
	check(s.rain_in > 180.0, "and a save does not fill it")
	s.rain_in = 0.0
	s.make_rain()
	check(s._bottle != null, "once full, again")
	print("RESULT %d failures" % failures)
	quit(1 if failures else 0)
