extends Node

## Supabase Cloud Sync Autoload for RECOIL
## Handles:
##   - Silent Anonymous Auth on startup (zero login wall)
##   - Email OTP linking & cross-device restore (merges with Google OAuth on future website!)
##   - Automatic Cloud Save backup + smart merge (`public.players.save_blob`)
##   - Global rIQ Leaderboard + real human "Next Rival Above You" (`rpc/get_riq_ladder`)

signal auth_changed(logged_in: bool, email: String)
signal cloud_status(msg: String, is_err: bool)
signal ladder_updated(ladder: Dictionary)
signal cloud_save_merged()
signal username_claimed(ok: bool, clean_name: String, msg: String)

const SUPABASE_URL: String = "https://nplzyrwmgxfxnfbpmeuy.supabase.co"
const SUPABASE_ANON_KEY: String = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wbHp5cndtZ3hmeG5mYnBtZXV5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY2ODUzOTEsImV4cCI6MjExMjI2MTM5MX0.32vCmky2EzoH2BFPbC3k31UAsrqh6tWcvg1DMrXgdhQ"
const SITE_URL: String = "https://recoilpuzzle.web.app"
const AUTH_PATH: String = "user://recoil_cloud_v1.json"

var access_token: String = ""
var refresh_token: String = ""
var user_id: String = ""
var linked_email: String = ""
var token_expires_unix: int = 0
var cached_ladder: Dictionary = {}

var _http: HTTPRequest
var _queue: Array[Dictionary] = []
var _busy: bool = false
var _cur_req: Dictionary = {}
var _pending_otp_email: String = ""
var _pending_otp_type: String = "email"
var _sync_dirty: bool = false
var _sync_delay: float = 0.0

func _ready() -> void:
	_load_session()
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	if DisplayServer.get_name() != "headless":
		if not check_pending_deep_link():
			call_deferred("ensure_session")

func _process(delta: float) -> void:
	if _sync_dirty:
		_sync_delay -= delta
		if _sync_delay <= 0.0:
			_sync_dirty = false
			sync_profile_now()

func is_authenticated() -> bool:
	return not access_token.is_empty() and not user_id.is_empty()

func is_token_expired() -> bool:
	return int(Time.get_unix_time_from_system()) >= (token_expires_unix - 45)

func ensure_session() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if access_token.is_empty():
		_sign_in_anonymous()
	elif is_token_expired() and not refresh_token.is_empty():
		_refresh_session()
	else:
		sync_profile_now()
		fetch_global_ladder()

func request_sync_soon(delay_s: float = 1.8) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_sync_dirty = true
	_sync_delay = delay_s

func _headers(with_auth: bool = true, extra: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var h := PackedStringArray([
		"apikey: " + SUPABASE_ANON_KEY,
		"Content-Type: application/json"
	])
	if with_auth and not access_token.is_empty():
		h.append("Authorization: Bearer " + access_token)
	else:
		h.append("Authorization: Bearer " + SUPABASE_ANON_KEY)
	for item in extra:
		h.append(item)
	return h

func _enqueue(tag: String, url: String, method: int, headers: PackedStringArray, body: String = "", meta: Dictionary = {}) -> void:
	# Deduplicate queued sync/ladder refreshes so fast actions coalesce cleanly
	if tag == "sync" or tag == "ladder":
		for i in range(_queue.size() - 1, -1, -1):
			if _queue[i]["tag"] == tag:
				_queue.remove_at(i)
	_queue.append({"tag": tag, "url": url, "method": method, "headers": headers, "body": body, "meta": meta})
	_pump_queue()

func _pump_queue() -> void:
	if _busy or _queue.is_empty() or _http == null:
		return
	_cur_req = _queue.pop_front()
	_busy = true
	var err := _http.request(str(_cur_req["url"]), _cur_req["headers"], int(_cur_req["method"]), str(_cur_req["body"]))
	if err != OK:
		_busy = false
		cloud_status.emit("Offline (local mode)", true)
		_pump_queue()

func _sign_in_anonymous() -> void:
	_enqueue(
		"auth_anon",
		SUPABASE_URL + "/auth/v1/signup",
		HTTPClient.METHOD_POST,
		_headers(false),
		JSON.stringify({"data": {"app": "recoil"}})
	)

func _refresh_session() -> void:
	if refresh_token.is_empty():
		_sign_in_anonymous()
		return
	_enqueue(
		"auth_refresh",
		SUPABASE_URL + "/auth/v1/token?grant_type=refresh_token",
		HTTPClient.METHOD_POST,
		_headers(false),
		JSON.stringify({"refresh_token": refresh_token})
	)

func send_email_otp(raw_email: String) -> void:
	var email := raw_email.strip_edges().to_lower()
	if email.find("@") <= 0 or email.find(".") < 0:
		cloud_status.emit("Enter a valid email address.", true)
		return
	_pending_otp_email = email
	cloud_status.emit("Sending confirmation link to %s..." % email, false)
	var redir_q := "?redirect_to=" + SITE_URL.uri_encode()
	if is_authenticated() and linked_email.is_empty() and SaveProgress.highest_unlocked > 0:
		_pending_otp_type = "email_change"
		_enqueue(
			"otp_link",
			SUPABASE_URL + "/auth/v1/user" + redir_q,
			HTTPClient.METHOD_PUT,
			_headers(true),
			JSON.stringify({"email": email}),
			{"email": email}
		)
	else:
		_pending_otp_type = "email"
		_enqueue(
			"otp_send",
			SUPABASE_URL + "/auth/v1/otp" + redir_q,
			HTTPClient.METHOD_POST,
			_headers(false),
			JSON.stringify({"email": email, "create_user": true}),
			{"email": email}
		)

func check_email_confirmed() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if refresh_token.is_empty():
		cloud_status.emit("No active session yet — enter email or RSYNC token.", true)
		return
	cloud_status.emit("Checking email confirmation...", false)
	_refresh_session()

func open_google_signin() -> void:
	cloud_status.emit("Opening Google account selector...", false)
	OS.shell_open(SITE_URL + "/?app_auth=1#portal")

func check_pending_deep_link() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var tok: String = ""
	if OS.has_feature("android") and ClassDB.class_exists("JavaClassWrapper"):
		var wrapper: Variant = Engine.get_singleton("JavaClassWrapper") if Engine.has_singleton("JavaClassWrapper") else null
		if wrapper != null:
			var cls: Variant = wrapper.wrap("com.godot.game.GodotApp")
			if cls != null:
				tok = str(cls.consumePendingAuthToken()).strip_edges()
	var pending_path: String = "user://pending_auth.txt"
	if FileAccess.file_exists(pending_path):
		var f := FileAccess.open(pending_path, FileAccess.READ)
		if f != null:
			var ftok: String = f.get_as_text().strip_edges()
			f.close()
			if tok.is_empty():
				tok = ftok
		DirAccess.remove_absolute(ProjectSettings.globalize_path(pending_path))
	if not tok.is_empty():
		import_web_sync_token(tok)
		return true
	return false

static func sanitize_handle(raw_name: String) -> String:
	var trimmed: String = raw_name.strip_edges()
	var out: String = ""
	for i in range(trimmed.length()):
		var ch: String = trimmed.substr(i, 1)
		var u: int = ch.unicode_at(0)
		var is_ok: bool = (u >= 48 and u <= 57) or (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or ch == "_" or ch == "-" or ch == " "
		if is_ok:
			out += ch
	return out.strip_edges().substr(0, 16)

func claim_username(raw_name: String) -> void:
	var clean: String = sanitize_handle(raw_name)
	if clean.length() < 3:
		username_claimed.emit(false, "", "Use 3-16 letters/numbers for your unique name.")
		return
	var low: String = clean.to_lower()
	if low in ["player", "you", "anonymous", "guest"]:
		username_claimed.emit(false, "", "Pick a personal handle (not '%s')." % clean)
		return
	if DisplayServer.get_name() == "headless" or not is_authenticated():
		SaveProgress.player_name = clean
		SaveProgress.save_data()
		username_claimed.emit(true, clean, "✓ Saved handle '%s'!" % clean)
		return
	cloud_status.emit("Checking if '%s' is unique..." % clean, false)
	_enqueue(
		"check_name",
		SUPABASE_URL + "/rest/v1/players?name=ilike.%s&select=id,name" % clean.uri_encode(),
		HTTPClient.METHOD_GET,
		_headers(true),
		"",
		{"name": clean}
	)

func import_web_sync_token(raw_token: String) -> void:
	var clean := raw_token.strip_edges()
	if clean.begins_with("RSYNC-"):
		clean = clean.substr(6)
	if clean.length() < 6:
		cloud_status.emit("Paste a valid RSYNC- token from recoilpuzzle.web.app.", true)
		return
	cloud_status.emit("Syncing web/Google account...", false)
	_enqueue(
		"web_sync",
		SUPABASE_URL + "/auth/v1/token?grant_type=refresh_token",
		HTTPClient.METHOD_POST,
		_headers(false),
		JSON.stringify({"refresh_token": clean})
	)

func verify_email_otp(raw_code: String) -> void:
	var code := raw_code.strip_edges()
	if _pending_otp_email.is_empty() or code.length() < 6:
		cloud_status.emit("Enter the 6-digit code from your email.", true)
		return
	cloud_status.emit("Verifying code...", false)
	_enqueue(
		"otp_verify",
		SUPABASE_URL + "/auth/v1/verify",
		HTTPClient.METHOD_POST,
		_headers(false),
		JSON.stringify({
			"type": _pending_otp_type,
			"email": _pending_otp_email,
			"token": code
		}),
		{"email": _pending_otp_email}
	)

func sync_profile_now() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_authenticated():
		_sign_in_anonymous()
		return
	if is_token_expired():
		_refresh_session()
		return
	var summary := RecoilIQ.compute_player_summary()
	var payload: Dictionary = {
		"id": user_id,
		"name": SaveProgress.player_name,
		"riq": int(summary["riq"]),
		"tier": str(summary["tier"]),
		"stars": int(summary["total_stars"]),
		"elite": MonetizationManager.is_pro(),
		"daily_streak": SaveProgress.daily_best_streak,
		"extreme_clears": SaveProgress.daily_extreme_cleared,
		"axes": summary["axes"],
		"save_blob": SaveProgress.export_cloud_blob()
	}
	_enqueue(
		"sync",
		SUPABASE_URL + "/rest/v1/players?on_conflict=id",
		HTTPClient.METHOD_POST,
		_headers(true, PackedStringArray(["Prefer: resolution=merge-duplicates,return=minimal"])),
		JSON.stringify(payload)
	)

func pull_cloud_save() -> void:
	if DisplayServer.get_name() == "headless" or not is_authenticated():
		return
	_enqueue(
		"pull",
		SUPABASE_URL + "/rest/v1/players?id=eq.%s&select=name,riq,stars,elite,save_blob" % user_id,
		HTTPClient.METHOD_GET,
		_headers(true)
	)

func fetch_global_ladder() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not is_authenticated():
		_sign_in_anonymous()
		return
	if is_token_expired():
		_refresh_session()
		return
	_enqueue(
		"ladder",
		SUPABASE_URL + "/rest/v1/rpc/get_riq_ladder",
		HTTPClient.METHOD_POST,
		_headers(true),
		"{}"
	)

func _on_request_completed(result: int, code: int, _headers_out: PackedStringArray, body: PackedByteArray) -> void:
	var req := _cur_req
	_cur_req = {}
	_busy = false
	var tag: String = str(req.get("tag", ""))
	var txt: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(txt) if not txt.is_empty() else null

	if result != HTTPRequest.RESULT_SUCCESS or code == 0:
		cloud_status.emit("Offline (local save active)", true)
		_pump_queue()
		return

	if code == 401 and tag != "auth_anon" and tag != "auth_refresh":
		_refresh_session()
		_pump_queue()
		return

	if tag == "auth_anon" or tag == "auth_refresh" or tag == "otp_verify" or tag == "web_sync":
		if code >= 200 and code < 300 and parsed is Dictionary and parsed.has("access_token"):
			_apply_auth_session(parsed)
			if tag == "otp_verify":
				linked_email = str(req.get("meta", {}).get("email", linked_email))
				_save_session()
				auth_changed.emit(true, linked_email)
				cloud_status.emit("Linked & Synced as %s!" % linked_email, false)
				pull_cloud_save()
			elif tag == "web_sync":
				cloud_status.emit("Synced account %s!" % (linked_email if not linked_email.is_empty() else "from Web"), false)
				pull_cloud_save()
			else:
				if tag == "auth_anon":
					sync_profile_now()
				else:
					if not linked_email.is_empty():
						cloud_status.emit("Confirmed & synced as %s ✓" % linked_email, false)
					pull_cloud_save()
				fetch_global_ladder()
		else:
			var err_msg := _extract_err(parsed, "Auth failed (%d)" % code)
			if tag == "otp_verify" or tag == "web_sync":
				cloud_status.emit(err_msg, true)
			else:
				cloud_status.emit("Cloud standby (local mode)", true)
	elif tag == "otp_link":
		if code >= 200 and code < 300:
			cloud_status.emit("Click the link sent to %s (opens recoilpuzzle.web.app), then tap Check ✓!" % _pending_otp_email, false)
		else:
			_pending_otp_type = "email"
			_enqueue(
				"otp_send",
				SUPABASE_URL + "/auth/v1/otp?redirect_to=" + SITE_URL.uri_encode(),
				HTTPClient.METHOD_POST,
				_headers(false),
				JSON.stringify({"email": _pending_otp_email, "create_user": true}),
				{"email": _pending_otp_email}
			)
	elif tag == "otp_send":
		if code >= 200 and code < 300:
			cloud_status.emit("Magic link sent to %s! Open it, then tap 🌐 Web -> Copy RSYNC Token." % _pending_otp_email, false)
		else:
			cloud_status.emit(_extract_err(parsed, "Failed to send link (%d)" % code), true)
	elif tag == "sync":
		if code >= 200 and code < 300:
			cloud_status.emit("Cloud synced ✓", false)
		else:
			cloud_status.emit(_extract_err(parsed, "Sync pending (%d)" % code), true)
	elif tag == "check_name":
		var desired: String = str(req.get("meta", {}).get("name", "")).strip_edges()
		var taken: bool = false
		if code >= 200 and code < 300 and parsed is Array:
			for row in parsed:
				if row is Dictionary:
					var rid: String = str(row.get("id", ""))
					var rnm: String = str(row.get("name", "")).strip_edges().to_lower()
					if rid != user_id and rnm == desired.to_lower():
						taken = true
						break
		elif code < 200 or code >= 300:
			cloud_status.emit(_extract_err(parsed, "Name check failed (%d)" % code), true)
			username_claimed.emit(false, "", "Could not verify name right now — try again.")
			_pump_queue()
			return
		if taken:
			cloud_status.emit("Handle '%s' is already taken!" % desired, true)
			username_claimed.emit(false, "", "'%s' is already taken — try another!" % desired)
		else:
			SaveProgress.player_name = desired
			SaveProgress.save_data()
			cloud_status.emit("✓ Claimed unique handle '%s'!" % desired, false)
			username_claimed.emit(true, desired, "✓ Handle '%s' is yours!" % desired)
			sync_profile_now()
			fetch_global_ladder()
	elif tag == "pull":
		if code >= 200 and code < 300 and parsed is Array and not parsed.is_empty():
			var row: Variant = parsed[0]
			if row is Dictionary:
				var c_name: String = str(row.get("name", "")).strip_edges()
				if not c_name.is_empty() and c_name != "Player" and SaveProgress.player_name == "Player":
					SaveProgress.player_name = c_name
					SaveProgress.save_data()
				if row.get("save_blob") is Dictionary:
					if SaveProgress.merge_cloud_blob(row["save_blob"]):
						cloud_save_merged.emit()
				if bool(row.get("elite", false)) and not SaveProgress.is_pro:
					SaveProgress.is_pro = true
					SaveProgress.collector_pack_owned = true
					SaveProgress.save_data()
			sync_profile_now()
			fetch_global_ladder()
	elif tag == "ladder":
		if code >= 200 and code < 300 and parsed is Dictionary:
			cached_ladder = parsed.duplicate(true)
			ladder_updated.emit(cached_ladder)
			cloud_status.emit("Global Rank #%d / %d" % [int(parsed.get("rank", 1)), int(parsed.get("total", 1))], false)
		else:
			cloud_status.emit("Leaderboard standby (%d)" % code, true)

	_pump_queue()

func _apply_auth_session(d: Dictionary) -> void:
	access_token = str(d.get("access_token", ""))
	refresh_token = str(d.get("refresh_token", refresh_token))
	var exp_in: int = int(d.get("expires_in", 3600))
	token_expires_unix = int(Time.get_unix_time_from_system()) + exp_in
	var u: Variant = d.get("user", {})
	if u is Dictionary:
		user_id = str(u.get("id", user_id))
		var em: String = str(u.get("email", ""))
		if not em.is_empty():
			linked_email = em
	_save_session()
	auth_changed.emit(is_authenticated(), linked_email)

static func _extract_err(parsed: Variant, fallback: String) -> String:
	if parsed is Dictionary:
		for k in ["msg", "error_description", "message", "error"]:
			if parsed.has(k) and not str(parsed[k]).is_empty():
				return str(parsed[k])
	return fallback

func _save_session() -> void:
	var f := FileAccess.open(AUTH_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"access_token": access_token,
			"refresh_token": refresh_token,
			"user_id": user_id,
			"linked_email": linked_email,
			"token_expires_unix": token_expires_unix
		}))
		f.close()

func _load_session() -> void:
	if not FileAccess.file_exists(AUTH_PATH):
		return
	var f := FileAccess.open(AUTH_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if raw is Dictionary:
		access_token = str(raw.get("access_token", ""))
		refresh_token = str(raw.get("refresh_token", ""))
		user_id = str(raw.get("user_id", ""))
		linked_email = str(raw.get("linked_email", ""))
		token_expires_unix = int(raw.get("token_expires_unix", 0))
