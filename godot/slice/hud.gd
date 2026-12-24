extends Control
## What you see while you play: things a mossy workshop would make, wood, bronze,
## glass and parchment. The middle stays clear, and each place has one job:
##   top left       the cauldron holds your magic; under it the bag you really
##                  carry, with the moss heaping up in it
##   top middle     a note with what to do now
##   top right      the map in its dial: the green ring is how much of him is
##                  clean, and the sun or moon on the rim is the time
##   bottom middle  your tools, with what E does here above them
##   bottom right   the next upgrade

const Look := preload("res://slice/look.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const EDGE := 16.0
const DIAL := 212.0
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
var message := Look.words("", 25, Look.bold())
var _bag := Bag.new()
var _bag_card := PanelContainer.new()
var _bag_text := Look.words("", 23, Look.heavy())
var _bag_meter := Look.Meter.new(132, 11)
var _pot := Pot.new()
var _magic := Look.words("0", 40, Look.heavy())
var _magic_row := Look.row(8)
var _power := Look.words("0", 20, Look.heavy(), Look.RUNE)
var _gain := Look.words("", 22, Look.heavy(), Look.MOSS)
var _gain_age := 9.0
var _gain_sum := 0
var _task := PanelContainer.new()
var _area := Look.words("", 24, Look.title(), Look.PEN)
var _area_share := Look.words("", 21, Look.heavy(), Look.LEAF)
var _area_meter := Look.Meter.new(340, 11, Color("6fae2c"))
var _seek_tip := Look.row(7)
var _objective := Look.words("", 19, Look.bold(), Look.FAINT)
var _map_side := Control.new()
var _map: Control
var _dial := Dial.new()
var _whole := Look.words("", 18, Look.heavy())
var _belt := Look.row(4)
var _slots: Array = []            # {frame, icon}
var _tool_name := Look.words("", 20, Look.bold())
var _tools := Look.column(0)
var _goal := PanelContainer.new()
var _goal_plain := Look.plate("board", 13)
var _goal_ready := Look.plate("board_gold", 13)
var _goal_well := PanelContainer.new()
var _goal_icon := Look.icon("sprint", 66)
var _goal_name := Look.words("", 21, Look.title())
var _goal_price := Look.words("", 17, Look.heavy())
var _goal_meter := Look.Meter.new(212, 11)
var _goal_where := Look.words("", 16, null, Look.QUIET)
var _goal_key := Look.key("Tab", 14)
var _prompt := PanelContainer.new()
var _prompt_key := Look.key("E", 20)
var _prompt_text := Look.words("", 21, Look.bold())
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

var _purse := Control.new()
var _board := PanelContainer.new()        # magic and power
var _left := Look.column(8)       # under it: the first steps, and what you carry for Bodkin
var _pocket := PanelContainer.new()
var _pocket_text := Look.words("", 15, Look.bold())

## A board with a picture standing in front of its left end, larger than it is.
func _stand(card: PanelContainer, picture: Control, at: Vector2, big: Vector2, wide: float, tall: float) -> void:
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var back := Look.plate("board", 8)
	back.content_margin_left = big.x * 0.5 + 16
	back.content_margin_right = 20
	card.add_theme_stylebox_override("panel", back)
	card.position = at + Vector2(big.x * 0.5, big.y - tall - 3)
	card.custom_minimum_size = Vector2(wide, tall)
	_purse.add_child(card)
	picture.position = at
	picture.size = big
	_purse.add_child(picture)

func _build_purse() -> void:
	_purse.mouse_filter = MOUSE_FILTER_IGNORE
	_purse.custom_minimum_size = Vector2(320, 220)
	_corner(_purse, PRESET_TOP_LEFT)
	_left.position = Vector2(EDGE, EDGE + 224)
	_left.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_left)
	_left.add_child(game.tutorial)
	var pocket := Look.plate("board", 6)
	pocket.content_margin_left = 14
	pocket.content_margin_right = 14
	_pocket.add_theme_stylebox_override("panel", pocket)
	_pocket.mouse_filter = MOUSE_FILTER_IGNORE
	_pocket.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_pocket.add_child(_pocket_text)
	_left.add_child(_pocket)
	var card := _board
	_stand(card, _pot, Vector2(0, 0), Vector2(108, 98), 190, 78)
	var rows := Look.column(-6)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	Look.outline(_magic, 5)
	_magic_row.add_child(_magic)
	var unit := Look.words("magic", 17, null, Look.QUIET)
	unit.size_flags_vertical = SIZE_SHRINK_CENTER
	_magic_row.add_child(unit)
	rows.add_child(_magic_row)
	var power := Look.row(7)
	power.add_child(Look.Sign.new("power", 18))
	power.add_child(_power)
	power.add_child(Look.words("power", 16, null, Look.QUIET))
	rows.add_child(power)
	card.add_child(rows)
	_stand(_bag_card, _bag, Vector2(0, 102), Vector2(112, 112), 190, 66)
	var words := Look.column(1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	Look.outline(_bag_text, 4)
	words.add_child(_bag_text)
	words.add_child(_bag_meter)
	_bag_card.add_child(words)
	Look.outline(_gain, 7)
	_gain.modulate.a = 0.0
	_purse.add_child(_gain)

func _build_task() -> void:
	var note := Look.plate("parchment", 16)
	note.content_margin_left = 28
	note.content_margin_right = 28
	note.content_margin_top = 11
	note.content_margin_bottom = 13
	_task.add_theme_stylebox_override("panel", note)
	var rows := Look.column(3)
	var top := Look.row(10)
	_area.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_area)
	top.add_child(_area_share)
	rows.add_child(top)
	_area_meter.track = Color(0.23, 0.14, 0.07, 0.42)
	rows.add_child(_area_meter)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_objective)
	_seek_tip.add_child(Look.key("H", 12))
	_seek_tip.add_child(Look.words("show what is left", 15, Look.bold(), Look.FAINT))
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
	middle.add_child(message)
	_corner(middle, PRESET_CENTER_TOP)
	middle.offset_top -= 6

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
	map.size = Vector2(200, 245) * 1.12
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
	row.add_child(Look.key("M", 13))
	tag.add_child(row)
	_map_side.add_child(tag)
	tag.position = Vector2(DIAL / 2.0, DIAL - 20)
	tag.grow_horizontal = GROW_DIRECTION_BOTH
	_corner(_map_side, PRESET_TOP_RIGHT)

func _build_tools() -> void:
	for n in 5:
		var middle := n == 2
		var frame := PanelContainer.new()
		var big := 104.0 if middle else 66.0
		frame.custom_minimum_size = Vector2(big, big)
		frame.size_flags_vertical = SIZE_SHRINK_END
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", Look.plate("slot_on" if middle else "slot", 14 if middle else 10))
		var icon := Look.icon("gloves", 76 if middle else 46)
		icon.modulate.a = 1.0 if middle else 0.8
		frame.add_child(icon)
		_belt.add_child(frame)
		_slots.append({"frame": frame, "icon": icon})
	_belt.alignment = BoxContainer.ALIGNMENT_CENTER
	Look.outline(_tool_name, 7)
	_tool_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tools.add_child(_tool_name)
	_tools.add_child(_belt)
	_corner(_tools, PRESET_CENTER_BOTTOM)
	_tools.offset_top += 8
	_tools.offset_bottom += 8

func _build_goal() -> void:
	_goal_plain.content_margin_right = 18
	_goal_ready.content_margin_right = 18
	var row := Look.row(12)
	_goal_well.add_theme_stylebox_override("panel", Look.plate("slot", 11))
	_goal_well.size_flags_vertical = SIZE_SHRINK_CENTER
	_goal_well.mouse_filter = MOUSE_FILTER_IGNORE
	_goal_well.add_child(_goal_icon)
	row.add_child(_goal_well)
	var rows := Look.column(3)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(_goal_name)
	rows.add_child(_goal_meter)
	var foot := Look.row(6)
	foot.add_child(_goal_key)
	_goal_where.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(_goal_where)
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
	_prompt.offset_top -= 160
	_prompt.offset_bottom -= 160

## `key` is what to press, `text` what it does; nothing to do hides it.
func prompt(key: String, text: String) -> void:
	_prompt.visible = text != ""
	_prompt_key.visible = key != ""
	_prompt_key.text = key
	_prompt_text.text = text
	_prompt_text.add_theme_font_size_override("font_size", 21 if text.length() < 60 else 16)

func update(magic: int, power: int, goal: Dictionary, area: int, share: float, objective: String) -> void:
	_show_purse(magic, power)
	_area.text = game.hand.AREAS[area].name
	_area_share.text = "%d%%" % int(share * 100.0)
	_area_meter.value = share
	_objective.text = objective
	_seek_tip.visible = share > 0.6 and share < 1.0 and not game.seeking()      # only once it gets hard to find
	_show_map()
	_show_tools()
	_show_goal(magic, goal)

func _show_purse(magic: int, power: int) -> void:
	# what just came in floats up beside the counter
	if _last_magic >= 0 and magic > _last_magic:
		_gain_sum = (_gain_sum if _gain_age < 0.8 else 0) + magic - _last_magic
		_gain.text = "+%s" % Look.number(_gain_sum)
		_gain_age = 0.0
		_pot.stir = 1.0
	_last_magic = magic
	_gain_age += get_process_delta_time()
	_gain.modulate.a = smoothstep(1.7, 0.9, _gain_age)
	_gain.position = Vector2(_board.position.x + _board.size.x + 10.0, 44.0 - _gain_age * 9.0)      # beside the board, never on it
	# the counter runs up to the new number
	_shown_magic = float(magic) if _shown_magic < 0.0 or magic < _shown_magic else move_toward(_shown_magic, magic, maxf((magic - _shown_magic) * 0.2, 1.0))
	_magic.text = Look.number(int(_shown_magic))
	_power.text = Look.number(power)
	_magic_row.pivot_offset = Vector2(16, _magic_row.size.y / 2.0)
	_magic_row.scale = Vector2.ONE * (1.0 + game._pop * 0.1)
	var endless: bool = game.owned.has("connection")      # moss turns to magic by itself: no bag
	_bag.visible = not endless
	_bag_card.visible = not endless
	if endless:
		return
	var full: bool = game.bag_room() < 1.0
	var holds := int(game.capacity())
	_bag.share = clampf(game.sack / holds, 0.0, 1.0)
	for up in Upgrades.COLLECTION:
		if up.has("capacity") and game.owned.has(up.id) and up.id != "compression":
			_bag.file = up.icon
	_bag_text.text = "Full" if full else "%s / %s" % [Look.number(int(game.sack)), Look.number(holds)]
	_bag_text.add_theme_color_override("font_color", Look.GOLD if full else Look.INK)
	_bag_meter.value = _bag.share
	_bag_meter.colour = Look.GOLD if full else Look.MOSS

func _show_map() -> void:
	var overall: float = game.hand.overall()
	_dial.share = overall
	_dial.hour = game.day.hour if game.Settings.value("nights") else game.day.AFTERNOON
	_dial.sunset = game.day.SUNSET
	_whole.text = "%d%% restored" % int(overall * 100.0)
	# you stay in the middle, as far as the map goes
	var room: Vector2 = _map.get_parent().size
	var at: Vector2 = room / 2.0 - _map.spot(game.player.global_position)
	_map.position = at.clamp(room - _map.size, Vector2.ZERO)

func _show_tools() -> void:
	var mine: Array = range(Upgrades.EQUIPMENT.size()).filter(func(n): return game.owned.has(Upgrades.EQUIPMENT[n].id))
	var here := maxi(mine.find(game.tool), 0)
	var washing: bool = not game.cleaning.sign_here.is_empty()
	for n in 5:
		var k := here + n - 2
		var there: bool = k >= 0 and k < mine.size() and (n == 2 or not washing)
		# empty places keep the one in your hands in the middle
		_slots[n].frame.modulate.a = 1.0 if there else 0.0
		_slots[n].frame.visible = mine.size() > 1 and (mine.size() > 3 or n in [1, 3]) or n == 2
		if there:
			Look.show_icon(_slots[n].icon, "sponge" if washing else Upgrades.find(Upgrades.EQUIPMENT[mine[k]].id).icon)
	_tool_name.text = "Moon sponge" if washing else Upgrades.EQUIPMENT[game.tool].name

func _show_goal(magic: int, goal: Dictionary) -> void:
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
	_goal_price.text = Look.number(goal.price) if ready else "%s / %s" % [Look.number(magic), Look.number(goal.price)]
	_goal_price.add_theme_color_override("font_color", Look.GOLD if ready else Look.INK)
	_goal_meter.value = float(magic) / goal.price
	_goal_meter.colour = Look.GOLD if ready else Look.MOSS
	_goal_key.visible = game.workshop_seen
	_goal_where.text = ("Buy it now" if game.workshop_seen else "Buy it at Bodkin's") if ready else "Upgrades" if game.workshop_seen else "Next upgrade"
	if _goal.get_theme_stylebox("panel") != (_goal_ready if ready else _goal_plain):
		_goal.add_theme_stylebox_override("panel", _goal_ready if ready else _goal_plain)
		_goal_well.add_theme_stylebox_override("panel", Look.plate("slot_on" if ready else "slot", 11))

## A menu is up (or the ending is playing): what still shows?
func clear_for(menu: bool, map_open: bool, ending: bool) -> void:
	visible = not menu
	for node: Control in [_task, _map_side, _tools, _goal, _purse]:
		node.visible = not ending and not map_open
	_task.visible = _task.visible and not game.tutorial.active()
	var lost: Array = game.surprise.carried.keys()
	_pocket.visible = not ending and not map_open and not lost.is_empty()
	if _pocket.visible:
		_pocket_text.text = "For Bodkin: %s" % (game.surprise.name_of(lost[0]) if lost.size() == 1 else "%d of Osric's things" % lost.size())
	game.tutorial.visible = not ending and not map_open and game.tutorial.active()
	if ending or map_open or game.surprise._card.visible:      # one thing to read at a time
		_prompt.visible = false
