extends CharacterBody3D
class_name StrikePlayer

signal shot_fired(origin: Vector3, direction: Vector3, damage: int)
signal health_changed(health: int, armor: int)
signal died

const SPEED := 6.2
const JUMP_VELOCITY := 4.5
const LOOK_SENSITIVITY := 0.0022
const MAGAZINE_SIZE := 30
const RELOAD_TIME := 2.2

var health := 100
var armor := 100
var ammo := MAGAZINE_SIZE
var reserve_ammo := 90
var fire_cooldown := 0.0
var reload_timer := 0.0
var is_dead := false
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
	health_changed.emit(health, armor)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
		_apply_look(event.relative)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _apply_look(relative: Vector2) -> void:
	rotate_y(-relative.x * LOOK_SENSITIVITY)
	head.rotate_x(-relative.y * LOOK_SENSITIVITY)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var loaded := mini(MAGAZINE_SIZE - ammo, reserve_ammo)
			ammo += loaded
			reserve_ammo -= loaded
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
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
	if Input.is_action_just_pressed("reload"):
		reload()
	if Input.is_action_pressed("fire") and fire_cooldown <= 0.0:
		fire()

func fire() -> void:
	if reload_timer > 0.0 or ammo <= 0:
		if ammo <= 0 and reserve_ammo > 0:
			reload()
		return
	ammo -= 1
	fire_cooldown = 0.105
	shot_fired.emit(camera.global_position, -camera.global_transform.basis.z, 34)

func reload() -> void:
	if reload_timer <= 0.0 and ammo < MAGAZINE_SIZE and reserve_ammo > 0:
		reload_timer = RELOAD_TIME

func receive_hit(damage: int) -> void:
	if is_dead:
		return
	var absorbed := mini(armor, int(ceil(float(damage) * 0.5)))
	armor -= absorbed
	health -= damage - absorbed
	health_changed.emit(maxi(0, health), armor)
	if health <= 0:
		is_dead = true
		died.emit()

func reset_for_round() -> void:
	health = 100
	armor = 100
	ammo = MAGAZINE_SIZE
	reserve_ammo = 90
	fire_cooldown = 0.0
	reload_timer = 0.0
	is_dead = false
	velocity = Vector3.ZERO
	health_changed.emit(health, armor)
