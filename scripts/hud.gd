class_name Hud
extends CanvasLayer
## All UI built in code (no .tscn layout) so the prototype stays diff-able.
## Runs with process_mode ALWAYS so cards/buttons work while the tree is paused.

signal card_chosen(index: int)
signal restart_requested
signal resume_requested
signal pressure_changed(multiplier: float)
signal stress_requested
signal mute_toggled
signal pause_requested

var joystick: Joystick
var _font: Font
var _xp_fill: ColorRect
var _xp_label: Label
var _hp_fill: ColorRect
var _hp_label: Label
var _timer_label: Label
var _kills_label: Label
var _perf_label: Label
var _boss_box: VBoxContainer
var _boss_fill: ColorRect
var _boss_label: Label
var _overlay: ColorRect
var _overlay_title: Label
var _overlay_sub: Label
var _card_row: HBoxContainer
var _card_buttons: Array[Button] = []
var _overlay_button: Button
var _overlay_restart: Button
var _overlay_details: Label
var _pressure_label: Label
var _mute_button: Button
var _button_row: HBoxContainer

const HP_BAR_W := 300.0
const BOSS_BAR_W := 520.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = GameFont.load_font()
	_build_top_bars()
	_build_labels()
	_build_pressure_controls()
	_build_overlay()
	joystick = Joystick.new()
	add_child(joystick)
	move_child(joystick, 0)
	joystick.blocked = [_button_row]

func _label(text: String, size_px: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _bar(parent: Control, pos: Vector2, width: float, height: float, fill: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = pos
	bg.size = Vector2(width, height)
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.color = fill
	fg.position = pos + Vector2(2, 2)
	fg.size = Vector2(width - 4, height - 4)
	parent.add_child(fg)
	return fg

func _build_top_bars() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# XP bar across the very top (anchor-driven width via resize callback)
	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0, 0, 0, 0.6)
	xp_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	xp_bg.offset_bottom = 18
	root.add_child(xp_bg)
	_xp_fill = ColorRect.new()
	_xp_fill.color = Color(0.35, 0.85, 1.0)
	_xp_fill.position = Vector2(0, 2)
	_xp_fill.size = Vector2(0, 14)
	root.add_child(_xp_fill)
	_xp_label = _label("Lv 1", 15)
	_xp_label.position = Vector2(10, 20)
	root.add_child(_xp_label)
	# HP bar top-left
	_hp_fill = _bar(root, Vector2(12, 48), HP_BAR_W, 24, Color(0.35, 0.9, 0.4))
	_hp_label = _label("", 16)
	_hp_label.position = Vector2(20, 50)
	root.add_child(_hp_label)
	_timer_label = _label("00:00", 34)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.position = Vector2(-60, 24)
	_timer_label.size = Vector2(120, 44)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_timer_label)
	_kills_label = _label("擊殺 0", 18)
	_kills_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_kills_label.position = Vector2(-60, 68)
	_kills_label.size = Vector2(120, 26)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_kills_label)
	# boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.position = Vector2(-BOSS_BAR_W * 0.5, 104)
	_boss_box.size = Vector2(BOSS_BAR_W, 44)
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_label = _label("", 17, Color(1.0, 0.75, 0.7))
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_label)
	var boss_holder := Control.new()
	boss_holder.custom_minimum_size = Vector2(BOSS_BAR_W, 16)
	_boss_box.add_child(boss_holder)
	_boss_fill = _bar(boss_holder, Vector2.ZERO, BOSS_BAR_W, 16, Color(0.95, 0.3, 0.3))

func _build_labels() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_perf_label = _label("", 17, Color(0.85, 1.0, 0.85))
	_perf_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_perf_label.position = Vector2(-332, 26)
	_perf_label.size = Vector2(320, 52)
	_perf_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_perf_label)
	var hint := _label("WASD／方向鍵移動（技能自動）・觸控拖曳搖桿・F 壓力測試 +250 怪・R 重開・Esc 暫停", 15, Color(1, 1, 1, 0.75))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -30
	hint.offset_bottom = -6
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)

func _small_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(64, 36)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.16, 0.12, 0.85)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.25, 0.35, 0.25, 0.95)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	return b

func _build_pressure_controls() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	row.position = Vector2(-532, 84)
	row.size = Vector2(520, 40)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	_pressure_label = _label("怪量 x2", 16)
	row.add_child(_pressure_label)
	for mul in [1.0, 2.0, 4.0]:
		var b := _small_button("x%d" % int(mul))
		b.pressed.connect(func() -> void: pressure_changed.emit(mul))
		row.add_child(b)
	var stress := _small_button("壓力+250")
	stress.custom_minimum_size = Vector2(96, 36)
	stress.pressed.connect(func() -> void: stress_requested.emit())
	row.add_child(stress)
	_mute_button = _small_button("音效開")
	_mute_button.custom_minimum_size = Vector2(76, 36)
	_mute_button.pressed.connect(func() -> void: mute_toggled.emit())
	row.add_child(_mute_button)
	# touch players have no Esc key
	var pause := _small_button("暫停")
	pause.pressed.connect(func() -> void: pause_requested.emit())
	row.add_child(pause)
	_button_row = row
	# otherwise a clicked button keeps the focus and Space presses it again
	for c in row.get_children():
		if c is Button:
			(c as Button).focus_mode = Control.FOCUS_NONE

func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.04, 0.02, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)
	_overlay_title = _label("", 40)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_overlay_title)
	_overlay_sub = _label("", 18, Color(1, 1, 1, 0.85))
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_overlay_sub)
	_card_row = HBoxContainer.new()
	_card_row.add_theme_constant_override("separation", 16)
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(_card_row)
	for i in range(3):
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 190)
		b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 21)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.22, 0.16, 0.97)
		sb.border_color = Color(0.65, 0.9, 0.55)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(16)
		b.add_theme_stylebox_override("normal", sb)
		var hover := sb.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.28, 0.4, 0.24, 0.99)
		hover.border_color = Color(0.9, 1.0, 0.6)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.pressed.connect(func() -> void: card_chosen.emit(i))
		_card_row.add_child(b)
		_card_buttons.append(b)
	_overlay_details = _label("", 17, Color(0.85, 0.95, 0.85))
	_overlay_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_details.custom_minimum_size = Vector2(760, 0)
	vbox.add_child(_overlay_details)
	_overlay_button = _small_button("重新開始")
	_overlay_button.custom_minimum_size = Vector2(220, 52)
	_overlay_button.add_theme_font_size_override("font_size", 22)
	_overlay_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_overlay_button)
	_overlay_restart = _small_button("重新開始（R）")
	_overlay_restart.custom_minimum_size = Vector2(220, 44)
	_overlay_restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_overlay_restart.pressed.connect(func() -> void: restart_requested.emit())
	vbox.add_child(_overlay_restart)

func set_pressure_label(mul: float) -> void:
	_pressure_label.text = "怪量 x%d" % int(mul)

func set_mute_label(muted: bool) -> void:
	_mute_button.text = "音效關" if muted else "音效開"

func update_stats(hp: float, max_hp: float, level: int, xp: int, xp_need: int,
		seconds: float, kills: int, fps: int, enemy_count: int, frame_ms: float) -> void:
	var hp_frac := clampf(hp / max_hp, 0.0, 1.0)
	_hp_fill.size.x = (HP_BAR_W - 4.0) * hp_frac
	_hp_fill.color = Color(0.35, 0.9, 0.4) if hp_frac > 0.35 else Color(0.95, 0.35, 0.3)
	_hp_label.text = "HP %d / %d" % [int(ceil(hp)), int(max_hp)]
	var view_w := get_viewport().get_visible_rect().size.x
	_xp_fill.size.x = view_w * clampf(float(xp) / float(maxi(xp_need, 1)), 0.0, 1.0)
	_xp_label.text = "Lv %d　經驗 %d / %d" % [level, xp, xp_need]
	_timer_label.text = "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]
	_kills_label.text = "擊殺 %d" % kills
	_perf_label.text = "FPS %d（%.1f ms）\n怪 %d" % [fps, frame_ms, enemy_count]

func show_boss(name_text: String, frac: float) -> void:
	_boss_box.visible = true
	_boss_label.text = name_text
	_boss_fill.size.x = (BOSS_BAR_W - 4.0) * clampf(frac, 0.0, 1.0)

func hide_boss() -> void:
	_boss_box.visible = false

func show_cards(title: String, cards: Array) -> void:
	_overlay.visible = true
	_overlay_title.text = title
	_overlay_sub.text = "選一個強化（點按或按 1／2／3）"
	_card_row.visible = true
	_overlay_button.visible = false
	_overlay_restart.visible = false
	_overlay_details.visible = false
	for i in range(3):
		var owned := int(cards[i].get("owned", 0))
		var rank := "新" if owned == 0 else "已選 %d 次" % owned
		_card_buttons[i].text = "%s\n%s\n\n%s" % [cards[i]["name"], rank, cards[i]["desc"]]
	joystick.input_enabled = false

func show_end(title: String, sub: String, details: String) -> void:
	_overlay.visible = true
	_overlay_title.text = title
	_overlay_sub.text = sub
	_card_row.visible = false
	_overlay_button.visible = true
	_overlay_button.text = "重新開始（R）"
	_overlay_restart.visible = false
	_set_details(details)
	_disconnect_overlay_button()
	_overlay_button.pressed.connect(func() -> void: restart_requested.emit())
	joystick.input_enabled = false

func show_pause(sub: String, details: String) -> void:
	_overlay.visible = true
	_overlay_title.text = "暫停"
	_overlay_sub.text = sub
	_card_row.visible = false
	_overlay_button.visible = true
	_overlay_button.text = "繼續（Esc）"
	_overlay_restart.visible = true
	_set_details(details)
	_disconnect_overlay_button()
	_overlay_button.pressed.connect(func() -> void: resume_requested.emit())
	joystick.input_enabled = false

func _set_details(text: String) -> void:
	_overlay_details.text = text
	_overlay_details.visible = text != ""

func hide_overlay() -> void:
	_overlay.visible = false
	joystick.input_enabled = true

func _disconnect_overlay_button() -> void:
	for c in _overlay_button.pressed.get_connections():
		_overlay_button.pressed.disconnect(c["callable"])
