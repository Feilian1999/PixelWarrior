class_name Room
extends Node2D
## A continuous valley. Encounters are opt-in at the sleeping titans.
signal notice(title: String, detail: String)
signal defeated
signal cleared(hue: int, first: bool, trial: bool)

const TITANS := [
	preload("res://scripts/bosses/crown.gd"),
	preload("res://scripts/bosses/chimer.gd"),
	preload("res://scripts/bosses/ray.gd"),
	preload("res://scripts/bosses/moth.gd"),
]
var player := Player.new()
var terrain := Terraces.new()
var air := preload("res://scripts/world/air.gd").new()
var effects := Node2D.new()
var boss: Titan
var active := -1
var trial := false
var waypoint := -1
var trail := Trail.new()
var site := -1
var spring := -1
var memory := -1


func _ready() -> void:
	add_child(terrain)
	add_child(air)
	add_child(effects)
	player.position = Basin.SPAWN
	player.cast_created.connect(_on_cast)
	player.died.connect(func(): defeated.emit())
	add_child(player)


func _physics_process(_delta: float) -> void:
	if active >= 0 or player.state == Player.State.VAULT:
		return
	site = Basin.closest(player.position, Basin.SITES, 48.0 if Run.weapon < 0 else 74.0)
	spring = Basin.closest(player.position, Basin.SPRINGS, 23.0)
	memory = Basin.closest(player.position, Basin.MEMORIES, 35.0)
	if waypoint >= 0 and (waypoint == site or (memory >= 0 and waypoint == memory + 4)):
		waypoint = -1
	if player.state != Player.State.MOVE:
		return
	var use := Input.is_action_just_pressed("interact")
	if Run.weapon < 0 and site == 0 and (use or player.position.distance_to(Basin.SEED) < 24):
		Run.take_seed()
		Fx.burst(effects, Basin.SEED, PaletteLib.RED)
		Fx.sound(self, "win")
		var controls := "X 攻擊／蓄力　A 衝刺　LB 雙晶　Back 地圖" if GameInput.pad else "J 攻擊／蓄力　K 衝刺　C 雙晶　M 地圖"
		notice.emit("拾得赤燼", controls)
		return
	if spring >= 0 and (Input.is_action_just_pressed("dash") or use):
		player.vault(Basin.SPRINGS[spring ^ 1])
		site = -1
		spring = -1
		return
	if Run.defeated.has(site) and Input.is_action_just_pressed("restart"):
		challenge(site, true)
		return
	if not use:
		return
	if memory >= 0:
		if not Run.echoes.has(memory):
			Run.remember(memory)
			Fx.burst(effects, Basin.MEMORIES[memory], PaletteLib.JADE)
			Fx.sound(self, "note%d" % memory)
		if Run.echoes.size() == 3:
			notice.emit("三段記憶", "每次迎戰可抵擋一次傷害")
		else:
			notice.emit("拾回記憶　%d／3" % Run.echoes.size(), Basin.REMNANTS[memory])
	elif site >= 0:
		if Run.can_challenge(site):
			challenge(site)
		elif Run.weapon < 0:
			waypoint = 0
			notice.emit("尚未甦醒", "先回初始之地拾取赤燼")
		else:
			notice.emit("殘缺的王冠", "尋回日金、潮青與暮紫，再回到這裡")


func challenge(id: int, flawless := false) -> void:
	if active >= 0 or not Run.can_challenge(id):
		return
	_clear_casts()
	active = id
	trial = flawless and Run.defeated.has(id)
	air.active = id
	terrain.set_active(id)
	var center: Vector2 = Basin.SITES[id]
	player.place(center + Vector2(0, 66), true, center)
	if trial:
		player.hp = 1
		player.shield = false
	boss = TITANS[id].new()
	boss.trial = trial
	boss.hero = player
	boss.position = center
	boss.felled.connect(_on_felled)
	add_child(boss)
	move_child(boss, effects.get_index())
	move_child(player, -1)
	site = -1
	waypoint = -1


func _on_cast(cast: WeaponCast) -> void:
	if boss and boss.phase != Titan.FALL:
		cast.swept.connect(boss.receive_sweep)


func _on_felled() -> void:
	var hue := active
	var first := not Run.defeated.has(hue)
	var was_trial := trial
	_leave()
	Run.victory(hue, was_trial)
	Fx.sound(self, "win")
	for i in 6:
		Fx.burst(effects, Basin.SITES[hue] + Vector2.RIGHT.rotated(i * TAU / 6) * 57, PaletteLib.tint(hue))
	cleared.emit(hue, first, was_trial)


func _clear_casts() -> void:
	for child in get_children():
		if child is WeaponCast or child is Sprite2D:
			child.queue_free()


func _leave() -> void:
	_clear_casts()
	var at: Vector2 = Basin.SITES[active]
	boss.set_physics_process(false)
	boss.queue_free()
	boss = null
	active = -1
	trial = false
	air.active = -1
	terrain.set_active(-1)
	site = -1
	player.place(at + Vector2(0, 58))


func retry() -> void:
	if active >= 0:
		var hue := active
		var was_trial := trial
		_leave()
		challenge(hue, was_trial)


func retreat() -> void:
	if active >= 0:
		_leave()


func travel(id: int) -> void:
	if active >= 0 or not Crystals.ALL.has(id) or (id != 0 and not Run.defeated.has(id)):
		return
	_clear_casts()
	waypoint = -1
	player.place(Basin.SITES[id] + Vector2(0, 75))
	Fx.burst(effects, player.position, PaletteLib.tint(id))
	Fx.sound(self, "lift")
	notice.emit(Crystals.PLACES[id], "循著已復甦的光返回")


func prompt() -> String:
	var use := "Y" if GameInput.pad else "E"
	if spring >= 0:
		return ("A" if GameInput.pad else "K") + "　乘風越過斷崖"
	if memory >= 0:
		return use + ("　重讀石碑" if Run.echoes.has(memory) else "　拾回記憶")
	if Run.weapon < 0:
		if site == 0:
			return use + "　拾起赤燼水晶"
		return ("左搖桿" if GameInput.pad else "WASD／方向鍵") + "　走向紅光，拾起第一枚水晶"
	if site >= 0:
		if site == 0 and not Run.can_challenge(site):
			return "三座遺跡　%d／3　　" % Run.defeated.size() + ("Back" if GameInput.pad else "M") + " 查看路線"
		if Run.defeated.has(site):
			return use + " 再戰" + Crystals.TITLES[site] + "　　 " + ("Start" if GameInput.pad else "R") + " 無傷試煉"
		return use + "　喚醒　" + Crystals.TITLES[site]
	return ""
