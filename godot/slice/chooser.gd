extends Control
## "Which part shall I move?" The guardian as he lies now, in grey stone. What the
## wizard can move shows in its own colours, moss and all: point at it, or at its name.

const Look := preload("res://slice/look.gd")
const Rock := preload("res://slice/rock.gdshader")

var game: Node
var over := -1                    # the part you point at
var rows := {}                    # part -> its button
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _model := Node3D.new()
var _lit := {}                    # part -> its pieces
var _glow := StandardMaterial3D.new()
var _grey := StandardMaterial3D.new()
var _names := Look.column(5)
var _picture := TextureRect.new()
var _tag := Look.outline(Look.words("", 26, Look.title()), 8)
var _time := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	theme = Look.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("1d2824")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("b4c2dc")
	air.environment.ambient_light_energy = 0.7
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -150, 0)
	sun.light_color = Color("ffe3b8")
	sun.light_energy = 1.5
	_view.add_child(sun)
	_camera.fov = 38.0
	_camera.far = 900.0
	_view.add_child(_camera)
	_view.add_child(_model)
	_grey.albedo_color = Color("565d59")
	_grey.roughness = 1.0
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_tag)
	_tag.mouse_filter = MOUSE_FILTER_IGNORE
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Look.plate("panel", 30))
	var right := CenterContainer.new()           # keeps the board in the middle however tall it is
	right.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(right)
	right.set_anchors_preset(PRESET_RIGHT_WIDE)
	right.offset_left = -430
	right.offset_right = -14
	right.add_child(side)
	side.custom_minimum_size.x = 396
	var column := Look.column(12)
	side.add_child(column)
	column.add_child(Look.words("Which part shall he move?", 26, Look.title()))
	column.add_child(_names)
	var foot := Look.row(8)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(Look.key("E", 14))
	foot.add_child(Look.words("None, leave him be", 16, null, Look.QUIET))
	column.add_child(foot)

func open() -> void:
	_time = 0.0
	over = -1
	visible = true
	_build()
	_list()
	_view.size = Vector2i(get_viewport().get_visible_rect().size) if not OS.has_feature("web") else Vector2i(1280, 720)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.disable_3d = true            # the valley behind is not seen: do not draw it
	_process(0.0)

func close() -> void:
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().root.disable_3d = false
	for node in _model.get_children():
		node.queue_free()
	_lit.clear()

func _exit_tree() -> void:
	get_tree().root.disable_3d = false

## A copy of him as he lies at this moment, sharing his own shapes.
func _build() -> void:
	for node in _model.get_children():
		node.free()
	_lit.clear()
	var can: Array = game.movable()
	var whose := {}                              # his boulders belong to the limb they turn with
	for part: Dictionary in game.hand.parts.values():
		whose[part.node] = part.area_index
		if part.has("knuckle"):
			whose[part.knuckle] = part.area_index
	for mesh: MeshInstance3D in game.hand.find_children("*", "MeshInstance3D", true, false):
		var mat := mesh.material_override as ShaderMaterial
		if mat == null or not mesh.is_visible_in_tree() or not (mat.shader == Rock or mat.shader.resource_path.ends_with("shell.gdshader")):
			continue
		var a := -1
		var up: Node = mesh
		while up != game.hand and a < 0:
			a = whose.get(up, -1)
			up = up.get_parent()
		var free: bool = a in can
		if mat.shader != Rock and not free:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = mesh.mesh
		copy.material_override = mat if free else _grey
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = mesh.global_transform
		_model.add_child(copy)
		if free and mat.shader == Rock:
			_lit[a] = _lit.get(a, []) + [copy]

func _list() -> void:
	for node in _names.get_children():
		_names.remove_child(node)
		node.queue_free()
	rows.clear()
	var hand: Node3D = game.hand
	var can: Array = game.movable()
	for a in hand.AREAS.size():
		if not hand.can_turn(a):
			continue
		var free: bool = a in can
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size.y = 60
		b.disabled = not free
		for state: Array in [["normal", "board"], ["hover", "board_gold"], ["pressed", "board_gold"], ["disabled", "board"]]:
			b.add_theme_stylebox_override(state[0], Look.plate(state[1], 6, Color(1, 1, 1, 0.45) if state[0] == "disabled" else Color.WHITE))
		var line := Look.row(12)
		b.add_child(line)
		line.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
		line.offset_left = 14
		var number := Look.key(str(a + 1), 15)
		number.modulate.a = 1.0 if free else 0.4
		line.add_child(number)
		var words := Look.column(-7)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(Look.words(hand.AREAS[a].name, 19, Look.bold(), Look.INK if free else Look.QUIET))
		words.add_child(Look.words(what(a), 16, null, Look.MOSS if free else Look.QUIET))
		line.add_child(words)
		b.pressed.connect(take.bind(a))
		b.mouse_entered.connect(func() -> void: over = a if free else -1)
		rows[a] = b
		_names.add_child(b)

## One line for a part: what he would do with it, or why he cannot yet.
func what(a: int) -> String:
	var hand: Node3D = game.hand
	if game.can_move(a):
		var words: String = hand.turn_words(a)[0]
		if hand.AREAS[a].turns == "sit":
			return "Sit him up" if hand.settled_side(a) == 0 else "Lay him down"
		var to: String = hand.lies(a, 1 - hand.settled_side(a))
		return "Turn it %s" % to if to.contains("palm") or to.contains("face") else "Stretch it out" if words.contains("coax") else "Draw it in"
	if game.waiting_for(a) != "" and game.finished[a][hand.settled_side(a)]:
		var why: String = game.waiting_for(a).replace("me about", "about")
		if why.begins_with("wash off"):
			why = "scrub its signs clean first"
		return why.left(1).to_upper() + why.substr(1)
	return "%d%% clean. Finish this side first" % int(hand.clean_share(a, hand.settled_side(a)) * 100.0)

func take(a: int) -> void:
	if visible and _time > 0.3 and a >= 0 and game.can_move(a):
		game.chosen(a)

func key(code: int) -> void:
	if code in [KEY_E, KEY_ESCAPE, KEY_TAB] and _time > 0.3:
		game.chosen(-1)
	elif code in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		var free: Array = rows.keys().filter(func(a: int) -> bool: return not rows[a].disabled)
		if not free.is_empty():
			over = free[posmod(free.find(over) + (1 if code in [KEY_DOWN, KEY_S] else -1), free.size())] if over in free else free[0]
	elif code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		take(over)
	elif code >= KEY_1 and code <= KEY_9:
		take(code - KEY_1)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		over = _under(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		take(_under(event.position))

## The part under the pointer. His copy lies just where he does, so his own stone answers.
func _under(at: Vector2) -> int:
	var spot := at / size * Vector2(_view.size)
	var from := _camera.project_ray_origin(spot)
	var hit: Dictionary = game.ray(from, from + _camera.project_ray_normal(spot) * 420.0)
	if hit.is_empty():
		return -1
	var node: Node = hit.collider
	for part: Dictionary in game.hand.parts.values():
		if (part.node == node.get_parent() or part.get("knuckle") == node.get_parent()) and game.can_move(part.area_index):
			return part.area_index
	return -1

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	# from his feet, high up, like the map; a slow sway gives him depth
	var a := sin(_time * 0.45) * 0.16
	var middle := Vector3(0, 4, -13)
	var from := middle + Vector3(sin(a) * 132.0, 136.0, -cos(a) * 132.0)
	_camera.look_at_from_position(from, middle)
	_camera.h_offset = 30.0                      # the names take the right of the picture
	_glow.albedo_color = Color(1.0, 0.85, 0.4, 0.20 + 0.08 * sin(_time * 5.0))
	for n: int in _lit:
		for piece: MeshInstance3D in _lit[n]:
			piece.material_overlay = _glow if n == over else null
	for n: int in rows:
		rows[n].modulate = Color(1.18, 1.14, 1.0) if n == over else Color.WHITE
	_tag.visible = over >= 0
	if over >= 0:
		_tag.text = game.hand.AREAS[over].name
		var spot := _camera.unproject_position(game.hand.centre(over) + Vector3(0, 9, 0)) / Vector2(_view.size) * size
		_tag.reset_size()
		_tag.position = spot - Vector2(_tag.size.x * 0.5, _tag.size.y)
