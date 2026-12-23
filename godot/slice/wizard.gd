extends Node3D
## The town wizard: the rigged Meshy figure, moved from code. He breathes and
## strolls when left alone, turns to you and talks with his hands, and calls on
## the guardian with raised arms and green light while a limb is moving.
## The model faces +z.

const Rig := preload("res://slice/rig.gd")

const SIZE := 1.25
## Meshy built him with his head thrown back. This brings his face level again.
const LEVEL := 21.0
const GESTURES := [
	{"RightArm": [-28, 0, 24], "RightForeArm": [-62, 30, 0], "RightHand": [0, -30, 0], "LeftArm": [-28, 0, -24], "LeftForeArm": [-62, -30, 0], "LeftHand": [0, 30, 0], "nod": 4, "tilt": 3},       # "well now": both palms offered
	{"RightArm": [-48, 0, 18], "RightForeArm": [-88, 10, 0], "RightHand": [-10, 0, 0], "LeftArm": [4, 0, -34], "LeftForeArm": [-22, 0, 0], "nod": 8, "tilt": -4, "point": "Right"},                     # "mark my words"
	{"RightArm": [-24, 0, 14], "RightForeArm": [-100, 62, 0], "LeftArm": [4, 0, -34], "LeftForeArm": [-26, 0, 0], "nod": 11, "tilt": 5},                                                         # hand to heart
	{"RightArm": [2, 0, 34], "RightForeArm": [-24, 0, 0], "LeftArm": [-52, 0, -8], "LeftForeArm": [-46, -26, 0], "LeftHand": [0, 40, 0], "nod": -2, "tilt": -6, "turn": 14},                     # a sweep toward the guardian
	{"RightArm": [-34, 0, 2], "RightForeArm": [-78, 14, 0], "LeftArm": [-34, 0, -2], "LeftForeArm": [-78, -14, 0], "nod": 2, "tilt": 0},                                                       # shrug, elbows in
]
const REST := {"RightArm": [2, 0, 34], "RightForeArm": [-20, 0, 0], "LeftArm": [2, 0, -34], "LeftForeArm": [-20, 0, 0]}
const WAVE := {"RightArm": [-30, 0, -62], "RightForeArm": [-70, 0, -30], "LeftArm": [2, 0, -34], "LeftForeArm": [-20, 0, 0]}
const DRIVEN := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand"]

var tint := Color("b6ff8a")      # of his magic; set it before he is added
var watch := Vector3.INF          # what he turns to face, usually you
var _rig: Rig
var _walk: Animation
var _walk_tracks: Array = []      # [track, bone]
var _walk_time := 0.0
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
var _body: Node3D
var _orbs: Array = []
var _motes: Array = []
var _stream := CPUParticles3D.new()
var _circle := Node3D.new()
var _light := OmniLight3D.new()

func _ready() -> void:
	_body = load("res://assets/wizard/wizard.glb").instantiate()
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	_rig = Rig.new(_body)
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 2.0
	var player: AnimationPlayer = _body.find_children("*", "AnimationPlayer", true, false)[0]
	_walk = player.get_animation(player.get_animation_list()[0])
	for t in _walk.get_track_count():
		if _walk.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			var b := _rig.skeleton.find_bone(_walk.track_get_path(t).get_concatenated_subnames())
			if b >= 0:
				_walk_tracks.append([t, b])
	player.active = false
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

## The other wizard, the wicked one: the same robes gone to soot and ember.
func shadow() -> void:
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color("1a0f1f")
	soot.roughness = 0.9
	soot.rim_enabled = true
	soot.rim = 1.0
	soot.emission_enabled = true
	soot.emission = Color("2a0414")
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = soot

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

func busy() -> bool:
	return _spell >= 0.0 or _talk > 0.0

func hand_at(i: int) -> Vector3:
	var name_ := "LeftHandMiddle1" if i == 0 else "RightHandMiddle1"
	return _rig.skeleton.global_transform * _rig.skeleton.get_bone_global_pose(_rig.ids[name_]).origin

# ---------- moving him ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if position != _placed:          # someone put him somewhere new
		_placed = position
		_stroll = Vector3.ZERO
		_stroll_to = Vector3.ZERO
	_spell_quiet += delta
	if _spell_quiet > 0.2:
		_spell = -1.0
	var near := watch != Vector3.INF and global_position.distance_to(watch) < 7.0
	if near and not _met and not busy():
		_wave = 1.8
	if watch != Vector3.INF:
		_met = near or (_met and global_position.distance_to(watch) < 12.0)
	_wander(delta, near)
	_face(delta, near)
	_talk = maxf(_talk - delta, 0.0)
	_wave = maxf(_wave - delta, 0.0)
	_pose(delta)
	_shine(delta)

## Left alone he paces a little. He always stays within reach of his spot.
func _wander(delta: float, near: bool) -> void:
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
		_stroll += step.limit_length(1.05 * delta * maxf(_walking, 0.3))
	_body.position = _stroll

func _face(delta: float, near: bool) -> void:
	var to := Vector3.ZERO
	if _spell >= 0.0:
		to = _spell_at - global_position
	elif _walking > 0.2 and _stroll_to.distance_to(_stroll) > 0.05:
		to = _stroll_to - _stroll
	elif near or _talk > 0.0:
		to = watch - global_position - _stroll
	to.y = 0.0
	if to.length() > 0.05:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))

func _pose(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var want := {}
	for bone in DRIVEN:
		want[bone] = Vector3.ZERO
	var breath := sin(t * 1.5)
	want.Spine1 += Vector3(breath * 1.0, 0, 0)
	want.Spine2 += Vector3(-breath * 1.6, 0, 0)
	want.LeftShoulder.z += breath * 1.4
	want.RightShoulder.z -= breath * 1.4
	want.Hips.z += sin(t * 0.6) * 1.6
	want.Spine.z -= sin(t * 0.6) * 1.6
	want.Head += Vector3(sin(t * 0.43) * 2.0, sin(t * 0.31) * 6.0, sin(t * 0.37) * 1.5)
	var quick := 5.0
	var curl := [0.3, 0.3]
	var point := ""
	if _spell >= 0.0:
		quick = 7.0
		_pose_spell(want, curl, t)
	elif _talk > 0.0:
		_gesture_in -= delta
		if _gesture_in <= 0.0:
			_gesture = (_gesture + 1 + randi() % (GESTURES.size() - 1)) % GESTURES.size()
			_gesture_in = randf_range(0.9, 1.6)
		var g: Dictionary = GESTURES[_gesture]
		_add(want, g)
		# the beat of his speech runs through head, shoulders and hands
		var beat := sin(t * 9.0) * 0.6 + sin(t * 14.3 + 1.0) * 0.4
		want.Head += Vector3(g.nod + beat * 3.6, g.get("turn", 0) + sin(t * 2.3) * 5.0, g.tilt)
		want.Spine2 += Vector3(2.0 + beat * 0.9, g.get("turn", 0) * 0.5, 0)
		want.RightForeArm.x += beat * 6.0
		want.LeftForeArm.x += sin(t * 9.0 + 0.9) * 5.0
		curl = [0.12, 0.12]
		point = g.get("point", "")
	elif _wave > 0.0:
		_add(want, WAVE)
		want.RightForeArm.z += sin(t * 11.0) * 20.0
		want.Head.z += 5.0
		curl = [0.3, 0.02]
	else:
		_add(want, REST)
		want.LeftArm.x += sin(t * 0.8) * 1.5
		want.RightArm.x -= sin(t * 0.8) * 1.5
	want.Neck.x += LEVEL * 0.4
	want.Head.x += LEVEL * 0.6
	var held := {}
	for bone: String in DRIVEN:
		var v: Vector3 = want[bone]
		# hands trail a little behind the arms that carry them
		_rig.ease_turn(bone, Rig.degrees(v.x, v.y, v.z), quick * (0.7 if bone.ends_with("Hand") else 1.0), delta)
	for i in 2:
		_rig.curl("Left" if i == 0 else "Right", curl[i], 0.25)
	if point != "":
		_rig.curl(point, 0.85)
		_rig.set_turn(point + "HandIndex1", Quaternion.IDENTITY)
		_rig.set_turn(point + "HandIndex2", Quaternion.IDENTITY)
	var skeleton := _rig.skeleton
	if _walking > 0.0:
		_walk_time = fmod(_walk_time + delta * 0.95, _walk.length)
	for pair: Array in _walk_tracks:
		var b: int = pair[1]
		var stand := skeleton.get_bone_pose_rotation(b)
		if not _rig._now.has(b):
			stand = skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
		if _walking <= 0.0:
			if not _rig._now.has(b):
				skeleton.set_bone_pose_rotation(b, stand)
			continue
		var step := _walk.rotation_track_interpolate(pair[0], _walk_time)
		for level: Array in [["Neck", 0.4], ["Head", 0.6]]:   # his walk throws the head back too
			if b == _rig.ids[level[0]]:
				var above := skeleton.get_bone_global_rest(skeleton.get_bone_parent(b)).basis.get_rotation_quaternion()
				step = above.inverse() * Rig.degrees(LEVEL * level[1]) * above * step
		skeleton.set_bone_pose_rotation(b, stand.slerp(step, _walking))

func _add(want: Dictionary, pose: Dictionary) -> void:
	for bone: String in pose:
		if want.has(bone):
			want[bone] += Vector3(pose[bone][0], pose[bone][1], pose[bone][2])

## Gather it in at the heart, throw it up to the sky, hold it shaking while the
## stone moves, then lay it gently down.
func _pose_spell(want: Dictionary, curl: Array, t: float) -> void:
	var f := _spell
	var gather := 1.0 - smoothstep(0.13, 0.24, f)
	var raise := smoothstep(0.13, 0.27, f) * (1.0 - smoothstep(0.78, 0.9, f))
	var lay := smoothstep(0.78, 0.9, f)
	var shake := sin(t * 31.0) * 1.6 * raise
	for side: float in [1.0, -1.0]:
		var name_ := "Left" if side > 0.0 else "Right"
		var arm := Vector3(-34, 0, -20 * side) * gather
		arm += Vector3(-40 + sin(t * 2.4 + side) * 5.0 + shake, 0, 62 * side) * raise
		arm += Vector3(-44, 0, -4 * side) * lay
		var fore := Vector3(-92, -46 * side, 0) * gather + Vector3(-22 + shake, 0, 18 * side + sin(t * 2.4) * 7.0) * raise + Vector3(-24, 0, 0) * lay
		want[name_ + "Arm"] += arm
		want[name_ + "ForeArm"] += fore
		want[name_ + "Hand"] += Vector3(-25 * raise + 30 * lay, 0, 0)
	want.Spine += Vector3(12.0 * gather - 6.0 * raise + 9.0 * lay, 0, 0)
	want.Spine2 += Vector3(10.0 * gather - 9.0 * raise + 6.0 * lay, sin(t * 1.2) * 5.0 * raise, 0)
	# his head may look up at the guardian, but not back over his shoulder
	want.Head += Vector3(20.0 * gather - 8.0 * raise + 14.0 * lay, 0, 0)
	want.Hips += Vector3(0, sin(t * 1.2) * 4.0 * raise, 0)
	curl[0] = 0.45 * gather + 0.04 * raise + 0.1 * lay
	curl[1] = curl[0]

func _shine(delta: float) -> void:
	var on := _spell >= 0.0
	var t := Time.get_ticks_msec() * 0.001
	var strength := smoothstep(0.03, 0.2, _spell) * (1.0 - smoothstep(0.84, 0.97, _spell)) if on else 0.0
	for i in 2:
		var orb: Node3D = _orbs[i]
		orb.visible = strength > 0.01
		orb.global_position = hand_at(i) + _body.global_basis.z.normalized() * 0.12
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
