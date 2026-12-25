extends PanelContainer
## Somebody's words, on parchment with their name on it.

const Look := preload("res://slice/look.gd")
const PACE := 60.0                # letters a second

var _name := Look.words("The wizard", 21, Look.title(), Color("2f4f9e"))
var _text := Look.words("", 23, Look.bold(), Look.PEN)
var _foot := Look.row(8)
var _next := Look.words("Go on", 17, Look.bold(), Look.PEN)
var _age := 0.0

func _init(wide := 660.0, asks := false) -> void:
	var back := Look.plate("parchment", 24)
	back.content_margin_left = 30
	back.content_margin_right = 30
	add_theme_stylebox_override("panel", back)
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_SHRINK_CENTER
	var rows := Look.column(6)
	add_child(rows)
	rows.add_child(_name)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = wide - 60.0
	rows.add_child(_text)
	_foot.alignment = BoxContainer.ALIGNMENT_END
	_foot.add_child(Look.key("E", 15))
	_foot.add_child(_next)
	_foot.visible = asks
	rows.add_child(_foot)
	visible = false

func called(name_: String, wizard: bool) -> void:
	_name.text = name_
	_name.add_theme_color_override("font_color", Color("2f4f9e") if wizard else Color("9a4a22"))

## His words without who says them, or the quotation marks.
static func bare(text: String) -> String:
	return text.trim_prefix("Wizard:").strip_edges().trim_prefix("\"").trim_suffix("\"")

func tell(text: String, last := true) -> void:
	_text.text = bare(text)
	_next.text = "Farewell" if last else "Go on"
	_age = 0.0
	_text.visible_characters = 0
	visible = true
	reset_size()

func words() -> String:
	return _text.text

func said() -> bool:
	return _text.visible_characters < 0

func finish() -> void:
	_text.visible_characters = -1

func _process(delta: float) -> void:
	if not visible or said():
		return
	_age += delta
	_text.visible_characters = int(_age * PACE)
	if _text.visible_characters >= _text.text.length():
		finish()
