extends Node3D
## Everything in a region beyond cleaning it. Each feature is a row of data: one
## or more points buried in the growth. Uncover a point, then (some kinds) strike
## it. The stirrings, his first movements as you work, live here too.
##
## find    a buried thing: reward and a lasting perk
## heart   a knot of deep-rooted curse; break it and the growth around it withers
## chain   three cursed anchors on a hand; he will not turn it while they hold
## joint   a clogged elbow, wrist or knee: clear it and the limb shifts
## lantern old festival lamps on his shoulders
## vent    breathing pores: once clear they throw you high
## seal    the curse's own marks, on his back
## face    his closed eyes and mouth

const Growth := preload("res://slice/infestation.gd")

const STRIKES := {"find": 0, "heart": 3, "chain": 1, "joint": 0, "lantern": 1, "vent": 0, "seal": 2, "face": 0}
const BINDING := ["heart", "chain"]   # a limb cannot turn while one of these holds
const CURSE_REACH := 4.5
const EXPOSED := 0.65                 # share cleared around a point before it shows
const COLOURS := {"find": Color("7fe8ff"), "heart": Color("ff2a4a"), "chain": Color("ffb03a"), "joint": Color("9dff8a"),
	"lantern": Color("ffe27a"), "vent": Color("cfeeff"), "seal": Color("c46bff"), "face": Color("ffd0a0")}

var game: Node
var list: Array = []             # the features, with their points and progress
var stirred: Dictionary = {}     # event id -> true
var _stir := {}                  # the stirring now playing
var _stir_time := 0.0
var _check := 0.0
var _taken: Dictionary = {}      # vertices already holding something

func setup(owner_game: Node) -> void:
	game = owner_game
	var cursed: Dictionary = {}
	for row: Dictionary in game.hand.features():
		var f := row.duplicate()
		f.points = []
		f.done = false
		var part: Dictionary = game.hand.parts[f.part]
		for want: Vector3 in f.at:
			var i := _anchor(f.part, want, f.get("side", 0))
			if i < 0:
				continue
			_taken[[f.part, i]] = true
			f.points.append({"i": i, "hits": 0, "open": false, "node": null, "near": _around(f.part, i, 4.0 if f.type == "joint" else 2.4)})
			if f.type == "heart":
				for j in part.vertices.size():
					if part.has[j] and part.vertices[j].distance_to(part.vertices[i]) < CURSE_REACH:
						part.kind[j] = Growth.CURSE
				cursed[f.part] = true
		if not f.points.is_empty():
			list.append(f)
	for label in cursed:
		game.hand.rekind(label)
	for f in list:
		if f.type == "heart":
			_show(f, f.points[0])

## The growth lying over a point, noted once so checking it costs nothing.
func _around(label: String, i: int, reach: float) -> PackedInt32Array:
	var part: Dictionary = game.hand.parts[label]
	var out := PackedInt32Array()
	for j in part.vertices.size():
		if part.has[j] and part.side[j] == part.side[i] and part.vertices[j].distance_to(part.vertices[i]) < reach and part.normals[j].dot(part.normals[i]) > 0.3:
			out.append(j)
	return out

func uncovered(f: Dictionary, k: int) -> float:
	var part: Dictionary = game.hand.parts[f.part]
	var all := 0.0
	var gone := 0.0
	for j: int in f.points[k].near:
		all += part.share[j]
		if not part.has[j]:
			gone += part.share[j]
	return gone / maxf(all, 0.001)

## The mossy point nearest to a spot given as fractions of the piece's box.
func _anchor(label: String, want: Vector3, side: int) -> int:
	var part: Dictionary = game.hand.parts[label]
	var target: Vector3 = part.box.position + part.box.size * want
	var best := -1
	var gap := INF
	for i in part.vertices.size():
		if not part.has[i] or part.side[i] != side or part.share[i] <= 0.0 or _taken.has([label, i]):
			continue
		if side == 0 and part.normals[i].y < 0.2:
			continue
		var d: float = part.vertices[i].distance_squared_to(target)
		if d < gap:
			gap = d
			best = i
	return best

## Where a point is now, wherever he has got to.
func spot(f: Dictionary, k := 0) -> Vector3:
	var part: Dictionary = game.hand.parts[f.part]
	return part.node.global_transform * part.vertices[f.points[k].i]

func find(id: String) -> Dictionary:
	for f in list:
		if f.id == id:
			return f
	return {}

## How many of this area's features are done, and how many there are.
func tally(a: int) -> Vector2i:
	var out := Vector2i.ZERO
	for f in list:
		if game.hand.parts[f.part].area_index == a:
			out.y += 1
			out.x += int(f.done)
	return out

func total_tally() -> Vector2i:
	var out := Vector2i(0, list.size())
	for f in list:
		out.x += int(f.done)
	return out

## Something that still holds an area's side still, or an empty dictionary.
func binding(a: int, side: int) -> Dictionary:
	for f in list:
		if not f.done and f.type in BINDING and f.get("side", 0) == side and game.hand.parts[f.part].area_index == a:
			return f
	return {}

## The lasting bonus of one kind from everything found: 1.0 is none.
func bonus(kind: String) -> float:
	var out := 1.0
	for f in list:
		if f.done and f.get("perk", "") == kind:
			out += {"bite": 0.08, "bag": 0.25, "walk": 0.07, "pixie": 0.5, "magic": 0.05}[kind]
	return out

## The closest unfinished secret, for keen eyes.
func nearest_open(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for f in list:
		if f.done:
			continue
		for k in f.points.size():
			var at := spot(f, k)
			if (not f.points[k].open or f.points[k].hits < STRIKES[f.type]) and game.hand.reachable(at, Vector3.UP) and at.distance_squared_to(from) < best.distance_squared_to(from):
				best = at
	return best

# ---------- striking ----------

## A click or E on something uncovered. True if it was used up.
func strike(at: Vector3) -> bool:
	for f in list:
		if f.done or STRIKES[f.type] == 0:
			continue
		for k in f.points.size():
			var p: Dictionary = f.points[k]
			if not p.open or p.hits >= STRIKES[f.type] or spot(f, k).distance_to(at) > 2.0:
				continue
			p.hits += 1
			game.sfx.play("crack", 0.7 + 0.2 * p.hits)
			game.throw_bits(at, Vector3.UP, {"colours": [true]})
			if p.hits >= STRIKES[f.type]:
				_show(f, p)
				_check_done(f)
			else:
				game.say("%s: %d more." % [f.name, STRIKES[f.type] - p.hits], 1.5)
			return true
	return false

func _check_done(f: Dictionary, quiet := false) -> void:
	if f.done or not f.points.all(func(p): return p.open and p.hits >= STRIKES[f.type]):
		return
	f.done = true
	if f.type == "heart":
		_wither(f)
	for p in f.points:
		_show(f, p)
	if quiet:
		return
	var reward: int = f.get("reward", 0)
	game.magic += reward
	game.power += reward
	game.sfx.play("chime", 0.8)
	game.say("%s\n%s%s" % [f.name, f.text, "" if reward == 0 else "  +%d magic" % reward], 7.0)
	if f.type == "joint":
		stir({"id": f.id, "area": game.hand.parts[f.part].area_index, "text": ""})
	game.apply_bonuses()
	game.save_game()

## The curse dies back to ordinary roots once its heart is broken.
func _wither(f: Dictionary) -> void:
	var part: Dictionary = game.hand.parts[f.part]
	for i in part.vertices.size():
		if part.kind[i] == Growth.CURSE and part.vertices[i].distance_to(part.vertices[f.points[0].i]) < CURSE_REACH + 0.1:
			part.kind[i] = Growth.ROOTED
			if part.has[i]:
				part.pixels[i] = 180
				part.dirty = true
	game.hand.rekind(f.part)

# ---------- what you see ----------

func _show(f: Dictionary, p: Dictionary) -> void:
	var part: Dictionary = game.hand.parts[f.part]
	if p.node != null:
		p.node.queue_free()
		p.node = null
	if f.type == "heart" and f.done:
		return
	var n: Vector3 = part.normals[p.i].normalized()
	var node := Node3D.new()
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) if n.y > -0.99 else Basis(Vector3.RIGHT, PI), part.vertices[p.i] + n * 0.15)
	part.node.add_child(node)
	p.node = node
	var lit: bool = f.done or p.hits >= maxi(STRIKES[f.type], 1)
	var colour: Color = COLOURS[f.type]
	var glow: Material = game.scenery._mat(colour, 0.3, 2.4 if lit or f.type in ["heart", "find"] else 0.7)
	var add := func(mesh: Mesh, at: Vector3) -> MeshInstance3D:
		return game.scenery.part(mesh, glow, at, node)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.85
	ring.outer_radius = 1.05
	match f.type:
		"heart":
			add.call(game.scenery.ball(0.85), Vector3(0, 0.6, 0))
			add.call(ring, Vector3(0, 0.6, 0)).rotation.x = 1.0
		"chain":
			for k in 3:
				add.call(ring, Vector3(k * 0.7 - 0.7, 0.3, 0)).scale = Vector3.ONE * 0.45 if not lit else Vector3.ONE * 0.2
		"lantern":
			add.call(game.scenery.cylinder(0.35, 0.5, 1.2, 8), Vector3(0, 0.6, 0))
			add.call(game.scenery.cylinder(0.05, 0.6, 0.45, 8), Vector3(0, 1.4, 0))
		"vent":
			ring.inner_radius = 1.2
			ring.outer_radius = 1.6
			add.call(ring, Vector3.ZERO)
		"face":
			add.call(ring, Vector3.ZERO).scale = Vector3(1.4, 0.5, 0.4)
		_:
			add.call(ring, Vector3.ZERO)
			for stroke: Array in [[Vector3(0, 0, 0), Vector2(0.18, 1.3), 0.0], [Vector3(0.25, 0, -0.25), Vector2(0.16, 0.65), 0.8],
					[Vector3(-0.25, 0, -0.25), Vector2(0.16, 0.65), -0.8]]:
				var bar := BoxMesh.new()
				bar.size = Vector3(stroke[1].x, 0.12, stroke[1].y)
				add.call(bar, stroke[0]).rotation.y = stroke[2]

# ---------- every frame ----------

func update(delta: float) -> void:
	_update_stir(delta)
	_launch()
	_check -= delta
	if _check > 0.0 or game.turning >= 0:
		return
	_check = 0.4
	for f in list:
		if f.done:
			continue
		var part: Dictionary = game.hand.parts[f.part]
		for k in f.points.size():
			var p: Dictionary = f.points[k]
			if p.open or uncovered(f, k) < EXPOSED:
				continue
			p.open = true
			_show(f, p)
			if STRIKES[f.type] > 0:
				game.say("%s uncovered: aim at it and click." % f.name, 4.0)
		_check_done(f)
	for event: Dictionary in game.hand.stirrings():
		var side: int = game.hand.settled_side(event.area)
		if not stirred.has(event.id) and game.area_open(event.area) and game.hand.clean_share(event.area, side) >= event.share:
			stir(event)
			break

## Clear breathing vents throw you into the air.
func _launch() -> void:
	for f in list:
		if f.type != "vent" or not f.done:
			continue
		for k in f.points.size():
			var at := spot(f, k)
			var gap: Vector3 = game.player.global_position - at
			if Vector2(gap.x, gap.z).length() < 1.8 and gap.y > -1.0 and gap.y < 1.5 and game.player.velocity.y <= 0.5:
				game.player.let_go()
				game.player.velocity.y = 30.0
				game.sfx.play("wave", 1.4)

## He shifts in his sleep: a limb lifts and settles, or his head nods.
func stir(event: Dictionary) -> void:
	stirred[event.id] = true
	_stir = event
	_stir_time = 0.0
	game.sfx.play("breath", 0.35)
	if event.text != "":
		game.say(event.text, 6.0)

func _update_stir(delta: float) -> void:
	if _stir.is_empty():
		return
	if game.turning >= 0:
		_stir = {}
		return
	_stir_time += delta
	var a: int = _stir.area
	var t := clampf(_stir_time / 3.5, 0.0, 1.0)
	var swell := sin(t * PI)
	game.hand.stir_pose(a, swell)
	var shake := swell * 0.05
	game.player.camera.h_offset = randf_range(-shake, shake)
	game.player.camera.v_offset = randf_range(-shake, shake)
	if t >= 1.0:
		game.hand.stir_pose(a, 0.0)
		game.player.camera.h_offset = 0.0
		game.player.camera.v_offset = 0.0
		game.sfx.play("thud", 1.4)
		_stir = {}

# ---------- saving ----------

func save_state() -> Dictionary:
	var out := {"stirred": stirred.keys()}
	for f in list:
		out[f.id] = {"hits": f.points.map(func(p): return p.hits), "open": f.points.map(func(p): return p.open), "done": f.done}
	return out

func load_state(data: Dictionary) -> void:
	for id in data.get("stirred", []):
		stirred[id] = true
	for f in list:
		var had: Dictionary = data.get(f.id, {})
		if had.is_empty():
			continue
		for k in mini(f.points.size(), had.hits.size()):
			f.points[k].hits = int(had.hits[k])
			f.points[k].open = had.open[k]
			if had.open[k] or f.type == "heart":
				_show(f, f.points[k])
		if had.done:
			f.done = true
			if f.type == "heart":
				_wither(f)
			for p in f.points:
				_show(f, p)
