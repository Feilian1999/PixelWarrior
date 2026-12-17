class_name Shapes
## Tiny helpers to build collision shapes in code.


static func circle(radius: float, pos := Vector2.ZERO) -> CollisionShape2D:
	var s := CircleShape2D.new()
	s.radius = radius
	var cs := CollisionShape2D.new()
	cs.shape = s
	cs.position = pos
	return cs


static func rect(size: Vector2, pos := Vector2.ZERO) -> CollisionShape2D:
	var s := RectangleShape2D.new()
	s.size = size
	var cs := CollisionShape2D.new()
	cs.shape = s
	cs.position = pos
	return cs
