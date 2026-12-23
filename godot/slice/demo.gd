extends Node
## Only in builds exported with the "demo" feature: a prepared state for watching
## the right arm trial region and the turning. You start on the arm; 0 takes you
## back there, keys 1 to 6 turn a part (again to turn it back).

var game: Node
var _hint := Label.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	game.autosave = false
	for a in [0, 1, 3, 4, 5]:  # the right arm is left as it is, to try
		_clean(a, 0.8)
	game.power = 100000
	game.magic = 3000
	for id in ["sprint", "sprint2", "boots", "climb1", "climb2", "climb3", "spider", "grapple", "legs", "quick1", "gloves", "scraper", "connection"]:
		game.owned[id] = true
	game.tool = 0
	game.workshop_seen = true
	game.refresh()
	get_tree().create_timer(0.3).timeout.connect(_to_arm)  # once his stone can be felt
	var layer := CanvasLayer.new()
	add_child(layer)
	_hint.text = "TRIAL: the right arm.  Mouse wheel: hands, gloves, scraper.  Something is buried under the crust nearby.\n0: back to the arm.   1 to 6: turn a hand, arm or leg.   Click to start."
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

## On top of the forearm, a few steps from the buried mark, looking at it.
func _to_arm() -> void:
	var at: Vector3 = game.region.spot()
	game.player.let_go()
	# stand on whatever is on top a few steps back from it
	var over := at + Vector3(0, 25, -4.0)
	var hit: Dictionary = game.ray(over, over + Vector3.DOWN * 45.0)
	var stand: Vector3 = hit.position if not hit.is_empty() else at
	game.player.position = stand + Vector3(0, 0.6, 0)
	game.player.velocity = Vector3.ZERO
	game.player.rotation.y = PI
	var eye: Vector3 = game.player.position + Vector3(0, 1.6, 0)
	game.player.camera.rotation = Vector3(atan2(at.y - eye.y, Vector2(at.x - eye.x, at.z - eye.z).length()), 0, 0)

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
		if event.physical_keycode == KEY_0:
			_to_arm()
		var a: int = event.physical_keycode - KEY_1
		if a >= 0 and a < 6 and not game.shop.visible:
			get_viewport().set_input_as_handled()
			game.turn(a)
