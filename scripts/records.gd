class_name Records
extends RefCounted
## Longest survival, most kills and fastest boss kill, kept between sessions
## (user:// is the browser's storage in the web build). One set per monster
## multiplier, since x1 and x4 are not comparable.

const DEFAULT_PATH := "user://records.cfg"

var _path: String
var _cfg := ConfigFile.new()

func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	_cfg.load(_path) # a missing or damaged file just means no records yet

func best(pressure: float) -> Dictionary:
	var s := _section(pressure)
	return {
		"time": _number(s, "time"),
		"kills": int(_number(s, "kills")),
		"boss_time": _number(s, "boss_time"),
	}

## Stores what this run improved and returns those keys.
func submit(pressure: float, time: float, kills: int, won: bool) -> Array[String]:
	var old := best(pressure)
	var s := _section(pressure)
	var improved: Array[String] = []
	if time > float(old["time"]):
		improved.append("time")
		_cfg.set_value(s, "time", time)
	if kills > int(old["kills"]):
		improved.append("kills")
		_cfg.set_value(s, "kills", kills)
	if won and (float(old["boss_time"]) <= 0.0 or time < float(old["boss_time"])):
		improved.append("boss_time")
		_cfg.set_value(s, "boss_time", time)
	if not improved.is_empty():
		_cfg.save(_path)
	return improved

func _section(pressure: float) -> String:
	return "x%d" % int(pressure)

func _number(section: String, key: String) -> float:
	var v: Variant = _cfg.get_value(section, key, 0.0)
	return maxf(0.0, float(v)) if v is float or v is int else 0.0
