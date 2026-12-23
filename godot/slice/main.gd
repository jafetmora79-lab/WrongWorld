extends Node3D
## The whole loop: clean him area by area, buy tools and abilities, climb him, ask
## the wizard to turn his hands, arms and legs, and finally wake him.

const Giant := preload("res://slice/giant.gd")
const Player := preload("res://slice/climber.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Cleaning := preload("res://slice/cleaning.gd")
const Pixies := preload("res://slice/pixies.gd")
const Shop := preload("res://slice/shop.gd")
const Quake := preload("res://slice/quake.gd")
const Region := preload("res://slice/region.gd")
const Diagram := preload("res://slice/diagram.gd")

const TOOLS := Upgrades.EQUIPMENT
const FIRST_TURN_CLEAN := 0.7
const DONE_CLEAN := 0.93          # past this the last scraps drop off
const TURN_PRICE := 0.25          # of the moss on the side facing up
const TURN_SECONDS := 7.0
const CAULDRONS := [
	Vector3(63, 0, -17), Vector3(32, 0, -18), Vector3(-63, 0, -17), Vector3(-32, 0, -18),
	Vector3(56, 0, 22), Vector3(-56, 0, 22), Vector3(46, 0, 48), Vector3(-46, 0, 48),
	Vector3(36, 0, -48), Vector3(-36, 0, -48), Vector3(0, 0, -84),
	Vector3(27, 0, -6), Vector3(-27, 0, -6), Vector3(21, 0, 12), Vector3(-21, 0, 12)]  # in the gaps between arm and body
const BENCH := Vector3(43, 0, -34)
const START := Vector3(55, 0.1, -39)
const RUNE_AFTER := 3            # restored areas before cauldrons can carry you
const RESTORE_BONUS := 150
## What the old save's tool ladder cost, so an old save can be paid back.
const OLD_PRICES := [0, 30, 130, 350, 700, 1200, 2000, 3000, 4000, 5000, 6000, 7000, 8500, 10000]
const FINDS := [
	"a child's wooden horse", "the town's lost bell clapper", "a carved stone medallion", "an old stonemason's chisel",
	"a banner from his last festival", "a letter nobody delivered", "the mayor's chain of office", "a sliver of the evil wizard's wand",
]

var hand: Node3D                  # the giant (the name is from the first slice)
var player: CharacterBody3D
var scenery: Node3D
var sfx: Node
var cleaning := Cleaning.new()
var pixies := Pixies.new()
var shop := Shop.new()
var quake := Quake.new()
var region := Region.new()
var _shake_left := 0.0
var owned := {"hands": true, "pouch": true}
var workshop_seen := false

var tool := 0
var magic := 0
var power := 0
var sack := 0.0                   # moss carried, in units
var piles: Array = []             # {at, count, node}
var finished: Array = []          # per area: [side 0 done, side 1 done]
var restored := 0                 # areas finished
var discovered: Array = []
var awake := false
var turning := -1                 # which area is moving
var turn_time := 0.0
var autosave := true
var save_path := "user://dont_wake_him.json"

var _clicked := false
var _tried_capture := false
var _cursor := Vector2(-1, -1)
var _bench_model := Node3D.new()
var _bits: Array[CPUParticles3D] = []
var _bit_next := 0
var _beacon: MeshInstance3D
var _villagers: Array = []
var _save_in := 20.0
var _breath_in := 3.0
var _hint_in := 0.0
var _earned := 0.0                # fractions of a unit not yet paid
var _message_time := 0.0
var _ending: Camera3D
var _ending_time := 0.0
var _eyes: Array = []
var _stats := Label.new()
var _next := Label.new()
var _message := Label.new()
var _prompt := Label.new()
var _end_panel := Label.new()
var _bar := ProgressBar.new()
var _cross := ColorRect.new()
var _diagram := Diagram.new()

func _ready() -> void:
	scenery = Scenery.new()
	scenery.cauldrons = CAULDRONS
	scenery.wizard_home = Vector3(48.5, 0, -34)
	scenery.clearing = Rect2(-95, -150, 190, 260)
	scenery.village_offset = Vector3(25, 0, -55)
	scenery.meadow = Rect2i(-6, -8, 12, 14)
	add_child(scenery)
	hand = Giant.new()
	add_child(hand)
	scenery.dress(hand)
	for a in Giant.AREAS.size():
		finished.append([false, false])
	hand.found.connect(_found)
	sfx = Sfx.new()
	add_child(sfx)
	player = Player.new()
	player.position = START
	player.rotation.y = atan2(-(46.0 - START.x), -(-10.0 - START.z))
	add_child(player)
	player.owned = owned
	_build_bench()
	add_child(cleaning)
	cleaning.setup(self)
	add_child(quake)
	add_child(region)
	region.setup(self)
	add_child(pixies)
	pixies.setup(self)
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
	else:
		say("Click to start. Pull the cursed moss off him and feed it to a cauldron.", 8.0)

func say(text: String, seconds := 3.0) -> void:
	_message.text = text
	_message_time = seconds

func units(area: float) -> float:
	return area / Giant.UNIT_AREA

# ---------- input ----------

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_cursor = event.position

func _unhandled_input(event: InputEvent) -> void:
	if shop.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.physical_keycode:
				KEY_TAB, KEY_ESCAPE: close_shop()
				KEY_1, KEY_2, KEY_3, KEY_4: shop.show_category(event.physical_keycode - KEY_1)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_clicked = _tried_capture
			_tried_capture = true
		else:
			_clicked = true
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		switch_tool(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E: interact()
			KEY_Q: grapple()
			KEY_TAB: open_shop()
			KEY_C: portable()
			KEY_R: unstick()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				travel(event.physical_keycode - KEY_1)
			KEY_F5:
				save_game()
				say("Saved.", 1.5)

func near_bench() -> bool:
	return Vector2(player.position.x - BENCH.x, player.position.z - BENCH.z).length() < 3.5

func near_wizard() -> bool:
	return player.global_position.distance_to(scenery.wizard.global_position) < 4.0

## E: whatever is in front of you.
func interact() -> void:
	if near_bench():
		open_shop()
	elif near_wizard():
		ask_wizard()
	else:
		_clicked = true

func unstick() -> void:
	player.let_go()
	player.position = START
	player.velocity = Vector3.ZERO

## Draws you to the stone you aim at.
func grapple() -> void:
	if not owned.has("grapple"):
		return
	var hit := look_at_point(60.0)
	if hit.is_empty() or hit.position.y < 1.0:
		return
	player.pull(hit.position + hit.normal * 0.8 - Vector3(0, 0.9, 0))
	sfx.play("wave", 2.0)

func at_cauldron() -> int:
	for c in CAULDRONS.size():
		if Vector2(player.position.x - CAULDRONS[c].x, player.position.z - CAULDRONS[c].z).length() < 4.0:
			return c
	return -1

## Rune travel: from any cauldron to the cauldron by another part of him.
func travel(n: int) -> void:
	const PLACES := [0, 2, 4, 5, 8, 9, 6, 7, 10]
	if restored < RUNE_AFTER or at_cauldron() < 0 or n < 0 or n >= PLACES.size():
		return
	var to: Vector3 = CAULDRONS[PLACES[n]]
	player.let_go()
	player.position = to + Vector3(2.0 if to.x >= 0 else -2.0, 0.2, 0)
	player.velocity = Vector3.ZERO
	sfx.play("chime", 1.4)

func _process(delta: float) -> void:
	var down := _tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E)
	var pressed := _clicked
	_clicked = false
	if pressed and near_bench():
		open_shop()
		pressed = false
	elif pressed and near_wizard():
		ask_wizard()
		pressed = false
	_update_turn(delta)
	_update_ending(delta)
	var can_use := turning < 0 and _ending == null and not shop.visible and not near_bench() and not near_wizard()
	cleaning.held.visible = turning < 0 and _ending == null
	cleaning.update(delta, pressed, down, can_use)
	_update_piles()
	pixies.update(delta)
	region.update(delta)
	_feed()
	_check_areas()
	_update_hint(delta)
	_message_time -= delta
	if _message_time <= 0.0:
		_message.text = ""
	_cross.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_update_hud()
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
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _cursor.x < 0:
		return -camera.global_basis.z
	return camera.project_ray_normal(_cursor)

## What the line of sight touches: stone or ground, never anything behind it.
func look_at_point(reach: float) -> Dictionary:
	var from: Vector3 = player.camera.global_position
	return ray(from, from + aim_direction() * reach)

## The first thing between two points. Cast in short pieces: a single long ray
## can pass straight through his stone.
func ray(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var pieces := maxi(ceili(from.distance_to(to) / 15.0), 1)
	for i in pieces:
		var query := PhysicsRayQueryParameters3D.create(from.lerp(to, float(i) / pieces), from.lerp(to, float(i + 1) / pieces))
		query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			return hit
	return {}

## Removes moss, respecting the one rule: his head waits for the end.
func scrape(at: Vector3, radius: float, facing: Vector3, inside := Callable(), bite := {}) -> Dictionary:
	return hand.scrape(at, radius, facing, _allowed, inside, bite)

func _allowed(a: int) -> bool:
	if a != Giant.HEAD or head_open():
		return true
	if _hint_in > -1.0 and at_head():
		say("The curse holds fast here. Restore the rest of him first.", 2.5)
	return false

func head_open() -> bool:
	for a in Giant.AREAS.size():
		if a != Giant.HEAD and not done(a):
			return false
	return true

func at_head() -> bool:
	return player.position.z > 28.0 and absf(player.position.x) < 40.0

func area_open(a: int) -> bool:
	return a != Giant.HEAD or head_open()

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
	return most

func bag_room() -> float:
	return INF if owned.has("connection") else maxf(capacity() - sack, 0.0)

## Moss you have just taken off him. What does not fit in the bag falls in a heap
## by your feet: nothing is ever lost.
func collect(amount: float) -> void:
	if owned.has("connection"):
		earn(amount)
		return
	var fits := minf(amount, bag_room())
	sack += fits
	if amount - fits > 0.01:
		_drop(amount - fits)

func earn(amount: float) -> void:
	_earned += amount
	if _earned >= 1.0:
		magic += int(_earned)
		power += int(_earned)
		_earned -= int(_earned)

func _feed() -> void:
	if sack >= 1.0 and _near_cauldron(player.global_position, 4.0):
		deposit()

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
	var best: Vector3 = CAULDRONS[0]
	for c in CAULDRONS:
		if at.distance_squared_to(c) < at.distance_squared_to(best):
			best = c
	return best

func _near_cauldron(at: Vector3, within: float) -> bool:
	for c in CAULDRONS:
		if Vector2(at.x - c.x, at.z - c.z).length() < within:
			return true
	return false

func _gain(amount: int, loud := true) -> void:
	magic += amount
	power += amount
	if loud:
		say("+%d magic" % amount, 1.5)
	sfx.play("cauldron")

# ---------- heaps of moss that did not fit ----------

func _new_pile(at: Vector3) -> Dictionary:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true
	node.multimesh.mesh = hand._sprig
	node.multimesh.instance_count = 700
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
	var shown := clampi(int(pile.count * 2.0), 8, mm.instance_count)
	mm.visible_instance_count = shown
	var radius := 0.35 + pow(pile.count, 1.0 / 3.0) * 0.14
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for n in shown:
		var angle := rng.randf() * TAU
		var out := sqrt(rng.randf())
		var up := rng.randf() * (1.0 - out * out)
		var at := Vector3(cos(angle) * out * radius, up * radius, sin(angle) * out * radius)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.8), rng.randf() * TAU, rng.randf_range(-0.8, 0.8)))
		mm.set_instance_transform(n, Transform3D(turn.scaled_local(Vector3.ONE * rng.randf_range(1.0, 1.8)), at))
		mm.set_instance_color(n, Color(0.13, 0.25, 0.05).lerp(Color(0.34, 0.42, 0.08), rng.randf()) if n % 6 else Color(0.33, 0.15, 0.42))

## Walk over a heap to bag it; one beside a cauldron is taken straight away.
func _update_piles() -> void:
	for pile in piles.duplicate():
		if _near_cauldron(pile.at, 2.8):
			if pile.count >= 1.0:
				_gain(int(pile.count))
		elif pile.at.distance_to(player.global_position) < 2.2 and bag_room() >= 1.0:
			var taken := minf(pile.count, bag_room())
			pile.count -= taken
			collect(taken)
			if pile.count >= 1.0:
				_shape_pile(pile)
				continue
		else:
			continue
		pile.node.queue_free()
		piles.erase(pile)

# ---------- effects ----------

func _build_effects() -> void:
	for n in 6:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 36
		p.lifetime = 0.7
		p.mesh = hand._sprig
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.45
		p.spread = 35.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, -12, 0)
		p.angle_max = 360.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.17, 0.32, 0.06))
		ramp.set_color(1, Color(0.40, 0.46, 0.09))
		p.color_initial_ramp = ramp
		add_child(p)
		_bits.append(p)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = Color(1.0, 0.92, 0.6, 0.3)
	_beacon = scenery.part(scenery.cylinder(0.25, 0.25, 11.0, 8), light, Vector3.ZERO, self)
	_beacon.visible = false

## Torn scraps fly the way the tool pulled.
func throw_bits(at: Vector3, toward: Vector3, got: Dictionary) -> void:
	var p := _bits[_bit_next]
	_bit_next = (_bit_next + 1) % _bits.size()
	p.global_position = at + Vector3(0, 0.2, 0)
	p.direction = (toward + Vector3.UP).normalized()
	var purple: int = got.colours.count(true)
	p.color = Color(1.6, 0.6, 2.6) if purple * 2 > got.colours.size() else Color.WHITE
	p.restart()
	p.emitting = true

# ---------- the workshop ----------

func _build_bench() -> void:
	var wood: Material = scenery._mat(Color("7a4f2e"))
	var dark: Material = scenery._mat(Color("4c301c"))
	var root := Node3D.new()
	root.position = BENCH
	root.rotation.y = 0.5
	add_child(root)
	var top := BoxMesh.new()
	top.size = Vector3(2.6, 0.14, 1.1)
	scenery.part(top, wood, Vector3(0, 0.95, 0), root)
	var leg := BoxMesh.new()
	leg.size = Vector3(0.14, 0.95, 0.14)
	for x in [-1.15, 1.15]:
		for z in [-0.42, 0.42]:
			scenery.part(leg, dark, Vector3(x, 0.47, z), root)
	for x in [-1.7, 1.7]:
		scenery.part(scenery.cylinder(0.09, 0.11, 2.9, 8), dark, Vector3(x, 1.45, -0.7), root)
	var roof := PrismMesh.new()
	roof.size = Vector3(4.0, 0.9, 2.4)
	scenery.part(roof, scenery._mat(Color("8d3f34")), Vector3(0, 3.3, -0.2), root)
	var sign_ := Label3D.new()
	sign_.text = "WORKSHOP"
	sign_.font_size = 72
	sign_.outline_size = 16
	sign_.position = Vector3(0, 2.6, 0.55)
	root.add_child(sign_)
	_bench_model.position = Vector3(0, 1.45, 0)
	root.add_child(_bench_model)
	scenery._solid(BENCH, 1.3, 1.1)

# ---------- buying ----------

func unlocked(up: Dictionary) -> bool:
	return up.needs.all(func(n): return owned.has(n))

func can_buy(id: String) -> bool:
	var up := Upgrades.find(id)
	return not owned.has(id) and unlocked(up) and magic >= up.price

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
	refresh()
	save_game()
	return true

## Everything that shows what you own.
func refresh() -> void:
	cleaning.show_tool()
	for node in _bench_model.get_children():
		node.queue_free()
	if tool + 1 < TOOLS.size():
		var next: Node3D = cleaning.model(tool + 1)
		next.scale = Vector3.ONE * 1.6
		next.rotation.x = 0.5 if TOOLS[tool + 1].kind == "staff" else 0.0
		_bench_model.add_child(next)

## The mouse wheel goes back to an older tool you own, if you like it better.
func switch_tool(step: int) -> void:
	var n := tool + step
	if n >= 0 and n < TOOLS.size() and owned.has(TOOLS[n].id):
		tool = n
		cleaning.show_tool()
		say(TOOLS[n].name, 1.2)

## The workshop introduces the menu; after that it opens anywhere.
func open_shop() -> void:
	if turning >= 0 or _ending != null:
		return
	if near_bench():
		workshop_seen = true
	if not workshop_seen:
		say("The wizard sells upgrades at the workshop. Go and see.", 3.0)
		return
	_clicked = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.frozen = true
	shop.open()

func close_shop() -> void:
	shop.visible = false
	player.frozen = false
	_clicked = false
	_tried_capture = false

# ---------- the wizard and the turning ----------

## The unfinished area nearest to you.
func current_area() -> int:
	var best := 0
	var distance := INF
	for a in Giant.AREAS.size():
		if done(a):
			continue
		var centre: Vector3 = hand.centre(a)
		var gap := Vector2(player.position.x - centre.x, player.position.z - centre.z).length()
		if gap < distance:
			distance = gap
			best = a
	return best

func turn_cost(a: int) -> int:
	if hand.turns[a] > 0:
		return 0
	return roundi(units(hand.total[a][0]) * TURN_PRICE / 50.0) * 50

## Which area the wizard would turn now, or -1: the nearest one that is ready for it.
func turn_candidate() -> int:
	var best := -1
	var distance := INF
	for a in Giant.AREAS.size():
		if not hand.can_turn(a) or done(a):
			continue
		var side: int = hand.settled_side(a)
		var ready: bool = finished[a][side] or (hand.turns[a] > 0) or hand.clean_share(a, side) >= FIRST_TURN_CLEAN
		var gap: float = player.position.distance_to(hand.centre(a))
		if ready and gap < distance:
			distance = gap
			best = a
	return best

func ready_to_wake() -> bool:
	return range(Giant.AREAS.size()).all(func(a): return done(a))

func ask_wizard() -> void:
	if turning >= 0 or awake:
		return
	if ready_to_wake():
		wake()
		return
	var a := turn_candidate()
	if a < 0:
		say("Wizard: He cannot feel me through the curse. Clear %d%% of a hand, arm or leg first." % roundi(FIRST_TURN_CLEAN * 100), 4.0)
		return
	turn(a)

func turn(a: int) -> void:
	if turning >= 0 or not hand.can_turn(a):
		return
	var cost := turn_cost(a)
	if power < cost:
		say("Wizard: I need %d more power to reach his %s. Feed the cauldrons." % [cost - power, Giant.AREAS[a].name.to_lower()], 3.5)
		return
	power -= cost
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
	var middle: Vector3 = hand.centre(a)
	var out := 1.0 if middle.x >= 0.0 else -1.0
	var spot := Vector3(middle.x + out * 30.0, 0.1, middle.z - 18.0)
	player.position = spot
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-(middle.x - spot.x), -(middle.z - spot.z))
	player.camera.rotation.x = 0.14
	scenery.wizard.position = spot + Vector3(-out * 11.0, -0.1, 7.0)
	say("Wizard: \"Old friend, hear me in your dream. Turn your %s...\"" % Giant.AREAS[a].name.to_lower(), TURN_SECONDS)
	sfx.play("quake")
	var pieces: Array = hand.moving(a).map(func(n): return hand.parts[n])
	quake.start(pieces)

func _update_turn(delta: float) -> void:
	if _shake_left > 0.0:  # the jolt of the limb landing, dying away
		_shake_left -= delta
		var jolt := maxf(_shake_left, 0.0) * 0.35
		player.camera.h_offset = randf_range(-jolt, jolt)
		player.camera.v_offset = randf_range(-jolt, jolt)
	if turning < 0:
		return
	turn_time += delta
	var a := turning
	var to := float(hand.turns[a] % 2)
	var t := turn_time / TURN_SECONDS
	# twitch, lift, roll, settle
	var twitch := sin(clampf(t / 0.2, 0.0, 1.0) * PI)
	var lift := smoothstep(0.15, 0.4, t) * (1.0 - smoothstep(0.72, 0.95, t))
	hand.pose(a, lerpf(1.0 - to, to, smoothstep(0.35, 0.75, t)), lift, twitch)
	var strength := clampf(maxf(lift, twitch * 0.6), 0.0, 1.0)
	var shake := 0.06 + 0.2 * strength
	player.camera.h_offset = randf_range(-shake, shake)
	player.camera.v_offset = randf_range(-shake, shake)
	quake.update(delta, strength)
	if turn_time >= TURN_SECONDS:
		turning = -1
		hand.pose(a, to)
		quake.land()
		_shake_left = 0.9
		sfx.play("thud")
		scenery.wizard.position = scenery.wizard_home
		say("His %s has turned. A fresh side to clean!" % Giant.AREAS[a].name.to_lower(), 4.0)
		sfx.play("pull", 0.3)
		save_game()

func _check_areas() -> void:
	if turning >= 0:
		return
	for a in Giant.AREAS.size():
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
			say("That side of his %s is clean. The wizard can turn it." % Giant.AREAS[a].name.to_lower(), 5.0)
			sfx.play("buy", 0.8)
		save_game()

func _restored(a: int) -> void:
	var text := "%s restored!  +%d magic" % [Giant.AREAS[a].name, RESTORE_BONUS]
	magic += RESTORE_BONUS
	power += RESTORE_BONUS
	restored += 1
	if restored == RUNE_AFTER:
		text += "\nRune travel: stand at a cauldron and press a number to cross the valley."
	if head_open() and not done(Giant.HEAD):
		text += "\nOnly the head is left. The curse there is weakening."
	if ready_to_wake():
		text = "He is clean. Go to the wizard."
		scenery.wizard.position = scenery.wizard_home
	say(text, 8.0)
	sfx.play("chime")
	_add_villagers(3)

## The town comes back out to watch as he is restored.
func _add_villagers(amount: int) -> void:
	var colours := [Color("b5533c"), Color("3c6fb5"), Color("c9a23a"), Color("5c8a4a"), Color("8a5a9c")]
	for i in amount:
		var n := _villagers.size()
		var at := Vector3(30.0 + (n % 7) * 2.2, 0, -62.0 + (n / 7) * 2.5)
		var one := Node3D.new()
		one.position = at
		add_child(one)
		scenery.part(scenery.cylinder(0.18, 0.42, 1.2, 10), scenery._mat(colours[n % 5]), Vector3(0, 0.6, 0), one)
		scenery.part(scenery.ball(0.24), scenery._mat(Color("dca884")), Vector3(0, 1.4, 0), one)
		_villagers.append(one)

func _found(a: int, at: Vector3) -> void:
	if a in discovered:
		return
	discovered.append(a)
	var medal: MeshInstance3D = scenery.part(scenery.ball(0.45), scenery._mat(Color("ffd66b"), 0.25, 1.4), at + Vector3(0, 1.0, 0), self)
	medal.scale.y = 0.3
	var tween := create_tween()
	tween.tween_property(medal, "position", at + Vector3(0, 3.0, 0), 1.5)
	tween.parallel().tween_property(medal, "rotation:x", TAU, 1.5)
	tween.tween_callback(medal.queue_free)
	say("Under the moss: %s. (%d of %d found)" % [FINDS[a], discovered.size(), FINDS.size()], 5.0)
	sfx.play("chime", 1.3)

# ---------- the awakening ----------

func wake() -> void:
	awake = true
	say("Wizard: \"It is done. Wake, old friend. Your town has missed you.\"", 7.0)
	sfx.play("rumble", 0.6)
	for side in [-1.0, 1.0]:
		var from := Vector3(side * 3.4, 80, 60.5)
		var hit := ray(from, from + Vector3.DOWN * 90.0)
		var at: Vector3 = hit.position if not hit.is_empty() else Vector3(side * 3.4, 30, 60.5)
		var eye: MeshInstance3D = scenery.part(scenery.ball(1.0), scenery._mat(Color("ffe08a"), 0.3, 3.0), at + Vector3(0, 0.1, 0), self)
		eye.scale = Vector3(1.6, 0.3, 0.02)
		_eyes.append(eye)
	_ending = Camera3D.new()
	_ending.far = 900.0
	add_child(_ending)
	_ending_time = 0.0
	_ending.make_current()
	player.frozen = true
	_add_villagers(14)
	save_game()

## A slow look at his face as his eyes open, then the valley at peace.
func _update_ending(delta: float) -> void:
	if _ending == null:
		return
	_ending_time += delta
	var t := _ending_time
	var open := smoothstep(3.0, 7.0, t)
	for eye: MeshInstance3D in _eyes:
		eye.scale = Vector3(1.6, 0.3, lerpf(0.02, 0.9, open))
	var away := smoothstep(8.0, 14.0, t)
	var from := Vector3(16, 62, 34).lerp(Vector3(120, 70, -110), away)
	var to := Vector3(0, 28, 60).lerp(Vector3(0, 10, 5), away)
	_ending.look_at_from_position(from, to)
	if t > 14.0:
		_end_panel.visible = true
		_message.text = ""
		_end_panel.text = "He is awake.\n\nThe curse is broken and the town has its guardian back.\nFound %d of %d lost things.\n\nPress E to walk the restored valley." % [discovered.size(), FINDS.size()]
	if t > 15.0 and Input.is_physical_key_pressed(KEY_E):
		_end_panel.visible = false
		_ending.queue_free()
		_ending = null
		player.frozen = false
		player.camera.make_current()

# ---------- guidance ----------

## A column of light over the last patches, so nobody hunts for them.
func _update_hint(delta: float) -> void:
	_hint_in -= delta
	if _hint_in > 0.0:
		return
	_hint_in = 1.0
	var a := current_area()
	var side: int = hand.settled_side(a)
	var spot := Vector3.INF
	if not done(a) and not finished[a][side] and hand.clean_share(a, side) > 0.7 and area_open(a):
		spot = hand.find_moss(a, player.position)
	_beacon.visible = spot != Vector3.INF
	if _beacon.visible:
		_beacon.position = spot + Vector3(0, 6, 0)

# ---------- saving ----------

func save_game() -> bool:
	_save_in = 20.0
	if not autosave:
		return false
	var lying: Array = piles.map(func(p): return [p.at.x, p.at.y, p.at.z, p.count])
	# mid-turn he counts as already turned
	var data := {"version": 3, "tool": tool, "owned": owned.keys(), "workshop": workshop_seen, "magic": magic, "power": power, "sack": sack, "turns": hand.turns,
		"finished": finished, "restored": restored, "mark": region.found, "stirred": region.stirred, "found": discovered, "awake": awake, "piles": lying, "moss": hand.save_state(),
		"player": [player.position.x, player.position.y, player.position.z, player.rotation.y]}
	# write beside the old file first, and keep the old one as a backup
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(data)):
		say("Could not save!", 4.0)
		return false
	file.close()
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(save_path + ".tmp", save_path) == OK

func load_game() -> bool:
	var seen := false
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		seen = true
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and int(data.get("version", 0)) in [2, 3] and hand.load_state(data.get("moss", {})):
			_restore(data)
			return true
	if seen:
		# never overwrite progress we could not read
		autosave = false
		say("Your save could not be read. It has been left untouched.", 10.0)
	return false

func _restore(data: Dictionary) -> void:
	magic = int(data.magic)
	power = int(data.power)
	sack = data.sack
	finished = data.finished
	discovered = data.found.map(func(a): return int(a))
	awake = data.awake
	if int(data.version) == 3:
		for id in data.owned:
			if not Upgrades.find(id).is_empty():
				owned[id] = true
		tool = int(data.tool)
		workshop_seen = data.workshop
		restored = int(data.restored)
	else:
		_migrate(data)
	for a in Giant.AREAS.size():
		hand.turns[a] = int(data.turns[a])
		if hand.can_turn(a):
			hand.pose(a, float(hand.turns[a] % 2))
		if done(a):
			_add_villagers(3)
	if data.get("mark", false):
		region.reveal(true)
	region.stirred = data.get("stirred", false)
	for p in data.piles:
		var pile := _new_pile(Vector3(p[0], p[1], p[2]))
		pile.count = p[3]
		_shape_pile(pile)
	player.position = Vector3(data.player[0], data.player[1] + 0.3, data.player[2])
	player.rotation.y = data.player[3]
	refresh()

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
	say("Welcome back. The wizard has new tools: your old ones are paid back, %d magic." % refund, 9.0)

# ---------- HUD ----------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for label: Label in [_stats, _next, _message, _prompt]:
		label.add_theme_color_override("font_color", Color("fff2d8"))
		label.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.05, 0.9))
		label.add_theme_constant_override("outline_size", 7)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(label)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.16, 0.1, 0.08, 0.72)
	panel.border_color = Color("c99b55")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(12)
	_stats.add_theme_stylebox_override("normal", panel)
	_stats.position = Vector2(18, 16)
	_stats.add_theme_font_size_override("font_size", 20)
	_next.add_theme_stylebox_override("normal", panel)
	_next.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_next.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_next.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_next.offset_left = -18
	_next.offset_right = -18
	_next.offset_top = -30
	_next.offset_bottom = -30
	_next.add_theme_font_size_override("font_size", 18)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_bar.offset_left = -300
	_bar.offset_right = -18
	_bar.offset_top = -24
	_bar.offset_bottom = -12
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_bar)
	for label: Label in [_message, _prompt]:
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.offset_top = 110
	_message.add_theme_font_size_override("font_size", 25)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_top = -140
	_prompt.offset_bottom = -110
	_prompt.add_theme_font_size_override("font_size", 22)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.offset_left = -3
	_cross.offset_top = -3
	_cross.offset_right = 3
	_cross.offset_bottom = 3
	layer.add_child(_cross)
	_diagram.giant = hand
	_diagram.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_diagram.offset_left = -178
	_diagram.offset_right = -18
	_diagram.offset_top = 16
	_diagram.offset_bottom = 230
	_diagram.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_diagram)
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_end_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_panel.add_theme_font_size_override("font_size", 28)
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.16, 0.1, 0.08, 0.88)
	card.border_color = Color("c99b55")
	card.set_border_width_all(3)
	card.set_corner_radius_all(14)
	card.set_content_margin_all(28)
	_end_panel.add_theme_stylebox_override("normal", card)
	_end_panel.visible = false
	layer.add_child(_end_panel)
	layer.add_child(shop)
	shop.setup(self)

func objective() -> String:
	if awake:
		return "He is awake"
	if ready_to_wake():
		return "Ask the wizard to wake him"
	if not workshop_seen:
		if magic >= 150:
			return "Spend your magic at the workshop"
		return "Fill your bag and feed a cauldron"
	var a := current_area()
	var side: int = hand.settled_side(a)
	var name_: String = Giant.AREAS[a].name.to_lower()
	if a == Giant.HEAD and not head_open():
		return "Restore the rest of him first"
	if finished[a][side] and hand.can_turn(a):
		return "Ask the wizard to turn his %s" % name_
	if not owned.has("climb1"):
		return "Clean his %s, and save for Climbing Gloves" % name_
	return "Clean his %s" % name_

## The upgrade worth aiming for next: the cheapest one open to you, climbing first.
func next_goal() -> Dictionary:
	if not owned.has("climb1") and magic >= 450:
		return Upgrades.find("climb1")
	var best := {}
	for c in 4:
		for row in Upgrades.list(c):
			if owned.has(row.id):
				continue
			var up := Upgrades.find(row.id)
			if unlocked(up) and (best.is_empty() or up.price < best.price):
				best = up
	return best

func _update_hud() -> void:
	var a := current_area()
	var lines := ["%d magic      %d power" % [magic, power], TOOLS[tool].name]
	if not owned.has("connection"):
		lines.append("Bag %d / %d" % [int(sack), int(capacity())] + ("   FULL" if bag_room() < 1.0 else ""))
	lines.append("%s  %d%%" % [Giant.AREAS[a].name, int(hand.clean_share(a, hand.settled_side(a)) * 100.0)])
	lines.append("Giant restored  %d%%" % int(hand.overall() * 100.0))
	lines.append("> " + objective())
	_stats.text = "\n".join(lines)
	_prompt.text = ""
	var candidate := turn_candidate() if near_wizard() else -1
	if near_bench():
		_prompt.text = "[E] Upgrades"
	elif near_wizard() and turning < 0 and not awake:
		if ready_to_wake():
			_prompt.text = "[E] Wake him"
		elif candidate >= 0:
			_prompt.text = "[E] Turn his %s" % Giant.AREAS[candidate].name.to_lower() + ("  (%d power)" % turn_cost(candidate) if turn_cost(candidate) > 0 else "")
		else:
			_prompt.text = "[E] Speak to the wizard"
	elif restored >= RUNE_AFTER and at_cauldron() >= 0:
		_prompt.text = "Travel: 1 right hand  2 left hand  3 right arm  4 left arm  5 right leg  6 left leg  7/8 head  9 feet"
	var goal := next_goal()
	if not goal.is_empty():
		_next.text = "Next: %s   %d magic\n%s" % [goal.name, goal.price, "[Tab] upgrades" if workshop_seen else "Sold at the workshop"]
		_bar.value = minf(100.0 * magic / goal.price, 100.0)
	else:
		_next.text = "You have everything."
		_bar.value = 100.0
	_diagram.can_turn_now = range(Giant.AREAS.size()).filter(func(n):
		return hand.can_turn(n) and not done(n) and finished[n][hand.settled_side(n)])
	var clear := _ending == null and not shop.visible
	_diagram.visible = clear
	_stats.visible = clear
	_next.visible = clear
	_bar.visible = clear
	_prompt.visible = not shop.visible
	_diagram.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
