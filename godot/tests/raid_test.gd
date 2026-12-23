extends SceneTree
## A whole gargoyle raid, start to finish. Run it at twenty frames a second:
##   godot --headless --path . --fixed-fps 20 -s res://tests/raid_test.gd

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

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.guardian = 1
	root.add_child(game)
	await wait(3)
	game.tutorial.step = -1
	await gargoyles()
	# they come by themselves, and never once he is awake
	var raid: Node3D = game.raid
	raid.on = true
	raid._in = 0.5
	await wait(20)
	check(raid.active, "they come back by themselves")
	game.awake = true
	for n in 60 * 20:
		await process_frame
		if not raid.active:
			break
	check(not raid.active, "when he wakes they turn and flee")
	raid._in = 0.5
	await wait(40)
	check(not raid.active, "and they never come again")
	print("RESULT %d failures" % failures)
	quit(failures)

## The gargoyles: a whole raid, and everything back as it was.
func gargoyles() -> void:
	var raid: Node3D = game.raid
	var folk: Array = game.scenery.town.folk
	var before: Array = folk.map(func(one): return one.mood)
	var had := [game.magic, game.power, game.sack, game.hand.overall()]
	var at: Vector3 = game.player.position
	game.player.position = Vector3(52, 0.2, -84)
	check(raid.strength() > 4, "while he is covered, %d come" % raid.strength())
	raid.begin()
	check(raid.active and raid.flock.size() == raid.strength(), "the gargoyles come")
	var most := 0
	var carried := false
	for n in 110 * 20:
		await process_frame
		most = maxi(most, folk.filter(func(one): return one.mood in ["hide", "cower"]).size())
		carried = carried or raid.flock.any(func(g): return g.carrying != null)
		if not raid.active:
			break
	check(most > folk.size() * 0.7, "the people run indoors (%d of %d)" % [most, folk.size()])
	check(raid.torn > 0 and raid._holes.size() == raid.torn, "%d roofs are torn" % raid.torn)
	check(carried and raid.stolen.size() == 1 and not raid.stolen[0].visible, "one takes a hen")
	check(not raid.active and raid.flock.is_empty(), "then they fly off")
	check([game.magic, game.power, game.sack, game.hand.overall()] == had, "and nothing of yours is touched")
	await wait(20 * 50)
	var after: Array = folk.map(func(one): return one.mood)
	check(after == before and folk.all(func(one): return one.visible), "the people come out and go on with their day")
	game.player.position = at
