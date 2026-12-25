extends RefCounted
## Everything Bodkin sells, as a thing you can look at: the real tools, the real
## bags, a potion for each ability, and pixies in jars. Each comes centred on its
## own middle, front toward +z, about half a metre big.

const Finish := preload("res://slice/finish.gd")
const Kit := preload("res://slice/kit.gd")
const Upgrades := preload("res://slice/upgrades.gd")
const Hook := preload("res://slice/hook.gd")
const BRASS := Color("c8993f")
const CORK := Color("a8794a")
const PAPER := Color("e9dcb8")

## Bottles: profiles of the glass, from the bottom up. `sides` below 9 has corners.
const BOTTLES := {
	"round": {"sides": 24, "glass": [Vector2(0.06, 0.0), Vector2(0.11, 0.015), Vector2(0.155, 0.08), Vector2(0.165, 0.14), Vector2(0.145, 0.205), Vector2(0.085, 0.26), Vector2(0.045, 0.285), Vector2(0.042, 0.36), Vector2(0.058, 0.375), Vector2(0.056, 0.39)]},
	"tall": {"sides": 24, "glass": [Vector2(0.075, 0.0), Vector2(0.09, 0.02), Vector2(0.082, 0.12), Vector2(0.094, 0.24), Vector2(0.075, 0.33), Vector2(0.04, 0.375), Vector2(0.036, 0.44), Vector2(0.05, 0.452), Vector2(0.048, 0.468)]},
	"flask": {"sides": 24, "glass": [Vector2(0.15, 0.0), Vector2(0.165, 0.02), Vector2(0.155, 0.055), Vector2(0.105, 0.17), Vector2(0.055, 0.28), Vector2(0.045, 0.31), Vector2(0.044, 0.37), Vector2(0.062, 0.383), Vector2(0.06, 0.40)]},
	"square": {"sides": 4, "glass": [Vector2(0.13, 0.0), Vector2(0.15, 0.02), Vector2(0.15, 0.22), Vector2(0.125, 0.25), Vector2(0.055, 0.275), Vector2(0.052, 0.34), Vector2(0.07, 0.35), Vector2(0.068, 0.37)]},
	"gem": {"sides": 6, "glass": [Vector2(0.05, 0.0), Vector2(0.085, 0.01), Vector2(0.16, 0.13), Vector2(0.15, 0.18), Vector2(0.06, 0.29), Vector2(0.045, 0.31), Vector2(0.044, 0.38), Vector2(0.06, 0.39), Vector2(0.058, 0.41)]},
	"twin": {"sides": 24, "glass": [Vector2(0.08, 0.0), Vector2(0.125, 0.03), Vector2(0.14, 0.09), Vector2(0.115, 0.15), Vector2(0.065, 0.185), Vector2(0.09, 0.215), Vector2(0.105, 0.26), Vector2(0.085, 0.31), Vector2(0.04, 0.34), Vector2(0.038, 0.40), Vector2(0.053, 0.41), Vector2(0.051, 0.427)]},
}
## Ability: bottle, colour, and how strong a brew (gold bands round the neck).
const POTIONS := {
	"sprint": ["tall", Color("ffb52e"), 1], "sprint2": ["tall", Color("ff7a1f"), 2],
	"quick1": ["flask", Color("4fd0ff"), 1], "quick2": ["flask", Color("3a7bff"), 2],
	"boots": ["round", Color("fff07a"), 1], "legs": ["twin", Color("ff5a4f"), 1],
	"dexterity": ["gem", Color("ff8fd0"), 1],
	"cloak": ["twin", Color("a7f0e0"), 1], "wind_boots": ["gem", Color("6ff0c8"), 2], "levitation": ["round", Color("c79bff"), 2],
	"keen_eye": ["round", Color("ffd84a"), 2], "stride": ["tall", Color("7fe0ff"), 3],
	"deep_hands": ["flask", Color("e0443a"), 3], "charm1": ["gem", Color("a8d84a"), 1], "charm2": ["gem", Color("9ab6c8"), 2], "charm3": ["gem", Color("f0f4ff"), 3],
	"flow1": ["twin", Color("ffc84a"), 1], "flow2": ["twin", Color("ffa62e"), 2], "flow3": ["twin", Color("ff7f2e"), 3],
	"burst1": ["flask", Color("fff36b"), 1], "burst2": ["flask", Color("ffe02e"), 2], "burst3": ["flask", Color("ffc400"), 3], "burst4": ["flask", Color("fffbd0"), 4],
	"rain": ["tall", Color("3f8cff"), 1],
	"clover1": ["round", Color("4fdc5a"), 1], "clover2": ["round", Color("1fc47a"), 2],
	"dexterity2": ["gem", Color("ff5fc0"), 2], "deep_hands2": ["flask", Color("b8203a"), 4], "charm4": ["gem", Color("b9a8ff"), 4], "charm5": ["gem", Color("ffe9a0"), 5],
	"spice1": ["square", Color("ff8a4a"), 1], "spice2": ["square", Color("ff6a3a"), 2], "spice3": ["square", Color("f04a3a"), 3], "spice4": ["square", Color("d8305a"), 4], "spice5": ["square", Color("b83ad0"), 5],
}
## Sticky boots: leather, the slime under the soles, and how many buckles.
const BOOTS := {"climb1": [Color("8a5a34"), Color("7fe04a"), 1], "climb2": [Color("4f6b45"), Color("4fe0b0"), 2], "climb3": [Color("3f4f78"), Color("58c8ff"), 3],
	"spider": [Color("4a3560"), Color("c07bff"), 0], "stone_grip": [Color("7a6a58"), Color("ffc24a"), 4]}
## Pixies: how many in the jar, their light, and how big they are.
const JARS := {
	"pixie1": [1, Color("8fe8ff"), 1.0], "pixies": [2, Color("8fe8ff"), 0.82], "courier": [1, Color("ffc36b"), 1.0], "bright": [2, Color("fff2a0"), 0.82],
	"mitts1": [1, Color("a8f08a"), 1.0], "mitts2": [1, Color("7fe0a0"), 1.0], "mitts3": [1, Color("5fd8c0"), 1.0], "mitts4": [1, Color("5fb8f0"), 1.0], "mitts5": [1, Color("a88cff"), 1.0], "wings1": [1, Color("fff2a0"), 1.0], "wings3": [3, Color("fff2a0"), 0.7],
	"swarm": [4, Color("8fe8ff"), 0.6], "swarm2": [6, Color("c8b8ff"), 0.5], "greater": [2, Color("ff9be8"), 0.95], "elders": [3, Color("ffd76a"), 0.8],
}
## How a tool is turned to show its best side.
const SHOW := {"grab": Vector3(PI * 0.5, 0, 0), "scraper": Vector3(PI * 0.5, 0, 0), "brush": Vector3(0.35, 0.5, 0), "rotary": Vector3(0.3, 0, 0),
	"vacuum": Vector3(0.12, 1.25, 0), "sprayer": Vector3(0.1, 1.25, 0), "staff": Vector3.ZERO}

static func make(id: String, game: Node) -> Node3D:
	if POTIONS.has(id):
		return potion(id)
	if JARS.has(id):
		return jar(id)
	if BOOTS.has(id):
		return boots(id)
	var up := Upgrades.find(id)
	if up.category == 4:
		return carved(up, game)
	var out := Node3D.new()
	var inside: Node3D
	if up.category == 0:
		inside = game.cleaning.model(up.index)
		inside.rotation = SHOW[up.kind]
	elif id == "grapple":
		inside = Hook.display()
	else:
		inside = (load("res://assets/items/%s.glb" % id) as PackedScene).instantiate()
		Finish.dress(inside)
	out.add_child(inside)
	var room := bounds(inside)
	inside.position = -room.get_center()
	out.set_meta("size", room.size)
	return out

## A tool of yours with its runes glowing round it: one, two, or three and gold.
static func carved(up: Dictionary, game: Node) -> Node3D:
	var out := make(up.tool, game) if up.tool != "hands" else make("gloves", game)
	var size: Vector3 = out.get_meta("size")
	var far := maxf(size.x, maxf(size.y, size.z))
	for n: int in up.level:
		var a: float = TAU * n / up.level + 0.9
		var stone := Sprite3D.new()
		stone.texture = load("res://assets/icons/rune.png")
		stone.modulate = Color(1.35, 1.1, 0.6) if up.level == 3 else Color.WHITE
		stone.pixel_size = far * 0.3 / stone.texture.get_width()
		stone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stone.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		stone.position = Vector3(cos(a) * 0.62, 0.3 + 0.12 * sin(a * 2.0), sin(a) * 0.62) * far
		out.add_child(stone)
	return out

## The room a thing takes up, in its parent's space.
static func bounds(thing: Node3D) -> AABB:
	var all := AABB()
	var first := true
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D()
		var node: Node3D = mesh
		while true:
			at = node.transform * at
			if node == thing:
				break
			node = node.get_parent()
		var box: AABB = at * mesh.mesh.get_aabb()
		all = box if first else all.merge(box)
		first = false
	return all

static func glass(tint := Color(0.75, 0.95, 0.9)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.2)
	mat.roughness = 0.06
	mat.metallic_specular = 0.9
	mat.rim_enabled = true
	mat.rim = 0.9
	mat.rim_tint = 0.2
	return mat

static func _part(out: Node3D, kit: Kit, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(mat)
	out.add_child(node)
	return node

static func potion(id: String) -> Node3D:
	var brew: Array = POTIONS[id]
	var shape: Dictionary = BOTTLES[brew[0]]
	var colour: Color = brew[1]
	var glass_: Array = shape.glass
	var tall: float = glass_[-1].y
	var out := Node3D.new()
	var body := Node3D.new()
	body.position.y = -tall * 0.5
	out.add_child(body)
	# the brew: the same shape, a little smaller, up to the shoulder
	var fill := []
	var top := tall * 0.62
	var wide := 0.0
	for n in glass_.size():
		var p: Vector2 = glass_[n]
		if p.y >= top:
			var before: Vector2 = glass_[n - 1]
			wide = lerpf(before.x, p.x, (top - before.y) / (p.y - before.y)) - 0.012
			fill.append(Vector2(wide, top))
			break
		fill.append(Vector2(p.x - 0.012, p.y + (0.012 if n == 0 else 0.0)))
	var kit := Kit.new(1)
	var turn := Kit.put(Vector3.ZERO, Vector3(0, PI / shape.sides, 0))
	kit.turned([Vector2(0, 0.012)] + fill, shape.sides, turn, Color.WHITE)
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = colour.darkened(0.42)
	liquid.emission_enabled = true
	liquid.emission = colour
	liquid.emission_energy_multiplier = 0.22
	liquid.roughness = 0.25
	liquid.rim_enabled = true
	liquid.rim = 0.7
	_part(body, kit, liquid)
	kit = Kit.new(2)
	kit.turned([Vector2(wide, top), Vector2(0, top)], shape.sides, turn, Color.WHITE)
	for n in 5:                                  # froth on top
		var a := n * 2.4
		kit.ball(Vector3.ONE * (0.010 + 0.005 * (n % 3)), Vector3(sin(a) * wide * 0.6, top, cos(a) * wide * 0.6), Color.WHITE, 8)
	var froth: StandardMaterial3D = liquid.duplicate()
	froth.albedo_color = colour.lightened(0.15)
	froth.emission = colour.lightened(0.2)
	_part(body, kit, froth)
	kit = Kit.new(3)
	kit.turned(glass_, shape.sides, turn, Color.WHITE)
	_part(body, kit, glass()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cork, bands and a paper tag on a string
	var neck: float = glass_[-3].x
	var under: float = glass_[-4].y
	kit = Kit.new(4)
	kit.turned([Vector2(neck * 0.8, tall - 0.04), Vector2(neck * 0.98, tall + 0.005), Vector2(neck * 1.05, tall + 0.04), Vector2(neck * 0.9, tall + 0.05), Vector2(0, tall + 0.05)], 14, Transform3D(), CORK)
	for n in brew[2]:
		var y: float = under + 0.012 + n * 0.019
		kit.turned([Vector2(neck + 0.002, y - 0.007), Vector2(neck + 0.012, y), Vector2(neck + 0.002, y + 0.007)], 16, Transform3D(), BRASS)
	var hang := Vector3(neck + 0.012, under + 0.008, 0.02)
	kit.beam(hang, hang + Vector3(0.028, -0.055, 0.03), 0.004, Color("cbb98f"))
	kit.box(Vector3(0.05, 0.075, 0.004), Kit.put(hang + Vector3(0.036, -0.09, 0.036), Vector3(0.1, 0.5, -0.35)), PAPER, true)
	kit.ball(Vector3(0.012, 0.012, 0.004), hang + Vector3(0.0385, -0.095, 0.040), colour, 10)
	_part(body, kit, Kit.cloth())
	out.set_meta("size", Vector3(0.33, tall + 0.05, 0.33))
	return out

## A pair of stout boots with magic slime under the soles: it oozes out all round,
## and hangs down in drops.
static func boots(id: String) -> Node3D:
	var what: Array = BOOTS[id]
	var hide_: Color = (what[0] as Color).lightened(0.18)
	var goo := StandardMaterial3D.new()
	goo.albedo_color = (what[1] as Color).darkened(0.25)
	goo.emission_enabled = true
	goo.emission = what[1]
	goo.emission_energy_multiplier = 0.45
	goo.roughness = 0.12
	goo.rim_enabled = true
	goo.rim = 0.8
	var out := Node3D.new()
	for x: float in [-1.0, 1.0]:
		var boot := Node3D.new()
		boot.position = Vector3(x * 0.115, -0.21, 0.03 if x > 0 else -0.03)
		boot.rotation.y = x * 0.16
		out.add_child(boot)
		var kit := Kit.new(3)
		kit.ball(Vector3(0.085, 0.075, 0.115), Vector3(0, 0.085, 0.085), hide_, 18)                 # the toe
		kit.ball(Vector3(0.076, 0.080, 0.090), Vector3(0, 0.090, -0.035), hide_, 16)                # the heel
		kit.turned([Vector2(0.070, 0.10), Vector2(0.071, 0.17), Vector2(0.083, 0.27), Vector2(0.090, 0.33), Vector2(0.080, 0.33), Vector2(0.066, 0.22), Vector2(0, 0.20)], 18, Kit.put(Vector3(0, 0, -0.035)), hide_, Vector2(1.0, 1.08))
		kit.turned([Vector2(0.084, 0.295), Vector2(0.102, 0.305), Vector2(0.104, 0.35), Vector2(0.092, 0.362), Vector2(0.080, 0.35)], 18, Kit.put(Vector3(0, 0, -0.035)), hide_.lightened(0.28), Vector2(1.0, 1.08))
		kit.ball(Vector3(0.093, 0.022, 0.120), Vector3(0, 0.032, 0.080), Color("2e221a"), 18)       # the sole
		kit.ball(Vector3(0.082, 0.026, 0.090), Vector3(0, 0.030, -0.045), Color("2e221a"), 16)
		for n in what[2]:                        # one more buckle with every better pair
			var y: float = 0.135 + n * 0.048
			kit.turned([Vector2(0.074 + n * 0.004, y - 0.011), Vector2(0.082 + n * 0.004, y), Vector2(0.074 + n * 0.004, y + 0.011)], 18, Kit.put(Vector3(0, 0, -0.035)), Color("3a281c"), Vector2(1.0, 1.08))
			kit.box(Vector3(0.036, 0.030, 0.010), Kit.put(Vector3(0, y, 0.056 + n * 0.005)), BRASS, true)
		if what[2] == 0:                         # laces that crawl up by themselves
			for n in 5:
				var y := 0.13 + n * 0.036
				var z := 0.058 + n * 0.004
				kit.beam(Vector3(-0.04, y, z - 0.012), Vector3(0.04, y + 0.028, z), 0.008, what[1])
				kit.beam(Vector3(0.04, y, z - 0.012), Vector3(-0.04, y + 0.028, z), 0.008, what[1])
			for s: float in [-1.0, 1.0]:
				kit.tube([Vector3(0, 0.32, 0.075), Vector3(s * 0.05, 0.34, 0.10), Vector3(s * 0.06, 0.29, 0.115), Vector3(s * 0.02, 0.30, 0.09)], [0.005, 0.006, 0.006, 0.005], 6, what[1])
		_part(boot, kit, Kit.cloth())
		kit = Kit.new(5)
		kit.ball(Vector3(0.104, 0.020, 0.130), Vector3(0, 0.012, 0.078), Color.WHITE, 18)
		kit.ball(Vector3(0.094, 0.020, 0.102), Vector3(0, 0.012, -0.045), Color.WHITE, 16)
		for n in 11:
			var a := n * TAU / 11.0 + x
			var edge := Vector3(sin(a) * 0.096, 0.012, cos(a) * 0.17 + 0.02)
			kit.ball(Vector3(0.022, 0.017 + 0.012 * absf(sin(n * 2.3)), 0.022), edge, Color.WHITE, 9)
			if n % 3 == 0:                       # a drop on its string
				var low := 0.045 + 0.02 * sin(n * 1.7)
				kit.tube([edge, edge + Vector3(0, -low, 0)], [0.009, 0.005], 6, Color.WHITE)
				kit.ball(Vector3(0.012, 0.015, 0.012), edge + Vector3(0, -low - 0.008, 0), Color.WHITE, 9)
		_part(boot, kit, goo)
	out.set_meta("size", Vector3(0.44, 0.48, 0.40))
	return out

## Pixies in a glass jar with a brass lid. They flutter about; they are not unhappy.
static func jar(id: String) -> Node3D:
	const TALL := 0.46
	var out := Jar.new()
	var what: Array = JARS[id]
	var light: Color = what[1]
	out.fast = 1.8 if id in ["bright", "wings1", "wings3"] else 1.0
	var body := Node3D.new()
	body.position.y = -TALL * 0.5
	out.add_child(body)
	for n in what[0]:
		var pixie: Node3D = (load("res://assets/items/pixie.glb") as PackedScene).instantiate()
		pixie.scale = Vector3.ONE * 0.52 * what[2]
		body.add_child(pixie)
		out.pixies.append(pixie)
	if id == "courier":                      # one with a letter to carry
		var note := Kit.new(9)
		note.box(Vector3(0.17, 0.11, 0.012), Kit.put(Vector3(0, -0.21, 0)), PAPER, true)
		note.ball(Vector3(0.025, 0.025, 0.01), Vector3(0, -0.21, 0.008), Color("b5382e"), 12)
		_part(out.pixies[0], note, Kit.cloth())
	if id.begins_with("mitts"):              # wearing them, and proud of it
		var mitt: Node3D = (load("res://assets/items/gloves.glb") as PackedScene).instantiate()
		mitt.scale = Vector3.ONE * (0.36 + 0.08 * mini(int(id.right(1)), 3))
		mitt.rotation = Vector3(PI * 0.5, 0, 0)
		mitt.position = Vector3(0.05, -0.17, 0.08)
		out.pixies[0].add_child(mitt)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = light.lightened(0.2)
	var kit := Kit.new(5)
	for n in 9:                              # dust they leave
		var a := n * 2.4
		kit.ball(Vector3.ONE * 0.005, Vector3(sin(a) * 0.11, 0.04 + n * 0.04, cos(a) * 0.11), Color.WHITE, 6)
	_part(body, kit, shine)
	kit = Kit.new(6)
	kit.turned([Vector2(0.0, 0.0), Vector2(0.165, 0.0), Vector2(0.185, 0.025), Vector2(0.185, 0.34), Vector2(0.165, 0.385), Vector2(0.13, 0.405), Vector2(0.13, 0.43)], 28, Transform3D(), Color.WHITE)
	_part(body, kit, glass(light.lerp(Color.WHITE, 0.5))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit = Kit.new(7)
	var metal := Color("e0b850") if id == "elders" else BRASS
	kit.turned([Vector2(0.145, 0.405), Vector2(0.15, 0.415), Vector2(0.15, 0.45), Vector2(0.135, 0.46), Vector2(0, 0.462)], 28, Transform3D(), metal)
	for n in 6:                              # holes to breathe through
		var a := n * TAU / 6.0
		kit.ball(Vector3(0.012, 0.002, 0.012), Vector3(sin(a) * 0.075, 0.4625, cos(a) * 0.075), Color("2b2118"), 8)
	kit.turned([Vector2(0.187, 0.02), Vector2(0.193, 0.03), Vector2(0.187, 0.04)], 28, Transform3D(), metal)
	_part(body, kit, Kit.cloth())
	out.set_meta("size", Vector3(0.38, TALL, 0.38))
	out._process(0.0)
	return out

class Jar extends Node3D:
	var pixies: Array = []
	var fast := 1.0
	var _time := randf() * 9.0

	func _process(delta: float) -> void:
		_time += delta * fast
		var many := pixies.size()
		for n in many:
			var a: float = _time * (0.9 + 0.13 * n) + n * TAU / many
			var out := 0.0 if many == 1 else 0.062
			var pixie: Node3D = pixies[n]
			pixie.position = Vector3(sin(a) * out, 0.21 + sin(_time * 2.3 + n * 1.9) * 0.025 + (n - (many - 1) * 0.5) * 0.24 / maxf(many, 2.0), cos(a) * out)
			pixie.rotation = Vector3(0, sin(_time * 0.8 + n) * 0.7, sin(_time * 9.0 + n) * 0.05)
