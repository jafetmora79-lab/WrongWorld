extends SceneTree
## Speaking to Bodkin: the view, the four kinds, every ware he shows, and buying.
##   godot --headless --path godot --fixed-fps 30 -s res://tests/shop_test.gd

const Look := preload("res://slice/look.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Wares := preload("res://slice/wares.gd")
var game: Node
var counter: Control
var keeper: Node3D
var failures := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	failures += int(not ok)

func wait(n: int) -> void:
	for k in n:
		await process_frame

func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await wait(2)

func click(button: Button) -> void:
	var at: Vector2 = root.get_final_transform() * button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		Input.parse_input_event(event)
		await wait(2)

## How far his head, chest or hands have got into the counter, in metres.
func sunk() -> float:
	var deep := 0.0
	for pair: Array in [["Head", 0.17], ["Chest", 0.14], ["HandR", 0.04], ["HandL", 0.04]]:
		var at: Vector3 = keeper.to_local(keeper._body.at(pair[0]))
		if pair[0] == "Head":
			at += keeper._body.skeleton.get_bone_global_pose(keeper._body._ids.Head).basis.y * 0.12
		if at.y < 1.0 + pair[1] and absf(at.x) < 1.35:
			deep = maxf(deep, minf(at.z + pair[1] + 0.545, 1.0 + pair[1] - at.y))
	return deep

func run() -> void:
	game = load("res://slice/hand.tscn").instantiate()
	game.autosave = false
	game.save_path = "user://none.json"
	game.guardian = 1
	root.add_child(game)
	await wait(6)
	game.raid.on = false
	counter = game.shop.counter
	keeper = game.keeper
	# ---- what there is to sell
	var shown := 0
	var counted := 0
	for c in 5:
		for up: Dictionary in Upgrades.goods(c):
			counted += 1
			if up.price > 0:
				var thing := Wares.make(up.id, game)
				var size: Vector3 = thing.get_meta("size", Vector3.ZERO)
				shown += int(size.length() > 0.2 and size.length() < 1.6 and ResourceLoader.exists("res://assets/icons/%s.png" % Upgrades.find(up.id).icon))
				thing.free()
	var all := 0
	for c in 5:
		all += Upgrades.list(c).size()
	check(counted == all and shown == all - 2, "every upgrade is under one heading, with a thing to show and a picture (%d)" % shown)
	check(Upgrades.group_of("grapple") == 0 and Upgrades.find("grapple").category == 1, "the hook hangs with the tools")
	check(Upgrades.goods(1).all(func(up): return Wares.POTIONS.has(up.id) and up.name.contains("Potion") or Wares.BOOTS.has(up.id)) and Upgrades.find("climb1").name == "Sticky Boots", "every ability is a potion or a pair of sticky boots")
	check(Upgrades.find("vacuum").icon == "cyclone" and Upgrades.find("cyclone").icon == "vacuum", "the better vacuum is the one with the crystal")
	# ---- in front of him
	game.magic = 1000
	game.player.position = keeper.to_global(Vector3(0.4, 0.1, 2.3))
	await wait(4)
	var saw: Camera3D = root.get_camera_3d()
	await tap(KEY_E)
	check(counter.active and counter.visible and keeper.visiting and root.get_camera_3d() == counter.camera, "E locks the view on his counter")
	check(counter.camera.cull_mask & game.MapView.PAINT == 0, "and the giant behind him keeps his own colours")
	check(counter._hall.visible and counter.kinds.size() == 5 and not counter._card.visible, "first he shows the five kinds")
	check(counter._says.text != "", "he greets you: %s" % counter._says.text)
	await wait(32)
	var there: Vector3 = keeper.to_local(counter.camera.global_position)
	check(there.distance_to(counter.EYE) < 0.02 and not game.cleaning.held.visible, "the view settles, with your hands out of it")
	# ---- off the wall
	await click(counter.kinds[0].button)
	check(counter.group == 0 and counter.rows.has("gloves") and counter.rows.has("grapple") and not counter.rows.has("hands"), "Items lists the tools")
	check(game.rack.hung.gloves.visible and not game.rack.hung.sun_staff.visible, "they hang behind him, but not the ones from the next valley")
	await click(counter.rows.gloves)
	check(counter.chosen == "gloves" and counter.ware != null and not game.rack.hung.gloves.visible and keeper.act == "rack", "picking the gloves takes them off the wall")
	await wait(50)
	var spin: float = counter.ware.rotation.y
	check(counter.ware.position.distance_to(counter.STAGE) < 0.05 and keeper.act == "rub", "they come to rest in front of you and he rubs his hands")
	await wait(30)
	check(counter.ware.rotation.y > spin + 0.7, "they turn slowly")
	var apart: float = keeper._body.at("HandR").distance_to(keeper._body.at("HandL"))
	check(apart < 0.24, "his hands are together (%.2f m)" % apart)
	var looks := {}
	for n in 110:
		await process_frame
		looks[fmod(keeper.act_time, 3.6) > 2.0] = true
	check(looks.size() == 2, "he looks at it, then at you")
	check(counter.buy.text.contains(Look.number(Upgrades.find("gloves").price)) and not counter.buy.disabled, "the price is on the button")
	await tap(KEY_DOWN)
	check(not counter._going.is_empty() and not game.rack.hung.gloves.visible, "the gloves' pegs stay empty while they fly home")
	check(counter.chosen == "scraper" and counter.buy.disabled and counter._why.text.contains("Gardening gloves"), "a locked one says what it needs first")
	await wait(30)
	check(game.rack.hung.gloves.visible and not game.rack.hung.scraper.visible, "and the gloves are back on the wall")
	var before: int = game.magic
	await tap(KEY_ENTER)
	check(game.magic == before, "and cannot be bought")
	await tap(KEY_UP)
	await click(counter.buy)
	check(game.owned.has("gloves") and game.magic == before - Upgrades.find("gloves").price and counter.chosen == "" and keeper._joy > 0.0, "Buy hands them over and he is delighted")
	await wait(40)
	check(not game.rack.hung.gloves.visible and counter._going.is_empty() and not counter.rows.has("gloves"), "their place on the wall is empty")
	# ---- the others
	await tap(KEY_2)
	await click(counter.rows.quick1)
	check(keeper.act == "set" and counter.ware.position.y > 1.0, "a potion is set down on the counter")
	await tap(KEY_3)
	await click(counter.rows.cloth_bag)
	var into := 0.0
	var ducked := 0.0
	for n in 34:                                 # all the way down and up again
		await process_frame
		ducked = maxf(ducked, keeper._duck())
		into = maxf(into, sunk())
	check(into < 0.04, "and never into the counter (%.2f m)" % into)
	check(keeper.act == "under" and ducked > 0.2, "he goes under the counter for a bag (%.2f m)" % ducked)
	await tap(KEY_4)
	await click(counter.rows.pixie1)
	await wait(50)
	check(counter.ware.pixies.size() == 1 and counter.ware.position.distance_to(counter.STAGE) < 0.05, "a pixie comes in a jar")
	# quick fingers
	for n in 25:
		counter.open_group(n % 5)
		var ids: Array = counter.rows.keys()
		if not ids.is_empty():
			counter.pick(ids[n % ids.size()])
		await wait(n % 3)
	await wait(40)
	check(counter._going.is_empty() and keeper.get_children().filter(func(n): return n.has_meta("size")).size() == 1, "however fast you change your mind, there is one thing on show")
	# ---- and away
	await tap(KEY_E)
	check(not game.shop.visible and not game.player.frozen and not keeper.visiting, "E leaves")
	await wait(30)
	check(root.get_camera_3d() == saw and not counter.showing() and game.cleaning.held.visible, "and you are yourself again")
	check(keeper.get_children().filter(func(n): return n.has_meta("size")).is_empty(), "nothing is left floating on the counter")
	game.player.position = game.start
	game.workshop_seen = true
	await tap(KEY_TAB)
	check(game.shop.visible and not counter.active and game.shop.buttons.size() > 5, "Tab is the quick list, anywhere")
	await tap(KEY_TAB)
	# a full rack bought empty
	for c in 5:
		for up in Upgrades.list(c):
			game.owned[up.id] = true
	game.refresh()
	check(game.rack.hung.values().all(func(n): return not n.visible), "with everything bought the wall is bare")
	print("RESULT %d failures" % failures)
	quit(mini(failures, 1))
