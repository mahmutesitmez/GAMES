class_name StatsManager
extends RefCounted

const SAVE_PATH: String = "user://stilldrop_stats.cfg"
const LEGACY_PATH: String = "user://tetris_arcade_save.cfg"

const FREE_LIMIT_SEC: float = 30.0 * 60.0    # 30 minutes
const PRO_LIMIT_SEC: float = 60.0 * 60.0     # 60 minutes
const RANKED_MIN_SEC: float = 0.0            # Immediate ranking eligibility
const RANKED_MAX_SEC: float = 33.0 * 60.0    # 33 minutes

var is_pro: bool = false
var daily_key: String = ""
var weekly_key: String = ""
var monthly_key: String = ""

var daily_seconds: float = 0.0
var daily_best: int = 0
var daily_ranked_best: int = 0
var weekly_best: int = 0
var monthly_best: int = 0
var all_time_best: int = 0

func load_data() -> void:
	_refresh_period_keys()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		is_pro = bool(cfg.get_value("account", "is_pro", false))
		all_time_best = int(cfg.get_value("scores", "all_time_best", 0))

		if str(cfg.get_value("daily", "key", "")) == daily_key:
			daily_seconds = float(cfg.get_value("daily", "seconds", 0.0))
			daily_best = int(cfg.get_value("daily", "best", 0))
			daily_ranked_best = int(cfg.get_value("daily", "ranked_best", 0))

		if str(cfg.get_value("weekly", "key", "")) == weekly_key:
			weekly_best = int(cfg.get_value("weekly", "best", 0))

		if str(cfg.get_value("monthly", "key", "")) == monthly_key:
			monthly_best = int(cfg.get_value("monthly", "best", 0))
	else:
		# Migrate legacy best score & daily time if present
		var legacy := ConfigFile.new()
		if legacy.load(LEGACY_PATH) == OK:
			all_time_best = int(legacy.get_value("scores", "best", 0))
			if str(legacy.get_value("daily", "date", "")) == daily_key:
				daily_seconds = float(legacy.get_value("daily", "seconds", 0.0))
		save_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("account", "is_pro", is_pro)
	cfg.set_value("scores", "all_time_best", all_time_best)

	cfg.set_value("daily", "key", daily_key)
	cfg.set_value("daily", "seconds", daily_seconds)
	cfg.set_value("daily", "best", daily_best)
	cfg.set_value("daily", "ranked_best", daily_ranked_best)

	cfg.set_value("weekly", "key", weekly_key)
	cfg.set_value("weekly", "best", weekly_best)

	cfg.set_value("monthly", "key", monthly_key)
	cfg.set_value("monthly", "best", monthly_best)
	cfg.save(SAVE_PATH)

func refresh_if_period_changed() -> bool:
	var prev_day := daily_key
	var prev_week := weekly_key
	var prev_month := monthly_key
	_refresh_period_keys()
	var changed := false
	if daily_key != prev_day:
		daily_seconds = 0.0
		daily_best = 0
		daily_ranked_best = 0
		changed = true
	if weekly_key != prev_week:
		weekly_best = 0
		changed = true
	if monthly_key != prev_month:
		monthly_best = 0
		changed = true
	if changed:
		save_data()
	return changed

func add_play_time(delta: float) -> void:
	refresh_if_period_changed()
	daily_seconds += delta

func record_score(score: int) -> void:
	refresh_if_period_changed()

	if score > daily_best:
		daily_best = score
	if daily_seconds <= RANKED_MAX_SEC and score > daily_ranked_best:
		daily_ranked_best = score
	if score > weekly_best:
		weekly_best = score
	if score > monthly_best:
		monthly_best = score
	if score > all_time_best:
		all_time_best = score

func get_daily_limit_seconds() -> float:
	return PRO_LIMIT_SEC if is_pro else FREE_LIMIT_SEC

func is_daily_limit_reached() -> bool:
	return daily_seconds >= get_daily_limit_seconds()

func is_ranked_eligible() -> bool:
	return daily_seconds >= RANKED_MIN_SEC

func is_ranked_locked() -> bool:
	return daily_seconds > RANKED_MAX_SEC

func _refresh_period_keys() -> void:
	var dt := Time.get_date_dict_from_system()
	var y: int = int(dt["year"])
	var m: int = int(dt["month"])
	var d: int = int(dt["day"])
	daily_key = "%04d-%02d-%02d" % [y, m, d]
	monthly_key = "%04d-%02d" % [y, m]
	# Simple calendar week key (ISO-like week index within year)
	var day_of_year := _day_of_year(y, m, d)
	var week_num := int((day_of_year - 1) / 7) + 1
	weekly_key = "%04d-W%02d" % [y, week_num]

func _day_of_year(y: int, m: int, d: int) -> int:
	var days_in_month := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if (y % 4 == 0 and y % 100 != 0) or (y % 400 == 0):
		days_in_month[1] = 29
	var total := d
	for i in range(m - 1):
		total += days_in_month[i]
	return total
