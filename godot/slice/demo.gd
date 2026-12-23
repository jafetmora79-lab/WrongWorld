extends Node
## Only in the test build (the "demo" feature): shortcuts so every stage of the
## game can be reached and judged in minutes. It keeps its own save.
##
## G  +5,000 magic and power      U  own every upgrade sold here
## K  finish the moss on the area you are working on
## L  finish that area's secrets  J  wake him and go to the other guardian
## I  a new game from the opening film, in a save of its own; reload the page to
##    be back in the ordinary test save
## R  the gargoyles come now     N  three hours later
## V  goes to Bodkin's counter and speaks to him
## B  everything bought: Bodkin casts his spell (again, if he has already)
## O  the dragon and the waking, as if all of him were clean; afterwards the test
##    save is just as it was
## H  show or hide this list

const Upgrades := preload("res://slice/upgrades.gd")

const HELP := "TEST BUILD (its own save)\nG  +5000 magic     U  all upgrades\nK  finish this area's moss     L  its secrets\nJ  skip to the other guardian     H  hide this\nR  gargoyle raid now     N  later in the day\nV  visit Bodkin's shop\nB  Bodkin's spell     O  the dragon\nI  new game with the opening (your save is kept)"

var game: Node
var _label := Label.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.text = HELP
	_label.add_theme_font_override("font", load("res://slice/look.gd").bold())
	_label.position = Vector2(22, 190)
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_color", Color("f7f0dd"))
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_G: grant()
		KEY_U: own_all()
		KEY_K: finish_moss()
		KEY_L: finish_secrets()
		KEY_J: skip_guardian()
		KEY_I: fresh_start()
		KEY_R: game.raid.begin()
		KEY_N: game.day.hour = fposmod(game.day.hour + 0.125, 1.0)
		KEY_B: bodkin()
		KEY_O: dragon()
		KEY_V: visit()
		KEY_H: _label.visible = not _label.visible

func grant() -> void:
	game.magic += 5000
	game.power += 5000
	game.say("+5000 magic", 1.5)

func own_all() -> void:
	game.workshop_seen = true
	for c in 4:
		for row in Upgrades.list(c):
			if row.get("land", 1) <= game.guardian:
				game.owned[row.id] = true
	for i in Upgrades.EQUIPMENT.size():
		if game.owned.has(Upgrades.EQUIPMENT[i].id):
			game.tool = i
	game.refresh()
	game.say("Every upgrade sold here is yours. Mouse wheel changes tools.", 3.0)

func _process(_delta: float) -> void:
	_label.modulate.a = 0.0 if game.shop.counter.showing() else 1.0      # not over Bodkin's face

func visit() -> void:
	if game.spell != null or game.intro != null or game.turning >= 0 or game.shop.visible or game._ending != null:
		return
	game.player.let_go()
	game.player.position = game.keeper.to_global(Vector3(0.4, 0.1, 2.3))
	game.player.rotation = Vector3(0, game.keeper.global_rotation.y, 0)
	game.open_shop(true)

func bodkin() -> void:
	if game.spell != null or game.intro != null or game.turning >= 0 or game.shop.visible:
		return
	for c in 4:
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
		for shell: MeshInstance3D in part.shells:
			shell.visible = false
		part.sprig_node.visible = false
	for f: Dictionary in game.features.list:
		for p: Dictionary in f.points:
			if p.veil != null:
				p.veil.visible = false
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
