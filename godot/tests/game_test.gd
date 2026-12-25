extends SceneTree
## Input-driven test of the whole game:
##   godot --headless --path godot -s res://tests/game_test.gd

const POUCH := 50.0
var game: Node
var failures := 0
const Upgrades := preload("res://slice/upgrades.gd")

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _initialize() -> void:
	run()

func start() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://game_test.json"
	root.add_child(game)
	await wait(5)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: int) -> void:
	key(code, true)
	await wait(3)
	key(code, false)
	await wait(3)

func mouse(down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func face(to: Vector3) -> void:
	var from: Vector3 = game.player.global_position
	game.player.rotation.y = atan2(-(to.x - from.x), -(to.z - from.z))

## Stand where the player would, look at a mossy spot and return it.
func find_target(reach: float) -> Vector3:
	var part: Dictionary = game.hand.parts.hand_r
	var space: Transform3D = part.node.global_transform
	for i in range(0, part.vertices.size(), 7):
		var at: Vector3 = space * part.vertices[i]
		var n: Vector3 = space.basis * part.normals[i]
		if not part.has[i] or at.y < 0.8 or at.y > 3.5 or n.y < -0.1:
			continue
		var out := Vector3(n.x, 0, n.z).normalized()
		var stand := at + out * 2.5
		stand.y = 0.1
		if game.hand.height(stand.x, stand.z) > 0.5:
			continue
		game.player.position = stand
		game.player.velocity = Vector3.ZERO
		face(at)
		await wait(8)
		var eye: Vector3 = game.player.camera.global_position
		if eye.distance_to(at) > reach:
			continue
		game.player.camera.look_at(at)
		var hit: Dictionary = game.look_at_point(reach)
		if not hit.is_empty() and hit.position.distance_to(at) < 0.6:
			return at
	return Vector3.INF

func moss_count() -> int:
	return game.hand.parts.hand_r.has.count(1)

func all_moss() -> int:
	var n := 0
	for part in game.hand.parts.values():
		n += part.has.count(1)
	return n

## Cleans an area's side the quick way: each spot from its own front.
func clean(a: int, side: int, share: float) -> void:
	for label in game.hand.AREAS[a].parts:
		var part: Dictionary = game.hand.parts[label]
		var held: Transform3D = part.node.global_transform
		for i in part.vertices.size():
			if i % 200 == 0 and game.hand.clean_share(a, side) >= share:
				return
			if part.has[i] and part.side[i] == side:
				game.hand.scrape(held * part.vertices[i], 1.2, held.basis * part.normals[i])

func ask_wizard_with_key() -> void:
	game.player.position = game.scenery.wizard.position + Vector3(0, 0.3, -2.0)      # he comes to where he is wanted
	game.player.velocity = Vector3.ZERO
	await wait(5)
	await tap(KEY_E)

## A save in the layout from before there were two guardians.
func flat_save() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://game_test.json"))
	var land: Dictionary = data.lands["1"]
	for key in ["tool", "owned", "workshop", "magic", "sack"]:
		land[key] = data[key]
	land.version = 3
	land.found = []
	land.erase("features")
	return land

## So that two tools can be compared on the same moss.
func snapshot() -> Array:
	var moss := {}
	for label in game.hand.parts:
		moss[label] = game.hand.parts[label].has.duplicate()
	return [moss, game.hand.left.duplicate(true)]

func restore(state: Array) -> void:
	for label in game.hand.parts:
		game.hand.parts[label].has = state[0][label].duplicate()
	game.hand.left = state[1].duplicate(true)

func click(at: Vector2, hold := 3) -> void:
	mouse(true, at)
	await wait(hold)
	mouse(false, at)
	await wait(3)

func own(ids: Array) -> void:
	for id in ids:
		game.owned[id] = true

## Put the player somewhere, standing still.
func place(at: Vector3, toward: Vector3) -> void:
	game.player.let_go()
	game.player.position = at
	game.player.velocity = Vector3.ZERO
	face(toward)
	game.player.camera.rotation = Vector3.ZERO

## Go to Bodkin, have him bring something out, and buy it with the real mouse.
func press(id: String) -> bool:
	if not game.shop.visible:
		place(game.keeper.to_global(Vector3(0.3, 0.1, 2.2)), game.bench)
		await wait(5)
		await tap(KEY_E)
	var counter: Control = game.shop.counter
	counter.open_group(Upgrades.group_of(id))
	counter.pick(id)
	await wait(3)
	var button: Button = counter.buy
	if button.disabled:
		return false
	var at: Vector2 = root.get_final_transform() * button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	await click(at)
	await wait(3)
	# put the pointer back in the middle: headless cannot capture it
	var back := InputEventMouseMotion.new()
	back.position = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
	Input.parse_input_event(back)
	Input.flush_buffered_events()
	return game.owned.has(id)

## Find a mossy spot of the chest, stand in front of it with tool `n`, hold the button.
func use_tool(n: int, hold_frames: int) -> int:
	game.tool = n
	game.sack = 0.0
	game.cleaning.show_tool()
	var part: Dictionary = game.hand.parts.torso
	var held: Transform3D = part.node.global_transform
	var spec: Dictionary = Upgrades.EQUIPMENT[n]
	for i in range(0, part.vertices.size(), 11):
		var at: Vector3 = held * part.vertices[i]
		var nn: Vector3 = held.basis * part.normals[i]
		if not part.has[i] or nn.y < 0.75:
			continue
		game.player.frozen = true
		game.player.position = at + Vector3(nn.x, 0, nn.z) * 2.0 + Vector3(1.5, 0.6, 0)
		await wait(2)
		face(at)
		game.player.camera.look_at(at)
		var hit: Dictionary = game.look_at_point(spec.reach)
		if hit.is_empty() or hit.position.distance_to(at) > 0.8:
			continue
		var before := all_moss()
		var centre: Vector2 = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
		game._tried_capture = true
		await click(centre, hold_frames)
		await wait(60)
		game.player.frozen = false
		return before - all_moss()
	game.player.frozen = false
	return -1

## Places to stand, round an area, from which you walk straight into its stone.
func approaches(a: int) -> Array:
	var found: Array = []
	var mid: Vector3 = game.hand.centre(a)
	for dir in 8:
		var out := Vector3(cos(dir * TAU / 8.0), 0, sin(dir * TAU / 8.0))
		for d in range(45, 2, -1):
			var p := Vector3(mid.x, 1.2, mid.z) + out * float(d)
			var q := PhysicsRayQueryParameters3D.create(p, p - out * 2.0, 2)
			var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():  # the first thing met is his outside; further in is not a place to stand
				if hit.normal.y < 0.68 and hit.normal.y > -0.5:
					var at: Vector3 = hit.position + out * 1.0
					found.append(Vector3(at.x, 0.1, at.z))
				break
	return found

func run() -> void:
	await start()
	var hand = game.hand
	# the middle of the screen, in window pixels, which is what real mouse events carry
	var centre: Vector2 = root.get_final_transform() * (root.get_visible_rect().size / 2.0)
	var moss := 0.0
	for a in hand.AREAS.size():
		moss += (hand.total[a][0] + hand.total[a][1]) * 4.0
	var earnable := 0.0
	for piece: Dictionary in hand.parts.values():
		for i in piece.has.size():
			if piece.has[i]:
				earnable += piece.share[i] * 4.0 * [1.0, 1.6, 3.0, 4.0, 6.0][piece.kind[i]]
	check(Upgrades.total_price() < earnable * 1.2, "everything costs %d and he holds %d, before the oven, two spices, the tenths and Osric's things add over a third: it can never soft-lock" % [Upgrades.total_price(), earnable])
	check(Upgrades.EQUIPMENT.size() >= 11, "%d pieces of equipment" % Upgrades.EQUIPMENT.size())
	for c in 5:
		for row in Upgrades.list(c):
			var up := Upgrades.find(row.id)
			if not ResourceLoader.exists("res://assets/icons/%s.png" % up.icon) or not up.needs.all(func(n): return not Upgrades.find(n).is_empty()):
				check(false, "%s has an icon and real prerequisites" % row.id)
	for c in 5:
		var rows := Upgrades.list(c)
		for row in rows:
			for before_ in Upgrades.find(row.id).needs:
				check(Upgrades.find(before_).price <= row.price or c == 4 or row.get("land", 1) != Upgrades.find(before_).get("land", 1), "%s costs no less than what it needs" % row.id)
	check(hand.overall() == 0.0, "he starts fully covered")
	# climbing must never be needed to pay for climbing
	var low := 0.0
	for part in hand.parts.values():
		var held: Transform3D = part.node.global_transform
		for i in part.vertices.size():
			var at: Vector3 = held * part.vertices[i]
			if part.name != "head" and at.y > 0.3 and at.y < 4.0 and (held.basis * part.normals[i]).y > -0.45:
				low += part.share[i] * 4.0
	var needed: int = Upgrades.find("climb1").price + 1000  # and what is bought on the way
	check(low > needed * 2, "%d moss lies within reach of the ground; climbing needs about %d" % [low, needed])
	check(game.scenery.find_children("*Ladder*", "", true, false).is_empty() and not ("scaffold" in game), "no ladders or scaffolds")

	# ---- an ordinary person ----
	place(game.start, game.start + Vector3(0, 0, -10))
	var before: Vector3 = game.player.position
	key(KEY_W, true)
	await wait(60)
	key(KEY_W, false)
	await wait(10)
	var walked: float = before.distance_to(game.player.position)
	check(walked > 4.0 and walked < 6.0, "walking is %.1f m a second" % walked)
	place(game.start, game.start + Vector3(0, 0, -10))
	before = game.player.position
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	await wait(60)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await wait(10)
	check(before.distance_to(game.player.position) < walked + 0.4, "no running before it is bought")
	check(game.player.climb_speed() == 0.0 and game.capacity() == POUCH, "no climbing, and a small pouch")

	var target: Vector3 = await find_target(4.5)
	check(target != Vector3.INF, "moss can be reached from the ground")
	var mossy := moss_count()
	await click(centre)   # the first click only asks for the mouse
	await click(centre)
	await wait(30)
	check(game.sack > 0.0 and moss_count() < mossy, "a click pulls moss off (%d carried)" % game.sack)
	var after_one := moss_count()
	await wait(150)
	check(moss_count() == after_one, "one click is one grab: nothing more comes off by itself")
	target = await find_target(4.5)
	mossy = moss_count()
	var carried: float = game.sack
	mouse(true, centre)
	await wait(90)
	mouse(false, centre)
	var once := mossy - moss_count()
	check(once > 0 and game.sack <= POUCH, "holding only picks once before Quick Hands (%d points)" % once)
	# fill the pouch: nothing is lost, the rest drops at your feet
	game.sack = POUCH - 0.5
	target = await find_target(4.5)
	await click(centre)
	await wait(20)          # the hand has to get there and close
	var heaps := 0.0
	for pile in game.piles:
		heaps += pile.count
	check(game.sack == POUCH and heaps > 0.0, "what does not fit falls in a heap (%d units)" % heaps)
	mossy = moss_count()
	target = await find_target(4.5)
	mossy = moss_count()
	await click(centre)
	await wait(20)
	check(moss_count() == mossy, "a full pouch stops you picking")

	place(game.cauldrons[0] + Vector3(2.0, 0.1, 0), game.cauldrons[0])
	await wait(30)
	check(game.sack == POUCH and game.magic == 0, "standing by the cauldron puts nothing in")
	await tap(KEY_E)
	check(game.cleaning.arms.pouring() and game.sack == 0.0, "E pours the pouch in with both hands")
	var bag: Node3D = game.cleaning.arms.sack
	var limp := 1.0
	for i in 150:
		await physics_frame
		if bag.visible:
			limp = minf(limp, bag.full)
	check(limp < 0.02 and not bag.visible, "the sack is heaved empty and put away")
	await wait(150)
	check(not game.cleaning.arms.pouring() and game._owed == 0.0, "the pour ends and the counter has caught up")
	check(game.magic >= 25 and game.sack == 0.0, "the cauldron turns the pouch into magic (%d)" % game.magic)

	# ---- the workshop ----
	await tap(KEY_TAB)
	check(not game.shop.visible, "Tab sells you nothing")
	game.magic = 2000
	place(game.keeper.to_global(Vector3(0.3, 0.1, 2.2)), game.bench)
	await wait(5)
	await tap(KEY_E)
	check(game.shop.visible and game.shop.counter.active and game.player.frozen, "E at the bench speaks to Bodkin")
	await tap(KEY_ESCAPE)
	check(not game.shop.visible and not game.player.frozen, "Esc leaves him")
	await tap(KEY_E)
	await tap(KEY_2)
	var last := 0
	var rising := true
	var honest := true
	var many: int = game.shop.counter.rows.size()
	for id: String in game.shop.counter.rows:
		var up := Upgrades.find(id)
		rising = rising and up.price >= last
		last = up.price
		game.shop.counter.pick(id)
		honest = honest and game.shop.counter.buy.disabled != (game.magic >= up.price and game.unlocked(up))
	check(rising and many > 10, "the list runs from cheap to dear")
	check(honest, "only what you can buy now is lit")
	check(await press("sprint") and game.magic == 2000 - Upgrades.find("sprint").price, "clicking Sprint buys it")
	check(await press("quick1"), "clicking Quick Hands buys it")
	check(not game.can_buy("climb2") and not game.can_buy("levitation"), "later steps need the earlier ones")
	check(await press("cloth_bag") and game.capacity() == POUCH * 4.0, "a bigger bag holds four times as much")
	check(await press("gloves") and game.tool == 1, "gardening gloves are bought and worn")
	await tap(KEY_ESCAPE)
	check(not game.shop.visible and not game.player.frozen, "and you leave him")
	place(game.start, game.start + Vector3(0, 0, -10))
	await tap(KEY_TAB)
	game.open_shop()
	check(not game.shop.visible, "away from his counter there is no buying")

	before = game.player.position
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	await wait(60)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await wait(10)
	check(before.distance_to(game.player.position) > walked * 1.35, "Shift now runs (%.1f m a second)" % before.distance_to(game.player.position))
	game.sack = 0.0
	target = await find_target(4.5)
	mossy = moss_count()
	game._tried_capture = true
	mouse(true, centre)
	for i in 90:  # sweep a little, as anyone would
		game.player.rotation.y += 0.006 * signf(sin(i * 0.12))
		game.player.camera.rotation.x += 0.004 * signf(cos(i * 0.09))
		await wait(1)
	mouse(false, centre)
	check(mossy - moss_count() > once + 3, "holding now keeps picking (%d points)" % (mossy - moss_count()))

	# ---- climbing on the real giant ----
	var spots := approaches(0)
	check(not spots.is_empty(), "his hand can be walked up to (%d ways)" % spots.size())
	var from: Vector3 = spots[0]
	for spot: Vector3 in spots:
		# one where the stone rises well above head height
		var ahead: Vector3 = spot + (hand.centre(0) - spot).normalized() * 4.0
		var up := PhysicsRayQueryParameters3D.create(spot + Vector3(0, 1, 0), spot + Vector3(0, 40, 0), 2)
		# and no thumb overhead: that takes better gloves than these
		if hand.height(ahead.x, ahead.z) > 4.0 and game.get_world_3d().direct_space_state.intersect_ray(up).is_empty():
			from = spot
			break
	var toward_hand := Vector3(hand.centre(0).x, 0, hand.centre(0).z)
	from.y = 0.1
	place(from, toward_hand)
	key(KEY_W, true)
	await wait(90)
	key(KEY_W, false)
	check(game.player.position.y < 2.0, "without gloves you cannot climb him (%.1f m)" % game.player.position.y)
	game.magic = 2000
	check(await press("climb1"), "climbing gloves are bought from Bodkin")
	await tap(KEY_ESCAPE)
	place(from, toward_hand)
	key(KEY_W, true)
	var climbing := false
	var high := 0.0
	for i in 50:
		await physics_frame
		climbing = climbing or game.player.state == 1
		high = maxf(high, game.player.position.y)
	key(KEY_W, false)
	await wait(10)
	check(climbing and high > 1.5, "walking into him with gloves climbs (%.1f m)" % high)
	# hang there and clean
	if game.player.state == 1:
		var at_y: float = game.player.position.y
		await wait(60)
		check(absf(game.player.position.y - at_y) < 0.2, "you hang still without pressing anything")
		game.sack = 0.0
		var eye: Vector3 = game.player.camera.global_position
		game.player.camera.look_at(eye - game.player.normal * 3.0 + Vector3(0, 0.3, 0))
		mossy = all_moss()
		mouse(true, centre)
		await wait(60)
		mouse(false, centre)
		check(all_moss() < mossy, "moss can be picked while climbing (%d points)" % (mossy - all_moss()))
		await tap(KEY_SPACE)
		await wait(90)
		check(game.player.state == 0 and game.player.is_on_floor(), "Space lets go and you land")
	place(from, toward_hand)
	game.player.camera.rotation = Vector3.ZERO
	key(KEY_W, true)
	for i in 420:
		await physics_frame
		if game.player.state == 0 and game.player.is_on_floor() and game.player.position.y > 3.0:
			break
	key(KEY_W, false)
	await wait(20)
	check(game.player.state == 0 and game.player.position.y > 3.0, "and you can mantle up onto him (standing at %.1f m)" % game.player.position.y)

	# ---- every kind of tool, on the chest, with the real mouse ----
	own(["bottomless", "compression", "backpack3", "backpack2", "backpack"])
	var got := {}
	for n in range(1, Upgrades.EQUIPMENT.size()):
		var state := snapshot()
		# a spinning head works its ring bit by bit: one second says little about it
		# and a staff strikes once a second or so: it takes ten to tell a quicker one apart
		var seconds: int = {"rotary": 4, "staff": 10}.get(Upgrades.EQUIPMENT[n].kind, 3)      # the chest is hard work: a longer look evens it out
		game.cleaning.flow = 0.0
		got[n] = await use_tool(n, 60 * seconds) / float(seconds)
		restore(state)
		check(got[n] > 0, "%s cleans (%d points in a second)" % [Upgrades.EQUIPMENT[n].name, got[n]])
	# and a new one beats the last even with every rune carved into that
	var plain := func(n: int) -> float: return Upgrades.EQUIPMENT[n].area / game.cleaning.wait_of(n)
	check(range(1, Upgrades.EQUIPMENT.size()).all(func(n): return n < 3 or plain.call(n) >= plain.call(n - 1) * Upgrades.POWER * Upgrades.POWER * 1.1 * 0.9), "no new tool is a step down")
	check(got[3] > got[2] and got[6] > got[5] and got[8] >= got[7] and got[10] > got[9] and got[12] > got[11], "each upgrade of a kind beats the one before: %s" % [got])
	var owned_then: Dictionary = game.owned.duplicate()
	for brew: Array in [[], ["quick1"], ["quick1", "quick2"], ["quick1", "quick2", "dexterity"]]:
		for id in ["quick1", "quick2", "dexterity"]:
			game.owned.erase(id)
		own(brew)
		var steps: Array = range(Upgrades.EQUIPMENT.size()).map(func(n): return game.cleaning.rate(n))
		check(range(1, steps.size()).all(func(n): return steps[n] > steps[n - 1] * 1.05), "with %s every tool beats the last: %s" % [brew, steps.map(func(r): return roundi(r))])
		check(steps[2] > steps[1] * 1.5, "the scraper is worth its price next to gloves (%.0f against %.0f)" % [steps[2], steps[1]])
	game.owned.clear()
	game.owned.merge(owned_then)
	var helped := {}
	var before_: float = 0.0
	var each := true
	for id in ["pixie1", "mitts1", "wings1", "pixies", "mitts2", "bright", "swarm", "mitts3"]:
		helped[id] = true
		each = each and game.pixies.rate(helped) > before_ * 1.2
		before_ = game.pixies.rate(helped)
	check(each, "every pixie upgrade makes them quicker (to %.0f moss a second)" % before_)
	game.tool = 12
	game.cleaning.show_tool()

	# ---- the head waits for the end ----
	var head_before: int = hand.parts.head.has.count(1)
	for y in range(10, 36, 4):
		game.scrape(Vector3(0, y, 55), 12.0, Vector3.UP)
	check(hand.parts.head.has.count(1) == head_before, "his head cannot be cleaned yet")

	# ---- collection ----
	game.tool = 0
	game.cleaning.show_tool()
	own(["portable"])
	game.sack = 50.0
	var money: int = game.magic
	place(game.start, game.start + Vector3(0, 0, -10))
	await tap(KEY_C)
	check(game.magic == money + 50 and game.sack == 0.0, "the portable cauldron works anywhere")
	own(["pixie1", "courier"])
	game.sack = 40.0
	game.pixies._courier_in = 1.0
	money = game.magic
	await wait(120)
	check(game.magic >= money + 40 and game.sack == 0.0, "the pixie courier delivers the bag")
	own(["connection"])
	money = game.magic
	game.collect(25.0)
	check(game.magic == money + 25 and game.sack == 0.0, "the magical connection needs no bag")
	game.owned.erase("connection")

	# ---- pixies ----
	place(Vector3(62, 0.2, -20), Vector3(44, 0, -5))
	var had_moss := all_moss()
	var had_taken: float = game.pixies.cleaned
	await wait(900)
	check(game.pixies.list.size() == 1 and game.pixies.cleaned > had_taken, "one pixie cleans by itself (%.1f units and %d whole points in 15 s)" % [game.pixies.cleaned - had_taken, had_moss - all_moss()])
	var one := had_moss - all_moss()
	own(["pixies", "bright", "swarm"])
	had_moss = all_moss()
	await wait(900)
	check(game.pixies.list.size() == 7 and had_moss - all_moss() > one * 2, "a swarm does far more (%d points)" % (had_moss - all_moss()))
	for id in ["pixie1", "pixies", "bright", "swarm", "courier"]:
		game.owned.erase(id)
	for pixie in game.pixies.list:
		pixie.node.free()
	game.pixies.list.clear()

	# ---- turning with the wizard ----
	var part: Dictionary = hand.parts.hand_r
	clean(0, 0, 0.75)
	check(hand.clean_share(0, 0) >= 0.7, "the palm can be 70%% cleaned (%d%%)" % (hand.clean_share(0, 0) * 100))
	check(game.waiting_for(0) != "", "a chain holds the hand until it is broken")
	game.sponge_known = true                    # the signs are washed off by hand here
	var chain: Dictionary = game.features.find("chain_r")
	for p: Dictionary in chain.points:
		p.open = true
		p.hits = 1
	game.features._check_done(chain)
	check(not game.can_move(0), "with moss still on it the hand may not be turned")
	for pile in game.piles:
		pile.node.queue_free()
	game.piles.clear()
	await ask_wizard_with_key()
	check(game.turning < 0, "not cleaned: he does not move")
	check(game.speech.on and game.player.frozen and game.speech.box.words() != "", "the wizard tells you why, in his own box")
	await tap(KEY_E)
	await tap(KEY_E)
	check(not game.speech.on and not game.player.frozen, "and E lets you go")
	await wait(20)
	hand.shed(0, 0)
	await wait(40)
	var kept := moss_count()
	var rich: int = game.magic
	await ask_wizard_with_key()
	check(game.turning == 0 and game.magic >= rich and not game.chooser.visible, "all of it clean: the wizard turns it, for nothing")
	await turned(30)
	check(game.turning < 0 and hand.settled_side(0) == 1, "the hand has turned over")
	check(hand.full_name(0) == "Right hand, palm down" and hand.full_name(2) == "Right arm, face up" and hand.full_name(6) == "Chest", "parts are named by the side that is up: %s" % hand.full_name(0))
	# back again for a spot you missed: he asks which part, and shows him
	await ask_wizard_with_key()
	check(game.chooser.visible and game.player.frozen and game.turning < 0, "now he asks which part to move")
	await wait(30)
	check(game.chooser._lit.has(0) and not game.chooser._lit.has(3) and not game.chooser.rows[0].disabled and game.chooser.rows[3].disabled, "what can move is in its own colours, the rest is grey stone")
	check(game.chooser._under(game.chooser._camera.unproject_position(hand.centre(0)) / Vector2(game.chooser._view.size) * game.chooser.size) == 0, "you can point at the hand itself")
	check(game.chooser._under(game.chooser._camera.unproject_position(hand.centre(5)) / Vector2(game.chooser._view.size) * game.chooser.size) == -1, "but not at a leg that is not ready")
	await tap(KEY_4)
	check(game.chooser.visible, "a mossy arm cannot be chosen")
	await tap(KEY_1)
	check(not game.chooser.visible and game.turning == 0, "1 picks his right hand")
	await turned(30)
	check(hand.settled_side(0) == 0, "and it is back as it was")
	await ask_wizard_with_key()
	await wait(30)
	await tap(KEY_ESCAPE)
	check(not game.chooser.visible and game.turning < 0, "or you can leave him be")
	game.turn(0)
	await turned(30)
	check(moss_count() == kept, "no moss was gained or lost by turning")
	target = await find_target(4.5)
	check(target != Vector3.INF, "the fresh side can be reached")
	# the turned hand can still be climbed
	var climbed := 0
	for spot: Vector3 in approaches(0):
		place(spot, Vector3(hand.centre(0).x, 0, hand.centre(0).z))
		key(KEY_W, true)
		await wait(150)
		key(KEY_W, false)
		if game.player.position.y > 2.0:
			climbed += 1
	check(climbed > 0, "and it can be climbed in its new pose (%d sides)" % climbed)

	game.alive.set_process(false)              # his breathing would move the chest, which must not follow a limb
	game.alive._depth = 0.0
	hand.breathe(0.0)
	for a in [1, 2, 3, 4, 5]:
		var label: String = hand.AREAS[a].turns
		var moving: Dictionary = hand.parts[label]
		var was: Transform3D = moving.node.global_transform
		var chest: Transform3D = hand.parts.torso.node.global_transform
		var count := all_moss()
		game.turn(a)
		await turned(30)
		var now: Transform3D = moving.node.global_transform
		var low_was := INF
		var low_now := INF
		for v in moving.vertices:
			low_was = minf(low_was, (was * v).y)
			low_now = minf(low_now, (now * v).y)
		check(hand.settled_side(a) == 1 and not now.is_equal_approx(was) and hand.parts.torso.node.global_transform == chest
			and low_now > low_was - 7.0 and all_moss() == count, "%s turns cleanly (lowest %.1f -> %.1f)" % [hand.AREAS[a].name, low_was, low_now])

	# every limb turns about the middle of its joint, so the joint does not move; a hand also
	# settles into the earth as it lands, by as much as it is told to and no more
	for side in ["r", "l"]:
		for pair in [["hand_", "wrist_"], ["forearm_", "elbow_"], ["leg_", "hip_"]]:
			var piece: Dictionary = hand.parts[pair[0] + side]
			var joint: Vector3 = hand._rings[pair[1] + side].centre
			var now_at: Vector3 = piece.node.global_transform * (joint - piece.origin)
			var off: float = now_at.distance_to(joint + hand._sunk(piece, 1.0))
			check(off < 0.1 and now_at.distance_to(joint) < 2.5, "the %s joint stays put when turned (%.2f m)" % [pair[1] + side, off])
	var foot: Dictionary = hand.parts.foot_r
	check(foot.node.global_transform.basis.is_equal_approx(Basis.IDENTITY), "the feet never turn over")

	# long aims must not pass through him
	var eye_from := Vector3(30.24, 16.04, 11.56)
	var toward := eye_from.direction_to(Vector3(29.84, 12.89, 10.58))
	var near: Dictionary = game.ray(eye_from, eye_from + toward * 10.0)
	var far: Dictionary = game.ray(eye_from, eye_from + toward * 60.0)
	check(near.is_empty() == far.is_empty() and (near.is_empty() or near.position.distance_to(far.position) < 0.1), "a long aim hits the same stone as a short one")

	# ---- saving ----
	game.autosave = true
	check(game.save_game(), "the game saves")
	var shares := []
	for a in hand.AREAS.size():
		shares.append(hand.area_share(a))
	var had := [game.tool, game.magic, hand.turns.duplicate()]
	var bought: Array = game.owned.keys()
	game.free()
	await wait(3)
	await start()
	game.autosave = true
	check(game.load_game(), "the save loads")
	hand = game.hand
	check(range(8).all(func(a): return absf(hand.area_share(a) - shares[a]) < 0.001), "cleaning in every area survives loading")
	check([game.tool, game.magic, hand.turns] == had, "tool, money and poses survive loading")
	check(bought.all(func(id): return game.owned.has(id)) and game.workshop_seen, "every purchase survives loading (%d)" % bought.size())

	# a save from before the joints were recut
	var old_save := flat_save()
	var points: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/giant/moss_points.json"))
	var mossy_at := {}
	for label: String in hand.parts:
		var piece: Dictionary = hand.parts[label]
		for i in piece.has.size():
			if piece.ids[i] >= 0:
				mossy_at[piece.ids[i]] = piece.has[i]
	old_save.moss = {}
	for label: String in points.old_whole:
		var bytes := PackedByteArray()
		for id: float in points.old_whole[label]:
			bytes.append(mossy_at.get(int(id), 1))
		old_save.moss[label] = Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	var old_file := FileAccess.open("user://game_test.json", FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_save))
	old_file.close()
	DirAccess.remove_absolute("user://game_test.json.bak")
	game.free()
	await wait(3)
	await start()
	check(game.load_game(), "a save from before the recut loads")
	hand = game.hand
	var drift := 0.0
	for a in 8:
		drift = maxf(drift, absf(hand.area_share(a) - shares[a]))
	check(drift < 0.08, "and its cleaning is kept (largest difference %.3f)" % drift)
	for a in 8:
		shares[a] = hand.area_share(a)

	# a save from the rake days
	game.autosave = true
	game.save_game()
	game.autosave = false
	var data := flat_save()
	data.version = 2
	data.tool = 4
	data.rewards = 2
	data.magic = 10
	for gone in ["owned", "workshop", "restored"]:
		data.erase(gone)
	var old := FileAccess.open("user://game_test.json", FileAccess.WRITE)
	old.store_string(JSON.stringify(data))
	old.close()
	DirAccess.remove_absolute("user://game_test.json.bak")
	game.free()
	await wait(3)
	await start()
	check(game.load_game(), "an old rake save loads")
	hand = game.hand
	check(game.magic == 10 + 30 + 130 + 350 + 700 and game.tool == 0 and game.owned.has("climb1") and game.owned.has("climb2") and not game.owned.has("legs"),
		"its tools are paid back and earned movement is kept (%d magic)" % game.magic)
	check(range(8).all(func(a): return absf(hand.area_share(a) - shares[a]) < 0.001), "and nothing you cleaned is lost")

	# a hand finished before it was bedded in the earth: a little more of it shows now
	var was_owed: float = hand.clean_share(1, 0)
	game.finished[1][0] = true
	game.autosave = true
	check(game.save_game(), "it is saved")
	game.free()
	await wait(3)
	await start()
	check(was_owed < 1.0 and game.load_game() and game.hand.clean_share(1, 0) == 1.0, "a hand you had finished stays finished (from %.2f)" % was_owed)
	hand = game.hand

	var broken := FileAccess.open("user://game_test.json", FileAccess.WRITE)
	broken.store_string("{not json")
	broken.close()
	DirAccess.remove_absolute("user://game_test.json.bak")
	game.free()
	await wait(3)
	await start()
	game.autosave = true
	check(not game.load_game() and not game.autosave and FileAccess.get_file_as_string("user://game_test.json") == "{not json",
		"an unreadable save is left alone, not overwritten")
	hand = game.hand

	# ---- the whole journey to the end ----
	for a in hand.AREAS.size():
		if a == hand.HEAD:
			check(game.head_open(), "with everything else restored, the head opens")
		for side in (2 if hand.can_turn(a) else 1):
			if side == 1:
				game.turn(a)
				await turned(30)
			clean(a, side, game.DONE_CLEAN)
			await wait(5)
		check(game.done(a), "%s can be finished" % hand.AREAS[a].name)
	check(game.restored == 8 and hand.overall() > 0.999 and game.ready_to_wake(), "he is completely clean")

	place(game.cauldrons[0] + Vector3(2, 0.2, 0), game.cauldrons[0])
	await wait(10)
	await tap(KEY_3)
	check(game.player.position.distance_to(game.cauldrons[4]) < 4.0, "rune travel crosses the valley")
	own(["climb1", "grapple"])
	place(Vector3(0, 0.2, -95), Vector3(14, 8, -70))
	game.player.camera.look_at(Vector3(14, 6, -73))
	await wait(3)
	await tap(KEY_Q)
	high = 0.0
	for i in 240:                                # whirled, thrown, and hauled in
		await physics_frame
		high = maxf(high, game.player.position.y)
	check(high > 4.0, "the grappling hook pulls you up onto him (%.1f m)" % high)

	await ask_wizard_with_key()
	check(game.awake and game._ending != null, "the wizard wakes him")
	check(game.rescue != null and game.music.wanted() == "dragon", "but the dragon comes first")
	await tap(KEY_SPACE)
	check(game.rescue == null and game._ending != null, "it can be skipped")
	await wait(8 * 60)
	check(game._end_panel.visible, "the ending is shown")
	await tap(KEY_E)
	check(game._ending == null and not game.player.frozen, "then you can walk the restored world")

	DirAccess.remove_absolute("user://game_test.json")
	DirAccess.remove_absolute("user://game_test.json.bak")
	print("RESULT %d failures" % failures)
	quit(failures)

## Waits for the whole move, the way there and all, and a little more.
func turned(more: int) -> void:
	var most := 60 * 20
	while game.turning >= 0 and most > 0:
		await wait(5)
		most -= 5
	await wait(more)
