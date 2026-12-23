extends SceneTree
## Screenshots of the big moments, for looking at.

var game: Node

func _initialize() -> void:
	run()

func open(guardian: int) -> void:
	if game != null:
		game.queue_free()
		await process_frame
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.guardian = guardian
	root.add_child(game)
	for i in 5:
		await process_frame

func shot(name_: String, from: Vector3, to: Vector3) -> void:
	game.player.frozen = true
	game.player.position = from - Vector3(0, 1.6, 0)
	for i in 3:
		await process_frame
	game.player.camera.look_at_from_position(from, to)
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/%s.png" % name_)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("OUT"))
	await open(1)
	game._message.text = ""
	await shot("g1_growth", Vector3(22, 24, -46), Vector3(12, 8, -28))
	game.hand.sit(1.0)
	game.hand.turns[6] = 1
	await shot("g1_sat_front", Vector3(70, 45, -85), Vector3(0, 30, -5))
	await shot("g1_sat_back", Vector3(42, 30, 45), Vector3(0, 24, -8))
	game.grow_village(true)
	game.village.grow(20, true)
	await shot("village", Vector3(70, 20, -34), Vector3(84, 2, -76))
	await open(2)
	await shot("g2_front", Vector3(80, 48, -110), Vector3(0, 12, -5))
	await shot("g2_side", Vector3(105, 34, 20), Vector3(0, 12, 0))
	game.hand.turns = [1, 1, 1, 1, 0, 0, 1]
	for a in 7:
		if game.hand.can_turn(a):
			game.hand.pose(a, 1.0)
	await shot("g2_out", Vector3(90, 62, -110), Vector3(0, 8, -5))
	await shot("g2_near", Vector3(20, 18, -110), Vector3(0, 12, -65))
	quit()
