class_name Room
extends Node2D
## A continuous valley. Encounters are opt-in at the sleeping titans.
signal notice(title: String, detail: String)
signal defeated
signal shifted
signal cleared(hue: int, first: bool, trial: bool)

const FINAL := Crystals.UNSEEN
const FADE_COOLDOWN := 0.33
const GIANT := preload("res://scripts/bosses/unseen.gd")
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
var echo := ColorEcho.new()
var mirrors: MirrorLand
var _cooldown := 0.0
var boss: Titan
var active := -1
var trial := false
var site := -1
var spring := -1
var memory := -1


func _ready() -> void:
	add_child(terrain)
	add_child(air)
	add_child(effects)
	add_child(echo)
	player.position = Basin.SPAWN
	player.cast_created.connect(_on_cast)
	player.died.connect(func(): defeated.emit())
	add_child(player)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0, _cooldown - delta)
	if player.state == Player.State.VAULT or locked():
		return
	if Input.is_action_just_pressed("fade") and Run.knows_fade() and _cooldown <= 0 and player.hp > 0:
		echo.capture(player)
		Run.set_faded(not Run.faded)
		_cooldown = FADE_COOLDOWN
	if active >= 0 or mirrors:
		return
	site = Basin.closest(player.position, Basin.SITES, 48.0 if Run.weapon < 0 else 74.0)
	spring = Basin.closest(player.position, Basin.SPRINGS, 23.0)
	memory = Basin.closest(player.position, Basin.MEMORIES, 35.0)
	if player.state != Player.State.MOVE:
		return
	var use := Input.is_action_just_pressed("interact")
	if use and at_descent():
		_descend()
		return
	if Run.weapon < 0 and site == 0 and (use or player.position.distance_to(Basin.SEED) < 24):
		Run.take_seed()
		Fx.burst(effects, Basin.SEED, PaletteLib.RED)
		Fx.sound(self, "win")
		var g := GameInput.glyph
		var controls := "%s 攻擊／蓄力　%s 衝刺　%s 雙晶　%s 地圖" % [g.call("attack"), g.call("dash"), g.call("socket"), g.call("atlas")]
		if GameInput.touch:
			controls = "斬 攻擊／蓄力　衝 衝刺　點左上水晶 雙晶　點右上 地圖"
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
			notice.emit("三段記憶", "迎戰地上守護者時可抵擋一次傷害")
		else:
			notice.emit("拾回記憶　%d／3" % Run.echoes.size(), Basin.REMNANTS[memory])
	elif site >= 0:
		if Run.chapter == Run.Chapter.RETURN:
			notice.emit("古樹之下", "深處仍有一雙眼睛，望向失色之谷。")
		elif Run.can_challenge(site):
			challenge(site)
		elif Run.weapon < 0:
			notice.emit("尚未甦醒", "先回初始之地拾取赤燼")
		else:
			notice.emit("殘缺的王冠", "尋回日金、潮青與暮紫，再回到這裡")


func challenge(id: int, flawless := false) -> void:
	if active >= 0 or mirrors or not Run.can_challenge(id):
		return
	_clear_casts()
	echo.erase()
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


func _on_cast(cast: WeaponCast) -> void:
	if boss and boss.phase != Titan.FALL:
		cast.swept.connect(boss.receive_sweep.bind(cast.position - boss.position))


func _on_felled() -> void:
	var hue := active
	if hue == FINAL:
		_remove_giant()
		Run.fuse()
		_surface()
		for i in 4:
			Fx.burst(effects, Basin.SEED+Vector2.RIGHT.rotated(i*PI/2)*35, PaletteLib.tint(i))
		cleared.emit(FINAL, true, false)
		return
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
	echo.erase()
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
	if active == FINAL and Run.chapter == Run.Chapter.REMATCH:
		_remove_giant()
		Run.leave_depths()
		_descend()
	elif active >= 0 and active != FINAL:
		var hue := active
		var was_trial := trial
		_leave()
		challenge(hue, was_trial)


func retreat() -> void:
	if locked():
		return
	if active == FINAL:
		_remove_giant()
		Run.leave_depths()
		_surface()
	elif active >= 0:
		_leave()


func travel(id: int) -> void:
	if active >= 0 or mirrors or not Crystals.ALL.has(id) or (id != 0 and not Run.defeated.has(id)):
		return
	_clear_casts()
	echo.erase()
	player.place(Basin.SITES[id] + Vector2(0, 58))
	Fx.burst(effects, player.position, PaletteLib.tint(id))
	Fx.sound(self, "lift")
	notice.emit(Crystals.PLACES[id], "循著已復甦的光返回")


func locked() -> bool:
	return boss != null and (boss.phase in [Titan.FALL, GIANT.DROP] or
		(active == FINAL and Run.chapter == Run.Chapter.THEFT and Run.crystals.is_empty()))


func fade_charge() -> float:
	return 1.0 - _cooldown / FADE_COOLDOWN


func at_descent() -> bool:
	return Run.chapter in [Run.Chapter.ROOTS, Run.Chapter.RETURN] and player.position.distance_to(Basin.DESCENT) <= 49


func _descend() -> void:
	if not Run.enter_depths():
		return
	_clear_casts()
	echo.erase()
	_cooldown = 0
	site = -1
	memory = -1
	spring = -1
	active = FINAL
	trial = false
	air.visible = false
	terrain.visible = false
	player.place(Basin.DEPTHS + Vector2(0,94), true, Basin.DEPTHS)
	var giant := GIANT.new()
	giant.hero = player
	giant.echo = echo
	giant.position = Basin.DEPTHS
	giant.exiled.connect(_to_mirrors)
	giant.felled.connect(_on_felled)
	boss = giant
	add_child(boss)
	move_child(boss, effects.get_index())
	move_child(player, -1)
	shifted.emit()


func _remove_giant() -> void:
	_clear_casts()
	echo.erase()
	boss.set_physics_process(false)
	boss.hide()
	boss.queue_free()
	boss = null
	active = -1
	player.visible = true
	player.set_physics_process(true)


func _to_mirrors() -> void:
	_remove_giant()
	Run.enter_mirrors()
	mirrors = MirrorLand.new()
	mirrors.hero = player
	mirrors.echo = echo
	mirrors.position = Basin.DEPTHS
	mirrors.learned.connect(_learned)
	mirrors.escaped.connect(_ascend)
	player.place(Basin.DEPTHS + MirrorLand.START)
	add_child(mirrors)
	move_child(mirrors, effects.get_index())
	shifted.emit()
	notice.emit("失落之地", "水中留下的，是上一瞬的你。")


func _learned() -> void:
	var key := "點「褪」或「復」切換世界" if GameInput.touch else GameInput.glyph("fade") + "　褪色／復色"
	notice.emit("領悟褪色", "黑白水晶　　" + key)


func _ascend() -> void:
	mirrors.queue_free()
	mirrors = null
	Run.return_from_mirrors()
	_surface()
	Fx.sound(self, "lift")
	notice.emit("重返古樹", "樹根深處，傳來巨人的呼吸。")


func _surface() -> void:
	_clear_casts()
	echo.erase()
	_cooldown = 0
	terrain.visible = true
	air.visible = true
	terrain.set_active(-1)
	player.place(Basin.SEED + Vector2(0,58))
	shifted.emit()


func prompt() -> String:
	var use := GameInput.glyph("interact")
	if mirrors:
		return ""
	if at_descent():
		return use + ("　再會無相" if Run.knows_fade() else "　走下古樹的階梯")
	if spring >= 0:
		return GameInput.glyph("dash") + "　乘風越過斷崖"
	if memory >= 0:
		return use + ("　重讀石碑" if Run.echoes.has(memory) else "　拾回記憶")
	if Run.weapon < 0:
		if site == 0:
			return use + "　拾起赤燼水晶"
		return GameInput.glyph("move") + "　移動"
	if site >= 0:
		if Run.chapter == Run.Chapter.RETURN:
			return "古樹之下" if site == 0 else ""
		if site == 0 and not Run.can_challenge(site):
			return "三座遺跡　%d／3　　" % Run.defeated.size() + GameInput.glyph("atlas") + " 查看地圖"
		if Run.defeated.has(site):
			return use + " 再戰" + Crystals.TITLES[site] + "　　 " + GameInput.glyph("restart") + " 無傷試煉"
		return use + "　喚醒　" + Crystals.TITLES[site]
	return ""
