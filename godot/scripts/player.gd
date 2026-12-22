extends CharacterBody3D
## First-person walking and looking, plus the movement rewards.

const SPEED := 7.0
const RUN := 13.0
const GRAVITY := 21.0

var camera := Camera3D.new()
var boost := 1.0           # walking speed, raised by movement rewards
var jump := 8.0
var glide := false         # hold Space while falling
var pull_to := Vector3.INF # set while the grappling rune is drawing you up
var frozen := false
var _pull_time := 0.0

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)
	camera.position.y = 1.65
	camera.fov = 75.0
	camera.far = 900.0
	add_child(camera)
	floor_max_angle = deg_to_rad(62.0)
	floor_snap_length = 0.6

func _unhandled_input(event: InputEvent) -> void:
	# Captured mouse looks freely; without capture, drag to look.
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		rotate_y(-event.relative.x * 0.0025)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.0025, -1.45, 1.45)

func pull(to: Vector3) -> void:
	pull_to = to
	_pull_time = 0.0

func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	if pull_to != Vector3.INF:
		_pull_time += delta
		var gap := pull_to - position
		velocity = gap.normalized() * 34.0
		var before := position
		move_and_slide()
		# caught on an overhang: go up and over
		if before.distance_to(position) < 0.2 and _pull_time > 0.1:
			velocity = Vector3(0, 20, 0)
			move_and_slide()
		if gap.length() < 1.5 or _pull_time > 2.5:
			pull_to = Vector3.INF
			velocity = Vector3(0, 6, 0)
		return
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length(1.0)
	var speed := RUN if Input.is_physical_key_pressed(KEY_SHIFT) else SPEED
	var gliding := glide and not is_on_floor() and velocity.y < -3.0 and Input.is_physical_key_pressed(KEY_SPACE)
	var wish := transform.basis * Vector3(input.x, 0.0, input.y) * speed * boost * (1.7 if gliding else 1.0)
	# quick to start and stop, a little less steerable in the air
	var grip := 70.0 if is_on_floor() else 18.0
	velocity.x = move_toward(velocity.x, wish.x, grip * delta)
	velocity.z = move_toward(velocity.z, wish.z, grip * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		if gliding:
			velocity.y = maxf(velocity.y, -3.0)
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = jump
	move_and_slide()
