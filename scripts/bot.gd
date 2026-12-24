extends CharacterBody3D
class_name StrikeBot

signal shot_fired(origin: Vector3, direction: Vector3, damage: int)
signal eliminated(bot: StrikeBot)

const MOVE_SPEED := 2.4
const ENGAGE_RANGE := 24.0
const FIRE_INTERVAL := 0.72

var health := 100
var fire_cooldown := 0.0
var strafe_phase := 0.0
var target: Node3D
var objective_position := Vector3.ZERO
var objective_active := false
var defuse_progress := 0.0
var is_dead := false

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	$CollisionShape3D.shape = capsule
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.38
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.24, 0.19)
	material.roughness = 0.68
	$Visual.mesh = mesh
	$Visual.material_override = material
	target = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	strafe_phase += delta
	if not is_instance_valid(target) or target.get("is_dead"):
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)
		velocity.y -= 18.0 * delta
		move_and_slide()
		return

	var to_player := target.global_position - global_position
	var flat_to_player := Vector3(to_player.x, 0.0, to_player.z)
	var distance_to_player := flat_to_player.length()
	var destination := target.global_position
	if objective_active and objective_position.distance_to(global_position) > 2.3:
		destination = objective_position
	var to_destination := destination - global_position
	var flat_to_destination := Vector3(to_destination.x, 0.0, to_destination.z)
	if flat_to_destination.length() > 2.0:
		var direction := _choose_path_direction(flat_to_destination.normalized())
		velocity.x = direction.x * MOVE_SPEED
		velocity.z = direction.z * MOVE_SPEED
	elif distance_to_player < 10.0:
		var strafe := Vector3(-flat_to_player.z, 0.0, flat_to_player.x).normalized()
		var sway := sin(strafe_phase * 1.7)
		velocity.x = strafe.x * sway * 1.15
		velocity.z = strafe.z * sway * 1.15
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * delta)
	velocity.y -= 18.0 * delta
	move_and_slide()

	if flat_to_player.length_squared() > 0.01:
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	if distance_to_player <= ENGAGE_RANGE and fire_cooldown <= 0.0 and _has_line_of_sight():
		fire_cooldown = FIRE_INTERVAL + randf_range(-0.12, 0.16)
		var aim_point := target.global_position + Vector3(0, 1.25, 0)
		var aim_direction := (aim_point - ($Head.global_position)).normalized()
		aim_direction = (aim_direction + Vector3(randf_range(-0.045, 0.045), randf_range(-0.035, 0.035), 0.0)).normalized()
		shot_fired.emit($Head.global_position, aim_direction, 16)

func _has_line_of_sight() -> bool:
	var eye := $Head.global_position
	var aim := target.global_position + Vector3(0, 1.1, 0)
	var query := PhysicsRayQueryParameters3D.create(eye, aim)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target

func _choose_path_direction(desired: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0, 0.9, 0)
	var candidates := [desired]
	for angle in [0.7, -0.7, 1.3, -1.3]:
		candidates.append(desired.rotated(Vector3.UP, angle).normalized())
	var best := desired
	var best_score := -INF
	for candidate in candidates:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + candidate * 2.5)
		query.exclude = [get_rid()]
		if not space.intersect_ray(query).is_empty():
			continue
		var score := candidate.dot(desired)
		if score > best_score:
			best = candidate
			best_score = score
	return best

func take_hit(damage: int = 34) -> void:
	if is_dead:
		return
	health -= damage
	if health <= 0:
		is_dead = true
		eliminated.emit(self)
		queue_free()

func set_objective(position: Vector3, active: bool) -> void:
	objective_position = position
	objective_active = active
