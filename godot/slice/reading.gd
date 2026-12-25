extends CanvasLayer
## A window for one thing worth looking at: it turns slowly in the light, with a few
## words beside it, and stays until you close it. You stand still meanwhile.

const Look := preload("res://slice/look.gd")
const AFTER := 0.35               # so the click that picked it up does not close it

var game: Node
var on := false
var _age := 0.0
var _shut := 1.0                  # since it closed: that click is spent
var _dim := ColorRect.new()
var _panel := PanelContainer.new()
var _title := Look.words("", 34, Look.title())
var _text := Look.words("", 21)
var _foot := Look.words("", 18, Look.bold(), Look.GOLD)
var _key_text := Look.words("Close", 18, Look.bold())
var _view := SubViewport.new()
var _stand := Node3D.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 4
	visible = false
	_dim.color = Color(0.03, 0.04, 0.03, 0.55)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var middle := CenterContainer.new()
	middle.theme = Look.theme()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_theme_stylebox_override("panel", Look.plate("panel", 34))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_panel)
	var row := Look.row(30)
	_panel.add_child(row)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(680, 680)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0, 0, 0, 0)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("c6d2ea")
	air.environment.ambient_light_energy = 0.75
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(air)
	for one: Array in [[Vector3(-0.8, 0.7, 0), Color("ffe6bd"), 1.7], [Vector3(-0.3, -2.4, 0), Color("a8c8ff"), 0.8]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation = one[0]
		lamp.light_color = one[1]
		lamp.light_energy = one[2]
		_view.add_child(lamp)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 0.55, 2.35)
	camera.rotation.x = -0.23
	_view.add_child(camera)
	_view.add_child(_stand)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", Look.box(Color(1.0, 0.95, 0.8, 0.10), 26))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(well)
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(340, 340)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(picture)
	var words := Look.column(14)
	words.custom_minimum_size = Vector2(440, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	for l: Label in [_title, _text, _foot]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(l)
	var close_ := PanelContainer.new()
	close_.add_theme_stylebox_override("panel", Look.plate("button_on", 14))
	close_.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := Look.row(9)
	line.add_child(Look.key("E", 17))
	line.add_child(_key_text)
	var end := Control.new()
	end.custom_minimum_size.x = 6
	line.add_child(end)
	close_.add_child(line)
	words.add_child(close_)

func open(node: Node3D, title: String, text: String, foot := "", button := "Close") -> void:
	for old in _stand.get_children():
		old.queue_free()
	var pivot := Node3D.new()                    # it turns about its own middle, and just fills the window
	var box: AABB = game.Rack.Wares.bounds(node)
	node.position -= box.get_center()
	pivot.add_child(node)
	pivot.scale = Vector3.ONE * 1.25 / maxf(box.size.length(), 0.01)
	_stand.add_child(pivot)
	_title.text = title
	_text.text = text
	_foot.text = foot
	_foot.visible = foot != ""
	_key_text.text = button
	on = true
	visible = true
	_age = 0.0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	game.player.frozen = true
	_process(0.0)

func key(code: int) -> void:
	if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		close()

func close(now := false) -> void:
	if not on or _age < AFTER and not now:
		return
	on = false
	_shut = 0.0
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	game.player.frozen = false
	game._clicked = false
	game.sfx.play("plop", 1.3, -6.0)

## Open, or closed by the very click that is still held down.
func busy() -> bool:
	return on or _shut < 0.25

func _process(delta: float) -> void:
	_shut += delta
	if not on:
		return
	_age += delta
	var t := smoothstep(0.0, 0.25, _age)
	_dim.modulate.a = t
	_panel.modulate.a = t
	_stand.rotation.y = _age * 0.9
	_stand.scale = Vector3.ONE * lerpf(0.75, 1.0, 1.0 - pow(1.0 - clampf(_age / 0.4, 0.0, 1.0), 3.0))
