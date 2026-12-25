extends Node3D
## Osric's cottage, by the road into town. Whoever cleaned before you lived in it, and it
## has all but gone under the moss. Clean it like any other house (slice/mossy.gd) and it
## is yours: the door opens, and what you have bought from Bodkin hangs on its racks and
## stands on its shelves. What families give you finds its place here, and there is a bed.

const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Presents := preload("res://slice/presents.gd")
const Wares := preload("res://slice/wares.gd")
const AT := Vector3(49, 0, -74)
const TURN := PI * 0.5            # the door looks at the road
const WIDE := 9.0
const DEEP := 6.6
const TALL := 3.0
const THICK := 0.16               # of the walls
const DOOR := 1.24
const HEAD := 2.25                # of the doorway
const RISE := 3.9
const NEAR := 30.0                # what is inside is only there when you are
const WALL := Color("ecdcb8")
const SLEEP := 3.2

var game: Node
var mossy: Node
var mine := false
var things := {}                  # id -> {node, at (in the cottage), text}
var _slots := {}                  # id -> [place, turn, room]
var _home := {}
var _inside := Node3D.new()
var _leaf := Node3D.new()         # of the door
var _bolt: StaticBody3D
var _open := 0.0
var _gifts := 0
var _fire := OmniLight3D.new()
var _lamp := OmniLight3D.new()
var _time := 0.0
var _asleep := -1.0
var _night := ColorRect.new()

func home() -> Dictionary:
	return _home

# ---------- outside ----------

func build() -> void:
	position = AT
	rotation.y = TURN
	var kit := Kit.new(61)
	kit.material(1.0)
	for s in [-1.0, 1.0]:                        # the four walls, one with a doorway
		_wall(kit, Vector3(s * (WIDE - THICK) * 0.5, 0, 0), DEEP, TALL, PI * 0.5 * s)
	_wall(kit, Vector3(0, 0, -(DEEP - THICK) * 0.5), WIDE, TALL, PI)
	var side := (WIDE - DOOR) * 0.5
	for s in [-1.0, 1.0]:
		_wall(kit, Vector3(s * (DOOR + side) * 0.5, 0, (DEEP - THICK) * 0.5), side, TALL, 0.0)
	kit.box(Vector3(DOOR + 0.02, TALL - HEAD, THICK), Kit.put(Vector3(0, (TALL + HEAD) * 0.5, (DEEP - THICK) * 0.5)), WALL, true)
	kit.block(Vector3(DOOR, TALL - HEAD, 0.3), Kit.put(Vector3(0, (TALL + HEAD) * 0.5, (DEEP - THICK) * 0.5)))
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.16, HEAD + 0.1, 0.30), Kit.put(Vector3(s * (DOOR * 0.5 + 0.05), (HEAD + 0.1) * 0.5, DEEP * 0.5 - 0.06)), kit.vary(Houses.TIMBER))
	kit.box(Vector3(DOOR + 0.5, 0.18, 0.32), Kit.put(Vector3(0, HEAD + 0.09, DEEP * 0.5 - 0.06)), kit.vary(Houses.TIMBER), true)
	kit.box(Vector3(1.7, 0.09, 0.8), Kit.put(Vector3(0, 0.0, DEEP * 0.5 + 0.35)), kit.vary(Houses.STONE))
	Houses.window(kit, Kit.put(Vector3(-2.65, 1.55, DEEP * 0.5 + 0.03)), 1.05, 0.95, Color("3f6d7d"), true, true)
	var solid := kit.blocks.size()
	Houses.roof(kit, WIDE, DEEP, TALL + 0.05, RISE, Houses.THATCH, WALL, 0.6, 0.34, true)
	kit.blocks.resize(solid)                     # its own shape would hang down into the room
	Houses._dormer(kit, Vector3(-2.2, TALL + 0.05, 0), DEEP, RISE, WALL, Houses.THATCH, Color("3f6d7d"), true)
	kit.blocks.resize(solid)
	var top := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			top.append(Vector3(x * (WIDE * 0.5 + 0.6), TALL + 0.02, z * (DEEP * 0.5 + 0.55)))
		top.append(Vector3(x * (WIDE * 0.5 + 0.6), TALL + RISE + 0.1, 0))
	kit.hull(top)
	for s in [-1.0, 1.0]:                        # and the eaves, which hang down past the walls
		kit.block(Vector3(WIDE + 1.2, 0.75, 0.92), Kit.put(Vector3(0, TALL - 0.22, s * (DEEP * 0.5 + 0.48))))
	Houses.chimney(kit, Vector3(3.0, TALL + 0.4, DEEP * 0.5 - 0.65), RISE + 0.1, 0.85)
	var cover := Kit.new(1)                      # and the shut door, for the moss to grow on
	cover.box(Vector3(DOOR, HEAD, 0.08), Kit.put(Vector3(0, HEAD * 0.5, DEEP * 0.5)), WALL)
	var shape := kit.mesh(Kit.material(1.0))
	var whole := Kit.new(1)
	whole.points = kit.points + cover.points
	whole.normals = kit.normals + cover.normals
	whole.colours = kit.colours + cover.colours
	whole.uvs = kit.uvs + cover.uvs
	whole.order = kit.order.duplicate()
	for i in cover.order:
		whole.order.append(i + kit.points.size())
	var nodes: Array = []
	for far in 2:
		var node := MeshInstance3D.new()
		node.mesh = shape
		if far == 1:
			node.visibility_range_begin = 62.0
		else:
			node.visibility_range_end = 62.0
		add_child(node)
		nodes.append(node)
	Kit.harden(self, kit.blocks).set_meta("home", "cottage")
	# what sticky boots hold on to: the same walls, leaning out to the eaves
	var hold: Array = []
	for turn in 4:
		var long := (WIDE if turn % 2 == 0 else DEEP) * 0.5
		var off := (DEEP if turn % 2 == 0 else WIDE) * 0.5
		for part: Array in ([[-long, -DOOR * 0.5, 0.0], [DOOR * 0.5, long, 0.0], [-DOOR * 0.5, DOOR * 0.5, HEAD]] if turn == 0 else [[-long, long, 0.0]]):
			var corners := PackedVector3Array()
			for x: float in [part[0], part[1]]:
				corners.append(Vector3(x, part[2], off - THICK))
				corners.append(Vector3(x, TALL, off - THICK))
				corners.append(Vector3(x, part[2], off + 0.10 + part[2] * 0.16))
				corners.append(Vector3(x, TALL, off + 0.58))
			var form := ConvexPolygonShape3D.new()
			form.points = corners
			hold.append([form, Kit.put(Vector3.ZERO, Vector3(0, turn * PI * 0.5, 0))])
	var above := ConvexPolygonShape3D.new()
	above.points = top
	hold.append([above, Transform3D()])
	var climb := Kit.harden(self, hold)
	climb.collision_layer = 256                 # HOUSE in slice/climber.gd
	climb.set_meta("home", "cottage")
	_build_door()
	var here := Transform3D(Basis(Vector3.UP, TURN), AT)
	_home = {"key": "cottage", "look": "cottage", "mesh": whole.mesh(null), "near": nodes[0], "far": nodes[1], "smoke": Vector3(3.0, TALL + RISE + 1.2, DEEP * 0.5 - 0.65), "smokes": false,
		"step": Vector3(0, 0.05, DEEP * 0.5), "at": AT, "turn": TURN, "wide": WIDE, "deep": DEEP, "root": self, "roof": [TALL + 0.05, DEEP, RISE], "front": [0.0, 0.0, 0.0], "door": here * Vector3(0, 0, DEEP * 0.5 + 0.7)}

func _wall(kit: Kit, at: Vector3, long: float, tall: float, turn: float) -> void:
	var where := Kit.put(at, Vector3(0, turn, 0))
	kit.box(Vector3(long, tall, THICK), where * Kit.put(Vector3(0, tall * 0.5, 0)), WALL, true)
	kit.block(Vector3(long, tall, THICK + 0.12), where * Kit.put(Vector3(0, tall * 0.5, 0.02)))
	Houses.stones(kit, Vector3(long, 0.55, 0.16), where * Kit.put(Vector3(0, 0, THICK * 0.5 + 0.03)), Houses.STONE)
	for h in [0.62, tall - 0.09]:
		kit.box(Vector3(long + 0.04, 0.17, 0.09), where * Kit.put(Vector3(0, h, THICK * 0.5 + 0.03)), kit.vary(Houses.TIMBER))
	var studs := maxi(roundi(long / 1.5), 2)
	for n in studs + 1:
		var x := lerpf(-long * 0.5 + 0.08, long * 0.5 - 0.08, float(n) / studs)
		kit.box(Vector3(0.15, tall - 0.6, 0.08), where * Kit.put(Vector3(x, 0.6 + (tall - 0.6) * 0.5, THICK * 0.5 + 0.03)), kit.vary(Houses.TIMBER))
		if n < studs and n % 2 == 0:
			kit.beam(where * Vector3(x, 0.7, THICK * 0.5 + 0.02), where * Vector3(x + long / studs, tall - 0.2, THICK * 0.5 + 0.02), 0.10, kit.vary(Houses.TIMBER), 0.06)

func _build_door() -> void:
	var kit := Kit.new(9)
	var paint := Color("3f6d7d")
	Houses.boards(kit, DOOR - 0.04, HEAD - 0.06, Kit.put(Vector3(DOOR * 0.5, 0.05, 0)), paint, 0.2)
	for y in [0.45, 1.75]:
		for z in [-0.045, 0.045]:
			kit.box(Vector3(DOOR - 0.16, 0.10, 0.03), Kit.put(Vector3(DOOR * 0.5 - 0.02, y, z)), Houses.IRON)
	for z in [-0.08, 0.08]:
		kit.ball(Vector3.ONE * 0.045, Vector3(DOOR - 0.16, 1.05, z), Color("d0a040"), 8)
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.material(0.0))
	_leaf.add_child(node)
	_leaf.position = Vector3(-DOOR * 0.5, 0, DEEP * 0.5 - 0.07)
	add_child(_leaf)
	kit = Kit.new(1)
	kit.block(Vector3(DOOR, HEAD, 0.2), Kit.put(Vector3(0, HEAD * 0.5, DEEP * 0.5 - 0.08)))
	_bolt = Kit.harden(self, kit.blocks)
	_bolt.set_meta("home", "cottage")

# ---------- inside ----------

func setup(owner_game: Node, owner_mossy: Node) -> void:
	game = owner_game
	mossy = owner_mossy
	add_child(_inside)
	_inside.visible = false
	var kit := Kit.new(5)
	var out_x := WIDE * 0.5 - THICK
	var out_z := DEEP * 0.5 - THICK
	Houses.boards(kit, WIDE - 0.1, DEEP - 0.1, Kit.put(Vector3(0, 0.045, -(DEEP - 0.1) * 0.5), Vector3(PI * 0.5, 0, 0)), Color("a8794a"), 0.26)
	kit.box(Vector3(WIDE - 0.1, 0.05, DEEP - 0.1), Kit.put(Vector3(0, 0.0, 0)), Houses.WOOD, true)
	kit.box(Vector3(WIDE - 0.2, 0.05, DEEP - 0.2), Kit.put(Vector3(0, TALL - 0.02, 0)), Color("b99a6c"), true)
	for n in 6:                                  # beams under the loft
		kit.box(Vector3(0.17, 0.16, DEEP - 0.2), Kit.put(Vector3((n - 2.5) * 1.55, TALL - 0.11, 0)), kit.vary(Houses.TIMBER), true)
	for turn in 4:                               # a skirting board, and posts in the corners
		var long := out_x if turn % 2 == 0 else out_z
		var off := out_z if turn % 2 == 0 else out_x
		var where := Kit.put(Vector3.ZERO, Vector3(0, turn * PI * 0.5, 0))
		for part: Array in ([[-long, -DOOR * 0.5 - 0.12], [DOOR * 0.5 + 0.12, long]] if turn == 0 else [[-long, long]]):
			kit.box(Vector3(part[1] - part[0], 0.16, 0.05), where * Kit.put(Vector3((part[0] + part[1]) * 0.5, 0.12, off - 0.02)), Houses.TIMBER, true)
		kit.box(Vector3(0.18, TALL, 0.18), where * Kit.put(Vector3(long - 0.05, TALL * 0.5, off - 0.05)), kit.vary(Houses.TIMBER), true)
	Houses.window(kit, Kit.put(Vector3(-2.65, 1.55, out_z - 0.01), Vector3(0, PI, 0)), 1.05, 0.95, Color("3f6d7d"), false)
	_furnish(kit)
	_racks(kit)
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.material(0.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inside.add_child(node)
	Kit.harden(self, kit.blocks)
	_fire.light_color = Color("ff9a4a")
	_fire.omni_range = 5.5
	_fire.position = Vector3(2.98, 0.6, 2.3)
	_inside.add_child(_fire)
	_lamp.light_color = Color("ffdca6")
	_lamp.omni_range = 8.5
	_lamp.omni_attenuation = 0.7
	_lamp.light_energy = 1.25
	_lamp.position = Vector3(0, 2.25, 0.1)
	_inside.add_child(_lamp)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_night.color = Color(0.02, 0.02, 0.05)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.visible = false
	layer.add_child(_night)
	_night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _furnish(kit: Kit) -> void:
	# a table in the middle, with a bench on either side
	kit.box(Vector3(1.55, 0.06, 0.86), Kit.put(Vector3(0, 0.77, -0.55)), Houses.PALE, true)
	for x in [-0.66, 0.66]:
		for z in [-0.88, -0.22]:
			kit.beam(Vector3(x, 0.05, z), Vector3(x, 0.75, z), 0.08, Houses.WOOD)
	kit.block(Vector3(1.55, 0.8, 0.86), Kit.put(Vector3(0, 0.4, -0.55)))
	# the bed under the window
	kit.box(Vector3(1.62, 0.26, 1.06), Kit.put(Vector3(-3.25, 0.32, 2.40)), Houses.WOOD, true)
	kit.box(Vector3(1.54, 0.16, 0.98), Kit.put(Vector3(-3.25, 0.50, 2.40)), Color("e6dcc4"), true)
	kit.ball(Vector3(0.18, 0.09, 0.36), Vector3(-3.83, 0.63, 2.40), Color("f4ecd8"), 12)
	for x in [-4.08, -2.42]:
		kit.box(Vector3(0.08, 0.95 if x < -3.0 else 0.62, 1.10), Kit.put(Vector3(x, 0.05 + (0.47 if x < -3.0 else 0.31), 2.40)), kit.vary(Houses.TIMBER), true)
	kit.block(Vector3(1.75, 0.7, 1.1), Kit.put(Vector3(-3.25, 0.35, 2.40)))
	# a stool for a night table
	kit.turned([Vector2(0, 0.55), Vector2(0.22, 0.55), Vector2(0.22, 0.60), Vector2(0, 0.60)], 16, Kit.put(Vector3(-1.75, 0, 2.72)), Houses.PALE)
	for n in 3:
		var a := TAU * n / 3.0
		kit.beam(Vector3(-1.75 + cos(a) * 0.19, 0.05, 2.72 + sin(a) * 0.19), Vector3(-1.75 + cos(a) * 0.12, 0.56, 2.72 + sin(a) * 0.12), 0.05, Houses.WOOD)
	# the hearth
	for s in [-1.0, 1.0]:
		Houses.stones(kit, Vector3(0.42, 1.45, 0.5), Kit.put(Vector3(2.98 + s * 0.66, 0.05, 2.89)), Color("a08c7c"), 0.30)
	Houses.stones(kit, Vector3(1.74, 0.38, 0.5), Kit.put(Vector3(2.98, 1.08, 2.89)), Color("a08c7c"), 0.30)
	kit.box(Vector3(0.95, 1.1, 0.03), Kit.put(Vector3(2.98, 0.55, 3.10)), Color("2a211d"), true)
	kit.box(Vector3(1.40, TALL - 1.5, 0.42), Kit.put(Vector3(2.98, 1.5 + (TALL - 1.5) * 0.5, 2.93)), WALL.darkened(0.06), true)
	kit.box(Vector3(2.0, 0.08, 0.40), Kit.put(Vector3(2.98, 1.49, 2.56)), Houses.TIMBER, true)
	kit.box(Vector3(1.9, 0.05, 0.5), Kit.put(Vector3(2.98, 0.06, 2.45)), Houses.STONE, true)
	kit.block(Vector3(1.75, TALL, 0.6), Kit.put(Vector3(2.98, TALL * 0.5, 2.88)))
	for n in 4:
		kit.beam(Vector3(2.72 + n * 0.05, 0.12 + 0.05 * (n % 2), 2.98 - n * 0.06), Vector3(3.24 - n * 0.05, 0.14 + 0.05 * (n % 2), 2.78 + n * 0.05), 0.09, Color("4a3122"))
	for n in 7:                                  # flames
		var a := n * 2.4
		kit.ball(Vector3(0.05, 0.13 - 0.008 * n, 0.05), Vector3(2.98 + cos(a) * 0.022 * n, 0.27, 2.88 + sin(a) * 0.012 * n), Color(1.0, 0.55 + 0.05 * (n % 4), 0.16, 0.0), 7)
	# a lamp over the table
	kit.beam(Vector3(0, TALL - 0.1, -0.55), Vector3(0, 2.44, -0.55), 0.02, Houses.IRON)
	kit.turned([Vector2(0.03, 0.30), Vector2(0.17, 0.20), Vector2(0.17, 0.18), Vector2(0, 0.18)], 14, Kit.put(Vector3(0, 2.15, -0.55)), Houses.IRON)
	kit.turned([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.11, 0.18), Vector2(0, 0.18)], 14, Kit.put(Vector3(0, 2.15, -0.55)), Color(1.0, 0.84, 0.52, 0.0))

## Rails and pegs on the back wall for the tools, shelves down both sides for the rest.
func _racks(kit: Kit) -> void:
	var back := -DEEP * 0.5 + THICK
	for y in [0.98, 1.52, 1.86, 2.40]:
		kit.box(Vector3(7.7, 0.08, 0.05), Kit.put(Vector3(0, y, back + 0.03)), kit.vary(Houses.WOOD), true)
	for x in [-3.8, -1.2, 1.22, 3.8]:
		kit.box(Vector3(0.10, 1.75, 0.06), Kit.put(Vector3(x, 1.68, back + 0.03)), kit.vary(Houses.TIMBER), true)
	var small := 0
	var long := 0
	for row: Dictionary in Upgrades.goods(0):
		if row.price <= 0:
			continue
		var staff: bool = row.get("kind", "") == "staff"
		var at := Vector3(1.72 + long * 0.78, 1.68, back + 0.20) if staff else Vector3(-3.42 + (small % 7) * 0.70, 2.10 if small < 7 else 1.24, back + 0.20)
		if staff:
			long += 1
		else:
			small += 1
		_slots[row.id] = [at, 0.0, Vector2(0.62, 1.55) if staff else Vector2(0.60, 0.66)]
		for x in [-0.06, 0.06]:
			kit.beam(at + Vector3(x, 0.45 if staff else 0.22, -0.20), at + Vector3(x, 0.47 if staff else 0.24, -0.02), 0.024, Houses.IRON)
	# a long chest under them
	kit.box(Vector3(2.1, 0.46, 0.55), Kit.put(Vector3(0, 0.28, back + 0.32)), kit.vary(Houses.PALE.darkened(0.15)), true)
	kit.box(Vector3(2.18, 0.10, 0.60), Kit.put(Vector3(0, 0.56, back + 0.32)), Houses.TIMBER, true)
	for x in [-0.75, 0.75]:
		kit.box(Vector3(0.09, 0.62, 0.62), Kit.put(Vector3(x, 0.32, back + 0.32)), Houses.IRON, true)
	kit.block(Vector3(2.2, 0.62, 0.62), Kit.put(Vector3(0, 0.31, back + 0.32)))
	var boots: Array = []
	var potions: Array = []
	for row: Dictionary in Upgrades.goods(1):
		(boots if Wares.BOOTS.has(row.id) else potions).append(row.id)
	var rest: Array = []
	for group in [2, 3]:
		for row: Dictionary in Upgrades.goods(group):
			if row.price > 0:
				rest.append(row.id)
	for side in [-1.0, 1.0]:
		var ids: Array = potions if side < 0.0 else rest
		var rows := 4
		var each := ceili(ids.size() / float(rows))
		var gap := 3.86 / each
		for r in rows:
			var y := 0.62 + r * 0.56
			kit.box(Vector3(0.32, 0.045, 4.0), Kit.put(Vector3(side * (WIDE * 0.5 - THICK - 0.17), y, -0.98)), kit.vary(Houses.PALE), true)
			for z in [-2.6, -0.98, 0.64]:        # brackets
				kit.beam(Vector3(side * (WIDE * 0.5 - THICK - 0.02), y - 0.22, z), Vector3(side * (WIDE * 0.5 - THICK - 0.26), y - 0.02, z), 0.045, Houses.WOOD)
		kit.block(Vector3(0.34, 2.6, 4.0), Kit.put(Vector3(side * (WIDE * 0.5 - THICK - 0.17), 1.3, -0.98)))
		for n in ids.size():
			var r := rows - 1 - n / each         # the first of them at the top
			var z: float = -0.98 + side * ((n % each) + 0.5 - each * 0.5) * gap
			_slots[ids[n]] = [Vector3(side * (WIDE * 0.5 - THICK - 0.18), 0.645 + r * 0.56, z), -side * PI * 0.5, Vector2(minf(gap - 0.05, 0.42), 0.45), true]
	for n in boots.size():
		_slots[boots[n]] = [Vector3(-WIDE * 0.5 + THICK + 0.24, 0.06, 0.72 - n * 0.78), PI * 0.5, Vector2(0.50, 0.46), true]

func _set_out(id: String) -> void:
	var slot: Array = _slots[id]
	var thing := Wares.make(id, game)
	var size: Vector3 = thing.get_meta("size")
	var much := minf(minf(slot[2].x / size.x, slot[2].y / size.y), 1.35)
	var at: Vector3 = slot[0]
	if slot.size() > 3:                          # it stands; the others hang
		at.y += size.y * much * 0.5
	else:
		at.z += size.z * much * 0.5 - 0.12
	thing.position = at
	thing.rotation.y = slot[1]
	thing.scale = Vector3.ONE * much
	_inside.add_child(thing)
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	things[id] = {"node": thing, "at": at, "full": much, "age": 0.0}

func _place_gift(n: int) -> void:
	var what := Presents.of(n)
	var node := Presents.build(n)
	node.position = what.at
	node.rotation.y = what.turn
	(self if what.id == "pot" else _inside).add_child(node)

# ---------- living in it ----------

func inside() -> bool:
	if game == null or not mine:
		return false
	var at := to_local(game.player.global_position)
	return absf(at.x) < WIDE * 0.5 and absf(at.z) < DEEP * 0.5 and at.y > -1.0 and at.y < TALL - 0.5

## The thing on the racks you are looking at, or nothing.
func aimed() -> String:
	if not inside():
		return ""
	var camera: Camera3D = game.player.camera
	var way := -camera.global_basis.z
	var best := ""
	var off := 0.16
	for id: String in things:
		if not things[id].node.visible:
			continue
		var to: Vector3 = to_global(things[id].at) - camera.global_position
		var far := to.length()
		var angle := way.angle_to(to) * minf(far, 2.5) / 2.5      # nearer things look bigger
		if far < 4.2 and angle < off:
			off = angle
			best = id
	return best

func at_bed() -> bool:
	return inside() and to_local(game.player.global_position).distance_to(Vector3(-3.0, 0, 1.6)) < 1.5

## What E would do here: [key, words], or nothing.
func prompt() -> Array:
	var id := aimed()
	if id != "":
		var up := Upgrades.find(id)
		if up.category == 0:
			return ["E", "Take the %s" % up.name.left(1).to_lower() + up.name.substr(1)]
		return ["", "%s: %s" % [up.name, up.text]]
	if at_bed() and _asleep < 0.0:
		return ["E", "Sleep until morning"]
	return []

func use() -> bool:
	if _asleep >= 0.0:
		return true
	var id := aimed()
	if id != "":
		var up := Upgrades.find(id)
		if up.category == 0:
			game.tool = up.index
			game.refresh()
			game.say(up.name, 1.2)
			game.sfx.play("plop", 1.2)
		return true
	if at_bed():
		if game.raid.active:
			game.say("Not with gargoyles on the roofs.", 2.5)
		elif not game.Settings.value("nights") or game.day.night < 0.15:
			game.say("You are not tired. Come back when it is dark.", 2.5)
		else:
			_asleep = 0.0
			game.player.frozen = true
			game.sfx.play("breath", 0.8)
		return true
	return false

func _sleep(delta: float) -> void:
	if _asleep < 0.0:
		return
	var before := _asleep
	_asleep += minf(delta, 0.05)
	_night.visible = true
	_night.color.a = smoothstep(0.0, 1.1, _asleep) * (1.0 - smoothstep(SLEEP - 1.1, SLEEP, _asleep))
	if before < 1.4 and _asleep >= 1.4:
		game.day.hour = 0.03                     # the sun is just up
		game.save_game()
	if _asleep >= SLEEP:
		_asleep = -1.0
		_night.visible = false
		game.player.frozen = false
		game.say("Good morning!", 2.5)

func update(delta: float) -> void:
	mine = mossy.clean("cottage")
	_sleep(delta)
	var far: float = game.player.global_position.distance_to(global_position)
	# the door knows you
	var want := 1.0 if mine and far < 7.5 and to_local(game.player.global_position).z > -DEEP * 0.5 else 0.0
	if want > 0.0 and _open == 0.0:
		game.sfx.play("root", 1.5, -10.0)
	_open = move_toward(_open, want, delta * 1.4)
	_leaf.rotation.y = 1.95 * smoothstep(0.0, 1.0, _open)
	_bolt.collision_layer = 0 if _open > 0.3 else 1
	var shown := mine and far < NEAR
	_inside.visible = shown
	if not shown:
		return
	_time += delta
	_fire.light_energy = 1.25 + 0.22 * sin(_time * 9.0) + 0.16 * sin(_time * 14.3)
	while _gifts < mossy._families():
		_place_gift(_gifts)
		_gifts += 1
	for id: String in _slots:                    # one at a time: nobody notices
		if game.owned.has(id) and not things.has(id):
			_set_out(id)
			break
	var held: String = Upgrades.EQUIPMENT[game.tool].id
	for id: String in things:
		var one: Dictionary = things[id]
		one.node.visible = id != held and game.owned.has(id)
		if one.age < 0.4:
			one.age += delta
			one.node.scale = Vector3.ONE * one.full * game.Stands.pop(one.age / 0.4)
