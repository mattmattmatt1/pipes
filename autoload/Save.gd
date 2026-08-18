extends Node

const PATH := "user://save.cfg"

var music := true
var sfx := true
var haptics := true
var seen_howto := false
var seen_howto_race := false
var mode := "tranquility"
var current_level := 0
var last_played := 0
var playing_daily := false
var daily_date := ""
var daily_stars := 0
var streak := 0
var best_streak := 0
var analytics := true
var install_id := ""
var stars: PackedInt32Array = PackedInt32Array()


func is_race() -> bool:
	return mode == "race"


func _ready() -> void:
	load_save()
	ensure_size(Levels.count())
	refresh_streak()


func date_key(offset_days: int = 0) -> String:
	var unix := int(Time.get_unix_time_from_system()) + offset_days * 86400
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func refresh_streak() -> void:
	var today := date_key(0)
	var yest := date_key(-1)
	if daily_date != today and daily_date != yest and daily_date != "":
		if streak != 0:
			streak = 0
			persist()


func daily_done_today() -> bool:
	return daily_date == date_key(0) and daily_stars > 0


func complete_daily(s: int, used_hint: bool) -> void:
	if used_hint:
		s = mini(s, 2)
	var today := date_key(0)
	if daily_date == today:
		if s > daily_stars:
			daily_stars = s
		persist()
		return
	var yest := date_key(-1)
	if daily_date == yest:
		streak += 1
	else:
		streak = 1
	if streak > best_streak:
		best_streak = streak
	daily_date = today
	daily_stars = s
	persist()


func ensure_size(n: int) -> void:
	if stars.size() >= n:
		return
	var grown := PackedInt32Array()
	grown.resize(n)
	for i in stars.size():
		grown[i] = stars[i]
	stars = grown


func is_unlocked(i: int) -> bool:
	if i <= 0:
		return true
	if i < 3:
		return true
	if i - 1 >= stars.size():
		return false
	return stars[i - 1] > 0


func complete(i: int, s: int, used_hint: bool) -> void:
	ensure_size(maxi(i + 1, Levels.count()))
	if used_hint:
		s = mini(s, 2)
	if s > stars[i]:
		stars[i] = s
	last_played = i
	persist()


func next_unsolved() -> int:
	ensure_size(Levels.count())
	for i in Levels.count():
		if is_unlocked(i) and stars[i] == 0:
			return i
	if is_unlocked(last_played):
		return last_played
	return 0


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	music = bool(cfg.get_value("set", "music", true))
	sfx = bool(cfg.get_value("set", "sfx", true))
	haptics = bool(cfg.get_value("set", "haptics", true))
	seen_howto = bool(cfg.get_value("set", "howto", false))
	seen_howto_race = bool(cfg.get_value("set", "howto_race", false))
	mode = str(cfg.get_value("set", "mode", "tranquility"))
	if mode != "race":
		mode = "tranquility"
	last_played = int(cfg.get_value("prog", "last", 0))
	daily_date = str(cfg.get_value("daily", "date", ""))
	daily_stars = int(cfg.get_value("daily", "stars", 0))
	streak = int(cfg.get_value("daily", "streak", 0))
	best_streak = int(cfg.get_value("daily", "best", 0))
	analytics = bool(cfg.get_value("set", "analytics", true))
	install_id = str(cfg.get_value("set", "install_id", ""))
	var raw: Variant = cfg.get_value("prog", "stars", PackedInt32Array())
	if raw is PackedInt32Array:
		stars = raw
	elif raw is Array:
		stars = PackedInt32Array()
		stars.resize(raw.size())
		for i in raw.size():
			stars[i] = int(raw[i])


func persist() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("set", "music", music)
	cfg.set_value("set", "sfx", sfx)
	cfg.set_value("set", "haptics", haptics)
	cfg.set_value("set", "howto", seen_howto)
	cfg.set_value("set", "howto_race", seen_howto_race)
	cfg.set_value("set", "mode", mode)
	cfg.set_value("set", "analytics", analytics)
	cfg.set_value("set", "install_id", install_id)
	cfg.set_value("prog", "last", last_played)
	cfg.set_value("prog", "stars", stars)
	cfg.set_value("daily", "date", daily_date)
	cfg.set_value("daily", "stars", daily_stars)
	cfg.set_value("daily", "streak", streak)
	cfg.set_value("daily", "best", best_streak)
	cfg.save(PATH)
