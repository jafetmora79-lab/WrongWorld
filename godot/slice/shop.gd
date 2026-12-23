extends Control
## The upgrade menu: four tracks, only the next few steps of each.

const Upgrades := preload("res://slice/upgrades.gd")
const GOLD := Color("c99b55")
const INK := Color("fff2d8")
const PREVIEW := 2                # how many locked upgrades to hint at

var game: Node
var category := 0
var buttons: Dictionary = {}      # id -> buy button, for what is on screen
var _rows := VBoxContainer.new()
var _title := Label.new()
var _tabs: Array[Button] = []

func setup(owner_game: Node) -> void:
	game = owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.02, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.17, 0.11, 0.08, 0.97), GOLD, 3, 16))
	middle.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size = Vector2(760, 0)
	panel.add_child(column)
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(bar)
	for c in Upgrades.CATEGORIES.size():
		var tab := _button("%d  %s" % [c + 1, Upgrades.CATEGORIES[c]])
		tab.toggle_mode = true
		tab.pressed.connect(show_category.bind(c))
		bar.add_child(tab)
		_tabs.append(tab)
	_rows.add_theme_constant_override("separation", 6)
	_rows.custom_minimum_size = Vector2(0, 420)
	column.add_child(_rows)
	var close := Label.new()
	close.text = "Tab or Esc to close"
	close.add_theme_color_override("font_color", Color(INK, 0.6))
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(close)

func open() -> void:
	visible = true
	show_category(category)

func show_category(c: int) -> void:
	category = c
	for i in _tabs.size():
		_tabs[i].button_pressed = i == c
	for node in _rows.get_children():
		_rows.remove_child(node)
		node.queue_free()
	buttons.clear()
	_title.text = "The wizard's workshop        %d magic" % game.magic
	var rows := Upgrades.list(c)
	var locked := 0
	var shown := 0
	var bought: Array = []
	for row in rows:
		var up := Upgrades.find(row.id)
		if up.get("land", 1) > game.guardian and not game.owned.has(row.id):
			continue  # sold only under the mountain
		if game.owned.has(row.id):
			if row.price > 0:
				bought.append(up)
			continue
		var open_: bool = game.unlocked(up)
		if not open_:
			locked += 1
			if locked > PREVIEW:
				continue
		if shown < 6:
			_rows.add_child(_row(up, open_))
			shown += 1
	# the newest thing you own in this track, so you can see where you are
	var owned_count := rows.filter(func(r): return game.owned.has(r.id)).size()
	var summary := Label.new()
	summary.add_theme_color_override("font_color", Color(INK, 0.75))
	summary.text = "Owned %d of %d" % [owned_count, rows.size()] + ("" if bought.is_empty() else "   latest: %s" % bought[-1].name)
	_rows.add_child(summary)

func _row(up: Dictionary, open_: bool) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box(Color(0.26, 0.17, 0.11, 0.9 if open_ else 0.45), Color(GOLD, 0.7 if open_ else 0.25), 1, 8))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	frame.add_child(line)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/%s.png" % up.icon)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(56, 56)
	icon.modulate = Color.WHITE if open_ else Color(0.35, 0.3, 0.28)
	line.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var name_ := Label.new()
	name_.text = "%s   (%d of %d)" % [up.name, up.index + 1, Upgrades.list(up.category).size()]
	name_.add_theme_color_override("font_color", INK if open_ else Color(INK, 0.55))
	name_.add_theme_font_size_override("font_size", 19)
	words.add_child(name_)
	var text := Label.new()
	text.text = up.text if open_ else "Needs %s" % ", ".join(up.needs.filter(func(n): return not game.owned.has(n)).map(func(n): return Upgrades.find(n).name))
	text.add_theme_color_override("font_color", Color(INK, 0.75 if open_ else 0.45))
	text.add_theme_font_size_override("font_size", 15)
	words.add_child(text)
	var buy := _button("%d magic" % up.price)
	buy.custom_minimum_size = Vector2(130, 0)
	buy.disabled = not open_ or game.magic < up.price
	buy.pressed.connect(func():
		game.buy(up.id)
		show_category.call_deferred(category))
	line.add_child(buy)
	buttons[up.id] = buy
	return frame

func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _box(Color(0.34, 0.22, 0.12), GOLD, 1, 7))
	b.add_theme_stylebox_override("hover", _box(Color(0.46, 0.3, 0.15), Color("ffd66b"), 2, 7))
	b.add_theme_stylebox_override("pressed", _box(Color(0.55, 0.38, 0.17), Color("ffd66b"), 2, 7))
	b.add_theme_stylebox_override("disabled", _box(Color(0.2, 0.15, 0.12), Color(GOLD, 0.25), 1, 7))
	return b

func _box(fill: Color, edge: Color, width: int, round_: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(round_)
	box.set_content_margin_all(8)
	return box
