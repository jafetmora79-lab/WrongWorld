extends Control
## A true map of the valley: a second camera looking straight down, drawn in a
## frame with markers on top. On it the guardian's growth shows red, and what
## you have cleaned shows green, as it happens. His head is at the top.

const Look := preload("res://slice/look.gd")
const MIDDLE := Vector2(5, -32)      # world x, z at the centre of the map
const SPAN := Vector2(200, 245)      # metres across and down
const PIXELS := Vector2i(520, 637)
const PAINT := 1 << 19               # the render layer only the map sees
const EVERY := 0.6             # seconds at least between two looks at him
const LATEST := 4.0            # and at most

var game: Node
var source: SubViewport
var _seen := -1
var _idle := 0.0
var named := false                   # the big map writes names
var can_turn_now: Array = []
var _wait := 0.0

## Give `shared` to make a second view of the same picture.
func setup(owner_game: Node, shared: SubViewport = null) -> void:
	game = owner_game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	source = shared if shared != null else _camera()

func _camera() -> SubViewport:
	var view := SubViewport.new()
	view.size = PIXELS
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	game.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SPAN.y
	camera.far = 700.0
	camera.cull_mask = 1 | PAINT
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("35502a")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("b9c4dc")
	sky.ambient_light_energy = 0.8
	camera.environment = sky
	view.add_child(camera)
	var from := Vector3(MIDDLE.x, 350, MIDDLE.y)
	camera.look_at_from_position(from, from + Vector3.DOWN, Vector3(0, 0, 1))
	camera.make_current()
	return view

## Where a place in the world falls on this view.
func spot(world: Vector3) -> Vector2:
	return Vector2(0.5 + (MIDDLE.x - world.x) / SPAN.x, 0.5 + (MIDDLE.y - world.z) / SPAN.y) * size

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_idle += EVERY
		# drawing the whole of him again is dear: only when he looks different
		var now: int = game.hand.changes
		if now != _seen or game.turning >= 0 or _idle >= LATEST:
			_seen = now
			_idle = 0.0
			source.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _draw() -> void:
	if game == null:
		return
	draw_texture_rect(source.get_texture(), Rect2(Vector2.ZERO, size), false)
	for at: Vector3 in game.cauldrons:
		draw_circle(spot(at), 2.5 if not named else 4.0, Color("9dff8a"))
	var close: int = game.stands.nearest(game.player.global_position)
	for n: int in game.stands.spots.size():
		_mark(game.stands.spots[n][0], Look.GOLD, "Bodkin's" if n == close else "")
	_mark(game.scenery.wizard.global_position, Look.RUNE, "Wizard", 19.0)
	for key: String in game.mossy.owners.waiting:      # a parcel with your name on it
		var at := spot(game.mossy.homes[key].home.at)
		var r := 4.0 if not named else 6.5
		draw_rect(Rect2(at - Vector2(r + 1.5, r + 1.5), Vector2.ONE * (r + 1.5) * 2.0), Color(0.1, 0.05, 0.02, 0.8))
		draw_rect(Rect2(at - Vector2(r, r), Vector2.ONE * r * 2.0), Color("ff7f9e"))
		draw_rect(Rect2(at - Vector2(r * 0.25, r), Vector2(r * 0.5, r * 2.0)), Color("fff0b8"))
		draw_rect(Rect2(at - Vector2(r, r * 0.25), Vector2(r * 2.0, r * 0.5)), Color("fff0b8"))
	if game.guardian == 1:
		_mark(Vector3(25, 0, -124), Color(0, 0, 0, 0), "Town")
	for a: int in can_turn_now:
		draw_arc(spot(game.hand.centre(a)), 9.0, 0.4, TAU - 0.4, 20, Color.WHITE, 3.0)
	# you, pointing the way you face
	var here := spot(game.player.global_position)
	var ahead: Vector3 = -game.player.global_basis.z
	var way := Vector2(-ahead.x, -ahead.z).normalized()
	var side := way.orthogonal()
	var big := 9.0 if not named else 14.0
	var arrow := PackedVector2Array([here + way * big, here - way * big * 0.6 + side * big * 0.6, here - way * big * 0.6 - side * big * 0.6])
	draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(0.1, 0.06, 0.04), 1.5)

func _mark(world: Vector3, colour: Color, label: String, drop := 0.0) -> void:
	var at := spot(world)
	if colour.a > 0.0:
		draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), colour)
		draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color(0.1, 0.06, 0.04), false, 1.0)
	if named:
		var font := Look.bold()
		draw_string_outline(font, at + Vector2(7, 5 + drop), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.1, 0.06, 0.04))
		draw_string(font, at + Vector2(7, 5 + drop), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Look.INK)
