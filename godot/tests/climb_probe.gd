extends SceneTree
## Walks into many places round the giant holding W and reports how climbing goes:
##   godot --headless --path godot --fixed-fps 60 -s res://tests/climb_probe.gd

const Giant := preload("res://slice/giant.gd")
const Climber := preload("res://slice/climber.gd")

var giant: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	run()

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func wait(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	giant = Giant.new()
	root.add_child(giant)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	player = Climber.new()
	player.owned = {"climb1": true, "climb3": true, "climb2": true}
	for flag in OS.get_cmdline_user_args():
		player.owned[flag] = true
	root.add_child(player)
	await wait(3)
	var total := 0
	var climbed := 0
	var stuck := 0
	var topped := 0
	for a in Giant.AREAS.size():
		var centre: Vector3 = giant.centre(a)
		for dir in 8:
			var out := Vector3(cos(dir * TAU / 8.0), 0, sin(dir * TAU / 8.0))
			# step in from outside until stone is close, standing in the open
			var start := Vector3.INF
			for d in range(70, 2, -1):
				var p: Vector3 = centre + out * float(d)
				var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 1.2, p.z), Vector3(p.x, 1.2, p.z) - out * 2.0, 2)
				var hit := root.world_3d.direct_space_state.intersect_ray(q)
				if hit.is_empty() or hit.normal.y > 0.68 or hit.normal.y < -0.55:
					continue
				var at: Vector3 = hit.position + out * 1.0
				var above := PhysicsRayQueryParameters3D.create(Vector3(at.x, 0.3, at.z), Vector3(at.x, 2.5, at.z), 2)
				above.hit_back_faces = true
				if root.world_3d.direct_space_state.intersect_ray(above).is_empty():
					start = at
					break
			if start == Vector3.INF:
				continue
			total += 1
			player.let_go()
			player.position = Vector3(start.x, 0.05, start.z)
			player.velocity = Vector3.ZERO
			player.rotation.y = atan2(out.x, out.z)
			player.camera.rotation = Vector3.ZERO
			await wait(2)
			var top := 0.0
			var last := player.position
			var still := 0
			var grabbed := false
			key(KEY_W, true)
			for i in 360:
				await physics_frame
				grabbed = grabbed or player.state == Climber.CLIMB
				top = maxf(top, player.position.y)
				if OS.get_environment("TRACE") == "%d_%d" % [a, dir] and i % 6 == 0:
					print("TRACE ", i, " ", player.position.snappedf(0.1), " n ", player.normal.snappedf(0.01), " s ", player.state)
				if player.state == Climber.CLIMB and player.position.distance_to(last) < 0.01:
					still += 1
				last = player.position
				if grabbed and player.state == Climber.WALK and player.is_on_floor() and player.position.y > 2.5:
					break
			key(KEY_W, false)
			await wait(30)
			if grabbed:
				climbed += 1
			if still > 180:
				stuck += 1
			var standing: bool = player.state == Climber.WALK and player.is_on_floor() and player.position.y > 2.0
			if standing:
				topped += 1
			print("CLIMB %-16s dir %d  top %5.1f  end y %5.1f  %s%s" % [Giant.AREAS[a].name, dir, top, player.position.y,
				["walk", "climb", "mantle", "pull"][player.state], "  STUCK" if still > 180 else ""])
	print("SUMMARY tried %d grabbed %d stuck %d ended standing on him %d" % [total, climbed, stuck, topped])
	quit()
