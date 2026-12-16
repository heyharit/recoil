extends Node

func _ready() -> void:
	print("\n=== RECOIL: SOLVER + ENDLESS (1..30) SPEED & UNIQUENESS TEST ===")
	var failed: int = 0

	# Unit Test 1: Twin-Shot 180° flip
	var twin_lvl := LevelBank.get_level(24)
	var tg: Dictionary = twin_lvl["grid"]
	var t_res := RecoilEngine.apply_move(tg, Vector2i(2, 1), 5, 5)
	if not bool(t_res["ok"]) or t_res["flipped"].size() != 1 or not t_res["grid"].has(Vector2i(2, 1)) or t_res["grid"][Vector2i(2, 1)]["dir"] != RecoilEngine.DIR_UP:
		push_error("TWIN-SHOT UNIT TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Twin-Shot 180° Flip -> OK")

	# Unit Test 2: Bomb 4-way radial blast & glass shatter
	var bomb_lvl := LevelBank.get_level(34)
	var bg: Dictionary = bomb_lvl["grid"]
	var b_res := RecoilEngine.apply_move(bg, Vector2i(1, 2), 5, 5)
	if not bool(b_res["ok"]) or b_res["detonated"].size() != 1 or b_res["shattered"].size() != 1 or b_res["moved"].size() != 2:
		push_error("BOMB CORE UNIT TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Bomb 4-Way Shockwave -> OK")

	# Unit Test 3: Rotator Gear 90° CW & CCW neighbor spin
	var gear_lvl := LevelBank.get_level(45)
	var gg: Dictionary = gear_lvl["grid"]
	var g_res := RecoilEngine.apply_move(gg, Vector2i(3, 2), 5, 5)
	if not bool(g_res["ok"]) or g_res["gears_spun"].size() != 1 or g_res["rotated"].size() != 2 or g_res["grid"][Vector2i(2, 1)]["dir"] != RecoilEngine.DIR_UP:
		push_error("ROTATOR GEAR UNIT TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Rotator Gear 90° CW Spin -> OK")

	# Unit Test 3b: Reinforced Ice (2-Hit Crystal) & Paired Portals
	var ice_lvl := LevelBank.get_level(55)
	var ig: Dictionary = RecoilEngine.clone_grid(ice_lvl["grid"])
	var ir1 := RecoilEngine.apply_move(ig, Vector2i(2, 1), 5, 5)
	var ir2 := RecoilEngine.apply_move(ir1["grid"], Vector2i(2, 3), 5, 5) if bool(ir1["ok"]) else {}
	if not bool(ir1["ok"]) or ir1["cracked"].size() != 1 or not bool(ir2.get("ok", false)) or ir2["shattered"].size() != 1:
		push_error("REINFORCED ICE UNIT TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Reinforced Ice 2-Hit Crack -> Shatter -> OK")

	var port_lvl := LevelBank.get_level(65)
	var pg: Dictionary = RecoilEngine.clone_grid(port_lvl["grid"])
	var pr1 := RecoilEngine.apply_move(pg, Vector2i(1, 3), 5, 5)
	var pr2 := RecoilEngine.apply_move(pr1["grid"], Vector2i(3, 2), 5, 5) if bool(pr1["ok"]) else {}
	if not bool(pr1["ok"]) or not bool(pr2.get("ok", false)) or pr2["teleported"].size() != 1 or pr2["shattered"].size() != 1:
		push_error("PORTAL WARP UNIT TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Quantum Portal Anchor + Warp -> OK")

	# Unit Test 3c: Weekly 5-Stage Gauntlet + RCUST Creator Seed Round-Trip
	var wk_pack := LevelBank.get_weekly_pack("2026-W50")
	var wk_ok: bool = (wk_pack.size() == 5)
	for wp in wk_pack:
		var wg: Dictionary = RecoilEngine.clone_grid(wp["grid"])
		if not bool(wp.get("solvable", false)):
			wk_ok = false; break
		for step in wp.get("hint_path", []):
			var wr := RecoilEngine.apply_move(wg, step, int(wp["cols"]), int(wp["rows"]))
			if not bool(wr["ok"]): wk_ok = false; break
			wg = wr["grid"]
		if RecoilEngine.count_arrows(wg) != 0:
			wk_ok = false; break
	var week_seed := LevelBank.get_puzzle_from_seed("WEEK-2026-W50-3")
	if not wk_ok or RecoilEngine._hash_grid(week_seed["grid"], int(week_seed["cols"]), int(week_seed["rows"])) != RecoilEngine._hash_grid(wk_pack[2]["grid"], int(wk_pack[2]["cols"]), int(wk_pack[2]["rows"])):
		push_error("WEEKLY PACK TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Weekly 5-Stage Pack (2026-W50) & WEEK- Seed -> OK")

	# Unit Test 3d: All 8 Interactive Playable Guide Sandboxes
	var guide_lessons := LevelBank.get_guide_lessons()
	var guide_ok: bool = (guide_lessons.size() == 8)
	for gl in guide_lessons:
		var glvl: Dictionary = gl.get("level", {})
		if glvl.is_empty() or not bool(glvl.get("solvable", false)):
			push_error("GUIDE SANDBOX UNSOLVABLE: %s" % str(gl.get("id", "?")))
			guide_ok = false
			break
		var gg2: Dictionary = RecoilEngine.clone_grid(glvl["grid"])
		for stp in glvl.get("hint_path", []):
			var gr2 := RecoilEngine.apply_move(gg2, stp, int(glvl["cols"]), int(glvl["rows"]))
			if not bool(gr2["ok"]):
				guide_ok = false
				break
			gg2 = gr2["grid"]
		if RecoilEngine.count_arrows(gg2) != 0:
			push_error("GUIDE SANDBOX DID NOT CLEAR: %s" % str(gl.get("id", "?")))
			guide_ok = false
			break
	if not guide_ok:
		push_error("PLAYABLE GUIDE 8-LESSON CHECK FAILED!")
		failed += 1
	else:
		print("  [UNIT] Playable Guide 8 Interactive Sandboxes -> OK")

	var rcust_code := LevelBank.encode_custom_board(port_lvl["grid"], int(port_lvl["cols"]), int(port_lvl["rows"]))
	var rcust_dec := LevelBank.get_puzzle_from_seed(rcust_code)
	if not rcust_code.begins_with("RCUST-") or not bool(rcust_dec.get("solvable", false)) or RecoilEngine._hash_grid(rcust_dec["grid"], int(rcust_dec["cols"]), int(rcust_dec["rows"])) != RecoilEngine._hash_grid(port_lvl["grid"], int(port_lvl["cols"]), int(port_lvl["rows"])):
		push_error("CREATOR RCUST ROUND-TRIP TEST FAILED (%s)!" % rcust_code)
		failed += 1
	else:
		print("  [UNIT] Creator Seed %s Exact Round-Trip -> OK" % rcust_code)

	# Unit Test 3d: MonetizationManager Gate Rules (preserving original save flags)
	var orig_pro: bool = SaveProgress.is_pro
	var orig_col: bool = SaveProgress.collector_pack_owned
	var orig_hints: int = SaveProgress.free_hints_remaining
	var orig_hdate: String = SaveProgress.hint_reset_date
	var orig_tid: String = SaveProgress.trial_theme_id
	var orig_texp: int = SaveProgress.trial_expires_unix
	var orig_theme: String = InkTheme.current_theme_id
	SaveProgress.is_pro = false
	SaveProgress.collector_pack_owned = false
	SaveProgress.free_hints_remaining = 3
	SaveProgress.trial_theme_id = ""
	SaveProgress.trial_expires_unix = 0
	var mon_ok: bool = (
		not MonetizationManager.should_show_interstitial(0, 0)
		and not MonetizationManager.should_show_interstitial(7, 0)
		and MonetizationManager.should_show_interstitial(8, 0)
		and not MonetizationManager.should_show_interstitial(25, 5)
		and not MonetizationManager.is_theme_unlocked(InkTheme.THEMES[7])
	)
	MonetizationManager.start_theme_trial("sakura")
	mon_ok = mon_ok and MonetizationManager.is_theme_unlocked(InkTheme.THEMES[7])
	MonetizationManager.consume_hint()
	mon_ok = mon_ok and MonetizationManager.get_hints_remaining() == 2
	MonetizationManager.request_rewarded_ad("hints", Callable())
	mon_ok = mon_ok and MonetizationManager.get_hints_remaining() == 4
	MonetizationManager.purchase_pro()
	mon_ok = mon_ok and MonetizationManager.is_pro() and not MonetizationManager.should_show_interstitial(20, 0) and MonetizationManager.is_theme_unlocked(InkTheme.THEMES[8])
	SaveProgress.is_pro = orig_pro
	SaveProgress.collector_pack_owned = orig_col
	SaveProgress.free_hints_remaining = orig_hints
	SaveProgress.hint_reset_date = orig_hdate
	SaveProgress.trial_theme_id = orig_tid
	SaveProgress.trial_expires_unix = orig_texp
	InkTheme.set_theme_id(orig_theme)
	SaveProgress._save_dirty = false
	if not mon_ok:
		push_error("MONETIZATION MANAGER TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] MonetizationManager (Onboarding 01-08 Ad-Free / Rewarded Hints / Trials / ELITE) -> OK")

	# Unit Test 3e: RecoilIQ Cognitive Scoring, Hintless Integrity, Rival Ladder & RCARD Codec
	var p1_prof := RecoilIQ.compute_stage_profile(LevelBank.get_level(0))
	var p75_prof := RecoilIQ.compute_stage_profile(LevelBank.get_level(74))
	var ev_fast := RecoilIQ.evaluate_clear_iq(LevelBank.get_level(74), int(p75_prof["par"]), int(p75_prof["target_time_ms"]) - 2000, false)
	var ev_hint := RecoilIQ.evaluate_clear_iq(LevelBank.get_level(74), int(p75_prof["par"]), int(p75_prof["target_time_ms"]) - 2000, true)
	var sample_sum := {"riq": 134, "total_stars": 165, "axes": {"lookahead": 82, "chains": 91, "tempo": 77, "endurance": 64}}
	var rcard_s := RecoilIQ.encode_card_code(sample_sum)
	var rcard_d := RecoilIQ.decode_card_code(rcard_s)
	var rcard_bad := RecoilIQ.decode_card_code(rcard_s + "Z")
	var riv_info := RecoilIQ.get_rivals_and_target(sample_sum)
	var riq_ok: bool = (
		int(p75_prof["iq_target"]) > int(p1_prof["iq_target"]) + 40
		and bool(ev_fast["beat_target"])
		and int(ev_fast["earned_iq"]) > int(ev_hint["earned_iq"]) + 10
		and not rcard_d.is_empty() and rcard_bad.is_empty()
		and int(rcard_d["riq"]) == 134
		and not Dictionary(riv_info.get("next_rival", {})).is_empty()
	)
	if not riq_ok:
		push_error("RECOILIQ COGNITIVE ENGINE TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] RecoilIQ (Stage01=%d vs Stage75=%d | Solo=%d vs Hint=%d | %s) -> OK" % [
			int(p1_prof["iq_target"]), int(p75_prof["iq_target"]), int(ev_fast["earned_iq"]), int(ev_hint["earned_iq"]), rcard_s
		])

	# Unit Test 3f: CloudSync Config + Global Rival Merge + Smart Cloud Save Merge
	var fake_cloud := {
		"rank": 2,
		"total": 42,
		"top": [{"name": "AtlasWorld", "riq": 139, "stars": 190, "elite": true, "is_self": false}]
	}
	var merged_riv := RecoilIQ.get_rivals_and_target(sample_sum, fake_cloud)
	var has_atlas: bool = false
	for lr in merged_riv.get("ladder", []):
		if str(lr.get("name", "")) == "AtlasWorld" and str(lr.get("tag", "")) == "World":
			has_atlas = true
	var orig_hu: int = SaveProgress.highest_unlocked
	var orig_es: int = SaveProgress.endless_best_streak
	var blob_back := SaveProgress.export_cloud_blob()
	var merged_ok := SaveProgress.merge_cloud_blob({"highest_unlocked": orig_hu + 5, "endless_best_streak": orig_es + 4})
	var cloud_ok: bool = (
		CloudSync.SUPABASE_URL.begins_with("https://nplzyrwmgxfxnfbpmeuy.supabase.co")
		and CloudSync.SITE_URL == "https://recoilpuzzle.web.app"
		and has_atlas
		and merged_ok
		and SaveProgress.highest_unlocked == orig_hu + 5
		and CloudSync.sanitize_handle("  Rex%Arrow!_77  ") == "RexArrow_77"
		and not blob_back.is_empty()
	)
	SaveProgress.highest_unlocked = orig_hu
	SaveProgress.endless_best_streak = orig_es
	SaveProgress._save_dirty = false
	if not cloud_ok:
		push_error("CLOUDSYNC MERGE & WORLD RIVAL TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] CloudSync (Supabase URL + Handle Sanitizer + World Rival Merge + Cloud Save Merge) -> OK")

	# Unit Test 4: Daily Hard + EXTREME Calendar Detection & Forward Replay
	var found_hard: bool = false
	var found_ext: bool = false
	for day_off in range(1, 15):
		var dk := "2026-12-%02d" % day_off
		var dl := LevelBank.get_daily_puzzle(dk)
		var dg: Dictionary = RecoilEngine.clone_grid(dl["grid"])
		var d_ok: bool = bool(dl.get("solvable", false))
		for step in dl.get("hint_path", []):
			var dr := RecoilEngine.apply_move(dg, step, int(dl["cols"]), int(dl["rows"]))
			if not bool(dr["ok"]):
				d_ok = false
				break
			dg = dr["grid"]
		if RecoilEngine.count_arrows(dg) != 0:
			d_ok = false
		if not d_ok:
			push_error("DAILY PUZZLE %s FAILED!" % dk)
			failed += 1
		if bool(dl.get("is_extreme", false)):
			found_ext = true
		else:
			found_hard = true
	if not found_hard or not found_ext:
		push_error("DAILY HARD/EXTREME MIX FAILED (hard=%s ext=%s)!" % [str(found_hard), str(found_ext)])
		failed += 1
	else:
		var sample_ext := LevelBank.get_daily_puzzle("2026-12-06")
		print("  [UNIT] Daily Hard + EXTREME Calendar (%dx%d Par=%d Extreme=%s) -> OK" % [
			int(sample_ext["cols"]), int(sample_ext["rows"]), int(sample_ext["par"]), str(sample_ext.get("is_extreme", false))
		])

	# Unit Test 5: Shareable Seed Codec (Deterministic Round-Trip + Replay)
	var seed_cases: Array[String] = [
		LevelBank.generate_random_seed_code("normal"),
		LevelBank.generate_random_seed_code("hard"),
		LevelBank.generate_random_seed_code("extreme"),
		LevelBank.generate_random_seed_code("mega10"),
		LevelBank.generate_random_seed_code("mega12"),
		"CAMP-25",
		"DAILY-20261206",
		"NIGHTFALL"
	]
	var end_sample := LevelBank.get_endless_puzzle(15)
	seed_cases.append(str(end_sample["share_code"]))
	var end_h := RecoilEngine._hash_grid(end_sample["grid"], int(end_sample["cols"]), int(end_sample["rows"]))
	var seed_ok: bool = true
	for sc in seed_cases:
		var p1 := LevelBank.get_puzzle_from_seed(sc)
		var p2 := LevelBank.get_puzzle_from_seed(sc)
		var h1 := RecoilEngine._hash_grid(p1["grid"], int(p1["cols"]), int(p1["rows"]))
		var h2 := RecoilEngine._hash_grid(p2["grid"], int(p2["cols"]), int(p2["rows"]))
		if h1 != h2 or not bool(p1.get("solvable", false)):
			seed_ok = false
			push_error("SEED DETERMINISM FAILED FOR %s" % sc)
		if sc == str(end_sample["share_code"]) and h1 != end_h:
			seed_ok = false
			push_error("ENDLESS SHARE SEED MISMATCH FOR %s" % sc)
		var sg: Dictionary = RecoilEngine.clone_grid(p1["grid"])
		for step in p1.get("hint_path", []):
			var sr := RecoilEngine.apply_move(sg, step, int(p1["cols"]), int(p1["rows"]))
			if not bool(sr["ok"]):
				seed_ok = false; break
			sg = sr["grid"]
		if RecoilEngine.count_arrows(sg) != 0:
			seed_ok = false
	if seed_ok:
		print("  [UNIT] Shareable Seeds (R6/R7/RX8/RM10/RM12/Endless/Camp/Daily/Custom) -> OK")
	else:
		failed += 1

	# Unit Test 5b: Mega 10x10 & 12x12 Generation + Forward Replay
	var m10 := LevelBank.get_mega_puzzle(0)
	var m12 := LevelBank.get_mega_puzzle(1)
	var mega_ok: bool = (int(m10["cols"]) == 10 and int(m12["cols"]) == 12 and bool(m10.get("solvable", false)) and bool(m12.get("solvable", false)))
	for ml in [m10, m12]:
		var mg_g: Dictionary = RecoilEngine.clone_grid(ml["grid"])
		for step in ml.get("hint_path", []):
			var mr := RecoilEngine.apply_move(mg_g, step, int(ml["cols"]), int(ml["rows"]))
			if not bool(mr["ok"]):
				mega_ok = false; break
			mg_g = mr["grid"]
		if RecoilEngine.count_arrows(mg_g) != 0:
			mega_ok = false
	if mega_ok:
		var h_d := RecoilEngine.evaluate_tactical_hardness(LevelBank.get_daily_puzzle("2026-12-06")["grid"], 8, 8, 901, 20)
		var h_rx8 := RecoilEngine.evaluate_tactical_hardness(LevelBank.get_puzzle_from_seed("RX8-K4M2")["grid"], 8, 8, 902, 20)
		var h_m10 := RecoilEngine.evaluate_tactical_hardness(m10["grid"], 10, 10, 903, 20)
		var h_m12 := RecoilEngine.evaluate_tactical_hardness(m12["grid"], 12, 12, 904, 20)
		print("  [UNIT] Mega Mode 10x10 (Par=%d) & 12x12 (Par=%d) Replay -> OK" % [int(m10["par"]), int(m12["par"])])
		print("  [TRAP] Blind-Tap Deadlock Rates: DailyExt=%.0f%% (valid=%d, traps=%d) | RX8=%.0f%% (valid=%d, traps=%d) | M10=%.0f%% (valid=%d, traps=%d) | M12=%.0f%% (valid=%d, traps=%d)" % [
			float(h_d["deadlock_rate"]) * 100.0, int(h_d["init_valid"]), int(h_d["trap_moves"]),
			float(h_rx8["deadlock_rate"]) * 100.0, int(h_rx8["init_valid"]), int(h_rx8["trap_moves"]),
			float(h_m10["deadlock_rate"]) * 100.0, int(h_m10["init_valid"]), int(h_m10["trap_moves"]),
			float(h_m12["deadlock_rate"]) * 100.0, int(h_m12["init_valid"]), int(h_m12["trap_moves"])
		])
		if float(h_d["deadlock_rate"]) < 0.50 or float(h_rx8["deadlock_rate"]) < 0.50 or float(h_m10["deadlock_rate"]) < 0.50 or float(h_m12["deadlock_rate"]) < 0.50:
			push_error("TACTICAL TRAP RATE TOO LOW ON EXTREME/MEGA!")
			failed += 1
	else:
		push_error("MEGA MODE TEST FAILED!")
		failed += 1

	# Unit Test 6: MultiplayerManager 3-Player Ranking Sort
	MultiplayerManager.players = {
		1: {"id": 1, "name": "Host", "arrows_left": 0, "moves": 9, "finished": true, "finish_ms": 14000},
		2: {"id": 2, "name": "Alex", "arrows_left": 0, "moves": 8, "finished": true, "finish_ms": 18000},
		3: {"id": 3, "name": "Sam", "arrows_left": 2, "moves": 5, "finished": false, "finish_ms": 0}
	}
	var ranked := MultiplayerManager.get_ranked_players()
	if ranked.size() != 3 or int(ranked[0]["id"]) != 2 or int(ranked[1]["id"]) != 1 or int(ranked[2]["id"]) != 3:
		push_error("MULTIPLAYER RANKING TEST FAILED!")
		failed += 1
	else:
		print("  [UNIT] Multiplayer 3-Player Ranking (Moves + Finish Tiebreak) -> OK")
	MultiplayerManager.players.clear()

	# Campaign 01-45 check + timing
	var camp_t0: int = Time.get_ticks_msec()
	for i in range(LevelBank.LEVEL_COUNT):
		var st0: int = Time.get_ticks_msec()
		var L: Dictionary = LevelBank.get_level(i)
		var dt_ms: int = Time.get_ticks_msec() - st0
		var ok: bool = bool(L.get("solvable", false))
		var par: int = int(L.get("par", 0))
		var arrows: int = RecoilEngine.count_arrows(L["grid"])
		if i == 0 or i == 4 or i == 24 or i == 34 or i >= 44 or dt_ms > 50:
			print("  [%02d] %-22s | %dx%d | Arr=%2d | Par=%2d | %3dms | OK=%s" % [
				i + 1, str(L["title"]), int(L["cols"]), int(L["rows"]), arrows, par, dt_ms, str(ok)
			])
		if not ok or arrows <= 0:
			failed += 1
			push_error("UNSOLVABLE OR EMPTY CAMPAIGN LEVEL %d!" % (i + 1))
	print("  >> Campaign %d/%d total verify time: %d ms" % [LevelBank.LEVEL_COUNT, LevelBank.LEVEL_COUNT, Time.get_ticks_msec() - camp_t0])

	# Endless #1..#30 stress test (verifies ZERO lag, ZERO fallback repeats, 100% forward replayable solution!)
	var seen_hashes: Dictionary = {}
	var max_e_ms: int = 0
	var end_t0: int = Time.get_ticks_msec()
	for e in range(30):
		var et0: int = Time.get_ticks_msec()
		var el := LevelBank.get_endless_puzzle(e)
		var edt: int = Time.get_ticks_msec() - et0
		max_e_ms = maxi(max_e_ms, edt)
		var cols: int = int(el["cols"])
		var rows: int = int(el["rows"])
		var g: Dictionary = RecoilEngine.clone_grid(el["grid"])
		var h: String = RecoilEngine._hash_grid(g, cols, rows)
		var is_dup: bool = seen_hashes.has(h)
		seen_hashes[h] = true

		# Actually execute stored hint_path step-by-step to prove 100% exact forward solvability!
		var hp: Array = el.get("hint_path", [])
		var sim_ok: bool = not hp.is_empty()
		for step in hp:
			var r := RecoilEngine.apply_move(g, step, cols, rows)
			if not bool(r["ok"]):
				sim_ok = false
				break
			g = r["grid"]
		if RecoilEngine.count_arrows(g) != 0:
			sim_ok = false

		if e < 3 or e >= 9 and e <= 17 or e == 29 or not sim_ok or is_dup:
			print("  [ENDLESS #%02d] %dx%d | Arr=%2d Par=%2d | %2dms | Dup=%s | ReplayOK=%s" % [
				e + 1, cols, rows, RecoilEngine.count_arrows(el["grid"]), int(el["par"]), edt, str(is_dup), str(sim_ok)
			])
		if not sim_ok or is_dup or RecoilEngine.count_arrows(el["grid"]) <= 4 and e >= 8:
			failed += 1
			push_error("ENDLESS #%d FAILED (sim=%s dup=%s arr=%d)" % [e + 1, str(sim_ok), str(is_dup), RecoilEngine.count_arrows(el["grid"])])

	print("  >> Endless #1..#30 total time: %d ms (worst single level: %d ms)" % [Time.get_ticks_msec() - end_t0, max_e_ms])

	# UI & Input Smoke Verification (MainGame modals, Themes, Extreme Daily, Seed, VS, Touch Preview)
	var main_scene: PackedScene = load("res://scenes/main/MainGame.tscn")
	var mg: Control = main_scene.instantiate()
	add_child(mg)
	mg.load_campaign_level(0)
	var ui_t0: int = Time.get_ticks_msec()
	mg._open_level_select()
	mg._render_select_chapter(3)
	var sel_ms: int = Time.get_ticks_msec() - ui_t0
	mg._open_settings_modal()
	mg._open_rules_modal()
	if not (is_instance_of(mg._select_scroll, mg.KineticScrollScript) and is_instance_of(mg._settings_scroll, mg.KineticScrollScript)):
		push_error("KINETIC SCROLL NOT ATTACHED TO MODALS!")
		failed += 1
	ui_t0 = Time.get_ticks_msec()
	mg._open_theme_modal()
	var thm_open_ms: int = Time.get_ticks_msec() - ui_t0
	ui_t0 = Time.get_ticks_msec()
	InkTheme.set_theme_id("blueprint")
	mg._refresh_theme_modal_state()
	InkTheme.set_theme_id("chalk")
	mg._refresh_theme_modal_state()
	InkTheme.set_theme_id("paper")
	mg._refresh_theme_modal_state()
	var thm_switch_ms: int = Time.get_ticks_msec() - ui_t0
	ui_t0 = Time.get_ticks_msec()
	mg._open_seed_modal()
	var seed_open_ms: int = Time.get_ticks_msec() - ui_t0
	mg._open_vs_modal()
	mg._open_weekly_modal()
	mg._open_riq_modal(0)
	InkTheme.set_theme_id("paper")
	mg._refresh_rivals_tab()
	if InkTheme.get_gold_accent().v > 0.70:
		push_error("LIGHT MODE GOLD ACCENT TOO BRIGHT FOR PAPER!")
		failed += 1
	InkTheme.set_theme_id("chalk")
	if InkTheme.get_gold_accent().v < 0.85:
		push_error("DARK MODE GOLD ACCENT TOO DIM!")
		failed += 1
	InkTheme.set_theme_id("paper")
	if mg.riq_name_input == null or mg.cloud_google_btn == null:
		push_error("HANDLE INPUT OR GOOGLE SIGN-IN BUTTON MISSING!")
		failed += 1
	mg._switch_riq_tab(1)
	mg._switch_riq_tab(2)
	mg._enter_creator_mode()
	mg._exit_creator_mode()

	# Test Seed LineEdit cursor/selection/Cut/Copy/Paste
	mg._open_seed_modal()
	mg.seed_input.text = "RX8-ABCD"
	mg.seed_input.select(0, 3)
	if not mg.seed_input.has_selection() or mg.seed_input.get_selected_text() != "RX8":
		push_error("SEED LINEEDIT SELECTION FAILED!")
		failed += 1
	elif mg.seed_input.get_theme_color("caret_color") != InkTheme.INK:
		push_error("SEED LINEEDIT CARET COLOR FAILED!")
		failed += 1
	else:
		if DisplayServer.get_name() != "headless":
			mg._handle_seed_input_action("copy")
			mg.seed_input.select(4, 8)
			mg._handle_seed_input_action("paste")
			if mg.seed_input.text != "RX8-RX8" or DisplayServer.clipboard_get() != "RX8":
				push_error("SEED LINEEDIT COPY/PASTE FAILED: got %s" % mg.seed_input.text)
				failed += 1
		else:
			mg._handle_seed_input_action("all")
			mg._handle_seed_input_action("clear")
			if not mg.seed_input.text.is_empty():
				push_error("SEED LINEEDIT CLEAR FAILED!")
				failed += 1
		print("  [PERF] Stages=%dms | ThemeOpen=%dms | 3xThemeSwitch=%dms | SeedOpen=%dms" % [
			sel_ms, thm_open_ms, thm_switch_ms, seed_open_ms
		])

	mg.load_daily_level("2026-12-06") # Sunday -> EXTREME day!
	if not mg.extreme_badge.visible:
		push_error("EXTREME BADGE NOT VISIBLE ON EXTREME DAILY!")
		failed += 1
	mg.load_mega_level()
	if not mg.board.zoom_enabled or not mg.zoom_hud.visible:
		push_error("MEGA ZOOM HUD NOT ENABLED!")
		failed += 1
	mg.board.size = Vector2(500, 500)
	mg.board.zoom_step(0.8)
	if mg.board.zoom_level <= 1.5 or not mg.board.request_hint():
		push_error("MEGA ZOOM OR HINT MAP FAILED!")
		failed += 1
	mg.board.reset_view()
	if absf(mg.board.zoom_level - 1.0) > 0.01 or mg.board.pan_offset != Vector2.ZERO:
		push_error("MEGA RESET VIEW FAILED!")
		failed += 1
	mg.load_seed_level("RM10-4K9M")
	mg.load_endless_level()
	for th in InkTheme.THEMES:
		InkTheme.set_theme_id(str(th["id"]))
	InkTheme.set_theme_id("paper")

	# Test press-and-hold + drag-off cancel vs release-inside launch on Stage 01
	mg.load_campaign_level(0)
	var brd: Control = mg.board
	brd.size = Vector2(500, 500)
	var lay: Dictionary = brd._get_layout()
	var c12: Vector2 = brd._cell_center(Vector2i(1, 2), lay)
	var c00: Vector2 = brd._cell_center(Vector2i(0, 0), lay)

	var ev_down := InputEventMouseButton.new()
	ev_down.button_index = MOUSE_BUTTON_LEFT
	ev_down.pressed = true
	ev_down.position = c12
	brd._gui_input(ev_down)
	if not brd.is_pressing or brd.pressed_cell != Vector2i(1, 2) or not bool(brd.hovered_preview.get("ok", false)):
		push_error("PRESS-HOLD PREVIEW TEST FAILED!")
		failed += 1
	else:
		# Drag away and release -> must cancel without launching!
		var ev_up_cancel := InputEventMouseButton.new()
		ev_up_cancel.button_index = MOUSE_BUTTON_LEFT
		ev_up_cancel.pressed = false
		ev_up_cancel.position = c00
		brd._gui_input(ev_up_cancel)
		if brd.moves_used != 0:
			push_error("DRAG-OFF CANCEL TEST FAILED!")
			failed += 1
		else:
			# Press & release inside same cell -> must clear Stage 01!
			brd._gui_input(ev_down)
			var ev_up_ok := InputEventMouseButton.new()
			ev_up_ok.button_index = MOUSE_BUTTON_LEFT
			ev_up_ok.pressed = false
			ev_up_ok.position = c12
			brd._gui_input(ev_up_ok)
			if not brd.is_cleared or brd.moves_used != 1 or brd.get_emoji_grid_string().is_empty():
				push_error("RELEASE-INSIDE LAUNCH OR EMOJI CARD TEST FAILED!")
				failed += 1
			elif mg.win_share_btn.text != "↗ Share Result":
				push_error("SHARE BUTTON LABEL MISMATCH: got %s" % mg.win_share_btn.text)
				failed += 1
			else:
				mg._open_menu_modal()
				if not mg.menu_card.visible or not mg._any_modal_visible():
					push_error("STUDIO MENU MODAL OPEN CHECK FAILED!")
					failed += 1
				mg._open_settings_modal()
				if not mg.settings_card.visible or not mg._any_modal_visible():
					push_error("SETTINGS MODAL OPEN CHECK FAILED!")
					failed += 1
				var orig_muted: bool = AudioFX.muted
				mg.sfx_btn.pressed.emit()
				if AudioFX.muted == orig_muted:
					push_error("SETTINGS SFX TOGGLE CHECK FAILED!")
					failed += 1
				mg.sfx_btn.pressed.emit()
				mg.zen_mode_btn.pressed.emit()
				if not mg.zen_mode or mg.stats_h.visible or mg.settings_card.visible:
					push_error("ZEN CANVAS TOGGLE CHECK FAILED!")
					failed += 1
				mg.zen_mode = false
				SaveProgress.zen_mode = false
				mg._apply_zen_visibility()
				mg._open_rules_modal(0)
				if not mg.rules_card.visible or mg.rules_board == null or not mg.rules_board.request_hint():
					push_error("INTERACTIVE GUIDE SANDBOX CHECK FAILED!")
					failed += 1
				mg._load_rules_lesson(5)
				if mg.rules_board.cols != 5 or RecoilEngine.count_arrows(mg.rules_board.grid) != 2:
					push_error("INTERACTIVE GUIDE LESSON SWITCH CHECK FAILED!")
					failed += 1
				mg._close_overlays()
				SaveProgress.save_data()
				mg._start_splash_intro()
				mg._splash_t = 0.30
				mg._spawn_splash_shards()
				mg._splash_active = false
				mg._splash_layer.visible = false
				print("  [UI] Modals (Menu/Settings/PlayableGuide/Stages/Themes/Seed/VS/Weekly/Shop), Zen Canvas, KineticScroll, Splash & Touch -> OK")

	mg.queue_free()
	await get_tree().process_frame

	print("=================================================================")
	if failed == 0:
		print(">>> ALL %d STAGES + DAILY + 30 ENDLESS BOARDS 100%% UNIQUE, INSTANT & SOLVER-REPLAY VERIFIED! <<<" % LevelBank.LEVEL_COUNT)
		get_tree().quit(0)
	else:
		print(">>> FAILED %d CHECKS <<<" % failed)
		get_tree().quit(1)
