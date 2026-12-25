extends SceneTree
## Walks into the stand, every house and everything rebuilt in the town, from all
## sides, and jumps at them too. The eye must never come inside anything drawn.
##   godot --headless --path godot --fixed-fps 30 -s res://tests/solid_test.gd

const SEEN := 1 << 9              # a layer only this test uses: what is drawn, exactly
var game: Node
var failures := 0
var skipped := 0
var eye := PhysicsShapeQueryParameters3D.new()

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)

## Every drawn wall near here as an exact surface. Leaves are leaves: not counted.
func draw_solid(root_: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = SEEN
	body.collision_mask = 0
	for mesh: MeshInstance3D in root_.find_children("*", "MeshInstance3D", true, false):
		var mat := mesh.mesh.surface_get_material(0) as ShaderMaterial if mesh.mesh is ArrayMesh and mesh.mesh.get_surface_count() > 0 else null
		if mat == null or not mat.shader.resource_path.ends_with("town.gdshader") or mesh.visibility_range_begin > 0.0 or mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var shape := CollisionShape3D.new()
		var form: ConcavePolygonShape3D = mesh.mesh.create_trimesh_shape()
		form.backface_collision = true
		shape.shape = form
		shape.transform = mesh.global_transform
		body.add_child(shape)
	root.add_child(body)
	return body

func inside() -> bool:
	eye.transform = Transform3D(Basis(), game.player.camera.global_position)
	return not game.get_world_3d().direct_space_state.intersect_shape(eye, 1).is_empty()

## Has he been put down with his body in a wall? Nobody walks into that.
func wedged() -> bool:
	var player: CharacterBody3D = game.player
	var body := PhysicsShapeQueryParameters3D.new()
	for owner_id in player.get_shape_owners():
		body.shape = player.shape_owner_get_shape(owner_id, 0)
		body.transform = player.global_transform * player.shape_owner_get_transform(owner_id)
		body.transform.origin.y += 0.15           # the ground does not count
		body.collision_mask = player.collision_mask
		body.exclude = [player.get_rid()]
		if not player.get_world_3d().direct_space_state.intersect_shape(body, 1).is_empty():
			skipped += 1
			return true
	return false

## Sixteen ways in. Returns from where it went wrong.
func besiege(at: Vector3, far: float) -> Array:
	var bad: Array = []
	for n in 16:
		var way := Vector3(sin(n * TAU / 16.0), 0, cos(n * TAU / 16.0))
		game.player.let_go()
		game.player.position = at + way * far + Vector3(0, 0.1, 0)
		game.player.velocity = Vector3.ZERO
		await physics_frame
		if inside() or wedged():                 # another house stands there
			continue
		game.player.look_at(Vector3(at.x, game.player.global_position.y, at.z) + way.cross(Vector3.UP) * (0.9 if n % 2 == 0 else -0.6))
		game.player.rotation = Vector3(0, game.player.rotation.y, 0)
		key(KEY_W, true)
		if n % 3 == 0:
			key(KEY_SPACE, true)
		for k in 48:
			await physics_frame
			if inside():
				bad.append("%d deg, %s" % [n * 22, (game.player.camera.global_position - at).snapped(Vector3.ONE * 0.1)])
				break
		key(KEY_W, false)
		key(KEY_SPACE, false)
	return bad

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://none.json"
	var land := int(OS.get_environment("LAND")) if OS.get_environment("LAND") != "" else 1
	game.guardian = land
	root.add_child(game)
	for n in 6:
		await physics_frame
	game.raid.on = false
	game.tutorial.step = -1
	var ball := SphereShape3D.new()
	ball.radius = 0.13                           # wider than the nearest thing the camera draws
	eye.shape = ball
	eye.collision_mask = SEEN
	game.owned["sprint"] = true
	var stand := draw_solid(game.stands.frames[0])
	check((await besiege(game.bench, 6.5)).is_empty(), "nobody walks into Bodkin's stand")
	stand.queue_free()
	var other := 3 + land
	stand = draw_solid(game.stands.frames[other])
	check((await besiege(game.stands.spots[other][0], 6.5)).is_empty(), "nor into an empty one")
	var in_reach := 0
	game.player.position = game.keeper.to_global(Vector3(0.3, 0.1, 4.0))
	game.player.look_at(game.player.global_position - game.keeper.global_basis.z)
	key(KEY_W, true)
	for n in 45:
		await physics_frame
	key(KEY_W, false)
	in_reach = int(game.near_bench())
	check(in_reach == 1 and game.keeper.to_local(game.player.global_position).z > 0.9, "you stop at the counter, close enough to speak to him")
	stand.queue_free()
	if land == 1:
		var town: Node3D = game.scenery.town
		var all := draw_solid(town)
		var wrong: Array = []
		var from := int(OS.get_environment("PART")) if OS.get_environment("PART") != "" else 0
		for n in range(from, town.homes.size(), 3):
			for bad: String in await besiege(town.homes[n].at, 6.6):
				wrong.append("house %d: %s" % [n, bad])
		check(wrong.is_empty(), "nor into the houses (every third of %d, from %d) %s" % [town.homes.size(), from, wrong.slice(0, 8)])
		if from == 0:
			var ruins := draw_solid(game.village)
			wrong.clear()
			for k in 6:
				for bad: String in await besiege(game.village.PLOTS[k], 7.5):
					wrong.append("ruin %d: %s" % [k, bad])
			check(wrong.is_empty(), "nor through the ruins %s" % [wrong.slice(0, 8)])
			ruins.queue_free()
			game.village.grow(10, true)
			await physics_frame
			await physics_frame
			draw_solid(game.village)
			wrong.clear()
			for k in 6:
				for bad: String in await besiege(game.village.PLOTS[k], 8.5):
					wrong.append("%s: %s" % [game.village.STAGES[k].name, bad])
			check(wrong.is_empty(), "nor into what the town rebuilds %s" % [wrong.slice(0, 8)])
		all.queue_free()
	print("RESULT note: %d wedged starts left out" % skipped)
	print("RESULT %d failures" % failures)
	quit(mini(failures, 1))
