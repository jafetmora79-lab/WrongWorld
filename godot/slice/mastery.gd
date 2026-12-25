extends Node3D
## What a rune of mastery adds to a tool. The work it does on top is a tenth or so of the
## tool's own (tools/balance.py counts on that), and all of it comes after or beside what
## your hands do:
##
##   grab             every fifth grab is a huge one (cleaning.gd asks `huge`)
##   scraper          the strip goes on peeling past the end of the stroke
##   brush, rotary    a foam stays behind and goes on cleaning
##   vacuum           it builds up while it runs, then takes one gulp
##   sprayer          soaked moss slides off a moment later
##   staff            the spell leaps on to a second patch

const EXTRA := 0.12                # of the tool's own work
const RUN_ON := 0.2                # the scraper: a small bite must still free something
const FIFTH := 5
const HUGE := 2.0
const GULP := 3.5                  # seconds of running for one gulp
const EVERY := 0.45                # seconds of brushing or spraying to one patch left behind
const LEAP := 8.0                  # metres to the second patch
const BUBBLES := 420

var game: Node
var cleaning: Node
var took := 0.0                    # moss, by all of it but the big grabs
var done := 0                      # how often any of it has happened, for whoever asks
var _grabs := 0
var _running := 0.0
var _later: Array = []             # {"in", "at", "normal", "reach", "seconds", "kind", "way"}
var _foam := MultiMeshInstance3D.new()
var _bubbles: Array = []
var _motes: Array = []             # the leap you see from one patch to the next

func setup(owner_game: Node, by: Node) -> void:
	game = owner_game
	cleaning = by
	top_level = true
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.70, 0.83, 0.88, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.rim_enabled = true
	mat.rim = 0.6
	ball.material = mat
	_foam.multimesh = MultiMesh.new()
	_foam.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_foam.multimesh.mesh = ball
	_foam.multimesh.instance_count = BUBBLES
	_foam.multimesh.visible_instance_count = 0
	_foam.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)

func has() -> bool:
	return game.owned.has(cleaning.spec().id + "_3")

func forget() -> void:
	_later.clear()
	_running = 0.0

## Is the grab that starts now the fifth?
func huge() -> bool:
	return has() and _grabs % FIFTH == FIFTH - 1

func grabbed() -> void:
	_grabs += 1

func waiting() -> int:
	return _later.size()

func bubbles() -> int:
	return _bubbles.size()

## The stroke is over: the edge it lifted runs on by itself.
func stroke_over(at: Vector3, along: Vector3, normal: Vector3, long: float, wide: float) -> void:
	if not has():
		return
	var on: Vector3 = at + along * long * 0.3
	var hit: Dictionary = game.ray(on + normal * 1.2, on - normal * 1.2)      # he is round: where his skin is there
	if not hit.is_empty():
		_later.append({"in": 0.08, "at": hit.position, "normal": hit.normal, "reach": wide * 0.5 + 0.6, "seconds": cleaning.wait_time() * RUN_ON, "kind": "scraper", "way": along})

## The brush, the disc, the nozzle or the hose has just worked here for `long` seconds.
func worked(at: Vector3, normal: Vector3, reach: float, long: float, got: Dictionary) -> void:
	if not has():
		return
	var kind: String = cleaning.spec().kind
	_running += long
	if kind == "vacuum":
		if _running >= GULP:
			_running = 0.0
			_later.append({"in": 0.0, "at": at, "normal": normal, "reach": reach * 1.5, "seconds": GULP * EXTRA, "kind": kind, "way": normal})
	elif _running >= EVERY:
		var foam: bool = kind != "sprayer"
		if foam:
			_lather(at, normal, reach, got)
		for k in 3 if foam else 1:
			_later.append({"in": 0.35 * (k + 1) if foam else 0.8, "at": at, "normal": normal, "reach": reach * 1.25, "seconds": _running * EXTRA / (3.0 if foam else 1.0), "kind": kind, "way": Vector3.DOWN})
		_running = 0.0

## The spell has taken hold at `at`: it looks for moss a little further on.
func cast(at: Vector3, normal: Vector3) -> void:
	if not has() or at == Vector3.ZERO:
		return
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var turn := randf() * TAU
	for k in 8:
		var out := side.rotated(normal, turn + k * TAU / 8.0) * LEAP
		var spot: Array = []
		for a in game.hand.AREAS.size():
			if spot.is_empty() and game.area_open(a) and game.hand.centre(a).distance_to(at) < 60.0:
				spot = game.hand.moss_near(a, at + out, LEAP * 0.6, normal, func(_p: Vector3) -> bool: return true)
		if spot.is_empty():
			continue
		_later.append({"in": 0.45, "at": spot[0], "normal": spot[1], "reach": 4.5, "seconds": cleaning.wait_time() * EXTRA, "kind": "staff", "way": spot[1]})
		for m in 16:
			_mote(at, spot[0], normal, m / 16.0)
		return

func _process(delta: float) -> void:
	for one: Dictionary in _later.duplicate():
		one.in -= delta
		if one.in <= 0.0:
			_later.erase(one)
			_finish(one)
	_blow(delta)
	for mote: Dictionary in _motes.duplicate():
		mote.age += delta
		var t: float = clampf(mote.age / 0.45, 0.0, 1.0)
		mote.node.visible = mote.age > 0.0
		mote.node.position = mote.from.lerp(mote.to, t) + mote.up * sin(t * PI) * 2.6
		mote.node.scale = Vector3.ONE * mote.size * (1.0 - t * 0.5)
		if mote.age >= 0.45:
			_motes.erase(mote)
			mote.node.queue_free()

func _finish(one: Dictionary) -> void:
	if game.bag_room() <= 0.0 or cleaning.spec().kind != one.kind:
		return
	var got: Dictionary = game.scrape(one.at, one.reach, one.normal, Callable(), cleaning.work(one.seconds))
	if got.area <= 0.0:
		if got.tough > 0:                        # it holds, but it is thinner now
			done += 1
			cleaning._chip(one.at, one.way)
		return
	done += 1
	took += game.units(got.area)
	cleaning.take_extra(got, one.at, one.way)
	match one.kind:
		"vacuum":
			cleaning.handling.gulp()
			cleaning.ring(one.at, one.normal, one.reach, Color(0.6, 1.0, 0.9, 0.45))
			game.sfx.play("plop", 0.55)
			game.sfx.play("wave", 1.5, -8.0)
		"staff":
			cleaning.ring(one.at, one.normal, 4.0, Color(0.55, 1.0, 0.8, 0.5))
			game.sfx.play("wave", 1.35, -6.0)

## Foam where the bristles have been.
func _lather(at: Vector3, normal: Vector3, reach: float, got: Dictionary) -> void:
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := normal.cross(side)
	for k in 8:
		var a := randf() * TAU
		var far := sqrt(randf()) * reach * 0.8
		var p := at + side * cos(a) * far + other * sin(a) * far
		var hit: Dictionary = game.ray(p + normal * 0.9, p - normal * 0.9)
		if hit.is_empty():
			continue
		# a clump of suds: big ones in the middle, small ones round it
		for n in 14:
			if _bubbles.size() >= BUBBLES:
				_bubbles.pop_front()
			var out := randf()
			var b := randf() * TAU
			var off := (side * cos(b) + other * sin(b)).slide(hit.normal) * out * 0.2
			_bubbles.append({"at": hit.position + off + hit.normal * 0.05 * (1.0 - out), "size": lerpf(0.13, 0.035, out) * randf_range(0.8, 1.2), "age": -randf() * 0.25, "life": randf_range(1.0, 1.7)})

func _blow(delta: float) -> void:
	var n := 0
	for one: Dictionary in _bubbles.duplicate():
		one.age += delta
		if one.age >= one.life:
			_bubbles.erase(one)
			continue
		var size: float = one.size * smoothstep(0.0, 0.15, one.age) * (1.0 - smoothstep(one.life - 0.35, one.life, one.age))
		_foam.multimesh.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.001)), one.at))
		n += 1
	_foam.multimesh.visible_instance_count = n

func _mote(from: Vector3, to: Vector3, up: Vector3, late: float) -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 6
	ball.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("9dffd8")
	var node: MeshInstance3D = game.scenery.part(ball, mat, from, self)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	_motes.append({"node": node, "from": from, "to": to, "up": up, "age": -late * 0.22, "size": 0.34 * (1.0 - late * 0.7)})
