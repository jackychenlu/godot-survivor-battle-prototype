class_name Joystick
extends Control
## Floating touch joystick: touch anywhere (below the top HUD) and drag.
## Drag anywhere = virtual stick.

var vector := Vector2.ZERO
var input_enabled := true
## Screen areas (buttons) where a touch must not start the stick.
var blocked: Array[Control] = []
var _touch_id := -1
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
const RADIUS := 64.0
const DEADZONE := 8.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _input(event: InputEvent) -> void:
	if not input_enabled:
		_reset()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _touch_id == -1 and _is_free(t.position):
			_touch_id = t.index
			_base = t.position
			_knob = t.position
			vector = Vector2.ZERO
			queue_redraw()
		elif not t.pressed and t.index == _touch_id:
			_reset()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _touch_id:
			var offset := d.position - _base
			if offset.length() > RADIUS:
				offset = offset.normalized() * RADIUS
			_knob = _base + offset
			vector = offset / RADIUS if offset.length() > DEADZONE else Vector2.ZERO
			queue_redraw()

func _is_free(pos: Vector2) -> bool:
	if pos.y <= 96.0:
		return false
	for c in blocked:
		if c.get_global_rect().grow(6.0).has_point(pos):
			return false
	return true

func _reset() -> void:
	_touch_id = -1
	vector = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	if _touch_id == -1:
		# idle hint, bottom-left like the web mobile stick
		var c := Vector2(92, size.y - 92)
		draw_circle(c, 52, Color(1, 1, 1, 0.07))
		draw_arc(c, 52, 0, TAU, 40, Color(1, 1, 1, 0.18), 2.0)
		draw_circle(c, 22, Color(1, 1, 1, 0.12))
		return
	draw_circle(_base, RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(_base, RADIUS, 0, TAU, 44, Color(1, 1, 1, 0.35), 2.5)
	draw_circle(_knob, 26, Color(1, 1, 1, 0.38))
	draw_arc(_knob, 26, 0, TAU, 32, Color(1, 1, 1, 0.6), 2.0)
