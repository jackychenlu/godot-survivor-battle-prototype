class_name Player
extends Node2D
## Player visual (geometric placeholder, pink #ffb4c8).
## Movement/stats live in Main; this node draws and animates the body.

var facing := Vector2.RIGHT
var moving := false
var bob_phase := 0.0
var hurt_flash := 0.0
var dead := false

func _process(delta: float) -> void:
	if moving and not dead:
		bob_phase += delta * 11.0
	if hurt_flash > 0.0:
		hurt_flash -= delta
	queue_redraw()

func _draw() -> void:
	var bob := sin(bob_phase) * 2.2 if moving else sin(Time.get_ticks_msec() * 0.003) * 0.8
	var col := Color(1.0, 0.706, 0.784) # #ffb4c8
	if hurt_flash > 0.0:
		col = col.lerp(Color(1, 0.25, 0.25), 0.65)
	if dead:
		col = col.darkened(0.45)
	# shadow
	_ellipse(Vector2(0, 15), 15, 5.5, Color(0, 0, 0, 0.3))
	# ears (tilt against facing for a bit of life)
	var tilt := -facing.x * 5.0
	for side in [-1.0, 1.0]:
		var base := Vector2(side * 7.0, -14.0 + bob)
		var tip := base + Vector2(tilt + side * 2.0, -26.0)
		draw_line(base, tip, col, 8.0)
		draw_circle(tip, 4.2, col)
		draw_line(base, tip, Color(1.0, 0.55, 0.68), 3.5)
	# body + head
	_ellipse(Vector2(0, 4 + bob), 14, 12, col.darkened(0.06))
	draw_circle(Vector2(0, -8 + bob), 13.5, col)
	draw_arc(Vector2(0, -8 + bob), 13.5, 0, TAU, 36, col.darkened(0.3), 2.0)
	# face toward facing
	var look := facing * 3.5
	if dead:
		for side in [-1.0, 1.0]:
			var c := Vector2(side * 5.0, -9 + bob)
			draw_line(c + Vector2(-3, -3), c + Vector2(3, 3), Color(0.15, 0.1, 0.12), 2.0)
			draw_line(c + Vector2(3, -3), c + Vector2(-3, 3), Color(0.15, 0.1, 0.12), 2.0)
	else:
		draw_circle(Vector2(-5, -9 + bob) + look, 2.1, Color(0.15, 0.1, 0.12))
		draw_circle(Vector2(5, -9 + bob) + look, 2.1, Color(0.15, 0.1, 0.12))
		draw_circle(Vector2(0, -4.5 + bob) + look, 1.6, Color(0.95, 0.45, 0.55))
	# direction tick on the ground
	draw_line(Vector2.ZERO, facing * 24.0, Color(1, 1, 1, 0.35), 3.0)

func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(28):
		var a := TAU * float(i) / 28.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
