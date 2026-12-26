extends Node3D
## The town comes back in six stages as he is restored. Each stage is something
## you can see, and something it does for you.

const STAGES := [
	{"at": 1, "name": "The baker's oven", "text": "The cauldrons give 10% more magic.", "perk": "magic", "amount": 0.1},
	{"at": 2, "name": "The old well", "text": "Two new cauldrons stand by his head.", "perk": "wells", "amount": 0.0},
	{"at": 3, "name": "The smithy", "text": "Your tools bite 10% harder.", "perk": "bite", "amount": 0.1},
	{"at": 5, "name": "The market", "text": "Your bag holds 25% more.", "perk": "bag", "amount": 0.25},
	{"at": 7, "name": "The mill", "text": "You walk 10% faster.", "perk": "walk", "amount": 0.1},
	{"at": 10, "name": "The festival square", "text": "Pixies work half as fast again.", "perk": "pixie", "amount": 0.5},
]
const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Town := preload("res://slice/town.gd")
## Round the square, each looking at the well in the middle.
const PLOTS := [Vector3(72.5, 0, -61.5), Vector3(81, 0, -72), Vector3(90, 0, -61), Vector3(71, 0, -83), Vector3(97, 0, -80), Vector3(83, 0, -86)]
const WELLS := [Vector3(46, 0, 70), Vector3(-46, 0, 70)]

var game: Node
var stage := 0
var only_show := false            # a picture of the town, for the opening film: it gives nothing
var ruins: Array = []             # what stands on each plot until it is rebuilt

func setup(owner_game: Node) -> void:
	game = owner_game
	for k in STAGES.size():
		ruins.append(_ruin(k) if not only_show else Node3D.new())

func bonus(kind: String) -> float:
	var out := 1.0
	for k in stage:
		if STAGES[k].perk == kind:
			out += STAGES[k].amount
	return out

func next() -> Dictionary:
	return {} if stage >= STAGES.size() else STAGES[stage]

## `score` is how many areas of the guardians have been restored.
func grow(score: int, quiet := false) -> void:
	while stage < STAGES.size() and score >= STAGES[stage].at:
		_build(stage)
		stage += 1
		if not quiet:
			game.say("The town: %s. %s" % [STAGES[stage - 1].name, STAGES[stage - 1].text], 8.0)
			game.sfx.play("buy", 0.7)

func _root(k: int) -> Node3D:
	var root := Node3D.new()
	root.position = PLOTS[k]
	var to: Vector3 = Town.SQUARE - PLOTS[k]
	root.rotation.y = atan2(to.x, to.z) if to.length() > 1.0 else 0.4
	add_child(root)
	return root

func _show(kit: Kit, mat: Material, root: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(mat)
	node.position = at
	root.add_child(node)
	return node

## Broken footings, burnt posts and a year of weeds.
func _ruin(k: int) -> Node3D:
	var root := _root(k)
	var kit := Kit.new(k + 900)
	var leafy := Kit.new(k + 920)
	if k == 1:                               # the well has only fallen in
		for n in 9:
			var a := TAU * n / 9.0
			if n % 4 != 1:
				Houses.stones(kit, Vector3(0.98, 0.35 + 0.3 * (n % 3), 0.4), Kit.put(Vector3(sin(a), 0, cos(a)) * 1.35, Vector3(0, a, 0)), Houses.STONE, 0.4)
		kit.beam(Vector3(-1.3, 0, 0), Vector3(-1.5, 1.7, 0.2), 0.16, Houses.WOOD.darkened(0.3))
		kit.beam(Vector3(1.8, 0.1, 1.6), Vector3(0.4, 0.5, 0.9), 0.16, Houses.WOOD.darkened(0.3))
		leafy.fern(Vector3(0.2, 0, 0.1), 0.9, 9, Color(0.17, 0.31, 0.06))
		leafy.fern(Vector3(1.9, 0, -0.4), 0.6, 7, Color(0.17, 0.31, 0.06))
	else:
		kit.posts = true
		for side in [[5.2, 0.0, -2.2, 1.3], [4.4, PI * 0.5, -2.6, 0.9], [4.4, PI * 0.5, 2.6, 0.45], [2.0, 0.0, 2.2, 0.4]]:
			Houses.stones(kit, Vector3(side[0], side[3], 0.42), Kit.put(Vector3.ZERO, Vector3(0, side[1], 0)) * Kit.put(Vector3(0, 0, side[2])), Houses.STONE, 0.5)
		for post in [Vector3(-2.5, 2.3, -2.1), Vector3(2.4, 1.5, -2.1), Vector3(-2.5, 1.1, 2.0)]:
			kit.beam(Vector3(post.x, 0, post.z), post + Vector3(0.2, 0, 0.1), 0.2, Houses.WOOD.darkened(0.45))
		kit.beam(Vector3(-2.3, 2.1, -1.9), Vector3(0.9, 0.25, 1.1), 0.18, Houses.WOOD.darkened(0.45))
		kit.beam(Vector3(-1.4, 0.12, 0.2), Vector3(1.8, 0.3, -1.2), 0.18, Houses.WOOD.darkened(0.45))
		leafy.ivy(Vector3(-0.6, 0, -1.95), Vector3.RIGHT, Vector3.BACK, 3.6, 1.3, 170)
		leafy.bush(Vector3(1.5, 0, -0.6), Vector3(1.0, 1.0, 0.9), 150, Color(0.14, 0.26, 0.055), 0.26)
		leafy.bush(Vector3(-1.3, 0, 1.3), Vector3(0.7, 0.6, 0.7), 90, Color(0.18, 0.30, 0.06), 0.22, Color(0.85, 0.8, 0.5))
		for n in 6:
			leafy.fern(Vector3(sin(n * 2.4) * 2.9, 0, cos(n * 2.4) * 2.7), 0.6, 7, Color(0.17, 0.31, 0.06))
	Kit.harden(root, kit.blocks)
	_show(kit, Kit.material(1.0), root)
	_show(leafy, Kit.leaves(), root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

func _build(k: int) -> void:
	ruins[k].queue_free()
	var town: Node3D = game.scenery.town
	var root := _root(k)
	var kit := Kit.new(k + 940)
	kit.posts = true
	var new_ := Kit.material(0.12)            # freshly built: hardly any moss
	match k:
		0:                                   # the bakery, and its oven outside
			var stack := Houses.home(kit, null, 5.6, 4.4, 1, 7, 0.0)
			town.smoke(root, stack)
			var at := Kit.put(Vector3(4.2, 0, 1.0), Vector3(0, -0.4, 0))
			Houses.stones(kit, Vector3(2.0, 0.8, 1.9), at, Color("8d7f72"))
			kit.turned([Vector2(0.98, 0.8), Vector2(0.95, 1.15), Vector2(0.72, 1.55), Vector2(0.3, 1.78), Vector2(0, 1.8)], 14, at, Color("b0694a"))
			kit.turned([Vector2(0.36, 0), Vector2(0.36, 0.04), Vector2(0, 0.05)], 12, at * Kit.put(Vector3(0, 1.12, 0.93), Vector3(PI * 0.5, 0, 0)), Color(1.0, 0.45, 0.12, 0.0))
			Houses.chimney(kit, Vector3(4.3, 1.5, 0.6), 1.2, 0.45)
			kit.block(Vector3(2.0, 1.8, 1.9), at * Kit.put(Vector3(0, 0.9, 0)))
			kit.block(Vector3(2.2, 0.95, 0.8), Kit.put(Vector3(-1.6, 0.47, 3.4)))
			kit.box(Vector3(2.2, 0.08, 0.8), Kit.put(Vector3(-1.6, 0.9, 3.4)), kit.vary(Houses.PALE), true)
			for x in [-2.5, -0.7]:
				kit.box(Vector3(0.1, 0.9, 0.7), Kit.put(Vector3(x, 0.45, 3.4)), Houses.WOOD)
			for n in 9:                          # loaves
				kit.ball(Vector3(0.17, 0.1, 0.11), Vector3(-2.4 + n % 5 * 0.4, 1.02, 3.22 + n / 5 * 0.3), kit.vary(Color("c98a45")), 9)
		1:
			for n in 12:
				var a := TAU * n / 12.0
				Houses.stones(kit, Vector3(0.78, 1.0, 0.36), Kit.put(Vector3(sin(a), 0, cos(a)) * 1.32, Vector3(0, a, 0)), Color("9a948a"), 0.4)
				kit.box(Vector3(0.8, 0.12, 0.5), Kit.put(Vector3(sin(a) * 1.32, 1.06, cos(a) * 1.32), Vector3(0, a, 0)), kit.vary(Color("a8a196")))
			kit.turned([Vector2(1.15, 0.78), Vector2(0, 0.79)], 16, Transform3D(), Color("3f7fa8"))
			kit.round_block(1.56, 1.12, Vector3.ZERO)
			for x in [-1.35, 1.35]:
				kit.beam(Vector3(x, 0.9, 0), Vector3(x, 2.9, 0), 0.17, Houses.WOOD)
			kit.beam(Vector3(-1.5, 2.2, 0), Vector3(1.6, 2.2, 0), 0.14, Houses.PALE)
			kit.turned([Vector2(0.15, -0.5), Vector2(0.15, 0.5)], 10, Kit.put(Vector3(0, 2.2, 0), Vector3(0, 0, PI * 0.5)), Color("cbb98f"))
			kit.beam(Vector3(0.1, 2.1, 0.12), Vector3(0.1, 1.4, 0.12), 0.03, Color("cbb98f"))
			kit.turned([Vector2(0.14, 1.1), Vector2(0.19, 1.42), Vector2(0.16, 1.42), Vector2(0, 1.3)], 10, Kit.put(Vector3(0.1, 0, 0.12)), Houses.PALE)
			Houses.roof(kit, 2.9, 1.9, 2.75, 1.0, Color("3f6d8d"), Houses.PALE, 0.35, 0.05)
			for well: Vector3 in WELLS if not only_show else []:
				game.add_cauldron(well)
		2:                                   # the smithy: a shed open to the square
			for x in [-2.9, 0.0, 2.9]:
				for z in [-2.1, 2.1]:
					kit.beam(Vector3(x, 0, z), Vector3(x, 2.7, z), 0.24, kit.vary(Houses.WOOD))
			for x in [-2.9, 2.9]:
				kit.beam(Vector3(x, 1.8, 2.1), Vector3(x * 0.72, 2.65, 2.1), 0.14, Houses.WOOD)
			Houses.stones(kit, Vector3(6.0, 2.7, 0.45), Kit.put(Vector3(0, 0, -2.1)), Color("77706a"), 0.6)
			Houses.stones(kit, Vector3(4.0, 1.5, 0.35), Kit.put(Vector3(-2.9, 0, 0), Vector3(0, PI * 0.5, 0)), Color("77706a"), 0.6)
			Houses.roof(kit, 6.2, 4.6, 2.7, 2.0, Color("4a4d57"), Color("8d7358"), 0.5, 0.05)
			Houses.stones(kit, Vector3(1.7, 0.95, 1.3), Kit.put(Vector3(-1.6, 0, -1.2)), Color("6b625c"), 0.4)
			kit.ball(Vector3(0.6, 0.2, 0.45), Vector3(-1.6, 0.97, -1.15), Color(1.0, 0.42, 0.10, 0.0), 10, 0.08)
			Houses.chimney(kit, Vector3(-1.6, 2.2, -1.6), 3.2, 0.9)
			kit.turned([Vector2(0.34, 0), Vector2(0.3, 0.6), Vector2(0, 0.6)], 10, Kit.put(Vector3(0.9, 0, 0.7)), Houses.WOOD)
			kit.box(Vector3(0.62, 0.16, 0.26), Kit.put(Vector3(0.9, 0.84, 0.7)), Houses.IRON, true)
			kit.box(Vector3(0.3, 0.2, 0.2), Kit.put(Vector3(0.9, 0.68, 0.7)), Houses.IRON)
			kit.turned([Vector2(0.1, 0), Vector2(0, 0.34)], 8, Kit.put(Vector3(1.2, 0.85, 0.7), Vector3(0, 0, -PI * 0.5)), Houses.IRON)
			for n in 5:                          # work hung on the back wall
				kit.beam(Vector3(0.6 + n * 0.45, 1.2, -1.82), Vector3(0.6 + n * 0.45, 2.1, -1.82), 0.05, Houses.PALE)
				kit.box(Vector3(0.26, 0.16, 0.06), Kit.put(Vector3(0.6 + n * 0.45, 2.1, -1.8)), Houses.IRON.lightened(0.2), true)
			Houses.barrel(kit, Vector3(2.2, 0, 1.4))
			kit.round_block(0.36, 0.95, Vector3(0.9, 0, 0.7))
			kit.block(Vector3(0.3, 1.24, 1.24), Kit.put(Vector3(3.2, 0.62, 0.6)))
			Houses.wheel(kit, Kit.put(Vector3(3.2, 0.62, 0.6), Vector3(0, 0, 0.16)), 0.62)
			town.smoke(root, Vector3(-1.6, 6.0, -1.6))
		3:                                   # three stalls
			for n in 3:
				var where := Kit.put(Vector3((n - 1) * 3.5, 0, absf(n - 1.0) * 1.0), Vector3(0, -(n - 1) * 0.35, 0))
				var cloth: Color = [Color("c4473a"), Color("3f7aa0"), Color("d09a34")][n]
				for x in [-1.35, 1.35]:
					kit.beam(where * Vector3(x, 0, 0.8), where * Vector3(x, 2.15, 0.8), 0.1, Houses.WOOD)
					kit.beam(where * Vector3(x, 0, -0.8), where * Vector3(x, 2.65, -0.8), 0.1, Houses.WOOD)
				for strip in 8:                      # a striped awning with a scalloped edge
					var colour := cloth if strip % 2 == 0 else Color("efe6d0")
					kit.box(Vector3(0.375, 0.05, 2.15), where * Kit.put(Vector3((strip - 3.5) * 0.375, 2.4, 0.05), Vector3(0.3, 0, 0)), colour, true)
					kit.box(Vector3(0.36, 0.26, 0.04), where * Kit.put(Vector3((strip - 3.5) * 0.375, 1.98, 1.08)), colour.darkened(0.1), true)
				Houses.boards(kit, 2.7, 0.85, where * Kit.put(Vector3(0, 0, 0.55)), Houses.PALE)
				kit.block(Vector3(2.8, 1.15, 1.35), where * Kit.put(Vector3(0, 0.57, 0.05)))
				kit.block(Vector3(3.0, 0.9, 2.2), where * Kit.put(Vector3(0, 2.4, 0.05), Vector3(0.3, 0, 0)))
				kit.box(Vector3(2.8, 0.07, 1.2), where * Kit.put(Vector3(0, 0.88, 0.05)), Houses.PALE.lightened(0.1), true)
				for g in 4:                          # trays of what is for sale
					var ware: Color = [Color("c8402e"), Color("7fa348"), Color("dd8a2a"), Color("e8dcc0"), Color("8a5a9c"), Color("d8b04a")][(n * 2 + g) % 6]
					var tray := where * Kit.put(Vector3((g - 1.5) * 0.66, 0.98, 0.1), Vector3(0.2, 0, 0))
					kit.box(Vector3(0.6, 0.14, 0.75), tray, Houses.WOOD, true)
					for b in 12:
						kit.ball(Vector3.ONE * 0.085, tray * Vector3((b % 4 - 1.5) * 0.14, 0.11, (b / 4 - 1) * 0.22), kit.vary(ware, 0.2), 7)
			Houses.crate(kit, Vector3(1.8, 0, -0.9), 0.6, Color("7fa348"))
			Houses.barrel(kit, Vector3(-1.8, 0, -0.8))
		4:                                   # the windmill
			Houses.stones(kit, Vector3(4.4, 0.4, 4.4), Transform3D(), Houses.STONE, 0.7)
			kit.round_block(2.42, 9.0, Vector3.ZERO)
			kit.block(Vector3(1.1, 0.8, 0.6), Kit.put(Vector3(2.65, 0.4, 1.7)))
			kit.turned([Vector2(2.28, 0.3), Vector2(2.03, 2.8)], 14, Transform3D(), Color("6f675c"))
			for row in 8:                        # fieldstone, course by course
				var r := remap(row, 0.0, 7.0, 2.30, 2.09)
				for n in 17:
					var a := TAU * (n + 0.5 * (row % 2)) / 17.0
					kit.box(Vector3(TAU * r / 17.0 * 0.94, 0.29, 0.16), Kit.put(Vector3(sin(a) * r, 0.46 + row * 0.312, cos(a) * r), Vector3(-0.08, a, kit.rng.randf_range(-0.03, 0.03))), kit.vary(Color("b3a692"), 0.17))
			kit.turned([Vector2(2.14, 2.8), Vector2(1.6, 7.0)], 12, Transform3D(), Color("e2d5b8"))
			for y in [2.8, 4.9, 7.0]:
				var r := remap(y, 2.8, 7.0, 2.22, 1.68)
				kit.turned([Vector2(r - 0.02, y - 0.1), Vector2(r + 0.03, y), Vector2(r - 0.05, y + 0.1)], 12, Transform3D(), Houses.TIMBER)
			for n in 12:
				var a := TAU * n / 12.0
				var out := Vector3(sin(a), 0, cos(a))
				kit.beam(out * 2.14 + Vector3(0, 2.8, 0), out * 1.62 + Vector3(0, 7.0, 0), 0.12, kit.vary(Houses.TIMBER))
			kit.turned([Vector2(2.0, 6.9), Vector2(1.95, 7.05), Vector2(1.2, 8.3), Vector2(0.4, 9.1), Vector2(0, 9.3)], 12, Transform3D(), Color("8a4a32"), Vector2.ONE, 0.01)
			Houses.door(kit, Kit.put(Vector3(0, 0.3, 2.22), Vector3(-0.06, 0, 0)), Houses.PAINT[2])
			for y in [3.9, 5.8]:
				Houses.window(kit, Kit.put(Vector3(0, y, remap(y, 2.8, 7.0, 2.12, 1.6) + 0.02), Vector3(-0.12, 0, 0)), 0.6, 0.75, Houses.PAINT[2], false)
			for n in 4:
				kit.ball(Vector3(0.42, 0.3, 0.3), Vector3(2.4 + n % 2 * 0.5, 0.24 + n / 2 * 0.4, 1.7), kit.vary(Color("d9cba6")), 9)
			var sails := Kit.new(77)
			sails.turned([Vector2(0.22, -0.9), Vector2(0.26, 0.2), Vector2(0, 0.45)], 8, Kit.put(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), Houses.TIMBER)
			for arm in 4:
				var t := Kit.put(Vector3.ZERO, Vector3(0, 0, arm * PI * 0.5 + 0.3))
				sails.beam(t.origin, t * Vector3(0, 4.7, 0), 0.14, Houses.TIMBER)
				for bar in 9:
					sails.beam(t * Vector3(-0.12, 0.9 + bar * 0.46, 0), t * Vector3(0.95, 0.9 + bar * 0.46, 0.06), 0.05, Houses.PALE)
				sails.beam(t * Vector3(0.95, 0.9, 0.06), t * Vector3(0.95, 4.6, 0.06), 0.05, Houses.PALE)
				sails.box(Vector3(0.9, 3.5, 0.03), t * Kit.put(Vector3(0.5, 2.75, 0.07), Vector3(0, -0.06, 0)), sails.vary(Color("ece2c8"), 0.05), true)
			var hub := _show(sails, new_, root, Vector3(0, 7.5, 2.7))
			var spin := create_tween().set_loops()
			spin.tween_property(hub, "rotation:z", TAU, 14.0).from(0.0)
		5:                                   # the hall with its bell, a statue of him, and lights
			Houses.home(kit, null, 7.6, 5.2, 2, 9, 0.0)
			kit.base = Kit.put(Vector3(0, 1.15, 0))      # the belfry stands on the ridge
			for x in [-0.7, 0.7]:
				for z in [-0.7, 0.7]:
					kit.beam(Vector3(x, 6.4, z), Vector3(x, 10.0, z), 0.18, Houses.TIMBER)
			kit.box(Vector3(1.8, 1.4, 1.8), Kit.put(Vector3(0, 7.8, 0)), Color("e6d6b4"), true)
			kit.box(Vector3(1.9, 0.14, 1.9), Kit.put(Vector3(0, 8.55, 0)), Houses.TIMBER, true)
			kit.turned([Vector2(0.38, 8.85), Vector2(0.27, 9.05), Vector2(0.2, 9.4), Vector2(0, 9.5)], 12, Transform3D(), Color("c99a3a"))
			kit.box(Vector3(2.1, 0.12, 2.1), Kit.put(Vector3(0, 9.95, 0)), Houses.TIMBER, true)
			kit.turned([Vector2(1.5, 9.95), Vector2(0.55, 11.1), Vector2(0, 12.6)], 4, Kit.put(Vector3.ZERO, Vector3(0, PI * 0.25, 0)), Color("4f6076"))
			kit.base = Transform3D()
			# him, asleep on a plinth
			var where := Kit.put(Vector3(-5.6, 0, 5.2), Vector3(0, 0.5, 0))
			Houses.stones(kit, Vector3(2.6, 0.9, 1.6), where, Color("9a948a"))
			kit.block(Vector3(2.8, 1.5, 1.8), where * Kit.put(Vector3(0, 0.75, 0)))
			kit.box(Vector3(2.8, 0.12, 1.8), where * Kit.put(Vector3(0, 0.95, 0)), Color("aaa398"), true)
			for bit in [[Vector3(0.55, 0.3, 0.45), Vector3(0.1, 1.25, 0)], [Vector3(0.26, 0.26, 0.25), Vector3(0.88, 1.27, 0)], [Vector3(0.42, 0.18, 0.17), Vector3(-0.65, 1.15, 0.22)],
					[Vector3(0.42, 0.18, 0.17), Vector3(-0.65, 1.15, -0.22)], [Vector3(0.42, 0.15, 0.16), Vector3(0.1, 1.13, 0.6)], [Vector3(0.42, 0.15, 0.16), Vector3(0.1, 1.13, -0.6)]]:
				kit.ball(bit[0], where * bit[1], kit.vary(Color("c2a477")), 10, 0.05)
			# strings of flags and lights from the hall to poles by the square
			for s in [-1.0, 1.0]:
				var from := Vector3(s * 3.9, 5.2, 3.0)
				var to := Vector3(s * 4.6, 3.6, 10.5)
				kit.beam(Vector3(to.x, 0, to.z), to, 0.14, Houses.WOOD)
				var before := from
				for n in range(1, 15):
					var t := n / 14.0
					var here := from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.8, 0)
					kit.beam(before, here, 0.02, Houses.WOOD)
					if n % 3 == 0:
						kit.ball(Vector3.ONE * 0.09, here - Vector3(0, 0.1, 0), Color(1.0, 0.82, 0.45, 0.0), 8)
					else:
						kit.triangle(here + Vector3(0, 0, -0.16), here + Vector3(0, 0, 0.16), here - Vector3(0, 0.34, 0), Houses.BLOOMS[n % 5])
						kit.triangle(here + Vector3(0, 0, 0.16), here + Vector3(0, 0, -0.16), here - Vector3(0, 0.34, 0), Houses.BLOOMS[n % 5])
					before = here
	Kit.harden(root, kit.blocks)
	_show(kit, new_, root)
