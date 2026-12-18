class_name Projectile
extends Node2D
## Pooled projectile. Main moves it and resolves hits.

var velocity := Vector2.ZERO
var dmg := 24.0
var pierce := 3
var life := 0.0
var active := false
var hit_ids: Array = [] # instance ids already hit (pierce bookkeeping)
var tint := Color(0.65, 0.9, 1.0)
var retarget_t := 0.0
var target: Node2D = null

func fire(from: Vector2, dir: Vector2, speed: float, damage: float, pierce_count: int) -> void:
	global_position = from
	velocity = dir * speed
	dmg = damage
	pierce = pierce_count
	life = 1.4
	active = true
	hit_ids.clear()
	retarget_t = 0.0
	target = null
	visible = true
	rotation = dir.angle()
	queue_redraw()

func deactivate() -> void:
	active = false
	visible = false

func _draw() -> void:
	# glow + core + tail, oriented along +X (node rotation = travel direction)
	draw_circle(Vector2.ZERO, 11.0, Color(tint, 0.22))
	draw_circle(Vector2.ZERO, 6.5, Color(tint, 0.55))
	draw_circle(Vector2(2, 0), 3.6, Color.WHITE)
	var tail := PackedVector2Array([Vector2(-4, -4.5), Vector2(-26, 0), Vector2(-4, 4.5)])
	draw_colored_polygon(tail, Color(tint, 0.4))
