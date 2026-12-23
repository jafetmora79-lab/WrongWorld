extends Node3D
## Bodkin, the hunchback who keeps the workshop. He was handsome once. Every bit
## of magic you pay him goes into the big jar on his bench: when it is full he
## means to be beautiful again. (That spell is still to come: `share` reaches 1.)

const Figure := preload("res://slice/figure.gd")
const Kit := preload("res://slice/kit.gd")
const LOOK := {"skin": Color("cfa98a"), "hair": Color("9a9286"), "style": "wisps", "beard": "stubble", "dress": "tunic", "top": Color("6b5a78"), "sleeve": Color("6b5a78"), "low": Color("4c4238"), "trim": Color("c79b4a"), "vest": Color("7a5232"),
	"old": true, "nose": 2.3, "girth": 1.1, "eyes": Color("6d9a4f"), "smile": 1.7, "frown": -0.6, "hat": "cap", "hat_colour": Color("7a4a34"), "hump": 1.0, "collar": false, "wart": true, "extra": ["pouch", "scarf", "patches"]}
const SPOT := Vector3(-0.25, 0.20, -0.95)
const JAR := Vector3(-0.98, 1.0, 0.02)
const FIRST := "\"Don't stare. I was handsome once! Bring me magic, and I will be again.\""
const HELLO := ["\"Ah, my favourite customer. You smell of moss.\"", "\"Magic for tools, tools for moss. Fair, no?\"", "\"They wrote songs about my chin, you know.\"", "\"Come in, come in. Mind the mirror, it is shy.\"",
	"\"My back? It is only my better half, resting.\"", "\"One day you will not know me. You will gasp!\""]
const THANKS := [["\"Good hands deserve good tools.\"", "\"Mind the edge. I made that one angry.\"", "\"She bites moss, not fingers. Mostly.\""], ["\"Quick feet! I had those. Ladies fainted.\"", "\"Climb well. He is a long way up.\""],
	["\"Big sack, big heart. Mine is only a big back.\"", "\"Fill it up and bring it all to me.\""], ["\"Be kind to them. They laugh at my nose.\"", "\"Little helpers. They like honey.\""]]
const NEAR_FULL := "\"Look at that jar. Nearly. Nearly!\""
const FULL := "\"It is full. It is FULL! Soon, my friend. Very soon.\""

var game: Node
var share := 0.0                  # how full the jar is, 0..1
var said := ""
var _body := Figure.new()
var _time := 0.0
var _task := 0                    # 0 rub a bottle, 1 look in the hand mirror, 2 wait on you, 3 potter along the bench
var _task_in := 5.0
var _talk := 0.0
var _joy := 0.0
var _wave := 0.0
var _met := false
var _welcomed := false
var _step := 0.0
var _place := SPOT
var _goal := SPOT
var _magic := MeshInstance3D.new()
var _glow := OmniLight3D.new()
var _motes := CPUParticles3D.new()
var _bottle := MeshInstance3D.new()
var _mirror := MeshInstance3D.new()
var _cat := Node3D.new()
var _level := 0.0

func _ready() -> void:
	_body.build(LOOK, "keeper")
	add_child(_body)
	_body.position = SPOT
	_body.scale = Vector3.ONE * 1.12
	var kit := Kit.new(1)
	kit.turned([Vector2(0.035, -0.10), Vector2(0.045, -0.02), Vector2(0.018, 0.05), Vector2(0.022, 0.10), Vector2(0, 0.10)], 10, Kit.put(Vector3(0.0, -0.05, 0.03), Vector3(PI * 0.5, 0, 0)), Color("4f86a0"))
	_bottle.mesh = kit.mesh(Kit.cloth())
	_body.grip("HandL").add_child(_bottle)
	kit = Kit.new(2)
	kit.base = Kit.put(Vector3(0, -0.06, 0.02), Vector3(PI * 0.5, 0, 0))
	kit.tube([Vector3(0, -0.08, 0), Vector3(0, 0.08, 0)], [0.012, 0.010], 8, Color("c8993f"))
	kit.ball(Vector3(0.075, 0.095, 0.012), Vector3(0, 0.17, 0), Color("c8993f"), 16)
	kit.ball(Vector3(0.062, 0.080, 0.013), Vector3(0, 0.17, 0.003), Color("b7d2d6"), 16)
	_mirror.mesh = kit.mesh(Kit.cloth())
	_body.grip("HandR").add_child(_mirror)
	_build_jar()
	_build_cat()

func _build_jar() -> void:
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("9dff6e")
	var kit := Kit.new(5)
	kit.turned([Vector2(0.17, 0.0), Vector2(0.19, 0.06), Vector2(0.19, 0.46), Vector2(0, 0.46)], 20, Transform3D(), Color.WHITE)
	_magic.mesh = kit.mesh(light)
	_magic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_magic)
	_magic.position = JAR + Vector3(0, 0.03, 0)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.95, 0.9, 0.22)
	glass.roughness = 0.08
	glass.rim_enabled = true
	kit = Kit.new(6)
	kit.turned([Vector2(0.19, 0.0), Vector2(0.215, 0.05), Vector2(0.215, 0.50), Vector2(0.15, 0.58), Vector2(0.15, 0.62)], 24, Transform3D(), Color.WHITE)
	var pane := MeshInstance3D.new()
	pane.mesh = kit.mesh(glass)
	pane.position = JAR
	add_child(pane)
	kit = Kit.new(7)
	kit.ball(Vector3(0.155, 0.05, 0.155), Vector3(0, 0.635, 0), Color("a8794a"), 14)
	kit.loft([[0.0, 0.20, 0.20, 0], [0.015, 0.225, 0.225, 0], [0.045, 0.225, 0.225, 0], [0.05, 0.21, 0.21, 0]], 20, Color("c8993f"))
	var trim := MeshInstance3D.new()
	trim.mesh = kit.mesh(Kit.cloth())
	trim.position = JAR
	add_child(trim)
	var candle := OmniLight3D.new()              # so you can see his face
	candle.position = Vector3(0.15, 1.75, 0.35)
	candle.light_color = Color("ffcf94")
	candle.light_energy = 1.7
	candle.omni_range = 2.8
	add_child(candle)
	_glow.position = JAR + Vector3(0, 0.4, 0.3)
	_glow.light_color = Color("8dff5a")
	_glow.omni_range = 2.6
	add_child(_glow)
	var speck := SphereMesh.new()
	speck.radius = 0.02
	speck.height = 0.04
	speck.radial_segments = 6
	speck.rings = 3
	_motes.mesh = speck
	_motes.material_override = light
	_motes.emitting = false
	_motes.one_shot = true
	_motes.amount = 50
	_motes.lifetime = 0.9
	_motes.explosiveness = 0.5
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 0.2
	_motes.gravity = Vector3.ZERO
	_motes.spread = 8.0
	add_child(_motes)

## She sleeps on the end of the bench. Nothing wakes her either.
func _build_cat() -> void:
	var fur := Color("c98a4a")
	var kit := Kit.new(8)
	kit.ball(Vector3(0.17, 0.095, 0.13), Vector3(0, 0.085, 0), fur, 16)
	kit.ball(Vector3(0.075, 0.066, 0.068), Vector3(0.12, 0.075, 0.095), fur, 12)
	kit.ball(Vector3(0.030, 0.022, 0.024), Vector3(0.145, 0.058, 0.152), Color("eadcc6"), 8)
	for x in [-1.0, 1.0]:
		kit.triangle(Vector3(0.12 + x * 0.058, 0.115, 0.10), Vector3(0.12 + x * 0.016, 0.135, 0.105), Vector3(0.12 + x * 0.046, 0.182, 0.09), fur.darkened(0.15))
		kit.triangle(Vector3(0.12 + x * 0.016, 0.135, 0.105), Vector3(0.12 + x * 0.058, 0.115, 0.10), Vector3(0.12 + x * 0.046, 0.182, 0.09), fur.darkened(0.15))
	for n in 3:
		kit.ball(Vector3(0.028, 0.016, 0.10), Vector3(-0.09 + n * 0.06, 0.168 - absf(n - 1.0) * 0.012, 0.0), fur.darkened(0.3), 8)
	kit.tube([Vector3(-0.15, 0.05, -0.02), Vector3(-0.17, 0.035, 0.08), Vector3(-0.08, 0.03, 0.155), Vector3(0.04, 0.03, 0.165)], [0.028, 0.027, 0.024, 0.012], 8, fur.darkened(0.12))
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.cloth())
	_cat.add_child(node)
	_cat.position = Vector3(1.12, 1.0, -0.22)
	_cat.rotation.y = 0.3
	add_child(_cat)

# ---------- what he is told ----------

func welcome() -> void:
	said = FIRST if not _welcomed and share <= 0.0 else FULL if share >= 1.0 else NEAR_FULL if share > 0.85 else HELLO[randi() % HELLO.size()]
	_welcomed = true
	_say(said, 3.5)

func sold(up: Dictionary) -> void:
	var lines: Array = THANKS[clampi(up.get("category", 0), 0, 3)]
	_say(lines[randi() % lines.size()], 2.6)
	_joy = 1.6
	var from := to_local(game.player.camera.global_position) + Vector3(0, -0.5, 0)
	var way := JAR + Vector3(0, 0.5, 0) - from
	_motes.position = from
	_motes.direction = way.normalized()
	_motes.initial_velocity_min = way.length() / _motes.lifetime * 0.85
	_motes.initial_velocity_max = way.length() / _motes.lifetime
	_motes.restart()

func fill(much: float, now := false) -> void:
	share = much
	if now:
		_level = much

func _say(text: String, seconds: float) -> void:
	said = text
	_talk = seconds
	if game.shop != null:
		game.shop.speak("Bodkin: " + text)

# ---------- moving him ----------

func _process(delta: float) -> void:
	if game.player == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 3600.0:
		return
	delta = minf(delta, 0.1)
	_time += delta
	_talk = maxf(_talk - delta, 0.0)
	_joy = maxf(_joy - delta, 0.0)
	_wave = maxf(_wave - delta, 0.0)
	_level = move_toward(_level, share, delta * 0.12)
	_magic.scale = Vector3(1, maxf(_level, 0.03), 1)
	_glow.light_energy = 0.25 + _level * 1.4 + _joy * 0.5 + sin(_time * 2.0) * 0.06
	_cat.scale = Vector3(1, 1.0 + sin(_time * 1.6) * 0.03, 1)
	var you: Vector3 = game.player.global_position - _body.global_position
	var near := you.length() < 6.5
	if near and not _met:
		_wave = 1.9
	_met = near or _met and you.length() < 11.0
	_choose(delta, near)
	_pose(delta, near)

func _choose(delta: float, near: bool) -> void:
	_task_in -= delta
	var attending: bool = _talk > 0.0 or game.shop.visible
	if attending:
		_task = 2
		_goal = SPOT
		_task_in = 3.0
	elif _task_in <= 0.0:
		_task = [0, 1, 3][randi() % 3] if _task != 3 else [0, 1][randi() % 2]
		_task_in = randf_range(6.0, 11.0)
		_goal = Vector3(randf_range(-0.75, 0.55), SPOT.y, SPOT.z) if _task == 3 else SPOT
	var step := _goal - _place
	var moving := step.length() > 0.03
	if moving:
		var gone := step.limit_length(0.55 * delta)
		_place += gone
		_step += gone.length() * 6.5
	var way := 0.55                              # half turned to the bench; out over it, to whoever comes
	if moving:
		way = atan2(step.x, step.z) * 0.8
	elif near or attending:
		var to := to_local(game.player.global_position) - _place
		way = clampf(atan2(to.x, to.z) + 0.5, -0.9, 1.1)      # side on, so his back shows
	elif _task == 1:
		way = 0.7
	_body.rotation.y = lerp_angle(_body.rotation.y, way, 1.0 - exp(-5.0 * delta))
	_body.position = _place

func _pose(delta: float, near: bool) -> void:
	var t := _time
	_body.rest(delta)
	var want := _body.want
	_body.speaking = 1.0 if _talk > 0.0 else 0.0
	var moving := _goal.distance_to(_place) > 0.03
	var up := Vector3(0, -0.045, 0)
	if moving:                                   # one leg does less than the other
		_body.walk(_step, 0.7)
		up.y -= maxf(sin(_step), 0.0) * 0.05
		want.Hips.z += sin(_step) * 6.0
	# the bend he always has: forward from the middle, head pushed up to look out
	_body.add({"Spine": Vector3(20, 0, 4), "Chest": Vector3(33, 0, 12), "Neck": Vector3(-12, 0, -9), "Head": Vector3(-34, 0, -3), "ThighR": Vector3(-20, 0, 0), "ShinR": Vector3(26, 0, 0), "FootR": Vector3(-6, 0, 0), "ThighL": Vector3(-24, 0, 0), "ShinL": Vector3(30, 0, 0), "FootL": Vector3(-6, 0, 0),
		"ArmR": Vector3(-40, 0, -8), "ArmL": Vector3(-40, 0, -8)})
	var rubbing := false
	var gazing := false
	if _joy > 0.0:                               # a hop and a clap
		up.y += absf(sin(t * 9.0)) * 0.05
		var clap := absf(sin(t * 13.0))
		want.ArmR = Vector3(-72, 0, -4)
		want.ForeR = Vector3(-62, 16 + clap * 22, 0)
		want.ArmL = Vector3(-72, 0, 4)
		want.ForeL = Vector3(-62, -16 - clap * 22, 0)
		want.Head.z += sin(t * 9.0) * 8.0
	elif _talk > 0.0:
		var beat := sin(t * 7.0) * 0.6 + sin(t * 11.7) * 0.4
		want.ArmR = Vector3(-62 + beat * 6.0, 0, -18)
		want.ForeR = Vector3(-52 + sin(t * 3.1) * 14.0, -6, 0)
		want.HandR = Vector3(0, -60 + sin(t * 2.7) * 25.0, 0)
		want.ArmL = Vector3(-52 + sin(t * 2.2) * 5.0, 0, 6)
		want.ForeL = Vector3(-66, -42, 0)
		want.Head += Vector3(beat * 4.0, 0, sin(t * 1.9) * 6.0)
	elif _wave > 0.0:
		want.ArmR = Vector3(-60, 0, -76)
		want.ForeR = Vector3(0, 0, -55 - sin(t * 11.0) * 24.0)
		want.HandR = Vector3(0, -80, 0)
	elif _task == 1 and not moving:              # the hand mirror. a tilt, a smile, a sigh
		gazing = true
		var sigh := smoothstep(0.3, 0.9, sin(t * 0.9))
		want.ArmR = Vector3(-66, 0, 2)
		want.ForeR = Vector3(-72, 26, 0)
		want.HandR = Vector3(56, -90, 0)
		want.ArmL = Vector3(-62, 0, 4)
		want.ForeL = Vector3(-104 + sin(t * 3.0) * 5.0, -26, 0)      # smooths down a hair
		want.Head += Vector3(12 + sigh * 6.0, -14 + sin(t * 1.3) * 12.0, sin(t * 0.8) * 9.0)
		want.Chest.x += sigh * 5.0
	elif not moving:                             # rubs a bottle bright
		rubbing = true
		want.ArmL = Vector3(-60, 0, 2)
		want.ForeL = Vector3(-52, -34, 0)
		want.ArmR = Vector3(-60 + sin(t * 8.0) * 4.0, 0, -2)
		want.ForeR = Vector3(-54 + cos(t * 8.0) * 6.0, 42 + sin(t * 8.0) * 7.0, 0)
		want.Head += Vector3(16, 6, 0)
	_bottle.visible = rubbing
	_mirror.visible = gazing
	if (near and not gazing and not rubbing) or _talk > 0.0 or _wave > 0.0:
		want.Head.y = 0.0
		_body.look(game.player.camera.global_position, 0.7)
	_body.lift(up)
	_body.settle(delta, 8.0)
