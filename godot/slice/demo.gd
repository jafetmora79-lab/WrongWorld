extends Node
## Only in builds exported with the "demo" feature: a prepared state for watching
## the giant turn. Keys 1 to 6 turn a part straight away (again to turn it back).

var game: Node
var _hint := Label.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	game.autosave = false
	for a in 6:
		_clean(a, 0.8)
	game.power = 100000
	game.magic = 3000
	for id in ["sprint", "sprint2", "boots", "climb1", "climb2", "climb3", "spider", "grapple", "legs"]:
		game.owned[id] = true
	game.workshop_seen = true
	game.refresh()
	var layer := CanvasLayer.new()
	add_child(layer)
	_hint.text = "DEMO   1 right hand   2 left hand   3 right arm   4 left arm   5 right leg   6 left leg\nPress a number to turn it, again to turn it back.  Click to look around."
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_top = -70
	_hint.offset_bottom = -12
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 7)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hint)

## Cleans from the wrist or hip end, so a mossy end is left to watch it move.
func _clean(a: int, share: float) -> void:
	var hand = game.hand
	for label: String in hand.AREAS[a].parts:
		var part: Dictionary = hand.parts[label]
		var order: Array = range(part.vertices.size())
		order.sort_custom(func(x, y): return part.vertices[x].z < part.vertices[y].z)
		for i: int in order:
			if part.has[i] and part.side[i] == 0:
				if i % 64 == 0 and hand.clean_share(a, 0) >= share:
					return
				hand._clear(part, i, true)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var a: int = event.physical_keycode - KEY_1
		if a >= 0 and a < 6 and not game.shop.visible:
			get_viewport().set_input_as_handled()
			game.turn(a)
