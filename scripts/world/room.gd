class_name Room
extends Node2D
## One combat room: tilemap built from an ASCII layout, wave spawning, and the
## world-restore progression (faded -> partly colored while fighting -> full color on clear).

signal wave_started(wave: int, total: int)
signal cleared

const TILE := 16
const TILES_TEXTURE := "res://assets/tiles/tiles_ruins_index.png"

# atlas coords in tiles_ruins (4 x 2)
const FLOOR := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
const FLOOR_WEIGHTS := [10, 8, 2, 1]
const WALL_TOP := Vector2i(0, 1)
const WALL_FACE := [Vector2i(1, 1), Vector2i(2, 1)]
const PILLAR := Vector2i(3, 1)

# '#' wall, '.' floor, 'P' pillar. 30 x 16 tiles = 480 x 256 px.
const LAYOUT := [
	"##############################",
	"##############################",
	"#............................#",
	"#............................#",
	"#.....P..............P.......#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#.....P..............P.......#",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]

const WAVES := [
	{"husk": 3},
	{"husk": 2, "wisp": 2},
	{"husk": 3, "wisp": 3},
]
const WORLD_RESTORE_PER_LEVEL := 0.12
const WORLD_RESTORE_COMBAT_MAX := 0.6

var tiles: TileMapLayer
var entities: Node2D
var wave := 0
var alive := 0
var is_cleared := false
var _restore_tween: Tween


func _ready() -> void:
	_build_tiles()
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	Run.colors_changed.connect(_update_world_restore)


func start() -> void:
	_next_wave()


func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c * TILE) + Vector2(TILE / 2.0, TILE / 2.0)


func is_floor(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < LAYOUT.size() and c.x >= 0 and c.x < LAYOUT[c.y].length() \
		and LAYOUT[c.y][c.x] == "."


func _build_tiles() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, Layers.WORLD)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(TILES_TEXTURE)
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var solid := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for y in 2:
		for x in 4:
			var c := Vector2i(x, y)
			src.create_tile(c)
			if y == 1:   # walls and pillar block movement
				var td := src.get_tile_data(c, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, solid)

	tiles = TileMapLayer.new()
	tiles.name = "Tiles"
	tiles.tile_set = ts
	tiles.material = PaletteLib.make("ruins", true)
	add_child(tiles)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in LAYOUT.size():
		for x in LAYOUT[y].length():
			var ch: String = LAYOUT[y][x]
			var c := Vector2i(x, y)
			var atlas: Vector2i
			match ch:
				"#":
					var below_open: bool = y + 1 < LAYOUT.size() and LAYOUT[y + 1][x] != "#"
					atlas = WALL_FACE[rng.randi() % 3 / 2] if below_open else WALL_TOP
				"P":
					atlas = PILLAR
				_:
					atlas = FLOOR[rng.rand_weighted(PackedFloat32Array(FLOOR_WEIGHTS))]
			tiles.set_cell(c, 0, atlas)


# ---- waves ----

func _next_wave() -> void:
	wave += 1
	if wave > WAVES.size():
		_clear()
		return
	wave_started.emit(wave, WAVES.size())
	var spec: Dictionary = WAVES[wave - 1]
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var used: Array[Vector2i] = []
	for kind in spec:
		for i in spec[kind]:
			alive += 1
			var cell := _pick_spawn_cell(player.position if player else Vector2.ZERO, used)
			used.append(cell)
			var marker := SpawnMarker.new()
			marker.position = cell_center(cell)
			entities.add_child(marker)
			marker.finished.connect(_spawn.bind(kind, marker.position))


func _pick_spawn_cell(avoid: Vector2, used: Array[Vector2i]) -> Vector2i:
	for attempt in 200:
		var c := Vector2i(randi_range(1, 28), randi_range(2, 14))
		if is_floor(c) and not used.has(c) and cell_center(c).distance_to(avoid) > 110.0:
			return c
	return Vector2i(2, 3)


func _spawn(kind: String, pos: Vector2) -> void:
	var e: Enemy = Husk.new() if kind == "husk" else Wisp.new()
	e.position = pos
	e.died.connect(_on_enemy_died)
	entities.add_child(e)


func _on_enemy_died(_e: Enemy) -> void:
	alive -= 1
	if alive <= 0:
		await get_tree().create_timer(1.0).timeout
		_next_wave()


func _clear() -> void:
	is_cleared = true
	_tween_restore(1.0, 2.5)
	cleared.emit()


# ---- world color ----

func _update_world_restore() -> void:
	if is_cleared:
		return
	var levels := Run.level("red") + Run.level("yellow")
	_tween_restore(minf(levels * WORLD_RESTORE_PER_LEVEL, WORLD_RESTORE_COMBAT_MAX), 1.0)


func _tween_restore(target: float, duration: float) -> void:
	if is_equal_approx(target, Run.world_restore):
		return
	if _restore_tween:
		_restore_tween.kill()
	_restore_tween = create_tween()
	_restore_tween.tween_method(Run.set_world_restore, Run.world_restore, target, duration)
