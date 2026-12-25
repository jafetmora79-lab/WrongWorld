extends RefCounted
## How everything on screen looks: fonts, colours, and the few shapes it is made of.

const Controls := preload("res://slice/controls.gd")
const INK := Color("f7f0dd")                 # words
const QUIET := Color(0.97, 0.94, 0.87, 0.76) # lesser words
const DARK := Color("15211d")                # cards: the green-black of deep moss
const MOSS := Color("93e25c")                # magic, clean, yes
const GOLD := Color("ffcf5a")                # you can have this now
const RUNE := Color("7fd8ea")                # power for the wizard
const RED := Color("e8604c")
const PEN := Color("3b2413")                 # words on parchment
const FAINT := Color("7a5a38")               # lesser words on parchment
const LEAF := Color("4f8a1f")                # clean, on parchment

## The three sizes of words on the play screen, and the one size of tile. Nothing is smaller than SMALL.
const BIG := 32
const WORD := 20
const SMALL := 17
const LEAST := 16                            # in the menus
const TILE := 64.0

static var _fonts := {}
static var _icons := {}

static func _font(file: String) -> Font:
	if not _fonts.has(file):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/%s-normal.woff2" % file)
		f.opentype_features = {"lnum": 1}    # numbers that stand in line
		_fonts[file] = f
	return _fonts[file]

static func body() -> Font: return _font("nunito-latin-600")
static func bold() -> Font: return _font("nunito-latin-700")
static func heavy() -> Font: return _font("nunito-latin-900")
static func title() -> Font: return _font("fredoka-latin-600")

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body()
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	t.set_font("bold_font", "RichTextLabel", bold())
	t.set_font("normal_font", "RichTextLabel", body())
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("panel", "TooltipPanel", card(8, 0.96, 8))
	t.set_color("font_color", "TooltipLabel", INK)
	var grip := box(Color(INK, 0.28), 4)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grip)
	var rail := box(Color(0, 0, 0, 0.25), 4)
	rail.content_margin_left = 4
	rail.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", rail)
	return t

## Round what a controller stands on.
static func chosen() -> StyleBoxFlat:
	var b := box(Color(0, 0, 0, 0), 14)
	b.border_color = Color("ffe08a")
	b.set_border_width_all(4)
	b.set_expand_margin_all(4)
	return b

static func box(fill: Color, round_: int, margin := 0.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(round_)
	b.corner_detail = 8
	b.set_content_margin_all(margin)
	return b

static func art(file: String) -> Texture2D:
	return load("res://assets/hud/%s.png" % file)

## A drawn board that stretches between its corners. See assets/make_hud.py.
const EDGES := {"panel": 46.0, "board": 24.0, "board_gold": 24.0, "button": 22.0, "button_on": 22.0, "button_go": 22.0, "parchment": 30.0, "slot": 0.0, "slot_on": 0.0}

static func plate(file: String, margin := 14.0, tint := Color.WHITE) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture = art(file)
	b.set_texture_margin_all(EDGES[file])
	b.set_content_margin_all(margin)
	b.modulate_color = tint
	return b

static func picture(file: String, wide: float, tall: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = art(file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(wide, tall)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## A wooden button.
static func button(text: String, size := 24, wide := 300.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, size * 2.2)
	b.add_theme_font_override("font", title())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color("fff3c4"))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.4))
	b.add_theme_color_override("font_outline_color", Color(0.09, 0.05, 0.02, 0.85))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", plate("button", 10))
	b.add_theme_stylebox_override("hover", plate("button_on", 10))
	b.add_theme_stylebox_override("pressed", plate("button_on", 10, Color(0.85, 0.8, 0.75)))
	b.add_theme_stylebox_override("disabled", plate("button", 10, Color(1, 1, 1, 0.6)))
	b.add_theme_stylebox_override("focus", chosen())
	return b

## The green button that spends magic.
static func buying(b: Button, size: int, empty: StyleBox) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", heavy())
	b.add_theme_font_size_override("font_size", size)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, DARK)
	b.add_theme_stylebox_override("normal", plate("button_go", 8))
	b.add_theme_stylebox_override("hover", plate("button_go", 8, Color(1.12, 1.12, 1.12)))
	b.add_theme_stylebox_override("pressed", plate("button_go", 8, Color(0.85, 0.85, 0.85)))
	b.add_theme_stylebox_override("disabled", empty)

## A tile with a picture in it: tools, upgrades, whatever there is one of.
static func tile(picture_: TextureRect, on := false) -> PanelContainer:
	var t := PanelContainer.new()
	t.custom_minimum_size = Vector2(TILE, TILE)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(picture_)
	light(t, on)
	return t

static func light(t: PanelContainer, on: bool) -> void:
	var now := "slot_on" if on else "slot"
	if t.get_meta("art", "") != now:
		t.set_meta("art", now)
		t.add_theme_stylebox_override("panel", plate(now, 10))

## The dark card everything sits on.
static func card(round_ := 14, alpha := 0.78, margin := 12.0) -> StyleBoxFlat:
	var b := box(Color(DARK, alpha), round_, margin)
	b.shadow_color = Color(0, 0, 0, 0.22)
	b.shadow_size = 6
	b.shadow_offset = Vector2(0, 2)
	return b

static func words(text: String, size: int, font: Font = null, colour := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else body())
	l.add_theme_font_size_override("font_size", maxi(size, LEAST))
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## For words with no card behind them.
static func outline(l: Label, size := 7) -> Label:
	l.add_theme_color_override("font_outline_color", Color(DARK, 0.85))
	l.add_theme_constant_override("outline_size", size)
	return l

## A key you can press, drawn as a key.
## The top of a key. It says what does that now: another key, or a controller's button.
class Cap extends Label:
	var what := "":
		set(v):
			what = v
			_show()
	var _seen := -1
	func _show() -> void:
		_seen = Controls.redrawn
		text = Controls.cap(what)
		var back := get_theme_stylebox("normal") as StyleBoxFlat
		if back != null:
			back.bg_color = Controls.tint(text) if Controls.pad else INK
	func _process(_delta: float) -> void:
		if _seen != Controls.redrawn:
			_show()

static func key(text: String, size := 16) -> Cap:
	var l := Cap.new()
	l.add_theme_font_override("font", heavy())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", DARK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := box(INK, 6)
	cap.border_color = Color("b9ad8f")
	cap.border_width_bottom = 3
	cap.content_margin_left = 8
	cap.content_margin_right = 8
	cap.content_margin_top = 0
	cap.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", cap)
	l.what = text
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func icon(file: String, size: float) -> TextureRect:
	var i := TextureRect.new()
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2(size, size)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_icon(i, file)
	return i

## The pictures have uneven empty edges; cut to what is drawn, they sit in the middle.
static func _trimmed(file: String) -> Texture2D:
	if not _icons.has(file):
		var whole: Texture2D = load("res://assets/icons/%s.png" % file)
		var cut := AtlasTexture.new()
		cut.atlas = whole
		cut.region = Rect2(whole.get_image().get_used_rect())
		_icons[file] = cut
	return _icons[file]

static func show_icon(i: TextureRect, file: String) -> void:
	if file != "" and i.get_meta("file", "") != file:
		i.texture = _trimmed(file)
		i.set_meta("file", file)

static func row(gap := 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func column(gap := 4) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## 95 seconds -> 1:35
static func clock(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]

## 12345 -> 12,345
static func number(n: int) -> String:
	var text := str(absi(n))
	var out := ""
	while text.length() > 3:
		out = "," + text.right(3) + out
		text = text.left(-3)
	return ("-" if n < 0 else "") + text + out

class Drawn extends Control:
	func pill(colour: Color, round_: int, where: Rect2) -> void:
		var b := StyleBoxFlat.new()
		b.bg_color = colour
		b.set_corner_radius_all(round_)
		draw_style_box(b, where)

## A bar that fills smoothly.
class Meter extends Drawn:
	var value := 0.0:
		set(v):
			value = clampf(v, 0.0, 1.0)
			if not is_inside_tree():
				_shown = value
	var colour := MOSS
	var track := Color(0, 0, 0, 0.5)
	var _shown := 0.0
	var _drawn := {}

	func _init(wide := 100.0, tall := 8.0, fill := MOSS) -> void:
		custom_minimum_size = Vector2(wide, tall)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		colour = fill

	func _process(delta: float) -> void:
		_shown = lerpf(_shown, value, 1.0 - exp(-delta * 12.0))
		var now := {"v": snappedf(_shown, 0.002), "c": colour}
		if now != _drawn:
			_drawn = now
			queue_redraw()

	func _draw() -> void:
		var round_ := int(size.y / 2.0)
		pill(track, round_, Rect2(Vector2.ZERO, size))
		if _shown > 0.004:
			var full := Rect2(1, 1, maxf(size.x * _shown, size.y) - 2, size.y - 2)
			pill(colour.darkened(0.25), round_, full)
			pill(colour, round_, Rect2(full.position, Vector2(full.size.x, full.size.y * 0.72)))
			pill(Color(1, 1, 1, 0.32), round_, Rect2(full.position + Vector2(3, 1), Vector2(maxf(full.size.x - 6, 1), full.size.y * 0.26)))

## Small drawn signs: "magic" a four-pointed spark, "power" a crystal, "lock", "tick".
class Sign extends Drawn:
	var kind := ""

	func _init(what: String, big := 20.0) -> void:
		kind = what
		custom_minimum_size = Vector2(big, big)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		match kind:
			"magic":
				draw_circle(c, r * 0.62, Color(MOSS, 0.22), true, -1.0, true)
				_spark(c, r, MOSS)
				_spark(c, r * 0.5, Color("f0ffd8"))
			"power":
				var left := PackedVector2Array([c + Vector2(0, -r), c + Vector2(-r * 0.62, -r * 0.25), c + Vector2(0, r)])
				var right := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.62, -r * 0.25), c + Vector2(0, r)])
				draw_colored_polygon(left, Color("c8f4ff"))
				draw_colored_polygon(right, RUNE.darkened(0.15))
			"lock":
				draw_arc(c + Vector2(0, -r * 0.15), r * 0.42, PI, TAU, 16, QUIET, r * 0.2, true)
				pill(QUIET, 3, Rect2(c.x - r * 0.62, c.y - r * 0.12, r * 1.24, r * 0.95))
			"tick":
				draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, 0), c + Vector2(-r * 0.12, r * 0.5), c + Vector2(r * 0.65, -r * 0.5)]), MOSS, r * 0.3, true)

	func _spark(c: Vector2, r: float, colour: Color) -> void:
		var points := PackedVector2Array()
		for n in 32:
			var a := n / 32.0 * TAU
			var near := absf(fposmod(a + PI / 4.0, PI / 2.0) - PI / 4.0) / (PI / 4.0)  # 0 on a point, 1 between
			points.append(c + Vector2.from_angle(a) * r * lerpf(0.26, 1.0, pow(1.0 - near, 2.2)))
		draw_colored_polygon(points, colour)
