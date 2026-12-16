extends Node

## InkTheme: Crisp Monochrome & Unlockable Paper Palettes for RECOIL.
## Shared helper styling & geometry utilities.

signal theme_changed(is_dark: bool)

const THEMES: Array[Dictionary] = [
	{"id": "paper", "name": "Ink Paper", "stars": 0, "dark": false, "paper": "F9F9F6", "alt": "EBEBE4", "ink": "111111", "soft": "2A2A2D", "muted": "6D6D72", "line": "D0D0C8", "warn": "D63838"},
	{"id": "chalk", "name": "Chalk Slate", "stars": 0, "dark": true, "paper": "111214", "alt": "1B1C20", "ink": "F5F5F0", "soft": "DDDDD5", "muted": "8E8E94", "line": "32343A", "warn": "FF5C5C"},
	{"id": "blueprint", "name": "Blueprint", "stars": 15, "dark": true, "paper": "0E1B2E", "alt": "162945", "ink": "E8F6FF", "soft": "B9E2FF", "muted": "7AA4C9", "line": "274770", "warn": "FF6B6B"},
	{"id": "kraft", "name": "Warm Kraft", "stars": 35, "dark": false, "paper": "F2E4CE", "alt": "E3D0B3", "ink": "2B1D12", "soft": "4A3423", "muted": "7F644D", "line": "C9B191", "warn": "C43C2B"},
	{"id": "newsprint", "name": "Newsprint", "stars": 60, "dark": false, "paper": "E6E8E3", "alt": "D4D7D0", "ink": "17191C", "soft": "2E3238", "muted": "646A73", "line": "B8BDB4", "warn": "C83232"},
	{"id": "matrix", "name": "Phosphor CRT", "stars": 90, "dark": true, "paper": "07110B", "alt": "0E2015", "ink": "7CFFA0", "soft": "5CE080", "muted": "389652", "line": "1B3F28", "warn": "FF5E5E"},
	{"id": "oled", "name": "OLED Pure", "stars": 120, "dark": true, "paper": "000000", "alt": "101012", "ink": "FFFFFF", "soft": "DCDCE0", "muted": "82828A", "line": "26262B", "warn": "FF5252"},
	{"id": "sakura", "name": "Sakura Ink", "stars": 0, "pack": "collector", "dark": false, "paper": "FAF2F4", "alt": "EEDCE1", "ink": "2B1018", "soft": "542634", "muted": "8D626E", "line": "D9BCC4", "warn": "D93848"},
	{"id": "gold_obsidian", "name": "Gold Obsidian", "stars": 0, "pack": "collector", "dark": true, "paper": "0D0B08", "alt": "1B1710", "ink": "F2D27A", "soft": "D9B658", "muted": "8E7840", "line": "362E1D", "warn": "FF6454"},
	{"id": "graph_blueprint", "name": "Graph Blueprint", "stars": 0, "pack": "collector", "dark": false, "paper": "EFF6F3", "alt": "DCEAE3", "ink": "0F2B23", "soft": "214A3E", "muted": "5C8075", "line": "B5CEC4", "warn": "CC3B3B"}
]

var is_dark: bool = false
var current_theme_id: String = "paper"

var PAPER: Color = Color("F9F9F6")
var PAPER_ALT: Color = Color("EFEFE9")
var INK: Color = Color("111111")
var INK_SOFT: Color = Color("2A2A2D")
var INK_MUTED: Color = Color("6D6D72")
var INK_LINE: Color = Color("CCCCCC")
var ACCENT_WARN: Color = Color("D63838")

var display_font: Font
var body_font: Font
var hand_font: Font

var _box_cache: Dictionary = {} # key -> {"box": StyleBoxFlat, "role": String}
var app_theme: Theme

func _ready() -> void:
	display_font = load("res://assets/fonts/LondrinaSolid-Black.ttf")
	body_font = load("res://assets/fonts/LondrinaSolid-Regular.ttf")
	hand_font = load("res://assets/fonts/Caveat-Variable.ttf")
	app_theme = Theme.new()
	_sync_palette()

func toggle_dark_mode() -> void:
	set_theme_id("chalk" if not is_dark else "paper")

func set_dark_mode(dark: bool) -> void:
	if dark and current_theme_id == "paper":
		set_theme_id("chalk")
	elif not dark and current_theme_id == "chalk":
		set_theme_id("paper")
	else:
		is_dark = dark
		_sync_palette()
		theme_changed.emit(is_dark)

func set_theme_id(tid: String) -> void:
	var found: Dictionary = THEMES[0]
	for t in THEMES:
		if str(t["id"]) == tid:
			found = t
			break
	current_theme_id = str(found["id"])
	is_dark = bool(found["dark"])
	_sync_palette()
	theme_changed.emit(is_dark)

func _sync_palette() -> void:
	var found: Dictionary = THEMES[1] if is_dark else THEMES[0]
	for t in THEMES:
		if str(t["id"]) == current_theme_id:
			found = t
			break
	PAPER = Color(str(found["paper"]))
	PAPER_ALT = Color(str(found["alt"]))
	INK = Color(str(found["ink"]))
	INK_SOFT = Color(str(found["soft"]))
	INK_MUTED = Color(str(found["muted"]))
	INK_LINE = Color(str(found["line"]))
	ACCENT_WARN = Color(str(found["warn"]))
	is_dark = bool(found["dark"])
	if DisplayServer.get_name() != "headless":
		RenderingServer.set_default_clear_color(PAPER)
	_refresh_cached_boxes()

func get_gold_accent() -> Color:
	return Color("F2D27A") if is_dark else Color("8E5700")

func get_podium_accent(rank_n: int) -> Color:
	if rank_n == 1:
		return Color("F2D27A") if is_dark else Color("9E6700")
	elif rank_n == 2:
		return Color("C5D0D8") if is_dark else Color("58646E")
	return Color("E08B5B") if is_dark else Color("9C471E")

func _role_color(role: String) -> Color:
	match role:
		"paper": return PAPER
		"paper_alt": return PAPER_ALT
		"ink": return INK
		"ink_soft": return INK_SOFT
		"ink_muted": return INK_MUTED
		"ink_line": return INK_LINE
		"warn": return ACCENT_WARN
		_: return PAPER

func _refresh_cached_boxes() -> void:
	for entry in _box_cache.values():
		var sb: StyleBoxFlat = entry["box"]
		var role: String = str(entry["role"])
		sb.set_block_signals(true)
		sb.bg_color = _role_color(role)
		sb.border_color = INK
		if sb.shadow_size > 0:
			sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.16)
		sb.set_block_signals(false)
	if app_theme != null:
		app_theme.set_block_signals(true)
		app_theme.set_color("font_color", "Label", INK)
		app_theme.set_color("font_color", "Button", INK)
		app_theme.set_color("font_hover_color", "Button", INK)
		app_theme.set_color("font_pressed_color", "Button", INK)
		app_theme.set_color("font_focus_color", "Button", INK)
		app_theme.set_color("font_disabled_color", "Button", INK_MUTED)
		app_theme.set_stylebox("normal", "Button", get_role_box("paper", 2.5, 12.0, 8.0, 2.0))
		app_theme.set_stylebox("hover", "Button", get_role_box("paper_alt", 2.5, 12.0, 8.0, 2.0))
		app_theme.set_stylebox("pressed", "Button", get_role_box("ink_line", 2.5, 12.0, 8.0, 0.0))
		app_theme.set_stylebox("disabled", "Button", get_role_box("paper_alt", 1.5, 12.0, 8.0, 0.0))
		app_theme.set_color("font_color", "LineEdit", INK)
		app_theme.set_color("font_placeholder_color", "LineEdit", INK_MUTED)
		app_theme.set_color("caret_color", "LineEdit", INK)
		app_theme.set_color("font_selected_color", "LineEdit", PAPER)
		app_theme.set_color("selection_color", "LineEdit", Color(INK.r, INK.g, INK.b, 0.80))
		app_theme.set_stylebox("normal", "LineEdit", get_role_box("paper_alt", 1.5, 8.0, 7.0, 0.0))
		app_theme.set_stylebox("focus", "LineEdit", get_role_box("paper", 2.2, 8.0, 7.0, 0.0))
		app_theme.set_block_signals(false)
		app_theme.emit_changed()

func get_role_box(role: String, border_w: float = 2.5, radius: float = 14.0, pad: float = 10.0, shadow_sz: float = 3.0) -> StyleBoxFlat:
	var key := "%s|%.1f|%.1f|%.1f|%.1f" % [role, border_w, radius, pad, shadow_sz]
	if _box_cache.has(key):
		return _box_cache[key]["box"]
	var sb := make_ink_box(_role_color(role), border_w, radius, pad, shadow_sz)
	_box_cache[key] = {"box": sb, "role": role}
	return sb

func make_ink_box(bg: Color, border_w: float = 2.5, radius: float = 14.0, pad: float = 10.0, shadow_sz: float = 3.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = INK
	sb.set_border_width_all(int(border_w))
	sb.set_corner_radius_all(int(radius))
	sb.set_content_margin_all(pad)
	if shadow_sz > 0.0:
		sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.16)
		sb.shadow_size = int(shadow_sz)
		sb.shadow_offset = Vector2(2, 3)
	return sb

func apply_ink_button(btn: Button, radius: float = 12.0) -> void:
	if btn == null: return
	btn.add_theme_color_override("font_color", PAPER)
	btn.add_theme_color_override("font_hover_color", PAPER)
	btn.add_theme_color_override("font_pressed_color", PAPER)
	btn.add_theme_color_override("font_focus_color", PAPER)
	btn.add_theme_color_override("font_disabled_color", INK_MUTED)
	var key := "ink|%.1f" % radius
	if str(btn.get_meta("_ink_sb", "")) != key:
		btn.set_meta("_ink_sb", key)
		btn.add_theme_stylebox_override("normal", get_role_box("ink", 2.5, radius, 8.0, 2.0))
		btn.add_theme_stylebox_override("hover", get_role_box("ink_soft", 2.5, radius, 8.0, 2.0))
		btn.add_theme_stylebox_override("pressed", get_role_box("ink_muted", 2.5, radius, 8.0, 0.0))
		btn.add_theme_stylebox_override("disabled", get_role_box("paper_alt", 2.0, radius, 8.0, 0.0))

func apply_paper_button(btn: Button, radius: float = 12.0) -> void:
	if btn == null: return
	var key := "paper|%.1f" % radius
	if str(btn.get_meta("_ink_sb", "")) != key:
		var prev := str(btn.get_meta("_ink_sb", ""))
		btn.set_meta("_ink_sb", key)
		if prev.begins_with("ink") or prev.begins_with("warn"):
			btn.remove_theme_color_override("font_color")
			btn.remove_theme_color_override("font_hover_color")
			btn.remove_theme_color_override("font_pressed_color")
			btn.remove_theme_color_override("font_focus_color")
			btn.remove_theme_color_override("font_disabled_color")
		if absf(radius - 12.0) > 0.05:
			btn.add_theme_stylebox_override("normal", get_role_box("paper", 2.5, radius, 8.0, 2.0))
			btn.add_theme_stylebox_override("hover", get_role_box("paper_alt", 2.5, radius, 8.0, 2.0))
			btn.add_theme_stylebox_override("pressed", get_role_box("ink_line", 2.5, radius, 8.0, 0.0))
			btn.add_theme_stylebox_override("disabled", get_role_box("paper_alt", 1.5, radius, 8.0, 0.0))
		elif prev.begins_with("ink") or prev.begins_with("warn"):
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_stylebox_override("pressed")
			btn.remove_theme_stylebox_override("disabled")

func apply_warn_button(btn: Button, radius: float = 12.0, active: bool = false) -> void:
	if btn == null: return
	btn.add_theme_color_override("font_color", PAPER)
	btn.add_theme_color_override("font_hover_color", PAPER)
	btn.add_theme_color_override("font_pressed_color", PAPER)
	btn.add_theme_color_override("font_focus_color", PAPER)
	btn.add_theme_color_override("font_disabled_color", INK_MUTED)
	var bw: float = 3.5 if active else 2.5
	var key := "warn|%.1f|%.1f" % [radius, bw]
	if str(btn.get_meta("_ink_sb", "")) != key:
		btn.set_meta("_ink_sb", key)
		btn.add_theme_stylebox_override("normal", get_role_box("warn", bw, radius, 8.0, 2.0))
		btn.add_theme_stylebox_override("hover", get_role_box("warn", bw, radius, 8.0, 2.0))
		btn.add_theme_stylebox_override("pressed", get_role_box("ink_muted", bw, radius, 8.0, 0.0))
		btn.add_theme_stylebox_override("disabled", get_role_box("paper_alt", 1.5, radius, 8.0, 0.0))

func style_line_edit(le: LineEdit) -> void:
	if le == null: return
	le.caret_blink = true
	le.caret_blink_interval = 0.5
	le.selecting_enabled = true
	le.context_menu_enabled = true
	le.add_theme_color_override("font_color", INK)
	le.add_theme_color_override("font_placeholder_color", INK_MUTED)
	le.add_theme_color_override("caret_color", INK)
	le.add_theme_color_override("font_selected_color", PAPER)
	le.add_theme_color_override("selection_color", Color(INK.r, INK.g, INK.b, 0.80))

func style_popup_menu(menu: PopupMenu) -> void:
	if menu == null: return
	menu.add_theme_color_override("font_color", INK)
	menu.add_theme_color_override("font_hover_color", PAPER)
	menu.add_theme_color_override("font_disabled_color", INK_MUTED)
	menu.add_theme_color_override("font_accelerator_color", INK_MUTED)
	menu.add_theme_stylebox_override("panel", get_role_box("paper", 2.0, 8.0, 6.0, 2.0))
	menu.add_theme_stylebox_override("hover", get_role_box("ink", 0.0, 6.0, 4.0, 0.0))

static func draw_rounded_box(c: CanvasItem, rect: Rect2, r: float, fill: Color, border: Color, bw: float = 2.4, shadow_off: Vector2 = Vector2.ZERO) -> void:
	var pts := PackedVector2Array()
	var cr: float = minf(r, minf(rect.size.x, rect.size.y) * 0.48)
	var corners: Array[Vector2] = [
		Vector2(rect.position.x + cr, rect.position.y + cr),
		Vector2(rect.end.x - cr, rect.position.y + cr),
		Vector2(rect.end.x - cr, rect.end.y - cr),
		Vector2(rect.position.x + cr, rect.end.y - cr)
	]
	var angles: Array[float] = [PI, -PI * 0.5, 0.0, PI * 0.5]
	for ci in range(4):
		var a0: float = angles[ci]
		for step in range(5):
			var a: float = a0 + (float(step) / 4.0) * (PI * 0.5)
			pts.append(corners[ci] + Vector2(cos(a) * cr, sin(a) * cr))
	if shadow_off != Vector2.ZERO:
		var spts := PackedVector2Array()
		for p in pts: spts.append(p + shadow_off)
		c.draw_colored_polygon(spts, Color(border.r, border.g, border.b, 0.16))
	if fill.a > 0.01:
		c.draw_colored_polygon(pts, fill)
	if bw > 0.1:
		var closed := pts.duplicate()
		closed.append(pts[0])
		c.draw_polyline(closed, border, bw, true)
