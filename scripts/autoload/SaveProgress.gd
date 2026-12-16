extends Node

## Persistent Save State for RECOIL (unlocked level, best moves/stars, endless par streak, daily streak, theme).

const SAVE_PATH: String = "user://recoil_save_v1.json"

var highest_unlocked: int = 0   # 0-based level index unlocked
var level_stars: Dictionary = {}   # str(lvl_idx) -> int (1..3)
var level_best_moves: Dictionary = {}
var level_best_time_ms: Dictionary = {}
var level_best_moves_seq: Dictionary = {}
var level_hintless: Dictionary = {}
var level_best_riq: Dictionary = {}
var weekly_clears: Dictionary = {} # week_key -> {"mask": int, "moves": Dictionary}
var friend_rivals: Array[Dictionary] = []
var endless_cleared: int = 0
var endless_best_streak: int = 0
var endless_par_streak: int = 0
var endless_best_par_streak: int = 0
var daily_last_date: String = ""
var daily_streak: int = 0
var daily_best_streak: int = 0
var daily_extreme_cleared: int = 0
var daily_best_moves: Dictionary = {}
var recent_seeds: Array[String] = []
var player_name: String = "Player"
var relay_url: String = "ws://127.0.0.1:8765"
var is_pro: bool = false
var collector_pack_owned: bool = false
var free_hints_remaining: int = 3
var hint_reset_date: String = ""
var trial_theme_id: String = ""
var trial_expires_unix: int = 0
var streak_savers_used: int = 0
var streak_saved_date: String = ""
var zen_mode: bool = false
var guide_mastered: Array[String] = []

var _save_dirty: bool = false
var _save_delay: float = 0.0

func _ready() -> void:
	load_data()

func _process(delta: float) -> void:
	if _save_dirty:
		_save_delay -= delta
		if _save_delay <= 0.0:
			flush_save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _save_dirty:
			flush_save()

func save_data() -> void:
	_save_dirty = true
	_save_delay = 0.35

func record_level_clear(lvl_idx: int, stars: int, moves: int, time_ms: int = 0, moves_seq: Array = [], hintless: bool = true, riq_score: int = 0) -> void:
	var k: String = str(lvl_idx)
	level_stars[k] = maxi(int(level_stars.get(k, 0)), stars)
	if hintless:
		level_hintless[k] = true
	if riq_score > int(level_best_riq.get(k, 0)):
		level_best_riq[k] = riq_score
	var better_moves: bool = (not level_best_moves.has(k)) or (moves < int(level_best_moves[k]))
	var same_moves: bool = level_best_moves.has(k) and moves == int(level_best_moves[k])
	if better_moves:
		level_best_moves[k] = moves
		if not moves_seq.is_empty():
			var enc_seq: Array = []
			for mv in moves_seq:
				var v := Vector2i(mv)
				enc_seq.append([v.x, v.y])
			level_best_moves_seq[k] = enc_seq
	if time_ms > 0:
		if not level_best_time_ms.has(k) or time_ms < int(level_best_time_ms[k]):
			level_best_time_ms[k] = time_ms
			if same_moves and not moves_seq.is_empty():
				var enc_seq2: Array = []
				for mv in moves_seq:
					var v := Vector2i(mv)
					enc_seq2.append([v.x, v.y])
				level_best_moves_seq[k] = enc_seq2
	if lvl_idx + 1 > highest_unlocked:
		highest_unlocked = lvl_idx + 1
	save_data()

func add_friend_rival(card: Dictionary) -> void:
	var nm: String = str(card.get("name", ""))
	if nm.is_empty():
		return
	for i in range(friend_rivals.size()):
		if str(friend_rivals[i].get("name", "")) == nm:
			friend_rivals[i] = card.duplicate(true)
			save_data()
			return
	friend_rivals.append(card.duplicate(true))
	while friend_rivals.size() > 15:
		friend_rivals.pop_front()
	save_data()

func get_best_replay_vectors(lvl_idx: int) -> Array[Vector2i]:
	var k: String = str(lvl_idx)
	var out: Array[Vector2i] = []
	if not level_best_moves_seq.has(k):
		return out
	var arr: Variant = level_best_moves_seq[k]
	if arr is Array:
		for item in arr:
			if item is Array and item.size() >= 2:
				out.append(Vector2i(int(item[0]), int(item[1])))
	return out

func record_weekly_clear(week_key: String, stage_idx: int, moves: int) -> void:
	if not weekly_clears.has(week_key) or not (weekly_clears[week_key] is Dictionary):
		weekly_clears[week_key] = {"mask": 0, "moves": {}}
	var entry: Dictionary = weekly_clears[week_key]
	entry["mask"] = int(entry.get("mask", 0)) | (1 << clampi(stage_idx, 0, 4))
	var mv_d: Dictionary = entry.get("moves", {})
	var sk: String = str(stage_idx)
	if not mv_d.has(sk) or moves < int(mv_d[sk]):
		mv_d[sk] = moves
	entry["moves"] = mv_d
	weekly_clears[week_key] = entry
	save_data()

func is_weekly_stage_cleared(week_key: String, stage_idx: int) -> bool:
	if not weekly_clears.has(week_key):
		return false
	var mask: int = int(weekly_clears[week_key].get("mask", 0))
	return (mask & (1 << clampi(stage_idx, 0, 4))) != 0

func get_weekly_cleared_count(week_key: String) -> int:
	var c: int = 0
	for i in range(5):
		if is_weekly_stage_cleared(week_key, i):
			c += 1
	return c

func is_streak_at_risk(today_key: String) -> bool:
	if daily_streak <= 0 or daily_last_date.is_empty():
		return false
	if daily_last_date == today_key or streak_saved_date == today_key or _is_yesterday(daily_last_date, today_key):
		return false
	return true

func activate_streak_saver(today_key: String) -> void:
	streak_saved_date = today_key
	streak_savers_used += 1
	save_data()

func record_daily_clear(date_key: String, moves: int, par: int, is_extreme: bool = false) -> bool:
	var prev_moves: int = int(daily_best_moves.get(date_key, 9999))
	if moves < prev_moves:
		daily_best_moves[date_key] = moves
		if is_extreme and prev_moves == 9999:
			daily_extreme_cleared += 1
	var is_new_day: bool = (daily_last_date != date_key)
	if is_new_day:
		if _is_yesterday(daily_last_date, date_key) or streak_saved_date == date_key:
			daily_streak += 1
		else:
			daily_streak = 1
		daily_last_date = date_key
		daily_best_streak = maxi(daily_best_streak, daily_streak)
	save_data()
	return moves <= par

func add_recent_seed(code: String) -> void:
	var clean: String = code.strip_edges().to_upper()
	if clean.is_empty():
		return
	var idx: int = recent_seeds.find(clean)
	if idx >= 0:
		recent_seeds.remove_at(idx)
	recent_seeds.push_front(clean)
	while recent_seeds.size() > 6:
		recent_seeds.pop_back()
	save_data()

static func _is_yesterday(prev_key: String, cur_key: String) -> bool:
	if prev_key.is_empty():
		return false
	var t_prev := Time.get_unix_time_from_datetime_string(prev_key + "T12:00:00")
	var t_cur := Time.get_unix_time_from_datetime_string(cur_key + "T12:00:00")
	if t_prev <= 0 or t_cur <= 0:
		return false
	var diff_days: int = int(round(float(t_cur - t_prev) / 86400.0))
	return diff_days == 1

func get_total_stars() -> int:
	var t: int = 0
	for k in level_stars.keys():
		t += int(level_stars[k])
	return t

func flush_save() -> void:
	_save_dirty = false
	_save_delay = 0.0
	var d: Dictionary = {
		"highest_unlocked": highest_unlocked,
		"level_stars": level_stars,
		"level_best_moves": level_best_moves,
		"level_best_time_ms": level_best_time_ms,
		"level_best_moves_seq": level_best_moves_seq,
		"level_hintless": level_hintless,
		"level_best_riq": level_best_riq,
		"weekly_clears": weekly_clears,
		"friend_rivals": friend_rivals,
		"endless_cleared": endless_cleared,
		"endless_best_streak": endless_best_streak,
		"endless_par_streak": endless_par_streak,
		"endless_best_par_streak": endless_best_par_streak,
		"daily_last_date": daily_last_date,
		"daily_streak": daily_streak,
		"daily_best_streak": daily_best_streak,
		"daily_extreme_cleared": daily_extreme_cleared,
		"daily_best_moves": daily_best_moves,
		"recent_seeds": recent_seeds,
		"player_name": player_name,
		"relay_url": relay_url,
		"is_pro": is_pro,
		"collector_pack_owned": collector_pack_owned,
		"free_hints_remaining": free_hints_remaining,
		"hint_reset_date": hint_reset_date,
		"trial_theme_id": trial_theme_id,
		"trial_expires_unix": trial_expires_unix,
		"streak_savers_used": streak_savers_used,
		"streak_saved_date": streak_saved_date,
		"is_dark": InkTheme.is_dark,
		"theme_id": InkTheme.current_theme_id,
		"bgm_enabled": AudioFX.bgm_enabled,
		"sfx_muted": AudioFX.muted,
		"zen_mode": zen_mode,
		"guide_mastered": guide_mastered
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()
	if CloudSync != null:
		CloudSync.request_sync_soon(2.0)

func export_cloud_blob() -> Dictionary:
	return {
		"player_name": player_name,
		"highest_unlocked": highest_unlocked,
		"level_stars": level_stars,
		"level_best_moves": level_best_moves,
		"level_best_time_ms": level_best_time_ms,
		"level_hintless": level_hintless,
		"level_best_riq": level_best_riq,
		"weekly_clears": weekly_clears,
		"endless_cleared": endless_cleared,
		"endless_best_streak": endless_best_streak,
		"endless_best_par_streak": endless_best_par_streak,
		"daily_last_date": daily_last_date,
		"daily_streak": daily_streak,
		"daily_best_streak": daily_best_streak,
		"daily_extreme_cleared": daily_extreme_cleared,
		"daily_best_moves": daily_best_moves,
		"is_pro": is_pro,
		"collector_pack_owned": collector_pack_owned
	}

func merge_cloud_blob(blob: Dictionary) -> bool:
	if blob.is_empty():
		return false
	var changed: bool = false
	var c_nm: String = str(blob.get("player_name", "")).strip_edges()
	if not c_nm.is_empty() and c_nm != "Player" and player_name == "Player":
		player_name = c_nm; changed = true
	var c_hu: int = int(blob.get("highest_unlocked", 0))
	if c_hu > highest_unlocked:
		highest_unlocked = c_hu; changed = true
	var c_stars: Variant = blob.get("level_stars", {})
	if c_stars is Dictionary:
		for k in c_stars.keys():
			var v: int = int(c_stars[k])
			if v > int(level_stars.get(k, 0)):
				level_stars[k] = v; changed = true
	var c_mv: Variant = blob.get("level_best_moves", {})
	if c_mv is Dictionary:
		for k in c_mv.keys():
			var v: int = int(c_mv[k])
			if not level_best_moves.has(k) or v < int(level_best_moves[k]):
				level_best_moves[k] = v; changed = true
	var c_tm: Variant = blob.get("level_best_time_ms", {})
	if c_tm is Dictionary:
		for k in c_tm.keys():
			var v: int = int(c_tm[k])
			if v > 0 and (not level_best_time_ms.has(k) or v < int(level_best_time_ms[k])):
				level_best_time_ms[k] = v; changed = true
	var c_hl: Variant = blob.get("level_hintless", {})
	if c_hl is Dictionary:
		for k in c_hl.keys():
			if bool(c_hl[k]) and not bool(level_hintless.get(k, false)):
				level_hintless[k] = true; changed = true
	var c_rq: Variant = blob.get("level_best_riq", {})
	if c_rq is Dictionary:
		for k in c_rq.keys():
			var v: int = int(c_rq[k])
			if v > int(level_best_riq.get(k, 0)):
				level_best_riq[k] = v; changed = true
	endless_cleared = maxi(endless_cleared, int(blob.get("endless_cleared", 0)))
	endless_best_streak = maxi(endless_best_streak, int(blob.get("endless_best_streak", 0)))
	endless_best_par_streak = maxi(endless_best_par_streak, int(blob.get("endless_best_par_streak", 0)))
	daily_best_streak = maxi(daily_best_streak, int(blob.get("daily_best_streak", 0)))
	daily_extreme_cleared = maxi(daily_extreme_cleared, int(blob.get("daily_extreme_cleared", 0)))
	if bool(blob.get("is_pro", false)) and not is_pro:
		is_pro = true; changed = true
	if bool(blob.get("collector_pack_owned", false)) and not collector_pack_owned:
		collector_pack_owned = true; changed = true
	if changed:
		save_data()
	return changed

func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		if DisplayServer.get_name() != "headless":
			InkTheme.set_dark_mode(DisplayServer.is_dark_mode())
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if raw is Dictionary:
		highest_unlocked = int(raw.get("highest_unlocked", 0))
		var ls: Variant = raw.get("level_stars", {})
		if ls is Dictionary: level_stars = ls.duplicate(true)
		var lm: Variant = raw.get("level_best_moves", {})
		if lm is Dictionary: level_best_moves = lm.duplicate(true)
		var ltm: Variant = raw.get("level_best_time_ms", {})
		if ltm is Dictionary: level_best_time_ms = ltm.duplicate(true)
		var lms: Variant = raw.get("level_best_moves_seq", {})
		if lms is Dictionary: level_best_moves_seq = lms.duplicate(true)
		var lh: Variant = raw.get("level_hintless", {})
		if lh is Dictionary: level_hintless = lh.duplicate(true)
		var lr: Variant = raw.get("level_best_riq", {})
		if lr is Dictionary: level_best_riq = lr.duplicate(true)
		var wc: Variant = raw.get("weekly_clears", {})
		if wc is Dictionary: weekly_clears = wc.duplicate(true)
		var frs: Variant = raw.get("friend_rivals", [])
		if frs is Array:
			friend_rivals.clear()
			for item in frs:
				if item is Dictionary:
					friend_rivals.append(item.duplicate(true))
		endless_cleared = int(raw.get("endless_cleared", 0))
		endless_best_streak = int(raw.get("endless_best_streak", 0))
		endless_par_streak = int(raw.get("endless_par_streak", 0))
		endless_best_par_streak = int(raw.get("endless_best_par_streak", 0))
		daily_last_date = str(raw.get("daily_last_date", ""))
		daily_streak = int(raw.get("daily_streak", 0))
		daily_best_streak = int(raw.get("daily_best_streak", 0))
		daily_extreme_cleared = int(raw.get("daily_extreme_cleared", 0))
		var dbm: Variant = raw.get("daily_best_moves", {})
		if dbm is Dictionary: daily_best_moves = dbm.duplicate(true)
		var rs: Variant = raw.get("recent_seeds", [])
		if rs is Array:
			recent_seeds.clear()
			for item in rs:
				recent_seeds.append(str(item))
		player_name = str(raw.get("player_name", "Player"))
		relay_url = str(raw.get("relay_url", "ws://127.0.0.1:8765"))
		is_pro = bool(raw.get("is_pro", false))
		collector_pack_owned = bool(raw.get("collector_pack_owned", false))
		free_hints_remaining = int(raw.get("free_hints_remaining", 3))
		hint_reset_date = str(raw.get("hint_reset_date", ""))
		trial_theme_id = str(raw.get("trial_theme_id", ""))
		trial_expires_unix = int(raw.get("trial_expires_unix", 0))
		streak_savers_used = int(raw.get("streak_savers_used", 0))
		streak_saved_date = str(raw.get("streak_saved_date", ""))
		var tid: String = str(raw.get("theme_id", ""))
		if not tid.is_empty():
			InkTheme.set_theme_id(tid)
		else:
			InkTheme.set_dark_mode(bool(raw.get("is_dark", false)))
		AudioFX.bgm_enabled = bool(raw.get("bgm_enabled", true))
		AudioFX.muted = bool(raw.get("sfx_muted", false))
		zen_mode = bool(raw.get("zen_mode", false))
		guide_mastered.clear()
		for gid in raw.get("guide_mastered", []):
			guide_mastered.append(str(gid))
