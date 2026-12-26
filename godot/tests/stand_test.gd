extends SceneTree
## Bodkin's stands: empty until you come, one of him, and work to do when you look away.

var game: Node
var failures := 0

func _init() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failures += 0 if ok else 1

func wait(n: int) -> void:
	for i in n:
		await process_frame

func run() -> void:
	seed(3)
	for land in [1, 2]:
		await one_land(land)
	print("RESULT %d failures" % failures)
	quit(1 if failures else 0)

func one_land(land: int) -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.guardian = land
	game.save_path = "user://stand_test.json"
	root.add_child(game)
	await wait(4)
	game.tutorial.skip()
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	game.surprise.on = false
	game.player.set_physics_process(false)
	await wait(5)
	var stands: Node3D = game.stands
	var keeper: Node3D = game.keeper
	var you: Node3D = game.player
	check(stands.spots.size() == 8 and stands.frames.size() == 8, "%s has eight stands" % game.hand.title())
	check(stands.here and stands.at == 0, "he starts in the one by the wizard")

	# ---- room for all of them ----
	var bad: Array = []
	var space := root.world_3d.direct_space_state
	var room := BoxShape3D.new()
	room.size = Vector3(4.2, 2.4, 6.5)
	for n in stands.spots.size():
		var ground := Transform3D(Basis(Vector3.UP, stands.spots[n][1]), stands.spots[n][0])
		var ask := PhysicsShapeQueryParameters3D.new()
		ask.shape = room
		ask.transform = ground * Transform3D(Basis(), Vector3(0, 1.6, 4.4))
		ask.exclude = [you.get_rid()]
		var hits := space.intersect_shape(ask).filter(func(h): return not stands.is_ancestor_of(h.collider))
		if not hits.is_empty() and n > 0:
			bad.append([n, hits.map(func(h): return h.collider.get_parent().name)])
		for c: Vector3 in game.cauldrons:
			if c.distance_to(stands.spots[n][0]) < 6.0:
				bad.append([n, "cauldron"])
	check(bad.is_empty(), "there is room to walk up to every one %s" % [bad])

	# ---- he comes and goes ----
	you.global_position = stands.spots[0][0] + Vector3(200, 0.1, 0)
	await wait(30)
	check(not stands.here and not stands.shop.visible and not game.near_bench(), "far away, the stand is empty")
	var met := 0
	var sold := 0
	for n in range(1, 8):
		var ground := Transform3D(Basis(Vector3.UP, stands.spots[n][1]), stands.spots[n][0])
		you.global_position = ground * Vector3(0, 0.1, 18.0)
		await wait(3)
		var early: bool = stands.here
		you.global_position = ground * Vector3(0.3, 0.1, 12.0)
		await wait(2)
		var puffed: bool = stands._smoke.emitting and keeper._body.scale.x < 0.3
		await wait(110)
		var whole: bool = stands.here and stands.at == n and keeper.global_position.distance_to(stands.spots[n][0]) < 0.01 and is_equal_approx(keeper._body.scale.x, 1.12) and is_equal_approx(keeper._cat.scale.x, 1.12)
		whole = whole and game.rack.hung.values().all(func(t): return t.scale.is_equal_approx(t.get_meta("full")))
		if not early and puffed and whole:
			met += 1
		you.global_position = ground * Vector3(0.3, 0.1, 2.3)
		await wait(2)
		if game.near_bench():
			game.open_shop()
			sold += int(game.shop.visible and game.shop.counter.active)
			await wait(4)
			game.close_shop()
			await wait(60)
	check(met == 7, "at every other stand he appears in a puff, with all he has (%d of 7)" % met)
	check(sold == 7, "and trades there (%d of 7)" % sold)
	check(stands.shop.get_children().has(keeper) and game.bench == stands.spots[7][0], "there is only one of him")

	# ---- at once ----
	you.global_position = Vector3(200, 0.1, 0)
	await wait(30)
	var near := Transform3D(Basis(Vector3.UP, stands.spots[3][1]), stands.spots[3][0])
	you.global_position = near * Vector3(0.3, 0.1, 2.3)
	await wait(2)
	game.open_shop()
	check(game.shop.visible and is_equal_approx(keeper._body.scale.x, 1.12), "whoever is quick does not have to wait for him")
	await wait(4)
	game.close_shop()
	await wait(60)

	# ---- what he does with himself ----
	you.global_position = near * Vector3(0.5, 0.1, 4.0)
	you.rotation.y = near.basis.get_euler().y + PI      # your back to him
	you.camera.rotation.x = 0.0
	keeper._polite = 0.0
	var wiped := 0
	var looked := 0
	var off := 0.0
	var low := 0.0
	var many := 0
	var moved := {}
	for n in 60 * 45:
		await process_frame
		if keeper._cloth.visible:
			wiped += 1
			moved[snappedf(keeper._cloth.position.x, 0.2)] = true
			var hand: Vector3 = keeper.to_local(keeper._body.at("HandR"))
			if keeper._on_task > 0.6 and keeper._goal.distance_to(keeper._place) < 0.03:
				off = maxf(off, (hand - keeper._cloth.position).length())
				low += hand.y; many += 1
		looked += int(keeper._held != null)
	check(wiped > 300 and moved.size() >= 3, "with your back turned he wipes the counter from end to end (%d places)" % moved.size())
	check(off < 0.30, "with the cloth under his hand (%.2f m off, on average %.2f high)" % [off, low / maxf(many, 1) - 1.0])
	check(looked > 100, "and looks over his wares")
	you.camera.look_at(keeper._body.global_position + Vector3(0, 1.4, 0))
	await wait(70)
	check(keeper._polite > 0.0 and not keeper._cloth.visible, "look at him and he looks up")
	await wait(60 * 9)
	check(keeper._polite <= 0.0, "but he does not stare all day")
	game.queue_free()
	await wait(3)
