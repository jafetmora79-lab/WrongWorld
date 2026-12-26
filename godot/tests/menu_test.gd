extends SceneTree
## The title, the pause menu, the three saved games, the settings, day and night,
## and the music. It uses its own files and cleans them up.
##   godot --headless --path godot --fixed-fps 20 -s res://tests/menu_test.gd

const Settings := preload("res://slice/settings.gd")
const BASE := "user://menu_test.json"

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

func start() -> void:
	if game != null:
		game.queue_free()
		await wait(3)
	game = load("res://slice/hand.tscn").instantiate()
	game.save_path = BASE
	game.with_title = true
	root.add_child(game)
	await wait(4)

func clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("menu_test"):
			DirAccess.remove_absolute("user://" + file)

func words(node: Node) -> Array:
	var out: Array = []
	for one in node.find_children("*", "", true, false):
		if (one is Button or one is Label) and one.text != "":
			out.append(one.text)
	return out

func press(text: String, nth := 0) -> void:
	var found: Array = game.menu._root.find_children("*", "Button", true, false).filter(func(b): return b.text == text and b.is_visible_in_tree())
	check(found.size() > nth, "there is a button \"%s\"" % text)
	if found.size() > nth:
		found[nth].pressed.emit()
	await wait(3)

func run() -> void:
	clean()
	Settings.file_name = "user://menu_test_settings.json"
	Settings.now = {}
	await title()
	await pausing()
	await slots()
	await settings()
	await days()
	await music()
	game.queue_free()
	await wait(3)
	clean()
	print("RESULT %d failures" % failures)
	quit(failures)

func title() -> void:
	await start()
	check(game.menu.at_title() and game.menu.newcomer and game.intro == null, "a first game opens on the title")
	check(not game.hud.visible and game.player.frozen, "nothing of the game shows or moves behind it")
	check(not game.save_game() and not FileAccess.file_exists(BASE), "and nothing is saved before you play")
	check(not game._cross.visible and not game._ring.visible, "no aiming circle on the title")
	check(not "Continue" in words(game.menu._root) and not "Saved games" in words(game.menu._root), "with nothing saved there is nothing to continue")
	await press("New game")
	check(not game._cross.visible and not game._ring.visible, "nor in the film")
	check(game.intro != null and not game.intro.waiting, "New game goes straight to the film")
	game.intro.finish()
	if game.plan != null:
		game.plan.finish()
	await wait(3)
	check(not game.player.frozen and game.hud.visible and game.player.camera.current, "then you are in the game")
	check(game.day.held < 0.0 and game.day.hour < 0.2, "and it is morning")

func pausing() -> void:
	game.magic = 321
	game.menu.pause()
	await wait(2)
	check(paused and game.menu.page == "pause" and FileAccess.file_exists(BASE), "Esc stops the game and saves it")
	var hour: float = game.day.hour
	await wait(30)
	check(game.day.hour == hour, "time stands still")
	await press("Settings")
	await press("Back")
	check(game.menu.page == "pause", "Back leads back to the pause menu")
	await press("Keep cleaning")
	check(not paused and not game.menu.visible, "and on it goes")
	game.day.hour = 0.4
	game.save_game()

func slots() -> void:
	await start()
	check(not game.menu.newcomer and "Continue" in words(game.menu._root), "the next time it offers Continue")
	check(game.magic == 321 and absf(game.day.hour - 0.4) < 0.01, "with your magic and the time of day")
	check(words(game.menu._root).any(func(t): return "321 magic" in t), "and says how far you are")
	check("New game" in words(game.menu._root) and "Saved games" in words(game.menu._root), "beside it a new game and the saved games")
	await press("New game")
	check(int(Settings.value("slot")) == 2, "a new game goes in an empty place")
	await start()
	check(game.intro != null and not game.intro.waiting and game.magic == 0 and game.save_path != BASE, "which starts from nothing, straight with the film")
	check(not game.save_game(), "and the film itself saves nothing")
	await start()
	check(game.menu.at_title(), "left during the film, the title comes back")
	check(game.read_save(BASE).magic == 321, "and the first game is untouched")
	await press("Saved games")
	await press("Remove")
	await press("Keep it")
	check(FileAccess.file_exists(BASE), "nothing goes without a yes")
	check(game.menu.page == "games", "and you are back at the list")
	Settings.choose("slot", 1)                   # the one you are in, which once stopped the whole game
	await start()
	await press("Saved games")
	await press("Remove")
	await press("Remove it")
	check(game.menu.page == "games" and words(game.menu._root).count("New game") == 3, "removing the game you are in leaves you at the list")
	await press("Back")
	check("New game" in words(game.menu._root) and not "Continue" in words(game.menu._root), "with nothing left to continue")
	check(not game.save_game() and not FileAccess.file_exists(BASE), "and it does not come back")
	var kept := Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("menu_test.json.removed"))
	check(not FileAccess.file_exists(BASE) and kept.size() >= 1, "a removed game leaves the list but stays on the disk")

func settings() -> void:
	game.menu.show_page("settings")
	await wait(2)
	await press("Always day")
	check(not Settings.value("nights"), "a choice on the page takes hold")
	game.menu._change("nights", true)
	game.menu._change("mouse", 2.0)
	game.menu._change("view", 90.0)
	game.menu._change("music", 0.0)
	check(game.player.hand_speed == 2.0 and game.player.camera.fov == 90.0, "mouse and view change at once")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Sound")), "music can be off with the sounds on")
	Settings.now = {}
	check(Settings.value("view") == 90.0, "and it is remembered")
	game.menu._change("music", 0.6)

func days() -> void:
	game.menu.newcomer = false
	game.menu.play()
	await wait(2)
	game.raid.on = false
	var day: Node3D = game.day
	var sun: DirectionalLight3D = day._sun
	var env: Environment = day._env
	var darkest := INF
	var steepest := 0.0
	var last := -1.0
	for n in 401:
		day.hour = fposmod(n / 400.0, 1.0)
		day.show_hour()
		# what a flat stone facing up gets, sun or moon and sky together
		var light: float = (sun.light_color.get_luminance() * sun.light_energy * maxf(sun.global_basis.z.y, 0.0) if sun.visible else 0.0) + env.ambient_light_color.get_luminance() * env.ambient_light_energy
		darkest = minf(darkest, light)
		if last >= 0.0:
			steepest = maxf(steepest, absf(light - last))
		last = light
	check(darkest > 0.42, "it is never too dark to work (%.2f at the darkest)" % darkest)
	check(steepest < 0.05, "and no moment jumps (%.3f)" % steepest)
	day.hour = 0.3
	day.show_hour()
	check(day.night == 0.0 and not day._own.visible, "no lamp by day")
	day.hour = 0.84
	day.show_hour()
	check(day.night == 1.0 and day._own.visible and day._pool_node.visible, "at night your lamp and the street lamps are lit")
	var hour: float = day.hour
	await wait(200)                          # ten seconds
	check(absf(day.hour - hour - 10.0 / day.LONG) < 0.002, "a day takes a quarter of an hour")
	game.menu._change("nights", false)
	day.show_hour()
	check(day.night == 0.0, "\"Always day\" keeps it light")
	game.menu._change("nights", true)

func music() -> void:
	var m: Node = game.music
	game.day.hour = 0.8
	await wait(10)
	check(m.piece == "night" and m.playing == "night", "the night has its own piece")
	await wait(80)
	check(m._voices.filter(func(v): return v.loud > 0.5).size() == 1, "one piece at a time")
	game.raid.begin()
	await wait(80)
	check(m.playing == "raid", "a raid too")
	game.raid.finish()
	game.day.hour = 0.2
	await wait(5)
	for n in 60 * 20:
		if not game.raid.active:
			break
		await process_frame
	game.day.hour = 0.2
	await wait(5)
	check(m.piece == "day", "and the day comes back")
	for voice: Dictionary in m._voices:
		voice.left = 1.0
	await wait(100)
	check(m.playing != "" and m._voices.any(func(v): return v.to > 0.0 and v.left > 20.0), "as one piece ends the next is already playing")
	var quiet := 0
	for n in 60 * 5:                             # through the change there is never a silence
		await process_frame
		var loud := 0.0
		for voice: Dictionary in m._voices:
			loud += voice.loud
		quiet += int(loud < 0.35)
	check(quiet == 0, "with never a gap between them (%d pictures)" % quiet)
