extends Node3D
## The villain's tower, on the highest peak north of the valley. The gargoyles come from it
## and go home to it. It was not there before the curse, and its light goes out when the
## guardian wakes.

const Kit := preload("res://slice/kit.gd")
const PEAK := Vector3(-44, 0, -327)
const LOOKS_AT := Vector3(34, 0, -60)        # the town
const STONE := Color("5f5470")
const DARK := Color("3d3450")
const HORN := Color("5a4a52")
const GLOW := Color("c05cff")

var game: Node
var flare := 0.0                             # 1 as it sends them out
var _light := StandardMaterial3D.new()
var _halo := StandardMaterial3D.new()
var _bats := Node3D.new()
var _time := 0.0
var _lit := 1.0

func setup(owner_game: Node) -> void:
	game = owner_game
	position = Vector3(PEAK.x, game.scenery.upland(PEAK.x, PEAK.z) - 3.0, PEAK.z)
	rotation.y = atan2(LOOKS_AT.x - PEAK.x, LOOKS_AT.z - PEAK.z)
	_build()

## Where they fly out: before the eye.
func mouth() -> Vector3:
	return global_transform * Vector3(0, 50, 14)

func _build() -> void:
	var kit := Kit.new(66)
	kit.coarse = true
	kit.turned([Vector2(21, -16), Vector2(16, -4), Vector2(11.5, 3), Vector2(8.6, 8), Vector2(7.0, 13)], 11, Transform3D(), Color("4b4552"), Vector2.ONE, 0.16)
	for n in 7:                                  # crags about its foot
		var a := n * TAU / 7.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		kit.tube([out * 13.0 + Vector3(0, -9, 0), out * 12.0 + Vector3(0, 3, 0), out * (13.5 + n % 3) + Vector3(0, 9.0 + n % 3 * 3.5, 0)], [4.2, 2.6, 0.1], 6, kit.vary(Color("4b4552"), 0.12))
	# the shaft leans one way and then the other
	kit.tube([Vector3(0, 6, 0), Vector3(1.2, 18, 0), Vector3(-1.0, 31, 0), Vector3(0, 43, 0)], [6.6, 5.0, 4.3, 4.9], 12, STONE)
	for ring: Array in [[Vector3(1.0, 17, 0), 5.7], [Vector3(-1.0, 30.5, 0), 5.0], [Vector3(0, 41, 0), 5.6]]:
		kit.turned([Vector2(ring[1] - 0.8, -1.3), Vector2(ring[1] + 0.3, -0.5), Vector2(ring[1] + 0.3, 0.5), Vector2(ring[1] - 0.8, 1.3)], 12, Kit.put(ring[0]), DARK)
	for n in 5:                                  # ribs, like roots that climb it
		var a := n * TAU / 5.0 + 0.62
		var out := Vector3(cos(a), 0, sin(a))
		kit.tube([out * 10.5 + Vector3(0, 4, 0), out * 6.4 + Vector3(1.2, 18, 0), out * 5.0 + Vector3(-1.0, 31, 0), out * 6.6 + Vector3(0, 43, 0)], [1.7, 1.0, 0.8, 0.9], 6, DARK)
	# the chamber, wider than what carries it
	kit.turned([Vector2(4.6, 42), Vector2(8.0, 46), Vector2(8.5, 48), Vector2(8.2, 55), Vector2(9.2, 56.2), Vector2(9.2, 57.4), Vector2(7.6, 58)], 12, Transform3D(), STONE)
	for n in 10:                                 # claws round its rim
		var a := (n + 0.5) * TAU / 10.0
		var out := Vector3(cos(a), 0, sin(a))
		kit.tube([out * 8.8 + Vector3(0, 56, 0), out * 10.6 + Vector3(0, 58.5, 0), out * 10.0 + Vector3(0, 62.5, 0)], [0.95, 0.7, 0.03], 6, HORN)
	kit.tube([Vector3(0, 57, 0), Vector3(0.3, 64, 0), Vector3(0.2, 72, -0.4), Vector3(1.8, 79, -0.8), Vector3(5.0, 83, -1.0)], [8.3, 5.0, 2.5, 1.0, 0.04], 10, DARK)
	for x: float in [-1.0, 1.0]:                 # the horns he wears himself
		kit.tube([Vector3(x * 7.0, 51, 1), Vector3(x * 13.5, 53, 1), Vector3(x * 17.5, 60, 0), Vector3(x * 16.5, 69, -1), Vector3(x * 12.5, 76, -2)], [2.5, 2.3, 1.8, 1.0, 0.04], 9, HORN)
	# a turret hung on the side of it
	kit.tube([Vector3(4.6, 20, 1), Vector3(8.0, 24.5, 1.5), Vector3(8.6, 27, 1.5), Vector3(8.6, 33, 1.5)], [0.5, 2.0, 2.9, 2.9], 9, STONE)
	kit.tube([Vector3(8.6, 32.6, 1.5), Vector3(8.8, 37, 1.5), Vector3(9.8, 42, 1.4)], [3.7, 1.7, 0.03], 9, DARK)
	var body := MeshInstance3D.new()
	var stone: ShaderMaterial = Kit.material(0.0, 0.22).duplicate()
	stone.shader = Shader.new()                  # black against the haze, however far away it is
	stone.shader.code = (load("res://shaders/town.gdshader") as Shader).code.replace("render_mode ", "render_mode fog_disabled, ")
	body.mesh = kit.mesh(stone)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	_build_light()
	_build_bats()

func _build_light() -> void:
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light.disable_fog = true
	_light.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# an eye as wide as the wall, with a slit in it
	var wide := 6.0
	for n in 24:
		var xs := [lerpf(-wide, wide, n / 24.0), lerpf(-wide, wide, (n + 1) / 24.0)]
		for up: float in [-1.0, 1.0]:
			var row: Array = xs.map(func(x: float) -> Array:
				var lid := 2.7 * (1.0 - pow(absf(x) / wide, 1.7))
				var slit := maxf(0.0, 1.0 - absf(x) / 0.75) * 2.7
				var z := sqrt(maxf(8.9 * 8.9 - x * x, 0.0)) + 0.15
				return [Vector3(x, 51.3 + up * minf(slit, lid), z), Vector3(x, 51.3 + up * lid, z)])
			for p: Vector3 in [row[0][0], row[0][1], row[1][1], row[0][0], row[1][1], row[1][0]]:
				st.add_vertex(p)
	for w: Array in [[Vector3(1.3, 14.5, 6.3), 0.6, 1.9], [Vector3(-0.2, 24, 5.4), 0.55, 1.7], [Vector3(-0.9, 35.5, 5.1), 0.55, 1.7], [Vector3(8.6, 29.8, 4.8), 0.6, 1.5]]:
		var c: Vector3 = w[0]
		var a := Vector3(w[1], 0, 0)
		var b := Vector3(0, w[2], 0)
		for p: Vector3 in [c - a - b, c - a + b * 0.5, c + a + b * 0.5, c - a - b, c + a + b * 0.5, c + a - b, c - a + b * 0.5, c + b * 1.2, c + a + b * 0.5]:
			st.add_vertex(p)
	var eye := MeshInstance3D.new()
	eye.mesh = st.commit()
	eye.material_override = _light
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eye)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)])
	var round_ := GradientTexture2D.new()
	round_.gradient = fade
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.disable_fog = true
	_halo.albedo_texture = round_
	var sheet := QuadMesh.new()
	sheet.size = Vector2(64, 48)
	var glow := MeshInstance3D.new()
	glow.mesh = sheet
	glow.material_override = _halo
	glow.position = Vector3(0, 51.3, 13)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)

## Some of them are always about it. From here they are only specks with wings.
func _build_bats() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(0, 0, 0.9), Vector3(-2.6, 0.9, -0.3), Vector3(0, 0, -0.7), Vector3(0, 0, 0.9), Vector3(0, 0, -0.7), Vector3(2.6, 0.9, -0.3)]:
		st.add_vertex(p)
	var shape := st.commit()
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.albedo_color = Color("191420")
	for n in 6:
		var a := n * TAU / 6.0 + n * n * 0.4
		var one := MeshInstance3D.new()
		one.mesh = shape
		one.material_override = dark
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := 24.0 + n % 3 * 6.0
		one.position = Vector3(cos(a) * out, 0, sin(a) * out)
		one.rotation.y = -a
		one.set_meta("high", 40.0 + n * 7.0)
		_bats.add_child(one)
	add_child(_bats)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	flare = move_toward(flare, 0.0, delta / 6.0)
	_lit = move_toward(_lit, 0.0 if game.awake else 1.0, delta / 5.0)
	var pulse := 0.85 + 0.15 * sin(_time * 0.9)
	_light.albedo_color = Color("16121c").lerp(Color("f0b8ff").lerp(Color.WHITE, flare * 0.6), _lit)
	_halo.albedo_color = Color(GLOW * (pulse * (0.75 + 1.1 * flare)), _lit)
	_bats.visible = _lit > 0.0
	_bats.rotation.y = -_time * 0.32
	for n in _bats.get_child_count():
		var one: Node3D = _bats.get_child(n)
		one.position.y = one.get_meta("high") + sin(_time * 0.7 + n * 1.9) * 3.0
		one.scale.y = 1.0 + 1.6 * sin(_time * 7.0 + n * 2.3)
