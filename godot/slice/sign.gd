extends MeshInstance3D
## One ancient sign, moulded onto the stone it is carved in. Wash it with the
## sponge and the ink goes where the sponge goes.

const RADIUS := 1.3               # metres from the middle to the outer ring
const CELLS := 40
const SPONGE := 0.72              # how wide the sponge wipes
const CLEAN := 0.82               # washed this far, the rest lets go by itself

var centre := Vector3.ZERO        # in the part's own space
var washed := 0.0                 # share of it that is clean, 0..1
var _right := Vector3.RIGHT
var _down := Vector3.BACK
var _ink := PackedFloat32Array()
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
	for n in _ink.size():
		_inside += int(_within(n))
	_image = Image.create_empty(CELLS, CELLS, false, Image.FORMAT_R8)
	_image.fill(Color.WHITE)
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

## Wipes the ink around a spot (in the part's space) for this long. Returns how
## much came off.
func wipe(at: Vector3, amount: float) -> float:
	var spot := (_flat(at) / (RADIUS * 2.0) + Vector2(0.5, 0.5)) * CELLS
	var reach := SPONGE / (RADIUS * 2.0) * CELLS
	var off := 0.0
	for y in range(maxi(int(spot.y - reach), 0), mini(ceili(spot.y + reach), CELLS)):
		for x in range(maxi(int(spot.x - reach), 0), mini(ceili(spot.x + reach), CELLS)):
			var gap := Vector2(x + 0.5, y + 0.5).distance_to(spot) / reach
			var n := y * CELLS + x
			if gap >= 1.0 or _ink[n] <= 0.0:
				continue
			var take := minf(_ink[n], amount * minf((1.0 - gap) * 2.5, 1.0))
			_ink[n] -= take
			_image.set_pixel(x, y, Color(_ink[n], 0, 0))
			if _within(n):
				off += take
	if off > 0.0:
		_texture.update(_image)
		washed += off / _inside
	return off

## Nothing left but the old carving. `shine` is what a kindly sign keeps.
func finish(shine: float, quiet := false) -> void:
	washed = 1.0
	_ink.fill(0.0)
	_image.fill(Color.BLACK)
	_texture.update(_image)
	_mat.set_shader_parameter("after", shine)
	if quiet or not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_method(func(f: float) -> void: _mat.set_shader_parameter("flash", f), 1.0, 0.0, 0.9)
