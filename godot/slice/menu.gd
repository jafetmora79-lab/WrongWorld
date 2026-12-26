extends CanvasLayer
## The title screen, the pause menu, the three saved games and the settings.
## Behind the title the real valley turns slowly in the evening light.

const Look := preload("res://slice/look.gd")
const Settings := preload("res://slice/settings.gd")
const EVENING := 0.622           # the hour behind the title

var game: Node
var page := ""                   # "", "title", "pause", "games", "settings", "sure"
var newcomer := false            # nothing saved in this slot yet: Play starts the story
var _home := "title"             # where Back goes
var _camera := Camera3D.new()
var _root := Control.new()
var _shade := TextureRect.new()
var _dim := ColorRect.new()
var _logo := Look.picture("logo", 640, 130)
var _side := Look.column(10)     # the title's buttons
var _middle := CenterContainer.new()
var _time := 0.0
var _sure := Callable()
var _drawn := 0
var _gone := false               # the game behind the title has been removed: play nothing of it

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(_root)
	_root.theme = Look.theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.03, 0.03, 0.02, 0.62)
	_root.add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# dark on the left, under the words, and clear on the right
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.55])
	fade.colors = PackedColorArray([Color(0.03, 0.03, 0.04, 0.62), Color(0.03, 0.03, 0.04, 0.26), Color(0.03, 0.03, 0.04, 0.0)])
	var across := GradientTexture2D.new()
	across.gradient = fade
	_shade.texture = across
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_logo)
	_logo.position = Vector2(44, 54)
	_logo.size = Vector2(640, 130)
	_root.add_child(_side)
	_side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	_side.offset_left = 74
	_side.offset_right = 384
	_side.offset_top += 88
	_side.offset_bottom += 88
	_root.add_child(_middle)
	_middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camera.far = 900.0
	_camera.fov = 50.0
	_camera.cull_mask &= ~game.MapView.PAINT
	add_child(_camera)

func at_title() -> bool:
	return visible and _home == "title"

# ---------- coming and going ----------

func title() -> void:
	_home = "title"
	visible = true
	game.player.frozen = true
	game.day.held = EVENING
	_camera.make_current()
	_process(0.0)
	show_page("title")

func pause() -> void:
	if visible or game.intro != null or game._ending != null:
		return
	_home = "pause"
	visible = true
	game.save_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	show_page("pause")

func resume() -> void:
	visible = false
	page = ""
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.took_mouse()

func play() -> void:
	visible = false
	page = ""
	_home = ""
	game.day.held = -1.0
	game.player.frozen = false
	game.player.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.took_mouse()
	if newcomer:
		newcomer = false
		game.play_intro()
		game.intro.begin()

func leave() -> void:
	game.save_game()
	get_tree().paused = false
	game.reload(false)

func quit() -> void:
	if _home == "pause":
		game.save_game()
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or game.leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if page == "pause":
				resume()
			elif page != "title":
				show_page("games" if page == "sure" else "settings" if page == "controls" else _home)
		elif event.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] and get_viewport().gui_get_focus_owner() == null:
			_arrows = true
			focus()
			_arrows = false
		elif event.physical_keycode in [KEY_ENTER, KEY_SPACE] and page == "title":
			_main()
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not at_title():
		return
	_time += delta
	# a slow drift over the town, looking to where he sleeps
	var a := sin(_time * 0.035) * 0.16
	var from := Vector3(66, 25, -97) + Vector3(sin(a) * 40.0, sin(_time * 0.05) * 2.0, (1.0 - cos(a)) * 40.0)
	_camera.look_at_from_position(from, Vector3(27, 4, -8))

# ---------- pages ----------

func show_page(what: String) -> void:
	var now := get_viewport().gui_get_focus_owner()
	_at = maxi(_stops().find(now), 0) if what == page and now != null else 0
	game.controls.waiting = Callable()
	page = what
	for holder: Control in [_side, _middle]:
		for node in holder.get_children():
			holder.remove_child(node)
			node.queue_free()
	var front := what == "title"
	_logo.visible = _home == "title" and front
	_shade.visible = _home == "title"
	_dim.visible = not front
	match what:
		"title": _title_page()
		"pause": _pause_page()
		"games": _games_page()
		"settings": _settings_page()
		"controls": _controls_page()
		"deeds": _deeds_page()
	focus()

## With a controller, or the arrows, one of the buttons is always the chosen one.
func focus() -> void:
	var all := _stops()
	if not (game.Controls.pad or _arrows):
		var now := get_viewport().gui_get_focus_owner()
		if now != null:
			now.release_focus()
		return
	for one: Control in all:
		one.focus_mode = Control.FOCUS_ALL
	if not all.is_empty():
		all[clampi(_at, 0, all.size() - 1)].grab_focus()

func _stops() -> Array:
	return _root.find_children("*", "Button", true, false).filter(_can_stop) + _root.find_children("*", "HSlider", true, false).filter(_can_stop) if page != "settings" and page != "controls" else _in_order(_middle)

func _can_stop(one: Control) -> bool:
	return one.is_visible_in_tree() and not one.is_queued_for_deletion() and not (one is Button and one.disabled)

func _in_order(node: Node) -> Array:
	var out := []
	for one in node.get_children():
		if (one is Button or one is HSlider) and _can_stop(one):
			out.append(one)
		out.append_array(_in_order(one))
	return out

var _full := false
var _at := 0                      # which one, when a page is drawn anew
var _arrows := false

func _add(holder: Control, text: String, what: Callable, size := 25, wide := 310.0) -> Button:
	var b := Look.button(text, size, wide)
	b.pressed.connect(func():
		game.sfx.play("plop", 1.3, -4.0)
		what.call())
	holder.add_child(b)
	return b

func _title_page() -> void:
	var last := _latest()
	_add(_side, "Continue" if last > 0 else "New game", _main, 30)
	if last > 0:
		var about := Look.words(_about(last), 17, Look.bold(), Color(Look.INK, 0.8))
		about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_side.add_child(about)
		_add(_side, "New game", _new_game)
		_add(_side, "Saved games", show_page.bind("games"))
	_add(_side, "Deeds", show_page.bind("deeds"))
	_add(_side, "Settings", show_page.bind("settings"))
	if not OS.has_feature("web"):
		_add(_side, "Quit", quit)

func _panel(heading: String, wide := 560.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.plate("panel", 38))
	_middle.add_child(panel)
	var rows := Look.column(12)
	rows.custom_minimum_size.x = wide
	panel.add_child(rows)
	var name_ := Look.outline(Look.words(heading, 38, Look.title(), Look.GOLD), 6)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(name_)
	return rows

func _centred(node: Control) -> Control:
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return node

func _pause_page() -> void:
	var rows := _panel("He sleeps on", 420.0)
	var kept := Look.words("Your game is saved." if game.autosave else "", 18, null, Look.QUIET)
	kept.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(kept)
	_centred(_add(rows, "Keep cleaning", resume, 28))
	_centred(_add(rows, "Deeds", show_page.bind("deeds")))
	_centred(_add(rows, "Settings", show_page.bind("settings")))
	_centred(_add(rows, "Back to the start", func() -> void:
		resume()
		game.unstick()))
	_centred(_add(rows, "Main menu", leave))
	if not OS.has_feature("web"):
		_centred(_add(rows, "Save and quit", quit))
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", 12)
	keys.add_theme_constant_override("v_separation", 7)
	for pair: Array in [["W A S D", "walk"], ["Shift", "run"], ["Click", "clean"], ["Wheel", "change tool"], ["E", "use, trade"], ["M", "big map"], ["H", "show what is left"], ["B", "Golden Broom"]]:
		var cap := Look.key(pair[0], 14)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		keys.add_child(cap)
		keys.add_child(Look.words(pair[1], 17, null, Look.QUIET))
	rows.add_child(_centred(keys))

## The game Continue goes on with: the one you were in, or else the one played last. 0: there is none.
func _latest() -> int:
	var now := int(Settings.value("slot"))
	if not _saved(now).is_empty():
		return now
	var best := 0
	var when := -1
	for n in range(1, 4):
		var at := int(FileAccess.get_modified_time(Settings.path(game.base_path, n)))
		if not _saved(n).is_empty() and at > when:
			best = n
			when = at
	return best

## The big button, and Enter.
func _main() -> void:
	var last := _latest()
	if last > 0:
		_choose(last)
	else:
		_new_game()

## In the first empty place; it never writes over a game.
func _new_game() -> void:
	for n in range(1, 4):
		if _saved(n).is_empty():
			_choose(n)
			return
	_full = true
	show_page("games")
	_full = false

func _saved(slot: int) -> Dictionary:
	return game.read_save(Settings.path(game.base_path, slot))

func _about(slot: int) -> String:
	var data := _saved(slot)
	if data.is_empty():
		return "Empty"
	var land: Dictionary = data.get("lands", {}).get(str(int(data.get("guardian", 1))), {})
	var who := "The giant" if int(data.get("guardian", 1)) == 1 else "The Mountain Guardian"
	if data.has("restored") and not land.has("share"):
		return "Game %d" % slot
	return "%s, %d%% restored    %s magic" % [who, int(float(land.get("share", 0.0)) * 100.0), Look.number(int(data.magic))]

func _games_page() -> void:
	var rows := _panel("Saved games", 620.0)
	if _full:
		var words := Look.words("All three places are taken. Remove a game to start a new one.", 19, Look.bold(), Look.GOLD)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(words)
	var last := _latest()
	for n in range(1, 4):
		var data := _saved(n)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Look.plate("board_gold" if n == last else "board", 16))
		var row := Look.row(14)
		card.add_child(row)
		var words := Look.column(-1)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(Look.words("Game %d" % n, 23, Look.title()))
		words.add_child(Look.words(_about(n) if not data.is_empty() else "Nothing here yet", 17, null, Look.QUIET))
		row.add_child(words)
		if not data.is_empty():
			_add(row, "Remove", _ask_remove.bind(n), 17, 104.0).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_add(row, "Continue" if not data.is_empty() else "New game", _choose.bind(n), 21, 146.0).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rows.add_child(card)
	_centred(_add(rows, "Back", show_page.bind(_home), 22, 200.0))

func _choose(slot: int) -> void:
	if slot == int(Settings.value("slot")) and not _gone:
		play()
		return
	Settings.choose("slot", slot)
	game.reload(true)

func _ask_remove(slot: int) -> void:
	show_page("sure")
	var rows := _panel("Remove game %d?" % slot, 480.0)
	var words := Look.words("%s\nIt will be gone from this list." % _about(slot), 20)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(words)
	var row := Look.row(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_add(row, "Keep it", show_page.bind("games"), 22, 190.0)
	_add(row, "Remove it", func():
		remove(slot)
		show_page("games"), 22, 190.0)
	rows.add_child(row)

## Out of the list, but never off the disk: the file is only renamed.
func remove(slot: int) -> void:
	var file: String = Settings.path(game.base_path, slot)
	for end in ["", ".bak"]:
		if FileAccess.file_exists(file + end):
			DirAccess.rename_absolute(file + end, "%s%s.removed-%d" % [file, end, int(Time.get_unix_time_from_system())])
	if slot == int(Settings.value("slot")):      # what lies behind the title is not that game any more
		_gone = true

func _settings_page() -> void:
	var rows := _panel("Settings", 660.0)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 5)
	rows.add_child(_centred(grid))
	_slide(grid, "Music", "music", 0.0, 1.0, 0.05)
	_slide(grid, "Sounds", "sound", 0.0, 1.0, 0.05)
	_slide(grid, "Mouse speed", "mouse", 0.3, 2.5, 0.1)
	_slide(grid, "Width of view", "view", 60.0, 100.0, 1.0)
	_pick(grid, "Graphics", "graphics", [["Low", 0], ["Medium", 1], ["High", 2]])
	_pick(grid, "Sharpness", "picture", [["Fast", 0.6], ["Good", 0.8], ["Best", 1.0]])
	_pick(grid, "Always smooth", "steady", [["On", true], ["Off", false]])
	_pick(grid, "Show frame rate", "frames", [["No", false], ["Yes", true]])
	_pick(grid, "Time of day", "nights", [["Day and night", true], ["Always day", false]])
	if not OS.has_feature("web"):
		_pick(grid, "Screen", "wide", [["Window", false], ["Full screen", true]])
	var foot := Look.row(14)
	_add(foot, "Keys and controller", show_page.bind("controls"), 22, 270.0)
	_add(foot, "Back", show_page.bind(_home), 22, 200.0)
	rows.add_child(_centred(foot))

## Every key and button, to be changed by pressing the new one.
func _controls_page() -> void:
	var Controls: GDScript = game.Controls
	var rows := _panel("Keys and controller", 930.0)
	var both := Look.row(34)
	rows.add_child(_centred(both))
	var half := ceili(Controls.ACTIONS.size() / 2.0)
	for side in 2:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 4)
		both.add_child(grid)
		for heading: String in ["", "Key", "Controller"]:
			var l := Look.words(heading, 16, null, Look.QUIET)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(l)
		for row: Array in Controls.ACTIONS.slice(side * half, (side + 1) * half):
			var l := Look.words(row[1], 18, Look.bold())
			l.custom_minimum_size.x = 176
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grid.add_child(l)
			for on_pad: bool in [false, true]:
				if on_pad and row[3] < 0:
					var none := Look.words("Left stick" if row[0] != "home" else "", 16, null, Look.QUIET)
					none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					grid.add_child(none)
					continue
				var b := Look.button(Controls.button_name(Controls.button_of(row[0])) if on_pad else Controls.key_name(Controls.key_of(row[0])), 16, 116.0)
				b.pressed.connect(_ask_key.bind(b, row[0], on_pad))
				grid.add_child(b)
	var low := GridContainer.new()
	low.columns = 4
	low.add_theme_constant_override("h_separation", 20)
	low.add_theme_constant_override("v_separation", 5)
	rows.add_child(_centred(low))
	_slide(low, "Stick speed", "stick", 0.3, 2.5, 0.1, 230.0)
	_pick(low, "Rumble", "buzz", [["On", true], ["Off", false]], 230.0)
	_pick(low, "Look up and down", "flip", [["Normal", false], ["Swapped", true]], 230.0)
	var foot := Look.row(14)
	_add(foot, "As they were", func() -> void:
		Controls.forget()
		show_page("controls"), 20, 200.0)
	_add(foot, "Back", show_page.bind("settings"), 20, 200.0)
	rows.add_child(_centred(foot))

func _ask_key(b: Button, id: String, on_pad: bool) -> void:
	b.text = "..."
	b.add_theme_stylebox_override("normal", Look.plate("button_on", 10))
	await get_tree().process_frame               # the press that asked is not the answer
	if page != "controls":
		return
	game.controls.waiting = func(from_pad: bool, code: int) -> void:
		if from_pad == on_pad and (on_pad and code != JOY_BUTTON_START or not on_pad and game.Controls.may(code)):
			game.Controls.bind(id, code, on_pad)
		show_page.call_deferred("controls")

## What you have done, over all your games.
func _deeds_page() -> void:
	game.deeds.page(_panel("Deeds", 1010.0))
	_centred(_add(_middle.get_child(0).get_child(0), "Back", show_page.bind(_home), 20, 200.0))

func _change(key: String, what: Variant) -> void:
	Settings.choose(key, what)
	Settings.apply(get_tree())
	game.apply_settings()

func _label(grid: Control, text: String) -> void:
	var l := Look.words(text, 21, Look.bold())
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(l)

func _slide(grid: Control, text: String, key: String, low: float, high: float, step: float, wide := 340.0) -> void:
	_label(grid, text)
	var bar := HSlider.new()
	bar.focus_mode = Control.FOCUS_NONE
	bar.add_theme_stylebox_override("focus", Look.chosen())
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.value = Settings.value(key)
	bar.custom_minimum_size = Vector2(wide, 38)
	bar.add_theme_stylebox_override("slider", Look.box(Color(0, 0, 0, 0.55), 6, 6))
	bar.add_theme_stylebox_override("grabber_area", Look.box(Look.MOSS.darkened(0.15), 6, 6))
	bar.add_theme_stylebox_override("grabber_area_highlight", Look.box(Look.MOSS, 6, 6))
	for state in ["grabber", "grabber_highlight"]:
		bar.add_theme_icon_override(state, Look.art("sun"))
	bar.value_changed.connect(func(v): _change(key, v))
	grid.add_child(bar)

func _pick(grid: Control, text: String, key: String, options: Array, wide := 340.0) -> void:
	_label(grid, text)
	var row := Look.row(8)
	row.custom_minimum_size.x = wide
	for option: Array in options:
		var b := Look.button(option[0], 18, 0.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if Settings.value(key) == option[1]:
			b.add_theme_stylebox_override("normal", Look.plate("button_on", 10))
			b.add_theme_color_override("font_color", Look.GOLD)
		b.pressed.connect(func():
			_change(key, option[1])
			show_page(page))
		row.add_child(b)
	grid.add_child(row)
