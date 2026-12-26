extends Node3D
## The town wizard, made of the same parts as the townsfolk. He breathes and
## strolls when left alone, turns to you and talks with his hands, and calls on
## the guardian with raised arms and green light while a limb is moving.
## He faces +z.

const Figure := preload("res://slice/figure.gd")

const Path := preload("res://slice/path.gd")

const SIZE := 1.2
const BRISK := 3.0                # m/s on an errand
const UNSEEN := 16.0              # nobody watches him all the way across a valley
const LOOK := {"model": "good_wizard", "skin": Color("ecbd9a"), "hair": Color("ece8df"), "style": "long", "beard": "long", "dress": "robe", "top": Color("3d5c94"), "trim": Color("dcb455"), "shawl": Color("2c3f74"), "hat": "wizard", "hat_colour": Color("35508a"),
	"old": true, "nose": 1.7, "eyes": Color("4f86b5"), "smile": 1.3, "extra": ["shawl", "satchel"], "girth": 1.05}
## The one who cursed him: tall, gaunt and horned, in a torn cloak.
const EVIL := {"model": "evil_wizard", "skin": Color("a7ad94"), "hair": Color("1b1720"), "style": "long", "beard": "goatee", "dress": "robe", "top": Color("4b3060"), "trim": Color("b02434"), "hat": "horns", "hat_colour": Color("3b2650"), "collar": false,
	"old": true, "gaunt": true, "nose": 1.9, "eyes": Color(1.0, 0.16, 0.08, 0.0), "white": Color("2a0a0c"), "smile": -1.3, "frown": 1.6, "extra": ["collar", "pauldrons", "cape", "claws"], "girth": 0.94}
const GESTURES := [
	{"ArmR": Vector3(-30, 0, -14), "ForeR": Vector3(-60, -12, 0), "HandR": Vector3(0, -65, 0), "ArmL": Vector3(-30, 0, 14), "ForeL": Vector3(-60, 12, 0), "HandL": Vector3(0, 65, 0), "Head": Vector3(4, 0, 3)},      # "well now": both palms offered
	{"ArmR": Vector3(-42, 0, -10), "ForeR": Vector3(-98, 6, 0), "ArmL": Vector3(-8, 0, 12), "ForeL": Vector3(-62, -52, 0), "Head": Vector3(7, 0, -4)},                                                             # "mark my words"
	{"ArmR": Vector3(-26, 0, -4), "ForeR": Vector3(-104, 58, 0), "ArmL": Vector3(4, 0, 10), "ForeL": Vector3(-24, 0, 0), "Head": Vector3(10, 0, 5)},                                                              # hand to heart
	{"ArmR": Vector3(4, 0, -10), "ForeR": Vector3(-24, 0, 0), "ArmL": Vector3(-52, 0, 40), "ForeL": Vector3(-28, 0, 0), "HandL": Vector3(0, 60, 0), "Head": Vector3(-3, 22, -5), "Chest": Vector3(0, 10, 0)},       # a sweep toward the guardian
	{"ArmR": Vector3(-20, 0, -22), "ForeR": Vector3(-84, -22, 0), "HandR": Vector3(0, -80, 0), "ArmL": Vector3(-20, 0, 22), "ForeL": Vector3(-84, 22, 0), "HandL": Vector3(0, 80, 0), "Head": Vector3(0, 0, 8)},      # shrug
]
const WAVE := {"ArmR": Vector3(-12, 0, -122), "ForeR": Vector3(0, 0, -30), "HandR": Vector3(0, -80, 0), "Head": Vector3(0, 0, 5)}

var tint := Color("b6ff8a")      # of his magic; set it before he is added
var look := LOOK                 # who he is; set it before he is added
var size := Vector3.ONE * SIZE
var acting := {}                  # for the opening film: {pose, smile, brow, worry, speaking}, and he stands still
var watch := Vector3.INF          # what he turns to face, usually you
var _step := 0.0
var _walking := 0.0               # how much of him is walking, 0..1
var _talk := 0.0                  # seconds of talk left
var _gesture := 0
var _gesture_in := 0.0
var _wave := 0.0
var _met := false
var _spell := -1.0                # how far through the calling, 0..1, or -1
var _spell_at := Vector3.ZERO
var _spell_quiet := 0.0
var _stroll := Vector3.ZERO       # offset from where he was put
var _stroll_to := Vector3.ZERO
var _stroll_in := 8.0
var _placed := Vector3.INF
var _way: Array = []              # corners still to pass on a walk, the last where it ends
var _body := Figure.new()
var _orbs: Array = []
var _motes: Array = []
var _stream := CPUParticles3D.new()
var _circle := Node3D.new()
var _light := OmniLight3D.new()

func _ready() -> void:
	_body.build(look, "wizard%d" % hash(str(look)))
	_body.scale = size
	_body.gait = {"sway": 0.9, "bounce": 0.9, "lean": 3.0, "swing": 0.8, "toes": 9.0, "wide": 0.0, "cycle": 1.2}
	add_child(_body)
	_build_light()

func _build_light() -> void:
	var green := StandardMaterial3D.new()
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green.albedo_color = tint
	var veil := StandardMaterial3D.new()
	veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	veil.albedo_color = Color(tint.r * 0.35, tint.g * 0.9, tint.b * 0.37, 0.35) if tint == Color("b6ff8a") else Color(tint, 0.35)
	var ball := func(r: float, mat: Material) -> MeshInstance3D:
		var mesh := SphereMesh.new()
		mesh.radius = r
		mesh.height = r * 2.0
		mesh.radial_segments = 14
		mesh.rings = 7
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return node
	for i in 2:
		var orb := Node3D.new()
		orb.add_child(ball.call(0.09, green))
		orb.add_child(ball.call(0.2, veil))
		orb.visible = false
		add_child(orb)
		_orbs.append(orb)
	var speck := SphereMesh.new()
	speck.radius = 0.035
	speck.height = 0.07
	speck.radial_segments = 6
	speck.rings = 3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.2))
	fade.add_point(Vector2(0.2, 1))
	fade.add_point(Vector2(1, 0))
	for p: CPUParticles3D in [_stream, CPUParticles3D.new()]:
		p.mesh = speck
		p.material_override = green
		p.scale_amount_curve = fade
		p.local_coords = false
		p.emitting = false
		p.gravity = Vector3.ZERO
		add_child(p)
		_motes.append(p)
	_stream.amount = 160
	_stream.lifetime = 1.1
	_stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_stream.emission_sphere_radius = 0.35
	_stream.spread = 5.0
	_stream.scale_amount_min = 1.0
	_stream.scale_amount_max = 3.0
	var rising: CPUParticles3D = _motes[1]     # lifted off the ground around him
	rising.amount = 60
	rising.lifetime = 1.8
	rising.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	rising.emission_ring_axis = Vector3.UP
	rising.emission_ring_radius = 1.7
	rising.emission_ring_inner_radius = 1.2
	rising.emission_ring_height = 0.1
	rising.direction = Vector3.UP
	rising.spread = 6.0
	rising.initial_velocity_min = 0.8
	rising.initial_velocity_max = 2.2
	rising.tangential_accel_min = 1.0
	rising.tangential_accel_max = 2.5
	for ring: Array in [[1.55, 1.62], [1.2, 1.24]]:
		var mesh := TorusMesh.new()
		mesh.inner_radius = ring[0]
		mesh.outer_radius = ring[1]
		mesh.rings = 48
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = green
		node.scale.y = 0.3
		_circle.add_child(node)
	for n in 8:                                # marks between the two rings
		var mark := MeshInstance3D.new()
		var mesh: PrimitiveMesh = PrismMesh.new() if n % 2 else BoxMesh.new()
		mesh.set("size", Vector3(0.16, 0.16, 0.02))
		mark.mesh = mesh
		mark.material_override = green
		mark.position = Vector3(cos(n * TAU / 8.0), 0, sin(n * TAU / 8.0)) * 1.4
		mark.rotation = Vector3(-PI / 2.0, -n * TAU / 8.0, 0)
		_circle.add_child(mark)
	_circle.visible = false
	add_child(_circle)
	_light.light_color = Color("8dff5a") if tint == Color("b6ff8a") else tint
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.position = Vector3(0, 2.4, 0.8)
	add_child(_light)

# ---------- what he is asked to do ----------

func talk(seconds: float) -> void:
	_talk = maxf(_talk, seconds)
	_gesture_in = 0.0
	_wave = 0.0

## Call this every frame while a guardian moves: `f` is how far along it is.
func evoke(f: float, target: Vector3) -> void:
	_spell = f
	_spell_at = target
	_spell_quiet = 0.0

## Walks to a place, round whatever stands between.
func go_to(where: Vector3) -> void:
	if going_to().distance_to(where) < 0.5:
		return
	position += _stroll                          # from where he really stands
	_body.position = Vector3.ZERO
	_stroll = Vector3.ZERO
	_stroll_to = Vector3.ZERO
	_placed = position
	_way = Path.find(get_world_3d(), position, where)

func going_to() -> Vector3:
	return position if _way.is_empty() else _way[-1]

func busy() -> bool:
	return _spell >= 0.0 or _talk > 0.0 or not acting.is_empty()

func hand_at(i: int) -> Vector3:
	return _body.at("HandL" if i == 0 else "HandR")

# ---------- moving him ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if position != _placed:          # someone put him somewhere new
		_placed = position
		_stroll = Vector3.ZERO
		_stroll_to = Vector3.ZERO
		_way.clear()
	_spell_quiet += delta
	if _spell_quiet > 0.2:
		_spell = -1.0
	var near := watch != Vector3.INF and global_position.distance_to(watch) < 7.0
	if near and not _met and not busy():
		_wave = 1.8
	if watch != Vector3.INF:
		_met = near or (_met and global_position.distance_to(watch) < 12.0)
	if _way.is_empty():
		_wander(delta, near)
	else:
		_walk(delta)
	_face(delta, near)
	_talk = maxf(_talk - delta, 0.0)
	_wave = maxf(_wave - delta, 0.0)
	_pose(delta)
	_shine(delta)

## Left alone he paces a little. He always stays within reach of his spot.
func _wander(delta: float, near: bool) -> void:
	if not acting.is_empty():
		_stroll = Vector3.ZERO       # in the film he is exactly where he was put
		_stroll_to = Vector3.ZERO
	_stroll_in -= delta
	if near or busy():
		_stroll_to = _stroll         # he stops to attend to you
		_stroll_in = 5.0
	elif _stroll_in <= 0.0:
		_stroll_in = randf_range(7.0, 13.0)
		var angle := randf() * TAU
		_stroll_to = Vector3(cos(angle), 0, sin(angle)) * randf_range(0.6, 1.8)
	var step := _stroll_to - _stroll
	var moving := step.length() > 0.05
	_walking = move_toward(_walking, 1.0 if moving else 0.0, delta * 4.0)
	if moving:
		var gone := step.limit_length(1.05 * delta * maxf(_walking, 0.3))
		_stroll += gone
		_step += gone.length() * 4.4
	_body.position = _stroll

## On an errand. He finishes what he is saying first, and stops for whoever
## walks right up to him.
func _walk(delta: float) -> void:
	var stop := busy() or (watch != Vector3.INF and global_position.distance_to(watch) < 3.2)
	_walking = move_toward(_walking, 0.0 if stop else 1.0, delta * 3.0)
	if _walking <= 0.0 or stop:
		return
	var left := (BRISK if _seen() else UNSEEN) * _walking * delta
	_step += minf(left, BRISK * delta) * 3.0
	while left > 0.0 and not _way.is_empty():
		var gap: Vector3 = _way[0] - position
		if gap.length() <= left:
			position = _way.pop_front()
			left -= gap.length()
		else:
			position += gap.normalized() * left
			left = 0.0
	_placed = position

func _seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera == null or (camera.global_position.distance_to(global_position) < 90.0 and camera.is_position_in_frustum(global_position + Vector3.UP))

func _face(delta: float, near: bool) -> void:
	var to := Vector3.ZERO
	if _spell >= 0.0:
		to = _spell_at - global_position
	elif _walking > 0.2 and not _way.is_empty():
		to = _way[0] - position
	elif _walking > 0.2 and _stroll_to.distance_to(_stroll) > 0.05:
		to = _stroll_to - _stroll
	elif near or _talk > 0.0 or not acting.is_empty():
		to = watch - global_position - _stroll
	to.y = 0.0
	if to.length() > 0.05:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))

func _pose(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var want := _body.want
	_body.rest(delta)
	_body.speaking = 0.0
	var quick := 7.0
	if _walking > 0.0:
		_body.walk(_step, _walking, (TAU / 4.4 if _way.is_empty() else TAU / 3.0) / size.y)
	if _spell >= 0.0:
		quick = 9.0
		_pose_spell(t)
	elif not acting.is_empty():
		_body.add(acting.get("pose", {}))
		_body.smile = acting.get("smile", 0.0)
		_body.brow = acting.get("brow", 0.0)
		_body.worry = acting.get("worry", 0.0)
		_body.speaking = acting.get("speaking", 0.0)
		_body.tired = acting.get("tired", 0.0)
	elif _talk > 0.0:
		_gesture_in -= delta
		if _gesture_in <= 0.0:
			_gesture = (_gesture + 1 + randi() % (GESTURES.size() - 1)) % GESTURES.size()
			_gesture_in = randf_range(1.1, 1.9)
		for bone: String in GESTURES[_gesture]:
			if not bone in ["Head", "Chest"]:
				want[bone] = Vector3.ZERO
		_body.add(GESTURES[_gesture])
		# the beat of his speech runs through head, shoulders and hands
		var beat := sin(t * 9.0) * 0.6 + sin(t * 14.3 + 1.0) * 0.4
		want.Head += Vector3(beat * 3.4, sin(t * 2.3) * 4.0, 0)
		want.Chest.x += 2.0 + beat * 0.9
		want.ForeR.x += beat * 6.0
		want.ForeL.x += sin(t * 9.0 + 0.9) * 5.0
		want.Beard.x += absf(beat) * 6.0
		_body.speaking = 1.0
		_body.smile = 0.3 if look.get("model", "") == "good_wizard" else -0.4
		_body.brow = 0.35 + beat * 0.45
		_body.worry = 0.4 * sin(t * 0.8)
	elif _wave > 0.0:
		for bone: String in WAVE:
			want[bone] = WAVE[bone]
		want.ForeR.z -= sin(t * 11.0) * 22.0
		_body.smile = 1.0
		_body.brow = 0.6
	elif _walking < 0.1:                        # one hand strokes the beard now and then
		var f := smoothstep(0.55, 0.8, sin(t * 0.37))
		_body.add({"ArmR": Vector3(-34, 0, 4), "ForeR": Vector3(-88 + sin(t * 2.4) * 9.0, 40, 0), "ArmL": Vector3(-14, 0, -12), "ForeL": Vector3(-60, -56, 0)}, f)
	if _spell < 0.0 and watch != Vector3.INF and (_met or _talk > 0.0) and _walking < 0.5 and acting.is_empty():
		_body.look(watch + Vector3(0, 1.6, 0), 0.8)
	_body.settle(delta, quick)

## Gather it in at the heart, throw it up to the sky, hold it shaking while the
## stone moves, then lay it gently down.
func _pose_spell(t: float) -> void:
	var f := _spell
	var gather := 1.0 - smoothstep(0.13, 0.24, f)
	var raise := smoothstep(0.13, 0.27, f) * (1.0 - smoothstep(0.78, 0.9, f))
	var lay := smoothstep(0.78, 0.9, f)
	var shake := sin(t * 31.0) * 1.4 * raise
	var want := _body.want
	for side: float in [1.0, -1.0]:
		var n := "L" if side > 0.0 else "R"
		want["Arm" + n] = Vector3(-34, 0, 14 * side) * gather + Vector3(-34 + sin(t * 2.4 + side) * 5.0 + shake, 0, 122 * side) * raise + Vector3(-62, 0, 8 * side) * lay
		want["Fore" + n] = Vector3(-88, -40 * side, 0) * gather + Vector3(-14 + shake, 0, 12 * side + sin(t * 2.4) * 7.0) * raise + Vector3(-20, 0, 0) * lay
		want["Hand" + n] = Vector3(0, 70 * side, 0) * raise + Vector3(-20, -70 * side, 0) * lay
	want.Spine += Vector3(8.0 * gather - 4.0 * raise + 8.0 * lay, 0, 0)
	want.Chest += Vector3(8.0 * gather - 8.0 * raise + 6.0 * lay, sin(t * 1.2) * 5.0 * raise, 0)
	want.Head += Vector3(16.0 * gather - 14.0 * raise + 12.0 * lay, 0, 0)
	want.Hips.y += sin(t * 1.2) * 4.0 * raise
	want.Beard.x += 10.0 * raise + sin(t * 7.0) * 5.0 * raise
	want.Hat.x += sin(t * 5.0) * 8.0 * raise
	_body.speaking = 0.8 * raise
	_body.brow = 0.9 * raise - 0.5 * gather
	_body.worry = -0.7 * gather
	_body.smile = lay

func _shine(delta: float) -> void:
	var on := _spell >= 0.0
	var t := Time.get_ticks_msec() * 0.001
	var strength := smoothstep(0.03, 0.2, _spell) * (1.0 - smoothstep(0.84, 0.97, _spell)) if on else 0.0
	for i in 2:
		var orb: Node3D = _orbs[i]
		orb.visible = strength > 0.01
		orb.global_position = hand_at(i) + Vector3(0, 0.12, 0) + _body.global_basis.z.normalized() * 0.06
		orb.scale = Vector3.ONE * maxf(strength * (1.0 + sin(t * 17.0 + i * 2.0) * 0.15), 0.01)
	_light.light_energy = strength * (1.5 + sin(t * 13.0) * 0.4)
	_circle.visible = strength > 0.01
	_circle.position = _stroll + Vector3(0, 0.12, 0)
	_circle.scale = Vector3.ONE * maxf(strength, 0.01)
	_circle.rotation.y += delta * (0.6 + strength * 1.4)
	_motes[1].emitting = strength > 0.3
	_motes[1].position = _stroll
	var calling := on and _spell > 0.22 and _spell < 0.8
	_stream.emitting = calling
	if calling:
		var from := (hand_at(0) + hand_at(1)) * 0.5
		_stream.global_position = from
		var way := _spell_at - from
		_stream.global_basis = Basis.IDENTITY
		_stream.direction = way.normalized()
		var speed := way.length() / _stream.lifetime
		_stream.initial_velocity_min = speed * 0.8
		_stream.initial_velocity_max = speed
