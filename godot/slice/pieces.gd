extends MultiMeshInstance3D
## The moss you see flying is the moss you get: one piece for every unit that goes
## into your bag. A very big bite flies in bigger pieces, never in more moss than there is.

const Pat := preload("res://slice/pat.gd")
const MOST := 300                 # in the air at once
const EACH := 26                  # from one bite
const SIZE := 1.15

var game: Node
var flown := 0.0                  # units shown so far, for the tests
var _list: Array = []             # {from, to, age, life, size, colour, turn, bow}
var _owed := 0.0                  # less than one piece, kept for the next bite

func setup(owner_game: Node) -> void:
	game = owner_game
	top_level = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = Pat.crumb(1)
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = Pat.stuff(Color(0, 0, 0, 0), 0.4)     # a little bright, so you can follow them in the shade
	custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## `to` gives the place it is going, asked again on the way: your hands move.
func fly(amount: float, from: Array, purple: Array, at: Vector3, to: Callable, quick := 0.42, wind: Node3D = null, blast := Vector3.ZERO) -> void:
	if amount <= 0.0:
		return
	_owed += amount
	var many := mini(int(_owed), mini(EACH, MOST - _list.size()))
	if many < 1:
		return
	var whole := floorf(_owed)
	_owed -= whole
	flown += whole
	for n in many:
		var k := randi() % from.size() if not from.is_empty() else -1
		var start: Vector3 = from[k] if k >= 0 else at + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		_list.append({"wind": wind, "from": start, "to": to, "age": -randf() * 0.12, "life": quick * randf_range(0.85, 1.25), "size": SIZE * pow(whole / many, 1.0 / 3.0) * randf_range(0.8, 1.2),
			"colour": Color(1.0, 0.24, 6.0) if k >= 0 and k < purple.size() and purple[k] else Color(0.85, 0.95, 0.85).lerp(Color(1.25, 1.15, 1.0), randf()),
			"turn": Vector3(randf() * TAU, randf() * TAU, randf() * TAU), "bow": Vector3(randf_range(-0.35, 0.35), randf_range(0.1, 0.7), randf_range(-0.35, 0.35)) if blast == Vector3.ZERO else _thrown(start - at, blast)})

## Knocked off by water: away from where it hit, and out from the stone, before it comes to you.
func _thrown(off: Vector3, blast: Vector3) -> Vector3:
	var flat := off.slide(blast) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
	return flat.normalized() * randf_range(0.8, 2.4) + blast * randf_range(1.0, 2.8)

## Loose crumbs that trail after a torn sheet: bits of the moss it carries, not more of it.
func crumbs(many: int, from: Array, to: Callable, quick: float, wind: Node3D = null, blast := Vector3.ZERO) -> void:
	many = mini(many, MOST - _list.size() - EACH)
	if from.is_empty():
		return
	for n in many:
		var start: Vector3 = from[randi() % from.size()] + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
		_list.append({"wind": wind, "from": start, "to": to, "age": -randf() * 0.3, "life": quick * randf_range(0.9, 1.4), "size": SIZE * randf_range(0.16, 0.34),
			"colour": Color(0.95, 0.95, 0.8), "turn": Vector3(randf() * TAU, randf() * TAU, randf() * TAU),
			"bow": _thrown(Vector3.ZERO, blast) * 0.8 if blast != Vector3.ZERO else Vector3.UP * 0.3})

func flying() -> int:
	return _list.size()

func _process(delta: float) -> void:
	if _list.is_empty():
		if multimesh.visible_instance_count > 0:
			multimesh.visible_instance_count = 0
		return
	delta = minf(delta, 0.05)
	var n := 0
	var still: Array = []
	for one: Dictionary in _list:
		one.age += delta
		var t: float = one.age / one.life
		if t >= 1.0:
			continue
		still.append(one)
		var f := clampf(t, 0.0, 1.0)
		var go := f * f * (1.6 - 0.6 * f)          # it tears loose, then comes ever faster
		var at: Vector3
		if one.wind != null:                       # round and round, down the whirlwind
			at = one.wind.ride(one.from, f)
		else:
			at = (one.from as Vector3).lerp(one.to.call(), go) + (one.bow as Vector3) * sin(f * PI)
		var size: float = one.size * smoothstep(0.0, 0.12, f + 0.04) * lerpf(1.0, 0.45, smoothstep(0.7, 1.0, f))
		if one.wind != null:                       # small enough for the barrel by the time it is there
			size *= lerpf(1.5, 0.42, smoothstep(0.1, 0.95, f)) / lerpf(1.0, 0.45, smoothstep(0.7, 1.0, f))
		multimesh.set_instance_transform(n, Transform3D(Basis.from_euler(one.turn + Vector3(f * 5.0, f * 3.0, 0)).scaled(Vector3.ONE * size), at))
		multimesh.set_instance_color(n, one.colour)
		n += 1
	_list = still
	multimesh.visible_instance_count = n
