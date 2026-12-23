extends Control
## What you see while you play. The middle stays clear; each corner has one job:
##   top left      what you are carrying        top right     where you are
##   top middle    what to do now               bottom left   the tool in your hands
##   bottom right  the next upgrade             above the bottom edge: what E does here

const Look := preload("res://slice/look.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const EDGE := 20.0

var game: Node
var message := Look.words("", 24, Look.bold())
var _magic := Look.words("0", 38, Look.heavy())
var _magic_row := Look.row(8)
var _power := Look.words("0", 19, Look.bold(), Look.RUNE)
var _bag := PanelContainer.new()
var _bag_icon := Look.icon("pouch", 38)
var _bag_text := Look.words("", 18, Look.bold())
var _bag_meter := Look.Meter.new(150, 9)
var _task := PanelContainer.new()
var _area := Look.words("", 21, Look.title())
var _area_share := Look.words("", 19, Look.heavy(), Look.MOSS)
var _area_meter := Look.Meter.new(330, 8)
var _objective := Look.words("", 18)
var _map_side := Look.column(6)
var _whole := Look.words("", 18, Look.bold())
var _whole_meter := Look.Meter.new(100, 7)
var _tool := PanelContainer.new()
var _tool_icon := Look.icon("gloves", 42)
var _tool_name := Look.words("", 19, Look.bold())
var _tool_hint := Look.words("Scroll to change", 15, null, Look.QUIET)
var _goal := PanelContainer.new()
var _goal_plain := Look.card()
var _goal_ready := Look.card()
var _goal_icon := Look.icon("sprint", 50)
var _goal_name := Look.words("", 19, Look.bold())
var _goal_price := Look.words("", 16, Look.bold())
var _goal_meter := Look.Meter.new(210, 8)
var _goal_where := Look.words("", 15, null, Look.QUIET)
var _goal_key := Look.key("Tab", 14)
var _prompt := PanelContainer.new()
var _prompt_key := Look.key("E", 20)
var _prompt_text := Look.words("", 20, Look.bold())
var _shown_magic := -1.0

func setup(owner_game: Node, map: Control) -> void:
	game = owner_game
	theme = Look.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_purse()
	_build_task()
	_build_map(map)
	_build_tool()
	_build_goal()
	_build_prompt()

func _corner(node: Control, preset: LayoutPreset) -> void:
	add_child(node)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(preset, PRESET_MODE_MINSIZE, int(EDGE))
	node.grow_horizontal = GROW_DIRECTION_BEGIN if node.anchor_left == 1.0 else GROW_DIRECTION_BOTH if node.anchor_left == 0.5 else GROW_DIRECTION_END
	node.grow_vertical = GROW_DIRECTION_BEGIN if node.anchor_top == 1.0 else GROW_DIRECTION_END

func _build_purse() -> void:
	var side := Look.column(8)
	var purse := PanelContainer.new()
	purse.mouse_filter = MOUSE_FILTER_IGNORE
	purse.add_theme_stylebox_override("panel", Look.card(14, 0.78, 12))
	purse.size_flags_horizontal = SIZE_SHRINK_BEGIN
	purse.custom_minimum_size.x = 232
	var rows := Look.column(0)
	_magic_row.add_child(Look.Sign.new("magic", 32))
	_magic_row.add_child(_magic)
	var unit := Look.words("magic", 17, null, Look.QUIET)
	unit.size_flags_vertical = SIZE_SHRINK_CENTER
	_magic_row.add_child(unit)
	rows.add_child(_magic_row)
	var power := Look.row(8)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 7)
	inset.add_child(Look.Sign.new("power", 18))
	power.add_child(inset)
	power.add_child(_power)
	power.add_child(Look.words("power for the wizard", 16, null, Look.QUIET))
	rows.add_child(power)
	purse.add_child(rows)
	side.add_child(purse)
	_bag.mouse_filter = MOUSE_FILTER_IGNORE
	_bag.add_theme_stylebox_override("panel", Look.card(14, 0.78, 10))
	_bag.size_flags_horizontal = SIZE_FILL
	var bag := Look.row(10)
	bag.add_child(_bag_icon)
	var words := Look.column(3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(_bag_text)
	words.add_child(_bag_meter)
	bag.add_child(words)
	_bag.add_child(bag)
	side.add_child(_bag)
	_corner(side, PRESET_TOP_LEFT)

func _build_task() -> void:
	_task.add_theme_stylebox_override("panel", Look.card(14, 0.78, 12))
	var rows := Look.column(5)
	var top := Look.row(10)
	_area.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_area)
	top.add_child(_area_share)
	rows.add_child(top)
	rows.add_child(_area_meter)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_objective)
	_task.add_child(rows)
	var middle := Look.column(14)
	_task.size_flags_horizontal = SIZE_SHRINK_CENTER
	_task.mouse_filter = MOUSE_FILTER_IGNORE
	middle.add_child(_task)
	middle.add_child(game.tutorial)
	# things said to you hang just under it
	Look.outline(message, 8)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(620, 0)
	middle.add_child(message)
	_corner(middle, PRESET_CENTER_TOP)

func _build_map(map: Control) -> void:
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(172, 211)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	var clip := Panel.new()          # rounds the corners of the picture
	clip.add_theme_stylebox_override("panel", Look.box(Color.WHITE, 14))
	clip.clip_children = CLIP_CHILDREN_ONLY
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(clip)
	clip.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip.add_child(map)
	map.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var edge := Panel.new()
	var line := Look.box(Color.WHITE, 14)
	line.draw_center = false
	line.border_color = Color(Look.DARK, 0.92)
	line.set_border_width_all(4)
	edge.add_theme_stylebox_override("panel", line)
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_map_side.add_child(frame)
	var whole := PanelContainer.new()
	whole.mouse_filter = MOUSE_FILTER_IGNORE
	whole.add_theme_stylebox_override("panel", Look.card(12, 0.78, 8))
	var row := Look.row(8)
	var rows := Look.column(3)
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_whole_meter.size_flags_horizontal = SIZE_FILL
	rows.add_child(_whole)
	rows.add_child(_whole_meter)
	row.add_child(rows)
	row.add_child(Look.key("M", 14))
	whole.add_child(row)
	_map_side.add_child(whole)
	_corner(_map_side, PRESET_TOP_RIGHT)

func _build_tool() -> void:
	_tool.add_theme_stylebox_override("panel", Look.card(14, 0.78, 10))
	var row := Look.row(10)
	row.add_child(_tool_icon)
	var rows := Look.column(-2)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(_tool_name)
	rows.add_child(_tool_hint)
	row.add_child(rows)
	_tool.add_child(row)
	_corner(_tool, PRESET_BOTTOM_LEFT)

func _build_goal() -> void:
	_goal_ready.border_color = Look.GOLD
	_goal_ready.set_border_width_all(2)
	var row := Look.row(12)
	row.add_child(_goal_icon)
	var rows := Look.column(3)
	var top := Look.row(10)
	_goal_name.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_goal_name)
	top.add_child(_goal_price)
	rows.add_child(top)
	rows.add_child(_goal_meter)
	var foot := Look.row(6)
	foot.add_child(_goal_key)
	foot.add_child(_goal_where)
	rows.add_child(foot)
	row.add_child(rows)
	_goal.add_child(row)
	_goal.add_theme_stylebox_override("panel", _goal_plain)
	_corner(_goal, PRESET_BOTTOM_RIGHT)

func _build_prompt() -> void:
	_prompt.add_theme_stylebox_override("panel", Look.card(12, 0.86, 10))
	var row := Look.row(10)
	row.add_child(_prompt_key)
	row.add_child(_prompt_text)
	_prompt.add_child(row)
	_corner(_prompt, PRESET_CENTER_BOTTOM)
	_prompt.offset_top -= 110
	_prompt.offset_bottom -= 110

## `key` is what to press, `text` what it does; nothing to do hides it.
func prompt(key: String, text: String) -> void:
	_prompt.visible = text != ""
	_prompt_key.visible = key != ""
	_prompt_key.text = key
	_prompt_text.text = text
	_prompt_text.add_theme_font_size_override("font_size", 20 if text.length() < 60 else 16)

func update(magic: int, power: int, goal: Dictionary, area: int, share: float, objective: String) -> void:
	# the counter runs up to the new number
	_shown_magic = float(magic) if _shown_magic < 0.0 or magic < _shown_magic else move_toward(_shown_magic, magic, maxf((magic - _shown_magic) * 0.2, 1.0))
	_magic.text = Look.number(int(_shown_magic))
	_power.text = Look.number(power)
	_magic_row.pivot_offset = Vector2(16, _magic_row.size.y / 2.0)
	_magic_row.scale = Vector2.ONE * (1.0 + game._pop * 0.1)
	_bag.visible = not game.owned.has("connection")
	var full: bool = game.bag_room() < 1.0
	var holds := int(game.capacity())
	_bag_text.text = "%s / %s%s" % [Look.number(holds if full else int(game.sack)), Look.number(holds), "   Full" if full else ""]
	_bag_text.add_theme_color_override("font_color", Look.GOLD if full else Look.INK)
	_bag_meter.value = game.sack / holds
	_bag_meter.colour = Look.GOLD if full else Look.MOSS
	for up in Upgrades.COLLECTION:
		if up.has("capacity") and game.owned.has(up.id):
			Look.show_icon(_bag_icon, up.icon)
	_area.text = game.hand.AREAS[area].name
	_area_share.text = "%d%%" % int(share * 100.0)
	_area_meter.value = share
	_objective.text = objective
	var overall: float = game.hand.overall()
	_whole.text = "Restored  %d%%" % int(overall * 100.0)
	_whole_meter.value = overall
	var held: Dictionary = Upgrades.find(Upgrades.EQUIPMENT[game.tool].id)
	if not game.cleaning.sign_here.is_empty():
		held = {"icon": "sponge", "name": "Moon sponge"}
	Look.show_icon(_tool_icon, held.icon)
	_tool_name.text = held.name
	_tool_hint.visible = Upgrades.EQUIPMENT.filter(func(t): return game.owned.has(t.id)).size() > 1
	if goal.is_empty():
		_goal_name.text = "You own everything"
		_goal_price.text = ""
		_goal_meter.value = 1.0
		_goal_where.text = ""
		_goal_key.visible = false
		return
	var ready: bool = magic >= goal.price
	Look.show_icon(_goal_icon, goal.icon)
	_goal_name.text = goal.name
	_goal_price.text = "%s / %s" % [Look.number(mini(magic, goal.price)), Look.number(goal.price)]
	_goal_price.add_theme_color_override("font_color", Look.GOLD if ready else Look.QUIET)
	_goal_meter.value = float(magic) / goal.price
	_goal_meter.colour = Look.GOLD if ready else Look.MOSS
	_goal_key.visible = game.workshop_seen
	if ready:
		_goal_where.text = "Buy it now" if game.workshop_seen else "Buy it at the workshop"
	else:
		_goal_where.text = "All upgrades" if game.workshop_seen else "Next upgrade"
	if _goal.get_theme_stylebox("panel") != (_goal_ready if ready else _goal_plain):
		_goal.add_theme_stylebox_override("panel", _goal_ready if ready else _goal_plain)

## A menu is up (or the ending is playing): what still shows?
func clear_for(menu: bool, map_open: bool, ending: bool) -> void:
	visible = not menu
	for node: Control in [_task, _map_side, _tool, _goal, _bag.get_parent()]:
		node.visible = not ending and not map_open
	_task.visible = _task.visible and not game.tutorial.active()
	game.tutorial.visible = not ending and not map_open and game.tutorial.active()
	if ending or map_open:
		_prompt.visible = false
