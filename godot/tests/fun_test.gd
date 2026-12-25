extends SceneTree

const POINTS := 1432677048            # the giant's points, in order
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
	var lost: Array = s._spots            # a star may land on one, and that pays as well
	s._spots = []
	for kind: String in s.KINDS:
		at = await face(Vector3(randf_range(40, 60), 4, randf_range(-20, -5)))
		for go in 25:
			s.begin(kind)
			if s.kind != "":
				break
			at = await face(Vector3(randf_range(40, 60), 4, randf_range(-20, -5)))      # nowhere for it here: stand elsewhere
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
	s._spots = lost
	check(s._spots.size() == 16 and s._spots.filter(func(t): return t.area < 0).size() == 8, "one lost thing in each part of him and eight out in the valley (%d)" % s._spots.size())
	for lone: Dictionary in s._spots.filter(func(t): return t.area < 0):
		var free := PhysicsShapeQueryParameters3D.new()
		free.shape = SphereShape3D.new()
		free.shape.radius = 0.45
		free.transform.origin = lone.world + Vector3(0, 0.75, 0)
		free.collision_mask = 3
		check(root.get_world_3d().direct_space_state.intersect_shape(free, 1).is_empty(), "%s lies in the open at %s" % [s.name_of(lone.key), lone.world])
	for land in Trinkets.THINGS:
		for thing: Array in Trinkets.THINGS[land]:
			var built := Trinkets.build(thing[0])
			var box: AABB = built.get_child(0).mesh.get_aabb()
			if box.size.length() < 0.2 or box.size.length() > 0.8:
				check(false, "%s is a sensible size: %s" % [thing[0], box.size])
			built.free()
	var rich: float = game.bonus("magic")
	var money_: int = 0
	var spot: Dictionary = s._spots[0]
	check(spot.side == 1 and s._spots.filter(func(t): return t.side == 0 and t.area >= 0).size() == 1, "none of them is on the side you clean first, but for his head")
	game.player.global_position = s.where(spot) + Vector3(0, 1, 0)
	await wait(40)
	check(spot.node == null, "while he lies on it there is nothing to see")
	game.hand.turns[0] = 1
	game.hand.pose(0, 1.0)
	game.player.global_position = s.where(spot) + Vector3(1.6, 1.2, -1.6)
	await wait(50)
	check(spot.node != null and not spot.node.bare() and s.found.is_empty(), "turned over, there it is, under a coat of moss")
	var relic: Node3D = spot.node
	var coat: int = relic.cushions.size()
	check(s.reach() == null, "it cannot be taken yet")
	game.cleaning.worked_at = relic.middle_() + Vector3(0.2, 0.3, 0)
	await wait(2)
	check(relic.cushions.size() < coat and not relic.bare(), "a handful comes off it (%d of %d left)" % [relic.cushions.size(), coat])
	for n in 12:
		game.cleaning.worked_at = relic.middle_()
		await wait(2)
	check(relic.bare(), "and then the rest")
	game.player.frozen = true
	game.player.global_position = relic.middle_() + Vector3(1.8, 0.4, -1.8) - Vector3(0, 1.6, 0)
	game.player.camera.look_at(relic.middle_())
	check(s.reach() != null, "now you can")
	money_ = game.magic
	game.interact()
	await wait(40)
	check(s.carried.has(spot.key) and not s.found.has(spot.key) and game.magic == money_ and spot.node == null, "E puts it in your pocket, and pays nothing yet")
	check(game.reading.on and game.reading._foot.text.contains("1 of 16") and game.reading._stand.get_child_count() == 1 and is_equal_approx(game.bonus("magic"), rich), "a window shows it: %s" % game.reading._title.text)
	check(game.player.frozen and not game.hud.visible, "and the game waits for you")
	check(s.save_state().carried == [spot.key], "it is saved with you")
	await wait(400)
	check(game.reading.on, "for as long as you like")
	game.reading.key(KEY_E)
	await wait(20)
	check(not game.reading.on and not game.player.frozen, "E closes it")
	check(game.hud._pocket.visible, "and a note says it is for Bodkin")
	game.player.global_position = game.keeper.to_global(Vector3(0, 0, 2.2))
	await wait(2)
	check(game.near_bench(), "at the counter")
	game.interact()
	await wait(100)
	check(game.shop.counter.active and game.shop.counter.gift != null and game.shop.counter._bubble.visible and "Osric" in game.keeper.said, "it lies on his counter and he says himself: %s" % game.keeper.said)
	check(s.found.has(spot.key) and s.carried.is_empty() and game.magic > money_, "Bodkin takes it and pays (%d)" % (game.magic - money_))
	check(is_equal_approx(game.bonus("magic"), rich * 1.02), "and your moss is worth 2% more")
	await wait(60 * 7)
	check(game.shop.counter.gift == null, "and he puts it away")
	game.close_shop()
	await wait(60)
	game.player.frozen = false
	game.hand.turns[0] = 0
	game.hand.pose(0, 0.0)
	# ---- what flies is what you get ----
	var flown: float = game.pieces.flown
	game.fly_moss(40.0, {"points": [Vector3.ZERO], "colours": [false]}, Vector3.ZERO)
	check(absf(game.pieces.flown - flown - 40.0) <= 1.0 and game.pieces.flying() <= game.pieces.EACH, "forty of moss fly as forty (%d pieces)" % game.pieces.flying())
	await wait(60)
	check(game.pieces.flying() == 0, "and are gone in the bag")
	# ---- the vacuum's wind, the sprayer's beam ----
	var whirl: Node3D = game.cleaning.handling.whirl
	var from := Vector3(0, 2, 0)
	var far := Vector3(6, 3, 0)
	for n in 30:
		whirl.blow(0.03, true, true, from, far, 2.0, false)
	check(whirl.power == 1.0 and whirl.ride(far, 0.0).distance_to(far) < 0.4, "moss starts into the wind where it grew")
	check(whirl.ride(far, 1.0).distance_to(from) < 0.4, "and ends in the barrel")
	var round_ := 0.0
	var was_at: Vector3 = whirl.global_transform.affine_inverse() * whirl.ride(far + Vector3(0, 1, 0), 0.0)
	for n in range(1, 41):
		var now: Vector3 = whirl.global_transform.affine_inverse() * whirl.ride(far + Vector3(0, 1, 0), n / 40.0)
		round_ += absf(wrapf(atan2(now.y, now.x) - atan2(was_at.y, was_at.x), -PI, PI))
		was_at = now
	check(round_ > TAU, "going round more than once on the way (%.1f turns)" % (round_ / TAU))
	for n in 60:
		whirl.blow(0.03, false, false, from, far, 2.0, false)
	check(not whirl.visible, "the wind drops when you let go")
	var jet: Node3D = game.cleaning.handling.jet
	for n in 10:
		jet.shoot(0.03, true, true, from, far, Vector3.LEFT, from, false)
	check(absf(jet.reach - from.distance_to(far)) < 0.01 and jet._crash.visible, "the jet reaches the stone and bursts there")
	check(jet._crash.global_position.distance_to(far) < 0.01, "exactly where you aim")
	for n in 10:
		jet.shoot(0.03, false, false, from, far, Vector3.LEFT, from, false)
	check(not jet.visible, "and stops when you let go")
	var had: Dictionary = game.owned.duplicate()
	game.owned.erase("spider")
	var steep: bool = game.player._may_hold(Vector3(0, -0.86, 0.5))
	var over: bool = game.player._may_hold(Vector3.DOWN)
	game.owned = had
	check(steep and not over, "the boots hold sixty degrees past upright, but not a ceiling")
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
	for go in 12:                                # he finishes what he was saying first
		if mage.position.distance_to(game.scenery.wizard_home) > 0.2:
			break
		await wait(30)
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
	await alive_and_drawn()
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

## Signs of life, and the picture settings: neither may change the game.
func alive_and_drawn() -> void:
	var h: Node3D = game.hand
	# a save says which point of the stone is clean by its number: new import settings must not renumber them
	# (the points as they are read, before the joints are worn round: that moves them but keeps their numbers)
	var order := []
	for label: String in h.parts:
		order.append([label, hash(h._mesh_arrays(label)[Mesh.ARRAY_VERTEX]), h.parts[label].vertices.size()])
	check(hash(order) == POINTS, "his points are numbered as in every save (%d)" % hash(order))
	var a: Node = game.alive
	var rest: Transform3D = h._upper.body.transform
	game.player.global_position = Vector3(70, 1, -40)
	a._depth = 0.0
	a._time = 0.0
	for i in 60 * 6:
		a._breathe(1.0 / 60.0)
	check(h._upper.body.transform != rest, "his chest rises while you stand off")
	game.player.global_position = h.parts.torso.node.global_transform * h.parts.torso.box.get_center()
	for i in 60 * 3:
		a._breathe(1.0 / 60.0)
	check(h._upper.body.transform.is_equal_approx(rest), "and lies still when you are on him")
	var before: float = h.overall()
	h.bare(0, 0)
	game.player.global_position = Vector3(70, 1, -40)
	for i in 8:
		a._call_birds()
	check(a.birds.size() >= 2 and a.birds.size() <= a.MOST, "birds come to bare stone (%d)" % a.birds.size())
	var bird: Node3D = a.birds[0]
	for i in 60 * 12:
		bird._process(1.0 / 60.0)
		if bird._mood == "sit":
			break
	check(bird._mood == "sit" and bird.global_position.distance_to(a.spot(bird._perch)) < 0.2, "one sits down on him")
	game.player.global_position = bird.global_position + Vector3(2, 0, 0)
	bird._process(0.1)
	check(bird._mood == "go", "and is off when you come near")
	game.player.global_position = Vector3(70, 1, -40)
	a._dream = {"part": "hand_r", "time": 0.0, "much": 0.0, "broken": false}
	a._curl(2.0)
	check(h.parts.hand_r.stone.get_shader_parameter("curl") > 0.3, "his fingers curl in a dream")
	a._curl(4.0)
	check(h.parts.hand_r.stone.get_shader_parameter("curl") == 0.0 and a._dream.is_empty(), "and settle again")
	h._wet.clear()
	h.scrape(near_(h), 1.2, up_(h), Callable(), Callable(), {"left": 9.0, "size": 9.0, "tool": "grab"})
	check(h._wet.is_empty(), "hands leave the stone dry")
	h.scrape(near_(h), 1.2, up_(h), Callable(), Callable(), {"left": 9.0, "size": 9.0, "tool": "sprayer"})
	h._dry(1.0)
	check(h._wet.size() >= 1 and h._rock.get_shader_parameter("wet_count") >= 1, "washed stone is wet")
	h._dry(20.0)
	check(h._wet.is_empty() and h._rock.get_shader_parameter("wet_count") == 0, "and dries")
	check(h.overall() >= before, "none of it brings moss back")
	# ---- how much is drawn ----
	var was: Variant = game.Settings.value("graphics")
	var part: Dictionary = h.parts.leg_l
	var near: Vector3 = part.node.global_transform * (part.box.get_center() + Vector3(0, 6, 0))
	game.player.global_position = near
	await wait(2)
	for level in [2, 0, 1]:
		game.Settings.all().graphics = level
		game.quality.apply()
		game.quality._process(1.0)
		var up: int = part.shells.slice(0, 8).filter(func(n): return n.layers == 2).size()
		check(up == [5, 8, 8][level], "level %d: %d layers of moss close to" % [level, up])
		check(part.shells[8].layers == game.MapView.PAINT and part.shells.all(func(n): return n.visible), "level %d: the map keeps its own" % level)
		game.fringe.look(near, true)
		check((game.fringe._beds.has("leg_l") and game.fringe._beds.leg_l.node.multimesh.instance_count > 50) == (level > 0), "level %d: fronds %s" % [level, "none" if level == 0 else "stand near you"])
	game.Settings.all().graphics = was
	game.quality.apply()

func _mossy(h: Node3D) -> int:
	var part: Dictionary = h.parts.leg_r
	for i in part.has.size():
		if part.has[i] and part.side[i] == 0 and part.share[i] > 0.0 and part.normals[i].y > 0.6:
			return i
	return 0

func near_(h: Node3D) -> Vector3:
	return h.parts.leg_r.node.global_transform * h.parts.leg_r.vertices[_mossy(h)]

func up_(h: Node3D) -> Vector3:
	return h.parts.leg_r.node.global_transform.basis * h.parts.leg_r.normals[_mossy(h)]
