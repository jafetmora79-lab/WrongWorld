extends Node3D
## The whole loop: clean him area by area, buy tools and abilities, climb him, ask
## the wizard to turn his hands, arms and legs, and finally wake him.

const Pat := preload("res://slice/pat.gd")
const Giant := preload("res://slice/giant.gd")
const Player := preload("res://slice/climber.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Hum := preload("res://scripts/hum.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Cleaning := preload("res://slice/cleaning.gd")
const Pixies := preload("res://slice/pixies.gd")
const Arms := preload("res://slice/arms.gd")
const Shop := preload("res://slice/shop.gd")
const Quake := preload("res://slice/quake.gd")
const Pace := preload("res://slice/pace.gd")
const Glide := preload("res://slice/glide.gd")
const Features := preload("res://slice/features.gd")
const Village := preload("res://slice/village.gd")
const Overview := preload("res://slice/overview.gd")
const Turtle := preload("res://slice/turtle.gd")
const MapView := preload("res://slice/map.gd")
const Hud := preload("res://slice/hud.gd")
const Look := preload("res://slice/look.gd")
const Intro := preload("res://slice/intro.gd")
const Plan := preload("res://slice/plan.gd")
const Board := preload("res://slice/board.gd")
const Town := preload("res://slice/town.gd")
const Thicket := preload("res://slice/thicket.gd")
const Folk := preload("res://slice/folk.gd")
const Bubble := preload("res://slice/bubble.gd")
const Kit := preload("res://slice/kit.gd")
const Raid := preload("res://slice/raid.gd")
const Keeper := preload("res://slice/keeper.gd")
const Surprise := preload("res://slice/surprise.gd")
const Rack := preload("res://slice/rack.gd")
const Stands := preload("res://slice/stands.gd")
const Tower := preload("res://slice/tower.gd")
const Mossy := preload("res://slice/mossy.gd")
const Golden := preload("res://slice/golden.gd")
const Broom := preload("res://slice/broom.gd")
const Hook := preload("res://slice/hook.gd")
const Rescue := preload("res://slice/rescue.gd")
const Beauty := preload("res://slice/beauty.gd")
const Houses := preload("res://slice/houses.gd")
const Tutorial := preload("res://slice/tutorial.gd")
const Menu := preload("res://slice/menu.gd")
const Settings := preload("res://slice/settings.gd")
const Deeds := preload("res://slice/deeds.gd")
const Controls := preload("res://slice/controls.gd")
const Quality := preload("res://slice/quality.gd")
const Fringe := preload("res://slice/fringe.gd")
const Air := preload("res://slice/air.gd")
const Alive := preload("res://slice/alive.gd")
const Day := preload("res://slice/day.gd")
const Music := preload("res://slice/music.gd")
const Chooser := preload("res://slice/chooser.gd")
const Sheets := preload("res://slice/sheets.gd")
const Pieces := preload("res://slice/pieces.gd")
const Reading := preload("res://slice/reading.gd")
const Scrub := preload("res://slice/scrub.gd")
const Speech := preload("res://slice/speech.gd")
const SAVE := "user://dont_wake_him.json"

const TOOLS := Upgrades.EQUIPMENT
const DONE_CLEAN := 0.96          # past this the last scraps drop off
const TURN_SECONDS := 7.0          # how long his words stay up
const LAND_SHAKE := 1.1
const RUNE_AFTER := 1            # restored areas before cauldrons can carry you
const RESTORE_BONUS := 150
const SPICES := ["spice1", "spice2", "spice3", "spice4", "spice5"]
const OPENING_SAVE := "user://test_opening.json"
static var fresh := false         # test build only: playing a throwaway new game
## What the old save's tool ladder cost, so an old save can be paid back.
const OLD_PRICES := [0, 30, 130, 350, 700, 1200, 2000, 3000, 4000, 5000, 6000, 7000, 8500, 10000]
var hand: Node3D                  # the giant (the name is from the first slice)
var player: CharacterBody3D
var scenery: Node3D
var sfx: Node
var hum := Hum.new()             # and the ones that run on
var cleaning := Cleaning.new()
var pixies := Pixies.new()
var shop := Shop.new()
var chooser := Chooser.new()      # which part shall he move?
var sheets := Sheets.new()        # and the torn sheets of it
var pieces := Pieces.new()        # the moss you see flying to your bag
var reading := Reading.new()      # a found thing, held up in a window until you close it
var scrub := Scrub.new()          # right up to an ancient sign with the sponge
var speech := Speech.new()        # the wizard's own box
var quake := Quake.new()
var features := Features.new()
var village := Village.new()
var overview := Overview.new()
var guardian := 0                 # 1 the giant, 2 the turtle; 0 reads the save
var lands := {}                   # guardian number (as text) -> how far that one is
var cauldrons: Array = []
var bench := Vector3.ZERO
var start := Vector3.ZERO
var _shake_left := 0.0
var owned := {"hands": true, "pouch": true}
var workshop_seen := false
var sponge_known := false        # the wizard has given you his moon sponge
## What he says when you come to him about the first mark, one line for each E.
const SIGN_TALK := [
	"Wizard: A mark, cut into his stone? Let me think. I have only ever read of them...",
	"Wizard: Yes. An ancient sign! The curse shuts him in with them. That is why he cannot hear me.",
	"Wizard: If you wash them off, I may be able to speak to him in his sleep, and ask him to turn over for you. Here, take my moon sponge.",
]

var tool := 0
var magic := 0
var sack := 0.0                   # moss carried, in units
var piles: Array = []             # {at, count, node}
var finished: Array = []          # per area: [side 0 done, side 1 done]
var restored := 0                 # areas finished
var awake := false
var turning := -1                 # which area is moving
var _turn_words := []
var turn_time := 0.0              # below 0 you are still on your way to watch
var glide := Glide.new()
var _thudded := false
var _goal_key := []
var _goal_now := {}
var pace := Pace.new()
var _mouse_here := false
var _ask_time := -1.0            # how long the browser has kept us waiting for the mouse
var _wizard_to := Vector3.INF
var _woke_from := Transform3D()
var autosave := true
var save_path := SAVE
var base_path := SAVE            # the first slot; the others are named after it
var menu := Menu.new()
var controls := Controls.new()
var deeds := Deeds.new()
var day := Day.new()
var music := Music.new()
var _had_mouse := false
var with_title := false          # the title, even with another save (for its test)
static var straight_in := false  # the scene starts again without the title
static var curtain: CanvasLayer   # the picture shown meanwhile
var leaving := false

var _clicked := false
var _tried_capture := false
var _cursor := Vector2(-1, -1)
var keeper := Keeper.new()
var stands := Stands.new()
var tower := Tower.new()          # his, on the far peak
var mossy := Mossy.new()          # the houses
var golden := Golden.new()        # what is clean at last lights up
var broom := Broom.new()
var hook := Hook.new()
var beautiful := false            # Bodkin has cast his spell
var spell: Beauty                 # while he is casting it
var raid := Raid.new()
var rack := Rack.new()
var surprise := Surprise.new()
var _ring := FlowRing.new()
var _call_in := 1.0              # until the wizard next thinks where he is wanted
var _bits: Array[CPUParticles3D] = []
var _bit_next := 0
var _beams: Array = []           # columns of light over what is left, for a few seconds after H
var bubble := Bubble.new()        # what the townsfolk say
var _villagers: Array = []
var _save_in := 20.0
var quality := Quality.new()
var fringe := Fringe.new()
var air := Air.new()
var alive := Alive.new()
var _breath_in := 3.0
var _seek := 0.0                 # how much longer they show
var _earned := 0.0                # fractions of a unit not yet paid
var _message_time := 0.0
var _owed := 0.0                 # magic still flying into a cauldron: not on the counter yet
var _pot_at := Vector3.ZERO
var _heave_next := 0
var _plop_in := 0.0
var lifted := 0.0                # moss your own tools have taken off, since the game began
var _owed_part := 0.0            # what each share of the pour is worth
var _pop := 0.0                  # the counter jumps as it lands
var _ending: Camera3D
var _ending_time := 0.0
var rescue: Node                 # the dragon, before he wakes; null the rest of the time
var replay := false              # the test build is only showing it: nothing is kept
var _eyes: Array = []
var hud := Hud.new()
var tutorial := Tutorial.new()
var board := Board.new()
var intro: Intro                  # the opening film, while it runs
var plan: Plan                    # and then the wizard, telling you his
var _message: Label = hud.message
var _end_panel := Label.new()
var _cross := Panel.new()
var _map := MapView.new()

func _ready() -> void:
	# with a save of its own (the tests) it goes straight to the game
	var titled := autosave and (save_path == SAVE or with_title)
	if OS.has_feature("demo"):
		save_path = OPENING_SAVE if fresh else "user://tryout.json"
	base_path = save_path
	if titled and not fresh:
		save_path = Settings.path(base_path, int(Settings.value("slot")))
	Settings.apply(get_tree())
	var saved := _read_save() if autosave else {}
	if guardian == 0:
		guardian = int(saved.get("guardian", 1))
	hand = Turtle.new() if guardian == 2 else Giant.new()
	var places: Dictionary = hand.places()
	cauldrons = places.cauldrons.duplicate()
	bench = places.stands[0][0]
	start = places.start
	scenery = Scenery.new()
	scenery.cauldrons = cauldrons
	scenery.wizard_home = places.wizard
	scenery.clearing = Rect2(-95, -150, 190, 260)
	scenery.village_offset = Vector3(25, 0, -55)
	scenery.meadow = Rect2i(-6, -11, 13, 17)
	scenery.town = Town.new()
	scenery.town.setup(scenery, start)
	scenery.thicket = Thicket.new()
	scenery.add_child(scenery.thicket)
	add_child(scenery)
	for pot in scenery.pots:
		pot.landed.connect(_landed)
	add_child(hand)
	var keep := [[start, 3.5], [bench, 3.0], [places.wizard, 2.5]]
	for spot: Array in places.stands.slice(1):       # room to walk up to it
		keep.append([spot[0], 4.5])
		keep.append([spot[0] + Basis(Vector3.UP, spot[1]).z * 4.0, 3.5])
	if scenery.town.playground != Vector3.INF:
		keep.append([scenery.town.playground, 3.6])
	for a in hand.AREAS.size():
		keep.append([hand.watch_spot(a), 3.0])
	keep.append([Board.AT, 2.4])
	keep.append([Board.AT + Basis(Vector3.UP, Board.TURN).z * 2.5, 2.2])
	scenery.add_child(board)
	scenery.thicket.setup(scenery, scenery.town, hand, keep)
	scenery.dress(hand)
	for a in hand.AREAS.size():
		finished.append([false, false])
	sfx = Sfx.new()
	add_child(sfx)
	add_child(hum)
	player = Player.new()
	player.position = start
	var look := Vector3(46, 0, -10) if guardian == 1 else Vector3.ZERO
	player.rotation.y = atan2(-(look.x - start.x), -(look.z - start.z))
	add_child(player)
	player.owned = owned
	player.camera.cull_mask &= ~MapView.PAINT
	_build_bench()
	add_child(cleaning)
	cleaning.setup(self)
	rack.setup(self)
	add_child(golden)
	golden.setup(self)
	broom.setup(self)
	add_child(hook)
	hook.setup(self)
	add_child(quake)
	add_child(glide)
	add_child(features)
	features.setup(self)
	add_child(village)
	village.setup(self)
	add_child(pixies)
	pixies.setup(self)
	add_child(raid)
	raid.setup(self)
	raid.on = autosave
	add_child(pieces)
	pieces.setup(self)
	add_child(sheets)
	sheets.setup(self)
	add_child(reading)
	reading.setup(self)
	add_child(scrub)
	scrub.setup(self)
	add_child(speech)
	speech.setup(self)
	add_child(bubble)
	bubble.setup(self)
	add_child(surprise)
	surprise.setup(self)
	add_child(mossy)
	mossy.setup(self)
	surprise.on = autosave
	add_child(day)
	day.setup(self)
	add_child(quality)
	quality.setup(self)
	add_child(pace)
	pace.setup(self)
	add_child(fringe)
	fringe.setup(self)
	add_child(air)
	air.setup(self)
	add_child(alive)
	alive.setup(self)
	add_child(deeds)
	deeds.setup(self)
	add_child(controls)
	controls.setup(self)
	add_child(menu)
	menu.setup(self)
	add_child(music)
	music.setup(self)
	apply_settings()
	_build_effects()
	_build_hud()
	refresh()
	if OS.has_feature("demo"):
		var demo: Node = load("res://slice/demo.gd").new()
		add_child(demo)
		demo.setup(self)
	if autosave and load_game():
		if _message.text == "":
			say("Welcome back.", 3.0)
	elif guardian == 2:
		say("The mountain to the north has been sleeping longer than anyone remembers.", 8.0)
	elif titled and not straight_in:
		menu.newcomer = true
	elif autosave:
		play_intro()
		if titled:
			intro.begin()
	grow_village(true)
	var film := OS.get_environment("FILM")       # straight to the opening film, or a scene of it (slice/intro.gd)
	if film != "":
		if intro == null:
			play_intro(true)
		menu.newcomer = false
		intro.jump(film)
	hud.visible = intro == null
	if titled and not straight_in and film == "":
		hud.visible = false
		_message.text = ""
		menu.title()
	_no_aim()
	straight_in = false
	if is_instance_valid(curtain):               # the picture stays until there is something behind it
		var over: CanvasLayer = curtain
		curtain = null
		get_tree().create_timer(0.15).timeout.connect(over.queue_free)

## The scene from the start: to the title, or straight into the game.
func reload(into: bool) -> void:
	straight_in = into
	get_tree().paused = false
	if get_tree().current_scene == null or leaving:
		return
	leaving = true
	curtain = _curtain()
	get_tree().root.add_child(curtain)
	await get_tree().process_frame               # so that it is seen: growing him again takes a moment
	await get_tree().process_frame
	get_tree().reload_current_scene()

func _curtain() -> CanvasLayer:
	var over := CanvasLayer.new()
	over.layer = 100
	var picture := TextureRect.new()
	picture.texture = load("res://assets/hud/loading.png")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	over.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var words := Look.outline(Look.words("Growing the moss...", 26, Look.title()), 7)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picture.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -104
	words.offset_bottom = -64
	return over

func apply_settings() -> void:
	if quality.game != null:
		quality.apply()
		pace.apply()
	player.hand_speed = float(Settings.value("mouse"))
	player.camera.fov = float(Settings.value("view"))
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if Settings.value("wide") else DisplayServer.WINDOW_MODE_WINDOWED
		var is_wide := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if is_wide != bool(Settings.value("wide")):
			DisplayServer.window_set_mode(want)

## The menu caught the mouse for us: the next click already cleans.
func took_mouse() -> void:
	_tried_capture = true
	_ask_time = 0.0
	_clicked = false
	_had_mouse = false

## A new game opens with the story, then the first steps. `again` is only the story.
func play_intro(again := false) -> void:
	intro = Intro.new()
	add_child(intro)
	if not again:
		intro.over.connect(begin_plan)
	intro.setup(self)
	cleaning.held.visible = false
	cleaning.arms.visible = false

## The wizard explains himself, and then goes ahead of you through the first steps.
func begin_plan() -> void:
	tutorial.begin()
	plan = Plan.new()
	add_child(plan)
	plan.setup(self)
	cleaning.held.visible = false
	cleaning.arms.visible = false

func filming() -> bool:
	return intro != null or plan != null

## Restored areas across both guardians.
func town_score() -> int:
	var score := restored
	for key: String in lands:
		if key != str(guardian):
			score += int(lands[key].get("restored", 0))
	return score

func grow_village(quiet := false) -> void:
	village.grow(town_score(), quiet)
	apply_bonuses()

## What everything found and rebuilt is worth, for one kind of bonus.
func bonus(kind: String) -> float:
	return features.bonus(kind) * village.bonus(kind) * surprise.bonus(kind) * raid.bonus(kind) * (1.0 + 0.1 * SPICES.filter(func(s): return owned.has(s)).size() if kind == "magic" else 1.0)

func apply_bonuses() -> void:
	player.boost = bonus("walk")

func add_cauldron(at: Vector3) -> void:
	cauldrons.append(at)
	scenery._cauldron(at)
	scenery.pots[-1].landed.connect(_landed)

func say(text: String, seconds := 3.0) -> void:
	if text.begins_with("Wizard:"):              # his words have their own box
		if turning < 0:
			scenery.wizard.talk(minf(seconds, 5.0))
		speech.call_out(text, seconds)
		return
	_message.text = Controls.tell(text)
	_message_time = seconds

func units(area: float) -> float:
	return area / Giant.UNIT_AREA

# ---------- input ----------

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_cursor = event.position
		_mouse_here = true

func _unhandled_input(event: InputEvent) -> void:
	if spell != null:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			menu.pause()
		elif event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_tried_capture = true
			_ask_time = maxf(_ask_time, 0.0)
		return
	if plan != null:
		if event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_tried_capture = true
			_ask_time = maxf(_ask_time, 0.0)
		elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_T:
			tutorial.skip()
		return
	if intro != null:
		if event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_tried_capture = true
			_ask_time = maxf(_ask_time, 0.0)
			intro.begin()
		elif event is InputEventKey and event.pressed and event.physical_keycode == Controls.CLEAN:
			intro.begin()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M and not engaged():
		overview.toggle()
		return
	if shop.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			shop.key(event.physical_keycode)
		return
	if chooser.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			chooser.key(event.physical_keycode)
		return
	if scrub.on:
		if event is InputEventMouseMotion:
			scrub.moved(event)
		elif event is InputEventKey and event.pressed and not event.echo:
			scrub.key(event.physical_keycode)
		elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if speech.on:
		if event is InputEventKey and event.pressed and not event.echo:
			speech.key(event.physical_keycode)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			speech.go_on()
		return
	if reading.on:
		if event is InputEventKey and event.pressed and not event.echo:
			reading.key(event.physical_keycode)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				_ask_time = maxf(_ask_time, 0.0)
			_tried_capture = true
			reading.close()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_ask_time = maxf(_ask_time, 0.0)
			_clicked = _tried_capture
			_tried_capture = true
		else:
			_clicked = true
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		switch_tool(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: menu.pause()
			KEY_E: interact()
			KEY_Q: grapple()
			KEY_C: portable()
			KEY_R: unstick()
			KEY_T: tutorial.skip()
			KEY_H: seek()
			KEY_F: surprise.make_rain()
			KEY_B: broom.toggle()
			KEY_BRACKETLEFT: switch_tool(-1)
			KEY_BRACKETRIGHT: switch_tool(1)
			Controls.CLEAN: _clicked = true
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				travel(event.physical_keycode - KEY_1)
			KEY_F5:
				save_game()
				say("Saved.", 1.5)

func near_bench() -> bool:
	if not stands.here:
		return false
	var at: Vector3 = keeper.to_local(player.global_position)
	return at.z > 0.0 and Vector2(at.x, at.z).length() < 3.5      # from the front: there is a wall behind

func near_wizard() -> bool:
	return player.global_position.distance_to(scenery.wizard.global_position) < 4.0

## With moss in your bag and the cauldron nearer than he is, he waits.
func pour_first() -> bool:
	var c := at_cauldron()
	return c >= 0 and near_wizard() and pourable(c) >= 1.0 and not cleaning.arms.pouring() \
		and player.position.distance_to(cauldrons[c]) < player.position.distance_to(scenery.wizard.global_position)

## Something has your whole attention: a counter, a window, a sign, the wizard.
func engaged() -> bool:
	return shop.visible or chooser.visible or reading.on or scrub.on or speech.on

## E: whatever is in front of you.
func interact() -> void:
	if not cleaning.sign_here.is_empty() and turning < 0 and _ending == null:
		scrub.open(cleaning.sign_here[0], cleaning.sign_here[1])
	elif near_bench():
		open_shop()
	elif surprise.reach() != null:
		surprise.pick_up()
	elif pour_first():
		pour()
	elif near_wizard():
		ask_wizard()
	elif mossy.owners.at_hand() != "":
		mossy.owners.talk()
	elif mossy.helper.at_hand():
		mossy.helper.talk()
	elif mossy.at_pie():
		mossy.eat()
	elif at_cauldron() >= 0:
		pour()
	elif scenery.town.cottage.use():
		pass
	else:
		_clicked = true

func unstick() -> void:
	player.let_go()
	player.position = start
	player.velocity = Vector3.ZERO

## Throws the hook at the stone you aim at (slice/hook.gd).
func grapple() -> void:
	if owned.has("grapple") and not engaged() and turning < 0 and _ending == null and not cleaning.arms.pouring() and not player.flying() and not scenery.town.cottage.inside():
		hook.begin()

## The cauldron you stand at, or -1.
func at_cauldron() -> int:
	var best := -1
	var gap := 4.0
	for c in cauldrons.size():
		var d := Vector2(player.position.x - cauldrons[c].x, player.position.z - cauldrons[c].z).length()
		if d < gap:
			gap = d
			best = c
	return best

## Rune travel: from any cauldron to the cauldron by another part of him.
func travel(n: int) -> void:
	const PLACES := [0, 2, 4, 5, 8, 9, 6, 7, 10]
	if town_score() < RUNE_AFTER or at_cauldron() < 0 or n < 0 or n >= PLACES.size():
		return
	var to: Vector3 = cauldrons[PLACES[n]]
	player.let_go()
	player.position = to + Vector3(2.0 if to.x >= 0 else -2.0, 0.2, 0)
	player.velocity = Vector3.ZERO
	sfx.play("chime", 1.4)

## The same with a controller: the next place, or the one before. False when there is no
## travelling from here.
func travel_on(by: int) -> bool:
	if town_score() < RUNE_AFTER or at_cauldron() < 0:
		return false
	_travelled = posmod(_travelled + by, 9)
	travel(_travelled)
	return true

var _travelled := -1

## You aim with the middle of the picture: the mouse is caught, or a controller is in your hands.
func steering() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Controls.pad

## Some browsers will not hand over the mouse, or not at once. Then moving it looks
## around all the same.
func _watch_mouse(delta: float) -> void:
	if steering() or not _tried_capture:
		_ask_time = -1.0
		player.free_look = false
	elif _ask_time >= 0.0:
		_ask_time += delta
		player.free_look = _ask_time > 0.8 and menu.page == "" and not shop.visible and not chooser.visible and not overview.visible
		# the arrow stops at the edge of the window, but you can keep turning there
		if player.free_look and not player.frozen and _mouse_here and _cursor.x >= 0:
			var from_middle := _cursor / get_viewport().get_visible_rect().size * 2.0 - Vector2.ONE
			var push := Vector2(signf(from_middle.x), signf(from_middle.y)) * Vector2(smoothstep(0.8, 1.0, absf(from_middle.x)), smoothstep(0.85, 1.0, absf(from_middle.y)))
			player.turn_by(push * delta * Vector2(1.8, 0.9))

## The dot in the middle, and the ring round it: only while you play.
func _no_aim() -> void:
	_cross.visible = false
	_ring.visible = false

func _process(delta: float) -> void:
	_watch_mouse(delta)
	if menu.at_title():
		hud.visible = false
		_no_aim()
		cleaning.held.visible = false
		cleaning.arms.visible = false
		day.update(delta)
		return
	# a browser frees the mouse on Esc and keeps the key to itself
	var has_mouse := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _had_mouse and not has_mouse and not shop.visible and not chooser.visible and not filming():
		menu.pause()
	_had_mouse = has_mouse
	if intro != null:
		hud.visible = false
		_no_aim()
		intro.update(delta)
		return
	if plan != null:
		hud.visible = false
		_no_aim()
		cleaning.held.visible = false
		cleaning.arms.visible = false
		_clicked = false
		day.update(delta)
		plan.update(delta)
		return
	if spell != null:
		hud.visible = false
		_no_aim()
		cleaning.held.visible = false
		cleaning.arms.visible = false
		_clicked = false
		spell.update(delta)
		day.update(delta)
		return
	var down := _tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Controls.held("clean") or (Controls.held("use") and at_cauldron() < 0)
	var pressed := _clicked
	_clicked = false
	if pressed and near_bench():
		open_shop()
		pressed = false
	elif pressed and near_wizard() and not speech.busy():
		ask_wizard()
		pressed = false
	glide.update(minf(delta, 0.05))
	_update_turn(delta)
	_update_ending(delta)
	var can_use: bool = turning < 0 and _ending == null and not engaged() and not reading.busy() and not speech.busy() and not near_bench() and not near_wizard() and not cleaning.arms.pouring() and not hook.busy() and not scenery.town.cottage.inside()
	cleaning.held.visible = turning < 0 and _ending == null and not shop.counter.showing() and not reading.on and not scrub.on and not speech.on
	hook.update(delta)
	cleaning.update(delta, pressed, down, can_use)
	scrub.update(delta)
	_update_piles()
	pixies.update(delta)
	_update_pour(delta)
	features.update(delta)
	stands.update(delta)
	raid.update(delta)
	mossy.update(delta)
	golden.update(delta)
	broom.update(delta)
	surprise.update(delta)
	_place_wizard(delta)
	day.update(delta)
	scenery.wizard.watch = player.global_position
	_pop = maxf(_pop - delta * 5.0, 0.0)
	_check_areas()
	_update_hint(delta)
	_message_time -= delta
	if _message_time <= 0.0:
		_message.text = ""
	_ring.much = cleaning.flow
	_ring.visible = _cross.visible and cleaning.flow > 0.03
	_ring.queue_redraw()
	_cross.visible = steering() and not scrub.on and not speech.on
	_update_hud()
	tutorial.update(delta)
	if autosave and _ending == null and not steering() and not player.free_look and not engaged() and _message_time <= 0.0:
		_message.text = "Click to take control"
	if player.position.y < -12.0:
		unstick()
	_breath_in -= delta
	if _breath_in <= 0.0:
		_breath_in = 7.0 + 4.0 * hand.overall()   # calmer as he heals
		var near := clampf(1.0 - player.position.distance_to(Vector3(0, 10, 55)) / 140.0, 0.0, 1.0)
		if near > 0.1 and not awake:
			sfx.play("breath", 0.5)
	_save_in -= delta
	if _save_in <= 0.0 and autosave and turning < 0:
		save_game()

# ---------- hands ----------

func aim_direction() -> Vector3:
	var camera: Camera3D = player.camera
	if steering() or _cursor.x < 0:
		return -camera.global_basis.z
	return camera.project_ray_normal(_cursor)

## What the line of sight touches: stone or ground, never anything behind it.
func look_at_point(reach: float) -> Dictionary:
	var from: Vector3 = player.camera.global_position
	return mossy.refine(ray(from, from + aim_direction() * reach), from)

## The first thing between two points. Cast in short pieces: a single long ray
## can pass straight through his stone.
func ray(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var pieces := maxi(ceili(from.distance_to(to) / 15.0), 1)
	for i in pieces:
		var query := PhysicsRayQueryParameters3D.create(from.lerp(to, float(i) / pieces), from.lerp(to, float(i + 1) / pieces))
		query.exclude = [player.get_rid()]
		query.collision_mask = ~256              # what sticky boots hold on to is not there to be hit
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			return hit
	return {}

## Removes moss, respecting the one rule: his head waits for the end.
func scrape(at: Vector3, radius: float, facing: Vector3, inside := Callable(), bite := {}) -> Dictionary:
	var got: Dictionary = hand.scrape(at, radius, facing, _allowed, inside, bite)
	mossy.scrape(at, radius, facing, inside, bite, got)
	return got

func _allowed(a: int) -> bool:
	if a != hand.HEAD or head_open():
		return true
	if at_head():
		say("The curse holds fast here. Restore the rest of him first.", 2.5)
	return false

func head_open() -> bool:
	for a in hand.AREAS.size():
		if a != hand.HEAD and not done(a):
			return false
	return true

func at_head() -> bool:
	var head_: Vector3 = hand.centre(hand.HEAD)
	return Vector2(player.position.x - head_.x, player.position.z - head_.z).length() < 30.0

func area_open(a: int) -> bool:
	return a != hand.HEAD or head_open()

func done(a: int) -> bool:
	return finished[a][0] and (finished[a][1] or not hand.can_turn(a))

func muzzle() -> Vector3:
	return player.camera.global_transform * Vector3(0.28, -0.26, -1.05)

# ---------- moss, bag and magic ----------

func capacity() -> float:
	var most := 0.0
	for row in Upgrades.COLLECTION:
		if owned.has(row.id):
			most = maxf(most, row.get("capacity", 0))
	return most * bonus("bag")

## The biggest bag you have.
func bag_id() -> String:
	var best := "pouch"
	var most := 0.0
	for row in Upgrades.COLLECTION:
		if owned.has(row.id) and row.get("capacity", 0) > most:
			most = row.capacity
			best = row.id
	return best

func bag_room() -> float:
	return INF if owned.has("connection") else maxf(capacity() - sack, 0.0)

## Moss you have just taken off him. What does not fit in the bag falls in a heap
## by your feet: nothing is ever lost.
func collect(amount: float) -> void:
	if owned.has("connection"):
		earn(amount * bonus("magic"))
		return
	var fits := minf(amount, bag_room())
	sack += fits
	if amount - fits > 0.01:
		_drop(amount - fits)

func earn(amount: float) -> void:
	_earned += amount
	if _earned >= 1.0:
		magic += int(_earned)
		_earned -= int(_earned)

## Moss that would go in if you pressed E here: your bag, and heaps by the pot.
func pourable(c: int) -> float:
	var out := sack
	for pile in piles:
		if Vector2(pile.at.x - cauldrons[c].x, pile.at.z - cauldrons[c].z).length() < 4.0:
			out += pile.count
	return out

## E at a cauldron: everything goes in, by the handful. It is yours at once; the
## counter climbs as each handful lands.
func pour() -> void:
	var c := at_cauldron()
	if c < 0 or cleaning.arms.pouring() or turning >= 0:
		return
	if pourable(c) < 1.0:
		say("Your bag is empty.", 1.2)
		return
	for pile in piles.duplicate():
		if Vector2(pile.at.x - cauldrons[c].x, pile.at.z - cauldrons[c].z).length() < 4.0:
			sack += pile.count
			pile.node.queue_free()
			piles.erase(pile)
	var amount := int(sack)
	var before := magic
	deposit(false)
	_owed = magic - before
	_owed_part = _owed
	scenery.pots[c].pour(cleaning.arms.mouth, amount)
	cleaning.arms.pour(amount, bag_id())
	surprise.poured()
	_pot_at = cauldrons[c] + Vector3(0, scenery.pots[c]._splash.position.y - 0.25, 0)
	_heave_next = 0

## Emptying your bag, you turn to the pot, and the moss goes with a heave.
func _update_pour(delta: float) -> void:
	_plop_in -= delta
	if not cleaning.arms.pouring():
		return
	var t: float = cleaning.arms._pour
	if t < 0.6:
		var to: Vector3 = _pot_at - player.camera.global_position
		var f := 1.0 - exp(-9.0 * delta)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), f)
		player.camera.rotation.x = lerp_angle(player.camera.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.0, 0.6), f)
	if _heave_next < cleaning.arms._heaves and t >= Arms.HEAVE_AT + _heave_next * Arms.HEAVE:
		_heave_next += 1
		sfx.play("pull", 0.85 - 0.08 * _heave_next)

func _landed(share: float, last: bool) -> void:
	_owed = 0.0 if last else maxf(_owed - _owed_part * share, 0.0)
	_pop = 1.0
	if _plop_in <= 0.0:                          # a heap landing is one soft tumble, not a drum roll
		_plop_in = 0.07
		sfx.play("plop", lerpf(1.35, 0.85, _owed / maxf(_owed_part, 1.0)))
	if last:
		say("+%d magic" % int(_owed_part), 2.0)
		sfx.play("cauldron")
		sfx.play("chime", 1.3)

func deposit(loud := true) -> void:
	var whole := int(sack)
	if whole < 1:
		return
	sack -= whole
	_gain(whole, loud)

func portable() -> void:
	if owned.has("portable"):
		deposit()

func nearest_cauldron(at: Vector3) -> Vector3:
	var best: Vector3 = cauldrons[0]
	for c in cauldrons:
		if at.distance_squared_to(c) < at.distance_squared_to(best):
			best = c
	return best

func _gain(amount: int, loud := true) -> void:
	amount = roundi(amount * bonus("magic"))
	magic += amount
	if loud:
		say("+%d magic" % amount, 1.5)
		sfx.play("cauldron")

# ---------- heaps of moss that did not fit ----------

func _new_pile(at: Vector3) -> Dictionary:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true
	node.multimesh.mesh = Pat.crumb(2)
	node.multimesh.instance_count = 70
	node.position = at
	add_child(node)
	var pile := {"at": at, "count": 0.0, "node": node}
	piles.append(pile)
	return pile

func _drop(amount: float) -> void:
	var feet := player.global_position
	var down := ray(feet + Vector3(0, 1.0, 0), feet + Vector3(0, -60.0, 0))
	var at: Vector3 = down.position if not down.is_empty() else Vector3(feet.x, 0, feet.z)
	for pile in piles:
		if pile.at.distance_to(at) < 3.0:
			pile.count += amount
			_shape_pile(pile)
			return
	var pile := _new_pile(at)
	pile.count = amount
	_shape_pile(pile)

## A mound of shoots that grows as you add to it.
func _shape_pile(pile: Dictionary) -> void:
	var mm: MultiMesh = pile.node.multimesh
	var shown := clampi(int(pile.count * 0.5), 5, mm.instance_count)
	mm.visible_instance_count = shown
	var radius := 0.35 + pow(pile.count, 1.0 / 3.0) * 0.14
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for n in shown:
		var angle := rng.randf() * TAU
		var out := sqrt((n + 0.5) / shown)
		angle = n * 2.4
		var up := 0.62 * (1.0 - out * out) * rng.randf_range(0.8, 1.05)
		var at := Vector3(cos(angle) * out * radius, up * radius, sin(angle) * out * radius)
		var turn := Basis.from_euler(Vector3(sin(angle) * out * 0.9, 0, -cos(angle) * out * 0.9)) * Basis(Vector3.UP, rng.randf() * TAU)
		mm.set_instance_transform(n, Transform3D(turn.scaled_local(Vector3.ONE * rng.randf_range(1.9, 2.9)), at))
		mm.set_instance_color(n, Color(0.75, 0.8, 0.8).lerp(Color(1.2, 1.05, 1.0), rng.randf()) if n % 7 != 3 else Color(1.0, 0.24, 6.0))

## Walk over a heap to bag it. One beside a cauldron goes in when you pour.
func _update_piles() -> void:
	for pile in piles.duplicate():
		if pile.at.distance_to(player.global_position) >= 2.2 or bag_room() < 1.0:
			continue
		var taken := minf(pile.count, bag_room())
		pile.count -= taken
		collect(taken)
		if pile.count >= 1.0:
			_shape_pile(pile)
			continue
		pile.node.queue_free()
		piles.erase(pile)

# ---------- effects ----------

func _build_effects() -> void:
	var bark: StandardMaterial3D = scenery._mat(Color("6b5a45"))
	for n in 3:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 7
		p.lifetime = 0.55
		p.mesh = scenery.ball(0.018)
		p.material_override = bark
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.2
		p.spread = 35.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, -12, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		add_child(p)
		_bits.append(p)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # clear of your face when you stand in one
	light.distance_fade_min_distance = 1.5
	light.distance_fade_max_distance = 7.0
	for n in 6:
		var beam: MeshInstance3D = scenery.part(scenery.cylinder(0.12, 0.12, 14.0, 8), light.duplicate(), Vector3.ZERO, self)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		_beams.append(beam)

## Where your bag is: moss goes in at your hip.
func bag_mouth() -> Vector3:
	return player.camera.global_transform * Vector3(0.30, -0.62, -0.42)

## Shows `amount` of moss leaving the places it came off and flying to where it goes.
func fly_moss(amount: float, got: Dictionary, at: Vector3, to := bag_mouth, quick := 0.46, wind: Node3D = null, blast := Vector3.ZERO) -> void:
	pieces.fly(amount, got.get("points", []), got.get("colours", []), at, to, quick, wind, blast)

## The growth holds: chips of bark and crust, nothing that could go in a bag.
func throw_chips(at: Vector3, toward: Vector3) -> void:
	var p := _bits[_bit_next]
	_bit_next = (_bit_next + 1) % _bits.size()
	p.global_position = at + toward * 0.1
	p.direction = (toward + Vector3.UP * 0.5).normalized()
	p.restart()
	p.emitting = true

# ---------- the workshop ----------

func _build_bench() -> void:
	add_child(tower)
	tower.setup(self)
	add_child(stands)
	stands.setup(self, hand.places().stands)
	keeper.fill(bought_share(), true)

## How much of everything he sells is yours, 0..1. At 1 his jar is full.
func bought_share() -> float:
	var have := 0
	var all := 0
	for c in 4:                                  # not the runes: nobody carves them into every old tool
		for row: Dictionary in Upgrades.list(c):
			if row.get("price", 0) > 0:
				all += 1
				have += int(owned.has(row.id))
	return float(have) / maxf(all, 1.0)

# ---------- buying ----------

func unlocked(up: Dictionary) -> bool:
	return up.needs.all(func(n): return owned.has(n)) and opened(up)

## Bodkin brings out his best things as the guardian gets cleaner: so many whole parts,
## whichever they are. What was sold beside an earlier guardian is open for good.
## In the test build you may already own his last tool: then nothing is held back.
func opened(up: Dictionary) -> bool:
	return still_to_clean(up) == ""

## How many whole parts of him are clean, and how many sides.
func parts_clean() -> int:
	return range(hand.AREAS.size()).filter(done).size()

func sides_clean() -> int:
	var out := 0
	for a in hand.AREAS.size():
		out += 2 if done(a) else int(finished[a][0]) + int(finished[a][1])
	return out

## What of him must be clean before he sells it, in words; nothing if he does.
func still_to_clean(up: Dictionary) -> String:
	if up.get("land", 1) < guardian or awake or (trying and owned.has("ancient_staff")):
		return ""
	var parts_: int = up.get("opens", 0) - parts_clean()
	if parts_ > 0:
		return "Clean 1 more part of him" if parts_ == 1 else "Clean %d more parts of him" % parts_
	# never the last part: that one is what they are for
	if mini(up.get("sides", 0), 2 * (hand.AREAS.size() - 1)) > sides_clean():
		return "Clean 1 more side of him"
	return ""

## Why something cannot be bought yet.
func held_back(up: Dictionary) -> String:
	var first: String = still_to_clean(up)
	if first != "":
		return first
	var names: Array = up.needs.filter(func(n): return not owned.has(n)).map(func(n): return Upgrades.find(n).name)
	return "" if names.is_empty() else "Needs %s" % (", ".join(names) if names.size() < 3 else ", ".join(names.slice(0, -1)) + " and " + names[-1])

## What he has just brought out, now that this much is clean.
func _new_wares(before: int) -> String:
	var names: Array = []
	for c in 4:
		for row: Dictionary in Upgrades.list(c):
			if row.get("land", 1) == guardian and row.get("opens", 0) > before and row.opens <= parts_clean() and not owned.has(row.id):
				names.append(row.name)
	return "" if names.is_empty() else "\nNew at Bodkin's: %s" % ", ".join(names.slice(0, 3)) + (" and more" if names.size() > 3 else "")

func can_buy(id: String) -> bool:
	var up := Upgrades.find(id)
	return not owned.has(id) and up.get("land", 1) <= guardian and unlocked(up) and magic >= up.price

func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var up := Upgrades.find(id)
	magic -= up.price
	owned[id] = true
	if up.category == 0:
		tool = up.index
	sfx.play("buy")
	sfx.play("chime", 1.2)
	say("%s!\n%s" % [up.name, up.text], 5.0)
	keeper.sold(up)
	if spell_ready() and not near_bench():
		say("Bodkin's jar is full! Go and see him at any of his stands.", 7.0)
	refresh()
	save_game()
	return true

## Everything is bought and he has not cast it yet.
func spell_ready() -> bool:
	return not beautiful and spell == null and turning < 0 and _ending == null and intro == null and not raid.active and bought_share() >= 1.0

func begin_spell() -> void:
	shop.close(true)
	player.let_go()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	took_mouse()
	hud.visible = false
	tutorial.marker.visible = false
	_message.text = ""
	_message_time = 0.0
	spell = Beauty.new()
	add_child(spell)
	spell.setup(self)

## The moment he changes. Kept at once, whatever happens to the rest of the film.
func now_beautiful() -> void:
	if beautiful:
		return
	beautiful = true
	keeper.become()
	save_game()

func spell_over() -> void:
	hud.visible = true
	_clicked = false
	save_game()
	say("Bodkin is beautiful again.", 5.0)

## Everything that shows what you own.
func refresh() -> void:
	hand.freed = _stage()
	cleaning.show_tool()
	keeper.fill(bought_share())
	rack.sync()

## The mouse wheel goes back to an older tool you own, if you like it better.
func switch_tool(step: int) -> void:
	var n := tool + step
	if n >= 0 and n < TOOLS.size() and owned.has(TOOLS[n].id):
		tool = n
		cleaning.show_tool()
		say(TOOLS[n].name, 1.2)

## Speak to Bodkin. Everything is bought from him, at his counter.
func open_shop() -> void:
	if not near_bench() or turning >= 0 or _ending != null or engaged():
		return
	workshop_seen = true
	sfx.grunt("bodkin")
	stands.settle()
	if spell_ready():
		begin_spell()
		return
	_clicked = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.frozen = true
	shop.open()
	keeper.welcome()

func close_shop() -> void:
	shop.close()
	player.frozen = false
	_clicked = false
	_tried_capture = false
	if near_bench() and spell_ready():
		begin_spell()

# ---------- the wizard and the turning ----------

## The unfinished area nearest to you.
func current_area() -> int:
	var best := 0
	var distance := INF
	for a in hand.AREAS.size():
		if done(a):
			continue
		var centre: Vector3 = hand.centre(a)
		var gap := Vector2(player.position.x - centre.x, player.position.z - centre.z).length()
		if gap < distance:
			distance = gap
			best = a
	return best

## Can the wizard move this part now? Once the side facing up is clean, always; and a
## part that has turned before may turn again as often as you like.
func can_move(a: int) -> bool:
	return hand.can_turn(a) and (finished[a][hand.settled_side(a)] or hand.turns[a] > 0) and waiting_for(a) == ""

## Every part he could move now.
func movable() -> Array:
	return range(hand.AREAS.size()).filter(func(a): return can_move(a))

## The part that is waiting to be moved, or -1: the nearest one with a clean side up
## and moss on the other.
func turn_candidate() -> int:
	var best := -1
	var distance := INF
	for a: int in movable():
		if done(a) or not finished[a][hand.settled_side(a)]:
			continue
		var gap: float = player.position.distance_to(hand.centre(a))
		if gap < distance:
			distance = gap
			best = a
	return best

## Why an area cannot move yet, in words, or nothing.
func waiting_for(a: int) -> String:
	if hand.turns[a] > 0:
		return ""
	for other: int in hand.turn_requires(a):
		if not done(other):
			return "restore his %s first" % hand.AREAS[other].name.to_lower()
	var held: Dictionary = features.binding(a, hand.settled_side(a))
	if not held.is_empty() and not sponge_known:
		return "ask me about the strange mark" if features.any_open() else "clear more of its moss first"
	return "" if held.is_empty() else "wash off %s" % (held.name.left(1).to_lower() + held.name.substr(1))

## One short line for the map.
func next_step(a: int) -> String:
	if done(a):
		var found: Vector2i = features.tally(a)
		return "Done" if found.x == found.y else "Secrets left"
	if a == hand.HEAD and not head_open():
		return "Comes last"
	var side: int = hand.settled_side(a)
	var held: Dictionary = features.binding(a, side)
	if finished[a][side] and hand.can_turn(a):
		var why := waiting_for(a)
		return "Ask the wizard" if why == "" else why.left(1).to_upper() + why.substr(1)
	if not held.is_empty() and sponge_known:
		return held.name
	return "Clean it"

## When a side is clean and only he can go on, he comes to where he is needed,
## so nobody has to walk back across the valley for him.
func _place_wizard(delta: float) -> void:
	_call_in -= delta
	if _call_in > 0.0 or turning >= 0 or _ending != null or tutorial.active():
		return
	_call_in = 1.5
	var to: Vector3 = scenery.wizard_home
	if not awake and not ready_to_wake():
		var a := turn_candidate()
		if a >= 0:
			var spot: Vector3 = hand.watch_spot(a)
			to = Vector3(spot.x, 0.0, spot.z)
	if scenery.wizard.going_to().distance_to(to) > 1.0:
		scenery.wizard.go_to(to)
		if to != scenery.wizard_home:
			sfx.play("chime", 0.8, -4.0)

func ready_to_wake() -> bool:
	return range(hand.AREAS.size()).all(func(a): return done(a))

## You have found a mark and nobody has told you what it is.
func sign_puzzle() -> bool:
	return not sponge_known and features.any_open() and not ready_to_wake()

func ask_wizard() -> void:
	if turning >= 0 or engaged() or speech.busy():
		return
	if awake:
		travel_to(2 if guardian == 1 else 1)
		return
	sfx.grunt("wizard")
	if sign_puzzle():
		speech.talk(SIGN_TALK, func() -> void:
			sponge_known = true
			surprise.give_sponge(scenery.wizard.hand_at(1))
			save_game())
		return
	if ready_to_wake():
		wake()
		return
	if movable().is_empty():
		for n in hand.AREAS.size():
			if hand.can_turn(n) and finished[n][hand.settled_side(n)] and waiting_for(n) != "":
				speech.talk(["Not yet. For his %s, %s." % [hand.AREAS[n].name.to_lower(), waiting_for(n)]])
				return
		var tired := surprise.pester()
		if tired != "":
			if tired != " ":
				speech.talk([tired])
			return
		speech.talk(["He cannot feel me through the moss. Clean one side of a part, all of it, and I can move it for you."])
		return
	if movable().size() == 1 and hand.turns.max() == 0:      # the very first: nothing to choose
		turn(movable()[0])
		return
	_clicked = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.frozen = true
	chooser.open()
	speech.aside("Which part of him shall I move?")

## You have pointed at a part, or at none (-1).
func chosen(a: int) -> void:
	chooser.close()
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	took_mouse()
	if a >= 0:
		turn(a)

func turn(a: int) -> void:
	if turning >= 0 or not hand.can_turn(a):
		return
	_turn_words = hand.turn_words(a)
	turning = a
	turn_time = 0.0
	hand.turns[a] += 1
	player.let_go()
	pixies.reset_targets()
	for pile in piles.duplicate():
		if pile.at.y > 0.5:  # anything lying on him is saved for you
			_gain(int(pile.count))
			pile.node.queue_free()
			piles.erase(pile)
	var eye: Transform3D = player.camera.global_transform
	_take_places(a)
	say(_turn_words[1], TURN_SECONDS)
	_thudded = false
	player.frozen = true
	# you are led to where it can be seen before he stirs
	turn_time = -glide.start(eye, player.camera.fov, player.camera)

## Where you and the wizard stand to watch. If he is already near the place he stays
## where he is and you step back beside him; otherwise he is there when you arrive.
func _take_places(a: int) -> void:
	var middle: Vector3 = hand.centre(a)
	var spot: Vector3 = hand.watch_spot(a)
	var out := 1.0 if middle.x >= 0.0 else -1.0
	var beside := Vector3(-out * 7.0, -0.1, 3.4)
	var wizard: Node3D = scenery.wizard
	var stands: Vector3 = wizard.position + wizard._stroll
	var back := Vector3(stands.x, 0.0, stands.z) - beside
	_wizard_to = Vector3.INF
	if back.distance_to(spot) < 16.0 and _clear_view(back, middle):
		spot = back
	else:
		_wizard_to = spot + beside
	player.position = spot
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-(middle.x - spot.x), -(middle.z - spot.z))
	player.camera.rotation.x = 0.36 if hand.AREAS[a].turns == "sit" else 0.24

## Nothing stands in the way of you, or right before your eyes.
func _clear_view(spot: Vector3, middle: Vector3) -> bool:
	var eyes := spot + Vector3(0, 1.65, 0)
	var room := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	room.shape = ball
	room.transform.origin = spot + Vector3(0, 1.1, 0)
	room.exclude = [player.get_rid()]
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if not space.intersect_shape(room, 1).is_empty():
		return false
	var hit := ray(eyes, middle + Vector3(0, 4, 0))
	return hit.is_empty() or eyes.distance_to(hit.position) > 11.0

func _update_turn(delta: float) -> void:
	delta = minf(delta, 0.05)                    # a slow frame holds the picture; it never leaps ahead
	if _shake_left > 0.0:  # the jolt of the limb landing, dying away
		_shake_left = maxf(_shake_left - delta, 0.0)
		player.quiver(0.3 * pow(_shake_left / LAND_SHAKE, 2.0))
	if turning < 0:
		return
	var a := turning
	if turn_time < 0.0:
		turn_time += delta
		if _wizard_to != Vector3.INF and glide._time > glide._long * 0.5:
			scenery.wizard.position = _wizard_to
			_wizard_to = Vector3.INF
		scenery.wizard.evoke(0.0, hand.centre(a))
		if turn_time < 0.0 or glide.going:
			turn_time = minf(turn_time, -0.001)
			return
		turn_time = 0.0
		player.frozen = false
		sfx.play("quake")
		quake.start(hand.moving(a).map(func(n): return hand.parts[n]))
	turn_time += delta
	var to := float(hand.turns[a] % 2)
	var t: float = minf(turn_time / hand.act_seconds(a), 1.0)
	var strength: float = hand.perform(a, t, 1.0 - to, to)
	if _shake_left <= 0.0:
		player.quiver(0.02 + 0.09 * strength if t < 0.8 else 0.0)
	quake.update(delta, strength)
	scenery.wizard.evoke(t, hand.centre(a))
	if not _thudded and t >= hand.act_lands(a, to):   # the blow, the dust and the thud all at once
		_thudded = true
		quake.land()
		Controls.buzz(1.0, 1.0, 0.9)
		_shake_left = LAND_SHAKE
		sfx.play("thud")
	if t >= 1.0:
		turning = -1
		hand.settle(a)
		scenery.wizard.go_to(scenery.wizard_home)
		say(_turn_words[2], 4.0)
		sfx.play("pull", 0.3)
		save_game()

## How far along he is, for how hard the moss holds. In the test build, where you have
## every tool from the start, it holds as hard as it would when you got the one in your hand.
var trying := OS.has_feature("demo")

func _stage() -> int:
	return maxi(parts_clean(), 0 if not trying or Upgrades.EQUIPMENT[tool].get("land", 1) != guardian else Upgrades.EQUIPMENT[tool].get("opens", 0))

func _check_areas() -> void:
	hand.freed = _stage()
	if turning >= 0:
		return
	for a in hand.AREAS.size():
		if done(a):
			continue
		var side: int = hand.settled_side(a)
		if finished[a][side] or hand.clean_share(a, side) < DONE_CLEAN:
			continue
		finished[a][side] = true
		earn(units(hand.shed(a, side)))
		if done(a):
			_restored(a)
		else:
			var why := waiting_for(a)
			say("%s: clean! " % hand.full_name(a) + ("The wizard is on his way to move it." if why == "" else "To move it, %s." % why), 5.0)
			sfx.play("buy", 0.8)
		save_game()

func _restored(a: int) -> void:
	var text := "%s restored!  +%d magic" % [hand.AREAS[a].name, RESTORE_BONUS]
	magic += RESTORE_BONUS
	restored += 1
	golden.over(hand.AREAS[a].parts.map(func(label): return hand.parts[label].node.get_child(0)), 1.5)
	if restored == RUNE_AFTER:
		text += "\nRune travel: stand at a cauldron and press %s to" % ("left or right" if Controls.pad else "a number") + " cross the valley."
	if head_open() and not done(hand.HEAD):
		text += "\nOnly the head is left. The curse there is weakening."
	text += _new_wares(parts_clean() - 1)
	if ready_to_wake():
		text = "He is clean. Go to the wizard."
		scenery.wizard.go_to(scenery.wizard_home)
	say(text, 8.0)
	sfx.play("chime")
	for one: Node3D in _villagers + scenery.town.folk:
		one.rejoice(randf_range(0.2, 1.6))
	_add_villagers(3)
	grow_village()

## The town comes back out to watch as he is restored.
func _add_villagers(amount: int) -> void:
	for i in amount:
		var n := _villagers.size()
		var at := Vector3(30.0 + (n % 7) * 2.2 + sin(n * 7.3) * 0.7, 0, -62.0 + (n / 7) * 2.3 + cos(n * 4.1) * 0.8)
		var one := Folk.new()
		one.game = self
		one.be(n + 3, "", 1 + (n + 3) / Folk.KINDS)
		one.position = at
		one.rotation.y = atan2(-at.x, -at.z)
		one.mood = "cheer" if awake else "watch"
		add_child(one)
		_villagers.append(one)

# ---------- the awakening ----------

func wake() -> void:
	save_game()
	awake = true
	day.hour = 0.985                             # he wakes as the sun comes up
	day.rush = 6.0
	say("Wizard: \"It is done. Wake, old friend. Your town has missed you.\"", 7.0)
	sfx.play("rumble", 0.6)
	hand.wake_pose(0.0)
	_give_eyes(0.0)
	_woke_from = player.camera.global_transform
	_ending = Camera3D.new()
	_ending.far = 900.0
	_ending.cull_mask &= ~MapView.PAINT
	add_child(_ending)
	_ending_time = 0.0
	_ending.make_current()
	player.frozen = true
	_add_villagers(14)
	for one: Node3D in _villagers + scenery.town.folk:
		one.mood = "cheer"
	if guardian == 1:                            # the evil wizard has one thing left to send
		_message.text = ""
		_message_time = 0.0
		rescue = Rescue.new()
		add_child(rescue)
		rescue.setup(self)
	save_game()

## They belong to his head and go where it goes.
func _give_eyes(open: float) -> void:
	var head: Node3D = hand.parts.head.node
	for at: Vector3 in hand.eyes():
		var eye: MeshInstance3D = scenery.part(scenery.ball(1.0), scenery._mat(Color("ffe08a"), 0.3, 3.0), head.global_transform.affine_inverse() * at, head)
		eye.scale = hand.eye_shape(open)
		_eyes.append(eye)

## The dragon is gone and he is awake: on with the valley at peace.
func rescue_over() -> void:
	_ending_time = 8.0
	_ending.fov = 75.0
	for eye: MeshInstance3D in _eyes:
		eye.visible = true
	save_game()

## A slow look at his face as his eyes open, then the valley at peace.
func _update_ending(delta: float) -> void:
	if _ending == null:
		return
	if rescue != null:
		rescue.update(delta)
		return
	_ending_time += delta
	var t := _ending_time
	var open := smoothstep(3.0, 7.0, t)
	for eye: MeshInstance3D in _eyes:
		eye.scale = hand.eye_shape(open)
	var away := smoothstep(8.0, 14.0, t)
	var views: Array = hand.ending_views()
	var from: Vector3 = views[0].lerp(views[2], away)
	var to: Vector3 = views[1].lerp(views[3], away)
	_ending.look_at_from_position(from, to)
	if guardian != 1 and t < 3.0:                # from your own eyes to his face, without a cut
		var leave := smoothstep(0.0, 3.0, t)
		_ending.global_transform = _woke_from.interpolate_with(_ending.global_transform, leave)
		_ending.global_position.y += 26.0 * sin(PI * leave)
	hand.wake_pose(smoothstep(6.0, 12.0, t) if guardian != 1 else 1.0)
	if t > 14.0:
		_end_panel.visible = true
		_message.text = ""
		var tally: Vector2i = features.total_tally()
		_end_panel.text = "%s is awake.\n\nSecrets uncovered: %d of %d.\n\n%s\n\nPress E to walk the restored valley." % [hand.title(), tally.x, tally.y,
			"The wizard speaks of another: a mountain that breathes. Ask him when you are ready." if guardian == 1 else "Both guardians watch over the town again. The curse is gone."]
	if t > 15.0 and Controls.held("use"):
		if replay:
			reload(true)
			return
		_end_panel.visible = false
		glide.start(_ending.global_transform, _ending.fov, player.camera)
		_ending.queue_free()
		_ending = null
		day.rush = 1.0
		player.frozen = false

# ---------- guidance ----------

const SEEK := 9.0                 # seconds the lights stay up

## H: columns of light over what is still to do here, moss and signs. Only when asked for.
func seek() -> void:
	if turning >= 0 or _ending != null or spell != null:
		return
	var a := current_area()
	var side: int = hand.settled_side(a)
	var spots: Array = [] if finished[a][side] or not area_open(a) else hand.spots_left(a, player.position, 3)
	var signs: Array = features.signs_left(a, owned.has("keen_eye")) if sponge_known else []
	signs.sort_custom(func(p: Vector3, q: Vector3): return p.distance_squared_to(player.position) < q.distance_squared_to(player.position))
	_seek = SEEK
	for n in _beams.size():                      # moss in gold, signs in violet
		var sign_ := n >= 3
		var from: Array = signs if sign_ else spots
		var k := n - 3 if sign_ else n
		_beams[n].visible = k < from.size()
		if _beams[n].visible:
			_beams[n].position = from[k] + Vector3(0, 7, 0)
			_beams[n].material_override.albedo_color = Color(0.80, 0.55, 1.0, 0.0) if sign_ else Color(1.0, 0.90, 0.55, 0.0)
	sfx.play("wave", 1.6, -8.0)
	if spots.is_empty() and signs.is_empty() and not tutorial.active():
		say("Nothing is left to clean here.", 3.0)

func seeking() -> bool:
	return _seek > 0.0

func _update_hint(delta: float) -> void:
	if _seek <= 0.0:
		return
	_seek -= delta
	for beam: MeshInstance3D in _beams:
		beam.material_override.albedo_color.a = 0.34 * smoothstep(SEEK, SEEK - 0.4, _seek) * smoothstep(0.0, 1.5, _seek)
		if _seek <= 0.0:
			beam.visible = false

# ---------- saving ----------

func save_game() -> bool:
	_save_in = 20.0
	if not autosave or menu.newcomer or menu._gone or filming() or rescue != null or replay:
		return false
	var lying: Array = piles.map(func(p): return [p.at.x, p.at.y, p.at.z, p.count])
	# mid-turn he counts as already turned
	lands[str(guardian)] = {"turns": hand.turns, "finished": finished, "restored": restored, "awake": awake, "share": hand.overall(), "piles": lying,
		"moss": hand.save_state(), "features": features.save_state(), "player": [player.position.x, player.position.y, player.position.z, player.rotation.y]}
	var data := {"version": 4, "guardian": guardian, "tool": tool, "owned": owned.keys(), "workshop": workshop_seen, "sponge": sponge_known, "beautiful": beautiful, "tutorial": tutorial.step, "magic": magic, "sack": sack, "surprise": surprise.save_state(), "cake": raid.thanks, "houses": mossy.save_state(), "hour": day.hour, "lands": lands}
	# write beside the old file first, and keep the old one as a backup
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data)):
		say("Could not save!", 4.0)
		return false
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(save_path + ".tmp", save_path) == OK

## The save on disk, newest first, or empty.
func _read_save() -> Dictionary:
	return read_save(save_path)

func read_save(file: String) -> Dictionary:
	for path in [file, file + ".bak"]:
		if FileAccess.file_exists(path):
			var data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary and int(data.get("version", 0)) in [2, 3, 4]:
				return data
	return {}

func load_game() -> bool:
	var seen := false
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		seen = true
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (data is Dictionary) or not int(data.get("version", 0)) in [2, 3, 4]:
			continue
		if int(data.version) < 4 and not FileAccess.file_exists(save_path + ".before-phase3"):
			DirAccess.copy_absolute(path, save_path + ".before-phase3")  # keep the old one for good
		var land: Dictionary = data.get("lands", {}).get(str(guardian), {}) if int(data.version) == 4 else data
		if guardian == 2 and int(data.version) == 4 and land.is_empty():
			_restore_shared(data)  # first visit to the mountain
			grow_village(true)
			return true
		if not land.is_empty() and hand.load_state(land.get("moss", {})):
			_restore_shared(data)
			_restore_land(land, int(data.version))
			if int(data.version) == 2:
				_migrate(data)
			grow_village(true)
			return true
	if seen:
		# never overwrite progress we could not read
		autosave = false
		say("Your save could not be read. It has been left untouched.", 10.0)
	return false

func _restore_shared(data: Dictionary) -> void:
	magic = int(data.magic)
	sack = data.sack
	lands = data.get("lands", {})
	surprise.load_state(data.get("surprise", {}))
	mossy.load_state(data.get("houses", {}))
	raid.thanks = clampf(float(data.get("cake", 0.0)), 0.0, raid.THANKS.y + mossy.PIE)
	day.hour = clampf(float(data.get("hour", day.MORNING)), 0.0, 1.0)
	if int(data.version) >= 3:
		for id in data.owned:
			if not Upgrades.find(id).is_empty():
				owned[id] = true
		tool = int(data.tool)
		workshop_seen = data.workshop
		sponge_known = data.get("sponge", false)
		beautiful = data.get("beautiful", false)
		keeper.become(beautiful)
		if int(data.get("tutorial", -1)) >= 0:
			tutorial.begin(int(data.tutorial))
	refresh()

func _restore_land(land: Dictionary, version: int) -> void:
	finished = land.finished
	while finished.size() < hand.AREAS.size():
		finished.append([false, false])
	for a in hand.AREAS.size():                  # what was finished stays finished, however he lies now
		for side in 2:
			if finished[a][side]:
				hand.bare(a, side)
	awake = land.awake
	if version >= 3:
		restored = int(land.restored)
	for a in hand.AREAS.size():
		hand.turns[a] = int(land.turns[a])
		if hand.can_turn(a):
			hand.pose(a, float(hand.turns[a] % 2))
		if done(a):
			_add_villagers(3)
	features.load_state(land.get("features", {}))
	if land.get("mark", false):  # saves from the arm trial
		var mark: Dictionary = features.find("mark")
		mark.points[0].open = true
		features._check_done(mark, true)
	if awake:
		hand.wake_pose(1.0)
		_give_eyes(1.0)
	for p in land.piles:
		var pile := _new_pile(Vector3(p[0], p[1], p[2]))
		pile.count = p[3]
		_shape_pile(pile)
	player.position = Vector3(land.player[0], land.player[1] + 0.3, land.player[2])
	player.rotation.y = land.player[3]
	refresh()

## To the other guardian: what you own and have earned goes with you.
func travel_to(n: int) -> void:
	sack = 0.0 if sack < 1.0 else sack
	deposit(false)
	piles.clear()
	save_game()
	guardian = n
	_switch_save(n)
	reload(true)

## Note in the save which guardian to wake up beside.
func _switch_save(n: int) -> void:
	var data := _read_save()
	if data.is_empty():
		return
	data.guardian = n
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))

## A save from the rake days: the moss you cleaned stays clean, every tool you
## bought is paid back in magic, and movement you had earned is kept.
func _migrate(data: Dictionary) -> void:
	var refund := 0
	for i in int(data.tool) + 1:
		refund += OLD_PRICES[i]
	magic += refund
	restored = int(data.rewards)
	var kept := [["sprint", "boots", "climb1", "grapple"], ["climb2"], ["legs"], ["cloak"]]
	for i in mini(restored, kept.size()):
		for id in kept[i]:
			owned[id] = true
	workshop_seen = int(data.tool) > 0
	say("Welcome back. Bodkin has new tools: your old ones are paid back, %d magic." % refund, 9.0)

# ---------- HUD ----------

## Round the aim: how deep into the rhythm of it you are.
class FlowRing extends Control:
	var much := 0.0
	func _draw() -> void:
		var middle := size / 2.0
		var full := much >= 0.995
		var colour := Color(Look.GOLD if full else Look.INK, 0.35 + 0.55 * much)
		draw_arc(middle, 17.0, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(Look.DARK, 0.28), 5.0, true)
		draw_arc(middle, 17.0, -PI * 0.5, -PI * 0.5 + TAU * much, 40, colour, 3.4 if full else 2.6, true)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_map.setup(self)
	tutorial.setup(self)
	hud.setup(self, _map)
	layer.add_child(tutorial.marker)
	tutorial.marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial.marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	var dot := Look.box(Color(Look.INK, 0.95), 4)
	dot.border_color = Color(Look.DARK, 0.7)
	dot.set_border_width_all(2)
	_cross.add_theme_stylebox_override("panel", dot)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cross)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_ring)
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.offset_left = -4
	_cross.offset_top = -4
	_cross.offset_right = 4
	_cross.offset_bottom = 4
	_end_panel.theme = Look.theme()
	_end_panel.add_theme_font_override("font", Look.bold())
	_end_panel.add_theme_font_size_override("font_size", 28)
	_end_panel.add_theme_stylebox_override("normal", Look.plate("panel", 44))
	_end_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_panel.visible = false
	layer.add_child(_end_panel)
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(shop)
	shop.setup(self)
	layer.add_child(overview)
	overview.setup(self)
	layer.add_child(chooser)
	chooser.setup(self)

func objective() -> String:
	if awake:
		return "He is awake. The wizard knows of another." if guardian == 1 else "Both guardians are awake"
	if ready_to_wake():
		return "Ask the wizard to wake him"
	if not workshop_seen:
		if magic >= next_goal().get("price", 0):
			return "Spend your magic at one of Bodkin's stands"
		return "Fill your bag" if bag_room() >= 1.0 else Controls.tell("Take it to a cauldron and press {E}")
	if sign_puzzle():
		return "Ask the wizard about the strange mark"
	var a := current_area()
	var side: int = hand.settled_side(a)
	var name_: String = hand.AREAS[a].name.to_lower() if hand.AREAS[a].turns != "sit" else hand.full_name(a).to_lower()
	if a == hand.HEAD and not head_open():
		return "Restore the rest of him first"
	if finished[a][side] and hand.can_turn(a):
		var why := waiting_for(a)
		return hand.turn_words(a)[0] if why == "" else "To move his %s, %s" % [name_, why]
	if not owned.has("climb1"):
		return "Clean his %s, and save for the Sticky Boots" % name_
	return "Clean his %s" % name_

## The upgrade worth aiming for next: the cheapest one open to you.
func next_goal() -> Dictionary:
	var key := [owned.hash(), guardian, sides_clean(), awake]
	if key != _goal_key:                         # asked for many times a picture, changes a few times an hour
		_goal_key = key
		_goal_now = _next_goal()
	return _goal_now

func _next_goal() -> Dictionary:
	var best := {}
	var shut := {}
	for c in Upgrades.CATEGORIES.size():
		for row in Upgrades.list(c):
			if owned.has(row.id) or (c == 4 and row.tool != best_tool()):      # runes only for the best you have
				continue
			var up := Upgrades.find(row.id)
			if up.get("land", 1) > guardian:
				continue
			if unlocked(up):
				if best.is_empty() or up.price < best.price:
					best = up
			elif still_to_clean(up) != "" and (shut.is_empty() or [up.get("opens", 0), up.price] < [shut.get("opens", 0), shut.price]):
				shut = up
	return shut if best.is_empty() else best

func best_tool() -> String:
	var best := "hands"
	for row: Dictionary in Upgrades.EQUIPMENT:
		if owned.has(row.id):
			best = row.id
	return best

func _update_hud() -> void:
	var a := current_area()
	hud.update(maxi(magic - int(_owed), 0), next_goal(), a, hand.clean_share(a, hand.settled_side(a)), objective())
	_update_prompt()
	_map.can_turn_now = range(hand.AREAS.size()).filter(func(n):
		return hand.can_turn(n) and not done(n) and finished[n][hand.settled_side(n)])
	hud.clear_for(engaged(), overview.visible, _ending != null)

## What E would do where you stand.
func _update_prompt() -> void:
	var candidate := turn_candidate() if near_wizard() else -1
	if not cleaning.sign_here.is_empty():
		var f: Dictionary = cleaning.sign_here[0]
		var clean: float = f.points[cleaning.sign_here[1]].sign.washed / features.AncientSign.CLEAN
		hud.prompt("E", "Scrub the sign clean" if clean < 0.02 else "Go on scrubbing  (%d%% clean)" % mini(int(clean * 100.0), 99))
	elif near_bench() and not surprise.carried.is_empty():
		hud.prompt("E", "Give Bodkin what you found")
	elif surprise.reach() != null:
		hud.prompt("E", "Pick up " + surprise.name_of(surprise.reach().key))
	elif surprise.kind == "mossling" and surprise.at.distance_to(player.camera.global_position) < 14.0:
		hud.prompt("Click", "Hit the mossling for its magic  (%d of 3)" % surprise._hits)
	elif cleaning.mark_here:
		hud.prompt("", "A strange mark. The wizard may know what it is.")
	elif near_bench():
		hud.prompt("E", "See what Bodkin does with a full jar" if spell_ready() else "Trade with Bodkin")
	elif pour_first():
		hud.prompt("E", "Pour in your moss  (%s)" % Look.number(int(pourable(at_cauldron()))))
	elif near_wizard() and awake:
		hud.prompt("E", "Travel to the Mountain Guardian" if guardian == 1 else "Return to the valley")
	elif near_wizard() and turning < 0:
		if sign_puzzle():
			hud.prompt("E", "Ask about the strange mark")
		elif ready_to_wake():
			hud.prompt("E", "Wake him")
		elif not movable().is_empty():
			var words: String = hand.turn_words(candidate)[0].trim_prefix("Ask the wizard to ") if candidate >= 0 else ""
			hud.prompt("E", words.left(1).to_upper() + words.substr(1) if movable().size() == 1 and candidate >= 0 else "Choose a part for him to move")
		else:
			hud.prompt("E", "Speak to the wizard")
	elif mossy.owners.at_hand() != "":
		hud.prompt("E", "Talk to " + mossy.owners.title(mossy.owners.at_hand()))
	elif mossy.helper.at_hand():
		hud.prompt("E", "Talk to Pip" if mossy.helper.hired else "Talk to the child")
	elif mossy.at_pie():
		hud.prompt("E", "Eat the plum pie")
	elif at_cauldron() >= 0 and pourable(at_cauldron()) >= 1.0 and not cleaning.arms.pouring():
		hud.prompt("E", "Pour in your moss  (%s)" % Look.number(int(pourable(at_cauldron()))))
	elif town_score() >= RUNE_AFTER and at_cauldron() >= 0:
		hud.prompt("1-9", "Travel to the next cauldron" if Controls.pad else "Travel to:  1 right hand   2 left hand   3 right arm   4 left arm   5 right leg   6 left leg   7, 8 head   9 feet")
	elif not scenery.town.cottage.prompt().is_empty():
		var here: Array = scenery.town.cottage.prompt()
		hud.prompt(here[0], here[1])
	else:
		hud.prompt("", "")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_mouse_here = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
