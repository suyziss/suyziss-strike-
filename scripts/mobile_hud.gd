extends CanvasLayer

var actions := ["move_forward", "move_back", "move_left", "move_right", "fire", "activate", "jump"]

func _ready() -> void:
	if not OS.has_feature("android") and not OS.has_feature("ios"):
		return
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	_add_button(root, "W", "move_forward", Vector2(34, -206), Vector2(70, 62))
	_add_button(root, "A", "move_left", Vector2(0, -136), Vector2(70, 62))
	_add_button(root, "S", "move_back", Vector2(72, -136), Vector2(70, 62))
	_add_button(root, "D", "move_right", Vector2(144, -136), Vector2(70, 62))
	_add_button(root, "JUMP", "jump", Vector2(230, -86), Vector2(92, 54))
	_add_button(root, "USE", "activate", Vector2(-220, -176), Vector2(92, 58), true)
	_add_button(root, "FIRE", "fire", Vector2(-118, -108), Vector2(104, 88), true)

func _add_button(root: Control, caption: String, action: String, offset: Vector2, size: Vector2, right_side := false) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = size
	button.size = size
	button.anchor_left = 0.0 if not right_side else 1.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.modulate = Color(0.78, 0.84, 0.92, 0.78)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	root.add_child(button)
