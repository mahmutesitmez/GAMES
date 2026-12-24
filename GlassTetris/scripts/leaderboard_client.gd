class_name LeaderboardClient
extends Node

signal leaderboard_loaded(period: String, rows: Array)
signal leaderboard_error(message: String)
signal score_submitted(ok: bool)

const SUPABASE_URL: String = "https://zemwywzmwyhubdvudqaz.supabase.co"
const SUPABASE_KEY: String = "sb_publishable_r6AADC2Qw7kbPBIjbb1UHA_6LBROCpx"
const IDENTITY_PATH: String = "user://stilldrop_identity.cfg"

var player_id: String = ""
var nickname: String = ""

var _submit_req: HTTPRequest
var _fetch_req: HTTPRequest
var _pending_period: String = "daily"

func _ready() -> void:
	_submit_req = HTTPRequest.new()
	add_child(_submit_req)
	_submit_req.request_completed.connect(_on_submit_completed)

	_fetch_req = HTTPRequest.new()
	add_child(_fetch_req)
	_fetch_req.request_completed.connect(_on_fetch_completed)

	_load_identity()

func _load_identity() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(IDENTITY_PATH) == OK:
		player_id = str(cfg.get_value("identity", "player_id", ""))
		nickname = str(cfg.get_value("identity", "nickname", ""))

	var changed := false
	if player_id == "":
		player_id = _generate_player_id()
		changed = true
	if nickname == "":
		nickname = "Lentis_%d" % randi_range(100, 999)
		changed = true
	if changed:
		save_identity()

func save_identity() -> void:
	var cfg := ConfigFile.new()
	cfg.load(IDENTITY_PATH)
	cfg.set_value("identity", "player_id", player_id)
	cfg.set_value("identity", "nickname", nickname)
	cfg.save(IDENTITY_PATH)

func set_nickname(new_name: String) -> void:
	var clean := new_name.strip_edges().substr(0, 18)
	if clean == "":
		return
	nickname = clean
	save_identity()

func submit_score(score: int, play_seconds: int) -> bool:
	if score <= 0 or player_id == "":
		return false
	var url := SUPABASE_URL + "/rest/v1/rpc/submit_stilldrop_score"
	var headers := PackedStringArray([
		"apikey: " + SUPABASE_KEY,
		"Content-Type: application/json",
	])
	var body := JSON.stringify({
		"p_player_id": player_id,
		"p_nickname": nickname,
		"p_score": score,
		"p_play_seconds": play_seconds,
	})
	_submit_req.cancel_request()
	var err := _submit_req.request(url, headers, HTTPClient.METHOD_POST, body)
	return err == OK

func _on_submit_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	score_submitted.emit(result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300)

func fetch_leaderboard(period: String) -> void:
	_pending_period = period
	_fetch_req.cancel_request()
	var url := SUPABASE_URL + "/rest/v1/rpc/get_stilldrop_leaderboard"
	var headers := PackedStringArray([
		"apikey: " + SUPABASE_KEY,
		"Content-Type: application/json",
	])
	var body := JSON.stringify({"p_period": period})
	var err := _fetch_req.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		leaderboard_error.emit("Bağlantı başlatılamadı.")

func _on_fetch_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		leaderboard_error.emit("Sıralama alınamadı (kod: %d)." % response_code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) == TYPE_ARRAY:
		leaderboard_loaded.emit(_pending_period, parsed)
	else:
		leaderboard_error.emit("Beklenmeyen sunucu yanıtı.")

func _generate_player_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%08x-%04x-%04x-%08x" % [
		rng.randi(),
		rng.randi() & 0xFFFF,
		rng.randi() & 0xFFFF,
		rng.randi(),
	]
