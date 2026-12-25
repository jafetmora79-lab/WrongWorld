extends MeshInstance3D
## One ancient sign, moulded onto the stone it is carved in. Wash it with the
## sponge and the ink goes where the sponge goes.

const RADIUS := 1.3               # metres from the middle to the outer ring
const CELLS := 40
const SPONGE := 0.72              # how wide a sponge wipes, if nobody says
const HOLD := 3.5                 # seconds the lather lasts
const CREEP := 0.25               # how fast the curse fills in again beside its ink
const CLEAN := 0.82               # washed this far, the rest lets go by itself

var centre := Vector3.ZERO        # in the part's own space
var washed := 0.0                 # share of it that is clean, 0..1
var _right := Vector3.RIGHT
var _down := Vector3.BACK
var _ink := PackedFloat32Array()
var _foam := PackedFloat32Array()
var _image: Image
var _texture: ImageTexture
var _mat := ShaderMaterial.new()
var _inside := 0

func _init(part: Dictionary, i: int, picture: String, ink: Color, veil := false) -> void:
	centre = part.vertices[i]
	var up: Vector3 = part.normals[i].normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	_right = side
	_down = side.cross(up).normalized()
	mesh = _patch(part, up, 1.25 if veil else 0.035, 1.7 if veil else 1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = load("res://slice/sign.gdshader")
	_mat.render_priority = 2 if veil else 1
	_mat.set_shader_parameter("carving", load("res://assets/signs/%s.png" % picture))
	_mat.set_shader_parameter("ink", ink)
	_mat.set_shader_parameter("veil", 1.0 if veil else 0.0)
	material_override = _mat
	if veil:
		return
	_ink.resize(CELLS * CELLS)
	_ink.fill(1.0)
	_foam.resize(CELLS * CELLS)
	for n in _ink.size():
		_inside += int(_within(n))
	_image = Image.create_empty(CELLS, CELLS, false, Image.FORMAT_RG8)
	_image.fill(Color(1, 0, 0))
	_texture = ImageTexture.create_from_image(_image)
	_mat.set_shader_parameter("wash", _texture)

func _within(n: int) -> bool:
	return Vector2(n % CELLS + 0.5 - CELLS / 2.0, n / CELLS + 0.5 - CELLS / 2.0).length() < CELLS * 0.48

func _flat(at: Vector3) -> Vector2:
	return Vector2((at - centre).dot(_right), (at - centre).dot(_down))

## The part's own triangles around the point, lifted a finger's width.
func _patch(part: Dictionary, up: Vector3, lift: float, size: float) -> ArrayMesh:
	var index: PackedInt32Array = part.arrays[Mesh.ARRAY_INDEX]
	var vertices: PackedVector3Array = part.vertices
	var normals: PackedVector3Array = part.normals
	var reach := RADIUS * size
	var near := PackedByteArray()       # which points lie close enough to matter
	near.resize(vertices.size())
	var far := pow(reach * 1.5 + 1.0, 2.0)
	for v in vertices.size():
		near[v] = 1 if vertices[v].distance_squared_to(centre) < far else 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, index.size(), 3):
		var a := index[t]
		var b := index[t + 1]
		var c := index[t + 2]
		if near[a] + near[b] + near[c] == 0 or normals[a].dot(up) + normals[b].dot(up) + normals[c].dot(up) < 0.6:
			continue
		for v: int in [a, b, c]:
			st.set_normal(normals[v])
			st.set_uv(_flat(vertices[v]) / (reach * 2.0) + Vector2(0.5, 0.5))
			st.add_vertex(vertices[v] + normals[v] * lift)
	return st.commit()

## Buried it lies flat on the stone, under the lowest layer of the moss; once it
## is free it stands a finger proud, clear of the stone's own grain.
func rise(free: bool) -> void:
	_mat.set_shader_parameter("sunk", 0.0 if free else 0.02)

func fade(strength: float) -> void:
	_mat.set_shader_parameter("strength", clampf(strength, 0.0, 1.0))

## Wipes the ink around a spot (in the part's space) and leaves lather. Returns how
## much came off.
func wipe(at: Vector3, amount: float, wide := SPONGE) -> float:
	var spot := (_flat(at) / (RADIUS * 2.0) + Vector2(0.5, 0.5)) * CELLS
	var reach := wide / (RADIUS * 2.0) * CELLS
	var off := 0.0
	for y in range(maxi(int(spot.y - reach), 0), mini(ceili(spot.y + reach), CELLS)):
		for x in range(maxi(int(spot.x - reach), 0), mini(ceili(spot.x + reach), CELLS)):
			var gap := Vector2(x + 0.5, y + 0.5).distance_to(spot) / reach
			var n := y * CELLS + x
			if gap >= 1.0:
				continue
			var much := amount * minf((1.0 - gap) * 2.5, 1.0)
			var take := minf(_ink[n], much)
			_foam[n] = minf(_foam[n] + much * 1.6, 1.0)
			_ink[n] -= take
			_image.set_pixel(x, y, Color(_ink[n], _foam[n], 0))
			if _within(n):
				off += take
	_texture.update(_image)
	washed += off / _inside
	return off

## Time goes by: the lather sinks, and the curse creeps in where there is none.
func settle(delta: float, creeping: bool) -> void:
	var was := _ink.duplicate()
	var left := 0.0
	for n in _ink.size():
		_foam[n] = maxf(_foam[n] - delta / HOLD, 0.0)
		if not _within(n):
			continue
		if creeping and was[n] < 1.0 and _foam[n] < 0.25 and maxf(maxf(was[n - 1], was[n + 1]), maxf(was[n - CELLS], was[n + CELLS])) > 0.55:
			_ink[n] = minf(_ink[n] + delta * CREEP, 1.0)
		left += _ink[n]
	washed = 1.0 - left / _inside
	_push()

## The lather is gone, whatever ink is left stays.
func dry() -> void:
	_foam.fill(0.0)
	_push()

func _push() -> void:
	var bytes := PackedByteArray()
	bytes.resize(_ink.size() * 2)
	for n in _ink.size():
		bytes[n * 2] = int(_ink[n] * 255.0)
		bytes[n * 2 + 1] = int(_foam[n] * 255.0)
	_image = Image.create_from_data(CELLS, CELLS, false, Image.FORMAT_RG8, bytes)
	_texture.update(_image)

## Clear water runs down over it and takes the lather along.
func rinse() -> void:
	_foam.fill(1.0)
	_push()
	var tween := create_tween()
	tween.tween_method(func(f: float) -> void: _mat.set_shader_parameter("rinse", f), 0.0, 1.25, 1.0).set_delay(0.25)
	tween.tween_callback(func() -> void:
		dry()
		_mat.set_shader_parameter("rinse", 0.0))

## Nothing left but the old carving, and the gold the keepers laid in it.
func finish(quiet := false) -> void:
	washed = 1.0
	_mat.set_shader_parameter("gilt", 1.0)
	_ink.fill(0.0)
	_push()
	if quiet or not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_method(func(f: float) -> void: _mat.set_shader_parameter("flash", f), 1.0, 0.0, 0.9)
