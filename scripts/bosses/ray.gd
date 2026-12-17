extends Titan
## A crest can be reflected by dashing against its flow. Swimming with the
## current or dodging in place won't reflect it. Ripples warn of the next breach.
const BREACH := &"breach"
const SPLASH := &"splash"
const RISE := &"rise"
const SURGE := &"surge"
const RETURN := &"return"
var axis := Vector2.RIGHT
var crest := -208.0
var span := 208.0
var pools: Array[Vector2] = []
var _round := 0
var _return_from := Vector2.ZERO
var _origin := Vector2.ZERO


func _init() -> void:
	hue = Crystals.Hue.TIDE
	body = Vector2(0, -26)


func configure_trial() -> void:
	required = 3


func begin_pattern() -> void:
	_round += 1
	axis = [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN][(_round - 1) % 4]
	if trial and broken == 2:
		axis = Vector2(1, 1).normalized()
	span = 205 if axis.x != 0 else 114
	crest = -span
	_origin = body
	pools = [feet()]
	if broken > 0:
		pools.append(feet() + axis.orthogonal() * 54)
		pools.append(feet() - axis.orthogonal() * 54)
	Fx.sound(self, "surf")
	enter(BREACH, 0.92, "離開水柱的落點", 4)


func _instruction() -> String:
	if axis.x != 0 and axis.y != 0:
		return "向左上衝刺穿過斜浪"
	if axis.x != 0:
		return "向左衝刺穿過浪頭" if axis.x > 0 else "向右衝刺穿過浪頭"
	return "向下衝刺穿過浪頭" if axis.y < 0 else "向上衝刺穿過浪頭"


func advance(delta: float) -> void:
	match phase:
		BREACH:
			body = _origin.lerp(-axis * span * 0.58 + Vector2(0, -16), progress())
			if time >= duration:
				Fx.sound(self, "blast")
				enter(SPLASH, 0.23, "水柱湧出", 5)
		SPLASH:
			for p in pools:
				if feet().distance_to(p) <= 28:
					harm(p)
			if time >= duration:
				enter(RISE, 0.94, _instruction(), 4)
				Fx.sound(self, "lock")
		RISE:
			if time >= duration:
				Fx.sound(self, "surf")
				enter(SURGE, 2 * span / (170.0 if broken == 0 else 196.0), _instruction())
		SURGE:
			var old := crest
			crest = minf(span, old + delta * 2 * span / duration)
			var distance := feet().dot(axis)
			if distance >= old - 10 and distance <= crest + 10:
				if hero.state == Player.State.DASH and hero.facing.dot(axis) < -0.45:
					hero.danger(position + axis * crest)
					_return_from = feet()
					success(_return_from)
					_origin = body
					enter(RETURN, 0.55, "逆流　浪潮反彈", 5)
					return
				harm(axis * crest)
			if time >= duration:
				begin_pattern()
		RETURN:
			body = _origin.lerp(Vector2(0, -23), progress())
			if time >= duration:
				if broken >= required:
					expose(body + Vector2(0, 8), 3.1)
				else:
					begin_pattern()


func recover() -> void:
	broken = required - 1
	begin_pattern()


func draw_attack() -> void:
	if phase in [BREACH, SPLASH]:
		for p in pools:
			if phase == BREACH:
				warning(p, 28, progress())
			else:
				surface.draw_circle(p, 28, PaletteLib.shade(hue))
				surface.draw_arc(p, 28, 0, TAU, 24, WHITE, 2)
				for j in 6:
					var start := p + Vector2(j * 8 - 20, 0)
					surface.draw_line(start, start - Vector2(3, 18 + 10 * sin(clock * 7 + j)), pigment, 4)
	if phase in [RISE, SURGE]:
		var side := axis.orthogonal()
		var at := axis * crest
		var length := 104 if axis.y == 0 else 196
		# The white foam sits on the damage plane. The dark wake breaks up
		# behind it; thin spray flecks point down-current.
		for i in range(-length, length, 3):
			var p := at + side * i
			var curl := sin(clock * 9 + i * 0.16)
			var ripple := sin(i * 2.61 + clock * 13)
			var edge := roundf(curl * 3 + ripple * 2)
			var depth := roundf(16 + sin(clock * 5 + i * 0.09) * 8 + ripple * 5)
			surface.draw_line(p - axis * depth, p, PaletteLib.shade(hue), 3)
			surface.draw_line(p - axis * (depth * 0.7), p + axis * edge, Color("127990"), 3)
			surface.draw_line(p - axis * (6 - ripple * 4), p + axis * edge, pigment, 3)
			surface.draw_line(p + axis * edge, p + axis * (edge + 3), WHITE, 3)
			if ripple > 0.4:
				var spray := p + axis * (edge + 6 + ripple * 4)
				surface.draw_rect(Rect2(spray.round(), Vector2(2, 2)), WHITE)
			if curl > 0.55:
				surface.draw_line(p - axis * (depth+2), p - axis * (depth+6), pigment, 1)
		for j in range(-1, 2):
			var point := at + axis * 23 + side * j * 57
			surface.draw_polyline(PackedVector2Array([point - axis*7 + side*6, point, point - axis*7 - side*6]), WHITE, 2)
		# A hollow chevron at the player's feet always points into the water.
		var tip := feet() - axis * 27
		surface.draw_polyline(PackedVector2Array([tip + axis*8 + side*6, tip, tip + axis*8 - side*6]), pigment, 3)
	if phase == RETURN:
		var p := _return_from.lerp(body, progress())
		surface.draw_arc(p, 23, 0, TAU, 16, WHITE, 2)
		diamond(p, 15, pigment)
