extends Node

const LOG_PATH := "user://playtest.jsonl"
const CFG_PATH := "res://analytics.cfg"
const QUEUE_FLUSH := 1
const GA4_COLLECT := "https://www.google-analytics.com/mp/collect"

var install_id := ""
var session_id := ""
var _http: HTTPRequest
var _queue: Array = []
var _busy := false
var _session_t0 := 0
var _endpoint := ""
var _api_key := ""
var _provider := ""
var _measurement_id := ""


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12
	add_child(_http)
	_http.request_completed.connect(_on_http)
	_load_install()
	_load_cfg()
	session_id = str(int(Time.get_unix_time_from_system()))
	_session_t0 = Time.get_ticks_msec()
	event("app_open", {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"os": OS.get_name(),
		"mode": Save.mode,
	})


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		event("session_end", {"seconds": _elapsed()})
		flush(true)


func _load_install() -> void:
	if str(Save.install_id) != "":
		install_id = Save.install_id
		return
	install_id = _new_id()
	Save.install_id = install_id
	Save.persist()


func _load_cfg() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	_provider = str(cfg.get_value("remote", "provider", "ga4")).to_lower()
	_endpoint = str(cfg.get_value("remote", "endpoint", GA4_COLLECT))
	_api_key = str(cfg.get_value("remote", "api_key", ""))
	_measurement_id = str(cfg.get_value("remote", "measurement_id", ""))
	if _provider == "ga4" and _endpoint.is_empty():
		_endpoint = GA4_COLLECT


func _new_id() -> String:
	return "%s-%d" % [Time.get_datetime_string_from_system(true, true).replace(":", ""), randi()]


func _elapsed() -> int:
	return int((Time.get_ticks_msec() - _session_t0) / 1000.0)


func enabled() -> bool:
	return Save.analytics


func event(name: String, props: Dictionary = {}) -> void:
	if not enabled():
		return
	var row := {
		"name": name,
		"ts": Time.get_unix_time_from_system(),
		"install": install_id,
		"session": session_id,
		"props": props.duplicate(),
	}
	_append_local(row)
	_queue.append(row)
	if _queue.size() >= QUEUE_FLUSH:
		flush()


func flush(force: bool = false) -> void:
	if _queue.is_empty() or _busy:
		return
	if not enabled() and not force:
		return
	if _provider == "ga4" and (_measurement_id.is_empty() or _api_key.is_empty()):
		return
	if _endpoint.is_empty():
		return
	var batch: Array = _queue.duplicate()
	_queue.clear()
	_busy = true
	var headers := PackedStringArray(["Content-Type: application/json"])
	var body := ""
	if _provider == "ga4":
		var evs: Array = []
		for row in batch:
			var params: Dictionary = (row["props"] as Dictionary).duplicate()
			params["session_id"] = int(str(row["session"])) if str(row["session"]).is_valid_int() else int(row["ts"])
			params["engagement_time_msec"] = 100
			evs.append({"name": _ga4_name(str(row["name"])), "params": _ga4_params(params)})
		var url := "%s?measurement_id=%s&api_secret=%s" % [GA4_COLLECT, _measurement_id.uri_encode(), _api_key.uri_encode()]
		body = JSON.stringify({"client_id": _ga4_client_id(), "events": evs})
		_http.request(url, headers, HTTPClient.METHOD_POST, body)
		return
	if _provider == "posthog" and _api_key != "":
		var batch_body: Array = []
		for row in batch:
			var p: Dictionary = (row["props"] as Dictionary).duplicate()
			p["session"] = row["session"]
			batch_body.append({
				"event": row["name"],
				"distinct_id": install_id,
				"properties": p,
				"timestamp": row["ts"],
			})
		headers.append("Authorization: Bearer %s" % _api_key)
		body = JSON.stringify({"api_key": _api_key, "batch": batch_body})
		_http.request(_endpoint, headers, HTTPClient.METHOD_POST, body)
		return
	body = JSON.stringify({"install": install_id, "events": batch})
	if _api_key != "":
		headers.append("Authorization: Bearer %s" % _api_key)
	_http.request(_endpoint, headers, HTTPClient.METHOD_POST, body)


func _ga4_name(name: String) -> String:
	var out := ""
	for i in name.length():
		var ch := name.unicode_at(i)
		if (ch >= 97 and ch <= 122) or (ch >= 65 and ch <= 90) or (ch >= 48 and ch <= 57) or ch == 95:
			out += char(ch)
		else:
			out += "_"
	return out.left(40)


func _ga4_client_id() -> String:
	var h := absi(install_id.hash())
	return "%d.%d" % [h, absi(h ^ 0x5f3759df)]


func _ga4_params(props: Dictionary) -> Dictionary:
	var out := {}
	for k in props.keys():
		var key := str(k).left(40)
		var v: Variant = props[k]
		if v is bool:
			out[key] = 1 if v else 0
		elif v is int or v is float or v is String:
			out[key] = v
		else:
			out[key] = str(v)
	return out


func _on_http(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_busy = false
	if not _queue.is_empty():
		flush()


func _append_local(row: Dictionary) -> void:
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(row))
	f.close()


func short_id() -> String:
	if install_id.length() >= 8:
		return install_id.substr(install_id.length() - 8, 8)
	return install_id


func context() -> Dictionary:
	return {
		"mode": Save.mode,
		"daily": Save.playing_daily,
		"streak": Save.streak,
	}
