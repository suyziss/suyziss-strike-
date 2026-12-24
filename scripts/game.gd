extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const BOT_SCENE := preload("res://scenes/bot.tscn")
const OBJECTIVE_SITE := Vector3(0, 0, 12)
const BOT_COUNT := 5
const ROUND_LENGTH := 100.0
const BOMB_LENGTH := 35.0
const ROUNDS_TO_WIN := 7

var player: StrikePlayer
var bots: Array[StrikeBot] = []
var score := {"ALPHA": 0, "OMEGA": 0}
var round_time := ROUND_LENGTH
var phase := "PLANT"
var round_number := 1
var plant_progress := 0.0
var bomb_time := BOMB_LENGTH
var defuse_progress := 0.0
var alive_bots := 0
var hud_label: Label
var message_label: Label
var health_label: Label
var ammo_label: Label
var crosshair: Label
var next_round_button: Button
var plant_site_mesh: MeshInstance3D
var plant_site_material: StandardMaterial3D

func _ready() -> void:
	_build_world()
	_spawn_player()
	_spawn_bots()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()

func _process(delta: float) -> void:
	if phase == "RESULT" or phase == "MATCH":
		return
	if phase == "PLANT":
		round_time -= delta
		if round_time <= 0.0:
			_finish_round("OMEGA", "TIME EXPIRED")
		_update_planting(delta)
	elif phase == "BOMB":
		bomb_time -= delta
		_update_defuse(delta)
		if phase == "BOMB" and bomb_time <= 0.0:
			_finish_round("ALPHA", "RELAY DETONATED")
	_update_hud()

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
	_make_box("LongCoverWest", Vector3(-12, 0.8, 3), Vector3(2, 1.6, 8), Color(0.31, 0.34, 0.36))
	_make_box("LongCoverEast", Vector3(12, 0.8, -3), Vector3(2, 1.6, 8), Color(0.31, 0.34, 0.36))
	_make_box("RelayPlatform", OBJECTIVE_SITE + Vector3(0, 0.05, 0), Vector3(5, 0.1, 5), Color(0.12, 0.38, 0.42))
	plant_site_mesh = $RelayPlatform/MeshInstance3D
	plant_site_material = plant_site_mesh.material_override as StandardMaterial3D

func _make_box(label: String, at: Vector3, size: Vector3, tint: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	var mesh := MeshInstance3D.new()
	mesh.name = "MeshInstance3D"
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
	return body

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as StrikePlayer
	player.position = Vector3(0, 1.2, 16)
	add_child(player)
	player.shot_fired.connect(_on_player_shot)
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_on_player_died)

func _spawn_bots() -> void:
	alive_bots = BOT_COUNT
	for i in range(BOT_COUNT):
		var bot := BOT_SCENE.instantiate() as StrikeBot
		bot.position = Vector3(-12.0 + float(i) * 6.0, 1.0, -13.0)
		bot.set_meta("team", "OMEGA")
		add_child(bot)
		bot.shot_fired.connect(_on_bot_shot.bind(bot))
		bot.eliminated.connect(_on_bot_eliminated)
		bots.append(bot)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(340, 92)
	layer.add_child(panel)
	var labels := VBoxContainer.new()
	panel.add_child(labels)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 19)
	labels.add_child(hud_label)
	health_label = Label.new()
	health_label.add_theme_font_size_override("font_size", 16)
	labels.add_child(health_label)
	ammo_label = Label.new()
	ammo_label.add_theme_font_size_override("font_size", 16)
	labels.add_child(ammo_label)

	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -16)
	crosshair.add_theme_font_size_override("font_size", 26)
	layer.add_child(crosshair)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.anchor_left = 0.2
	message_label.anchor_right = 0.8
	message_label.anchor_top = 0.86
	message_label.anchor_bottom = 0.94
	message_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(message_label)

	next_round_button = Button.new()
	next_round_button.text = "NEXT ROUND"
	next_round_button.anchor_left = 0.4
	next_round_button.anchor_right = 0.6
	next_round_button.anchor_top = 0.72
	next_round_button.anchor_bottom = 0.8
	next_round_button.visible = false
	next_round_button.pressed.connect(_on_next_round_pressed)
	layer.add_child(next_round_button)

	if OS.has_feature("mobile"):
		_add_mobile_controls(layer)

func _add_mobile_controls(layer: CanvasLayer) -> void:
	_add_action_button(layer, "W", "move_forward", 0.085, 0.74, 0.07, 0.1)
	_add_action_button(layer, "S", "move_back", 0.085, 0.88, 0.07, 0.1)
	_add_action_button(layer, "A", "move_left", 0.015, 0.88, 0.07, 0.1)
	_add_action_button(layer, "D", "move_right", 0.155, 0.88, 0.07, 0.1)
	_add_action_button(layer, "FIRE", "fire", 0.87, 0.77, 0.105, 0.15)
	_add_action_button(layer, "PLANT", "activate", 0.77, 0.88, 0.09, 0.1)
	_add_action_button(layer, "RELOAD", "reload", 0.88, 0.92, 0.09, 0.07)
	_add_action_button(layer, "JUMP", "ui_accept", 0.68, 0.9, 0.08, 0.09)

func _add_action_button(layer: CanvasLayer, caption: String, action: String, left: float, top: float, width: float, height: float) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = left
	button.anchor_right = left + width
	button.anchor_top = top
	button.anchor_bottom = top + height
	button.add_theme_font_size_override("font_size", 16)
	button.button_down.connect(func() -> void: Input.action_press(action))
	button.button_up.connect(func() -> void: Input.action_release(action))
	layer.add_child(button)

func _update_planting(delta: float) -> void:
	var at_site := is_instance_valid(player) and player.global_position.distance_to(OBJECTIVE_SITE) < 4.0
	if at_site and Input.is_action_pressed("activate"):
		plant_progress = minf(3.5, plant_progress + delta)
		if plant_progress >= 3.5:
			phase = "BOMB"
			bomb_time = BOMB_LENGTH
			plant_progress = 0.0
			plant_site_material.albedo_color = Color(0.75, 0.16, 0.12)
			for bot in bots:
				if is_instance_valid(bot):
					bot.set_objective(OBJECTIVE_SITE, true)
	else:
		plant_progress = maxf(0.0, plant_progress - delta * 1.5)

func _update_defuse(delta: float) -> void:
	var defuser: Node3D
	for bot in bots:
		if is_instance_valid(bot) and bot.global_position.distance_to(OBJECTIVE_SITE) < 2.3:
			defuser = bot
			break
	if is_instance_valid(defuser):
		defuse_progress += delta
		if defuse_progress >= 5.0:
			_finish_round("OMEGA", "RELAY DEFUSED")
	else:
		defuse_progress = maxf(0.0, defuse_progress - delta * 0.5)

func _update_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var clock := round_time if phase == "PLANT" else bomb_time
	var objective_text := "PLANT"
	if phase == "BOMB":
		objective_text = "BOMB"
	hud_label.text = "ROUND %02d   ALPHA %d : %d OMEGA\n%s  %02d:%02d   ENEMIES %d/%d" % [
		round_number, score.ALPHA, score.OMEGA, objective_text,
		int(clock) / 60, int(clock) % 60, alive_bots, BOT_COUNT
	]
	if is_instance_valid(player):
		health_label.text = "HEALTH %d   ARMOR %d" % [maxi(0, player.health), player.armor]
		ammo_label.text = "RIFLE   %02d / %02d%s" % [
			player.ammo, player.reserve_ammo,
			"   RELOADING" if player.reload_timer > 0.0 else ""
		]
	if phase == "PLANT":
		message_label.text = "HOLD E TO PLANT  •  %d%%" % int(plant_progress / 3.5 * 100.0) if plant_progress > 0.0 else "PLANT THE RELAY AT THE SITE  •  HOLD E"
	elif phase == "BOMB":
		message_label.text = "RELAY ARMED  •  DEFUSE %d%%" % int(defuse_progress / 5.0 * 100.0) if defuse_progress > 0.0 else "RELAY ARMED  •  HOLD THE SITE"

func _on_player_shot(origin: Vector3, direction: Vector3, damage: int) -> void:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 80.0)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider in bots:
		hit.collider.take_hit(damage)

func _on_bot_shot(origin: Vector3, direction: Vector3, damage: int, shooter: StrikeBot) -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 80.0)
	query.exclude = [shooter.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider == player:
		player.receive_hit(damage)

func _on_health_changed(health: int, armor: int) -> void:
	if is_instance_valid(health_label):
		health_label.text = "HEALTH %d   ARMOR %d" % [health, armor]

func _on_player_died() -> void:
	_finish_round("OMEGA", "YOU WERE ELIMINATED")

func _on_bot_eliminated(_bot: StrikeBot) -> void:
	alive_bots = maxi(0, alive_bots - 1)
	if alive_bots == 0 and phase == "PLANT":
		_finish_round("ALPHA", "ENEMY TEAM ELIMINATED")

func _finish_round(winner: String, reason: String) -> void:
	if phase == "RESULT" or phase == "MATCH":
		return
	score[winner] += 1
	phase = "RESULT"
	message_label.text = "%s ROUND WIN  •  %s" % [winner, reason]
	if score[winner] >= ROUNDS_TO_WIN:
		phase = "MATCH"
		message_label.text = "%s MATCH WIN  •  PRESS ENTER TO PLAY AGAIN" % winner
		next_round_button.text = "NEW MATCH"
	next_round_button.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_hud()

func _on_next_round_pressed() -> void:
	if phase == "MATCH":
		score = {"ALPHA": 0, "OMEGA": 0}
		round_number = 0
	_start_next_round()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and phase in ["RESULT", "MATCH"]:
		_on_next_round_pressed()

func _start_next_round() -> void:
	round_number += 1
	round_time = ROUND_LENGTH
	bomb_time = BOMB_LENGTH
	plant_progress = 0.0
	defuse_progress = 0.0
	phase = "PLANT"
	for bot in bots:
		if is_instance_valid(bot):
			bot.queue_free()
	bots.clear()
	plant_site_material.albedo_color = Color(0.12, 0.38, 0.42)
	_spawn_bots()
	if is_instance_valid(player):
		player.global_position = Vector3(0, 1.2, 16)
		player.reset_for_round()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	next_round_button.visible = false
	_update_hud()
