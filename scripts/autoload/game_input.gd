extends Node

const KEYS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J, KEY_SPACE],
	"dash": [KEY_K, KEY_SHIFT],
	"interact": [KEY_E, KEY_ENTER],
	"socket": [KEY_TAB, KEY_C],
	"atlas": [KEY_M],
	"swap": [KEY_Q],
	"back": [KEY_ESCAPE],
	"restart": [KEY_R],
}
const BUTTONS := {
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_up": JOY_BUTTON_DPAD_UP,
	"move_right": JOY_BUTTON_DPAD_RIGHT, "move_down": JOY_BUTTON_DPAD_DOWN,
	"attack": JOY_BUTTON_X, "dash": JOY_BUTTON_A, "interact": JOY_BUTTON_Y,
	"socket": JOY_BUTTON_LEFT_SHOULDER, "atlas": JOY_BUTTON_BACK,
	"swap": JOY_BUTTON_RIGHT_SHOULDER, "back": JOY_BUTTON_B, "restart": JOY_BUTTON_START,
}
const AXES := {
	"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
}
var pad := false


func _ready() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		var button := InputEventJoypadButton.new()
		button.button_index = BUTTONS[action]
		InputMap.action_add_event(action, button)
	for action in AXES:
		var axis := InputEventJoypadMotion.new()
		axis.axis = AXES[action][0]
		axis.axis_value = AXES[action][1]
		InputMap.action_add_event(action, axis)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
