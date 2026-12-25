extends Control
## The restoration map (M): what is done, what is still buried, what comes next.

const Look := preload("res://slice/look.gd")
const MapView := preload("res://slice/map.gd")

var game: Node
var _text := RichTextLabel.new()
var _map := MapView.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	theme = Look.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.plate("panel", 36))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(panel)
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(650, 0)
	_text.add_theme_font_override("bold_font", Look.title())
	_text.add_theme_constant_override("table_v_separation", 7)
	_text.add_theme_constant_override("table_h_separation", 26)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	_map.named = true
	_map.custom_minimum_size = Vector2(440, 539)
	_map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_map.setup(game, game._map.source)
	row.add_child(_map)
	row.add_child(_text)

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()

func refresh() -> void:
	var hand: Node3D = game.hand
	var all: Vector2i = game.features.total_tally()
	var quiet := "[color=#a9afa0]%s[/color]"
	var lines := ["[font_size=32][b]%s[/b][/font_size]" % hand.title(),
		"[color=#93e25c]%d%% restored[/color]    %d of %d secrets    %d of %d lost things\n" % [int(hand.overall() * 100.0), all.x, all.y, game.surprise.lost_count(), game.surprise.lost_all()], "[table=4]"]
	for heading in ["Area", "Restored", "Secrets", "Next"]:
		lines.append("[cell]" + quiet % heading + "[/cell]")
	for a in hand.AREAS.size():
		var found: Vector2i = game.features.tally(a)
		var share := int(hand.area_share(a) * 100.0)
		var colour := "93e25c" if game.done(a) else "f7f0dd" if share > 0 else "a9afa0"
		lines.append("[cell]%s[/cell][cell][color=#%s]%d%%[/color][/cell][cell]%d / %d[/cell][cell]%s[/cell]" % [hand.AREAS[a].name if game.done(a) else hand.full_name(a), colour, share, found.x, found.y, quiet % game.next_step(a)])
	lines.append("[/table]")
	lines.append("\n[font_size=22][b]The town[/b][/font_size]   " + quiet % ("%d of %d rebuilt" % [game.village.stage, game.village.STAGES.size()]))
	for k in game.village.stage:
		lines.append("%s  %s" % [game.village.STAGES[k].name, quiet % game.village.STAGES[k].text])
	var upcoming: Dictionary = game.village.next()
	if not upcoming.is_empty():
		lines.append(quiet % ("Next: %s, when %d areas are restored" % [upcoming.name.to_lower(), upcoming.at] if upcoming.at > 1 else "Next: %s, when one area is restored" % upcoming.name.to_lower()))
	lines.append("\n[color=#e8604c]Red[/color] is still cursed, [color=#93e25c]green[/color] is clean.      " + quiet % game.Controls.tell("{M} closes the map"))
	_text.text = "\n".join(lines)
