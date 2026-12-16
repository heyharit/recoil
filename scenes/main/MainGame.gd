extends Control

## RECOIL — Main Controller (`540x900` Portrait-Friendly Tactile Puzzle Stage)
## Manages 55 Campaign Stages across 6 Chapters, Hard & EXTREME Daily Challenges,
## Shareable Deterministic Seeds, 2-4 Player Online/LAN Seed Races, Endless Par Streaks,
## Unlockable Themes, Tile Legend & Top-Layer Confetti.

const RecoilBoardScript := preload("res://scenes/main/RecoilBoard.gd")
const KineticScrollScript := preload("res://scripts/ui/KineticScroll.gd")
const PaperShader := preload("res://assets/shaders/monochrome_paper.gdshader")

const CHAPTER_RANGES: Array[Dictionary] = [
	{"name": "I. First Impulse", "start": 0, "end": 7},
	{"name": "II. Stillness", "start": 8, "end": 15},
	{"name": "III. Fragile Light", "start": 16, "end": 23},
	{"name": "IV. Second Wind", "start": 24, "end": 33},
	{"name": "V. Chain Reaction", "start": 34, "end": 44},
	{"name": "VI. Clockwork", "start": 45, "end": 54},
	{"name": "VII. Deep Frost", "start": 55, "end": 64},
	{"name": "VIII. Folded Space", "start": 65, "end": 74}
]

enum PlayMode { CAMPAIGN, DAILY, ENDLESS, MEGA, SEED, VERSUS, WEEKLY }

var play_mode: int = PlayMode.CAMPAIGN
var current_level_idx: int = 0
var endless_streak: int = 0
var mega_idx: int = 0
var weekly_idx: int = 0
var weekly_key: String = ""
var daily_date_key: String = ""
var current_seed_code: String = ""
var current_level_data: Dictionary = {}
var is_deadlocked: bool = false

var _run_start_ms: int = 0
var _run_elapsed_ms: int = 0
var _timer_running: bool = false
var _last_timer_label_ms: int = -1

var root_bg: ColorRect
var main_vb: VBoxContainer
var title_lbl: Label
var menu_btn: Button
var settings_btn: Button
var _settings_icon_ctrl: Control
var menu_settings_btn: Button
var pro_btn: Button
var vs_btn: Button
var levels_btn: Button
var rules_btn: Button
var theme_btn: Button
var music_btn: Button
var sfx_btn: Button
var zen_mode_btn: Button
var zen_mode: bool = false

var camp_btn: Button
var daily_btn: Button
var weekly_btn: Button
var endless_btn: Button
var mega_btn: Button
var seed_btn: Button

var level_name_lbl: Label
var extreme_badge: PanelContainer
var extreme_badge_lbl: Label
var par_badge_lbl: Label
var timer_lbl: Label
var copy_seed_btn: Button
var stats_h: HBoxContainer
var stats_lbl: Label
var tip_banner: PanelContainer
var tip_lbl: Label
var _chapter_whisper_lbl: Label
var _chapter_whisper_t: float = 0.0
var _last_whisper_ch: String = ""
var vs_bar: PanelContainer
var vs_bar_lbl: Label
var board: Control

var zoom_hud: HBoxContainer
var zoom_out_btn: Button
var zoom_fit_btn: Button
var zoom_in_btn: Button

var dock: HBoxContainer
var undo_btn: Button
var restart_btn: Button
var hint_btn: Button

var creator_dock: VBoxContainer
var creator_tool_btns: Array[Button] = []
var creator_size_btn: Button
var creator_verify_btn: Button
var creator_copy_btn: Button
var creator_clear_btn: Button
var creator_exit_btn: Button
var _creator_size: int = 5
var _creator_tool_idx: int = 0

var deadlock_bar: PanelContainer
var deadlock_lbl: Label

# Overlays
var dim_rect: ColorRect
var confetti_layer: Control
var confetti_items: Array[Dictionary] = []

var win_card: PanelContainer
var win_title_lbl: Label
var win_stars_lbl: Label
var win_detail_lbl: Label
var win_share_btn: Button
var win_watch_btn: Button
var win_next_btn: Button
var win_replay_btn: Button

var weekly_card: PanelContainer
var weekly_hdr_lbl: Label
var weekly_list_vb: VBoxContainer
var weekly_close_btn: Button

var shop_card: PanelContainer
var shop_status_lbl: Label
var shop_pro_btn: Button
var shop_pack_btn: Button
var shop_restore_btn: Button
var shop_close_btn: Button
var riq_tab_btns: Array[Button] = []
var riq_tab_views: Array[Control] = []
var riq_tab_idx: int = 0
var riq_card_canvas: Control
var riq_name_input: LineEdit
var riq_name_btn: Button
var riq_share_btn: Button
var riq_copy_code_btn: Button
var riq_next_banner: PanelContainer
var riq_next_lbl: Label
var riq_next_play_btn: Button
var riq_rivals_vb: VBoxContainer
var riq_import_input: LineEdit
var riq_import_btn: Button
var riq_sync_btn: Button
var cloud_google_btn: Button
var cloud_toggle_btn: Button
var cloud_box: VBoxContainer
var cloud_status_lbl: Label
var cloud_email_input: LineEdit
var cloud_send_btn: Button
var cloud_code_input: LineEdit
var cloud_verify_btn: Button
var _cached_riq_summary: Dictionary = {}
var _cached_rivals_data: Dictionary = {}
var _stage_riq_profile: Dictionary = {}

var prompt_card: PanelContainer
var prompt_title_lbl: Label
var prompt_desc_lbl: Label
var prompt_ok_btn: Button
var prompt_pro_btn: Button
var prompt_cancel_btn: Button
var _prompt_ok_cb: Callable = Callable()

var ad_card: PanelContainer
var ad_title_lbl: Label
var ad_desc_lbl: Label
var ad_claim_btn: Button
var _ad_cb: Callable = Callable()
var _ad_kind: String = ""
var _ad_placement: String = ""
var _ad_wait_t: float = 0.0

var select_card: PanelContainer
var menu_card: PanelContainer
var menu_close_btn: Button
var settings_card: PanelContainer
var settings_close_btn: Button
var _settings_scroll: ScrollContainer
var _settings_about_box: PanelContainer
var _social_yt_btn: Button
var _social_web_btn: Button
var _social_play_btn: Button
var _social_mail_btn: Button
var select_vb: VBoxContainer
var select_stars_lbl: Label
var select_close_btn: Button
var _select_scroll: ScrollContainer
var _select_continue_btn: Button
var _select_tab_btns: Array[Button] = []
var _select_ch_idx: int = 0
var _select_ch_title_lbl: Label
var _select_ch_sub_lbl: Label
var _select_ch_stars_lbl: Label
var _select_ch_fill: ColorRect
var _select_cards_grid: GridContainer
var _select_built: bool = false
var _select_btns: Array[Button] = []

var rules_card: PanelContainer
var rules_close_btn: Button
var _rules_prog_lbl: Label
var _rules_lesson_title_lbl: Label
var _rules_lesson_desc_lbl: Label
var _rules_status_lbl: Label
var _rules_board_frame: PanelContainer
var rules_board: Control
var _rules_tab_btns: Array[Button] = []
var _rules_prev_btn: Button
var _rules_reset_btn: Button
var _rules_hint_btn: Button
var _rules_next_btn: Button
var _rules_lesson_idx: int = 0
var _rules_lessons: Array[Dictionary] = []

var theme_card: PanelContainer
var theme_list_vb: VBoxContainer
var theme_stars_lbl: Label
var theme_close_btn: Button
var _theme_scroll: ScrollContainer
var _theme_built: bool = false
var _theme_quick_btn: Button
var _theme_rows: Array[Dictionary] = []

var _riq_rivals_scroll: ScrollContainer
var _riq_rank_pill_lbl: Label
var _riq_chase_fill: ColorRect

var seed_card: PanelContainer
var seed_input: LineEdit
var seed_cur_lbl: Label
var seed_status_lbl: Label
var seed_recent_hb: HBoxContainer
var seed_close_btn: Button
var seed_edit_btns: Array[Button] = []
var seed_roll_btns: Array[Button] = []

var vs_card: PanelContainer
var vs_name_input: LineEdit
var vs_ip_input: LineEdit
var vs_relay_input: LineEdit
var vs_room_input: LineEdit
var vs_seed_input: LineEdit
var vs_status_lbl: Label
var vs_players_lbl: Label
var vs_start_btn: Button
var vs_leave_btn: Button
var vs_close_btn: Button

var fx_rect: ColorRect
var fx_mat: ShaderMaterial
var fx_t: float = 0.0
var _fx_shader_accum: float = 0.0
var _toast_timer: float = 0.0
var _pending_win_t: float = -1.0
var _saved_tip_text: String = ""

var _splash_layer: Control
var _splash_active: bool = false
var _splash_t: float = 0.0
var _splash_shards: Array[Dictionary] = []
var _splash_shattered: bool = false

func _ready() -> void:
	zen_mode = SaveProgress.zen_mode
	_build_ui()
	_connect_signals()
	_apply_safe_area_insets()
	get_viewport().size_changed.connect(_apply_safe_area_insets)
	_apply_zen_visibility()
	_apply_styles()
	var start_lvl: int = mini(SaveProgress.highest_unlocked, LevelBank.LEVEL_COUNT - 1)
	if DisplayServer.get_name() != "headless":
		_start_splash_intro()
		call_deferred("load_campaign_level", start_lvl)
	else:
		load_campaign_level(start_lvl)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if CloudSync != null:
			CloudSync.check_pending_deep_link()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _any_modal_visible():
			_close_overlays()
			get_viewport().set_input_as_handled()
		elif board != null and board.editor_mode:
			_exit_creator_mode()
			get_viewport().set_input_as_handled()

func _any_modal_visible() -> bool:
	for m in [menu_card, settings_card, select_card, rules_card, theme_card, seed_card, vs_card, weekly_card, shop_card, prompt_card, ad_card]:
		if m != null and m.visible:
			return true
	return false

func _apply_safe_area_insets() -> void:
	if main_vb == null:
		return
	var top_pad: float = 12.0
	var bot_pad: float = 14.0
	if OS.has_feature("mobile"):
		var safe := Rect2i(DisplayServer.get_display_safe_area())
		var scr := Vector2i(DisplayServer.screen_get_size())
		if scr.y > 0 and safe.size.y > 0:
			var vp_h: float = maxf(900.0, get_viewport_rect().size.y)
			var scale_y: float = vp_h / float(scr.y)
			top_pad = maxf(top_pad, float(safe.position.y) * scale_y + 6.0)
			bot_pad = maxf(bot_pad, float(scr.y - safe.end.y) * scale_y + 8.0)
	main_vb.offset_top = top_pad
	main_vb.offset_bottom = -bot_pad

func _build_ui() -> void:
	theme = InkTheme.app_theme
	var df := InkTheme.display_font
	var bf := InkTheme.body_font

	root_bg = ColorRect.new()
	root_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_bg)

	main_vb = VBoxContainer.new()
	main_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vb.offset_left = 14
	main_vb.offset_right = -14
	main_vb.offset_top = 12
	main_vb.offset_bottom = -14
	main_vb.add_theme_constant_override("separation", 6)
	add_child(main_vb)

	# 1. ZEN STUDIO HEADER (4 quiet items: Menu | Stage Title | Stages | rIQ)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	main_vb.add_child(hdr)

	menu_btn = _make_btn("☰", 42, 40, 18, df)
	hdr.add_child(menu_btn)

	var hdr_mid := HBoxContainer.new()
	hdr_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_mid.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_mid)

	level_name_lbl = Label.new()
	level_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_name_lbl.clip_text = true
	level_name_lbl.add_theme_font_override("font", df)
	level_name_lbl.add_theme_font_size_override("font_size", 20)
	hdr_mid.add_child(level_name_lbl)

	extreme_badge = PanelContainer.new()
	extreme_badge.visible = false
	extreme_badge_lbl = Label.new()
	extreme_badge_lbl.text = "EXTREME"
	extreme_badge_lbl.add_theme_font_override("font", df)
	extreme_badge_lbl.add_theme_font_size_override("font_size", 11)
	extreme_badge.add_child(extreme_badge_lbl)
	hdr_mid.add_child(extreme_badge)

	par_badge_lbl = Label.new()
	par_badge_lbl.visible = false
	par_badge_lbl.add_theme_font_override("font", df)
	par_badge_lbl.add_theme_font_size_override("font_size", 13)
	hdr_mid.add_child(par_badge_lbl)

	levels_btn = _make_btn("Stages", 62, 40, 14, df)
	pro_btn = _make_btn("rIQ 85", 68, 40, 14, df)
	settings_btn = _make_btn("", 40, 40, 16, df)
	_settings_icon_ctrl = Control.new()
	_settings_icon_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_icon_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_icon_ctrl.draw.connect(_draw_settings_icon)
	settings_btn.add_child(_settings_icon_ctrl)
	hdr.add_child(levels_btn)
	hdr.add_child(pro_btn)
	hdr.add_child(settings_btn)

	# 2. QUIET SINGLE-LINE META STRIP (Auto-hidden in Zen Focus)
	stats_h = HBoxContainer.new()
	stats_h.add_theme_constant_override("separation", 8)
	main_vb.add_child(stats_h)

	stats_lbl = Label.new()
	stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stats_lbl.add_theme_font_override("font", bf)
	stats_lbl.add_theme_font_size_override("font_size", 13)
	stats_h.add_child(stats_lbl)

	timer_lbl = Label.new()
	timer_lbl.text = "00:00.0"
	timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_lbl.add_theme_font_override("font", bf)
	timer_lbl.add_theme_font_size_override("font_size", 13)
	stats_h.add_child(timer_lbl)

	# 3. BORDERLESS POETIC WHISPER
	tip_banner = PanelContainer.new()
	main_vb.add_child(tip_banner)
	tip_lbl = Label.new()
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.add_theme_font_override("font", bf)
	tip_lbl.add_theme_font_size_override("font_size", 14)
	tip_banner.add_child(tip_lbl)

	# 3b. MULTIPLAYER LIVE RACE STRIP (hidden unless in VS race)
	vs_bar = PanelContainer.new()
	vs_bar.visible = false
	main_vb.add_child(vs_bar)
	vs_bar_lbl = Label.new()
	vs_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_bar_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vs_bar_lbl.add_theme_font_override("font", bf)
	vs_bar_lbl.add_theme_font_size_override("font_size", 15)
	vs_bar.add_child(vs_bar_lbl)

	# 4. CENTER TACTILE PUZZLE BOARD + FLOATING ZOOM HUD
	board = RecoilBoardScript.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.add_child(board)

	_chapter_whisper_lbl = Label.new()
	_chapter_whisper_lbl.visible = false
	_chapter_whisper_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_whisper_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_whisper_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_chapter_whisper_lbl.offset_top = 6
	_chapter_whisper_lbl.offset_bottom = 32
	_chapter_whisper_lbl.add_theme_font_override("font", df)
	_chapter_whisper_lbl.add_theme_font_size_override("font_size", 14)
	board.add_child(_chapter_whisper_lbl)

	zoom_hud = HBoxContainer.new()
	zoom_hud.visible = false
	zoom_hud.add_theme_constant_override("separation", 5)
	zoom_hud.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	zoom_hud.offset_left = -168
	zoom_hud.offset_top = -48
	zoom_hud.offset_right = -8
	zoom_hud.offset_bottom = -8
	board.add_child(zoom_hud)

	zoom_out_btn = _make_btn("−", 42, 40, 20, df)
	zoom_fit_btn = _make_btn("⌖ Fit", 66, 40, 14, df)
	zoom_in_btn = _make_btn("+", 42, 40, 20, df)
	for zb in [zoom_out_btn, zoom_fit_btn, zoom_in_btn]:
		zb.focus_mode = Control.FOCUS_NONE
		zoom_hud.add_child(zb)

	# 5. DEADLOCK WARNING STRIP
	deadlock_bar = PanelContainer.new()
	deadlock_bar.visible = false
	main_vb.add_child(deadlock_bar)
	deadlock_lbl = Label.new()
	deadlock_lbl.text = "DEADLOCK — No arrows have rear traction! Tap UNDO or RESET"
	deadlock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deadlock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deadlock_lbl.add_theme_font_override("font", df)
	deadlock_lbl.add_theme_font_size_override("font_size", 16)
	deadlock_bar.add_child(deadlock_lbl)

	# 6. SLIM BOTTOM DOCK + CREATOR STUDIO DOCK
	dock = HBoxContainer.new()
	dock.add_theme_constant_override("separation", 10)
	main_vb.add_child(dock)

	undo_btn = _make_btn("↶ UNDO", 0, 46, 16, df)
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.pivot_offset = Vector2(75, 23)
	restart_btn = _make_btn("⟳ RESET", 0, 46, 16, df)
	restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn = _make_btn("? HINT", 0, 46, 16, df)
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for db in [undo_btn, restart_btn, hint_btn]:
		dock.add_child(db)

	_build_creator_dock(df)

	# 7. MODALS + TOP-LAYER CONFETTI
	dim_rect = ColorRect.new()
	dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_rect.visible = false
	dim_rect.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and not win_card.visible and not ad_card.visible:
			_close_overlays()
	)
	add_child(dim_rect)

	_build_menu_modal(df, bf)
	_build_settings_modal(df, bf)
	_build_win_modal(df, bf)
	_build_select_modal(df)
	_build_rules_modal(df, bf)
	_build_theme_modal(df, bf)
	_build_seed_modal(df, bf)
	_build_vs_modal(df, bf)
	_build_weekly_modal(df, bf)
	_build_shop_modal(df, bf)
	_build_prompt_modal(df, bf)
	_build_ad_modal(df, bf)

	confetti_layer = Control.new()
	confetti_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confetti_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti_layer.draw.connect(_draw_confetti_layer)
	add_child(confetti_layer)

	# 8. SUBTLE PAPER GRAIN OVERLAY
	fx_rect = ColorRect.new()
	fx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = PaperShader
	fx_rect.material = fx_mat
	add_child(fx_rect)

	# 9. TRANSPARENT-LOGO ANIMATED SPLASH OVERLAY
	_splash_layer = Control.new()
	_splash_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_layer.visible = false
	_splash_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_splash_layer.draw.connect(_draw_splash_layer)
	_splash_layer.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_splash_t = maxf(_splash_t, 0.78)
	)
	add_child(_splash_layer)

func _make_btn(txt: String, min_w: float, min_h: float, fsz: int, font: Font) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", fsz)
	return b

func _make_input(placeholder: String, default_txt: String, bf: Font, min_h: float = 44.0) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.text = default_txt
	le.custom_minimum_size = Vector2(0, min_h)
	le.add_theme_font_override("font", bf)
	le.add_theme_font_size_override("font_size", 17)
	# Style context menu lazily only on right-click so hidden LineEdits never allocate PopupMenu windows at startup/theme-switch
	le.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			InkTheme.style_popup_menu(le.get_menu())
	)
	return le

func _build_menu_modal(df: Font, bf: Font) -> void:
	menu_card = PanelContainer.new()
	menu_card.visible = false
	_center_control(menu_card, 430, 470)
	add_child(menu_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	menu_card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	title_lbl = Label.new()
	title_lbl.text = "RECOIL  •  MODES"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", df)
	title_lbl.add_theme_font_size_override("font_size", 22)
	hdr.add_child(title_lbl)

	menu_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(menu_close_btn)

	var modes_lbl := Label.new()
	modes_lbl.text = "PLAY MODES"
	modes_lbl.add_theme_font_override("font", df)
	modes_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(modes_lbl)

	var mode_grid := GridContainer.new()
	mode_grid.columns = 2
	mode_grid.add_theme_constant_override("h_separation", 8)
	mode_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(mode_grid)

	camp_btn = _make_btn("Story", 0, 46, 15, df)
	daily_btn = _make_btn("Daily", 0, 46, 15, df)
	weekly_btn = _make_btn("Weekly", 0, 46, 15, df)
	endless_btn = _make_btn("∞ Endless", 0, 46, 15, df)
	mega_btn = _make_btn("Mega Grid", 0, 46, 15, df)
	vs_btn = _make_btn("VS Race", 0, 46, 15, df)
	for mb in [camp_btn, daily_btn, weekly_btn, endless_btn, mega_btn, vs_btn]:
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mode_grid.add_child(mb)

	var studio_lbl := Label.new()
	studio_lbl.text = "LEARN & SETTINGS"
	studio_lbl.add_theme_font_override("font", df)
	studio_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(studio_lbl)

	rules_btn = _make_btn("? Playable Guide (0/8 Tried)", 0, 46, 15, df)
	vb.add_child(rules_btn)

	menu_settings_btn = _make_btn("Settings, Themes & Info ›", 0, 44, 14, df)
	vb.add_child(menu_settings_btn)

	var foot := Label.new()
	foot.text = "Every impulse leaves an equal mark."
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_override("font", bf)
	foot.add_theme_font_size_override("font_size", 13)
	vb.add_child(foot)

func _build_settings_modal(df: Font, bf: Font) -> void:
	settings_card = PanelContainer.new()
	settings_card.visible = false
	_center_control(settings_card, 460, 610)
	add_child(settings_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	settings_card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var s_title := Label.new()
	s_title.text = "SETTINGS & STUDIO"
	s_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_title.add_theme_font_override("font", df)
	s_title.add_theme_font_size_override("font_size", 21)
	hdr.add_child(s_title)

	settings_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(settings_close_btn)

	_settings_scroll = KineticScrollScript.new()
	_settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_settings_scroll)

	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	_settings_scroll.add_child(inner)

	var aud_lbl := Label.new()
	aud_lbl.text = "SOUND & CANVAS"
	aud_lbl.add_theme_font_override("font", df)
	aud_lbl.add_theme_font_size_override("font_size", 13)
	inner.add_child(aud_lbl)

	var aud_grid := GridContainer.new()
	aud_grid.columns = 2
	aud_grid.add_theme_constant_override("h_separation", 8)
	aud_grid.add_theme_constant_override("v_separation", 8)
	inner.add_child(aud_grid)

	music_btn = _make_btn("♪ Ambient: ON" if AudioFX.bgm_enabled else "✕♪ Ambient: OFF", 0, 44, 14, df)
	sfx_btn = _make_btn("◎ Sound FX: ON" if not AudioFX.muted else "✕ Sound FX: OFF", 0, 44, 14, df)
	theme_btn = _make_btn("◐ Paper Themes", 0, 44, 14, df)
	zen_mode_btn = _make_btn("Zen Canvas: OFF", 0, 44, 14, df)
	for ab in [music_btn, sfx_btn, theme_btn, zen_mode_btn]:
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aud_grid.add_child(ab)

	var lab_lbl := Label.new()
	lab_lbl.text = "SEEDS & CREATOR LAB"
	lab_lbl.add_theme_font_override("font", df)
	lab_lbl.add_theme_font_size_override("font_size", 13)
	inner.add_child(lab_lbl)

	var lab_hb := HBoxContainer.new()
	lab_hb.add_theme_constant_override("separation", 8)
	inner.add_child(lab_hb)

	seed_btn = _make_btn("Seed & Creator Lab ›", 0, 44, 14, df)
	seed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy_seed_btn = _make_btn("↗ Copy Seed", 0, 44, 14, df)
	copy_seed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab_hb.add_child(seed_btn)
	lab_hb.add_child(copy_seed_btn)

	var soc_lbl := Label.new()
	soc_lbl.text = "ABOUT & SOCIALS"
	soc_lbl.add_theme_font_override("font", df)
	soc_lbl.add_theme_font_size_override("font_size", 13)
	inner.add_child(soc_lbl)

	_settings_about_box = PanelContainer.new()
	inner.add_child(_settings_about_box)

	var ab_vb := VBoxContainer.new()
	ab_vb.add_theme_constant_override("separation", 6)
	_settings_about_box.add_child(ab_vb)

	var ab_top := HBoxContainer.new()
	ab_vb.add_child(ab_top)
	var ab_name := Label.new()
	ab_name.text = "RECOIL — The rIQ"
	ab_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ab_name.add_theme_font_override("font", df)
	ab_name.add_theme_font_size_override("font_size", 17)
	ab_top.add_child(ab_name)

	var ab_ver := Label.new()
	ab_ver.text = "v1.0.4  •  UnDooming"
	ab_ver.add_theme_font_override("font", bf)
	ab_ver.add_theme_font_size_override("font_size", 13)
	ab_top.add_child(ab_ver)

	var ab_desc := Label.new()
	ab_desc.text = "1 Law: Every shot triggers an equal & opposite recoil.\nCrafted by MadBrogrammers • Zero clutter, pure tactical physics."
	ab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab_desc.add_theme_font_override("font", bf)
	ab_desc.add_theme_font_size_override("font_size", 13)
	ab_vb.add_child(ab_desc)

	var soc_grid := GridContainer.new()
	soc_grid.columns = 2
	soc_grid.add_theme_constant_override("h_separation", 8)
	soc_grid.add_theme_constant_override("v_separation", 8)
	ab_vb.add_child(soc_grid)

	_social_yt_btn = _make_btn("▶ YouTube", 0, 40, 14, df)
	_social_web_btn = _make_btn("↗ recoilpuzzle.web.app", 0, 40, 13, df)
	_social_play_btn = _make_btn("★ Google Play", 0, 40, 14, df)
	_social_mail_btn = _make_btn("@ Community / Beta", 0, 40, 13, df)
	for sb in [_social_yt_btn, _social_web_btn, _social_play_btn, _social_mail_btn]:
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		soc_grid.add_child(sb)

	var meta_lbl := Label.new()
	meta_lbl.text = "themadbrogrammers@googlegroups.com  •  com.undooming.recoil"
	meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_override("font", bf)
	meta_lbl.add_theme_font_size_override("font_size", 12)
	ab_vb.add_child(meta_lbl)

	if _settings_scroll.has_method("prepare_children"):
		_settings_scroll.prepare_children()

func _build_win_modal(df: Font, bf: Font) -> void:
	win_card = PanelContainer.new()
	win_card.visible = false
	_center_control(win_card, 400, 355)
	add_child(win_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	win_card.add_child(vb)

	win_title_lbl = Label.new()
	win_title_lbl.text = "STAGE CLEAR!"
	win_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_title_lbl.add_theme_font_override("font", df)
	win_title_lbl.add_theme_font_size_override("font_size", 28)
	vb.add_child(win_title_lbl)

	win_stars_lbl = Label.new()
	win_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_stars_lbl.add_theme_font_override("font", df)
	win_stars_lbl.add_theme_font_size_override("font_size", 32)
	vb.add_child(win_stars_lbl)

	win_detail_lbl = Label.new()
	win_detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_detail_lbl.add_theme_font_override("font", bf)
	win_detail_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(win_detail_lbl)

	var share_row := HBoxContainer.new()
	share_row.add_theme_constant_override("separation", 8)
	vb.add_child(share_row)

	win_share_btn = _make_btn("↗ Share Result", 0, 40, 14, df)
	win_share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_watch_btn = _make_btn("▶ Watch Best", 0, 40, 14, df)
	win_watch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_watch_btn.visible = false
	share_row.add_child(win_share_btn)
	share_row.add_child(win_watch_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	win_replay_btn = _make_btn("↺ Replay", 0, 48, 16, df)
	win_replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_next_btn = _make_btn("NEXT STAGE →", 0, 48, 17, df)
	win_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(win_replay_btn)
	row.add_child(win_next_btn)

func _build_select_modal(df: Font) -> void:
	var bf := InkTheme.body_font
	select_card = PanelContainer.new()
	select_card.visible = false
	_center_control(select_card, 488, 632)
	add_child(select_card)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	select_card.add_child(outer)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	outer.add_child(hdr)
	select_stars_lbl = Label.new()
	select_stars_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select_stars_lbl.add_theme_font_override("font", df)
	select_stars_lbl.add_theme_font_size_override("font_size", 21)
	hdr.add_child(select_stars_lbl)

	select_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(select_close_btn)

	_select_continue_btn = _make_btn("▶ CONTINUE STAGE", 0, 44, 15, df)
	_select_continue_btn.pressed.connect(func():
		AudioFX.play_tap()
		var target_i: int = mini(SaveProgress.highest_unlocked, LevelBank.LEVEL_COUNT - 1)
		load_campaign_level(target_i)
	)
	outer.add_child(_select_continue_btn)

	# 8 Clean Chapter Switcher Pills (I .. VIII in 4x2 grid so every chapter is 1 tap away)
	var ch_tabs := GridContainer.new()
	ch_tabs.columns = 4
	ch_tabs.add_theme_constant_override("h_separation", 6)
	ch_tabs.add_theme_constant_override("v_separation", 6)
	outer.add_child(ch_tabs)

	var roman := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
	_select_tab_btns.clear()
	for ci in range(CHAPTER_RANGES.size()):
		var tb := _make_btn("Ch %s" % roman[ci], 0, 34, 13, df)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_ci: int = ci
		tb.pressed.connect(func():
			AudioFX.play_tap()
			_render_select_chapter(cap_ci)
		)
		ch_tabs.add_child(tb)
		_select_tab_btns.append(tb)

	# Active Chapter Header + Progress Meter
	var ch_box := PanelContainer.new()
	ch_box.add_theme_stylebox_override("panel", InkTheme.get_role_box("paper_alt", 1.5, 10.0, 9.0, 0.0))
	outer.add_child(ch_box)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override("separation", 4)
	ch_box.add_child(ch_vb)
	var ch_top := HBoxContainer.new()
	ch_vb.add_child(ch_top)
	_select_ch_title_lbl = Label.new()
	_select_ch_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_ch_title_lbl.add_theme_font_override("font", df)
	_select_ch_title_lbl.add_theme_font_size_override("font_size", 17)
	ch_top.add_child(_select_ch_title_lbl)
	_select_ch_stars_lbl = Label.new()
	_select_ch_stars_lbl.add_theme_font_override("font", df)
	_select_ch_stars_lbl.add_theme_font_size_override("font_size", 15)
	ch_top.add_child(_select_ch_stars_lbl)
	_select_ch_sub_lbl = Label.new()
	_select_ch_sub_lbl.add_theme_font_override("font", bf)
	_select_ch_sub_lbl.add_theme_font_size_override("font_size", 13)
	ch_vb.add_child(_select_ch_sub_lbl)
	var prog_bg := ColorRect.new()
	prog_bg.custom_minimum_size = Vector2(0, 6)
	prog_bg.color = Color(InkTheme.INK_LINE.r, InkTheme.INK_LINE.g, InkTheme.INK_LINE.b, 0.65)
	ch_vb.add_child(prog_bg)
	_select_ch_fill = ColorRect.new()
	_select_ch_fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_select_ch_fill.color = InkTheme.INK
	prog_bg.add_child(_select_ch_fill)

	_select_scroll = KineticScrollScript.new()
	_select_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_select_scroll)

	select_vb = VBoxContainer.new()
	select_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	select_vb.add_theme_constant_override("separation", 8)
	_select_scroll.add_child(select_vb)

	_select_cards_grid = GridContainer.new()
	_select_cards_grid.columns = 2
	_select_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_cards_grid.add_theme_constant_override("h_separation", 8)
	_select_cards_grid.add_theme_constant_override("v_separation", 8)
	select_vb.add_child(_select_cards_grid)

func _build_rules_modal(df: Font, bf: Font) -> void:
	rules_card = PanelContainer.new()
	rules_card.visible = false
	_center_control(rules_card, 480, 640)
	add_child(rules_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	rules_card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var r_title := Label.new()
	r_title.text = "PLAYABLE GUIDE"
	r_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_title.add_theme_font_override("font", df)
	r_title.add_theme_font_size_override("font_size", 21)
	hdr.add_child(r_title)

	_rules_prog_lbl = Label.new()
	_rules_prog_lbl.text = "0/8 Tried"
	_rules_prog_lbl.add_theme_font_override("font", df)
	_rules_prog_lbl.add_theme_font_size_override("font_size", 14)
	hdr.add_child(_rules_prog_lbl)

	rules_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(rules_close_btn)

	_rules_lessons = LevelBank.get_guide_lessons()
	var tab_grid := GridContainer.new()
	tab_grid.columns = 4
	tab_grid.add_theme_constant_override("h_separation", 6)
	tab_grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(tab_grid)

	_rules_tab_btns.clear()
	for i in range(_rules_lessons.size()):
		var cap_i: int = i
		var ld: Dictionary = _rules_lessons[i]
		var tb := _make_btn(str(ld["tab"]), 0, 34, 12, df)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func():
			AudioFX.play_tap()
			_load_rules_lesson(cap_i)
		)
		tab_grid.add_child(tb)
		_rules_tab_btns.append(tb)

	_rules_lesson_title_lbl = Label.new()
	_rules_lesson_title_lbl.add_theme_font_override("font", df)
	_rules_lesson_title_lbl.add_theme_font_size_override("font_size", 18)
	vb.add_child(_rules_lesson_title_lbl)

	_rules_lesson_desc_lbl = Label.new()
	_rules_lesson_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules_lesson_desc_lbl.add_theme_font_override("font", bf)
	_rules_lesson_desc_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(_rules_lesson_desc_lbl)

	_rules_board_frame = PanelContainer.new()
	_rules_board_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rules_board_frame.custom_minimum_size = Vector2(0, 230)
	vb.add_child(_rules_board_frame)

	rules_board = RecoilBoardScript.new()
	rules_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_board.idle_fx_paused = true
	_rules_board_frame.add_child(rules_board)

	rules_board.move_committed.connect(func(moves: int, left: int, action_label: String):
		if left > 0 and _rules_status_lbl != null:
			var act := (action_label + " • ") if not action_label.is_empty() else ""
			_rules_status_lbl.text = "%s%d move%s • %d arrow%s left — keep tapping!" % [act, moves, "" if moves == 1 else "s", left, "" if left == 1 else "s"]
	)
	rules_board.level_cleared.connect(func(_moves: int, _par: int):
		if _rules_lesson_idx >= 0 and _rules_lesson_idx < _rules_lessons.size():
			var lid: String = str(_rules_lessons[_rules_lesson_idx]["id"])
			if not SaveProgress.guide_mastered.has(lid):
				SaveProgress.guide_mastered.append(lid)
				SaveProgress.save_data()
			if _rules_status_lbl != null:
				_rules_status_lbl.text = "✓ " + str(_rules_lessons[_rules_lesson_idx]["clear_msg"])
			_refresh_rules_ui_state()
	)
	rules_board.deadlock_reached.connect(func():
		if _rules_status_lbl != null:
			_rules_status_lbl.text = "Deadlocked! Notice why it got stuck — tap ↺ Reset to retry."
	)

	_rules_status_lbl = Label.new()
	_rules_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rules_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules_status_lbl.add_theme_font_override("font", bf)
	_rules_status_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(_rules_status_lbl)

	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override("separation", 6)
	vb.add_child(bot_hb)

	_rules_prev_btn = _make_btn("← Prev", 0, 40, 14, df)
	_rules_reset_btn = _make_btn("↺ Reset", 0, 40, 14, df)
	_rules_hint_btn = _make_btn("? Hint", 0, 40, 14, df)
	_rules_next_btn = _make_btn("Next →", 0, 40, 14, df)
	for rb in [_rules_prev_btn, _rules_reset_btn, _rules_hint_btn, _rules_next_btn]:
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bot_hb.add_child(rb)

	_rules_prev_btn.pressed.connect(func():
		AudioFX.play_tap()
		_load_rules_lesson((_rules_lesson_idx - 1 + _rules_lessons.size()) % _rules_lessons.size())
	)
	_rules_reset_btn.pressed.connect(func():
		AudioFX.play_tap()
		_load_rules_lesson(_rules_lesson_idx)
	)
	_rules_hint_btn.pressed.connect(func():
		AudioFX.play_tap()
		if rules_board != null and not rules_board.is_cleared:
			rules_board.request_hint()
	)
	_rules_next_btn.pressed.connect(func():
		AudioFX.play_tap()
		_load_rules_lesson((_rules_lesson_idx + 1) % _rules_lessons.size())
	)

func _build_theme_modal(df: Font, _bf: Font) -> void:
	theme_card = PanelContainer.new()
	theme_card.visible = false
	_center_control(theme_card, 430, 520)
	add_child(theme_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	theme_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	theme_stars_lbl = Label.new()
	theme_stars_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_stars_lbl.add_theme_font_override("font", df)
	theme_stars_lbl.add_theme_font_size_override("font_size", 21)
	hdr.add_child(theme_stars_lbl)

	theme_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(theme_close_btn)

	_theme_scroll = KineticScrollScript.new()
	_theme_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_theme_scroll)

	theme_list_vb = VBoxContainer.new()
	theme_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_list_vb.add_theme_constant_override("separation", 8)
	_theme_scroll.add_child(theme_list_vb)

func _build_seed_modal(df: Font, bf: Font) -> void:
	seed_card = PanelContainer.new()
	seed_card.visible = false
	_center_control(seed_card, 480, 610)
	add_child(seed_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	seed_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var st := Label.new()
	st.text = "SHAREABLE PUZZLE SEEDS"
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_theme_font_override("font", df)
	st.add_theme_font_size_override("font_size", 21)
	hdr.add_child(st)
	seed_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(seed_close_btn)

	var cur_hb := HBoxContainer.new()
	cur_hb.add_theme_constant_override("separation", 8)
	vb.add_child(cur_hb)
	seed_cur_lbl = Label.new()
	seed_cur_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_cur_lbl.add_theme_font_override("font", df)
	seed_cur_lbl.add_theme_font_size_override("font_size", 16)
	cur_hb.add_child(seed_cur_lbl)
	var cp_btn := _make_btn("Copy Current", 118, 36, 13, df)
	InkTheme.apply_paper_button(cp_btn, 9.0)
	cp_btn.pressed.connect(func():
		_copy_current_seed()
		seed_status_lbl.text = "Copied %s to clipboard!" % current_seed_code
	)
	cur_hb.add_child(cp_btn)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "Paste a friend's seed (R6-..., R7-..., RX8-..., DAILY-..., CAMP-...) or any custom word to play the exact same board:"
	info.add_theme_font_override("font", bf)
	info.add_theme_font_size_override("font_size", 14)
	vb.add_child(info)

	var inp_hb := HBoxContainer.new()
	inp_hb.add_theme_constant_override("separation", 8)
	vb.add_child(inp_hb)
	seed_input = _make_input("e.g. RX8-4K9M or COFFEE", "", bf, 42.0)
	seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_input.text_submitted.connect(func(submitted_txt: String):
		AudioFX.play_tap()
		var t_clean: String = submitted_txt.strip_edges()
		if t_clean.is_empty():
			t_clean = LevelBank.generate_random_seed_code("hard")
			seed_input.text = t_clean
		load_seed_level(t_clean)
	)
	inp_hb.add_child(seed_input)

	var play_btn := _make_btn("PLAY SEED", 110, 42, 15, df)
	InkTheme.apply_ink_button(play_btn, 10.0)
	play_btn.pressed.connect(func():
		AudioFX.play_tap()
		var txt: String = seed_input.text.strip_edges()
		if txt.is_empty():
			txt = LevelBank.generate_random_seed_code("hard")
			seed_input.text = txt
		load_seed_level(txt)
	)
	inp_hb.add_child(play_btn)

	# Touch & desktop friendly Cut / Copy / Paste / Select All / Clear action bar
	# FOCUS_NONE preserves exact caret & text selection inside seed_input!
	var edit_hb := HBoxContainer.new()
	edit_hb.add_theme_constant_override("separation", 6)
	vb.add_child(edit_hb)
	for action_spec in [
		{"txt": "Paste", "act": "paste"},
		{"txt": "Cut", "act": "cut"},
		{"txt": "Copy", "act": "copy"},
		{"txt": "Select All", "act": "all"},
		{"txt": "Clear", "act": "clear"}
	]:
		var eb := _make_btn(str(action_spec["txt"]), 0, 38, 14, df)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.focus_mode = Control.FOCUS_NONE
		InkTheme.apply_paper_button(eb, 8.0)
		var act_name: String = str(action_spec["act"])
		eb.pressed.connect(func():
			_handle_seed_input_action(act_name)
		)
		edit_hb.add_child(eb)
		seed_edit_btns.append(eb)

	var roll_lbl := Label.new()
	roll_lbl.text = "Or Roll & Share a New Seed:"
	roll_lbl.add_theme_font_override("font", df)
	roll_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(roll_lbl)

	var roll_hb := HBoxContainer.new()
	roll_hb.add_theme_constant_override("separation", 8)
	vb.add_child(roll_hb)
	for spec in [
		{"txt": "6×6 Normal", "tier": "normal"},
		{"txt": "7×7 Hard", "tier": "hard"},
		{"txt": "8×8 Extreme", "tier": "extreme"}
	]:
		var rb := _make_btn(str(spec["txt"]), 0, 42, 14, df)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_paper_button(rb, 10.0)
		var tier_k: String = str(spec["tier"])
		rb.pressed.connect(func():
			AudioFX.play_tap()
			var c: String = LevelBank.generate_random_seed_code(tier_k)
			seed_input.text = c
			load_seed_level(c)
		)
		roll_hb.add_child(rb)
		seed_roll_btns.append(rb)

	var roll_mega_hb := HBoxContainer.new()
	roll_mega_hb.add_theme_constant_override("separation", 8)
	vb.add_child(roll_mega_hb)
	for spec_m in [
		{"txt": "10×10 Mega (Zoom)", "tier": "mega10"},
		{"txt": "12×12 Giant (Zoom)", "tier": "mega12"}
	]:
		var rbm := _make_btn(str(spec_m["txt"]), 0, 42, 14, df)
		rbm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_paper_button(rbm, 10.0)
		var tier_km: String = str(spec_m["tier"])
		rbm.pressed.connect(func():
			AudioFX.play_tap()
			var c: String = LevelBank.generate_random_seed_code(tier_km)
			seed_input.text = c
			load_seed_level(c)
		)
		roll_mega_hb.add_child(rbm)
		seed_roll_btns.append(rbm)

	var yt_lbl := Label.new()
	yt_lbl.text = "Channel Spotlight Challenges (RECOIL • The rIQ):"
	yt_lbl.add_theme_font_override("font", df)
	yt_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(yt_lbl)

	var yt_hb := HBoxContainer.new()
	yt_hb.add_theme_constant_override("separation", 6)
	vb.add_child(yt_hb)
	for yt_spec in [
		{"txt": "▶ #1 Warmup (6×6)", "code": "R6-RIQ120"},
		{"txt": "▶ Shatter (7×7)", "code": "R7-SHATTER"},
		{"txt": "🔥 150 rIQ (8×8)", "code": "RX8-TUBE01"}
	]:
		var ytb := _make_btn(str(yt_spec["txt"]), 0, 38, 13, df)
		ytb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		InkTheme.apply_paper_button(ytb, 9.0)
		var yt_code: String = str(yt_spec["code"])
		ytb.pressed.connect(func():
			AudioFX.play_tap()
			seed_input.text = yt_code
			load_seed_level(yt_code)
		)
		yt_hb.add_child(ytb)
		seed_roll_btns.append(ytb)

	var rec_lbl := Label.new()
	rec_lbl.text = "Recent Seeds:"
	rec_lbl.add_theme_font_override("font", df)
	rec_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(rec_lbl)

	seed_recent_hb = HBoxContainer.new()
	seed_recent_hb.add_theme_constant_override("separation", 6)
	vb.add_child(seed_recent_hb)

	seed_status_lbl = Label.new()
	seed_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_status_lbl.add_theme_font_override("font", bf)
	seed_status_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(seed_status_lbl)

	var creator_btn := _make_btn("✎ Board Creator Studio (Build & Share RCUST)", 0, 42, 14, df)
	InkTheme.apply_ink_button(creator_btn, 10.0)
	creator_btn.pressed.connect(func():
		AudioFX.play_tap()
		_enter_creator_mode()
	)
	vb.add_child(creator_btn)

func _build_vs_modal(df: Font, bf: Font) -> void:
	vs_card = PanelContainer.new()
	vs_card.visible = false
	_center_control(vs_card, 476, 610)
	add_child(vs_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vs_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var vt := Label.new()
	vt.text = "VS DUEL • 2–4 PLAYER RACE"
	vt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vt.add_theme_font_override("font", df)
	vt.add_theme_font_size_override("font_size", 20)
	hdr.add_child(vt)
	vs_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(vs_close_btn)

	var name_hb := HBoxContainer.new()
	name_hb.add_theme_constant_override("separation", 8)
	vb.add_child(name_hb)
	var nl := Label.new()
	nl.text = "Name:"
	nl.add_theme_font_override("font", df)
	nl.add_theme_font_size_override("font_size", 15)
	name_hb.add_child(nl)
	vs_name_input = _make_input("Your Name", SaveProgress.player_name, bf, 36.0)
	vs_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vs_name_input.text_changed.connect(func(nt: String):
		SaveProgress.player_name = nt.strip_edges() if not nt.strip_edges().is_empty() else "Player"
		SaveProgress.save_data()
	)
	name_hb.add_child(vs_name_input)

	# LAN / Direct IP Row
	var lan_lbl := Label.new()
	lan_lbl.text = "LAN / Direct IP (Zero-Setup Wi-Fi, Port 7350):"
	lan_lbl.add_theme_font_override("font", df)
	lan_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(lan_lbl)

	var lan_hb := HBoxContainer.new()
	lan_hb.add_theme_constant_override("separation", 6)
	vb.add_child(lan_hb)
	var host_lan_btn := _make_btn("Host LAN", 96, 38, 14, df)
	InkTheme.apply_ink_button(host_lan_btn, 9.0)
	host_lan_btn.pressed.connect(func():
		AudioFX.play_tap()
		MultiplayerManager.host_lan(vs_name_input.text)
		_refresh_vs_modal()
	)
	lan_hb.add_child(host_lan_btn)
	vs_ip_input = _make_input("Host IP (e.g. 192.168.1.5)", "127.0.0.1", bf, 38.0)
	vs_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_hb.add_child(vs_ip_input)
	var join_lan_btn := _make_btn("Join IP", 84, 38, 14, df)
	InkTheme.apply_paper_button(join_lan_btn, 9.0)
	join_lan_btn.pressed.connect(func():
		AudioFX.play_tap()
		MultiplayerManager.join_lan(vs_ip_input.text, vs_name_input.text)
		_refresh_vs_modal()
	)
	lan_hb.add_child(join_lan_btn)

	# Online Relay Row
	var rel_lbl := Label.new()
	rel_lbl.text = "Online Room Relay (server/recoil_relay.py):"
	rel_lbl.add_theme_font_override("font", df)
	rel_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(rel_lbl)

	vs_relay_input = _make_input("ws://127.0.0.1:8765 or wss://...", SaveProgress.relay_url, bf, 36.0)
	vs_relay_input.text_changed.connect(func(nt: String):
		SaveProgress.relay_url = nt.strip_edges()
		SaveProgress.save_data()
	)
	vb.add_child(vs_relay_input)

	var rel_hb := HBoxContainer.new()
	rel_hb.add_theme_constant_override("separation", 6)
	vb.add_child(rel_hb)
	var host_rel_btn := _make_btn("Create Room", 112, 38, 14, df)
	InkTheme.apply_ink_button(host_rel_btn, 9.0)
	host_rel_btn.pressed.connect(func():
		AudioFX.play_tap()
		MultiplayerManager.connect_relay(vs_relay_input.text, "", true, vs_name_input.text)
		_refresh_vs_modal()
	)
	rel_hb.add_child(host_rel_btn)
	vs_room_input = _make_input("Room Code (e.g. A7K2)", "", bf, 38.0)
	vs_room_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_hb.add_child(vs_room_input)
	var join_rel_btn := _make_btn("Join Room", 98, 38, 14, df)
	InkTheme.apply_paper_button(join_rel_btn, 9.0)
	join_rel_btn.pressed.connect(func():
		AudioFX.play_tap()
		MultiplayerManager.connect_relay(vs_relay_input.text, vs_room_input.text, false, vs_name_input.text)
		_refresh_vs_modal()
	)
	rel_hb.add_child(join_rel_btn)

	# Match Seed Selector
	var seed_hb := HBoxContainer.new()
	seed_hb.add_theme_constant_override("separation", 6)
	vb.add_child(seed_hb)
	vs_seed_input = _make_input("Race Seed (e.g. R7-...)", LevelBank.generate_random_seed_code("hard"), bf, 36.0)
	vs_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_hb.add_child(vs_seed_input)
	var roll_h := _make_btn("Roll 7×7", 74, 36, 12, df)
	InkTheme.apply_paper_button(roll_h, 8.0)
	roll_h.pressed.connect(func(): vs_seed_input.text = LevelBank.generate_random_seed_code("hard"))
	seed_hb.add_child(roll_h)
	var roll_x := _make_btn("⚡8×8", 62, 36, 12, df)
	InkTheme.apply_paper_button(roll_x, 8.0)
	roll_x.pressed.connect(func(): vs_seed_input.text = LevelBank.generate_random_seed_code("extreme"))
	seed_hb.add_child(roll_x)

	vs_status_lbl = Label.new()
	vs_status_lbl.text = "Not connected. Host LAN/Room or join a friend!"
	vs_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vs_status_lbl.add_theme_font_override("font", bf)
	vs_status_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(vs_status_lbl)

	vs_players_lbl = Label.new()
	vs_players_lbl.text = "Players (0/4):"
	vs_players_lbl.custom_minimum_size = Vector2(0, 86)
	vs_players_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vs_players_lbl.add_theme_font_override("font", bf)
	vs_players_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(vs_players_lbl)

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	vb.add_child(act_hb)
	vs_leave_btn = _make_btn("Disconnect", 110, 44, 14, df)
	InkTheme.apply_paper_button(vs_leave_btn, 10.0)
	vs_leave_btn.pressed.connect(func():
		AudioFX.play_tap()
		MultiplayerManager.leave_match()
		if play_mode == PlayMode.VERSUS:
			load_campaign_level(mini(current_level_idx, LevelBank.LEVEL_COUNT - 1))
		_refresh_vs_modal()
	)
	act_hb.add_child(vs_leave_btn)

	vs_start_btn = _make_btn("▶ START RACE", 0, 44, 16, df)
	vs_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	InkTheme.apply_ink_button(vs_start_btn, 10.0)
	vs_start_btn.pressed.connect(func():
		AudioFX.play_tap()
		var sc: String = vs_seed_input.text.strip_edges().to_upper()
		if sc.is_empty():
			sc = LevelBank.generate_random_seed_code("hard")
			vs_seed_input.text = sc
		var preview_lvl := LevelBank.get_puzzle_from_seed(sc)
		MultiplayerManager.start_match(sc, RecoilEngine.count_arrows(preview_lvl["grid"]))
	)
	act_hb.add_child(vs_start_btn)

func _build_creator_dock(df: Font) -> void:
	creator_dock = VBoxContainer.new()
	creator_dock.visible = false
	creator_dock.add_theme_constant_override("separation", 6)
	main_vb.add_child(creator_dock)

	var tools_r := HBoxContainer.new()
	tools_r.add_theme_constant_override("separation", 4)
	creator_dock.add_child(tools_r)
	var tool_specs: Array[Dictionary] = [
		{"lbl": "→", "tool": {"type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 1}},
		{"lbl": "⇄", "tool": {"type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 2}},
		{"lbl": "#", "tool": {"type": "bumper"}},
		{"lbl": "◊", "tool": {"type": "glass"}},
		{"lbl": "2", "tool": {"type": "ice"}},
		{"lbl": "*", "tool": {"type": "bomb"}},
		{"lbl": "↻", "tool": {"type": "gear", "spin": 1}},
		{"lbl": "◎", "tool": {"type": "portal", "pair": 0}},
		{"lbl": "✕", "tool": {"type": "erase"}}
	]
	for idx in range(tool_specs.size()):
		var spec: Dictionary = tool_specs[idx]
		var tb := _make_btn(str(spec["lbl"]), 0, 42, 16, df)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tidx: int = idx
		var tdict: Dictionary = spec["tool"]
		tb.pressed.connect(func():
			AudioFX.play_tap()
			_creator_tool_idx = tidx
			board.editor_tool = tdict.duplicate(true)
			_refresh_creator_dock()
		)
		tools_r.add_child(tb)
		creator_tool_btns.append(tb)

	var act_r := HBoxContainer.new()
	act_r.add_theme_constant_override("separation", 6)
	creator_dock.add_child(act_r)
	creator_size_btn = _make_btn("5×5", 58, 42, 14, df)
	creator_clear_btn = _make_btn("Clear", 64, 42, 14, df)
	creator_copy_btn = _make_btn("↗ Code", 80, 42, 14, df)
	creator_verify_btn = _make_btn("✓ Verify & Play", 0, 42, 14, df)
	creator_verify_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creator_exit_btn = _make_btn("Exit", 56, 42, 14, df)
	for ab in [creator_size_btn, creator_clear_btn, creator_copy_btn, creator_verify_btn, creator_exit_btn]:
		act_r.add_child(ab)

	creator_size_btn.pressed.connect(func():
		AudioFX.play_tap()
		_creator_size = 5 if _creator_size >= 8 else (_creator_size + 1)
		creator_size_btn.text = "%d×%d" % [_creator_size, _creator_size]
		board.set_editor_mode(true, _creator_size, true)
	)
	creator_clear_btn.pressed.connect(func():
		AudioFX.play_tap()
		board.clear_editor_board()
	)
	creator_copy_btn.pressed.connect(func():
		AudioFX.play_tap()
		var rc: String = LevelBank.encode_custom_board(board.grid, board.cols, board.rows)
		DisplayServer.clipboard_set(rc)
		_show_temp_tip("Copied Creator Seed %s!" % rc)
	)
	creator_verify_btn.pressed.connect(func():
		AudioFX.play_tap()
		_verify_and_play_creator()
	)
	creator_exit_btn.pressed.connect(func():
		AudioFX.play_tap()
		_exit_creator_mode()
	)

func _build_weekly_modal(df: Font, bf: Font) -> void:
	weekly_card = PanelContainer.new()
	weekly_card.visible = false
	_center_control(weekly_card, 460, 520)
	add_child(weekly_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	weekly_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	weekly_hdr_lbl = Label.new()
	weekly_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weekly_hdr_lbl.add_theme_font_override("font", df)
	weekly_hdr_lbl.add_theme_font_size_override("font_size", 20)
	hdr.add_child(weekly_hdr_lbl)
	weekly_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(weekly_close_btn)

	var sub := Label.new()
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.text = "5 deterministic stages escalating from Warmup to 8×8 Apex. Clear all 5 this week!"
	sub.add_theme_font_override("font", bf)
	sub.add_theme_font_size_override("font_size", 15)
	vb.add_child(sub)

	weekly_list_vb = VBoxContainer.new()
	weekly_list_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	weekly_list_vb.add_theme_constant_override("separation", 8)
	vb.add_child(weekly_list_vb)

func _build_shop_modal(df: Font, bf: Font) -> void:
	shop_card = PanelContainer.new()
	shop_card.visible = false
	_center_control(shop_card, 480, 620)
	add_child(shop_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	shop_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var st := Label.new()
	st.text = "rIQ RATING • RIVALS • ELITE CARD"
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_theme_font_override("font", df)
	st.add_theme_font_size_override("font_size", 19)
	hdr.add_child(st)
	shop_close_btn = _make_btn("✕", 36, 36, 16, df)
	hdr.add_child(shop_close_btn)

	# 3-Tab Switcher
	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 6)
	vb.add_child(tab_hb)
	riq_tab_btns.clear()
	for t_spec in ["MY rIQ CARD", "RIVAL LADDER", "ELITE CARD"]:
		var tb := _make_btn(t_spec, 0, 38, 13, df)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tidx: int = riq_tab_btns.size()
		tb.pressed.connect(func():
			AudioFX.play_tap()
			_switch_riq_tab(tidx)
		)
		tab_hb.add_child(tb)
		riq_tab_btns.append(tb)

	# TAB 0: MY rIQ CARD
	var card_tab := VBoxContainer.new()
	card_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_tab.add_theme_constant_override("separation", 8)
	vb.add_child(card_tab)

	riq_card_canvas = Control.new()
	riq_card_canvas.custom_minimum_size = Vector2(0, 315)
	riq_card_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	riq_card_canvas.draw.connect(_draw_riq_card)
	card_tab.add_child(riq_card_canvas)

	# Unique Player Handle Claim Row
	var handle_hb := HBoxContainer.new()
	handle_hb.add_theme_constant_override("separation", 6)
	card_tab.add_child(handle_hb)
	riq_name_input = _make_input("Set Unique Handle (e.g. RexArrow)", "" if SaveProgress.player_name == "Player" else SaveProgress.player_name, bf, 38.0)
	riq_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riq_name_btn = _make_btn("Claim Name", 112, 38, 13, df)
	riq_name_btn.pressed.connect(func():
		AudioFX.play_tap()
		CloudSync.claim_username(riq_name_input.text)
	)
	handle_hb.add_child(riq_name_input)
	handle_hb.add_child(riq_name_btn)

	var card_act_hb := HBoxContainer.new()
	card_act_hb.add_theme_constant_override("separation", 8)
	card_tab.add_child(card_act_hb)
	riq_share_btn = _make_btn("↗ Share rIQ Card", 0, 44, 15, df)
	riq_share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riq_share_btn.pressed.connect(func():
		AudioFX.play_tap()
		var card_code := RecoilIQ.encode_card_code(_cached_riq_summary)
		var tier_s := str(_cached_riq_summary.get("tier", "Initiate"))
		var my_iq := int(_cached_riq_summary.get("riq", 85))
		var elite_s := "★ ELITE CARD" if MonetizationManager.is_pro() else "Standard Card"
		var ax: Dictionary = _cached_riq_summary.get("axes", {})
		var share_msg := "RECOIL rIQ: %d (%s) [%s]\nLookahead %d | Chains %d | Tempo %d | Endurance %d\nChallenge my card: %s" % [
			my_iq, tier_s, elite_s,
			int(ax.get("lookahead", 0)), int(ax.get("chains", 0)), int(ax.get("tempo", 0)), int(ax.get("endurance", 0)),
			card_code
		]
		DisplayServer.clipboard_set(share_msg)
		riq_share_btn.text = "✓ Copied rIQ Flex!"
		_show_temp_tip("Copied your rIQ Card & %s to clipboard!" % card_code)
	)
	riq_copy_code_btn = _make_btn("Copy RCARD", 120, 44, 13, df)
	riq_copy_code_btn.pressed.connect(func():
		AudioFX.play_tap()
		var c := RecoilIQ.encode_card_code(_cached_riq_summary)
		DisplayServer.clipboard_set(c)
		riq_copy_code_btn.text = "✓ Copied!"
		_show_temp_tip("Copied %s!" % c)
	)
	card_act_hb.add_child(riq_share_btn)
	card_act_hb.add_child(riq_copy_code_btn)

	var card_act_hb2 := HBoxContainer.new()
	card_act_hb2.add_theme_constant_override("separation", 6)
	card_tab.add_child(card_act_hb2)
	cloud_google_btn = _make_btn("G Sign in with Google", 0, 40, 14, df)
	cloud_google_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cloud_google_btn.pressed.connect(func():
		AudioFX.play_tap()
		CloudSync.open_google_signin()
	)
	cloud_toggle_btn = _make_btn("Email", 68, 40, 13, df)
	cloud_toggle_btn.pressed.connect(func():
		AudioFX.play_tap()
		cloud_box.visible = not cloud_box.visible
	)
	var upgrade_cta := _make_btn("★ ELITE", 84, 40, 13, df)
	upgrade_cta.pressed.connect(func():
		AudioFX.play_tap()
		_switch_riq_tab(2)
	)
	card_act_hb2.add_child(cloud_google_btn)
	card_act_hb2.add_child(cloud_toggle_btn)
	card_act_hb2.add_child(upgrade_cta)

	cloud_box = VBoxContainer.new()
	cloud_box.visible = false
	cloud_box.add_theme_constant_override("separation", 5)
	card_tab.add_child(cloud_box)
	cloud_status_lbl = Label.new()
	cloud_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cloud_status_lbl.text = "Send link via email OR sign in with Google at recoilpuzzle.web.app & paste RSYNC- token!"
	cloud_status_lbl.add_theme_font_override("font", bf)
	cloud_status_lbl.add_theme_font_size_override("font_size", 13)
	cloud_box.add_child(cloud_status_lbl)
	var c_em_hb := HBoxContainer.new()
	c_em_hb.add_theme_constant_override("separation", 6)
	cloud_box.add_child(c_em_hb)
	cloud_email_input = _make_input("you@gmail.com", CloudSync.linked_email, bf, 36.0)
	cloud_email_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cloud_send_btn = _make_btn("Send Link", 88, 36, 13, df)
	cloud_send_btn.pressed.connect(func():
		AudioFX.play_tap()
		CloudSync.send_email_otp(cloud_email_input.text)
	)
	var web_open_btn := _make_btn("↗ Web", 74, 36, 13, df)
	InkTheme.apply_paper_button(web_open_btn, 8.0)
	web_open_btn.pressed.connect(func():
		AudioFX.play_tap()
		OS.shell_open(CloudSync.SITE_URL + "/#portal")
	)
	c_em_hb.add_child(cloud_email_input)
	c_em_hb.add_child(cloud_send_btn)
	c_em_hb.add_child(web_open_btn)
	var c_cd_hb := HBoxContainer.new()
	c_cd_hb.add_theme_constant_override("separation", 6)
	cloud_box.add_child(c_cd_hb)
	cloud_code_input = _make_input("RSYNC-... (or blank to Check)", "", bf, 36.0)
	cloud_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cloud_verify_btn = _make_btn("Check / Sync", 112, 36, 13, df)
	cloud_verify_btn.pressed.connect(func():
		AudioFX.play_tap()
		var txt := cloud_code_input.text.strip_edges()
		if txt.begins_with("RSYNC-"):
			CloudSync.import_web_sync_token(txt)
		elif txt.length() >= 6:
			CloudSync.verify_email_otp(txt)
		else:
			CloudSync.check_email_confirmed()
	)
	c_cd_hb.add_child(cloud_code_input)
	c_cd_hb.add_child(cloud_verify_btn)

	# TAB 1: RIVAL LADDER
	var rival_tab := VBoxContainer.new()
	rival_tab.visible = false
	rival_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rival_tab.add_theme_constant_override("separation", 8)
	vb.add_child(rival_tab)

	riq_next_banner = PanelContainer.new()
	rival_tab.add_child(riq_next_banner)
	var nb_vb := VBoxContainer.new()
	nb_vb.add_theme_constant_override("separation", 6)
	riq_next_banner.add_child(nb_vb)
	var nb_hb := HBoxContainer.new()
	nb_hb.add_theme_constant_override("separation", 8)
	nb_vb.add_child(nb_hb)
	_riq_rank_pill_lbl = Label.new()
	_riq_rank_pill_lbl.text = "#1"
	_riq_rank_pill_lbl.add_theme_font_override("font", df)
	_riq_rank_pill_lbl.add_theme_font_size_override("font_size", 18)
	nb_hb.add_child(_riq_rank_pill_lbl)
	riq_next_lbl = Label.new()
	riq_next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riq_next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riq_next_lbl.add_theme_font_override("font", bf)
	riq_next_lbl.add_theme_font_size_override("font_size", 13)
	nb_hb.add_child(riq_next_lbl)
	riq_next_play_btn = _make_btn("▶ Beat", 76, 40, 14, df)
	riq_next_play_btn.pressed.connect(func():
		AudioFX.play_tap()
		var idx: int = int(_cached_rivals_data.get("rec_stage_idx", 0))
		load_campaign_level(idx)
	)
	nb_hb.add_child(riq_next_play_btn)
	var chase_track := ColorRect.new()
	chase_track.custom_minimum_size = Vector2(0, 5)
	chase_track.color = Color(0.5, 0.5, 0.5, 0.25)
	nb_vb.add_child(chase_track)
	_riq_chase_fill = ColorRect.new()
	_riq_chase_fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_riq_chase_fill.color = InkTheme.ACCENT_WARN
	chase_track.add_child(_riq_chase_fill)

	_riq_rivals_scroll = KineticScrollScript.new()
	_riq_rivals_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rival_tab.add_child(_riq_rivals_scroll)
	riq_rivals_vb = VBoxContainer.new()
	riq_rivals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riq_rivals_vb.add_theme_constant_override("separation", 6)
	_riq_rivals_scroll.add_child(riq_rivals_vb)

	var imp_hb := HBoxContainer.new()
	imp_hb.add_theme_constant_override("separation", 6)
	rival_tab.add_child(imp_hb)
	riq_import_input = _make_input("Paste Friend's RCARD-...", "", bf, 40.0)
	riq_import_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riq_import_btn = _make_btn("+ Add", 64, 40, 13, df)
	riq_import_btn.pressed.connect(func():
		AudioFX.play_tap()
		_import_friend_card(riq_import_input.text)
	)
	riq_sync_btn = _make_btn("↻ World", 78, 40, 13, df)
	riq_sync_btn.pressed.connect(func():
		AudioFX.play_tap()
		CloudSync.sync_profile_now()
		CloudSync.fetch_global_ladder()
	)
	imp_hb.add_child(riq_import_input)
	imp_hb.add_child(riq_import_btn)
	imp_hb.add_child(riq_sync_btn)

	# TAB 2: ELITE CARD PASS
	var elite_tab := VBoxContainer.new()
	elite_tab.visible = false
	elite_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	elite_tab.add_theme_constant_override("separation", 9)
	vb.add_child(elite_tab)

	shop_status_lbl = Label.new()
	shop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_status_lbl.add_theme_font_override("font", bf)
	shop_status_lbl.add_theme_font_size_override("font_size", 15)
	elite_tab.add_child(shop_status_lbl)

	var pro_desc := Label.new()
	pro_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pro_desc.text = "ELITE CARD UPGRADES IDENTITY, NEVER FAKE IQ:\n• Obsidian-Gold Foil Card w/ Animated Holographic Sheen\n• Full 4-Axis Cognitive Diamond Radar + Serial Crest\n• Unlimited Solver Hints (Zero Daily Wait)\n• All 10 Ink Paper Themes Unlocked Forever\n• Zero Interstitial Ads Forever"
	pro_desc.add_theme_font_override("font", bf)
	pro_desc.add_theme_font_size_override("font_size", 15)
	elite_tab.add_child(pro_desc)

	shop_pro_btn = _make_btn("★ UNLOCK ELITE CARD — $2.99", 0, 52, 16, df)
	shop_pro_btn.pressed.connect(func():
		AudioFX.play_win()
		MonetizationManager.purchase_pro()
		_refresh_shop_modal()
		_update_hint_button_label()
	)
	elite_tab.add_child(shop_pro_btn)

	shop_pack_btn = _make_btn("✦ Ink Collector Pack (3 Themes) — $0.99", 0, 44, 14, df)
	shop_pack_btn.pressed.connect(func():
		AudioFX.play_tap()
		MonetizationManager.purchase_collector_pack()
		_refresh_shop_modal()
	)
	elite_tab.add_child(shop_pack_btn)

	shop_restore_btn = _make_btn("Restore Purchases", 0, 40, 14, df)
	shop_restore_btn.pressed.connect(func():
		AudioFX.play_tap()
		MonetizationManager.restore_purchases()
		_refresh_shop_modal()
		_show_temp_tip("Purchases refreshed.")
	)
	elite_tab.add_child(shop_restore_btn)

	riq_tab_views = [card_tab, rival_tab, elite_tab]

func _build_prompt_modal(df: Font, bf: Font) -> void:
	prompt_card = PanelContainer.new()
	prompt_card.visible = false
	_center_control(prompt_card, 420, 290)
	add_child(prompt_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	prompt_card.add_child(vb)

	prompt_title_lbl = Label.new()
	prompt_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_title_lbl.add_theme_font_override("font", df)
	prompt_title_lbl.add_theme_font_size_override("font_size", 21)
	vb.add_child(prompt_title_lbl)

	prompt_desc_lbl = Label.new()
	prompt_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_desc_lbl.add_theme_font_override("font", bf)
	prompt_desc_lbl.add_theme_font_size_override("font_size", 16)
	vb.add_child(prompt_desc_lbl)

	prompt_ok_btn = _make_btn("Watch Ad", 0, 46, 16, df)
	prompt_ok_btn.pressed.connect(func():
		AudioFX.play_tap()
		var cb := _prompt_ok_cb
		_close_overlays()
		if cb.is_valid():
			cb.call()
	)
	vb.add_child(prompt_ok_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	prompt_pro_btn = _make_btn("★ ELITE CARD ($2.99)", 0, 42, 14, df)
	prompt_pro_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_pro_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_riq_modal(2)
	)
	prompt_cancel_btn = _make_btn("Not Now", 0, 42, 14, df)
	prompt_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_cancel_btn.pressed.connect(_close_overlays)
	row.add_child(prompt_pro_btn)
	row.add_child(prompt_cancel_btn)

func _build_ad_modal(df: Font, bf: Font) -> void:
	ad_card = PanelContainer.new()
	ad_card.visible = false
	_center_control(ad_card, 400, 260)
	add_child(ad_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	ad_card.add_child(vb)

	ad_title_lbl = Label.new()
	ad_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_title_lbl.add_theme_font_override("font", df)
	ad_title_lbl.add_theme_font_size_override("font_size", 21)
	vb.add_child(ad_title_lbl)

	ad_desc_lbl = Label.new()
	ad_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ad_desc_lbl.add_theme_font_override("font", bf)
	ad_desc_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(ad_desc_lbl)

	ad_claim_btn = _make_btn("Claim Reward", 0, 48, 16, df)
	ad_claim_btn.pressed.connect(func():
		AudioFX.play_tap()
		var k := _ad_kind
		var pl := _ad_placement
		var cb := _ad_cb
		_ad_cb = Callable()
		_close_overlays()
		if k == "rewarded":
			MonetizationManager.complete_rewarded_ad(pl, cb)
		elif cb.is_valid():
			cb.call()
	)
	vb.add_child(ad_claim_btn)

func _center_control(c: Control, w: float, h: float) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5
	c.offset_top = -h * 0.5
	c.offset_bottom = h * 0.5

func _connect_signals() -> void:
	InkTheme.theme_changed.connect(func(_d): _apply_styles())
	board.move_committed.connect(_on_move_committed)
	board.level_cleared.connect(_on_level_cleared)
	board.deadlock_reached.connect(func():
		is_deadlocked = true
		deadlock_bar.visible = true
	)
	board.confetti_burst.connect(_spawn_confetti_overlay)
	board.view_changed.connect(_on_board_view_changed)
	board.replay_finished.connect(func():
		_show_temp_tip("Replay complete!")
	)
	board.editor_grid_changed.connect(_refresh_creator_stats)
	MonetizationManager.hints_changed.connect(func(_r): _update_hint_button_label())
	MonetizationManager.entitlements_changed.connect(func():
		_refresh_shop_modal()
		_refresh_theme_modal_state()
		_apply_styles()
	)
	MonetizationManager.ad_overlay_requested.connect(_open_ad_overlay)
	CloudSync.ladder_updated.connect(func(_l):
		if shop_card.visible and riq_tab_idx == 1:
			_refresh_rivals_tab()
	)
	CloudSync.cloud_save_merged.connect(func():
		_cached_riq_summary = RecoilIQ.compute_player_summary()
		_update_riq_header_btn()
		_refresh_shop_modal()
		_refresh_rivals_tab()
		_show_temp_tip("Cloud Save restored & merged!")
	)
	CloudSync.cloud_status.connect(func(msg: String, _err: bool):
		if cloud_status_lbl != null:
			cloud_status_lbl.text = msg
	)
	CloudSync.auth_changed.connect(func(_ok: bool, _em: String):
		_refresh_cloud_ui()
	)
	CloudSync.username_claimed.connect(func(ok: bool, clean_name: String, msg: String):
		_show_temp_tip(msg)
		if ok:
			if riq_name_input != null:
				riq_name_input.text = clean_name
			if vs_name_input != null:
				vs_name_input.text = clean_name
			_cached_riq_summary = RecoilIQ.compute_player_summary()
			if riq_card_canvas != null:
				riq_card_canvas.queue_redraw()
			_refresh_rivals_tab()
	)

	zoom_out_btn.pressed.connect(func():
		AudioFX.play_tap()
		board.zoom_step(-0.4)
	)
	zoom_fit_btn.pressed.connect(func():
		AudioFX.play_tap()
		board.reset_view()
	)
	zoom_in_btn.pressed.connect(func():
		AudioFX.play_tap()
		board.zoom_step(0.4)
	)

	MultiplayerManager.lobby_updated.connect(_on_mp_lobby_updated)
	MultiplayerManager.match_started.connect(_on_mp_match_started)
	MultiplayerManager.progress_updated.connect(_on_mp_progress_updated)
	MultiplayerManager.connection_status.connect(func(msg: String, _err: bool):
		if vs_status_lbl != null:
			vs_status_lbl.text = msg
		_refresh_vs_modal()
	)
	MultiplayerManager.disconnected.connect(func():
		_refresh_vs_modal()
		_update_vs_bar()
		_apply_styles()
	)

	undo_btn.pressed.connect(func():
		is_deadlocked = false
		undo_btn.scale = Vector2.ONE
		deadlock_bar.visible = false
		board.undo_move()
	)
	restart_btn.pressed.connect(func():
		is_deadlocked = false
		undo_btn.scale = Vector2.ONE
		deadlock_bar.visible = false
		board.restart_level()
	)
	hint_btn.pressed.connect(func():
		if play_mode == PlayMode.VERSUS:
			_show_temp_tip("Hints disabled during VS Race!")
			return
		if board.is_cleared or board.editor_mode:
			return
		if MonetizationManager.can_use_free_hint():
			if board.request_hint():
				MonetizationManager.consume_hint()
				_update_hint_button_label()
		else:
			var has_ads: bool = MonetizationManager.is_native_ads_ready()
			_open_prompt_modal(
				"OUT OF DAILY HINTS",
				"Watch a short rewarded break for +2 Hints, or unlock the ELITE CARD for unlimited hints!" if has_ads else "Ads are paused in Closed Beta — grab +2 Bonus Hints free, or try the ELITE CARD!",
				"▶ +2 Hints (Free Ad)" if has_ads else "▶ +2 Hints (Beta Bonus)",
				func():
					MonetizationManager.request_rewarded_ad("hints", func():
						_update_hint_button_label()
						_show_temp_tip("+2 Hints added! Tap ? HINT again.")
					, "Get +2 free solver hints for any stage.")
			)
	)

	camp_btn.pressed.connect(func():
		AudioFX.play_tap()
		load_campaign_level(mini(current_level_idx, LevelBank.LEVEL_COUNT - 1))
	)
	daily_btn.pressed.connect(func():
		AudioFX.play_tap()
		load_daily_level()
	)
	weekly_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_weekly_modal()
	)
	endless_btn.pressed.connect(func():
		AudioFX.play_tap()
		load_endless_level()
	)
	mega_btn.pressed.connect(func():
		AudioFX.play_tap()
		load_mega_level()
	)
	seed_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_seed_modal()
	)
	copy_seed_btn.pressed.connect(func():
		AudioFX.play_tap()
		_copy_current_seed()
	)

	menu_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_menu_modal()
	)
	menu_close_btn.pressed.connect(_close_overlays)
	settings_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_settings_modal()
	)
	menu_settings_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_settings_modal()
	)
	settings_close_btn.pressed.connect(_close_overlays)
	zen_mode_btn.pressed.connect(func():
		AudioFX.play_tap()
		zen_mode = not zen_mode
		SaveProgress.zen_mode = zen_mode
		SaveProgress.save_data()
		_apply_zen_visibility()
		_apply_styles()
		if zen_mode:
			_close_overlays()
	)
	sfx_btn.pressed.connect(func():
		AudioFX.muted = not AudioFX.muted
		AudioFX.play_tap()
		SaveProgress.save_data()
		_apply_styles()
	)
	_social_yt_btn.pressed.connect(func():
		AudioFX.play_tap()
		OS.shell_open("https://www.youtube.com/results?search_query=RECOIL+The+rIQ")
		_show_temp_tip("Opening YouTube — RECOIL • The rIQ!")
	)
	_social_web_btn.pressed.connect(func():
		AudioFX.play_tap()
		OS.shell_open(CloudSync.SITE_URL)
		_show_temp_tip("Opening recoilpuzzle.web.app!")
	)
	_social_play_btn.pressed.connect(func():
		AudioFX.play_tap()
		OS.shell_open("https://play.google.com/store/apps/details?id=com.undooming.recoil")
		_show_temp_tip("Opening Google Play listing!")
	)
	_social_mail_btn.pressed.connect(func():
		AudioFX.play_tap()
		DisplayServer.clipboard_set("themadbrogrammers@googlegroups.com")
		OS.shell_open("mailto:themadbrogrammers@googlegroups.com")
		_show_temp_tip("Copied themadbrogrammers@googlegroups.com!")
	)
	pro_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_riq_modal(0)
	)
	vs_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_vs_modal()
	)
	levels_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_level_select()
	)
	rules_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_rules_modal()
	)
	music_btn.pressed.connect(func():
		AudioFX.play_tap()
		AudioFX.bgm_enabled = not AudioFX.bgm_enabled
		_apply_styles()
		SaveProgress.save_data()
	)
	theme_btn.pressed.connect(func():
		AudioFX.play_tap()
		_open_theme_modal()
	)

	win_share_btn.pressed.connect(func():
		AudioFX.play_tap()
		_copy_win_share_text()
	)
	win_watch_btn.pressed.connect(func():
		AudioFX.play_tap()
		var seq: Array = board.move_history.duplicate()
		if seq.is_empty() and play_mode == PlayMode.CAMPAIGN:
			seq = SaveProgress.get_best_replay_vectors(current_level_idx)
		if not seq.is_empty():
			_close_overlays()
			board.start_replay(seq)
	)
	win_replay_btn.pressed.connect(func():
		_close_overlays()
		board.restart_level()
	)
	win_next_btn.pressed.connect(func():
		_close_overlays()
		if play_mode == PlayMode.VERSUS:
			if MultiplayerManager.is_in_session() and MultiplayerManager.is_host:
				var sc: String = LevelBank.generate_random_seed_code("hard")
				var pl := LevelBank.get_puzzle_from_seed(sc)
				MultiplayerManager.start_match(sc, RecoilEngine.count_arrows(pl["grid"]))
			else:
				_open_vs_modal()
			return
		MonetizationManager.trigger_post_stage_interstitial(current_level_idx, play_mode, func():
			if play_mode == PlayMode.ENDLESS:
				load_endless_level()
			elif play_mode == PlayMode.MEGA:
				load_mega_level()
			elif play_mode == PlayMode.WEEKLY:
				if weekly_idx + 1 < 5:
					load_weekly_level(weekly_idx + 1, weekly_key)
				else:
					_open_weekly_modal()
			elif play_mode == PlayMode.SEED:
				var sc: String = LevelBank.generate_random_seed_code("extreme" if bool(current_level_data.get("is_extreme", false)) else "hard")
				load_seed_level(sc)
			elif play_mode == PlayMode.DAILY:
				load_campaign_level(mini(current_level_idx, LevelBank.LEVEL_COUNT - 1))
			else:
				var nxt: int = (current_level_idx + 1) % LevelBank.LEVEL_COUNT
				load_campaign_level(nxt)
		)
	)
	select_close_btn.pressed.connect(_close_overlays)
	rules_close_btn.pressed.connect(_close_overlays)
	theme_close_btn.pressed.connect(_close_overlays)
	seed_close_btn.pressed.connect(_close_overlays)
	vs_close_btn.pressed.connect(_close_overlays)
	weekly_close_btn.pressed.connect(_close_overlays)
	shop_close_btn.pressed.connect(_close_overlays)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _any_modal_visible():
			if not ad_card.visible:
				_close_overlays()
			get_viewport().set_input_as_handled()
		elif win_card.visible and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			win_next_btn.pressed.emit()
			get_viewport().set_input_as_handled()
		elif not _any_modal_visible() and not win_card.visible and not board.editor_mode:
			if event.keycode == KEY_Z or event.keycode == KEY_BACKSPACE:
				undo_btn.pressed.emit(); get_viewport().set_input_as_handled()
			elif event.keycode == KEY_R:
				restart_btn.pressed.emit(); get_viewport().set_input_as_handled()
			elif event.keycode == KEY_H:
				hint_btn.pressed.emit(); get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	fx_t += delta
	if fx_mat != null and not dim_rect.visible:
		_fx_shader_accum += delta
		if _fx_shader_accum >= 0.125:
			_fx_shader_accum = 0.0
			fx_mat.set_shader_parameter("time_sec", fx_t)

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			tip_lbl.text = _saved_tip_text
			_apply_zen_visibility()

	if _chapter_whisper_t > 0.0 and _chapter_whisper_lbl != null:
		_chapter_whisper_t = maxf(0.0, _chapter_whisper_t - delta)
		if _chapter_whisper_t <= 0.0:
			_chapter_whisper_lbl.visible = false
		else:
			var a: float = clampf(_chapter_whisper_t / 0.85, 0.0, 1.0)
			var c_ink: Color = InkTheme.INK_SOFT
			_chapter_whisper_lbl.add_theme_color_override("font_color", Color(c_ink.r, c_ink.g, c_ink.b, a))

	if _pending_win_t >= 0.0:
		_pending_win_t -= delta
		if _pending_win_t <= 0.0:
			_pending_win_t = -1.0
			_show_win_modal_now()

	if _timer_running and not dim_rect.visible and not board.editor_mode and not board.is_replaying:
		_run_elapsed_ms = Time.get_ticks_msec() - _run_start_ms
		if absi(_run_elapsed_ms - _last_timer_label_ms) >= 95:
			_last_timer_label_ms = _run_elapsed_ms
			_update_timer_label()

	if ad_card != null and ad_card.visible and _ad_wait_t > 0.0:
		_ad_wait_t = maxf(0.0, _ad_wait_t - delta)
		if _ad_wait_t <= 0.0:
			ad_claim_btn.disabled = false
			ad_claim_btn.text = "Claim Reward ✓" if _ad_kind == "rewarded" else "Continue →"
		else:
			ad_claim_btn.text = "Wait %.1fs..." % _ad_wait_t

	if is_deadlocked and undo_btn != null:
		var p: float = 1.0 + 0.055 * absf(sin(fx_t * 6.5))
		undo_btn.pivot_offset = undo_btn.size * 0.5
		undo_btn.scale = Vector2(p, p)

	if _splash_active and _splash_layer != null:
		var s_dt: float = minf(delta, 0.033)
		_splash_t += s_dt
		if _splash_t >= 0.24 and not _splash_shattered:
			_splash_shattered = true
			_spawn_splash_shards()
		for i in range(_splash_shards.size() - 1, -1, -1):
			var sd: Dictionary = _splash_shards[i]
			sd["pos"] = Vector2(sd["pos"]) + Vector2(sd["vel"]) * s_dt
			sd["vel"] = Vector2(sd["vel"]) * exp(-2.2 * s_dt) + Vector2(0, 140.0) * s_dt
			sd["rot"] = float(sd["rot"]) + float(sd["vrot"]) * s_dt
			sd["life"] = float(sd["life"]) - s_dt
			if float(sd["life"]) <= 0.0:
				_splash_shards.remove_at(i)
		if _splash_t >= 0.94:
			_splash_active = false
			_splash_layer.visible = false
			_splash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			_splash_layer.queue_redraw()

	if shop_card.visible and riq_tab_idx == 0 and riq_card_canvas != null and MonetizationManager.is_pro():
		riq_card_canvas.queue_redraw()

	if not confetti_items.is_empty():
		for i in range(confetti_items.size() - 1, -1, -1):
			var cf: Dictionary = confetti_items[i]
			cf["life"] = float(cf["life"]) - delta
			cf["vel"] = Vector2(cf["vel"]) + Vector2(sin(fx_t * 5.0 + float(i)) * 50.0, 340.0) * delta
			cf["pos"] = Vector2(cf["pos"]) + Vector2(cf["vel"]) * delta
			cf["rot"] = float(cf["rot"]) + float(cf["vrot"]) * delta
			cf["spin"] = float(cf["spin"]) + delta * 11.0
			if float(cf["life"]) <= 0.0:
				confetti_items.remove_at(i)
		confetti_layer.queue_redraw()

func _spawn_confetti_overlay(origin: Vector2, bw: float, bh: float) -> void:
	confetti_items.clear()
	for _i in range(48):
		var ang: float = randf_range(-PI * 0.95, -PI * 0.05)
		var spd: float = randf_range(180.0, 480.0)
		confetti_items.append({
			"pos": origin + Vector2(randf_range(-bw * 0.42, bw * 0.42), randf_range(-bh * 0.25, bh * 0.15)),
			"vel": Vector2(cos(ang) * spd * 0.85, sin(ang) * spd - 90.0),
			"w": randf_range(8.0, 15.0),
			"h": randf_range(4.5, 7.5),
			"rot": randf() * TAU,
			"vrot": randf_range(-8.0, 8.0),
			"spin": randf() * TAU,
			"life": randf_range(1.3, 2.2),
			"filled": (randi() % 3 != 0)
		})
	confetti_layer.queue_redraw()

func _draw_confetti_layer() -> void:
	var ink: Color = InkTheme.INK
	for cf in confetti_items:
		var cp: Vector2 = cf["pos"]
		var cw: float = float(cf["w"]) * absf(cos(float(cf["spin"])))
		var ch: float = float(cf["h"])
		var cr_ang: float = float(cf["rot"])
		var rx := Vector2(cos(cr_ang), sin(cr_ang)) * maxf(2.0, cw * 0.5)
		var ry := Vector2(-sin(cr_ang), cos(cr_ang)) * (ch * 0.5)
		var pts := PackedVector2Array([cp - rx - ry, cp + rx - ry, cp + rx + ry, cp - rx + ry])
		var cal: float = clampf(float(cf["life"]) / 0.6, 0.0, 1.0)
		if bool(cf["filled"]):
			confetti_layer.draw_colored_polygon(pts, Color(ink.r, ink.g, ink.b, cal))
		else:
			var closed := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
			confetti_layer.draw_polyline(closed, Color(ink.r, ink.g, ink.b, cal), 2.0, true)

func _start_splash_intro() -> void:
	if _splash_layer == null:
		return
	_splash_t = 0.0
	_splash_active = true
	_splash_shattered = false
	_splash_shards.clear()
	_splash_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_splash_layer.visible = true
	_splash_layer.queue_redraw()

func _spawn_splash_shards() -> void:
	_splash_shards.clear()
	var c: Vector2 = _splash_layer.size * 0.5
	var g_pos: Vector2 = c + Vector2(36.0, -34.0)
	for i in range(14):
		var a: float = (float(i) / 14.0) * TAU + randf_range(-0.22, 0.22)
		var spd: float = randf_range(160.0, 440.0)
		_splash_shards.append({
			"pos": g_pos + Vector2(cos(a), sin(a)) * randf_range(4.0, 18.0),
			"vel": Vector2(cos(a), sin(a)) * spd + Vector2(95.0, -75.0),
			"sz": randf_range(7.0, 16.0),
			"rot": randf() * TAU,
			"vrot": randf_range(-9.0, 9.0),
			"life": randf_range(0.45, 0.72),
			"crimson": (i % 4 == 0)
		})

func _draw_splash_layer() -> void:
	if _splash_layer == null or not _splash_active:
		return
	var sz: Vector2 = _splash_layer.size
	var c: Vector2 = sz * 0.5
	var fade: float = 1.0 - clampf((_splash_t - 0.72) / 0.22, 0.0, 1.0)
	if fade <= 0.01:
		return

	# Adapt splash BG & logo rim cleanly to Light vs Dark phone/theme mode!
	var use_dark: bool = InkTheme.is_dark
	var bg_base: Color = InkTheme.PAPER
	var paper_col := Color(bg_base.r, bg_base.g, bg_base.b, fade)
	var ink_col := Color(InkTheme.INK.r, InkTheme.INK.g, InkTheme.INK.b, fade)
	var sub_col := Color(InkTheme.INK_MUTED.r, InkTheme.INK_MUTED.g, InkTheme.INK_MUTED.b, fade)
	var crimson_col := Color(0.894, 0.149, 0.125, fade)
	var streak_col := Color(0.95, 0.29, 0.24, fade) if use_dark else ink_col
	var rim_col := Color(0.95, 0.95, 0.92, fade * 0.85)
	var crack_col := Color(1.0, 0.28, 0.22, fade)
	var white_col := Color(1.0, 1.0, 1.0, fade)
	_splash_layer.draw_rect(Rect2(Vector2.ZERO, sz), paper_col, true)

	var ang: float = -0.66 # ~ -38 deg matching icon_adaptive_fg diagonal
	var u := Vector2(cos(ang), sin(ang))

	# 1. Expanding kinetic shockwave on recoil impact (t >= 0.24)
	if _splash_t >= 0.24:
		var rt: float = clampf((_splash_t - 0.24) / 0.36, 0.0, 1.0)
		var ring_r: float = lerpf(24.0, 155.0, 1.0 - pow(1.0 - rt, 2.0))
		var ring_a: float = (1.0 - rt) * 0.55 * fade
		_splash_layer.draw_arc(c + Vector2(36.0, -34.0), ring_r, 0.0, TAU, 36, Color(crimson_col.r, crimson_col.g, crimson_col.b, ring_a), 3.2, true)

	# 2. Obsidian Cracked Glass Tile (intact at t < 0.24, then shatters into flying shards)
	if _splash_t < 0.24:
		var g_pos: Vector2 = c + Vector2(36.0, -34.0)
		_splash_layer.draw_set_transform(g_pos, 0.20, Vector2.ONE)
		var gr := Rect2(-44, -44, 88, 88)
		var g_border := rim_col if use_dark else ink_col
		InkTheme.draw_rounded_box(_splash_layer, gr, 20.0, Color(0.085, 0.095, 0.115, fade), g_border, 2.6, Vector2(4, 5))
		_splash_layer.draw_line(Vector2(-24, 18), Vector2(24, -22), crack_col, 4.0, true)
		_splash_layer.draw_line(Vector2(-2, -1), Vector2(14, 24), crack_col, 3.8, true)
		_splash_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		for sd in _splash_shards:
			var sp: Vector2 = sd["pos"]
			var s_sz: float = float(sd["sz"])
			var s_al: float = clampf(float(sd["life"]) / 0.28, 0.0, 1.0) * fade
			var sc := Color(crimson_col.r, crimson_col.g, crimson_col.b, s_al) if bool(sd["crimson"]) else (Color(0.86, 0.86, 0.82, s_al) if use_dark else Color(0.08, 0.085, 0.10, s_al))
			_splash_layer.draw_set_transform(sp, float(sd["rot"]), Vector2.ONE)
			InkTheme.draw_rounded_box(_splash_layer, Rect2(-s_sz * 0.5, -s_sz * 0.5, s_sz, s_sz), 3.0, sc, Color(0, 0, 0, 0), 0.0)
		_splash_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Crimson Arrow Capsule: holds exact mark pose, cocks back, then blasts off-screen!
	if _splash_t < 0.62:
		var a_pos: Vector2 = c + Vector2(-36.0, 26.0)
		var a_scale := Vector2.ONE
		if _splash_t >= 0.14 and _splash_t < 0.24:
			var ct: float = (_splash_t - 0.14) / 0.10
			a_pos -= u * (18.0 * sin(ct * PI * 0.5))
			a_scale = Vector2(1.0 - 0.08 * ct, 1.0 + 0.08 * ct)
		elif _splash_t >= 0.24:
			var lt: float = clampf((_splash_t - 0.24) / 0.34, 0.0, 1.0)
			var dist: float = -18.0 + (lt * lt) * 620.0
			a_pos += u * dist
			a_scale = Vector2(1.0 + 0.22 * lt, 1.0 - 0.14 * lt)

		# Trailing recoil speed lines behind arrow tail
		var tail_base: Vector2 = a_pos - u * 72.0
		var perp := Vector2(-u.y, u.x)
		for si in [-1, 0, 1]:
			var off := perp * (float(si) * 18.0)
			var line_len: float = 42.0 if _splash_t < 0.24 else 72.0
			if use_dark:
				_splash_layer.draw_line(tail_base + off, tail_base + off - u * line_len, rim_col, 6.0, true)
			_splash_layer.draw_line(tail_base + off, tail_base + off - u * line_len, streak_col, 3.8, true)

		_splash_layer.draw_set_transform(a_pos, ang + PI * 0.5, a_scale)
		var ar := Rect2(-54, -54, 108, 108)
		InkTheme.draw_rounded_box(_splash_layer, ar, 28.0, crimson_col, rim_col if use_dark else ink_col, 3.6 if use_dark else 5.5, Vector2(5, 7))
		# Crisp Up-Arrow (rotated into canvas diagonal direction)
		_splash_layer.draw_line(Vector2(0, 22), Vector2(0, -22), white_col, 9.0, true)
		_splash_layer.draw_line(Vector2(-20, -4), Vector2(0, -24), white_col, 9.0, true)
		_splash_layer.draw_line(Vector2(20, -4), Vector2(0, -24), white_col, 9.0, true)
		_splash_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Crisp Kinetic RECOIL Typography Reveal after impact
	if _splash_t >= 0.26:
		var tt: float = clampf((_splash_t - 0.26) / 0.22, 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - tt, 3.0)
		var t_alpha: float = ease_t * fade
		var title_y: float = c.y + 18.0 - 14.0 * ease_t
		var df := InkTheme.display_font
		var bf := InkTheme.body_font
		_splash_layer.draw_string(df, Vector2(0, title_y), "RECOIL", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 54, Color(ink_col.r, ink_col.g, ink_col.b, t_alpha))
		var bar_w: float = 84.0 * ease_t
		_splash_layer.draw_line(Vector2(c.x - bar_w * 0.5, title_y + 10.0), Vector2(c.x + bar_w * 0.5, title_y + 10.0), Color(crimson_col.r, crimson_col.g, crimson_col.b, t_alpha), 4.0, true)
		_splash_layer.draw_string(bf, Vector2(0, title_y + 34.0), "1 LAW  •  EQUAL & OPPOSITE", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 15, Color(sub_col.r, sub_col.g, sub_col.b, t_alpha))

func load_campaign_level(idx: int) -> void:
	play_mode = PlayMode.CAMPAIGN
	current_level_idx = clampi(idx, 0, LevelBank.LEVEL_COUNT - 1)
	current_level_data = LevelBank.get_level(current_level_idx)
	_setup_loaded_board()

func load_daily_level(date_override: String = "") -> void:
	play_mode = PlayMode.DAILY
	daily_date_key = date_override if not date_override.is_empty() else LevelBank.get_daily_date_key()
	current_level_data = LevelBank.get_daily_puzzle(daily_date_key)
	_setup_loaded_board()
	if date_override.is_empty() and SaveProgress.is_streak_at_risk(daily_date_key):
		_open_prompt_modal(
			"STREAK AT RISK!",
			"Protect your %d-day Daily Streak before solving today's board!" % SaveProgress.daily_streak,
			"❄ Save Streak (Free Ad)" if MonetizationManager.is_native_ads_ready() else "❄ Save Streak (Beta Bonus)",
			func():
				MonetizationManager.request_rewarded_ad("streak_saver", func():
					_update_stats_label(board.moves_used, RecoilEngine.count_arrows(board.grid))
					_show_temp_tip("Streak Frozen! Solve today's Daily to extend Streak #%d!" % (SaveProgress.daily_streak + 1))
				, "Watch a quick break to save your Daily Streak.")
		)

func load_weekly_level(idx: int = 0, week_override: String = "") -> void:
	play_mode = PlayMode.WEEKLY
	weekly_key = week_override if not week_override.is_empty() else LevelBank.get_current_week_key()
	weekly_idx = clampi(idx, 0, 4)
	var pack := LevelBank.get_weekly_pack(weekly_key)
	if weekly_idx < pack.size():
		current_level_data = pack[weekly_idx]
		_setup_loaded_board()

func load_endless_level() -> void:
	play_mode = PlayMode.ENDLESS
	current_level_data = LevelBank.get_endless_puzzle(endless_streak)
	_setup_loaded_board()

func load_mega_level() -> void:
	play_mode = PlayMode.MEGA
	current_level_data = LevelBank.get_mega_puzzle(mega_idx)
	_setup_loaded_board()

func _on_board_view_changed(z: float, z_enabled: bool) -> void:
	if zoom_hud == null:
		return
	zoom_hud.visible = z_enabled
	if z_enabled:
		zoom_fit_btn.text = "⌖ Fit" if z <= 1.02 else "%.1f×" % z
		zoom_out_btn.disabled = (z <= 1.02)
		zoom_in_btn.disabled = (z >= 3.15)

func load_seed_level(code: String) -> void:
	play_mode = PlayMode.SEED
	current_level_data = LevelBank.get_puzzle_from_seed(code)
	var clean_c: String = str(current_level_data.get("share_code", code.strip_edges().to_upper()))
	SaveProgress.add_recent_seed(clean_c)
	_setup_loaded_board()

func _on_mp_match_started(seed_code: String) -> void:
	play_mode = PlayMode.VERSUS
	current_level_data = LevelBank.get_puzzle_from_seed(seed_code)
	current_level_data["title"] = "VS • %s" % str(current_level_data.get("share_code", seed_code))
	_setup_loaded_board()

func _setup_loaded_board() -> void:
	_close_overlays()
	is_deadlocked = false
	dock.visible = true
	creator_dock.visible = false
	undo_btn.scale = Vector2.ONE
	deadlock_bar.visible = false
	board.load_level_data(current_level_data)
	board.show_tutorial_hand = (play_mode == PlayMode.CAMPAIGN and current_level_idx == 0)
	board.tutorial_cell = Vector2i(1, 2)
	current_seed_code = str(current_level_data.get("share_code", ""))
	level_name_lbl.text = str(current_level_data["title"])
	_saved_tip_text = str(current_level_data.get("tip", "Tap an arrow backed by another block!"))
	tip_lbl.text = _saved_tip_text
	_toast_timer = 0.0
	var ch_str: String = str(current_level_data.get("chapter", ""))
	if play_mode == PlayMode.CAMPAIGN and not ch_str.is_empty() and ch_str != _last_whisper_ch:
		_last_whisper_ch = ch_str
		if _chapter_whisper_lbl != null:
			_chapter_whisper_lbl.text = "—  %s  —" % ch_str.to_upper()
			_chapter_whisper_lbl.visible = true
			_chapter_whisper_t = 2.6
	_apply_zen_visibility()
	hint_btn.disabled = (play_mode == PlayMode.VERSUS)
	_update_hint_button_label()
	_run_start_ms = Time.get_ticks_msec()
	_run_elapsed_ms = 0
	_last_timer_label_ms = -1
	_timer_running = true
	_stage_riq_profile = RecoilIQ.compute_stage_profile(current_level_data)
	_update_timer_label()
	_update_stats_label(0, RecoilEngine.count_arrows(board.grid))
	_update_vs_bar()
	_apply_styles()

static func _format_ms(ms: int) -> String:
	var tenths: int = (ms / 100) % 10
	var tot_s: int = ms / 1000
	var secs: int = tot_s % 60
	var mins: int = tot_s / 60
	return "%02d:%02d.%d" % [mins, secs, tenths]

func _update_timer_label() -> void:
	if timer_lbl == null:
		return
	var txt := _format_ms(_run_elapsed_ms)
	if not _stage_riq_profile.is_empty():
		var t_iq: int = int(_stage_riq_profile.get("iq_target", 90))
		var t_s: float = float(_stage_riq_profile.get("target_time_ms", 10000)) / 1000.0
		txt += " • %d rIQ ≤%.1fs" % [t_iq, t_s]
	timer_lbl.text = txt

func _update_hint_button_label() -> void:
	if hint_btn == null:
		return
	if MonetizationManager.is_pro():
		hint_btn.text = "? HINT ∞"
	else:
		hint_btn.text = "? HINT (%d)" % MonetizationManager.get_hints_remaining()

func _enter_creator_mode() -> void:
	_close_overlays()
	is_deadlocked = false
	deadlock_bar.visible = false
	_timer_running = false
	dock.visible = false
	creator_dock.visible = true
	_creator_tool_idx = 0
	board.editor_tool = {"type": "arrow", "dir": RecoilEngine.DIR_RIGHT, "charges": 1}
	board.set_editor_mode(true, _creator_size, false)
	level_name_lbl.text = "Creator Studio (%d×%d)" % [_creator_size, _creator_size]
	current_seed_code = LevelBank.encode_custom_board(board.grid, board.cols, board.rows)
	extreme_badge.visible = false
	par_badge_lbl.visible = false
	_saved_tip_text = "Tap grid to place/rotate tiles! Then tap Verify & Play."
	tip_lbl.text = _saved_tip_text
	_refresh_creator_stats()
	_refresh_creator_dock()

func _exit_creator_mode() -> void:
	board.set_editor_mode(false)
	load_campaign_level(mini(current_level_idx, LevelBank.LEVEL_COUNT - 1))

func _refresh_creator_stats() -> void:
	if not board.editor_mode:
		return
	current_seed_code = LevelBank.encode_custom_board(board.grid, board.cols, board.rows)
	var arr_c: int = RecoilEngine.count_arrows(board.grid)
	stats_lbl.text = "Creator %d×%d  •  Arrows: %d" % [board.cols, board.rows, arr_c]
	timer_lbl.text = "STUDIO"
	copy_seed_btn.text = "↗ RCUST"

func _refresh_creator_dock() -> void:
	for i in range(creator_tool_btns.size()):
		if i == _creator_tool_idx:
			InkTheme.apply_ink_button(creator_tool_btns[i], 8.0)
		else:
			InkTheme.apply_paper_button(creator_tool_btns[i], 8.0)
	for ab in [creator_size_btn, creator_clear_btn, creator_copy_btn, creator_exit_btn]:
		InkTheme.apply_paper_button(ab, 8.0)
	InkTheme.apply_ink_button(creator_verify_btn, 8.0)

func _verify_and_play_creator() -> void:
	if RecoilEngine.count_arrows(board.grid) == 0:
		_show_temp_tip("Place at least 2 Arrows first!")
		AudioFX.play_dud()
		return
	var rc: String = LevelBank.encode_custom_board(board.grid, board.cols, board.rows)
	var decoded := LevelBank.decode_custom_board(rc)
	if not bool(decoded.get("solvable", false)):
		_show_temp_tip("Board has no legal clear yet! Check runway & rear traction.")
		AudioFX.play_dud()
		return
	load_seed_level(rc)
	_show_temp_tip("Verified Solvable in Par %d! Seed: %s" % [int(decoded["par"]), rc])

func _show_temp_tip(msg: String) -> void:
	tip_lbl.text = msg
	_toast_timer = 2.4
	if tip_banner != null:
		tip_banner.visible = true

func _apply_zen_visibility() -> void:
	var hide_hud: bool = zen_mode and not (board != null and board.editor_mode)
	if stats_h != null:
		stats_h.visible = not hide_hud
	if tip_banner != null:
		tip_banner.visible = (not hide_hud) or (_toast_timer > 0.0)

func _draw_settings_icon() -> void:
	if _settings_icon_ctrl == null:
		return
	var c: Vector2 = _settings_icon_ctrl.size * 0.5
	var col: Color = InkTheme.INK
	for ti in range(8):
		var ang: float = float(ti) * TAU / 8.0
		var u := Vector2(cos(ang), sin(ang))
		_settings_icon_ctrl.draw_line(c + u * 6.0, c + u * 9.8, col, 2.7, true)
	_settings_icon_ctrl.draw_arc(c, 5.8, 0.0, TAU, 24, col, 2.5, true)
	_settings_icon_ctrl.draw_circle(c, 2.0, col)

func _open_menu_modal() -> void:
	_close_overlays()
	_style_container_labels(menu_card)
	_apply_styles()
	dim_rect.visible = true
	menu_card.visible = true
	_pop_modal(menu_card)
	board.idle_fx_paused = true

func _open_settings_modal() -> void:
	_close_overlays()
	_style_container_labels(settings_card)
	_apply_styles()
	if _settings_scroll != null:
		_settings_scroll.scroll_vertical = 0
		if _settings_scroll.has_method("prepare_children"):
			_settings_scroll.prepare_children()
	dim_rect.visible = true
	settings_card.visible = true
	_pop_modal(settings_card)
	board.idle_fx_paused = true

func _copy_current_seed() -> void:
	if current_seed_code.is_empty():
		return
	DisplayServer.clipboard_set(current_seed_code)
	_show_temp_tip("Seed %s copied! Share it with a friend via Seed." % current_seed_code)

func _copy_win_share_text() -> void:
	var moves: int = board.moves_used
	var par: int = board.par_moves
	var stars: int = 3 if moves <= par else (2 if moves <= par + 2 else 1)
	var star_txt := "★".repeat(stars) + "☆".repeat(3 - stars)
	var emoji_grid: String = board.get_emoji_grid_string()
	var time_s: String = _format_ms(_run_elapsed_ms)
	var mode_label := str(current_level_data.get("title", "Puzzle"))
	if play_mode == PlayMode.DAILY:
		mode_label = "Daily Challenge (EXTREME)" if bool(current_level_data.get("is_extreme", false)) else "Daily Challenge"
	elif play_mode == PlayMode.MEGA:
		mode_label = "Mega %dx%d Board" % [int(current_level_data.get("cols", 10)), int(current_level_data.get("rows", 10))]
	elif play_mode == PlayMode.ENDLESS:
		mode_label = "Endless Run #%d" % endless_streak
	var efficiency_txt: String = "Optimal Moves (%d/%d)" % [moves, par] if moves <= par else "%d moves (Best possible: %d)" % [moves, par]
	var hint_txt: String = "No Hints" if not board.hint_used_in_run else "With Hints"
	var lines: PackedStringArray = [
		"RECOIL • %s" % mode_label,
		"%s • %s • %s" % [efficiency_txt, time_s, star_txt]
	]
	if not emoji_grid.is_empty():
		lines.append("%s  (%s)" % [emoji_grid, hint_txt])
	if not current_seed_code.is_empty():
		lines.append("Try this exact board → Seed: %s | recoilpuzzle.web.app" % current_seed_code)
	DisplayServer.clipboard_set("\n".join(lines))
	win_share_btn.text = "✓ Copied Result!"
	_show_temp_tip("Copied stage result & Seed %s to clipboard!" % current_seed_code)

func _on_move_committed(moves: int, arrows_left: int, _label: String) -> void:
	is_deadlocked = false
	undo_btn.scale = Vector2.ONE
	deadlock_bar.visible = false
	_update_stats_label(moves, arrows_left)
	if play_mode == PlayMode.VERSUS:
		MultiplayerManager.send_progress(arrows_left, moves, arrows_left == 0)

func _update_stats_label(moves: int, arrows_left: int) -> void:
	var par: int = int(current_level_data.get("par", 1))
	var chap: String = str(current_level_data.get("chapter", ""))
	var is_ext: bool = bool(current_level_data.get("is_extreme", false))
	extreme_badge.visible = is_ext
	copy_seed_btn.text = "↗ %s" % current_seed_code if current_seed_code.length() <= 11 else "↗ Seed"

	if play_mode == PlayMode.ENDLESS and SaveProgress.endless_par_streak >= 2:
		par_badge_lbl.visible = true
		par_badge_lbl.text = "PAR ×%d" % SaveProgress.endless_par_streak
	elif play_mode == PlayMode.DAILY and SaveProgress.daily_streak > 0:
		par_badge_lbl.visible = true
		par_badge_lbl.text = "STREAK %d" % SaveProgress.daily_streak
	else:
		par_badge_lbl.visible = false

	if not chap.is_empty():
		stats_lbl.text = "%s  •  Moves: %d / Par %d  •  Left: %d" % [chap, moves, par, arrows_left]
	else:
		stats_lbl.text = "Moves: %d / Par %d  •  Left: %d" % [moves, par, arrows_left]

func _on_level_cleared(moves: int, par: int) -> void:
	_timer_running = false
	_run_elapsed_ms = maxi(100, Time.get_ticks_msec() - _run_start_ms)
	_update_timer_label()
	var stars: int = 3 if moves <= par else (2 if moves <= par + 2 else 1)
	var star_str := ""
	for i in range(3):
		star_str += "★ " if i < stars else "☆ "
	var is_ext: bool = bool(current_level_data.get("is_extreme", false))
	win_share_btn.text = "↗ Share Result"
	var replay_seq: Array = board.move_history.duplicate()
	if replay_seq.is_empty() and play_mode == PlayMode.CAMPAIGN:
		replay_seq = SaveProgress.get_best_replay_vectors(current_level_idx)
	win_watch_btn.visible = not replay_seq.is_empty() and not board.is_replaying

	if play_mode == PlayMode.VERSUS:
		MultiplayerManager.send_progress(0, moves, true)
		_refresh_vs_win_modal(moves, par, star_str)
	elif play_mode == PlayMode.ENDLESS:
		endless_streak += 1
		SaveProgress.endless_cleared += 1
		SaveProgress.endless_best_streak = maxi(SaveProgress.endless_best_streak, endless_streak)
		if moves <= par:
			SaveProgress.endless_par_streak += 1
			SaveProgress.endless_best_par_streak = maxi(SaveProgress.endless_best_par_streak, SaveProgress.endless_par_streak)
		else:
			SaveProgress.endless_par_streak = 0
		SaveProgress.save_data()
		win_title_lbl.text = "STREAK #%d CLEAR!" % endless_streak
		win_stars_lbl.text = star_str.strip_edges()
		var par_line := ("PAR STREAK ×%d!" % SaveProgress.endless_par_streak) if SaveProgress.endless_par_streak >= 2 else ("Best Streak: %d • Best Par Chain: ×%d" % [SaveProgress.endless_best_streak, SaveProgress.endless_best_par_streak])
		win_detail_lbl.text = "Solved in %d moves (Par %d) • %s\n%s" % [moves, par, _format_ms(_run_elapsed_ms), par_line]
		win_next_btn.text = "NEXT ENDLESS →"
	elif play_mode == PlayMode.WEEKLY:
		SaveProgress.record_weekly_clear(weekly_key, weekly_idx, moves)
		var cleared_cnt: int = SaveProgress.get_weekly_cleared_count(weekly_key)
		win_title_lbl.text = "WEEKLY %d/5 CLEAR!" % (weekly_idx + 1)
		win_stars_lbl.text = star_str.strip_edges()
		win_detail_lbl.text = "Week %s (%d/5 Done) • %s\nMoves: %d (Par %d)" % [weekly_key, cleared_cnt, _format_ms(_run_elapsed_ms), moves, par]
		win_next_btn.text = "WEEKLY #%d →" % (weekly_idx + 2) if weekly_idx + 1 < 5 else "WEEKLY SUMMARY →"
	elif play_mode == PlayMode.MEGA:
		mega_idx += 1
		win_title_lbl.text = "MEGA CLEAR!"
		win_stars_lbl.text = star_str.strip_edges()
		win_detail_lbl.text = "%dx%d Gauntlet • %s\nMoves: %d (Par %d)" % [
			int(current_level_data["cols"]), int(current_level_data["rows"]), _format_ms(_run_elapsed_ms), moves, par
		]
		win_next_btn.text = "NEXT MEGA →"
	elif play_mode == PlayMode.DAILY:
		var under_par: bool = SaveProgress.record_daily_clear(daily_date_key, moves, par, is_ext)
		win_title_lbl.text = "DAILY CLEAR!"
		win_stars_lbl.text = star_str.strip_edges()
		var d_msg := "OPTIMAL PAR! Daily Streak: %d" % SaveProgress.daily_streak if under_par else "Cleared! Daily Streak: %d (Best: %d)" % [SaveProgress.daily_streak, SaveProgress.daily_best_streak]
		if is_ext:
			d_msg = "EXTREME • " + d_msg + " (%d Extreme Clears)" % SaveProgress.daily_extreme_cleared
		win_detail_lbl.text = "Moves: %d (Par %d) • %s\n%s" % [moves, par, _format_ms(_run_elapsed_ms), d_msg]
		win_next_btn.text = "BACK TO STAGES →"
	elif play_mode == PlayMode.SEED:
		win_title_lbl.text = "SEED CLEAR!"
		win_stars_lbl.text = star_str.strip_edges()
		var s_tag := "EXTREME • " if is_ext else ""
		win_detail_lbl.text = "%sSeed %s • %s\nMoves: %d (Par %d)" % [s_tag, current_seed_code, _format_ms(_run_elapsed_ms), moves, par]
		win_next_btn.text = "ROLL NEW SEED →"
	else:
		var iq_eval := RecoilIQ.evaluate_clear_iq(current_level_data, moves, _run_elapsed_ms, board.hint_used_in_run)
		var earned_iq: int = int(iq_eval["earned_iq"])
		SaveProgress.record_level_clear(current_level_idx, stars, moves, _run_elapsed_ms, board.move_history, not board.hint_used_in_run, earned_iq)
		var sum_after := RecoilIQ.compute_player_summary()
		var riv_after := RecoilIQ.get_rivals_and_target(sum_after, CloudSync.cached_ladder)
		win_title_lbl.text = "STAGE %02d CLEAR!" % (current_level_idx + 1)
		win_stars_lbl.text = star_str.strip_edges()
		var rank_msg := "Stage rIQ: %d (%s)  •  Your rIQ: %d (%s)" % [earned_iq, str(iq_eval["grade_label"]), int(sum_after["riq"]), str(sum_after["tier"])]
		var nr: Dictionary = riv_after.get("next_rival", {})
		var riv_line := ("Next Rival: %s (%d rIQ)" % [str(nr["name"]), int(nr["riq"])]) if not nr.is_empty() else "Rank #1 on Ladder!"
		win_detail_lbl.text = "Moves: %d (Par %d) • ⏱ %s\n%s\n%s" % [moves, par, _format_ms(_run_elapsed_ms), rank_msg, riv_line]
		win_next_btn.text = "STAGE %02d →" % (current_level_idx + 2) if current_level_idx + 1 < LevelBank.LEVEL_COUNT else "ENDLESS MODE →"

	_cached_riq_summary = RecoilIQ.compute_player_summary()
	_update_riq_header_btn()
	CloudSync.request_sync_soon(1.2)
	_pending_win_t = 0.36

func _show_win_modal_now() -> void:
	dim_rect.visible = true
	win_card.visible = true
	_pop_modal(win_card)
	board.idle_fx_paused = true

func _pop_modal(card: Control) -> void:
	if card == null:
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.92, 0.92)
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _refresh_vs_win_modal(moves: int, par: int, star_str: String) -> void:
	var ranked: Array[Dictionary] = MultiplayerManager.get_ranked_players()
	var lines: PackedStringArray = ["Seed %s (Par %d) • Your Moves: %d" % [current_seed_code, par, moves]]
	for i in range(ranked.size()):
		var p: Dictionary = ranked[i]
		var tag := " (You)" if int(p["id"]) == MultiplayerManager.local_id else ""
		if bool(p["finished"]):
			var sec: float = float(p["finish_ms"]) / 1000.0
			lines.append("#%d %s%s — %d mv (%.1fs)" % [i + 1, str(p["name"]), tag, int(p["moves"]), sec])
		else:
			lines.append("#%d %s%s — %d left (%d mv)" % [i + 1, str(p["name"]), tag, int(p["arrows_left"]), int(p["moves"])])
	var won: bool = (not ranked.is_empty() and int(ranked[0]["id"]) == MultiplayerManager.local_id)
	win_title_lbl.text = "RACE VICTORY!" if won else "RACE FINISHED!"
	win_stars_lbl.text = star_str.strip_edges()
	win_detail_lbl.text = "\n".join(lines)
	win_next_btn.text = "REMATCH →" if MultiplayerManager.is_host else "LOBBY →"

func _on_mp_lobby_updated() -> void:
	_refresh_vs_modal()
	_update_vs_bar()
	_apply_styles()

func _on_mp_progress_updated() -> void:
	_update_vs_bar()
	if win_card.visible and play_mode == PlayMode.VERSUS:
		var moves: int = board.moves_used
		var par: int = board.par_moves
		var stars: int = 3 if moves <= par else (2 if moves <= par + 2 else 1)
		var star_str := ""
		for i in range(3):
			star_str += "★ " if i < stars else "☆ "
		_refresh_vs_win_modal(moves, par, star_str)

func _update_vs_bar() -> void:
	if play_mode != PlayMode.VERSUS or not MultiplayerManager.is_in_session():
		vs_bar.visible = false
		return
	vs_bar.visible = true
	var ranked: Array[Dictionary] = MultiplayerManager.get_ranked_players()
	var parts: PackedStringArray = []
	for i in range(ranked.size()):
		var p: Dictionary = ranked[i]
		var nm: String = str(p["name"])
		if int(p["id"]) == MultiplayerManager.local_id:
			nm += "*"
		if bool(p["finished"]):
			parts.append("%d.%s:CLEAR(%dm)" % [i + 1, nm, int(p["moves"])])
		else:
			parts.append("%d.%s:%dleft" % [i + 1, nm, int(p["arrows_left"])])
	vs_bar_lbl.text = "RACE: " + "  |  ".join(parts)

func _handle_seed_input_action(act: String) -> void:
	if seed_input == null:
		return
	AudioFX.play_tap()
	if act == "paste":
		var clip: String = DisplayServer.clipboard_get().strip_edges()
		if not clip.is_empty():
			if seed_input.has_selection():
				seed_input.delete_selection()
			seed_input.insert_text_at_caret(clip)
			seed_status_lbl.text = "Pasted from clipboard."
		else:
			seed_status_lbl.text = "Clipboard is empty."
	elif act == "cut":
		var txt: String = seed_input.get_selected_text() if seed_input.has_selection() else seed_input.text
		if not txt.is_empty():
			DisplayServer.clipboard_set(txt)
			if seed_input.has_selection():
				seed_input.delete_selection()
			else:
				seed_input.text = ""
			seed_status_lbl.text = "Cut '%s' to clipboard." % txt
	elif act == "copy":
		var txt: String = seed_input.get_selected_text() if seed_input.has_selection() else seed_input.text
		if not txt.is_empty():
			DisplayServer.clipboard_set(txt)
			seed_status_lbl.text = "Copied '%s' to clipboard." % txt
	elif act == "all":
		seed_input.select_all()
	elif act == "clear":
		seed_input.text = ""
	seed_input.grab_focus()

func _open_level_select() -> void:
	_close_overlays()
	var total_s: int = SaveProgress.get_total_stars()
	select_stars_lbl.text = "STAGES • ★ %d / %d" % [total_s, LevelBank.LEVEL_COUNT * 3]

	var cont_idx: int = mini(SaveProgress.highest_unlocked, LevelBank.LEVEL_COUNT - 1)
	var cont_lvl: Dictionary = LevelBank.get_level(cont_idx)
	_select_continue_btn.text = "▶ CONTINUE: STAGE %02d — %s" % [cont_idx + 1, str(cont_lvl.get("title", "")).to_upper()]
	InkTheme.apply_ink_button(_select_continue_btn, 11.0)

	var target_ch: int = 0
	var active_idx: int = current_level_idx if play_mode == PlayMode.CAMPAIGN else cont_idx
	for ci in range(CHAPTER_RANGES.size()):
		if active_idx >= int(CHAPTER_RANGES[ci]["start"]) and active_idx <= int(CHAPTER_RANGES[ci]["end"]):
			target_ch = ci
			break
	_render_select_chapter(target_ch)

	dim_rect.visible = true
	select_card.visible = true
	_pop_modal(select_card)
	board.idle_fx_paused = true

func _render_select_chapter(ci: int) -> void:
	_select_ch_idx = clampi(ci, 0, CHAPTER_RANGES.size() - 1)
	var ch: Dictionary = CHAPTER_RANGES[_select_ch_idx]
	var s_idx: int = int(ch["start"])
	var e_idx: int = int(ch["end"])
	var ch_subs: Array[String] = [
		"Newton pairs & core launches",
		"Fixed Steel anchors (#)",
		"One-hit Fragile Glass (X)",
		"Two-shot 180° flips (2×)",
		"4-way Bomb blasts (*)",
		"90° Rotator Gears (↻/↺)",
		"Two-hit Reinforced Ice (2)",
		"Paired Quantum Portals (A↔A)"
	]

	for ti in range(_select_tab_btns.size()):
		var tb: Button = _select_tab_btns[ti]
		if ti == _select_ch_idx:
			InkTheme.apply_ink_button(tb, 8.0)
		else:
			InkTheme.apply_paper_button(tb, 8.0)

	var ch_stars: int = 0
	var ch_max: int = (e_idx - s_idx + 1) * 3
	for i in range(s_idx, e_idx + 1):
		ch_stars += int(SaveProgress.level_stars.get(str(i), 0))

	_select_ch_title_lbl.text = str(ch["name"]).to_upper()
	_select_ch_title_lbl.add_theme_color_override("font_color", InkTheme.INK)
	_select_ch_sub_lbl.text = ch_subs[_select_ch_idx] if _select_ch_idx < ch_subs.size() else ""
	_select_ch_sub_lbl.add_theme_color_override("font_color", InkTheme.INK_MUTED)
	_select_ch_stars_lbl.text = "★ %d / %d" % [ch_stars, ch_max]
	_select_ch_stars_lbl.add_theme_color_override("font_color", InkTheme.INK)
	var ratio: float = clampf(float(ch_stars) / float(maxi(1, ch_max)), 0.0, 1.0)
	_select_ch_fill.anchor_right = maxf(0.03, ratio) if ch_stars > 0 else 0.0
	_select_ch_fill.color = InkTheme.ACCENT_WARN if ch_stars >= ch_max else InkTheme.INK

	for c in _select_cards_grid.get_children():
		_select_cards_grid.remove_child(c)
		c.queue_free()
	_select_btns.clear()

	for i in range(s_idx, e_idx + 1):
		var unlocked: bool = (i <= SaveProgress.highest_unlocked)
		var earned: int = int(SaveProgress.level_stars.get(str(i), 0))
		var lvl_d: Dictionary = LevelBank.get_level(i)
		var raw_t: String = str(lvl_d.get("title", "Stage %02d" % (i + 1)))
		var dot_pos: int = raw_t.find("•")
		var clean_t: String = raw_t.substr(dot_pos + 1).strip_edges() if dot_pos >= 0 else raw_t
		var par_n: int = int(lvl_d.get("par", 1))
		var is_cur: bool = (i == current_level_idx and play_mode == PlayMode.CAMPAIGN)
		var is_frontier: bool = (i == SaveProgress.highest_unlocked)
		var stars_s: String = ("★".repeat(earned) + "☆".repeat(3 - earned)) if earned > 0 else ("NEXT" if is_frontier else ("READY" if unlocked else "LOCKED"))

		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", InkTheme.display_font)
		b.add_theme_font_size_override("font_size", 13)
		b.clip_text = true
		b.disabled = not unlocked
		b.text = "%02d  •  %s\n%s   |   Best: %d" % [i + 1, clean_t, stars_s, par_n]
		if is_cur:
			InkTheme.apply_ink_button(b, 10.0)
		elif is_frontier and unlocked:
			InkTheme.apply_warn_button(b, 10.0, false)
		else:
			InkTheme.apply_paper_button(b, 10.0)
		var idx: int = i
		b.pressed.connect(func():
			AudioFX.play_tap()
			load_campaign_level(idx)
		)
		_select_cards_grid.add_child(b)
		_select_btns.append(b)

	if _select_scroll != null:
		_select_scroll.scroll_vertical = 0
		if _select_scroll.has_method("prepare_children"):
			_select_scroll.prepare_children()

func _load_rules_lesson(idx: int) -> void:
	if _rules_lessons.is_empty():
		_rules_lessons = LevelBank.get_guide_lessons()
	_rules_lesson_idx = clampi(idx, 0, maxi(0, _rules_lessons.size() - 1))
	if _rules_lesson_idx < _rules_lessons.size():
		var ld: Dictionary = _rules_lessons[_rules_lesson_idx]
		_rules_lesson_title_lbl.text = str(ld["title"])
		_rules_lesson_desc_lbl.text = str(ld["desc"])
		_rules_status_lbl.text = "Tap the sandbox board below to try it live!"
		if rules_board != null:
			rules_board.load_level_data(ld["level"])
			rules_board.idle_fx_paused = false
	_refresh_rules_ui_state()

func _refresh_rules_ui_state() -> void:
	var mastered_cnt: int = SaveProgress.guide_mastered.size()
	if _rules_prog_lbl != null:
		_rules_prog_lbl.text = "%d/%d Tried" % [mastered_cnt, _rules_lessons.size()]
	for i in range(_rules_tab_btns.size()):
		if i >= _rules_lessons.size():
			break
		var tb: Button = _rules_tab_btns[i]
		var ld: Dictionary = _rules_lessons[i]
		var is_done: bool = SaveProgress.guide_mastered.has(str(ld["id"]))
		tb.text = ("✓ " + str(ld["tab"])) if is_done else str(ld["tab"])
		if i == _rules_lesson_idx:
			InkTheme.apply_ink_button(tb, 8.0)
		else:
			InkTheme.apply_paper_button(tb, 8.0)
	if _rules_next_btn != null:
		if rules_board != null and rules_board.is_cleared:
			InkTheme.apply_ink_button(_rules_next_btn, 10.0)
		else:
			InkTheme.apply_paper_button(_rules_next_btn, 10.0)

func _open_rules_modal(start_idx: int = -1) -> void:
	_close_overlays()
	_style_container_labels(rules_card)
	if start_idx >= 0:
		_rules_lesson_idx = start_idx
	elif _rules_lessons.size() > 0:
		var first_untried: int = -1
		for i in range(_rules_lessons.size()):
			if not SaveProgress.guide_mastered.has(str(_rules_lessons[i]["id"])):
				first_untried = i
				break
		if first_untried >= 0 and _rules_lesson_idx == 0 and not SaveProgress.guide_mastered.is_empty():
			_rules_lesson_idx = first_untried
	_load_rules_lesson(_rules_lesson_idx)
	_apply_styles()
	dim_rect.visible = true
	rules_card.visible = true
	_pop_modal(rules_card)
	board.idle_fx_paused = true

func _open_theme_modal() -> void:
	_close_overlays()
	if not _theme_built:
		_theme_built = true
		var sub_t := Label.new()
		sub_t.text = "Earn ★ in Story stages, try locked themes for 15m, or unlock all with ELITE!"
		sub_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_t.add_theme_font_override("font", InkTheme.body_font)
		sub_t.add_theme_font_size_override("font_size", 14)
		theme_list_vb.add_child(sub_t)
		_theme_quick_btn = _make_btn("◐ Quick Flip Light / Dark", 0, 44, 15, InkTheme.display_font)
		_theme_quick_btn.pressed.connect(func():
			AudioFX.play_tap()
			InkTheme.toggle_dark_mode()
			SaveProgress.save_data()
			_refresh_theme_modal_state()
		)
		theme_list_vb.add_child(_theme_quick_btn)

		for t in InkTheme.THEMES:
			var td: Dictionary = t
			var tid: String = str(t["id"])
			var tname: String = str(t["name"])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			theme_list_vb.add_child(row)

			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(34, 34)
			swatch.color = Color(str(t["paper"]))
			var sw_border := ColorRect.new()
			sw_border.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			sw_border.custom_minimum_size = Vector2(16, 16)
			sw_border.color = Color(str(t["ink"]))
			swatch.add_child(sw_border)
			row.add_child(swatch)

			var tb := _make_btn(tname, 0, 42, 14, InkTheme.display_font)
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.pressed.connect(func():
				AudioFX.play_tap()
				InkTheme.set_theme_id(tid)
				SaveProgress.save_data()
				_refresh_theme_modal_state()
			)
			row.add_child(tb)

			var trial_b := _make_btn("▶ 15m", 68, 42, 13, InkTheme.display_font)
			trial_b.pressed.connect(func():
				AudioFX.play_tap()
				MonetizationManager.request_rewarded_ad("theme_trial", func():
					MonetizationManager.start_theme_trial(tid)
					SaveProgress.save_data()
					_refresh_theme_modal_state()
					_show_temp_tip("%s unlocked for 15 minutes!" % tname)
				, "Try %s theme free for 15 minutes!" % tname)
			)
			row.add_child(trial_b)
			_theme_rows.append({"btn": tb, "trial_btn": trial_b, "dict": td})
		if _theme_scroll != null and _theme_scroll.has_method("prepare_children"):
			_theme_scroll.prepare_children()

	_refresh_theme_modal_state()
	dim_rect.visible = true
	theme_card.visible = true
	_pop_modal(theme_card)
	board.idle_fx_paused = true

func _refresh_theme_modal_state() -> void:
	if not _theme_built:
		return
	var total_s: int = SaveProgress.get_total_stars()
	theme_stars_lbl.text = "PAPER THEMES (★ %d)" % total_s
	InkTheme.apply_ink_button(_theme_quick_btn, 10.0)
	_style_container_labels(theme_card)
	for entry in _theme_rows:
		var tb: Button = entry["btn"]
		var trial_b: Button = entry["trial_btn"]
		var td: Dictionary = entry["dict"]
		var tid: String = str(td["id"])
		var tname: String = str(td["name"])
		var req: int = int(td.get("stars", 0))
		var is_col: bool = (str(td.get("pack", "")) == "collector")
		var unlocked: bool = MonetizationManager.is_theme_unlocked(td)
		var trial_sec: int = MonetizationManager.get_trial_remaining_sec(tid)
		var is_cur: bool = (InkTheme.current_theme_id == tid)
		var suffix := ""
		if is_cur:
			suffix = " [Active]"
		elif trial_sec > 0:
			suffix = " (%dm)" % maxi(1, trial_sec / 60)
		elif not unlocked:
			suffix = " [Collector]" if is_col else (" (%d ★)" % req)
		tb.text = tname + suffix
		tb.disabled = not unlocked
		trial_b.visible = not unlocked
		InkTheme.apply_paper_button(trial_b, 8.0)
		if is_cur:
			InkTheme.apply_ink_button(tb, 10.0)
		else:
			InkTheme.apply_paper_button(tb, 10.0)

func _open_weekly_modal() -> void:
	_close_overlays()
	weekly_key = LevelBank.get_current_week_key()
	var pack := LevelBank.get_weekly_pack(weekly_key)
	var done_cnt: int = SaveProgress.get_weekly_cleared_count(weekly_key)
	weekly_hdr_lbl.text = "WEEKLY %s (%d/5)" % [weekly_key, done_cnt]
	for c in weekly_list_vb.get_children():
		weekly_list_vb.remove_child(c)
		c.queue_free()
	for i in range(pack.size()):
		var st: Dictionary = pack[i]
		var cleared: bool = SaveProgress.is_weekly_stage_cleared(weekly_key, i)
		var tag: String = " ✓" if cleared else ""
		var b := _make_btn("%s  •  %dx%d (Par %d)%s" % [str(st["title"]).replace("Weekly %s " % weekly_key, ""), int(st["cols"]), int(st["rows"]), int(st["par"]), tag], 0, 56, 15, InkTheme.display_font)
		if bool(st.get("is_extreme", false)):
			InkTheme.apply_warn_button(b, 10.0, cleared)
		elif cleared:
			InkTheme.apply_ink_button(b, 10.0)
		else:
			InkTheme.apply_paper_button(b, 10.0)
		var sidx: int = i
		b.pressed.connect(func():
			AudioFX.play_tap()
			load_weekly_level(sidx, weekly_key)
		)
		weekly_list_vb.add_child(b)
	_style_container_labels(weekly_card)
	dim_rect.visible = true
	weekly_card.visible = true
	_pop_modal(weekly_card)
	board.idle_fx_paused = true

func _open_shop_modal() -> void:
	_open_riq_modal(2)

func _open_riq_modal(tab_idx: int = 0) -> void:
	_close_overlays()
	_cached_riq_summary = RecoilIQ.compute_player_summary()
	_cached_rivals_data = RecoilIQ.get_rivals_and_target(_cached_riq_summary, CloudSync.cached_ladder)
	riq_share_btn.text = "↗ Share rIQ Card"
	riq_copy_code_btn.text = "Copy RCARD"
	if riq_name_input != null:
		riq_name_input.text = "" if SaveProgress.player_name == "Player" else SaveProgress.player_name
	_style_container_labels(shop_card)
	_switch_riq_tab(tab_idx)
	_refresh_shop_modal()
	_refresh_rivals_tab()
	_refresh_cloud_ui()
	_style_input(riq_name_input)
	_style_input(riq_import_input)
	_style_input(cloud_email_input)
	_style_input(cloud_code_input)
	dim_rect.visible = true
	shop_card.visible = true
	_pop_modal(shop_card)
	board.idle_fx_paused = true
	if tab_idx == 1:
		CloudSync.fetch_global_ladder()

func _refresh_cloud_ui() -> void:
	if cloud_toggle_btn == null:
		return
	if not CloudSync.linked_email.is_empty():
		if cloud_google_btn != null:
			cloud_google_btn.text = "✓ Synced: %s" % CloudSync.linked_email
		cloud_toggle_btn.text = "Email ✓"
	else:
		if cloud_google_btn != null:
			cloud_google_btn.text = "G Sign in with Google"
		cloud_toggle_btn.text = "Email"
	if cloud_google_btn != null:
		InkTheme.apply_ink_button(cloud_google_btn, 9.0)
	if riq_name_btn != null:
		InkTheme.apply_paper_button(riq_name_btn, 8.0)
	InkTheme.apply_paper_button(cloud_toggle_btn, 8.0)
	InkTheme.apply_paper_button(cloud_send_btn, 8.0)
	InkTheme.apply_ink_button(cloud_verify_btn, 8.0)

func _switch_riq_tab(tab_idx: int) -> void:
	riq_tab_idx = clampi(tab_idx, 0, riq_tab_views.size() - 1)
	for i in range(riq_tab_views.size()):
		riq_tab_views[i].visible = (i == riq_tab_idx)
		if i < riq_tab_btns.size():
			if i == riq_tab_idx:
				InkTheme.apply_ink_button(riq_tab_btns[i], 8.0)
			else:
				InkTheme.apply_paper_button(riq_tab_btns[i], 8.0)
	if riq_tab_idx == 0 and riq_card_canvas != null:
		riq_card_canvas.queue_redraw()
	elif riq_tab_idx == 1 and shop_card.visible:
		CloudSync.fetch_global_ladder()

func _refresh_rivals_tab() -> void:
	if riq_rivals_vb == null:
		return
	_cached_riq_summary = RecoilIQ.compute_player_summary()
	_cached_rivals_data = RecoilIQ.get_rivals_and_target(_cached_riq_summary, CloudSync.cached_ladder)
	riq_next_banner.add_theme_stylebox_override("panel", InkTheme.get_role_box("paper_alt", 2.0, 12.0, 10.0, 2.0))
	var world_tot: int = int(CloudSync.cached_ladder.get("total", 0))
	var cur_rank: int = int(CloudSync.cached_ladder.get("rank", 1)) if world_tot > 0 else int(_cached_rivals_data.get("rank", 1))
	var tot_players: int = world_tot if world_tot > 0 else int(_cached_rivals_data.get("total", 1))
	if _riq_rank_pill_lbl != null:
		_riq_rank_pill_lbl.text = "#%d" % cur_rank
		_riq_rank_pill_lbl.add_theme_color_override("font_color", InkTheme.ACCENT_WARN if cur_rank <= 3 else InkTheme.INK)
	riq_next_lbl.text = "%s • %s" % [
		("World Top %d" % tot_players) if world_tot > 0 else ("Ladder (%d)" % tot_players),
		str(_cached_rivals_data.get("action_hint", ""))
	]
	riq_next_lbl.add_theme_color_override("font_color", InkTheme.INK_SOFT)

	if _riq_chase_fill != null:
		var nr: Dictionary = _cached_rivals_data.get("next_rival", {})
		var my_iq: float = float(_cached_riq_summary.get("riq", 85))
		var target_iq: float = float(nr.get("riq", my_iq)) if not nr.is_empty() else my_iq
		var chase_ratio: float = clampf(my_iq / maxf(1.0, target_iq), 0.12, 1.0)
		_riq_chase_fill.anchor_right = chase_ratio
		_riq_chase_fill.color = InkTheme.ACCENT_WARN

	InkTheme.apply_ink_button(riq_next_play_btn, 8.0)
	InkTheme.apply_paper_button(riq_import_btn, 8.0)
	InkTheme.apply_paper_button(riq_sync_btn, 8.0)
	InkTheme.apply_ink_button(riq_share_btn, 10.0)
	InkTheme.apply_paper_button(riq_copy_code_btn, 10.0)

	for c in riq_rivals_vb.get_children():
		riq_rivals_vb.remove_child(c)
		c.queue_free()

	var df := InkTheme.display_font
	var bf := InkTheme.body_font
	var ladder: Array = _cached_rivals_data.get("ladder", [])
	for i in range(ladder.size()):
		var r: Dictionary = ladder[i]
		var is_me: bool = bool(r.get("is_self", false))
		var is_el: bool = bool(r.get("elite", false))
		var rank_n: int = i + 1
		var fg: Color = InkTheme.PAPER if is_me else InkTheme.INK
		var mut: Color = Color(InkTheme.PAPER.r, InkTheme.PAPER.g, InkTheme.PAPER.b, 0.72) if is_me else InkTheme.INK_MUTED

		var row_p := PanelContainer.new()
		var box_role := "ink" if is_me else ("paper" if rank_n <= 3 else "paper_alt")
		var bw: float = 2.4 if (is_me or rank_n <= 3) else 1.3
		row_p.add_theme_stylebox_override("panel", InkTheme.get_role_box(box_role, bw, 10.0, 8.0, 2.0 if rank_n <= 3 or is_me else 0.0))

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row_p.add_child(hb)

		# Left Accent Bar on YOU / Top 3
		if is_me or rank_n <= 3:
			var stripe := ColorRect.new()
			stripe.custom_minimum_size = Vector2(4, 30)
			if is_me:
				stripe.color = InkTheme.ACCENT_WARN
			elif rank_n == 1:
				stripe.color = Color("E8B931")
			elif rank_n == 2:
				stripe.color = Color("B8C4CC")
			else:
				stripe.color = Color("C87A4B")
			hb.add_child(stripe)

		# Fixed Rank Cell
		var rank_lbl := Label.new()
		rank_lbl.custom_minimum_size = Vector2(36, 0)
		rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_lbl.text = "#%d" % rank_n
		rank_lbl.add_theme_font_override("font", df)
		rank_lbl.add_theme_font_size_override("font_size", 17 if rank_n <= 3 or is_me else 15)
		rank_lbl.add_theme_color_override("font_color", InkTheme.get_podium_accent(rank_n) if rank_n <= 3 and not is_me else (InkTheme.ACCENT_WARN if is_me else fg))
		hb.add_child(rank_lbl)

		# Center Identity Column (Name + High-Contrast Tier Subtitle + Separate ELITE Chip)
		var id_vb := VBoxContainer.new()
		id_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		id_vb.add_theme_constant_override("separation", 1)
		hb.add_child(id_vb)

		var name_hb := HBoxContainer.new()
		name_hb.add_theme_constant_override("separation", 6)
		id_vb.add_child(name_hb)

		var name_lbl := Label.new()
		name_lbl.text = ("%s (YOU)" % str(r["name"])) if is_me else str(r["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_font_override("font", df)
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", fg)
		name_hb.add_child(name_lbl)

		if is_el:
			var el_lbl := Label.new()
			el_lbl.text = "★ ELITE"
			el_lbl.add_theme_font_override("font", df)
			el_lbl.add_theme_font_size_override("font_size", 11)
			el_lbl.add_theme_color_override("font_color", Color("F2D27A") if is_me else InkTheme.get_gold_accent())
			name_hb.add_child(el_lbl)

		var tier_info := RecoilIQ.get_tier_info(int(r["riq"]))
		var tag_parts: PackedStringArray = [str(tier_info["name"])]
		if not is_me and not str(r.get("tag", "")).is_empty():
			tag_parts.append(str(r["tag"]))
		var sub_lbl := Label.new()
		sub_lbl.text = " • ".join(tag_parts)
		sub_lbl.clip_text = true
		sub_lbl.add_theme_font_override("font", bf)
		sub_lbl.add_theme_font_size_override("font_size", 12)
		sub_lbl.add_theme_color_override("font_color", mut)
		id_vb.add_child(sub_lbl)

		# Right-Aligned Score & Stars Cluster
		var stat_vb := VBoxContainer.new()
		stat_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		stat_vb.add_theme_constant_override("separation", 0)
		hb.add_child(stat_vb)

		var iq_lbl := Label.new()
		iq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		iq_lbl.text = "%d rIQ" % int(r["riq"])
		iq_lbl.add_theme_font_override("font", df)
		iq_lbl.add_theme_font_size_override("font_size", 16)
		iq_lbl.add_theme_color_override("font_color", fg)
		stat_vb.add_child(iq_lbl)

		var st_lbl := Label.new()
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		st_lbl.text = "★ %d" % int(r.get("stars", 0))
		st_lbl.add_theme_font_override("font", bf)
		st_lbl.add_theme_font_size_override("font_size", 12)
		st_lbl.add_theme_color_override("font_color", mut)
		stat_vb.add_child(st_lbl)

		riq_rivals_vb.add_child(row_p)

	if _riq_rivals_scroll != null and _riq_rivals_scroll.has_method("prepare_children"):
		_riq_rivals_scroll.prepare_children()

func _import_friend_card(raw_code: String) -> void:
	var dec := RecoilIQ.decode_card_code(raw_code)
	if dec.is_empty():
		_show_temp_tip("Invalid RCARD code! Check spelling.")
		AudioFX.play_dud()
		return
	SaveProgress.add_friend_rival(dec)
	riq_import_input.text = ""
	_refresh_rivals_tab()
	_show_temp_tip("Added Rival %s (%d rIQ)!" % [str(dec["name"]), int(dec["riq"])])

func _draw_riq_card() -> void:
	if riq_card_canvas == null:
		return
	var sz: Vector2 = riq_card_canvas.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	if _cached_riq_summary.is_empty():
		_cached_riq_summary = RecoilIQ.compute_player_summary()
	var is_elite: bool = MonetizationManager.is_pro()
	var df := InkTheme.display_font
	var bf := InkTheme.body_font

	var bg: Color = Color("0D0B08") if is_elite else InkTheme.PAPER_ALT
	var fg: Color = Color("F2D27A") if is_elite else InkTheme.INK
	var sub: Color = Color("B89E5A") if is_elite else InkTheme.INK_MUTED
	var track: Color = Color("2A2418") if is_elite else InkTheme.INK_LINE

	var rect := Rect2(Vector2(2, 2), sz - Vector2(4, 4))
	InkTheme.draw_rounded_box(riq_card_canvas, rect, 16.0, bg, fg, 3.0 if is_elite else 2.4, Vector2(3, 4))
	InkTheme.draw_rounded_box(riq_card_canvas, rect.grow(-7.0), 11.0, Color(0, 0, 0, 0), Color(fg.r, fg.g, fg.b, 0.38), 1.4)

	if is_elite:
		# Animated diagonal gold holographic foil sweep
		var sweep_x: float = fmod(fx_t * 140.0, sz.x + 180.0) - 90.0
		var spts := PackedVector2Array([
			Vector2(clampf(sweep_x, 10.0, sz.x - 10.0), 10.0),
			Vector2(clampf(sweep_x + 36.0, 10.0, sz.x - 10.0), 10.0),
			Vector2(clampf(sweep_x - 24.0, 10.0, sz.x - 10.0), sz.y - 10.0),
			Vector2(clampf(sweep_x - 60.0, 10.0, sz.x - 10.0), sz.y - 10.0)
		])
		riq_card_canvas.draw_colored_polygon(spts, Color(fg.r, fg.g, fg.b, 0.085))
		for corner in [Vector2(16, 16), Vector2(sz.x - 16, 16), Vector2(16, sz.y - 16), Vector2(sz.x - 16, sz.y - 16)]:
			riq_card_canvas.draw_circle(corner, 3.0, fg)

	var header_txt: String = "★ RECOIL ELITE CARD ★" if is_elite else "RECOIL STANDARD CARD"
	riq_card_canvas.draw_string(df, Vector2(22, 34), header_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, fg)
	riq_card_canvas.draw_string(bf, Vector2(22, 54), "%s  •  %s" % [SaveProgress.player_name.to_upper(), str(_cached_riq_summary.get("badge", ""))], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, sub)

	var iq_str: String = str(_cached_riq_summary.get("riq", 85))
	riq_card_canvas.draw_string(df, Vector2(22, 114), iq_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, fg)
	riq_card_canvas.draw_string(df, Vector2(118, 86), "rIQ", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, sub)
	riq_card_canvas.draw_string(bf, Vector2(118, 110), str(_cached_riq_summary.get("tier", "Initiate")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, fg)

	var ax: Dictionary = _cached_riq_summary.get("axes", {})
	var l_val: float = float(ax.get("lookahead", 0)) / 100.0
	var c_val: float = float(ax.get("chains", 0)) / 100.0
	var t_val: float = float(ax.get("tempo", 0)) / 100.0
	var e_val: float = float(ax.get("endurance", 0)) / 100.0

	if is_elite:
		# 4-Axis Cognitive Diamond Radar on right side of ELITE Card
		var rc := Vector2(sz.x - 86.0, 88.0)
		var rr: float = 48.0
		for sc in [0.35, 0.68, 1.0]:
			var rpts := PackedVector2Array([
				rc + Vector2(0, -rr * sc), rc + Vector2(rr * sc, 0),
				rc + Vector2(0, rr * sc), rc + Vector2(-rr * sc, 0), rc + Vector2(0, -rr * sc)
			])
			riq_card_canvas.draw_polyline(rpts, Color(fg.r, fg.g, fg.b, 0.25), 1.3, true)
		var vpts := PackedVector2Array([
			rc + Vector2(0, -rr * maxf(0.14, l_val)),
			rc + Vector2(rr * maxf(0.14, c_val), 0),
			rc + Vector2(0, rr * maxf(0.14, t_val)),
			rc + Vector2(-rr * maxf(0.14, e_val), 0)
		])
		riq_card_canvas.draw_colored_polygon(vpts, Color(fg.r, fg.g, fg.b, 0.28))
		var vloop := PackedVector2Array([vpts[0], vpts[1], vpts[2], vpts[3], vpts[0]])
		riq_card_canvas.draw_polyline(vloop, fg, 2.2, true)
		riq_card_canvas.draw_string(df, rc + Vector2(-14, -rr - 6), "LOOK", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sub)
		riq_card_canvas.draw_string(df, rc + Vector2(rr + 4, 4), "CHN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sub)
		riq_card_canvas.draw_string(df, rc + Vector2(-16, rr + 12), "TEMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sub)
		riq_card_canvas.draw_string(df, rc + Vector2(-rr - 30, 4), "END", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sub)

	# 4 Clean Cognitive Axis Bars
	var bar_specs: Array[Dictionary] = [
		{"lbl": "LOOKAHEAD", "v": l_val},
		{"lbl": "PAR CHAINS", "v": c_val},
		{"lbl": "SPEED TEMPO", "v": t_val},
		{"lbl": "ENDURANCE", "v": e_val}
	]
	var by: float = 148.0
	for bs in bar_specs:
		var v_f: float = float(bs["v"])
		riq_card_canvas.draw_string(df, Vector2(22, by), "%s  %d%%" % [str(bs["lbl"]), int(round(v_f * 100.0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, fg)
		var tr := Rect2(142, by - 11, sz.x - 166, 12)
		InkTheme.draw_rounded_box(riq_card_canvas, tr, 5.0, track, Color(0, 0, 0, 0), 0.0)
		if v_f > 0.02:
			InkTheme.draw_rounded_box(riq_card_canvas, Rect2(tr.position, Vector2(maxf(8.0, tr.size.x * v_f), tr.size.y)), 5.0, fg, Color(0, 0, 0, 0), 0.0)
		by += 32.0

	var foot_y: float = sz.y - 26.0
	riq_card_canvas.draw_string(bf, Vector2(22, foot_y), "Solo Cleared: %d  •  ★ %d  •  Peak: %s" % [
		int(_cached_riq_summary.get("solo_count", 0)),
		int(_cached_riq_summary.get("total_stars", 0)),
		str(_cached_riq_summary.get("top_clear_title", "None"))
	], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, sub)

func _refresh_shop_modal() -> void:
	if shop_card == null:
		return
	var billing_live: bool = MonetizationManager.is_native_billing_ready()
	if MonetizationManager.is_pro():
		shop_status_lbl.text = "STATUS: ★ ELITE CARD ACTIVE — Gold Foil Identity, Unlimited Hints, All Themes & 0 Ads!"
		shop_pro_btn.text = "✓ ELITE CARD OWNED"
		shop_pro_btn.disabled = true
		shop_pack_btn.text = "✓ Collector Themes Included"
		shop_pack_btn.disabled = true
	elif MonetizationManager.has_collector_pack():
		shop_status_lbl.text = "STATUS: Ink Collector Pack Owned! Upgrade to ELITE CARD for Gold Foil, ∞ Hints & Zero Ads."
		shop_pro_btn.text = "★ UNLOCK ELITE CARD — $2.99" if billing_live else "★ PREVIEW ELITE CARD (FREE BETA)"
		shop_pro_btn.disabled = false
		shop_pack_btn.text = "✓ Collector Pack Owned"
		shop_pack_btn.disabled = true
	else:
		if billing_live:
			shop_status_lbl.text = "Ethical Prestige Upgrade — keeps rIQ 100% skill-earned!\n(Google Play Billing ready.)"
			shop_pro_btn.text = "★ UNLOCK ELITE CARD — $2.99"
			shop_pack_btn.text = "✦ Ink Collector Pack (3 Themes) — $0.99"
		else:
			shop_status_lbl.text = "Closed Beta Preview — Tap below to test ELITE perks free!\n(No real charge — Google Play Billing activates on launch.)"
			shop_pro_btn.text = "★ PREVIEW ELITE CARD (FREE BETA)"
			shop_pack_btn.text = "✦ Preview Ink Pack (3 Themes) — Free"
		shop_pro_btn.disabled = false
		shop_pack_btn.disabled = false
	InkTheme.apply_ink_button(shop_pro_btn, 10.0)
	InkTheme.apply_paper_button(shop_pack_btn, 10.0)
	InkTheme.apply_paper_button(shop_restore_btn, 10.0)
	if riq_card_canvas != null:
		riq_card_canvas.queue_redraw()
	_update_riq_header_btn()

func _update_riq_header_btn() -> void:
	if pro_btn == null:
		return
	var iq_v: int = int(_cached_riq_summary.get("riq", 85)) if not _cached_riq_summary.is_empty() else int(RecoilIQ.compute_player_summary()["riq"])
	if MonetizationManager.is_pro():
		pro_btn.text = "★rIQ %d" % iq_v
		InkTheme.apply_ink_button(pro_btn)
	else:
		pro_btn.text = "rIQ %d" % iq_v
		InkTheme.apply_paper_button(pro_btn)

func _open_prompt_modal(title_t: String, desc_t: String, ok_label: String, on_ok: Callable) -> void:
	_close_overlays()
	prompt_title_lbl.text = title_t
	prompt_desc_lbl.text = desc_t
	prompt_ok_btn.text = ok_label
	_prompt_ok_cb = on_ok
	_style_container_labels(prompt_card)
	InkTheme.apply_ink_button(prompt_ok_btn, 10.0)
	InkTheme.apply_paper_button(prompt_pro_btn, 10.0)
	InkTheme.apply_paper_button(prompt_cancel_btn, 10.0)
	dim_rect.visible = true
	prompt_card.visible = true
	_pop_modal(prompt_card)
	board.idle_fx_paused = true

func _open_ad_overlay(kind: String, placement: String, detail: String, cb: Callable) -> void:
	_close_overlays()
	_ad_kind = kind
	_ad_placement = placement
	_ad_cb = cb
	var ads_live: bool = MonetizationManager.is_native_ads_ready()
	if ads_live:
		_ad_wait_t = 1.8
		ad_title_lbl.text = "REWARDED PREVIEW" if kind == "rewarded" else "SPONSORED BREAK"
		ad_desc_lbl.text = detail if not detail.is_empty() else "Supporting RECOIL keeps all levels 100% free!"
		ad_claim_btn.disabled = true
		ad_claim_btn.text = "Wait 1.8s..."
	else:
		_ad_wait_t = 0.0
		ad_title_lbl.text = "CLOSED BETA BONUS"
		ad_desc_lbl.text = (detail + "\n(Ads are disabled during Closed Beta — claim immediately!)") if not detail.is_empty() else "Ads are disabled during Closed Beta — claim your bonus immediately!"
		ad_claim_btn.disabled = false
		ad_claim_btn.text = "Claim Bonus ✓"
	_style_container_labels(ad_card)
	InkTheme.apply_ink_button(ad_claim_btn, 10.0)
	dim_rect.visible = true
	ad_card.visible = true
	_pop_modal(ad_card)
	board.idle_fx_paused = true

func _open_seed_modal() -> void:
	_close_overlays()
	seed_cur_lbl.text = "Current: %s" % current_seed_code
	seed_status_lbl.text = ""
	for c in seed_recent_hb.get_children():
		seed_recent_hb.remove_child(c)
		c.queue_free()
	if SaveProgress.recent_seeds.is_empty():
		var empty_l := Label.new()
		empty_l.text = "None yet — roll or enter a code!"
		empty_l.add_theme_font_override("font", InkTheme.body_font)
		empty_l.add_theme_font_size_override("font_size", 13)
		seed_recent_hb.add_child(empty_l)
	else:
		for i in range(mini(3, SaveProgress.recent_seeds.size())):
			var rc: String = SaveProgress.recent_seeds[i]
			var rb := _make_btn(rc, 0, 34, 12, InkTheme.display_font)
			rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			InkTheme.apply_paper_button(rb, 8.0)
			rb.pressed.connect(func():
				AudioFX.play_tap()
				load_seed_level(rc)
			)
			seed_recent_hb.add_child(rb)
	_style_container_labels(seed_card)
	_style_input(seed_input)
	for eb in seed_edit_btns:
		InkTheme.apply_paper_button(eb, 8.0)
	for rb in seed_roll_btns:
		InkTheme.apply_paper_button(rb, 10.0)
	dim_rect.visible = true
	seed_card.visible = true
	_pop_modal(seed_card)
	board.idle_fx_paused = true

func _open_vs_modal() -> void:
	_close_overlays()
	_refresh_vs_modal()
	_style_container_labels(vs_card)
	for le in [vs_name_input, vs_ip_input, vs_relay_input, vs_room_input, vs_seed_input]:
		_style_input(le)
	dim_rect.visible = true
	vs_card.visible = true
	_pop_modal(vs_card)
	board.idle_fx_paused = true

func _refresh_vs_modal() -> void:
	if vs_card == null:
		return
	var in_sess: bool = MultiplayerManager.is_in_session()
	vs_leave_btn.disabled = not in_sess
	vs_start_btn.disabled = not (in_sess and MultiplayerManager.is_host)
	var plist: PackedStringArray = []
	for pid in MultiplayerManager.players.keys():
		var p: Dictionary = MultiplayerManager.players[pid]
		var tag := " [Host]" if int(pid) == 1 else ""
		if int(pid) == MultiplayerManager.local_id:
			tag += " (You)"
		plist.append("• %s%s" % [str(p["name"]), tag])
	if in_sess:
		var ips := MultiplayerManager.get_local_lan_ips()
		var ip_info := (" | LAN IP: " + ips[0]) if (MultiplayerManager.transport_mode == "enet" and not ips.is_empty()) else ""
		vs_players_lbl.text = "Room %s (%d/4 players%s):\n%s" % [
			MultiplayerManager.room_code, MultiplayerManager.players.size(), ip_info, "\n".join(plist)
		]
	else:
		vs_players_lbl.text = "Players (0/4):\nHost a LAN room on Wi-Fi or connect via Relay."

func _style_input(le: LineEdit) -> void:
	InkTheme.style_line_edit(le)

func _style_container_labels(node: Node) -> void:
	if node == riq_rivals_vb or node == riq_next_banner:
		return
	for ch in node.get_children():
		if ch is Label:
			ch.add_theme_color_override("font_color", InkTheme.INK)
		_style_container_labels(ch)

func _close_overlays() -> void:
	_pending_win_t = -1.0
	dim_rect.visible = false
	for m in [menu_card, settings_card, win_card, select_card, rules_card, theme_card, seed_card, vs_card, weekly_card, shop_card, prompt_card, ad_card]:
		if m != null:
			m.visible = false
	if rules_board != null:
		rules_board.idle_fx_paused = true
	board.idle_fx_paused = false

func _apply_styles() -> void:
	root_bg.color = InkTheme.PAPER
	dim_rect.color = Color(0.0, 0.0, 0.0, 0.56 if not InkTheme.is_dark else 0.72)
	if fx_mat != null:
		fx_mat.set_shader_parameter("is_dark_mode", 1.0 if InkTheme.is_dark else 0.0)

	if not bool(get_meta("_panels_bound", false)):
		set_meta("_panels_bound", true)
		var empty_tip := StyleBoxEmpty.new()
		empty_tip.content_margin_top = 1
		empty_tip.content_margin_bottom = 2
		tip_banner.add_theme_stylebox_override("panel", empty_tip)
		if _rules_board_frame != null:
			_rules_board_frame.add_theme_stylebox_override("panel", InkTheme.get_role_box("paper_alt", 1.5, 14.0, 6.0, 0.0))
		if _settings_about_box != null:
			_settings_about_box.add_theme_stylebox_override("panel", InkTheme.get_role_box("paper_alt", 1.8, 14.0, 12.0, 0.0))
		vs_bar.add_theme_stylebox_override("panel", InkTheme.get_role_box("ink", 1.8, 10.0, 6.0, 1.0))
		deadlock_bar.add_theme_stylebox_override("panel", InkTheme.get_role_box("ink", 2.0, 10.0, 8.0, 2.0))
		extreme_badge.add_theme_stylebox_override("panel", InkTheme.get_role_box("warn", 2.0, 8.0, 4.0, 0.0))
		var card_box: StyleBoxFlat = InkTheme.get_role_box("paper", 3.0, 18.0, 16.0, 6.0)
		for card in [menu_card, settings_card, win_card, select_card, rules_card, theme_card, seed_card, vs_card, weekly_card, shop_card, prompt_card, ad_card]:
			card.add_theme_stylebox_override("panel", card_box)

	vs_bar_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	deadlock_lbl.add_theme_color_override("font_color", InkTheme.PAPER)
	extreme_badge_lbl.add_theme_color_override("font_color", InkTheme.PAPER)

	var today_key: String = LevelBank.get_daily_date_key()
	var today_done: bool = SaveProgress.daily_best_moves.has(today_key)
	var today_ext: bool = LevelBank.is_daily_extreme(today_key)
	daily_btn.text = "✓ Daily" if today_done else "Daily"

	if play_mode == PlayMode.CAMPAIGN: InkTheme.apply_ink_button(camp_btn, 10.0)
	else: InkTheme.apply_paper_button(camp_btn, 10.0)
	if today_ext:
		InkTheme.apply_warn_button(daily_btn, 10.0, play_mode == PlayMode.DAILY)
	elif play_mode == PlayMode.DAILY:
		InkTheme.apply_ink_button(daily_btn, 10.0)
	else:
		InkTheme.apply_paper_button(daily_btn, 10.0)
	if play_mode == PlayMode.WEEKLY: InkTheme.apply_ink_button(weekly_btn, 10.0)
	else: InkTheme.apply_paper_button(weekly_btn, 10.0)
	if play_mode == PlayMode.ENDLESS: InkTheme.apply_ink_button(endless_btn, 10.0)
	else: InkTheme.apply_paper_button(endless_btn, 10.0)
	if play_mode == PlayMode.MEGA: InkTheme.apply_ink_button(mega_btn, 10.0)
	else: InkTheme.apply_paper_button(mega_btn, 10.0)
	if play_mode == PlayMode.SEED: InkTheme.apply_ink_button(seed_btn, 10.0)
	else: InkTheme.apply_paper_button(seed_btn, 10.0)

	_update_riq_header_btn()

	if MultiplayerManager.is_in_session():
		vs_btn.text = "VS Race · %d" % MultiplayerManager.players.size()
		InkTheme.apply_ink_button(vs_btn)
	else:
		vs_btn.text = "VS Race"
		InkTheme.apply_paper_button(vs_btn)

	zen_mode_btn.text = "Zen Canvas: ON" if zen_mode else "Zen Canvas: OFF"
	if zen_mode:
		InkTheme.apply_ink_button(zen_mode_btn, 10.0)
	else:
		InkTheme.apply_paper_button(zen_mode_btn, 10.0)
	music_btn.text = "♪ Ambient: ON" if AudioFX.bgm_enabled else "✕♪ Ambient: OFF"
	if AudioFX.bgm_enabled: InkTheme.apply_ink_button(music_btn, 10.0)
	else: InkTheme.apply_paper_button(music_btn, 10.0)

	sfx_btn.text = "◎ Sound FX: ON" if not AudioFX.muted else "✕ Sound FX: OFF"
	if not AudioFX.muted: InkTheme.apply_ink_button(sfx_btn, 10.0)
	else: InkTheme.apply_paper_button(sfx_btn, 10.0)

	var active_theme_name: String = "Ink Paper"
	for td in InkTheme.THEMES:
		if str(td["id"]) == InkTheme.current_theme_id:
			active_theme_name = str(td["name"])
			break
	theme_btn.text = "◐ %s ›" % active_theme_name

	rules_btn.text = "? Playable Guide (%d/%d)" % [SaveProgress.guide_mastered.size(), maxi(8, _rules_lessons.size())]

	InkTheme.apply_paper_button(menu_btn)
	InkTheme.apply_paper_button(menu_close_btn)
	InkTheme.apply_paper_button(settings_btn)
	if _settings_icon_ctrl != null:
		_settings_icon_ctrl.queue_redraw()
	InkTheme.apply_paper_button(settings_close_btn)
	InkTheme.apply_paper_button(menu_settings_btn, 10.0)
	InkTheme.apply_paper_button(copy_seed_btn, 8.0)
	InkTheme.apply_paper_button(zoom_out_btn, 10.0)
	InkTheme.apply_ink_button(zoom_fit_btn, 10.0)
	InkTheme.apply_paper_button(zoom_in_btn, 10.0)
	InkTheme.apply_paper_button(levels_btn)
	InkTheme.apply_ink_button(rules_btn, 10.0)
	InkTheme.apply_paper_button(theme_btn, 10.0)
	for sb in [_social_yt_btn, _social_web_btn, _social_play_btn, _social_mail_btn]:
		if sb != null:
			InkTheme.apply_paper_button(sb, 8.0)
	for rb in [_rules_prev_btn, _rules_reset_btn, _rules_hint_btn]:
		if rb != null:
			InkTheme.apply_paper_button(rb, 10.0)
	if rules_card != null and rules_card.visible:
		_refresh_rules_ui_state()
	if rules_board != null:
		rules_board.queue_redraw()
	InkTheme.apply_paper_button(undo_btn)
	InkTheme.apply_paper_button(restart_btn)
	InkTheme.apply_ink_button(hint_btn)
	InkTheme.apply_ink_button(win_next_btn)
	InkTheme.apply_paper_button(win_replay_btn)
	InkTheme.apply_paper_button(win_watch_btn)
	InkTheme.apply_paper_button(win_share_btn)
	InkTheme.apply_paper_button(select_close_btn)
	InkTheme.apply_paper_button(rules_close_btn)
	InkTheme.apply_paper_button(theme_close_btn)
	InkTheme.apply_paper_button(seed_close_btn)
	InkTheme.apply_paper_button(vs_close_btn)
	InkTheme.apply_paper_button(weekly_close_btn)
	InkTheme.apply_paper_button(shop_close_btn)
	if creator_dock.visible:
		_refresh_creator_dock()

	timer_lbl.add_theme_color_override("font_color", InkTheme.INK)
	stats_lbl.add_theme_color_override("font_color", InkTheme.INK_SOFT)
	tip_lbl.add_theme_color_override("font_color", InkTheme.INK_SOFT)
	win_detail_lbl.add_theme_color_override("font_color", InkTheme.INK_SOFT)
	board.queue_redraw()
	confetti_layer.queue_redraw()
