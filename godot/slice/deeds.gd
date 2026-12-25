extends CanvasLayer
## Achievements. They look at what is so, never at how it came about, so older games get
## what they have earned as soon as they are played. Kept apart from the saved games: a
## deed done stays done. Where there is a Steam to tell, it is told (by these same ids).

const Look := preload("res://slice/look.gd")
const SHOWN := 5.5
## id, name, what for, picture (assets/deeds, or an icon of a thing you buy)
const ALL := [
	["FIRST_HANDFUL", "One Handful Less", "Pull off your first moss", "hands"],
	["FIRST_BREW", "Something's Brewing", "Turn moss into magic", "cauldron"],
	["FIRST_TOOL", "Proper Tools", "Buy a tool from Bodkin", "scraper"],
	["FIRST_SIGN", "Out, Damned Spot", "Wash off an ancient sign", "sponge"],
	["FIRST_TURN", "He Rolled Over", "Get him to move a part", "gloves"],
	["HOOKED", "Hooked", "Own the grappling hook", "grapple"],
	["PIXIES", "Many Small Hands", "Have pixies working for you", "pixie1"],
	["RAINMAKER", "Rainmaker", "Make it rain", "potion_rain"],
	["LOST_ONE", "What Is This Doing Here?", "Find something Osric lost", "@bear"],
	["LOST_ALL", "Osric's Whole Life", "Find all he lost on the giant", "@spyglass"],
	["KEEPSAKES", "The Keepers' Things", "Open every keeper's sign on the giant", "@horse"],
	["ALL_SIGNS", "Spotless", "Wash off every sign on the giant", "rune"],
	["HALF_GIANT", "Half a Giant", "Restore half of him", "@half"],
	["GIANT_AWAKE", "Good Morning, Giant", "Wake the Forest Guardian", "@giant"],
	["TURTLE_AWAKE", "Slow and Steady", "Wake the Mountain Guardian", "@turtle"],
	["GARGOYLES", "Shoo!", "Chase the gargoyles from the town", "sprayer"],
	["JAR_FULL", "Handsome Again", "See Bodkin cast his spell", "@jar"],
	["FIRST_HOUSE", "Good Neighbour", "Be thanked for a clean house", "@parcel"],
	["COTTAGE", "A Home of Your Own", "Get the key to the cottage", "@key"],
	["GOOD_NIGHT", "Good Night", "Sleep in your own bed", "@bed"],
	["PIP", "Low Bits, High Bits", "Take on a helper", "@pip"],
	["STREET", "Not a Speck", "Clean every house in town", "@broom"],
	["RICH", "Rolling in It", "Have 100,000 magic at once", "bottomless"],
	["EVERYTHING", "Bodkin's Best Customer", "Buy all there is to buy", "ancient_staff"],
]

var game: Node
var had := {}                     # id -> when
var _file := ""
var _look_in := 2.0
var _queue: Array = []
var _age := 99.0
var _card := PanelContainer.new()
var _row := Look.row(12)
var _steam: Object = null

## The picture in a ring of brass; a dark one while it is still to be earned.
class Medal extends Control:
	var art: Texture2D
	var earned := true
	func _init(picture: String, yes: bool, wide: float) -> void:
		earned = yes
		custom_minimum_size = Vector2.ONE * wide
		mouse_filter = MOUSE_FILTER_IGNORE
		var file := "res://assets/deeds/%s.png" % picture.trim_prefix("@") if picture.begins_with("@") else "res://assets/icons/%s.png" % picture
		if ResourceLoader.exists(file):
			art = load(file)
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r, Color("3a2114") if earned else Color("2a2620"), true, -1.0, true)
		draw_circle(c, r * 0.94, Color("e6b54f") if earned else Color("5d5a52"), true, -1.0, true)
		draw_circle(c, r * 0.83, Color("8a5c26") if earned else Color("37342e"), true, -1.0, true)
		for n in 10:
			var t := n / 9.0
			draw_circle(c, r * 0.78 * (1.0 - t * 0.9), (Color("7a4a26").lerp(Color("f3cf86"), t) if earned else Color("2b2925").lerp(Color("4a473f"), t)), true, -1.0, n == 0)
		if art == null:
			return
		var s := art.get_size()
		s *= r * 1.36 / maxf(s.x, s.y)
		draw_texture_rect(art, Rect2(c - s / 2.0, s), false, Color.WHITE if earned else Color(0.10, 0.10, 0.10, 0.75))

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 5
	_file = game.base_path.trim_suffix(".json") + "_deeds.json"
	if FileAccess.file_exists(_file):
		var read = JSON.parse_string(FileAccess.get_file_as_string(_file))
		if read is Dictionary:
			had = read
	if Engine.has_singleton("Steam"):            # there with the GodotSteam addon; otherwise nothing changes
		_steam = Engine.get_singleton("Steam")
	_card.theme = Look.theme()
	var back := Look.plate("board_gold", 12)
	back.content_margin_right = 22
	_card.add_theme_stylebox_override("panel", back)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_row)
	_card.visible = false
	add_child(_card)

func so(id: String) -> bool:
	var g := game
	match id:
		"FIRST_HANDFUL": return g.sack > 0.0 or g.magic > 0
		"FIRST_BREW": return g.magic > 0 or g.owned.size() > 2
		"FIRST_TOOL": return g.owned.has("scraper") or g.owned.has("brush") or g.owned.has("wide_scraper")
		"FIRST_SIGN": return g.guardian == 2 or g.features.list.any(func(f: Dictionary) -> bool: return g.features.washed_count(f) > 0)
		"FIRST_TURN": return g.guardian == 2 or g.hand.turns.any(func(n: int) -> bool: return n > 0)
		"HOOKED": return g.owned.has("grapple")
		"PIXIES": return g.owned.has("pixie1")
		"RAINMAKER": return g.surprise.rain_left > 0.0
		"LOST_ONE": return g.surprise.lost_count() > 0
		"LOST_ALL": return g.guardian == 1 and g.surprise.lost_all() > 0 and g.surprise.lost_count() >= g.surprise.lost_all()
		"KEEPSAKES": return g.guardian == 1 and g.features.list.all(func(f: Dictionary) -> bool: return f.type != "find" or f.done)
		"ALL_SIGNS": return g.guardian == 1 and g.features.list.all(func(f: Dictionary) -> bool: return f.done)
		"HALF_GIANT": return g.guardian == 2 or g.hand.overall() >= 0.5
		"GIANT_AWAKE": return g.guardian == 2 or g.awake
		"TURTLE_AWAKE": return g.guardian == 2 and g.awake
		"GARGOYLES": return g.raid.thanks > 0.0 and g.raid.count > 0 and not g.raid.active and g.raid.sent > 0
		"JAR_FULL": return g.beautiful
		"FIRST_HOUSE": return g.mossy._families() > 0
		"COTTAGE": return g.mossy.home()
		"GOOD_NIGHT": return g.scenery.town.cottage._asleep >= 0.0
		"PIP": return g.mossy.helper.hired
		"STREET": return g.mossy.broom
		"RICH": return g.magic >= 100000
		"EVERYTHING": return g.bought_share() >= 1.0
	return false

func earn(id: String) -> void:
	if had.has(id):
		return
	had[id] = int(Time.get_unix_time_from_system())
	_queue.append(id)
	var file := FileAccess.open(_file, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(had))
	if _steam != null:
		_steam.call("setAchievement", id)
		_steam.call("storeStats")

func _process(delta: float) -> void:
	if game == null or game.menu.at_title():
		_card.visible = false
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 1.0
		if game.autosave and game.intro == null and not game.replay:
			for row: Array in ALL:
				if not had.has(row[0]) and so(row[0]):
					earn(row[0])
	var room: bool = not game.engaged() and game.intro == null and game.spell == null and game._ending == null and not game.overview.visible
	if _age > SHOWN and room and not _queue.is_empty():
		_show(_queue.pop_front())
	_age += delta
	_card.visible = _age < SHOWN and room
	if not _card.visible:
		return
	_card.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var out := maxf(1.0 - smoothstep(0.0, 0.35, _age), smoothstep(SHOWN - 0.4, SHOWN, _age))
	_card.position = Vector2(16.0 - out * (_card.size.x + 30.0), screen.y - _card.size.y - 16.0)

func _show(id: String) -> void:
	for node in _row.get_children():
		_row.remove_child(node)
		node.queue_free()
	for row: Array in ALL:
		if row[0] == id:
			_row.add_child(Medal.new(row[3], true, 66.0))
			var words := Look.column(-3)
			words.alignment = BoxContainer.ALIGNMENT_CENTER
			words.add_child(Look.words("A deed done", 15, Look.heavy(), Look.GOLD))
			words.add_child(Look.words(row[1], 21, Look.title()))
			words.add_child(Look.words(row[2], 15, null, Look.QUIET))
			_row.add_child(words)
	_age = 0.0
	game.sfx.play("chime", 1.35, -5.0)

## All of them, for the menu.
func page(rows: Control) -> void:
	var count := Look.words("%d of %d done" % [ALL.filter(func(r: Array) -> bool: return had.has(r[0])).size(), ALL.size()], 17, null, Look.QUIET)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(count)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 7)
	rows.add_child(grid)
	for row: Array in ALL:
		var yes := had.has(row[0])
		var line := Look.row(9)
		line.custom_minimum_size = Vector2(243, 64)
		line.add_child(Medal.new(row[3], yes, 56.0))
		var words := Look.column(-4)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		for one: Array in [[row[1], 16, Look.bold(), Look.INK if yes else Look.QUIET], [row[2], 13, null, Look.QUIET]]:
			var l := Look.words(one[0], one[1], one[2], one[3])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 172
			l.add_theme_constant_override("line_spacing", -4)
			words.add_child(l)
		line.add_child(words)
		grid.add_child(line)
