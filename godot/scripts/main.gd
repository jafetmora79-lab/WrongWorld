extends Node3D
## One ladder of tools, each better than the one before.

const Giant := preload("res://scripts/giant.gd")
const Player := preload("res://scripts/player.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Scenery := preload("res://scripts/scenery.gd")

const TOOLS := [
	{"name": "Bare hand", "price": 0, "about": "Click to pull one tuft."},
	{"name": "Quick hands", "price": 25, "about": "Hold the button to keep picking."},
	{"name": "Handfuls", "price": 70, "about": "4 tufts every grab."},
	{"name": "Armfuls", "price": 160, "about": "9 tufts every grab."},
	{"name": "Wooden rake", "price": 320, "about": "Reaches out and drags moss back into a pile."},
	{"name": "Iron rake", "price": 700, "about": "Reaches further and sweeps wider."},
	{"name": "Pixies", "price": 1300, "about": "Three pixies clean beside you."},
	{"name": "Bright pixies", "price": 2200, "about": "Eight faster pixies."},
	{"name": "Power washer", "price": 3400, "about": "Blasts the moss off from far away."},
]
const HAND_COUNT := [1, 1, 4, 9]
const SACK := [30, 40, 80, 160]

var giant: Node3D
var player: CharacterBody3D
var scenery: Node3D
var sfx: Node

const CLEAN_TO_TURN := 0.75
const TURN_SECONDS := 5.0

var magic := 0
var power := 0          # for the wizard; tools never spend it
var menu_open := false
var turning := -1       # which part is rolling
var turn_time := 0.0
var awake := false
var wizard: Node3D
var _menu := Label.new()
var _eyes: Array[MeshInstance3D] = []
var tool := 0
var sack := 0
var heaps: Array = []   # {at, count, node}
var pixies: Array = []  # {node, target, work}

var _cooldown := 0.0
var _clicked := false
var _tried_capture := false  # some browsers refuse to lock the mouse
var _message_time := 0.0
var _stroke := -1.0          # 0 to 1 while the rake is moving
var _stroke_dir := Vector3.FORWARD
var _rake := Node3D.new()
var _rake_handle: MeshInstance3D
var _rake_head := Node3D.new()
var _washer := Node3D.new()
var _spray := CPUParticles3D.new()
var _stats := Label.new()
var _next := Label.new()
var _message := Label.new()
var _bar := ProgressBar.new()
var _cross := ColorRect.new()
var _cursor := Vector2(-1, -1)  # where the mouse was last seen

func _ready() -> void:
	scenery = Scenery.new()
	add_child(scenery)
	giant = Giant.new()
	add_child(giant)
	scenery.dress(giant)
	sfx = Sfx.new()
	add_child(sfx)
	player = Player.new()
	player.position = Vector3(-33, 0.1, -12)
	player.rotation.y = PI - 0.22
	add_child(player)
	_build_tools()
	wizard = scenery.wizard
	_build_eyes()
	_build_hud()
	say("Click to start. Pull the cursed moss and feed it to a cauldron.", 7.0)

func say(text: String, seconds := 2.5) -> void:
	_message.text = text
	_message_time = seconds

func sack_capacity() -> int:
	return SACK[mini(tool, 3)]

func raking() -> bool:
	return tool >= 4 and tool < 8

func rake_reach() -> float:
	return 4.2 if tool == 4 else 6.5

func rake_width() -> float:
	return 1.6 if tool == 4 else 2.6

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
			KEY_E: _clicked = true
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				if menu_open:
					ask(event.physical_keycode - KEY_1)
			KEY_F: upgrade()
			KEY_T: _test_skip()

## For trying the later tools without the grind. Remove before release.
func _test_skip() -> void:
	if tool + 1 < TOOLS.size():
		magic += maxi(TOOLS[tool + 1].price - magic, 0)
		upgrade()

func upgrade() -> void:
	if tool + 1 >= TOOLS.size():
		return
	var next: Dictionary = TOOLS[tool + 1]
	if magic < next.price:
		say("You need %d more magic for the %s." % [next.price - magic, next.name], 1.8)
		return
	magic -= next.price
	tool += 1
	sfx.play("buy")
	say("%s! %s" % [next.name, next.about], 4.0)
	if tool == 6:
		_add_pixies(3)
	elif tool == 7:
		_add_pixies(5)

func _process(delta: float) -> void:
	_cooldown -= delta
	var held := Input.is_physical_key_pressed(KEY_E) \
		or (_tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var use := _clicked or (held and tool >= 1)
	var talk := _clicked and near_wizard()
	_clicked = false
	_spray.emitting = false
	_update_wizard()
	_update_turn(delta)
	if talk:
		menu_open = not menu_open
	if turning >= 0 or near_wizard():
		pass  # no tools while talking to him or while the giant moves
	elif tool == 8:
		if held or use:
			wash()
	elif raking():
		if use:
			stroke()
	elif use:
		pull()
	_update_stroke(delta)
	_washer.visible = tool == 8
	_update_heaps()
	_update_pixies(delta)
	_feed_from_sack()
	_message_time -= delta
	if _message_time <= 0.0:
		_message.text = ""
	_cross.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_update_hud()

## Where the player is pointing: the crosshair, or the cursor if the mouse is not locked.
func aim_direction() -> Vector3:
	var camera: Camera3D = player.camera
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _cursor.x < 0:
		return -camera.global_basis.z
	return camera.project_ray_normal(_cursor)

# ---------- hands ----------

func pull() -> void:
	if _cooldown > 0.0:
		return
	if sack >= sack_capacity():
		say("Your arms are full. Go to a cauldron.", 1.0)
		return
	var camera: Camera3D = player.camera
	var target: int = giant.aimed(camera.global_position, aim_direction(), 5.5)
	if target < 0:
		return
	_cooldown = 0.16
	var taken: Array = giant.nearest(giant.positions[target], 5.0, mini(HAND_COUNT[mini(tool, 3)], sack_capacity() - sack))
	for i in taken:
		_fly(giant.positions[i], player.global_position + Vector3(0, 0.8, 0), 0.28)
		giant.remove(i)
	sack += taken.size()
	sfx.play("pull")

func gain(amount: int) -> void:
	magic += amount
	power += amount

func _feed_from_sack() -> void:
	if sack > 0 and _at_cauldron(player.global_position, 3.0):
		say("+%d magic" % sack)
		gain(sack)
		sack = 0
		sfx.play("cauldron")

func _at_cauldron(at: Vector3, within: float) -> bool:
	for c in Scenery.CAULDRONS:
		if Vector2(at.x - c.x, at.z - c.z).length() < within:
			return true
	return false

# ---------- rake ----------

func _ground(x: float, z: float) -> float:
	return maxf(giant.height(x, z), 0.0)

## Throw the rake head out, then drag it back to your feet.
func stroke() -> void:
	if _stroke >= 0.0:
		return
	_stroke = 0.0
	_stroke_dir = -player.global_basis.z
	sfx.play("rake")

func _head_at(distance: float) -> Vector3:
	var at := player.global_position + _stroke_dir * distance
	return Vector3(at.x, _ground(at.x, at.z), at.z)

func _update_stroke(delta: float) -> void:
	_rake.visible = raking()
	_rake_head.visible = raking()
	if not raking():
		_stroke = -1.0
		return
	var distance := 1.7
	var lift := 0.0
	if _stroke >= 0.0:
		var before := _stroke
		_stroke += delta / 0.75
		if _stroke < 0.3:        # reach out, head in the air
			var t := _stroke / 0.3
			distance = lerpf(1.7, rake_reach(), t)
			lift = sin(t * PI) * 1.1
		else:                    # pull back along the ground
			var t := clampf((_stroke - 0.3) / 0.7, 0.0, 1.0)
			distance = lerpf(rake_reach(), 1.9, t)
			var from_t := clampf((before - 0.3) / 0.7, 0.0, 1.0)
			_sweep(lerpf(rake_reach(), 1.9, from_t), distance)
		if _stroke >= 1.0:
			_stroke = -1.0
	else:
		_stroke_dir = -player.global_basis.z
		distance = 2.6
		lift = 0.7
	var head := _head_at(distance) + Vector3(0, 0.25 + lift, 0)
	var hands: Vector3 = player.camera.global_transform * Vector3(0.45, -0.6, -0.5)
	_rake_head.global_position = head
	var flat := Vector3(_stroke_dir.x, 0, _stroke_dir.z).normalized()
	_rake_head.rotation.y = atan2(-flat.x, -flat.z)
	_rake_head.scale.x = rake_width() / 1.3
	var along := head + Vector3(0, 0.1, 0) - hands
	_rake_handle.global_transform = Transform3D(
		Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)),
		hands + along * 0.5)

## Everything under the head between two distances is dragged along with it.
func _sweep(from: float, to: float) -> void:
	var pile := {}
	for heap in heaps:
		var offset: Vector3 = heap.at - player.global_position
		var along := offset.dot(_stroke_dir)
		var aside := absf(offset.cross(_stroke_dir).y)
		if along <= from + 1.2 and along >= to - 0.6 and aside < rake_width() + 0.8:
			pile = heap
			break
	var taken: Array = []
	var steps := int(ceilf(maxf(from - to, 0.1) / 0.6))
	for s in steps + 1:
		var centre := _head_at(lerpf(from, to, float(s) / steps))
		for i in giant.nearest(centre, rake_width(), 40):
			taken.append(i)
			_fly(giant.positions[i], centre + Vector3(0, 0.3, 0), 0.12)
			giant.remove(i)
	if pile.is_empty():
		if taken.is_empty():
			return
		pile = _new_heap()
	pile.count += taken.size()
	pile.at = _head_at(to - 0.1)
	_shape_heap(pile)

func _new_heap() -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = giant.tuft_mesh
	mm.instance_count = 140
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	add_child(node)
	var heap := {"at": Vector3.ZERO, "count": 0, "node": node}
	heaps.append(heap)
	return heap

## A heap is a mound of real tufts that grows as you add to it.
func _shape_heap(heap: Dictionary) -> void:
	var mm: MultiMesh = heap.node.multimesh
	var shown := mini(heap.count, mm.instance_count)
	mm.visible_instance_count = shown
	var radius := 0.25 + pow(heap.count, 1.0 / 3.0) * 0.13
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for n in shown:
		var angle := rng.randf() * TAU
		var out := sqrt(rng.randf())
		var up := rng.randf() * (1.0 - out * out)
		var at := Vector3(cos(angle) * out * radius, up * radius * 0.9, sin(angle) * out * radius)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)))
		mm.set_instance_transform(n, Transform3D(basis.scaled_local(Vector3.ONE * 0.45), at))
		mm.set_instance_color(n, Color(0.24, 0.40, 0.11) if n % 5 else Color(0.45, 0.28, 0.55))

func _update_heaps() -> void:
	for heap in heaps.duplicate():
		var at: Vector3 = heap.at
		at.y = _ground(at.x, at.z)
		heap.node.global_position = heap.node.global_position.lerp(at, 0.3) if heap.node.global_position != Vector3.ZERO else at
		if _at_cauldron(at, 3.0):
			say("The cauldron swallows the heap: +%d magic" % heap.count)
			gain(heap.count)
			sfx.play("cauldron", 0.8)
			heap.node.queue_free()
			heaps.erase(heap)

# ---------- pixies and the washer ----------

func _add_pixies(amount: int) -> void:
	for n in amount:
		var body: MeshInstance3D = scenery.part(scenery.ball(0.13), scenery._mat(Color("ffe27a"), 0.3, 3.0), player.global_position + Vector3(0, 2, 0), self)
		for side in [-1.0, 1.0]:
			var wing: MeshInstance3D = scenery.part(scenery.ball(0.14), scenery._mat(Color("bff3ff"), 0.2, 1.2), Vector3(side * 0.18, 0.08, 0), body)
			wing.scale = Vector3(1.0, 0.15, 0.6)
		pixies.append({"node": body, "target": -1, "work": 0.0})

func _update_pixies(delta: float) -> void:
	var speed := 16.0 if tool >= 7 else 9.0
	var patience := 0.5 if tool >= 7 else 1.1
	for n in pixies.size():
		var pixie: Dictionary = pixies[n]
		if pixie.target < 0 or not giant.here[pixie.target]:
			var near: Array = giant.nearest(player.global_position, 14.0, 60)
			pixie.target = near[randi() % near.size()] if not near.is_empty() else -1
		var time := Time.get_ticks_msec() * 0.003 + n
		var goal: Vector3 = giant.positions[pixie.target] + Vector3(0, 0.7, 0) if pixie.target >= 0 \
			else player.global_position + Vector3(cos(time) * 2.0, 2.6, sin(time) * 2.0)
		var node: Node3D = pixie.node
		node.global_position = node.global_position.move_toward(goal, speed * delta)
		node.position.y += sin(time * 4.0) * 0.01
		if pixie.target >= 0 and node.global_position.distance_to(goal) < 0.4:
			pixie.work += delta
			if pixie.work > patience:
				pixie.work = 0.0
				for i in giant.nearest(giant.positions[pixie.target], 2.0, 3):
					giant.remove(i)
					gain(1)
				pixie.target = -1

func wash() -> void:
	_spray.emitting = true
	if _cooldown > 0.0:
		return
	_cooldown = 0.09
	var camera: Camera3D = player.camera
	var target: int = giant.aimed(camera.global_position, aim_direction(), 16.0)
	# the water lands on the moss you point at, or on bare stone and splashes around
	var where: Vector3 = giant.positions[target] if target >= 0 \
		else giant.hit_point(camera.global_position, aim_direction(), 16.0)
	sfx.play("spray")
	for i in giant.nearest(where, 3.0, 16):
		var away: Vector3 = giant.positions[i] - camera.global_position
		_fly(giant.positions[i], giant.positions[i] + away.normalized() * 2.0 + Vector3(0, 2.0, 0), 0.4)
		giant.remove(i)
		gain(1)

## A tuft hops from one place to another and vanishes.
var _flying := 0
func _fly(from: Vector3, to: Vector3, seconds: float) -> void:
	if _flying > 40:
		return
	_flying += 1
	var bit := MeshInstance3D.new()
	bit.mesh = giant.tuft_mesh
	bit.position = from
	bit.scale = Vector3.ONE * 0.7
	add_child(bit)
	var tween := create_tween().set_parallel()
	tween.tween_property(bit, "position", to, seconds)
	tween.tween_property(bit, "scale", Vector3.ONE * 0.2, seconds)
	tween.chain().tween_callback(func():
		_flying -= 1
		bit.queue_free())

# ---------- the wizard and the turning ----------

func near_wizard() -> bool:
	return player.global_position.distance_to(wizard.global_position) < 4.5

## He walks by magic: whenever you are far off, he is waiting at the closest cauldron.
func _update_wizard() -> void:
	if not near_wizard():
		menu_open = false
	if player.global_position.distance_to(wizard.global_position) < 22.0 or turning >= 0:
		return
	var best: Vector3 = Scenery.CAULDRONS[0]
	for c in Scenery.CAULDRONS:
		if player.global_position.distance_to(c) < player.global_position.distance_to(best):
			best = c
	wizard.global_position = best + Vector3(2.4 if best.x <= 0 else -2.4, 0, 0.6)

## Bigger parts need more of the wizard's power.
func turn_cost(p: int) -> int:
	var all := 0
	for i in giant.positions.size():
		if giant.part_of[i] == p and giant.coat_of[i] == 0:
			all += 1
	return roundi(all * 0.45 / 10.0) * 10

func turnable() -> Array:
	return range(giant.parts.size()).filter(func(p): return giant.parts[p].turnable)

func clean_share(p: int) -> float:
	var count: Array = giant.side_count(p)
	return 1.0 - float(count[0]) / maxi(count[1], 1)

func ready_to_wake() -> bool:
	return turnable().all(func(p): return giant.parts[p].turned and clean_share(p) >= CLEAN_TO_TURN)

## Choice number `n` in the wizard's list.
func ask(n: int) -> void:
	if turning >= 0 or awake:
		return
	var list := turnable()
	if n == list.size() and ready_to_wake():
		_wake()
		return
	if n < 0 or n >= list.size():
		return
	var p: int = list[n]
	var part: Dictionary = giant.parts[p]
	if part.turned:
		say("Wizard: He has already turned that way.", 3.0)
	elif clean_share(p) < CLEAN_TO_TURN:
		say("Wizard: Clean more of it first. He cannot feel me through the curse.", 3.5)
	elif power < turn_cost(p):
		say("Wizard: I need %d more power. Bring me moss." % (turn_cost(p) - power), 3.0)
	else:
		power -= turn_cost(p)
		turning = p
		turn_time = 0.0
		menu_open = false
		say("Wizard: \"Old friend, hear me in your dream. Turn %s, with all your strength...\"" % part.name.to_lower(), TURN_SECONDS)
		_watch(p)
		sfx.play("cauldron", 0.5)

## Stand back where the whole part can be seen, keeping what was gathered.
func _watch(p: int) -> void:
	gain(sack)
	sack = 0
	for heap in heaps.duplicate():
		gain(heap.count)
		heap.node.queue_free()
		heaps.erase(heap)
	var part: Dictionary = giant.parts[p]
	var middle: Vector2 = (part.from + part.to) / 2.0
	var out := -1.0 if middle.x <= 0.0 else 1.0
	var reach: float = 24.0 + part.from.distance_to(part.to) * 0.35
	var spot := Vector3(middle.x + out * reach, 0.1, middle.y - 8.0)
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-(middle.x - spot.x), -(middle.y - spot.z))
	player.camera.rotation.x = 0.1
	wizard.global_position = spot - player.global_basis.z * 3.5 + player.global_basis.x * 2.0

func _update_turn(delta: float) -> void:
	if turning < 0:
		return
	turn_time += delta
	# he gathers himself, then rolls
	var f := clampf((turn_time - 1.5) / (TURN_SECONDS - 1.5), 0.0, 1.0)
	giant.roll(turning, smoothstep(0.0, 1.0, f))
	var shake := 0.06 if turn_time < TURN_SECONDS else 0.0
	player.camera.h_offset = randf_range(-shake, shake)
	player.camera.v_offset = randf_range(-shake, shake)
	if turn_time >= TURN_SECONDS:
		giant.finish_roll(turning)
		say("%s has turned. A fresh side to clean!" % giant.parts[turning].name, 4.0)
		turning = -1

func _build_eyes() -> void:
	for side in [-1.0, 1.0]:
		var eye: MeshInstance3D = scenery.part(scenery.ball(1.0), scenery._mat(Color("ffe08a"), 0.3, 2.5),
			Vector3(side * 5.0, giant.height(side * 5.0, 121.0) + 0.1, 121.0), self)
		eye.scale = Vector3(2.2, 0.35, 0.05)
		eye.visible = false
		_eyes.append(eye)

func _wake() -> void:
	awake = true
	menu_open = false
	say("He opens his eyes. The curse is broken, and the town has its guardian back!", 30.0)
	sfx.play("buy", 0.6)
	for eye in _eyes:
		eye.visible = true
		create_tween().tween_property(eye, "scale", Vector3(2.2, 0.5, 1.4), 3.0)
	player.global_position = Vector3(0, giant.height(0, 96) + 0.3, 96)
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	player.camera.rotation.x = -0.05

func _update_menu() -> void:
	_menu.visible = menu_open and turning < 0
	if not _menu.visible:
		return
	var lines := ["The wizard: which part shall he turn?", "Your power: %d    (a part must be %d%% clean)" % [power, CLEAN_TO_TURN * 100], ""]
	var list := turnable()
	for n in list.size():
		var p: int = list[n]
		var state := "turned" if giant.parts[p].turned else "%d power" % turn_cost(p)
		lines.append("[%d]  %s  -  %s  -  %d%% clean" % [n + 1, giant.parts[p].name, state, int(clean_share(p) * 100)])
	if ready_to_wake():
		lines.append("[%d]  WAKE HIM" % (list.size() + 1))
	_menu.text = "\n".join(lines)

# ---------- tools in view and HUD ----------

func _build_tools() -> void:
	add_child(_rake)
	add_child(_rake_head)
	var wood: StandardMaterial3D = scenery._mat(Color("8a5c36"))
	_rake_handle = scenery.part(scenery.cylinder(0.035, 0.035, 1.0, 8), wood, Vector3.ZERO, _rake)
	var bar := BoxMesh.new()
	bar.size = Vector3(2.6, 0.12, 0.14)
	scenery.part(bar, wood, Vector3.ZERO, _rake_head)
	for n in 11:
		scenery.part(scenery.cylinder(0.045, 0.012, 0.36, 6), scenery._mat(Color("b9b4ad"), 0.4), Vector3(-1.2 + n * 0.24, -0.22, 0), _rake_head)
	player.camera.add_child(_washer)
	var metal: StandardMaterial3D = scenery._mat(Color("c8a24a"), 0.3)
	var nozzle: MeshInstance3D = scenery.part(scenery.cylinder(0.05, 0.09, 0.9, 10), metal, Vector3(0.34, -0.32, -0.8), _washer)
	nozzle.rotation_degrees.x = -84
	scenery.part(scenery.ball(0.16), scenery._mat(Color("8fe8ff"), 0.2, 2.0), Vector3(0.34, -0.4, -0.4), _washer)
	_spray.position = Vector3(0.34, -0.28, -1.3)
	_spray.emitting = false
	_spray.amount = 120
	_spray.lifetime = 0.6
	_spray.local_coords = false
	_spray.mesh = scenery.ball(0.06)
	_spray.material_override = scenery._mat(Color("bfe9ff"), 0.2, 1.4)
	_spray.direction = Vector3(-0.03, 0.04, -1)
	_spray.spread = 8.0
	_spray.initial_velocity_min = 18.0
	_spray.initial_velocity_max = 24.0
	_washer.add_child(_spray)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for label: Label in [_stats, _next, _message, _menu]:
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(label)
	_stats.position = Vector2(20, 16)
	_stats.add_theme_font_size_override("font_size", 22)
	_next.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_next.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_next.offset_top = -92
	_next.offset_bottom = -30
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.offset_left = -200
	_bar.offset_right = 200
	_bar.offset_top = -24
	_bar.offset_bottom = -10
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_bar)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 120
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 26)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.add_theme_font_size_override("font_size", 22)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.07, 0.08, 0.16, 0.85)
	back.set_content_margin_all(18)
	back.set_corner_radius_all(12)
	_menu.add_theme_stylebox_override("normal", back)
	var cross := _cross
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -3
	cross.offset_top = -3
	cross.offset_right = 3
	cross.offset_bottom = 3
	layer.add_child(cross)

func _update_hud() -> void:
	var lines := ["%d magic" % magic, TOOLS[tool].name]
	if tool < 4:
		lines.append("Carrying %d/%d" % [sack, sack_capacity()])
	lines.append("Wizard's power %d" % power)
	if near_wizard() and not menu_open and turning < 0 and not awake:
		lines.append("Click to speak to the wizard")
	_update_menu()
	lines.append("Giant %.1f%% clean" % (giant.clean_fraction() * 100.0))
	_stats.text = "\n".join(lines)
	if tool + 1 < TOOLS.size():
		var next: Dictionary = TOOLS[tool + 1]
		_next.text = "[F] %s for %d magic\n%s" % [next.name, next.price, next.about]
		_bar.value = minf(100.0 * magic / next.price, 100.0)
	else:
		_next.text = "You have the best tool."
		_bar.value = 100.0
