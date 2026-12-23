extends SceneTree
## Quick checks of the trial region: growth kinds, resistance, the mark, the stir.
var game: Node
var failures := 0

func _initialize() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://region_test.json"
	root.add_child(game)
	run()

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failures += 0 if ok else 1

## Square metres one use of a tool lifts around the mark.
func lifted(area: float, tool: String) -> float:
	var part: Dictionary = game.hand.parts.forearm_r
	var keep: PackedByteArray = part.has.duplicate()
	var left: Array = game.hand.left.duplicate(true)
	var got: Dictionary = game.scrape(game.region.spot(), 3.0, part.normals[game.region.mark], Callable(), {"left": area, "size": area, "tool": tool})
	part.has = keep
	part.health.fill(1.0)
	game.hand.left = left
	return got.area

func run() -> void:
	for f in 5:
		await process_frame
	game.set_process(false)
	var part: Dictionary = game.hand.parts.forearm_r
	var share := [0.0, 0.0, 0.0]
	for i in part.has.size():
		if part.has[i]:
			share[part.kind[i]] += part.share[i]
	check(share[0] > share[1] and share[1] > 0.0 and share[2] > 0.0, "the forearm has soft, rooted and hardened growth")
	check(game.hand.parts.torso.kind.count(2) > 0 and game.hand.parts.hand_r.kind.count(0) > game.hand.parts.hand_r.kind.size() / 2, "tough growth spreads further in, the first hand stays gentle")
	check(game.region.mark >= 0, "there is something buried")
	var hands := lifted(20.0, "grab")
	var scraper := lifted(20.0, "scraper")
	check(hands > 0.0 and hands < 16.0 and scraper > hands * 1.2, "crust resists hands (%.1f m2 for 20 of effort) and yields to a scraper (%.1f)" % [hands, scraper])
	var magic: int = game.magic
	var n: Vector3 = part.normals[game.region.mark]
	for k in 80:
		game.scrape(game.region.spot() + Vector3((k % 9 - 4) * 0.6, 0, (k / 9 - 4) * 0.6), 1.6, n)
	game.region.update(1.0)
	check(game.region.found and game.magic == magic + 250, "clearing the spot reveals the mark and pays for it")
	for i in part.has.size():
		if part.has[i] and part.side[i] == 0 and i % 2 == 0:
			game.hand._clear(part, i, true)
	for i in game.hand.parts.upperarm_r.has.size():
		if game.hand.parts.upperarm_r.has[i] and i % 2 == 0:
			game.hand._clear(game.hand.parts.upperarm_r, i, true)
	game.region.update(1.0)
	check(game.region.stirred, "he stirs once the arm is well begun")
	for f in 300:
		game.region.update(1.0 / 60.0)
	check(game.hand.parts.hand_r.lifter.basis.is_equal_approx(Basis.IDENTITY), "and his hand settles back where it was")
	game.autosave = true
	game.save_game()
	game.region.found = false
	game.region.stirred = false
	check(game.load_game() and game.region.found and game.region.stirred, "the mark and the stir are remembered")
	for f in ["user://region_test.json", "user://region_test.json.bak"]:
		DirAccess.remove_absolute(f)
	print("RESULT %d failures" % failures)
	quit()
