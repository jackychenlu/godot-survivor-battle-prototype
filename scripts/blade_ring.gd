class_name BladeRing
extends Node2D
## The orbiting blades around the player. Main turns them and resolves hits;
## this node only draws.

var count := 0
var orbit := 0.0

func blade_pos(index: int) -> Vector2:
	return Vector2.from_angle(rotation + TAU * float(index) / float(count)) * orbit

func _draw() -> void:
	if count <= 0:
		return
	draw_arc(Vector2.ZERO, orbit, 0, TAU, 64, Color(0.8, 0.95, 1.0, 0.16), 2.0)
	for i in range(count):
		var out := Vector2.from_angle(TAU * float(i) / float(count))
		var side := out.orthogonal()
		var c := out * orbit
		# trail behind the blade, along the circle
		for k in range(1, 7):
			var a := TAU * float(i) / float(count) - 0.07 * float(k)
			draw_circle(Vector2.from_angle(a) * orbit, 8.0 - float(k), Color(0.7, 0.92, 1.0, 0.24 - 0.035 * float(k)))
		draw_colored_polygon(PackedVector2Array([
			c + out * 19.0, c + side * 5.5 - out * 6.0, c - side * 5.5 - out * 6.0]), Color(0.86, 0.95, 1.0))
		draw_line(c - side * 9.0 - out * 6.0, c + side * 9.0 - out * 6.0, Color(1.0, 0.82, 0.35), 4.0)
		draw_line(c - out * 6.0, c - out * 15.0, Color(0.55, 0.38, 0.28), 4.0)
