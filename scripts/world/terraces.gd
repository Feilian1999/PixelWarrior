class_name Terraces
extends Node2D
## Shoreline, stone relief and the colored canopy. The high landmarks sit on
## the far lip of a clearing so neither the player nor the weak spot is hidden.

const GROVE := preload("res://assets/terrain/grove_index.png")
const COAST := preload("res://assets/terrain/coast.tres")
const FOREST := [
	# Root positions in the terrain generator's composition coordinates, frame, pigment.
	[749, 704, 2, 0], [1142, 649, 2, 0], [772, 737, 9, 0], [1167, 769, 8, 0],
	[826, 827, 6, 0], [1139, 848, 6, 0], [884, 870, 11, 0], [1013, 871, 11, 0],
	[245, 438, 4, 1], [310, 424, 3, 1], [465, 457, 4, 1], [170, 475, 2, 1],
	[140, 530, 8, 1], [528, 478, 8, 1], [181, 626, 7, 1], [512, 624, 7, 1],
	[587, 561, 10, 1], [625, 555, 0, 1], [705, 609, 7, 1], [687, 653, 11, 1],
	[260, 712, 6, 1], [319, 741, 2, 1], [453, 732, 7, 1], [480, 934, 4, 1],
	[622, 922, 0, 1], [610, 1014, 6, 1], [364, 339, 10, 1], [495, 296, 7, 1],
	[607, 203, 3, 1], [695, 263, 2, 1], [744, 315, 7, 1],
	[801, 392, 6, 3], [899, 413, 7, 3], [887, 302, 10, 3], [835, 544, 11, 3],
	[731, 569, 1, 3], [873, 456, 6, 3], [983, 232, 6, 3],
	[1009, 163, 0, 3], [1070, 122, 1, 3], [1150, 111, 5, 3], [1230, 120, 1, 3],
	[1302, 161, 0, 3], [1354, 217, 6, 3], [1010, 303, 6, 3], [1286, 307, 6, 3],
	[1376, 224, 10, 3], [1521, 285, 0, 3], [1590, 301, 6, 3],
	[1355, 350, 2, 3], [1437, 431, 8, 3], [1481, 465, 6, 3],
	[1541, 499, 7, 2], [1661, 553, 1, 2], [1761, 577, 5, 2],
	[1760, 722, 10, 2], [1672, 752, 7, 2], [1628, 796, 5, 2], [1537, 821, 1, 2],
	[1774, 817, 8, 2], [1826, 850, 10, 2], [1885, 905, 1, 2],
	[1871, 970, 9, 2], [1468, 988, 6, 2], [1821, 1004, 6, 2],
	[1235, 790, 1, 2], [1270, 814, 10, 2], [1386, 843, 5, 2], [1301, 951, 6, 2],
	[1383, 991, 7, 2], [1205, 1117, 8, 2], [1051, 1119, 3, 2], [947, 1153, 6, 2],
	[568, 389, 1, 1], [622, 469, 7, 1], [645, 521, 11, 1], [544, 441, 8, 1],
	[601, 376, 2, 1], [620, 397, 4, 1], [708, 531, 2, 1],
	[1153, 601, 10, 3], [1198, 561, 4, 3], [1246, 604, 8, 3], [1325, 635, 4, 3],
	[1379, 596, 10, 2], [1441, 654, 2, 2], [1474, 619, 11, 2],
	[876, 1028, 7, 2], [972, 944, 0, 2], [866, 894, 6, 0],
]
var _canopies: Array[ShaderMaterial] = []
var _witness := Node2D.new()
var _stones: Array[Sprite2D] = []
var _active := -1
var _stairs := VesperArt.piece(VesperArt.MASK, 14)


func _ready() -> void:
	var floor_image := Sprite2D.new()
	floor_image.texture = preload("res://assets/terrain/basin_index.png")
	floor_image.centered = false
	floor_image.material = PaletteLib.make("basin")
	add_child(floor_image)
	var wall := StaticBody2D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var coast := CollisionShape2D.new()
	coast.shape = COAST
	wall.add_child(coast)
	add_child(wall)
	for hue in Crystals.ALL:
		_canopies.append(PaletteLib.make(Crystals.PALETTES[hue], false, 0.22))
	var shade := Node2D.new()
	add_child(shade)
	shade.draw.connect(_shadows.bind(shade))
	for item in FOREST:
		var art := Sprite2D.new()
		var frame: int = item[2]
		art.texture = GROVE
		art.region_enabled = true
		art.region_rect = Rect2((frame % 4) * 128 + 1, (frame / 4) * 128 + 1, 126, 126)
		art.material = _canopies[item[3]]
		art.position = (Vector2(item[0], item[1]) * 1.5).round() - Vector2(0, 56)
		add_child(art)
	_witness.position = Basin.SEED - Vector2(0, 90)
	add_child(_witness)
	for i in 5:
		var part := Sprite2D.new()
		part.texture = preload("res://assets/terrain/witness_index.png")
		part.region_enabled = true
		part.region_rect = Rect2(1, i * 144 + 1, 318, 142)
		part.material = _canopies[i % 4]
		_witness.add_child(part)
	for i in Crystals.ALL:
		var stone := Sprite2D.new()
		stone.texture = Titan.ART[i]
		Titan.set_frame(stone, 7)
		stone.material = PaletteLib.make(Crystals.PALETTES[i], false, 0.16)
		stone.position = Basin.SITES[i] + Vector2(0, -30)
		add_child(stone)
		_stones.append(stone)
	_stairs.position = Basin.DESCENT
	add_child(_stairs)
	Run.progress_changed.connect(_refresh)
	_refresh()


func _shadows(layer: Node2D) -> void:
	for item in FOREST:
		var p := (Vector2(item[0], item[1]) * 1.5).round()
		var w := 19 if item[2] < 7 else 10
		for y in range(0, 13):
			layer.draw_rect(Rect2(p.x - w + y * 2, p.y + y - 2, w * 2, 1), PaletteLib.SOOT)


func _refresh() -> void:
	for i in Crystals.ALL:
		var amount := 1.0 if Run.defeated.has(i) else (0.35 if Run.crystals.has(i) else 0.18)
		if Run.stolen.has(i):
			amount = 0.0
		_canopies[i].set_shader_parameter("color_restore", amount)
	set_active(_active)


func set_active(id: int) -> void:
	_active = id
	_witness.visible = id != 0
	_stairs.visible = id < 0 and Run.chapter in [Run.Chapter.ROOTS, Run.Chapter.RETURN]
	Titan.set_frame(_stairs, 15 if Run.knows_fade() else 14)
	for i in Crystals.ALL:
		_stones[i].visible = i != id and not Run.defeated.has(i) and i > 0
