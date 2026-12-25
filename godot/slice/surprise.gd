extends Node3D
## What breaks up the work. Every minute or two of cleaning something happens
## right where you are: golden moss, a mossling, warm rain, a lost hen,
## a falling star. All of it is good; miss it and nothing is lost.
## Also here: what Osric left in his crevices, a few things nobody tells you about,
## and the small reward for every tenth of a side.

const Pat := preload("res://slice/pat.gd")
const Trinkets := preload("res://slice/trinkets.gd")
const Relic := preload("res://slice/relic.gd")
const MoonSponge := preload("res://slice/sponge.gd")
const Hen := preload("res://slice/hen.gd")
const Kit := preload("res://slice/kit.gd")
const Look := preload("res://slice/look.gd")
const Wares := preload("res://slice/wares.gd")

const FIRST := 55.0               # seconds of work before the first
const EVERY := Vector2(80, 130)   # seconds of work between them
const KINDS := ["golden", "mossling", "rain", "hen", "star"]
const LASTS := {"golden": 40.0, "mossling": 45.0, "rain": 35.0, "hen": 60.0, "star": 45.0}
const POUR := 40.0                # seconds of rain in the potion
const REFILL := 240.0             # and until the bottle is full again
const TENTH := 0.08               # of the magic in a side, spread over its ten tenths
const DUCK_AFTER := 20            # pours
const IDLE := 100.0

var game: Node
var on := true
var kind := ""                    # what is happening now
var time := 0.0
var at := Vector3.INF
var up := Vector3.UP
var seen := 0                     # surprises so far
var got := 0                      # of them, how many were caught
var found := {}                   # lost things Bodkin has had from you: "1:0" -> true
var carried := {}                 # and those still in your pocket
var eggs := {}                    # what you have stumbled on
var pours := 0
var rain_left := 0.0              # of the rain you made yourself
var rain_in := 0.0                # until you can again
var _bottle: Node3D               # on its way up
var _bottle_from := Vector3.ZERO
var _bottle_way := Vector3.ZERO
var _bottle_age := 0.0
var _in := FIRST
var _bag: Array = []              # what is still to come, shuffled
var _thing: Node3D
var _hits := 0
var _hop := 0.0
var _from := Vector3.ZERO
var _air := 1.0
var _sparks := CPUParticles3D.new()
var _shower := CPUParticles3D.new()
var _cloud := MeshInstance3D.new()
var _vapour := ShaderMaterial.new()
var _mist := CPUParticles3D.new()  # where the bottle burst
var _pop := CPUParticles3D.new()
var _light := OmniLight3D.new()
var _spots: Array = []            # {key, part, i, area, node}: one thing in a crevice of each area
var _look := 0.0
var _look_for := 0.0
var _met_one := false             # and what a mossling is
var _told := false                # you know there are things to look for
var _sign := Label3D.new()        # over a mossling: what to do with it
var _giving := 0.0                # until he can take the next thing you brought
var _tenths := {}
var _still := 0.0
var _was := Transform3D()
var _pester := 0
var _pester_in := 0.0
var _duck: Node3D
var _pets := 0

func setup(owner_game: Node) -> void:
	game = owner_game
	var gold: StandardMaterial3D = game.scenery._mat(Color("ffcc3a"), 0.3, 1.1)
	_dots(_sparks, 26, 1.3, 0.018, gold)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.7
	_sparks.gravity = Vector3(0, 0.9, 0)
	_dots(_pop, 46, 1.1, 0.04, gold)
	_pop.one_shot = true
	_pop.explosiveness = 0.95
	_pop.spread = 70.0
	_pop.direction = Vector3.UP
	_pop.initial_velocity_min = 2.5
	_pop.initial_velocity_max = 6.5
	_pop.gravity = Vector3(0, -8, 0)
	_dots(_mist, 70, 1.3, 0.10, game.scenery._mat(Color("8fd0ff"), 0.2, 0.9))
	_mist.one_shot = true
	_mist.explosiveness = 0.97
	_mist.spread = 180.0
	_mist.initial_velocity_min = 3.0
	_mist.initial_velocity_max = 9.0
	_mist.gravity = Vector3(0, -5, 0)
	_puff_up()
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.42, 0.012)
	_dots(_shower, 420, 0.75, 0.1, game.scenery._mat(Color("cfe9ff"), 0.2, 0.5))
	_shower.mesh = drop
	_shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_shower.emission_box_extents = Vector3(11, 1, 11)
	_shower.direction = Vector3.DOWN
	_shower.initial_velocity_min = 17.0
	_shower.initial_velocity_max = 21.0
	_light.light_color = Color("ffd070")
	_light.omni_range = 7.0
	_light.visible = false
	add_child(_light)
	_hide_things()
	_sign.font = Look.heavy()
	_sign.font_size = 64
	_sign.outline_size = 22
	_sign.modulate = Look.GOLD
	_sign.outline_modulate = Look.DARK
	_sign.pixel_size = 0.0045
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.visible = false
	add_child(_sign)

func _dots(p: CPUParticles3D, amount: int, life: float, size: float, mat: Material) -> void:
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.mesh = game.scenery.ball(size)
	p.material_override = mat
	add_child(p)

# ---------- every frame ----------

func quiet() -> bool:
	return game.turning >= 0 or game._ending != null or game.raid.active or game.tutorial.active() or game.shop.visible or game.awake

func raining() -> bool:
	return kind == "rain" or rain_left > 0.0

## The rain potion: thrown up high, it bursts, and down it comes.
func make_rain() -> void:
	if not game.owned.has("rain") or game.turning >= 0 or game._ending != null or _bottle != null:
		return
	if rain_in > 0.0:
		game.say("The Rain Potion is still filling up: %s to go." % Look.clock(rain_in), 2.5)
		return
	rain_in = REFILL
	_bottle = Wares.potion("rain")
	add_child(_bottle)
	var camera: Camera3D = game.player.camera
	_bottle_from = camera.global_transform * Vector3(0.35, -0.35, -0.8)
	_bottle_way = -camera.global_basis.z * Vector3(1, 0, 1) * 9.0
	_bottle_age = 0.0
	_bottle.global_position = _bottle_from
	_bottle.scale = Vector3.ONE * 1.7            # or you lose it against the sky
	game.sfx.play("wave", 1.8, -6.0)

func _make_rain(delta: float) -> void:
	rain_in = maxf(rain_in - delta, 0.0)
	rain_left = maxf(rain_left - delta, 0.0)
	if _bottle != null:
		_bottle_age += delta
		var f := minf(_bottle_age / 1.2, 1.0)
		_bottle.global_position = _bottle_from + _bottle_way * f + Vector3(0, 7.0 * (1.0 - (1.0 - f) * (1.0 - f)), 0)
		_bottle.rotation = Vector3(f * 9.0, f * 4.0, 0)
		if f >= 1.0:
			_mist.global_position = _bottle.global_position
			_mist.restart()
			_bottle.queue_free()
			_bottle = null
			rain_left = POUR
			game.sfx.play("crack", 1.6, -6.0)
			game.sfx.play("wave", 0.7)
			game.say("Rain! Soft moss: every tool bites twice as hard.", 4.0)
	_shower.emitting = raining()
	_drift(delta)
	if _shower.emitting:
		_shower.global_position = game.player.global_position + Vector3(0, 12, 0)

## A raincloud of your own. It swells up out of nothing, keeps over your head, and shrinks away.
func _drift(delta: float) -> void:
	var big := _cloud.scale.x
	big = lerpf(big, 1.0 if raining() else 0.0, 1.0 - exp(-(1.6 if raining() else 1.0) * delta))
	_cloud.visible = big > 0.02
	var over: Vector3 = game.player.global_position + Vector3(0, 13.5, 0)
	if not _cloud.visible or _cloud.global_position.distance_to(over) > 40.0:
		_cloud.global_position = over
	_cloud.global_position = _cloud.global_position.lerp(over, 1.0 - exp(-1.2 * delta))
	_cloud.scale = Vector3.ONE * maxf(big, 0.01)
	_cloud.rotation.y += delta * 0.03
	_vapour.set_shader_parameter("night", game.day.night)

func _puff_up() -> void:
	var kit := Kit.new(41)
	for n in 34:
		var a := n * 2.4
		var out := sqrt(n / 34.0) * 10.5
		var r := kit.rng.randf_range(3.4, 4.8) * (1.15 - out / 26.0)
		kit.ball(Vector3(r, r * 0.55, r), Vector3(cos(a) * out, kit.rng.randf_range(-0.5, 0.9), sin(a) * out), Color.WHITE.darkened(kit.rng.randf() * 0.12), 20)
	_vapour.shader = preload("res://shaders/raincloud.gdshader")
	_cloud.mesh = kit.mesh(_vapour)
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.scale = Vector3.ONE * 0.01
	_cloud.visible = false
	add_child(_cloud)

func update(delta: float) -> void:
	_make_rain(delta)
	_find(delta)
	_give(delta)
	_oddities(delta)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_count_tenths()
	if kind != "":
		_run(delta)
	elif on and not quiet() and game.cleaning.busy():      # only work brings them on
		_in -= delta
		if _in <= 0.0:
			begin(_next())

func pause() -> float:
	return randf_range(EVERY.x, EVERY.y) / (1.7 if game.owned.has("clover2") else 1.4 if game.owned.has("clover1") else 1.0)

func _next() -> String:
	if _bag.is_empty():
		_bag = KINDS.duplicate()
		_bag.shuffle()
	return _bag.pop_back()

## What a good surprise pays: about so many seconds of your own work.
func worth(seconds: float) -> int:
	var best := 0.0
	for n in game.TOOLS.size():
		if game.owned.has(game.TOOLS[n].id):
			best = maxf(best, game.cleaning.rate(n))
	var grip: float = game.hand.hardness()
	return maxi(roundi(best * 0.6 / grip * seconds), 15)

func pay(amount: int, where: Vector3) -> void:
	got += 1
	game.magic += amount
	_pop.global_position = where
	_pop.restart()
	_pop.emitting = true
	game.sfx.play("buy", 1.1)
	game.sfx.play("chime", 1.4)

func begin(what: String) -> void:
	if kind != "":
		_end()
	var place := _place(what)
	if place.is_empty():                         # nowhere in sight: a little later
		_in = 6.0
		_bag.append(what)
		return
	kind = what
	time = 0.0
	seen += 1
	_hits = 0
	at = place[0]
	up = place[1]
	match what:
		"golden":
			_thing = _tuft(Color(0.95, 0.56, 0.04), 0.6)
			_glow(Color("ffd070"))
			game.say("Golden moss! Clean it before it fades.", 4.0)
			game.sfx.play("chime", 1.6)
		"mossling":
			_thing = _mossling()
			game.say("A mossling! That is a clump of moss the magic has brought to life.\nHit it 3 times with your tool and all its magic is yours." if not _met_one else "A mossling! Hit it 3 times and its magic is yours.", 7.0)
			_met_one = true
			game.sfx.play("plop", 1.7)
		"rain":
			game.say("Warm rain! The moss goes soft: every tool bites twice as hard.", 5.0)
			game.sfx.play("wave", 0.7)
		"hen":
			var hen := Hen.new()
			hen.game = game
			hen.hatch(1)      # the pale one: she shows up in the shade
			hen.home = at
			hen.scale = Vector3.ONE * 2.0
			_thing = hen
			_glow(Color("ffd070"))
			game.say("A lost hen! Catch it: run up close.", 5.0)
			game.sfx.play("plop", 2.0)
		"star":
			_thing = _tuft(Color(0.6, 1.0, 2.0), 0.5)
			_glow(Color("a8d0ff"))
			game.say("Look up! A falling star.", 4.0)
			game.sfx.play("wave", 1.5)
			_from = at + Vector3(-30, 70, -30)
	if _thing != null:
		add_child(_thing)
		_stand()

func _stand() -> void:
	_thing.global_position = at
	if not _thing is Hen:
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
		_thing.global_basis = Basis(side, up, side.cross(up)).orthonormalized()

func _glow(colour: Color) -> void:
	_light.light_color = colour
	_light.light_energy = 0.7
	_light.visible = true
	_light.global_position = at + up * 1.2
	_sparks.global_position = at + up * 0.3
	_sparks.emitting = true

func _end() -> void:
	kind = ""
	_in = pause()
	_light.visible = false
	_sparks.emitting = false
	_sign.visible = false
	if _thing != null:
		_thing.queue_free()
		_thing = null

## Stone or moss in front of you that you can see and get at: [place, normal].
func _place(what: String) -> Array:
	var camera: Camera3D = game.player.camera
	if what == "rain":
		return [game.player.global_position, Vector3.UP]
	if what == "hen":
		for go in 14:
			var a: float = game.player.rotation.y + PI + randf_range(-0.9, 0.9)
			var over: Vector3 = game.player.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(5.0, 9.0) + Vector3(0, 6, 0)
			var hit: Dictionary = game.ray(over, over + Vector3(0, -30, 0))
			if not hit.is_empty() and hit.normal.y > 0.75 and absf(hit.position.y - game.player.global_position.y) < 3.5:
				return [hit.position, Vector3.UP]
		return []
	var a: int = game.current_area()
	for go in 40:
		var way := (-camera.global_basis.z + camera.global_basis.x * randf_range(-0.9, 0.9) + camera.global_basis.y * randf_range(-0.6, 0.5)).normalized()
		var hit: Dictionary = game.ray(camera.global_position, camera.global_position + way * 13.0)
		if hit.is_empty() or hit.position.y < 0.4 or not game.hand.reachable(hit.position, hit.normal):
			continue
		if hit.position.distance_to(camera.global_position) < 2.2:
			continue
		if what == "mossling":
			return [hit.position, hit.normal]
		var near: Array = game.hand.moss_near(a, hit.position, 1.6, hit.normal, func(_p): return true) if game.area_open(a) else []
		if not near.is_empty():
			return near
	return []

func _run(delta: float) -> void:
	if game.turning >= 0 or game._ending != null:
		_end()
		return
	time += delta
	match kind:
		"golden":
			_thing.scale = Vector3.ONE * (1.0 + sin(time * 5.0) * 0.07) * minf(time * 4.0, 1.0)
			if touched(1.7):
				pay(worth(26.0), at)
				game.say("Golden moss!  +%d magic" % worth(26.0), 2.5)
				_end()
				return
		"mossling":
			_mossling_hops(delta)
			if kind == "":
				return
		"hen":
			var over: Vector3 = _thing.global_position + Vector3(0, 2.5, 0)
			var hit: Dictionary = game.ray(over, over + Vector3(0, -8, 0))
			if not hit.is_empty():
				_sparks.global_position = _thing.global_position + Vector3(0, 0.6, 0)
				_light.global_position = _thing.global_position + Vector3(0, 1.4, 0)
				_thing.global_position.y = lerpf(_thing.global_position.y, hit.position.y, minf(delta * 14.0, 1.0))
			if _thing.global_position.distance_to(game.player.global_position) < 1.35:
				pay(worth(24.0), _thing.global_position + Vector3(0, 0.5, 0))
				game.say("Got her! She lays you a golden egg.  +%d magic" % worth(24.0), 4.0)
				_end()
				return
		"star":
			var fall := minf(time / 1.5, 1.0)
			_thing.global_position = _from.lerp(at, fall * fall)
			_light.global_position = _thing.global_position + up
			_sparks.global_position = _thing.global_position
			if fall >= 1.0 and _hits == 0:           # it lands: a ring of moss is gone at once
				_hits = 1
				game.sfx.play("thud", 1.3)
				clear_round(at, 3.2, up)
			if _hits == 1 and touched(1.9):
				pay(worth(34.0), at)
				game.say("A piece of star, still warm.  +%d magic" % worth(34.0), 3.0)
				_end()
				return
	if kind != "" and time >= LASTS[kind]:
		if kind == "mossling":
			game.say("The mossling runs off with its magic. There will be others.", 3.0)
		_end()

## Your tool has just been at that spot.
func touched(near: float) -> bool:
	var hit: Vector3 = game.cleaning.worked_at
	game.cleaning.worked_at = Vector3.INF
	return hit.distance_to(at) < near + game.TOOLS[game.tool].get("radius", 1.2) * 0.4

## Takes the moss off a round patch, tough or not, and gives it to you.
func clear_round(where: Vector3, radius: float, facing: Vector3) -> void:
	var out: Dictionary = game.scrape(where, radius, facing)
	if out.area > 0.0:
		game.earn(game.units(out.worth) * game.bonus("magic"))
		game.fly_moss(game.units(out.worth), out, where)

# ---------- who turns up ----------

func _tuft(colour: Color, size: float) -> Node3D:
	var out := Node3D.new()
	for n in 6:                                  # a clutch of cushions, one big and the rest round it
		var a := n * TAU / 5.0
		var part := Pat.piece(n, size * (5.6 if n == 0 else 3.0 + 0.7 * sin(n * 2.0)), colour, 0.35)
		part.position = Vector3.ZERO if n == 0 else Vector3(cos(a), -0.05, sin(a)) * size * 0.62
		part.rotation.y = a * 1.7
		out.add_child(part)
	return out

## A ball of moss with eyes, two feet, and a leaf it is proud of.
func _mossling() -> Node3D:
	var out := Node3D.new()
	var fur := MeshInstance3D.new()              # long all over him, but short on his face
	fur.mesh = Pat.build(func(way: Vector3) -> Vector3: return way * (0.262 + 0.045 * clampf((0.72 - way.z) * 3.0, 0.0, 1.0)), func(_way: Vector3) -> float: return 0.0, 2600, 2.2, 3)
	fur.material_override = Pat.stuff()
	fur.position.y = 0.30
	out.add_child(fur)
	var kit := Kit.new(7)
	kit.ball(Vector3(0.27, 0.27, 0.27), Vector3(0, 0.30, 0), Color("4f7a24"), 16)
	for x in [-1.0, 1.0]:
		kit.ball(Vector3(0.088, 0.105, 0.05), Vector3(x * 0.105, 0.37, 0.265), Color("fffdf2"), 14)
		kit.ball(Vector3(0.048, 0.062, 0.03), Vector3(x * 0.098, 0.365, 0.305), Color("1b1512"), 12)
		kit.ball(Vector3(0.015, 0.018, 0.010), Vector3(x * 0.098 + 0.015, 0.392, 0.332), Color("ffffff"), 8)
		kit.ball(Vector3(0.075, 0.04, 0.11), Vector3(x * 0.12, 0.035, 0.07), Color("a8693a"), 10)
	kit.ball(Vector3(0.045, 0.026, 0.02), Vector3(0, 0.265, 0.275), Color("5a2018"), 10)
	kit.tube([Vector3(0, 0.52, 0), Vector3(0.01, 0.64, 0.01), Vector3(0.03, 0.70, 0.03)], [0.014, 0.010, 0.008], 6, Color("6f9a34"))
	for x in [-1.0, 1.0]:
		kit.leaf(Vector3(0.03, 0.69, 0.03), Vector3(x, 0.35, 0.1).normalized(), Vector3.UP, 0.22, 0.09, Color("9ed64a"))
	var body := MeshInstance3D.new()
	body.mesh = kit.mesh(Kit.cloth())
	out.add_child(body)
	return out

func _mossling_hops(delta: float) -> void:
	_hop -= delta
	_air = minf(_air + delta * 2.2, 1.0)
	var spot := _from.lerp(at, _air) + Vector3(0, sin(_air * PI) * 1.3, 0) if _air < 1.0 else at
	_thing.global_position = spot
	var to: Vector3 = game.player.camera.global_position - spot      # always looking at you
	_thing.global_basis = Basis(Vector3.UP, atan2(to.x, to.z)) * Basis(Vector3.BACK, sin(time * 9.0) * 0.12)
	var squash := 1.0 + sin(time * 11.0) * 0.06
	_thing.scale = Vector3(1.25 / squash, 1.25 * squash, 1.25 / squash) * minf(time * 5.0, 1.0)
	_sign.visible = true
	_sign.global_position = spot + Vector3(0, 1.35 + sin(time * 4.0) * 0.05, 0)
	_sign.text = "Hit me!  %d" % (3 - _hits)
	if _air >= 1.0 and touched(1.3):
		_hits += 1
		if _hits >= 3:
			pay(worth(36.0), at + Vector3(0, 0.4, 0))
			game.say("Pop! It was full of magic.  +%d" % worth(36.0), 2.5)
			_end()
			return
		game.sfx.play("plop", 1.4 + _hits * 0.25)
		game.say(["Boing! Two more.", "Hee hee! One more."][_hits - 1], 1.4)
		_hop = 0.0
	if _hop <= 0.0:
		_hop = randf_range(3.2, 4.8)
		var next := _place("mossling")
		if not next.is_empty() and time > 0.5:
			_from = at
			at = next[0]
			up = next[1]
			_air = 0.0

# ---------- what Osric left ----------

func _hide_things() -> void:
	var things: Array = Trinkets.THINGS[game.guardian]
	for a in things.size():
		var key := "%d:%d" % [game.guardian, a]
		if a < game.hand.AREAS.size():
			var place: Array = Trinkets.PLACES[game.guardian][a]
			_spots.append({"key": key, "n": a, "part": place[0], "i": place[1], "side": place[2], "area": a, "node": null})
		else:                                    # out in the valley
			var at_: Vector3 = Trinkets.VALLEY[game.guardian][a - game.hand.AREAS.size()]
			at_.y = game.scenery.thicket.ground(at_.x, at_.z)
			_spots.append({"key": key, "n": a, "part": "", "i": a * 71, "side": 0, "area": -1, "world": at_, "node": null})

## Can it be got at now: a crevice has to be turned up, the valley is always open.
func _open(spot: Dictionary) -> bool:
	return spot.area < 0 or game.hand.settled_side(spot.area) == spot.side and game.area_open(spot.area)

func where(spot: Dictionary) -> Vector3:
	if spot.area < 0:
		return spot.world
	var part: Dictionary = game.hand.parts[spot.part]
	return part.node.global_transform * part.vertices[spot.i]

func name_of(key: String) -> String:
	var bits := key.split(":")
	var name_: String = Trinkets.THINGS[int(bits[0])][int(bits[1])][1]
	return name_.left(1).to_lower() + name_.substr(1)

## They stand in their crevices from the moment that side of him is up. Built only
## when you come near, and cleaned like anything else.
func _find(delta: float) -> void:
	if game.turning >= 0 or game._ending != null or game.intro != null:
		return
	_look_for -= delta
	var eye: Vector3 = game.player.global_position
	if _look_for <= 0.0:
		_look_for = 0.5
		for spot: Dictionary in _spots:
			var there: bool = not found.has(spot.key) and not carried.has(spot.key) and _open(spot)
			var near: bool = there and where(spot).distance_to(eye) < 45.0
			if near and spot.node == null:
				_wedge(spot)
			elif not there and spot.node != null:
				spot.node.queue_free()
				spot.node = null
	for spot: Dictionary in _spots:
		var node: Node3D = spot.node
		if node == null or node.bare():
			continue
		if not _told and node.middle_().distance_to(eye) < 6.5:
			_told = true
			game.say("Something is stuck there, under the moss. Clean it off.", 4.0)
		if game.cleaning.worked_at.distance_to(node.middle_()) < 1.0 + game.TOOLS[game.tool].get("radius", 1.2) * 0.3 and _open(spot):
			var many: int = node.strip(game.cleaning.worked_at)
			game.cleaning.worked_at = Vector3.INF
			game.collect(0.4 * many)
			game.fly_moss(0.4 * many, {}, node.middle_())
			game.sfx.play("rip", 1.15, -4.0)
			if node.bare():
				game.sfx.play("chime", 1.5)
				game.say("It is %s!" % name_of(spot.key), 3.0)

func _wedge(spot: Dictionary) -> void:
	var shape_: String = Trinkets.THINGS[game.guardian][spot.n][0]
	if spot.area < 0:
		var lone := Relic.new()
		add_child(lone)
		lone.global_position = spot.world + Vector3(0, 0.12, 0)
		lone.setup(shape_, spot.i, game.scenery.ball(0.018), game.scenery._mat(Color("ffcc3a"), 0.3, 1.1))
		spot.node = lone
		return
	var part: Dictionary = game.hand.parts[spot.part]
	var node := Relic.new()
	part.node.add_child(node)
	var out: Vector3 = (part.node.global_transform.basis * part.normals[spot.i]).normalized()
	node.global_transform = Transform3D(Basis(), where(spot) + out * (0.12 + part.coat[spot.i].x * 0.9) + Vector3(0, 0.15, 0))      # upright, however he lies
	node.setup(shape_, spot.i, game.scenery.ball(0.018), game.scenery._mat(Color("ffcc3a"), 0.3, 1.1))
	spot.node = node

## The clean lost thing you could pick up from where you stand, or null.
func reach() -> Variant:
	if game.turning >= 0 or game.reading.busy() or game.scrub.on or game.speech.on:
		return null
	var eye: Vector3 = game.player.camera.global_position
	for spot: Dictionary in _spots:
		if spot.node != null and spot.node.bare():
			var to: Vector3 = spot.node.middle_() - eye
			if to.length() < 1.3 or to.length() < 4.5 and game.aim_direction().angle_to(to) < 0.6:
				return spot
	return null

func pick_up() -> void:
	var spot: Dictionary = reach()
	carried[spot.key] = true
	var thing: Array = Trinkets.THINGS[game.guardian][spot.n]
	game.reading.open(Trinkets.build(thing[0]), thing[1], thing[2], "Lost thing %d of %d. Bodkin knew Osric: show it to him." % [lost_count(), _spots.size()], "Pocket it", "You found")
	spot.node.queue_free()
	spot.node = null
	game.sfx.play("buy", 1.1)
	game.save_game()

func give_sponge(_from_: Vector3) -> void:
	game.reading.open(MoonSponge.new(), "The moon sponge", "Nothing else washes off an ancient sign. Go up to a sign, press {E}, and scrub until all the ink is out.", "", "Take it", "The wizard gives you")
	game.sfx.play("chime", 0.8)

## You are at the counter: he takes what you carry, one thing at a time, and tells
## you himself what he thinks of it. False if you have none.
func hand_over() -> bool:
	if carried.is_empty() or not game.shop.counter.active or game.turning >= 0 or game._ending != null:
		return false
	var key: String = carried.keys()[0]
	var bits := key.split(":")
	carried.erase(key)
	found[key] = true
	var amount := worth(75.0)
	var words: String = BODKIN[(found.size() - 1) % BODKIN.size()] + " Take %d magic for it. And from now on your moss is worth 2%% more." % amount
	if lost_count() == lost_all() and carried.is_empty():
		amount = worth(500.0)
		words = "That is the last of it. Every single thing he lost! You looked where nobody looks. Take %d magic, and my hat off to you. If I ever take it off." % amount
	else:
		var hint := _hint()
		if hint != "":
			words += " " + hint
	game.shop.counter.receive(Trinkets.build(Trinkets.THINGS[int(bits[0])][int(bits[1])][0]))
	_giving = game.keeper.thank(words)
	pay(amount, game.keeper.to_global(Vector3(0.5, 1.5, 0.42)))
	game.save_game()
	return true

## Where he has heard there is another, when you have not been there yet.
func _hint() -> String:
	for spot: Dictionary in _spots:
		if spot.area < 0 and not found.has(spot.key) and not carried.has(spot.key):
			return Trinkets.THINGS[game.guardian][spot.n][3]
	return ""

func _give(delta: float) -> void:
	_giving -= delta
	if _giving <= 0.0 and not carried.is_empty() and game.shop.counter.active and game.shop.counter.ready_():
		hand_over()

func lost_count() -> int:
	return (found.keys() + carried.keys()).filter(func(k: String): return k.begins_with("%d:" % game.guardian)).size()

func lost_all() -> int:
	return _spots.size()

## Every lost thing you bring back makes the brew a little better.
func bonus(what: String) -> float:
	return 1.0 + 0.02 * found.size() if what == "magic" else 1.0

const BODKIN := ["Osric's! He borrowed money from me to buy this. Well, you have earned it.", "Ha! I sold him this one myself. I will take it back, gladly.", "Poor old Osric. This goes on the good shelf.",
	"Another one? He never could keep hold of anything.", "I would know those tooth marks anywhere.", "He told me he had lost this at sea.", "Bless him. Nobody else would carry this up a giant.", "The collection grows. So does your purse."]

# ---------- a tenth at a time ----------

## Every tenth of a side pays a little, so there is always something coming.
func _count_tenths() -> void:
	if game.turning >= 0 or game.intro != null:
		return
	for a in game.hand.AREAS.size():
		var side: int = game.hand.settled_side(a)
		if game.finished[a][side]:
			continue
		var key := "%d.%d" % [a, side]
		var now := floori(game.hand.clean_share(a, side) * 10.0 + 0.0001)
		if not _tenths.has(key):                 # as he was when you came: nothing owing
			_tenths[key] = now
		elif now > _tenths[key]:
			var amount := maxi(roundi(game.units(game.hand.total[a][side]) * TENTH * 0.15 * (now - _tenths[key])), 5)
			_tenths[key] = now
			game.magic += amount
			if game._message_time <= 0.0:
				game.say("%s: %d%% clean  +%d magic" % [game.hand.AREAS[a].name, now * 10, amount], 2.2)
			game.sfx.play("chime", 0.9 + 0.07 * now, -5.0)

# ---------- things nobody tells you ----------

func egg(id: String, text: String, seconds := 6.0) -> bool:
	game.say(text, seconds)
	if eggs.has(id):
		return false
	eggs[id] = true
	var amount := worth(20.0)
	pay(amount, game.player.camera.global_transform * Vector3(0, 0, -1.6))
	game.say("%s\n+%d magic" % [text, amount], seconds)
	return true

func _oddities(delta: float) -> void:
	_pester_in -= delta
	if _pester_in <= 0.0:
		_pester = 0
	# moss does not mind who it grows on
	var now: Transform3D = game.player.camera.global_transform
	if not now.is_equal_approx(_was) or game.shop.visible or game.cleaning.busy() or game.turning >= 0 or game._ending != null:
		_still = 0.0
	_was = now
	_still += delta
	if on and _still > IDLE and not game.menu.visible:
		_still = 0.0
		if not eggs.has("still"):
			egg("still", "You stood so still that moss began to grow on you. You pull it off. It counts.")
	if _duck != null:
		var t := Time.get_ticks_msec() * 0.001
		_duck.rotation = Vector3(sin(t * 1.7) * 0.1, t * 0.4, sin(t * 2.1) * 0.12)
		_duck.position.y = _duck.get_meta("y") + sin(t * 2.3) * 0.03

## The wizard has nothing new to say, and you ask anyway.
func pester() -> String:
	_pester += 1
	_pester_in = 12.0
	match _pester:
		4: return "Wizard: Yes? Still me."
		6: return "Wizard: I once turned a man into a turnip for less than this."
		8: return "Wizard: He was a very happy turnip."
		10:
			egg("wizard", "Wizard: All right! Here. Now go and clean something.", 5.0)
			return " "
	return ""

func poured() -> void:
	pours += 1
	if pours >= DUCK_AFTER and not eggs.has("duck"):
		_float_duck(maxi(game.at_cauldron(), 0))
		egg("duck", "Something yellow bobs up in the brew. How long has there been a duck in there?")
		game.sfx.play("plop", 2.2)

func _float_duck(c: int) -> void:
	if _duck != null:
		return
	_duck = Trinkets.build("duck")
	var pot: Node3D = game.scenery.pots[c]
	pot._pot.add_child(_duck)
	_duck.position = Vector3(0.45, 2.40, 0.3)
	_duck.scale = Vector3.ONE * 2.3
	_duck.set_meta("y", 2.40)

## Bodkin's cat, on the counter. She allows it.
func pet() -> void:
	_pets += 1
	game.keeper._cat._wash = 0.0
	game.keeper._cat._blink = 0.0
	game.sfx.play("growl", 0.55, -9.0)
	game.shop.counter.speak(["Button likes you. She doesn't like anybody.", "Behind the ears. That's it.", "You came here to buy something, I think?"][_pets % 3])
	if _pets >= 3 and not eggs.has("cat"):
		eggs["cat"] = true
		game.magic += worth(20.0)
		game.sfx.play("chime", 1.4)
		game.shop.counter.speak("She has brought you something. It is only slightly chewed.  +%d magic" % worth(20.0))

func _input(event: InputEvent) -> void:
	if game == null or not game.shop.counter.showing() or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var camera := get_viewport().get_camera_3d()
	var cat: Node3D = game.keeper._cat
	if camera == null or cat == null:
		return
	var a := camera.unproject_position(cat.global_position)
	var b := camera.unproject_position(cat.global_position + Vector3(0, 0.45, 0))
	var high := a.distance_to(b)
	if absf(event.position.x - a.x) < high * 0.42 and event.position.y > b.y - high * 0.15 and event.position.y < a.y:
		pet()
		get_viewport().set_input_as_handled()

# ---------- saving ----------

func save_state() -> Dictionary:
	return {"found": found.keys(), "carried": carried.keys(), "eggs": eggs.keys(), "pours": pours, "rain_in": rain_in}

func load_state(data: Dictionary) -> void:
	for key: String in data.get("found", []):
		found[key] = true
	for key: String in data.get("carried", []):
		carried[key] = true
	_told = not found.is_empty() or not carried.is_empty()
	for key: String in data.get("eggs", []):
		eggs[key] = true
	pours = int(data.get("pours", 0))
	rain_in = clampf(float(data.get("rain_in", 0.0)), 0.0, REFILL)
	if eggs.has("duck"):
		_float_duck(0)
