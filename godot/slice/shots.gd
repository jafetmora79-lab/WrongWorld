extends SceneTree
## Screenshots:  godot -s res://slice/shots.gd  (OUT sets the folder)
var game: Node

func _initialize() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	root.add_child(game)
	run()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + name_ + ".png")
	print("SHOT ", name_)

func clean(a: int, share: float) -> void:
	var hand = game.hand
	var side: int = hand.settled_side(a)
	for label in hand.AREAS[a].parts:
		var part: Dictionary = hand.parts[label]
		var held: Transform3D = part.node.global_transform
		for i in part.vertices.size():
			if i % 200 == 0 and hand.clean_share(a, side) >= share:
				return
			if part.has[i] and part.side[i] == side:
				hand.scrape(held * part.vertices[i], 1.3, held.basis * part.normals[i])

func look(from: Vector3, to: Vector3) -> void:
	game.player.frozen = true
	game.player.position = from
	game.player.rotation.y = atan2(-(to.x - from.x), -(to.z - from.z))
	game.player.camera.rotation = Vector3(atan2(to.y - from.y - 1.65, Vector2(to.x - from.x, to.z - from.z).length()), 0, 0)

func run() -> void:
	await frames(10)
	game._message.text = ""
	# the vacuum on the chest
	clean(6, 0.25)
	game.tool = 6
	game._show_tool()
	look(Vector3(2, 25, 0), Vector3(0, 20, 18))
	await frames(4)
	await save("a_vacuum")
	game.tool = 13
	game._show_tool()
	for pixie in game._pixies:
		pixie.node.position = game.player.position + Vector3(randf_range(-6, 6), randf_range(1, 4), randf_range(4, 14))
	game._cooldown = 0.0
	game.wave()
	await frames(5)
	await save("b_staff")
	# a turned leg, and the body map part restored
	clean(0, 1.0)
	clean(1, 0.6)
	clean(4, 0.95)
	clean(5, 0.3)
	game.hand.turns[4] = 1
	game.hand.pose(4, 1.0)
	look(Vector3(70, 26, -95), Vector3(8, 6, -40))
	await frames(6)
	await save("c_leg_turned")
	for a in game.hand.AREAS.size():
		clean(a, 1.0)
		game.finished[a] = [true, true]
	game.player.frozen = false
	game.wake()
	game._ending_time = 7.5
	await frames(2)
	await save("d_eyes")
	game._ending_time = 15.0
	await frames(2)
	await save("e_ending")
	quit()
