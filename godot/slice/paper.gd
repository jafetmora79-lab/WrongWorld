extends RefCounted
## Sheets of parchment you can read: drawn once into a small picture, then laid on a
## slightly curled sheet.

const Look := preload("res://slice/look.gd")
const INK := Color("3b2516")
const PAGE := Color("d9c18e")

## A picture `size` pixels large; `draw` is given the canvas to draw on. Hang it anywhere in the scene.
static func picture(size: Vector2i, draw: Callable, seed_value := 1) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := Control.new()
	page.size = size
	page.draw.connect(func() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		page.draw_rect(Rect2(Vector2.ZERO, size), PAGE)
		for n in 60:                             # it has been about a bit
			var at := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			page.draw_circle(at, rng.randf_range(0.02, 0.12) * size.x, Color(0.50, 0.33, 0.14, 0.035))
		for n in 5:
			var edge := size.x * (0.006 + 0.008 * n)
			page.draw_rect(Rect2(Vector2.ZERO, size), Color(0.38, 0.22, 0.08, 0.12), false, edge * 2.0)
		draw.call(page))
	view.add_child(page)
	return view

## One line of writing, in the middle of the page.
static func write(page: Control, text: String, y: float, size: int, heavy := false, colour := INK) -> void:
	var font: Font = Look.heavy() if heavy else Look.bold()
	page.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, page.size.x, size, colour)

## The sheet itself, facing +z, its middle at its place. `curl` lifts its lower corners, in metres.
static func sheet(size: Vector2, view: SubViewport, curl := 0.02) -> MeshInstance3D:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := 10
	for row in cuts + 1:
		for col in cuts + 1:
			var x := float(col) / cuts
			var y := float(row) / cuts
			var side := absf(x - 0.5) * 2.0
			tool_.set_uv(Vector2(x, y))
			tool_.add_vertex(Vector3((x - 0.5) * size.x, (0.5 - y) * size.y, curl * (side * side * (0.35 + y * y) + 0.3 * sin(y * PI))))
	for row in cuts:
		for col in cuts:
			var a := row * (cuts + 1) + col
			for i: int in [a, a + 1, a + cuts + 1, a + 1, a + cuts + 2, a + cuts + 1]:
				tool_.add_index(i)
	tool_.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = view.get_texture()
	mat.albedo_color = Color(0.84, 0.82, 0.80)
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var node := MeshInstance3D.new()
	node.mesh = tool_.commit()
	node.material_override = mat
	var back := MeshInstance3D.new()             # nothing is written on the other side
	back.mesh = node.mesh
	var plain := StandardMaterial3D.new()
	plain.albedo_color = PAGE.darkened(0.12)
	plain.roughness = 1.0
	plain.cull_mode = BaseMaterial3D.CULL_FRONT
	back.material_override = plain
	node.add_child(back)
	return node
