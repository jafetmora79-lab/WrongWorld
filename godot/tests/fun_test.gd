extends SceneTree
## What breaks up the work: surprises, lost things, oddities, the rhythm, the clap
## and the wizard who comes to you.
##     godot --headless --path godot --fixed-fps 60 -s tests/fun_test.gd

const Trinkets := preload("res://slice/trinkets.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const SAVE := "user://fun_test.json"
var game: Node
var failed := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failed += int(not ok)

func wait(n: int) -> void:
	for i in n:
		await physics_frame

func open(keep := false) -> void:
	if not keep:
		for end in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(SAVE + end)
	if game != null:
		game.free()
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = SAVE
	game.autosave = keep
	game.guardian = 1
	root.add_child(game)
	await wait(5)

## Stand by moss and look at it.
func face(want := Vector3.INF) -> Vector3:
	var a := 0
	var from: Vector3 = game.player.camera.global_position if want == Vector3.INF else want
	var at: Vector3 = game.hand.find_moss(a, from)
	for go in 40:
		var near: Array = game.hand.moss_near(a, at, 2.0, Vector3.UP, func(_p): return true)
		var n: Vector3 = near[1] if not near.is_empty() else Vector3.UP
		game.player.frozen = true
		game.player.position = at + (n + Vector3.UP * 0.3).normalized() * 4.0 - Vector3(0, 1.0, 0)
		game.player.camera.look_at_from_position(game.player.position + Vector3(0, 1.6, 0), at)
		await wait(2)
		var hit: Dictionary = game.look_at_point(9.0)
		if not hit.is_empty() and hit.position.distance_to(at) < 1.5:
			return at
		at = game.hand.find_moss(a, at + Vector3(randf_range(-4, 4), randf_range(0, 4), randf_range(-4, 4)))
	return at

func run() -> void:
	seed(3)
	await open()
	var s: Node3D = game.surprise
	# ---- the rhythm ----
	check(game.cleaning.flow == 0.0, "you start without a rhythm")
	var plain: float = game.cleaning.bite().size
	for i in 60 * 12:
		game.cleaning._busy = 1.0
		game.cleaning._keep_time(1.0 / 60.0)
	check(is_equal_approx(game.cleaning.flow, 1.0) and game.cleaning.bite().size > plain * 1.19, "steady work brings a fifth more")
	game.owned.flow3 = true
	check(game.cleaning.bite().size > plain * 1.79, "and with the last potion four fifths")
	for i in 60 * 9:
		game.cleaning._keep_time(1.0 / 60.0)
	check(game.cleaning.flow == 0.0, "a rest ends it")
	# ---- the clap ----
	var at := await face()
	game.owned.burst1 = true
	game.owned.quick1 = true
	var before: float = game.hand.left[0][0]
	game.cleaning._clap_in = 8.0
	game.cleaning._clap(at)
	check(game.hand.left[0][0] == before, "no clap before its time")
	game.cleaning._clap_in = 9.1
	game.cleaning._clap(at)
	check(game.hand.left[0][0] < before and game.cleaning._clap_in == 0.0, "the clap clears a ring of moss (%.1f m2)" % (before - game.hand.left[0][0]))
	# ---- every surprise ----
	for kind: String in s.KINDS:
		at = await face(Vector3(randf_range(40, 60), 4, randf_range(-20, -5)))
		for go in 25:
			s.begin(kind)
			if s.kind != "":
				break
			await wait(1)
		check(s.kind == kind, "%s: it happens" % kind)
		if s.kind == "":
			continue
		var money: int = game.magic
		var caught: int = s.got
		match kind:
			"golden", "star":
				await wait(110)
				check(s.at.distance_to(game.player.camera.global_position) < 14.0 and s._thing.visible, "%s: near you" % kind)
				game.cleaning.worked_at = s.at
				await wait(2)
			"mossling":
				for hit in 3:
					await wait(45)
					game.cleaning.worked_at = s.at
					await wait(2)
			"rain":
				var wet: float = game.cleaning.bite().size
				s.kind = ""
				check(is_equal_approx(wet, game.cleaning.bite().size * 2.0), "rain: every tool bites twice as hard")
				s.kind = "rain"
			"sneeze":
				var had: float = game.hand.left[0][0] + game.hand.left[2][0]
				await wait(170)
				check(game.hand.left[0][0] + game.hand.left[2][0] < had, "sneeze: moss flies off")
			"hen":
				game.player.global_position = s._thing.global_position + Vector3(0.5, 0, 0)
				await wait(3)
		if kind in ["golden", "star", "mossling", "hen"]:
			check(game.magic > money and s.got == caught + 1 and s.kind == "", "%s: it pays (%d)" % [kind, game.magic - money])
		s._end()
	at = await face()
	s.begin("golden")
	var none: int = game.magic
	s.time = 100.0
	await wait(2)
	check(s.kind == "" and game.magic == none and s._thing == null, "one you miss costs nothing")
	check(s._in >= s.EVERY.x, "and the next is a while off")
	# they come by themselves, but only to someone working
	s.on = true
	s._in = 0.3
	await wait(40)
	check(s.kind == "", "nothing comes while you stand about")
	for i in 200:
		game.cleaning._busy = 1.0
		await physics_frame
		if s.kind != "":
			break
	check(s.kind != "" or s._in > 0.3, "it comes to someone who works")
	s._end()
	s.on = false
	# ---- what Osric left ----
	check(s._spots.size() == 8, "one lost thing in each part of him (%d)" % s._spots.size())
	for land in Trinkets.THINGS:
		for thing: Array in Trinkets.THINGS[land]:
			var built := Trinkets.build(thing[0])
			var box: AABB = built.get_child(0).mesh.get_aabb()
			if box.size.length() < 0.2 or box.size.length() > 0.8:
				check(false, "%s is a sensible size: %s" % [thing[0], box.size])
			built.free()
	var rich: float = game.bonus("magic")
	var spot: Dictionary = s._spots.filter(func(t): return game.hand.parts[t.part].has[t.i])[0]      # one that nothing above has cleaned
	game.player.global_position = s.where(spot) + Vector3(0, 1, 0)
	await wait(40)
	check(s.found.is_empty(), "under its moss nobody sees it")
	game.hand._clear(game.hand.parts[spot.part], spot.i)
	await wait(65)
	check(s.found.has(spot.key) and s._card.visible and s._title.text.contains("1 of 8"), "clear the moss and it is yours: %s" % s._title.text)
	check(is_equal_approx(game.bonus("magic"), rich * 1.02), "and your moss is worth 2% more")
	await wait(int(s.HOLD * 60))
	check(s._show == null and not s._card.visible, "then it is put away")
	# ---- tenths ----
	s._tenths = {"0.0": floori(game.hand.clean_share(0, 0) * 10.0)}
	var poor: int = game.magic
	var part: Dictionary = game.hand.parts.hand_r
	var want: float = game.hand.clean_share(0, 0) + 0.11
	for i in part.has.size():
		if part.has[i] and part.side[i] == 0:
			game.hand._clear(part, i)
			if game.hand.clean_share(0, 0) > want:
				break
	await wait(30)
	check(game.magic > poor, "every tenth of a side pays (+%d)" % (game.magic - poor))
	# ---- things nobody tells you ----
	for i in s.TICKLES:
		s.poke(s.where(spot))
	check(s.eggs.has("tickle"), "he is ticklish")
	for i in 10:
		s.pester()
	check(s.eggs.has("wizard"), "the wizard has his limits")
	for i in s.DUCK_AFTER:
		s.poured()
	check(s.eggs.has("duck") and s._duck != null, "there is a duck in the cauldron")
	for i in 3:
		s.pet()
	check(s.eggs.has("cat"), "Button brings you something")
	s.on = true
	s._still = s.IDLE + 1.0
	s._was = game.player.camera.global_transform
	await wait(3)
	check(s.eggs.has("still"), "moss grows on whoever stands still")
	s.on = false
	# ---- the wizard comes ----
	game.player.frozen = false
	game.hand.bare(0, 0)
	for f: Dictionary in game.features.list:
		if game.hand.parts[f.part].area_index == 0 and f.get("side", 0) == 0:
			for p: Dictionary in f.points:
				p.open = true
				p.hits = 1
			game.features._check_done(f, true)
	await wait(130)
	check(game.finished[0][0] and game.turn_candidate() == 0, "his right hand is ready to turn")
	var mage: Node3D = game.scenery.wizard
	check(mage.position.distance_to(game.scenery.wizard_home) > 0.2 and mage.going_to() != mage.position, "the wizard sets out on foot")
	check(await _walks(mage), "and never blinks from place to place")
	var watch: Vector3 = game.hand.watch_spot(0)
	check(Vector2(game.scenery.wizard.position.x - watch.x, game.scenery.wizard.position.z - watch.z).length() < 1.0, "the wizard comes to where he is wanted")
	game.hand.turns[0] = 1
	await wait(100)
	check(mage.position.distance_to(game.scenery.wizard_home) > 1.0 or mage.going_to() == mage.position, "he walks home too")
	check(await _walks(mage), "step by step")
	check(game.scenery.wizard.position.distance_to(game.scenery.wizard_home) < 1.0, "and goes home after")
	# ---- a save from when part of his forearm lay with his body ----
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/moss_points2.json"))
	var fresh: Node3D = load("res://slice/giant.gd").new()
	game.add_child(fresh)
	fresh.hide()
	var arm: Dictionary = fresh.parts.forearm_r
	var clean := {}                              # as if he had cleaned the half of the arm toward the wrist
	for i in arm.vertices.size():
		if arm.ids[i] >= 0 and (arm.vertices[i] + arm.origin).z < 8.0:
			clean[arm.ids[i]] = true
	var made: Dictionary = fresh.save_state()
	made.cut = "2"
	for label: String in table:
		var has := PackedByteArray()
		for id in table[label]:
			has.append(0 if id < 0 or clean.has(int(id)) else 1)
		made[label] = Marshalls.raw_to_base64(has.compress(FileAccess.COMPRESSION_DEFLATE))
	check(fresh.load_state(made), "a save from before the arm was mended still loads")
	var wrong := 0
	for i in arm.vertices.size():
		if arm.has[i] and clean.has(arm.ids[i]):
			wrong += 1
	var kept_: int = Array(arm.has).count(1)
	check(wrong == 0 and kept_ > 1000, "what was clean stays clean (%d wrong, %d still mossy)" % [wrong, kept_])
	fresh.queue_free()
	# ---- kept ----
	game.autosave = true
	check(game.save_game(), "it is saved")
	await open(true)
	s = game.surprise
	check(s.found.has(spot.key) and s.eggs.size() == 5 and s.pours >= s.DUCK_AFTER and s._duck != null, "what you found is still found")
	await open()
	# a save from before any of this
	check(game.surprise.found.is_empty(), "a new game starts with nothing found")
	game.surprise.load_state({})
	check(game.surprise.pours == 0, "an older save simply has nothing yet")
	game.free()
	game = null
	for end in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(SAVE + end)
	print("RESULT %d failures" % failed)
	quit(failed)

## Follows him until he arrives: no step longer than a hurried one, never through the guardian.
func _walks(mage: Node3D) -> bool:
	var ok := true
	for n in 3000:
		var was := mage.position
		await wait(1)
		if mage.position.distance_to(was) > 16.0 * 0.1 + 0.05 or game.hand.height(mage.position.x, mage.position.z) > 3.0:
			ok = false
			print("  jump or wall at ", was, " -> ", mage.position)
		if mage.going_to() == mage.position:
			return ok
	return false
