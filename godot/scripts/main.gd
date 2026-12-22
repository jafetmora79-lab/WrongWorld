extends Node3D
## Milestone 1: does pulling and raking moss feel good?

const Mound := preload("res://scripts/mound.gd")
const Player := preload("res://scripts/player.gd")
const Sfx := preload("res://scripts/sfx.gd")

const PER_CLICK := [1, 3, 6, 12]
const GRIP_PRICES := [15, 80, 300]
const HOLD_PRICE := 120
const RAKE_PRICES := [200, 500]
const CAULDRON_AT := Vector3(0, 0, 17)

var mound: Node3D
var player: CharacterBody3D
var sfx: Node

var magic := 0
var sack := 0
var sack_upgrades := 0
var grip := 0
var can_hold := false
var rake_level := 0
var raking := false
var heap_size := 0

var _cooldown := 0.0
var _clicked := false
var _tried_capture := false  # some browsers refuse to lock the mouse
var _message_time := 0.0
var _heap := MeshInstance3D.new()
var _rake_model := Node3D.new()
var _stats := Label.new()
var _shop := Label.new()
var _message := Label.new()

func _ready() -> void:
	_build_world()
	mound = Mound.new()
	add_child(mound)
	sfx = Sfx.new()
	add_child(sfx)
	player = Player.new()
	player.position = Vector3(3.5, 0.1, 23)
	add_child(player)
	_build_heap_and_rake()
	_build_hud()
	say("Click to start. Pull the moss and carry it to the cauldron.", 6.0)

func sack_capacity() -> int:
	return 30 + sack_upgrades * 60

func say(text: String, seconds := 2.5) -> void:
	_message.text = text
	_message_time = seconds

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
			KEY_Q: raking = not raking and rake_level > 0
			KEY_1: buy(0)
			KEY_2: buy(1)
			KEY_3: buy(2)
			KEY_4: buy(3)
			KEY_R: get_tree().reload_current_scene()

func _process(delta: float) -> void:
	_cooldown -= delta
	var held := Input.is_physical_key_pressed(KEY_E) \
		or (_tried_capture and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if raking:
		if held or _clicked:
			rake()
	elif _clicked or (held and can_hold):
		pull()
	_clicked = false
	_update_heap(held)
	_feed_cauldron()
	_rake_model.visible = raking
	_rake_model.position.z = -0.1 * absf(sin(Time.get_ticks_msec() * 0.012)) if raking and held else 0.0
	_message_time -= delta
	if _message_time <= 0.0:
		_message.text = ""
	_update_hud()

func pull() -> void:
	if _cooldown > 0.0:
		return
	if sack >= sack_capacity():
		say("Your sack is full. Go to the cauldron.", 1.0)
		return
	var camera: Camera3D = player.camera
	var target: int = mound.aimed(camera.global_position, -camera.global_basis.z)
	if target < 0:
		return
	_cooldown = 0.14
	var taken: Array = mound.nearest(mound.positions[target], 4.0, mini(PER_CLICK[grip], sack_capacity() - sack))
	for i in taken:
		_fly_away(mound.positions[i])
		mound.remove(i)
	sack += taken.size()
	sfx.play("pull", 1.0 + grip * 0.05)

func rake() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.08
	var wide := rake_level > 1
	var room := (600 if wide else 200) - heap_size
	var front := player.global_position - player.global_basis.z * 2.4
	var taken: Array = mound.nearest(front, 3.4 if wide else 2.2, mini(14 if wide else 6, room))
	for i in taken:
		mound.remove(i)
	heap_size += taken.size()
	if not taken.is_empty():
		sfx.play("rake")
	if room <= 0:
		say("The heap is as big as you can drag. To the cauldron!", 1.0)

func buy(item: int) -> void:
	var price := _price(item)
	if price < 0:
		return
	if magic < price:
		say("You need %d magic." % price, 1.5)
		return
	magic -= price
	match item:
		0: grip += 1
		1: can_hold = true
		2:
			rake_level += 1
			raking = true
		3: sack_upgrades += 1
	sfx.play("buy")

func _price(item: int) -> int:
	match item:
		0: return GRIP_PRICES[grip] if grip < GRIP_PRICES.size() else -1
		1: return -1 if can_hold else HOLD_PRICE
		2: return RAKE_PRICES[rake_level] if rake_level < RAKE_PRICES.size() else -1
		3: return 30 + sack_upgrades * 40
	return -1

func _update_heap(held: bool) -> void:
	_heap.visible = heap_size > 0
	if heap_size == 0:
		return
	var r := 0.3 + pow(heap_size, 1.0 / 3.0) * 0.15
	_heap.scale = Vector3(r, r * 0.7, r)
	# The heap only moves while you keep raking.
	if raking and held:
		var goal := player.global_position - player.global_basis.z * (2.2 + r)
		goal.y = maxf(Mound.height(goal.x, goal.z), 0.0) + r * 0.3
		_heap.position = _heap.position.lerp(goal, 0.25) if _heap.position != Vector3.ZERO else goal

func _feed_cauldron() -> void:
	if heap_size > 0 and Vector2(_heap.position.x - CAULDRON_AT.x, _heap.position.z - CAULDRON_AT.z).length() < 3.5:
		say("The cauldron swallows the heap: +%d magic" % heap_size)
		magic += heap_size
		heap_size = 0
		_heap.position = Vector3.ZERO
		sfx.play("cauldron", 0.8)
	if sack > 0 and player.global_position.distance_to(CAULDRON_AT) < 3.6:
		say("+%d magic" % sack)
		magic += sack
		sack = 0
		sfx.play("cauldron")

## A tuft hops from the mound into your sack.
func _fly_away(from: Vector3) -> void:
	var bit := MeshInstance3D.new()
	bit.mesh = mound.tuft_mesh
	bit.position = from
	bit.scale = Vector3.ONE * 0.6
	add_child(bit)
	var to := player.global_position + Vector3(0, 0.7, 0)
	var tween := create_tween().set_parallel()
	tween.tween_property(bit, "position", to, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(bit, "scale", Vector3.ONE * 0.15, 0.28)
	tween.chain().tween_callback(bit.queue_free)

func _material(colour: Color, glow := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _part(mesh: Mesh, colour: Color, at: Vector3, parent: Node3D, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(colour, glow)
	node.position = at
	parent.add_child(node)
	return node

func _cylinder(top: float, bottom: float, height: float, sides := 12) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return mesh

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9aabc0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cdd6ee")
	env.ambient_light_energy = 0.4
	env.fog_enabled = true
	env.fog_light_color = Color("9aabc0")
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color("ffd9a8")
	sun.shadow_enabled = true
	sun.light_energy = 0.75
	add_child(sun)

	var ground := StaticBody3D.new()
	add_child(ground)
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	_part(plane, Color("66764f"), Vector3.ZERO, ground)
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(floor_shape)

	var cauldron := StaticBody3D.new()
	cauldron.position = CAULDRON_AT
	add_child(cauldron)
	_part(_cylinder(1.4, 0.9, 1.6), Color("2b2a33"), Vector3(0, 0.8, 0), cauldron)
	_part(_cylinder(1.25, 1.25, 0.08), Color("b98cff"), Vector3(0, 1.62, 0), cauldron, true)
	var body := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.4
	shape.height = 1.6
	body.shape = shape
	body.position.y = 0.8
	cauldron.add_child(body)

func _build_heap_and_rake() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 9
	ball.rings = 5
	_heap.mesh = ball
	_heap.material_override = _material(Color("59743a"))
	_heap.visible = false
	add_child(_heap)
	player.camera.add_child(_rake_model)
	var handle := _part(_cylinder(0.025, 0.025, 1.3, 6), Color("6b4a30"), Vector3(0.35, -0.45, -0.9), _rake_model)
	handle.rotation_degrees.x = -68
	var bar := BoxMesh.new()
	bar.size = Vector3(0.6, 0.05, 0.06)
	_part(bar, Color("6b4a30"), Vector3(0.35, -0.21, -1.5), _rake_model)
	for i in 6:
		_part(_cylinder(0.012, 0.004, 0.16, 5), Color("c9b9a0"), Vector3(0.09 + i * 0.104, -0.29, -1.5), _rake_model)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for label: Label in [_stats, _shop, _message]:
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(label)
	_stats.position = Vector2(20, 16)
	_stats.add_theme_font_size_override("font_size", 22)
	_shop.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_shop.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_shop.position.x = 20
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 150
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 26)
	var cross := ColorRect.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -3
	cross.offset_top = -3
	cross.offset_right = 3
	cross.offset_bottom = 3
	layer.add_child(cross)

func _update_hud() -> void:
	var lines := ["%d magic" % magic, "Sack %d/%d" % [sack, sack_capacity()], "%d%% clean" % int(mound.clean_fraction() * 100)]
	if rake_level > 0:
		lines.append(("Rake" if raking else "Hands") + " (Q)" + (" · heap %d" % heap_size if heap_size > 0 else ""))
	_stats.text = "\n".join(lines)
	var names := [
		"Grip: %d per click" % PER_CLICK[mini(grip + 1, 3)], "Hold to pull",
		"Rake" if rake_level == 0 else "Wide rake", "Sack +60"]
	var shop := []
	for i in 4:
		var price := _price(i)
		shop.append("[%d] %s  %s" % [i + 1, names[i], "owned" if price < 0 else "%d magic" % price])
	shop.append("[R] regrow and restart")
	_shop.text = "\n".join(shop)
