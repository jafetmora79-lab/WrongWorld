extends Control
## Speaking to Bodkin. The view settles in front of his counter; on his left are
## the five kinds of thing he sells. Pick one and he brings it out: tools off the
## wall, bags and jars from under the counter, bottles out of his coat. It turns
## in the air between you while he rubs his hands.

const Upgrades := preload("res://slice/upgrades.gd")
const Look := preload("res://slice/look.gd")
const Wares := preload("res://slice/wares.gd")
# all in the stand's own space
const EYE := Vector3(0.66, 1.66, 2.55)
const LOOK_AT := Vector3(0.74, 1.36, -0.4)
const FOV := 42.0
const STAGE := Vector3(0.50, 1.47, 0.42)
const GLIDE := 0.75
const HOW := ["rack", "set", "under", "under", "set"]        # by group
const LONG := {"rack": 1.35, "set": 0.95, "under": 1.55}
const BEHIND := Vector3(-0.28, 1.45, -0.90)          # over the gap between him and the counter: the way up and down
const PICTURES := ["wide_scraper", "sticky1", "backpack", "pixie", "rune"]
const ABOUT := ["Tools for your hands", "Potions and magic boots", "Carry more moss", "Little helpers, in jars", "Make your tools stronger"]

var game: Node
var shop: Control
var active := false
var group := -1                   # which kind is open, -1 when he has just asked
var chosen := ""
var rows := {}                    # id -> its button
var buy := Button.new()
var kinds: Array = []             # the five big boards
var ware: Node3D                  # what is on show
var camera := Camera3D.new()
var _glide := 0.0                 # 0 at your eyes, 1 at the counter
var _from := Transform3D()
var _time := 0.0                  # since it was picked
var _start := Vector3.ZERO
var _going: Array = []            # what he is putting back: {node, from, to, time, big}
var _lamp := OmniLight3D.new()
var gift: Node3D                  # what you have just put on his counter
var _gift_time := 0.0
const KEEPS := 6.0                # he turns it over in the light that long
var _says := Look.words("", 22, Look.bold())
var _bubble := PanelContainer.new()
var _said := 0.0
var _magic := Look.words("0", 28, Look.heavy())
var _tabs := Look.row(6)
var _tab: Array = []
var _hall := Look.column(12)
var _rows := Look.column(6)
var _scroll := ScrollContainer.new()
var _card := PanelContainer.new()
var _name := Look.words("", 32, Look.title())
var _text := Look.words("", 20)
var _why := Look.words("", 17, null, Look.QUIET)
var _picture := {}

func setup(owner_game: Node, owner_shop: Control) -> void:
	game = owner_game
	shop = owner_shop
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	camera.near = 0.05
	camera.far = 900.0
	camera.cull_mask &= ~game.MapView.PAINT      # the red and green he wears on the map
	_lamp.light_color = Color("ffe2b8")
	_lamp.omni_range = 2.6
	_lamp.light_energy = 0.0
	_lamp.position = STAGE + Vector3(0.35, 0.55, 0.9)
	# the board on the right: his left
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Look.plate("panel", 32))
	add_child(side)
	side.set_anchors_preset(PRESET_RIGHT_WIDE)
	side.offset_left = -468
	side.offset_right = -24
	side.offset_top = 24
	side.offset_bottom = -24
	var column := Look.column(12)
	side.add_child(column)
	var head := Look.row(8)
	var title := Look.words("Bodkin's wares", 30, Look.title())
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Look.Sign.new("magic", 26))
	head.add_child(_magic)
	column.add_child(head)
	column.add_child(_tabs)
	for c in Upgrades.CATEGORIES.size():
		_tab.append(_small(c))
		_tabs.add_child(_tab[c])
	column.add_child(_hall)
	_hall.size_flags_vertical = SIZE_EXPAND_FILL
	for c in Upgrades.CATEGORIES.size():
		var board := _kind(c)
		kinds.append(board)
		_hall.add_child(board.button)
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_right", 10)
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	inset.add_child(_rows)
	_scroll.add_child(inset)
	var foot := Look.row(8)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(Look.key("E", 14))
	foot.add_child(Look.words("Leave", 16, null, Look.QUIET))
	column.add_child(foot)
	# what it is and what it costs, under the thing itself
	_card.add_theme_stylebox_override("panel", Look.plate("panel", 32))
	add_child(_card)
	_card.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_card.offset_left = 60
	_card.offset_right = -500
	_card.offset_top = -184
	_card.offset_bottom = -24
	_card.grow_vertical = GROW_DIRECTION_BEGIN         # more to say makes it taller, never lower
	var line := Look.row(20)
	_card.add_child(line)
	var words := Look.column(2)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Label in [_name, _text, _why]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(l)
	line.add_child(words)
	buy.focus_mode = FOCUS_NONE
	buy.custom_minimum_size = Vector2(190, 62)
	buy.size_flags_vertical = SIZE_SHRINK_CENTER
	Look.buying(buy, 24, Look.plate("button", 8))
	buy.add_theme_color_override("font_disabled_color", Color(Look.INK, 0.7))
	buy.pressed.connect(take)
	line.add_child(buy)
	# his words
	_bubble.add_theme_stylebox_override("panel", Look.plate("parchment", 18))
	_bubble.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bubble)
	_bubble.position = Vector2(40, 24)
	_says.add_theme_color_override("font_color", Look.PEN)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size.x = 330
	_bubble.add_child(_says)

func _board(b: Button, lit: String, plain: String) -> void:
	b.focus_mode = FOCUS_NONE
	b.add_theme_stylebox_override("normal", Look.plate(plain, 6))
	b.add_theme_stylebox_override("hover", Look.plate(lit, 6, Color(1.15, 1.12, 1.05)))
	b.add_theme_stylebox_override("pressed", Look.plate(lit, 6))
	b.add_theme_stylebox_override("hover_pressed", Look.plate(lit, 6, Color(1.15, 1.12, 1.05)))

func _inside(b: Button, gap: int) -> HBoxContainer:
	var line := Look.row(gap)
	b.add_child(line)
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
	return line

## One of the five kinds, as a big board.
func _kind(c: int) -> Dictionary:
	var b := Button.new()
	_board(b, "board_gold", "board")
	b.size_flags_vertical = SIZE_EXPAND_FILL
	b.pressed.connect(open_group.bind(c))
	var line := _inside(b, 16)
	line.offset_left = 18
	line.add_child(Look.icon(PICTURES[c], 66))
	var words := Look.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	var top := Look.row(8)
	var title := Look.words(Upgrades.CATEGORIES[c], 25, Look.title())
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	var count := Look.words("", 15, Look.bold(), Look.MOSS)
	top.add_child(count)
	words.add_child(top)
	words.add_child(Look.words(ABOUT[c], 16, null, Look.QUIET))
	line.add_child(words)
	line.add_child(Look.key(str(c + 1), 15))
	return {"button": b, "count": count}

func _letters(c: int) -> float:
	return Upgrades.CATEGORIES[c].length()

func _small(c: int) -> Button:
	var b := Button.new()
	_board(b, "button_on", "button")
	b.toggle_mode = true
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 4.0 + _letters(c)      # as wide as its word needs
	b.custom_minimum_size.y = 44
	b.text = Upgrades.CATEGORIES[c]
	b.add_theme_font_override("font", Look.bold())
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(open_group.bind(c))
	return b

# ---------- coming and going ----------

## Is the picture his rather than yours?
func showing() -> bool:
	return active or _glide > 0.0

func open() -> void:
	var keeper: Node3D = game.keeper
	if camera.get_parent() == null:
		keeper.add_child(camera)
		keeper.add_child(_lamp)
	active = true
	visible = true
	group = -1
	chosen = ""
	_glide = maxf(_glide, 0.001)
	_place()
	camera.make_current()
	keeper.visiting = true
	keeper.act = "wait"
	_card.visible = false
	_lay_out()

func close(now := false) -> void:
	if not active and not (now and showing()):
		return
	active = false
	visible = false
	_drop_gift()
	_put_back()
	game.keeper.visiting = false
	game.keeper.act = "wait"
	if now:
		_glide = 0.0
		_lamp.light_energy = 0.0
		for thing: Dictionary in _going:
			thing.node.queue_free()
		_going.clear()
		game.rack.away.clear()
		game.rack.sync()

## He is in front of you and nothing else is on the counter.
func ready_() -> bool:
	return _glide >= 1.0 and ware == null and gift == null and _going.is_empty()

func receive(thing: Node3D) -> void:
	_drop_gift()
	gift = Node3D.new()
	var box := Wares.bounds(thing)
	thing.position -= box.get_center()
	gift.add_child(thing)
	gift.scale = Vector3.ONE * 0.52 / maxf(box.size.length(), 0.01)
	game.keeper.add_child(gift)
	_gift_time = 0.0
	_show_gift(0.0)

func _drop_gift() -> void:
	if gift != null:
		gift.queue_free()
		gift = null

## From your hands to the counter, a slow turn in the light, and into his coat.
func _show_gift(delta: float) -> void:
	if gift == null:
		return
	_gift_time += delta
	var come := smoothstep(0.0, 0.9, _gift_time)
	var go := smoothstep(KEEPS - 0.8, KEEPS, _gift_time)
	var stage := STAGE + Vector3(0, sin(_gift_time * 1.6) * 0.012, 0)
	gift.position = (EYE + Vector3(-0.1, -0.75, 0.0)).lerp(stage, come).lerp(Vector3(-0.35, 1.25, -0.55), go) + Vector3(0, sin(come * PI) * 0.15, 0)
	gift.rotation = Vector3(0.25, _gift_time * 1.1, 0)
	game.keeper.ware = gift.global_position
	if _gift_time >= KEEPS:
		_drop_gift()

func _place() -> void:
	var there: Transform3D = game.keeper.global_transform * Transform3D(Basis(), EYE).looking_at(LOOK_AT)
	var here: Transform3D = game.player.camera.global_transform
	var s := smoothstep(0.0, 1.0, _glide)
	camera.global_transform = here.interpolate_with(there, s)
	camera.fov = lerpf(game.player.camera.fov, FOV, s)

func speak(text: String) -> void:
	_says.text = text.trim_prefix("Bodkin: ")
	_said = maxf(4.0, 1.5 + text.length() * 0.055)
	_says.custom_minimum_size.x = 330 if text.length() < 90 else 690      # long words go under the counter, clear of his face
	_says.add_theme_font_size_override("font_size", 22 if text.length() < 90 else 20)
	_bubble.reset_size()

func key(code: int) -> void:
	match code:
		KEY_ESCAPE, KEY_E, KEY_TAB: game.close_shop()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: open_group(code - KEY_1)
		KEY_DOWN, KEY_S: _step(1)
		KEY_UP, KEY_W: _step(-1)
		KEY_RIGHT, KEY_D: open_group((group + 1) % kinds.size())
		KEY_LEFT, KEY_A: open_group(posmod(group - 1, kinds.size()) if group >= 0 else kinds.size() - 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: take()

func _step(by: int) -> void:
	if group < 0:
		open_group(0)
		return
	var ids := rows.keys()
	if not ids.is_empty():
		var at := ids.find(chosen)
		pick(ids[posmod(at + by, ids.size()) if at >= 0 else 0 if by > 0 else ids.size() - 1])

# ---------- the board ----------

func open_group(c: int) -> void:
	if c != group:
		_put_back()
		chosen = ""
		game.keeper.act = "wait"
		game.keeper.act_time = 0.0
		_scroll.scroll_vertical = 0
	group = c
	_lay_out()

func _look_at() -> Dictionary:
	var can: Array = []
	for c in Upgrades.CATEGORIES.size():
		can.append(shop._for_sale(c).filter(func(up): return game.can_buy(up.id)).map(func(up): return up.id))
	return {"can": can, "owned": game.owned.size(), "clean": game.sides_clean(), "group": group}

func _lay_out() -> void:
	_picture = _look_at()
	_hall.visible = group < 0
	_tabs.visible = group >= 0
	_scroll.visible = group >= 0
	for c in Upgrades.CATEGORIES.size():
		var left: int = shop._for_sale(c).size()
		var can: int = _picture.can[c].size()
		kinds[c].count.text = "%d to buy now" % can if can > 0 else "%d to come" % left if left > 0 else "All yours" if c != 4 else ""
		kinds[c].count.add_theme_color_override("font_color", Look.MOSS if can > 0 else Look.QUIET)
		_tab[c].set_pressed_no_signal(c == group)
	for node in _rows.get_children():
		_rows.remove_child(node)
		node.queue_free()
	rows.clear()
	if group >= 0:
		for up: Dictionary in shop._for_sale(group):
			rows[up.id] = _row(up)
			_rows.add_child(rows[up.id])
		if rows.is_empty():
			var done := Look.words("You have everything here.", 20, Look.bold(), Look.QUIET)
			done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			done.custom_minimum_size.y = 80
			done.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_rows.add_child(done)
	_tell()

func _row(up: Dictionary) -> Button:
	var open_: bool = game.unlocked(up)
	var can: bool = game.can_buy(up.id)
	var b := Button.new()
	_board(b, "board_gold", "board")
	b.toggle_mode = true
	b.button_pressed = up.id == chosen
	b.custom_minimum_size.y = 62
	b.mouse_filter = MOUSE_FILTER_PASS
	b.pressed.connect(pick.bind(up.id))
	var line := _inside(b, 12)
	line.offset_right = -14
	var icon := Look.icon(up.icon, 44)
	icon.modulate = Color.WHITE if open_ else Color(0.55, 0.58, 0.56, 0.9)
	line.add_child(icon)
	var name_ := Look.words(up.name, 20 if up.name.length() < 17 else 17, Look.bold(), Look.INK if open_ else Color(Look.INK, 0.5))
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	name_.size_flags_vertical = SIZE_SHRINK_CENTER
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART         # long names take two lines
	name_.add_theme_constant_override("line_spacing", -4)
	line.add_child(name_)
	if not open_:
		line.add_child(Look.Sign.new("lock", 16))
	var price := Look.words(Look.number(up.price), 20, Look.heavy(), Look.MOSS if can else Color(Look.INK, 0.8 if open_ else 0.45))
	price.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(price)
	return b

## The card under the thing on show.
func _tell() -> void:
	_magic.text = Look.number(game.magic)
	_card.visible = chosen != ""
	if chosen == "":
		return
	var up := Upgrades.find(chosen)
	var can: bool = game.can_buy(chosen)
	_name.text = up.name
	_text.text = game.Controls.tell(up.text)
	var worth := _worth(up)
	if worth != "":
		_text.text += "\n" + worth
	buy.disabled = not can
	buy.text = "Buy   %s" % Look.number(up.price) if can else Look.number(up.price)
	if can:
		_why.text = ""
	elif not game.unlocked(up):
		_why.text = game.held_back(up)
	else:
		_why.text = "%s more magic" % Look.number(up.price - game.magic)
	_why.visible = _why.text != ""

## What it does for you, in moss a second, next to what you have.
func _worth(up: Dictionary) -> String:
	if up.category == 0:
		var best := 0
		for n in up.index:
			if game.owned.has(Upgrades.EQUIPMENT[n].id):
				best = n
		return "Lifts %s moss a second. Your %s: %s." % [_moss(game.cleaning.lifts(up.index)), Upgrades.EQUIPMENT[best].name.to_lower(), _moss(game.cleaning.lifts(best))]
	if up.category == 4:
		var n: int = Upgrades.find(up.tool).index
		return "Now it lifts %s moss a second." % _moss(game.cleaning.lifts(n)) if up.level == 3 else "From %s to %s moss a second." % [_moss(game.cleaning.lifts(n)), _moss(game.cleaning.lifts(n) * Upgrades.POWER)]
	if up.category == 3 and not up.id in ["courier", "greater"]:
		var with: Dictionary = game.owned.duplicate()
		with[up.id] = true
		var now: float = game.pixies.lifts(game.owned)
		var then: float = game.pixies.lifts(with)
		return "Your pixies would lift %s moss a second, %s" % [_moss(then), "up from %s." % _moss(now) if now > 0.0 else "all by themselves."]
	if up.id.begins_with("spice"):
		return "Your moss is worth %d%% of its weight in magic now." % roundi(game.bonus("magic") * 100.0)
	return ""

func _moss(n: float) -> String:
	return "%.1f" % n if n < 10.0 else "%d" % roundi(n)

# ---------- the thing itself ----------

func pick(id: String) -> void:
	if id != chosen:
		_drop_gift()
		_put_back()
		chosen = id
		var how: String = HOW[group]
		ware = Wares.make(id, game)
		game.keeper.add_child(ware)
		_start = game.rack.spots[id] if how == "rack" else Vector3(-0.40, 1.42, -0.50) if how == "set" else BEHIND * Vector3(1, 0.42, 1)
		_time = 0.0
		if how == "rack":
			for thing: Dictionary in _going.duplicate():      # still on its way home: he catches it there
				if thing.id == id:
					_start = thing.node.position
					thing.node.queue_free()
					_going.erase(thing)
			game.rack.away[id] = true
			game.rack.sync()
		game.keeper.bring(how, group, not game.can_buy(id), Wares.BOOTS.has(id))
		game.sfx.play("wave", 1.7, -6.0)
		_move(0.0)
	for other: String in rows:
		rows[other].set_pressed_no_signal(other == id)
	if rows.has(id):
		_scroll.ensure_control_visible(rows[id])
	_tell()

func take() -> void:
	if chosen == "" or not game.can_buy(chosen):
		return
	var id := chosen
	var gone := ware
	ware = null
	chosen = ""
	game.rack.away.erase(id)
	game.keeper.act = "wait"
	game.buy(id)
	if gone != null:                             # it is yours: straight to you
		_going.append({"node": gone, "from": gone.position, "to": EYE + Vector3(-0.1, -0.75, 0.1), "time": 0.0, "id": "", "big": gone.scale.x, "small": gone.scale.x * 0.6, "turn": gone.rotation.y, "over": false, "end": 0.9})
	_lay_out()

## He takes it off the counter again.
func _put_back() -> void:
	if ware == null:
		return
	var hangs: bool = game.rack.away.has(chosen)   # its pegs stay empty until it is back on them
	_going.append({"node": ware, "from": ware.position, "to": game.rack.spots[chosen] if hangs else BEHIND * Vector3(1, 0.42, 1), "time": 0.0, "id": chosen if hangs else "",
		"big": ware.scale.x, "small": game.rack.hung[chosen].scale.x if hangs else ware.scale.x * 0.8, "turn": ware.rotation.y, "over": not hangs, "end": 0.5 if hangs else 0.75})
	ware = null

func _big(id: String, size: Vector3) -> float:
	var tall := maxf(size.x, maxf(size.y, size.z))
	return (0.80 if tall > 1.0 else 0.60) / tall if Upgrades.group_of(id) in [0, 4] else 0.56 / tall

func _move(delta: float) -> void:
	_time += delta
	var how: String = HOW[group]
	var long: float = LONG[how]
	var wait := {"rack": 0.42, "set": 0.12, "under": 0.6}[how] as float
	var s := smoothstep(wait, long, _time)
	var lift := Vector3(0, 0.28 if how != "set" else 0.10, 0.0) * sin(s * PI)
	var stage := STAGE + Vector3(0, sin(_time * 1.6) * 0.012 * s, 0)
	if how == "under":                           # straight up from behind the counter first
		var up := smoothstep(wait, wait + 0.4, _time)
		ware.position = _start.lerp(BEHIND, up).lerp(stage, smoothstep(wait + 0.36, long, _time))
	else:
		ware.position = _start.lerp(stage, s) + lift
	var full := _big(chosen, ware.get_meta("size"))
	ware.scale = Vector3.ONE * lerpf(minf(full, 0.62 if how != "rack" else full * 0.72), full, s)
	var turned := maxf(_time - wait, 0.0) * 0.95
	# a thin blade would vanish edge-on: it sways to show both its faces' shine
	ware.rotation.y = sin(turned) * 0.9 if chosen.contains("scraper") else turned
	if how == "under":
		ware.visible = _time > wait * 0.8
	if _time - delta < long and _time >= long:
		game.sfx.play("plop" if how == "set" else "pull", 0.8, -4.0)
		if game.keeper.act == how:
			game.keeper.act = "rub"
			game.keeper.act_time = 0.0

func _process(delta: float) -> void:
	if game == null or not showing():
		return
	delta = minf(delta, 0.1)
	if not active and get_viewport().get_camera_3d() != camera:
		_glide = 0.0                             # something else has the picture
	else:
		_glide = move_toward(_glide, 1.0 if active else 0.0, delta / (GLIDE if active else GLIDE * 0.6))
		_place()
		if _glide <= 0.0:
			game.player.camera.make_current()
	_lamp.light_energy = _glide * (0.55 if ware != null else 0.3)
	for thing: Dictionary in _going.duplicate():
		thing.time += delta / thing.end
		var s := smoothstep(0.0, 1.0, thing.time)
		if thing.over:                               # back over the counter, then down behind it
			var over := smoothstep(0.0, 0.55, thing.time)
			thing.node.position = (thing.from as Vector3).lerp(BEHIND, over).lerp(thing.to, smoothstep(0.5, 1.0, thing.time)) + Vector3(0, sin(over * PI) * 0.12, 0)
		else:
			thing.node.position = (thing.from as Vector3).lerp(thing.to, s) + Vector3(0, sin(s * PI) * 0.12, 0)
		thing.node.scale = Vector3.ONE * lerpf(thing.big, thing.small, s)
		thing.node.rotation.y = lerp_angle(thing.turn, 0.0, s)
		if thing.time >= 1.0 or _glide <= 0.0:
			thing.node.queue_free()
			_going.erase(thing)
			game.rack.away.erase(thing.id)
			game.rack.sync()
	if not active:
		return
	if ware != null:
		_move(delta)
		game.keeper.ware = ware.global_position
	_show_gift(delta)
	_said -= delta
	_bubble.visible = _said > 0.0 and _glide > 0.6
	_bubble.modulate.a = clampf(_said * 2.0, 0.0, 1.0)
	if _bubble.visible:
		_bubble.reset_size()
		_bubble.position.y = 24.0 if _says.text.length() < 90 or chosen != "" else size.y - _bubble.size.y - 28.0
	_magic.text = Look.number(game.magic)
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _look_at() != _picture:
		_lay_out()                               # helpers may go on earning while you look
	elif chosen != "" and buy.disabled:
		_tell()
