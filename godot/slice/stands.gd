extends Node3D
## Bodkin's stands. There is one wherever the work is, all the way round the guardian,
## and all of them are empty: he and his wares are only ever in the one you walk up to.
## They come in a puff of sea-green smoke, and go in another when you leave.

const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Look := preload("res://slice/look.gd")
const COMES := 14.0               # metres: this near, and there he is
const GOES := 24.0
const ARRIVAL := 1.5              # seconds until everything is in its place
const SEA := Color("3df2c6")

var game: Node
var spots: Array = []             # [place, turn], the first by the wizard
var at := 0                       # the one he was in last
var here := true                  # is he in it?
var shop := Node3D.new()          # him and all that is his
var frames: Array = []            # the empty stands
var _goods := Node3D.new()
var _time := 9.0                  # since he came
var _left := 0.0                  # seconds until everything is gone
var _smoke := CPUParticles3D.new()
var _sparks := CPUParticles3D.new()
var _ring := MeshInstance3D.new()
var _ring_mat := StandardMaterial3D.new()
var _flash := OmniLight3D.new()
var _puff := 9.0

## Each turned to what it should face. The first stands as it always did, half to the wizard.
static func toward(places: Array, faces: Array) -> Array:
	var out: Array = []
	for n in places.size():
		var way: Vector3 = faces[n] - places[n]
		out.append([places[n], 0.5 if n == 0 else atan2(way.x, way.z)])
	return out

func setup(owner_game: Node, places: Array) -> void:
	game = owner_game
	spots = places
	_build_frames()
	_build_goods()
	add_child(shop)
	shop.add_child(_goods)
	shop.add_child(game.rack)
	game.keeper.game = game
	shop.add_child(game.keeper)
	_build_puff()
	_stand_at(0)

func _stand_at(n: int) -> void:
	at = n
	shop.position = spots[n][0]
	shop.rotation.y = spots[n][1]
	game.bench = spots[n][0]

## The stand to go to from there.
func nearest(from: Vector3) -> int:
	var best := 0
	for n in spots.size():
		if spots[n][0].distance_squared_to(from) < spots[best][0].distance_squared_to(from):
			best = n
	return best

func update(delta: float) -> void:
	_run_puff(delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			shop.visible = false
	if here and _time < ARRIVAL:
		_time += delta
		_arrive()
	if game.shop.visible or game.spell != null or game.shop.counter.showing():
		return
	var you: Vector3 = game.player.global_position
	var n := nearest(you)
	var far: float = spots[n][0].distance_to(you)
	if here and (n != at or far > GOES) and spots[at][0].distance_to(you) > COMES + 2.0:
		_go()
	elif far < COMES and not here:
		_come(n)

func _come(n: int) -> void:
	here = true
	_left = 0.0
	_stand_at(n)
	shop.visible = true
	_time = 0.0
	game.keeper.appear()
	_arrive()
	_burst(1.0)

func _go() -> void:
	here = false
	settle()
	_left = 0.16                                 # gone once the smoke hides it
	_burst(1.0)

## Everything where it belongs, at once.
func settle() -> void:
	_time = ARRIVAL
	_arrive()

## One thing after another pops up out of the smoke.
func _arrive() -> void:
	_goods.visible = _time > 0.12
	_goods.scale = Vector3(1, maxf(pop(_time - 0.12), 0.01), 1)
	var n := 0
	for id: String in game.rack.hung:
		var thing: Node3D = game.rack.hung[id]
		if not thing.has_meta("full"):
			thing.set_meta("full", thing.scale)
		thing.scale = thing.get_meta("full") * maxf(pop(_time - 0.45 - n * 0.045), 0.001)
		n += int(thing.visible)
	game.keeper.arrive(_time)

## 0 to 1 in a third of a second, with a little too much on the way.
static func pop(t: float) -> float:
	var f := clampf(t / 0.36, 0.0, 1.0)
	return 1.0 + 2.4 * pow(f - 1.0, 3.0) + 1.4 * pow(f - 1.0, 2.0)

# ---------- the puff ----------

func _build_puff() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	var fog := ShaderMaterial.new()
	fog.shader = preload("res://shaders/puff.gdshader")
	_smoke.mesh = ball
	_smoke.material_override = fog
	_smoke.amount = 46
	_smoke.lifetime = 1.15
	_smoke.explosiveness = 0.93
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(1.45, 0.6, 0.35)
	_smoke.direction = Vector3.UP
	_smoke.spread = 180.0
	_smoke.initial_velocity_min = 0.6
	_smoke.initial_velocity_max = 2.4
	_smoke.damping_min = 1.2
	_smoke.damping_max = 2.0
	_smoke.gravity = Vector3(0, 0.7, 0)
	_smoke.scale_amount_min = 0.8
	_smoke.scale_amount_max = 1.9
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.22, 0.95))
	grow.add_point(Vector2(1, 1.15))
	_smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(0.75, 1.0, 0.92, 0.95), Color(0.22, 0.88, 0.74, 0.8), Color(0.10, 0.55, 0.62, 0.0)])
	_smoke.color_ramp = fade
	var tints := Gradient.new()                  # from leaf green to sea blue
	tints.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	tints.colors = PackedColorArray([Color(1.5, 1.0, 0.62), Color.WHITE, Color(0.75, 0.92, 1.3)])
	_smoke.color_initial_ramp = tints
	var speck := SphereMesh.new()
	speck.radius = 0.028
	speck.height = 0.056
	speck.radial_segments = 6
	speck.rings = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("b8ffe9")
	_sparks.mesh = speck
	_sparks.material_override = glow
	_sparks.amount = 60
	_sparks.lifetime = 1.4
	_sparks.explosiveness = 0.9
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.6
	_sparks.direction = Vector3.UP
	_sparks.spread = 85.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 5.5
	_sparks.gravity = Vector3(0, -4.5, 0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.4
	for p: CPUParticles3D in [_smoke, _sparks]:
		p.one_shot = true
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.93
	hoop.outer_radius = 1.0
	hoop.rings = 40
	hoop.ring_segments = 6
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = SEA
	_ring.mesh = hoop
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_flash.light_color = SEA
	_flash.omni_range = 9.0
	_flash.visible = false
	add_child(_flash)

func _burst(much: float) -> void:
	_puff = 0.0
	for p: CPUParticles3D in [_smoke, _sparks]:
		p.global_transform = Transform3D(shop.global_basis, shop.global_transform * Vector3(-0.1, 1.6, -0.75))
		p.restart()
	_ring.global_position = shop.global_transform * Vector3(0, 0.12, 0.3)
	_flash.global_position = shop.global_transform * Vector3(-0.2, 1.7, 0.5)
	var near := clampf(game.player.global_position.distance_to(shop.global_position) / 4.0, 0.0, 9.0)
	game.sfx.play("plop", 0.7, 1.0 * much - near)
	game.sfx.play("chime", 1.7, -5.0 - near)

func _run_puff(delta: float) -> void:
	if _puff > 1.0:
		return
	_puff += delta
	var f := clampf(_puff / 0.7, 0.0, 1.0)
	_ring.visible = f < 1.0
	var wide := lerpf(0.4, 4.2, 1.0 - pow(1.0 - f, 3.0))
	_ring.scale = Vector3(wide, wide * 0.4, wide)
	_ring_mat.albedo_color.a = (1.0 - f) * 0.9
	_flash.visible = f < 1.0
	_flash.light_energy = 6.0 * pow(1.0 - f, 2.0)

# ---------- the stand ----------

func _build_frames() -> void:
	var kit := Kit.new(3)
	var leafy := Kit.new(4)
	for n in 5:                              # the bench itself
		kit.box(Vector3(2.7, 0.1, 0.21), Kit.put(Vector3(0, 0.95, (n - 2) * 0.22)), kit.vary(Houses.PALE), true)
	for x in [-1.15, 1.15]:
		for z in [-0.42, 0.42]:
			kit.beam(Vector3(x, 0, z), Vector3(x, 0.92, z), 0.15, kit.vary(Houses.WOOD))
		kit.beam(Vector3(x, 0.3, -0.42), Vector3(x, 0.3, 0.42), 0.1, Houses.WOOD)
	Houses.boards(kit, 2.6, 0.9, Kit.put(Vector3(0, 0, 0.44)), Houses.PALE.darkened(0.12), 0.24)      # closed in front: he keeps things under it
	kit.box(Vector3(2.6, 0.07, 0.04), Kit.put(Vector3(0, 0.26, 0.49)), Houses.WOOD, true)
	for x in [-1.27, 1.27]:
		Houses.boards(kit, 0.86, 0.9, Kit.put(Vector3(x, 0, 0), Vector3(0, PI * 0.5 * signf(x), 0)), Houses.PALE.darkened(0.12), 0.24)
	for x in [-1.9, 1.9]:                    # a lean-to over it, deep enough to live in
		kit.beam(Vector3(x, 0, -1.95), Vector3(x, 2.9, -1.95), 0.17, kit.vary(Houses.WOOD))
		kit.beam(Vector3(x, 0, 0.75), Vector3(x, 2.9, 0.75), 0.17, kit.vary(Houses.WOOD))
		kit.beam(Vector3(x, 2.2, 0.75), Vector3(x * 0.6, 2.85, 0.75), 0.11, Houses.WOOD)
	kit.beam(Vector3(-2.05, 2.85, 0.75), Vector3(2.05, 2.85, 0.75), 0.16, Houses.WOOD)
	kit.beam(Vector3(-1.9, 2.72, -0.5), Vector3(1.9, 2.72, -0.5), 0.12, Houses.WOOD)
	Houses.boards(kit, 3.8, 2.8, Kit.put(Vector3(0, 0, -1.97)), Houses.PALE.darkened(0.2), 0.27)
	kit.box(Vector3(3.8, 2.9, 0.03), Kit.put(Vector3(0, 1.45, -2.01)), Houses.WOOD, true)      # and behind them, so no light comes through
	Houses.boards(kit, 3.8, 2.8, Kit.put(Vector3(0, 0, -2.04), Vector3(0, PI, 0)), Houses.PALE, 0.27)
	for x in [-1.9, 1.9]:                    # closed in at the sides as far as the counter
		Houses.boards(kit, 1.5, 2.75, Kit.put(Vector3(x, 0, -1.2), Vector3(0, -PI * 0.5 * signf(x), 0)), Houses.PALE.darkened(0.2), 0.25)
		kit.box(Vector3(0.03, 2.75, 1.5), Kit.put(Vector3(x * 1.02, 1.375, -1.2)), Houses.WOOD, true)
		Houses.boards(kit, 1.5, 2.75, Kit.put(Vector3(x * 1.035, 0, -1.2), Vector3(0, PI * 0.5 * signf(x), 0)), Houses.PALE, 0.25)
		kit.beam(Vector3(x, 0, -0.42), Vector3(x, 2.75, -0.42), 0.13, kit.vary(Houses.WOOD))
	Houses.roof(kit, 4.0, 3.2, 2.88, 1.15, Color("8d3f34"), Houses.PALE, 0.4, 0.1)
	kit.beam(Vector3(-1.6, 2.46, 0.6), Vector3(-1.6, 2.8, 0.6), 0.03, Houses.IRON)
	kit.box(Vector3(1.75, 0.42, 0.06), Kit.put(Vector3(0, 2.42, 0.95)), Houses.WOOD, true)
	for x in [-0.7, 0.7]:
		kit.beam(Vector3(x, 2.55, 0.95), Vector3(x, 2.85, 0.84), 0.04, Houses.IRON)
	kit.box(Vector3(3.5, 0.06, 0.26), Kit.put(Vector3(0, 2.34, -1.82)), Houses.PALE, true)      # a shelf of jars and bottles
	kit.box(Vector3(2.0, 0.17, 0.62), Kit.put(Vector3(-0.1, 0.115, -0.95)), Houses.PALE, true)      # what he stands on to see over
	Houses.barrel(kit, Vector3(2.55, 0, -0.5))
	Houses.crate(kit, Vector3(-2.6, 0, -0.4), 0.7)
	Houses.crate(kit, Vector3(-2.55, 0.7, -0.45), 0.5)
	Houses.logs(kit, Kit.put(Vector3(0, 0, -2.5)), 2.6)
	leafy.ivy(Vector3(1.9, 0, -1.9), Vector3.BACK, Vector3.RIGHT, 1.1, 2.7, 130)
	leafy.fern(Vector3(2.9, 0, 0.1), 0.5, 7, Color(0.17, 0.31, 0.06))
	leafy.fern(Vector3(-3.1, 0, 0.1), 0.6, 7, Color(0.17, 0.31, 0.06))
	kit.block(Vector3(4.1, 2.9, 2.95), Kit.put(Vector3(0, 1.45, -0.62)))      # nobody walks through the counter, the posts or the wall
	var wood := kit.mesh(Kit.material(0.3))
	var green := leafy.mesh(Kit.leaves())
	for spot: Array in spots:
		var root := Node3D.new()
		root.position = spot[0]
		root.rotation.y = spot[1]
		add_child(root)
		for mesh: Mesh in [wood, green]:
			var node := MeshInstance3D.new()
			node.mesh = mesh
			root.add_child(node)
		var sign_ := Label3D.new()
		sign_.text = "BODKIN'S"
		sign_.modulate = Color("f3dfb0")
		sign_.font = Look.title()
		sign_.font_size = 76
		sign_.outline_size = 16
		sign_.position = Vector3(0, 2.42, 1.0)
		root.add_child(sign_)
		Kit.harden(root, kit.blocks)
		frames.append(root)

## What comes and goes with him: the lantern, the bottles, the herbs, the rug and the mirror.
func _build_goods() -> void:
	var kit := Kit.new(5)
	var leafy := Kit.new(6)
	kit.box(Vector3(0.18, 0.26, 0.18), Kit.put(Vector3(-1.6, 2.3, 0.6)), Houses.GLOW, true)
	kit.box(Vector3(0.24, 0.05, 0.24), Kit.put(Vector3(-1.6, 2.46, 0.6)), Houses.IRON, true)
	for n in 9:
		var tall := kit.rng.randf_range(0.14, 0.26)
		var fat := kit.rng.randf_range(0.055, 0.10)
		var at := Vector3(-1.55 + n * 0.385, 2.37, -1.80)
		var colour: Color = [Color("4f7f5a"), Color("8c5a3a"), Color("4c6f8f"), Color("a3893f"), Color("7d4a63")][(n * 3 + 4) % 5]
		kit.turned([Vector2(fat * 0.9, 0), Vector2(fat, tall * 0.55), Vector2(fat * 0.45, tall * 0.8), Vector2(fat * 0.5, tall), Vector2(0, tall)], 10, Kit.put(at), colour)
		kit.ball(Vector3(fat * 0.42, 0.025, fat * 0.42), at + Vector3(0, tall, 0), Color("b08a5a"), 7)
	for n in 5:                              # herbs hung up to dry
		var x := -0.6 + n * 0.42
		kit.beam(Vector3(x, 2.68, -0.5), Vector3(x, 2.5, -0.5), 0.015, Houses.PALE)
		for k in 6:
			var a := k * 1.05
			leafy.leaf(Vector3(x, 2.5, -0.5), Vector3(sin(a) * 0.35, -1.0, cos(a) * 0.35).normalized(), Vector3(cos(a), 0, -sin(a)), 0.26, 0.05, kit.vary([Color(0.25, 0.36, 0.12), Color(0.42, 0.24, 0.40), Color(0.45, 0.38, 0.14)][n % 3]))
	# a rug, and the tall mirror, turned a little to the wall
	kit.box(Vector3(2.3, 0.03, 0.95), Kit.put(Vector3(0, 0.02, -1.15)), Color("7d3a34"), true)
	kit.box(Vector3(2.0, 0.035, 0.68), Kit.put(Vector3(0, 0.02, -1.15)), Color("c79a4c"), true)
	kit.box(Vector3(1.85, 0.04, 0.55), Kit.put(Vector3(0, 0.02, -1.15)), Color("54606e"), true)
	kit.base = Kit.put(Vector3(1.58, 0, -1.25), Vector3(-0.10, -0.95, 0))
	kit.tube([Vector3(0.28, 0.10, 0), Vector3(0.30, 0.7, 0), Vector3(0.24, 1.35, 0), Vector3(0, 1.62, 0), Vector3(-0.24, 1.35, 0), Vector3(-0.30, 0.7, 0), Vector3(-0.28, 0.10, 0), Vector3(0.28, 0.10, 0)], [0.045, 0.045, 0.045, 0.055, 0.045, 0.045, 0.045, 0.045], 8, Color("c8993f"))
	kit.box(Vector3(0.52, 1.15, 0.03), Kit.put(Vector3(0, 0.70, -0.01)), Color("a9c4c9"), true)
	kit.box(Vector3(0.36, 0.26, 0.03), Kit.put(Vector3(0, 1.34, -0.01)), Color("a9c4c9"), true)
	kit.base = Transform3D()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.7, 2.2, 0.5)
	lamp.light_color = Color("ffc070")
	lamp.light_energy = 2.0
	lamp.omni_range = 4.6
	_goods.add_child(lamp)
	for pair in [[kit, Kit.material(0.3)], [leafy, Kit.leaves()]]:
		var node := MeshInstance3D.new()
		node.mesh = pair[0].mesh(pair[1])
		_goods.add_child(node)
