extends Node3D
## While he sleeps, nothing keeps the gargoyles away. Every few minutes a flight
## comes over the mountains, tears at the roofs, chases people indoors and makes
## off with a hen. Water or a staff's wind drives them off, one at a time (`aimed`,
## `soak`, `blast`), and the town thanks you with a honey cake: more magic from all
## moss for a few minutes. Anything smaller they do not even notice. The more of him is clean, the fewer dare
## to come and the longer they stay away; awake, he ends it.
## Nothing you own or have cleaned is ever touched, and none of it is saved.

const Gargoyle := preload("res://slice/gargoyle.gd")
const Kit := preload("res://slice/kit.gd")
const Houses := preload("res://slice/houses.gd")
const Look := preload("res://slice/look.gd")
const FIRST := 170.0              # seconds of play before the first one
const SCARY := ["sprayer", "staff"]
const HOLD := 0.7                 # seconds of water in the face
const THANKS := Vector2(60, 180)  # seconds of honey cake, for one of them and for all
const SWEET := 1.25               # how much more magic
const OFF := [
	"Off it goes, head over heels!",
	"Got it! It will think twice next time.",
	"Away with you!",
]
const COMING := [
	"Wizard: \"Gargoyles! He kept them away once. Now there is nobody.\"",
	"Wizard: \"They are back! Everyone inside! We can only wait it out.\"",
	"The bell! Gargoyles over the town, and he sleeps through it.",
	"Wizard: \"Wings again! If only he could hear us.\"",
]
const AFTER := [
	"They are gone, until next time. The sooner he is clean, the sooner this ends.",
	"The people come out and start mending. They are all looking at him, and at you.",
]

var game: Node
var on := true
var active := false
var since := 1000.0               # seconds since they left
var flock: Array = []
var count := 0                    # raids so far
var torn := 0                     # roofs, this time
var stolen: Array = []            # hens they have taken
var sent := 0                     # you have driven off, this time
var thanks := 0.0                 # seconds of honey cake left
var _came := 0
var _in := FIRST
var _splash := CPUParticles3D.new()
var _time := 0.0
var _toll := 0
var _holes: Array = []            # {node, home, age}
var _hurt := {}                   # homes with a hole or a patch
var _bits := CPUParticles3D.new()
var _calm_in := -1.0
var _wing_in := 0.0
var _told := 0                    # times he has said how

func setup(owner_game: Node) -> void:
	game = owner_game
	var tile := BoxMesh.new()
	tile.size = Vector3(0.22, 0.04, 0.30)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6b3a30")
	_bits.mesh = tile
	_bits.material_override = mat
	_bits.emitting = false
	_bits.one_shot = true
	_bits.amount = 26
	_bits.lifetime = 1.6
	_bits.explosiveness = 0.9
	_bits.direction = Vector3.UP
	_bits.spread = 65.0
	_bits.initial_velocity_min = 2.5
	_bits.initial_velocity_max = 6.5
	_bits.angular_velocity_min = -400.0
	_bits.angular_velocity_max = 400.0
	_bits.particle_flag_rotate_y = true
	_bits.gravity = Vector3(0, -9.8, 0)
	add_child(_bits)
	var drop := SphereMesh.new()
	drop.radius = 0.06
	drop.height = 0.12
	drop.radial_segments = 6
	drop.rings = 3
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color("c4ecff")
	wet.emission_enabled = true
	wet.emission = Color("7fb8d8")
	wet.emission_energy_multiplier = 0.5
	_splash.mesh = drop
	_splash.material_override = wet
	_splash.emitting = false
	_splash.one_shot = true
	_splash.amount = 60
	_splash.lifetime = 1.1
	_splash.explosiveness = 0.95
	_splash.direction = Vector3.UP
	_splash.spread = 180.0
	_splash.initial_velocity_min = 4.0
	_splash.initial_velocity_max = 10.0
	_splash.scale_amount_min = 0.7
	_splash.scale_amount_max = 2.6
	_splash.gravity = Vector3(0, -9.8, 0)
	add_child(_splash)

## How many would come now.
func strength() -> int:
	return clampi(roundi(lerpf(6.0, 2.0, game.hand.overall())), 2, 6)

func pause() -> float:
	return lerpf(250.0, 480.0, game.hand.overall())

func update(delta: float) -> void:
	since = 0.0 if active else since + delta
	thanks = maxf(thanks - delta, 0.0)
	_mend(delta)
	if active:
		_run(delta)
		return
	if _calm_in > 0.0:
		_calm_in -= delta
		if _calm_in <= 0.0:
			for one: Node3D in _people():
				one.calm()
	if not on or game.awake or game.turning >= 0 or game._ending != null or game.tutorial.active():
		return
	_in -= delta
	if _in <= 0.0 and not game.shop.visible:
		begin()

func _people() -> Array:
	return game.scenery.town.folk + game._villagers

func begin() -> void:
	if active or game.awake:
		return
	active = true
	_time = 0.0
	_toll = 0
	torn = 0
	sent = 0
	stolen.clear()
	_calm_in = -1.0
	var armed := can_scare()
	if armed != "" and _told < 3:
		_told += 1
		game.say("Wizard: \"Gargoyles! They hate %s. Drive them off!\"" % armed, 7.0)
	else:
		game.say(COMING[mini(count, 1) if count < 2 else count % COMING.size()], 7.0)
	count += 1
	game.tower.flare = 1.0
	# the houses you can see best from where you are
	var town: Node3D = game.scenery.town
	var homes: Array = town.homes.duplicate()
	var you: Vector3 = game.player.global_position
	homes.sort_custom(func(a, b): return a.at.distance_squared_to(you) < b.at.distance_squared_to(you))
	homes = homes.slice(0, 11)
	var middle := Vector3.ZERO
	for h: Dictionary in homes:
		middle += h.at / homes.size()
	var free := homes.filter(func(h): return not _hurt.has(h))
	free.shuffle()
	var people: Array = town.folk.duplicate()
	people.sort_custom(func(a, b): return a.global_position.distance_squared_to(middle) < b.global_position.distance_squared_to(middle))
	var hens: Array = town.hens.filter(func(h): return h.visible)
	hens.sort_custom(func(a, b): return a.global_position.distance_squared_to(middle) < b.global_position.distance_squared_to(middle))
	for n in strength():
		var one := Gargoyle.new()
		add_child(one)
		one.scale = Vector3.ONE * randf_range(1.35, 1.75)
		one.home = game.tower.mouth()                # one after another, out of the villain's tower
		one.global_position = one.home + (one.home - middle).normalized() * n * 11.0 + Vector3(n % 3 * 7.0 - 7.0, n % 2 * 6.0, 0)
		one.did.connect(_did.bind(one))
		var high := 16.0 + n * 2.2
		one.orders = [{"do": "go", "speed": 30.0, "at": middle + Vector3(randf_range(-14, 14), high + 6.0, randf_range(-14, 14))}]
		if n == 0:                               # one comes for a look at you
			one.orders.append({"do": "go", "at": you + Vector3(0, 8.0, 0)})
		one.orders.append({"do": "circle", "at": middle + Vector3(0, high, 0), "wide": 15.0 + n * 2.5, "time": 4.0 + n * 1.3, "from": n * 1.1})
		for k in 2:
			var h: Dictionary = free.pop_back() if not free.is_empty() else {}
			if not h.is_empty() and (n + k) % 3 != 2:
				one.orders.append({"do": "perch", "at": perch(h), "turn": h.turn, "time": 5.0, "home": h})
				_hurt[h] = true
			elif not people.is_empty():
				one.orders.append({"do": "swoop", "node": people[(n * 2 + k) % mini(people.size(), 9)], "up": 1.9})
			one.orders.append({"do": "circle", "at": middle + Vector3(0, high, 0), "wide": 17.0, "time": 2.5, "from": n * 2.0 + k})
		if n == 1 and not hens.is_empty():
			one.orders.append({"do": "snatch", "node": hens[0], "up": 0.7})
		if armed != "":                          # and before they go, one good look at whoever has the hose
			one.orders.append({"do": "circle", "node": game.player, "up": 9.0 + n % 3 * 2.0, "wide": 15.0 + n % 2 * 4.0, "time": 7.0, "from": n * 2.1})
		one.orders.append({"do": "leave", "speed": 24.0, "at": one.home})
		flock.append(one)
	_came = flock.size()
	for one: Node3D in _people():
		var door := _door(one.global_position)
		one.flee(door, randf_range(0.2, 2.6))

## Where one lands: on the ridge, away from the chimney.
func perch(h: Dictionary) -> Vector3:
	var roof: Array = h.roof
	return Transform3D(Basis(Vector3.UP, h.turn), h.at) * Vector3(0, roof[0] + roof[2] - 0.12, 0.2)

func _door(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for h: Dictionary in game.scenery.town.homes:
		if h.door.distance_squared_to(from) < best.distance_squared_to(from):
			best = h.door
	return best

func _did(what: String, spot: Vector3, who: Node3D) -> void:
	var near := loudness(spot)
	match what:
		"tear":
			_bits.global_position = spot + Vector3(0, 0.1, 0)
			_bits.restart()
			game.sfx.play("crack", 0.7, near)
			var h: Dictionary = who.orders[0].home
			if not _holes.any(func(x): return x.home == h):
				_holes.append({"node": _hole(h), "home": h, "age": 0.0, "patched": false})
				torn += 1
		"swoop":
			game.sfx.play("growl", 1.0, near)
		"snatch":
			if who.carrying != null and not stolen.has(who.carrying):
				who.carrying.set_process(false)
				stolen.append(who.carrying)
				game.sfx.play("growl", 1.25, near)
		"go":
			game.sfx.play("wings", 1.0, near)

## In decibels, for something that far away.
func loudness(spot: Vector3) -> float:
	return -clampf(game.player.global_position.distance_to(spot) / 6.0, 0.0, 22.0)

func _run(delta: float) -> void:
	_time += delta
	if _toll < 5 and _time > _toll * 1.5:
		_toll += 1
		game.sfx.play("bell", 1.0, -4.0)
	_wing_in -= delta
	if _wing_in <= 0.0 and not flock.is_empty():
		_wing_in = 0.75
		var near: Array = flock.map(func(g): return loudness(g.global_position))
		if near.max() > -8.0:
			game.sfx.play("wings", 1.0, near.max())
	for one: Node3D in flock.duplicate():
		if game.awake and not one.orders.is_empty() and one.orders[0].do != "leave":
			one.orders = [{"do": "leave", "speed": 24.0, "at": one.home}]
		if one.gone or _time > 110.0:
			if one.carrying != null:
				one.carrying.visible = false
			flock.erase(one)
			one.queue_free()
	if flock.is_empty():
		finish()

## What you own that they are afraid of, in words.
func can_scare() -> String:
	var kinds: Array[String] = []
	for up: Dictionary in game.TOOLS:
		if up.kind in SCARY and (up.get("price", 0) == 0 or game.owned.has(up.id)):
			var words := "water" if up.kind == "sprayer" else "the wind of a staff"
			if not words in kinds:
				kinds.append(words)
	return " and ".join(kinds)

## The one you are pointing at, if you can see it. They are quick: near is enough.
func aimed(reach: float, wide := 1.7) -> Node3D:
	var from: Vector3 = game.player.camera.global_position
	var aim: Vector3 = game.aim_direction()
	var best: Node3D = null
	var least := 1.0
	for one: Node3D in flock:
		var to := one.global_position - from
		var far := to.dot(aim)
		if one.scared or one.gone or far < 0.5 or far > reach * 1.5:
			continue
		var off := (to - aim * far).length() / (wide * one.scale.x + far * 0.035)
		if off < least and _in_sight(from, one.global_position):
			least = off
			best = one
	return best

func _in_sight(from: Vector3, to: Vector3) -> bool:
	var hit: Dictionary = game.ray(from, to)
	return hit.is_empty() or hit.position.distance_to(to) < 2.6      # what it sits on does not hide it

## So many seconds of water.
func soak(one: Node3D, seconds: float) -> void:
	if one.soak(seconds / HOLD):
		_off(one, true)

## A staff's wind takes all of them at once, as wide as an outstretched hand.
func blast(reach: float) -> void:
	var from: Vector3 = game.player.camera.global_position
	var aim: Vector3 = game.aim_direction()
	for one: Node3D in flock.duplicate():
		var to := one.global_position - from
		if not one.scared and to.length() < reach * 1.5 and aim.angle_to(to) < 0.24 + 2.0 / maxf(to.length(), 1.0) and _in_sight(from, one.global_position):
			_off(one)

func _off(one: Node3D, wet := false) -> void:
	one.scare(game.player.global_position)
	sent += 1
	var drop: StandardMaterial3D = _splash.material_override      # drops, or dust shaken out of it
	drop.albedo_color = Color("c4ecff") if wet else Color("b9b2a4")
	drop.emission_energy_multiplier = 0.5 if wet else 0.0
	_splash.global_position = one.global_position
	_splash.restart()
	var near := maxf(loudness(one.global_position), -10.0)
	game.sfx.play("growl", 1.7, near)
	game.sfx.play("wings", 1.3, near)
	if one.carrying != null:                     # and it lets go of the hen
		var hen: Node3D = one.carrying
		one.carrying = null
		stolen.erase(hen)
		hen.position = hen.home
		hen.rotation = Vector3.ZERO
		hen.set_process(true)
		game.say("It dropped the hen! She runs home, very cross.", 3.0)
	else:
		game.say("%s  (%d of %d)" % [OFF[(sent - 1) % OFF.size()], sent, _came], 2.5)

func bonus(what: String) -> float:
	return SWEET if what == "magic" and thanks > 0.0 else 1.0

## The baker's honey cake. The more of them you drove off, the bigger the piece.
func _thank() -> void:
	var share := (sent - 1.0) / maxf(_came - 1.0, 1.0)
	thanks = maxf(thanks, roundf(lerpf(THANKS.x, THANKS.y, share)))
	var all := sent >= _came
	game.say("%s The town thanks you with %s:\n%d%% more magic for %s." % ["All driven off!" if all else "%d driven off!" % sent, "a honey cake" if all else "honey cake", roundi((SWEET - 1.0) * 100.0), Look.clock(thanks)], 7.0)
	game.sfx.play("chime", 1.2)
	for one: Node3D in _people():
		if one.has_method("rejoice"):
			one.rejoice(randf_range(2.8, 5.0))

func finish() -> void:
	active = false
	_calm_in = 2.5
	_in = pause() * randf_range(0.85, 1.15)
	if game.awake:
		return
	if sent > 0:
		_thank()
		return
	var toll := "" if torn == 0 else "%d roof%s torn%s. " % [torn, "" if torn == 1 else "s", " and a hen taken" if not stolen.is_empty() else ""]
	game.say(toll + AFTER[count % AFTER.size()], 6.0)

## A hole on the street side of the roof: splintered laths round the dark.
func _hole(h: Dictionary) -> Node3D:
	var kit := Kit.new(torn + count * 7)
	var dark := Color("120c0a")
	for n in 7:
		kit.box(Vector3(kit.rng.randf_range(0.5, 0.85), 0.05, kit.rng.randf_range(0.45, 0.8)), Kit.put(Vector3(kit.rng.randf_range(-0.38, 0.38), 0.03 + n * 0.004, kit.rng.randf_range(-0.3, 0.3)), Vector3(0, kit.rng.randf() * 3.0, 0)), dark, true)
	for n in 9:
		var a := n * TAU / 9.0 + kit.rng.randf_range(-0.2, 0.2)
		var from := Vector3(cos(a) * 0.75, 0.04, sin(a) * 0.62)
		kit.beam(from, from * kit.rng.randf_range(0.35, 0.7) + Vector3(0, kit.rng.randf_range(0.08, 0.34), 0), 0.055, kit.vary(Houses.PALE))
	return _on_roof(h, kit)

func _on_roof(h: Dictionary, kit: Kit) -> Node3D:
	var roof: Array = h.roof
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.material(0.0))
	node.visibility_range_end = 120.0
	node.transform = Transform3D(Basis(Vector3.UP, h.turn), h.at) * Kit.put(Vector3(0, roof[0] + roof[2] * Houses.hang(0.40), roof[1] * 0.20), Vector3(atan2(roof[2] * 1.08, roof[1] * 0.5), 0, 0)) * Transform3D(Basis(), Vector3(0, 0.19, 0))
	add_child(node)
	return node

## Holes get boarded up. Later on the boards go too, and a new hen comes to the yard.
func _mend(delta: float) -> void:
	for x: Dictionary in _holes.duplicate():
		x.age += delta
		if not x.patched and x.age > 100.0:
			x.patched = true
			x.node.queue_free()
			var kit := Kit.new(int(x.age) + _holes.size())
			for n in 5:
				kit.box(Vector3(1.75, 0.05, 0.27), Kit.put(Vector3(kit.rng.randf_range(-0.1, 0.1), 0.07, (n - 2) * 0.28), Vector3(0, kit.rng.randf_range(-0.07, 0.07), 0)), kit.vary(Color("b08a58")), true)
			for s in [-0.62, 0.62]:
				kit.box(Vector3(0.16, 0.05, 1.45), Kit.put(Vector3(s, 0.12, 0)), kit.vary(Color("9a7446")), true)
			x.node = _on_roof(x.home, kit)
		elif x.age > 600.0:
			x.node.queue_free()
			_hurt.erase(x.home)
			_holes.erase(x)
	if not active:
		for hen: Node3D in game.scenery.town.hens:
			if not hen.visible and _in < pause() * 0.5:
				hen.position = hen.home
				hen.rotation = Vector3.ZERO
				hen.visible = true
				hen.set_process(true)
