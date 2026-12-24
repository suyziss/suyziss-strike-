extends CharacterBody3D

var health := 100
var move_phase := 0.0
var target: Node3D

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
	if not is_instance_valid(target):
		return
	move_phase += delta
	var offset := target.global_position - global_position
	var flat := Vector3(offset.x, 0, offset.z)
	if flat.length() > 7.0:
		var direction := flat.normalized()
		velocity.x = direction.x * 2.1
		velocity.z = direction.z * 2.1
	else:
		velocity.x = sin(move_phase * 1.4) * 0.7
		velocity.z = cos(move_phase * 1.4) * 0.7
	velocity.y -= 18.0 * delta
	move_and_slide()
	look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)

func take_hit() -> void:
	health -= 34
	if health <= 0:
		queue_free()
