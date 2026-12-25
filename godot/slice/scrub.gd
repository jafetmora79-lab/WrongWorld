extends Node3D
## Scrubbing an ancient sign: you step right up to it and the moon sponge goes where
## your mouse goes. Rubbing brings up lather and takes the ink out. The curse's own
## marks creep back wherever there is no lather. When the last of it is gone, one
## rinse shows the bare stone. You can step back whenever you like.

const Look := preload("res://slice/look.gd")
const AncientSign := preload("res://slice/sign.gd")
const FOV := 60.0
const FAR := 3.4                  # metres from the stone
const WIDE := 0.44                # how far around its middle the sponge rubs
const GLIDE := 0.55               # seconds to step up, or back
const AFTER := 1.9                # the rinse, and a look at the clean stone
## Ink that comes off per metre rubbed. The curse's own marks hold on.
const RUB := {"heart": 0.55, "seal": 0.55}
const EASY := 0.85
const CREEPS := ["heart", "seal"]

var game: Node
var on := false
var point := Vector2.ZERO         # where the sponge is, on the screen
var _f := {}
var _p := {}
var _near := 0.0                  # 0 with your own eyes, 1 right up to it
var _leaving := false
var _won := -1.0                  # seconds since the last of the ink went
var _up := Vector3.UP             # which way is up in the picture, in the part's space
var _far := FAR
var _last := Vector3.INF          # where it rubbed last, in the part's space
var _pace := 0.0
var _lean := Vector2.ZERO
var _press := 0.0
var _sound_in := 0.0
var _settle_in := 0.0
var _eye := Camera3D.new()
var _drops := CPUParticles3D.new()
var _layer := CanvasLayer.new()
var _card := PanelContainer.new()
var _name := Look.words("", 22, Look.title())
var _tip := Look.words("", 16, null, Look.QUIET)
var _meter := Look.Meter.new(320, 12)
var _share := Look.words("", 20, Look.heavy(), Look.MOSS)

func setup(owner_game: Node) -> void:
	game = owner_game
	add_child(_eye)
	_eye.cull_mask = game.player.camera.cull_mask
	_eye.near = game.player.camera.near
	_eye.far = game.player.camera.far
	var speck := SphereMesh.new()     # flecks of ink that fly off with the foam
	speck.radius = 0.5
	speck.height = 1.0
	speck.radial_segments = 8
	speck.rings = 4
	_drops.mesh = speck
	_drops.amount = 40
	_drops.lifetime = 0.6
	_drops.local_coords = false
	_drops.emitting = false
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_drops.emission_sphere_radius = 0.22
	_drops.spread = 65.0
	_drops.gravity = Vector3(0, -5.0, 0)
	_drops.initial_velocity_min = 0.8
	_drops.initial_velocity_max = 2.4
	_drops.scale_amount_min = 0.015
	_drops.scale_amount_max = 0.045
	add_child(_drops)
	_layer.layer = 3
	add_child(_layer)
	var root := Control.new()
	root.theme = Look.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := Look.plate("board", 14)
	back.content_margin_left = 24
	back.content_margin_right = 24
	_card.add_theme_stylebox_override("panel", back)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_card)
	var rows := Look.column(6)
	_card.add_child(rows)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_name)
	var line := Look.row(12)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(_meter)
	_share.custom_minimum_size.x = 54
	line.add_child(_share)
	rows.add_child(line)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_tip)
	var keys := Look.row(9)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	for one: Array in [["Hold click", "and rub"], ["E", "step back"]]:
		keys.add_child(Look.key(one[0]))
		keys.add_child(Look.words(one[1], 16))
	rows.add_child(keys)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.visible = false

func open(f: Dictionary, k: int) -> void:
	if on:
		return
	_f = f
	_p = f.points[k]
	on = true
	_near = 0.0
	_leaving = false
	_won = -1.0
	_last = Vector3.INF
	_pace = 0.0
	_press = 0.0
	point = _screen() / 2.0
	var part: Node3D = game.hand.parts[f.part].node
	var out := _out()
	var up: Vector3 = game.player.camera.global_basis.y
	up -= out * up.dot(out)
	if up.length() < 0.15:
		up = -game.player.camera.global_basis.z
		up -= out * up.dot(out)
	_up = part.global_basis.inverse() * up.normalized()
	var at := _middle()
	var hit: Dictionary = game.ray(at + out * 0.4, at + out * (FAR + 0.4))      # his own stone may hang over it
	_far = FAR if hit.is_empty() else maxf(at.distance_to(hit.position) - 0.3, 1.7)
	_name.text = game.features.title(f)
	_tip.text = "The curse creeps back where there is no foam." if f.type in CREEPS else "Rub until all the ink is out."
	_drops.material_override = game.scenery._mat(game.features.COLOURS[f.type], 0.3, 2.0)
	game.player.let_go()
	game.player.velocity = Vector3.ZERO
	game.player.frozen = true
	var c: Node = game.cleaning
	c.arms.reparent(_eye, false)
	c.sponge.reparent(_eye, false)
	game.sfx.play("plop", 0.8, -4.0)
	_look(0.0)
	_eye.make_current()

## Step back. What you have washed off stays off.
func leave(now := false) -> void:
	if not on:
		return
	_leaving = true
	if now:
		_near = 0.0
		_done()

func key(code: int) -> void:
	if code in [KEY_E, KEY_ESCAPE] and _near > 0.6:
		leave()

func moved(event: InputEventMouseMotion) -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		point += event.relative
	else:
		point = event.position
	point = point.clamp(Vector2.ZERO, _screen())

func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size

func _middle() -> Vector3:
	return game.hand.parts[_f.part].node.global_transform * (_p.sign.centre as Vector3)

func _out() -> Vector3:
	var part: Dictionary = game.hand.parts[_f.part]
	return (part.node.global_basis * (part.normals[_p.i] as Vector3)).normalized()

## He breathes and shifts, and the picture goes with him.
func _look(delta: float) -> void:
	_near = move_toward(_near, 0.0 if _leaving else 1.0, delta / GLIDE)
	var s := smoothstep(0.0, 1.0, _near)
	var at := _middle()
	var up: Vector3 = game.hand.parts[_f.part].node.global_basis * _up
	var there := Transform3D(Basis(), at + _out() * _far).looking_at(at, up)
	there.origin += there.basis.y * _far * 0.125      # the sign sits a little low, clear of the card
	var camera: Camera3D = game.player.camera
	_eye.global_transform = camera.global_transform.orthonormalized().interpolate_with(there, s)
	_eye.fov = lerpf(camera.fov, FOV, s)

func _done() -> void:
	on = false
	var c: Node = game.cleaning
	c.arms.reparent(game.player.camera, false)
	c.sponge.reparent(game.player.camera, false)
	c.sponge.visible = false
	c.sponge.suds(false)
	_drops.emitting = false
	_layer.visible = false
	if _won < 0.0 and _p.sign != null:
		_p.sign.dry()
	game.player.frozen = false
	game._clicked = false
	game.player.camera.make_current()

func update(delta: float) -> void:
	if not on:
		return
	_look(delta)
	if _leaving and _near <= 0.0:
		_done()
		return
	var push: Vector2 = game.Controls.stick(0) + game.Controls.stick(1)
	if push != Vector2.ZERO:
		point = (point + push.limit_length(1.0) * delta * 900.0).clamp(Vector2.ZERO, _screen())
	var down: bool = (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or game.Controls.held("clean") or game.Controls.pad and game.Controls.held("jump")) and _near > 0.85 and not _leaving and _won < 0.0
	_press = move_toward(_press, 1.0 if down else 0.0, delta * 9.0)
	var from := _eye.project_ray_origin(point)
	var way := _eye.project_ray_normal(point)
	var hit: Dictionary = game.ray(from, from + way * (_far + 3.0))
	if hit.is_empty():
		var flat: Variant = Plane(_out(), _middle()).intersects_ray(from, way)
		if flat != null:
			hit = {"position": flat, "normal": _out()}
	var pace := 0.0
	if not hit.is_empty():
		var space: Transform3D = game.hand.parts[_f.part].node.global_transform
		var here: Vector3 = space.affine_inverse() * (hit.position as Vector3)
		if _last != Vector3.INF:
			pace = here.distance_to(_last) / maxf(delta, 0.001)
			if down:
				_rub(_last, here)
		_last = here
	_pace = lerpf(_pace, pace, 1.0 - exp(-delta * 10.0))
	var rubbing := down and _pace > 0.25
	game.cleaning.sponge.suds(rubbing, hit.get("position", _middle()), hit.get("normal", _out()))
	_sound_in -= delta
	if rubbing and _sound_in <= 0.0:
		_sound_in = clampf(0.26 - _pace * 0.02, 0.13, 0.26)
		game.sfx.play("scrub", randf_range(0.85, 1.1) + minf(_pace * 0.02, 0.15))
	_settle_in -= delta
	if _settle_in <= 0.0:
		_p.sign.settle(0.08 - _settle_in, _f.type in CREEPS and _won < 0.0 and _near > 0.85 and not _leaving)
		_settle_in = 0.08
	if _won >= 0.0:
		_won += delta
		if _won > AFTER:
			leave()
	_hold(delta)
	var share := clampf(_p.sign.washed / AncientSign.CLEAN, 0.0, 1.0)
	_meter.value = share
	_share.text = "%d%%" % int(share * 100.0)
	_layer.visible = _won < 0.0 and not _leaving
	_card.modulate.a = smoothstep(0.5, 1.0, _near)

func _rub(from: Vector3, to: Vector3) -> void:
	var far := minf(from.distance_to(to), 3.0)
	var steps := ceili(far / 0.16)
	var off := 0.0
	for n in steps:
		off += _p.sign.wipe(from.lerp(to, (n + 1.0) / steps), far / steps * RUB.get(_f.type, EASY), WIDE)
	_drops.emitting = off > 0.4
	if off > 0.4:
		_drops.global_position = game.hand.parts[_f.part].node.global_transform * to + _out() * 0.12
		_drops.direction = _out()
	if _p.sign.washed >= AncientSign.CLEAN and _won < 0.0:
		_won = 0.0
		_drops.emitting = false
		game.features.wash_off(_f, _p)
		_p.sign.rinse()

## The sponge lies under the pointer and leans into the way it is rubbed.
func _hold(delta: float) -> void:
	var sponge: Node3D = game.cleaning.sponge
	var way := _eye.global_basis.inverse() * _eye.project_ray_normal(point)
	var deep := lerpf(0.74, 0.84, _press)
	var at := way * (deep / maxf(-way.z, 0.2))
	var gone := 1.0 - _near + (smoothstep(0.0, 0.35, _won) if _won >= 0.0 else 0.0)
	at += Vector3(0.05, -0.75, 0.1) * minf(gone, 1.0)
	var moved_ := Vector2(at.x, at.y) - Vector2(sponge.position.x, sponge.position.y)
	_lean = _lean.lerp((moved_ / maxf(delta, 0.001) * 0.12).limit_length(0.4), 1.0 - exp(-delta * 12.0))
	sponge.position = at
	sponge.rotation = Vector3(0.12 - _lean.y * 0.7, 0.1 + _lean.x * 0.7, 0.1 - _lean.x * 0.5)
	sponge.scale = Vector3.ONE
	sponge.visible = true
	game.cleaning.arms.visible = true
	game.cleaning.arms.update(delta, sponge, "sponge")
