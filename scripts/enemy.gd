class_name Enemy
extends Node2D
## One monster. Updated centrally by Main (no per-enemy _process) so a full
## screen of monsters stays cheap; this node only draws itself.

var hp := 10.0
var max_hp := 10.0
var dmg := 6.0
var xp_value := 1
var speed := 70.0
var radius := 16.0
var body_color := Color.WHITE
var mob_name := ""
var tier := 1
var elite := false
var boss := false
var alive := true
var knockback := Vector2.ZERO
var flash := 0.0 # white hit-flash timer
var wobble_phase := 0.0
var touch_cd := 0.0
var blade_cd := 0.0 # time until the orbiting blades can hit this one again

func setup(def: Dictionary, hp_mul: float, is_elite: bool, is_boss: bool) -> void:
	var t: Dictionary = Balance.MOB_TIER[int(def["tier"])]
	tier = int(def["tier"])
	mob_name = String(def["name"])
	radius = float(def["r"])
	body_color = def["color"]
	speed = float(t["speed"]) * float(def["speed"])
	dmg = float(t["dmg"])
	xp_value = int(t["xp"])
	max_hp = float(t["hp"]) * hp_mul
	elite = is_elite
	boss = is_boss
	if elite:
		max_hp *= 6.0
		radius *= 1.45
		dmg *= 1.4
		xp_value *= 12
	if boss:
		max_hp *= 18.0 # boss hp is a multiple of tier-5 base
		radius = 48.0
		dmg *= 1.6
		xp_value *= 40
		speed *= 0.95
	hp = max_hp
	alive = true
	knockback = Vector2.ZERO
	flash = 0.0
	touch_cd = 0.0
	blade_cd = 0.0
	wobble_phase = randf() * TAU
	queue_redraw()

func take_hit(amount: float, from_dir: Vector2, knock: float) -> bool:
	hp -= amount
	flash = 0.09
	if knock > 0.0:
		var resist := 1.0
		if elite:
			resist = 0.35
		if boss:
			resist = 0.08
		knockback += from_dir * knock * resist
	queue_redraw()
	if hp <= 0.0 and alive:
		alive = false
		return true
	return false

func _draw() -> void:
	# shadow
	_ellipse(Vector2(0, radius * 0.78), radius * 0.85, radius * 0.3, Color(0, 0, 0, 0.25))
	var squash := 1.0 + sin(wobble_phase) * 0.05
	var col := body_color
	if flash > 0.0:
		col = col.lerp(Color.WHITE, 0.85)
	# body
	_ellipse(Vector2.ZERO, radius, radius * 0.92 * squash, col)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, col.darkened(0.35), 2.5)
	# belly highlight
	_ellipse(Vector2(0, radius * 0.25), radius * 0.55, radius * 0.42, col.lightened(0.18))
	# eyes look toward movement (set via rotation of the whole node is avoided;
	# eyes are drawn facing down-screen, readable at survivor scale)
	var eye_y := -radius * 0.12
	var eye_x := radius * 0.34
	draw_circle(Vector2(-eye_x, eye_y), radius * 0.13, Color(0.12, 0.1, 0.12))
	draw_circle(Vector2(eye_x, eye_y), radius * 0.13, Color(0.12, 0.1, 0.12))
	draw_circle(Vector2(-eye_x + 1.5, eye_y - 1.5), radius * 0.045, Color.WHITE)
	draw_circle(Vector2(eye_x + 1.5, eye_y - 1.5), radius * 0.045, Color.WHITE)
	if elite or boss:
		# crown spikes
		for i in range(-2, 3):
			var bx := float(i) * radius * 0.3
			var pts := PackedVector2Array([
				Vector2(bx - radius * 0.14, -radius * 0.82),
				Vector2(bx, -radius * 1.25),
				Vector2(bx + radius * 0.14, -radius * 0.82),
			])
			draw_colored_polygon(pts, Color(1.0, 0.8, 0.25))
	if hp < max_hp and (elite or boss or tier >= 3):
		var w := radius * 2.0
		var frac := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-radius, -radius - 12.0, w, 5.0), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(-radius, -radius - 12.0, w * frac, 5.0), Color(0.95, 0.3, 0.3))

func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 28
	for i in range(steps):
		var a := TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
