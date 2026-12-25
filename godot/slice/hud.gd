extends Control
## What you see while you play. The middle stays clear, each place has one job,
## and what is no use to you now is not there:
##   top left       magic, and the bag you really carry with the moss heaping up in it;
##   top middle     the part you are on; what to do there shows for a while, and on H
##   top right      the map in its dial: the green ring is how much of him is
##                  clean, and the sun or moon on the rim is the time
##   bottom middle  your tools, with what E does here above them
##   bottom right   the next upgrade, once the first steps are over
## One dark board, three sizes of words and one size of tile, all from look.gd.
## Parchment is only for what people say and what you find.

const Look := preload("res://slice/look.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const EDGE := 16.0
const DIAL := 190.0
const TOLD := 9.0                 # what to do stays up for so many seconds
const HOLE := 0.779               # of the dial: the round window for the map
const GROOVE := 0.4375

## The bag you carry, as it is: moss wells up out of it as it fills.
## Each bag has a row of pictures from empty to full.
class Bag extends Control:
	const STEPS := 5
	var share := 0.0
	var file := "":
		set(value):
			if value != file:
				file = value
				_row = load("res://assets/icons/bags/%s.png" % value)
				queue_redraw()
	var _row: Texture2D
	var _last := 0.0
	var _step := 0
	var _before := 0
	var _fade := 1.0
	var _hop := 0.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	static func step_for(amount: float) -> int:
		if amount <= 0.01:
			return 0
		return STEPS - 1 if amount >= 0.995 else 1 + mini(int(amount * (STEPS - 2)), STEPS - 3)

	func _process(delta: float) -> void:
		if share > _last + 0.001:
			_hop = 1.0
		_last = share
		var step := step_for(share)
		if step != _step:
			_before = _step
			_step = step
			_fade = 0.0
		if _hop > 0.0 or _fade < 1.0:
			_hop = move_toward(_hop, 0.0, delta * 4.0)
			_fade = move_toward(_fade, 1.0, delta * 6.0)
			queue_redraw()

	func _draw() -> void:
		if _row == null:
			return
		var puff := sin(_hop * PI) * 0.05
		var big := Vector2(1.0 + puff, 1.0 - puff * 0.6) * minf(size.x, size.y)
		var box := Rect2((size.x - big.x) / 2.0, size.y - big.y, big.x, big.y)
		var side := float(_row.get_height())
		if _fade < 1.0:
			draw_texture_rect_region(_row, box, Rect2(_before * side, 0, side, side), Color(1, 1, 1, minf((1.0 - _fade) * 2.0, 1.0)))
		draw_texture_rect_region(_row, box, Rect2(_step * side, 0, side, side), Color(1, 1, 1, minf(_fade * 2.0, 1.0)))

## The cauldron, bubbling: more so when magic has just come in.
class Pot extends Control:
	var stir := 0.0
	var _time := 0.0
	var _all := 1.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		stir = move_toward(stir, 0.0, delta * 0.7)
		_time += delta * (0.45 + stir * 1.3)
		queue_redraw()

	func _draw() -> void:
		var picture := Look._trimmed("cauldron")
		var from := picture.get_size()
		var fit := from * minf(size.x / from.x, size.y / from.y)
		var at := Vector2((size.x - fit.x) / 2.0, size.y - fit.y)
		var brew := at + fit * Vector2(0.5, 0.20)
		draw_circle(brew, fit.x * (0.42 + stir * 0.14), Color(Look.MOSS, 0.07 + stir * 0.12), true, -1.0, true)
		draw_circle(brew, fit.x * 0.28, Color(Look.MOSS, 0.09 + stir * 0.14), true, -1.0, true)
		draw_texture_rect(picture, Rect2(at, fit), false)
		for n in 6:
			var f := fposmod(_time + n * 0.37, 1.0)
			var wander := sin(n * 2.4 + floorf(_time + n * 0.37) * 1.7)
			var spot := brew + Vector2(wander * fit.x * 0.24 + sin(f * 6.0 + n) * 2.0, -f * fit.y * (0.30 + stir * 0.2))
			var r := (1.6 + n % 3 * 1.1) * (1.0 + stir * 0.4) * sin(PI * minf(f * 1.25 + 0.1, 1.0))
			if r > 0.2:
				draw_circle(spot, r + 1.0, Color(0.05, 0.14, 0.02, 0.6 * (1.0 - f)), true, -1.0, true)
				draw_circle(spot, r, Color(Look.MOSS.lightened(0.15), 1.0 - f * 0.7), true, -1.0, true)

## The dial round the map.
class Dial extends Control:
	var share := 0.0
	var hour := 0.0
	var sunset := 0.68
	var _shown := 0.0
	var _ring := Look.art("dial")
	var _sun := Look.art("sun")
	var _moon := Look.art("moon")

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_shown = lerpf(_shown, share, 1.0 - exp(-delta * 5.0))
		queue_redraw()

	func _draw() -> void:
		draw_texture_rect(_ring, Rect2(Vector2.ZERO, size), false)
		var c := size / 2.0
		var r := size.x * GROOVE
		if _shown > 0.002:
			var to := -PI / 2.0 + TAU * _shown
			draw_arc(c, r, -PI / 2.0, to, 96, Look.MOSS.darkened(0.35), 7.0, true)
			draw_arc(c, r + 0.8, -PI / 2.0, to, 96, Look.MOSS, 4.0, true)
			draw_arc(c, r + 1.8, -PI / 2.0, to, 96, Color(1, 1, 1, 0.45), 1.3, true)
			var tip := c + Vector2.from_angle(to) * r
			draw_circle(tip, 7.0, Color(Look.MOSS, 0.35), true, -1.0, true)
			draw_circle(tip, 3.6, Color("f0ffd8"), true, -1.0, true)
		var day := hour < sunset
		var way := hour / sunset if day else (hour - sunset) / (1.0 - sunset)
		var at := c + Vector2.from_angle(PI + PI * way) * (r + 1.0)
		var big := Vector2(37, 37)
		draw_texture_rect(_sun if day else _moon, Rect2(at - big / 2.0, big), false)

var game: Node
var message := Look.words("", 24, Look.bold())
var _left := Look.column(8)
var _purse := PanelContainer.new()
var _pot := Pot.new()
var _magic := Look.words("0", Look.BIG, Look.heavy())
var _magic_row := Look.row(8)
var _unit := Look.words("magic", Look.SMALL, null, Look.QUIET)
var _bag := Bag.new()
var _bag_row := Look.row(12)
var _bag_text := Look.words("", Look.WORD, Look.bold())
var _bag_meter := Look.Meter.new(128, 9)
var _gain := Look.words("", 22, Look.heavy(), Look.MOSS)
var _gain_age := 9.0
var _gain_sum := 0
var _pocket := PanelContainer.new()       # what you carry for Bodkin
var _chips: Array = []                    # what is at work for a while: [chip, words, picture]
var _pocket_text := Look.words("", Look.SMALL)
var _task := PanelContainer.new()
var _area := Look.words("", Look.WORD, Look.title())
var _area_share := Look.words("", Look.WORD, Look.heavy(), Look.MOSS)
var _area_meter := Look.Meter.new(130, 9)
var _seek_tip := Look.row(7)
var _objective := Look.words("", Look.SMALL)
var _told := 0.0
var _was_full := false
var _middle: Control
var _watching := 0.0                     # 1 while he moves: the boards give way, only the words stay
var _map_side := Control.new()
var _map: Control
var _dial := Dial.new()
var _whole := Look.words("", Look.SMALL, Look.bold())
var _belt := Look.row(8)
var _slots: Array = []                    # {frame, icon}
var _tool_name := Look.words("", Look.WORD, Look.bold())
var _tools := Look.column(4)
var _goal := PanelContainer.new()
var _goal_plain := Look.plate("board", 10)
var _goal_ready := Look.plate("board_gold", 10)
var _goal_icon := Look.icon("sprint", 44)
var _goal_well: PanelContainer
var _goal_name := Look.words("", Look.WORD, Look.bold())
var _goal_price := Look.words("", Look.SMALL, Look.bold())
var _goal_meter := Look.Meter.new(110, 9)
var _goal_where := Look.words("", Look.SMALL)
var _prompt := PanelContainer.new()
var _prompt_key := Look.key("E", 18)
var _prompt_text := Look.words("", Look.WORD, Look.bold())
var _shown_magic := -1.0
var _last_magic := -1

func setup(owner_game: Node, map: Control) -> void:
	game = owner_game
	theme = Look.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_purse()
	_build_task()
	_build_map(map)
	_build_tools()
	_build_goal()
	_build_prompt()

func _corner(node: Control, preset: LayoutPreset) -> void:
	add_child(node)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(preset, PRESET_MODE_MINSIZE, int(EDGE))
	node.grow_horizontal = GROW_DIRECTION_BEGIN if node.anchor_left == 1.0 else GROW_DIRECTION_BOTH if node.anchor_left == 0.5 else GROW_DIRECTION_END
	node.grow_vertical = GROW_DIRECTION_BEGIN if node.anchor_top == 1.0 else GROW_DIRECTION_END

## A row on the first board: a picture, and beside it what it holds.
func _holds(row: HBoxContainer, picture: Control, what: Control) -> void:
	picture.custom_minimum_size = Vector2(52, 50)
	picture.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(picture)
	what.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(what)

func _build_purse() -> void:
	_left.mouse_filter = MOUSE_FILTER_IGNORE
	_corner(_left, PRESET_TOP_LEFT)
	var back := Look.plate("board", 9)
	back.content_margin_left = 14
	back.content_margin_right = 20
	_purse.add_theme_stylebox_override("panel", back)
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	_purse.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_left.add_child(_purse)
	var rows := Look.column(4)
	_purse.add_child(rows)
	var first := Look.row(12)
	_magic_row.add_child(_magic)
	_unit.size_flags_vertical = SIZE_SHRINK_CENTER
	_magic_row.add_child(_unit)
	_holds(first, _pot, _magic_row)
	rows.add_child(first)
	var words := Look.column(1)
	words.add_child(_bag_text)
	words.add_child(_bag_meter)
	_holds(_bag_row, _bag, words)
	rows.add_child(_bag_row)
	_left.add_child(game.tutorial)
	var pocket := Look.plate("board", 8)
	pocket.content_margin_left = 16
	pocket.content_margin_right = 16
	_pocket.add_theme_stylebox_override("panel", pocket)
	_pocket.mouse_filter = MOUSE_FILTER_IGNORE
	_pocket.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_pocket.add_child(_pocket_text)
	_left.add_child(_pocket)
	for picked: String in ["honeycake", "potion_rain"]:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", pocket)
		chip.mouse_filter = MOUSE_FILTER_IGNORE
		chip.size_flags_horizontal = SIZE_SHRINK_BEGIN
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		Look.show_icon(picture, picked)
		picture.custom_minimum_size = Vector2(26, 34)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(picture)
		var told := Look.words("", Look.SMALL)
		row.add_child(told)
		chip.add_child(row)
		_left.add_child(chip)
		_chips.append([chip, told, picture])
	Look.outline(_gain, 7)
	_gain.modulate.a = 0.0
	add_child(_gain)

func _build_task() -> void:
	var back := Look.plate("board", 9)
	back.content_margin_left = 20
	back.content_margin_right = 20
	_task.add_theme_stylebox_override("panel", back)
	var rows := Look.column(3)
	var top := Look.row(14)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(_area)
	top.add_child(_area_meter)
	top.add_child(_area_share)
	rows.add_child(top)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_objective)
	_seek_tip.add_child(Look.key("H"))
	_seek_tip.add_child(Look.words("show what is left", Look.SMALL, null, Look.QUIET))
	_seek_tip.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(_seek_tip)
	_task.add_child(rows)
	var middle := Look.column(12)
	_task.size_flags_horizontal = SIZE_SHRINK_CENTER
	_task.mouse_filter = MOUSE_FILTER_IGNORE
	middle.add_child(_task)
	# things said to you hang just under it
	Look.outline(message, 9)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(620, 0)
	middle.add_child(game.speech.near)
	middle.add_child(message)
	_corner(middle, PRESET_CENTER_TOP)
	_middle = middle

func _build_map(map: Control) -> void:
	_map = map
	_map_side.custom_minimum_size = Vector2(DIAL, DIAL + 22)
	var hole := DIAL * HOLE + 4.0
	var clip := Panel.new()          # a round window
	clip.add_theme_stylebox_override("panel", Look.box(Color.WHITE, int(hole / 2.0)))
	clip.clip_children = CLIP_CHILDREN_ONLY
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	clip.position = Vector2.ONE * (DIAL - hole) / 2.0
	clip.size = Vector2.ONE * hole
	_map_side.add_child(clip)
	clip.add_child(map)
	map.size = Vector2(200, 245)
	_dial.size = Vector2.ONE * DIAL
	_map_side.add_child(_dial)
	var tag := PanelContainer.new()
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	var back := Look.plate("button", 5)
	back.content_margin_left = 16
	back.content_margin_right = 12
	tag.add_theme_stylebox_override("panel", back)
	var row := Look.row(8)
	row.add_child(_whole)
	row.add_child(Look.key("M"))
	tag.add_child(row)
	_map_side.add_child(tag)
	tag.position = Vector2(DIAL / 2.0, DIAL - 20)
	tag.grow_horizontal = GROW_DIRECTION_BOTH
	_corner(_map_side, PRESET_TOP_RIGHT)

func _build_tools() -> void:
	for n in 5:
		var icon := Look.icon("gloves", 44)
		var frame := Look.tile(icon)
		_belt.add_child(frame)
		_slots.append({"frame": frame, "icon": icon})
	_belt.alignment = BoxContainer.ALIGNMENT_CENTER
	Look.outline(_tool_name, 7)
	_tool_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tools.add_child(_tool_name)
	_tools.add_child(_belt)
	_corner(_tools, PRESET_CENTER_BOTTOM)

func _build_goal() -> void:
	for back: StyleBox in [_goal_plain, _goal_ready]:
		back.content_margin_right = 20
	_goal_well = Look.tile(_goal_icon)
	var row := Look.row(12)
	row.add_child(_goal_well)
	var rows := Look.column(4)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(_goal_name)
	var foot := Look.row(8)
	foot.add_child(_goal_where)
	foot.add_child(_goal_meter)
	foot.add_child(_goal_price)
	rows.add_child(foot)
	row.add_child(rows)
	_goal.add_child(row)
	_goal.add_theme_stylebox_override("panel", _goal_plain)
	_corner(_goal, PRESET_BOTTOM_RIGHT)

func _build_prompt() -> void:
	var back := Look.plate("board", 9)
	back.content_margin_left = 18
	back.content_margin_right = 20
	_prompt.add_theme_stylebox_override("panel", back)
	var row := Look.row(10)
	row.add_child(_prompt_key)
	row.add_child(_prompt_text)
	_prompt.add_child(row)
	_corner(_prompt, PRESET_CENTER_BOTTOM)
	_prompt.offset_top -= 112
	_prompt.offset_bottom -= 112

## `key` is what to press, `text` what it does; nothing to do hides it.
func prompt(key: String, text: String) -> void:
	_prompt.visible = text != ""
	_prompt_key.visible = key != ""
	if _prompt_key.what != key:
		_prompt_key.what = key
	_prompt_text.text = text
	_prompt_text.add_theme_font_size_override("font_size", Look.WORD if text.length() < 60 else Look.SMALL)

func update(magic: int, goal: Dictionary, area: int, share: float, objective: String) -> void:
	_give_way()
	_show_purse(magic)
	_area.text = game.hand.full_name(area)
	_area_share.text = "%d%%" % int(share * 100.0)
	_area_meter.value = share
	if objective != _objective.text or game.seeking() or not game.workshop_seen:
		_told = TOLD
	_told -= get_process_delta_time()
	_objective.text = objective
	_objective.visible = _told > 0.0
	_seek_tip.visible = share > 0.6 and share < 1.0 and not game.seeking()      # only once it gets hard to find
	if game.mossy.working():                     # you have begun on a house: how it is coming on
		var there: float = game.mossy.share(game.mossy.last)
		_area.text = game.mossy.name_of(game.mossy.last)
		_area_share.text = "%d%%" % int(there * 100.0)
		_area_meter.value = there
		_objective.visible = false
		_seek_tip.visible = false
	_show_map()
	_show_tools()
	_show_goal(magic, goal)

func _give_way() -> void:
	var film: bool = game.turning >= 0
	_watching = move_toward(_watching, 1.0 if film else 0.0, minf(get_process_delta_time(), 0.05) * 2.0)
	for board: Control in [_left, _task, _map_side, _tools, _goal]:
		board.modulate.a = 1.0 - _watching
	_middle.offset_top = 500.0 if film else EDGE # his words go under the picture

func _show_purse(magic: int) -> void:
	# what just came in floats up beside the counter
	if _last_magic >= 0 and magic > _last_magic:
		_gain_sum = (_gain_sum if _gain_age < 0.8 else 0) + magic - _last_magic
		_gain.text = "+%s" % Look.number(_gain_sum)
		_gain_age = 0.0
		_pot.stir = 1.0
	_last_magic = magic
	_gain_age += get_process_delta_time()
	_gain.modulate.a = smoothstep(1.7, 0.9, _gain_age) * (1.0 - _watching)
	_gain.position = _left.position + Vector2(_purse.size.x + 12.0, 20.0 - _gain_age * 9.0)      # beside the board, never on it
	# the counter runs up to the new number
	_shown_magic = float(magic) if _shown_magic < 0.0 or magic < _shown_magic else move_toward(_shown_magic, magic, maxf((magic - _shown_magic) * 0.2, 1.0))
	_magic.text = Look.number(int(_shown_magic))
	_unit.visible = game.tutorial.active()            # until you know it by its cauldron
	_magic_row.pivot_offset = Vector2(0, _magic_row.size.y / 2.0)
	_magic_row.scale = Vector2.ONE * (1.0 + game._pop * 0.1)
	var endless: bool = game.owned.has("connection")      # moss turns to magic by itself: no bag
	_bag_row.visible = not endless
	if endless:
		return
	var full: bool = game.bag_room() < 1.0
	var holds := int(game.capacity())
	_bag.share = clampf(game.sack / holds, 0.0, 1.0)
	for up in Upgrades.COLLECTION:
		if up.has("capacity") and game.owned.has(up.id) and up.id != "compression":
			_bag.file = up.icon
	_bag_text.text = "Full" if full else "%s / %s" % [Look.number(int(game.sack)), Look.number(holds)]
	if full != _was_full:                        # telling it again would lay out the whole board again
		_was_full = full
		_bag_text.add_theme_color_override("font_color", Look.GOLD if full else Look.INK)
	_bag_meter.value = _bag.share
	_bag_meter.colour = Look.GOLD if full else Look.MOSS

func _show_map() -> void:
	var overall: float = game.hand.overall()
	_dial.share = overall
	_dial.hour = game.day.hour if game.Settings.value("nights") else game.day.AFTERNOON
	_dial.sunset = game.day.SUNSET
	_whole.text = "%d%%" % int(overall * 100.0)
	# you stay in the middle, as far as the map goes
	var room: Vector2 = _map.get_parent().size
	var at: Vector2 = room / 2.0 - _map.spot(game.player.global_position)
	_map.position = at.clamp(room - _map.size, Vector2.ZERO)

func _show_tools() -> void:
	var mine: Array = range(Upgrades.EQUIPMENT.size()).filter(func(n): return game.owned.has(Upgrades.EQUIPMENT[n].id))
	var here := maxi(mine.find(game.tool), 0)
	var first := clampi(here - 2, 0, maxi(mine.size() - 5, 0))      # the tools stay put; the light moves
	for n in 5:
		var k := first + n
		_slots[n].frame.visible = k < mine.size()
		if _slots[n].frame.visible:
			Look.show_icon(_slots[n].icon, Upgrades.find(Upgrades.EQUIPMENT[mine[k]].id).icon)
			Look.light(_slots[n].frame, k == here)
			_slots[n].icon.modulate.a = 1.0 if k == here else 0.75
	_tool_name.text = Upgrades.EQUIPMENT[game.tool].name

func _show_goal(magic: int, goal: Dictionary) -> void:
	if goal.is_empty():
		return
	var shut: String = game.still_to_clean(goal)      # everything else is yours: this waits for him
	var ready: bool = magic >= goal.price and shut == ""
	Look.show_icon(_goal_icon, goal.icon)
	_goal_name.text = goal.name
	_goal_where.visible = ready or shut != ""
	_goal_where.text = shut if shut != "" else "Buy it at Bodkin's"
	_goal_meter.visible = not ready and shut == ""
	_goal_meter.value = float(magic) / goal.price
	_goal_price.visible = not ready and shut == ""
	_goal_price.text = "%s left" % Look.number(goal.price - magic)
	if _goal.get_theme_stylebox("panel") != (_goal_ready if ready else _goal_plain):
		_goal.add_theme_stylebox_override("panel", _goal_ready if ready else _goal_plain)
		Look.light(_goal_well, ready)

## A menu is up (or the ending is playing): what still shows?
func clear_for(menu: bool, map_open: bool, ending: bool) -> void:
	visible = not menu
	for node: Control in [_task, _map_side, _tools, _goal, _purse, _gain]:
		node.visible = not ending and not map_open
	_task.visible = _task.visible and not game.tutorial.active()
	_goal.visible = _goal.visible and not game.tutorial.active() and not game.next_goal().is_empty()
	var lost: Array = game.surprise.carried.keys()
	_pocket.visible = not ending and not map_open and not lost.is_empty()
	if _pocket.visible:
		_pocket_text.text = "For Bodkin: %s" % (game.surprise.name_of(lost[0]) if lost.size() == 1 else "%d of Osric's things" % lost.size())
	var clear := not ending and not map_open
	_chips[0][0].visible = clear and game.raid.thanks > 0.0
	if _chips[0][0].visible:
		_chips[0][1].text = "+%d%% magic   %s" % [roundi((game.raid.SWEET - 1.0) * 100.0), Look.clock(game.raid.thanks)]
	_chips[1][0].visible = clear and game.owned.has("rain") and not game.tutorial.active()
	if _chips[1][0].visible:
		var s: Node = game.surprise
		_chips[1][1].text = "Rain   %s" % Look.clock(s.rain_left) if s.rain_left > 0.0 else "F   Make it rain" if s.rain_in <= 0.0 else "Filling   %s" % Look.clock(s.rain_in)
		_chips[1][2].modulate.a = 1.0 if s.rain_left > 0.0 or s.rain_in <= 0.0 else 0.45
	game.tutorial.visible = not ending and not map_open and game.tutorial.active()
	if ending or map_open or game.reading.on:      # one thing to read at a time
		_prompt.visible = false
