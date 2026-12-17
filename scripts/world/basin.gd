class_name Basin
## Pixel coordinates shared by landmarks, interactive sites and map pins.
## Synchronized with the native atlas by tools/basin.py.
const SITES := [Vector2(960, 734), Vector2(348, 540), Vector2(1664, 920), Vector2(1150, 225)]
const SPAWN := Vector2(960, 804)
const SEED := Vector2(960, 734)
const MEMORIES := [Vector2(555, 966), Vector2(1540, 325), Vector2(1040, 1174)]
const PINS := SITES + MEMORIES
const SPRINGS := [
	Vector2(526, 805), Vector2(530, 895), Vector2(1396, 306),
	Vector2(1468, 319), Vector2(1333, 1060), Vector2(1267, 1123),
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
	var site := closest(point, SITES, 217)
	if site >= 0:
		return Crystals.PLACES[site]
	if point.y > 935:
		return "落星岸"
	if point.x > 1320:
		return "流雲棧道"
	if point.y < 440:
		return "逐風嶺"
	return "舊日迴廊"
