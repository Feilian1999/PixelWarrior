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
	"restart": [KEY_R], "fade": [KEY_F],
}
const BUTTONS := {
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_up": JOY_BUTTON_DPAD_UP,
	"move_right": JOY_BUTTON_DPAD_RIGHT, "move_down": JOY_BUTTON_DPAD_DOWN,
	"attack": JOY_BUTTON_X, "dash": JOY_BUTTON_A, "interact": JOY_BUTTON_Y,
	"socket": JOY_BUTTON_LEFT_SHOULDER, "atlas": JOY_BUTTON_BACK,
	"swap": JOY_BUTTON_RIGHT_SHOULDER, "back": JOY_BUTTON_B, "restart": JOY_BUTTON_START,
}
const AXES := {
	"fade": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
}
## Prompt glyphs per input mode. Touch glyphs match the on-screen buttons.
const KEY_GLYPHS := {
	"move": "WASD／方向鍵", "attack": "J", "dash": "K", "interact": "E", "socket": "C",
	"atlas": "M", "swap": "Q", "back": "Esc", "restart": "R", "fade": "F",
}
const PAD_GLYPHS := {
	"move": "左搖桿", "attack": "X", "dash": "A", "interact": "Y", "socket": "LB",
	"atlas": "Back", "swap": "RB", "back": "B", "restart": "Start", "fade": "RT",
}
const TOUCH_GLYPHS := {
	"move": "左側搖桿", "attack": "斬", "dash": "衝", "interact": "觸", "socket": "晶",
	"atlas": "圖", "swap": "換", "back": "退", "restart": "試", "fade": "褪",
}
var pad := false
## Last input came from a touchscreen. Starts on for phones and tablets: a web
## browser whose main pointer is coarse. Touch laptops start in keyboard mode and
## switch on their first touch. (Godot 4.8 has no web_android feature tag.)
var touch := false


func glyph(action: String) -> String:
	if touch:
		return TOUCH_GLYPHS[action]
	return PAD_GLYPHS[action] if pad else KEY_GLYPHS[action]


func _ready() -> void:
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		touch = bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches", true))
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		if not BUTTONS.has(action):
			continue
		var button := InputEventJoypadButton.new()
		button.button_index = BUTTONS[action]
		InputMap.action_add_event(action, button)
	for action in AXES:
		var axis := InputEventJoypadMotion.new()
		axis.axis = AXES[action][0]
		axis.axis_value = AXES[action][1]
		InputMap.action_add_event(action, axis)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch = true
		pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = true
		touch = false
	elif event is InputEventKey:
		pad = false
		touch = false
	elif event is InputEventMouseButton:
		# Phones may follow a tap with a compatibility mouse click; keep touch mode.
		pad = false
