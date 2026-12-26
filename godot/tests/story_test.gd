extends SceneTree
## The opening film and the first steps, from an empty save.
##   godot --headless --path godot --fixed-fps 60 -s res://tests/story_test.gd

const SAVE := "user://story_test.json"
var game: Node
var failures := 0

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	failures += int(not ok)

func wait(frames: int) -> void:
	for n in frames:
		await process_frame

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await wait(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await wait(2)

func open() -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	await wait(3)

## After the film the wizard explains himself, and only then are there any cauldrons.
func planned(how: String, whole := false) -> void:
	var pots: Array = game.scenery.pots
	check(game.plan != null and game.player.frozen and not game.hud.visible, "%s: the wizard tells you his plan" % how)
	check(pots.all(func(p): return not p.visible) and not game.stands.visible, "%s: there is no cauldron yet, and no stand" % how)
	if whole:
		game.plan.time = 14.0
		await wait(30)
		check(pots.all(func(p): return not p.visible), "none while he shows you the magic in the moss")
		game.plan.time = 17.0
		var most := 0
		while game.plan.time < 20.8:
			most = maxi(most, pots.filter(func(p): return p.visible).size())
			await process_frame
		check(most == pots.size(), "then he makes them all")
		game.plan.time = game.plan.LENGTH - 0.3
		await wait(30)
	else:
		await press(KEY_SPACE)
	check(game.plan == null and pots.all(func(p): return p.visible and p.scale == Vector3.ONE) and game.stands.visible, "%s: cauldrons and stands are there to use" % how)
	await wait(10)
	check(game.hud.visible and game.scenery.wizard.acting.is_empty(), "%s: the game is yours" % how)

func put_back(how: String) -> void:
	check(game.intro == null and not game.player.frozen and game.player.camera.current, "%s: you have your own eyes and legs" % how)
	check(game.hand._sat == 0.0 and game.hand._nod == 0.0, "%s: he lies as he should" % how)
	var whole := true
	for part: Dictionary in game.hand.parts.values():
		whole = whole and part.sprig_node.visible and part.shells.all(func(s): return s.visible)
		whole = whole and part.shells[0].material_override.get_shader_parameter("grown") == 1.0
	check(whole, "%s: all his moss is there" % how)
	check(game._villagers.is_empty(), "%s: the crowd has gone" % how)
	check(game.tutorial.id() == "walk", "%s: the first step begins" % how)

func step(want: String) -> void:
	await wait(40)
	check(game.tutorial.id() == want, "next step: %s (%s)" % [want, game.tutorial._text.text])

func _initialize() -> void:
	run()

func run() -> void:
	for end in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + end):
			DirAccess.remove_absolute(SAVE + end)
	await open()
	check(game.intro != null and game.player.frozen and not game.hud.visible, "a new game opens with the film")
	check(game.hand.transform.origin.y > 60.0 and not game.hand.parts.hand_r.shells[0].visible, "he stands guard, clean, at the start of it")
	await wait(60)
	check(game.intro.waiting and game.intro.time == 0.0, "the title waits for a click")
	game.intro.begin()
	await wait(60)
	await press(KEY_E)
	await press(KEY_TAB)
	check(game.intro != null and not game.shop.visible, "the game's own keys do nothing during it")
	check(not FileAccess.file_exists(SAVE), "nothing is saved during it")
	game.intro.time = game.intro.LENGTH - 0.3
	await wait(40)
	await planned("played out", true)
	put_back("played out")
	check(game.hand.transform.origin.y < 60.0, "played out: he is down on the ground")
	DirAccess.remove_absolute(SAVE)
	await open()
	check(game.intro != null, "left before the first save, it plays again")
	game.intro.begin()
	game.intro.time = 22.0
	await wait(10)
	await press(KEY_SPACE)
	await planned("skipped")
	put_back("skipped")
	check(FileAccess.file_exists(SAVE), "and it is saved, so none of it comes back")

	var first: Vector3 = game.hand.find_moss(0, game.player.position)
	check(game.tutorial.marker.at != Vector3.INF and game.tutorial.visible and not game.hud._task.visible, "the card and the marker are up")
	game.tutorial._age = game.tutorial.SHOWN + 1.0
	await wait(2)
	check(not game.tutorial.marker.visible and game._beams.all(func(b): return not b.visible), "nothing points for long")
	await press(KEY_H)
	await wait(3)
	check(game.tutorial.marker.visible and game._beams.any(func(b): return b.visible), "until you press H to be shown")
	game._seek = 0.05
	await wait(4)
	check(not game.tutorial.marker.visible and game._beams.all(func(b): return not b.visible), "and then it is gone again")
	var home: Vector3 = game.player.position
	game.player.position = game.start
	await wait(60)
	game.player.position = Vector3(49, 3, -9)
	await wait(100)
	check(not game.player.inside_stone() and game.player.position.distance_to(game.start) < 3.0, "whoever ends up inside his hand is put back outside")
	game.player.position = home
	game.player.position = Vector3(first.x + 2.5, 0.1, first.z - 1.0)
	await step("pull")
	game.collect(7.0)
	await step("bag")
	game.collect(60.0)
	await step("pour")
	var pot: Vector3 = game.tutorial.marker.at
	game.player.position = Vector3(pot.x + 2.0, 0.1, pot.z)
	game.scenery.wizard.position = Vector3(pot.x + 4.4, 0, pot.z)
	await wait(3)
	await press(KEY_E)
	check(not game.speech.on, "he does not get between you and the cauldron")
	await step("buy")
	game.magic = 200
	await wait(30)
	check(game.tutorial.marker.at.distance_to(game.stands.spots[game.stands.nearest(game.player.position)][0]) < 4.0, "with the money for it, it points to the nearest stand")
	check(game.buy(game.next_goal().id), "the first upgrade is bought")
	await step("clean")
	check(not "sign" in game.tutorial._text.text and not game.sponge_known, "it is about cleaning, with no word of signs")
	var chain: Dictionary = game.features.find("chain_r")
	check(chain.points.any(func(_p): return true) and chain.points[0].veil != null, "purple light shows where the signs are")
	check(range(3).all(func(k): return game.features.spot(chain, k).distance_to(game.tutorial.marker.at) > 0.1), "the marker is on moss: the sign is yours to find")

	# half way: the save remembers the step
	game.save_game()
	await open()
	check(game.intro == null and game.tutorial.id() == "clean", "coming back, there is no film and the same step waits")
	chain = game.features.find("chain_r")
	var part: Dictionary = game.hand.parts.hand_r
	var out: Vector3 = part.node.global_transform.basis * part.normals[chain.points[0].i]
	game.hand.scrape(game.features.spot(chain, 0), 2.6, out)
	await wait(30)
	await step("ask")
	check(not game.sponge_known and "mark" in game.waiting_for(0), "the first sign is a riddle")
	check(game.tutorial.marker.at.distance_to(game.scenery.wizard.global_position) < 4.0, "and the marker points to the wizard")
	game.player.position = game.scenery.wizard.global_position + Vector3(2, 0, 0)
	await wait(3)
	await press(KEY_E)
	check(not game.sponge_known and game.speech.on and "mark" in game.speech.box.words() and game.player.frozen, "he thinks about it, in a box of his own")
	check(not game.hud.visible, "and nothing else talks at the same time")
	for n in 6:                                  # each line whole, then the next
		await press(KEY_E)
	check(not game.speech.on, "he says all he has to say")
	check(game.sponge_known and game.reading.on, "and gives you his moon sponge, in a window")
	await wait(30)
	await press(KEY_E)
	check(not game.reading.on and not game.player.frozen, "which E closes")
	await step("wash")
	for p: Dictionary in chain.points:
		p.open = true
		p.hits = 1
		if p == chain.points[0]:
			await step("turn")
	game.features._check_done(chain)
	await wait(30)
	check("%" in game.tutorial._text.text, "it says how much moss is left to clear")
	for i in part.vertices.size():
		if i % 100 == 0 and game.hand.clean_share(0, 0) >= 0.72:
			break
		if part.has[i] and part.side[i] == 0:
			game.hand.scrape(part.node.global_transform * part.vertices[i], 1.2, part.node.global_transform.basis * part.normals[i])
	check("Clean all" in game.tutorial._text.text, "it says all of this side has to be clean")
	game.hand.shed(0, 0)
	await wait(60)
	check(game.tutorial.marker.at.distance_to(game.scenery.wizard.global_position) < 4.0, "then it points to the wizard")
	game.player.position = game.scenery.wizard.global_position + Vector3(2, 0, 0)
	await wait(3)
	await press(KEY_E)
	check(game.turning == 0, "he turns the hand")
	await turned(40)
	check(game.tutorial.id() == "end", "the last card sums it up")
	await wait(60 * 15)
	check(not game.tutorial.active() and game.hud._task.visible, "and then it leaves you to it")
	game.save_game()
	await open()
	check(game.intro == null and not game.tutorial.active(), "it does not come back")

	# a save from before there was a tutorial
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	data.erase("tutorial")
	data.erase("sponge")
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	await open()
	check(game.intro == null and not game.tutorial.active() and game.magic > 0, "an older save goes straight on, with neither")
	game.tutorial.begin(3)
	await press(KEY_T)
	check(not game.tutorial.active(), "T skips it")
	await town_and_tools()
	bodkin()
	print("RESULT %d failures" % failures)
	game.queue_free()
	await wait(2)
	quit(mini(failures, 1))

## The town stands clear of what matters, and every tool moves in its own way.
## The hunchback, the wizard and the people are all made here, in one style.
func bodkin() -> void:
	var keeper: Node3D = game.keeper
	check(not FileAccess.file_exists("res://assets/wizard/wizard.glb") and game.scenery.wizard._body.body.mesh != null, "the wizard is made like the townsfolk")
	check(keeper.global_position.distance_to(game.bench) < 1.0, "Bodkin keeps the workshop")
	var jar: float = keeper.share
	var had := {"owned": game.owned.duplicate(), "magic": game.magic, "tool": game.tool, "seen": game.workshop_seen, "at": game.player.position}
	game.player.position = keeper.to_global(Vector3(0.1, 0.1, 2.7))
	await wait(3)                                # there he is
	game.open_shop()
	check(game.shop.visible and game.shop.counter._says.text != "" and keeper._talk > 0.0, "he greets you: %s" % game.shop.counter._says.text)
	var cheapest: Dictionary = game.shop._for_sale(0)[0]
	game.magic = 9999999
	check(game.buy(cheapest.id), "he sells %s" % cheapest.name)
	check(keeper.share > jar and keeper._joy > 0.0 and keeper._motes.emitting, "your magic goes into his jar and he is glad")
	game.close_shop()
	for up in Upgrades_all():
		game.owned[up] = true
	check(is_equal_approx(game.bought_share(), 1.0), "with everything bought the jar is full")
	game.owned = had.owned
	game.magic = had.magic
	game.tool = had.tool
	game.workshop_seen = had.seen
	game.player.position = had.at
	game.refresh()
	check(is_equal_approx(keeper.share, jar), "and it goes by what you own")
	var moods := {}
	for one in game.scenery.town.folk:
		moods[one.mood] = true
	check(moods.has_all(["walk", "chat", "sit", "sweep", "hoe", "play"]), "the town is busy: %s" % ", ".join(moods.keys()))
	check(game.scenery.town.hens.size() > 10, "and it has hens")

func Upgrades_all() -> Array:
	var out := []
	for c in 5:
		for row in preload("res://slice/upgrades.gd").list(c):
			out.append(row.id)
	return out

func town_and_tools() -> void:
	var town: Node3D = game.scenery.town
	check(town.homes.size() >= 25, "the town has its houses (%d)" % town.homes.size())
	var clear := true
	for h: Dictionary in town.homes:
		clear = clear and game.hand.height(h.at.x, h.at.z) <= 0.0 and town.worn(h.at.x, h.at.z) < 0.05
		for pot: Vector3 in game.cauldrons:
			clear = clear and pot.distance_to(h.at) > 5.0
	check(clear, "none of them on the road, on him, or on a cauldron")
	var open_ground := true
	for r: Array in game.scenery.thicket.rises:
		for pot: Vector3 in game.cauldrons:
			open_ground = open_ground and pot.distance_to(r[0]) > r[1]
		open_ground = open_ground and game.start.distance_to(r[0]) > r[1]
	check(open_ground, "no rise in the ground buries a cauldron or the start")
	var walker: Node3D = town.folk.filter(func(f): return f.mood == "walk")[0]
	var before: Vector3 = walker.position
	game.player.position = before + Vector3(20, 0.2, 0)
	await create_timer(0.1).timeout
	for i in 900:
		await process_frame
	check(walker.position.distance_to(before) > 1.0, "people walk the road")

	# one stroke of each, on the ground at your feet: where does the tool go?
	var paths := {}
	game.player.position = game.start + Vector3(0, 0.1, 0)
	game.player.camera.rotation.x = -1.0
	for n in range(2, 15):
		game.tool = n
		game.cleaning.show_tool()
		var handling: Node3D = game.cleaning.handling
		for i in 40:
			handling.update(1.0 / 60.0)
		var rest: Vector3 = handling.tool.position
		var far := 0.0
		var kind: String = handling.kind
		var long: float = game.cleaning.wait_time() if kind in ["scraper", "staff"] else 1.0
		if kind in ["scraper", "staff"]:
			handling.start()
		handling.touch = game.player.position + Vector3(0, 0.0, -1.2)
		handling.blade = handling.touch
		handling.face = Vector3.UP
		handling.drag = Vector3.BACK
		var seen := Vector3.ZERO
		for i in int(long * 60.0):
			if kind in ["scraper", "staff"]:
				handling.stroke = i / (long * 60.0)
			else:
				handling.touching = true
			handling.update(1.0 / 60.0)
			far = maxf(far, handling.tool.position.distance_to(rest))
			seen += handling.tool.position + handling.tool.basis.y
			if not handling.tool.transform.is_finite():
				far = -999.0
		paths[handling.id] = seen / (long * 60.0)
		handling.stroke = -1.0
		handling.touching = false
		for i in 120:
			handling.update(1.0 / 60.0)
		check(far > 0.05 and handling.tool.position.distance_to(rest) < 0.04, "%s: works, then comes back to rest (%.2f m)" % [handling.id, far])
	var same := []
	for a: String in paths:
		for b: String in paths:
			if a < b and paths[a].distance_to(paths[b]) < 0.004:
				same.append(a + "/" + b)
	print("INFO alike: ", same)

## Waits for the whole move, the way there and all, and a little more.
func turned(more: int) -> void:
	var most := 60 * 20
	while game.turning >= 0 and most > 0:
		await wait(5)
		most -= 5
	await wait(more)
