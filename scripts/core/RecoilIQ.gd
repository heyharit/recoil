class_name RecoilIQ
extends RefCounted

## Deterministic Cognitive Skill & Speed Rating ("rIQ") Engine for RECOIL.
## Zero fake RNG scores: every point of rIQ is derived mathematically from
## solver-verified Par depth, active mechanic complexity, move efficiency,
## millisecond speedrun tempo, and Hintless solo verification.

const BASE_RIQ: int = 85

const TIERS: Array[Dictionary] = [
	{"min": 145, "name": "Quantum Apex", "badge": "◈ APEX"},
	{"min": 130, "name": "Grandmaster",  "badge": "★ GM"},
	{"min": 115, "name": "Architect",    "badge": "◆ ARCH"},
	{"min": 100, "name": "Tactician",    "badge": "▲ TACT"},
	{"min": 0,   "name": "Initiate",     "badge": "● INIT"}
]

const BENCHMARK_RIVALS: Array[Dictionary] = [
	{"name": "Mina",    "riq": 94,  "stars": 18,  "elite": false, "tag": "Benchmark"},
	{"name": "Tariq",   "riq": 102, "stars": 42,  "elite": false, "tag": "Benchmark"},
	{"name": "Elena",   "riq": 110, "stars": 72,  "elite": false, "tag": "Benchmark"},
	{"name": "Devon",   "riq": 118, "stars": 105, "elite": false, "tag": "Benchmark"},
	{"name": "Soren",   "riq": 126, "stars": 135, "elite": true,  "tag": "Benchmark"},
	{"name": "Kaito",   "riq": 133, "stars": 162, "elite": true,  "tag": "Benchmark"},
	{"name": "Vesper",  "riq": 140, "stars": 186, "elite": true,  "tag": "Benchmark"},
	{"name": "Noether", "riq": 146, "stars": 204, "elite": true,  "tag": "Benchmark"},
	{"name": "Gauss",   "riq": 152, "stars": 216, "elite": true,  "tag": "Benchmark"},
	{"name": "Laplace", "riq": 158, "stars": 225, "elite": true,  "tag": "Benchmark"}
]

static func get_tier_info(riq: int) -> Dictionary:
	for t in TIERS:
		if riq >= int(t["min"]):
			return t
	return TIERS[TIERS.size() - 1]

static func compute_stage_profile(lvl: Dictionary) -> Dictionary:
	var cols: int = maxi(4, int(lvl.get("cols", 5)))
	var rows: int = maxi(4, int(lvl.get("rows", 5)))
	var par: int = maxi(1, int(lvl.get("par", 1)))
	var grid: Dictionary = lvl.get("grid", {})

	var has_twin: bool = false
	var has_glass: bool = false
	var has_ice: bool = false
	var has_bomb: bool = false
	var has_gear: bool = false
	var has_portal: bool = false

	for v in grid.values():
		var t: Dictionary = v
		var tp: String = str(t.get("type", ""))
		if tp == "arrow" and int(t.get("charges", 1)) >= 2:
			has_twin = true
		elif tp == "glass":
			has_glass = true
		elif tp == "ice":
			has_ice = true
		elif tp == "bomb":
			has_bomb = true
		elif tp == "gear":
			has_gear = true
		elif tp == "portal":
			has_portal = true

	var mech_pts: int = 0
	var tags: Array[String] = []
	if has_glass:
		mech_pts += 1; tags.append("Glass")
	if has_twin:
		mech_pts += 2; tags.append("2× Twin")
	if has_ice:
		mech_pts += 3; tags.append("Ice")
	if has_bomb:
		mech_pts += 3; tags.append("Bomb")
	if has_gear:
		mech_pts += 4; tags.append("Gear")
	if has_portal:
		mech_pts += 5; tags.append("Portal")
	if bool(lvl.get("is_extreme", false)):
		mech_pts += 4

	var grid_bonus: int = maxi(0, cols - 5) * 3
	var par_pts: int = mini(40, int(round(float(par) * 3.1)))
	var iq_target: int = clampi(86 + par_pts + mech_pts + grid_bonus, 88, 164)
	var target_time_ms: int = 2000 + par * 2100 + maxi(0, cols - 5) * 1800

	return {
		"iq_target": iq_target,
		"target_time_ms": target_time_ms,
		"par": par,
		"cols": cols,
		"rows": rows,
		"tags": tags
	}

static func evaluate_clear_iq(lvl: Dictionary, moves: int, time_ms: int, hint_used: bool) -> Dictionary:
	var prof := compute_stage_profile(lvl)
	var ceil_iq: float = float(prof["iq_target"])
	var par: int = int(prof["par"])
	var target_ms: int = int(prof["target_time_ms"])

	var eff: float = clampf(float(par) / float(maxi(par, moves)), 0.45, 1.0)
	var tempo_mult: float = 0.92
	if time_ms > 0:
		if time_ms <= target_ms:
			var speed_gain: float = clampf((float(target_ms) / float(maxi(1500, time_ms))) - 1.0, 0.0, 0.35)
			tempo_mult = 1.0 + speed_gain * 0.12
		else:
			var slow_pen: float = clampf(float(time_ms - target_ms) / (float(target_ms) * 2.5), 0.0, 0.14)
			tempo_mult = 1.0 - slow_pen

	var hint_mult: float = 0.78 if hint_used else 1.0
	var raw_iq: float = float(BASE_RIQ) + (ceil_iq - float(BASE_RIQ)) * eff * tempo_mult * hint_mult
	var earned: int = clampi(int(round(raw_iq)), BASE_RIQ, 168)
	var beat_target: bool = (moves <= par) and (time_ms > 0 and time_ms <= target_ms) and (not hint_used)
	var grade: String = "Peak Speed + Par" if beat_target else ("Optimal Moves" if (moves <= par and not hint_used) else ("Solved (Hint Used)" if hint_used else "Solved Solo"))

	return {
		"earned_iq": earned,
		"target_iq": int(prof["iq_target"]),
		"target_time_ms": target_ms,
		"hintless": not hint_used,
		"beat_target": beat_target,
		"efficiency": eff,
		"grade_label": grade
	}

static func compute_player_summary() -> Dictionary:
	var stage_scores: Array[int] = []
	var max_cleared_idx: int = -1
	var max_cleared_title: String = "None yet"
	var max_cleared_iq: int = 0
	var par_clears: int = 0
	var fast_clears: int = 0
	var solo_clears: int = 0

	for k_var in SaveProgress.level_best_moves.keys():
		var k: String = str(k_var)
		if not k.is_valid_int():
			continue
		var idx: int = int(k)
		if idx < 0 or idx >= LevelBank.LEVEL_COUNT:
			continue
		var lvl := LevelBank.get_level(idx)
		var moves: int = int(SaveProgress.level_best_moves[k])
		var time_ms: int = int(SaveProgress.level_best_time_ms.get(k, 0))
		var hintless: bool = bool(SaveProgress.level_hintless.get(k, true))
		var stored_iq: int = int(SaveProgress.level_best_riq.get(k, 0))
		var eval := evaluate_clear_iq(lvl, moves, time_ms, not hintless)
		var iq_val: int = maxi(stored_iq, int(eval["earned_iq"]))
		stage_scores.append(iq_val)

		if idx > max_cleared_idx:
			max_cleared_idx = idx
		if iq_val > max_cleared_iq:
			max_cleared_iq = iq_val
			max_cleared_title = str(lvl.get("title", "Stage %02d" % (idx + 1)))
		if int(SaveProgress.level_stars.get(k, 0)) >= 3:
			par_clears += 1
		if bool(eval["beat_target"]):
			fast_clears += 1
		if hintless:
			solo_clears += 1

	stage_scores.sort()
	stage_scores.reverse()

	var n_cleared: int = stage_scores.size()
	var player_riq: float = float(BASE_RIQ)
	if n_cleared > 0:
		var top_k: int = mini(10, n_cleared)
		var weighted_sum: float = 0.0
		var weight_total: float = 0.0
		for i in range(top_k):
			var w: float = float(top_k - i)
			weighted_sum += float(stage_scores[i]) * w
			weight_total += w
		var top_avg: float = weighted_sum / maxf(1.0, weight_total)
		var breadth_bonus: float = minf(6.0, float(n_cleared) * 0.12)
		var feat_bonus: float = minf(8.0, float(SaveProgress.daily_extreme_cleared) * 1.8 + float(SaveProgress.endless_best_par_streak) * 0.65)
		player_riq = top_avg + breadth_bonus + feat_bonus

	var total_riq: int = clampi(int(round(player_riq)), BASE_RIQ, 168)
	var tier_info := get_tier_info(total_riq)

	var lookahead_ax: int = clampi(int(round(float(maxi(0, max_cleared_iq - BASE_RIQ)) * 1.42)), 0, 100)
	var chain_ax: int = clampi(int(round((float(par_clears) / float(maxi(1, n_cleared))) * 70.0 + minf(30.0, float(par_clears) * 0.8))), 0, 100) if n_cleared > 0 else 0
	var tempo_ax: int = clampi(int(round((float(fast_clears) / float(maxi(1, n_cleared))) * 75.0 + minf(25.0, float(fast_clears) * 1.2))), 0, 100) if n_cleared > 0 else 0
	var endurance_ax: int = clampi(
		SaveProgress.daily_best_streak * 6
		+ SaveProgress.daily_extreme_cleared * 12
		+ SaveProgress.endless_best_par_streak * 5
		+ SaveProgress.get_weekly_cleared_count(LevelBank.get_current_week_key()) * 5,
		0, 100
	)

	return {
		"riq": total_riq,
		"tier": str(tier_info["name"]),
		"badge": str(tier_info["badge"]),
		"cleared_count": n_cleared,
		"solo_count": solo_clears,
		"par_count": par_clears,
		"fast_count": fast_clears,
		"total_stars": SaveProgress.get_total_stars(),
		"top_clear_title": max_cleared_title,
		"top_clear_iq": max_cleared_iq,
		"axes": {
			"lookahead": lookahead_ax,
			"chains": chain_ax,
			"tempo": tempo_ax,
			"endurance": endurance_ax
		}
	}

static func get_rivals_and_target(summary: Dictionary, cloud_ladder: Dictionary = {}) -> Dictionary:
	var my_riq: int = int(summary.get("riq", BASE_RIQ))
	var entries: Array[Dictionary] = []

	for b in BENCHMARK_RIVALS:
		entries.append(b.duplicate(true))
	for fr in SaveProgress.friend_rivals:
		if fr is Dictionary:
			var c: Dictionary = fr.duplicate(true)
			c["tag"] = "Friend"
			entries.append(c)

	var seen_world: Dictionary = {}
	for w_arr_key in ["top", "above"]:
		var arr: Variant = cloud_ladder.get(w_arr_key, [])
		if arr is Array:
			for w in arr:
				if not (w is Dictionary) or bool(w.get("is_self", false)):
					continue
				var w_key := "%s|%d|%d" % [str(w.get("name", "")), int(w.get("riq", 85)), int(w.get("stars", 0))]
				if seen_world.has(w_key):
					continue
				seen_world[w_key] = true
				entries.append({
					"name": str(w.get("name", "Player")),
					"riq": int(w.get("riq", 85)),
					"stars": int(w.get("stars", 0)),
					"elite": bool(w.get("elite", false)),
					"tag": "World"
				})

	entries.append({
		"name": SaveProgress.player_name,
		"riq": my_riq,
		"stars": int(summary.get("total_stars", 0)),
		"elite": MonetizationManager.is_pro(),
		"tag": "YOU",
		"is_self": true
	})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a["riq"])
		var rb: int = int(b["riq"])
		if ra != rb:
			return ra > rb
		if bool(a.get("is_self", false)) != bool(b.get("is_self", false)):
			return bool(a.get("is_self", false))
		return int(a.get("stars", 0)) > int(b.get("stars", 0))
	)

	var my_rank: int = entries.size()
	var next_rival: Dictionary = {}
	for i in range(entries.size()):
		if bool(entries[i].get("is_self", false)):
			my_rank = i + 1
			if i > 0:
				next_rival = entries[i - 1]
			break

	# Pick the best unlocked stage to beat in order to overtake Next Rival
	var rec_idx: int = clampi(SaveProgress.highest_unlocked, 0, LevelBank.LEVEL_COUNT - 1)
	var target_goal: int = int(next_rival.get("riq", my_riq + 4))
	for i in range(mini(SaveProgress.highest_unlocked + 1, LevelBank.LEVEL_COUNT)):
		var lvl := LevelBank.get_level(i)
		var prof := compute_stage_profile(lvl)
		var cur_best: int = int(SaveProgress.level_best_riq.get(str(i), 0))
		if int(prof["iq_target"]) >= maxi(my_riq + 2, target_goal - 2) and cur_best < int(prof["iq_target"]):
			rec_idx = i
			break

	var rec_lvl := LevelBank.get_level(rec_idx)
	var rec_prof := compute_stage_profile(rec_lvl)
	var rec_sec: float = float(rec_prof["target_time_ms"]) / 1000.0
	var action_hint: String = ""
	if not next_rival.is_empty():
		var gap: int = maxi(1, int(next_rival["riq"]) - my_riq)
		action_hint = "+%d rIQ to pass %s — clear Stage %02d at Par %d in ≤%.1fs (solo)" % [
			gap, str(next_rival["name"]), rec_idx + 1, int(rec_prof["par"]), rec_sec
		]
	else:
		action_hint = "#1 APEX! Push Stage %02d (%d rIQ) or 8×8 Extreme Daily!" % [rec_idx + 1, int(rec_prof["iq_target"])]

	return {
		"ladder": entries,
		"rank": my_rank,
		"total": entries.size(),
		"next_rival": next_rival,
		"rec_stage_idx": rec_idx,
		"action_hint": action_hint
	}

static func _clean_card_name(raw_name: String) -> String:
	var out: String = ""
	var up := raw_name.strip_edges().to_upper()
	for i in range(mini(10, up.length())):
		var ch := up.substr(i, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out if not out.is_empty() else "PLAYER"

static func encode_card_code(summary: Dictionary) -> String:
	var nm: String = _clean_card_name(SaveProgress.player_name)
	var riq: int = int(summary.get("riq", BASE_RIQ))
	var ax: Dictionary = summary.get("axes", {})
	var l_ax: int = clampi(int(ax.get("lookahead", 0)), 0, 100)
	var c_ax: int = clampi(int(ax.get("chains", 0)), 0, 100)
	var t_ax: int = clampi(int(ax.get("tempo", 0)), 0, 100)
	var e_ax: int = clampi(int(ax.get("endurance", 0)), 0, 100)
	var stars: int = int(summary.get("total_stars", 0))
	var flag: String = "E" if MonetizationManager.is_pro() else "S"
	var chk: int = (riq * 7 + l_ax * 3 + c_ax * 5 + stars * 11) % 36
	return "RCARD-%s-%d-%d.%d.%d.%d-%d-%s%s" % [nm, riq, l_ax, c_ax, t_ax, e_ax, stars, flag, LevelBank._to_base36(chk)]

static func decode_card_code(raw_code: String) -> Dictionary:
	var code: String = raw_code.strip_edges().to_upper()
	if not code.begins_with("RCARD-"):
		return {}
	var parts: PackedStringArray = code.split("-")
	if parts.size() < 6:
		return {}
	var nm: String = _clean_card_name(parts[1])
	if not parts[2].is_valid_int() or not parts[4].is_valid_int():
		return {}
	var riq: int = clampi(int(parts[2]), BASE_RIQ, 170)
	var ax_parts := parts[3].split(".")
	if ax_parts.size() != 4:
		return {}
	var l_ax: int = clampi(int(ax_parts[0]), 0, 100)
	var c_ax: int = clampi(int(ax_parts[1]), 0, 100)
	var t_ax: int = clampi(int(ax_parts[2]), 0, 100)
	var e_ax: int = clampi(int(ax_parts[3]), 0, 100)
	var stars: int = clampi(int(parts[4]), 0, LevelBank.LEVEL_COUNT * 3)
	var flag_tok: String = parts[5]
	var elite: bool = flag_tok.begins_with("E")
	var expected_chk: String = LevelBank._to_base36((riq * 7 + l_ax * 3 + c_ax * 5 + stars * 11) % 36)
	if flag_tok.length() < 2 or flag_tok.substr(1) != expected_chk:
		return {}
	return {
		"name": nm,
		"riq": riq,
		"stars": stars,
		"elite": elite,
		"axes": {"lookahead": l_ax, "chains": c_ax, "tempo": t_ax, "endurance": e_ax},
		"code": code
	}
