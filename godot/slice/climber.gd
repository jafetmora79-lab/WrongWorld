extends CharacterBody3D
## The player. Starts as an ordinary person: walking and a small jump. Everything
## else (running, climbing, gliding...) is bought.
##
## Climbing works directly on his stone: walk into it and you are on it. While
## climbing the body is a small ball that stays a fixed distance off the surface,
## following its normals, with the camera kept upright.

const GRAVITY := 21.0
const WALKABLE := 0.68          # normal.y above this is ground, below it is a wall
const HOLD := 0.5               # ball centre to stone
const STONE := 2                # physics layer of the giant
const HOUSE := 256              # and of what you climb on a house: you, and nothing that is aimed
const WAYS := [Vector3(0.03, 1, 0.05), Vector3(0.04, -1, 0.03), Vector3(1, 0.05, 0.04), Vector3(-1, 0.04, -0.05), Vector3(0.05, 0.03, 1), Vector3(-0.04, 0.05, -1),
	Vector3(0.57, 0.6, 0.55), Vector3(-0.57, 0.6, 0.55), Vector3(0.57, 0.6, -0.55), Vector3(-0.57, 0.6, -0.55), Vector3(0.57, -0.6, 0.55), Vector3(-0.57, -0.6, 0.55), Vector3(0.57, -0.6, -0.55), Vector3(-0.57, -0.6, -0.55)]
const EYE_ROOM := 0.2           # the eyes stay this far off his stone

enum {WALK, CLIMB, MANTLE, PULL, FLY}

var camera := Camera3D.new()
var owned: Dictionary = {}      # shared with the game: id -> true
var frozen := false
var hand_speed := 1.0           # of the mouse, from the settings
var state := WALK
var normal := Vector3.UP        # of the surface being climbed
var float_energy := 1.0

var _capsule := CollisionShape3D.new()
var _ball := CollisionShape3D.new()
var _pull_to := Vector3.INF
var _hung := Vector3.ZERO
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _timer := 0.0
var _regrab := 0.0
var _stall := 0.0
var _last := Vector3.ZERO

var _look_in := 0.0
var _trail: Array[Vector3] = []   # places he has just come through freely
var _held_up := 0.0               # seconds he has wanted to move and has not
var _at := Vector3.INF
var _tried := {}                  # the ways he has tried from here in vain
var _asked := 0.0                 # metres he should have come, and how far he did
var _came := 0.0
var _pen := Vector3.INF
var _faces := {}                  # of each piece of him, once asked for

var boost := 1.0                  # from things found and rebuilt

const FASTEST := 14000.0         # points a second: quicker than any hand
var free_look := false           # look around without the mouse being caught
var _moved_at := 0
var _held := false
var _held_at := 0
var _eye := Vector3(0, 1.65, 0)  # where the eyes are, from the feet
var _eye_from := _eye
var _step_from := Vector3.ZERO
var _step_to := Vector3.INF

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	_capsule.shape = capsule
	_capsule.position.y = 0.85
	add_child(_capsule)
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	_ball.shape = ball
	_ball.position.y = 0.9
	_ball.disabled = true
	add_child(_ball)
	camera.position.y = 1.65
	process_priority = -10       # the eyes are in place before anyone aims by them
	camera.fov = 75.0
	camera.near = 0.08
	camera.far = 900.0
	add_child(camera)
	collision_mask = 1 | STONE | HOUSE
	floor_max_angle = acos(WALKABLE)
	floor_snap_length = 0.6

## The body moves sixty times a second, but a screen may show 75 or 144 pictures.
## The eyes glide between two steps, or every walk would shudder.
func _process(_delta: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var at := _eye_from.lerp(_eye, f)
	if global_position.is_equal_approx(_step_to) and _step_from.distance_to(_step_to) < 1.5:
		at += global_basis.inverse() * (_step_from.lerp(_step_to, f) - _step_to)
	camera.position = at

func _physics_process(delta: float) -> void:
	_step_from = global_position
	_eye_from = _eye
	_step(delta)
	if not frozen:
		_stay_out()
		_get_out(delta)
		_clear_eye(delta)
	_step_to = global_position

## No step ever passes through his stone, however he takes it.
func _stay_out() -> void:
	var up := Vector3(0, 0.9, 0)
	if global_position.distance_squared_to(_step_from) < 0.000001 or global_position.distance_to(_step_from) > 3.0:
		return
	var ask := PhysicsRayQueryParameters3D.create(_step_from + up, global_position + up, STONE)
	ask.hit_back_faces = true
	if get_world_3d().direct_space_state.intersect_ray(ask).is_empty():
		return
	global_position = _step_from
	if state == MANTLE:
		let_go()

## The eyes never go through stone: whatever stands between them and the body holds
## them back on his side of it.
func _clear_eye(delta: float) -> void:
	if state == WALK:
		_eye = _eye.lerp(Vector3(0, 1.65, 0), clampf(10.0 * delta, 0.0, 1.0))
	var centre := global_position + Vector3(0, 0.9, 0)
	var way := global_basis * _eye + global_position - centre
	var far := way.length()
	if far < 0.05:
		return
	way /= far
	var ask := PhysicsRayQueryParameters3D.create(centre, centre + way * (far + EYE_ROOM), STONE)
	ask.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	if not hit.is_empty():
		far = maxf(centre.distance_to(hit.position) - EYE_ROOM, 0.0)
		_eye = global_basis.inverse() * (centre + way * far - global_position)

# ---------- never stuck ----------

## Is there room to stand here?
func fits(feet: Vector3) -> bool:
	var body := CapsuleShape3D.new()              # a little slimmer: touching is not being stuck
	body.radius = 0.28
	body.height = 1.45
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.transform = Transform3D(Basis(), feet + Vector3(0, 0.95, 0))
	ask.collision_mask = collision_mask
	ask.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty() and not hollow(feet + Vector3(0, 0.9, 0))

## Shut in on every side, so that no key leads anywhere.
func wedged() -> bool:
	if state == WALK and not fits(global_position + Vector3(0, 0.12, 0)):
		return true
	for n in 8:
		var way := Vector3(cos(n * TAU / 8.0), 0, sin(n * TAU / 8.0)) * 0.5
		if state == CLIMB:
			var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
			way = (side * cos(n * TAU / 8.0) + normal.cross(side) * sin(n * TAU / 8.0)) * 0.5
		if not test_move(global_transform.translated(Vector3(0, 0.05, 0)), way):
			return false
	return true

## He wants to move and cannot: back to where he last moved freely.
func _get_out(delta: float) -> void:
	if state != WALK and state != CLIMB:
		_held_up = 0.0
		_pen = Vector3.INF
		return
	# a pocket he can shuffle about in but never leave: three ways tried, and nothing gained
	var want := wish()
	if _pen == Vector3.INF or global_position.distance_to(_pen) > 0.9 or _asked > 0.5 and _came > _asked * 0.3:
		_pen = global_position
		_tried.clear()
		_asked = 0.0
		_came = 0.0
	if want.length() > 0.5:
		_asked += (climb_speed() if state == CLIMB else walk_speed()) * delta
		_came += global_position.distance_to(_step_from)
		var way := want.angle() + (0.0 if state == CLIMB else -rotation.y)
		var which := posmod(roundi(way / (PI / 2.0)), 4)
		_tried[which] = _tried.get(which, 0.0) + delta
		if _tried.values().filter(func(t: float) -> bool: return t > 0.3).size() >= 3:
			_pen = Vector3.INF
			_free()
			return
	if _at == Vector3.INF or global_position.distance_to(_at) > 0.12:
		_at = global_position
		_held_up = 0.0
		if (_trail.is_empty() or _trail[-1].distance_to(_at) > 1.2) and fits(_at + Vector3(0, 0.1, 0)):
			_trail.append(_at)
			if _trail.size() > 16:
				_trail.pop_front()
		return
	if wish().length() > 0.5 or Input.is_physical_key_pressed(KEY_SPACE):
		_held_up += delta
	if _held_up < 0.8:
		return
	_held_up = 0.0
	if wedged():
		_free()

func _free() -> void:
	let_go()
	velocity = Vector3.ZERO
	while not _trail.is_empty():
		var back: Vector3 = _trail.pop_back()
		if back.distance_to(global_position) > 1.5 and fits(back + Vector3(0, 0.1, 0)):
			global_position = back + Vector3(0, 0.1, 0)
			return
	for far: float in [2.0, 3.5, 5.0, 8.0, 12.0, 18.0, 27.0, 40.0]:     # nowhere he came from: the nearest open ground
		for n in 12:
			var to := Vector3(global_position.x + cos(n * TAU / 12.0) * far, 0.15, global_position.z + sin(n * TAU / 12.0) * far)
			if fits(to) and _probe(to + Vector3(0, 0.9, 0), to + Vector3(0, 6.0, 0)).is_empty():
				global_position = to
				return

func _unhandled_input(event: InputEvent) -> void:
	# Captured mouse looks freely; without capture, drag with the right button.
	if frozen:
		return
	if not event is InputEventMouseMotion:
		return
	# A browser reports one huge false movement as it captures the mouse, and now and
	# then a leap no hand could make. How far a hand can move depends on the time since
	# the last picture: in a slow one honest movements add up, and they all count.
	var now := Time.get_ticks_msec()
	var since := clampf((now - _moved_at) / 1000.0, 0.016, 0.25)
	_moved_at = now
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if held != _held:
		_held = held
		_held_at = now
	if event.relative.length() > (220.0 if now - _held_at < 600 else maxf(400.0, FASTEST * since)):
		return
	if held or free_look or event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		turn_by(event.relative * 0.0025 * hand_speed)

func turn_by(much: Vector2) -> void:
	rotate_y(-much.x)
	camera.rotation.x = clampf(camera.rotation.x - much.y, -1.45, 1.45)

# ---------- what has been bought ----------

func walk_speed() -> float:
	return 5.2 * boost * (1.2 if owned.has("stride") else 1.0) * (1.3 if owned.has("boots") else 1.0) * (1.45 if owned.has("wind_boots") else 1.0)

func run_speed() -> float:
	if owned.has("sprint2"):
		return walk_speed() * 2.1
	return walk_speed() * (1.55 if owned.has("sprint") else 1.0)

func climb_speed() -> float:
	if not owned.has("climb1"):
		return 0.0
	return 8.5 if owned.has("stone_grip") else 6.0 if owned.has("climb3") else 4.5 if owned.has("climb2") else 3.0

func jump_speed() -> float:
	return 13.5 if owned.has("wind_boots") else 10.5 if owned.has("legs") else 6.8

# ---------- input ----------

func wish() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	).limit_length(1.0)

func inside_stone() -> bool:
	return hollow(global_position + Vector3(0, 0.9, 0))

## Is this spot in the hollow of him? From in there, nearly every way you look you
## meet his stone from behind.
func hollow(from: Vector3) -> bool:
	var behind := 0
	for way: Vector3 in WAYS:
		var ask := PhysicsRayQueryParameters3D.create(from, from + way * 40.0, STONE)
		ask.hit_back_faces = true
		var hit := get_world_3d().direct_space_state.intersect_ray(ask)
		if hit.is_empty() or hit.get("face_index", -1) < 0:
			continue
		var body: CollisionObject3D = hit.collider       # the hit's own normal is always turned to face you
		var shape: Shape3D = body.shape_owner_get_shape(body.shape_find_owner(hit.shape), 0)
		if not shape is ConcavePolygonShape3D:
			continue
		if not _faces.has(shape):
			_faces[shape] = (shape as ConcavePolygonShape3D).get_faces()
		var faces: PackedVector3Array = _faces[shape]
		var k: int = hit.face_index * 3
		var out := body.global_basis * (faces[k + 2] - faces[k]).cross(faces[k + 1] - faces[k])
		behind += int(out.dot(way) > 0.0)
	return behind >= 9

# ---------- states ----------

func _step(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	_regrab -= delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.15
		if inside_stone():
			_free()
	match state:
		WALK: _walk(delta)
		CLIMB: _climb(delta)
		MANTLE: _mantle(delta)
		PULL: _pulled(delta)
		FLY: _fly(delta)

func _walk(delta: float) -> void:
	var input := wish()
	var speed := run_speed() if Input.is_physical_key_pressed(KEY_SHIFT) else walk_speed()
	var gliding := owned.has("cloak") and not is_on_floor() and velocity.y < -3.0 and Input.is_physical_key_pressed(KEY_SPACE)
	var move := transform.basis * Vector3(input.x, 0.0, -input.y) * speed * (1.7 if gliding else 1.0)
	# quick to start and stop, a little less steerable in the air
	var grip := 70.0 if is_on_floor() else 18.0
	velocity.x = move_toward(velocity.x, move.x, grip * delta)
	velocity.z = move_toward(velocity.z, move.z, grip * delta)
	if is_on_floor():
		float_energy = minf(float_energy + delta * 0.5, 1.0)
		if Input.is_physical_key_pressed(KEY_SPACE):
			velocity.y = jump_speed()
	else:
		velocity.y -= GRAVITY * delta
		if owned.has("levitation") and Input.is_physical_key_pressed(KEY_SPACE) and velocity.y < 1.0 and float_energy > 0.0:
			velocity.y = 6.0
			float_energy -= delta / 4.0
		elif gliding:
			velocity.y = maxf(velocity.y, -3.0)
	# walking into stone that is too steep to walk on: take hold of it
	if owned.has("climb1") and _regrab <= 0.0 and input.length() > 0.5:
		var toward := Vector3(move.x, 0, move.z).normalized()
		var far := 0.95 if is_on_floor() else 1.25     # in the air the boots reach for him
		for height_ in [1.75, 1.35, 0.95, 0.45, 0.15]:
			var from: Vector3 = global_position + Vector3(0, height_, 0)
			for lean: float in [0.0, 0.5]:       # straight ahead, then a little up under a bulge
				var hit := _probe(from, from + (toward + Vector3(0, lean, 0)).normalized() * far)
				if not hit.is_empty() and hit.normal.y < WALKABLE and _may_hold(hit.normal) and hit.normal.dot(toward) < -0.1:
					_grab(hit)
					return
	move_and_slide()

func _may_hold(n: Vector3) -> bool:
	# the boots hold on under a bulge, up to sixty degrees past upright; the laces hold anywhere
	return n.y > -0.87 or owned.has("spider")

func _probe(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, STONE | HOUSE)
	query.hit_back_faces = false
	return get_world_3d().direct_space_state.intersect_ray(query)

func _grab(hit: Dictionary) -> void:
	state = CLIMB
	normal = hit.normal
	velocity = Vector3.ZERO
	_capsule.disabled = true
	_ball.disabled = false
	_timer = 0.0

## Back to standing upright. `push` throws you off the wall.
func let_go(push := Vector3.ZERO) -> void:
	if state == CLIMB or state == MANTLE:
		_capsule.disabled = false
		_ball.disabled = true
		_eye = Vector3(0, 1.65, 0)
		velocity = push
		_regrab = 0.35
	state = WALK
	_pull_to = Vector3.INF

## The two directions along the surface: "up" the wall, and to your right.
func _axes() -> Array:
	var up := Vector3.UP - normal * normal.y
	if up.length() < 0.25:  # a ceiling or a nearly flat top: go where you look
		var look := -global_basis.z
		up = look - normal * look.dot(normal)
	up = up.normalized()
	var right := global_basis.x - normal * global_basis.x.dot(normal)
	if right.length() < 0.25:
		right = up.cross(normal)
	return [up, right.normalized()]

func _climb(delta: float) -> void:
	var centre := global_position + Vector3(0, 0.9, 0)
	if Input.is_physical_key_pressed(KEY_SPACE) and _timer > 0.15:
		let_go(normal * 6.0 + Vector3(0, 5.0, 0))
		return
	_timer += delta
	var input := wish()
	var axes := _axes()
	var move: Vector3 = axes[0] * input.y + axes[1] * input.x
	var step := move * climb_speed() * delta
	var aim := centre + step

	# an inner corner: stone straight ahead of the movement
	if move.length() > 0.1:
		var ahead := _probe(centre, centre + move.normalized() * 0.8)
		if not ahead.is_empty() and ahead.normal.dot(normal) < 0.9 and _may_hold(ahead.normal):
			normal = normal.slerp(ahead.normal, 0.5).normalized()

	# find the stone under the new spot, averaging a few probes for a smooth ride
	var sum := Vector3.ZERO
	var point := Vector3.ZERO
	var hits := 0
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := normal.cross(side)
	for offset in [Vector3.ZERO, side * 0.35, -side * 0.35, other * 0.35, -other * 0.35]:
		var hit := _probe(aim + offset + normal * 0.6, aim + offset - normal * 1.3)
		if not hit.is_empty():
			sum += hit.normal
			point += hit.position - offset
			hits += 1
	if hits == 0:
		# over an edge: look back underneath for the next face
		var round_ := _probe(aim - normal * 0.9, aim - normal * 0.9 - move * 1.2)
		if round_.is_empty():
			round_ = _probe(aim - normal * 0.9, centre - normal * 1.2)
		if round_.is_empty() or not _may_hold(round_.normal):
			round_ = _feel(centre)               # nothing there: stay stuck to what is under you
			aim = centre
		if round_.is_empty():
			let_go(move * 2.0)
			return
		normal = round_.normal
		point = round_.position
		hits = 1
		sum = normal
	else:
		point /= hits

	var target_normal := sum.normalized()
	if target_normal.length() > 0.5 and _may_hold(target_normal):
		normal = normal.slerp(target_normal, clampf(12.0 * delta, 0.0, 1.0)).normalized()
	# hold the ball just off the stone
	var target := point + normal * HOLD
	if step.length() > 0.0 or centre.distance_to(target) > 0.05:
		var motion := target - centre
		if motion.length() > climb_speed() * delta * 2.0 + 0.02:
			motion = motion.normalized() * (climb_speed() * delta * 2.0 + 0.02)
		var blocked := move_and_collide(motion)
		if blocked != null:
			move_and_collide(motion.slide(blocked.get_normal()))
			if _may_hold(blocked.get_normal()):
				normal = normal.slerp(blocked.get_normal(), 0.25).normalized()
	centre = global_position + Vector3(0, 0.9, 0)
	# wedged in a fold of stone: heave yourself out and over
	_stall = _stall + delta if move.length() > 0.5 and global_position.distance_to(_last) < climb_speed() * delta * 0.2 else maxf(_stall - delta, 0.0)
	_last = global_position
	if _stall > 0.5:
		_stall = 0.0
		for heave: Vector3 in [axes[0] * 0.9 + normal * 0.6, Vector3.UP * 1.1 + normal * 0.5, normal * 1.0]:
			if not test_move(global_transform, heave):
				global_position += heave
				break
	# eyes a little further out than the body, so the stone does not fill the view
	_eye = _eye.lerp(global_basis.inverse() * (normal * 0.55) + Vector3(0, 1.4, 0), clampf(8.0 * delta, 0.0, 1.0))

	# the surface has become ground: stand up on it
	if normal.y > 0.8:
		var floor_ := _probe(centre, centre + Vector3.DOWN * 1.4)
		if not floor_.is_empty() and floor_.normal.y > WALKABLE and fits(floor_.position + Vector3(0, 0.12, 0)):
			_start_mantle(floor_.position)
			return
	# a ledge above: pull yourself over it
	if input.y > 0.5:
		var over := centre + Vector3(0, 1.5, 0) - Vector3(normal.x, 0, normal.z).normalized() * 0.8
		var ledge := _probe(over, over + Vector3.DOWN * 1.6)
		if not ledge.is_empty() and ledge.normal.y > WALKABLE and ledge.position.y > centre.y - 0.2 \
				and _probe(centre, over).is_empty() and fits(ledge.position + Vector3(0, 0.12, 0)):
			_start_mantle(ledge.position)
			return
	# feet back on the ground
	if input.y < -0.5 and global_position.y < 0.3:
		let_go()

## The nearest stone round the body that can be held, or nothing.
func _feel(centre: Vector3) -> Dictionary:
	var best := {}
	for way: Vector3 in [-normal, -normal + Vector3.UP * 0.6, -normal + Vector3.DOWN * 0.6, -normal + global_basis.x * 0.6, -normal - global_basis.x * 0.6, Vector3.DOWN]:
		var hit := _probe(centre, centre + way.normalized() * 1.5)
		if not hit.is_empty() and _may_hold(hit.normal) and (best.is_empty() or hit.position.distance_to(centre) < best.position.distance_to(centre)):
			best = hit
	return best

func _start_mantle(to: Vector3) -> void:
	state = MANTLE
	_mantle_from = global_position
	_mantle_to = to + Vector3(0, 0.05, 0)
	_timer = 0.0

func _mantle(delta: float) -> void:
	_timer += delta / 0.28
	var t := clampf(_timer, 0.0, 1.0)
	# up first, then forward
	global_position = Vector3(
		lerpf(_mantle_from.x, _mantle_to.x, t * t), lerpf(_mantle_from.y, _mantle_to.y, sqrt(t)), lerpf(_mantle_from.z, _mantle_to.z, t * t))
	_eye = _eye.lerp(Vector3(0, 1.65, 0), t)
	if t >= 1.0:
		let_go()
		_regrab = 0.15

# ---------- the golden broom ----------

const FLIES := 13.0
const EDGE := Rect2(-125, -185, 250, 310)      # how far out over the valley, and
const CEILING := 85.0                          # how high

func flying() -> bool:
	return state == FLY

func fly() -> void:
	let_go()
	state = FLY
	velocity = Vector3(0, 5.0, 0)

## Where you look, that is where it goes.
func _fly(delta: float) -> void:
	var input := wish()
	var way := camera.global_basis * Vector3(input.x, 0, -input.y)
	way.y += float(Input.is_physical_key_pressed(KEY_SPACE))
	var want := way.limit_length(1.0) * FLIES * boost * (1.8 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var here := global_position
	if here.y > CEILING:
		want.y = minf(want.y, 0.0)
	if here.x < EDGE.position.x and want.x < 0.0 or here.x > EDGE.end.x and want.x > 0.0:
		want.x = 0.0
	if here.z < EDGE.position.y and want.z < 0.0 or here.z > EDGE.end.y and want.z > 0.0:
		want.z = 0.0
	velocity = velocity.lerp(want, 1.0 - exp(-3.2 * delta))
	move_and_slide()

# ---------- the grappling hook ----------

## `hung`: where the hook holds.
func pull(to: Vector3, hung: Vector3) -> void:
	_hung = hung
	let_go()
	state = PULL
	_pull_to = to
	_timer = 0.0

func _pulled(delta: float) -> void:
	_timer += delta
	var gap := _pull_to - global_position
	# a tug, then faster and faster, and gently up to it
	var want := minf(lerpf(7.0, 36.0, smoothstep(0.0, 0.5, _timer)), 6.0 + gap.length() * 6.0)
	velocity = gap.normalized() * want
	if _timer > 0.25 and Input.is_physical_key_pressed(KEY_SPACE):      # let go, and fly on
		state = WALK
		_pull_to = Vector3.INF
		return
	var before := global_position
	move_and_slide()
	# caught under a bulge: go up and over
	var there := gap.length() < 0.45
	if before.distance_to(global_position) < want * delta * 0.4 and _timer > 0.1:
		if gap.length() < 1.9:
			there = true                         # up against it already
		else:
			velocity = Vector3(0, 18, 0)
			move_and_slide()
	if there or _timer > 3.6:
		state = WALK
		_pull_to = Vector3.INF
		velocity = Vector3(0, 5, 0)
		if owned.has("climb1"):
			# take hold of whatever you arrived at
			var into := (_hung - global_position - Vector3(0, 0.9, 0)).normalized() * 2.4      # where the hook is, first of all
			for d: Vector3 in [into, -global_basis.z * 1.2, global_basis.z * 1.2, global_basis.x * 1.2, -global_basis.x * 1.2]:
				var hit := _probe(global_position + Vector3(0, 0.9, 0), global_position + Vector3(0, 0.9, 0) + d)
				if not hit.is_empty() and hit.normal.y < WALKABLE and _may_hold(hit.normal):
					_grab(hit)
					return

## The ground trembling under you, `much` metres at most. Smooth, so that it shakes
## the picture without tearing it.
func quiver(much: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	camera.h_offset = much * (0.6 * sin(t * 23.0) + 0.4 * sin(t * 37.0 + 1.0))
	camera.v_offset = much * (0.6 * sin(t * 29.0 + 2.0) + 0.4 * sin(t * 41.0))
