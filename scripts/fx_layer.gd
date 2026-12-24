class_name FxLayer
extends Node2D
## Transient vector effects: melee slash arcs, nova/meteor rings, telegraphs,
## chain lightning.
## Kept in one node with one _draw so effect count does not add draw calls
## per effect beyond this layer.

var _slashes: Array = [] # {pos, dir_angle, reach, arc, t, ttl, color}
var _rings: Array = [] # {pos, radius, t, ttl, color, width}
var _telegraphs: Array = [] # {pos, radius, t, ttl}
var _bolts: Array = [] # {points, t, ttl, color}

func slash(pos: Vector2, dir: Vector2, reach: float, arc_deg: float, color: Color) -> void:
	_slashes.append({
		"pos": pos, "angle": dir.angle(), "reach": reach,
		"arc": deg_to_rad(arc_deg), "t": 0.0, "ttl": 0.16, "color": color,
	})

func ring(pos: Vector2, radius: float, color: Color, ttl: float = 0.32, width: float = 7.0) -> void:
	_rings.append({"pos": pos, "radius": radius, "t": 0.0, "ttl": ttl, "color": color, "width": width})

func telegraph(pos: Vector2, radius: float, ttl: float) -> void:
	_telegraphs.append({"pos": pos, "radius": radius, "t": 0.0, "ttl": ttl})

## Lightning through `points`, with a few kinks between each pair.
func bolt(points: PackedVector2Array, color: Color, ttl: float = 0.2) -> void:
	if points.size() < 2:
		return
	var path := PackedVector2Array([points[0]])
	for i in range(1, points.size()):
		var from := points[i - 1]
		var to := points[i]
		var side := (to - from).normalized().orthogonal()
		for k in range(1, 5):
			path.append(from.lerp(to, k / 5.0) + side * randf_range(-11.0, 11.0))
		path.append(to)
	_bolts.append({"points": path, "t": 0.0, "ttl": ttl, "color": color})

func clear_all() -> void:
	_slashes.clear()
	_rings.clear()
	_telegraphs.clear()
	_bolts.clear()
	queue_redraw()

func _process(delta: float) -> void:
	if _slashes.is_empty() and _rings.is_empty() and _telegraphs.is_empty() and _bolts.is_empty():
		return
	for list in [_slashes, _rings, _telegraphs, _bolts]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["t"] = float(list[i]["t"]) + delta
			if float(list[i]["t"]) >= float(list[i]["ttl"]):
				list.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for tg in _telegraphs:
		var frac: float = float(tg["t"]) / float(tg["ttl"])
		var pos: Vector2 = tg["pos"]
		var r: float = tg["radius"]
		draw_circle(pos, r, Color(1.0, 0.25, 0.2, 0.13))
		draw_circle(pos, r * frac, Color(1.0, 0.3, 0.2, 0.22))
		draw_arc(pos, r, 0, TAU, 48, Color(1.0, 0.35, 0.25, 0.8), 2.5)
	for s in _slashes:
		var frac: float = float(s["t"]) / float(s["ttl"])
		var alpha := (1.0 - frac) * 0.75
		var pos: Vector2 = s["pos"]
		var reach: float = s["reach"] * (0.75 + 0.25 * frac)
		var half_arc: float = float(s["arc"]) * 0.5
		var sweep: float = float(s["angle"]) - half_arc + float(s["arc"]) * frac
		# filled wedge behind the sweeping edge
		var pts := PackedVector2Array()
		pts.append(pos)
		var steps := 18
		for i in range(steps + 1):
			var a: float = float(s["angle"]) - half_arc + float(s["arc"]) * float(i) / float(steps)
			pts.append(pos + Vector2(cos(a), sin(a)) * reach)
		var col: Color = s["color"]
		draw_colored_polygon(pts, Color(col, alpha * 0.35))
		draw_arc(pos, reach, float(s["angle"]) - half_arc, float(s["angle"]) + half_arc, 32,
			Color(1, 1, 1, alpha), 5.0)
		draw_line(pos, pos + Vector2(cos(sweep), sin(sweep)) * reach, Color(1, 1, 1, alpha * 0.9), 3.0)
	for r in _rings:
		var frac: float = float(r["t"]) / float(r["ttl"])
		var ease := 1.0 - pow(1.0 - frac, 3.0)
		var col: Color = r["color"]
		var radius: float = float(r["radius"]) * ease
		draw_arc(r["pos"], radius, 0, TAU, 56, Color(col, (1.0 - frac) * 0.85),
			float(r["width"]) * (1.0 - frac * 0.6))
		draw_circle(r["pos"], radius, Color(col, (1.0 - frac) * 0.10))
	for b in _bolts:
		var fade: float = 1.0 - float(b["t"]) / float(b["ttl"])
		draw_polyline(b["points"], Color(b["color"], fade * 0.35), 11.0)
		draw_polyline(b["points"], Color(b["color"], fade * 0.9), 4.5)
		draw_polyline(b["points"], Color(1, 1, 1, fade), 1.8)
