extends Node2D
## Survivor Battle - Godot battle prototype.
## One arena, auto-cast skills, monster waves mirrored from the JS version's
## stage 1. Purpose: compare feel / performance / effects headroom against
## the web build before deciding on a rewrite. No town/account/party/save.

const EnemyScript := preload("res://scripts/enemy.gd")
const PlayerScript := preload("res://scripts/player.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const FxLayerScript := preload("res://scripts/fx_layer.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const HudScript := preload("res://scripts/hud.gd")
const BladeRingScript := preload("res://scripts/blade_ring.gd")
const RecordsScript := preload("res://scripts/records.gd")

static var saved_pressure := 2.0
static var saved_muted := false

enum State { PLAYING, LEVELUP, PAUSED, DEAD, WIN }
var state: State = State.PLAYING

var world: Node2D
var player: Player
var camera: Camera2D
var fx: FxLayer
var sfx: Sfx
var hud: Hud
var blades: BladeRing
var records: Records

# player stats (base from Balance, modified by cards)
var hp := Balance.PLAYER_HP
var max_hp := Balance.PLAYER_HP
var move_speed := Balance.PLAYER_SPEED
var velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var dmg_mul := 1.0
var cd_mul := 1.0
var crit_chance := 0.05
var magnet_radius := 90.0
var regen := 0.0
var projectile_count := Balance.PROJECTILE["count"]
var melee_reach := Balance.MELEE["reach"]
var nova_radius := Balance.NOVA["radius"]
var meteor_level := 0
var blade_level := 0
var chain_level := 0
var invuln := 0.0

var level := 1
var xp := 0
var pending_levels := 0
var kills := 0
var elapsed := 0.0
var spawn_pressure := 2.0
var _spawn_acc := 0.0
var _elite_timer := Balance.ELITE_EVERY
var _boss_spawned := false
var _boss: Enemy = null
var _melee_t := 0.4
var _projectile_t := 0.8
var _nova_t := 1.6
var _meteor_t := 1.0
var _chain_t := 0.6
var _meteors: Array = [] # {pos, t}
var _shake := 0.0
var _hitstop_until := 0.0
var _hud_t := 0.0
var _current_cards: Array = []
var card_counts: Dictionary = {} # card id -> times picked
var damage_by: Dictionary = {} # skill name -> damage dealt
var _run_pressure := 2.0 # lowest multiplier used this run; records go under it
var _stress_used := false # spawning a crowd by hand keeps the run out of the records

var enemies: Array = []
var _free_enemies: Array = []
var projectiles: Array = []
var gems: Array = [] # {node, value, vel}
var _free_gems: Array = []
var dmg_numbers: Array = [] # {node, life, vel}
var _free_dmg: Array = []
var particle_pool: Array = []
var _particle_idx := 0

# test / demo hooks (command line user args after `--`)
var _smoke := false
var _screenshot := false
var _stress_target := 0
var _test_t := 0.0
var _test_frames := 0
var _test_wall_start := 0
var _proc_ms_acc := 0.0
var _test_reported := false
var _auto_move := false

const CARDS := [
	{"id": "dmg", "name": "攻擊強化", "desc": "所有技能傷害 +15%"},
	{"id": "cd", "name": "施法加速", "desc": "技能冷卻 -10%"},
	{"id": "speed", "name": "疾風步", "desc": "移動速度 +10%"},
	{"id": "hp", "name": "生命泉源", "desc": "最大 HP +25 並回復 25"},
	{"id": "proj", "name": "雙重投射", "desc": "投射物 +1 發"},
	{"id": "melee", "name": "劍氣擴張", "desc": "近戰範圍 +20%、傷害 +10%"},
	{"id": "nova", "name": "衝擊波擴張", "desc": "範圍技半徑 +25%"},
	{"id": "magnet", "name": "磁力吸引", "desc": "經驗拾取範圍 +70%"},
	{"id": "crit", "name": "弱點洞察", "desc": "爆擊率 +10%（爆擊 1.8 倍）"},
	{"id": "regen", "name": "再生", "desc": "每秒回復 0.8 HP"},
	{"id": "meteor", "name": "隕石術", "desc": "解鎖／強化：定期隕石轟擊怪群"},
	{"id": "blade", "name": "環身劍", "desc": "解鎖／強化：環繞身邊的劍 +1"},
	{"id": "chain", "name": "連鎖電擊", "desc": "解鎖／強化：電擊多打 1 隻"},
	{"id": "heal", "name": "治癒之光", "desc": "立即回復 45% HP"},
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	spawn_pressure = saved_pressure
	_run_pressure = saved_pressure
	records = RecordsScript.new()
	_parse_test_args()
	_build_scene()
	hud.set_pressure_label(spawn_pressure)
	sfx.muted = saved_muted
	hud.set_mute_label(saved_muted)
	_update_hud()
	if _smoke or _screenshot or _stress_target > 0:
		_auto_move = true
		_test_wall_start = Time.get_ticks_msec()
		var n := 90
		if _screenshot:
			n = 170
		if _stress_target > 0:
			n = _stress_target
		for i in range(n):
			_spawn_enemy(false, false, randf_range(120.0, 620.0))
		if _smoke:
			# exercise kill -> gem -> xp -> level-up path immediately
			for i in range(mini(40, enemies.size())):
				_damage_enemy(enemies[i], 9999.0, Vector2.RIGHT, 0.0, false)
			_gain_xp(50)

func _parse_test_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke-test":
			_smoke = true
		elif arg == "--screenshot":
			_screenshot = true
		elif arg.begins_with("--stress="):
			_stress_target = int(arg.trim_prefix("--stress="))

func _build_scene() -> void:
	world = Node2D.new()
	world.y_sort_enabled = true
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	player = PlayerScript.new()
	player.z_index = 5
	world.add_child(player)
	blades = BladeRingScript.new()
	player.add_child(blades)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	player.add_child(camera)
	camera.make_current()

	fx = FxLayerScript.new()
	fx.z_index = 60
	fx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(fx)

	for i in range(28):
		var p := CPUParticles2D.new()
		p.amount = 16
		p.lifetime = 0.45
		p.one_shot = true
		p.explosiveness = 0.92
		p.direction = Vector2.UP
		p.spread = 180.0
		p.gravity = Vector2(0, 260)
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 210.0
		p.damping_min = 120.0
		p.damping_max = 220.0
		p.scale_amount_min = 2.0
		p.scale_amount_max = 4.5
		p.z_index = 65
		p.emitting = false
		add_child(p)
		particle_pool.append(p)

	sfx = SfxScript.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx)

	hud = HudScript.new()
	add_child(hud)
	hud.card_chosen.connect(_on_card_chosen)
	hud.restart_requested.connect(_restart)
	hud.resume_requested.connect(_resume)
	hud.pressure_changed.connect(_on_pressure_changed)
	hud.stress_requested.connect(func() -> void: _stress_spawn(250))
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.pause_requested.connect(_pause)

# ------------------------------------------------------------------ main loop

func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	var dt := minf(delta, 0.05)
	elapsed += dt
	_test_t += dt
	_test_frames += 1
	_proc_ms_acc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_update_player(dt)
	_update_spawning(dt)
	_update_enemies(dt)
	_update_skills(dt)
	_update_projectiles(dt)
	_update_gems(dt)
	_update_dmg_numbers(dt)
	_update_shake(dt)
	if regen > 0.0:
		hp = minf(max_hp, hp + regen * dt)
	if invuln > 0.0:
		invuln -= dt
		player.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.04)
	else:
		player.modulate.a = 1.0
	_hud_t -= dt
	if _hud_t <= 0.0:
		_hud_t = 0.1
		_update_hud()
	queue_redraw()
	_run_test_hooks()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_restart()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			if state == State.PLAYING:
				_pause()
			elif state == State.PAUSED:
				_resume()
		elif state == State.LEVELUP and k in [KEY_1, KEY_2, KEY_3]:
			_on_card_chosen(k - KEY_1)
		elif state == State.PLAYING and k == KEY_F:
			_stress_spawn(250)
		elif k == KEY_M:
			_on_mute_toggled()

func _notification(what: int) -> void:
	# switching to another app or browser tab must not cost the run
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if hud != null and not _auto_move:
			_pause()

func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	get_tree().paused = true
	hud.show_pause(_best_text(), _build_text())

func _resume() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	get_tree().paused = false
	hud.hide_overlay()

func _restart() -> void:
	saved_pressure = spawn_pressure
	saved_muted = sfx.muted
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_pressure_changed(mul: float) -> void:
	spawn_pressure = mul
	saved_pressure = mul
	_run_pressure = minf(_run_pressure, mul)
	hud.set_pressure_label(mul)

func _on_mute_toggled() -> void:
	sfx.muted = not sfx.muted
	saved_muted = sfx.muted
	hud.set_mute_label(sfx.muted)

# ------------------------------------------------------------------ player

func _update_player(dt: float) -> void:
	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
	if hud.joystick.vector.length() > 0.05:
		input_vec = hud.joystick.vector
	if _auto_move:
		var a := elapsed * 0.55
		input_vec = Vector2(cos(a), sin(a * 1.3)).normalized()
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()
	var target := input_vec * move_speed
	# snappy acceleration with a short glide: the main "feel" knob
	var rate := 14.0 if input_vec.length() > 0.05 else 10.0
	velocity = velocity.lerp(target, 1.0 - exp(-rate * dt))
	player.position += velocity * dt
	player.position.x = clampf(player.position.x, Balance.ARENA.position.x + 24.0, Balance.ARENA.end.x - 24.0)
	player.position.y = clampf(player.position.y, Balance.ARENA.position.y + 24.0, Balance.ARENA.end.y - 24.0)
	player.moving = velocity.length() > 18.0
	if input_vec.length() > 0.05:
		facing = input_vec.normalized()
	player.facing = facing

func _hurt_player(amount: float) -> void:
	if invuln > 0.0 or state != State.PLAYING:
		return
	hp -= amount
	invuln = 0.45
	player.hurt_flash = 0.25
	_add_shake(0.35)
	sfx.play("hurt", 0.15)
	_burst(player.position, Color(1.0, 0.45, 0.45), 10)
	_update_hud()
	if hp <= 0.0:
		hp = 0.0
		_die()

func _die() -> void:
	if (_smoke or _stress_target > 0) and not _test_reported:
		_test_reported = true
		print("TEST_DIED elapsed=%.1f kills=%d enemies=%d avg_fps=%.1f" % [
			elapsed, kills, enemies.size(),
			float(_test_frames) / maxf(float(Time.get_ticks_msec() - _test_wall_start) * 0.001, 0.01)])
		get_tree().quit(0)
		return
	state = State.DEAD
	player.dead = true
	Engine.time_scale = 0.25
	sfx.play("die", 0.0)
	_add_shake(0.8)
	_burst(player.position, Color(1.0, 0.7, 0.8), 42)
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	get_tree().paused = true
	hud.show_end("倒下了", _result_text("存活", false), _build_text())

func _win() -> void:
	state = State.WIN
	get_tree().paused = true
	sfx.play("levelup", 0.0)
	hud.show_end("擊敗魔王！", _result_text("用時", true), _build_text())

func _time_text(seconds: float = elapsed) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

## First line: this run. Second line: the records, after storing this run.
func _result_text(time_word: String, won: bool) -> String:
	var line := "%s %s　擊殺 %d　等級 %d" % [time_word, _time_text(), kills, level]
	if _stress_used:
		return line + "\n用過「壓力+250」，本場不計入"
	var improved := records.submit(_run_pressure, elapsed, kills, won)
	return line + "\n" + _best_text(improved)

func _best_text(improved: Array[String] = []) -> String:
	var best := records.best(_run_pressure)
	if int(best["kills"]) == 0 and float(best["time"]) <= 0.0:
		return "怪量 x%d 還沒有成績" % int(_run_pressure)
	var parts: Array[String] = [
		"最長存活 " + _time_text(float(best["time"])) + _new_mark("time", improved),
		"最多擊殺 %d" % int(best["kills"]) + _new_mark("kills", improved),
	]
	if float(best["boss_time"]) > 0.0:
		parts.append("最短擊敗魔王 " + _time_text(float(best["boss_time"])) + _new_mark("boss_time", improved))
	return "怪量 x%d　" % int(_run_pressure) + "　".join(parts)

func _new_mark(key: String, improved: Array[String]) -> String:
	return "（新！）" if key in improved else ""

## What was picked this run and which skill did the work.
func _build_text() -> String:
	var lines: Array[String] = []
	var total := 0.0
	for source in damage_by:
		total += float(damage_by[source])
	if total > 0.0:
		var sources: Array = damage_by.keys()
		sources.sort_custom(func(a: String, b: String) -> bool: return damage_by[a] > damage_by[b])
		var shares: Array[String] = []
		for source in sources:
			shares.append("%s %d%%" % [source, roundi(float(damage_by[source]) / total * 100.0)])
		lines.append("傷害：" + "　".join(shares))
	var picked: Array[String] = []
	for card in CARDS:
		var times := int(card_counts.get(card["id"], 0))
		if times > 0:
			picked.append(String(card["name"]) + (" x%d" % times if times > 1 else ""))
	if not picked.is_empty():
		lines.append("強化：" + "　".join(picked))
	return "\n".join(lines)

# ------------------------------------------------------------------ spawning

func _current_wave() -> Dictionary:
	var wave: Dictionary = Balance.WAVES[0]
	for w in Balance.WAVES:
		if elapsed >= float(w["t"]):
			wave = w
	return wave

func _update_spawning(dt: float) -> void:
	var wave := _current_wave()
	_spawn_acc += dt * float(wave["n"]) / float(wave["every"]) * spawn_pressure
	while _spawn_acc >= 1.0:
		_spawn_acc -= 1.0
		if enemies.size() < Balance.MAX_ENEMIES:
			_spawn_enemy(false, false)
	_elite_timer -= dt
	if _elite_timer <= 0.0 and elapsed < Balance.RUN_SECONDS:
		_elite_timer = Balance.ELITE_EVERY
		_spawn_enemy(true, false)
	if not _boss_spawned and elapsed >= Balance.RUN_SECONDS:
		_boss_spawned = true
		_boss = _spawn_enemy(false, true)
		_add_shake(0.6)
		sfx.play("boom", 0.0)

func _stress_spawn(count: int) -> void:
	_stress_used = true
	for i in range(count):
		if enemies.size() >= Balance.MAX_ENEMIES:
			break
		_spawn_enemy(false, false, randf_range(260.0, 760.0))

func _spawn_enemy(elite: bool, boss: bool, ring_radius: float = -1.0) -> Enemy:
	if enemies.size() >= Balance.MAX_ENEMIES and not boss:
		return null
	var max_tier := int(_current_wave()["max_tier"])
	var pool: Array = []
	for def in Balance.MONSTERS:
		if elite or boss:
			if int(def["tier"]) == 5:
				pool.append(def)
		elif int(def["tier"]) <= max_tier:
			pool.append(def)
	var def: Dictionary = pool[randi() % pool.size()]
	var e: Enemy
	if _free_enemies.is_empty():
		e = EnemyScript.new()
		world.add_child(e)
	else:
		e = _free_enemies.pop_back()
		e.visible = true
	var hp_mul := 1.0 + (elapsed / 60.0) * 0.32
	e.setup(def, hp_mul, elite, boss)
	e.dmg *= 1.0 + (elapsed / 60.0) * 0.05
	var r := ring_radius
	if r < 0.0:
		var view := get_viewport().get_visible_rect().size
		r = view.length() * 0.5 + randf_range(40.0, 160.0)
	var a := randf() * TAU
	e.position = player.position + Vector2(cos(a), sin(a)) * r
	e.position.x = clampf(e.position.x, Balance.ARENA.position.x + 30.0, Balance.ARENA.end.x - 30.0)
	e.position.y = clampf(e.position.y, Balance.ARENA.position.y + 30.0, Balance.ARENA.end.y - 30.0)
	enemies.append(e)
	return e

# ------------------------------------------------------------------ enemies

func _update_enemies(dt: float) -> void:
	# spatial hash for separation, rebuilt each frame
	var grid: Dictionary = {}
	var cell := 56.0
	for e in enemies:
		var key := Vector2i(floori(e.position.x / cell), floori(e.position.y / cell))
		if grid.has(key):
			grid[key].append(e)
		else:
			grid[key] = [e]
	var pp := player.position
	for e in enemies:
		if e.flash > 0.0:
			e.flash -= dt
			if e.flash <= 0.0:
				e.queue_redraw()
		e.wobble_phase += dt * 7.0
		if e.touch_cd > 0.0:
			e.touch_cd -= dt
		if e.blade_cd > 0.0:
			e.blade_cd -= dt
		var to_player: Vector2 = pp - e.position
		var dist: float = to_player.length()
		var dir: Vector2 = to_player / dist if dist > 0.01 else Vector2.RIGHT
		var vel: Vector2 = dir * e.speed + e.knockback
		e.knockback = e.knockback.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
		# separation from same-cell neighbours
		var key := Vector2i(floori(e.position.x / cell), floori(e.position.y / cell))
		var push := Vector2.ZERO
		for other in grid.get(key, []):
			if other == e:
				continue
			var d: Vector2 = e.position - other.position
			var min_d: float = e.radius + other.radius
			var dl := d.length()
			if dl > 0.01 and dl < min_d:
				push += d / dl * (min_d - dl)
		vel += push * 6.0
		e.position += vel * dt
		e.position.x = clampf(e.position.x, Balance.ARENA.position.x + 20.0, Balance.ARENA.end.x - 20.0)
		e.position.y = clampf(e.position.y, Balance.ARENA.position.y + 20.0, Balance.ARENA.end.y - 20.0)
		if dist < e.radius + Balance.PLAYER_RADIUS and e.touch_cd <= 0.0:
			e.touch_cd = 0.6
			e.knockback -= dir * 130.0
			_hurt_player(e.dmg)
	# sweep dead (damage code marks alive=false; removal happens here)
	for i in range(enemies.size() - 1, -1, -1):
		if not enemies[i].alive:
			enemies[i].visible = false
			_free_enemies.append(enemies[i])
			enemies.remove_at(i)

func _nearest_enemy(from: Vector2, max_dist: float, skip: Array[Enemy] = []) -> Enemy:
	var best: Enemy = null
	var best_d2 := max_dist * max_dist
	for e in enemies:
		if not e.alive:
			continue
		var d2 := from.distance_squared_to(e.position)
		if d2 < best_d2 and not e in skip:
			best_d2 = d2
			best = e
	return best

func _damage_enemy(e: Enemy, base_dmg: float, dir: Vector2, knock: float, can_crit: bool,
		source: String = "") -> void:
	if e == null or not e.alive:
		return
	var crit := can_crit and randf() < crit_chance
	var amount := base_dmg * dmg_mul * randf_range(0.9, 1.1)
	if crit:
		amount *= 1.8
	_spawn_dmg_number(e.position + Vector2(randf_range(-8, 8), -e.radius - 6), int(round(amount)), crit)
	if source != "":
		# overkill does not count, or one big hit on a small monster skews the shares
		damage_by[source] = float(damage_by.get(source, 0.0)) + minf(amount, e.hp)
	var died := e.take_hit(amount, dir, knock)
	sfx.play("crit" if crit else "hit", 0.05)
	if crit:
		_hitstop(0.028)
	if died:
		_on_enemy_killed(e)

func _on_enemy_killed(e: Enemy) -> void:
	kills += 1
	_burst(e.position, e.body_color.lightened(0.25), 26 if (e.elite or e.boss) else 13)
	_drop_gem(e.position, e.xp_value)
	if e.elite:
		_add_shake(0.3)
		_hitstop(0.05)
		sfx.play("boom", 0.1)
		_drop_gem(e.position + Vector2(18, 0), e.xp_value)
	if e.boss:
		_add_shake(1.0)
		_hitstop(0.09)
		fx.ring(e.position, 260.0, Color(1.0, 0.8, 0.4), 0.6, 12.0)
		_boss = null
		hud.hide_boss()
		_win()

# ------------------------------------------------------------------ skills

func _update_skills(dt: float) -> void:
	_melee_t -= dt
	if _melee_t <= 0.0:
		_melee_t = Balance.MELEE["cd"] * cd_mul
		_cast_melee()
	_projectile_t -= dt
	if _projectile_t <= 0.0:
		_projectile_t = Balance.PROJECTILE["cd"] * cd_mul
		_cast_projectiles()
	_nova_t -= dt
	if _nova_t <= 0.0:
		_nova_t = Balance.NOVA["cd"] * cd_mul
		_cast_nova()
	if meteor_level > 0:
		_meteor_t -= dt
		if _meteor_t <= 0.0:
			_meteor_t = Balance.METEOR["cd"] * cd_mul
			_cast_meteor()
	if blade_level > 0:
		_update_blades(dt)
	if chain_level > 0:
		_chain_t -= dt
		if _chain_t <= 0.0:
			_chain_t = Balance.CHAIN["cd"] * cd_mul
			_cast_chain()
	for i in range(_meteors.size() - 1, -1, -1):
		_meteors[i]["t"] = float(_meteors[i]["t"]) - dt
		if float(_meteors[i]["t"]) <= 0.0:
			_meteor_blast(_meteors[i]["pos"])
			_meteors.remove_at(i)

func _cast_melee() -> void:
	var target := _nearest_enemy(player.position, 340.0)
	var dir := facing
	if target != null:
		dir = (target.position - player.position).normalized()
		facing = dir
	fx.slash(player.position, dir, melee_reach, Balance.MELEE["arc_deg"], Color(0.75, 0.95, 1.0))
	sfx.play("swing", 0.08)
	var half_arc := deg_to_rad(Balance.MELEE["arc_deg"]) * 0.5
	var hits := 0
	for e in enemies:
		if not e.alive:
			continue
		var to_e: Vector2 = e.position - player.position
		var dist := to_e.length()
		if dist > melee_reach + e.radius:
			continue
		if dist > 42.0 and absf(angle_difference(dir.angle(), to_e.angle())) > half_arc:
			continue
		hits += 1
		_damage_enemy(e, Balance.MELEE["dmg"], to_e.normalized(), Balance.MELEE["knock"], true, "近戰")
	if hits >= 4:
		_hitstop(0.03)
		_add_shake(0.12)

func _cast_projectiles() -> void:
	var target := _nearest_enemy(player.position, 720.0)
	if target == null:
		return
	var base_dir := (target.position - player.position).normalized()
	facing = base_dir
	for i in range(projectile_count):
		var spread := 0.0
		if projectile_count > 1:
			spread = lerpf(-0.16, 0.16, float(i) / float(projectile_count - 1))
		var p := _get_projectile()
		p.fire(player.position + Vector2(0, -10), base_dir.rotated(spread),
			Balance.PROJECTILE["speed"], Balance.PROJECTILE["dmg"], Balance.PROJECTILE["pierce"])
	sfx.play("shoot", 0.08)

func _get_projectile() -> Projectile:
	for p in projectiles:
		if not p.active:
			return p
	var p: Projectile = ProjectileScript.new()
	p.z_index = 55
	add_child(p)
	projectiles.append(p)
	return p

func _update_projectiles(dt: float) -> void:
	for p in projectiles:
		if not p.active:
			continue
		p.life -= dt
		if p.life <= 0.0:
			p.deactivate()
			continue
		# gentle homing so shots feel smart, like the web homing skills;
		# retarget on a timer instead of scanning every enemy every frame
		p.retarget_t -= dt
		if p.retarget_t <= 0.0:
			p.retarget_t = 0.15
			p.target = _nearest_enemy(p.position, 320.0)
		var target: Enemy = p.target as Enemy
		if target != null and target.alive:
			var want: Vector2 = (target.position - p.position).normalized() * p.velocity.length()
			p.velocity = p.velocity.lerp(want, 1.0 - exp(-3.2 * dt))
			p.rotation = p.velocity.angle()
		p.position += p.velocity * dt
		if randf() < 0.16:
			_burst(p.position, Color(0.6, 0.85, 1.0, 0.7), 1)
		for e in enemies:
			if not e.alive or p.hit_ids.has(e.get_instance_id()):
				continue
			if p.position.distance_squared_to(e.position) < pow(e.radius + 9.0, 2.0):
				p.hit_ids.append(e.get_instance_id())
				_damage_enemy(e, p.dmg, p.velocity.normalized(), 90.0, true, "投射物")
				_burst(p.position, Color(0.7, 0.9, 1.0), 6)
				p.pierce -= 1
				if p.pierce < 0:
					p.deactivate()
					break

func _cast_nova() -> void:
	fx.ring(player.position, nova_radius, Color(1.0, 0.72, 0.35), 0.34, 9.0)
	_burst(player.position, Color(1.0, 0.75, 0.4), 22)
	sfx.play("boom", 0.12)
	var hits := 0
	for e in enemies:
		if not e.alive:
			continue
		var to_e: Vector2 = e.position - player.position
		if to_e.length() <= nova_radius + e.radius:
			hits += 1
			_damage_enemy(e, Balance.NOVA["dmg"], to_e.normalized(), Balance.NOVA["knock"], true, "衝擊波")
	if hits >= 6:
		_add_shake(0.22)
		_hitstop(0.035)

func _cast_meteor() -> void:
	# target the densest visible cluster: sample a few enemies, pick most neighbours
	var best_pos := player.position + facing * 240.0
	var best_count := -1
	var samples := mini(enemies.size(), 14)
	for s in range(samples):
		var c: Enemy = enemies[randi() % enemies.size()]
		if not c.alive:
			continue
		var count := 0
		for e in enemies:
			if e.alive and e.position.distance_squared_to(c.position) < 150.0 * 150.0:
				count += 1
		if count > best_count:
			best_count = count
			best_pos = c.position
	fx.telegraph(best_pos, Balance.METEOR["radius"], Balance.METEOR["telegraph"])
	_meteors.append({"pos": best_pos, "t": Balance.METEOR["telegraph"]})

func _meteor_blast(pos: Vector2) -> void:
	var radius: float = Balance.METEOR["radius"] * (1.0 + 0.12 * float(meteor_level - 1))
	fx.ring(pos, radius, Color(1.0, 0.5, 0.25), 0.4, 12.0)
	_burst(pos, Color(1.0, 0.55, 0.3), 34)
	_add_shake(0.3)
	_hitstop(0.04)
	sfx.play("boom", 0.08)
	for e in enemies:
		if not e.alive:
			continue
		var to_e: Vector2 = e.position - pos
		if to_e.length() <= radius + e.radius:
			_damage_enemy(e, Balance.METEOR["dmg"] * (1.0 + 0.25 * float(meteor_level - 1)),
				to_e.normalized(), 220.0, true, "隕石")

func _update_blades(dt: float) -> void:
	blades.rotation = fposmod(blades.rotation + Balance.BLADES["turn"] * dt, TAU)
	var size: float = Balance.BLADES["size"]
	for e in enemies:
		if not e.alive or e.blade_cd > 0.0:
			continue
		var to_e: Vector2 = e.position - player.position
		# most monsters are nowhere near the ring; skip them before checking each blade
		if absf(to_e.length() - blades.orbit) > size + e.radius:
			continue
		for i in range(blades.count):
			if to_e.distance_to(blades.blade_pos(i)) <= size + e.radius:
				e.blade_cd = Balance.BLADES["rehit"] * cd_mul
				_damage_enemy(e, Balance.BLADES["dmg"], to_e.normalized(), Balance.BLADES["knock"], true, "環身劍")
				break

## Hits the nearest monster, then keeps jumping to the closest one not yet hit.
func _cast_chain() -> void:
	var points := PackedVector2Array([player.position + Vector2(0, -12)])
	var hit: Array[Enemy] = []
	var from := player.position
	var reach: float = Balance.CHAIN["range"]
	while hit.size() < int(Balance.CHAIN["targets"]) + chain_level - 1:
		var next := _nearest_enemy(from, reach, hit)
		if next == null:
			break
		hit.append(next)
		points.append(next.position)
		from = next.position
		reach = Balance.CHAIN["jump"]
	if hit.is_empty():
		_chain_t = 0.2 # nothing in reach: look again soon instead of waiting a full cooldown
		return
	fx.bolt(points, Color(0.75, 0.65, 1.0))
	sfx.play("zap", 0.08)
	var dmg: float = Balance.CHAIN["dmg"]
	for i in range(hit.size()):
		_burst(hit[i].position, Color(0.8, 0.7, 1.0), 5)
		_damage_enemy(hit[i], dmg, (points[i + 1] - points[i]).normalized(), Balance.CHAIN["knock"], true, "電擊")
		dmg *= float(Balance.CHAIN["falloff"])

# ------------------------------------------------------------------ pickups / xp

func _drop_gem(pos: Vector2, value: int) -> void:
	var node: Polygon2D
	if _free_gems.is_empty():
		node = Polygon2D.new()
		node.polygon = PackedVector2Array([Vector2(0, -8), Vector2(6, 0), Vector2(0, 8), Vector2(-6, 0)])
		node.color = Color(0.4, 0.95, 0.65)
		node.z_index = 2
		world.add_child(node)
	else:
		var g: Dictionary = _free_gems.pop_back()
		node = g["node"]
		node.visible = true
	node.position = pos
	node.scale = Vector2.ONE * (1.0 + minf(0.9, float(value) * 0.05))
	node.color = Color(0.4, 0.95, 0.65) if value < 10 else Color(0.45, 0.8, 1.0)
	gems.append({"node": node, "value": value, "vel": Vector2(randf_range(-40, 40), randf_range(-70, -20))})

func _update_gems(dt: float) -> void:
	for i in range(gems.size() - 1, -1, -1):
		var g: Dictionary = gems[i]
		var node: Polygon2D = g["node"]
		var to_player: Vector2 = player.position - node.position
		var dist: float = to_player.length()
		if dist < magnet_radius:
			var pull := lerpf(240.0, 780.0, 1.0 - dist / magnet_radius)
			g["vel"] = (g["vel"] as Vector2).lerp(to_player.normalized() * pull, 1.0 - exp(-10.0 * dt))
		else:
			g["vel"] = (g["vel"] as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-5.0 * dt))
		node.position += (g["vel"] as Vector2) * dt
		node.rotation += dt * 2.4
		if dist < 30.0:
			_gain_xp(int(g["value"]))
			sfx.play("pickup", 0.06)
			node.visible = false
			_free_gems.append(g)
			gems.remove_at(i)

func _gain_xp(amount: int) -> void:
	xp += amount
	while xp >= Balance.xp_need(level):
		xp -= Balance.xp_need(level)
		level += 1
		pending_levels += 1
	_update_hud()
	if pending_levels > 0 and state == State.PLAYING:
		_open_levelup()

func _open_levelup() -> void:
	state = State.LEVELUP
	get_tree().paused = true
	sfx.play("levelup", 0.0)
	fx.ring(player.position, 130.0, Color(0.55, 0.95, 1.0), 0.5, 8.0)
	_current_cards = _draw_cards()
	hud.show_cards("升級！Lv %d" % level, _current_cards)
	if _smoke or _screenshot or _stress_target > 0:
		# auto-pick so test/demo modes run unattended
		_on_card_chosen(0)

## Three different cards, leaving out the ones that would do nothing now.
func _draw_cards() -> Array:
	var pool: Array = []
	for card in CARDS:
		if card["id"] == "heal" and hp >= max_hp:
			continue
		if card["id"] == "crit" and crit_chance >= 1.0:
			continue
		var c: Dictionary = card.duplicate()
		c["owned"] = int(card_counts.get(card["id"], 0))
		pool.append(c)
	pool.shuffle()
	return pool.slice(0, 3)

func _on_card_chosen(index: int) -> void:
	if state != State.LEVELUP or index < 0 or index >= _current_cards.size():
		return
	_apply_card(String(_current_cards[index]["id"]))
	pending_levels -= 1
	if pending_levels > 0:
		_open_levelup()
		return
	state = State.PLAYING
	get_tree().paused = false
	hud.hide_overlay()
	_update_hud()

func _apply_card(id: String) -> void:
	card_counts[id] = int(card_counts.get(id, 0)) + 1
	match id:
		"dmg": dmg_mul *= 1.15
		"cd": cd_mul *= 0.90
		"speed": move_speed *= 1.10
		"hp":
			max_hp += 25.0
			hp = minf(max_hp, hp + 25.0)
		"proj": projectile_count += 1
		"melee":
			melee_reach *= 1.20
			dmg_mul *= 1.10
		"nova": nova_radius *= 1.25
		"magnet": magnet_radius *= 1.70
		"crit": crit_chance += 0.10
		"regen": regen += 0.8
		"meteor": meteor_level += 1
		"blade":
			blade_level += 1
			blades.count = int(Balance.BLADES["count"]) + blade_level - 1
			blades.orbit = Balance.BLADES["orbit"]
			blades.queue_redraw()
		"chain": chain_level += 1
		"heal": hp = minf(max_hp, hp + max_hp * 0.45)

# ------------------------------------------------------------------ feel helpers

func _burst(pos: Vector2, color: Color, amount: int) -> void:
	var p: CPUParticles2D = particle_pool[_particle_idx]
	_particle_idx = (_particle_idx + 1) % particle_pool.size()
	p.global_position = pos
	p.amount = amount
	p.color = color
	p.restart()

func _spawn_dmg_number(pos: Vector2, amount: int, crit: bool) -> void:
	var node: Label
	if _free_dmg.is_empty():
		node = Label.new()
		node.add_theme_font_override("font", GameFont.load_font())
		node.z_index = 70
		add_child(node)
	else:
		var d: Dictionary = _free_dmg.pop_back()
		node = d["node"]
		node.visible = true
	node.text = str(amount)
	node.add_theme_font_size_override("font_size", 30 if crit else 19)
	node.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25) if crit else Color.WHITE)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	node.add_theme_constant_override("shadow_offset_x", 1)
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.position = pos - Vector2(14, 10)
	node.modulate.a = 1.0
	node.scale = Vector2.ONE * (1.35 if crit else 1.0)
	dmg_numbers.append({"node": node, "life": 0.75, "vel": Vector2(randf_range(-26, 26), -95.0)})

func _update_dmg_numbers(dt: float) -> void:
	for i in range(dmg_numbers.size() - 1, -1, -1):
		var d: Dictionary = dmg_numbers[i]
		d["life"] = float(d["life"]) - dt
		var node: Label = d["node"]
		node.position += (d["vel"] as Vector2) * dt
		d["vel"] = (d["vel"] as Vector2).lerp(Vector2(0, -34), 1.0 - exp(-4.0 * dt))
		node.scale = node.scale.lerp(Vector2.ONE, 1.0 - exp(-9.0 * dt))
		node.modulate.a = clampf(float(d["life"]) / 0.35, 0.0, 1.0)
		if float(d["life"]) <= 0.0:
			node.visible = false
			_free_dmg.append(d)
			dmg_numbers.remove_at(i)

func _add_shake(amount: float) -> void:
	_shake = minf(1.0, _shake + amount)

func _update_shake(dt: float) -> void:
	_shake = maxf(0.0, _shake - dt * 2.6)
	var mag := _shake * _shake * 17.0
	camera.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))

func _hitstop(seconds: float) -> void:
	if state != State.PLAYING:
		return
	var now := Time.get_ticks_msec() * 0.001
	if now < _hitstop_until:
		return
	_hitstop_until = now + seconds + 0.05
	Engine.time_scale = 0.06
	await get_tree().create_timer(seconds, true, false, true).timeout
	# Also when a level-up or pause opened meanwhile: nothing else restores the
	# speed, and the game would go on in slow motion. _die() runs its own.
	if state != State.DEAD:
		Engine.time_scale = 1.0

func _update_hud() -> void:
	hud.update_stats(hp, max_hp, level, xp, Balance.xp_need(level), elapsed, kills,
		Engine.get_frames_per_second(), enemies.size(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if _boss != null and _boss.alive:
		hud.show_boss("魔王 %s" % _boss.mob_name, _boss.hp / _boss.max_hp)

# ------------------------------------------------------------------ background

func _draw() -> void:
	var view := get_viewport().get_visible_rect().size
	var center := player.position
	var tile := 64.0
	var x0 := floori((center.x - view.x * 0.5 - tile) / tile)
	var x1 := floori((center.x + view.x * 0.5 + tile) / tile)
	var y0 := floori((center.y - view.y * 0.5 - tile) / tile)
	var y1 := floori((center.y + view.y * 0.5 + tile) / tile)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			var rect := Rect2(tx * tile, ty * tile, tile, tile)
			if not Balance.ARENA.intersects(rect):
				draw_rect(rect, Color(0.05, 0.08, 0.03))
				continue
			var checker := (tx + ty) % 2 == 0
			draw_rect(rect, Color(0.36, 0.58, 0.3) if checker else Color(0.33, 0.54, 0.28))
			# deterministic ground decoration per tile
			var h := absi(tx * 73856093 ^ ty * 19349663) % 100
			var c := rect.position + Vector2(12 + (h * 37) % 40, 12 + (h * 53) % 40)
			if h < 22:
				for b in range(3):
					draw_line(c + Vector2(b * 4 - 4, 0), c + Vector2(b * 4 - 6, -9), Color(0.25, 0.45, 0.22), 2.0)
			elif h < 30:
				draw_circle(c, 3.0, Color(0.98, 0.85, 0.45))
				draw_circle(c + Vector2(7, 4), 2.4, Color(0.95, 0.6, 0.75))
			elif h < 36:
				draw_circle(c, 6.0, Color(0.5, 0.52, 0.5, 0.8))
	draw_rect(Balance.ARENA, Color(0.95, 0.85, 0.5, 0.75), false, 5.0)

# ------------------------------------------------------------------ test hooks

func _run_test_hooks() -> void:
	if _test_reported:
		return
	if _smoke and _test_t > 6.0:
		_test_reported = true
		print("SMOKE_OK elapsed=%.1f kills=%d level=%d enemies=%d fps=%d" % [
			elapsed, kills, level, enemies.size(), Engine.get_frames_per_second()])
		get_tree().quit(0)
	elif _stress_target > 0 and _test_t > 8.0:
		_test_reported = true
		var wall := float(Time.get_ticks_msec() - _test_wall_start) * 0.001
		var avg_fps := float(_test_frames) / maxf(wall, 0.01)
		print("STRESS_RESULT target=%d enemies_left=%d kills=%d wall_s=%.1f avg_fps=%.1f avg_process_ms=%.2f" % [
			_stress_target, enemies.size(), kills, wall, avg_fps,
			_proc_ms_acc / maxf(float(_test_frames), 1.0)])
		get_tree().quit(0)
	elif _screenshot and _test_t > 3.0:
		_test_reported = true
		_capture_screenshot()

func _capture_screenshot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "res://screenshot.png"
	var err := img.save_png(path)
	print("SCREENSHOT_SAVED err=%d size=%s" % [err, str(img.get_size())])
	get_tree().quit(0 if err == OK else 1)
