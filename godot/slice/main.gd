extends Node3D
## Vertical slice: the giant's right hand, five tools, one cauldron stop,
## a workshop bench, and the wizard who turns the wrist.

const Hand := preload("res://slice/giant.gd")
const Player := preload("res://scripts/player.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Sfx := preload("res://scripts/sfx.gd")

## radius: how much a grab takes. width and reach: a rake stroke, in metres.
const TOOLS := [
	{"name": "Bare hands", "price": 0, "radius": 0.7, "carry": 40, "about": "Click to pull a patch of moss."},
	{"name": "Quick hands", "price": 30, "radius": 0.75, "carry": 60, "about": "Hold the button to keep pulling."},
	{"name": "Reinforced gloves", "price": 130, "radius": 1.25, "carry": 150, "about": "Bigger handfuls, and room for more."},
	{"name": "Wooden rake", "price": 380, "width": 2.4, "reach": 5.0, "about": "Sweeps a strip back into a pile. Walk the pile to a cauldron."},
	{"name": "Iron rake", "price": 1100, "width": 3.8, "reach": 7.0, "about": "Wider and longer strokes."},
]
const FIRST_TURN_CLEAN := 0.7
const DONE_CLEAN := 0.93          # past this the last scraps drop off
const TURN_COST := 600
const TURN_SECONDS := 7.0
const CAULDRONS := [Vector3(63, 0, -17), Vector3(32, 0, -18)]
const BENCH := Vector3(43, 0, -34)
const START := Vector3(55, 0.1, -39)
const WATCH := Vector3(82, 0.1, -32)   # a safe place to see him turn
const RAMP_FOOT := Vector3(76, 0, -10)
const RAMP_HEAD := Vector3(56, 9.2, -10)

var hand: Node3D
var player: CharacterBody3D
var scenery: Node3D
var sfx: Node

var tool := 0
var magic := 0
var power := 0
var sack := 0.0                   # moss carried, in units
var piles: Array = []             # {at, count, node}
var turns := 0                    # how many times he has turned the hand
var turning := false
var turn_time := 0.0
var finished := [false, false]    # each side of the hand
var autosave := true
var save_path := "user://hand_slice.json"
var scaffold := Node3D.new()

var _cooldown := 0.0
var _clicked := false
var _tried_capture := false
var _cursor := Vector2(-1, -1)
var _stroke := -1.0
var _stroke_dir := Vector3.FORWARD
var _held := Node3D.new()         # what you see in your hands
var _grab := 0.0
var _rake := Node3D.new()
var _rake_head := Node3D.new()
var _rake_handle: MeshInstance3D
var _bench_model := Node3D.new()
var _bits: Array[CPUParticles3D] = []
var _bit_next := 0
var _flecks := MultiMesh.new()
var _save_in := 20.0
var _message_time := 0.0
var _guide: MeshInstance3D
var _stats := Label.new()
var _next := Label.new()
var _message := Label.new()
var _prompt := Label.new()
var _bar := ProgressBar.new()
var _cross := ColorRect.new()

func _ready() -> void:
	scenery = Scenery.new()
	scenery.cauldrons = CAULDRONS
	scenery.wizard_home = Vector3(48.5, 0, -34)
	scenery.clearing = Rect2(-90, -150, 180, 260)
	scenery.village_offset = Vector3(25, 0, -55)
	scenery.meadow = Rect2i(-6, -8, 12, 14)
	add_child(scenery)
	hand = Hand.new()
	add_child(hand)
	scenery.dress(hand)
	sfx = Sfx.new()
	add_child(sfx)
	player = Player.new()
	player.position = START
	player.rotation.y = atan2(-(46.0 - START.x), -(-10.0 - START.z))
	add_child(player)
	_build_bench()
	_build_scaffold()
	_build_tools()
	_build_effects()
	_build_hud()
	_show_tool()
	if autosave and load_game():
		say("Welcome back.", 3.0)
	else:
		say("Click to start. Pull the cursed moss off his hand and feed it to a cauldron.", 8.0)

func say(text: String, seconds := 3.0) -> void:
	_message.text = text
	_message_time = seconds

func raking() -> bool:
	return TOOLS[tool].has("reach")

func units(area: float) -> float:
	return area / Hand.UNIT_AREA

# ---------- input ----------

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_cursor = event.position

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_clicked = _tried_capture
			_tried_capture = true
		else:
			_clicked = true
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_E: interact()
			KEY_F:
				if tool >= 1 or near_bench():
					upgrade()
				else:
					say("Visit the workshop bench for your first upgrade.")
			KEY_R: unstick()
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
		upgrade()
	elif near_wizard():
		ask_turn()
	else:
		_clicked = true

func unstick() -> void:
	player.position = START
	player.velocity = Vector3.ZERO

func _process(delta: float) -> void:
	_cooldown -= delta
	var held := _tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E)
	var use := _clicked or (held and tool >= 1)
	if _clicked and near_bench() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		upgrade()
		use = false
	elif _clicked and near_wizard():
		ask_turn()
		use = false
	_clicked = false
	_update_turn(delta)
	if not turning and use:
		if raking():
			stroke()
		else:
			pull()
	_update_stroke(delta)
	_update_held(delta)
	_update_piles()
	_feed()
	_check_side()
	_message_time -= delta
	if _message_time <= 0.0:
		_message.text = ""
	_cross.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_update_hud()
	if player.position.y < -5.0:
		unstick()
	_save_in -= delta
	if _save_in <= 0.0 and autosave and not turning:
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
	var query := PhysicsRayQueryParameters3D.create(from, from + aim_direction() * reach)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func pull() -> void:
	if _cooldown > 0.0:
		return
	var carry: int = TOOLS[tool].carry
	if sack >= carry:
		say("Your arms are full. Feed a cauldron.", 1.5)
		return
	var hit := look_at_point(5.0)
	if hit.is_empty():
		return
	var got: Dictionary = hand.scrape(hit.position, TOOLS[tool].radius, hit.normal)
	if got.area <= 0.0:
		return
	_cooldown = 0.28 if tool < 2 else 0.34
	_grab = 1.0
	sack = minf(sack + units(got.area), carry)
	_throw(hit.position, (player.camera.global_position - hit.position).normalized(), got)
	sfx.play("pull", 1.0 if tool < 2 else 0.8)

func _feed() -> void:
	if sack >= 1.0 and _near_cauldron(player.global_position, 3.4):
		_gain(int(sack))
		sack -= int(sack)

func _near_cauldron(at: Vector3, within: float) -> bool:
	for c in CAULDRONS:
		if Vector2(at.x - c.x, at.z - c.z).length() < within:
			return true
	return false

func _gain(amount: int) -> void:
	magic += amount
	power += amount
	say("+%d magic" % amount, 1.5)
	sfx.play("cauldron")

# ---------- the rake ----------

func _ground(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, player.position.y + 3.0, at.z), Vector3(at.x, -1.0, at.z))
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else 0.0

func stroke() -> void:
	if _stroke >= 0.0:
		return
	_stroke = 0.0
	_stroke_dir = -player.global_basis.z
	sfx.play("rake")

func _head_at(distance: float) -> Vector3:
	var at := player.global_position + _stroke_dir * distance
	at.y = _ground(at)
	return at

## Reach out with the head in the air, then drag it back along the surface.
func _update_stroke(delta: float) -> void:
	_rake.visible = raking() and not turning
	_rake_head.visible = _rake.visible
	if not _rake.visible:
		_stroke = -1.0
		return
	var reach: float = TOOLS[tool].reach
	var distance := 2.4
	var lift := 0.8
	if _stroke >= 0.0:
		var before := _stroke
		_stroke += delta / 0.8
		if _stroke < 0.3:
			var t := _stroke / 0.3
			distance = lerpf(2.4, reach, t)
			lift = lerpf(0.8, 0.0, t) + sin(t * PI) * 0.9
		else:
			var t := clampf((_stroke - 0.3) / 0.7, 0.0, 1.0)
			distance = lerpf(reach, 1.8, t)
			lift = 0.0
			_sweep(lerpf(reach, 1.8, clampf((before - 0.3) / 0.7, 0.0, 1.0)), distance)
		if _stroke >= 1.0:
			_stroke = -1.0
	else:
		_stroke_dir = -player.global_basis.z
	var head := _head_at(distance) + Vector3(0, 0.3 + lift, 0)
	var grip: Vector3 = player.camera.global_transform * Vector3(0.45, -0.6, -0.5)
	_rake_head.global_position = head
	_rake_head.rotation.y = atan2(-_stroke_dir.x, -_stroke_dir.z)
	_rake_head.scale.x = TOOLS[tool].width / 2.4
	var along := head - grip
	_rake_handle.global_transform = Transform3D(
		Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)),
		grip + along * 0.5)

func _sweep(from: float, to: float) -> void:
	var width: float = TOOLS[tool].width
	var side := _stroke_dir.cross(Vector3.UP).normalized()
	var taken := 0.0
	var steps := int(ceilf(maxf(from - to, 0.05) / 0.45))
	var across := int(ceilf(width / 0.9))
	for s in steps + 1:
		var centre := _head_at(lerpf(from, to, float(s) / steps))
		for a in across:
			var at := centre + side * ((a + 0.5) / across - 0.5) * width
			at.y = _ground(at)
			var got: Dictionary = hand.scrape(at + Vector3(0, 0.1, 0), 0.75, Vector3.UP)
			if got.area > 0.0:
				taken += units(got.area)
				_throw(at, -_stroke_dir, got)
	# a pile in the path of the head comes along with it
	var pile := {}
	for other in piles:
		var offset: Vector3 = other.at - player.global_position
		var along := offset.dot(_stroke_dir)
		if along <= from + 1.4 and along >= to - 0.7 and absf(offset.dot(side)) < width / 2.0 + 1.0:
			pile = other
			break
	if pile.is_empty():
		if taken < 0.5:
			return
		pile = _new_pile(_head_at(to))
	pile.count += taken
	pile.at = _head_at(to - 0.3)
	_shape_pile(pile)

# ---------- piles ----------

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

func _update_piles() -> void:
	for pile in piles.duplicate():
		if _near_cauldron(pile.at, 2.8):
			if pile.count >= 1.0:
				_gain(int(pile.count))
			pile.node.queue_free()
			piles.erase(pile)
			continue
		pile.node.position = pile.node.position.lerp(pile.at, 0.25)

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

## Torn scraps fly the way the tool pulled.
func _throw(at: Vector3, toward: Vector3, got: Dictionary) -> void:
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

## A model of a tool: used on the bench and in your hands.
func tool_model(n: int) -> Node3D:
	var model := Node3D.new()
	if TOOLS[n].has("reach"):
		var iron := n == 4
		var wood: Material = scenery._mat(Color("8a5c36"))
		var head: Material = scenery._mat(Color("7d828b"), 0.35) if iron else wood
		if iron:
			head.metallic = 0.7
		var bar := BoxMesh.new()
		bar.size = Vector3(2.4, 0.12, 0.16)
		scenery.part(bar, head, Vector3(0, 0.0, 0), model)
		var teeth := 15 if iron else 9
		for i in teeth:
			var tine: MeshInstance3D = scenery.part(scenery.cylinder(0.05, 0.008, 0.42, 6), head, Vector3(-1.14 + i * 2.28 / (teeth - 1), -0.24, 0.05), model)
			tine.rotation.x = -0.25
		for x in [-0.45, 0.45]:
			var brace: MeshInstance3D = scenery.part(scenery.cylinder(0.025, 0.025, 0.65, 6), head, Vector3(x * 0.5, 0.0, 0.25), model)
			brace.rotation = Vector3(PI / 2.0, x * 1.6, 0)
	else:
		# the giant's own anatomy, very small, makes a fine pair of hands
		var skin: StandardMaterial3D = scenery._mat(Color("c98f6b"), 0.7)
		if n == 2:
			skin = scenery._mat(Color("6b4526"), 0.6)
		var scene: Node = load("res://assets/giant/hand_r.glb").instantiate()
		var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		# point the fingers forward with the back of the hand up
		var turn := Basis(Vector3.FORWARD, PI) * Basis(Quaternion((hand.wrist - hand.elbow).normalized(), Vector3.FORWARD))
		var small := turn.scaled(Vector3.ONE * 0.0095)
		var copy: MeshInstance3D = scenery.part(mesh.mesh, skin, Vector3.ZERO, model)
		copy.transform = Transform3D(small, -(small * hand.wrist))
		scene.free()
		if n == 2:
			var cuff: MeshInstance3D = scenery.part(scenery.cylinder(0.085, 0.095, 0.1), scenery._mat(Color("3d2a1c")), Vector3(0, 0, 0.17), model)
			cuff.rotation.x = PI / 2.0
	return model

func _build_tools() -> void:
	add_child(_rake)
	add_child(_rake_head)
	player.camera.add_child(_held)
	_rake_handle = scenery.part(scenery.cylinder(0.035, 0.035, 1.0, 8), scenery._mat(Color("8a5c36")), Vector3.ZERO, _rake)

func _show_tool() -> void:
	for node in _held.get_children() + _rake_head.get_children() + _bench_model.get_children():
		node.queue_free()
	if raking():
		_rake_head.add_child(tool_model(tool))
	else:
		for side in [-1.0, 1.0]:
			var one := tool_model(tool)
			one.position = Vector3(side * 0.36, -0.34, -0.62)
			one.rotation = Vector3(0.25, side * 0.25, 0)
			one.scale.x = side  # right hand, mirrored for the left
			_held.add_child(one)
	if tool + 1 < TOOLS.size():
		var next := tool_model(tool + 1)
		next.scale = Vector3.ONE * (0.7 if TOOLS[tool + 1].has("reach") else 2.2)
		next.rotation.x = 0.6
		_bench_model.add_child(next)

func _update_held(delta: float) -> void:
	_held.visible = not raking() and not turning
	_grab = maxf(_grab - delta * 4.0, 0.0)
	var reach := sin(_grab * PI)
	if _held.get_child_count() > 0:
		var right: Node3D = _held.get_child(_held.get_child_count() - 1)
		right.position = Vector3(0.36 - reach * 0.18, -0.34 + reach * 0.1, -0.62 - reach * 0.28)

func upgrade() -> void:
	if tool + 1 >= TOOLS.size():
		return
	var next: Dictionary = TOOLS[tool + 1]
	if magic < next.price:
		say("The %s costs %d magic. You have %d." % [next.name, next.price, magic], 2.0)
		return
	magic -= next.price
	tool += 1
	_show_tool()
	sfx.play("buy")
	var note := "\nFrom now on, press F anywhere to buy." if tool == 1 else ""
	say("%s! %s%s" % [next.name, next.about, note], 5.0)
	save_game()

# ---------- the scaffold up onto his hand ----------

func _build_scaffold() -> void:
	add_child(scaffold)
	var wood: Material = scenery._mat(Color("8a6038"))
	var dark: Material = scenery._mat(Color("54361f"))
	var run_ := RAMP_HEAD - RAMP_FOOT
	var deck := Node3D.new()
	deck.transform = Transform3D(Basis.looking_at(run_.normalized(), Vector3.UP), RAMP_FOOT + run_ * 0.5)
	scaffold.add_child(deck)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 0.3, run_.length())
	shape.shape = box
	shape.position.y = -0.15
	body.add_child(shape)
	deck.add_child(body)
	var plank := BoxMesh.new()
	plank.size = Vector3(3.0, 0.16, 0.62)
	for i in int(run_.length() / 0.7):
		scenery.part(plank, wood if i % 3 else dark, Vector3(0, -0.08, -run_.length() / 2.0 + 0.35 + i * 0.7), deck)
	for i in range(1, 5):
		var at := RAMP_FOOT + run_ * (i / 4.0)
		for side in [-1.4, 1.4]:
			scenery.part(scenery.cylinder(0.14, 0.18, at.y, 8), dark, Vector3(at.x, at.y / 2.0 - 0.2, at.z + side), scaffold)

func _show_scaffold(on: bool) -> void:
	scaffold.visible = on
	for body in scaffold.find_children("*", "CollisionShape3D", true, false):
		body.set_deferred("disabled", not on)

# ---------- the wizard and the wrist ----------

func ask_turn() -> void:
	if turning:
		return
	var side: int = hand.settled_side()
	if turns == 0:
		if hand.clean_share(0) < FIRST_TURN_CLEAN:
			say("Wizard: He cannot feel me through the curse. Clear %d%% of this side first." % roundi(FIRST_TURN_CLEAN * 100))
			return
		if power < TURN_COST:
			say("Wizard: I need %d more power. Feed the cauldrons." % (TURN_COST - power))
			return
		power -= TURN_COST
	turning = true
	turn_time = 0.0
	turns += 1
	for pile in piles.duplicate():
		if pile.at.y > 0.5:  # anything lying on him is saved for you
			_gain(int(pile.count))
			pile.node.queue_free()
			piles.erase(pile)
	_show_scaffold(false)
	player.position = WATCH
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-(hand.wrist.x + 4.0 - WATCH.x), -(-10.0 - WATCH.z))
	player.camera.rotation.x = 0.14
	scenery.wizard.position = WATCH + Vector3(-4.0, -0.1, 2.5)
	say("Wizard: \"Old friend, hear me in your dream. Turn your hand %s...\"" % ("over" if side == 0 else "back"), TURN_SECONDS)
	sfx.play("cauldron", 0.45)

func _update_turn(delta: float) -> void:
	if not turning:
		return
	turn_time += delta
	var to := float(turns % 2)
	var from := 1.0 - to
	var t := turn_time / TURN_SECONDS
	# twitch, lift, roll, settle
	var twitch := sin(clampf(t / 0.2, 0.0, 1.0) * PI)
	var lift := smoothstep(0.15, 0.4, t) * (1.0 - smoothstep(0.72, 0.95, t))
	hand.pose(lerpf(from, to, smoothstep(0.35, 0.75, t)), lift, twitch)
	var shake := 0.07 * lift
	player.camera.h_offset = randf_range(-shake, shake)
	player.camera.v_offset = randf_range(-shake, shake)
	if lift > 0.3 and randf() < 0.3:
		var at: Vector3 = hand.wrist + Vector3(randf_range(-4, 14), lift * 9.0, randf_range(-18, 4))
		_throw(at, Vector3.DOWN * 2.0, {"colours": []})
	if turn_time >= TURN_SECONDS:
		turning = false
		hand.pose(to)
		_show_scaffold(true)
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
		scenery.wizard.position = scenery.wizard_home
		say("The hand settles. %s" % ("The back of his hand is up." if to == 1.0 else "His palm is up."), 4.0)
		sfx.play("pull", 0.3)
		save_game()

func _check_side() -> void:
	if turning:
		return
	var side: int = hand.settled_side()
	if not finished[side] and hand.clean_share(side) >= DONE_CLEAN:
		finished[side] = true
		var bonus := int(units(hand.shed(side)))
		_gain(bonus)
		sfx.play("buy", 0.7)
		if finished[0] and finished[1]:
			say("His right hand is restored! The town bells are ringing.", 8.0)
			player.boost = 1.2
		else:
			say("This side is clean! Ask the wizard to turn his hand.", 6.0)
		save_game()

# ---------- saving ----------

func save_game() -> bool:
	_save_in = 20.0
	if not autosave:
		return false
	var lying: Array = piles.map(func(p): return [p.at.x, p.at.y, p.at.z, p.count])
	var data := {"version": 1, "tool": tool, "magic": magic, "power": power, "sack": sack, "turns": turns,
		"finished": finished, "piles": lying, "moss": hand.save_state(),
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
	for path in [save_path, save_path + ".bak"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if data is Dictionary and hand.load_state(data.get("moss", {})):
			tool = int(data.tool)
			magic = int(data.magic)
			power = int(data.power)
			sack = data.sack
			turns = int(data.turns)
			finished = data.finished
			hand.pose(float(turns % 2))
			for p in data.piles:
				var pile := _new_pile(Vector3(p[0], p[1], p[2]))
				pile.count = p[3]
				_shape_pile(pile)
			player.position = Vector3(data.player[0], data.player[1] + 0.3, data.player[2])
			player.rotation.y = data.player[3]
			if finished[0] and finished[1]:
				player.boost = 1.2
			_show_tool()
			return true
	return false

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

func objective() -> String:
	var side: int = hand.settled_side()
	if finished[0] and finished[1]:
		return "The hand is restored"
	if tool == 0 and magic >= TOOLS[1].price:
		return "Buy an upgrade at the workshop"
	if not finished[side]:
		if turns == 0 and hand.clean_share(0) >= FIRST_TURN_CLEAN:
			return "Ask the wizard to turn his hand" if power >= TURN_COST else "Gather power for the wizard (%d/%d)" % [power, TURN_COST]
		return "Clean his hand"
	return "Ask the wizard to turn his hand"

func _update_hud() -> void:
	var side: int = hand.settled_side()
	var lines := ["%d magic      %d power" % [magic, power], TOOLS[tool].name]
	if not raking():
		lines.append("Carrying %d / %d" % [int(sack), TOOLS[tool].carry])
	lines.append("Palm  %d%%" % int(hand.clean_share(0) * 100.0))
	lines.append("Back of hand  %d%%" % int(hand.clean_share(1) * 100.0))
	lines.append("> " + objective())
	_stats.text = "\n".join(lines)
	_prompt.text = ""
	if near_bench() and tool + 1 < TOOLS.size():
		_prompt.text = "[E] Buy the %s" % TOOLS[tool + 1].name
	elif near_wizard() and not turning:
		_prompt.text = "[E] Ask the wizard to turn his hand" + ("  (%d power)" % TURN_COST if turns == 0 else "")
	if tool + 1 < TOOLS.size():
		var next: Dictionary = TOOLS[tool + 1]
		_next.text = "Next: %s   %d magic\n%s" % [next.name, next.price, "[F] to buy" if tool >= 1 else "Sold at the workshop"]
		_bar.value = minf(100.0 * magic / next.price, 100.0)
	else:
		_next.text = "Best tool in the slice"
		_bar.value = 100.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not turning:
		save_game()
