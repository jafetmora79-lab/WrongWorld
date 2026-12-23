extends Control
## A small map of him, coloured by how clean each area is.

var giant: Node3D
var can_turn_now: Array = []

const MOSS := Color(0.23, 0.36, 0.12)
const STONE := Color(0.83, 0.66, 0.42)
# area -> shapes, drawn with his head at the top
const SHAPES := [
	[Rect2(126, 118, 24, 22)], [Rect2(10, 118, 24, 22)],
	[Rect2(120, 52, 22, 64)], [Rect2(18, 52, 22, 64)],
	[Rect2(84, 122, 24, 82)], [Rect2(52, 122, 24, 82)],
	[Rect2(48, 48, 64, 70)], [Rect2(62, 6, 36, 38)],
]

# the turtle from above, his head at the top
const TURTLE := [
	[Rect2(116, 40, 30, 44)], [Rect2(14, 40, 30, 44)],
	[Rect2(116, 138, 30, 44)], [Rect2(14, 138, 30, 44)],
	[Rect2(48, 54, 64, 58)], [Rect2(48, 112, 64, 58)],
	[Rect2(62, 10, 36, 40)],
]

func _draw() -> void:
	if giant == null:
		return
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.16, 0.1, 0.08, 0.72)
	back.border_color = Color("c99b55")
	back.set_border_width_all(2)
	back.set_corner_radius_all(10)
	draw_style_box(back, Rect2(Vector2.ZERO, size))
	var shapes: Array = TURTLE if giant.AREAS.size() == TURTLE.size() else SHAPES
	for a in shapes.size():
		var share: float = giant.area_share(a)
		for r: Rect2 in shapes[a]:
			draw_rect(r, MOSS)
			# restored from the bottom up
			var h := r.size.y * share
			draw_rect(Rect2(r.position + Vector2(0, r.size.y - h), Vector2(r.size.x, h)), STONE)
			draw_rect(r, Color("fff2d8") if share >= 0.999 else Color(0, 0, 0, 0.6), false, 2.0)
		if a in can_turn_now:
			var c: Vector2 = shapes[a][0].get_center()
			draw_arc(c, 8.0, 0.4, TAU - 0.4, 16, Color.WHITE, 3.0)
