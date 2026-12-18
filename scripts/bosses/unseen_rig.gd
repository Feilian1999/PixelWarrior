class_name UnseenRig
extends Node2D
## The two cheek ornaments are reachable from the floor. The hands and their
## shadows have different heights, but their ground contact is always shared
## with the collision code.
const FACE := Vector2(0, -79)
const RINGS := [Vector2(-100, -8), Vector2(100, -8)]
const REST := [Vector2(-176, -36), Vector2(176, -36)]
const INK := PaletteLib.INK

var face := VesperArt.piece(VesperArt.MASK, 0)
var hands: Array[Sprite2D] = []
var loops: Array[Sprite2D] = []
var halves: Array[Sprite2D] = []
var current := RelicLayer.new()
var invoking := -1
var breath := 0.0
var _rift := VesperArt.piece(VesperArt.MASK, 16)
var _lip := VesperArt.piece(VesperArt.MASK, 16)
var _chain_layer := Node2D.new()
var _jewels := Node2D.new()
var _shade := Node2D.new()
var _clock := 0.0
var _split := 0.0
var _returning := 0.0
var _flying := -1
var _arc := 0.0
var _hero := Vector2.ZERO
var _source := Vector2.ZERO
var _contact: Array[Vector2] = [REST[0], REST[1]]


func _ready() -> void:
	var floor_art := Sprite2D.new()
	floor_art.texture = preload("res://assets/terrain/sanctum_index.png")
	floor_art.material = PaletteLib.make("basin", true)
	add_child(floor_art)
	add_child(_shade)
	_shade.draw.connect(_floor)
	add_child(current)
	_rift.position = Vector2(0, 38)
	_rift.hide()
	add_child(_rift)
	_lip.position = _rift.position
	_lip.z_index = 2
	_lip.centered = false
	_lip.offset = Vector2(-63, 2)
	_lip.hide()
	add_child(_lip)
	add_child(face)
	for i in 2:
		var half := VesperArt.piece(VesperArt.MASK, 8+i)
		add_child(half)
		halves.append(half)
	add_child(_chain_layer)
	_chain_layer.draw.connect(_chains)
	for i in 2:
		var loop := VesperArt.piece(VesperArt.MASK, 10 + 2*i)
		add_child(loop)
		loops.append(loop)
	for i in 2:
		var hand := VesperArt.piece(VesperArt.HAND, 8*i)
		add_child(hand)
		hands.append(hand)
	add_child(_jewels)
	_jewels.draw.connect(_draw_jewels)


func open_rift(t: float) -> void:
	_rift.visible = true
	Titan.set_frame(_rift, 16 + mini(7, int(t*13)))
	# Draw just the near edge over the actor when their feet start to sink.
	_lip.visible = t > 0.50
	var tile := _rift.region_rect
	_lip.region_rect = Rect2(tile.position + Vector2(0, 65), Vector2(126, 61))


func set_face(frame: int, at: Vector2, split: float, flash: float) -> void:
	face.position = at.round()
	_split = split
	Titan.set_frame(face, 7 if split > 0 else frame)
	face.material.set_shader_parameter("flash", flash)
	for i in 2:
		halves[i].visible = split > 0
		halves[i].position = (at + Vector2((-1 if i == 0 else 1)*split*74, -split*26)).round()


func set_arm(side: int, grip: int, contact: Vector2, height: float, held: bool) -> void:
	_contact[side] = contact.round()
	var hand := hands[side]
	hand.position = (contact - Vector2(0, height)).round()
	Titan.set_frame(hand, side*8 + grip)
	loops[side].position = (RINGS[side] + Vector2((-1 if side==0 else 1)*70*_split, -16*_split)).round()
	Titan.set_frame(loops[side], 10 + 2*side + int(held))


func update_ink(clock: float, hero: Vector2, fly: int, source: Vector2, arc: float, release: float) -> void:
	_clock = clock
	_hero = hero
	_flying = fly
	_source = source
	_arc = arc
	_returning = release
	_shade.queue_redraw()
	_jewels.queue_redraw()
	_chain_layer.queue_redraw()


func _floor() -> void:
	for i in 2:
		var hand := hands[i]
		var size := clampf(1.0 - (_contact[i].y - hand.position.y)/160.0, 0.36, 1.0)
		for row in range(-10,11):
			var half := roundf(sqrt(100-row*row) * size * 4.4)
			_shade.draw_rect(Rect2(_contact[i]+Vector2(-half,row),Vector2(half*2,1)),PaletteLib.SOOT)
		# Torn root tendons remain attached to the outside of the chamber.
		var side := -1 if i==0 else 1
		for j in 4:
			var a := Vector2(side*(264+j*12), -119+j*18)
			var b := hand.position + Vector2(5*side*j,-43)
			var mid := (a+b)*0.5 + Vector2(side*24, 7*sin(_clock*2+j)-14+j*8)
			var path := PackedVector2Array([a, a.lerp(mid,0.6)+Vector2(0,-14), mid, b.lerp(mid,0.42)+Vector2(0,10), b])
			_shade.draw_polyline(path, INK, 6)
			_shade.draw_polyline(path, PaletteLib.SLATE if j%2 else PaletteLib.SOOT, 3)
			_shade.draw_polyline(path, PaletteLib.DUSK if j==1 else PaletteLib.SLATE, 1)
	for i in 4:
		var p := Vector2([-237,-142,142,237][i], -119 if i in [1,2] else -85)
		var hue := -1 if Run.stolen.has(i) else i
		VesperArt.jewel(_shade,p,hue,10)
		for n in 5:
			var q := p+Vector2(roundf(sin(n*4+i+_clock)*11),-fposmod(5.0*n+_clock*10,26))
			_shade.draw_rect(Rect2(q,Vector2(2,2)),PaletteLib.tint(hue))


func _chains() -> void:
	for i in 2:
		var from := halves[i].position if _split > 0 else face.position
		from += Vector2(-38 if i==0 else 38, 20)
		var to := loops[i].position
		VesperArt.chain(_chain_layer,from,to,14*(1-_split))
		VesperArt.chain(_chain_layer,from+Vector2(0,7),to+Vector2(0,7),24*(1-_split))


func _draw_jewels() -> void:
	if invoking == 1:
		_gather_shade()
	for i in Run.stolen.size():
		var hue: int = Run.stolen[i]
		var spot: Vector2 = hands[0].position + VesperArt.GEMS[i]
		var at := spot
		if _flying == hue:
			at = _source.lerp(spot, _arc) - Vector2(0, 56*sin(_arc*PI))
			for j in 5:
				var t := maxf(0, _arc-j*0.032)
				var q := _source.lerp(spot,t)-Vector2(0,56*sin(t*PI))
				_jewels.draw_rect(Rect2(q.round(),Vector2(3,3)),PaletteLib.tint(hue))
		if _returning > 0:
			var t := clampf(_returning / 0.68, 0, 1)
			var orbit := Vector2.RIGHT.rotated(i*PI/2+t*TAU)
			at = spot.lerp(Vector2(0,-12),t) + orbit * sin(PI*t)*82
		if _returning < 0.68:
			VesperArt.jewel(_jewels, at, hue, 6)
			if invoking == 0:
				_light_facet(i, at, hue)
	if _returning >= 0.68:
		var t := smoothstep(0.74,0.96,_returning)
		var at := Vector2(0,-12).lerp(_hero - Vector2(0,14),t).round()
		for j in range(-14,15):
			var half := roundi((14-abs(j))*0.64)
			_jewels.draw_rect(Rect2(at+Vector2(-half-1,j),Vector2(2*half+3,1)),PaletteLib.WHITE)
			_jewels.draw_rect(Rect2(at+Vector2(-half,j),Vector2(2*half+1,1)),PaletteLib.tint(mini(3,(j+14)/7)))
		_jewels.draw_line(at-Vector2(0,14),at+Vector2(0,14),PaletteLib.WHITE)

func _light_facet(i: int, at: Vector2, hue: int) -> void:
	var t := (breath - 0.21 - 0.19*i) / 0.31
	if t < 0:
		return
	# A small flare on the actual jewel, in the order the colors were lost.
	var span := 3 + roundi(11 * sin(clampf(t, 0, 1)*PI))
	_jewels.draw_line(at - Vector2(0, span), at + Vector2(0, span), PaletteLib.WHITE)
	_jewels.draw_line(at - Vector2(span/2, 0), at + Vector2(span/2, 0), PaletteLib.WHITE)
	if t <= 1:
		for j in 4:
			var p := at + Vector2(cos(j*2.4)*(4 + t*8), -t*(22 + 6*j))
			_jewels.draw_rect(Rect2(p.round(), Vector2(2, 4)), PaletteLib.tint(hue))


func _gather_shade() -> void:
	# The dark hand draws ink back up its fingers, opposite to the release
	# of sparks from the other wrist. Both motions survive desaturation.
	var palm := hands[1].position + Vector2(3, -8)
	for j in 13:
		var t := fposmod(j*0.37 + breath * 1.62, 1.0)
		var curve := Vector2(cos(j*2.11 + t*2.7)*(32 + j%4*4), 44 + j%4*8)
		var start := (palm + curve*(1.0 - t)).round()
		var end := (palm + curve*maxf(0.0, 0.83 - t)).round()
		_jewels.draw_line(start, end, INK, 3)
		_jewels.draw_line(start, end, PaletteLib.DUSK)
		_jewels.draw_rect(Rect2(end, Vector2(2, 2)), PaletteLib.STONE_LIGHT)
