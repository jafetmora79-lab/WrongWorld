extends CharacterBody3D
## First-person walking and looking.

const SPEED := 7.0
const RUN := 13.0
const JUMP := 8.0
const GRAVITY := 21.0

var camera := Camera3D.new()
var boost := 1.0  # raised by movement rewards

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
	floor_max_angle = deg_to_rad(70.0)
	floor_snap_length = 0.6

func _unhandled_input(event: InputEvent) -> void:
	# Captured mouse looks freely; without capture, drag to look.
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		rotate_y(-event.relative.x * 0.0025)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.0025, -1.45, 1.45)

func _physics_process(delta: float) -> void:
	var input := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length(1.0)
	var speed := RUN if Input.is_physical_key_pressed(KEY_SHIFT) else SPEED
	var wish := transform.basis * Vector3(input.x, 0.0, input.y) * speed
	# quick to start and stop, a little less steerable in the air
	var grip := 60.0 if is_on_floor() else 18.0
	velocity.x = move_toward(velocity.x, wish.x * boost, grip * delta)
	velocity.z = move_toward(velocity.z, wish.z * boost, grip * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP
	move_and_slide()
