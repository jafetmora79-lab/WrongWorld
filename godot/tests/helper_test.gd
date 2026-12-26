extends SceneTree
## Pip with the broom, and what the signs on him hold. It writes nothing.
##   godot --headless --path godot --fixed-fps 60 -s res://tests/helper_test.gd

var game: Node3D
var failures := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failures += int(not ok)

func wait(frames: int) -> void:
	for n in frames:
		await process_frame

func inside(at: Vector3) -> bool:
	for one: Dictionary in game.mossy.homes.values():
		var here: Vector3 = one.home.root.global_transform.affine_inverse() * at
		if absf(here.x) < one.home.wide * 0.5 - 0.15 and absf(here.z) < one.home.deep * 0.5 - 0.15:
			return true
	return false

func run() -> void:
	seed(4)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://helper_test.json"
	game.base_path = game.save_path
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	game.surprise.on = false
	game.day.held = 0.42
	game.player.set_physics_process(false)
	var mossy: Node = game.mossy
	var help: Node = mossy.helper
	var keys: Array = mossy.homes.keys().filter(func(k): return k != "cottage" and not mossy.clean(k))
	var h: Dictionary = mossy.homes[keys[0]].home
	game.player.global_position = h.root.global_transform * Vector3(1, 0.1, 9)
	await wait(120)
	check(help.pip == null, "nobody comes before six houses are clean")
	for n in range(3, 9):
		mossy.done.append(keys[n])
		mossy._homely(mossy.homes[keys[n]])
	var there := false
	for n in 60:
		await wait(20)
		if help.at_hand():
			there = true
			break
	check(help.pip != null and there, "then a child with a broom comes to you")
	check(help.swept == 0.0, "and does nothing unasked")
	game.interact()
	for n in 8:
		if game.speech.on:
			game.speech.go_on()
			await wait(3)
	check(help.hired and not game.speech.on, "you say yes")
	var magic: int = game.magic
	var walls := 0
	var steps := 0
	var fast := 0.0
	var last: Vector3 = help.pip.global_position
	var seen := {}
	for n in 1000:
		await wait(5)
		if help.pip == null:
			continue
		seen[help._home] = true
		var at: Vector3 = help.pip.global_position
		steps += 1
		walls += int(inside(at))
		fast = maxf(fast, at.distance_to(last) / (5.0 / 60.0))
		last = at
		game.player.global_position = at + Vector3(4, 0.1, 4)
	print("     swept %.0f in 83 s, at %s; in a wall %d of %d; at most %.1f m/s" % [help.swept, seen.keys(), walls, steps, fast])
	check(help.swept > 5.0, "Pip sweeps")
	check(absf(game.magic - magic - help.swept) < 3.0, "and the moss is yours")
	check(walls < steps / 50, "goes round the houses, not through them")
	check(fast < 6.0, "and walks there")
	# the last of a house stays for you
	var one: Dictionary = mossy.homes[keys[0]]
	if one.has("coat"):
		one.left = one.all * 0.1
		check(help._low(one).is_empty(), "Pip leaves the last bit to you")
	game.raid.active = true
	var much: float = help.swept
	await wait(60)
	check(help.swept == much, "no sweeping under gargoyles")
	game.raid.active = false
	help.load_state(true, 12.0)
	check(help.hired and help.pip == null, "loading: hired still")
	game.player.global_position = h.root.global_transform * Vector3(1, 0.1, 16)
	await wait(240)
	check(help.pip != null and help._home != "", "and comes out to work when you are near")

	print("-- signs")
	var f: Node = game.features
	var kinds := {"heart": 0, "lantern": 0, "vent": 0}
	for x: Dictionary in f.list:
		if not kinds.has(x.type):
			continue
		for p: Dictionary in x.points:
			p.open = true
			f._show(x, p)
			if x.type == "heart":
				kinds.heart += int(p.has("thing"))
			p.hits = 1
			f._break(x, p)
			if x.type != "heart":
				kinds[x.type] += int(p.has("thing"))
	await wait(100)
	check(kinds.heart > 0 and kinds.lantern > 0 and kinds.vent > 0, "thorns, fire bowls and breathing holes: %s" % kinds)
	check(f._fires.size() == kinds.lantern, "every bowl burns")
	check(f.list.all(func(x): return x.type != "heart" or x.points.all(func(p): return not p.has("thing"))), "the thorns are gone")
	var find: Dictionary = f.find("horse")
	game.sponge_known = true
	find.points[0].open = true
	f._show(find, find.points[0])
	game.scrub.open(find, 0)
	await wait(5)
	f.wash_off(find, find.points[0])
	check(f._rising != null and not game.reading.visible, "a keeper's sign lets go of its thing")
	game.scrub.leave(true)
	await wait(150)
	check(game.reading.visible and f._rising == null, "and you get to look at it")
	print("RESULT %d failures" % failures)
	quit(failures)
