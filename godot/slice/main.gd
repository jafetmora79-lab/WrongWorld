extends Node3D
## The whole loop: clean him area by area, climb the tool ladder, ask the wizard
## to turn his hands, arms and legs, and finally wake him.

const Giant := preload("res://slice/giant.gd")
const Player := preload("res://scripts/player.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Tools := preload("res://slice/tools.gd")
const Diagram := preload("res://slice/diagram.gd")

const TOOLS := Tools.LIST
const FIRST_TURN_CLEAN := 0.7
const DONE_CLEAN := 0.93          # past this the last scraps drop off
const TURN_PRICE := 0.25          # of the moss on the side facing up
const TURN_SECONDS := 7.0
const CAULDRONS := [
	Vector3(63, 0, -17), Vector3(32, 0, -18), Vector3(-63, 0, -17), Vector3(-32, 0, -18),
	Vector3(56, 0, 22), Vector3(-56, 0, 22), Vector3(46, 0, 48), Vector3(-46, 0, 48),
	Vector3(36, 0, -48), Vector3(-36, 0, -48), Vector3(0, 0, -84)]
const BENCH := Vector3(43, 0, -34)
const START := Vector3(55, 0.1, -39)
const RAMP_FOOT := Vector3(76, 0, -10)
const RAMP_HEAD := Vector3(56, 9.2, -10)
const REWARDS := [
	"Swift boots, and a grappling rune: aim at stone and press Q.",
	"Climbing gloves: steeper stone is easy now.",
	"Spring step: you jump much higher.",
	"Glider cloak: hold Space while falling.",
	"Rune travel: stand at a cauldron and press a number to cross the valley.",
]
const FINDS := [
	"a child's wooden horse", "the town's lost bell clapper", "a carved stone medallion", "an old stonemason's chisel",
	"a banner from his last festival", "a letter nobody delivered", "the mayor's chain of office", "a sliver of the evil wizard's wand",
]

var hand: Node3D                  # the giant (the name is from the first slice)
var player: CharacterBody3D
var scenery: Node3D
var sfx: Node

var tool := 0
var magic := 0
var power := 0
var sack := 0.0                   # moss carried, in units
var piles: Array = []             # {at, count, node}
var finished: Array = []          # per area: [side 0 done, side 1 done]
var rewards := 0                  # movement rewards earned
var discovered: Array = []
var awake := false
var turning := -1                 # which area is moving
var turn_time := 0.0
var autosave := true
var save_path := "user://dont_wake_him.json"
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
var _stream := CPUParticles3D.new()
var _pixies: Array = []           # {node, target, work}
var _beacon: MeshInstance3D
var _waves: Array = []            # {node, age}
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
	_build_bench()
	_build_scaffold()
	_build_tools()
	_build_effects()
	_build_hud()
	_show_tool()
	if autosave and load_game():
		say("Welcome back.", 3.0)
	else:
		say("Click to start. Pull the cursed moss off him and feed it to a cauldron.", 8.0)

func say(text: String, seconds := 3.0) -> void:
	_message.text = text
	_message_time = seconds

func raking() -> bool:
	return TOOLS[tool].kind == "rake"

func automatic() -> bool:
	return TOOLS[tool].get("auto", false)

func units(area: float) -> float:
	return area / Giant.UNIT_AREA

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
			KEY_Q: grapple()
			KEY_F:
				if tool >= 1 or near_bench():
					upgrade()
				else:
					say("Visit the workshop bench for your first upgrade.")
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
		upgrade()
	elif near_wizard():
		ask_wizard()
	else:
		_clicked = true

func unstick() -> void:
	player.position = START
	player.velocity = Vector3.ZERO
	player.pull_to = Vector3.INF

## Draws you to the stone you aim at.
func grapple() -> void:
	if rewards < 1:
		say("Restore one part of him first, and the wizard will give you a grappling rune.")
		return
	var hit := look_at_point(60.0)
	if hit.is_empty() or hit.position.y < 1.0:
		return
	player.pull(hit.position + hit.normal * 0.8 + Vector3(0, 2.0, 0))
	sfx.play("wave", 2.0)

func at_cauldron() -> int:
	for c in CAULDRONS.size():
		if Vector2(player.position.x - CAULDRONS[c].x, player.position.z - CAULDRONS[c].z).length() < 4.0:
			return c
	return -1

## Rune travel: from any cauldron to the cauldron by another part of him.
func travel(n: int) -> void:
	const PLACES := [0, 2, 4, 5, 8, 9, 6, 7, 10]
	if rewards < 5 or at_cauldron() < 0 or n < 0 or n >= PLACES.size():
		return
	var to: Vector3 = CAULDRONS[PLACES[n]]
	player.position = to + Vector3(2.0 if to.x >= 0 else -2.0, 0.2, 0)
	player.velocity = Vector3.ZERO
	sfx.play("chime", 1.4)

func _process(delta: float) -> void:
	_cooldown -= delta
	var held := _tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E)
	var use := _clicked or (held and tool >= 1)
	if _clicked and near_bench():
		upgrade()
		use = false
	elif _clicked and near_wizard():
		ask_wizard()
		use = false
	_clicked = false
	_stream.emitting = false
	_update_turn(delta)
	_update_ending(delta)
	if turning < 0 and _ending == null and use and not near_bench() and not near_wizard():
		match TOOLS[tool].kind:
			"hand": pull()
			"rake": stroke()
			"vacuum": vacuum()
			"washer": wash()
			"staff": wave()
	_update_stroke(delta)
	_update_held(delta)
	_update_piles()
	_update_pixies(delta)
	_update_waves(delta)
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
	var got := scrape(hit.position, TOOLS[tool].radius, hit.normal)
	if got.area <= 0.0:
		return
	_cooldown = 0.28 if tool < 2 else 0.34
	_grab = 1.0
	sack = minf(sack + units(got.area), carry)
	_throw(hit.position, (player.camera.global_position - hit.position).normalized(), got)
	sfx.play("pull", 1.0 if tool < 2 else 0.8)

## Removes moss, respecting the one rule: his head waits for the end.
func scrape(at: Vector3, radius: float, facing: Vector3) -> Dictionary:
	return hand.scrape(at, radius, facing, _allowed)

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

func done(a: int) -> bool:
	return finished[a][0] and (finished[a][1] or not hand.can_turn(a))

func _muzzle() -> Vector3:
	return player.camera.global_transform * Vector3(0.3, -0.3, -1.2)

func vacuum() -> void:
	var spec: Dictionary = TOOLS[tool]
	var full: bool = not spec.get("auto", false) and sack >= spec.carry
	if full:
		say("The tank is full. Empty it at a cauldron.", 1.5)
		return
	var hit := look_at_point(spec.reach)
	if _cooldown > 0.0 or hit.is_empty():
		return
	_cooldown = 0.12
	var got := scrape(hit.position, spec.radius, hit.normal)
	# the stream runs from the moss into the nozzle
	_stream.global_position = hit.position
	_stream.direction = (_muzzle() - hit.position).normalized()
	var gap: float = hit.position.distance_to(_muzzle())
	_stream.initial_velocity_min = gap / _stream.lifetime
	_stream.initial_velocity_max = gap / _stream.lifetime
	_stream.gravity = Vector3.ZERO
	_stream.emitting = true
	sfx.play("vacuum", 1.4)
	if got.area > 0.0:
		_collect(units(got.area))
		_throw(hit.position, (_muzzle() - hit.position).normalized(), got)

func wash() -> void:
	var spec: Dictionary = TOOLS[tool]
	var hit := look_at_point(spec.reach)
	var at: Vector3 = hit.position if not hit.is_empty() else player.camera.global_position + aim_direction() * spec.reach
	_stream.global_position = _muzzle()
	_stream.direction = (at - _muzzle()).normalized()
	var speed: float = at.distance_to(_muzzle()) / _stream.lifetime
	_stream.initial_velocity_min = speed
	_stream.initial_velocity_max = speed
	_stream.gravity = Vector3.ZERO
	_stream.emitting = true
	if _cooldown > 0.0 or hit.is_empty():
		return
	_cooldown = 0.1
	sfx.play("spray")
	var got := scrape(hit.position, spec.radius, hit.normal)
	if got.area > 0.0:
		_collect(units(got.area))
		_throw(hit.position, (hit.position - player.camera.global_position).normalized(), got)

## A front of wind that rolls outward, cleaning what it can see as it goes.
func wave() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 1.1
	_grab = 1.0
	var spec: Dictionary = TOOLS[tool]
	var steps := int(spec.reach / spec.radius) + 1
	var aim := aim_direction()
	var side := aim.cross(Vector3.UP).normalized()
	var from: Vector3 = player.camera.global_position
	var got_area := 0.0
	for s in steps:
		var far: float = spec.radius * (0.7 + s)
		var wide: float = spec.radius * 0.8 * minf(s * 0.5, 2.0)
		for offset in [-wide, 0.0, wide]:
			var to: Vector3 = from + aim * far + side * offset
			var hit := ray(from, to + (to - from).normalized() * spec.radius)
			if hit.is_empty():
				continue
			var got := scrape(hit.position, spec.radius, hit.normal)
			got_area += got.area
			if got.area > 0.0:
				_throw(hit.position, aim, got)
	if got_area > 0.0:
		_collect(units(got_area))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.85
	ring.outer_radius = 1.0
	var node: MeshInstance3D = scenery.part(ring, scenery._mat(Color("cfeeff"), 0.2, 1.6), from + aim * 2.0, self)
	node.basis = Basis(Quaternion(Vector3.UP, aim))
	_waves.append({"node": node, "age": 0.0, "dir": aim, "spec": spec})
	sfx.play("wave")

func _update_waves(delta: float) -> void:
	for w in _waves.duplicate():
		w.age += delta
		var node: MeshInstance3D = w.node
		node.position += w.dir * w.spec.reach * delta * 1.4
		var size: float = 0.5 + w.age * w.spec.radius * 2.0
		node.scale = Vector3(size, 1.0, size)
		if w.age > 0.7:
			node.queue_free()
			_waves.erase(w)

## Moss that has come off: into the sack, or straight to the cauldrons.
func _collect(amount: float) -> void:
	if not automatic():
		sack = minf(sack + amount, TOOLS[tool].get("carry", amount))
		return
	_earned += amount
	if _earned >= 1.0:
		magic += int(_earned)
		power += int(_earned)
		_earned -= int(_earned)

func _feed() -> void:
	if sack >= 1.0 and _near_cauldron(player.global_position, 4.0):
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
	var hit := ray(Vector3(at.x, player.position.y + 3.0, at.z), Vector3(at.x, -1.0, at.z))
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
	_rake.visible = raking() and turning < 0 and _ending == null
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
	var steps := int(ceilf(maxf(from - to, 0.05) / 0.7))
	var across := int(ceilf(width / 1.2))
	for s in steps + 1:
		var centre := _head_at(lerpf(from, to, float(s) / steps))
		for a in across:
			var at := centre + side * ((a + 0.5) / across - 0.5) * width
			at.y = _ground(at)
			var got := scrape(at + Vector3(0, 0.1, 0), 0.9, Vector3.UP)
			if got.area > 0.0:
				taken += units(got.area)
				_throw(at, -_stroke_dir, got)
	if automatic():
		if taken > 0.0:
			_collect(taken)
		return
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
	_stream.emitting = false
	_stream.amount = 90
	_stream.lifetime = 0.45
	_stream.local_coords = false
	_stream.mesh = scenery.ball(0.09)
	var wet: StandardMaterial3D = scenery._mat(Color.WHITE, 0.3, 0.4)
	wet.vertex_color_use_as_albedo = true
	_stream.material_override = wet
	_stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_stream.emission_sphere_radius = 0.15
	_stream.spread = 5.0
	add_child(_stream)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.albedo_color = Color(1.0, 0.92, 0.6, 0.3)
	_beacon = scenery.part(scenery.cylinder(0.25, 0.25, 11.0, 8), light, Vector3.ZERO, self)
	_beacon.visible = false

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
	var wood: Material = scenery._mat(Color("8a5c36"))
	var brass: StandardMaterial3D = scenery._mat(Color("c8a24a"), 0.3)
	brass.metallic = 0.6
	var glow: Material = scenery._mat(Color("8fe8ff"), 0.2, 2.0)
	match TOOLS[n].kind:
		"rake":
			var head: Material = wood
			if n == 4:
				var iron: StandardMaterial3D = scenery._mat(Color("7d828b"), 0.35)
				iron.metallic = 0.7
				head = iron
			elif n == 5:
				head = scenery._mat(Color("7fd8ff"), 0.3, 0.9)
			var bar := BoxMesh.new()
			bar.size = Vector3(2.4, 0.12, 0.16)
			scenery.part(bar, head, Vector3.ZERO, model)
			var teeth := 9 + (n - 3) * 4
			for i in teeth:
				var tine: MeshInstance3D = scenery.part(scenery.cylinder(0.05, 0.008, 0.42, 6), head, Vector3(-1.14 + i * 2.28 / (teeth - 1), -0.24, 0.05), model)
				tine.rotation.x = -0.25
			for x in [-0.45, 0.45]:
				var brace: MeshInstance3D = scenery.part(scenery.cylinder(0.025, 0.025, 0.65, 6), head, Vector3(x * 0.5, 0.0, 0.25), model)
				brace.rotation = Vector3(PI / 2.0, x * 1.6, 0)
		"vacuum", "washer":
			var washer: bool = TOOLS[n].kind == "washer"
			var big: float = 1.0 + 0.25 * float(n == 7 or n == 11)
			var barrel: MeshInstance3D = scenery.part(scenery.cylinder(0.045 if washer else 0.1 * big, 0.08 if washer else 0.055, 0.62, 14), brass, Vector3(0, 0, -0.2), model)
			barrel.rotation.x = -PI / 2.0
			scenery.part(scenery.ball(0.13 * big), glow if washer else scenery._mat(Color("5f8a3a"), 0.6), Vector3(0, -0.04, 0.16), model)
			var grip: MeshInstance3D = scenery.part(scenery.cylinder(0.03, 0.03, 0.2, 8), wood, Vector3(0, -0.14, 0.02), model)
			grip.rotation.x = 0.3
			for z in [-0.48, -0.3]:
				var band := TorusMesh.new()
				band.inner_radius = 0.05 * big
				band.outer_radius = 0.075 * big
				var ring: MeshInstance3D = scenery.part(band, glow, Vector3(0, 0, z), model)
				ring.rotation.x = PI / 2.0
		"staff":
			var ancient := n == 13
			scenery.part(scenery.cylinder(0.028, 0.038, 1.1, 8), wood, Vector3(0, 0.05, 0), model)
			scenery.part(scenery.ball(0.11 if ancient else 0.08), scenery._mat(Color("ffd66b") if ancient else Color("8fe8ff"), 0.2, 3.0), Vector3(0, 0.68, 0), model)
			for k in (4 if ancient else 2):
				var band := TorusMesh.new()
				band.inner_radius = 0.13 + k * 0.01
				band.outer_radius = 0.15 + k * 0.01
				var halo: MeshInstance3D = scenery.part(band, brass, Vector3(0, 0.68, 0), model)
				halo.rotation = Vector3(k * 0.8, 0, k * 0.5)
		_:
			# the giant's own anatomy, very small, makes a fine pair of hands
			var skin: StandardMaterial3D = scenery._mat(Color("c98f6b"), 0.7)
			if n == 2:
				skin = scenery._mat(Color("6b4526"), 0.6)
			var scene: Node = load("res://assets/giant/hand_r.glb").instantiate()
			var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
			# point the fingers forward with the back of the hand up
			var wrist: Vector3 = hand.joints.wrist_r
			var turn := Basis(Vector3.FORWARD, PI) * Basis(Quaternion((wrist - hand.joints.elbow_r).normalized(), Vector3.FORWARD))
			var small := turn.scaled(Vector3.ONE * 0.0095)
			var copy: MeshInstance3D = scenery.part(mesh.mesh, skin, Vector3.ZERO, model)
			copy.transform = Transform3D(small, -(small * wrist))
			scene.free()
			if n == 2:
				var cuff: MeshInstance3D = scenery.part(scenery.cylinder(0.085, 0.095, 0.1), scenery._mat(Color("3d2a1c")), Vector3(0, 0, 0.02), model)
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
	var kind: String = TOOLS[tool].kind
	if kind == "rake":
		_rake_head.add_child(tool_model(tool))
	elif kind == "hand":
		for side in [-1.0, 1.0]:
			var one := tool_model(tool)
			one.position = Vector3(side * 0.36, -0.34, -0.62)
			one.rotation = Vector3(0.25, side * 0.25, 0)
			one.scale.x = side  # right hand, mirrored for the left
			_held.add_child(one)
	else:
		var one := tool_model(tool)
		one.position = Vector3(0.34, -0.42 if kind == "staff" else -0.3, -0.6)
		one.rotation = Vector3(-0.35 if kind == "staff" else 0.05, 0.08, 0)
		_held.add_child(one)
	if tool + 1 < TOOLS.size():
		var next := tool_model(tool + 1)
		next.scale = Vector3.ONE * (0.7 if TOOLS[tool + 1].kind == "rake" else 1.5)
		next.rotation.x = 0.6 if TOOLS[tool + 1].kind == "rake" else 0.0
		_bench_model.add_child(next)
	var wanted: int = TOOLS[tool].get("pixies", 0)
	while _pixies.size() < wanted:
		_add_pixie()
	_stream.color = Color(0.45, 0.62, 0.1) if kind == "vacuum" else Color(0.75, 0.93, 1.0)

func _update_held(delta: float) -> void:
	_held.visible = not raking() and turning < 0 and _ending == null
	_grab = maxf(_grab - delta * 4.0, 0.0)
	var reach := sin(_grab * PI)
	if TOOLS[tool].kind == "hand" and _held.get_child_count() > 0:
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

# ---------- pixies ----------

func _add_pixie() -> void:
	var body: MeshInstance3D = scenery.part(scenery.ball(0.16), scenery._mat(Color("ffe27a"), 0.3, 3.0), player.position + Vector3(0, 2, 0), self)
	for side in [-1.0, 1.0]:
		var wing: MeshInstance3D = scenery.part(scenery.ball(0.18), scenery._mat(Color("bff3ff"), 0.2, 1.2), Vector3(side * 0.22, 0.1, 0), body)
		wing.scale = Vector3(1.0, 0.15, 0.6)
	_pixies.append({"node": body, "target": Vector3.INF, "work": 0.0, "area": -1})

## They fly out to real moss near you and work on it; you stay the main cleaner.
func _update_pixies(delta: float) -> void:
	if _pixies.is_empty():
		return
	var a := current_area()
	var time := Time.get_ticks_msec() * 0.001
	for n in _pixies.size():
		var pixie: Dictionary = _pixies[n]
		var node: Node3D = pixie.node
		if pixie.target == Vector3.INF and turning < 0 and _allowed_quietly(a):
			var around := player.position + Vector3(cos(n * 2.4 + time) * 9.0, 2.0, sin(n * 2.4 + time) * 9.0)
			var spot: Vector3 = hand.find_moss(a, around)
			if spot != Vector3.INF and spot.distance_to(player.position) < 30.0:
				pixie.target = spot
		var goal: Vector3 = pixie.target + Vector3(0, 0.8, 0) if pixie.target != Vector3.INF \
			else player.position + Vector3(cos(time + n) * 2.5, 2.8 + sin(time * 3.0 + n) * 0.3, sin(time + n) * 2.5)
		node.position = node.position.move_toward(goal, (18.0 if _pixies.size() > 3 else 11.0) * delta)
		if pixie.target != Vector3.INF and node.position.distance_to(goal) < 0.5:
			pixie.work += delta
			if pixie.work > (0.5 if _pixies.size() > 3 else 0.9):
				var got := scrape(pixie.target, 1.1, Vector3.UP)
				if got.area <= 0.0:  # a wall of moss rather than a floor
					got = scrape(pixie.target, 1.1, (node.position - pixie.target).normalized())
				_collect_auto(units(got.area))
				pixie.work = 0.0
				pixie.target = Vector3.INF

func _allowed_quietly(a: int) -> bool:
	return a != Giant.HEAD or head_open()

func _collect_auto(amount: float) -> void:
	_earned += amount
	if _earned >= 1.0:
		magic += int(_earned)
		power += int(_earned)
		_earned -= int(_earned)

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
	for pile in piles.duplicate():
		if pile.at.y > 0.5:  # anything lying on him is saved for you
			_gain(int(pile.count))
			pile.node.queue_free()
			piles.erase(pile)
	if a == 0:
		_show_scaffold(false)
	var middle: Vector3 = hand.centre(a)
	var out := 1.0 if middle.x >= 0.0 else -1.0
	var spot := Vector3(middle.x + out * 38.0, 0.1, middle.z - 20.0)
	player.position = spot
	player.velocity = Vector3.ZERO
	player.pull_to = Vector3.INF
	player.rotation.y = atan2(-(middle.x - spot.x), -(middle.z - spot.z))
	player.camera.rotation.x = 0.14
	scenery.wizard.position = spot + Vector3(-out * 4.0, -0.1, 2.5)
	say("Wizard: \"Old friend, hear me in your dream. Turn your %s...\"" % Giant.AREAS[a].name.to_lower(), TURN_SECONDS)
	sfx.play("rumble", 0.8)

func _update_turn(delta: float) -> void:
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
	var shake := 0.07 * lift
	player.camera.h_offset = randf_range(-shake, shake)
	player.camera.v_offset = randf_range(-shake, shake)
	if lift > 0.3 and randf() < 0.3:
		var at: Vector3 = hand.centre(a) + Vector3(randf_range(-8, 8), randf_range(0, 6), randf_range(-10, 10))
		_throw(at, Vector3.DOWN * 2.0, {"colours": []})
	if turn_time >= TURN_SECONDS:
		turning = -1
		hand.pose(a, to)
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
		_show_scaffold(hand.turns[0] % 2 == 0)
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
		_collect_auto(units(hand.shed(a, side)))
		if done(a):
			_restored(a)
		else:
			say("That side of his %s is clean. The wizard can turn it." % Giant.AREAS[a].name.to_lower(), 5.0)
			sfx.play("buy", 0.8)
		save_game()

func _restored(a: int) -> void:
	var text := "%s restored!" % Giant.AREAS[a].name
	if rewards < REWARDS.size():
		text += "\n" + REWARDS[rewards]
		rewards += 1
		_apply_rewards()
	if head_open() and not done(Giant.HEAD):
		text += "\nOnly the head is left. The curse there is weakening."
	if ready_to_wake():
		text = "He is clean. Go to the wizard."
		scenery.wizard.position = scenery.wizard_home
	say(text, 8.0)
	sfx.play("chime")
	_add_villagers(3)

func _apply_rewards() -> void:
	player.boost = 1.3 if rewards >= 1 else 1.0
	player.floor_max_angle = deg_to_rad(78.0 if rewards >= 2 else 62.0)
	player.jump = 13.0 if rewards >= 3 else 8.0
	player.glide = rewards >= 4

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
	if not done(a) and not finished[a][side] and hand.clean_share(a, side) > 0.7 and _allowed_quietly(a):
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
	var data := {"version": 2, "tool": tool, "magic": magic, "power": power, "sack": sack, "turns": hand.turns,
		"finished": finished, "rewards": rewards, "found": discovered, "awake": awake, "piles": lying, "moss": hand.save_state(),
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
		if data is Dictionary and data.get("version", 0) == 2 and hand.load_state(data.get("moss", {})):
			_restore(data)
			return true
	if seen:
		# never overwrite progress we could not read
		autosave = false
		say("Your save could not be read. It has been left untouched.", 10.0)
	return false

func _restore(data: Dictionary) -> void:
	tool = int(data.tool)
	magic = int(data.magic)
	power = int(data.power)
	sack = data.sack
	finished = data.finished
	rewards = int(data.rewards)
	discovered = data.found.map(func(a): return int(a))
	awake = data.awake
	for a in Giant.AREAS.size():
		hand.turns[a] = int(data.turns[a])
		if hand.can_turn(a):
			hand.pose(a, float(hand.turns[a] % 2))
		if done(a):
			_add_villagers(3)
	_show_scaffold(hand.turns[0] % 2 == 0)
	for p in data.piles:
		var pile := _new_pile(Vector3(p[0], p[1], p[2]))
		pile.count = p[3]
		_shape_pile(pile)
	player.position = Vector3(data.player[0], data.player[1] + 0.3, data.player[2])
	player.rotation.y = data.player[3]
	_apply_rewards()
	_show_tool()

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

func objective() -> String:
	if awake:
		return "He is awake"
	if ready_to_wake():
		return "Ask the wizard to wake him"
	if tool == 0 and magic >= TOOLS[1].price:
		return "Buy an upgrade at the workshop"
	var a := current_area()
	var side: int = hand.settled_side(a)
	var name_: String = Giant.AREAS[a].name.to_lower()
	if a == Giant.HEAD and not head_open():
		return "Restore the rest of him first"
	if finished[a][side] and hand.can_turn(a):
		return "Ask the wizard to turn his %s" % name_
	return "Clean his %s" % name_

func _update_hud() -> void:
	var a := current_area()
	var lines := ["%d magic      %d power" % [magic, power], TOOLS[tool].name]
	if TOOLS[tool].has("carry"):
		lines.append("Carrying %d / %d" % [int(sack), TOOLS[tool].carry])
	lines.append("%s  %d%%" % [Giant.AREAS[a].name, int(hand.clean_share(a, hand.settled_side(a)) * 100.0)])
	lines.append("Giant restored  %d%%" % int(hand.overall() * 100.0))
	lines.append("> " + objective())
	_stats.text = "\n".join(lines)
	_prompt.text = ""
	var candidate := turn_candidate() if near_wizard() else -1
	if near_bench() and tool + 1 < TOOLS.size():
		_prompt.text = "[E] Buy the %s" % TOOLS[tool + 1].name
	elif near_wizard() and turning < 0 and not awake:
		if ready_to_wake():
			_prompt.text = "[E] Wake him"
		elif candidate >= 0:
			_prompt.text = "[E] Turn his %s" % Giant.AREAS[candidate].name.to_lower() + ("  (%d power)" % turn_cost(candidate) if turn_cost(candidate) > 0 else "")
		else:
			_prompt.text = "[E] Speak to the wizard"
	elif rewards >= 5 and at_cauldron() >= 0:
		_prompt.text = "Travel: 1 right hand  2 left hand  3 right arm  4 left arm  5 right leg  6 left leg  7/8 head  9 feet"
	if tool + 1 < TOOLS.size():
		var next: Dictionary = TOOLS[tool + 1]
		_next.text = "Next: %s   %d magic\n%s" % [next.name, next.price, "[F] to buy" if tool >= 1 else "Sold at the workshop"]
		_bar.value = minf(100.0 * magic / next.price, 100.0)
	else:
		_next.text = "You hold the best there is."
		_bar.value = 100.0
	_diagram.can_turn_now = range(Giant.AREAS.size()).filter(func(n):
		return hand.can_turn(n) and not done(n) and finished[n][hand.settled_side(n)])
	_diagram.visible = _ending == null
	_stats.visible = _ending == null
	_next.visible = _ending == null
	_bar.visible = _ending == null
	_diagram.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
