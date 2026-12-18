class_name Basin
## Pixel coordinates shared by landmarks, interactive sites and map pins.
## Synchronized with the native atlas by tools/basin.py.
const MAP_SCALE := 12.0
const SITES := [Vector2(1440, 1101), Vector2(522, 810), Vector2(2496, 1380), Vector2(1725, 338)]
const SPAWN := Vector2(1440, 1171)
const SEED := Vector2(1440, 1101)
const DESCENT := SEED - Vector2(0, 37)
# The space beneath the valley lies beyond the coastline's collision mesh.
const DEPTHS := Vector2(4096, 1024)
const MEMORIES := [Vector2(832, 1449), Vector2(2310, 488), Vector2(1560, 1761)]
const PINS := SITES + MEMORIES
const SPRINGS := [
	Vector2(789, 1208), Vector2(795, 1342), Vector2(2094, 459),
	Vector2(2202, 478), Vector2(2000, 1590), Vector2(1900, 1684),
]
const REMNANTS := [
	"鐘聲沉入山谷，困住了日光。",
	"花朵記得每一個離開的人。",
	"最後的染色者，把心藏進灰燼。",
]


static func closest(point: Vector2, sites: Array, radius: float) -> int:
	var found := -1
	for i in sites.size():
		var dist := point.distance_to(sites[i])
		if dist < radius:
			radius = dist
			found = i
	return found


static func region(point: Vector2) -> String:
	var site := closest(point, SITES, 330)
	if site >= 0:
		return Crystals.PLACES[site]
	if point.y > 1402:
		return "落星岸"
	if point.x > 1980:
		return "流雲棧道"
	if point.y < 660:
		return "逐風嶺"
	return "舊日迴廊"
