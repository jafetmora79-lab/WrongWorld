extends Control
## The restoration map (M): what is done, what is still buried, what comes next.

const INK := Color("fff2d8")

var game: Node
var _text := RichTextLabel.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.17, 0.11, 0.08, 0.96)
	box.border_color = Color("c99b55")
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(panel)
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(700, 0)
	_text.add_theme_color_override("default_color", INK)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_text)

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()

func refresh() -> void:
	var hand: Node3D = game.hand
	var all: Vector2i = game.features.total_tally()
	var lines := ["[center][font_size=26]%s[/font_size]   %d%% restored   secrets %d of %d[/center]" % [hand.title(), int(hand.overall() * 100.0), all.x, all.y], "[table=4]"]
	lines.append("[cell][color=#c99b55]Area[/color]      [/cell][cell][color=#c99b55]Restored[/color]      [/cell][cell][color=#c99b55]Secrets[/color]      [/cell][cell][color=#c99b55]Next[/color][/cell]")
	for a in hand.AREAS.size():
		var found: Vector2i = game.features.tally(a)
		lines.append("[cell]%s      [/cell][cell]%d%%[/cell][cell]%d / %d[/cell][cell]%s[/cell]" % [hand.AREAS[a].name, int(hand.area_share(a) * 100.0), found.x, found.y, game.next_step(a)])
	lines.append("[/table]")
	lines.append("")
	lines.append("[color=#c99b55]Town[/color]  stage %d of %d" % [game.village.stage, game.village.STAGES.size()])
	for k in game.village.stage:
		lines.append("   %s: %s" % [game.village.STAGES[k].name, game.village.STAGES[k].text])
	var upcoming: Dictionary = game.village.next()
	if not upcoming.is_empty():
		lines.append("   Next, at %d restored areas: %s" % [upcoming.at, upcoming.name])
	lines.append("\n[center]M to close[/center]")
	_text.text = "\n".join(lines)
