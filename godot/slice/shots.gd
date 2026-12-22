extends SceneTree
## Screenshots of the slice:  godot -s res://slice/shots.gd  (OUT sets the folder)
var game: Node

func _initialize() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	root.add_child(game)
	run()

func shot(name_: String, from: Vector3, to: Vector3) -> void:
	var camera := Camera3D.new()
	camera.fov = 65.0
	camera.far = 900.0
	root.add_child(camera)
	camera.look_at_from_position(from, to)
	camera.make_current()
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + name_ + ".png")
	camera.queue_free()

## Cleans what a player could reach, nearest the fingertips first.
func clear(share: float) -> void:
	var z := -25.0
	while game.hand.clean_share(game.hand.settled_side()) < share and z < 6.0:
		for x in range(34, 63):
			for y in range(14, -1, -1):
				game.hand.scrape(Vector3(x, y, z), 1.1, Vector3.UP)
		z += 1.0

func run() -> void:
	for i in 20:
		await process_frame
	game._message.text = ""
	print("AREA palm=", game.hand.total[0], " back=", game.hand.total[1])
	await shot("0_giant", Vector3(150, 95, -120), Vector3(5, 0, -5))
	await shot("0b_valley", Vector3(95, 12, -75), Vector3(20, 8, 0))
	var view := Vector3(70, 30, -36)
	var at := Vector3(47, 3, -9)
	await shot("1_covered", view, at)
	await shot("4_face", Vector3(34, 55, 20), Vector3(0, 22, 52))
	clear(0.5)
	await shot("2_partly", view, at)
	clear(0.95)
	await shot("3_clean_top", view, at)
	game.upgrade()
	game.tool = 3
	game._show_tool()
	game.player.position = Vector3(55, 14.0, -10)
	game.player.rotation.y = PI / 2.0
	game.player.camera.rotation.x = -0.55
	game.player.camera.make_current()
	for i in 30:
		await process_frame
	game.stroke()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/5_rake.png")
	game.hand.pose(0.5, 1.0)
	await shot("6_turning", WATCH + Vector3(0, 9, 0), Vector3(46, 9, -9))
	game.hand.pose(1.0)
	await shot("7_underside", view, at)
	quit()

const WATCH := Vector3(82, 0.1, -32)
