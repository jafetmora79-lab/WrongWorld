extends SceneTree
## Walks up to one piece of him from everywhere, climbs about with W held, and jumps.
## The eye must never pass through his stone, and there must always be a way out.
##   PART=hand_r TURN=0 SEED=1 SECS=45 LAND=1 godot --headless --path godot --fixed-fps 60 -s res://tests/trap_test.gd
var game
var pl
func _initialize(): run()
func key(c, d):
	var e = InputEventKey.new(); e.physical_keycode = c; e.keycode = c; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events()
func ph(n):
	for i in n: await physics_frame
func behind():      # the eye is on the other side of the stone from the body
	var c = pl.global_position + Vector3(0, 0.9, 0)
	var q = PhysicsRayQueryParameters3D.create(c, pl.camera.global_position, 2); q.hit_back_faces = true
	return not game.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func run():
	game = load("res://slice/hand.tscn").instantiate(); game.autosave = false; game.save_path = "user://none.json"
	game.guardian = int(OS.get_environment("LAND")) if OS.get_environment("LAND") != "" else 1
	root.add_child(game); await ph(4)
	game.raid.on = false; game.surprise.on = false; game.tutorial.skip()
	if game.intro != null: game.intro.finish()
	if game.plan != null:
		game.plan.finish()
	if game.spell != null: game.spell = null
	pl = game.player; pl.frozen = false
	for o in ["climb1", "climb2", "climb3", "stone_grip"]: game.owned[o] = true
	game.set_process(false)
	var rng = RandomNumberGenerator.new(); rng.seed = int(OS.get_environment("SEED"))
	var part = game.hand.parts[OS.get_environment("PART")]
	if OS.get_environment("TURN") == "1":
		var a = part.area_index; game.hand.turns[a] = 1; game.hand.settle(a) if game.hand.has_method("settle") else print("NOSETTLE")
	await ph(3)
	var end = Time.get_ticks_msec() + int(OS.get_environment("SECS")) * 1000
	for o in ["climb2", "climb3", "stone_grip"]:
		if int(OS.get_environment("SEED")) % 2 == 1: game.owned.erase(o)
	var mid = game.hand.centre(part.area_index)
	var tries = 0; var traps = []; var eyes = []
	while Time.get_ticks_msec() < end:
		var a = rng.randf() * TAU; var out = Vector3(cos(a), 0, sin(a))
		var goal = part.node.global_transform * part.vertices[rng.randi() % part.vertices.size()]
		pl.let_go(); pl._trail.clear(); pl.velocity = Vector3.ZERO
		pl.position = Vector3(goal.x, 0.1, goal.z) + out * rng.randf_range(3.0, 9.0)
		pl.rotation.y = atan2(out.x, out.z)
		await ph(2)
		if pl.inside_stone() or pl.position.y > 1.0: continue
		tries += 1
		var was = pl.position; var still = 0; var eyein = 0; var within = 0
		key(KEY_W, true)
		var jump = rng.randf() < 0.3
		for f in 420:
			if jump and f % 90 == 40: key(KEY_SPACE, true)
			if f % 90 == 46: key(KEY_SPACE, false)
			if f % 60 == 0 and pl.state == 1: pl.rotation.y = atan2(pl.normal.x, pl.normal.z) + rng.randf_range(-0.9, 0.9)
			await physics_frame
			if f > 30 and f % 5 == 0:              # half a second of it is no passing glimpse
				within = within + 1 if behind() or pl.inside_stone() or pl.hollow(pl.camera.global_position) else 0
				eyein = maxi(eyein, within)
			if f % 20 == 19:
				still = still + 1 if pl.position.distance_to(was) < 0.12 else 0
				was = pl.position
				if still >= 4: break
		key(KEY_W, false); key(KEY_SPACE, false)
		if eyein > 6: eyes.append(pl.position.snapped(Vector3.ONE * 0.1))
		if still >= 4:
			var from = pl.position; var far = 0.0; var st = pl.state; var y0 = pl.rotation.y; var b0 = behind()
			for turn in 4:
				pl.rotation.y = y0 + turn * PI / 2.0
				var kk = [KEY_W, KEY_S, KEY_A, KEY_D][turn] if pl.state == 1 else KEY_W
				key(kk, true); await ph(40); key(kk, false); await ph(3)
				far = maxf(far, pl.position.distance_to(from))
				if far > 1.0: break
			if far < 1.0: traps.append([from.snapped(Vector3.ONE * 0.1), "state", st, "far", snappedf(far, 0.01), "eye", b0])
	print("TRAP ", OS.get_environment("PART"), " turn ", OS.get_environment("TURN"), " tries ", tries, " eyes ", eyes.size(), " ", eyes.slice(0, 5), " traps ", traps.size(), " ", traps.slice(0, 8))
	print("RESULT %d failures" % (int(tries < 10) + int(not eyes.is_empty()) + int(not traps.is_empty())))
	quit()
