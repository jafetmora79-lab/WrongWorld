extends CanvasLayer
## Something found or given: a small card slides up at the foot of the screen, with the
## thing itself turning in the light in a round window that stands out of the card, a few
## words, and what it brings you. It stays until you close it; you stand still meanwhile.

const Look := preload("res://slice/look.gd")
const AFTER := 0.35               # so the click that picked it up does not close it
const ROUND := 214.0              # the window
const WORDS := 372.0

var game: Node
var on := false
var _age := 0.0
var _shut := 1.0                  # since it closed: that click is spent
var _then := Callable()
var _root := Control.new()
var _shade := TextureRect.new()
var _panel := PanelContainer.new()
var _kind := Look.words("", 17, Look.heavy(), Color("a8641c"))
var _title := Look.words("", 28, Look.title(), Look.PEN)
var _text := Look.words("", 18, Look.bold(), Look.PEN)
var _foot := Look.words("", 16, Look.bold(), Look.FAINT)
var _gains := Look.row(8)
var _key_text := Look.words("Close", 17, Look.bold(), Look.PEN)
var _rays := Rays.new()
var _well := Well.new()
var _view := SubViewport.new()
var _stand := Node3D.new()

## Light standing out behind the round window.
class Rays extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		for n in 14:
			var a := n * TAU / 14.0
			var wide := 0.13 if n % 2 == 0 else 0.07
			var far := r * (1.0 if n % 2 == 0 else 0.86)
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - wide) * far, c + Vector2.from_angle(a + wide) * far]),
				PackedColorArray([Color(1.0, 0.86, 0.42, 0.95), Color(1.0, 0.86, 0.42, 0.0), Color(1.0, 0.86, 0.42, 0.0)]))

## The window's frame: turned wood with a brass ring, and warm light inside.
class Well extends Control:
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 5), r, Color(0.08, 0.04, 0.02, 0.35), true, -1.0, true)
		draw_circle(c, r, Color("4a2a17"), true, -1.0, true)
		draw_circle(c, r - 3.0, Color("7d4c2a"), true, -1.0, true)
		draw_circle(c, r - 10.0, Color("4a2a17"), true, -1.0, true)
		draw_circle(c, r - 12.0, Color("e6b54f"), true, -1.0, true)
		draw_circle(c, r - 16.0, Color("96652a"), true, -1.0, true)
		var inner := r - 18.0
		for n in 24:                             # light from the middle
			var t := n / 23.0
			draw_circle(c, inner * (1.0 - t * 0.96), Color("c98f4a").lerp(Color("fff1c6"), sqrt(t)), true, -1.0, n == 0)
		draw_arc(c, r - 6.0, PI * 1.05, PI * 1.75, 40, Color(1, 0.86, 0.62, 0.35), 3.0, true)
		for n in 4:
			var at := c + Vector2.from_angle(n * TAU / 4.0 + PI / 4.0) * (r - 6.5)
			draw_circle(at, 4.6, Color("5a3a18"), true, -1.0, true)
			draw_circle(at - Vector2(0.4, 0.6), 3.6, Color("f0c869"), true, -1.0, true)

## The air the thing turns in: a sky of its own, for brass and glaze to shine with.
static func air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cdd6ea")
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("fff3dc")
	sky.sky_horizon_color = Color("8f7a64")
	sky.ground_horizon_color = Color("6a4a30")
	sky.ground_bottom_color = Color("2c1c12")
	sky.sky_curve = 0.25
	e.sky = Sky.new()
	e.sky.sky_material = sky
	e.sky.radiance_size = Sky.RADIANCE_SIZE_64
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	return e

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 4
	visible = false
	_root.theme = Look.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := GradientTexture2D.new()          # only the foot of the picture goes darker
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(0.04, 0.03, 0.02, 0.0), Color(0.04, 0.03, 0.02, 0.62)])
	fade.fill_from = Vector2(0, 0)
	fade.fill_to = Vector2(0, 1)
	_shade.texture = fade
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_shade.offset_top = -380.0
	_rays.size = Vector2.ONE * ROUND * 1.75
	_rays.pivot_offset = _rays.size / 2.0
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_rays)
	var back := Look.plate("parchment", 18)
	back.content_margin_left = ROUND * 0.5 + 24.0
	back.content_margin_right = 26
	_panel.add_theme_stylebox_override("panel", back)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_panel)
	_well.size = Vector2.ONE * ROUND
	_well.pivot_offset = _well.size / 2.0
	_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_well)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(520, 520)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = air()
	_view.add_child(world)
	for one: Array in [[Vector3(-0.8, 0.7, 0), Color("ffe6bd"), 1.35], [Vector3(-0.3, -2.4, 0), Color("a8c8ff"), 0.7]]:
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
	var picture := TextureRect.new()             # a little bigger than its window: it stands out of it
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_well.add_child(picture)
	picture.size = Vector2.ONE * ROUND * 1.06
	picture.position = (_well.size - picture.size) / 2.0
	var words := Look.column(3)
	words.custom_minimum_size = Vector2(WORDS, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(words)
	for l: Label in [_kind, _title, _text, _foot]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WORDS
		words.add_child(l)
	_title.add_theme_constant_override("line_spacing", -4)
	var low := Look.row(8)
	words.add_child(low)
	low.add_child(_gains)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(gap)
	low.add_child(Look.key("E", 15))
	low.add_child(_key_text)

## `kind` is the small line above the name; `gains` what it brings: [sign (see Look.Sign) or "", words].
func open(node: Node3D, title: String, text: String, foot := "", button := "Close", kind := "You found", gains: Array = [], then := Callable()) -> void:
	for old in _stand.get_children():
		old.queue_free()
	var pivot := Node3D.new()                    # it turns about its own middle, and just fills the window
	var box: AABB = game.Rack.Wares.bounds(node)
	node.position -= box.get_center()
	pivot.add_child(node)
	var wide := maxf(box.size.x, box.size.z)
	if box.size.y < wide * 0.24:                  # flat things are held up to be seen
		pivot.rotation.x = 0.85
	pivot.scale = Vector3.ONE * 1.12 / maxf(lerpf(box.size.length(), maxf(wide, box.size.y), 0.35), 0.01)
	_stand.add_child(pivot)
	_kind.text = kind
	_kind.visible = kind != ""
	_title.text = title
	_text.text = game.Controls.tell(text)
	_foot.text = foot
	_foot.visible = foot != ""
	for old in _gains.get_children():
		_gains.remove_child(old)
		old.queue_free()
	for one: Array in gains:
		var chip := PanelContainer.new()
		var back := Look.box(Color("3b2616"), 13)
		back.content_margin_left = 9
		back.content_margin_right = 12
		back.content_margin_top = 2
		back.content_margin_bottom = 3
		chip.add_theme_stylebox_override("panel", back)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := Look.row(6)
		chip.add_child(line)
		if one[0] != "":
			line.add_child(Look.Sign.new(one[0], 18.0))
		line.add_child(Look.words(game.Controls.tell(one[1]), 16, Look.heavy(), Look.INK))
		_gains.add_child(chip)
	_key_text.text = button
	_then = then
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
	if _then.is_valid():
		var next := _then
		_then = Callable()
		next.call()

## Open, or closed by the very click that is still held down.
func busy() -> bool:
	return on or _shut < 0.25

func _process(delta: float) -> void:
	_shut += delta
	if not on:
		return
	_age += delta
	var t := 1.0 - pow(1.0 - clampf(_age / 0.32, 0.0, 1.0), 3.0)
	var room := _root.size
	_panel.reset_size()
	var whole := ROUND * 0.5 + _panel.size.x
	var middle := Vector2((room.x - whole) / 2.0 + ROUND * 0.5, room.y - 30.0 - maxf(_panel.size.y, ROUND) / 2.0 + (1.0 - t) * 46.0)
	_panel.position = middle - Vector2(0, _panel.size.y / 2.0)
	_well.position = middle - _well.size / 2.0
	_rays.position = middle - _rays.size / 2.0
	var pop: float = game.Stands.pop(clampf(_age / 0.42, 0.0, 1.0))
	_well.scale = Vector2.ONE * pop
	_rays.scale = Vector2.ONE * pop * (1.0 + 0.03 * sin(_age * 2.2))
	_rays.rotation = _age * 0.22
	_rays.modulate.a = t * 0.85
	_shade.modulate.a = t
	_panel.modulate.a = t
	_stand.rotation.y = -0.5 + _age * 0.8
