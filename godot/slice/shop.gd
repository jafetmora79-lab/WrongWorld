extends Control
## The upgrades. At Bodkin's counter he shows you each thing (slice/counter.gd);
## anywhere else this is a quick list: four headings, each from the cheapest to the dearest.
## Three things a row can be: lit with a green button (you can buy it now), plain
## with how much more you need, or dark with what it needs first.

const Upgrades := preload("res://slice/upgrades.gd")
const Look := preload("res://slice/look.gd")
const Counter := preload("res://slice/counter.gd")
const ROW := 76.0
const TALL := 4.55                # rows on screen; the part row says there is more

var game: Node
var counter := Counter.new()      # speaking to him
var _list := Control.new()        # the quick list
var category := 0
var buttons: Dictionary = {}      # id -> buy button
var _live: Array = []             # the rows whose words follow your magic
var _rows := Look.column(8)
var _scroll := ScrollContainer.new()
var _magic := Look.words("0", 30, Look.heavy())
var _owned := Look.row(4)
var _count := Look.words("", 16, null, Look.QUIET)
var _tabs: Array = []             # {button, badge}
var _state := {}                  # what the list was drawn from

func setup(owner_game: Node) -> void:
	game = owner_game
	theme = Look.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	add_child(_list)
	_list.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(counter)
	counter.setup(game, self)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.06, 0.05, 0.6)
	_list.add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	_list.add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.plate("panel", 32))
	middle.add_child(panel)
	var column := Look.column(14)
	column.custom_minimum_size = Vector2(800, 0)
	panel.add_child(column)
	var head := Look.row(8)
	var title := Look.words("Bodkin's workshop", 32, Look.title())
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Look.Sign.new("magic", 28))
	head.add_child(_magic)
	column.add_child(head)
	_says.custom_minimum_size.y = 26
	column.add_child(_says)
	var bar := Look.row(8)
	column.add_child(bar)
	for c in Upgrades.CATEGORIES.size():
		bar.add_child(_tab(c))
	_scroll.custom_minimum_size = Vector2(0, ROW * TALL + 8.0 * floorf(TALL))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_right", 10)
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	inset.add_child(_rows)
	_scroll.add_child(inset)
	var foot := Look.row(10)
	foot.custom_minimum_size.y = 32
	_count.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(_count)
	_owned.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(_owned)
	foot.add_child(Look.key("Tab", 14))
	var close := Look.words("Close", 16, null, Look.QUIET)
	close.size_flags_vertical = SIZE_SHRINK_CENTER
	foot.add_child(close)
	column.add_child(foot)

var _says := Look.words("", 18, null, Look.QUIET)

func _tab(c: int) -> Button:
	var tab := Button.new()
	tab.focus_mode = FOCUS_NONE
	tab.toggle_mode = true
	tab.size_flags_horizontal = SIZE_EXPAND_FILL
	tab.custom_minimum_size.y = 46
	tab.add_theme_stylebox_override("normal", Look.plate("button", 6))
	tab.add_theme_stylebox_override("hover", Look.plate("button", 6, Color(1.35, 1.3, 1.2)))
	tab.add_theme_stylebox_override("pressed", Look.plate("button_on", 6))
	tab.add_theme_stylebox_override("hover_pressed", Look.plate("button_on", 6))
	tab.pressed.connect(show_category.bind(c))
	var row := Look.row(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab.add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.add_child(Look.key(str(c + 1), 14))
	var name_ := Look.words(Upgrades.CATEGORIES[c], 19, Look.bold())
	name_.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(name_)
	var badge := Look.words("", 15, Look.heavy(), Look.DARK)   # how many you can buy now
	var round_ := Look.box(Look.GOLD, 10)
	round_.content_margin_left = 8
	round_.content_margin_right = 8
	badge.add_theme_stylebox_override("normal", round_)
	badge.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(badge)
	_tabs.append({"button": tab, "badge": badge})
	return tab

## What the keeper has to say, under his name.
func speak(text: String) -> void:
	_says.text = text
	counter.speak(text)

func open(visit := false) -> void:
	visible = true
	_list.visible = not visit
	if visit:
		counter.open()
	else:
		show_category(category)

## `now`: no walking back to yourself, something else is taking the picture.
func close(now := false) -> void:
	visible = false
	counter.close(now)

func key(code: int) -> void:
	if counter.active:
		counter.key(code)
	elif code == KEY_TAB or code == KEY_ESCAPE:
		game.close_shop()
	elif code >= KEY_1 and code <= KEY_4:
		show_category(code - KEY_1)

## What is for sale here, cheapest first.
func _for_sale(c: int) -> Array:
	var out: Array = []
	for row in Upgrades.goods(c):
		if not game.owned.has(row.id) and row.get("land", 1) <= game.guardian:
			out.append(Upgrades.find(row.id))
	out.sort_custom(func(x, y): return x.price < y.price)
	return out

func _picture() -> Dictionary:
	var can: Array = []
	for c in 4:
		can.append(_for_sale(c).filter(func(up): return game.can_buy(up.id)).map(func(up): return up.id))
	return {"category": category, "can": can, "owned": game.owned.size()}

func show_category(c: int) -> void:
	var same: bool = c == category and not _state.is_empty()
	category = c
	_state = _picture()
	for i in 4:
		_tabs[i].button.set_pressed_no_signal(i == c)
		_tabs[i].badge.visible = not _state.can[i].is_empty()
		_tabs[i].badge.text = str(_state.can[i].size())
	for list: Control in [_rows, _owned]:
		for node in list.get_children():
			list.remove_child(node)
			node.queue_free()
	buttons.clear()
	_live.clear()
	for up in _for_sale(c):
		_rows.add_child(_row(up))
	if _rows.get_child_count() == 0:
		var done := Look.words("You own everything in this list.", 20, Look.bold(), Look.QUIET)
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.custom_minimum_size.y = ROW
		done.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_rows.add_child(done)
	if not same:
		_scroll.scroll_vertical = 0
	var have := Upgrades.goods(c).filter(func(r): return game.owned.has(r.id))
	_count.text = "Yours"
	for r in have:
		var up := Upgrades.find(r.id)
		var icon := Look.icon(up.icon, 28)
		icon.mouse_filter = MOUSE_FILTER_PASS
		icon.tooltip_text = "%s\n%s" % [up.name, up.text]
		_owned.add_child(icon)
	_follow()

## Helpers may go on earning while you read.
func _process(_delta: float) -> void:
	if not visible or not _list.visible:
		return
	_follow()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _picture() != _state:
		show_category(category)

func _follow() -> void:
	_magic.text = Look.number(game.magic)
	for row: Dictionary in _live:
		row.meter.value = float(game.magic) / row.price
		row.words.text = "%s more" % Look.number(maxi(row.price - game.magic, 0))

## Bring one upgrade into view.
func reveal(id: String) -> void:
	if buttons.has(id):
		_scroll.ensure_control_visible(buttons[id])

func _row(up: Dictionary) -> Control:
	var open_: bool = game.unlocked(up)
	var can: bool = game.can_buy(up.id)
	var frame := PanelContainer.new()
	var back := Look.plate("board_gold" if can else "board", 6, Color.WHITE if open_ else Color(0.8, 0.8, 0.8, 0.7))
	back.content_margin_left = 13
	back.content_margin_right = 16
	frame.add_theme_stylebox_override("panel", back)
	frame.custom_minimum_size = Vector2(0, ROW)
	frame.mouse_filter = MOUSE_FILTER_PASS
	var line := Look.row(14)
	frame.add_child(line)
	# the picture sits inside its own square, with room to spare
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", Look.plate("slot", 7))
	well.custom_minimum_size = Vector2(64, 64)
	well.size_flags_vertical = SIZE_SHRINK_CENTER
	well.mouse_filter = MOUSE_FILTER_IGNORE
	var icon := Look.icon(up.icon, 50)
	icon.modulate = Color.WHITE if can else Color(1, 1, 1, 0.7) if open_ else Color(0.52, 0.56, 0.54, 0.9)
	well.add_child(icon)
	line.add_child(well)
	var words := Look.column(0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(Look.words(up.name, 21, Look.bold(), Look.INK if open_ else Color(Look.INK, 0.5)))
	var about := Look.words(up.text, 17, null, Look.QUIET if open_ else Color(Look.INK, 0.42))
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(about)
	line.add_child(words)
	var side := Look.column(5)
	side.custom_minimum_size.x = 176
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(side)
	var buy := Button.new()
	buy.focus_mode = FOCUS_NONE
	buy.text = "Buy   %s" % Look.number(up.price) if can else Look.number(up.price)
	buy.disabled = not can
	buy.add_theme_font_override("font", Look.heavy())
	buy.add_theme_font_size_override("font_size", 20)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		buy.add_theme_color_override(state, Look.DARK)
	buy.add_theme_color_override("font_disabled_color", Color(Look.INK, 0.85 if open_ else 0.45))
	buy.add_theme_stylebox_override("normal", Look.box(Look.MOSS, 10, 6))
	buy.add_theme_stylebox_override("hover", Look.box(Look.MOSS.lightened(0.3), 10, 6))
	buy.add_theme_stylebox_override("pressed", Look.box(Look.MOSS.darkened(0.2), 10, 6))
	buy.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	buy.mouse_filter = MOUSE_FILTER_PASS
	buy.pressed.connect(func():
		game.buy(up.id)
		show_category.call_deferred(category))
	side.add_child(buy)
	buttons[up.id] = buy
	if can:
		buy.custom_minimum_size.y = 46
	elif open_:
		var meter := Look.Meter.new(176, 6)
		side.add_child(meter)
		var more := Look.words("", 15, null, Look.QUIET)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(more)
		side.add_theme_constant_override("separation", 1)
		_live.append({"meter": meter, "words": more, "price": up.price})
	else:
		var why := Look.row(6)
		why.alignment = BoxContainer.ALIGNMENT_CENTER
		why.add_child(Look.Sign.new("lock", 16))
		var first: Array = up.needs.filter(func(n): return not game.owned.has(n)).map(func(n): return Upgrades.find(n).name)
		about.text = "Needs %s" % (", ".join(first) if first.size() < 3 else ", ".join(first.slice(0, -1)) + " and " + first[-1])
		why.add_child(Look.words("Locked", 15, null, Color(Look.INK, 0.5)))
		side.add_child(why)
		side.add_theme_constant_override("separation", 0)
	return frame
