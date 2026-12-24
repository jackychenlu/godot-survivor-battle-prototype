class_name Balance
extends RefCounted
## Balance numbers for prototype testing
## so feel can be compared side by side. Deviations are marked PROTO.

# Player: hp 110, speed 175.
const PLAYER_HP := 110.0
const PLAYER_SPEED := 175.0
const PLAYER_RADIUS := 16.0

# Enemy tiers 1..5 -> hp / dmg / xp / speed
const MOB_TIER := [
	{},
	{"hp": 10.0, "dmg": 6.0, "xp": 1, "speed": 70.0},
	{"hp": 22.0, "dmg": 8.0, "xp": 2, "speed": 74.0},
	{"hp": 45.0, "dmg": 11.0, "xp": 3, "speed": 78.0},
	{"hp": 90.0, "dmg": 14.0, "xp": 5, "speed": 80.0},
	{"hp": 400.0, "dmg": 20.0, "xp": 20, "speed": 72.0},
]

# Enemy roster (name / tier / body radius / speed mul).
# Bodies are geometric
# placeholders tinted per type.
const MONSTERS := [
	{"name": "企鵝怪", "tier": 1, "r": 16.0, "speed": 1.0, "color": Color(0.35, 0.45, 0.75)},
	{"name": "水滴怪", "tier": 1, "r": 15.0, "speed": 1.0, "color": Color(0.35, 0.75, 0.95)},
	{"name": "彩虹石怪", "tier": 1, "r": 14.0, "speed": 1.15, "color": Color(0.95, 0.6, 0.85)},
	{"name": "綠鳥怪", "tier": 2, "r": 16.0, "speed": 1.2, "color": Color(0.45, 0.85, 0.45)},
	{"name": "電蝸牛", "tier": 2, "r": 16.0, "speed": 0.8, "color": Color(0.95, 0.85, 0.35)},
	{"name": "火雞怪", "tier": 2, "r": 18.0, "speed": 1.15, "color": Color(0.9, 0.45, 0.3)},
	{"name": "鐵甲龜", "tier": 3, "r": 22.0, "speed": 0.8, "color": Color(0.4, 0.65, 0.55)},
	{"name": "火焰士兵", "tier": 3, "r": 22.0, "speed": 1.0, "color": Color(0.85, 0.4, 0.25)},
	{"name": "黃蜂", "tier": 3, "r": 18.0, "speed": 1.25, "color": Color(0.95, 0.8, 0.2)},
	{"name": "棕熊怪", "tier": 4, "r": 26.0, "speed": 1.0, "color": Color(0.55, 0.4, 0.3)},
	{"name": "海豹怪", "tier": 4, "r": 28.0, "speed": 0.85, "color": Color(0.8, 0.65, 0.45)},
	{"name": "獅子怪", "tier": 4, "r": 24.0, "speed": 1.1, "color": Color(0.9, 0.7, 0.35)},
	{"name": "北極熊怪", "tier": 5, "r": 34.0, "speed": 1.0, "color": Color(0.92, 0.94, 0.97)},
	{"name": "冰雪怪", "tier": 5, "r": 34.0, "speed": 1.0, "color": Color(0.6, 0.85, 0.95)},
	{"name": "石巨人", "tier": 5, "r": 34.0, "speed": 1.0, "color": Color(0.55, 0.55, 0.6)},
]

# Spawn waves: at t seconds, every `every`
# seconds spawn `n` from pool (pool expressed as tier range here).
const WAVES := [
	{"t": 0.0, "every": 1.2, "n": 2, "max_tier": 1},
	{"t": 60.0, "every": 1.0, "n": 3, "max_tier": 1},
	{"t": 120.0, "every": 1.0, "n": 3, "max_tier": 2},
	{"t": 210.0, "every": 0.9, "n": 4, "max_tier": 2},
	{"t": 300.0, "every": 0.9, "n": 4, "max_tier": 3},
	{"t": 390.0, "every": 0.8, "n": 5, "max_tier": 3},
	{"t": 480.0, "every": 0.8, "n": 5, "max_tier": 4},
	{"t": 560.0, "every": 0.7, "n": 6, "max_tier": 4},
]
const RUN_SECONDS := 600.0 # 10 minutes, boss at the end
const ELITE_EVERY := 90.0

# Skills:
# melee slash / homing projectile / nova / meteor


const MELEE := {"dmg": 22.0, "cd": 1.15, "reach": 95.0, "arc_deg": 115.0, "knock": 190.0}
const PROJECTILE := {"dmg": 24.0, "cd": 1.35, "speed": 480.0, "pierce": 3, "count": 1}
const NOVA := {"dmg": 20.0, "cd": 3.0, "radius": 155.0, "knock": 280.0}
const METEOR := {"dmg": 46.0, "cd": 2.6, "radius": 115.0, "telegraph": 0.45}
# Unlocked by cards. Level 1 has `count` blades / hits `targets` enemies; every
# further level adds one.
const BLADES := {"dmg": 15.0, "count": 2, "orbit": 92.0, "size": 17.0, "turn": 3.4, "rehit": 0.5, "knock": 70.0}
const CHAIN := {"dmg": 30.0, "cd": 1.9, "targets": 4, "range": 430.0, "jump": 200.0, "falloff": 0.9, "knock": 40.0}

const ARENA := Rect2(-1600, -1200, 3200, 2400)
const MAX_ENEMIES := 1200

static func xp_need(level: int) -> int:
	# PROTO curve tuned so the first card comes inside ~30s of a test run.
	return int(6.0 + float(level - 1) * 4.0 + pow(float(level - 1), 1.55))
