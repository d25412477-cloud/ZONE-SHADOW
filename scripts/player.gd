extends CharacterBody3D

var touch_move := Vector2.ZERO
var sprinting := false
var look_sensitivity := 0.004
var camera: Camera3D
var gravity := 18.0

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.58, 0)
	camera.current = true
	camera.fov = 82.0
	add_child(camera)

func _physics_process(delta: float) -> void:
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A): keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D): keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W): keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S): keyboard.y += 1.0
	var input_vector := touch_move if touch_move.length() > 0.05 else keyboard
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	var speed := 6.0 if sprinting or Input.is_key_pressed(KEY_SHIFT) else 4.0
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func apply_touch_look(delta_pixels: Vector2) -> void:
	rotate_y(-delta_pixels.x * look_sensitivity)
	camera.rotate_x(-delta_pixels.y * look_sensitivity)
	camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))

func set_touch_move(value: Vector2) -> void:
	touch_move = value.limit_length(1.0)

func set_sprinting(value: bool) -> void:
	sprinting = value
