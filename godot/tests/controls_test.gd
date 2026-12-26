extends SceneTree
## Keys you may change, the controller, and the deeds. It uses its own files.
##   godot --headless --path godot --fixed-fps 60 -s res://tests/controls_test.gd

const Settings := preload("res://slice/settings.gd")
const Controls := preload("res://slice/controls.gd")
const BASE := "user://controls_test.json"

var game: Node3D
var failures := 0

func _initialize() -> void:
	run()

func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failures += int(not ok)

func wait(frames: int) -> void:
	for n in frames:
		await process_frame

func key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.keycode = code as Key
	e.pressed = down
	Input.parse_input_event(e)
	await wait(2)

func tap(code: int) -> void:
	await key(code, true)
	await key(code, false)

func button(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = down
	Input.parse_input_event(e)
	await wait(2)

func press(b: int) -> void:
	await button(b, true)
	await button(b, false)

func axis(a: int, much: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a as JoyAxis
	e.axis_value = much
	Input.parse_input_event(e)
	await wait(2)

func clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("controls_test"):
			DirAccess.remove_absolute("user://" + file)

func caps(node: Node) -> Array:
	return node.find_children("*", "Label", true, false).filter(func(l): return "what" in l).map(func(l): return l.text)

func run() -> void:
	clean()
	Settings.file_name = "user://controls_test_settings.json"
	Settings.now = {}
	Controls.pad = false
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = BASE
	game.base_path = BASE
	root.add_child(game)
	await wait(4)
	if game.intro != null:
		game.intro.finish()
		if game.plan != null:
			game.plan.finish()
	await wait(4)
	game.raid.on = false
	game.surprise.on = false
	await keys()
	await pads()
	await menus()
	await deeds()
	clean()
	print("RESULT %d failures" % failures)
	quit(failures)

func keys() -> void:
	print("-- keys")
	var ids := {}
	var codes := {}
	for row: Array in Controls.ACTIONS:
		ids[row[0]] = true
		codes[row[2]] = true
	check(ids.size() == Controls.ACTIONS.size() and codes.size() == ids.size(), "%d actions, each its own key" % ids.size())
	check(Controls.CAPS.values().all(func(id): return ids.has(id)), "every cap has an action")
	var from: Vector3 = game.player.global_position
	await key(KEY_W, true)
	await wait(20)
	await key(KEY_W, false)
	check(game.player.global_position.distance_to(from) > 0.8, "W walks")
	Controls.bind("forward", KEY_UP, false)
	Controls.bind("map", KEY_G, false)
	await wait(2)
	from = game.player.global_position
	await key(KEY_W, true)
	await wait(20)
	await key(KEY_W, false)
	check(game.player.global_position.distance_to(from) < 0.3, "after a change W does not")
	await key(KEY_UP, true)
	await wait(20)
	await key(KEY_UP, false)
	check(game.player.global_position.distance_to(from) > 0.8, "and the new key does")
	await tap(KEY_M)
	check(not game.overview.visible, "M no longer opens the map")
	await tap(KEY_G)
	check(game.overview.visible, "G does")
	check("G" in caps(game.hud), "and the board by the map says so")
	await tap(KEY_G)
	Controls.bind("use", KEY_Q, false)           # that was the hook's
	check(Controls.key_of("hook") == KEY_E and Controls.cap("Q") == "E" and Controls.cap("E") == "Q", "a key that is taken changes places")
	check(Controls.tell("Press {H} or {E}") == "Press H or Q", "words name the right key")
	Settings.now = {}
	check(Controls.key_of("use") == KEY_Q and Controls.key_of("forward") == KEY_UP, "and it is kept")
	Controls.forget()
	check(Controls.key_of("use") == KEY_E and Controls.key_of("hook") == KEY_Q, "until you want them as they were")

func pads() -> void:
	print("-- controller")
	await press(JOY_BUTTON_BACK)
	check(Controls.pad and game.overview.visible, "View opens the map")
	check("View" in caps(game.hud), "the caps show a controller's buttons")
	await press(JOY_BUTTON_B)
	check(not game.overview.visible, "B closes it")
	check(game.steering(), "you aim without the mouse")
	game.owned[game.TOOLS[1].id] = true
	game.tool = 0
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.tool != 0, "the shoulder changes the tool")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	check(game.controls._pressed.get(Controls.TRIGGER + JOY_AXIS_TRIGGER_RIGHT, false), "the trigger is pulled once")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	# the wizard, his box, and out again
	game.player.global_position = game.scenery.wizard.global_position + Vector3(0, 0.2, 2.0)
	await wait(6)
	await press(JOY_BUTTON_X)
	var talking: bool = game.speech.on or game.chooser.visible
	check(talking, "X speaks to the wizard")
	for n in 12:
		if game.speech.on or game.chooser.visible:
			await press(JOY_BUTTON_A if game.speech.on else JOY_BUTTON_B)
			await wait(8)
	check(not game.engaged(), "A reads on, to the end")
	await wait(40)
	# Bodkin
	game.magic = 5000
	game.shop.open()
	await wait(80)
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	await press(JOY_BUTTON_DPAD_DOWN)
	check(game.shop.counter.group >= 0 and game.shop.counter.chosen != "", "through his wares with the cross")
	var had: int = game.owned.size()
	await press(JOY_BUTTON_A)
	await wait(4)
	check(game.owned.size() == had + 1, "A buys")
	await press(JOY_BUTTON_B)
	await wait(60)
	check(not game.shop.visible, "B leaves")
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(30, 0)
	Input.parse_input_event(e)
	await wait(3)
	check(not Controls.pad and "M" in caps(game.hud), "touch the mouse, and the caps are keys again")

func menus() -> void:
	print("-- menus")
	await press(JOY_BUTTON_START)
	check(game.menu.visible and game.menu.page == "pause", "Menu pauses")
	await wait(2)
	var now: Control = root.gui_get_focus_owner()
	check(now is Button and now.text == "Keep cleaning", "the first button is chosen")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() != now, "the cross goes on to the next")
	game.menu.show_page("controls")
	await wait(2)
	var all: Array = game.menu._in_order(game.menu._middle)
	check(all.filter(func(b): return b is Button).size() >= 30, "a page with every key and button (%d)" % all.size())
	var map_: Button = null
	for b in all:
		if b is Button and b.text == "M":
			map_ = b
	map_.pressed.emit()
	await wait(3)
	check(game.controls.waiting.is_valid() and map_.text == "...", "it waits for a key")
	await tap(KEY_N)
	await wait(3)
	check(Controls.key_of("map") == KEY_N and not game.controls.waiting.is_valid(), "and takes it")
	for b in game.menu._in_order(game.menu._middle):
		if b is Button and b.text == "View":
			map_ = b
	map_.pressed.emit()
	await wait(3)
	await press(JOY_BUTTON_Y)
	await wait(3)
	check(Controls.button_of("map") == JOY_BUTTON_Y and Controls.button_of("brew") == JOY_BUTTON_BACK, "buttons too, and they change places")
	Controls.forget()
	await press(JOY_BUTTON_B)
	await wait(2)
	check(game.menu.page == "settings", "B goes a page back")
	await press(JOY_BUTTON_B)
	await press(JOY_BUTTON_B)
	await wait(2)
	check(not game.menu.visible and not paused, "and out")

func deeds() -> void:
	print("-- deeds")
	var d: Node = game.deeds
	var ids := {}
	for row: Array in d.ALL:
		ids[row[0]] = true
		d.so(row[0])                             # asks nothing that is not there
		var file: String = "res://assets/deeds/%s.png" % row[3].trim_prefix("@") if row[3].begins_with("@") else "res://assets/icons/%s.png" % row[3]
		if not ResourceLoader.exists(file):
			check(false, "a picture for %s" % row[0])
	check(ids.size() == d.ALL.size(), "%d deeds" % ids.size())
	await wait(90)
	check(d.had.has("FIRST_BREW") and not d.had.has("GIANT_AWAKE"), "what is done is noticed, and nothing else: %s" % [d.had.keys()])
	check(d._card.visible, "and shown")
	var kept = JSON.parse_string(FileAccess.get_file_as_string("user://controls_test_deeds.json"))
	check(kept is Dictionary and kept.has("FIRST_BREW"), "and kept")
	game.menu.pause()
	game.menu.show_page("deeds")
	await wait(2)
	check(game.menu._middle.find_children("*", "Label", true, false).any(func(l): return l.text == "Good Morning, Giant"), "all of them in the menu")
	game.menu.resume()
