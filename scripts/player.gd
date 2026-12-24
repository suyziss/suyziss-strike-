extends CharacterBody3D

signal shot_fired(origin: Vector3, direction: Vector3)

const SPEED := 6.2
const JUMP_VELOCITY := 4.5
const LOOK_SENSITIVITY := 0.0022
var health := 100
var fire_cooldown := 0.0
var head: Node3D
var camera: Camera3D

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	$CollisionShape3D.shape = capsule
	head = $Head
	camera = $Head/Camera3D
	add_to_group("player")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.35:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		head.rotate_x(-event.relative.y * LOOK_SENSITIVITY)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		head.rotate_x(-event.relative.y * LOOK_SENSITIVITY)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	if (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("jump")) and is_on_floor():
		velocity.y = JUMP_VELOCITY
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * 7.0 * delta)
		velocity.z = move_toward(velocity.z, 0, SPEED * 7.0 * delta)
	move_and_slide()
	if Input.is_action_pressed("fire") and fire_cooldown <= 0.0:
		fire_cooldown = 0.18
		shot_fired.emit(camera.global_position, -camera.global_transform.basis.z)
