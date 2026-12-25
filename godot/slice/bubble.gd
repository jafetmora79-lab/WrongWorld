extends CanvasLayer
## Words over people's heads. Two at most, small, and out of the way of everything else.

const Look := preload("res://slice/look.gd")
const FAR := 11.0                     # metres you can hear them from
const WIDE := 270.0

var game: Node
var _said: Array = []                 # {who, box, label, left, age, text}
var _root := Control.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 0                             # under everything the game tells you itself
	_root.theme = Look.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for n in 2:
		var box := PanelContainer.new()
		var back := Look.box(Color("f6ead0"), 14, 0.0)
		back.content_margin_left = 14
		back.content_margin_right = 14
		back.content_margin_top = 7
		back.content_margin_bottom = 8
		back.shadow_color = Color(0.1, 0.06, 0.02, 0.28)
		back.shadow_size = 5
		back.shadow_offset = Vector2(0, 2)
		box.add_theme_stylebox_override("panel", back)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Look.words("", 18, Look.bold(), Look.PEN)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
		var tail := Polygon2D.new()
		tail.polygon = PackedVector2Array([Vector2(-8, -1), Vector2(8, -1), Vector2(0, 11)])
		tail.color = Color("f6ead0")
		box.add_child(tail)
		box.visible = false
		_root.add_child(box)
		_said.append({"who": null, "box": box, "label": label, "tail": tail, "left": 0.0, "age": 0.0})

## True if there was room for it. It says how long it stays up.
func tell(who: Node3D, text: String) -> float:
	if quiet() or who.global_position.distance_to(game.player.global_position) > FAR:
		return 0.0
	var free := _said.filter(func(s: Dictionary) -> bool: return s.who == null or s.who == who)
	if free.is_empty():
		return 0.0
	var s: Dictionary = free[0]
	for other: Dictionary in free:
		if other.who == who:
			s = other
	s.who = who
	s.age = 0.0
	s.left = clampf(1.2 + text.length() * 0.062, 2.0, 6.0)
	s.label.text = text
	var long: float = Look.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 4.0
	s.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long > WIDE else TextServer.AUTOWRAP_OFF
	s.label.custom_minimum_size = Look.bold().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 18) + Vector2(4, 0) if long > WIDE else Vector2(long, 0)
	s.label.custom_minimum_size.x = WIDE if long > WIDE else long
	s.box.modulate.a = 0.0
	return s.left

func hush(who: Node3D) -> void:
	for s: Dictionary in _said:
		if s.who == who:
			s.left = minf(s.left, 0.2)

func quiet() -> bool:
	return game.engaged() or game._ending != null or game.intro != null or game.spell != null or not game.hud.visible

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var screen := _root.get_viewport_rect().size
	for s: Dictionary in _said:
		if s.who == null:
			continue
		s.age += delta
		s.left -= delta
		if s.left <= 0.0 or not is_instance_valid(s.who) or camera == null:
			s.who = null
			s.box.visible = false
			continue
		var over: Vector3 = s.who.at("Head") + Vector3.UP * 0.52 * s.who.scale.y
		var far := camera.global_position.distance_to(over)
		s.box.visible = not camera.is_position_behind(over) and far < FAR + 3.0 and not quiet()
		if not s.box.visible:
			continue
		s.box.reset_size()
		var size_: float = clampf(1.12 - far * 0.035, 0.74, 1.0)
		var wide: Vector2 = s.box.size * size_
		var spot := camera.unproject_position(over)
		if spot.x < -40.0 or spot.x > screen.x + 40.0 or spot.y > screen.y or spot.y < -160.0:
			s.box.visible = false
			continue
		var pop := 1.0 + 0.10 * sin(minf(s.age / 0.22, 1.0) * PI)
		s.box.scale = Vector2.ONE * size_ * pop
		var left := clampf(spot.x - wide.x * 0.5, 12.0, screen.x - wide.x - 12.0)
		var top := 144.0 if left < 250.0 else 220.0 if left + wide.x > screen.x - 215.0 else 90.0      # clear of the boards in the corners
		s.box.position = Vector2(left, clampf(spot.y - wide.y - 12.0 * size_, top, screen.y - wide.y - 150.0)).round()
		s.tail.position = Vector2(clampf((spot.x - s.box.position.x) / size_, 20.0, s.box.size.x - 20.0), s.box.size.y)
		s.box.modulate.a = minf(minf(s.age / 0.15, s.left / 0.25), 1.0) * clampf((FAR + 3.0 - far) / 2.0, 0.0, 1.0)
	# two at once never lie over each other
	var a: Control = _said[0].box
	var b: Control = _said[1].box
	if a.visible and b.visible:
		var ra := Rect2(a.position, a.size * a.scale).grow(4.0)
		var rb := Rect2(b.position, b.size * b.scale)
		if ra.intersects(rb):
			var up := b if _said[1].age < _said[0].age else a
			var low := a if up == b else b
			up.position.y = maxf(low.position.y - up.size.y * up.scale.y - 14.0, 8.0)
