extends Node3D
## The bag as you hold it over a cauldron: rough cloth, round while it is full and
## limp once it is empty. Its mouth is up (+y); the middle of it is the origin.

const Arms := preload("res://slice/arms.gd")
const ROUND := 26
const MOUTH := 0.17
## [radius, height] up the outside, over the rim and down inside.
const FULL := [[0.0, -0.215], [0.07, -0.212], [0.13, -0.19], [0.168, -0.14], [0.178, -0.075], [0.168, -0.01], [0.142, 0.05], [0.112, 0.095],
	[0.104, 0.118], [0.118, 0.145], [0.128, 0.166], [0.122, 0.174], [0.108, 0.16], [0.094, 0.12], [0.10, 0.06], [0.0, 0.02]]
## The cloth and its cord, by which bag is on your back.
const CLOTH := {"pouch": ["c39a62", "7a4a26"], "cloth_bag": ["d9c69c", "8a5a30"], "backpack": ["a5683a", "e0b850"], "backpack2": ["7f5232", "4f7a45"],
	"backpack3": ["33727a", "e0b850"], "bottomless": ["56607a", "8fd8ff"], "compression": ["7a5aa0", "8ff0ff"]}

var full := 1.0
var _cloth := ShaderMaterial.new()
var _cord := StandardMaterial3D.new()
var _moss: Node3D
var _band: MeshInstance3D

func setup(sprig: Mesh) -> void:
	_cloth.shader = load("res://slice/sack.gdshader")
	var body := MeshInstance3D.new()
	body.mesh = _make()
	body.material_override = _cloth
	add_child(body)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.099
	ring.outer_radius = 0.119
	ring.rings = 24
	ring.ring_segments = 8
	_band = MeshInstance3D.new()
	_band.mesh = ring
	_cord.roughness = 0.9
	_band.material_override = _cord
	_band.position.y = 0.116
	add_child(_band)
	_moss = Arms.make_tuft(sprig, 5, 0.085)
	add_child(_moss)
	for node: MeshInstance3D in [body, _band]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dress(bag: String) -> void:
	var how: Array = CLOTH.get(bag, CLOTH.pouch)
	_cloth.set_shader_parameter("cloth", Color(how[0]))
	_cord.albedo_color = Color(how[1])

## `f` 1 is a full bag, 0 an empty one.
func fill(f: float) -> void:
	full = clampf(f, 0.0, 1.0)
	_cloth.set_shader_parameter("full", full)
	_band.scale = Vector3(1.0, 1.0, lerpf(0.62, 1.0, full))
	_moss.visible = full > 0.04
	_moss.scale = Vector3.ONE * (0.35 + 0.65 * full)
	_moss.position = Vector3(0, lerpf(0.0, 0.125, full), 0)

## How far from its middle a hand holds it.
func half_width() -> float:
	return lerpf(0.125, 0.172, full)

func mouth() -> Vector3:
	return global_transform * Vector3(0, MOUTH, 0)

static func _make() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	for k in FULL.size():
		for n in ROUND + 1:
			var a := n * TAU / ROUND
			var r: float = FULL[k][0]
			var y: float = FULL[k][1]
			# folds gather toward the neck, and the bottom has corners
			var pleat := sin(a * 9.0) * 0.007 * smoothstep(-0.05, 0.1, y) + sin(a * 2.0 + 0.6) * 0.006
			var wide := r + (pleat if r > 0.0 else 0.0)
			st.set_uv(Vector2(float(n) / ROUND, float(k) / (FULL.size() - 1)))
			# empty, it falls flat: wide across, thin through, its bottom sagging
			var limp := Vector3(sin(a) * r * 0.86 + sin(y * 30.0) * 0.008, y * 0.92 + sin(a * 3.0) * 0.012, cos(a) * r * lerpf(0.30, 0.62, smoothstep(-0.1, 0.12, y)) + sin(a * 4.0 + y * 22.0) * 0.012)
			st.set_custom(0, Color(limp.x, limp.y, limp.z))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(sin(a) * wide, y, cos(a) * wide))
	for k in FULL.size() - 1:
		for n in ROUND:
			var i := k * (ROUND + 1) + n
			for j: int in [i, i + ROUND + 1, i + 1, i + 1, i + ROUND + 1, i + ROUND + 2]:
				st.add_index(j)
	st.generate_normals()
	return st.commit()
