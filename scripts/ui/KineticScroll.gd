class_name KineticScroll
extends ScrollContainer

## Buttery 60fps+ Kinetic Touch & Mouse Drag ScrollContainer for Mobile & Desktop.
## Intercepts drags anywhere inside bounds (even directly on top of child Buttons/Panels),
## cleanly cancels accidental button taps after passing the drag threshold, and coasts with
## exponential velocity inertia.

const DRAG_THRESHOLD_PX: float = 9.0
const FRICTION_RATE: float = 7.5
const MAX_FLING_SPEED: float = 2800.0

var _tracking: bool = false
var _dragging: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_y: float = 0.0
var _scroll_f: float = 0.0
var _vel_y: float = 0.0
var _active_touch_idx: int = -1
var _suppress_mouse_until_ms: int = 0
var _children_blocked: bool = false

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	follow_focus = false
	scroll_deadzone = 9
	mouse_filter = Control.MOUSE_FILTER_PASS
	_style_scrollbar()
	InkTheme.theme_changed.connect(func(_d: bool): _style_scrollbar())

func _style_scrollbar() -> void:
	var vb := get_v_scroll_bar()
	if vb == null:
		return
	vb.custom_minimum_size = Vector2(5, 0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(InkTheme.INK_LINE.r, InkTheme.INK_LINE.g, InkTheme.INK_LINE.b, 0.20)
	bg.set_corner_radius_all(3)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(InkTheme.INK_MUTED.r, InkTheme.INK_MUTED.g, InkTheme.INK_MUTED.b, 0.65)
	grab.set_corner_radius_all(3)
	var grab_hi := StyleBoxFlat.new()
	grab_hi.bg_color = InkTheme.INK
	grab_hi.set_corner_radius_all(3)
	vb.add_theme_stylebox_override("scroll", bg)
	vb.add_theme_stylebox_override("grabber", grab)
	vb.add_theme_stylebox_override("grabber_highlight", grab_hi)
	vb.add_theme_stylebox_override("grabber_pressed", grab_hi)

## Ensures every descendant Control inside this scroll area passes drag input smoothly.
func prepare_children(node: Node = null) -> void:
	var root: Node = node if node != null else self
	for ch in root.get_children():
		if ch is Control:
			var ctrl: Control = ch
			if ctrl is LineEdit or ctrl is TextEdit:
				continue
			if ctrl is BaseButton:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
				ctrl.focus_mode = Control.FOCUS_NONE
			elif ctrl != self:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		prepare_children(ch)

func _set_buttons_interactive(interactive: bool, node: Node = null) -> void:
	var root: Node = node if node != null else self
	for ch in root.get_children():
		if ch is BaseButton:
			var b: BaseButton = ch
			b.mouse_filter = Control.MOUSE_FILTER_PASS if interactive else Control.MOUSE_FILTER_IGNORE
			if not interactive:
				b.notification(Control.NOTIFICATION_MOUSE_EXIT)
		elif ch is Control:
			_set_buttons_interactive(interactive, ch)

func _max_scroll_y() -> float:
	var vb := get_v_scroll_bar()
	if vb != null and vb.max_value > vb.page:
		return maxf(0.0, vb.max_value - vb.page)
	if get_child_count() > 0 and get_child(0) is Control:
		var child_h: float = (get_child(0) as Control).size.y
		return maxf(0.0, child_h - size.y)
	return 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_tracking = false
		_dragging = false
		_active_touch_idx = -1
		_vel_y = 0.0
		if _children_blocked:
			_children_blocked = false
			_set_buttons_interactive(true)
		return
	if not _tracking and absf(_vel_y) > 4.0:
		var max_y: float = _max_scroll_y()
		_scroll_f = clampf(_scroll_f + _vel_y * delta, 0.0, max_y)
		scroll_vertical = int(round(_scroll_f))
		if _scroll_f <= 0.0 or _scroll_f >= max_y:
			_vel_y = 0.0
		else:
			_vel_y *= exp(-FRICTION_RATE * delta)
	elif not _tracking:
		_vel_y = 0.0
		_scroll_f = float(scroll_vertical)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var grect := get_global_rect()

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if grect.has_point(st.position):
				_active_touch_idx = st.index
				_begin_track(st.position)
		elif st.index == _active_touch_idx:
			_active_touch_idx = -1
			if _end_track():
				_suppress_mouse_until_ms = Time.get_ticks_msec() + 140
				get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _tracking and sd.index == _active_touch_idx:
			if _advance_track(sd.position):
				_suppress_mouse_until_ms = Time.get_ticks_msec() + 140
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if _active_touch_idx >= 0 and _dragging:
			get_viewport().set_input_as_handled()
			return
		if Time.get_ticks_msec() < _suppress_mouse_until_ms:
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and grect.has_point(mb.position):
			_vel_y = clampf(_vel_y - 380.0, -MAX_FLING_SPEED, MAX_FLING_SPEED)
			_scroll_f = clampf(float(scroll_vertical) - 38.0, 0.0, _max_scroll_y())
			scroll_vertical = int(round(_scroll_f))
			get_viewport().set_input_as_handled()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and grect.has_point(mb.position):
			_vel_y = clampf(_vel_y + 380.0, -MAX_FLING_SPEED, MAX_FLING_SPEED)
			_scroll_f = clampf(float(scroll_vertical) + 38.0, 0.0, _max_scroll_y())
			scroll_vertical = int(round(_scroll_f))
			get_viewport().set_input_as_handled()
			return
		elif mb.button_index == MOUSE_BUTTON_LEFT and _active_touch_idx < 0:
			if mb.pressed:
				if grect.has_point(mb.position):
					_begin_track(mb.position)
			else:
				if _tracking:
					if _end_track():
						get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _tracking and _active_touch_idx < 0 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if _advance_track(mm.position):
				get_viewport().set_input_as_handled()

func _begin_track(pos: Vector2) -> void:
	_tracking = true
	_dragging = false
	_press_pos = pos
	_last_y = pos.y
	_scroll_f = float(scroll_vertical)
	_vel_y = 0.0

func _advance_track(pos: Vector2) -> bool:
	var dy_total: float = pos.y - _press_pos.y
	if not _dragging and absf(dy_total) >= DRAG_THRESHOLD_PX:
		_dragging = true
		_last_y = pos.y
		_children_blocked = true
		_set_buttons_interactive(false)
	if _dragging:
		var step_dy: float = pos.y - _last_y
		_last_y = pos.y
		var max_y: float = _max_scroll_y()
		_scroll_f = clampf(_scroll_f - step_dy, 0.0, max_y)
		scroll_vertical = int(round(_scroll_f))
		var dt: float = maxf(0.008, get_process_delta_time())
		var inst_vel: float = clampf(-step_dy / dt, -MAX_FLING_SPEED, MAX_FLING_SPEED)
		_vel_y = lerpf(_vel_y, inst_vel, 0.55)
		return true
	return false

func _end_track() -> bool:
	var was_drag: bool = _dragging
	_tracking = false
	_dragging = false
	if _children_blocked:
		_children_blocked = false
		call_deferred("_restore_children")
	return was_drag

func _restore_children() -> void:
	_set_buttons_interactive(true)
