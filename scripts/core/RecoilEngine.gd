class_name RecoilEngine
extends RefCounted

## Pure Deterministic Rule & Solver Engine for RECOIL (Newton's 3rd Law Grid)
## Grid cells use Vector2i keys mapped to tile dicts:
##   {"id": int, "type": "arrow", "dir": Vector2i, "charges": int (1 or 2)}
##   {"id": int, "type": "bumper"}  -> Fixed Steel Anchor (#)
##   {"id": int, "type": "glass"}   -> Fragile Glass (G/X)
##   {"id": int, "type": "ice"}     -> Reinforced Crystal (I): 1st hit cracks into Glass; 2nd hit shatters!
##   {"id": int, "type": "bomb"}    -> Shock Detonator (*): kicks 4 neighbors outward & shatters adjacent glass!
##   {"id": int, "type": "gear", "spin": int (1=CW, -1=CCW)} -> Rotator Gear (@ / %): rotates other adjacent arrows 90° on kick-off!
##   {"id": int, "type": "portal", "pair": int (0 or 1)} -> Paired Teleporter (A/B, C/D): anchors kick-off & warps recoiling arrows out partner!

const DIR_UP := Vector2i(0, -1)
const DIR_DOWN := Vector2i(0, 1)
const DIR_LEFT := Vector2i(-1, 0)
const DIR_RIGHT := Vector2i(1, 0)
const ALL_DIRS: Array[Vector2i] = [DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT]

static func rotate_dir(d: Vector2i, spin: int) -> Vector2i:
	return Vector2i(-d.y, d.x) if spin >= 0 else Vector2i(d.y, -d.x)

static func find_partner_portal(grid: Dictionary, portal_pos: Vector2i) -> Vector2i:
	if not grid.has(portal_pos) or str(grid[portal_pos]["type"]) != "portal":
		return Vector2i(-99, -99)
	var pair_id: int = int(grid[portal_pos].get("pair", 0))
	for p in grid.keys():
		var vp: Vector2i = p
		if vp == portal_pos:
			continue
		var t: Dictionary = grid[vp]
		if str(t["type"]) == "portal" and int(t.get("pair", 0)) == pair_id:
			return vp
	return Vector2i(-99, -99)

static func _eval_slide_dest(grid: Dictionary, target_pos: Vector2i, slide_dir: Vector2i, cols: int, rows: int, ignore_pos: Vector2i = Vector2i(-99, -99)) -> Dictionary:
	var out: Dictionary = {
		"slides": false,
		"dest": Vector2i(-99, -99),
		"glass": Vector2i(-99, -99),
		"ice": Vector2i(-99, -99),
		"bomb": Vector2i(-99, -99),
		"warp": {}
	}
	if not in_bounds(target_pos, cols, rows):
		return out
	var occ: bool = (target_pos != ignore_pos) and grid.has(target_pos)
	if not occ:
		out["slides"] = true
		out["dest"] = target_pos
		return out
	var tp: String = str(grid[target_pos]["type"])
	if tp == "glass":
		out["glass"] = target_pos
		out["slides"] = true
		out["dest"] = target_pos
	elif tp == "ice":
		out["ice"] = target_pos
	elif tp == "bomb":
		out["bomb"] = target_pos
	elif tp == "portal":
		var partner: Vector2i = find_partner_portal(grid, target_pos)
		if partner != Vector2i(-99, -99):
			var exit_pos: Vector2i = partner + slide_dir
			if in_bounds(exit_pos, cols, rows):
				var warp_info := {"via_in": target_pos, "via_out": partner, "to": exit_pos}
				var exit_occ: bool = (exit_pos != ignore_pos) and grid.has(exit_pos)
				if not exit_occ:
					out["slides"] = true
					out["dest"] = exit_pos
					out["warp"] = warp_info
				else:
					var etp: String = str(grid[exit_pos]["type"])
					if etp == "glass":
						out["glass"] = exit_pos
						out["slides"] = true
						out["dest"] = exit_pos
						out["warp"] = warp_info
					elif etp == "ice":
						out["ice"] = exit_pos
						out["warp"] = warp_info
					elif etp == "bomb":
						out["bomb"] = exit_pos
						out["warp"] = warp_info
	return out

static func _crack_ice(ng: Dictionary, pos: Vector2i, cracked: Array[Vector2i]) -> void:
	if ng.has(pos) and str(ng[pos]["type"]) == "ice":
		var oid: int = int(ng[pos].get("id", 0))
		ng[pos] = {"id": oid, "type": "glass"}
		cracked.append(pos)

static func clone_grid(grid: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in grid.keys():
		var v: Dictionary = grid[k]
		out[k] = v.duplicate(true)
	return out

static func in_bounds(pos: Vector2i, cols: int, rows: int) -> bool:
	return pos.x >= 0 and pos.x < cols and pos.y >= 0 and pos.y < rows

static func count_arrows(grid: Dictionary) -> int:
	var c: int = 0
	for v in grid.values():
		if str(v["type"]) == "arrow":
			c += 1
	return c

static func is_ray_clear(grid: Dictionary, start_pos: Vector2i, dir: Vector2i, cols: int, rows: int, ignore_pos: Vector2i = Vector2i(-99, -99)) -> bool:
	var p: Vector2i = start_pos + dir
	while in_bounds(p, cols, rows):
		if p != ignore_pos and grid.has(p):
			return false
		p += dir
	return true

static func first_blocker(grid: Dictionary, start_pos: Vector2i, dir: Vector2i, cols: int, rows: int) -> Vector2i:
	var p: Vector2i = start_pos + dir
	while in_bounds(p, cols, rows):
		if grid.has(p):
			return p
		p += dir
	return Vector2i(-1, -1)

## Checks whether tapping `pos` is a legal RECOIL launch.
static func check_move(grid: Dictionary, pos: Vector2i, cols: int, rows: int) -> Dictionary:
	if not grid.has(pos):
		return {"ok": false, "reason": "empty"}
	var tile: Dictionary = grid[pos]
	if str(tile["type"]) != "arrow":
		return {"ok": false, "reason": "not_arrow"}
	var dir: Vector2i = tile["dir"]

	if not is_ray_clear(grid, pos, dir, cols, rows):
		return {"ok": false, "reason": "blocked", "blocker": first_blocker(grid, pos, dir, cols, rows)}

	var back_pos: Vector2i = pos - dir
	if not in_bounds(back_pos, cols, rows) or not grid.has(back_pos):
		return {"ok": false, "reason": "no_traction", "back_pos": back_pos}

	var kicker: Dictionary = grid[back_pos]
	var k_type: String = str(kicker["type"])
	var pair_launch: bool = false
	var kicker_slides: bool = false
	var kicker_dest: Vector2i = back_pos
	var glass_breaks: Array[Vector2i] = []
	var ice_cracks: Array[Vector2i] = []
	var portal_warps: Array[Dictionary] = []
	var bomb_triggers: Array[Vector2i] = []
	var gear_triggers: Array[Vector2i] = []

	if k_type == "glass":
		glass_breaks.append(back_pos)
	elif k_type == "ice":
		ice_cracks.append(back_pos)
	elif k_type == "bomb":
		bomb_triggers.append(back_pos)
	elif k_type == "gear":
		gear_triggers.append(back_pos)
	elif k_type == "arrow":
		var k_dir: Vector2i = kicker["dir"]
		var recoil_pos: Vector2i = back_pos - dir
		# Check Twin-Shot Flip conflict? Wait: if A has charges==2 it stays at `pos`, so B cannot fire THROUGH `pos`!
		# If A has charges==1, A vanishes so B can fire straight across `pos`!
		var a_charges: int = int(tile.get("charges", 1))
		var ignore_a: Vector2i = pos if a_charges == 1 else Vector2i(-99, -99)
		if k_dir == -dir and is_ray_clear(grid, back_pos, k_dir, cols, rows, ignore_a):
			pair_launch = true
		else:
			var ev: Dictionary = _eval_slide_dest(grid, recoil_pos, -dir, cols, rows, ignore_a)
			if ev["glass"] != Vector2i(-99, -99):
				glass_breaks.append(ev["glass"])
			if ev["ice"] != Vector2i(-99, -99):
				ice_cracks.append(ev["ice"])
			if ev["bomb"] != Vector2i(-99, -99):
				bomb_triggers.append(ev["bomb"])
			if bool(ev["slides"]):
				kicker_slides = true
				kicker_dest = ev["dest"]
			var w: Dictionary = ev["warp"]
			if not w.is_empty():
				portal_warps.append({"from": back_pos, "to": w["to"], "via_in": w["via_in"], "via_out": w["via_out"]})

	return {
		"ok": true,
		"reason": "pair" if pair_launch else "ok",
		"dir": dir,
		"back_pos": back_pos,
		"pair_launch": pair_launch,
		"kicker_slides": kicker_slides,
		"kicker_dest": kicker_dest,
		"glass_breaks": glass_breaks,
		"ice_cracks": ice_cracks,
		"portal_warps": portal_warps,
		"bomb_triggers": bomb_triggers,
		"gear_triggers": gear_triggers
	}

## Applies a verified move onto a NEW cloned grid and returns rich visual event lists!
static func apply_move(grid: Dictionary, pos: Vector2i, cols: int, rows: int) -> Dictionary:
	var chk: Dictionary = check_move(grid, pos, cols, rows)
	if not bool(chk["ok"]):
		return {"ok": false, "reason": chk.get("reason", ""), "info": chk}

	var ng: Dictionary = clone_grid(grid)
	var launched: Array[Dictionary] = []
	var flipped: Array[Dictionary] = []
	var moved: Array[Dictionary] = []
	var shattered: Array[Vector2i] = []
	var cracked: Array[Vector2i] = []
	var teleported: Array[Dictionary] = []
	var detonated: Array[Vector2i] = []
	var gears_spun: Array[Dictionary] = []
	var rotated: Array[Dictionary] = []

	var a_tile: Dictionary = ng[pos]
	var a_charges: int = int(a_tile.get("charges", 1))
	var a_dir: Vector2i = a_tile["dir"]
	launched.append({"pos": pos, "tile": a_tile.duplicate(true)})
	if a_charges >= 2:
		# Twin-Shot Reverser fires front dart and flips cleanly 180° in place with 1 charge!
		var rem_tile: Dictionary = a_tile.duplicate(true)
		rem_tile["charges"] = 1
		rem_tile["dir"] = -a_dir
		ng[pos] = rem_tile
		flipped.append({"pos": pos, "dir": -a_dir})
	else:
		ng.erase(pos)

	var back_pos: Vector2i = chk["back_pos"]
	for gp in chk["glass_breaks"]:
		var gvp: Vector2i = gp
		if ng.has(gvp):
			shattered.append(gvp)
			ng.erase(gvp)
	for ip in chk.get("ice_cracks", []):
		_crack_ice(ng, ip, cracked)
	for pw in chk.get("portal_warps", []):
		teleported.append(pw)

	if bool(chk["pair_launch"]) and ng.has(back_pos):
		var b_tile: Dictionary = ng[back_pos]
		var b_charges: int = int(b_tile.get("charges", 1))
		var b_dir: Vector2i = b_tile["dir"]
		launched.append({"pos": back_pos, "tile": b_tile.duplicate(true)})
		if b_charges >= 2:
			var rem_b: Dictionary = b_tile.duplicate(true)
			rem_b["charges"] = 1
			rem_b["dir"] = -b_dir
			ng[back_pos] = rem_b
			flipped.append({"pos": back_pos, "dir": -b_dir})
		else:
			ng.erase(back_pos)
	elif bool(chk["kicker_slides"]) and ng.has(back_pos):
		var b_tile: Dictionary = ng[back_pos]
		var dest: Vector2i = chk["kicker_dest"]
		ng.erase(back_pos)
		ng[dest] = b_tile
		moved.append({"from": back_pos, "to": dest, "tile": b_tile.duplicate(true)})

	# Resolve Bomb Shockwaves (radial 1-cell outward blast!)
	var b_queue: Array[Vector2i] = []
	for bt in chk.get("bomb_triggers", []):
		b_queue.append(bt)
	while not b_queue.is_empty():
		var bp: Vector2i = b_queue.pop_front()
		if not ng.has(bp) or str(ng[bp]["type"]) != "bomb":
			continue
		ng.erase(bp)
		detonated.append(bp)
		for d in ALL_DIRS:
			var np: Vector2i = bp + d
			if not in_bounds(np, cols, rows) or not ng.has(np):
				continue
			var nt: Dictionary = ng[np]
			var ntype: String = str(nt["type"])
			if ntype == "glass":
				ng.erase(np)
				shattered.append(np)
			elif ntype == "ice":
				_crack_ice(ng, np, cracked)
			elif ntype == "bomb":
				b_queue.append(np)
			elif ntype == "arrow":
				var dest_p: Vector2i = np + d
				var ev: Dictionary = _eval_slide_dest(ng, dest_p, d, cols, rows)
				if ev["glass"] != Vector2i(-99, -99):
					ng.erase(ev["glass"])
					shattered.append(ev["glass"])
				if ev["ice"] != Vector2i(-99, -99):
					_crack_ice(ng, ev["ice"], cracked)
				if ev["bomb"] != Vector2i(-99, -99):
					b_queue.append(ev["bomb"])
				var w: Dictionary = ev["warp"]
				if not w.is_empty():
					teleported.append({"from": np, "to": w["to"], "via_in": w["via_in"], "via_out": w["via_out"]})
				if bool(ev["slides"]):
					var final_dest: Vector2i = ev["dest"]
					ng.erase(np)
					ng[final_dest] = nt
					moved.append({"from": np, "to": final_dest, "tile": nt.duplicate(true)})

	# Resolve Rotator Gears (rotates other orthogonally adjacent arrows by 90° CW or CCW!)
	for gp_var in chk.get("gear_triggers", []):
		var gp: Vector2i = gp_var
		if not ng.has(gp) or str(ng[gp]["type"]) != "gear":
			continue
		var spin: int = int(ng[gp].get("spin", 1))
		gears_spun.append({"pos": gp, "spin": spin})
		for d in ALL_DIRS:
			var np: Vector2i = gp + d
			if np == pos or not in_bounds(np, cols, rows) or not ng.has(np):
				continue
			if str(ng[np]["type"]) == "arrow":
				var old_d: Vector2i = ng[np]["dir"]
				var new_d: Vector2i = rotate_dir(old_d, spin)
				ng[np]["dir"] = new_d
				rotated.append({"pos": np, "from_dir": old_d, "to_dir": new_d, "spin": spin})

	return {
		"ok": true,
		"grid": ng,
		"info": chk,
		"launched": launched,
		"flipped": flipped,
		"moved": moved,
		"shattered": shattered,
		"cracked": cracked,
		"teleported": teleported,
		"detonated": detonated,
		"gears_spun": gears_spun,
		"rotated": rotated
	}

static func get_valid_moves(grid: Dictionary, cols: int, rows: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in grid.keys():
		var vp: Vector2i = p
		if bool(check_move(grid, vp, cols, rows)["ok"]):
			out.append(vp)
	out.sort_custom(func(a: Vector2i, b: Vector2i):
		if a.y != b.y: return a.y < b.y
		return a.x < b.x
	)
	return out

static func _hash_grid(grid: Dictionary, cols: int, rows: int) -> String:
	var parts: PackedStringArray = []
	for y in range(rows):
		for x in range(cols):
			var p := Vector2i(x, y)
			if grid.has(p):
				var t: Dictionary = grid[p]
				var tp: String = str(t["type"])
				if tp == "arrow":
					var d: Vector2i = t["dir"]
					var dc: String = "U" if d == DIR_UP else ("D" if d == DIR_DOWN else ("L" if d == DIR_LEFT else "R"))
					var ch: int = int(t.get("charges", 1))
					parts.append("%d,%d:%s%s" % [x, y, dc, "2" if ch >= 2 else ""])
				elif tp == "bumper":
					parts.append("%d,%d:#" % [x, y])
				elif tp == "glass":
					parts.append("%d,%d:G" % [x, y])
				elif tp == "ice":
					parts.append("%d,%d:I" % [x, y])
				elif tp == "bomb":
					parts.append("%d,%d:*" % [x, y])
				elif tp == "gear":
					parts.append("%d,%d:%s" % [x, y, "@" if int(t.get("spin", 1)) >= 0 else "%"])
				elif tp == "portal":
					parts.append("%d,%d:P%d" % [x, y, int(t.get("pair", 0))])
	return ";".join(parts)

static func solve_bfs(start_grid: Dictionary, cols: int, rows: int, max_nodes: int = 4000) -> Array[Vector2i]:
	if count_arrows(start_grid) == 0:
		return []
	var queue: Array[Dictionary] = [{"grid": start_grid, "path": []}]
	var visited: Dictionary = {_hash_grid(start_grid, cols, rows): true}
	var head: int = 0

	while head < queue.size() and head < max_nodes:
		var node: Dictionary = queue[head]
		head += 1
		var g: Dictionary = node["grid"]
		var path: Array = node["path"]

		for mv in get_valid_moves(g, cols, rows):
			var res: Dictionary = apply_move(g, mv, cols, rows)
			if not bool(res["ok"]): continue
			var ng: Dictionary = res["grid"]
			var npath: Array = path.duplicate()
			npath.append(mv)
			if count_arrows(ng) == 0:
				var final_path: Array[Vector2i] = []
				for step in npath: final_path.append(step)
				return final_path
			var h: String = _hash_grid(ng, cols, rows)
			if not visited.has(h):
				visited[h] = true
				queue.append({"grid": ng, "path": npath})
	return []

static func solve_dfs(start_grid: Dictionary, cols: int, rows: int, max_steps: int = 2500) -> Array[Vector2i]:
	var visited: Dictionary = {}
	var budget: Array[int] = [max_steps]
	var sol: Array[Vector2i] = []
	if _dfs_rec(start_grid, cols, rows, visited, budget, sol):
		return sol
	return []

static func _dfs_rec(grid: Dictionary, cols: int, rows: int, visited: Dictionary, budget: Array[int], sol: Array[Vector2i]) -> bool:
	if count_arrows(grid) == 0:
		return true
	budget[0] -= 1
	if budget[0] <= 0:
		return false
	var h: String = _hash_grid(grid, cols, rows)
	if visited.has(h):
		return false
	visited[h] = true

	var moves: Array[Vector2i] = get_valid_moves(grid, cols, rows)
	for mv in moves:
		var res: Dictionary = apply_move(grid, mv, cols, rows)
		if not bool(res["ok"]): continue
		sol.append(mv)
		if _dfs_rec(res["grid"], cols, rows, visited, budget, sol):
			return true
		sol.pop_back()
	return false

static func find_solution(grid: Dictionary, cols: int, rows: int) -> Array[Vector2i]:
	var bfs := solve_bfs(grid, cols, rows, 750)
	if not bfs.is_empty() or count_arrows(grid) == 0:
		return bfs
	return solve_dfs(grid, cols, rows, 750)

## Measures how resistant a board is to blind "tap any legal arrow" play.
## Returns deadlock_rate (0..1), tempting legal move count, and composite hardness score.
static func evaluate_tactical_hardness(start_grid: Dictionary, cols: int, rows: int, seed_val: int, n_rollouts: int = 10) -> Dictionary:
	var init_moves: Array[Vector2i] = get_valid_moves(start_grid, cols, rows)
	if init_moves.is_empty():
		return {"deadlock_rate": 0.0, "init_valid": 0, "trap_moves": 0, "score": -100.0}

	var rng := RandomNumberGenerator.new()
	rng.seed = (seed_val * 2654435761) & 0x7FFFFFFF

	var deadlocks: int = 0
	for _r in range(n_rollouts):
		var g: Dictionary = clone_grid(start_grid)
		var steps: int = 0
		while steps < 72:
			if count_arrows(g) == 0:
				break
			var moves: Array[Vector2i] = get_valid_moves(g, cols, rows)
			if moves.is_empty():
				deadlocks += 1
				break
			var pick: Vector2i = moves[rng.randi() % moves.size()]
			var res: Dictionary = apply_move(g, pick, cols, rows)
			if not bool(res["ok"]):
				deadlocks += 1
				break
			g = res["grid"]
			steps += 1

	# Count tempting first-turn moves that lead straight to a deadlock on quick random follow-up
	var trap_moves: int = 0
	var check_cap: int = mini(init_moves.size(), 6)
	for i in range(check_cap):
		var mv: Vector2i = init_moves[i]
		var res1: Dictionary = apply_move(start_grid, mv, cols, rows)
		if not bool(res1["ok"]):
			continue
		var g1: Dictionary = res1["grid"]
		if count_arrows(g1) == 0:
			continue
		if get_valid_moves(g1, cols, rows).is_empty():
			trap_moves += 1
			continue
		# Run 2 fast probes from g1 to catch 2-step traps
		var survived: bool = false
		for _p in range(2):
			var gp: Dictionary = clone_grid(g1)
			var psteps: int = 0
			while psteps < 64:
				if count_arrows(gp) == 0:
					survived = true
					break
				var pmoves: Array[Vector2i] = get_valid_moves(gp, cols, rows)
				if pmoves.is_empty():
					break
				var ppick: Vector2i = pmoves[rng.randi() % pmoves.size()]
				var pres: Dictionary = apply_move(gp, ppick, cols, rows)
				if not bool(pres["ok"]):
					break
				gp = pres["grid"]
				psteps += 1
			if survived:
				break
		if not survived:
			trap_moves += 1

	var deadlock_rate: float = float(deadlocks) / float(maxi(1, n_rollouts))
	var choices_bonus: float = float(clampi(init_moves.size(), 1, 6)) * 4.5
	var trap_bonus: float = float(mini(trap_moves, 4)) * 16.0
	var score: float = deadlock_rate * 120.0 + trap_bonus + choices_bonus
	return {
		"deadlock_rate": deadlock_rate,
		"init_valid": init_moves.size(),
		"trap_moves": trap_moves,
		"score": score
	}
