extends SceneTree
## The opening film from end to end, and left in the middle of every shot.
##   godot --headless --path godot --fixed-fps 30 -s res://tests/film_test.gd

const Tale := preload("res://slice/tale.gd")
const SAVE := "user://film_test.json"
var game: Node
var failures := 0
var _lies: Transform3D           # how he lies in the game

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	failures += int(not ok)

func wait(frames: int) -> void:
	for n in frames:
		await process_frame

func _initialize() -> void:
	run()

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = SAVE
	game.autosave = false
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
	if game.plan != null:
		game.plan.finish()
	await wait(4)
	_lies = game.hand.transform
	game.play_intro(true)
	game.intro.begin()
	var told := {}
	var spoken := 0
	while game.intro != null:                    # all of it, at its own pace
		told[Tale.SCENES[Tale.at(game.intro.time)[0]].name] = true
		spoken = maxi(spoken, game.intro._line.text.count("\n") + 1)
		await process_frame
	check(told.size() == Tale.SCENES.size() and spoken <= 2, "every scene is played, with two lines of words at most")
	# left in the middle of any shot, over a game already begun: nothing of it is changed
	var spot: Vector3 = game.hand.find_moss(0, game.player.position)
	game.hand.scrape(spot, 2.6, Vector3.UP)
	await wait(60)
	var share: float = game.hand.clean_share(0, 0)
	var wizard: Vector3 = game.scenery.wizard.position
	for n in Tale.SCENES.size():
		for t: float in Tale.SCENES[n].shots:
			game.play_intro(true)
			game.intro.jump(n + 1)
			game.intro.time += t + 0.4
			await wait(5)
			game.intro.finish()
			await wait(4)
			var home: bool = game.hand.transform.is_equal_approx(_lies) and game.hand._sat == 0.0 and game.scenery.wizard.position.distance_to(wizard) < 0.1
			var seen: bool = game.village.visible and not game.mossy.bare and not game.board.wanted.visible and game.day.held < 0.0 and game.cleaning.arms.visible and game.hud.visible
			var same: bool = absf(game.hand.clean_share(0, 0) - share) < 0.0001 and game.player.camera.current and not game.player.frozen and game.music.under == 1.0
			check(home and seen and same, "left in %s at %.1f, everything is as it was" % [Tale.SCENES[n].name, t + 0.4])
	print("RESULT %d failures" % failures)
	game.queue_free()
	await wait(3)
	quit(failures)
