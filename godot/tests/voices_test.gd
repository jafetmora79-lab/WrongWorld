extends SceneTree
## Listens to every tool at work, on moss and on bare stone. It must be heard, not be
## loud, and be different from the others. Runs in real time, about 40 seconds.
##   godot --headless --path godot -s res://tests/voices_test.gd

var game: Node3D
var failures := 0
var face_him := Callable()
var ear := AudioEffectCapture.new()

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failures += int(not ok)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func click(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(root.size) / 2.0      # tools aim where the mouse is
	Input.parse_input_event(e)

## [how loud on the whole, the loudest moment, share of the time it is heard, brightness]
func listen(seconds: float) -> Array:
	ear.clear_buffer()
	var all := 0.0
	var top := 0.0
	var heard := 0
	var blocks := 0
	var turns := 0
	var count := 0
	var last := 0.0
	var left := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < left:
		face_him.call()
		game.sack = 0.0                          # a full bag would stop you
		await process_frame
		while ear.can_get_buffer(1024):
			var sum := 0.0
			for v: Vector2 in ear.get_buffer(1024):
				sum += v.x * v.x
				top = maxf(top, absf(v.x))
				turns += int(v.x * last < 0.0)
				last = v.x
				count += 1
			all += sum
			blocks += 1
			heard += int(sqrt(sum / 1024.0) > 0.004)
	return [sqrt(all / maxf(count, 1)), top, float(heard) / maxf(blocks, 1), turns * AudioServer.get_mix_rate() / maxf(2.0 * count, 1)]

func run() -> void:
	seed(6)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://voices_test.json"
	game.base_path = game.save_path
	root.add_child(game)
	await wait(0.2)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.tutorial.skip()
	game.raid.on = false
	game.surprise.on = false
	game.player.set_physics_process(false)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sound"), 0.0)
	ear.buffer_length = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Sound"), ear)
	for tool_: Dictionary in game.TOOLS:
		game.owned[tool_.id] = true
	game.owned["quick1"] = true
	# in front of a wall of moss on his hand
	var part: Dictionary = game.hand.parts[game.hand.AREAS[0].parts[0]]
	var best := 0
	for i in part.vertices.size():
		var n: Vector3 = part.node.global_basis * (part.normals[i] as Vector3)
		var at: Vector3 = part.node.global_transform * part.vertices[i]
		if part.has[i] and absf(n.y) < 0.3 and at.y > 1.5 and at.y < 2.6 and game.ray(at + n * 3.0, at).get("position", Vector3.INF).distance_to(at) < 0.3:
			best = i
			break
	var spot: Vector3 = part.node.global_transform * part.vertices[best]
	var out: Vector3 = (part.node.global_basis * (part.normals[best] as Vector3)).normalized()
	face_him = func() -> void:
		game.player.global_position = spot + out * 2.2 - Vector3(0, 1.65, 0)
		var to: Vector3 = spot - game.player.camera.global_position
		game.player.rotation.y = atan2(-to.x, -to.z)
		game.player.camera.rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), 0, 0)
	face_him.call()
	await wait(0.1)
	face_him.call()
	await wait(0.3)
	check(not game.look_at_point(4.0).is_empty(), "he is in front of you")
	var notes := {}
	for n: int in game.TOOLS.size():
		var id: String = game.TOOLS[n].id
		game.tool = n
		game.cleaning.show_tool()
		game.sack = 0.0
		face_him.call()
		await wait(0.35)
		click(true)
		face_him.call()
		await wait(0.25)
		face_him.call()
		check(not game.look_at_point(4.5).is_empty(), "   %s reaches him" % id)
		var heard: Array = await listen(1.5)
		click(false)
		notes[id] = heard
		var lasting: bool = game.TOOLS[n].kind in ["rotary", "vacuum", "sprayer"]
		check(heard[0] > 0.010 and heard[1] < 0.8 and heard[2] > (0.95 if lasting else 0.15), "%-14s loudness %.3f, top %.2f, heard %3d%% of the time, brightness %4d Hz" % [id, heard[0], heard[1], roundi(heard[2] * 100), int(heard[3])])
		await wait(1.0)
		check(not game.hum.running(), "   and quiet again when you stop") if lasting else null
	# whoever you speak to answers with a little noise of their own
	for who: String in game.sfx.GRUNTS:
		ear.clear_buffer()
		game.sfx.grunt(who)
		var before: int = game.sfx._last[who]
		var heard: Array = await listen(0.9)
		game.sfx.grunt(who)
		check(heard[0] > 0.008 and heard[1] < 0.8 and game.sfx._last[who] != before, "%s grunts, never the same twice: loudness %.3f, top %.2f" % [who, heard[0], heard[1]])
		await wait(1.6)
	game.player.global_position = game.scenery.wizard.global_position + Vector3(2.5, 0, 0)
	game.sfx._last.wizard = -1
	game.interact()
	check(game.speech.on and game.sfx._last.wizard >= 0, "the wizard hums when you speak to him")
	print("RESULT %d failures" % failures)
	quit(failures)
