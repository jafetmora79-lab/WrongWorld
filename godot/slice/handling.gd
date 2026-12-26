extends Node3D
## How each tool moves in your hands. Nothing here cleans anything: cleaning.gd
## says what is being done and where the tool touches, and this makes it look
## like work. Everything is in the camera's space; the arms follow the tool.
##
##   scraper   reach out, plant the blade, drag it home, flick the curl of moss off
##   brush     long strokes from side to side, leaning into each one
##   rotary    the head spins up and wants to twist away; you hold it down
##   vacuum    dragged toward the stone, gulping, the fan howling
##   sprayer   kicks when it opens, then a steady push, the left hand pumping
##   staffs    drawn back and loosed; every staff has its own spell

const Pat := preload("res://slice/pat.gd")
const Whirl := preload("res://slice/whirl.gd")
const Stir := preload("res://slice/stir.gd")
const Spell := preload("res://slice/spell.gd")
const Sheets := preload("res://slice/sheets.gd")
const Jet := preload("res://slice/jet.gd")
const Arms := preload("res://slice/arms.gd")

const REST := {
	"scraper": [Vector3(0.30, -0.33, -0.50), Vector3(0.45, 0.42, 0.1)],
	"brush": [Vector3(0.27, -0.31, -0.60), Vector3(0.45, 0.15, -0.12)],
	"rotary": [Vector3(0.20, -0.32, -0.58), Vector3(0.5, 0.1, 0.0)],
	"vacuum": [Vector3(0.20, -0.46, -0.72), Vector3(-0.10, 0.10, -0.42)],
	"sprayer": [Vector3(0.28, -0.31, -0.52), Vector3(-0.12, 0.14, 0.0)],
	"staff": [Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)],
}
## The moment in a stroke or a cast, as a share of the time between two of them.
const PLANT := 0.2
## How far out a brush is drawn, in metres: where it touches, so it never looks bigger than it is.
const CONTACT := 1.35
const LIFT := 0.76
const LOOSE := 0.34
const TIP := {"scraper": Vector3(0, -0.12, -0.54), "wide_scraper": Vector3(0, -0.095, -0.44), "runed_scraper": Vector3(0, -0.095, -0.44),
	"vacuum": Vector3(0, -0.045, -0.32), "cyclone": Vector3(0.0, 0.0, -0.36), "sprayer": Vector3(0, 0.12, -0.33), "sprayer2": Vector3(0.066, 0.12, -0.33), "star_sprayer": Vector3(0.066, 0.12, -0.33)}
## The rope handle hangs low on one side of its model. Rolled round the barrel, it comes up on top.
const ROLL := -2.19
const BARREL := Vector3(0.049, 0.001, 0)
static var ROPE_UP := Transform3D(Basis(Vector3.BACK, ROLL), Vector3.ZERO) * Transform3D(Basis(), -BARREL)
## Parts that turn on their own: surface numbers, the axis, and which side of it is "in".
const SPINNING := {"rotary": [[6], Vector3.UP], "rotary2": [[4, 7], Vector3.UP], "cyclone": [[6], Vector3.BACK], "wind_staff": [[7], Vector3.UP]}
## Spells: [share of the cast, place, turn]. The spell leaves at LOOSE.
const CASTS := {
	# a scything sweep from over the left shoulder
	"wind_staff": [[0.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)], [0.22, Vector3(0.10, -0.46, -0.98), Vector3(-0.15, 0.4, 0.95)],
		[0.34, Vector3(0.20, -0.42, -1.0), Vector3(-0.85, 0.2, 0.25)], [0.50, Vector3(0.52, -0.46, -0.86), Vector3(-0.75, -0.4, -0.95)], [1.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)]],
	# lifted to the sky, then levelled like a lance
	"ancient_staff": [[0.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)], [0.25, Vector3(0.26, -0.24, -0.92), Vector3(0.10, 0.0, 0.12)],
		[0.34, Vector3(0.22, -0.30, -1.02), Vector3(-1.15, 0.12, 0.05)], [0.55, Vector3(0.25, -0.33, -0.94), Vector3(-1.0, 0.12, 0.0)], [1.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)]],
	# turned once round like a mill sail, then stamped down
	"sun_staff": [[0.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -0.06)], [0.12, Vector3(0.30, -0.28, -0.92), Vector3(-0.1, 0.0, -2.2)],
		[0.26, Vector3(0.20, -0.12, -0.90), Vector3(-0.1, 0.0, -6.10)], [0.34, Vector3(0.20, -0.50, -0.88), Vector3(-0.35, 0.0, -6.28)], [0.56, Vector3(0.22, -0.50, -0.88), Vector3(-0.28, 0.0, -6.28)],
		[1.0, Vector3(0.44, -0.50, -0.90), Vector3(-0.12, 0.1, -6.34)]],
}

var game: Node
var tool: Node3D                  # what is in your hands, or null
var kind := ""
var id := ""
var grip := ""                    # which hold the arms use
var work := 0.0                   # 0 at rest, 1 hard at it
var stroke := -1.0                # how far through a stroke or a cast, 0..1, or -1
var touching := false             # used this frame
var touch := Vector3.ZERO         # where it meets the stone, in the world
var face := Vector3.UP            # which way the stone looks there
var blade := Vector3.ZERO         # where along its strip the blade is, in the world
var drag := Vector3.BACK          # and which way it is being pulled
var fed := 0.0                    # moss is coming off: seconds since the last of it, counting down
var whirl := Whirl.new()          # the wind in front of a vacuum
var stir := Stir.new()            # what all this does to the moss still growing there
var spell := Spell.new()          # the field of a staff
var stream := Whirl.new()         # and the stream it draws the moss down
var drawing := 0.0                # seconds that stream has left
var cast_at := Vector3.ZERO
var cast_face := Vector3.UP
var flash := 0.0                  # moss has arrived: a burst of light at the tip or the nozzle
var _arrived := 0.0
var jet := Jet.new()              # the water of a sprayer
var landed := false               # it meets something there
var pull := 2.0                   # how wide it pulls
var got := 0.0                    # how much moss is on the blade, 0..1

var _time := 0.0
var _phase := 0.0
var _gulp_in := 0.0
var _side := 1.0
var _equip := 1.0
var _jolt := 0.0                  # a kick, dying away
var _was_working := false
var _spin: Node3D
var _spin_axis := Vector3.UP
var _speed := 0.0
var _curls: Array = []
var _flung: Array = []            # moss flicked off the blade: {node, speed, age}
var _glow: MeshInstance3D
var _light := OmniLight3D.new()
var _spray := CPUParticles3D.new()
var _lag := Vector2.ZERO
var _look := Vector2.ZERO
var _place := Transform3D()       # eased, so nothing ever jumps

func setup(owner_game: Node) -> void:
	game = owner_game
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	add_child(_light)
	add_child(whirl)
	add_child(jet)
	add_child(stream)
	add_child(spell)
	var halo := QuadMesh.new()
	halo.size = Vector2(0.62, 0.62)
	_glow = MeshInstance3D.new()
	_glow.mesh = halo
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var soft := Gradient.new()
	soft.offsets = [0.0, 0.25, 1.0]
	soft.colors = [Color.WHITE, Color(0.45, 0.45, 0.45), Color.BLACK]
	var disc := GradientTexture2D.new()
	disc.gradient = soft
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	mat.albedo_texture = disc
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	_glow.material_override = mat
	_glow.visible = false
	add_child(_glow)
	# what flies up where the tool meets the stone
	_spray.emitting = false
	_spray.amount = 40
	_spray.lifetime = 0.55
	_spray.local_coords = false
	_spray.top_level = true
	_spray.gravity = Vector3(0, -9, 0)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	add_child(_spray)

func show_tool(node: Node3D, kind_: String, id_: String) -> void:
	tool = node
	kind = kind_
	id = id_
	grip = "wide" if id in ["wide_scraper", "runed_scraper"] else id if id == "cyclone" else kind
	work = 0.0
	stroke = -1.0
	got = 0.0
	_equip = 0.0
	_speed = 0.0
	_jolt = 0.0
	_was_working = false
	_spin = null
	for one: Dictionary in _flung:
		one.node.queue_free()
	_flung.clear()
	_curls.clear()
	_spray.emitting = false
	_light.light_energy = 0.0
	_glow.visible = false
	drawing = 0.0
	flash = 0.0
	spell.drop()
	_dress_wind()
	if tool == null:
		return
	_place = _rest()
	tool.transform = _place
	if SPINNING.has(id):
		_split(SPINNING[id][0], SPINNING[id][1])
	if kind == "scraper":
		for k in 3 if grip == "wide" else 1:
			var curl: Node3D = Pat.roll(0.9)
			curl.position = tip_of() + Vector3((k - 1) * 0.2 if grip == "wide" else 0.0, 0.06, 0.03)
			curl.visible = false
			tool.add_child(curl)
			_curls.append(curl)
	_dress_spray()

## Each wind has its own look: a plain draught, a crystal tornado, a staff's own light.
func _dress_wind() -> void:
	var storm := id == "vacuum"                      # the crystal one is the Cyclone
	whirl.twist = 19.0 if storm else 8.0
	whirl.strands = 8.0 if storm else 5.0
	whirl.outer = Color(0.80, 0.98, 1.0) if storm else Color(0.95, 1.0, 0.94)
	whirl.inner = Color(0.45, 0.95, 1.0) if storm else whirl.outer
	stream.twist = {"wind_staff": 8.0, "sun_staff": 16.0}.get(id, 13.0)
	stream.strands = 6.0
	stream.lip = 0.03
	stream.open_end = true
	stream.outer = {"wind_staff": Color(0.85, 0.97, 1.0), "sun_staff": Color(1.0, 0.80, 0.30)}.get(id, Color(0.45, 1.0, 0.62))
	stream.inner = {"wind_staff": Color(0.95, 1.0, 1.0), "sun_staff": Color(1.0, 0.95, 0.65)}.get(id, Color(0.80, 1.0, 0.85))

func _dress_spray() -> void:
	var wet := kind == "sprayer"
	if wet:
		_spray.mesh = droplet(0.018, 0.09)
		_spray.material_override = game.scenery._mat(Color("dff4ff"), 0.2, 0.5)
	else:
		_spray.mesh = Pat.crumb()
		_spray.material_override = null
	_spray.color = Color.WHITE if wet else Color.WHITE
	_spray.scale_amount_min = 0.5 if wet else 0.18
	_spray.scale_amount_max = 1.4 if wet else 0.5
	_spray.angle_max = 0.0 if wet else 360.0
	_spray.particle_flag_align_y = wet
	_spray.emission_sphere_radius = 1.0 if wet else 0.7
	_spray.spread = 60.0
	_spray.initial_velocity_min = 1.5
	_spray.initial_velocity_max = 5.0 if wet else 3.5

## A drop pulled long by its own speed.
static func droplet(thick: float, long: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = thick
	mesh.height = long
	mesh.radial_segments = 6
	mesh.rings = 2
	return mesh

func tip_of() -> Vector3:
	return TIP.get(id, Vector3(0, 0.53, 0) if kind == "staff" else Vector3(0, -0.15, 0))

## Where the working end is, in the world: water and moss start and end here.
func mouth() -> Vector3:
	return tool.global_transform * tip_of() if tool != null else global_position

## Takes some surfaces of the model out into a piece of their own that can turn.
func _split(surfaces: Array, axis: Vector3) -> void:
	var whole: MeshInstance3D = tool.find_children("*", "MeshInstance3D", true, false)[0]
	var still := ArrayMesh.new()
	var moving := ArrayMesh.new()
	var low := Vector3.INF
	var high := -low
	for s in whole.mesh.get_surface_count():
		var arrays: Array = whole.mesh.surface_get_arrays(s)
		var to := moving if s in surfaces else still
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		to.surface_set_material(to.get_surface_count() - 1, whole.mesh.surface_get_material(s))
		if s in surfaces:
			for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				low = low.min(v)
				high = high.max(v)
	var centre := (low + high) * 0.5
	centre -= axis * centre.dot(axis)
	whole.mesh = still
	_spin = Node3D.new()
	_spin.position = centre
	whole.add_child(_spin)
	var node := MeshInstance3D.new()
	node.mesh = moving
	node.position = -centre
	_spin.add_child(node)
	_spin_axis = axis

func _rest() -> Transform3D:
	return Transform3D(Basis.from_euler(REST[kind][1]), REST[kind][0])

## A new stroke or cast has started.
func start() -> void:
	stroke = 0.0
	_side = -_side
	got = 0.0

func update(delta: float) -> void:
	_time += delta
	fed = maxf(fed - delta, 0.0)
	_fly(delta)
	if tool == null:
		whirl.blow(delta, false, false, whirl.global_position, whirl.global_position + Vector3.FORWARD, pull)
		stream.blow(delta, false, false, stream.global_position, stream.global_position + Vector3.FORWARD, pull)
		spell.update(delta)
		_stir_it()
		stir.update(delta)
		jet.shoot(delta, false, false, Vector3.ZERO, Vector3.FORWARD, Vector3.UP, Vector3.ZERO, false)
		return
	var working := touching or stroke >= 0.0
	work = move_toward(work, 1.0 if working else 0.0, delta * (9.0 if working else 4.5))
	if working and not _was_working:
		_jolt = 1.0
		_phase = 0.0
	_was_working = working
	_jolt = move_toward(_jolt, 0.0, delta * 3.2)
	_equip = move_toward(_equip, 1.0, delta * 3.0)
	_spray.emitting = false
	var want := _rest()
	var tight := 14.0                    # how fast the tool gets where it is wanted
	match kind:
		"scraper":
			want = _scrape(want)
			tight = 34.0
		"brush":
			want = _scrub(want, delta)
			tight = 30.0
		"rotary":
			want = _grind(want, delta)
			tight = 26.0
		"vacuum": want = _suck(want, delta)
		"sprayer":
			want = _hose(want, delta)
			tight = lerpf(14.0, 40.0, work)      # the nozzle goes where you look, at once
		"staff":
			want = _cast()
			tight = 40.0
	var ease_ := 1.0 - exp(-tight * delta)
	_place.origin = _place.origin.lerp(want.origin, ease_)
	_place.basis = _place.basis.orthonormalized().slerp(want.basis.orthonormalized(), ease_)
	tool.transform = _carry(delta) * _place
	if touching and game.hum.RUNS.has(id):
		if kind == "sprayer" and game.hum.id != id:
			game.sfx.play("burst", 1.0 if id == "sprayer" else 0.85)
		game.hum.run(id, float(landed) if kind == "sprayer" else float(fed > 0.0))
	# what has come in since the last frame
	var came: float = game.sheets.arrived - _arrived
	_arrived = game.sheets.arrived
	_gulp_in -= delta
	if came > 0.0 and kind == "vacuum" and _gulp_in <= 0.0:      # swallowed
		_gulp_in = randf_range(0.11, 0.2)
		game.sfx.play("gulp", 1.0 if id == "vacuum" else 0.8, -3.0)
	flash = minf(move_toward(flash, 0.0, delta * 4.0) + came * (0.16 if kind == "staff" else 0.45), 1.0)
	var full: float = clampf((game.sheets.flying() * 2.0 + game.pieces.flying()) / 60.0, 0.0, 1.0)
	whirl.busy = lerpf(whirl.busy, full if id == "vacuum" else full * 0.35, 1.0 - exp(-5.0 * delta))
	stream.busy = lerpf(stream.busy, full, 1.0 - exp(-5.0 * delta))
	drawing = maxf(drawing - delta, 0.0)
	stream.blow(delta, kind == "staff" and drawing > 0.0, true, mouth(), cast_at, pull)
	spell.update(delta)
	_stir_it()
	stir.update(delta)
	if id == "vacuum":                               # the crystal swallows with a flash
		_glow.position = tool.transform * tip_of()
		_glow.visible = flash > 0.03
		_glow.scale = Vector3.ONE * (0.5 + flash * 1.1)
		_glow.material_override.albedo_color = Color(0.45, 1.0, 0.9, flash * 0.75)
	var sucking := kind == "vacuum" and touching
	whirl.blow(delta, sucking, fed > 0.0, mouth(), touch, pull)
	jet.shoot(delta, kind == "sprayer" and touching, landed, mouth(), touch, face, global_position, id != "sprayer", id == "star_sprayer")
	touching = false

## The moss round your tool answers it before any comes off.
func _stir_it() -> void:
	var from: Vector3 = mouth()
	match kind:
		"scraper":
			if stroke >= PLANT and stroke < LIFT:
				stir.work(blade, 2.4 if grip == "wide" else 1.4, global_position, 0.0, Vector4(0.015, 0.20, 0.10, 0))
		"brush", "rotary":
			if touching:
				var big: float = {"brush": 1.8, "rotary": 2.3}.get(id, 3.0)
				stir.work(touch, big, from, 0.0, Vector4(0.05, 0.05, 0.12, 0.0 if kind == "brush" else 0.22))
		"vacuum":
			if touching and landed:
				if id == "vacuum":
					stir.work(touch, pull * 1.25, from, 0.75, Vector4(0.07, 0.30, 0, 0.55))
				else:
					stir.work(touch, pull * 1.1, from, 0.60, Vector4(0.05, 0.14, 0, 0))
		"sprayer":
			if touching and landed:
				var side: Vector3 = jet.global_basis.x
				if id == "sprayer":
					stir.work(touch, 1.7, from, 0.0, Vector4(0.08, 0.40, 0.28, 0))
				else:
					var star := id == "star_sprayer"
					stir.work(touch, 2.3 if star else 1.9, from, 0.0, Vector4(0.10, 0.60 if star else 0.48, 0.30, 0), side, 1.8)
		"staff":
			if stroke >= 0.0 and stroke < LOOSE and cast_at != Vector3.ZERO:
				var f := stroke / LOOSE
				var high: float = {"wind_staff": 0.22, "sun_staff": 0.55}.get(id, 0.65)
				stir.work(cast_at, pull * 1.35, from, 0.25 * f, Vector4(0.03 + 0.05 * f, high * f, 0, 0.15 * f))
				spell.gather(id, cast_at, cast_face, cast_at - global_position, pull * 1.3, f)

## The weight of it: it trails behind as you turn, swings as you walk, and comes
## up from your belt when you change tools.
func _carry(delta: float) -> Transform3D:
	var player: Node3D = game.player
	var look := Vector2(player.rotation.y, player.camera.rotation.x)
	var turned := Vector2(wrapf(look.x - _look.x, -PI, PI), look.y - _look.y)
	_look = look
	if delta > 0.0 and turned.length() < 0.6:
		_lag = (_lag - turned * 0.55).limit_length(0.16)
	_lag = _lag.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	if kind == "sprayer":
		_lag *= 1.0 - work
	var pace: float = clampf(Vector2(player.velocity.x, player.velocity.z).length() / 7.0, 0.0, 1.3) if player.is_on_floor() else 0.0
	var t := _time * 9.0
	var loose := 1.0 - work * 0.7
	var bob := Vector3(sin(t * 0.5) * 0.014, -absf(sin(t * 0.5)) * 0.016, 0) * pace * loose
	bob.y += sin(_time * 1.7) * 0.004 * loose
	var up := 1.0 - pow(1.0 - _equip, 3.0)
	bob.y -= (1.0 - up) * 0.55
	var turn := Basis.from_euler(Vector3(_lag.y * 0.7 - (1.0 - up) * 0.9, _lag.x * 0.7, _lag.x * 0.5 + sin(t * 0.5) * 0.03 * pace * loose))
	return Transform3D(turn, bob)

# ---------- meeting the stone ----------

## A spot in the world as you see it: straight toward it, no further than your
## arm goes, and never out of sight.
func _near(world: Vector3, least: float, most: float, short := 0.1, wide := 0.5) -> Vector3:
	var at: Vector3 = global_transform.affine_inverse() * world
	var way := at.normalized()
	var off := Vector3.FORWARD.angle_to(way)
	if off > wide:
		way = Vector3.FORWARD.slerp(way, wide / off) if off < 3.0 else Vector3.FORWARD
	return way * clampf(at.length() - short, least, most)

## A tool lying on the stone: its back away from the surface, its nose away from you.
func _flat(lean: float) -> Basis:
	var up := (global_basis.orthonormalized().inverse() * face).normalized()
	up = up.lerp(Vector3(0.12, 0.8, 0.6).normalized(), lean).normalized()
	var back := Vector3(0, -0.75, 1.0)
	back = (back - up * back.dot(up)).normalized()
	return Basis(up.cross(back).normalized(), up, back)

# ---------- one motion for each ----------

func _scrape(rest: Transform3D) -> Transform3D:
	for k in _curls.size():
		_curls[k].visible = got > 0.05 and stroke >= PLANT and stroke < LIFT
	if stroke < 0.0:
		return rest
	var wide := grip == "wide"
	var into := global_basis.orthonormalized().inverse()
	var up := (into * face).normalized()
	var home := (into * drag).normalized()
	var pulled := clampf((stroke - PLANT) / (LIFT - PLANT), 0.0, 1.0)
	var spot := _near(blade, 0.62, lerpf(1.10, 0.84 if wide else 0.98, pulled), 0.05, 0.27)
	# the handle always comes back to your hand; the blade bears down into the stone,
	# and stands up as it comes home
	var nose := (spot - Vector3(0.30, -0.36, -0.22)).normalized()
	nose = (nose + (-home * 0.5 - up * lerpf(0.25, 0.6, pulled)) * 0.7).normalized()
	var over := up * 0.5 + Vector3.UP * 0.9      # never in line with the nose, however you face the stone
	var cross := nose.cross(over).normalized()
	var basis_ := Basis(cross, cross.cross(nose).normalized(), -nose)
	basis_ = basis_ * Basis(Vector3.UP, _side * (0.07 if wide else 0.2) * (1.0 - pulled * 0.6))
	# it catches and lets go, catches and lets go
	var judder := sin(_time * 95.0) * 0.004 + sin(_time * 41.0) * 0.004
	var out := Transform3D(basis_, spot - basis_ * tip_of())
	if stroke < PLANT:                       # out and down, held off the stone until it lands
		var f := stroke / PLANT
		out.origin += up * 0.11 * (1.0 - f * f) + home * 0.05 * (1.0 - f)
	elif stroke < LIFT:
		out.origin += up * judder + cross * judder
		for k in _curls.size():              # the moss rolls up ahead of the blade
			var size := got * lerpf(0.3, 1.5 if wide else 1.25, pulled)
			_curls[k].basis = Basis(Vector3.RIGHT, -pulled * 7.0 + k).scaled(Vector3(1.3, 1.0, 1.0) * maxf(size, 0.01))
	else:                                    # a turn of the wrist throws it off
		var f := (stroke - LIFT) / (1.0 - LIFT)
		var throw := sin(minf(f * 1.5, 1.0) * PI)
		out.origin += Vector3(0.10 * throw, 0.13 * throw, 0.06 * f)
		out.basis = Basis.from_euler(Vector3(0.75 * throw, -0.25 * throw, -0.8 * throw)) * out.basis
		if got > 0.05:
			_fling()
	return out

func _fling() -> void:
	game.sfx.play("fling", 1.0 if grip != "wide" else 0.85)
	for curl: Node3D in _curls:
		var one: Node3D = curl.duplicate()
		add_child(one)
		one.global_transform = curl.global_transform
		one.visible = true
		_flung.append({"node": one, "speed": Vector3(randf_range(-0.2, 0.35), 1.5, 0.7), "age": 0.0})
	got = 0.0

## Flung moss drops past you into the bag.
func _fly(delta: float) -> void:
	for one: Dictionary in _flung.duplicate():
		one.age += delta
		one.speed += Vector3(0, -6.5, 1.0) * delta
		one.node.position += one.speed * delta
		one.node.rotate_object_local(Vector3.RIGHT, delta * 9.0)
		if one.age > 0.75:
			one.node.queue_free()
			_flung.erase(one)

func _scrub(rest: Transform3D, delta: float) -> Transform3D:
	if work <= 0.0:
		return rest
	var before := cos(_phase)
	_phase += delta * 13.0
	var going := cos(_phase)                 # which way the brush is travelling
	if signf(before) != signf(going) and touching:
		var bare := fed <= 0.0               # dry stone: thinner and lighter
		game.sfx.play("brush_out" if going > 0.0 else "brush_back", 1.14 if bare else 1.0, -3.5 if bare else 0.0)
	var out := Transform3D(_flat(0.3), Vector3.ZERO)
	var swing := sin(_phase)
	out.origin = _near(touch, 0.55, CONTACT, 0.12) + out.basis.y * 0.17
	# across, with a small loop at each end so it never just reverses
	out.origin += out.basis * Vector3(swing * 0.15, absf(swing) * absf(swing) * 0.02, sin(_phase * 2.0) * 0.045)
	# leaning onto the leading edge, the back of it trailing
	out.basis = out.basis * Basis.from_euler(Vector3(0.10, -going * 0.20, -going * 0.24))
	_flecks(touching and absf(going) > 0.4, out.basis.x * signf(going))
	return Transform3D(rest.basis.orthonormalized().slerp(out.basis.orthonormalized(), work), rest.origin.lerp(out.origin, work))

func _grind(rest: Transform3D, delta: float) -> Transform3D:
	_speed = move_toward(_speed, 34.0 if touching else 0.0, delta * (70.0 if touching else 26.0))
	if _spin != null:
		_spin.rotate_object_local(_spin_axis, _speed * delta)
	var hum := _speed / 34.0
	var shake := Vector3(sin(_time * 83.0), sin(_time * 71.0), sin(_time * 97.0)) * 0.0028 * hum
	if work <= 0.0:
		rest.origin += shake
		return rest
	_phase += delta * (5.5 if id == "rotary" else 4.2)
	var out := Transform3D(_flat(0.35), Vector3.ZERO)
	# the plain one is walked round in circles; the enchanted one skates in figures of eight
	var round_ := Vector3(cos(_phase), 0, sin(_phase)) if id == "rotary" else Vector3(sin(_phase) * 1.7, 0.12 * absf(cos(_phase)), sin(_phase * 2.0) * 0.8)
	out.origin = _near(touch, 0.55, CONTACT, 0.1) + out.basis.y * 0.19
	out.origin += out.basis * (round_ * 0.075) + shake
	# it leans into its circle, and at first the torque takes your wrists with it
	out.basis = out.basis * Basis.from_euler(Vector3(round_.z * 0.09 + 0.05, -_jolt * _jolt * 0.55, -round_.x * 0.09))
	_flecks(touching, out.basis * Vector3(-sin(_phase * 3.0), 0.2, cos(_phase * 3.0)))
	return Transform3D(rest.basis.orthonormalized().slerp(out.basis.orthonormalized(), work), rest.origin.lerp(out.origin, work))

## Points the nose of a tool at something, from where it is held.
func _point(from: Vector3, world: Vector3, roll := 0.0) -> Basis:
	var at: Vector3 = global_transform.affine_inverse() * world
	var way := (at - from).normalized() if at.z < -0.5 else Vector3.FORWARD
	return Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, roll)

## One enormous mouthful: everything in the wind at once, and the crystal blazes.
func gulp() -> void:
	flash = 1.0
	whirl.busy = 1.0
	stream.busy = 1.0

func _suck(rest: Transform3D, delta: float) -> Transform3D:
	_speed = move_toward(_speed, 30.0 if touching else 0.0, delta * (45.0 if touching else 16.0))
	if _spin != null:
		_spin.rotate_object_local(_spin_axis, _speed * delta)
	_phase += delta * (9.0 if id == "vacuum" else 12.0)
	var gulp := pow(maxf(sin(_phase), 0.0), 3.0) * work
	var hum := Vector3(sin(_time * 88.0), sin(_time * 77.0), 0) * 0.0025 * _speed / 30.0
	var out := rest
	# it drags itself toward the stone; you lean back against it and sweep
	out.origin += Vector3(-0.05 + sin(_time * 2.1) * 0.025, 0.05, -0.10 - gulp * 0.03) * work + hum
	out.basis = rest.basis.orthonormalized().slerp(_point(out.origin, touch, sin(_time * 2.1) * 0.10), work)
	out.basis = out.basis * Basis.from_euler(Vector3(0.0, sin(_time * 2.1) * 0.09 * work, 0.0))
	# every mouthful runs down the barrel
	tool.get_child(0).scale = Vector3(1.0 + gulp * 0.07, 1.0 + gulp * 0.07, 1.0 - gulp * 0.05)
	return out

func _hose(rest: Transform3D, delta: float) -> Transform3D:
	_phase += delta * 5.2
	# the small one is pumped by hand; the great one runs by itself, kicks harder and is swung from the hips
	var great := id != "sprayer"
	var pump := 0.0 if great else maxf(sin(_phase), 0.0) * work
	tool.set_meta("slide", Vector3(0, 0, 0.09 * pump))    # the left hand works the pump
	var out := rest
	var kick := _jolt * _jolt * (1.5 if great else 1.0)
	var push := (sin(_time * 63.0) + sin(_time * 47.0)) * (0.006 if great else 0.004)
	out.origin += Vector3(-0.07, 0.06, 0.05 + 0.13 * kick + pump * 0.012) * work + Vector3(push, push, 0) * work
	# the barrel itself, not the grip below it, is what points at the spot
	var bore := tip_of() * Vector3(1, 1, 0)
	var aimed := _point(out.origin + rest.basis * bore, touch)
	for n in 2:
		aimed = _point(out.origin + aimed * bore, touch)
	out.basis = rest.basis.orthonormalized().slerp(aimed, work)
	out.basis = out.basis * Basis(Vector3.RIGHT, 0.10 * kick * work)     # the nose jumps as it opens
	return out

func _cast() -> Transform3D:
	var keys: Array = CASTS.get(id, CASTS.ancient_staff)
	var f := maxf(stroke, 0.0)
	var out := Transform3D(Basis.from_euler(keys[0][2]), keys[0][1])
	for k in keys.size() - 1:
		if f >= keys[k][0] and f <= keys[k + 1][0]:
			var g: float = (f - keys[k][0]) / (keys[k + 1][0] - keys[k][0])
			g = g * g if is_equal_approx(keys[k + 1][0], LOOSE) else smoothstep(0.0, 1.0, g)     # it breaks loose at the last
			out.origin = (keys[k][1] as Vector3).lerp(keys[k + 1][1], g)
			out.basis = Basis.from_euler((keys[k][2] as Vector3).lerp(keys[k + 1][2], g))
	# light gathers in the crystal, bursts, and dies down
	var light := 0.0
	if stroke >= 0.0:
		light = smoothstep(0.0, LOOSE, f) if f < LOOSE else pow(1.0 - (f - LOOSE) / (1.0 - LOOSE), 3.0) * 1.6
	if _spin != null:
		_spin.rotate_object_local(_spin_axis, get_process_delta_time() * (1.2 + light * 22.0))
	var colour := {"wind_staff": Color("a8ecff"), "sun_staff": Color("ffc84a")}.get(id, Color("7dfbe0")) as Color
	var at: Vector3 = tool.transform * tip_of()
	_light.position = at
	_light.light_color = colour
	light = maxf(light, flash * 1.5)
	_light.light_energy = 0.25 + light * 3.0
	_glow.position = at
	_glow.visible = light > 0.02
	_glow.scale = Vector3.ONE * (0.4 + light * 1.7)
	_glow.material_override.albedo_color = Color(colour, clampf(light * 0.6, 0.0, 0.85))
	if stroke > 0.12 and stroke < LOOSE:        # it strains before it goes
		out.origin += Vector3(sin(_time * 70.0), sin(_time * 83.0), 0) * 0.004 * light
	return out

## Scraps thrown off the way the bristles are moving.
func _flecks(on: bool, way: Vector3) -> void:
	on = on and fed > 0.0                        # over bare stone nothing flies
	_spray.emitting = on
	if on:
		_spray.global_position = touch + face * 0.15
		_spray.direction = (global_basis.orthonormalized() * way + face * 0.7).normalized()
