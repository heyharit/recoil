extends Control

## High-Juice Tactile Monochrome Puzzle Board ("RECOIL")
## Features:
##   - Twin-Shot 2-charge reverser capsules (flip 180° with spring spin)
##   - Bomb Core radial 4-way detonators (double shockwave + chain shoves)
##   - Domino diagonal pop-in entrance, motion afterimages, glass shards & Victory Confetti
##   - Mobile handheld haptics (Input.vibrate_handheld) + Undo + Optimal Solver Hints

signal move_committed(moves_used: int, arrows_left: int, action_label: String)
signal level_cleared(moves_used: int, par_moves: int)
signal deadlock_reached()
signal confetti_burst(origin: Vector2, bw: float, bh: float)
signal view_changed(zoom: float, zoom_enabled: bool)
signal replay_finished()
signal editor_grid_changed()

var cols: int = 5
var rows: int = 5
var grid: Dictionary = {}
var initial_grid: Dictionary = {}
var par_moves: int = 1
var moves_used: int = 0
var streak: int = 0
var undo_stack: Array[Dictionary] = []
var move_history: Array[Vector2i] = []
var move_action_tags: Array[String] = []
var initial_hint_path: Array = []
var hint_cell: Vector2i = Vector2i(-1, -1)
var hint_timer: float = 0.0
var hint_used_in_run: bool = false

var hover_cell: Vector2i = Vector2i(-1, -1)
var pressed_cell: Vector2i = Vector2i(-1, -1)
var is_pressing: bool = false
var hovered_preview: Dictionary = {}
var input_locked: bool = false
var is_cleared: bool = false

var is_replaying: bool = false
var _replay_queue: Array[Vector2i] = []
var _replay_timer: float = 0.0

var editor_mode: bool = false
var editor_tool: Dictionary = {"type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 1}
var _editor_next_id: int = 100

var show_tutorial_hand: bool = false
var tutorial_cell: Vector2i = Vector2i(-1, -1)
var idle_fx_paused: bool = false
var _ready_cells: Dictionary = {}
var _has_bomb: bool = false
var _has_portal: bool = false
var _hint_map: Dictionary = {}

# Zoom & Pan (for Mega 10x10/12x12 and Extreme 8x8 grids)
var zoom_enabled: bool = false
var zoom_level: float = 1.0
var pan_offset: Vector2 = Vector2.ZERO
var _touches: Dictionary = {}
var _pinch_dist: float = 0.0
var _pinch_zoom: float = 1.0
var _was_pinching: bool = false
var _press_start_pos: Vector2 = Vector2.ZERO
var _is_panning: bool = false
var _is_right_panning: bool = false

# Visual FX Arrays
var flying_rockets: Array[Dictionary] = []  # {"pos", "vel", "dir", "sz", "charges", "life", "max_life", "is_pair"}
var tile_offsets: Dictionary = {}            # Vector2i -> Vector2 pixel spring offset
var dud_shakes: Dictionary = {}              # Vector2i -> float timer
var flip_anims: Dictionary = {}              # Vector2i -> float timer (0.34 -> 0)
var gear_spins: Dictionary = {}              # Vector2i -> {"t": float, "spin": int}
var rotate_anims: Dictionary = {}            # Vector2i -> {"t": float, "spin": int}
var crack_anims: Dictionary = {}             # Vector2i -> float timer
var warp_beams: Array[Dictionary] = []       # {"p0": Vector2, "p1": Vector2, "life": float, "max_life": float}
var glass_shards: Array[Dictionary] = []     # {"pos", "vel", "rot", "vrot", "sz", "life"}
var shockwaves: Array[Dictionary] = []       # {"pos", "r", "max_r", "life", "max_life", "thick", "double"}
var popups: Array[Dictionary] = []           # {"pos", "text", "life", "max_life"}
var flash_cells: Array[Dictionary] = []      # {"cell", "life", "is_warn"}

var spawn_wave_t: float = 0.48
var _wave_step_played: int = -1
var board_shake: float = 0.0
var board_punch: float = 0.0
var hitstop_timer: float = 0.0
var anim_t: float = 0.0
var rex_joy_t: float = 0.0
var rex_is_deadlock: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	InkTheme.theme_changed.connect(func(_d): queue_redraw())

func _recompute_board_cache() -> void:
	_ready_cells.clear()
	_has_bomb = false
	_has_portal = false
	for p in grid.keys():
		var t: Dictionary = grid[p]
		var tp: String = str(t["type"])
		if tp == "bomb":
			_has_bomb = true
		elif tp == "portal":
			_has_portal = true
		elif tp == "arrow":
			_ready_cells[p] = bool(RecoilEngine.check_move(grid, p, cols, rows)["ok"])

func load_level_data(lvl: Dictionary) -> void:
	editor_mode = false
	stop_replay()
	cols = int(lvl["cols"])
	rows = int(lvl["rows"])
	initial_grid = RecoilEngine.clone_grid(lvl["grid"])
	grid = RecoilEngine.clone_grid(initial_grid)
	_recompute_board_cache()
	par_moves = int(lvl["par"])
	initial_hint_path = lvl.get("hint_path", []).duplicate()
	_build_hint_map()
	zoom_enabled = (maxi(cols, rows) >= 8)
	zoom_level = 1.0
	pan_offset = Vector2.ZERO
	_touches.clear()
	_was_pinching = false
	_is_panning = false
	_is_right_panning = false
	view_changed.emit(zoom_level, zoom_enabled)
	moves_used = 0
	streak = 0
	undo_stack.clear()
	move_history.clear()
	move_action_tags.clear()
	hint_cell = Vector2i(-1, -1)
	hint_timer = 0.0
	hint_used_in_run = false
	hover_cell = Vector2i(-1, -1)
	pressed_cell = Vector2i(-1, -1)
	is_pressing = false
	hovered_preview = {}
	input_locked = false
	is_cleared = false
	flying_rockets.clear()
	tile_offsets.clear()
	dud_shakes.clear()
	flip_anims.clear()
	gear_spins.clear()
	rotate_anims.clear()
	crack_anims.clear()
	warp_beams.clear()
	glass_shards.clear()
	shockwaves.clear()
	popups.clear()
	flash_cells.clear()
	board_shake = 0.0
	board_punch = 0.0
	hitstop_timer = 0.0
	spawn_wave_t = 0.0
	_wave_step_played = -1
	queue_redraw()

func restart_level() -> void:
	editor_mode = false
	grid = RecoilEngine.clone_grid(initial_grid)
	_recompute_board_cache()
	moves_used = 0
	streak = 0
	undo_stack.clear()
	move_history.clear()
	move_action_tags.clear()
	hint_cell = Vector2i(-1, -1)
	hint_used_in_run = false
	hover_cell = Vector2i(-1, -1)
	pressed_cell = Vector2i(-1, -1)
	is_pressing = false
	hovered_preview = {}
	is_cleared = false
	rex_is_deadlock = false
	rex_joy_t = 0.0
	input_locked = is_replaying
	flying_rockets.clear()
	tile_offsets.clear()
	dud_shakes.clear()
	flip_anims.clear()
	gear_spins.clear()
	rotate_anims.clear()
	crack_anims.clear()
	warp_beams.clear()
	glass_shards.clear()
	shockwaves.clear()
	popups.clear()
	flash_cells.clear()
	board_punch = 0.0
	hitstop_timer = 0.0
	spawn_wave_t = 0.0
	_wave_step_played = -1
	if not is_replaying:
		AudioFX.play_tap()
	move_committed.emit(0, RecoilEngine.count_arrows(grid), "Replaying best..." if is_replaying else "Reset board")
	queue_redraw()

func undo_move() -> bool:
	if is_replaying or editor_mode:
		return false
	if undo_stack.is_empty() or is_cleared:
		AudioFX.play_dud()
		return false
	var snap: Dictionary = undo_stack.pop_back()
	grid = RecoilEngine.clone_grid(snap["grid"])
	_recompute_board_cache()
	moves_used = int(snap["moves"])
	if not move_history.is_empty():
		move_history.pop_back()
	if not move_action_tags.is_empty():
		move_action_tags.pop_back()
	streak = 0
	rex_is_deadlock = false
	hint_cell = Vector2i(-1, -1)
	AudioFX.play_tap()
	move_committed.emit(moves_used, RecoilEngine.count_arrows(grid), "Undid last step")
	queue_redraw()
	return true

func start_replay(moves_seq: Array) -> void:
	if moves_seq.is_empty():
		return
	_replay_queue.clear()
	for mv in moves_seq:
		_replay_queue.append(Vector2i(mv))
	is_replaying = true
	restart_level()
	_replay_timer = 0.65

func stop_replay() -> void:
	is_replaying = false
	_replay_queue.clear()
	_replay_timer = 0.0
	input_locked = false

func set_editor_mode(enabled: bool, grid_sz: int = 5, preserve_grid: bool = false) -> void:
	stop_replay()
	editor_mode = enabled
	is_cleared = false
	input_locked = false
	if enabled:
		var old_grid := RecoilEngine.clone_grid(grid) if preserve_grid else {}
		cols = clampi(grid_sz, 4, 8)
		rows = cols
		grid = {}
		if preserve_grid:
			for k in old_grid.keys():
				var vp: Vector2i = k
				if vp.x >= 0 and vp.x < cols and vp.y >= 0 and vp.y < rows:
					grid[vp] = old_grid[k]
		_recompute_board_cache()
		zoom_enabled = (cols >= 8)
		zoom_level = 1.0
		pan_offset = Vector2.ZERO
		hovered_preview = {}
		hint_cell = Vector2i(-1, -1)
		spawn_wave_t = 1.0
		view_changed.emit(zoom_level, zoom_enabled)
		editor_grid_changed.emit()
		queue_redraw()

func clear_editor_board() -> void:
	if not editor_mode:
		return
	grid.clear()
	_recompute_board_cache()
	editor_grid_changed.emit()
	queue_redraw()

func _apply_editor_tap(cell: Vector2i) -> void:
	if not RecoilEngine.in_bounds(cell, cols, rows):
		return
	var tool_type: String = str(editor_tool.get("type", "arrow"))
	if tool_type == "erase":
		grid.erase(cell)
	elif tool_type == "arrow":
		var tool_ch: int = int(editor_tool.get("charges", 1))
		if grid.has(cell) and str(grid[cell]["type"]) == "arrow" and int(grid[cell].get("charges", 1)) == tool_ch:
			grid[cell]["dir"] = RecoilEngine.rotate_dir(grid[cell]["dir"], 1)
		else:
			_editor_next_id += 1
			grid[cell] = {"id": _editor_next_id, "type": "arrow", "dir": editor_tool.get("dir", RecoilEngine.DIR_RIGHT), "charges": tool_ch}
	elif grid.has(cell) and str(grid[cell]["type"]) == tool_type:
		if tool_type == "gear":
			grid[cell]["spin"] = -int(grid[cell].get("spin", 1))
		else:
			grid.erase(cell)
	else:
		_editor_next_id += 1
		var new_t: Dictionary = {"id": _editor_next_id, "type": tool_type}
		if tool_type == "gear":
			new_t["spin"] = int(editor_tool.get("spin", 1))
		elif tool_type == "portal":
			new_t["pair"] = int(editor_tool.get("pair", 0))
		grid[cell] = new_t
	_recompute_board_cache()
	AudioFX.play_tap()
	editor_grid_changed.emit()
	queue_redraw()

func get_emoji_grid_string() -> String:
	var out: String = ""
	var cap: int = mini(move_action_tags.size(), 12)
	for i in range(cap):
		out += move_action_tags[i]
	if move_action_tags.size() > cap:
		out += " +%d" % (move_action_tags.size() - cap)
	return out

func _build_hint_map() -> void:
	_hint_map.clear()
	if initial_hint_path.is_empty():
		return
	var g: Dictionary = RecoilEngine.clone_grid(initial_grid)
	for step in initial_hint_path:
		var mv: Vector2i = step
		var h: String = RecoilEngine._hash_grid(g, cols, rows)
		_hint_map[h] = mv
		var r: Dictionary = RecoilEngine.apply_move(g, mv, cols, rows)
		if not bool(r["ok"]):
			break
		g = r["grid"]

func request_hint() -> bool:
	if is_cleared or RecoilEngine.count_arrows(grid) == 0:
		return false
	var cur_h: String = RecoilEngine._hash_grid(grid, cols, rows)
	if _hint_map.has(cur_h):
		var hm: Vector2i = _hint_map[cur_h]
		if bool(RecoilEngine.check_move(grid, hm, cols, rows)["ok"]):
			hint_cell = hm
			hint_timer = 4.5
			hint_used_in_run = true
			AudioFX.play_recoil_clack()
			queue_redraw()
			return true
	var sol: Array[Vector2i] = RecoilEngine.find_solution(grid, cols, rows)
	if sol.is_empty():
		AudioFX.play_dud()
		deadlock_reached.emit()
		return false
	hint_cell = sol[0]
	hint_timer = 4.5
	hint_used_in_run = true
	AudioFX.play_recoil_clack()
	queue_redraw()
	return true

func _get_layout() -> Dictionary:
	var pad: float = 14.0
	var avail: float = minf(size.x - pad * 2.0, size.y - pad * 2.0)
	avail = maxf(avail, 180.0)
	var base_cell: float = floor(avail / float(maxi(cols, rows)))
	var cell_sz: float = base_cell * zoom_level
	var bw: float = cell_sz * float(cols)
	var bh: float = cell_sz * float(rows)
	var ox: float = (size.x - bw) * 0.5 + pan_offset.x
	var oy: float = (size.y - bh) * 0.5 + pan_offset.y
	return {"origin": Vector2(ox, oy), "cell": cell_sz, "bw": bw, "bh": bh, "base_cell": base_cell}

func _clamp_pan() -> void:
	if zoom_level <= 1.01:
		pan_offset = Vector2.ZERO
		return
	var lay := _get_layout()
	var bw: float = float(lay["bw"])
	var bh: float = float(lay["bh"])
	var base_c: float = float(lay["base_cell"])
	var max_x: float = maxf(0.0, (bw - (size.x - 28.0)) * 0.5 + base_c * 0.55)
	var max_y: float = maxf(0.0, (bh - (size.y - 28.0)) * 0.5 + base_c * 0.55)
	pan_offset.x = clampf(pan_offset.x, -max_x, max_x)
	pan_offset.y = clampf(pan_offset.y, -max_y, max_y)

func _zoom_at_point(new_zoom: float, pivot: Vector2) -> void:
	if not zoom_enabled:
		return
	var old_lay := _get_layout()
	var old_cell: float = maxf(1.0, float(old_lay["cell"]))
	var rel_grid: Vector2 = (pivot - Vector2(old_lay["origin"])) / old_cell
	zoom_level = clampf(new_zoom, 1.0, 3.2)
	if zoom_level <= 1.02:
		zoom_level = 1.0
		pan_offset = Vector2.ZERO
	else:
		var base_c: float = float(old_lay["base_cell"])
		var new_cell: float = base_c * zoom_level
		var new_bw: float = new_cell * float(cols)
		var new_bh: float = new_cell * float(rows)
		var desired_org: Vector2 = pivot - rel_grid * new_cell
		pan_offset = desired_org - Vector2((size.x - new_bw) * 0.5, (size.y - new_bh) * 0.5)
		_clamp_pan()
	view_changed.emit(zoom_level, zoom_enabled)
	queue_redraw()

func zoom_step(delta_z: float) -> void:
	_zoom_at_point(zoom_level + delta_z, size * 0.5)

func reset_view() -> void:
	zoom_level = 1.0
	pan_offset = Vector2.ZERO
	view_changed.emit(zoom_level, zoom_enabled)
	queue_redraw()

func _screen_to_cell(pos: Vector2) -> Vector2i:
	var lay: Dictionary = _get_layout()
	var org: Vector2 = lay["origin"]
	var csz: float = float(lay["cell"])
	var gx: int = int(floor((pos.x - org.x) / csz))
	var gy: int = int(floor((pos.y - org.y) / csz))
	var cell := Vector2i(gx, gy)
	if RecoilEngine.in_bounds(cell, cols, rows):
		return cell
	return Vector2i(-1, -1)

func _cell_center(cell: Vector2i, lay: Dictionary) -> Vector2:
	var org: Vector2 = lay["origin"]
	var csz: float = float(lay["cell"])
	return org + Vector2(float(cell.x) + 0.5, float(cell.y) + 0.5) * csz

func _update_hover_preview(cell: Vector2i) -> void:
	hover_cell = cell
	if editor_mode:
		hovered_preview = {}
		queue_redraw()
		return
	if is_pressing:
		if cell == pressed_cell and pressed_cell.x >= 0:
			hovered_preview = RecoilEngine.check_move(grid, pressed_cell, cols, rows)
		else:
			hovered_preview = {}
	else:
		hovered_preview = RecoilEngine.check_move(grid, hover_cell, cols, rows) if hover_cell.x >= 0 else {}
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if is_cleared or is_replaying:
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2 and zoom_enabled:
			_was_pinching = true
			is_pressing = false
			_is_panning = false
			pressed_cell = Vector2i(-1, -1)
			hovered_preview = {}
			var keys := _touches.keys()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			_pinch_dist = maxf(10.0, p0.distance_to(p1))
			_pinch_zoom = zoom_level
			queue_redraw()
			accept_event()
		elif _touches.is_empty():
			_was_pinching = false
		return

	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2 and zoom_enabled:
			var keys := _touches.keys()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			var cur_d: float = maxf(10.0, p0.distance_to(p1))
			var mid: Vector2 = (p0 + p1) * 0.5
			_zoom_at_point(_pinch_zoom * (cur_d / _pinch_dist), mid)
			accept_event()
		return

	if _touches.size() >= 2 or _was_pinching:
		return

	if event is InputEventMouseButton:
		if zoom_enabled and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at_point(zoom_level + 0.28, event.position)
			accept_event()
			return
		elif zoom_enabled and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at_point(zoom_level - 0.28, event.position)
			accept_event()
			return
		elif zoom_enabled and (event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE):
			_is_right_panning = event.pressed
			accept_event()
			return
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var tc: Vector2i = _screen_to_cell(event.position)
			if event.pressed:
				_press_start_pos = event.position
				_is_panning = false
				if tc.x >= 0:
					is_pressing = true
					pressed_cell = tc
					_update_hover_preview(tc)
					accept_event()
				elif zoom_enabled and zoom_level > 1.02:
					_is_panning = true
					accept_event()
			else:
				if _is_panning:
					_is_panning = false
					is_pressing = false
					pressed_cell = Vector2i(-1, -1)
					accept_event()
				elif is_pressing:
					is_pressing = false
					var launch_cell: Vector2i = pressed_cell
					pressed_cell = Vector2i(-1, -1)
					if tc == launch_cell and tc.x >= 0:
						if editor_mode:
							_apply_editor_tap(tc)
						else:
							_try_tap_cell(tc)
					else:
						_update_hover_preview(tc)
					accept_event()
	elif event is InputEventMouseMotion:
		if (_is_right_panning or _is_panning) and zoom_enabled:
			pan_offset += event.relative
			_clamp_pan()
			queue_redraw()
			accept_event()
			return
		if is_pressing and zoom_enabled and zoom_level > 1.02 and (event.position - _press_start_pos).length() > 12.0:
			_is_panning = true
			is_pressing = false
			pressed_cell = Vector2i(-1, -1)
			hovered_preview = {}
			pan_offset += event.relative
			_clamp_pan()
			queue_redraw()
			accept_event()
			return
		var hc: Vector2i = _screen_to_cell(event.position)
		if hc != hover_cell:
			_update_hover_preview(hc)

func _try_tap_cell(cell: Vector2i) -> void:
	if not grid.has(cell):
		return
	var lay: Dictionary = _get_layout()
	var t_info: Dictionary = grid[cell]
	var t_kind: String = str(t_info["type"])
	if t_kind != "arrow":
		dud_shakes[cell] = 0.28
		AudioFX.play_dud()
		Input.vibrate_handheld(16)
		var msg := "Steel Bumper (#) anchors rear kicks!"
		if t_kind == "glass":
			msg = "Kick an arrow into Glass (X) to shatter it!"
		elif t_kind == "ice":
			msg = "Reinforced Ice (2): crack once into Glass, then smash!"
		elif t_kind == "portal":
			msg = "Portal anchors kicks & warps recoiling arrows across!"
		elif t_kind == "bomb":
			msg = "Kick off Bomb (*) to trigger a 4-way blast!"
		elif t_kind == "gear":
			msg = "Kick off Gear (%s) to spin neighbors 90°!" % ("↻" if int(t_info.get("spin", 1)) >= 0 else "↺")
		popups.append({"pos": _cell_center(cell, lay) - Vector2(0, 14), "text": msg, "life": 1.15, "max_life": 1.15})
		queue_redraw()
		return

	var res: Dictionary = RecoilEngine.apply_move(grid, cell, cols, rows)
	if not bool(res["ok"]):
		streak = 0
		dud_shakes[cell] = 0.34
		AudioFX.play_dud()
		Input.vibrate_handheld(16)
		var info: Dictionary = res.get("info", {})
		var reason: String = str(res.get("reason", ""))
		var p_center := _cell_center(cell, lay)
		if reason == "no_traction":
			var bp: Vector2i = info.get("back_pos", Vector2i(-1, -1))
			if RecoilEngine.in_bounds(bp, cols, rows):
				flash_cells.append({"cell": bp, "life": 0.65, "is_warn": true})
			popups.append({"pos": p_center - Vector2(0, 18), "text": "NO TRACTION! (Empty tail)", "life": 1.05, "max_life": 1.05})
		elif reason == "blocked":
			var blk: Vector2i = info.get("blocker", Vector2i(-1, -1))
			if blk.x >= 0:
				flash_cells.append({"cell": blk, "life": 0.65, "is_warn": true})
			popups.append({"pos": p_center - Vector2(0, 18), "text": "BLOCKED AHEAD!", "life": 0.95, "max_life": 0.95})
		queue_redraw()
		return

	# VALID RECOIL LAUNCH!
	undo_stack.append({"grid": RecoilEngine.clone_grid(grid), "moves": moves_used})
	move_history.append(cell)
	grid = res["grid"]
	_recompute_board_cache()
	moves_used += 1
	streak += 1
	hint_cell = Vector2i(-1, -1)
	hint_used_in_run = false
	hover_cell = Vector2i(-1, -1)
	hovered_preview = {}

	var csz: float = float(lay["cell"])
	var info_d: Dictionary = res["info"]
	var is_pair: bool = bool(info_d.get("pair_launch", false))

	var is_crimson_burst: bool = is_pair or streak >= 3 or (not res.get("shattered", []).is_empty()) or (not res.get("detonated", []).is_empty())
	var launched: Array = res["launched"]
	for item in launched:
		var lp: Vector2i = item["pos"]
		var l_tile: Dictionary = item["tile"]
		var l_dir: Vector2i = l_tile["dir"]
		var start_p := _cell_center(lp, lay)
		flying_rockets.append({
			"pos": start_p,
			"vel": Vector2(l_dir.x, l_dir.y) * maxf(1380.0, csz * 22.5),
			"dir": l_dir,
			"sz": csz,
			"charges": 1,
			"life": 0.30,
			"max_life": 0.30,
			"is_pair": is_pair,
			"warn_tint": is_crimson_burst
		})
		shockwaves.append({
			"pos": start_p,
			"r": csz * 0.28,
			"max_r": csz * (1.58 if is_pair else 1.20),
			"life": 0.30,
			"max_life": 0.30,
			"thick": 3.6 if is_pair else 2.4,
			"double": is_pair,
			"warn_tint": is_crimson_burst
		})

	var flipped_list: Array = res.get("flipped", [])
	for fl in flipped_list:
		var fp: Vector2i = fl["pos"]
		flip_anims[fp] = 0.34
		var fpos := _cell_center(fp, lay)
		popups.append({"pos": fpos - Vector2(0, 16), "text": "FLIP 180°!", "life": 0.9, "max_life": 0.9})

	var moved_list: Array = res["moved"]
	for mv in moved_list:
		var from_c: Vector2i = mv["from"]
		var to_c: Vector2i = mv["to"]
		tile_offsets[to_c] = _cell_center(from_c, lay) - _cell_center(to_c, lay)
		AudioFX.play_recoil_clack()

	var detonated: Array = res.get("detonated", [])
	for bp in detonated:
		var bpos := _cell_center(bp, lay)
		shockwaves.append({
			"pos": bpos,
			"r": csz * 0.30,
			"max_r": csz * 2.55,
			"life": 0.44,
			"max_life": 0.44,
			"thick": 4.6,
			"double": true,
			"warn_tint": true
		})
		_spawn_shards(bpos, csz * 0.56, 20, true)
		AudioFX.play_bomb_blast()
		board_shake = maxf(board_shake, 1.0)
		board_punch = 1.0
		hitstop_timer = maxf(hitstop_timer, 0.042)
		Input.vibrate_handheld(65)
		popups.append({"pos": bpos - Vector2(0, 16), "text": "SHOCKWAVE!", "life": 1.0, "max_life": 1.0, "accent": true})

	var gears_spun: Array = res.get("gears_spun", [])
	for gs in gears_spun:
		var gp: Vector2i = gs["pos"]
		var spin_v: int = int(gs["spin"])
		gear_spins[gp] = {"t": 0.28, "spin": spin_v}
		AudioFX.play_gear_click()
		var gpos := _cell_center(gp, lay)
		popups.append({"pos": gpos - Vector2(0, 16), "text": ("↻ 90°" if spin_v >= 0 else "↺ 90°"), "life": 0.85, "max_life": 0.85})

	for rt in res.get("rotated", []):
		rotate_anims[rt["pos"]] = {"t": 0.22, "spin": int(rt["spin"])}

	var shattered: Array = res["shattered"]
	for gp in shattered:
		var gpos := _cell_center(gp, lay)
		_spawn_shards(gpos, csz * 0.46, 14, true)
		if detonated.is_empty():
			AudioFX.play_shatter()
		board_shake = maxf(board_shake, 0.85)
		if detonated.is_empty():
			Input.vibrate_handheld(42)
		popups.append({"pos": gpos - Vector2(0, 12), "text": "SHATTER!", "life": 0.95, "max_life": 0.95, "accent": true})

	var cracked: Array = res.get("cracked", [])
	for ip in cracked:
		crack_anims[ip] = 0.30
		var ipos := _cell_center(ip, lay)
		_spawn_shards(ipos, csz * 0.25, 7)
		if detonated.is_empty():
			AudioFX.play_ice_crack()
		board_shake = maxf(board_shake, 0.55)
		Input.vibrate_handheld(28)
		popups.append({"pos": ipos - Vector2(0, 14), "text": "CRACKED!", "life": 0.9, "max_life": 0.9})

	var teleported: Array = res.get("teleported", [])
	for tw in teleported:
		var vin: Vector2i = tw["via_in"]
		var vout: Vector2i = tw["via_out"]
		var p_in_c := _cell_center(vin, lay)
		var p_out_c := _cell_center(vout, lay)
		warp_beams.append({"p0": p_in_c, "p1": p_out_c, "life": 0.45, "max_life": 0.45})
		shockwaves.append({"pos": p_in_c, "r": csz * 0.16, "max_r": csz * 0.72, "life": 0.30, "max_life": 0.30, "thick": 2.6, "double": false})
		shockwaves.append({"pos": p_out_c, "r": csz * 0.16, "max_r": csz * 0.82, "life": 0.34, "max_life": 0.34, "thick": 3.0, "double": true})
		AudioFX.play_portal_warp()
		popups.append({"pos": p_out_c - Vector2(0, 18), "text": "WARP!", "life": 0.85, "max_life": 0.85})

	var tag: String = "▪"
	if not detonated.is_empty() or not teleported.is_empty() or not gears_spun.is_empty() or not flipped_list.is_empty() or is_pair or not cracked.is_empty() or not shattered.is_empty():
		tag = "◆"
	move_action_tags.append(tag)

	var origin_c := _cell_center(cell, lay)
	var status_msg := ""
	if is_pair:
		rex_joy_t = maxf(rex_joy_t, 0.45)
		AudioFX.play_pair_launch(streak - 1)
		board_shake = maxf(board_shake, 0.65)
		board_punch = maxf(board_punch, 0.72)
		hitstop_timer = maxf(hitstop_timer, 0.028)
		Input.vibrate_handheld(38)
		status_msg = "PAIR KICK! ★" if streak < 3 else "PAIR SHATTER x%d! ★" % streak
		popups.append({"pos": origin_c - Vector2(0, 20), "text": status_msg, "life": 1.0, "max_life": 1.0, "accent": true})
	elif not teleported.is_empty():
		AudioFX.play_launch(streak - 1)
		status_msg = "Quantum Warp!"
	elif not detonated.is_empty():
		AudioFX.play_launch(streak - 1)
		status_msg = "BOMB BLAST!"
	elif not gears_spun.is_empty():
		AudioFX.play_launch(streak - 1)
		board_shake = maxf(board_shake, 0.40)
		Input.vibrate_handheld(30)
		status_msg = "Gear Rotation!"
	elif not flipped_list.is_empty():
		AudioFX.play_pair_launch(streak - 1)
		board_shake = maxf(board_shake, 0.45)
		Input.vibrate_handheld(34)
		status_msg = "Twin Flip 180°!"
	else:
		AudioFX.play_launch(streak - 1)
		board_shake = maxf(board_shake, 0.35)
		Input.vibrate_handheld(22)
		if streak >= 3:
			status_msg = "COMBO x%d" % streak
			popups.append({"pos": origin_c - Vector2(0, 18), "text": status_msg, "life": 0.85, "max_life": 0.85, "accent": true})
		elif not moved_list.is_empty():
			status_msg = "Recoil Shove!"

	var left_cnt: int = RecoilEngine.count_arrows(grid)
	rex_is_deadlock = false
	move_committed.emit(moves_used, left_cnt, status_msg)

	if left_cnt == 0:
		is_cleared = true
		rex_joy_t = 1.15
		AudioFX.play_win()
		board_shake = 1.0
		board_punch = 1.0
		hitstop_timer = 0.045
		Input.vibrate_handheld(75)
		var board_mid: Vector2 = Vector2(lay["origin"]) + Vector2(float(lay["bw"]) * 0.5, float(lay["bh"]) * 0.5)
		_spawn_shards(board_mid, 48.0, 22, true)
		confetti_burst.emit(global_position + board_mid, float(lay["bw"]), float(lay["bh"]))
		shockwaves.append({
			"pos": board_mid,
			"r": 24.0,
			"max_r": float(lay["bw"]) * 0.78,
			"life": 0.55,
			"max_life": 0.55,
			"thick": 4.2,
			"double": true,
			"warn_tint": true
		})
		level_cleared.emit(moves_used, par_moves)
	elif RecoilEngine.get_valid_moves(grid, cols, rows).is_empty():
		rex_is_deadlock = true
		deadlock_reached.emit()

	queue_redraw()

func _spawn_shards(origin: Vector2, spread_r: float, count: int = 12, with_crimson: bool = false) -> void:
	for i in range(count):
		var a: float = randf() * TAU
		var spd: float = randf_range(130.0, 380.0)
		glass_shards.append({
			"pos": origin + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
			"vel": Vector2(cos(a) * spd, sin(a) * spd - 60.0),
			"rot": randf() * TAU,
			"vrot": randf_range(-11.0, 11.0),
			"sz": clampf(spread_r * randf_range(0.18, 0.38), 5.0, 15.0),
			"life": 0.65,
			"crimson": with_crimson and (i % 2 == 0)
		})

func _process(delta: float) -> void:
	if idle_fx_paused:
		return
	anim_t += delta
	rex_joy_t = maxf(0.0, rex_joy_t - delta)
	board_shake = maxf(0.0, board_shake - delta * 4.2)
	board_punch = maxf(0.0, board_punch - delta * 7.5)

	var was_spawning: bool = spawn_wave_t < 0.55
	if spawn_wave_t < 0.55:
		spawn_wave_t += delta
		var wave_step: int = int(spawn_wave_t / 0.055)
		if wave_step > _wave_step_played and wave_step <= 8:
			_wave_step_played = wave_step
			AudioFX.play_wave_tick(wave_step)

	if hint_timer > 0.0:
		hint_timer = maxf(0.0, hint_timer - delta)
		if hint_timer <= 0.0:
			hint_cell = Vector2i(-1, -1)

	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		queue_redraw()
		return

	if is_replaying and not is_cleared:
		_replay_timer -= delta
		if _replay_timer <= 0.0:
			if _replay_queue.is_empty():
				is_replaying = false
				input_locked = false
				replay_finished.emit()
			else:
				var next_mv: Vector2i = _replay_queue.pop_front()
				_replay_timer = 0.44
				_try_tap_cell(next_mv)
				if _replay_queue.is_empty() and not is_cleared:
					is_replaying = false
					input_locked = false
					replay_finished.emit()

	var need_draw: bool = (
		was_spawning
		or hint_cell.x >= 0
		or (show_tutorial_hand and moves_used == 0 and not is_cleared and not editor_mode)
		or is_pressing
		or not flying_rockets.is_empty()
		or not glass_shards.is_empty()
		or not shockwaves.is_empty()
		or not warp_beams.is_empty()
		or not popups.is_empty()
		or not flash_cells.is_empty()
		or not dud_shakes.is_empty()
		or not flip_anims.is_empty()
		or not gear_spins.is_empty()
		or not rotate_anims.is_empty()
		or not crack_anims.is_empty()
		or not tile_offsets.is_empty()
		or board_shake > 0.0
		or board_punch > 0.0
		or rex_joy_t > 0.0
		or _has_bomb
		or _has_portal
	)

	for c_key in tile_offsets.keys():
		var off: Vector2 = tile_offsets[c_key]
		off = off.lerp(Vector2.ZERO, clampf(delta * 18.0, 0.0, 1.0))
		if off.length() < 0.8:
			tile_offsets.erase(c_key)
		else:
			tile_offsets[c_key] = off

	for d_key in dud_shakes.keys():
		var rem: float = float(dud_shakes[d_key]) - delta
		if rem <= 0.0: dud_shakes.erase(d_key)
		else: dud_shakes[d_key] = rem

	for f_key in flip_anims.keys():
		var rem: float = float(flip_anims[f_key]) - delta
		if rem <= 0.0: flip_anims.erase(f_key)
		else: flip_anims[f_key] = rem

	for g_key in gear_spins.keys():
		var gd: Dictionary = gear_spins[g_key]
		gd["t"] = float(gd["t"]) - delta
		if float(gd["t"]) <= 0.0: gear_spins.erase(g_key)

	for r_key in rotate_anims.keys():
		var rd: Dictionary = rotate_anims[r_key]
		rd["t"] = float(rd["t"]) - delta
		if float(rd["t"]) <= 0.0: rotate_anims.erase(r_key)

	for c_key2 in crack_anims.keys():
		var cr: float = float(crack_anims[c_key2]) - delta
		if cr <= 0.0: crack_anims.erase(c_key2)
		else: crack_anims[c_key2] = cr

	for i in range(warp_beams.size() - 1, -1, -1):
		var wb: Dictionary = warp_beams[i]
		wb["life"] = float(wb["life"]) - delta
		if float(wb["life"]) <= 0.0: warp_beams.remove_at(i)

	for i in range(flying_rockets.size() - 1, -1, -1):
		var rk: Dictionary = flying_rockets[i]
		rk["life"] = float(rk["life"]) - delta
		rk["pos"] = Vector2(rk["pos"]) + Vector2(rk["vel"]) * delta
		if float(rk["life"]) <= 0.0: flying_rockets.remove_at(i)

	for i in range(shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = shockwaves[i]
		sw["life"] = float(sw["life"]) - delta
		if float(sw["life"]) <= 0.0: shockwaves.remove_at(i)

	for i in range(glass_shards.size() - 1, -1, -1):
		var sh: Dictionary = glass_shards[i]
		sh["life"] = float(sh["life"]) - delta
		sh["pos"] = Vector2(sh["pos"]) + Vector2(sh["vel"]) * delta
		sh["vel"] = Vector2(sh["vel"]) + Vector2(0.0, 580.0) * delta
		sh["rot"] = float(sh["rot"]) + float(sh["vrot"]) * delta
		if float(sh["life"]) <= 0.0: glass_shards.remove_at(i)

	for i in range(popups.size() - 1, -1, -1):
		var pp: Dictionary = popups[i]
		pp["life"] = float(pp["life"]) - delta
		pp["pos"] = Vector2(pp["pos"]) + Vector2(0.0, -34.0) * delta
		if float(pp["life"]) <= 0.0: popups.remove_at(i)

	for i in range(flash_cells.size() - 1, -1, -1):
		flash_cells[i]["life"] = float(flash_cells[i]["life"]) - delta
		if float(flash_cells[i]["life"]) <= 0.0: flash_cells.remove_at(i)

	if need_draw:
		queue_redraw()

func _draw_dashed_line(p0: Vector2, p1: Vector2, col: Color, width: float = 2.6, dash: float = 7.0, gap: float = 6.0) -> void:
	var diff: Vector2 = p1 - p0
	var dist: float = diff.length()
	if dist < 1.0:
		return
	var dir_v: Vector2 = diff / dist
	var cur: float = 0.0
	while cur < dist:
		var seg_end: float = minf(cur + dash, dist)
		draw_line(p0 + dir_v * cur, p0 + dir_v * seg_end, col, width, true)
		cur += dash + gap

func _draw_dashed_box(rect: Rect2, col: Color, width: float = 2.2) -> void:
	var p0 := rect.position
	var p1 := Vector2(rect.end.x, rect.position.y)
	var p2 := rect.end
	var p3 := Vector2(rect.position.x, rect.end.y)
	_draw_dashed_line(p0, p1, col, width, 6.0, 5.0)
	_draw_dashed_line(p1, p2, col, width, 6.0, 5.0)
	_draw_dashed_line(p2, p3, col, width, 6.0, 5.0)
	_draw_dashed_line(p3, p0, col, width, 6.0, 5.0)

func _draw() -> void:
	var lay: Dictionary = _get_layout()
	var shk := Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)) * board_shake
	var org: Vector2 = Vector2(lay["origin"]) + shk
	var csz: float = float(lay["cell"])
	var bw: float = float(lay["bw"])
	var bh: float = float(lay["bh"])

	if board_punch > 0.001:
		var mid := org + Vector2(bw * 0.5, bh * 0.5)
		var sc: float = 1.0 + board_punch * 0.024
		draw_set_transform_matrix(Transform2D().translated(mid) * Transform2D().scaled(Vector2(sc, sc)) * Transform2D().translated(-mid))

	var paper: Color = InkTheme.PAPER
	var paper_alt: Color = InkTheme.PAPER_ALT
	var ink: Color = InkTheme.INK
	var line_c: Color = InkTheme.INK_LINE
	var warn: Color = InkTheme.ACCENT_WARN

	# 1. Serene Architectural Frame & Quiet Dot-Matrix Grid (lets tiles breathe cleanly)
	InkTheme.draw_rounded_box(self, Rect2(org - Vector2(10, 10), Vector2(bw + 20, bh + 20)), 20.0, paper_alt, ink, 2.4, Vector2(3, 5))
	var dot_col := Color(line_c.r, line_c.g, line_c.b, 0.55)
	var slot_fill := Color(paper.r, paper.g, paper.b, 0.92)
	for y in range(rows):
		for x in range(cols):
			var cr := Rect2(org + Vector2(float(x), float(y)) * csz + Vector2(3, 3), Vector2(csz - 6, csz - 6))
			InkTheme.draw_rounded_box(self, cr, 10.0, slot_fill, Color(line_c.r, line_c.g, line_c.b, 0.34), 0.9)
			draw_circle(cr.get_center(), maxf(1.5, csz * 0.032), dot_col)

	# 1b. Quiet Companion REX perched on the upper-left ledge of the board frame
	_draw_rex_companion(org, csz, ink, warn, paper)

	# 2. Alert / Press-and-Hold Trajectory & Recoil Ghost Preview
	for fc in flash_cells:
		var fcell: Vector2i = fc["cell"]
		var fr := Rect2(org + Vector2(float(fcell.x), float(fcell.y)) * csz + Vector2(4, 4), Vector2(csz - 8, csz - 8))
		var alpha: float = clampf(float(fc["life"]) / 0.65, 0.0, 1.0)
		InkTheme.draw_rounded_box(self, fr, 10.0, Color(warn.r, warn.g, warn.b, alpha * 0.28), warn, 2.6)

	var preview_cell: Vector2i = pressed_cell if (is_pressing and hover_cell == pressed_cell) else (hover_cell if not is_pressing else Vector2i(-1, -1))
	if preview_cell.x >= 0 and not hovered_preview.is_empty():
		var h_ok: bool = bool(hovered_preview.get("ok", false))
		var col_hl: Color = ink if h_ok else warn
		var hr := Rect2(org + Vector2(float(preview_cell.x), float(preview_cell.y)) * csz + Vector2(2, 2), Vector2(csz - 4, csz - 4))
		InkTheme.draw_rounded_box(self, hr, 11.0, Color(col_hl.r, col_hl.g, col_hl.b, 0.08), col_hl, 2.8)

		if h_ok:
			var p_dir: Vector2i = hovered_preview["dir"]
			var p_center: Vector2 = org + Vector2(float(preview_cell.x) + 0.5, float(preview_cell.y) + 0.5) * csz
			var dv := Vector2(p_dir.x, p_dir.y)
			var edge_dist: float = (bw if abs(p_dir.x) > 0 else bh)
			var ray_end: Vector2 = p_center + dv * edge_dist
			ray_end.x = clampf(ray_end.x, org.x - 10.0, org.x + bw + 10.0)
			ray_end.y = clampf(ray_end.y, org.y - 10.0, org.y + bh + 10.0)
			_draw_dashed_line(p_center + dv * (csz * 0.36), ray_end, Color(ink.r, ink.g, ink.b, 0.62), 2.8, 7.0, 5.0)

			var bp: Vector2i = hovered_preview["back_pos"]
			var br := Rect2(org + Vector2(float(bp.x), float(bp.y)) * csz + Vector2(5, 5), Vector2(csz - 10, csz - 10))
			InkTheme.draw_rounded_box(self, br, 9.0, Color(ink.r, ink.g, ink.b, 0.12), ink, 2.0)

			if bool(hovered_preview.get("pair_launch", false)):
				var b_center: Vector2 = org + Vector2(float(bp.x) + 0.5, float(bp.y) + 0.5) * csz
				var b_end: Vector2 = b_center - dv * edge_dist
				b_end.x = clampf(b_end.x, org.x - 10.0, org.x + bw + 10.0)
				b_end.y = clampf(b_end.y, org.y - 10.0, org.y + bh + 10.0)
				_draw_dashed_line(b_center - dv * (csz * 0.36), b_end, Color(ink.r, ink.g, ink.b, 0.62), 2.8, 7.0, 5.0)

			if bool(hovered_preview.get("kicker_slides", false)):
				var kdest: Vector2i = hovered_preview["kicker_dest"]
				var kd_rect := Rect2(org + Vector2(float(kdest.x), float(kdest.y)) * csz + Vector2(csz * 0.14, csz * 0.14), Vector2(csz * 0.72, csz * 0.72))
				_draw_dashed_box(kd_rect, Color(ink.r, ink.g, ink.b, 0.65), 2.2)
				var b_center: Vector2 = org + Vector2(float(bp.x) + 0.5, float(bp.y) + 0.5) * csz
				var kd_center: Vector2 = org + Vector2(float(kdest.x) + 0.5, float(kdest.y) + 0.5) * csz
				_draw_dashed_line(b_center, kd_center, Color(ink.r, ink.g, ink.b, 0.55), 2.2, 4.0, 4.0)

			for gp in hovered_preview.get("glass_breaks", []):
				var gc: Vector2 = org + Vector2(float(gp.x) + 0.5, float(gp.y) + 0.5) * csz
				var xr: float = csz * 0.24
				draw_line(gc - Vector2(xr, xr), gc + Vector2(xr, xr), Color(warn.r, warn.g, warn.b, 0.8), 3.0)
				draw_line(gc + Vector2(xr, -xr), gc - Vector2(xr, -xr), Color(warn.r, warn.g, warn.b, 0.8), 3.0)

			for ip in hovered_preview.get("ice_cracks", []):
				var ic: Vector2 = org + Vector2(float(ip.x) + 0.5, float(ip.y) + 0.5) * csz
				draw_arc(ic, csz * 0.36, 0.0, TAU, 16, Color(warn.r, warn.g, warn.b, 0.78), 2.4, true)

			for pw in hovered_preview.get("portal_warps", []):
				var p_in_v: Vector2 = org + Vector2(float(pw["via_in"].x) + 0.5, float(pw["via_in"].y) + 0.5) * csz
				var p_out_v: Vector2 = org + Vector2(float(pw["via_out"].x) + 0.5, float(pw["via_out"].y) + 0.5) * csz
				_draw_dashed_line(p_in_v, p_out_v, Color(ink.r, ink.g, ink.b, 0.72), 2.6, 6.0, 5.0)
				var p_to_v: Vector2 = org + Vector2(float(pw["to"].x) + 0.5, float(pw["to"].y) + 0.5) * csz
				_draw_dashed_line(p_out_v, p_to_v, Color(ink.r, ink.g, ink.b, 0.58), 2.2, 4.0, 4.0)

			for btp in hovered_preview.get("bomb_triggers", []):
				var bc: Vector2 = org + Vector2(float(btp.x) + 0.5, float(btp.y) + 0.5) * csz
				var pr_pulse: float = 0.88 + 0.12 * sin(anim_t * 10.0)
				draw_arc(bc, csz * 0.55 * pr_pulse, 0.0, TAU, 28, Color(warn.r, warn.g, warn.b, 0.7), 2.4, true)
				for bd in RecoilEngine.ALL_DIRS:
					var np: Vector2i = Vector2i(btp) + bd
					if RecoilEngine.in_bounds(np, cols, rows):
						var nc: Vector2 = org + Vector2(float(np.x) + 0.5, float(np.y) + 0.5) * csz
						_draw_dashed_line(bc + Vector2(bd.x, bd.y) * (csz * 0.35), nc, Color(warn.r, warn.g, warn.b, 0.65), 2.2, 4.0, 4.0)

			for gtp in hovered_preview.get("gear_triggers", []):
				var g_tile: Dictionary = grid.get(gtp, {})
				var g_spin: int = int(g_tile.get("spin", 1))
				for bd in RecoilEngine.ALL_DIRS:
					var np: Vector2i = Vector2i(gtp) + bd
					if np != preview_cell and RecoilEngine.in_bounds(np, cols, rows) and grid.has(np) and str(grid[np]["type"]) == "arrow":
						var nc: Vector2 = org + Vector2(float(np.x) + 0.5, float(np.y) + 0.5) * csz
						var a0: float = -PI * 0.5
						var a1: float = a0 + (PI * 0.75 if g_spin >= 0 else -PI * 0.75)
						draw_arc(nc, csz * 0.44, a0, a1, 14, Color(ink.r, ink.g, ink.b, 0.75), 2.4, true)
		elif grid.has(preview_cell) and str(grid[preview_cell]["type"]) == "arrow":
			var p_reason: String = str(hovered_preview.get("reason", ""))
			if p_reason == "blocked":
				var blk: Vector2i = hovered_preview.get("blocker", Vector2i(-1, -1))
				if blk.x >= 0:
					var pc: Vector2 = org + Vector2(float(preview_cell.x) + 0.5, float(preview_cell.y) + 0.5) * csz
					var bc: Vector2 = org + Vector2(float(blk.x) + 0.5, float(blk.y) + 0.5) * csz
					_draw_dashed_line(pc, bc, Color(warn.r, warn.g, warn.b, 0.72), 2.6, 5.0, 5.0)
					var br_w := Rect2(org + Vector2(float(blk.x), float(blk.y)) * csz + Vector2(4, 4), Vector2(csz - 8, csz - 8))
					InkTheme.draw_rounded_box(self, br_w, 9.0, Color(warn.r, warn.g, warn.b, 0.16), warn, 2.2)
			elif p_reason == "no_traction":
				var bp_w: Vector2i = hovered_preview.get("back_pos", Vector2i(-1, -1))
				if RecoilEngine.in_bounds(bp_w, cols, rows):
					var br_w := Rect2(org + Vector2(float(bp_w.x), float(bp_w.y)) * csz + Vector2(6, 6), Vector2(csz - 12, csz - 12))
					_draw_dashed_box(br_w, Color(warn.r, warn.g, warn.b, 0.78), 2.4)

	# 3. Expanding Ink Shockwaves & Portal Warp Beams
	for wb in warp_beams:
		var wal: float = clampf(float(wb["life"]) / float(wb["max_life"]), 0.0, 1.0)
		_draw_dashed_line(Vector2(wb["p0"]), Vector2(wb["p1"]), Color(ink.r, ink.g, ink.b, wal * 0.9), 3.2, 8.0, 5.0)

	for sw in shockwaves:
		var prog: float = 1.0 - clampf(float(sw["life"]) / float(sw["max_life"]), 0.0, 1.0)
		var rad: float = lerpf(float(sw["r"]), float(sw["max_r"]), 1.0 - pow(1.0 - prog, 2.2))
		var al: float = (1.0 - prog) * 0.85
		var sw_col: Color = warn if bool(sw.get("warn_tint", false)) else ink
		draw_arc(Vector2(sw["pos"]), rad, 0.0, TAU, 36, Color(sw_col.r, sw_col.g, sw_col.b, al), float(sw["thick"]) * (1.0 - prog * 0.5), true)
		if bool(sw.get("double", false)) and prog > 0.12:
			var p2: float = (prog - 0.12) / 0.88
			var r2: float = lerpf(float(sw["r"]) * 0.6, float(sw["max_r"]) * 0.72, p2)
			draw_arc(Vector2(sw["pos"]), r2, 0.0, TAU, 28, Color(sw_col.r, sw_col.g, sw_col.b, al * 0.65), 2.0, true)

	# 4. Solver Hint Pulse
	if hint_cell.x >= 0 and grid.has(hint_cell):
		var pulse: float = (sin(anim_t * 7.0) + 1.0) * 0.5
		var h_rect := Rect2(org + Vector2(float(hint_cell.x), float(hint_cell.y)) * csz, Vector2(csz, csz)).grow(2.0 + pulse * 4.0)
		InkTheme.draw_rounded_box(self, h_rect, 13.0, Color(0, 0, 0, 0), ink, 3.2)

	# 5. Active Grid Tiles (Arrow Capsules, Twin-Shots, Steel Bumpers, Fragile Glass, Bomb Cores, Rotator Gears)
	for p in grid.keys():
		var cell: Vector2i = p
		var tile: Dictionary = grid[p]
		var center: Vector2 = org + Vector2(float(cell.x) + 0.5, float(cell.y) + 0.5) * csz
		if tile_offsets.has(cell):
			center += Vector2(tile_offsets[cell])
		if dud_shakes.has(cell):
			var dt: float = float(dud_shakes[cell])
			center.x += sin(dt * 48.0) * 6.0

		var pop_scale: float = 1.0
		if spawn_wave_t < 0.55:
			var delay: float = float(cell.x + cell.y) * 0.026
			var local_t: float = clampf((spawn_wave_t - delay) / 0.18, 0.0, 1.0)
			if local_t <= 0.001:
				continue
			pop_scale = sin(local_t * PI * 0.5) * (1.08 - 0.08 * local_t)
		if flip_anims.has(cell):
			var ft: float = float(flip_anims[cell]) / 0.34
			pop_scale *= (1.0 + sin(ft * PI) * 0.24)
		if is_pressing and cell == pressed_cell and hover_cell == pressed_cell:
			pop_scale *= 0.94

		var ttype: String = str(tile["type"])
		if ttype == "bumper":
			draw_tile_icon(self, "bumper", center, csz * 0.78 * pop_scale, anim_t)
		elif ttype == "glass":
			var crack_b: float = 1.0 + (float(crack_anims.get(cell, 0.0)) / 0.30) * 0.22
			draw_tile_icon(self, "glass", center, csz * 0.78 * pop_scale * crack_b, anim_t)
		elif ttype == "ice":
			draw_tile_icon(self, "ice", center, csz * 0.80 * pop_scale, anim_t)
		elif ttype == "portal":
			draw_tile_icon(self, "portal", center, csz * 0.80 * pop_scale, anim_t, RecoilEngine.DIR_RIGHT, 1, 1, true, 0.0, int(tile.get("pair", 0)))
		elif ttype == "bomb":
			draw_tile_icon(self, "bomb", center, csz * 0.80 * pop_scale, anim_t)
		elif ttype == "gear":
			var spin_v: int = int(tile.get("spin", 1))
			var extra_rot: float = 0.0
			if gear_spins.has(cell):
				var gs_d: Dictionary = gear_spins[cell]
				var gt: float = clampf(float(gs_d["t"]) / 0.28, 0.0, 1.0)
				extra_rot = -float(spin_v) * (PI * 0.5) * gt
			draw_tile_icon(self, "gear", center, csz * 0.80 * pop_scale, anim_t, RecoilEngine.DIR_RIGHT, 1, spin_v, true, extra_rot)
		elif ttype == "arrow":
			var d: Vector2i = tile["dir"]
			var charges: int = int(tile.get("charges", 1))
			var is_ready: bool = bool(_ready_cells.get(cell, false))
			var rot_off: float = 0.0
			if rotate_anims.has(cell):
				var rd: Dictionary = rotate_anims[cell]
				var rt_p: float = clampf(float(rd["t"]) / 0.22, 0.0, 1.0)
				rot_off = -float(int(rd["spin"])) * (PI * 0.5) * rt_p
			draw_tile_icon(self, "arrow", center, csz * 0.80 * pop_scale, anim_t, d, charges, 1, is_ready, rot_off)

	# 6. Flying Launched Arrow Trails + Comic Motion Afterimages
	for rk in flying_rockets:
		var rp: Vector2 = rk["pos"]
		var rdir: Vector2i = rk["dir"]
		var rsz: float = float(rk["sz"])
		var dv := Vector2(rdir.x, rdir.y)
		var tail: Vector2 = rp - dv * (rsz * 1.45)
		var trail_col: Color = warn if bool(rk.get("warn_tint", false)) else ink
		draw_line(tail, rp, Color(trail_col.r, trail_col.g, trail_col.b, 0.38), rsz * 0.24, true)
		for gi in [2, 1]:
			var gp: Vector2 = rp - dv * (rsz * 0.38 * float(gi))
			var ga: float = 0.24 if gi == 2 else 0.44
			var g_col := Color(trail_col.r, trail_col.g, trail_col.b, ga)
			var gr := Rect2(gp - Vector2(rsz * 0.34, rsz * 0.34), Vector2(rsz * 0.68, rsz * 0.68))
			InkTheme.draw_rounded_box(self, gr, rsz * 0.22, Color(0, 0, 0, 0), g_col, 2.2)
		draw_tile_icon(self, "arrow", rp, rsz * 0.78, anim_t, rdir, 1, 1, true, 0.0)

	# 7. Shattering Glass / Blast Shards
	for sh in glass_shards:
		var sp: Vector2 = sh["pos"]
		var sr: float = float(sh["sz"])
		var srot: float = float(sh["rot"])
		var spts := PackedVector2Array()
		for k in range(3):
			var a := srot + float(k) * (TAU / 3.0)
			spts.append(sp + Vector2(cos(a), sin(a)) * sr)
		draw_colored_polygon(spts, warn if bool(sh.get("crimson", false)) else ink)

	# 8. Animated Hand-Tap Tutorial on Stage 01
	if show_tutorial_hand and not editor_mode and not is_replaying and moves_used == 0 and not is_cleared and tutorial_cell.x >= 0 and spawn_wave_t >= 0.45:
		var tc: Vector2 = org + Vector2(float(tutorial_cell.x) + 0.5, float(tutorial_cell.y) + 0.5) * csz
		var tap_wave: float = fmod(anim_t * 1.5, 1.0)
		var ring_r: float = lerpf(csz * 0.24, csz * 0.56, tap_wave)
		draw_arc(tc, ring_r, 0.0, TAU, 28, Color(ink.r, ink.g, ink.b, (1.0 - tap_wave) * 0.75), 2.6, true)
		var bob: float = sin(anim_t * 5.0) * 4.0
		var ptr := tc + Vector2(csz * 0.14, csz * 0.18 + bob)
		InkTheme.draw_rounded_box(self, Rect2(ptr - Vector2(18, 2), Vector2(46, 22)), 9.0, paper, ink, 2.2, Vector2(1, 2))
		draw_string(InkTheme.display_font, ptr + Vector2(-11, 14), "TAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)

	# 9. Crisp Floating Combo / Feedback Labels
	for pp in popups:
		var alpha: float = clampf(float(pp["life"]) / float(pp["max_life"]), 0.0, 1.0)
		var txt: String = str(pp["text"])
		var tw: float = InkTheme.display_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var ppos: Vector2 = Vector2(pp["pos"]) - Vector2(tw * 0.5, 0.0)
		var fg_pp: Color = warn if bool(pp.get("accent", false)) else ink
		draw_string(InkTheme.display_font, ppos + Vector2(1, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(paper.r, paper.g, paper.b, alpha))
		draw_string(InkTheme.display_font, ppos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(fg_pp.r, fg_pp.g, fg_pp.b, alpha))

	if board_punch > 0.001:
		draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_tile_icon(
	c: CanvasItem, ttype: String, center: Vector2, sz: float, anim_time: float,
	dir: Vector2i = RecoilEngine.DIR_RIGHT, charges: int = 1, spin: int = 1,
	ready: bool = true, rot_offset: float = 0.0, extra_id: int = 0
) -> void:
	var ink: Color = InkTheme.INK
	var paper: Color = InkTheme.PAPER
	var paper_alt: Color = InkTheme.PAPER_ALT
	var muted: Color = InkTheme.INK_MUTED
	var half: float = sz * 0.5
	var rect := Rect2(center - Vector2(half, half), Vector2(sz, sz))

	if ttype == "arrow":
		var fill: Color = ink if ready else paper
		var fg: Color = paper if ready else ink
		InkTheme.draw_rounded_box(c, rect, sz * 0.30, fill, ink, 2.8, Vector2(2, 3))
		if charges >= 2:
			var inner_r := rect.grow(-maxf(4.5, sz * 0.085))
			InkTheme.draw_rounded_box(c, inner_r, sz * 0.22, Color(0, 0, 0, 0), fg, 1.8)
		var fwd := Vector2(dir.x, dir.y).rotated(rot_offset)
		var perp := Vector2(-fwd.y, fwd.x)
		var tip: Vector2 = center + fwd * (sz * 0.26)
		var tail_end: Vector2 = center - fwd * (sz * 0.23)
		var w_wing: float = sz * 0.21
		var neck: Vector2 = tip - fwd * (sz * 0.19)
		c.draw_line(tail_end, center + fwd * (sz * 0.08), fg, maxf(3.0, sz * 0.105), true)
		c.draw_polyline(PackedVector2Array([neck + perp * w_wing, tip, neck - perp * w_wing]), fg, maxf(3.2, sz * 0.105), true)
		if charges >= 2:
			var b_tip: Vector2 = tail_end - fwd * (sz * 0.03)
			var b_neck: Vector2 = b_tip + fwd * (sz * 0.11)
			var bw: float = sz * 0.13
			c.draw_polyline(PackedVector2Array([b_neck + perp * bw, b_tip, b_neck - perp * bw]), fg, maxf(2.2, sz * 0.065), true)
		else:
			c.draw_line(tail_end - perp * (sz * 0.12), tail_end + perp * (sz * 0.12), fg, maxf(2.2, sz * 0.06), true)
	elif ttype == "bumper":
		InkTheme.draw_rounded_box(c, rect, sz * 0.18, paper_alt, ink, 3.2, Vector2(2, 3))
		var inner := rect.grow(-sz * 0.16)
		InkTheme.draw_rounded_box(c, inner, sz * 0.10, ink, ink, 1.5)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				c.draw_circle(center + Vector2(sx, sy) * (sz * 0.26), maxf(1.8, sz * 0.05), paper)
	elif ttype == "glass":
		InkTheme.draw_rounded_box(c, rect, sz * 0.18, paper, muted, 2.4, Vector2(1, 2))
		c.draw_line(rect.position + Vector2(sz * 0.18, sz * 0.18), center + Vector2(sz * 0.06, -sz * 0.04), ink, 2.2)
		c.draw_line(center + Vector2(sz * 0.06, -sz * 0.04), rect.end - Vector2(sz * 0.20, sz * 0.16), ink, 2.2)
		c.draw_line(rect.position + Vector2(sz * 0.72, sz * 0.20), center - Vector2(sz * 0.12, -sz * 0.15), ink, 1.8)
	elif ttype == "ice":
		InkTheme.draw_rounded_box(c, rect, sz * 0.18, paper_alt, ink, 3.2, Vector2(2, 3))
		var inner_i := rect.grow(-sz * 0.12)
		InkTheme.draw_rounded_box(c, inner_i, sz * 0.10, paper, ink, 1.8)
		c.draw_line(inner_i.position + Vector2(sz * 0.06, sz * 0.22), inner_i.position + Vector2(sz * 0.22, sz * 0.06), ink, 1.6)
		c.draw_line(inner_i.end - Vector2(sz * 0.06, sz * 0.22), inner_i.end - Vector2(sz * 0.22, sz * 0.06), ink, 1.6)
		var fsz: int = maxi(12, int(sz * 0.38))
		var tw: float = InkTheme.display_font.get_string_size("2", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		c.draw_string(InkTheme.display_font, center + Vector2(-tw * 0.5, float(fsz) * 0.36), "2", HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ink)
	elif ttype == "portal":
		InkTheme.draw_rounded_box(c, rect, sz * 0.48, paper_alt, ink, 2.8, Vector2(2, 3))
		var rot_p: float = anim_time * (1.8 if extra_id == 0 else -1.8)
		var r1: float = sz * 0.34
		var r2: float = sz * 0.23
		c.draw_arc(center, r1, rot_p, rot_p + PI * 0.75, 16, ink, maxf(2.2, sz * 0.06), true)
		c.draw_arc(center, r1, rot_p + PI, rot_p + PI * 1.75, 16, ink, maxf(2.2, sz * 0.06), true)
		if extra_id >= 1:
			c.draw_arc(center, r2, -rot_p, -rot_p + TAU, 16, ink, maxf(1.6, sz * 0.04), true)
		var p_lbl: String = "A" if extra_id == 0 else "B"
		var p_fsz: int = maxi(11, int(sz * 0.30))
		var p_tw: float = InkTheme.display_font.get_string_size(p_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, p_fsz).x
		c.draw_string(InkTheme.display_font, center + Vector2(-p_tw * 0.5, float(p_fsz) * 0.35), p_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, p_fsz, ink)
	elif ttype == "bomb":
		InkTheme.draw_rounded_box(c, rect, sz * 0.26, paper_alt, ink, 2.8, Vector2(2, 3))
		var pulse: float = 1.0 + sin(anim_time * 6.0) * 0.06
		var outer_r: float = sz * 0.36 * pulse
		var inner_r: float = sz * 0.18 * pulse
		var spin_a: float = anim_time * 0.85
		var pts := PackedVector2Array()
		for i in range(16):
			var ang: float = spin_a + float(i) * (TAU / 16.0)
			var rr: float = outer_r if (i % 2 == 0) else inner_r
			pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
		c.draw_colored_polygon(pts, ink)
		c.draw_circle(center, sz * 0.145, paper)
		c.draw_circle(center, sz * 0.072 * pulse, ink)
	elif ttype == "gear":
		InkTheme.draw_rounded_box(c, rect, sz * 0.26, paper_alt, ink, 2.8, Vector2(2, 3))
		var teeth: int = 8
		var r_out: float = sz * 0.35
		var r_in: float = sz * 0.25
		var base_rot: float = rot_offset
		var g_pts := PackedVector2Array()
		for i in range(teeth * 2):
			var a0: float = base_rot + float(i) * (TAU / float(teeth * 2))
			var rr: float = r_out if (i % 2 == 0) else r_in
			g_pts.append(center + Vector2(cos(a0), sin(a0)) * rr)
		c.draw_colored_polygon(g_pts, ink)
		c.draw_circle(center, sz * 0.19, paper)
		var arc_r: float = sz * 0.125
		if spin >= 0:
			c.draw_arc(center, arc_r, -PI * 0.75, PI * 0.55, 16, ink, maxf(2.0, sz * 0.055), true)
			var tip_p := center + Vector2(cos(PI * 0.55), sin(PI * 0.55)) * arc_r
			c.draw_polyline(PackedVector2Array([tip_p + Vector2(-sz * 0.06, -sz * 0.06), tip_p, tip_p + Vector2(sz * 0.06, -sz * 0.04)]), ink, maxf(2.0, sz * 0.05), true)
		else:
			c.draw_arc(center, arc_r, -PI * 0.25, PI * 1.05, 16, ink, maxf(2.0, sz * 0.055), true)
			var tip_p := center + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * arc_r
			c.draw_polyline(PackedVector2Array([tip_p + Vector2(-sz * 0.06, -sz * 0.04), tip_p, tip_p + Vector2(sz * 0.04, sz * 0.07)]), ink, maxf(2.0, sz * 0.05), true)
		c.draw_circle(center, maxf(2.0, sz * 0.045), ink)

func _draw_rex_companion(org: Vector2, csz: float, ink: Color, warn: Color, paper: Color) -> void:
	if cols > 9 or org.y < 26.0:
		return
	# Perched softly above the top-left of the frame, scaled subtly so it never blocks grid slots
	var hop: float = absf(sin(rex_joy_t * 14.0)) * 9.0 if rex_joy_t > 0.0 else 0.0
	var bob: float = sin(anim_t * 2.4) * 1.4
	var base := org + Vector2(18.0, -10.0 - hop + bob * 0.4)
	var lean: float = 2.5 if is_pressing else 0.0
	var head_c := base + Vector2(lean, -16.0 + bob * 0.3)

	# Shadow dot on frame rim
	draw_circle(Vector2(base.x, org.y - 10.0), maxf(3.0, 5.0 - hop * 0.2), Color(ink.r, ink.g, ink.b, 0.18))
	# Crisp round head & torso
	draw_circle(head_c, 4.4, ink)
	var eye_p := head_c + Vector2(2.0, -0.5)
	draw_circle(eye_p, 1.1, paper)
	# Fluttering tiny crimson scarf ribbon
	var scarf_wave := sin(anim_t * 4.5 + hop) * 2.2
	draw_polyline(PackedVector2Array([
		head_c + Vector2(-1.0, 4.2),
		head_c + Vector2(-8.0, 5.2 + scarf_wave),
		head_c + Vector2(-13.0, 6.5 - scarf_wave * 0.6)
	]), warn, 2.2, true)
	# Body & legs resting on ledge
	var hip := base + Vector2(0.0, -5.0)
	draw_line(head_c + Vector2(0.0, 4.0), hip, ink, 2.3, true)
	draw_line(hip, base + Vector2(-3.2, 0.5), ink, 2.1, true)
	draw_line(hip, base + Vector2(3.2, 0.5), ink, 2.1, true)
	# Expressive arms (joy cheer, deadlock head-scratch, or calm resting pose)
	var sh := head_c + Vector2(0.0, 6.0)
	if is_cleared or rex_joy_t > 0.0:
		draw_line(sh, sh + Vector2(-5.5, -6.5), ink, 2.0, true)
		draw_line(sh, sh + Vector2(5.5, -6.5), ink, 2.0, true)
	elif rex_is_deadlock:
		draw_line(sh, head_c + Vector2(-4.5, -1.5), ink, 2.0, true)
		draw_line(sh, sh + Vector2(4.0, 3.0), ink, 2.0, true)
	else:
		draw_line(sh, sh + Vector2(-4.0, 3.5), ink, 2.0, true)
		draw_line(sh, sh + Vector2(4.5, 2.5 + (lean * 0.5)), ink, 2.0, true)
