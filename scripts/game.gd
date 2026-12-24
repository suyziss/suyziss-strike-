extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BOT_SCENE := preload("res://scenes/bot.tscn")
const MOBILE_HUD := preload("res://scenes/mobile_hud.tscn")

var player: CharacterBody3D
var bots: Array[CharacterBody3D] = []
var score := {"ALPHA": 0, "OMEGA": 0}
var round_time := 100.0
var round_active := true
var hud_label: Label
var message_label: Label
var round_number := 1
var relay_progress := 0.0

func _ready() -> void:
	_build_world()
	_spawn_player()
	_spawn_bots()
	_build_hud()
	add_child(MOBILE_HUD.instantiate())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	if not round_active:
		return
	round_time -= delta
	if round_time <= 0.0:
		_finish_round("OMEGA")
	_update_hud()
	_update_relay(delta)

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.53, 0.62)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)

	_make_box("ArenaFloor", Vector3(0, -0.5, 0), Vector3(42, 1, 42), Color(0.19, 0.22, 0.25))
	_make_box("NorthWall", Vector3(0, 2, -21), Vector3(42, 4, 1), Color(0.25, 0.29, 0.33))
	_make_box("SouthWall", Vector3(0, 2, 21), Vector3(42, 4, 1), Color(0.25, 0.29, 0.33))
	_make_box("EastWall", Vector3(21, 2, 0), Vector3(1, 4, 42), Color(0.25, 0.29, 0.33))
	_make_box("WestWall", Vector3(-21, 2, 0), Vector3(1, 4, 42), Color(0.25, 0.29, 0.33))
	_make_box("CentralCoverA", Vector3(-5, 1, 0), Vector3(2, 2, 8), Color(0.34, 0.37, 0.39))
	_make_box("CentralCoverB", Vector3(6, 1, -4), Vector3(7, 2, 2), Color(0.34, 0.37, 0.39))
	_make_box("SideContainerA", Vector3(-13, 1.2, -10), Vector3(5, 2.4, 3), Color(0.35, 0.28, 0.18))
	_make_box("SideContainerB", Vector3(13, 1.2, 11), Vector3(5, 2.4, 3), Color(0.35, 0.28, 0.18))
	_make_box("RelayPlatform", Vector3(0, 0.05, 12), Vector3(5, 0.1, 5), Color(0.12, 0.38, 0.42))

func _make_box(label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.82
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 1.2, 16)
	add_child(player)
	player.shot_fired.connect(_on_player_shot)

func _spawn_bots() -> void:
	for i in range(5):
		var bot := BOT_SCENE.instantiate()
		bot.position = Vector3(-12.0 + float(i) * 6.0, 1.0, -13.0)
		bot.set_meta("team", "OMEGA")
		add_child(bot)
		bots.append(bot)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(290, 72)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 19)
	panel.add_child(hud_label)

	message_label = Label.new()
	message_label.text = "ACTIVATE THE RELAY  •  HOLD E IN THE ZONE"
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.anchor_left = 0.2
	message_label.anchor_right = 0.8
	message_label.anchor_top = 0.88
	message_label.anchor_bottom = 0.98
	message_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(message_label)

	var help := Label.new()
	help.text = "WASD MOVE  •  MOUSE LOOK  •  LMB FIRE  •  E ACTIVATE  •  ESC MENU"
	help.position = Vector2(18, 96)
	help.add_theme_font_size_override("font_size", 13)
	layer.add_child(help)

func _update_hud() -> void:
	if is_instance_valid(hud_label):
		hud_label.text = "ROUND %02d     ALPHA %d : %d OMEGA\nTIME  %02d:%02d     RELAY %d%%" % [
			round_number, score.ALPHA, score.OMEGA,
			int(round_time) / 60, int(round_time) % 60, int(relay_progress)
		]

func _update_relay(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if player.global_position.distance_to(Vector3(0, 0, 12)) < 4.0 and Input.is_action_pressed("activate"):
		relay_progress = minf(100.0, relay_progress + delta * 12.0)
		if relay_progress >= 100.0:
			_finish_round("ALPHA")

func _on_player_shot(origin: Vector3, direction: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 80.0)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider in bots:
		hit.collider.take_hit()

func _finish_round(winner: String) -> void:
	if not round_active:
		return
	round_active = false
	score[winner] += 1
	message_label.text = "%s ROUND WIN  •  PRESS ENTER FOR NEXT ROUND" % winner
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not round_active:
		_start_next_round()

func _start_next_round() -> void:
	round_number += 1
	round_time = 100.0
	relay_progress = 0.0
	round_active = true
	for bot in bots:
		if is_instance_valid(bot):
			bot.queue_free()
	bots.clear()
	_spawn_bots()
	if is_instance_valid(player):
		player.global_position = Vector3(0, 1.2, 16)
		player.health = 100
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
