extends SceneTree
## Bodkin's spell: when it may start, that it runs, skips, is kept, and happens once.
##   godot --headless --path godot --fixed-fps 20 -s res://tests/beauty_test.gd

const Upgrades := preload("res://slice/upgrades.gd")
const SAVE := "user://beauty_test.json"
const Beauty := preload("res://slice/beauty.gd")

var game: Node
var failures := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	failures += int(not ok)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func start() -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	await wait(2)

func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e)
	await wait(2)

func run() -> void:
	for end in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + end):
			DirAccess.remove_absolute(SAVE + end)
	await start()
	var keeper: Node3D = game.keeper
	game.workshop_seen = true
	var last := ""
	var dearest := 0
	for c in 4:
		for row in Upgrades.list(c):
			game.owned[row.id] = true
	for c in 4:
		for row in Upgrades.list(c):
			if row.get("price", 0) > dearest and row.get("land", 1) == 1 and not Upgrades.list(0).any(func(r): return r.id == row.id):
				dearest = row.price
				last = row.id
	game.owned.erase(last)
	for a in game.hand.AREAS.size():            # he is clean but for his head: Bodkin holds nothing back
		game.finished[a] = [a != game.hand.HEAD, a != game.hand.HEAD]
	game.refresh()
	var bench := keeper.to_global(Vector3(0.6, 0.1, 2.4))
	game.player.position = bench
	await wait(3)
	check(not game.spell_ready(), "one thing still to buy: nothing yet")
	game.open_shop()
	check(game.shop.visible and game.spell == null, "the shop opens as ever")
	game.close_shop()
	check(game.spell == null, "and closes")

	# the last one bought from far away
	game.player.position = game.scenery.town.street.sample_baked(60.0) + Vector3(0, 0.1, 0)      # out in the open
	game.magic = dearest + 5
	await wait(2)
	game.open_shop()
	check(not game.shop.visible, "there is no buying from far away")
	check(game.buy(last) and is_equal_approx(keeper.share, 1.0), "the last thing he sells (%s) fills the jar" % last)
	check("Bodkin" in game._message.text, "word reaches you: %s" % game._message.text.replace("\n", " "))
	game.close_shop()
	check(game.spell == null and not game.beautiful, "he waits until you come")
	game.player.position = bench
	game.day.hour = 0.4
	await wait(3)
	check("full jar" in game.hud._prompt_text.text, "at the bench: %s" % game.hud._prompt_text.text)
	game.raid.active = true
	check(not game.spell_ready(), "not in the middle of a raid")
	game.raid.active = false
	game.interact()
	var spell: Node = game.spell
	check(spell != null and game.player.frozen and keeper.acting, "E, and it begins")
	await wait(3)
	check(not game.tutorial.marker.visible, "no arrows or signs in the way")
	check(not game.hud.visible and game.music.wanted() == "spell", "with a tune of its own")
	game.menu.pause()
	check(paused, "it can be paused")
	var at: float = spell.time
	await wait(5)
	check(spell.time == at, "and stands still")
	game.menu.resume()

	var seen := {}
	var highest := 0.0
	var fair := true
	var steepest := 0.0
	var white := 0.0
	var early := false
	while game.spell != null and spell.time < 31.5:
		await process_frame
		if game.spell == null:
			break
		var t: float = spell.time
		seen[int(t)] = true
		highest = maxf(highest, keeper._body.position.y)
		fair = fair and keeper._body.transform.is_finite() and spell._camera.global_transform.is_finite()
		steepest = maxf(steepest, absf(spell._white.color.a - white))
		white = spell._white.color.a
		if t < Beauty.FLASH - 0.2 and game.beautiful:
			early = true
		if t > 17.45 and not seen.has("jar"):
			seen.jar = true
			check(keeper._level < 0.02, "the jar is empty when he is full of it")
		if t > 19.0 and not seen.has("saved"):
			seen.saved = true
			check(game.beautiful and keeper.beautiful and game.read_save(SAVE).get("beautiful", false), "he is beautiful, and it is kept at once")
	check(seen.size() > 28 and fair, "every second of it plays (%d)" % seen.size())
	check(highest > 0.8, "he rises (%.2f m)" % highest)
	check(not early, "nothing changes before the flash")
	check(steepest < 0.12, "the light swells, it never flickers (%.2f a frame)" % steepest)
	await wait(20)
	check(game.spell == null and not keeper.acting and not game.player.frozen and game.player.camera.current, "then the game is yours again")
	check(game.day.held < 0.0 and absf(game.day.hour - 0.4) < 0.02, "at the same time of day")
	check(keeper._body.position.distance_to(keeper.SPOT) < 1.5 and keeper._jar.position == keeper.JAR and keeper._level < 0.01, "he is back behind the bench, the jar empty")
	check(keeper._body.body.material_overlay == null and not keeper._cracks.visible, "the glow is gone and the mirror mended")
	game.open_shop()
	check(game.shop.visible and game.spell == null and keeper.said in keeper.FINE_HELLO, "he talks like it: %s" % keeper.said)
	game.close_shop()
	check(game.spell == null, "it happens once")

	await start()
	check(game.beautiful and game.keeper.beautiful, "and he still is, the next time you play")
	check(not game.spell_ready(), "with nothing left to cast")

	# skipping it
	game.beautiful = false
	game.keeper.become(false)
	game.player.position = bench
	await wait(3)
	game.interact()
	await wait(10)
	check(game.spell != null, "again, for the skip")
	await press(KEY_SPACE)
	check(game.spell == null and game.beautiful and game.keeper.beautiful and not game.player.frozen, "Space skips it and he is beautiful all the same")
	# somebody who had bought everything before the spell was made
	game.beautiful = false
	game.keeper.become(false)
	var data: Dictionary = game.read_save(SAVE)
	game.autosave = false
	data.erase("beautiful")
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	await start()
	check(not game.beautiful and game.spell_ready(), "an older save with everything bought still has it to come")
	print("RESULT %d failures" % failures)
	game.queue_free()
	await wait(2)
	quit(mini(failures, 1))
