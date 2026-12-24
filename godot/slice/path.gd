extends RefCounted
## A way over the valley floor for someone on foot, round the guardian, the
## houses and the trees.

const CELL := 2.5
const FROM := Vector2(-110, -110)
const SIZE := Vector2i(88, 88)
const BLOCKS := 3                 # the ground and whatever stands on it

## Corners to walk through from `a` to `b`, ending at `b`.
static func find(world: World3D, a: Vector3, b: Vector3) -> Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, SIZE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := world.direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CELL, 1.2, CELL)
	query.shape = box
	query.collision_mask = BLOCKS
	for x in SIZE.x:
		for y in SIZE.y:
			query.transform = Transform3D(Basis.IDENTITY, _at(Vector2i(x, y), 1.4))
			grid.set_point_solid(Vector2i(x, y), not space.intersect_shape(query, 1).is_empty())
	var from := _cell(a)
	var to := _cell(b)
	for c: Vector2i in [from, to]:                # wherever he stands he can step off
		grid.set_point_solid(c, false)
	var cells := grid.get_id_path(from, to, true)
	var out: Array = []
	var last := 0
	while last < cells.size() - 1:                # straight on for as long as nothing is in the way
		var next := last + 1
		while next + 1 < cells.size() and _clear(grid, cells[last], cells[next + 1]):
			next += 1
		last = next
		out.append(_at(cells[last], b.y))
	if not out.is_empty() and cells[-1] == to:
		out.pop_back()
	out.append(b)
	return out

static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(((Vector2(at.x, at.z) - FROM) / CELL).floor()).clamp(Vector2i.ZERO, SIZE - Vector2i.ONE)

static func _at(c: Vector2i, y: float) -> Vector3:
	return Vector3(FROM.x + (c.x + 0.5) * CELL, y, FROM.y + (c.y + 0.5) * CELL)

static func _clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 3
	for n in steps + 1:
		if grid.is_point_solid(Vector2i((Vector2(a) + Vector2(0.5, 0.5)).lerp(Vector2(b) + Vector2(0.5, 0.5), float(n) / steps).floor())):
			return false
	return true
