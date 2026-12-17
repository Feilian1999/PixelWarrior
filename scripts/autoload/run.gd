extends Node
## State of the current run: collected colors (reset on death) and the world-restore value
## driving the global `world_restore` shader uniform.

signal colors_changed
signal world_restore_changed(value: float)

const THRESHOLDS := [3, 7, 12]   # orbs needed for color level 1 / 2 / 3

var orbs := {"red": 0, "yellow": 0}
var world_restore := 0.0


func reset() -> void:
	for c in orbs:
		orbs[c] = 0
	Engine.time_scale = 1.0
	Fx._hitstops = 0
	set_world_restore(0.0)
	colors_changed.emit()


func add_orb(color: String, n := 1) -> void:
	orbs[color] += n
	colors_changed.emit()


func level(color: String) -> int:
	var lv := 0
	for t in THRESHOLDS:
		if orbs[color] >= t:
			lv += 1
	return lv


## 0..1 progress towards the next level (1.0 when maxed).
func progress(color: String) -> float:
	var lv := level(color)
	if lv >= THRESHOLDS.size():
		return 1.0
	var lo: int = 0 if lv == 0 else THRESHOLDS[lv - 1]
	return float(orbs[color] - lo) / float(THRESHOLDS[lv] - lo)


func has_mix() -> bool:
	return level("red") >= 1 and level("yellow") >= 1


func dominant() -> String:
	return "yellow" if orbs.yellow > orbs.red else "red"


func set_world_restore(v: float) -> void:
	world_restore = clampf(v, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("world_restore", world_restore)
	world_restore_changed.emit(world_restore)
