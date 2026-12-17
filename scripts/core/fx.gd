class_name Fx
## Game-feel helpers: hitstop and screen shake.

static var _hitstops := 0   # overlapping hitstops; time resumes when the last one ends


static func hitstop(duration := 0.05) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_hitstops += 1
	Engine.time_scale = 0.05
	await tree.create_timer(duration, true, false, true).timeout
	_hitstops = maxi(_hitstops - 1, 0)
	if _hitstops == 0:
		Engine.time_scale = 1.0


static func shake(amount: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_viewport().get_camera_2d()
	if cam and cam.has_method("add_trauma"):
		cam.add_trauma(amount)
