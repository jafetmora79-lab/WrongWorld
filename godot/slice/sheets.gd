extends MultiMeshInstance3D
## The moss coat coming off in torn sheets. A sheet starts exactly where moss was just
## cleaned, as big as what was cleaned, and then does what the tool does to it:
##
##   BLAST    water gets under its edge, rolls it back and blows it away
##   SUCK     the near edge lifts, it stretches toward the nozzle, snaps off and goes in
##   SPIRAL   the same, but round and round a tornado
##   GUST     the wind rolls it over the ground, then carries it to the staff
##   RISE     it floats off whole, hangs there, and is drawn down a stream into the staff

enum { BLAST, SUCK, SPIRAL, GUST, RISE }

const MOST := 48
const LIMIT := [18, 32, 48]       # in the air at once, by picture quality
const LAYERS := [-0.12, 0.0, 0.33, 0.66, 1.0]
const CUTS := 7
const THICK := 0.30               # metres, as the coat is

var game: Node
var arrived := 0.0                # counts up as they reach a nozzle or a staff; handling.gd makes it gulp
var _list: Array = []

func setup(owner_game: Node) -> void:
	game = owner_game
	top_level = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _flap()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://slice/sheet.gdshader")
	material_override = mat
	custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _flap() -> ArrayMesh:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for layer: float in LAYERS:
		for z in CUTS + 1:
			for x in CUTS + 1:
				tool_.set_uv2(Vector2(layer, 0))
				tool_.set_normal(Vector3.UP)
				tool_.add_vertex(Vector3(2.0 * x / CUTS - 1.0, 0, 2.0 * z / CUTS - 1.0))
		for z in CUTS:
			for x in CUTS:
				var a := base + z * (CUTS + 1) + x
				for i: int in [a, a + 1, a + CUTS + 1, a + 1, a + CUTS + 2, a + CUTS + 1]:
					tool_.add_index(i)
		base += (CUTS + 1) * (CUTS + 1)
	return tool_.commit()

func room() -> int:
	return LIMIT[game.quality.level] - _list.size()

func flying() -> int:
	return _list.size()

## `got` is what a scrape gave back. `at` is where the tool struck, `way` which way it pushes.
## Gives back how many sheets went up: none, if there are enough in the air.
func tear(how: int, many: int, got: Dictionary, at: Vector3, way: Vector3, to: Callable, wind: Node3D = null, force := 1.0) -> int:
	var from: Array = got.points
	many = mini(many, mini(room(), from.size()))
	if many < 1 or got.area <= 0.0:
		return 0
	var size := clampf(sqrt(got.area / many) * 0.92, 0.34, 3.0)
	# spread over what was cleaned: each next one as far as can be from those before it
	var chosen: Array[int] = [randi() % from.size()] as Array[int]
	if many == 1:
		var middle := Vector3.ZERO
		for p: Vector3 in from:
			middle += p / from.size()
		for k in from.size():
			if from[k].distance_squared_to(middle) < from[chosen[0]].distance_squared_to(middle):
				chosen[0] = k
	while chosen.size() < many:
		var best := 0
		var far := -1.0
		for k in from.size():
			var near := INF
			for c in chosen:
				near = minf(near, from[k].distance_squared_to(from[c]))
			if near > far:
				far = near
				best = k
		chosen.append(best)
	for c in chosen:
		var start: Vector3 = from[c]
		var up: Vector3 = got.normals[c]
		var off := start - at
		var out := (way.normalized().slide(up) * 1.2 + off.slide(up).limit_length(1.0) * 0.8 + Vector3.UP.slide(up) * 0.35 + up.cross(way).normalized() * randf_range(-0.6, 0.6)).slide(up)
		if how in [SUCK, SPIRAL]:                    # its hinge is the edge furthest from the nozzle
			out = (start - (to.call() as Vector3)).slide(up)
		if out.length() < 0.05:
			out = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD)
		out = out.normalized()
		var wait := 0.0
		var life := 1.0
		match how:
			BLAST: life = randf_range(1.15, 1.45)
			SUCK: life = randf_range(0.6, 0.75)
			SPIRAL: life = randf_range(0.85, 1.05)
			GUST:
				wait = clampf((start - at).dot(way.normalized()) * 0.045 + 0.12, 0.0, 0.4)
				life = randf_range(1.05, 1.3)
			RISE:
				wait = clampf(off.length() * 0.03, 0.0, 0.25)
				life = randf_range(1.2, 1.4)
		_list.append({"how": how, "from": start, "up": up, "out": out, "to": to, "wind": wind, "size": size * randf_range(0.88, 1.15),
			"age": -wait, "life": life, "own": randf(), "purple": 1.0 if c < got.colours.size() and got.colours[c] else 0.0,
			"force": force * randf_range(0.8, 1.2), "side": randf_range(-1.0, 1.0)})
	return many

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
			if one.how != BLAST:
				arrived += 1.0
			continue
		still.append(one)
		_place(n, one, maxf(t, 0.0))
		n += 1
	_list = still
	multimesh.visible_instance_count = n

func _place(n: int, one: Dictionary, t: float) -> Transform3D:
	var up: Vector3 = one.up
	var out: Vector3 = one.out
	var right := up.cross(out)
	var turn := Basis(right, up, out)
	var at: Vector3 = one.from + up * 0.06
	var size: float = one.size
	var long := 1.0                                  # stretched along its own length
	var roll := 0.0
	var thick := THICK
	match one.how:
		BLAST:
			# the water gets under the near edge and rolls it back; then it lets go
			var peel := clampf(t / 0.30, 0.0, 1.0)
			roll = 2.0 * peel * peel * (3.0 - 2.0 * peel)
			var s: float = maxf(t - 0.17, 0.0) * one.life
			at += (out * 5.0 + up * 3.6 + right * one.side * 1.6) * one.force * s + Vector3.DOWN * 7.0 * s * s
			turn = Basis(right, s * 5.0 * one.force) * Basis(up, one.side * s * 2.0) * turn
			roll = lerpf(roll, 0.5 + one.own * 0.7, smoothstep(0.3, 0.6, t))
			var home := smoothstep(0.60, 1.0, t)
			at = at.lerp(one.to.call(), home * home)
			size *= lerpf(1.0, 0.14, home)
		SUCK, SPIRAL:
			var loose := 0.26 if one.how == SUCK else 0.2
			var peel := clampf(t / loose, 0.0, 1.0)
			var f := clampf((t - loose) / (1.0 - loose), 0.0, 1.0)
			var toward: Vector3 = ((one.to.call() as Vector3) - at).normalized()
			roll = 1.5 * peel * peel
			long = 1.0 + 0.55 * peel * (1.0 - f)     # strands hold, stretch, and snap
			at += (up * 0.35 + toward * 0.5) * peel * peel
			if f > 0.0:
				at = one.wind.ride(at, f)
				turn = Basis(right, f * 4.0) * Basis(up, (f * 9.0 if one.how == SPIRAL else f * 2.5) + one.side) * turn
				roll = lerpf(1.5, 4.6, f)
				size *= lerpf(1.0, 0.09, smoothstep(0.05, 0.95, f))
		GUST, RISE:
			var gust: bool = one.how == GUST
			var first := 0.40
			var f := clampf((t - first) / (1.0 - first), 0.0, 1.0)
			var e := clampf(t / first, 0.0, 1.0)
			if gust:                                 # bowled over and over along the stone
				at += out * 3.2 * e * e + up * (sin(e * PI) * 0.6 + e * 1.3)
				turn = Basis(right, e * 5.0 + f * 6.0) * turn
				roll = lerpf(0.0, 2.2, e)
			else:                                    # lifted whole, slowly, then faster
				var high: float = 1.3 + size * 0.7
				at += (up * 0.65 + Vector3.UP * 0.35) * high * e * e * (3.0 - 2.0 * e)
				turn = Basis(right, sin(e * 2.6 + one.own * 6.0) * 0.28 * e) * Basis(up, one.side * e * 0.9 + f * 7.0) * turn
				roll = 0.9 * e + sin(one.age * 7.0 + one.own * 6.0) * 0.15 * e
			if f > 0.0:
				at = one.wind.ride(at, f)
				roll = lerpf(roll, 4.8, f)
				size *= lerpf(1.0, 0.06, smoothstep(0.0, 0.95, f))
	turn = turn.orthonormalized() * Basis.from_scale(Vector3(size, size, size * long))
	var there := Transform3D(turn, at)
	multimesh.set_instance_transform(n, there)
	multimesh.set_instance_custom_data(n, Color(maxf(roll, 0.0), one.own, one.purple, thick * minf(1.0, size / one.size + 0.1)))
	return there
