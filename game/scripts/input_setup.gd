extends Node
## Registers the input actions in code so keyboard and gamepad work out of the box.

const COURSES := ["res://scenes/level_1.tscn", "res://scenes/level_2.tscn", "res://scenes/test_level.tscn"]


func _enter_tree() -> void:
	_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_action("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_action("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_action("grapple", [KEY_E, KEY_SHIFT], [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER])
	_action("grab", [KEY_F, KEY_CTRL], [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER])
	_action("restart", [KEY_R], [JOY_BUTTON_BACK])
	_action("switch_level", [KEY_F1], [])
	_action("confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])


## F1 goes on to the next course: the levels in order, then the test course.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("switch_level"):
		var current := get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
		get_tree().change_scene_to_file(COURSES[(COURSES.find(current) + 1) % COURSES.size()])


func _action(action: String, keys: Array, buttons: Array, axis: int = -1, axis_value: float = 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.4)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
	for button in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)
	if axis >= 0:
		var ev := InputEventJoypadMotion.new()
		ev.axis = axis
		ev.axis_value = axis_value
		InputMap.action_add_event(action, ev)
