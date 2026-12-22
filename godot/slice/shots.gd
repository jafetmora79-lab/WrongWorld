extends SceneTree
## Screenshots:  godot -s res://slice/shots.gd  (OUT sets the folder)
const Upgrades := preload("res://slice/upgrades.gd")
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

func look(from: Vector3, to: Vector3) -> void:
	game.player.frozen = true
	game.player.position = from
	game.player.rotation.y = atan2(-(to.x - from.x), -(to.z - from.z))
	game.player.camera.rotation = Vector3(atan2(to.y - from.y - 1.65, Vector2(to.x - from.x, to.z - from.z).length()), 0, 0)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	await frames(10)
	game._message.text = ""
	if OS.get_environment("LATE") != "":
		await late()
		return
	# every tool in the hand, against the same piece of him
	var target := Vector3(46, 3, -8)
	for n in Upgrades.EQUIPMENT.size():
		game.tool = n
		game.cleaning.show_tool()
		look(Vector3(55, 1.2, -19), target)
		await frames(3)
		await save("tool_%02d_%s" % [n, Upgrades.EQUIPMENT[n].id])
	await late()

func late() -> void:
	# the menu
	game.workshop_seen = true
	game.magic = 900
	game.owned["sprint"] = true
	game.open_shop()
	for c in 4:
		game.shop.show_category(c)
		await frames(3)
		await save("menu_%d" % c)
	game.close_shop()
	# on the wall, with a scraper
	game.owned["climb1"] = true
	game.owned["climb2"] = true
	game.tool = 2
	game.cleaning.show_tool()
	var from := Vector3.INF
	var mid: Vector3 = game.hand.centre(0)
	for dir in 8:
		var out := Vector3(cos(dir * TAU / 8.0), 0, sin(dir * TAU / 8.0))
		for d in range(45, 2, -1):
			var p := Vector3(mid.x, 1.2, mid.z) + out * float(d)
			var q := PhysicsRayQueryParameters3D.create(p, p - out * 2.0, 2)
			var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
			var ahead: Vector3 = p.lerp(mid, 0.5)
			if not hit.is_empty() and hit.normal.y < 0.68 and hit.normal.y > -0.5 and game.hand.height(ahead.x, ahead.z) > 3.0:
				from = hit.position + out * 1.0
				break
		if from != Vector3.INF:
			break
	assert(from != Vector3.INF)
	look(Vector3(from.x, 0.1, from.z), Vector3(mid.x, 1.75, mid.z))
	game.player.frozen = false
	key(KEY_W, true)
	for i in 45:
		await physics_frame
	key(KEY_W, false)
	await frames(20)
	game.player.camera.rotation.x = 0.25
	await frames(3)
	await save("climbing")
	# pixies at work
	game.player.let_go()
	for id in ["pixie1", "pixies", "bright", "swarm"]:
		game.owned[id] = true
	look(Vector3(58, 3.0, -24), Vector3(44, 3, -6))
	for i in 240:
		await process_frame
	await save("pixies")
	quit()
