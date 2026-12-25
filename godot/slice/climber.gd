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

enum {WALK, CLIMB, MANTLE, PULL}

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
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _timer := 0.0
var _regrab := 0.0
var _stall := 0.0
var _last := Vector3.ZERO

var _safe := Vector3.INF          # where you last stood in the open
var _look_in := 0.0
var _stuck := 0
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
	collision_mask = 1 | STONE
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
	_step_to = global_position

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

## Looking straight up from inside him, the first stone you meet is seen from behind.
func inside_stone() -> bool:
	var eye := global_position + Vector3(0, 0.9, 0)
	var ask := PhysicsRayQueryParameters3D.create(eye, eye + Vector3(0, 60, 0), STONE)
	ask.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	if hit.is_empty() or hit.get("face_index", -1) < 0:
		return false
	var body: CollisionObject3D = hit.collider       # the hit's own normal is always turned to face you
	var shape: Shape3D = body.shape_owner_get_shape(body.shape_find_owner(hit.shape), 0)
	if not shape is ConcavePolygonShape3D:
		return false
	if not _faces.has(shape):
		_faces[shape] = (shape as ConcavePolygonShape3D).get_faces()
	var faces: PackedVector3Array = _faces[shape]
	var k: int = hit.face_index * 3
	var way := (faces[k + 2] - faces[k]).cross(faces[k + 1] - faces[k])
	return (body.global_basis * way).normalized().y > 0.05

# ---------- states ----------

func _step(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	_regrab -= delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.35
		_stuck = _stuck + 1 if inside_stone() else 0
		if _stuck > 1:                           # not a corner of stone he brushed past: really in there
			_stuck = 0
			let_go()
			velocity = Vector3.ZERO
			if _safe != Vector3.INF:
				global_position = _safe
		elif _stuck == 0 and is_on_floor():
			_safe = global_position + Vector3(0, 0.1, 0)
	match state:
		WALK: _walk(delta)
		CLIMB: _climb(delta)
		MANTLE: _mantle(delta)
		PULL: _pulled(delta)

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
	var query := PhysicsRayQueryParameters3D.create(from, to, STONE)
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
		if not floor_.is_empty() and floor_.normal.y > WALKABLE:
			_start_mantle(floor_.position)
			return
	# a ledge above: pull yourself over it
	if input.y > 0.5:
		var over := centre + Vector3(0, 1.5, 0) - Vector3(normal.x, 0, normal.z).normalized() * 0.8
		var ledge := _probe(over, over + Vector3.DOWN * 1.6)
		if not ledge.is_empty() and ledge.normal.y > WALKABLE and ledge.position.y > centre.y - 0.2 \
				and _probe(centre, over).is_empty():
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

# ---------- the grappling hook ----------

func pull(to: Vector3) -> void:
	let_go()
	state = PULL
	_pull_to = to
	_timer = 0.0

func _pulled(delta: float) -> void:
	_timer += delta
	var gap := _pull_to - global_position
	velocity = gap.normalized() * 30.0
	var before := global_position
	move_and_slide()
	# caught under a bulge: go up and over
	if before.distance_to(global_position) < 0.2 and _timer > 0.1:
		velocity = Vector3(0, 18, 0)
		move_and_slide()
	if gap.length() < 1.5 or _timer > 2.5:
		state = WALK
		_pull_to = Vector3.INF
		velocity = Vector3(0, 5, 0)
		if owned.has("climb1"):
			# take hold of whatever you arrived at
			for d in [-global_basis.z, global_basis.z, global_basis.x, -global_basis.x]:
				var hit := _probe(global_position + Vector3(0, 0.9, 0), global_position + Vector3(0, 0.9, 0) + d * 1.2)
				if not hit.is_empty() and hit.normal.y < WALKABLE and _may_hold(hit.normal):
					_grab(hit)
					return

## The ground trembling under you, `much` metres at most. Smooth, so that it shakes
## the picture without tearing it.
func quiver(much: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	camera.h_offset = much * (0.6 * sin(t * 23.0) + 0.4 * sin(t * 37.0 + 1.0))
	camera.v_offset = much * (0.6 * sin(t * 29.0 + 2.0) + 0.4 * sin(t * 41.0))
