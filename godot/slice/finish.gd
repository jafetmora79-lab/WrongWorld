extends RefCounted
## What the tools are made of: grain in the wood, brushed metal, leather with a
## tooth to it, and crystal that catches the light. The pack only says which is which.

## start of the material's name: [picture, tiles per metre, bump, roughness, rim]
const KINDS := {
	"Wood": ["wood", 4.5, 0.6, 0.62, 0.0],
	"Brass": ["metal", 6.0, 0.5, 0.36, 0.0],
	"Steel": ["metal", 5.0, 0.4, 0.34, 0.0],
	"Iron": ["metal", 6.0, 0.8, 0.55, 0.0],
	"Stone": ["leather", 5.0, 0.8, 0.6, 0.0],
	"Leather": ["leather", 15.0, 0.3, 0.72, 0.0],
	"Brush": ["wood", 10.0, 0.5, 0.85, 0.0],
}
static var _made := {}

static func dress(tool: Node3D) -> void:
	for node: MeshInstance3D in tool.find_children("*", "MeshInstance3D", true, false):
		for k in node.mesh.get_surface_count():
			var was := node.mesh.surface_get_material(k) as StandardMaterial3D
			if was != null and not was.has_meta("finished"):
				node.mesh.surface_set_material(k, _finished(was))

static func _finished(was: StandardMaterial3D) -> StandardMaterial3D:
	var key := was.resource_name + was.albedo_color.to_html()
	if _made.has(key):
		return _made[key]
	var mat: StandardMaterial3D = was.duplicate()
	mat.set_meta("finished", true)
	_made[key] = mat
	if was.resource_name.begins_with("Magic") or was.resource_name.begins_with("Crystal"):
		# deep glass with a slow swirl of light in it
		mat.albedo_color = was.albedo_color.darkened(0.25)
		mat.metallic = 0.0
		mat.roughness = 0.1
		mat.rim_enabled = true
		mat.rim = 0.6
		mat.rim_tint = 0.3
		mat.emission_enabled = true
		mat.emission = was.albedo_color
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture = load("res://assets/finish/crystal.png")
		mat.emission_energy_multiplier = 1.4 if was.resource_name.contains("rune") or was.resource_name.contains("inlay") else 0.55
		mat.uv1_scale = Vector3.ONE * 4.0
	for start: String in KINDS:
		if not was.resource_name.begins_with(start):
			continue
		var kind: Array = KINDS[start]
		mat.albedo_texture = load("res://assets/finish/%s.png" % kind[0])
		mat.albedo_color = was.albedo_color.lightened(0.10)
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/finish/%s_bump.png" % kind[0])
		mat.normal_scale = kind[2]
		mat.uv1_scale = Vector3.ONE * kind[1]
		mat.roughness = kind[3]
	return mat
