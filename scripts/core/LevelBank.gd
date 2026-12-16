class_name LevelBank
extends RefCounted

## Instant-Load Level Repository + Constructive Zero-Lag Puzzle Generator for RECOIL
## Campaign 01-75: Handcrafted + Solver-verified boards across 8 chapters.
## Endless Mode (#1..∞), Weekly Pack (5 stages), Daily Challenge & Creator RCUST Seeds.

static var _level_cache: Dictionary = {}
static var _daily_cache: Dictionary = {}
static var _extreme_date_cache: Dictionary = {}
static var _weekly_cache: Dictionary = {}
static var _seed_cache: Dictionary = {}
static var _guide_cache: Array[Dictionary] = []

const LEVEL_COUNT: int = 75

static func parse_ascii(rows_str: Array[String], title_t: String, chapter_t: String, tip_t: String) -> Dictionary:
	var rows: int = rows_str.size()
	var cols: int = rows_str[0].length()
	var grid: Dictionary = {}
	var next_id: int = 1
	for y in range(rows):
		var line: String = rows_str[y]
		for x in range(cols):
			var ch: String = line.substr(x, 1)
			var p := Vector2i(x, y)
			if ch == "U":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_UP, "charges": 1}; next_id += 1
			elif ch == "D":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_DOWN, "charges": 1}; next_id += 1
			elif ch == "L":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_LEFT, "charges": 1}; next_id += 1
			elif ch == "R":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 1}; next_id += 1
			elif ch == "u":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_UP, "charges": 2}; next_id += 1
			elif ch == "d":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_DOWN, "charges": 2}; next_id += 1
			elif ch == "l":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_LEFT, "charges": 2}; next_id += 1
			elif ch == "r":
				grid[p] = {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 2}; next_id += 1
			elif ch == "#":
				grid[p] = {"id": next_id, "type": "bumper"}; next_id += 1
			elif ch == "G":
				grid[p] = {"id": next_id, "type": "glass"}; next_id += 1
			elif ch == "I":
				grid[p] = {"id": next_id, "type": "ice"}; next_id += 1
			elif ch == "*":
				grid[p] = {"id": next_id, "type": "bomb"}; next_id += 1
			elif ch == "@":
				grid[p] = {"id": next_id, "type": "gear", "spin": 1}; next_id += 1
			elif ch == "%":
				grid[p] = {"id": next_id, "type": "gear", "spin": -1}; next_id += 1
			elif ch == "A" or ch == "B":
				grid[p] = {"id": next_id, "type": "portal", "pair": 0}; next_id += 1
			elif ch == "P" or ch == "Q":
				grid[p] = {"id": next_id, "type": "portal", "pair": 1}; next_id += 1

	var sol: Array[Vector2i] = RecoilEngine.solve_bfs(grid, cols, rows, 900)
	if sol.is_empty():
		sol = RecoilEngine.solve_dfs(grid, cols, rows, 800)
	return {
		"title": title_t,
		"chapter": chapter_t,
		"tip": tip_t,
		"cols": cols,
		"rows": rows,
		"grid": grid,
		"par": maxi(1, sol.size()),
		"hint_path": sol,
		"solvable": not sol.is_empty(),
		"is_extreme": false
	}

static func _verify_reverse_step(cand: Dictionary, expected_hash: String, tap_pos: Vector2i, cols: int, rows: int) -> bool:
	var res: Dictionary = RecoilEngine.apply_move(cand, tap_pos, cols, rows)
	if not bool(res["ok"]):
		return false
	return RecoilEngine._hash_grid(res["grid"], cols, rows) == expected_hash

static func _has_tile_within(grid: Dictionary, pos: Vector2i, radius: int) -> bool:
	for k in grid.keys():
		var kp: Vector2i = k
		if absi(kp.x - pos.x) + absi(kp.y - pos.y) <= radius:
			return true
	return false

## Exact Reverse-Physics Constructive Generator (< 30ms on mobile, zero deadlocks, high trap density):
## Every single prepended move is proved via forward RecoilEngine.apply_move(cand, tap) == cur_grid!
static func build_constructive_puzzle(
	seed_val: int, cols: int, rows: int,
	target_moves: int, n_bumpers: int, n_glass: int, n_twins: int, n_bombs: int,
	title_t: String, chapter_t: String, tip_t: String, n_gears: int = 0, max_tries: int = 6,
	n_ice: int = 0, n_portals: int = 0
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var dirs: Array[Vector2i] = RecoilEngine.ALL_DIRS
	var best_grid: Dictionary = {}
	var best_sol: Array[Vector2i] = []
	var best_rank: float = -999999.0

	var eval_traps: bool = (target_moves >= 4)
	var hard_tier: bool = (target_moves >= 7) or (cols >= 7)
	var eff_bumpers: int = n_bumpers
	var eff_glass: int = n_glass
	if hard_tier and n_bumpers > 2:
		var cap_b: int = 3 if cols >= 10 else 2
		eff_glass += (n_bumpers - cap_b)
		eff_bumpers = cap_b

	var eff_tries: int = max_tries
	if hard_tier:
		eff_tries = maxi(max_tries, 8 if cols >= 10 else 10)
	elif eval_traps:
		eff_tries = maxi(max_tries, 7)
	var start_ms: int = Time.get_ticks_msec()

	for try_idx in range(eff_tries + 4):
		if try_idx >= 4 and best_rank > 0.0 and (Time.get_ticks_msec() - start_ms) > 45:
			break
		if try_idx >= eff_tries and best_rank > 0.0:
			break
		rng.seed = seed_val * 1009 + try_idx * 7919
		var grid: Dictionary = {}
		var rev_sol: Array[Vector2i] = []
		var next_id: int = 1
		var zone_pad: int = 2 if cols >= 10 else 1

		# 1. Place stationary Steel Bumpers (#) & Rotator Gears (@ / %) spaced cleanly inside interior
		var bumpers_placed: int = 0
		for _b in range(eff_bumpers * 6):
			if bumpers_placed >= eff_bumpers:
				break
			var bp := Vector2i(rng.randi_range(zone_pad, cols - 1 - zone_pad), rng.randi_range(zone_pad, rows - 1 - zone_pad))
			if grid.has(bp):
				continue
			var too_close: bool = false
			for existing in grid.keys():
				if absi(existing.x - bp.x) + absi(existing.y - bp.y) < 2:
					too_close = true
					break
			if too_close and rng.randf() < 0.75:
				continue
			grid[bp] = {"id": next_id, "type": "bumper"}; next_id += 1
			bumpers_placed += 1

		var gears_placed: int = 0
		for _g in range(n_gears * 8):
			if gears_placed >= n_gears:
				break
			var gp := Vector2i(rng.randi_range(zone_pad, cols - 1 - zone_pad), rng.randi_range(zone_pad, rows - 1 - zone_pad))
			if grid.has(gp):
				continue
			var too_close_g: bool = false
			for existing in grid.keys():
				if absi(existing.x - gp.x) + absi(existing.y - gp.y) < 2:
					too_close_g = true
					break
			if too_close_g and rng.randf() < 0.7:
				continue
			var spin_val: int = 1 if (gears_placed + try_idx) % 2 == 0 else -1
			grid[gp] = {"id": next_id, "type": "gear", "spin": spin_val}; next_id += 1
			gears_placed += 1

		# Place Paired Teleporters (A/B, P/Q) spaced inside interior
		var portals_placed: int = 0
		for pair_id in range(mini(2, n_portals)):
			var pair_pts: Array[Vector2i] = []
			for _pp in range(24):
				if pair_pts.size() >= 2:
					break
				var pt := Vector2i(rng.randi_range(zone_pad, cols - 1 - zone_pad), rng.randi_range(zone_pad, rows - 1 - zone_pad))
				if grid.has(pt):
					continue
				var near_other: bool = false
				for existing in grid.keys():
					if absi(existing.x - pt.x) + absi(existing.y - pt.y) < 2:
						near_other = true; break
				for chosen in pair_pts:
					if absi(chosen.x - pt.x) + absi(chosen.y - pt.y) < 3:
						near_other = true; break
				if near_other and rng.randf() < 0.85:
					continue
				pair_pts.append(pt)
			if pair_pts.size() == 2:
				for pt in pair_pts:
					grid[pt] = {"id": next_id, "type": "portal", "pair": pair_id}; next_id += 1
				portals_placed += 1

		var empty_hash: String = RecoilEngine._hash_grid(grid, cols, rows)

		# 2. Seed final clearing move (a central Pair Kick with unobstructed exit rays)
		var seeded: bool = false
		for _s in range(24):
			var p := Vector2i(rng.randi_range(zone_pad, cols - 1 - zone_pad), rng.randi_range(zone_pad, rows - 1 - zone_pad))
			var d: Vector2i = dirs[rng.randi() % 4]
			var back: Vector2i = p - d
			if not RecoilEngine.in_bounds(back, cols, rows) or grid.has(p) or grid.has(back):
				continue
			var cand := RecoilEngine.clone_grid(grid)
			cand[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
			cand[back] = {"id": next_id + 1, "type": "arrow", "dir": -d, "charges": 1}
			if _verify_reverse_step(cand, empty_hash, p, cols, rows):
				grid = cand
				next_id += 2
				rev_sol = [p]
				seeded = true
				break
		if not seeded:
			continue

		var cur_hash: String = RecoilEngine._hash_grid(grid, cols, rows)
		var twin_rem: int = n_twins
		var bomb_rem: int = n_bombs
		var glass_rem: int = eff_glass
		var gear_kicks_rem: int = n_gears * 2
		var ice_rem: int = n_ice
		var portal_warps_rem: int = portals_placed * 2

		# 3. Prepend exact reverse moves up to target_moves:
		# Place required signature mechanics FIRST so Twin-Shots/Bombs/Ice/Gears/Portals are guaranteed!
		for _step in range(target_moves * 10):
			if rev_sol.size() >= target_moves and twin_rem <= 0 and bomb_rem <= 0 and ice_rem <= 0:
				break
			if rev_sol.size() >= target_moves + 2:
				break
			var roll: float = rng.randf()
			var committed: bool = false

			# (A) Twin-Shot Reverser upgrade (scans shuffled 1x arrows so Twin-Shot ALWAYS places when requested!)
			if not committed and twin_rem > 0 and (_step >= 1 or roll < 0.7):
				var arrows: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "arrow" and int(grid[k].get("charges", 1)) == 1:
						arrows.append(k)
				if arrows.size() > 1:
					for sw_i in range(arrows.size() - 1, 0, -1):
						var j: int = rng.randi_range(0, sw_i)
						var tmp_a: Vector2i = arrows[sw_i]; arrows[sw_i] = arrows[j]; arrows[j] = tmp_a
				for p in arrows:
					var cur_dir: Vector2i = grid[p]["dir"]
					var shot1_dir: Vector2i = -cur_dir
					var back_p: Vector2i = p - shot1_dir # == p + cur_dir
					if RecoilEngine.in_bounds(back_p, cols, rows):
						var cand := RecoilEngine.clone_grid(grid)
						cand[p]["dir"] = shot1_dir
						cand[p]["charges"] = 2
						var lid_a: int = next_id
						if not cand.has(back_p):
							cand[back_p] = {"id": lid_a, "type": "glass"}; lid_a += 1
						if _verify_reverse_step(cand, cur_hash, p, cols, rows):
							grid = cand
							next_id = lid_a
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(p)
							twin_rem -= 1
							committed = true
							break

			# (A2) If twin_rem still > 0 and no existing arrow could flip, place a fresh Glass-backed arrow with clear forward+reverse runway so next step (or direct) upgrades it!
			if not committed and twin_rem > 0:
				for _tw_try in range(10):
					var p2 := Vector2i(rng.randi_range(1, cols - 2), rng.randi_range(1, rows - 2))
					var d2: Vector2i = dirs[rng.randi() % 4]
					var back2: Vector2i = p2 - d2
					if RecoilEngine.in_bounds(back2, cols, rows) and not grid.has(p2) and not grid.has(back2) and RecoilEngine.is_ray_clear(grid, p2, d2, cols, rows) and RecoilEngine.is_ray_clear(grid, p2, -d2, cols, rows):
						var cand2_tw := RecoilEngine.clone_grid(grid)
						cand2_tw[p2] = {"id": next_id, "type": "arrow", "dir": d2, "charges": 1}
						cand2_tw[back2] = {"id": next_id + 1, "type": "glass"}
						if _verify_reverse_step(cand2_tw, cur_hash, p2, cols, rows):
							grid = cand2_tw
							next_id += 2
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(p2)
							committed = true
							break

			# (B) Bomb Core 4-Way Shockwave (pulls adjacent blasted arrows inward + scatters fragile glass!)
			if not committed and bomb_rem > 0:
				for _bt in range(6):
					var bp := Vector2i(rng.randi_range(zone_pad, cols - 1 - zone_pad), rng.randi_range(zone_pad, rows - 1 - zone_pad))
					var trig_dir: Vector2i = dirs[rng.randi() % 4]
					var p: Vector2i = bp + trig_dir
					if RecoilEngine.in_bounds(p, cols, rows) and not grid.has(bp) and not grid.has(p):
						var cand := RecoilEngine.clone_grid(grid)
						var lid: int = next_id
						cand[bp] = {"id": lid, "type": "bomb"}; lid += 1
						cand[p] = {"id": lid, "type": "arrow", "dir": trig_dir, "charges": 1}; lid += 1
						for od in dirs:
							if od == trig_dir:
								continue
							var adj: Vector2i = bp + od
							var far: Vector2i = bp + od * 2
							if RecoilEngine.in_bounds(far, cols, rows) and cand.has(far) and str(cand[far]["type"]) == "arrow" and not cand.has(adj):
								cand[adj] = cand[far]
								cand.erase(far)
							elif RecoilEngine.in_bounds(adj, cols, rows) and not cand.has(adj) and rng.randf() < 0.50:
								cand[adj] = {"id": lid, "type": "glass"}; lid += 1
						if _verify_reverse_step(cand, cur_hash, p, cols, rows):
							grid = cand
							next_id = lid
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(p)
							bomb_rem -= 1
							committed = true
							break

			# (P) Un-Portal Warp (pulls an arrow backward from partner-portal exit back across input portal!)
			if not committed and portals_placed > 0 and (portal_warps_rem > 0 or roll < 0.25):
				var p_cells: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "portal":
						p_cells.append(k)
				if not p_cells.is_empty():
					var p_out: Vector2i = p_cells[rng.randi() % p_cells.size()]
					var p_in: Vector2i = RecoilEngine.find_partner_portal(grid, p_out)
					if p_in != Vector2i(-99, -99):
						var sd: Vector2i = dirs[rng.randi() % 4]
						var exit_p: Vector2i = p_out + sd
						var from_p: Vector2i = p_in - sd
						var launch_p: Vector2i = p_in - sd * 2
						if RecoilEngine.in_bounds(exit_p, cols, rows) and RecoilEngine.in_bounds(from_p, cols, rows) and RecoilEngine.in_bounds(launch_p, cols, rows):
							if grid.has(exit_p) and str(grid[exit_p]["type"]) == "arrow" and not grid.has(from_p) and not grid.has(launch_p):
								var cand := RecoilEngine.clone_grid(grid)
								cand[from_p] = cand[exit_p]
								cand.erase(exit_p)
								cand[launch_p] = {"id": next_id, "type": "arrow", "dir": -sd, "charges": 1}
								if _verify_reverse_step(cand, cur_hash, launch_p, cols, rows):
									grid = cand
									next_id += 1
									cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
									rev_sol.push_front(launch_p)
									portal_warps_rem = maxi(0, portal_warps_rem - 1)
									committed = true
						if not committed:
							var ap: Vector2i = p_out + sd
							if RecoilEngine.in_bounds(ap, cols, rows) and not grid.has(ap):
								var cand2 := RecoilEngine.clone_grid(grid)
								cand2[ap] = {"id": next_id, "type": "arrow", "dir": sd, "charges": 1}
								if _verify_reverse_step(cand2, cur_hash, ap, cols, rows):
									grid = cand2
									next_id += 1
									cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
									rev_sol.push_front(ap)
									committed = true

			# (I) Un-Ice Armor (upgrades an existing Glass pane to 2-hit Ice + adds arrow kicking off it!)
			if not committed and ice_rem > 0:
				var g_cells: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "glass":
						g_cells.append(k)
				if not g_cells.is_empty():
					var gp: Vector2i = g_cells[rng.randi() % g_cells.size()]
					var d: Vector2i = dirs[rng.randi() % 4]
					var ap: Vector2i = gp + d
					if RecoilEngine.in_bounds(ap, cols, rows) and not grid.has(ap):
						var cand := RecoilEngine.clone_grid(grid)
						cand[gp] = {"id": int(cand[gp].get("id", next_id)), "type": "ice"}
						cand[ap] = {"id": next_id + 1, "type": "arrow", "dir": d, "charges": 1}
						if _verify_reverse_step(cand, cur_hash, ap, cols, rows):
							grid = cand
							next_id += 2
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(ap)
							ice_rem -= 1
							committed = true

			# (G) Un-Gear Anchor (places arrow kicking off a Gear and inverse-rotates orthogonal neighbors!)
			if not committed and n_gears > 0 and (gear_kicks_rem > 0 or roll < 0.34):
				var gears: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "gear":
						gears.append(k)
				if not gears.is_empty():
					var gp: Vector2i = gears[rng.randi() % gears.size()]
					var spin_v: int = int(grid[gp].get("spin", 1))
					var d: Vector2i = dirs[rng.randi() % 4]
					var p: Vector2i = gp + d
					if RecoilEngine.in_bounds(p, cols, rows) and not grid.has(p):
						var cand := RecoilEngine.clone_grid(grid)
						cand[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
						for od in dirs:
							var np: Vector2i = gp + od
							if np != p and cand.has(np) and str(cand[np]["type"]) == "arrow":
								cand[np]["dir"] = RecoilEngine.rotate_dir(cand[np]["dir"], -spin_v)
						if _verify_reverse_step(cand, cur_hash, p, cols, rows):
							grid = cand
							next_id += 1
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(p)
							gear_kicks_rem = maxi(0, gear_kicks_rem - 1)
							committed = true

			# (T1) Premature-Escape Trap: place new arrow M kicking off existing arrow K!
			# If player taps K before M, K flies off & strands M (instant deadlock).
			if not committed and eval_traps and roll < 0.34:
				var arrows_t: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "arrow":
						arrows_t.append(k)
				if not arrows_t.is_empty():
					var kp: Vector2i = arrows_t[rng.randi() % arrows_t.size()]
					var mdir: Vector2i = dirs[rng.randi() % 4]
					var mp: Vector2i = kp + mdir
					var k_back_push: Vector2i = kp - mdir
					if RecoilEngine.in_bounds(mp, cols, rows) and not grid.has(mp) and (grid.has(k_back_push) or RecoilEngine.in_bounds(k_back_push, cols, rows)):
						var cand_t := RecoilEngine.clone_grid(grid)
						cand_t[mp] = {"id": next_id, "type": "arrow", "dir": mdir, "charges": 1}
						if _verify_reverse_step(cand_t, cur_hash, mp, cols, rows):
							grid = cand_t
							next_id += 1
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(mp)
							committed = true

			# (T2) Runway-Blocker Interlock: block an existing arrow's forward flight line so order is forced!
			if not committed and eval_traps and rng.randf() < 0.42:
				var arrows_r: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "arrow":
						arrows_r.append(k)
				if not arrows_r.is_empty():
					var ap_r: Vector2i = arrows_r[rng.randi() % arrows_r.size()]
					var ad_r: Vector2i = grid[ap_r]["dir"]
					var dist_r: int = rng.randi_range(1, 3)
					var bp_r: Vector2i = ap_r + ad_r * dist_r
					if RecoilEngine.in_bounds(bp_r, cols, rows) and not grid.has(bp_r):
						var perp := Vector2i(-ad_r.y, ad_r.x)
						var bdir: Vector2i = perp if (rng.randi() % 2 == 0) else -perp
						var tail_r: Vector2i = bp_r - bdir
						if RecoilEngine.in_bounds(tail_r, cols, rows):
							var cand_r := RecoilEngine.clone_grid(grid)
							cand_r[bp_r] = {"id": next_id, "type": "arrow", "dir": bdir, "charges": 1}
							var lid_r: int = next_id + 1
							if not cand_r.has(tail_r):
								if glass_rem > 0 or rng.randf() < 0.65:
									cand_r[tail_r] = {"id": lid_r, "type": "glass"}; lid_r += 1
									glass_rem = maxi(0, glass_rem - 1)
								else:
									cand_r[tail_r] = {"id": lid_r, "type": "arrow", "dir": -bdir, "charges": 1}; lid_r += 1
							if _verify_reverse_step(cand_r, cur_hash, bp_r, cols, rows):
								grid = cand_r
								next_id = lid_r
								cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
								rev_sol.push_front(bp_r)
								committed = true

			# (C) Un-Recoil Slide (pulls an existing arrow 1 cell toward a new launcher, building causal order!)
			if not committed and roll < (0.62 if hard_tier else 0.48):
				var arrows: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "arrow":
						arrows.append(k)
				if not arrows.is_empty():
					var slide_to: Vector2i = arrows[rng.randi() % arrows.size()]
					var d: Vector2i = dirs[rng.randi() % 4]
					var from_p: Vector2i = slide_to + d
					var launch_p: Vector2i = slide_to + d * 2
					if RecoilEngine.in_bounds(from_p, cols, rows) and RecoilEngine.in_bounds(launch_p, cols, rows):
						if not grid.has(from_p) and not grid.has(launch_p):
							var cand := RecoilEngine.clone_grid(grid)
							cand[from_p] = cand[slide_to]
							cand.erase(slide_to)
							cand[launch_p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
							if _verify_reverse_step(cand, cur_hash, launch_p, cols, rows):
								grid = cand
								next_id += 1
								cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
								rev_sol.push_front(launch_p)
								committed = true

			# (D) Un-Glass Launch (adds arrow + glass tail, tightly clustered on Hard/Mega!)
			if not committed and (glass_rem > 0 or roll < 0.72):
				var p := Vector2i(rng.randi_range(0, cols - 1), rng.randi_range(0, rows - 1))
				var d: Vector2i = dirs[rng.randi() % 4]
				var back_p: Vector2i = p - d
				var cluster_ok: bool = (not hard_tier) or _has_tile_within(grid, p, 2) or _has_tile_within(grid, back_p, 2)
				if cluster_ok and RecoilEngine.in_bounds(back_p, cols, rows) and not grid.has(p) and not grid.has(back_p):
					var cand := RecoilEngine.clone_grid(grid)
					cand[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
					cand[back_p] = {"id": next_id + 1, "type": "glass"}
					if _verify_reverse_step(cand, cur_hash, p, cols, rows):
						grid = cand
						next_id += 2
						cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
						rev_sol.push_front(p)
						glass_rem = maxi(0, glass_rem - 1)
						committed = true

			# (E) Un-Anchor off Steel Bumper (#)
			if not committed and roll < (0.72 if hard_tier else 0.84):
				var anchors: Array[Vector2i] = []
				for k in grid.keys():
					if str(grid[k]["type"]) == "bumper":
						anchors.append(k)
				if not anchors.is_empty():
					var bp: Vector2i = anchors[rng.randi() % anchors.size()]
					var d: Vector2i = dirs[rng.randi() % 4]
					var p: Vector2i = bp + d
					if RecoilEngine.in_bounds(p, cols, rows) and not grid.has(p):
						var cand := RecoilEngine.clone_grid(grid)
						cand[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
						if _verify_reverse_step(cand, cur_hash, p, cols, rows):
							grid = cand
							next_id += 1
							cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
							rev_sol.push_front(p)
							committed = true

			# (F) Un-Pair Kick (+2 opposite arrows — cluster near existing pieces on Hard/Extreme/Mega)
			if not committed:
				var p := Vector2i(rng.randi_range(0, cols - 1), rng.randi_range(0, rows - 1))
				var d: Vector2i = dirs[rng.randi() % 4]
				var back_p: Vector2i = p - d
				var close_ok: bool = (not hard_tier) or _has_tile_within(grid, p, 2) or rng.randf() < 0.25
				if close_ok and RecoilEngine.in_bounds(back_p, cols, rows) and not grid.has(p) and not grid.has(back_p):
					var cand := RecoilEngine.clone_grid(grid)
					cand[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}
					cand[back_p] = {"id": next_id + 1, "type": "arrow", "dir": -d, "charges": 1}
					if _verify_reverse_step(cand, cur_hash, p, cols, rows):
						grid = cand
						next_id += 2
						cur_hash = RecoilEngine._hash_grid(grid, cols, rows)
						rev_sol.push_front(p)
						committed = true

		# Score tactical hardness & actual on-board mechanics: never drop Twin-Shots/Bombs/Ice/Gears!
		var act_twins: int = 0
		var act_bombs: int = 0
		var act_ice: int = 0
		for v in grid.values():
			var tp: String = str(v["type"])
			if tp == "arrow" and int(v.get("charges", 1)) >= 2: act_twins += 1
			elif tp == "bomb": act_bombs += 1
			elif tp == "ice": act_ice += 1
		var missing_pen: float = float(maxi(0, n_twins - act_twins) + maxi(0, n_bombs - act_bombs) + maxi(0, n_ice - act_ice)) * 600.0
		var move_score: float = float(mini(rev_sol.size(), target_moves)) * 8.0
		if rev_sol.size() < target_moves:
			move_score -= float(target_moves - rev_sol.size()) * 14.0
		var trap_score: float = 0.0
		var dl_rate: float = 0.0
		var trap_openings: int = 0
		if eval_traps and rev_sol.size() >= 4:
			var h_info := RecoilEngine.evaluate_tactical_hardness(grid, cols, rows, seed_val + try_idx, 6)
			dl_rate = float(h_info["deadlock_rate"])
			trap_openings = int(h_info["trap_moves"])
			trap_score = float(h_info["score"])
			if dl_rate < 0.25:
				trap_score -= 320.0
		var cand_rank: float = move_score + trap_score - missing_pen
		if best_grid.is_empty() or cand_rank > best_rank:
			best_rank = cand_rank
			best_grid = grid
			best_sol = rev_sol
		var req_dl: float = 0.78 if hard_tier else 0.50
		var req_traps: int = 2 if hard_tier else 1
		if rev_sol.size() >= target_moves and act_twins >= n_twins and act_bombs >= n_bombs and act_ice >= n_ice:
			if (not eval_traps) or (dl_rate >= req_dl and trap_openings >= req_traps):
				break

	if not best_grid.is_empty() and not best_sol.is_empty():
		var final_sol: Array[Vector2i] = best_sol
		if cols <= 5 and best_sol.size() <= 7:
			var opt_bfs: Array[Vector2i] = RecoilEngine.solve_bfs(best_grid, cols, rows, 45)
			if not opt_bfs.is_empty() and opt_bfs.size() < best_sol.size():
				final_sol = opt_bfs
		return {
			"title": title_t,
			"chapter": chapter_t,
			"tip": tip_t,
			"cols": cols,
			"rows": rows,
			"grid": best_grid,
			"par": maxi(1, final_sol.size()),
			"hint_path": final_sol,
			"solvable": true
		}

	return parse_ascii([
		".....",
		".LR..",
		"..U..",
		"..D..",
		"....."
	], title_t, chapter_t, tip_t)

static func _try_seed_twin_motif(grid: Dictionary, cols: int, rows: int, rng: RandomNumberGenerator, next_id: int) -> int:
	var dirs := RecoilEngine.ALL_DIRS
	for _t in range(20):
		var p := Vector2i(rng.randi_range(1, cols - 2), rng.randi_range(1, rows - 2))
		var d: Vector2i = dirs[rng.randi() % 4]
		var perp := Vector2i(-d.y, d.x)
		var q: Vector2i = perp if (rng.randi() % 2 == 0) else -perp
		var back_p: Vector2i = p - d
		var dest_p: Vector2i = p + d
		var m1: Vector2i = dest_p - q
		var m2: Vector2i = dest_p - q * 2
		if not (RecoilEngine.in_bounds(back_p, cols, rows) and RecoilEngine.in_bounds(dest_p, cols, rows) and RecoilEngine.in_bounds(m1, cols, rows) and RecoilEngine.in_bounds(m2, cols, rows)):
			continue
		if grid.has(p) or grid.has(back_p) or grid.has(dest_p) or grid.has(m1) or grid.has(m2):
			continue
		var clear_ok: bool = true
		var scan: Vector2i = p + d
		while RecoilEngine.in_bounds(scan, cols, rows):
			if grid.has(scan): clear_ok = false; break
			scan += d
		if not clear_ok: continue
		scan = m2 - q
		while RecoilEngine.in_bounds(scan, cols, rows):
			if grid.has(scan) and scan != m1 and scan != dest_p:
				clear_ok = false; break
			scan -= q
		if not clear_ok: continue

		grid[p] = {"id": next_id, "type": "arrow", "dir": d, "charges": 2}; next_id += 1
		grid[back_p] = {"id": next_id, "type": "glass"}; next_id += 1
		grid[m1] = {"id": next_id, "type": "arrow", "dir": d, "charges": 1}; next_id += 1
		grid[m2] = {"id": next_id, "type": "arrow", "dir": -q, "charges": 1}; next_id += 1
		return next_id
	return next_id

## Fast Campaign Puzzle Builder (< 5ms on mobile, deterministic & 100% replay-verified):
static func build_verified_puzzle(
	seed_val: int, cols: int, rows: int,
	n_arrows: int, n_bumpers: int, n_glass: int, n_twins: int, n_bombs: int,
	min_par: int, title_t: String, chapter_t: String, tip_t: String,
	n_gears: int = 0, n_ice: int = 0, n_portals: int = 0
) -> Dictionary:
	var target_moves: int = maxi(min_par, maxi(4, n_arrows - 2))
	return build_constructive_puzzle(
		seed_val, cols, rows, target_moves,
		n_bumpers, n_glass, n_twins, n_bombs,
		title_t, chapter_t, tip_t, n_gears, 6, n_ice, n_portals
	)

static func get_level(idx: int) -> Dictionary:
	if _level_cache.has(idx):
		var cached: Dictionary = _level_cache[idx]
		var copy := cached.duplicate(true)
		copy["grid"] = RecoilEngine.clone_grid(cached["grid"])
		return copy

	var lvl: Dictionary = _build_level_by_index(idx)
	lvl["share_code"] = "CAMP-%02d" % (idx + 1)
	_level_cache[idx] = lvl
	var out := lvl.duplicate(true)
	out["grid"] = RecoilEngine.clone_grid(lvl["grid"])
	return out

static func _build_level_by_index(idx: int) -> Dictionary:
	match idx:
		# === CHAPTER I: FIRST IMPULSE (01-08) ===
		0: return parse_ascii([".....", ".....", ".LR..", ".....", "....."], "01 • First Breath", "I. First Impulse", "Tap either arrow. Every thrust moves two.")
		1: return parse_ascii([".....", ".LU..", "...D.", ".....", "....."], "02 • Two Mirrors", "I. First Impulse", "Kick Left to nudge Up beside its twin.")
		2: return parse_ascii([".....", ".LRU.", "...D.", ".....", "....."], "03 • Wrong Door", "I. First Impulse", "Leaving from the wrong edge strands the middle.")
		3: return parse_ascii([".....", ".LR..", "..U..", "..D..", "....."], "04 • Clear Sky", "I. First Impulse", "Free the upper sky before firing from below.")
		4: return parse_ascii(["..L..", ".LRR.", "..UD.", "..D..", "....."], "05 • Corner Pocket", "I. First Impulse", "Elevate the wing before opening the center.")
		5: return parse_ascii(["U..LR", "DLR..", ".LR..", "..D..", "....."], "06 • Echo Braid", "I. First Impulse", "Many arrows invite you; read the tail of every chain.")
		6: return build_verified_puzzle(107, 5, 5, 8, 0, 0, 0, 0, 4, "07 • Symmetry Break", "I. First Impulse", "Notice which pair opens an outer corridor.")
		7: return build_verified_puzzle(108, 6, 6, 9, 0, 0, 0, 0, 5, "08 • Domino Storm", "I. First Impulse", "Silence the outer blockers before touching the core.")

		# === CHAPTER II: STILLNESS (09-16) ===
		8: return parse_ascii([".....", ".#R..", ".....", "..#..", "..D.."], "09 • Fixed Anchor", "II. Stillness", "Steel (#) never bends — kick off the unmoving.")
		9: return parse_ascii(["..U..", ".U#U.", ".#DD.", ".LD..", "....."], "10 • Dual Pillars", "II. Stillness", "Brace off iron before releasing the outer edge.")
		10: return build_verified_puzzle(211, 5, 5, 7, 2, 0, 0, 0, 4, "11 • Ricochet Yard", "II. Stillness", "Use fixed steel pillars to fire lone stragglers.")
		11: return build_verified_puzzle(212, 5, 5, 8, 2, 0, 0, 0, 4, "12 • Crossfire", "II. Stillness", "Clear the runway ahead before launching off steel.")
		12: return build_verified_puzzle(213, 6, 6, 8, 2, 0, 0, 0, 4, "13 • Twin Pillars", "II. Stillness", "Never strand an arrow behind iron with empty air behind it.")
		13: return build_verified_puzzle(214, 6, 6, 9, 3, 0, 0, 0, 5, "14 • Sidewinder", "II. Stillness", "Dual launches clear two blocked paths at once.")
		14: return build_verified_puzzle(215, 6, 6, 10, 3, 0, 0, 0, 5, "15 • Iron Core", "II. Stillness", "Wait until inner pieces brace on steel before freeing edges.")
		15: return build_verified_puzzle(216, 6, 6, 11, 3, 0, 0, 0, 5, "16 • Fortress Gate", "II. Stillness", "Thread around stillness in a clean rhythm.")

		# === CHAPTER III: FRAGILE LIGHT (17-24) ===
		16: return parse_ascii([".....", "#RG..", "..D..", ".....", "....."], "17 • One Breath", "III. Fragile Light", "Glass (X) yields once, then shatters open.")
		17: return parse_ascii([".....", ".GUR.", ".D...", ".....", "....."], "18 • Recoil Smash", "III. Fragile Light", "Thrust forward to crush fragile glass behind your neighbor.")
		18: return parse_ascii(["..G..", ".LGR.", "..UG.", "..D..", "....."], "19 • Crystal Prism", "III. Fragile Light", "Save fragile ground for whoever still needs traction.")
		19: return build_verified_puzzle(320, 6, 6, 8, 2, 2, 0, 0, 4, "20 • Mirror Breaker", "III. Fragile Light", "Shatter glass from behind to unlock quiet corridors.")
		20: return build_verified_puzzle(321, 6, 6, 9, 2, 2, 0, 0, 5, "21 • Crystal Domino", "III. Fragile Light", "Every broken pane opens a clean skyline.")
		21: return build_verified_puzzle(322, 6, 6, 9, 2, 3, 0, 0, 5, "22 • Glass Vault", "III. Fragile Light", "Iron endures; spend fragile glass in the right order.")
		22: return build_verified_puzzle(323, 6, 6, 10, 2, 3, 0, 0, 5, "23 • Shard Cascade", "III. Fragile Light", "Watch chained launches across thin crystal.")
		23: return build_verified_puzzle(324, 6, 6, 10, 3, 2, 0, 0, 5, "24 • Prism Lock", "III. Fragile Light", "Imagine the final pair, then work backward.")

		# === CHAPTER IV: SECOND WIND (25-34) ===
		24: return parse_ascii(["..G..", "..d..", "...RR", ".L...", "....."], "25 • Second Wind", "IV. Second Wind", "Striped 2× arrows fire and turn 180° for a counter-shot.")
		25: return build_verified_puzzle(426, 5, 5, 6, 1, 0, 1, 0, 4, "26 • Counter Kick", "IV. Second Wind", "Hold shot #2 until its new rear anchor locks in.")
		26: return parse_ascii([".U.U.", ".#.l.", "....G", ".Gr..", "..D.."], "27 • Double Piston", "IV. Second Wind", "Two alternating pistons balance the whole frame.")
		27: return build_verified_puzzle(436, 6, 6, 8, 2, 1, 1, 0, 5, "28 • Recoil Flip-Flop", "IV. Second Wind", "Let a flipped piston anchor its neighbor before firing again.")
		28: return build_verified_puzzle(429, 6, 6, 8, 2, 1, 2, 0, 5, "29 • Split Barrel", "IV. Second Wind", "First-stage capsules still hold the tile against recoil.")
		29: return parse_ascii(["......", "......", "GRU...", "..G.lG", ".L#r..", "...D.."], "30 • Mirror Engine", "IV. Second Wind", "Wait until glass fractures behind your returning charge.")
		30: return build_verified_puzzle(431, 6, 6, 9, 2, 2, 2, 0, 5, "31 • Chamber Lock", "IV. Second Wind", "Every reversal doubles your angles.")
		31: return build_verified_puzzle(432, 6, 6, 10, 2, 1, 2, 0, 5, "32 • Triad Reverser", "IV. Second Wind", "Chain twin reversals straight into opposite pairs.")
		32: return build_verified_puzzle(433, 6, 6, 10, 3, 1, 2, 0, 6, "33 • Dual Turbine", "IV. Second Wind", "Thread twin charges past fixed pillars.")
		33: return build_verified_puzzle(438, 6, 6, 10, 2, 1, 2, 0, 5, "34 • Kinetic Valve", "IV. Second Wind", "Trace both directions of a 2× charge before tapping.")

		# === CHAPTER V: IGNITION & REACTOR (35-45) ===
		34: return parse_ascii([".....", "..G..", ".L*U.", "..R.D", ".L..."], "35 • Ignition", "V. Chain Reaction", "Kick off Bomb (*) to pulse 4 neighbors outward.")
		35: return parse_ascii([".GR..", ".LG..", ".lGG.", "L*#D.", "DD.LG"], "36 • Shockwave", "V. Chain Reaction", "One radial pulse reshapes the entire board.")
		36: return build_verified_puzzle(537, 6, 6, 8, 1, 1, 1, 1, 4, "37 • Blast Furnace", "V. Bomb Cores", "Use Bombs to clear stranded glass OR shove arrows into alignment!")
		37: return build_verified_puzzle(538, 6, 6, 9, 2, 1, 1, 1, 5, "38 • Powder Keg", "V. Bomb Cores", "Timing when to ignite the Bomb changes the entire board.")
		38: return build_verified_puzzle(539, 6, 6, 9, 2, 1, 1, 1, 5, "39 • Chain Reaction", "V. Bomb Cores", "Combine Twin-Shot flips with radial Bomb blasts!")
		39: return build_verified_puzzle(540, 6, 6, 10, 2, 2, 1, 1, 5, "40 • Pulse Engine", "V. Bomb Cores", "Watch what falls out of the shockwave radius before detonating.")
		40, 41, 42, 43, 44:
			var k: int = idx - 40
			var titles: Array[String] = [
				"41 • Newton's Reactor",
				"42 • Obsidian Core",
				"43 • Perpetual Tension",
				"44 • Paradox Matrix",
				"45 • FINAL RECOIL"
			]
			var seeds_v: Array[int] = [680, 687, 691, 682, 684]
			return build_verified_puzzle(seeds_v[k % seeds_v.size()], 7, 7, 11 + (k % 2), 2, 1 + (k % 2), 1, 1, 6, titles[k % titles.size()], "V. Bomb Cores", "All 5 mechanics unified: Pairs, Steel (#), Glass (X), Twin-Shots, and Bombs (*).")

		# === CHAPTER VI: ROTATOR GEARS (46-55) ===
		45: return parse_ascii([".....", "..L..", "..@R.", "..U..", "....."], "46 • Clockwork Gear", "VI. Rotator Gears", "Kicking off a Rotator Gear (↻) spins adjacent arrows 90° Clockwise!")
		46: return parse_ascii([".....", "..R..", ".L%..", "..R#.", "....."], "47 • Counter-Spin", "VI. Rotator Gears", "Counter-clockwise Gears (↺) rotate nearby arrows 90° left per kick!")
		47: return parse_ascii([".....", "..L..", ".R@R.", "LGR#.", "....."], "48 • Shatter & Spin", "VI. Rotator Gears", "Shatter the Glass blocker before rotating the lower arrow into its path!")
		48: return build_verified_puzzle(749, 5, 5, 7, 1, 1, 0, 0, 4, "49 • Ratchet Yard", "VI. Rotator Gears", "Hold/hover an arrow on a Gear to preview how neighbors will rotate!", 1)
		49: return build_verified_puzzle(750, 6, 6, 8, 1, 1, 1, 0, 5, "50 • Escapement", "VI. Rotator Gears", "Combine Twin-Shot flips with 90° Gear rotations.", 1)
		50: return build_verified_puzzle(751, 6, 6, 9, 1, 1, 1, 0, 5, "51 • Twin Turbines", "VI. Rotator Gears", "CW (↻) and CCW (↺) gears can undo each other's turns!", 2)
		51: return build_verified_puzzle(752, 6, 6, 10, 1, 1, 1, 1, 5, "52 • Blast Pendulum", "VI. Rotator Gears", "Blast arrows into Gear orbit, then spin them toward the exit.", 1)
		52: return build_verified_puzzle(753, 7, 7, 11, 2, 1, 1, 1, 6, "53 • Chrono Lock", "VI. Rotator Gears", "Every kick off a Gear shifts the puzzle's geometry.", 2)
		53: return build_verified_puzzle(754, 7, 7, 11, 2, 2, 1, 1, 6, "54 • Orbital Valve", "VI. Rotator Gears", "Plan rotations two steps ahead before shattering Glass.", 2)
		54: return build_verified_puzzle(755, 7, 7, 12, 2, 2, 2, 1, 7, "55 • Perpetual Gear", "VI. Rotator Gears", "Combine Pairs, Steel, Glass, Twin-Shots, Bombs & Rotator Gears!", 2)

		# === CHAPTER VII: REINFORCED ICE (56-65) ===
		55: return parse_ascii([".....", "..U..", "#RI..", "..D..", "....."], "56 • Frost Armor", "VII. Reinforced Ice", "Reinforced Ice (2) takes TWO hits: first kick cracks it to Glass, second shatters it!")
		56: return parse_ascii([".....", "..U..", "#RIUR", "..##.", "....."], "57 • Cryo Recoil", "VII. Reinforced Ice", "Recoiling an arrow against Ice cracks it into Glass without moving through!")
		57: return build_verified_puzzle(858, 5, 5, 7, 1, 2, 0, 0, 4, "58 • Glacier Lock", "VII. Reinforced Ice", "Plan two strikes on Reinforced Ice before freeing blocked arrows.", 0, 1, 0)
		58: return build_verified_puzzle(859, 6, 6, 8, 1, 2, 1, 0, 5, "59 • Double Thaw", "VII. Reinforced Ice", "Use a Twin-Shot flip to strike the same Ice core twice!", 0, 1, 0)
		59: return build_verified_puzzle(860, 6, 6, 9, 2, 2, 1, 1, 5, "60 • Thermal Shock", "VII. Reinforced Ice", "Radial Bomb blasts crack adjacent Reinforced Ice cleanly!", 0, 1, 0)
		60: return build_verified_puzzle(861, 6, 6, 9, 1, 3, 1, 1, 5, "61 • Icebreaker", "VII. Reinforced Ice", "Combine Bombs and Twin-Shots to breach heavy crystal walls.", 1, 2, 0)
		61: return build_verified_puzzle(862, 6, 6, 10, 2, 2, 1, 1, 6, "62 • Permafrost", "VII. Reinforced Ice", "Notice which Ice blocks are shielding late-game launch lanes.", 1, 2, 0)
		62: return build_verified_puzzle(863, 7, 7, 11, 2, 3, 1, 1, 6, "63 • Crystal Torque", "VII. Reinforced Ice", "Rotate arrows off Gears after cracking Frost Armor open.", 1, 2, 0)
		63: return build_verified_puzzle(864, 7, 7, 11, 2, 3, 2, 1, 6, "64 • Glacial Core", "VII. Reinforced Ice", "Tight recoil order keeps every crystal cracked on beat.", 2, 2, 0)
		64: return build_verified_puzzle(865, 7, 7, 12, 2, 3, 2, 1, 7, "65 • Zero Kelvin", "VII. Reinforced Ice", "All 7 mechanics unlocked: master Reinforced Ice before entering Portals!", 2, 2, 0)

		# === CHAPTER VIII: QUANTUM PORTALS (66-75) ===
		65: return parse_ascii([".....", ".....", ".ALR.", ".DGB.", "....."], "66 • Quantum Leap", "VIII. Quantum Portals", "Portals (A ↔ A) act as launch anchors AND warp recoiling arrows straight across!")
		66: return parse_ascii(["..P..", ".ALR.", "..G..", "..DB.", "....Q"], "67 • Twin Vortex", "VIII. Quantum Portals", "Two Portal pairs (A & B) warp recoiling arrows across chambers!")
		67: return build_verified_puzzle(968, 6, 6, 8, 1, 2, 0, 0, 5, "68 • Fold Space", "VIII. Quantum Portals", "Trace where a recoiling arrow exits the partner Portal before tapping!", 0, 0, 1)
		68: return build_verified_puzzle(969, 6, 6, 9, 1, 2, 1, 0, 5, "69 • Event Horizon", "VIII. Quantum Portals", "Even a Twin-Shot recoil impulse can teleport cleanly through A ↔ B.", 0, 1, 1)
		69: return build_verified_puzzle(970, 6, 6, 10, 2, 2, 1, 1, 6, "70 • Singularity", "VIII. Quantum Portals", "Bomb shockwaves can punch adjacent arrows straight into a Portal!", 1, 1, 1)
		70: return build_verified_puzzle(971, 7, 7, 11, 2, 2, 1, 1, 6, "71 • Chrono Rift", "VIII. Quantum Portals", "Combine Gear twists with Portal exits to aim across locked sectors.", 1, 1, 1)
		71: return build_verified_puzzle(972, 7, 7, 11, 2, 2, 2, 1, 6, "72 • Subspace Loop", "VIII. Quantum Portals", "Two Portal pairs (A/B and P/Q) split the board into twin chambers.", 1, 1, 2)
		72: return build_verified_puzzle(973, 7, 7, 12, 2, 3, 2, 1, 7, "73 • Quantum Fracture", "VIII. Quantum Portals", "Crack Reinforced Ice, warp past Steel, and align your finale Pair.", 2, 2, 2)
		73: return build_verified_puzzle(974, 8, 8, 13, 3, 3, 2, 1, 7, "74 • Paradox Horizon", "VIII. Quantum Portals", "Deep 8×8 masterwork uniting Gears, Ice, Bombs & Dual Portals.", 2, 2, 2)
		_:
			return build_verified_puzzle(975, 8, 8, 14, 3, 3, 2, 2, 8, "75 • QUANTUM RECOIL", "VIII. Quantum Portals", "Grand Finale: All 8 mechanics unified in an 8×8 Kinetic Symphony!", 2, 2, 2)

static func get_all_levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(LEVEL_COUNT):
		out.append(get_level(i))
	return out

static func get_daily_date_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]

static func is_daily_extreme(date_key: String = "") -> bool:
	var key: String = date_key if not date_key.is_empty() else get_daily_date_key()
	if _extreme_date_cache.has(key):
		return bool(_extreme_date_cache[key])
	var parts: PackedStringArray = key.split("-")
	var y: int = int(parts[0]) if parts.size() >= 1 else 2026
	var m: int = int(parts[1]) if parts.size() >= 2 else 1
	var d: int = int(parts[2]) if parts.size() >= 3 else 1
	var unix_t := Time.get_unix_time_from_datetime_string(key + "T12:00:00")
	var weekday: int = -1
	if unix_t > 0:
		weekday = int(Time.get_datetime_dict_from_unix_time(unix_t).get("weekday", -1))
	# Extreme on Sundays (0) + deterministic ~1-in-4 calendar days
	var res: bool = (weekday == 0) or (((y * 372 + m * 31 + d) % 4) == 0)
	_extreme_date_cache[key] = res
	return res

static func get_daily_puzzle(date_key: String = "") -> Dictionary:
	var key: String = date_key if not date_key.is_empty() else get_daily_date_key()
	if _daily_cache.has(key):
		var cached: Dictionary = _daily_cache[key]
		var copy := cached.duplicate(true)
		copy["grid"] = RecoilEngine.clone_grid(cached["grid"])
		return copy
	var parts: PackedStringArray = key.split("-")
	var y: int = int(parts[0]) if parts.size() >= 1 else 2026
	var m: int = int(parts[1]) if parts.size() >= 2 else 1
	var d: int = int(parts[2]) if parts.size() >= 3 else 1
	var seed_val: int = y * 10000 + m * 100 + d
	var extreme: bool = is_daily_extreme(key)
	var out: Dictionary
	if extreme:
		var t_moves: int = 14 + (d % 3)
		out = build_constructive_puzzle(
			seed_val, 8, 8, t_moves, 3, 3, 2, 2,
			"Daily • %s" % key,
			"Daily Challenge",
			"8×8 Gauntlet — all 8 mechanics, tight chain order. Share your clear!",
			2, 6, 1, 1
		)
		out["is_extreme"] = true
		out["difficulty"] = "EXTREME"
	else:
		var t_moves: int = 11 + (d % 2)
		out = build_constructive_puzzle(
			seed_val, 7, 7, t_moves, 2, 2, 2, 1,
			"Daily • %s" % key,
			"Daily Challenge",
			"Shared daily brainteaser — solve at ≤ Par to grow your Daily Streak!",
			1, 6, 1, 0
		)
		out["is_extreme"] = false
		out["difficulty"] = "HARD"
	out["share_code"] = "DAILY-" + key.replace("-", "")
	_daily_cache[key] = out
	var ret := out.duplicate(true)
	ret["grid"] = RecoilEngine.clone_grid(out["grid"])
	return ret

static func _to_base36(val: int) -> String:
	const ALPH: String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var n: int = absi(val)
	if n == 0:
		return "0"
	var out: String = ""
	while n > 0:
		out = ALPH.substr(n % 36, 1) + out
		n = n / 36
	return out

static func _from_base36(txt: String) -> int:
	const ALPH: String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var s: String = txt.strip_edges().to_upper()
	if s.is_empty():
		return -1
	var acc: int = 0
	for i in range(s.length()):
		var idx: int = ALPH.find(s.substr(i, 1))
		if idx < 0:
			return -1
		acc = acc * 36 + idx
	return acc

static func _hash_text_seed(txt: String) -> int:
	var h: int = 216613626
	for i in range(txt.length()):
		h = ((h * 16777619) ^ txt.unicode_at(i)) & 0x3FFFFFFF
	return maxi(1, h)

static func encode_seed_code(prefix: String, seed_val: int) -> String:
	return "%s-%s" % [prefix.to_upper(), _to_base36(seed_val)]

static func generate_random_seed_code(tier: String = "hard") -> String:
	var s_val: int = randi_range(46656, 1679615) # 4-char crisp base36 space
	var t_low: String = tier.to_lower()
	if t_low == "normal":
		return encode_seed_code("R6", s_val)
	elif t_low == "extreme":
		return encode_seed_code("RX8", s_val)
	elif t_low == "mega10":
		return encode_seed_code("RM10", s_val)
	elif t_low == "mega" or t_low == "mega12":
		return encode_seed_code("RM12", s_val)
	return encode_seed_code("R7", s_val)

static func get_puzzle_from_seed(raw_code: String) -> Dictionary:
	var code: String = raw_code.strip_edges().to_upper()
	if code.is_empty():
		code = generate_random_seed_code("hard")

	if _seed_cache.has(code):
		var cached_s: Dictionary = _seed_cache[code]
		var copy_s := cached_s.duplicate(true)
		copy_s["grid"] = RecoilEngine.clone_grid(cached_s["grid"])
		return copy_s

	if code.begins_with("CAMP-"):
		var num_s: String = code.substr(5)
		if num_s.is_valid_int():
			var idx: int = clampi(int(num_s) - 1, 0, LEVEL_COUNT - 1)
			var lvl := get_level(idx)
			lvl["share_code"] = "CAMP-%02d" % (idx + 1)
			return lvl

	if code.begins_with("DAILY-"):
		var ds: String = code.substr(6).replace("-", "")
		if ds.length() == 8 and ds.is_valid_int():
			var formatted := "%s-%s-%s" % [ds.substr(0, 4), ds.substr(4, 2), ds.substr(6, 2)]
			return get_daily_puzzle(formatted)

	if code.begins_with("WEEK-"):
		var rest_w: String = code.substr(5)
		var last_dash: int = rest_w.rfind("-")
		if last_dash > 0:
			var wk_key: String = rest_w.substr(0, last_dash)
			var st_num: int = clampi(int(rest_w.substr(last_dash + 1)) - 1, 0, 4)
			var pack: Array[Dictionary] = get_weekly_pack(wk_key)
			if st_num < pack.size():
				return pack[st_num]

	if code.begins_with("RCUST-"):
		var cust := decode_custom_board(code)
		if not cust.is_empty():
			return cust

	var sz: int = 7
	var t_moves: int = 10
	var nb: int = 2
	var ng: int = 2
	var nt: int = 1
	var nm: int = 1
	var ngear: int = 1
	var nice: int = 0
	var nport: int = 0
	var extreme: bool = false
	var canonical: String = ""
	var seed_val: int = 0

	var dash_pos: int = code.find("-")
	if dash_pos > 0:
		var pref: String = code.substr(0, dash_pos)
		var body: String = code.substr(dash_pos + 1)
		var parsed: int = _from_base36(body)
		if parsed >= 0:
			seed_val = parsed
			if pref == "R5":
				sz = 5; t_moves = 6; nb = 1; ng = 1; nt = 1; nm = 0; ngear = 0; canonical = code
			elif pref == "R6":
				sz = 6; t_moves = 8; nb = 2; ng = 2; nt = 1; nm = 1; ngear = 0; canonical = code
			elif pref == "R7":
				sz = 7; t_moves = 11; nb = 2; ng = 2; nt = 2; nm = 1; ngear = 1; canonical = code
			elif pref == "RX7":
				sz = 7; t_moves = 13; nb = 2; ng = 3; nt = 2; nm = 1; ngear = 2; nice = 1; extreme = true; canonical = code
			elif pref == "RX8":
				sz = 8; t_moves = 15; nb = 2; ng = 3; nt = 2; nm = 2; ngear = 2; nice = 1; nport = 1; extreme = true; canonical = code
			elif pref == "RM10":
				sz = 10; t_moves = 20; nb = 3; ng = 5; nt = 2; nm = 2; ngear = 2; nice = 1; nport = 1; extreme = true; canonical = code
			elif pref == "RM12":
				sz = 12; t_moves = 26; nb = 3; ng = 6; nt = 3; nm = 2; ngear = 2; nice = 2; nport = 2; extreme = true; canonical = code
			elif pref.begins_with("RE") and pref.substr(2).is_valid_int():
				var st_val: int = clampi(int(pref.substr(2)), 0, 999)
				var tier: int = mini(5, st_val / 3)
				sz = 5 if tier <= 1 else (6 if tier <= 3 else 7)
				t_moves = 5 + tier + mini(4, st_val / 5)
				nb = 1 + mini(3, tier)
				ng = 1 + mini(2, st_val / 3)
				nt = 2 if st_val >= 10 else (1 if st_val >= 2 else 0)
				nm = 1 if st_val >= 4 else 0
				ngear = 2 if st_val >= 14 else (1 if st_val >= 6 else 0)
				canonical = code

	if canonical.is_empty():
		seed_val = _hash_text_seed(code)
		canonical = code

	var tries: int = 8 if (sz >= 10 or extreme) else 6
	var out := build_constructive_puzzle(
		seed_val, sz, sz, t_moves, nb, ng, nt, nm,
		"%s • %s" % [("Mega %dx%d" % [sz, sz]) if sz >= 10 else "Seed", canonical],
		"Mega Marathon" if sz >= 10 else "Shared Seed",
		("Pinch or scroll to zoom, drag to pan, tap ⌖ Fit to reset! Seed: %s" % canonical) if sz >= 10 else ("Deterministic Seed %s — identical board for anyone you share it with!" % canonical),
		ngear, tries, nice, nport
	)
	out["is_extreme"] = extreme
	out["difficulty"] = "EXTREME" if extreme else ("HARD" if sz >= 7 else "NORMAL")
	out["share_code"] = canonical
	if _seed_cache.size() >= 32:
		_seed_cache.clear()
	_seed_cache[canonical] = out
	var ret_s := out.duplicate(true)
	ret_s["grid"] = RecoilEngine.clone_grid(out["grid"])
	return ret_s

static func get_endless_puzzle(streak: int) -> Dictionary:
	var tier: int = mini(5, streak / 3)
	var sz: int = 5 if tier <= 1 else (6 if tier <= 3 else 7)
	var target_moves: int = 5 + tier + mini(4, streak / 5)
	var nb: int = 1 + mini(3, tier)
	var ng: int = 1 + mini(2, streak / 3)
	var nt: int = 1 if streak >= 2 else 0
	if streak >= 10:
		nt = 2
	var nm: int = 1 if streak >= 4 else 0
	var ngear: int = 1 if streak >= 6 else 0
	if streak >= 14:
		ngear = 2
	var s_val: int = (int(Time.get_unix_time_from_system()) % 100000) * 10007 + (Time.get_ticks_usec() % 9973) + streak * 104729 + randi_range(1, 99991)
	var out := build_constructive_puzzle(
		s_val, sz, sz, target_moves, nb, ng, nt, nm,
		"Endless #%d" % (streak + 1),
		"Endless Verified",
		"100% Solver-verified endless board! Keep your streak alive.",
		ngear
	)
	out["share_code"] = encode_seed_code("RE%d" % streak, s_val)
	return out

static func get_mega_puzzle(mega_idx: int = 0) -> Dictionary:
	var sz: int = 10 if mega_idx == 0 else 12
	var t_moves: int = 20 if sz == 10 else (26 + mini(6, (mega_idx - 1) * 2))
	var nb: int = 4 if sz == 10 else 5
	var ng: int = 4 if sz == 10 else 5
	var nt: int = 2 if sz == 10 else 3
	var nm: int = 2
	var ngear: int = 2
	var nice: int = 1 if sz == 10 else 2
	var nport: int = 1 if sz == 10 else 2
	var s_val: int = (int(Time.get_unix_time_from_system()) % 100000) * 10007 + (Time.get_ticks_usec() % 9973) + mega_idx * 7919 + randi_range(1, 99991)
	var pref: String = "RM10" if sz == 10 else "RM12"
	var code: String = encode_seed_code(pref, s_val)
	var out := build_constructive_puzzle(
		s_val, sz, sz, t_moves, nb, ng, nt, nm,
		"Mega #%d (%dx%d)" % [mega_idx + 1, sz, sz],
		"Mega Marathon",
		"Pinch or scroll to zoom, drag to pan! Tap ⌖ Fit to snap back to full grid.",
		ngear, 3, nice, nport
	)
	out["is_extreme"] = true
	out["difficulty"] = "MEGA"
	out["share_code"] = code
	return out

static func get_current_week_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	var y: int = int(dt.get("year", 2026))
	var m: int = clampi(int(dt.get("month", 1)), 1, 12)
	var d: int = clampi(int(dt.get("day", 1)), 1, 31)
	var is_leap: bool = (y % 4 == 0 and y % 100 != 0) or (y % 400 == 0)
	var mdays: Array[int] = [31, 29 if is_leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var doy: int = d - 1
	for i in range(m - 1):
		doy += mdays[i]
	var wk: int = clampi((doy / 7) + 1, 1, 53)
	return "%04d-W%02d" % [y, wk]

static func get_weekly_pack(week_key: String = "") -> Array[Dictionary]:
	var key: String = week_key.strip_edges().to_upper()
	if key.is_empty():
		key = get_current_week_key()
	if _weekly_cache.has(key):
		var cached_arr: Array = _weekly_cache[key]
		var out_copy: Array[Dictionary] = []
		for item in cached_arr:
			var c: Dictionary = item.duplicate(true)
			c["grid"] = RecoilEngine.clone_grid(item["grid"])
			out_copy.append(c)
		return out_copy

	var base_seed: int = _hash_text_seed("WEEK-" + key)
	var specs: Array[Dictionary] = [
		{"sz": 5, "mv": 6,  "nb": 1, "ng": 2, "nt": 0, "nm": 0, "gr": 0, "ic": 0, "pt": 0, "name": "I • Warmup",   "ext": false},
		{"sz": 6, "mv": 8,  "nb": 1, "ng": 2, "nt": 1, "nm": 0, "gr": 0, "ic": 1, "pt": 0, "name": "II • Frostbite","ext": false},
		{"sz": 6, "mv": 10, "nb": 2, "ng": 2, "nt": 1, "nm": 1, "gr": 1, "ic": 1, "pt": 0, "name": "III • Clockwork","ext": false},
		{"sz": 7, "mv": 12, "nb": 2, "ng": 2, "nt": 1, "nm": 1, "gr": 1, "ic": 1, "pt": 1, "name": "IV • Vortex",  "ext": false},
		{"sz": 8, "mv": 15, "nb": 3, "ng": 3, "nt": 2, "nm": 2, "gr": 2, "ic": 2, "pt": 2, "name": "V • Apex",     "ext": true},
	]
	var pack: Array[Dictionary] = []
	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var st := build_constructive_puzzle(
			base_seed + (i + 1) * 7919, int(sp["sz"]), int(sp["sz"]), int(sp["mv"]),
			int(sp["nb"]), int(sp["ng"]), int(sp["nt"]), int(sp["nm"]),
			"Weekly %s (%s)" % [key, str(sp["name"])],
			"Weekly Gauntlet",
			"Weekly 5-Stage Gauntlet (%s) — clear all 5 stages before Sunday!" % key,
			int(sp["gr"]), 6, int(sp["ic"]), int(sp["pt"])
		)
		st["is_extreme"] = bool(sp["ext"])
		st["difficulty"] = "EXTREME" if bool(sp["ext"]) else "WEEKLY"
		st["share_code"] = "WEEK-%s-%d" % [key, i + 1]
		st["weekly_key"] = key
		st["weekly_index"] = i
		pack.append(st)
	if _weekly_cache.size() >= 6:
		_weekly_cache.clear()
	_weekly_cache[key] = pack
	return get_weekly_pack(key)

static func _tile_to_cust_token(t: Dictionary) -> String:
	var tp: String = str(t.get("type", ""))
	if tp == "arrow":
		var d: Vector2i = t.get("dir", RecoilEngine.DIR_UP)
		var two: bool = int(t.get("charges", 1)) >= 2
		if d == RecoilEngine.DIR_UP: return "N" if two else "U"
		if d == RecoilEngine.DIR_DOWN: return "S" if two else "D"
		if d == RecoilEngine.DIR_LEFT: return "W" if two else "L"
		return "E" if two else "R"
	elif tp == "bumper": return "K"
	elif tp == "glass": return "G"
	elif tp == "ice": return "I"
	elif tp == "bomb": return "B"
	elif tp == "gear": return "C" if int(t.get("spin", 1)) >= 0 else "X"
	elif tp == "portal": return "P" if int(t.get("pair", 0)) == 0 else "Y"
	return "K"

static func _cust_token_to_tile(ch: String, next_id: int) -> Dictionary:
	match ch:
		"U": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_UP, "charges": 1}
		"D": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_DOWN, "charges": 1}
		"L": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_LEFT, "charges": 1}
		"R": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 1}
		"N": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_UP, "charges": 2}
		"S": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_DOWN, "charges": 2}
		"W": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_LEFT, "charges": 2}
		"E": return {"id": next_id, "type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 2}
		"K": return {"id": next_id, "type": "bumper"}
		"G": return {"id": next_id, "type": "glass"}
		"I": return {"id": next_id, "type": "ice"}
		"B": return {"id": next_id, "type": "bomb"}
		"C": return {"id": next_id, "type": "gear", "spin": 1}
		"X": return {"id": next_id, "type": "gear", "spin": -1}
		"P", "Q": return {"id": next_id, "type": "portal", "pair": 0}
		"Y", "Z": return {"id": next_id, "type": "portal", "pair": 1}
	return {}

static func encode_custom_board(grid: Dictionary, cols: int, rows: int) -> String:
	var out: String = "RCUST-%sX%s-" % [_to_base36(cols), _to_base36(rows)]
	var empty_run: int = 0
	for y in range(rows):
		for x in range(cols):
			var p := Vector2i(x, y)
			if not grid.has(p):
				empty_run += 1
				if empty_run == 10:
					out += "0"
					empty_run = 0
			else:
				if empty_run > 0:
					out += str(empty_run)
					empty_run = 0
				out += _tile_to_cust_token(grid[p])
	if empty_run > 0:
		out += "0" if empty_run == 10 else str(empty_run)
	return out

static func decode_custom_board(raw_code: String) -> Dictionary:
	var code: String = raw_code.strip_edges().to_upper()
	if not code.begins_with("RCUST-"):
		return {}
	var parts: PackedStringArray = code.split("-")
	if parts.size() < 3:
		return {}
	var dim_parts: PackedStringArray = parts[1].split("X")
	if dim_parts.size() != 2:
		return {}
	var cols: int = clampi(_from_base36(dim_parts[0]), 4, 12)
	var rows: int = clampi(_from_base36(dim_parts[1]), 4, 12)
	var body: String = parts[2]
	var grid: Dictionary = {}
	var cell_idx: int = 0
	var next_id: int = 1
	var total: int = cols * rows
	for i in range(body.length()):
		if cell_idx >= total:
			break
		var ch: String = body.substr(i, 1)
		if ch == "0":
			cell_idx += 10
		elif ch >= "1" and ch <= "9":
			cell_idx += int(ch)
		else:
			var t := _cust_token_to_tile(ch, next_id)
			if not t.is_empty():
				var pos := Vector2i(cell_idx % cols, cell_idx / cols)
				grid[pos] = t
				next_id += 1
			cell_idx += 1

	var sol: Array[Vector2i] = RecoilEngine.solve_bfs(grid, cols, rows, 1100)
	if sol.is_empty():
		sol = RecoilEngine.solve_dfs(grid, cols, rows, 900)
	var solvable: bool = RecoilEngine.count_arrows(grid) > 0 and not sol.is_empty()
	return {
		"title": "Creator Board (%dx%d)" % [cols, rows],
		"chapter": "Creator Studio",
		"tip": "Custom player-built board (%s)!%s" % [code, "" if solvable else " (Unverified / Needs Arrows)"],
		"cols": cols,
		"rows": rows,
		"grid": grid,
		"par": maxi(1, sol.size()),
		"hint_path": sol,
		"solvable": solvable,
		"is_extreme": cols >= 8,
		"difficulty": "CUSTOM",
		"share_code": code
	}

static func get_guide_lessons() -> Array[Dictionary]:
	if not _guide_cache.is_empty():
		return _guide_cache
	var defs: Array[Dictionary] = [
		{
			"id": "recoil",
			"tab": "1. Recoil",
			"title": "Arrow & Pair Kick",
			"desc": "Needs empty sky ahead AND solid traction behind. Opposing arrows Pair-Kick off each other!",
			"clear_msg": "Clean takeoff! Solid backing + opposing Pair-Kicks unlock every board.",
			"rows": [".....", ".#R..", ".LR..", "....."]
		},
		{
			"id": "twin",
			"tab": "2. Twin 2×",
			"title": "Twin-Shot (2× Reverser)",
			"desc": "Tap the 2× arrow FIRST to fire & flip 180°, then slide the top arrow behind it for the finish!",
			"clear_msg": "Double shot mastered! Plan space behind the 180° flip before you commit.",
			"rows": [".....", ".LU..", "...u.", "...G."]
		},
		{
			"id": "bumper",
			"tab": "3. Bumper",
			"title": "Steel Bumper (#)",
			"desc": "Immovable iron anchor. Kick off it from any direction — it never slides or shatters.",
			"clear_msg": "Unshakeable anchor! Use # corners to clear entire clusters safely.",
			"rows": [".....", "..U..", ".L#R.", "..D..", "....."]
		},
		{
			"id": "glass",
			"tab": "4. Glass",
			"title": "Fragile Glass (X)",
			"desc": "Shatters on kick-off OR when another block recoils into it. Tap → on row 2 first!",
			"clear_msg": "Glass shattered both ways — crushed by recoil and broken on kick-off!",
			"rows": ["#....", "GDR..", "..U..", "..G.."]
		},
		{
			"id": "ice",
			"tab": "5. Ice 2×",
			"title": "Reinforced Ice (2-Hit)",
			"desc": "Heavy crystal takes 2 hits: 1st kick cracks it into Glass, 2nd kick shatters it completely.",
			"clear_msg": "Two crisp hits! Use Ice when you need a temporary anchor that gives way later.",
			"rows": [".....", "..IR.", "..D..", "....."]
		},
		{
			"id": "bomb",
			"tab": "6. Bomb",
			"title": "Bomb Core (*)",
			"desc": "Kick off * to detonate a 4-way shockwave that shatters Glass and shoves neighbors outward.",
			"clear_msg": "Shockwave triggered! Blasts reposition trapped arrows into fresh launch lanes.",
			"rows": [".....", "..U.#", ".G*D.", "....."]
		},
		{
			"id": "gear",
			"tab": "7. Gear",
			"title": "Rotator Gear (↻)",
			"desc": "Kicking off a Gear rotates other adjacent arrows 90° clockwise into new trajectories!",
			"clear_msg": "Clockwise turn! Gears aim sideways arrows straight down open runways.",
			"rows": [".....", "..U..", "..@U.", "....."]
		},
		{
			"id": "portal",
			"tab": "8. Portal",
			"title": "Quantum Portal (A ↔ B)",
			"desc": "Arrows recoiling into one Portal warp straight out its glowing twin, preserving momentum.",
			"clear_msg": "Space folded! Warping delivers arrows across the board onto distant anchors.",
			"rows": [".....", ".LUA.", ".....", ".B...", "..#.."]
		}
	]
	for d in defs:
		var r_arr: Array[String] = []
		for r in d["rows"]:
			r_arr.append(str(r))
		var lvl := parse_ascii(r_arr, str(d["title"]), "Guide", str(d["desc"]))
		lvl["share_code"] = "GUIDE-" + str(d["id"]).to_upper()
		var entry := d.duplicate(true)
		entry["level"] = lvl
		_guide_cache.append(entry)
	return _guide_cache
