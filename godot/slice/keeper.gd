extends Node3D
## Bodkin, the hunchback who keeps the workshop. He was handsome once. Every bit
## of magic you pay him goes into the big jar on his bench: when it is full he
## means to be beautiful again, and then he is (slice/beauty.gd plays the spell).

const Figure := preload("res://slice/figure.gd")
const Kit := preload("res://slice/kit.gd")
const Spell := preload("res://slice/beauty.gd")
const Cat := preload("res://slice/cat.gd")
const LOOK := {"model": "bodkin", "skin": Color("cfa98a"), "hair": Color("9a9286"), "style": "wisps", "beard": "stubble", "dress": "tunic", "top": Color("6b5a78"), "sleeve": Color("6b5a78"), "low": Color("4c4238"), "trim": Color("c79b4a"), "vest": Color("7a5232"),
	"old": true, "nose": 2.3, "girth": 1.1, "eyes": Color("6d9a4f"), "smile": 1.7, "frown": -0.6, "hat": "cap", "hat_colour": Color("7a4a34"), "hump": 1.0, "collar": false, "wart": true, "extra": ["pouch", "scarf", "patches"]}
const FINE := {"model": "fine_bodkin", "skin": Color("cf9870"), "hair": Color("6e4020"), "style": "waves", "beard": "stubble", "dress": "coat", "top": Color("6a4a94"), "low": Color("2f2a3a"), "trim": Color("d2a64a"), "vest": Color("8a2f45"), "cape": Color("2f5f58"),
	"nose": 1.05, "girth": 0.97, "eyes": Color("4f9a4a"), "smile": 1.6, "frown": -0.05, "jaw": true, "collar": true, "extra": ["mole", "cravat", "cape"]}
## The bend he always had: forward from the middle, head pushed up to look out.
const STOOP := {"Spine": Vector3(20, 0, 4), "Chest": Vector3(33, 0, 12), "Neck": Vector3(-12, 0, -9), "Head": Vector3(-34, 0, -3), "ThighR": Vector3(-20, 0, 0), "ShinR": Vector3(26, 0, 0), "FootR": Vector3(-6, 0, 0), "ThighL": Vector3(-24, 0, 0), "ShinL": Vector3(30, 0, 0), "FootL": Vector3(-6, 0, 0),
	"ArmR": Vector3(-40, 0, -8), "ArmL": Vector3(-40, 0, -8)}
const SPOT := Vector3(-0.25, 0.20, -0.95)
const JAR := Vector3(-0.98, 1.0, 0.02)
const FIRST := "\"Don't stare. I was handsome once! Bring me magic, and I will be again.\""
const HELLO := ["\"Ah, my favourite customer. You smell of moss.\"", "\"Magic for tools, tools for moss. Fair, no?\"", "\"They wrote songs about my chin, you know.\"", "\"Come in, come in. Mind the mirror, it is shy.\"",
	"\"My back? It is only my better half, resting.\"", "\"One day you will not know me. You will gasp!\""]
const THANKS := [["\"Good hands deserve good tools.\"", "\"Mind the edge. I made that one angry.\"", "\"She bites moss, not fingers. Mostly.\""], ["\"Quick feet! I had those. Ladies fainted.\"", "\"Climb well. He is a long way up.\""],
	["\"Big sack, big heart. Mine is only a big back.\"", "\"Fill it up and bring it all to me.\""], ["\"Be kind to them. They laugh at my nose.\"", "\"Little helpers. They like honey.\""],
	["\"Carved it with my own thumbnail.\"", "\"Old signs for new work. They like you.\""]]
const FINE_HELLO := ["\"Yes, it is really me. Take your time.\"", "\"Good day! You may look. Everyone does.\"", "\"The mirror and I are speaking again.\"", "\"I miss the hump a little. It kept my back warm.\"", "\"The chin is back. There will be songs.\"",
	"\"You did this, you know. You and a great deal of moss.\"", "\"Button still sits with her back to me. She will come round.\""]
## Said as he brings something out, one list for each kind of ware.
const SHOWS := [["\"Feel the weight of that. Go on.\"", "\"Off the wall, just for you.\"", "\"Ooh, this one. This one bites.\""], ["\"One sip. It only burns a little.\"", "\"Brewed it myself. Mind the fumes.\"", "\"Drink it quickly. Do not smell it.\""],
	["\"I keep the good ones under here.\"", "\"Room in that for a whole hillside.\"", "\"Stitched it by candlelight, I did.\""], ["\"Shh. Don't tap the glass.\"", "\"They asked to come, you know. Nearly.\"", "\"Look at them go! Lovely.\""],
	["\"Give it here. Hold still, little tool.\"", "\"A small rune. A big difference.\"", "\"It will hum a bit. That is normal.\""]]
const BOOTS := ["\"Try them on. Mind where you put your feet.\"", "\"Made from slugs. Happy slugs.\"", "\"Best not wear them to bed. I did, once.\""]
const POOR := ["\"Ah. A little light in the purse, are we?\"", "\"Look all you like. Looking is free.\"", "\"More moss, my friend. More moss.\""]
const NEAR_FULL := "\"Look at that jar. Nearly. Nearly!\""
const FULL := "\"It is full. It is FULL! Soon, my friend. Very soon.\""

var game: Node
var share := 0.0                  # how full the jar is, 0..1
var said := ""
var beautiful := false
var acting := false                # the spell is moving him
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
var _jar := Node3D.new()
var _pose_now := ""
var _shine: Material
var _cracks := MeshInstance3D.new()
var _magic := MeshInstance3D.new()
var _glow := OmniLight3D.new()
var _motes := CPUParticles3D.new()
var _bottle := MeshInstance3D.new()
var _mirror := MeshInstance3D.new()
var _cat := Cat.new()
var _level := 0.0
# while you are at his counter (slice/counter.gd says what he does)
var visiting := false
var act := "wait"                 # wait, rack (takes it off the wall), under (from below the counter), set (puts a bottle down), rub
var act_time := 0.0
var ware := Vector3.ZERO          # where the thing is, in the world

func _ready() -> void:
	var kit := Kit.new(1)
	kit.turned([Vector2(0.035, -0.10), Vector2(0.045, -0.02), Vector2(0.018, 0.05), Vector2(0.022, 0.10), Vector2(0, 0.10)], 10, Kit.put(Vector3(0.0, -0.05, 0.03), Vector3(PI * 0.5, 0, 0)), Color("4f86a0"))
	_bottle.mesh = kit.mesh(Kit.cloth())
	kit = Kit.new(2)
	kit.base = Kit.put(Vector3(0, -0.06, 0.02), Vector3(PI * 0.5, 0, 0))
	kit.tube([Vector3(0, -0.08, 0), Vector3(0, 0.08, 0)], [0.012, 0.010], 8, Color("c8993f"))
	kit.ball(Vector3(0.075, 0.095, 0.012), Vector3(0, 0.17, 0), Color("c8993f"), 16)
	kit.ball(Vector3(0.062, 0.080, 0.013), Vector3(0, 0.17, 0.003), Color("b7d2d6"), 16)
	_mirror.mesh = kit.mesh(Kit.cloth())
	_dress()
	add_child(_jar)
	_build_jar()
	kit = Kit.new(8)                             # the tall mirror's cracks: the spell mends them too
	kit.base = Kit.put(Vector3(1.58, 0, -1.25), Vector3(-0.10, -0.95, 0))
	for crack in [[Vector3(-0.22, 1.12, 0.012), Vector3(-0.02, 0.92, 0.012)], [Vector3(-0.02, 0.92, 0.012), Vector3(0.10, 0.56, 0.012)], [Vector3(-0.02, 0.92, 0.012), Vector3(0.22, 1.05, 0.012)]]:
		kit.beam(crack[0], crack[1], 0.008, Color("40565c"))
	_cracks.mesh = kit.mesh(Kit.material(0.3))
	add_child(_cracks)
	_cracks.visible = not beautiful
	_cat.position = Vector3(1.02, 1.0, 0.02)
	_cat.rotation.y = 0.12
	_cat.scale = Vector3.ONE * 1.12
	add_child(_cat)

## Puts him in the body he has now, with his things in its hands.
func _dress() -> void:
	var old := _body
	for thing: Node3D in [_bottle, _mirror]:
		if thing.get_parent() != null:
			thing.get_parent().remove_child(thing)
	if old.get_parent() != null:
		remove_child(old)
	var turned := old.rotation
	old.queue_free()
	_body = Figure.new()
	_body.build(FINE if beautiful else LOOK, "bodkin" if beautiful else "keeper")
	add_child(_body)
	_body.position = _place
	_body.rotation = turned
	_body.scale = Vector3(1.03, 1.06, 1.03) if beautiful else Vector3.ONE * 1.12
	_body.body.material_overlay = _shine
	_body.grip("HandL").add_child(_bottle)
	_body.grip("HandR").add_child(_mirror)

## Handsome from now on (or, in the test build, not any more).
func become(fine := true) -> void:
	if beautiful == fine:
		return
	beautiful = fine
	_cracks.visible = not fine
	_dress()
	if fine:
		_level = 0.0                             # every drop went into it

func _build_jar() -> void:
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("9dff6e")
	var kit := Kit.new(5)
	kit.turned([Vector2(0.17, 0.0), Vector2(0.19, 0.06), Vector2(0.19, 0.46), Vector2(0, 0.46)], 20, Transform3D(), Color.WHITE)
	_magic.mesh = kit.mesh(light)
	_magic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jar.position = JAR
	_jar.add_child(_magic)
	_magic.position = Vector3(0, 0.03, 0)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.95, 0.9, 0.22)
	glass.roughness = 0.08
	glass.rim_enabled = true
	kit = Kit.new(6)
	kit.turned([Vector2(0.19, 0.0), Vector2(0.215, 0.05), Vector2(0.215, 0.50), Vector2(0.15, 0.58), Vector2(0.15, 0.62)], 24, Transform3D(), Color.WHITE)
	var pane := MeshInstance3D.new()
	pane.mesh = kit.mesh(glass)
	_jar.add_child(pane)
	kit = Kit.new(7)
	kit.ball(Vector3(0.155, 0.05, 0.155), Vector3(0, 0.635, 0), Color("a8794a"), 14)
	kit.loft([[0.0, 0.20, 0.20, 0], [0.015, 0.225, 0.225, 0], [0.045, 0.225, 0.225, 0], [0.05, 0.21, 0.21, 0]], 20, Color("c8993f"))
	var trim := MeshInstance3D.new()
	trim.mesh = kit.mesh(Kit.cloth())
	_jar.add_child(trim)
	var candle := OmniLight3D.new()              # so you can see his face
	candle.position = Vector3(0.15, 1.75, 0.35)
	candle.light_color = Color("ffcf94")
	candle.light_energy = 1.7
	candle.omni_range = 2.8
	add_child(candle)
	_glow.position = Vector3(0, 0.4, 0.3)
	_glow.light_color = Color("8dff5a")
	_glow.omni_range = 2.6
	_jar.add_child(_glow)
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

# ---------- what he is told ----------

func welcome() -> void:
	said = FINE_HELLO[randi() % FINE_HELLO.size()] if beautiful else FIRST if not _welcomed and share <= 0.0 else FULL if share >= 1.0 else NEAR_FULL if share > 0.85 else HELLO[randi() % HELLO.size()]
	_welcomed = true
	_say(said, 3.5)

func sold(up: Dictionary) -> void:
	var lines: Array = THANKS[clampi(up.get("group", up.get("category", 0)), 0, THANKS.size() - 1)]
	_say(lines[randi() % lines.size()], 2.6)
	_joy = 1.6
	var from := to_local(_eyes()) + Vector3(0, -0.5, 0)
	var way := JAR + Vector3(0, 0.5, 0) - from
	_motes.position = from
	_motes.direction = way.normalized()
	_motes.initial_velocity_min = way.length() / _motes.lifetime * 0.85
	_motes.initial_velocity_max = way.length() / _motes.lifetime
	_motes.restart()

## He is told to bring something out: "rack", "under" or "set".
func bring(how: String, group: int, poor: bool, boots := false) -> void:
	act = how
	act_time = 0.0
	_joy = 0.0
	var lines: Array = POOR if poor and randf() < 0.5 else BOOTS if boots else SHOWS[group]
	_say(lines[randi() % lines.size()], 2.4)

## You have brought him something of Osric's: he is delighted, and says so himself.
## Gives back how many seconds he goes on about it.
func thank(words: String) -> float:
	var long := maxf(6.2, 1.5 + words.length() * 0.055)
	_joy = 1.4
	_say(words, long)
	return long

## Where you are looking from.
func _eyes() -> Vector3:
	var camera := get_viewport().get_camera_3d() if visiting else null
	return camera.global_position if camera != null else game.player.camera.global_position

func fill(much: float, now := false) -> void:
	share = much
	if now:
		_level = much

func _say(text: String, seconds: float) -> void:
	said = text
	_talk = seconds
	if game.shop != null:
		game.shop.speak("Bodkin: " + text)

# ---------- the spell ----------

func begin_spell(shine: Material) -> void:
	acting = true
	_shine = shine
	_body.body.material_overlay = shine
	var ready := Figure.new()                    # made now, so nothing stops at the flash
	ready.build(FINE, "bodkin")
	ready.free()
	_joy = 0.0
	_talk = 0.0
	_wave = 0.0
	_bottle.visible = false
	_mirror.visible = false

func end_spell() -> void:
	acting = false
	_shine = null
	_body.body.material_overlay = null
	_jar.position = JAR
	_place = SPOT
	_goal = SPOT
	_body.position = SPOT
	_body.rotation = Vector3.ZERO
	_task = 1
	_task_in = 6.0

## One moment of it: he hugs the jar, calls, rises, turns, comes down new, bows.
func spell(t: float, delta: float, power: float) -> void:
	_time += delta
	var stage: Vector3 = Spell.STAGE
	var out := t >= Spell.CUTS[1]
	_jar.position = Spell.JAR_OUT if out else JAR
	_level = 1.0 - smoothstep(9.0, 17.4, t)
	_magic.scale = Vector3(1, maxf(_level, 0.03), 1)
	_glow.light_energy = 0.25 + _level * 1.6 + sin(_time * 3.0) * 0.1
	_cat.watch = _body.global_position + Vector3(0, 1.6, 0)
	if t > 22.0:                                 # too surprised to wash
		_cat._wash = 0.0
		_cat._wash_in = 9.0
	_cat.update(delta)
	var up := smoothstep(13.0, 17.2, t) * (1.0 - smoothstep(18.3, 19.4, t))
	var spin := smoothstep(14.0, Spell.FLASH, t)
	_place = stage + Vector3(0, up * 0.95, 0) if out else Vector3(-0.52, SPOT.y, -0.72)
	_body.position = _place
	_body.rotation.y = spin * spin * TAU * 2.0 if out else -0.1
	_body.rest(delta)
	var want := _body.want
	_body.speaking = 1.0 if Spell.speaking(t) else 0.0
	var bend := 1.0
	var by := Vector3(0, -0.045, 0)
	if t < Spell.CUTS[1]:                        # cheek to the glass
		want.ArmR = Vector3(-58, 0, 12)
		want.ForeR = Vector3(-40, 30, 0)
		want.ArmL = Vector3(-44, 0, 26)
		want.ForeL = Vector3(-34, -20, 0)
		want.Head += Vector3(14, -16 + sin(_time * 1.6) * 4.0, 14)
		want.Chest.z += 6.0
	elif t < Spell.FLASH:
		# hands creep up, fling out, and he hangs in the air with his head back
		var call_ := smoothstep(5.0, 7.0, t)
		var fling := smoothstep(8.8, 10.0, t)
		var shake := sin(_time * 13.0) * 2.5 * power
		bend = 1.0 - 0.75 * smoothstep(13.5, 17.6, t)
		want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-62, 0, -28), call_).lerp(Vector3(-30, 0, -112 + shake), fling)
		want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-66 + sin(_time * 2.6) * 10.0, 0, 0), call_).lerp(Vector3(-16, 0, -24), fling)
		want.HandR = Vector3(0, -40, 0) * call_
		want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-62, 0, 28), call_).lerp(Vector3(-30, 0, 112 - shake), fling)
		want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-66 + sin(_time * 2.6 + 1.2) * 10.0, 0, 0), call_).lerp(Vector3(-16, 0, 24), fling)
		want.HandL = Vector3(0, 40, 0) * call_
		want.Head.x -= 16.0 * fling
		var hang := smoothstep(13.0, 15.0, t)
		_body.add({"ThighR": Vector3(4, 0, -5), "ShinR": Vector3(24, 0, 0), "FootR": Vector3(34, 0, 0), "ThighL": Vector3(-12, 0, 5), "ShinL": Vector3(38, 0, 0), "FootL": Vector3(34, 0, 0)}, hang)
	else:
		bend = 0.0
		by = Vector3.ZERO
		var landing := 1.0 - smoothstep(18.8, 20.0, t)
		_body.add({"ArmR": Vector3(-14, 0, -50), "ArmL": Vector3(-14, 0, 50), "Head": Vector3(-10, 0, 0), "FootR": Vector3(24, 0, 0), "FootL": Vector3(24, 0, 0)}, landing)
		# he looks at his hands, feels his chin, and smiles about it
		var feel := smoothstep(20.0, 20.7, t) * (1.0 - smoothstep(21.6, 22.1, t))
		want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-38, 0, 4), feel)
		want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-118, 26, 0), feel)
		_body.add({"Head": Vector3(-3, sin(t * 2.6) * 12.0, 4)}, feel)
		var proud := smoothstep(21.8, 22.4, t) * (1.0 - smoothstep(28.0, 28.6, t))
		_body.add({"ArmR": Vector3(8, 0, -30), "ForeR": Vector3(-20, 0, 78), "ArmL": Vector3(8, 0, 30), "ForeL": Vector3(-20, 0, -78), "Chest": Vector3(-6, 0, 0), "Head": Vector3(-2, 0, 5)}, proud)
		_bow(smoothstep(28.2, 29.3, t) * (1.0 - smoothstep(30.3, 31.2, t)))
	_body.add(STOOP, bend)
	_body.lift(by * bend)
	_body.settle(delta, 7.0)

## One leg back, one hand on the heart, the other arm wide.
func _bow(much: float) -> void:
	var want := _body.want
	want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-34, 0, 14), much)
	want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-84, 62, 0), much)
	want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-6, 0, 72), much)
	want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-22, 0, 0), much)
	want.HandL = (want.HandL as Vector3).lerp(Vector3(0, 60, 0), much)
	_body.add({"Spine": Vector3(24, 0, 0), "Chest": Vector3(26, 0, 0), "Head": Vector3(-20, 0, 0), "ThighL": Vector3(-14, 0, 0), "ShinL": Vector3(6, 0, 0), "ThighR": Vector3(16, 0, 0), "ShinR": Vector3(8, 0, 0)}, much)

# ---------- moving him ----------

func _process(delta: float) -> void:
	if game.player == null or acting:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 3600.0:
		return
	delta = minf(delta, 0.1)
	_time += delta
	_talk = maxf(_talk - delta, 0.0)
	_joy = maxf(_joy - delta, 0.0)
	_wave = maxf(_wave - delta, 0.0)
	_level = move_toward(_level, 0.0 if beautiful else share, delta * 0.12)
	_magic.scale = Vector3(1, maxf(_level, 0.03), 1)
	_glow.light_energy = 0.25 + _level * 1.4 + _joy * 0.5 + sin(_time * 2.0) * 0.06
	_cat.watch = ware if visiting and act != "wait" else _eyes()
	act_time += delta
	_cat.update(delta)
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
		_goal = Vector3(-0.62, SPOT.y, -0.88) if visiting else SPOT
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
	elif visiting and act == "rack" and act_time < 0.75:
		way = 2.5                                # to the wall, round by his good side
	elif visiting:
		var to := to_local(_eyes() if act == "wait" else ware) - _place
		way = clampf(atan2(to.x, to.z), -0.9, 1.1) * 0.7
	elif near or attending:
		var to := to_local(game.player.global_position) - _place
		way = clampf(atan2(to.x, to.z) + 0.5, -0.9, 1.1)      # side on, so his back shows
	elif _task == 1:
		way = 0.7
	_body.rotation.y = lerp_angle(_body.rotation.y, way, 1.0 - exp(-(9.0 if visiting else 5.0) * delta))
	_body.position = _place + Vector3(0, 0, -0.50 * _back())

func _pose(delta: float, near: bool) -> void:
	var t := _time
	_body.rest(delta)
	var want := _body.want
	_body.speaking = 1.0 if _talk > 0.0 else 0.0
	var moving := _goal.distance_to(_place) > 0.03
	var up := Vector3(0, 0.0 if beautiful else -0.045, 0)
	if moving:
		_body.walk(_step, 0.85, TAU / 6.5 / _body.scale.y)
	if moving and not beautiful:                 # one leg does less than the other
		up.y -= maxf(sin(_step), 0.0) * 0.05
		want.Hips.z += sin(_step) * 6.0
	_body.smile = 0.3 if beautiful else 0.1
	if not beautiful:
		_body.add(STOOP)
	var rubbing := false
	var gazing := false
	if _joy > 0.0 and beautiful:
		_bow(smoothstep(0.0, 0.4, minf(_joy, 1.6 - _joy)))
	elif _joy > 0.0:                             # a hop and a clap
		up.y += absf(sin(t * 9.0)) * 0.05
		var clap := absf(sin(t * 13.0))
		want.ArmR = Vector3(-72, 0, -4)
		want.ForeR = Vector3(-62, 16 + clap * 22, 0)
		want.ArmL = Vector3(-72, 0, 4)
		want.ForeL = Vector3(-62, -16 - clap * 22, 0)
		want.Head.z += sin(t * 9.0) * 8.0
		_body.smile = 1.0
		_body.brow = 0.8
	elif visiting and act != "wait":
		_serve(t)
		up.y -= _duck()
	elif _talk > 0.0:
		var beat := sin(t * 7.0) * 0.6 + sin(t * 11.7) * 0.4
		want.ArmR = Vector3(-62 + beat * 6.0, 0, -18)
		want.ForeR = Vector3(-52 + sin(t * 3.1) * 14.0, -6, 0)
		want.HandR = Vector3(0, -60 + sin(t * 2.7) * 25.0, 0)
		want.ArmL = Vector3(-52 + sin(t * 2.2) * 5.0, 0, 6)
		want.ForeL = Vector3(-66, -42, 0)
		want.Head += Vector3(beat * 4.0, 0, sin(t * 1.9) * 6.0)
		_body.brow = 0.3 + beat * 0.6
		_body.smile = 0.5
		_body.worry = 0.5 * sin(t * 1.1)
	elif _wave > 0.0:
		want.ArmR = Vector3(-60, 0, -76)
		want.ForeR = Vector3(0, 0, -55 - sin(t * 11.0) * 24.0)
		want.HandR = Vector3(0, -80, 0)
		_body.smile = 1.0
		_body.brow = 0.7
	elif _task == 1 and not moving:              # the hand mirror. a tilt, a smile, a sigh
		gazing = true
		var sigh := smoothstep(0.3, 0.9, sin(t * 0.9)) * (-0.8 if beautiful else 1.0)     # these days the chin goes up
		want.ArmR = Vector3(-66, 0, 2)
		want.ForeR = Vector3(-72, 26, 0)
		want.HandR = Vector3(56, -90, 0)
		want.ArmL = Vector3(-62, 0, 4)
		want.ForeL = Vector3(-104 + sin(t * 3.0) * 5.0, -26, 0)      # smooths down a hair
		want.Head += Vector3(12 + sigh * 6.0, -14 + sin(t * 1.3) * 12.0, sin(t * 0.8) * 9.0)
		want.Chest.x += sigh * 5.0
		_body.worry = 0.0 if beautiful else maxf(sigh, 0.0)
		_body.smile = 0.9 if beautiful else 0.5 - maxf(sigh, 0.0) * 1.3
		_body.brow = 0.7 if beautiful else 0.2
	elif not moving:                             # rubs a bottle bright
		rubbing = true
		want.ArmL = Vector3(-60, 0, 2)
		want.ForeL = Vector3(-52, -34, 0)
		want.ArmR = Vector3(-60 + sin(t * 8.0) * 4.0, 0, -2)
		want.ForeR = Vector3(-54 + cos(t * 8.0) * 6.0, 42 + sin(t * 8.0) * 7.0, 0)
		want.Head += Vector3(16, 6, 0)
		_body.worry = -0.35                       # nothing but the work
	_bottle.visible = rubbing
	_mirror.visible = gazing
	if visiting and act != "wait" and _joy <= 0.0:
		want.Head.y = 0.0
		if act == "rub":                         # at it, at you, at it again
			_body.look(_eyes() if fmod(act_time, 3.6) > 2.0 else ware, 0.85)
		elif not (act == "rack" and act_time < 0.75):
			_body.look(ware, 0.7)
	elif visiting or (near and not gazing and not rubbing) or _talk > 0.0 or _wave > 0.0:
		want.Head.y = 0.0
		_body.look(_eyes(), 0.7)
	_body.lift(up)
	_body.settle(delta, 8.0)

## How far he has gone down behind the counter, in metres.
func _duck() -> float:
	return 0.80 * smoothstep(0.10, 0.42, act_time) * (1.0 - smoothstep(0.62, 1.02, act_time)) if act == "under" else 0.0

## A step back from the counter first, so that he goes down behind it and not into it, 0..1.
func _back() -> float:
	return smoothstep(0.0, 0.24, act_time) * (1.0 - smoothstep(0.95, 1.35, act_time)) if act == "under" else 0.0

## His hands at the counter.
func _serve(t: float) -> void:
	var want := _body.want
	match act:
		"rack":                                  # up to the wall, then round with it held out
			var reach := smoothstep(0.1, 0.45, act_time)
			var give := smoothstep(0.7, 1.1, act_time)
			want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-128, 0, -10), reach).lerp(Vector3(-78, 0, 12), give)
			want.ForeR = (want.ForeR as Vector3).lerp(Vector3(-18, 0, 0), reach).lerp(Vector3(-26, 0, 0), give)
			want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-118, 0, 10), reach).lerp(Vector3(-70, 0, -10), give)
			want.ForeL = (want.ForeL as Vector3).lerp(Vector3(-24, 0, 0), reach).lerp(Vector3(-30, 0, 0), give)
			_body.add({"Chest": Vector3(-14, 0, 0), "Head": Vector3(-12, 0, 0)}, reach * (1.0 - give))
		"under":                                 # down behind the counter and up with it in both arms
			var down := smoothstep(0.08, 0.36, act_time) * (1.0 - smoothstep(0.6, 0.95, act_time))
			var give := smoothstep(0.65, 1.05, act_time)
			_body.add({"Spine": Vector3(8, 0, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(12, 0, 0), "ThighR": Vector3(-84, 0, -10), "ShinR": Vector3(116, 0, 0), "ThighL": Vector3(-84, 0, 10), "ShinL": Vector3(116, 0, 0)}, down)
			want.ArmR = (want.ArmR as Vector3).lerp(Vector3(-40, 0, -4), down).lerp(Vector3(-74, 0, 4), give)
			want.ArmL = (want.ArmL as Vector3).lerp(Vector3(-40, 0, 4), down).lerp(Vector3(-74, 0, -4), give)
			want.ForeR = Vector3(-30, 0, 0)
			want.ForeL = Vector3(-30, 0, 0)
		"set":                                   # out of his coat, and down in front of you
			var out := smoothstep(0.1, 0.65, act_time)
			want.ArmR = Vector3(-34, 0, 8).lerp(Vector3(-80, 0, 14), out)
			want.ForeR = Vector3(-104, 40, 0).lerp(Vector3(-20, 0, 0), out)
			want.ArmL = Vector3(-52, 0, 6)
			want.ForeL = Vector3(-80, -40, 0)
			_body.add({"Chest": Vector3(8, 0, 0)}, out)
		"rub":                                   # palm over palm
			var quick := 5.5 if beautiful else 8.0
			var a := sin(t * quick)
			var b := cos(t * quick)
			var lift := 12.0 if not beautiful else 0.0      # bent over, he has to hold them up
			want.ArmR = Vector3(-44 - lift + a * 4.0, 0, 6)
			want.ForeR = Vector3(-84 - a * 7.0, 34 + b * 3.0, 0)
			want.ArmL = Vector3(-44 - lift - a * 4.0, 0, -6)
			want.ForeL = Vector3(-84 + a * 7.0, -34 - b * 3.0, 0)
			_body.add({"Chest": Vector3(5 + a * 1.5, 0, 0)})
			want.Head.z += sin(t * 1.4) * 7.0
