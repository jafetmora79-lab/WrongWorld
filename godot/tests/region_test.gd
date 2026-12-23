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

## How many uses of a tool it takes to lift the point under the mark.
func uses_needed(power: float, tool: String) -> int:
	var part: Dictionary = game.hand.parts.forearm_r
	var keep: PackedByteArray = part.has.duplicate()
	var left: Array = game.hand.left.duplicate(true)
	var i: int = game.region.mark
	var n := 0
	while part.has[i] and n < 40:
		n += 1
		game.scrape(game.region.spot(), 0.8, part.normals[i], Callable(), {"power": power, "tool": tool, "stamp": 1000 * n + int(power * 100)})
	part.has = keep
	part.health.fill(1.0)
	game.hand.left = left
	return n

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
	var other: PackedByteArray = game.hand.parts.leg_l.kind
	check(other.count(0) == other.size(), "other regions are unchanged")
	check(game.region.mark >= 0, "there is something buried")
	var hands := uses_needed(1.0, "grab")
	var scraper := uses_needed(2.2, "scraper")
	check(hands >= 5 and scraper <= 2, "crust resists hands (%d grabs) and yields to a scraper (%d)" % [hands, scraper])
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
