extends Node
## How much is drawn, by what the player chose and by how near things are.
## Nothing here changes the game itself, only the picture of it.

const Settings := preload("res://slice/settings.gd")
## Shells of the moss coat drawn close to, further off and far away, out of eight.
const FULL := [0, 1, 2, 3, 4, 5, 6, 7]
const SOME := [0, 2, 4, 6, 7]
const FEW := [0, 3, 7]
const LEVELS := [
	{"near": SOME, "mid": FEW, "far": FEW, "shadow": 38.0, "splits": DirectionalLight3D.SHADOW_ORTHOGONAL, "map": 1024, "msaa": Viewport.MSAA_DISABLED, "plants": 0.6, "fronds": 0},
	{"near": FULL, "mid": SOME, "far": FEW, "shadow": 70.0, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "map": 2048, "msaa": Viewport.MSAA_2X, "plants": 0.85, "fronds": 1},
	{"near": FULL, "mid": SOME, "far": FEW, "shadow": 105.0, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "map": 4096, "msaa": Viewport.MSAA_4X, "plants": 1.0, "fronds": 2},
]
const NEAR := 20.0
const MID := 55.0

var game: Node
var level := 2
var drop := 0                    # levels taken off while the machine cannot keep up (pace.gd)
var _wait := 0.0
var _shown := {}                 # piece -> which set of shells is up

static func row() -> Dictionary:
	return LEVELS[clampi(int(Settings.value("graphics")), 0, 2)]

func setup(owner_game: Node) -> void:
	game = owner_game
	apply()

func apply() -> void:
	level = clampi(int(Settings.value("graphics")) - drop, 0, 2)
	var now: Dictionary = LEVELS[level]
	for sun: DirectionalLight3D in game.scenery.find_children("*", "DirectionalLight3D", false, false):
		sun.directional_shadow_mode = now.splits
		sun.directional_shadow_max_distance = now.shadow
	RenderingServer.directional_shadow_atlas_set_size(now.map, true)
	get_viewport().msaa_3d = now.msaa
	for node in get_tree().get_nodes_in_group("plants"):
		var from: float = node.get_meta("from", 0.0)
		node.visibility_range_begin = from * now.plants
		node.visibility_range_end = node.get_meta("to") * now.plants
	_shown.clear()
	_wait = 0.0

func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	RenderingServer.global_shader_parameter_set("walker", game.player.global_position)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.25
	var eye: Vector3 = get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() != null else game.player.global_position
	for part: Dictionary in game.hand.parts.values():
		var off := _away(part.box, part.node.global_transform.affine_inverse() * eye)
		var before: String = _shown.get(part.name, "")
		# a little slack, so nothing flickers on the line between two
		var near := NEAR + (3.0 if before == "near" else 0.0)
		var mid := MID + (5.0 if before in ["near", "mid"] else 0.0)
		var want := "near" if off < near else "mid" if off < mid else "far"
		if want != before:
			_shown[part.name] = want
			_raise(part, LEVELS[level][want])

func _away(box: AABB, at: Vector3) -> float:
	return at.distance_to(at.clamp(box.position, box.end))

func _raise(part: Dictionary, which: Array) -> void:
	for list: Array in [part.shells, part.get("ball_shells", [])]:
		for s in mini(list.size(), 8):             # after the eight comes the one for the map
			list[s].layers = 2 if s in which else 0

## A plant block that is drawn from one distance to another, less far on slower machines.
static func plant(node: GeometryInstance3D, from: float, to: float) -> void:
	node.set_meta("from", from)
	node.set_meta("to", to)
	node.visibility_range_begin = from
	node.visibility_range_end = to
	node.add_to_group("plants")

## The same plants in the same places, made of another mesh.
static func again(node: MultiMeshInstance3D, places: Array, mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for n in places.size():
		var t: Transform3D = places[n]
		mm.set_instance_transform(n, Transform3D(t.basis, t.origin - node.position))
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.position = node.position
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.get_parent().add_child(out)
	return out
