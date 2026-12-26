extends Node
## Only in the test build (the "demo" feature): it opens with everything owned and
## all the moss still on him, and a meter shows what you and the pixies really lift.
## Shortcuts reach every other stage of the game in minutes. It keeps its own save.
##
## P  steps through the pixies: none, one, each upgrade in turn, all of them
## T  steps the quick potions: none, I, II, II and Nimble Fingers
## Y  puts all the moss back on
## F  fills your bag, to pour it
##
## G  +5,000 magic                U  own every upgrade sold here
## K  finish the moss on the area you are working on
## L  finish that area's secrets  J  wake him and go to the other guardian
## I  a new game from the opening film, in a save of its own; reload the page to
##    be back in the ordinary test save
## R  the gargoyles come now     N  three hours later
## V  goes to Bodkin's counter and speaks to him
## -  everything bought: Bodkin casts his spell (again, if he has already)
## O  the dragon and the waking, as if all of him were clean; afterwards the test
##    save is just as it was
## X  the next surprise: golden moss, mossling, rain, hen, star
## Z  the next lost thing
## =  the next house clean, Osric's cottage first; from the sixth on, all the rest (B: the broom)
## F9 the opening film again, over whatever you are doing; 1 to 7 jump to a scene of it
## H  show or hide this list

const Upgrades := preload("res://slice/upgrades.gd")

const HELP := "TEST BUILD (its own save): everything is yours but the runes\nMouse wheel  change tool     T  quick potions on / off\nP  pixies, one upgrade at a time\n0  fill your bag, then E at a cauldron     Y  all the moss back\nG  +5000 magic     U  all upgrades\nK  finish this area's moss     L  its secrets\nJ  skip to the other guardian     H  hide this\nX  a surprise, each in turn     Z  go to a lost thing\nR  gargoyle raid now     F  your rain potion     N  later in the day\nV  visit Bodkin's shop\n-  Bodkin's spell     O  the dragon\n=  a clean house (6 times: all, and the broom)\nI  new game with the opening (your save is kept)\nF9  the opening film (1 to 7: its scenes)"

var game: Node
var _label := Label.new()
var _meter := Label.new()
var _step := -1                  # which pixie step P has reached
var _brew := 3
var _seen: Array = []            # [time, moss lifted by you, by the pixies]
var _yours := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.text = HELP
	_label.add_theme_font_override("font", load("res://slice/look.gd").bold())
	_label.position = Vector2(22, 262)
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color("f7f0dd"))
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	_meter.add_theme_font_override("font", load("res://slice/look.gd").heavy())
	_meter.add_theme_font_size_override("font_size", 20)
	_meter.add_theme_color_override("font_color", Color("ffe9a8"))
	_meter.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	_meter.add_theme_constant_override("outline_size", 7)
	_meter.position = Vector2(22, 590)
	layer.add_child(_meter)
	if not game.fresh and game.autosave and not FileAccess.file_exists(game.save_path) and not FileAccess.file_exists(game.save_path + ".bak"):
		_begin()

## The first time: everything but the two things that empty your bag for you.
func _begin() -> void:
	var owned: Array = []
	for c in Upgrades.CATEGORIES.size():
		for row in Upgrades.list(c):
			if row.get("land", 1) == 1 and c != 4 and not row.id in ["connection", "courier"]:      # the runes are for you to buy; U gives them
				owned.append(row.id)
	_write({"version": 4, "guardian": 1, "tool": 2, "owned": owned, "workshop": true, "sponge": true, "beautiful": false, "tutorial": -1,
		"magic": 20000, "sack": 0.0, "hour": game.day.MORNING, "lands": {"1": _untouched()}})

## How a guardian lies before anyone has touched him.
func _untouched() -> Dictionary:
	var moss := {"buried": "1", "cut": "2"}
	for label: String in game.hand.parts:
		var has := PackedByteArray()
		has.resize(game.hand.parts[label].has.size())
		has.fill(1)
		moss[label] = Marshalls.raw_to_base64(has.compress(FileAccess.COMPRESSION_DEFLATE))
	var none := game.hand.AREAS.map(func(_a): return [false, false]) as Array
	return {"turns": game.hand.AREAS.map(func(_a): return 0), "finished": none, "restored": 0, "awake": false, "share": 0.0, "piles": [], "moss": moss, "features": {},
		"player": [game.start.x, game.start.y, game.start.z, game.player.rotation.y]}

func _write(data: Dictionary) -> void:
	var file := FileAccess.open(game.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.device == game.Controls.OURS or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_G: grant()
		KEY_P: pixie_step()
		KEY_T: quick_step()
		KEY_Y: moss_back()
		KEY_0: fill_bag()
		KEY_U: own_all()
		KEY_K: finish_moss()
		KEY_L: finish_secrets()
		KEY_J: skip_guardian()
		KEY_I: fresh_start()
		KEY_R: game.raid.begin()
		KEY_X: next_surprise()
		KEY_Z: next_lost()
		KEY_N: game.day.hour = fposmod(game.day.hour + 0.125, 1.0)
		KEY_MINUS: bodkin()
		KEY_EQUAL: next_house()
		KEY_O: dragon()
		KEY_V: visit()
		KEY_H: _label.visible = not _label.visible
		KEY_F9:
			if not game.engaged():
				game.play_intro(true)
				game.intro.begin()

const PIXIE_STEPS := ["pixie1", "mitts1", "wings1", "pixies", "mitts2", "bright", "swarm", "mitts3", "greater"]

## The next house clean, the cottage first: you see it finish.
func next_house() -> void:
	var left: Array = game.mossy.homes.keys().filter(func(k): return not game.mossy.clean(k))
	if left.is_empty() or game.engaged() or game.mossy._thank_in > 0.0:
		return
	if "cottage" in left:
		left = ["cottage"]
	if game.mossy.done.size() >= 5:              # and the others go along with it
		for key: String in left.slice(1):
			game.mossy.done.append(key)
			game.mossy._homely(game.mossy.homes[key])
			for node: Node3D in game.mossy.homes[key].get("nodes", []):
				node.queue_free()
	var one: Dictionary = game.mossy.homes[left[0]]
	var h: Dictionary = one.home
	if not one.has("coat"):
		game.mossy._clothe(one)
	var spot: Vector3 = h.root.global_transform * Vector3(0, 0.1, h.deep * 0.5 + 7.0)
	game.player.let_go()
	game.player.global_position = spot
	game.player.rotation.y = h.turn
	one.left = 0.0
	one.dirty = true

func pixie_step() -> void:
	if _step < 0:
		_step = PIXIE_STEPS.size()                 # they are all here at first
	_step = (_step + 1) % (PIXIE_STEPS.size() + 1)
	for n in PIXIE_STEPS.size():
		if n < _step:
			game.owned[PIXIE_STEPS[n]] = true
		else:
			game.owned.erase(PIXIE_STEPS[n])
	for pixie: Dictionary in game.pixies.list.slice(game.pixies.wanted()):
		pixie.node.queue_free()
	game.pixies.list.resize(mini(game.pixies.list.size(), game.pixies.wanted()))
	_seen.clear()
	game.say("No pixies" if _step == 0 else "Pixies: %s  (up to %.1f moss a second)" % [Upgrades.find(PIXIE_STEPS[_step - 1]).name, game.pixies.rate(game.owned)], 4.0)

func quick_step() -> void:
	_brew = (_brew + 1) % 4
	for pair: Array in [["quick1", 1], ["quick2", 2], ["dexterity", 3]]:
		if _brew >= pair[1]:
			game.owned[pair[0]] = true
		else:
			game.owned.erase(pair[0])
	_seen.clear()
	game.say(["No quick potions", "Quick Hands", "Quick Hands II", "Quick Hands II and Nimble Fingers"][_brew], 3.0)

func moss_back() -> void:
	if game.intro != null or game.turning >= 0:
		return
	game.save_game()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	data.lands[str(game.guardian)] = _untouched()
	_write(data)
	game.autosave = false
	game.reload(true)

var _turn := -1

func next_surprise() -> void:
	_turn = (_turn + 1) % game.surprise.KINDS.size()
	game.surprise.begin(game.surprise.KINDS[_turn])
	if game.surprise.kind == "":
		_turn -= 1
		game.say("Look at some moss first: it needs room to happen.", 2.0)

func next_lost() -> void:
	for spot: Dictionary in game.surprise._spots:
		if not game.surprise.found.has(spot.key) and not game.surprise.carried.has(spot.key):
			if game.hand.settled_side(spot.area) != spot.side:      # it is on the side he still lies on
				game.hand.turns[spot.area] = 1
				game.hand.pose(spot.area, 1.0)
				await get_tree().physics_frame
			var at: Vector3 = game.surprise.where(spot)
			game.player.let_go()
			for n in 24:                         # beside it, wherever there is room to stand
				var out := Vector3(cos(n * TAU / 12.0), 0, sin(n * TAU / 12.0)) * (2.8 if n < 12 else 1.8)
				var floor_: Dictionary = game.ray(at + out + Vector3(0, 3.5, 0), at + out - Vector3(0, 3.5, 0))
				if not floor_.is_empty() and floor_.normal.y > 0.6 and game.ray(floor_.position + Vector3(0, 1.6, 0), at + Vector3(0, 0.8, 0)).is_empty():
					game.player.position = floor_.position + Vector3(0, 0.2, 0)
					break
			game.player.velocity = Vector3.ZERO
			game.player.rotation.y = atan2(game.player.position.x - at.x, game.player.position.z - at.z)
			game.player.camera.rotation.x = -0.5
			return
	game.say("You have everything Osric lost here.", 3.0)

func fill_bag() -> void:
	if game.owned.has("connection"):
		game.owned.erase("connection")
	game.sack = game.capacity()

func grant() -> void:
	game.magic += 5000
	game.say("+5000 magic", 1.5)

func own_all() -> void:
	game.workshop_seen = true
	for c in Upgrades.CATEGORIES.size():
		for row in Upgrades.list(c):
			if row.get("land", 1) <= game.guardian:
				game.owned[row.id] = true
	for i in Upgrades.EQUIPMENT.size():
		if game.owned.has(Upgrades.EQUIPMENT[i].id):
			game.tool = i
	game.refresh()
	game.say("Every upgrade sold here is yours. Mouse wheel changes tools.", 3.0)

func _process(_delta: float) -> void:
	_label.modulate.a = 1.0 if game.hud.visible and not game.shop.counter.showing() else 0.0      # not over Bodkin's face, nor the title
	_meter.visible = _label.modulate.a > 0.0 and game.hud.visible
	var now := Time.get_ticks_msec() * 0.001
	_yours = game.lifted
	_seen.append([now, _yours, game.pixies.cleaned])
	while _seen.size() > 2 and now - _seen[0][0] > 4.0:
		_seen.pop_front()
	var span: float = maxf(now - _seen[0][0], 1.0)
	_meter.text = "%s: %.1f moss a second\nPixies: %.1f moss a second" % [Upgrades.EQUIPMENT[game.tool].name, (_yours - _seen[0][1]) / span, (game.pixies.cleaned - _seen[0][2]) / span]

func visit() -> void:
	if game.spell != null or game.intro != null or game.turning >= 0 or game.shop.visible or game._ending != null:
		return
	game.player.let_go()
	game.player.position = game.keeper.to_global(Vector3(0.4, 0.1, 2.3))
	game.player.rotation = Vector3(0, game.keeper.global_rotation.y, 0)
	game.open_shop()

func bodkin() -> void:
	if game.spell != null or game.intro != null or game.turning >= 0 or game.shop.visible:
		return
	for c in Upgrades.CATEGORIES.size():
		for row in Upgrades.list(c):
			game.owned[row.id] = true
	game.workshop_seen = true
	game.beautiful = false
	game.keeper.become(false)
	game.refresh()
	game.player.let_go()
	game.player.position = game.keeper.to_global(Vector3(0.6, 0.1, 3.0))
	if game.spell_ready():
		game.begin_spell()

func dragon() -> void:
	if game.spell != null or game.intro != null or game.turning >= 0 or game.shop.visible or game._ending != null:
		return
	if game.guardian != 1 or game.awake:
		game.say("The dragon comes in the first valley, before he wakes. (J goes there; I starts a new game.)", 5.0)
		return
	game.save_game()
	game.replay = true                           # from here on nothing is saved
	for part: Dictionary in game.hand.parts.values():
		for shell: MeshInstance3D in part.shells + part.get("ball_shells", []):
			shell.visible = false
		part.sprig_node.visible = false
	for f: Dictionary in game.features.list:
		for p: Dictionary in f.points:
			if p.veil != null:
				p.veil.visible = false
			if p.sign != null and not p.open:
				p.sign.visible = false
	game.player.let_go()
	game.wake()

## The area you are on: the nearest unfinished one.
func finish_moss() -> void:
	var a: int = game.current_area()
	if not game.area_open(a):
		return
	game.earn(game.units(game.hand.shed(a, game.hand.settled_side(a))))

func finish_secrets() -> void:
	var a: int = game.current_area()
	for f: Dictionary in game.features.list:
		if f.done or game.hand.parts[f.part].area_index != a or f.get("side", 0) != game.hand.settled_side(a):
			continue
		for p: Dictionary in f.points:
			p.open = true
			p.hits = 1
		game.features._check_done(f)

func skip_guardian() -> void:
	game.awake = true
	game.travel_to(2 if game.guardian == 1 else 1)

## Only ever clears the throwaway save, never the test save.
func fresh_start() -> void:
	if game.intro != null:
		return
	game.save_game()
	for end in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(game.OPENING_SAVE + end):
			DirAccess.remove_absolute(game.OPENING_SAVE + end)
	game.fresh = true
	game.reload(true)
