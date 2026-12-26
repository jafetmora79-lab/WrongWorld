extends PanelContainer
## The first quarter of an hour, one job at a time, with the wizard for a guide: he walks
## ahead to where the job is and says what it is for. Each step says what to do,
## which key does it and, with a marker in the world, where. A step is over when
## you have done the thing itself, so a quick player runs straight through.
## A small note under your bag: after a while only its first line stays, H opens it again.

const Look := preload("res://slice/look.gd")
const Upgrades := preload("res://slice/upgrades.gd")

const DONE := -1
const OPEN := 14.0                # the whole note is up for so long, then only its title
const SHOWN := 8.0                # the arrow points for so many seconds, and again whenever H is pressed
## id, title, words, keys: [key, what it does]
const STEPS := [
	["walk", "Go to his hand", "A giant sleeps under cursed moss. Your job is to clean him.", [["Mouse", "look"], ["W A S D", "walk"]]],
	["pull", "Pull off the moss", "Aim at the moss and tear off a handful.", [["Click", "pull"]]],
	["bag", "Fill your bag", "What you pull goes into your bag.", [["Click", "pull"]]],
	["pour", "Turn moss into magic", "Take it to a cauldron and pour it in.", [["E", "pour"]]],
	["buy", "Buy your first upgrade", "", []],
	["clean", "Clean his right hand", "Get the moss off him, and spend the magic on better tools at Bodkin's.", [["Click", "pull"]]],
	["ask", "Ask the wizard", "You found a strange mark cut into the stone. The old wizard may know what it is.", [["E", "ask"]]],
	["wash", "Wash the sign off", "Go up to the sign and scrub it with the moon sponge until all the ink is out.", [["E", "scrub"]]],
	["turn", "Free his hand", "", []],
	["end", "That is the work", "Clean every side of him and wash off every sign. Then the wizard can wake him.", [["M", "map"], ["H", "show what is left"]]],
]

## What he says as a step begins, and how long it hangs there.
const GUIDE := {
	"walk": ["There, that's his hand. Walk right up to it. He won't bite.", 6.0],
	"pull": ["Now take hold and pull! He can't feel a thing.", 5.0],
	"bag": ["Splendid! Keep at it until your bag is full.", 5.0],
	"pour": ["That's plenty. Bring it to my cauldron, and in it goes!", 6.0],
	"buy": ["Hear that? Magic! Save up a little and Bodkin will sell you something better.", 7.0],
	"clean": ["Much easier, yes? Now the rest of the hand. If you find anything odd, come to me.", 8.0],
	"wash": ["Moon sponge and elbow grease. Scrub until the ink is gone.", 6.0],
	"end": ["And that's all there is to it. The rest of him is yours!", 7.0],
}

## The arrow on the screen that shows where the job is.
class Marker extends Control:
	var at := Vector3.INF
	var game: Node
	func _draw() -> void:
		if at == Vector3.INF:
			return
		var camera: Camera3D = game.player.camera
		var away: float = camera.global_position.distance_to(at)
		if away < 3.2:
			return
		var middle := size / 2.0
		var spot := camera.unproject_position(at)
		var behind := camera.is_position_behind(at)
		if behind:
			spot = middle - (spot - middle)
			spot = middle + (spot - middle + Vector2(0, 1)).normalized() * size.length()
		var room := Rect2(Vector2(250, 200), size - Vector2(500, 350))   # clear of the cards in the corners
		var off := not room.has_point(spot)
		var seen := Vector2(clampf(spot.x, room.position.x, room.end.x), clampf(spot.y, room.position.y, room.end.y)) if off else spot
		var way := (spot - middle).normalized() if off else Vector2.DOWN
		var bob := way * (sin(Time.get_ticks_msec() * 0.005) * 5.0 - (0.0 if off else 26.0))
		var c := seen + bob
		var side := Vector2(-way.y, way.x)
		for layer: Array in [[21.0, Color(Look.DARK, 0.85)], [15.0, Look.GOLD]]:
			var r: float = layer[0]
			draw_colored_polygon(PackedVector2Array([c + way * r, c + side * r * 0.85 - way * r * 0.55, c - way * r * 0.2, c - side * r * 0.85 - way * r * 0.55]), layer[1])
		var font := Look.heavy()
		var text := "%d m" % roundi(away)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var under := c + Vector2(-wide / 2.0, -26.0 if way.y > 0.3 else 40.0)
		draw_string_outline(font, under, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 7, Color(Look.DARK, 0.9))
		draw_string(font, under, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.INK)

var game: Node
var step := DONE
var marker := Marker.new()
var _count := Look.words("", Look.SMALL, Look.bold(), Look.MOSS)
var _name := Look.words("", Look.WORD, Look.title())
var _text := Look.words("", Look.SMALL)
var _keys := HFlowContainer.new()
var _meter := Look.Meter.new(270, 8)
var _look_in := 0.0
var _age := 0.0
var _open_for := 0.0
var _said := ""                   # the step he has already spoken about

func setup(owner_game: Node) -> void:
	game = owner_game
	marker.game = game
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	var card := Look.plate("board", 12)
	card.content_margin_left = 18
	card.content_margin_right = 18
	add_theme_stylebox_override("panel", card)
	var rows := Look.column(4)
	_keys.add_theme_constant_override("h_separation", 12)
	_keys.add_theme_constant_override("v_separation", 3)
	var top := Look.row(10)
	_count.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_count)
	top.add_child(Look.key("T"))
	top.add_child(Look.words("skip", Look.SMALL, null, Look.QUIET))
	rows.add_child(top)
	rows.add_child(_name)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 270
	_text.add_theme_constant_override("line_spacing", -5)
	rows.add_child(_text)
	rows.add_child(_meter)
	rows.add_child(_keys)
	add_child(rows)
	visible = false

func active() -> bool:
	return step != DONE

func begin(at := 0) -> void:
	step = at
	_open_for = OPEN
	_open()

func id() -> String:
	return STEPS[step][0] if active() else ""

func skip() -> void:
	if not active():
		return
	step = DONE
	marker.at = Vector3.INF
	_said = ""
	if game.plan != null:
		game.plan.finish()
	if is_instance_valid(game.scenery.wizard) and game.scenery.wizard.is_inside_tree():
		game.scenery.wizard.go_to(game.scenery.wizard_home)
	game.save_game()

func _open() -> void:
	_age = 0.0
	_open_for = OPEN
	_look_in = 0.0
	_name.text = STEPS[step][1]
	_count.text = "Step %d of %d" % [step + 1, STEPS.size()]
	_show_keys(STEPS[step][3])

## He goes ahead, and tells you what comes next.
func _guide() -> void:
	if _said == id() or game.filming() or not game.is_inside_tree():
		return
	_said = id()
	if GUIDE.has(id()):
		game.sfx.grunt("wizard", 1.0, -5.0)
		game.say("Wizard: \"%s\"" % GUIDE[id()][0], GUIDE[id()][1])
	var home: Vector3 = game.scenery.wizard_home
	var to := home
	var you: Vector3 = game.player.global_position
	match id():
		"walk", "pull", "bag":
			var at := _moss()
			if at != Vector3.INF:
				var out := ((home - at) * Vector3(1, 0, 1)).normalized()
				to = Vector3(at.x, 0, at.z) + out * 4.5 + out.cross(Vector3.UP) * 2.5
		"pour":
			var pot: Vector3 = game.nearest_cauldron(you)
			to = pot + ((home - pot) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.8) * 4.0
	if id() != "turn" and game.scenery.wizard.going_to().distance_to(to) > 2.0:
		game.scenery.wizard.go_to(to)

func _show_keys(keys: Array) -> void:
	if _keys.has_meta("keys") and _keys.get_meta("keys") == keys:
		return
	_keys.set_meta("keys", keys)
	_open_for = OPEN                             # something new to do
	for node in _keys.get_children():
		_keys.remove_child(node)
		node.queue_free()
	for pair: Array in keys + ([["H", "show me where"]] if id() != "end" else []):
		var one := Look.row(7)
		one.add_child(Look.key(pair[0]))
		one.add_child(Look.words(pair[1], Look.SMALL))
		_keys.add_child(one)

func update(delta: float) -> void:
	marker.visible = active() and visible and (_age < SHOWN or game.seeking())
	if not active():
		return
	_age += delta
	if visible:
		_open_for = maxf(_open_for - delta, 1.5 if game.seeking() or id() == "end" else 0.0)
	_text.visible = _open_for > 0.0
	_keys.visible = _text.visible and _keys.get_child_count() > 0
	while active() and _over():
		game.sfx.play("buy", 1.2)
		step += 1
		if step >= STEPS.size():
			skip()
			return
		_open()
		game.save_game()
	_guide()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.4
		_tell()
	marker.queue_redraw()

## Has the player done it? Later progress counts too, so nothing can hold you up.
func _over() -> bool:
	var g := game
	var bought: bool = g.owned.size() > 2
	var turned: bool = g.hand.turns.any(func(n): return n > 0)
	match id():
		"walk": return g.sack > 0.0 or bought or g.magic > 0 or g.player.position.distance_to(g.hand.find_moss(0, g.player.position)) < 5.0
		"pull": return g.sack >= 6.0 or bought or g.magic > 0
		"bag": return g.bag_room() < 1.0 or bought or g.magic > 0
		"pour": return bought or g.magic > 0
		"buy": return bought
		"clean": return turned or _any("open")
		"ask": return turned or g.sponge_known
		"wash": return turned or _any("hits")
		"turn": return turned
		"end": return _age > 14.0
	return true

func _any(what: String) -> bool:
	return game.features.list.any(func(f): return f.points.any(func(p): return int(p[what]) > 0))

## The closest binding sign on his right hand still to do.
func _sign(open: bool) -> Vector3:
	var best := Vector3.INF
	var from: Vector3 = game.player.position
	for f: Dictionary in game.features.list:
		if f.type != "chain" or game.hand.parts[f.part].area_index != 0:
			continue
		for k in f.points.size():
			var at: Vector3 = game.features.spot(f, k)
			if f.points[k].hits < 1 and (f.points[k].open or not open) and at.distance_squared_to(from) < best.distance_squared_to(from):
				best = at
	return best

func _moss() -> Vector3:
	return game.hand.find_moss(0, game.player.position)

## The words, the meter and the marker, kept up to date with how far you are.
func _tell() -> void:
	var g := game
	var words: String = STEPS[step][2]
	var share := -1.0
	var at := Vector3.INF
	var bag: float = 1.0 - g.bag_room() / g.capacity() if g.bag_room() != INF else 1.0
	match id():
		"walk", "pull":
			at = _moss()
		"bag":
			at = _moss()
			share = bag
		"pour":
			at = g.nearest_cauldron(g.player.position) + Vector3(0, 1.4, 0)
		"buy":
			var goal: Dictionary = g.next_goal()
			var price: int = goal.get("price", 0)
			share = clampf(float(g.magic) / maxf(price, 1.0), 0.0, 1.0)
			if g.magic >= price:
				words = "You can afford %s. Walk up to a stand and Bodkin will be there." % goal.get("name", "it")
				at = g.stands.spots[g.stands.nearest(g.player.position)][0] + Vector3(0, 2.4, 0)
				_show_keys([["E", "speak to Bodkin"]])
			else:
				words = "%s costs %d magic, and you have %d. Bring more moss." % [goal.get("name", "It"), price, g.magic]
				at = g.nearest_cauldron(g.player.position) + Vector3(0, 1.4, 0) if g.bag_room() < 1.0 or g.magic + g.sack >= price else _moss()
				_show_keys([["Click", "pull"], ["E", "pour"]])
		"clean":
			at = _moss()
			share = clampf(g.hand.clean_share(0, 0) / g.DONE_CLEAN, 0.0, 1.0)
			if share > 0.4:
				words = "Something glows purple under the moss. See what it is."
		"ask":
			at = g.scenery.wizard.global_position + Vector3(0, 2.6, 0)
		"wash":
			at = _sign(true)
		"turn":
			var chain: Dictionary = g.features.find("chain_r")
			var clean: float = g.hand.clean_share(0, 0)
			share = minf(clean / g.DONE_CLEAN, 1.0)
			if not chain.is_empty() and not chain.done:
				words = "Three signs hold his right hand. %d of 3 washed off." % g.features.washed_count(chain)
				at = _sign(false)
				share = g.features.washed_count(chain) / 3.0
				_show_keys([["Hold click", "wash"]])
			elif not g.finished[0][0]:
				words = "Clean all of this side and the wizard can turn it over. %d%% done; the last scraps drop off by themselves." % int(clean * 100.0)
				at = _moss()
				_show_keys([["Click", "pull"]])
			else:
				words = "Go to the wizard and ask him to turn the hand over."
				at = g.scenery.wizard.global_position + Vector3(0, 2.6, 0)
				_show_keys([["E", "ask"]])
	_text.text = game.Controls.tell(words)
	_meter.visible = share >= 0.0
	_meter.value = maxf(share, 0.0)
	marker.at = at
