extends SceneTree
## godot --headless --path . --import && godot --headless --path . -s tests/test_game.gd
## Runs the real main scene; exit code 1 when a check fails.

const RECORDS := "user://test_records.cfg"
var _failed := 0

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	for test in [_test_font_has_every_character, _test_speed_after_level_up, _test_blades, _test_chain,
			_test_cards, _test_pause, _test_records, _test_end_screen, _test_touch_on_buttons, _test_full_run]:
		var before := _failed
		if await test.call() != true: # a script error ends a test early without a word
			_check(false, "ran to the end")
		print("%s %s" % ["ok  " if _failed == before else "FAIL", String(test.get_method()).trim_prefix("_test_")])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS))
	print("%d failed" % _failed)
	quit(1 if _failed > 0 else 0)

func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  not true: ", what)

## A quiet game: no waves, test records, muted.
func _game() -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	m.sfx.muted = true
	m.spawn_pressure = 0.0
	m.records = Records.new(RECORDS)
	return m

func _close(m: Node) -> void:
	paused = false
	Engine.time_scale = 1.0
	m.free()

func _enemy(m: Node, pos: Vector2, hp: float = 1000.0) -> Enemy:
	var e: Enemy = m._spawn_enemy(false, false)
	e.position = pos
	e.hp = hp
	e.max_hp = hp
	return e

func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _test_font_has_every_character() -> bool:
	# the embedded font is a subset; a missing character shows as a box on the web
	var font := GameFont.load_font()
	var strings := RegEx.create_from_string('"(?:[^"\\\\]|\\\\.)*"')
	var missing := {}
	for file in DirAccess.get_files_at("res://scripts"):
		if file.get_extension() != "gd" or file == "game_font.gd":
			continue
		for line in FileAccess.get_file_as_string("res://scripts/" + file).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for m in strings.search_all(line):
				for c in m.get_string():
					if c.unicode_at(0) > 126 and not font.has_char(c.unicode_at(0)):
						missing[c] = file
	_check(missing.is_empty(), "characters missing from the font: %s" % missing)
	return true

func _test_speed_after_level_up() -> bool:
	var m := _game()
	await process_frame
	m._hitstop(0.03)
	m._gain_xp(6)
	_check(m.state == m.State.LEVELUP, "level-up opened")
	await _wait(0.15)
	m._on_card_chosen(0)
	await process_frame
	_check(m.state == m.State.PLAYING, "playing again")
	_check(Engine.time_scale == 1.0, "full speed after a level-up during hitstop, not %s" % Engine.time_scale)
	_close(m)
	return true

func _test_blades() -> bool:
	var m := _game()
	m._apply_card("blade")
	m._apply_card("blade")
	_check(m.blades.count == 3, "one more blade per card")
	var near := _enemy(m, m.player.position + Vector2(92, 0))
	var far := _enemy(m, m.player.position + Vector2(300, 0))
	m.blades.rotation = 0.0
	m._update_blades(0.0)
	_check(near.hp < 1000.0, "blade hits a monster on the ring")
	var once := near.hp
	m._update_blades(0.0)
	_check(near.hp == once, "the same monster is not hit again at once")
	near.blade_cd = 0.0
	m._update_blades(0.0)
	_check(near.hp < once, "but it is hit again later")
	_check(far.hp == 1000.0, "a monster outside the ring is left alone")
	_check(m.damage_by.keys() == ["環身劍"], "damage is credited to the blades")
	_close(m)
	return true

func _test_chain() -> bool:
	var m := _game()
	m._cast_chain()
	m._apply_card("chain")
	m._cast_chain() # nobody around
	_check(m._chain_t <= 0.2, "looks again soon when nothing is in reach")
	var line: Array[Enemy] = []
	for i in range(6):
		line.append(_enemy(m, m.player.position + Vector2(150.0 * (i + 1), 0)))
	var apart := _enemy(m, m.player.position + Vector2(-440, 0))
	m._cast_chain()
	var hit := line.filter(func(e: Enemy) -> bool: return e.hp < 1000.0).size()
	_check(hit == 4 and line[3].hp < 1000.0, "level 1 jumps along four monsters, not %d" % hit)
	_check(apart.hp == 1000.0, "out of reach stays unhurt")
	m._apply_card("chain")
	m._cast_chain()
	_check(line[4].hp < 1000.0, "level 2 reaches a fifth")
	_close(m)
	return true

func _test_cards() -> bool:
	var m := _game()
	var ids := {}
	for i in range(300):
		var cards: Array = m._draw_cards()
		_check(cards.size() == 3 and cards[0]["id"] != cards[1]["id"] and cards[1]["id"] != cards[2]["id"]
			and cards[0]["id"] != cards[2]["id"], "three different cards")
		for c in cards:
			ids[c["id"]] = true
	_check(not ids.has("heal"), "no healing card at full health")
	_check(ids.size() == m.CARDS.size() - 1, "every other card can come up")
	m.hp = 10.0
	m._apply_card("dmg")
	m._gain_xp(6)
	_check(m.hud._overlay.visible and not m.hud._overlay_details.visible, "cards shown")
	m.state = m.State.PLAYING
	for card in m.CARDS:
		m._apply_card(card["id"])
	_check(m.card_counts["dmg"] == 2, "picks are counted")
	_check("攻擊強化 x2" in m._build_text(), "and listed")
	_close(m)
	return true

func _test_pause() -> bool:
	var m := _game()
	m.hud.pause_requested.emit()
	_check(paused and m.state == m.State.PAUSED, "pause button pauses")
	m.hud.resume_requested.emit()
	_check(not paused and m.state == m.State.PLAYING, "and resumes")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(m.state == m.State.PAUSED, "switching away pauses")
	m.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(m.state == m.State.PAUSED, "twice is harmless")
	m._resume()
	m._gain_xp(6)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(m.state == m.State.LEVELUP, "a level-up stays open")
	_close(m)
	return true

func _test_records() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS))
	var r := Records.new(RECORDS)
	_check(",".join(r.submit(2.0, 100.0, 50, false)) == "time,kills", "first run sets both")
	_check(",".join(r.submit(2.0, 90.0, 60, false)) == "kills", "only the better number")
	r.submit(2.0, 650.0, 900, true)
	_check(",".join(r.submit(2.0, 620.0, 10, true)) == "boss_time", "a faster boss kill is lower")
	r = Records.new(RECORDS)
	_check(r.best(2.0) == {"time": 650.0, "kills": 900, "boss_time": 620.0}, "kept between sessions")
	_check(r.best(4.0)["kills"] == 0, "each multiplier has its own")
	for text in ["not a config [", '[x2]\ntime="abc"\nkills=[]\n']:
		var f := FileAccess.open(RECORDS, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		_check(Records.new(RECORDS).best(2.0)["time"] == 0.0, "a damaged file means no records")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORDS))
	return true

func _test_end_screen() -> bool:
	var m := _game()
	m.elapsed = 65.0
	m.kills = 7
	m._damage_enemy(_enemy(m, Vector2.ZERO, 5.0), 999.0, Vector2.RIGHT, 0.0, false, "近戰")
	_check(m.damage_by["近戰"] == 5.0, "overkill is not counted")
	m._win()
	var text: String = m.hud._overlay_sub.text
	_check("用時 01:05" in text and "最多擊殺 8（新！）" in text and "最短擊敗魔王 01:05" in text, text)
	_check("近戰 100%" in m.hud._overlay_details.text, "damage shares shown")
	_close(m)
	m = _game()
	m._stress_spawn(5)
	m.kills = 9999
	m.elapsed = 5000.0
	m._win()
	_check("本場不計入" in m.hud._overlay_sub.text, "a run with spawned crowds says so")
	_check(m.records.best(m._run_pressure)["kills"] == 8, "and leaves the records alone")
	_close(m)
	m = _game()
	m._on_pressure_changed(4.0)
	m._on_pressure_changed(1.0)
	m._on_pressure_changed(4.0)
	_check(m._run_pressure == 1.0, "a run counts for its easiest setting")
	m._on_pressure_changed(2.0) # the static setting carries over to the next scene
	_close(m)
	return true

func _test_touch_on_buttons() -> bool:
	var m := _game()
	await process_frame
	await process_frame
	var stick: Joystick = m.hud.joystick
	for c in m.hud._button_row.get_children():
		_check(not stick._is_free(c.get_global_rect().get_center()), "no stick under a button")
		_check(m.get_viewport().get_visible_rect().encloses(c.get_global_rect()), "button on screen")
	_check(stick._is_free(Vector2(200, 400)), "stick elsewhere")
	_close(m)
	return true

## Ten minutes of the real loop with an automatic player that cannot die.
func _test_full_run() -> bool:
	var m := _game()
	m.set_process(false)
	m.spawn_pressure = 1.0
	m._auto_move = true
	var most := 0
	while m.elapsed < Balance.RUN_SECONDS + 20.0 and m.state != m.State.WIN:
		m.hp = m.max_hp
		m._process(0.05)
		if m.state == m.State.LEVELUP:
			m._on_card_chosen(randi() % 3)
		most = maxi(most, m.enemies.size())
	_check(m._boss_spawned, "the boss came")
	_check(m.card_counts.size() >= 10, "many different cards were picked")
	print("       %s, level %d, %d kills, at most %d monsters; %s" % [
		m._time_text(), m.level, m.kills, most, m._build_text().split("\n")[0]])
	_close(m)
	return true
