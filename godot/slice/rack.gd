extends Node3D
## The wall behind Bodkin: every tool he still has to sell hangs on its own pegs.
## What you buy leaves its place empty.

const Kit := preload("res://slice/kit.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Wares := preload("res://slice/wares.gd")
const Houses := preload("res://slice/houses.gd")
const WALL := -1.86               # just off the boards

var game: Node
var away := {}                    # what is off its pegs: in his hands, or on its way back
var hung := {}                    # id -> the thing on the wall
var spots := {}                   # id -> its middle

func setup(owner_game: Node) -> void:
	game = owner_game
	var kit := Kit.new(12)
	for y in [1.13, 1.62, 2.08]:
		kit.box(Vector3(2.62, 0.07, 0.05), Kit.put(Vector3(0.35, y, WALL - 0.04)), kit.vary(Houses.WOOD), true)
	for y in [1.05, 1.95]:
		kit.box(Vector3(0.95, 0.07, 0.05), Kit.put(Vector3(-1.38, y, WALL - 0.04)), kit.vary(Houses.WOOD), true)
	var small := 0
	var long := 0
	for row: Dictionary in Upgrades.goods(0):
		if row.price <= 0:
			continue
		var staff: bool = row.get("kind", "") == "staff"
		var at := Vector3(-1.54 + long * 0.29, 1.5, WALL + 0.12) if staff else Vector3(-0.60 + (small % 6) * 0.41, 1.86 if small < 6 else 1.37, WALL + 0.12)
		if staff:
			long += 1
		else:
			small += 1
		var thing := Wares.make(row.id, game)
		var size: Vector3 = thing.get_meta("size")
		var room := minf(minf(0.58 / size.x, 1.0) if staff else 0.40 / maxf(size.x, size.y), 1.25)
		thing.scale = Vector3.ONE * room
		at.z += size.z * room * 0.5 - 0.08
		thing.position = at
		add_child(thing)
		for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.visibility_range_end = 34.0
		var y := at.y + (0.32 if staff else 0.17)
		for x in [-0.045, 0.045]:                # two pegs to hang it from
			kit.beam(Vector3(at.x + x, y, WALL - 0.05), Vector3(at.x + x, y + 0.02, WALL + 0.09), 0.018, Houses.IRON)
		hung[row.id] = thing
		spots[row.id] = at
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.material(0.0))
	add_child(node)
	sync()

func sync() -> void:
	for id: String in hung:
		hung[id].visible = not game.owned.has(id) and not away.has(id) and Upgrades.find(id).get("land", 1) <= game.guardian
