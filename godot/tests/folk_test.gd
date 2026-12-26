extends SceneTree
## The people: feet that hold the ground, faces, talk, bedtime, and what they make of him.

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

func run() -> void:
	seed(11)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://folk_test.json"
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
	await wait(6)
	var folk: Array = game.scenery.town.folk
	var walker: Node3D = folk.filter(func(f): return f.mood == "walk" and not f._child)[0]
	var you: Node3D = game.player

	# ---- feet ----
	var slid := 0.0
	var gone := 0.0
	var steps := 0
	var last := {}
	var out: Vector3 = walker.global_basis.x.normalized()
	for n in 400:
		walker._pause = 0.0
		walker._alone_in = 9.0
		walker._greeted = 99.0
		you.global_position = walker.global_position + out * 7.0
		you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, walker.global_position + Vector3.UP)
		var was: Vector3 = walker.global_position
		await process_frame
		if walker._speed < 0.9 * absf(walker.pace):
			last.clear()
			continue
		gone += walker.global_position.distance_to(was)
		for side: String in ["R", "L"]:
			var foot: Vector3 = walker.at("Foot" + side)
			if last.has(side) and minf(foot.y, last[side].y) < 0.105 * walker.scale.y + walker.global_position.y:
				slid += Vector2(foot.x - last[side].x, foot.z - last[side].z).length()
				steps += 1
			last[side] = foot
	check(gone > 3.0 and steps > 60, "someone walks (%.1f m)" % gone)
	check(slid < gone * 0.22, "and a foot on the ground stays there (%.2f m of sliding in %.1f)" % [slid, gone])
	var knees := folk.all(func(f): return f.skeleton.get_bone_global_pose(f._ids.Hips).origin.is_finite())
	check(knees, "nobody comes apart")

	# ---- the benches ----
	var stuck := 0
	for one: Node3D in folk.filter(func(f): return f.mood == "sit"):
		var head: Vector3 = one.global_position + Vector3.UP * 1.0
		var ahead: Vector3 = one.global_basis.z.normalized()
		var hit := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head + ahead * 2.0, head))
		stuck += 0 if hit.is_empty() else 1
		if not hit.is_empty():
			print("STUCK ", one._model, one.global_position, hit.position, hit.collider)
	check(stuck == 0, "those on a bench sit in front of the wall (%d do not)" % stuck)

	# ---- a word ----
	var sitter: Node3D = folk.filter(func(f): return f.mood == "sit")[0]
	sitter._greeted = 0.0
	you.global_position = sitter.global_position + sitter.global_basis.z.normalized() * 3.0
	you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, sitter.global_position + Vector3.UP)
	await wait(20)
	var said: Array = game.bubble._said.filter(func(s): return s.who == sitter)
	check(said.size() == 1 and said[0].label.text != "" and sitter.speaks(), "somebody you walk up to has something to say: %s" % [said.map(func(s): return s.label.text)])
	check(said.size() == 1 and said[0].box.size.y < 120.0 and said[0].box.size.x < 320.0, "in a bubble of a decent size")
	await wait(500)
	check(not sitter.speaks() and game.bubble._said.all(func(s): return s.who != sitter), "and is done in the end")

	# ---- two on the road ----
	var pair: Array = folk.filter(func(f): return f.mood == "walk" and f._with == null and not f._child).slice(0, 2)
	pair[1].way = pair[0].way
	pair[1].along = pair[0].along + 1.0
	pair[1].aside = pair[0].aside
	pair[1].pace = -absf(pair[1].pace) * signf(pair[0].pace)
	pair[1].global_position = pair[0].global_position + Vector3(0.9, 0, 0)
	for one: Node3D in pair:
		one._alone_in = 0.0
		one._pause = 0.0
		one._wave = 0.0
		one._greeted = 30.0
	you.global_position = pair[0].global_position + Vector3(5, 0, 5)
	you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, pair[0].global_position + Vector3.UP)
	var met := false
	var talked := {}
	for n in 1300:
		await process_frame
		if pair[0]._with != null:
			met = true
			for one: Node3D in pair:
				if one._saying > 0.0:
					talked[one] = true
		elif met:
			break
	check(met, "two who meet stop for a chat")
	check(talked.size() == 2 and pair[0]._with == null, "both get a turn, and then they part")

	# ---- children ----
	var child: Node3D = folk.filter(func(f): return f.mood == "play")[0]
	child._chased = 0.0
	you.global_position = child.facing_spot + Vector3(7, 0, 0)
	you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, child.global_position)
	var close := 99.0
	for n in 400:
		await process_frame
		close = minf(close, child.global_position.distance_to(you.global_position))
	check(close < 3.2, "a child comes running to look at you (%.1f m)" % close)
	you.global_position += Vector3(40, 0, 0)
	await wait(400)
	check(child._chase <= 0.0 and Vector2(child.position.x - child.facing_spot.x, child.position.z - child.facing_spot.z).length() < 3.2, "and goes back to the game")

	# ---- he moves, and he is clean ----
	var chatting: Node3D = folk.filter(func(f): return f.mood == "chat")[0]
	you.global_position = chatting.global_position + Vector3(3, 0, 3)
	you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, chatting.global_position + Vector3.UP)
	await wait(5)
	chatting._awe = 1.0
	await wait(2)
	check(chatting._face[0] > 0.05, "brows go up when he moves")
	chatting._awe = 0.0
	chatting.rejoice(0.1)
	await wait(30)
	check(chatting._glad > 0.0 and chatting._face[2] > 0.5, "and everyone is glad of a clean part")

	# ---- the same face twice ----
	var seen := {}
	var twins := 0
	for one: Node3D in folk:
		var key := "%s %s" % [one._look.model, one._look.dye]
		twins += 1 if seen.has(key) else 0
		seen[key] = true
	check(twins <= 3, "hardly anyone is dressed like another (%d of %d)" % [twins, folk.size()])

	# ---- to bed ----
	var before: Array = folk.map(func(f): return f.mood)
	game.day.held = 0.84
	await wait(1500)
	var up := folk.filter(func(f): return f.visible).size()
	check(up <= folk.size() * 0.3 and up >= 1, "at night the street is quiet (%d of %d about)" % [up, folk.size()])
	folk.filter(func(f): return f.mood == "abed")[0].flee(Vector3.ZERO, 0.1)
	check(folk.filter(func(f): return f.mood == "abed").size() > 20, "a bell does not get them out of bed")
	game.day.held = 0.2
	await wait(2400)
	for n in folk.size():
		if folk[n].mood != before[n]:
			print("LATE ", folk[n]._model, " ", folk[n].mood, " was ", before[n], folk[n].global_position, folk[n]._before)
	check(folk.all(func(f): return f.visible) and range(folk.size()).filter(func(n): return folk[n].mood != before[n] and folk[n].mood != "return").is_empty() and folk.filter(func(f): return f.mood == "return").size() < 3, "and in the morning they are all back at it, or on their way")

	# ---- what it costs ----
	var here: Array = folk.slice(0, 14)
	for one: Node3D in here:
		one.global_position = you.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-9, -3))
	you.camera.look_at_from_position(you.global_position + Vector3.UP * 1.6, you.global_position + Vector3(0, 1.4, -6))
	var from := Time.get_ticks_usec()
	for k in 100:
		for one: Node3D in here:
			one._pose(Vector3.ZERO, false, 0.016)
	print("COST %.3f ms for %d people in a picture" % [(Time.get_ticks_usec() - from) / 100000.0, here.size()])
	print("RESULT %d failures" % failures)
	quit(1 if failures else 0)
