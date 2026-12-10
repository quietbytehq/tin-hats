extends Node
## Registers every input action in code, so keyboard, mouse and gamepad
## bindings live in one place.

const TRIGGER_DEADZONE := 0.4
const STICK_DEADZONE := 0.2


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add(&"fire", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)], TRIGGER_DEADZONE)
	_add(&"zoom", [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)], TRIGGER_DEADZONE)
	_add(&"cover_left", [_key(KEY_A), _key(KEY_LEFT), _pad(JOY_BUTTON_LEFT_SHOULDER), _pad(JOY_BUTTON_DPAD_LEFT)])
	_add(&"cover_right", [_key(KEY_D), _key(KEY_RIGHT), _pad(JOY_BUTTON_RIGHT_SHOULDER), _pad(JOY_BUTTON_DPAD_RIGHT)])
	_add(&"reload", [_key(KEY_R), _pad(JOY_BUTTON_X)])
	_add(&"weapon_next", [_key(KEY_E), _mouse(MOUSE_BUTTON_WHEEL_DOWN), _pad(JOY_BUTTON_Y)])
	_add(&"weapon_prev", [_mouse(MOUSE_BUTTON_WHEEL_UP)])
	_add(&"weapon_1", [_key(KEY_1)])
	_add(&"weapon_2", [_key(KEY_2)])
	_add(&"weapon_3", [_key(KEY_3)])
	_add(&"deploy_1", [_key(KEY_F), _pad(JOY_BUTTON_DPAD_UP)])
	_add(&"deploy_2", [_key(KEY_G), _pad(JOY_BUTTON_DPAD_DOWN)])
	_add(&"pause", [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)])
	_add(&"confirm", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _pad(JOY_BUTTON_A)])
	_add(&"back", [_key(KEY_Q), _pad(JOY_BUTTON_B)])
	_add(&"look_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)], STICK_DEADZONE)
	_add(&"look_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)], STICK_DEADZONE)
	_add(&"look_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)], STICK_DEADZONE)
	_add(&"look_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)], STICK_DEADZONE)


func _add(action: StringName, events: Array, deadzone: float = 0.5) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, deadzone)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
