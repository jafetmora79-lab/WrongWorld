extends SceneTree
## Both guardians from start to waking, with the moss taken off directly so the
## run is quick. Checks the features, the sit-up, the town, travel and saving.
##   godot --headless --path godot --fixed-fps 60 -s res://tests/campaign_test.gd

const Upgrades := preload("res://slice/upgrades.gd")
const Growth := preload("res://slice/infestation.gd")

var game: Node
var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func wait(n := 5) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	run()

func open(guardian: int, load_it := false) -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://campaign_test.json"
	game.guardian = guardian
	root.add_child(game)
	await wait(5)
	if load_it:
		game.autosave = true
		check(game.load_game(), "the save loads")

func complete(f: Dictionary) -> void:
	for p: Dictionary in f.points:
		p.open = true
		p.hits = 1
	game.features._check_done(f)

func wash(f: Dictionary, k: int) -> void:
	for n in 500:
		if f.points[k].hits > 0:
			return
		var s: Node3D = f.points[k].sign
		var way: Vector3 = (s._right * cos(n * 0.11) + s._down * sin(n * 0.11)) * fmod(n * 0.013, 1.15)
		s.wipe(s.centre + way, 0.06)
		if s.washed >= s.CLEAN:
			game.features.wash_off(f, f.points[k])

## Take the moss off one side of an area and let the game notice.
func finish(a: int) -> void:
	var side: int = game.hand.settled_side(a)
	game.hand.shed(a, side)
	await wait(40)
	for f: Dictionary in game.features.list:
		if not f.done and game.hand.parts[f.part].area_index == a and f.get("side", 0) == side:
			complete(f)

func turn(a: int) -> void:
	check(game.can_move(a), "%s may be turned" % game.hand.AREAS[a].name)
	game.turn(a)
	await turned(20)

## Every point on its own mossy surface.
func check_features(expected: int) -> void:
	var made := 0
	var short := []
	for f: Dictionary in game.features.list:
		made += 1
		if f.points.size() != f.at.size():
			short.append(f.id)
	check(made == expected and short.is_empty(), "%d secrets and mechanisms, every point anchored %s" % [made, short])

func restore_all() -> void:
	for a in game.hand.AREAS.size():
		if a == game.hand.HEAD or game.done(a):
			continue
		if game.hand.turn_requires(a).any(func(n): return not game.done(n)):
			continue
		await finish(a)
		if game.hand.can_turn(a):
			check(game.waiting_for(a) == "", "%s is free to move (%s)" % [game.hand.AREAS[a].name, game.waiting_for(a)])
			await turn(a)
			await finish(a)
		check(game.done(a), "%s restored" % game.hand.AREAS[a].name)

func run() -> void:
	DirAccess.remove_absolute("user://campaign_test.json")
	DirAccess.remove_absolute("user://campaign_test.json.bak")
	await open(1)
	check_features(game.hand.features().size())
	var kinds := {}
	for part: Dictionary in game.hand.parts.values():
		for i in part.has.size():
			if part.has[i]:
				kinds[part.kind[i]] = kinds.get(part.kind[i], 0.0) + part.share[i]
	check(kinds.size() == 5, "all five growths are on him: %s" % [kinds.keys()])
	check(game.hand.total[6][1] > game.hand.total[6][0] * 0.1, "his back holds %d m2 of growth, %d on his chest" % [game.hand.total[6][1], game.hand.total[6][0]])

	# binding: a chain holds the hand until it is broken
	game.hand.shed(0, 0)
	await wait(40)
	check(game.waiting_for(0) != "" and game.turn_candidate() != 0, "the chain holds his right hand still: %s" % game.waiting_for(0))
	var chain: Dictionary = game.features.find("chain_r")
	check(chain.points[0].sign != null or chain.points[0].open, "a sign lies ready on the stone")
	# the first anchor the way a player does it: stand by it, look, click
	var at: Vector3 = game.features.spot(chain, 0)
	var palm: Dictionary = game.hand.parts.hand_r
	var out: Vector3 = palm.node.global_transform.basis * palm.normals[chain.points[0].i]
	game.player.frozen = true
	game.player.position = at + out.normalized() * 3.0 - Vector3(0, 1.6, 0)
	await wait(3)
	game.player.camera.look_at(at)
	check(chain.points[0].sign != null and chain.points[0].sign.mesh.get_surface_count() == 1, "the uncovered sign lies on the stone")
	game.sponge_known = false
	game.cleaning.update(0.2, false, false, true)
	check(game.cleaning.sign_here.is_empty() and game.cleaning.mark_here, "without the sponge it is only a strange mark")
	game.sponge_known = true
	game.cleaning.update(0.2, false, false, true)
	check(not game.cleaning.sign_here.is_empty(), "with it, you can step up to the sign")
	game.player.frozen = false
	game.interact()
	check(game.scrub.on and game.player.frozen, "E begins the scrubbing")
	await wait(50)
	check(root.get_camera_3d() == game.scrub._eye, "right up close")
	var carved: Node3D = chain.points[0].sign
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await wait(60)
	check(carved.washed < 0.1, "holding still does next to nothing (%d%%)" % (carved.washed * 100))
	for n in 900:
		var over: Vector3 = carved.centre + carved._right * sin(n * 0.25) * 1.2 + carved._down * (-1.2 + 2.5 * fmod(n * 0.006, 1.0))
		game.scrub.point = game.scrub._eye.unproject_position(palm.node.global_transform * over)
		await wait(1)
		if n == 20:
			check(chain.points[0].hits == 0 and carved.washed > 0.02, "it comes off as you rub (%d%%)" % (carved.washed * 100))
		if n == 40:                              # step back half way: nothing is lost
			var had: float = carved.washed
			game.scrub.leave(true)
			check(not game.scrub.on and not game.player.frozen and root.get_camera_3d() == game.player.camera, "you can step back")
			game.scrub.open(chain, 0)
			await wait(50)
			check(carved.washed >= had - 0.02, "and go on where you were")
		if chain.points[0].hits > 0:
			print("       scrubbed clean in %.1f seconds" % (n / 60.0))
			break
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	check(game.scrub._won >= 0.0, "then clear water runs over it")
	await create_timer(2.0).timeout
	await wait(200)
	check(not game.scrub.on and not game.player.frozen and game.cleaning.arms.get_parent() == game.player.camera, "and you are back on your feet")
	check(carved.washed == 1.0 and carved._ink.count(0.0) == carved._ink.size() and carved._foam.count(0.0) == carved._foam.size(), "no ink, no foam and no glow stay behind")
	check(chain.points[0].hits == 1, "wiping the whole sign breaks it")
	game.player.frozen = false
	game.player.position = game.start
	for k in range(1, chain.points.size()):
		wash(chain, k)
	check(chain.done and game.waiting_for(0) == "", "washing off all three signs frees the hand")

	# a heart withers the curse around it
	var heart: Dictionary = game.features.find("heart_thigh_r")
	var leg: Dictionary = game.hand.parts.leg_r
	var before: int = leg.kind.count(Growth.CURSE)
	complete(heart)
	check(before > 0 and leg.kind.count(Growth.CURSE) < before, "breaking a heart withers the curse (%d points to %d)" % [before, leg.kind.count(Growth.CURSE)])

	var bite: float = game.bonus("bite")
	complete(game.features.find("chisel"))
	check(game.bonus("bite") > bite, "a found chisel makes tools bite harder")

	# a clear vent throws the player
	var vents: Dictionary = game.features.find("vents")
	complete(vents)
	game.player.position = game.features.spot(vents, 0) + Vector3(0, 0.3, 0)
	game.player.velocity = Vector3.ZERO
	var from: float = game.player.position.y
	await wait(30)
	check(game.player.position.y > from + 6.0, "a breathing vent throws you high (%.0f m)" % (game.player.position.y - from))
	game.player.position = game.start

	game.overview.toggle()
	check(game.overview.visible and "Chest" in game.overview._text.text, "the map lists his areas")
	game.overview.toggle()

	await restore_all()
	check(game.hand.turns[6] == 1, "he sat up for his back to be cleaned")
	check(game.village.stage >= 5, "the town has grown to stage %d" % game.village.stage)
	check(game.head_open(), "the head is open last")
	await finish(game.hand.HEAD)
	check(game.ready_to_wake(), "every area of the forest guardian is restored")
	var found: Vector2i = game.features.total_tally()
	check(found.x == found.y, "all %d secrets done (%d)" % [found.y, found.x])
	game.ask_wizard()
	await wait(120)
	check(game.rescue != null, "the dragon comes")
	game.rescue.finish()                         # Space
	await wait(60 * 9)
	check(game.awake, "the forest guardian wakes")

	# saving, and across to the mountain
	game.magic = 4321
	game.autosave = true
	check(game.save_game(), "saved")
	await open(1, true)
	check(game.awake and game.magic == 4321 and game.hand.turns[6] == 1 and game.hand.overall() > 0.99, "the woken giant and his sit-up are remembered")
	game.autosave = true
	game.save_game()
	await open(2, true)
	check(game.magic == 4321 and game.hand.title() == "The Mountain Guardian", "you arrive at the mountain with what you earned")
	check(game.village.stage >= 5, "the town stays rebuilt")
	check_features(game.hand.features().size())
	var moss := 0.0
	for a in game.hand.AREAS.size():
		moss += game.hand.total[a][0] + game.hand.total[a][1]
	check(moss > 9000.0, "the mountain holds %d m2 of growth" % moss)
	check(game.hand.total[0][1] > 50.0, "a drawn-out leg uncovers more (%d m2)" % game.hand.total[0][1])
	var price := Upgrades.total_price(2) - Upgrades.total_price(1)
	var earnable := 0.0
	for part: Dictionary in game.hand.parts.values():
		for i in part.has.size():
			if part.has[i]:
				earnable += part.share[i] * 4.0 * Growth.TYPES[part.kind[i]].value
	# a save from when he was built of plain balls: what was clean stays clean
	game.save_game()
	game.autosave = false
	var older := {}
	for label: String in game.hand.parts:
		var has := PackedByteArray()
		has.resize(181 * 97 if label.begins_with("shell") else 69 * 49)
		has.fill(0 if label in ["leg_fr", "shell_b"] else 1)
		older[label] = Marshalls.raw_to_base64(has.compress(FileAccess.COMPRESSION_DEFLATE))
	check(game.hand.load_state(older), "a save of the old turtle loads")
	check(game.hand.clean_share(0, 0) > 0.99 and game.hand.clean_share(5, 0) > 0.99 and game.hand.clean_share(4, 0) < 0.01, "and what was clean on it is clean on him")
	await open(2, true)
	check(price < earnable * 1.45, "mountain upgrades cost %d of %d earnable" % [price, earnable])
	await restore_all()
	await finish(game.hand.HEAD)
	if game.hand.can_turn(game.hand.HEAD):
		await turn(game.hand.HEAD)
		await finish(game.hand.HEAD)
	check(game.ready_to_wake(), "every part of the mountain is restored")
	game.ask_wizard()
	await wait(60 * 17)
	check(game.awake, "the mountain guardian wakes")
	game.save_game()
	await open(1, true)
	check(game.awake and game.hand.overall() > 0.99, "and the forest guardian is still as you left him")
	check(game.town_score() >= 10, "the town counts both (%d), stage %d of 6" % [game.town_score(), game.village.stage])

	# a save from before this update keeps its progress
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://campaign_test.json"))
	var land: Dictionary = data.lands["1"]
	for key in ["tool", "owned", "workshop", "magic", "sack"]:
		land[key] = data[key]
	land.version = 3
	land.found = []
	land.erase("features")
	land.awake = false
	var file := FileAccess.open("user://campaign_test.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(land))
	file.close()
	await open(1, true)
	check(game.hand.overall() > 0.99 and game.magic == int(data.magic), "an older save loads with its cleaning and magic")
	check(FileAccess.file_exists("user://campaign_test.json.before-phase3"), "and a copy of the old save is kept")

	print("RESULT %d failures" % failures)
	quit()

## Waits for the whole move, the way there and all, and a little more.
func turned(more: int) -> void:
	var most := 60 * 20
	while game.turning >= 0 and most > 0:
		await wait(5)
		most -= 5
	await wait(more)
