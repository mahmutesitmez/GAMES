class_name LeaderboardClient
extends Node

## Online identity + leaderboard for StillDrop.
##
## Identity: Supabase anonymous sign-in. The server knows the player by the signed JWT (auth.uid());
## the client never sends a player id. Tokens are stored in user://stilldrop_auth.cfg and refreshed.
## Scores: every finished game is inserted into public.scores (RLS + trigger validate it).
## Leaderboard: public.get_leaderboard(period, limit) returns best score per player with current nickname.
## Offline: finished games are queued in user://pending_games.cfg and sent when a session is available.

signal leaderboard_loaded(period: String, rows: Array)
signal leaderboard_error(message: String)
signal score_submitted(ok: bool)
signal nickname_result(ok: bool, error: String, nickname: String)
signal session_changed(ready: bool)

const SUPABASE_URL: String = "https://zemwywzmwyhubdvudqaz.supabase.co"
const SUPABASE_KEY: String = "sb_publishable_r6AADC2Qw7kbPBIjbb1UHA_6LBROCpx"
const AUTH_PATH: String = "user://stilldrop_auth.cfg"
const QUEUE_PATH: String = "user://pending_games.cfg"
const LEGACY_IDENTITY_PATH: String = "user://stilldrop_identity.cfg"
const MAX_QUEUE: int = 20
const LB_LIMIT: int = 10

var nickname: String = ""            ## Confirmed by the server (or last known)
var nickname_confirmed: bool = false ## True once the server accepted a nickname for this account
var user_id: String = ""

var _access_token: String = ""
var _refresh_token: String = ""
var _expires_at: float = 0.0
var _session_busy: bool = false
var _queue: Array = []
var _flushing: bool = false
var _flush_reports_submit: bool = false
var _pending_nickname: String = ""
var _nickname_attempts: int = 0
var _fetch_seq: int = 0

# ------------------------------------------------------------------ lifecycle

func _ready() -> void:
	_load_auth()
	_load_queue()
	if nickname == "":
		nickname = _legacy_nickname_suggestion()
	ensure_session()

func has_session() -> bool:
	return _access_token != "" and Time.get_unix_time_from_system() < _expires_at - 30.0

## Called on startup and before network actions. Signs in anonymously or refreshes the token.
func ensure_session() -> void:
	if _session_busy:
		return
	if has_session():
		_on_session_ready()
		return
	_session_busy = true
	if _refresh_token != "":
		_request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": _refresh_token}, false, _on_auth_response.bind(true))
	else:
		_request(HTTPClient.METHOD_POST, "/auth/v1/signup", {"data": {}}, false, _on_auth_response.bind(false))

func _on_auth_response(code: int, data, was_refresh: bool) -> void:
	_session_busy = false
	if code >= 200 and code < 300 and typeof(data) == TYPE_DICTIONARY and data.has("access_token"):
		_access_token = str(data["access_token"])
		_refresh_token = str(data.get("refresh_token", _refresh_token))
		_expires_at = Time.get_unix_time_from_system() + float(data.get("expires_in", 3600))
		var user: Dictionary = data.get("user", {}) if typeof(data.get("user")) == TYPE_DICTIONARY else {}
		if user.has("id"):
			var new_id := str(user["id"])
			if new_id != user_id:
				nickname_confirmed = false
			user_id = new_id
		_save_auth()
		_on_session_ready()
		return
	if was_refresh and code >= 400 and code < 500:
		# Refresh token no longer valid -> start a fresh anonymous account
		_refresh_token = ""
		_access_token = ""
		user_id = ""
		nickname_confirmed = false
		_save_auth()
		ensure_session()
		return
	push_warning("StillDrop auth failed (%d): %s" % [code, str(data)])
	session_changed.emit(false)
	if _flush_reports_submit:
		_flush_reports_submit = false
		score_submitted.emit(false)

func _on_session_ready() -> void:
	session_changed.emit(true)
	if not nickname_confirmed:
		var want := _pending_nickname if _pending_nickname != "" else nickname
		if want == "":
			want = _random_nickname()
		_send_nickname(want, true)
	elif _pending_nickname != "":
		_send_nickname(_pending_nickname, false)
	else:
		_flush_queue()

# ------------------------------------------------------------------ nickname

## Requests a nickname change. Result arrives via nickname_result.
func set_nickname(new_name: String) -> void:
	var clean := new_name.strip_edges().substr(0, 18)
	if clean.length() < 3:
		nickname_result.emit(false, "invalid", nickname)
		return
	if clean == nickname and nickname_confirmed:
		nickname_result.emit(true, "", nickname)
		return
	_pending_nickname = clean
	_nickname_attempts = 0
	if has_session():
		_send_nickname(clean, false)
	else:
		# Offline: show the chosen name locally now; it is sent (and validated) once a session exists.
		if not nickname_confirmed:
			nickname = clean
			_save_auth()
		ensure_session()

func _send_nickname(nick: String, auto: bool) -> void:
	_request(HTTPClient.METHOD_POST, "/rest/v1/rpc/set_nickname", {"p_nickname": nick}, true, _on_nickname_response.bind(nick, auto))

func _on_nickname_response(code: int, data, nick: String, auto: bool) -> void:
	if code == 401:
		_access_token = ""
		ensure_session()
		return
	var ok := code >= 200 and code < 300 and typeof(data) == TYPE_DICTIONARY and bool(data.get("ok", false))
	if ok:
		nickname = nick
		nickname_confirmed = true
		_pending_nickname = ""
		_save_auth()
		nickname_result.emit(true, "", nickname)
		_flush_queue()
		return
	var err := str(data.get("error", "network")) if typeof(data) == TYPE_DICTIONARY else "network"
	if auto and err in ["taken", "invalid"] and _nickname_attempts < 6:
		# First-time automatic profile: try another free name silently
		_nickname_attempts += 1
		_send_nickname(_random_nickname(), true)
		return
	if not auto and err != "network":
		_pending_nickname = ""
	nickname_result.emit(false, err, nickname)
	if nickname_confirmed:
		_flush_queue()

# ------------------------------------------------------------------ scores

## Queues the result of one finished game and tries to send it. Emits score_submitted when done.
func submit_game(score: int, lines: int, level: int, duration_sec: int, day_seconds: int) -> void:
	if score <= 0:
		score_submitted.emit(false)
		return
	_queue.append({
		"score": score,
		"lines": maxi(0, lines),
		"level": clampi(level, 1, 99),
		"duration_sec": clampi(duration_sec, 1, 7200),
		"day_seconds": clampi(day_seconds, 0, 86400),
	})
	while _queue.size() > MAX_QUEUE:
		_queue.pop_front()
	_save_queue()
	_flush_reports_submit = true
	if has_session() and nickname_confirmed:
		_flush_queue()
	else:
		ensure_session()

func pending_count() -> int:
	return _queue.size()

func _flush_queue() -> void:
	if _flushing:
		return
	if _queue.is_empty():
		if _flush_reports_submit:
			_flush_reports_submit = false
			score_submitted.emit(true)
		return
	if not has_session() or not nickname_confirmed:
		ensure_session()
		return
	_flushing = true
	var item: Dictionary = _queue[0]
	_request(HTTPClient.METHOD_POST, "/rest/v1/scores", item, true, _on_score_response, ["Prefer: return=minimal"])

func _on_score_response(code: int, data) -> void:
	_flushing = false
	if code >= 200 and code < 300:
		_queue.pop_front()
		_save_queue()
		_flush_queue()
		return
	if code == 401:
		_access_token = ""
		ensure_session()
		return
	if code >= 400 and code < 500:
		# Rejected by validation (rate limit / implausible / constraint): drop it so the queue can't jam.
		push_warning("StillDrop score rejected (%d): %s" % [code, str(data)])
		_queue.pop_front()
		_save_queue()
		_flush_queue()
		return
	# Network or server error: keep the queue for later.
	if _flush_reports_submit:
		_flush_reports_submit = false
		score_submitted.emit(false)

# ------------------------------------------------------------------ leaderboard

## Rows: [{rank, nickname, best_score, is_me}] â€” top LB_LIMIT plus the caller's own row if outside.
func fetch_leaderboard(period: String) -> void:
	_fetch_seq += 1
	var seq := _fetch_seq
	var use_auth := has_session()
	_request(HTTPClient.METHOD_POST, "/rest/v1/rpc/get_leaderboard", {"p_period": period, "p_limit": LB_LIMIT}, use_auth, _on_fetch_response.bind(period, seq))

func _on_fetch_response(code: int, data, period: String, seq: int) -> void:
	if seq != _fetch_seq:
		return  # a newer request superseded this one
	if code == 401:
		_access_token = ""
		ensure_session()
		fetch_leaderboard(period)
		return
	if code >= 200 and code < 300 and typeof(data) == TYPE_ARRAY:
		leaderboard_loaded.emit(period, data)
	elif code == 0:
		leaderboard_error.emit("Ä°nternet baÄŸlantÄ±sÄ± yok.")
	else:
		leaderboard_error.emit("SÄ±ralama alÄ±namadÄ± (kod: %d)." % code)

# ------------------------------------------------------------------ HTTP helper

func _request(method: int, path: String, body, with_auth: bool, cb: Callable, extra_headers: Array = []) -> void:
	var req := HTTPRequest.new()
	req.timeout = 12.0
	add_child(req)
	var headers := PackedStringArray(["apikey: " + SUPABASE_KEY, "Content-Type: application/json"])
	if with_auth and _access_token != "":
		headers.append("Authorization: Bearer " + _access_token)
	for h in extra_headers:
		headers.append(str(h))
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, raw: PackedByteArray):
		req.queue_free()
		var parsed = null
		var txt := raw.get_string_from_utf8()
		if txt != "":
			parsed = JSON.parse_string(txt)
		cb.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, parsed)
	)
	var err := req.request(SUPABASE_URL + path, headers, method, JSON.stringify(body) if body != null else "")
	if err != OK:
		req.queue_free()
		cb.call(0, null)

# ------------------------------------------------------------------ persistence

func _load_auth() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AUTH_PATH) != OK:
		return
	_access_token = str(cfg.get_value("auth", "access_token", ""))
	_refresh_token = str(cfg.get_value("auth", "refresh_token", ""))
	_expires_at = float(cfg.get_value("auth", "expires_at", 0.0))
	user_id = str(cfg.get_value("auth", "user_id", ""))
	nickname = str(cfg.get_value("profile", "nickname", ""))
	nickname_confirmed = bool(cfg.get_value("profile", "confirmed", false))

func _save_auth() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("auth", "access_token", _access_token)
	cfg.set_value("auth", "refresh_token", _refresh_token)
	cfg.set_value("auth", "expires_at", _expires_at)
	cfg.set_value("auth", "user_id", user_id)
	cfg.set_value("profile", "nickname", nickname)
	cfg.set_value("profile", "confirmed", nickname_confirmed)
	cfg.save(AUTH_PATH)

func _load_queue() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(QUEUE_PATH) == OK:
		var q = cfg.get_value("queue", "games", [])
		if typeof(q) == TYPE_ARRAY:
			_queue = q

func _save_queue() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("queue", "games", _queue)
	cfg.save(QUEUE_PATH)

func _legacy_nickname_suggestion() -> String:
	# Keep a name the player chose in the old system (but not the random "Lentis_123" ones).
	var cfg := ConfigFile.new()
	if cfg.load(LEGACY_IDENTITY_PATH) == OK:
		var old := str(cfg.get_value("identity", "nickname", "")).strip_edges()
		if old.length() >= 3 and not old.begins_with("Lentis_"):
			return old.substr(0, 18)
	return ""

func _random_nickname() -> String:
	return "Oyuncu%04d" % randi_range(1000, 9999)
