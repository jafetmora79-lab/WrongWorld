extends Node3D
## Everything in a region beyond cleaning it. Each feature is a row of data: one
## or more ancient signs cut into his stone, buried in the growth. Clear the moss
## off a sign, then scrub it clean with the moon sponge (slice/scrub.gd). The stirrings, his first
## movements as you work, live here too.
##
## find    a keeper's sign: something was left there, with a lasting perk
## heart   a root sign the curse grows from; wash it and the growth withers
## chain   three binding signs on a limb; he will not turn it while they hold
## joint   a sign on an elbow, wrist or knee: wash it and the limb shifts
## lantern flame signs on his shoulders
## vent    breathing signs: once clean they throw you high
## seal    the evil wizard's own marks, on his back
## face    the signs over his eyes and mouth

const Growth := preload("res://slice/infestation.gd")
const AncientSign := preload("res://slice/sign.gd")
const Keepsakes := preload("res://slice/keepsakes.gd")
const Anchors := preload("res://slice/anchors.gd")

const BINDING := ["heart", "chain"]   # a limb cannot turn while one of these holds
const SEEPING := ["heart", "chain", "seal"]   # these glow up through the moss
const CURSE_REACH := 4.5
const EXPOSED := 0.75                 # share cleared around a sign before it can be washed
const BURIED := 45.0                  # signs this near lie ready under the moss
const REACH := 7.0                    # how far off a sign can be washed
const COLOURS := {"find": Color("38c8ff"), "heart": Color("ff1f3a"), "chain": Color("a63dff"), "joint": Color("54e05a"),
	"lantern": Color("ffb52e"), "vent": Color("8fd8ff"), "seal": Color("ff2ea6"), "face": Color("ffc27a")}
const PICTURES := {"find": "find", "heart": "root", "joint": "joint", "lantern": "flame", "vent": "wind", "seal": "seal", "face": "face"}

var game: Node
var list: Array = []             # the features, with their points and progress
var stirred: Dictionary = {}     # event id -> true
var _stir := {}                  # the stirring now playing
var _stir_time := 0.0
var _check := 0.0
var _gift := {}                  # what a keeper's sign let go of, until it is shown
var _rising: Node3D
var _rise := 0.0
var _fires: Array = []           # {node, lamp} of the flame signs
var _taken: Dictionary = {}      # vertices already holding something

func setup(owner_game: Node) -> void:
	game = owner_game
	var cursed: Dictionary = {}
	for row: Dictionary in game.hand.features():
		var f := row.duplicate()
		f.points = []
		f.done = false
		var part: Dictionary = game.hand.parts[f.part]
		var known: Array = Anchors.AT[game.guardian].get(f.id, [])
		for want: Vector3 in f.at:
			var i: int = known[f.points.size()] if known.size() == f.at.size() else _anchor(f.part, want, f.get("side", 0))
			if i < 0:
				continue
			_taken[[f.part, i]] = true
			f.points.append({"i": i, "hits": 0, "open": false, "sign": null, "veil": null, "n": f.points.size(), "near": _around(f.part, i, 4.0 if f.type == "joint" else 2.4)})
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
		if f.type in SEEPING:
			for p: Dictionary in f.points:
				_show(f, p)

## The growth lying over a point, noted once so checking it costs nothing.
func _around(label: String, i: int, reach: float) -> PackedInt32Array:
	var part: Dictionary = game.hand.parts[label]
	var out := PackedInt32Array()
	var points: PackedVector3Array = part.vertices
	var at := points[i]
	var far := reach * reach
	for j in points.size():
		if points[j].distance_squared_to(at) < far and part.has[j] and part.side[j] == part.side[i] and part.normals[j].dot(part.normals[i]) > 0.3:
			out.append(j)
	return out

## Has any sign come to light yet?
func any_open() -> bool:
	return list.any(func(f): return f.points.any(func(p): return p.open))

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
	var target: Vector3 = part.frame.position + part.frame.size * want
	var best := -1
	var gap := INF
	var points: PackedVector3Array = part.vertices
	for i in points.size():
		if points[i].distance_squared_to(target) >= gap or not part.has[i] or part.side[i] != side or part.share[i] <= 0.0 or _taken.has([label, i]):
			continue
		if side == 0 and part.normals[i].y < (0.55 if label.begins_with("hand") else 0.2):
			continue
		var d: float = part.vertices[i].distance_squared_to(target)
		if d < gap and not (side == 0 and label.begins_with("hand") and _covered(part, i)):
			gap = d
			best = i
	return best

## Whether other stone hangs over a point: nobody would find a sign there.
func _covered(part: Dictionary, i: int) -> bool:
	var points: PackedVector3Array = part.vertices
	var at := points[i]
	for j in range(0, points.size(), 3):
		var to := points[j] - at
		if to.y > 1.2 and Vector2(to.x, to.z).length() < to.y * 0.5 + 0.8:
			return true
	return false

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

## Signs of one area still to wash off: those that show, and with keen eyes the buried ones.
func signs_left(a: int, keen: bool) -> Array:
	var out: Array = []
	for f in list:
		if f.done or game.hand.parts[f.part].area_index != a:
			continue
		for k in f.points.size():
			var at := spot(f, k)
			if f.points[k].hits < 1 and (keen or f.points[k].open or f.type in SEEPING) and game.hand.reachable(at, Vector3.UP):
				out.append(at)
	return out

## The closest unfinished secret, for keen eyes.
func nearest_open(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for f in list:
		if f.done:
			continue
		for k in f.points.size():
			var at := spot(f, k)
			if f.points[k].hits < 1 and game.hand.reachable(at, Vector3.UP) and at.distance_squared_to(from) < best.distance_squared_to(from):
				best = at
	return best

# ---------- washing ----------

## What a sign is called. A keeper's sign tells nothing until it is clean.
func title(f: Dictionary) -> String:
	return "A keeper's sign" if f.type == "find" and not f.done else f.name

func washed_count(f: Dictionary) -> int:
	return f.points.filter(func(p): return p.hits > 0).size()

## Is there anything to wash close to here? Cheap enough to ask every frame.
func any_near(from: Vector3) -> bool:
	for f in list:
		if f.done:
			continue
		for k in f.points.size():
			if f.points[k].open and f.points[k].hits < 1 and spot(f, k).distance_to(from) < REACH + 3.0:
				return true
	return false

## The uncovered sign at this spot, as [feature, point], or nothing.
func sign_at(at: Vector3) -> Array:
	var best := []
	var gap: float = AncientSign.RADIUS + 0.35
	for f in list:
		if f.done:
			continue
		for k in f.points.size():
			var d := spot(f, k).distance_to(at)
			if f.points[k].open and f.points[k].hits < 1 and d < gap:
				gap = d
				best = [f, k]
	return best

## The last of the ink is out (slice/scrub.gd does the rubbing).
func wash_off(f: Dictionary, p: Dictionary) -> void:
	if p.hits < 1:
		p.hits = 1
		_break(f, p)

## The sign lets go of him: its light goes up and out.
func _break(f: Dictionary, p: Dictionary) -> void:
	var part: Dictionary = game.hand.parts[f.part]
	var space: Transform3D = part.node.global_transform
	var out: Vector3 = (space.basis * part.normals[p.i]).normalized()
	if p.has("thing") and f.type == "heart":     # the thorns shrivel and let go
		var knot: Node3D = p.thing
		p.erase("thing")
		var fall := create_tween().set_parallel()
		fall.tween_property(knot, "scale", Vector3(1.25, 0.05, 1.25), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		fall.tween_property(knot, "rotation:y", knot.rotation.y + 0.5, 1.1)
		fall.chain().tween_callback(knot.queue_free)
	_show(f, p)
	game.Controls.buzz(0.6, 0.2, 0.3)
	p.sign.finish()
	var sparks := CPUParticles3D.new()
	var speck := BoxMesh.new()
	speck.size = Vector3(0.03, 0.12, 0.03)
	sparks.mesh = speck
	sparks.material_override = game.scenery._mat(COLOURS[f.type], 0.3, 3.0)
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = 70
	sparks.lifetime = 1.3
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.9
	sparks.direction = out
	sparks.spread = 50.0
	sparks.gravity = Vector3(0, 1.5, 0)
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 6.0
	sparks.damping_min = 2.0
	sparks.damping_max = 4.0
	sparks.particle_flag_align_y = true
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = fade
	add_child(sparks)
	sparks.global_position = space * part.vertices[p.i] + out * 0.2
	sparks.emitting = true
	get_tree().create_timer(2.5).timeout.connect(sparks.queue_free)
	game.sfx.play("crack", 0.6)
	game.sfx.play("chime", 0.9 + 0.15 * washed_count(f))
	_check_done(f)
	if not f.done:
		game.say("The sign breaks.  %d of %d washed off." % [washed_count(f), f.points.size()], 3.0)

func _check_done(f: Dictionary, quiet := false) -> void:
	if f.done or not f.points.all(func(p): return p.open and p.hits >= 1):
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
	game.sfx.play("chime", 0.8)
	if f.type == "find" and Keepsakes.has(f.id) and game.scrub.on:
		_gift = f                                # it comes up out of the stone, and then you look at it
		_lift(f)
	else:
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

## The sign itself lies on the stone long before anyone finds it: `bury` puts it
## there, under the coat, so that it comes to light as the moss comes off.
func _show(f: Dictionary, p: Dictionary, bury := false) -> void:
	var part: Dictionary = game.hand.parts[f.part]
	var picture: String = "bind%d" % (p.n % 3) if f.type == "chain" else PICTURES[f.type]
	if not p.open and f.type in SEEPING:
		if p.veil == null:
			p.veil = AncientSign.new(part, p.i, picture, COLOURS[f.type], true)
			p.veil.visibility_range_end = 90.0
			part.node.add_child(p.veil)
	elif p.veil != null:
		p.veil.queue_free()
		p.veil = null
	if p.sign == null and (p.open or bury):
		p.sign = AncientSign.new(part, p.i, picture, COLOURS[f.type])
		p.sign.visibility_range_end = 120.0
		part.node.add_child(p.sign)
	if p.sign == null:
		return
	p.sign.rise(p.open)
	_dress(f, p)
	if (f.done or p.hits > 0) and p.sign.washed < 1.0:
		p.sign.finish(true)

## The last of the moss drops off a sign as it comes to light.
func _uncover(f: Dictionary, k: int) -> void:
	var p: Dictionary = f.points[k]
	p.open = true
	_show(f, p)
	var part: Dictionary = game.hand.parts[f.part]
	var out: Vector3 = part.node.global_transform.basis * part.normals[p.i]
	var got: Dictionary = game.scrape(spot(f, k), AncientSign.RADIUS * 1.25, out)
	if got.area > 0.0:
		game.collect(game.units(got.worth))
		game.fly_moss(game.units(got.worth), got, spot(f, k))
	game.sfx.play("chime", 0.6)
	if not game.sponge_known:
		game.say("A strange mark is cut into the stone. The old wizard may know what it is.", 6.0)
	elif f.points.size() > 1:
		game.say("%s: a sign uncovered.  %d of %d washed off." % [title(f), washed_count(f), f.points.size()], 4.0)
	else:
		game.say("%s uncovered. Scrub it clean." % title(f), 4.0)

## Out of the open sign, up into the light.
func _lift(f: Dictionary) -> void:
	var part: Dictionary = game.hand.parts[f.part]
	_rising = Node3D.new()
	var thing := Keepsakes.build(f.id)
	var box: AABB = game.Rack.Wares.bounds(thing)
	thing.position -= box.get_center()
	_rising.add_child(thing)
	_rising.set_meta("size", 1.5 / maxf(box.size.length(), 0.01))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffe2a0")
	lamp.light_energy = 2.0
	lamp.omni_range = 4.0
	lamp.position = Vector3(0.4, 0.6, 1.0)
	_rising.add_child(lamp)
	add_child(_rising)
	_rise = 0.0
	_rising.set_meta("at", part.node.global_transform * part.vertices[f.points[0].i])
	_rising.set_meta("out", (part.node.global_basis * (part.normals[f.points[0].i] as Vector3)).normalized())
	_rising.scale = Vector3.ONE * 0.001

func _show_gift(delta: float) -> void:
	if _gift.is_empty():
		return
	_rise += delta
	var t := smoothstep(0.35, 1.5, _rise)
	var eye: Camera3D = get_viewport().get_camera_3d()
	if _rising != null and eye != null:
		_rising.global_position = (_rising.get_meta("at") as Vector3) + (_rising.get_meta("out") as Vector3) * (0.95 * t)
		var turn := eye.global_basis.orthonormalized() * Basis(Vector3.UP, 0.5 + sin(_rise * 1.5) * 0.35)
		_rising.global_basis = turn.scaled(Vector3.ONE * maxf(t, 0.001) * float(_rising.get_meta("size")))
	if game.scrub.on or game.engaged() or _rise < 1.6:
		return
	var f := _gift
	_gift = {}
	_rising.queue_free()
	_rising = null
	var gains := [["tick", Keepsakes.PERKS.get(f.get("perk", ""), "")]]
	if f.get("reward", 0) > 0:
		gains.push_front(["magic", "+%s" % game.Look.number(f.reward)])
	game.reading.open(Keepsakes.build(f.id), f.name, f.text, "", "Keep it", "The keeper's sign held", gains)

## What stands on the stone by a sign, for as long as the sign is so.
func _dress(f: Dictionary, p: Dictionary) -> void:
	var washed: bool = p.hits > 0
	var want := ""
	if f.type == "lantern" and washed:
		want = "bowl"
	elif f.type == "vent" and washed:
		want = "lip"
	elif f.type == "heart":
		want = "thorns"
	if want == "" or p.has("thing"):
		return
	var node: Node3D = Keepsakes.bowl() if want == "bowl" else Keepsakes.lip() if want == "lip" else Keepsakes.thorns(p.i % 7)
	if want == "thorns" and washed:
		node.queue_free()
		return
	var part: Dictionary = game.hand.parts[f.part]
	var up: Vector3 = part.normals[p.i].normalized()
	if want != "thorns":                         # a fire stands upright, as far as the stone lets it
		up = up.lerp((part.node.global_basis.inverse() * Vector3.UP).normalized(), 0.75 if want == "bowl" else 0.0).normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.UP).normalized()
	node.transform = Transform3D(Basis(side, up, side.cross(up)), part.vertices[p.i])
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 130.0
	part.node.add_child(node)
	p.thing = node
	if want == "bowl":
		_light(node)
	elif want == "lip":
		_breeze(node)

func _light(node: Node3D) -> void:
	var fire := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.34
	puff.radial_segments = 8
	puff.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	puff.material = mat
	fire.mesh = puff
	fire.amount = 26
	fire.lifetime = 0.95
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.24
	fire.direction = Vector3.UP
	fire.spread = 10.0
	fire.gravity = Vector3(0, 1.6, 0)
	fire.initial_velocity_min = 0.5
	fire.initial_velocity_max = 1.1
	fire.scale_amount_min = 0.7
	fire.scale_amount_max = 1.5
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.5))
	shrink.add_point(Vector2(0.25, 1))
	shrink.add_point(Vector2(1, 0.05))
	fire.scale_amount_curve = shrink
	var tints := Gradient.new()
	tints.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	tints.colors = PackedColorArray([Color(1.0, 0.85, 0.42, 0.55), Color(1.0, 0.50, 0.14, 0.42), Color(0.75, 0.14, 0.05, 0.0)])
	fire.color_ramp = tints
	fire.position.y = 0.95
	fire.visibility_range_end = 120.0
	node.add_child(fire)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffae52")
	lamp.omni_range = 9.0
	lamp.position.y = 1.5
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 50.0
	node.add_child(lamp)
	_fires.append(lamp)

## Warm air going up, with bits of leaf in it: that it lifts you is plain to see.
func _breeze(node: Node3D) -> void:
	var air := CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.05, 0.75)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	bit.material = mat
	air.mesh = bit
	air.amount = 22
	air.lifetime = 1.5
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	air.emission_ring_axis = Vector3.UP
	air.emission_ring_radius = 1.15
	air.emission_ring_inner_radius = 0.2
	air.emission_ring_height = 0.1
	air.direction = Vector3.UP
	air.spread = 3.0
	air.gravity = Vector3.ZERO
	air.initial_velocity_min = 3.0
	air.initial_velocity_max = 6.0
	air.orbit_velocity_min = 0.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(0.85, 0.97, 1.0, 0.0), Color(0.85, 0.97, 1.0, 0.55), Color(0.85, 0.97, 1.0, 0.0)])
	air.color_ramp = fade
	node.add_child(air)

# ---------- every frame ----------

func update(delta: float) -> void:
	_update_stir(delta)
	_launch()
	_show_gift(delta)
	var t := Time.get_ticks_msec() * 0.001
	for n in _fires.size():
		_fires[n].light_energy = 2.2 + 0.5 * sin(t * 9.0 + n) + 0.35 * sin(t * 23.0 + n * 2.0)
	_check -= delta
	if _check > 0.0 or game.turning >= 0:
		return
	_check = 0.4
	var gap := BURIED                              # one a time, the nearest first: making one takes a moment
	var next := []
	for f in list:
		if f.done:
			continue
		var part: Dictionary = game.hand.parts[f.part]
		for k in f.points.size():
			var p: Dictionary = f.points[k]
			if p.open:
				continue
			var bare := uncovered(f, k)
			if p.veil != null:                       # its haze thins out as the sign itself comes through
				p.veil.fade(1.0 - bare / EXPOSED)
			if bare < EXPOSED:
				if p.sign == null:
					var off := spot(f, k).distance_to(game.player.global_position)
					if off < gap:
						gap = off
						next = [f, p]
				continue
			_uncover(f, k)
		_check_done(f)
	if not next.is_empty():
		_show(next[0], next[1], true)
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
	# if he is asked to turn meanwhile, he lies down first, but he does lie down
	_stir_time += minf(delta, 0.05) * (4.0 if game.turning >= 0 else 1.0)
	var a: int = _stir.area
	var t := 1.0 if game.turning >= 0 and game.turn_time >= 0.0 else clampf(_stir_time / 4.2, 0.0, 1.0)
	var swell := pow(sin(t * PI), 2.0)
	game.hand.stir_pose(a, swell)
	game.player.quiver(swell * 0.04)
	if t >= 1.0:
		game.hand.stir_pose(a, 0.0)
		game.player.quiver(0.0)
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
			f.points[k].hits = mini(int(had.hits[k]), 1)   # older saves counted blows
			f.points[k].open = had.open[k] and (f.points[k].hits > 0 or uncovered(f, k) >= EXPOSED * 0.9)      # some have been moved a little since
			if f.points[k].hits > 0:             # nobody washes one off without it
				game.sponge_known = true
			if f.points[k].open or f.type in SEEPING:
				_show(f, f.points[k])
		if had.done:
			f.done = true
			if f.type == "heart":
				_wither(f)
			for p in f.points:
				_show(f, p)
