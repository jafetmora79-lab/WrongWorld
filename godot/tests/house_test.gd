extends SceneTree
## The mossy houses: the coat on them, cleaning, thanks, the cottage, saving, the broom.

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

func start(land: int, keep := false) -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = "user://house_test.json"
	if not keep:
		for tail in ["", ".bak"]:
			if FileAccess.file_exists(game.save_path + tail):
				DirAccess.remove_absolute(game.save_path + tail)
	game.autosave = false
	game.guardian = land
	root.add_child(game)
	await wait(4)
	game.tutorial.skip()
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	game.raid.on = false
	game.surprise.on = false
	await wait(4)

func close() -> void:
	for n in 260:
		await process_frame
		if game.reading.on:
			game.reading.close()
		elif game.speech.on:
			game.speech.go_on()
		elif not game.mossy.owners.waiting.is_empty() and game.mossy.owners.people.has(game.mossy.owners.waiting[0]):
			visit(game.mossy.owners.waiting[0])
			if n % 10 == 0:
				game.interact()

## You go and stand before whoever waits at that house.
func visit(key: String) -> void:
	var one: Node3D = game.mossy.owners.people[key]
	game.player.global_position = one.stand_at + one.global_basis.z * 1.6 + Vector3(0, 0.1, 0)

func run() -> void:
	seed(3)
	await start(1)
	var mossy: Node = game.mossy
	var town: Node = game.scenery.town

	# ---- the coat ----
	var from := Time.get_ticks_msec()
	mossy.clothe_all()
	print("     clothing them all took %d ms" % (Time.get_ticks_msec() - from))
	var least := INF
	var most := 0.0
	var sum := 0.0
	var tris := 0
	for one: Dictionary in mossy.homes.values():
		least = minf(least, one.all)
		most = maxf(most, one.all)
		sum += one.all
		tris += one.nodes[0].mesh.surface_get_array_index_len(0) / 3
	print("     %d houses, %.0f to %.0f m2, %.0f in all, %d triangles a layer" % [mossy.homes.size(), least, most, sum, tris])
	check(mossy.homes.size() == town.homes.size() and least > 25.0, "every house is mossy")
	check(mossy.homes.cottage.all > sum / mossy.homes.size(), "and the empty one more than most")
	var wrong := 0
	for one: Dictionary in mossy.homes.values():
		var plan: Dictionary = mossy._plans[one.home.look]
		for q in range(0, plan.quads.size(), 3):
			var a: Vector3 = plan.points[plan.quads[q]]
			var b: Vector3 = plan.points[plan.quads[q + 1]]
			var c: Vector3 = plan.points[plan.quads[q + 2]]
			if (c - a).cross(b - a).dot(plan.normals[plan.quads[q]]) < 0.0:
				wrong += 1
	check(wrong < 300, "its outside faces out (%d turned)" % wrong)

	# ---- nobody says a word ----
	check(not mossy.working() and mossy.share("0") == 0.0, "nothing points at them before you begin")

	# ---- cleaning ----
	var one: Dictionary = mossy.homes["3"]
	var h: Dictionary = one.home
	game.player.set_physics_process(false)
	game.player.global_position = h.root.global_transform * Vector3(h.wide * 0.25, 0.1, h.deep * 0.5 + 1.8)
	await wait(2)
	var plan: Dictionary = mossy._plans[h.look]
	var spot := -1
	for i in one.has.size():
		if one.has[i] == 1 and plan.normals[i].z > 0.9 and plan.points[i].y < 1.2:
			spot = i
			break
	check(spot >= 0, "there is moss at the foot of its front")
	var at: Vector3 = h.root.global_transform * plan.points[spot]
	var out: Vector3 = h.root.global_transform.basis * plan.normals[spot]
	var before: float = one.left
	var bite := {"left": 1.0, "size": 1.0, "tool": "scraper", "eye": at + out * 1.5}
	var got: Dictionary = game.scrape(at, 0.6, out, Callable(), bite)
	check(got.area > 0.0 and is_equal_approx(before - one.left, got.area), "what comes off it goes in the bag (%.2f m2)" % got.area)
	check(bite.left < 0.05 or got.tough == 0, "one use does one use's work")
	await wait(2)
	check(mossy.working() and mossy.last == "3", "the board follows you while you are at it")
	# aim: where you look is the wall itself
	var camera: Camera3D = game.player.camera
	camera.look_at(at)
	var hit: Dictionary = game.mossy.refine(game.ray(at + out * 1.5, at - out), at + out * 1.5)
	check(not hit.is_empty() and hit.position.distance_to(at) < 0.35, "you aim at the wall you see")

	# ---- up the wall with sticky boots, past the eaves and on to the roof ----
	var you: CharacterBody3D = game.player
	var before_boots: Dictionary = game.owned.duplicate()
	for row: Dictionary in game.Upgrades.goods(1):
		game.owned[row.id] = true
	you.let_go()
	you.global_position = h.root.global_transform * Vector3(-h.wide * 0.5 - 1.2, 0.1, 0.4)
	you.rotation = Vector3(0, h.turn - PI * 0.5, 0)
	camera.rotation = Vector3(0.5, 0, 0)
	you.set_physics_process(true)
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	var top := 0.0
	for n in 600:
		await process_frame
		top = maxf(top, you.global_position.y)
	w = w.duplicate()
	w.pressed = false
	Input.parse_input_event(w)
	print("     climbed to %.1f m; the eaves are at %.1f, the ridge at %.1f" % [top, h.roof[0], h.roof[0] + h.roof[2]])
	check(top > h.roof[0], "you can climb on to the roof")
	you.set_physics_process(false)
	you.let_go()
	game.owned.clear()
	game.owned.merge(before_boots)

	# ---- saving a half-clean house ----
	for n in 30:
		game.scrape(at + Vector3(0, 0.1 * n, 0), 1.6, out, Callable(), {})
	var share: float = mossy.share("3")
	var state: Dictionary = JSON.parse_string(JSON.stringify(mossy.save_state()))
	check(state.part.has("3") and share > 0.05, "a half-clean house is in the save (%d%%)" % int(share * 100))
	mossy.load_state(state)
	mossy._clothe(one)
	check(absf(mossy.share("3") - share) < 0.002, "and comes back as it was")
	state.part["3"].many = 5
	mossy.load_state(state)
	mossy._clothe(one)
	check(mossy.share("3") >= share - 0.001, "even if the house is ever drawn anew")

	# ---- the last scraps go by themselves, at 96% ----
	check(is_equal_approx(game.DONE_CLEAN, 0.96), "the rest comes off at 96%")
	var purse: int = game.magic
	one.left = one.all * 0.06
	one.dirty = true
	await wait(2)
	check(not mossy.clean("3"), "not at 94%")
	one.left = one.all * 0.039
	one.dirty = true
	await wait(2)
	check(mossy.clean("3") and game.golden.busy(), "at 96% it is clean, and lights up")
	check(mossy.owners.waiting.is_empty(), "thanks wait for the burst")
	# ---- the owner ----
	while mossy.owners.waiting.is_empty():
		await process_frame
	var owner_: Node3D = mossy.owners.people["3"]
	purse = game.magic
	check(owner_.visible and owner_._full > 0.0 and not game.reading.on, "%s comes out with a parcel; nothing pops up by itself" % mossy.owners.title("3"))
	check(game.magic == purse and mossy._families() == 0, "and nothing is yours yet")
	game.player.global_position = h.root.global_transform * Vector3(0, 0.1, h.deep * 0.5 + 12.0)
	await wait(240)
	var front: Vector3 = h.root.global_transform.affine_inverse() * owner_.global_position
	check(front.z > h.deep * 0.5 + 1.2 and front.z < h.deep * 0.5 + 4.0 and absf(front.x) < h.wide * 0.5 + 1.5, "they stand before their house %s" % front.snapped(Vector3.ONE * 0.1))
	check(mossy.owners.at_hand() == "", "too far to talk")
	state = JSON.parse_string(JSON.stringify(mossy.save_state()))
	mossy.load_state(state)
	await wait(30)
	check(mossy.owners.waiting == ["3"] and mossy.owners.people.has("3") and mossy.owners.people["3"]._full > 0.0, "they still wait after loading")
	visit("3")
	await wait(20)
	check(mossy.owners.at_hand() == "3" and game.hud._prompt_text.text == "Talk to " + mossy.owners.title("3"), "E talks to them")
	game.interact()
	check(game.speech.on and game.speech.box._name.text == mossy.owners.title("3") and game.player.frozen, "in a box with their name on it")
	await wait(30)
	for n in 6:
		game.speech.go_on() if game.speech.on else null
	check(game.reading.on and game.reading._title.text == "A woven rug" and game.magic > purse, "then you get it")
	check(mossy.owners.people["3"]._full == 0.0 and mossy.owners.waiting.is_empty(), "and their arms are empty")
	await wait(30)
	var card: Control = game.reading._panel
	check(card.size.x < 560.0 and card.size.y < 230.0, "on a small card %s" % card.size)
	await close()
	check(not game.player.frozen, "and you can go on")
	check(game.magic > purse, "the family thanks you with magic (%d)" % (game.magic - purse))
	check(not game.golden.busy() and game.golden.get_child_count() == 0, "and the glow has gone")
	check(one.nodes.is_empty() and one.smoking, "its chimney smokes")

	# ---- pie ----
	for key in ["5", "7"]:
		mossy._clothe(mossy.homes[key]) if not mossy.homes[key].has("coat") else null
		mossy.homes[key].left = 0.0
		mossy.homes[key].dirty = true
		await close()
	check(mossy.pie_day >= 0.0 and not mossy.pie.is_empty(), "three houses: a pie on a doorstep")
	game.player.global_position = mossy.pie.at + Vector3(0.8, 0, 0.8)
	check(mossy.at_pie(), "you can reach it")
	var sweet: float = game.raid.thanks
	game.interact()
	check(game.raid.thanks > sweet and mossy.pie.is_empty(), "and eat it")
	game.day.hour = 0.97
	await wait(2)
	game.day.hour = 0.01
	await wait(2)
	check(not mossy.pie.is_empty(), "there is another in the morning")

	# ---- the cottage ----
	var cottage: Node3D = town.cottage
	check(not cottage.mine and cottage._bolt.collision_layer == 1, "the cottage is shut")
	mossy.homes.cottage.left = 0.0
	mossy.homes.cottage.dirty = true
	while mossy.owners.waiting.is_empty():
		await process_frame
	await wait(3)
	check(not cottage.mine and mossy.owners.title("cottage") == "Osric's neighbour", "until his neighbour gives you the key")
	await close()
	game.player.global_position = cottage.to_global(Vector3(0, 0.1, 5.5))
	await wait(80)
	check(cottage.mine and cottage._bolt.collision_layer == 0, "clean, its door opens to you")
	var walk := 0
	game.player.rotation.y = cottage.TURN
	game.player.set_physics_process(true)
	Input.action_press("ui_up")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	while walk < 200 and not cottage.inside():
		walk += 1
		await process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.action_release("ui_up")
	check(cottage.inside(), "and you can walk in")
	check(cottage._gifts == 3, "the presents are there")
	check(cottage.things.is_empty() or cottage.things.size() < 3, "the racks are bare")
	for c in game.Upgrades.CATEGORIES.size():
		for row in game.Upgrades.list(c):
			if c < 4:
				game.owned[row.id] = true
	game.refresh()
	await wait(140)
	var missing: Array = []
	for group in 4:
		for row: Dictionary in game.Upgrades.goods(group):
			if row.price > 0 and not cottage.things.has(row.id):
				missing.append(row.id)
	check(missing.is_empty(), "everything you bought is on them (%d) %s" % [cottage.things.size(), missing])
	var off: Array = []
	for id: String in cottage.things:
		var p: Vector3 = cottage.things[id].at
		if absf(p.x) > 4.35 or absf(p.z) > 3.15 or p.y < 0.05 or p.y > 2.9:
			off.append(id)
		for other: String in cottage.things:
			if other > id and cottage.things[other].at.distance_to(p) < 0.2:
				off.append(id + "/" + other)
	check(off.is_empty(), "each in a place of its own %s" % [off])
	# take one
	var want := ""
	for id: String in cottage.things:
		if game.Upgrades.find(id).category == 0 and game.Upgrades.find(id).index != game.tool:
			want = id
			break
	game.player.set_physics_process(false)
	game.player.global_position = cottage.to_global(Vector3(cottage.things[want].at.x, 0.1, -1.7))
	game.player.rotation.y = cottage.TURN
	game.player.camera.look_at(cottage.to_global(cottage.things[want].at))
	check(cottage.aimed() == want, "you look at one")
	game.interact()
	await wait(3)
	check(game.Upgrades.EQUIPMENT[game.tool].id == want and not cottage.things[want].node.visible, "E takes it off its pegs (%s)" % want)
	# sleep
	game.player.global_position = cottage.to_global(Vector3(-2.9, 0.1, 1.5))
	game.player.camera.rotation.x = 0.0
	game.player.rotation.y = 0.0
	game.day.hour = 0.8
	await wait(30)
	check(cottage.at_bed(), "the bed is in reach")
	cottage.things.clear()
	game.interact()
	await wait(230)
	check(game.day.hour < 0.1 and not game.player.frozen, "you sleep until morning (%.2f)" % game.day.hour)

	# ---- all of them ----
	for k: String in mossy.homes:
		if not mossy.clean(k) and k != "9":
			mossy.done.append(k)
			mossy._homely(mossy.homes[k])
	mossy.homes["9"].left = 0.0
	mossy.homes["9"].dirty = true
	game.player.global_position = cottage.to_global(Vector3(0, 0.1, 9.0))
	await close()
	await close()
	check(mossy.broom, "all of them: the Golden Broom")
	game.broom.toggle()
	game.player.set_physics_process(true)
	await wait(60)
	check(game.player.flying() and game.broom.visible and game.player.velocity.length() < 2.0, "it carries you, and hovers")
	key = key.duplicate()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await wait(120)
	check(game.player.global_position.y > 12.0, "up (%.0f m)" % game.player.global_position.y)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	game.broom.toggle()
	check(not game.player.flying(), "and off again")

	# ---- on him: only when the whole piece is clean ----
	var a := 0
	while not (game.hand.AREAS[a].has("sides") or a >= 1):
		a += 1
	game.finished[a][0] = true
	game.golden._running.clear()
	game.finished[a][1] = true
	print("     area %d %s" % [a, game.hand.AREAS[a].name])
	game._restored(a)
	check(game.golden.busy() and game.golden._running[0].nodes.size() == game.hand.AREAS[a].parts.size(), "a whole clean piece of him lights up")

	# ---- it all survives ----
	game.autosave = true
	game.save_game()
	game.autosave = false
	await start(1, true)
	print("     after loading: ", game.mossy.done.size(), " ", game.mossy.broom)
	await start(2)
	game.mossy.clothe_all()
	check(game.mossy.homes.size() > 30 and game.mossy.homes.values().all(func(o): return o.all > 25.0), "and on the mountain's street too")
	print("RESULT %d failures" % failures)
	quit(1 if failures else 0)
