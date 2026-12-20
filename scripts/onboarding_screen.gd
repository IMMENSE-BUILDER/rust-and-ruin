extends Control

signal start_pressed

const FONT_BOLD := preload("res://assets/fonts/ui_bold.tres")
const FONT_REGULAR := preload("res://assets/fonts/ui_regular.tres")
const PREVIEW_3D_SCRIPT := preload("res://scripts/character_preview_3d.gd")

const COL_BG := Color(0.042, 0.049, 0.062, 1.0)
const COL_CONSOLE_BG := Color(0.055, 0.064, 0.080, 0.96)
const COL_PLATE_BG := Color(0.082, 0.095, 0.116, 0.94)
const COL_PLATE_HOVER := Color(0.125, 0.145, 0.175, 0.98)
const COL_PLATE_ACTIVE := Color(0.165, 0.130, 0.095, 0.98)
const COL_BORDER := Color(0.24, 0.28, 0.34, 0.90)
const COL_BORDER_HOVER := Color(0.56, 0.62, 0.70, 0.95)
const COL_AMBER := Color(0.96, 0.62, 0.22, 1.0)
const COL_AMBER_BRIGHT := Color(1.0, 0.76, 0.36, 1.0)
const COL_TEXT := Color(0.94, 0.93, 0.90, 1.0)
const COL_MUTED := Color(0.62, 0.67, 0.73, 1.0)
const COL_GREEN := Color(0.42, 0.88, 0.56, 1.0)
const COL_RED := Color(0.92, 0.42, 0.38, 1.0)

var _preview_3d: Node3D = null
var _preview_container: SubViewportContainer = null
var _dragging_preview: bool = false
var _last_drag_x: float = 0.0

var _record_badge_lbl: Label
var _char_cards: Dictionary = {}
var _skin_cards: Dictionary = {}
var _map_cards: Dictionary = {}

var _preview_char_lbl: Label
var _preview_skin_lbl: Label
var _preview_zone_lbl: Label
var _map_desc_lbl: Label
var _nameplate_panel: ChamferPanel

var _audio_btn: ChamferButton
var _music_slider: HSlider
var _music_val_lbl: Label
var _sfx_slider: HSlider
var _sfx_val_lbl: Label
var _shake_btn: ChamferButton
var _start_btn: ChamferButton
var _syncing_sliders: bool = false


# ==============================================================================
# CUSTOM NON-RECTANGULAR TACTICAL UI PRIMITIVES (Chamfered / Slanted Polygons)
# ==============================================================================

class LeftConsoleHull extends Control:
	var slant_px: float = 44.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var s := minf(slant_px, w * 0.22)

		# Soft drop shadow / atmospheric feather behind diagonal edge
		var shadow_poly := PackedVector2Array([
			Vector2(w - 6.0, 0.0),
			Vector2(w + 26.0, 0.0),
			Vector2(w - s + 26.0, h),
			Vector2(w - s - 6.0, h),
		])
		draw_colored_polygon(shadow_poly, Color(0.01, 0.015, 0.022, 0.55))

		# Main slanted command hull
		var hull := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(w, 0.0),
			Vector2(w - s, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(hull, COL_CONSOLE_BG)

		# Subtle darker left-edge spine rail
		draw_rect(Rect2(0.0, 0.0, 7.0, h), Color(0.032, 0.038, 0.048, 1.0))
		draw_rect(Rect2(0.0, 0.0, 3.0, 92.0), COL_AMBER)

		# Subtle diagonal tech-grid accents in upper-right of console
		var grid_col := Color(0.32, 0.38, 0.46, 0.065)
		for i in range(6):
			var ox := w - 120.0 + float(i) * 18.0
			draw_line(Vector2(ox, 0.0), Vector2(ox - 54.0, 120.0), grid_col, 1.0, true)

		# Top amber accent rule stopping cleanly at the slant
		draw_line(Vector2(0.0, 1.5), Vector2(w, 1.5), COL_AMBER, 3.0, false)

		# Crisp diagonal bevel edge
		draw_line(Vector2(w, 0.0), Vector2(w - s, h), Color(0.32, 0.37, 0.44, 0.90), 2.0, true)
		# Highlighted amber telemetry segments along the diagonal edge
		var p_top := Vector2(w, 0.0)
		var p_bot := Vector2(w - s, h)
		draw_line(p_top.lerp(p_bot, 0.02), p_top.lerp(p_bot, 0.14), COL_AMBER, 2.5, true)
		draw_line(p_top.lerp(p_bot, 0.84), p_top.lerp(p_bot, 0.96), Color(0.96, 0.62, 0.22, 0.65), 2.0, true)


class StageHudOverlay extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return

		# Subtle bottom gradient vignette so nameplate & START pop against 3D floor
		var steps := 10
		var vig_h := 155.0
		for i in range(steps):
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var y0 := h - vig_h * (1.0 - t0)
			var y1 := h - vig_h * (1.0 - t1)
			var alpha := t1 * t1 * 0.72
			draw_rect(Rect2(0.0, y0, w, y1 - y0 + 1.0), Color(0.025, 0.032, 0.044, alpha))

		# Subtle top vignette for telemetry readability
		for i in range(6):
			var t0 := float(i) / 6.0
			var t1 := float(i + 1) / 6.0
			var y0 := t0 * 64.0
			var y1 := t1 * 64.0
			var alpha := (1.0 - t0) * 0.42
			draw_rect(Rect2(0.0, y0, w, y1 - y0 + 1.0), Color(0.025, 0.032, 0.044, alpha))

		# Tactical targeting corner brackets framing the 3D operative stage
		var brk_col := Color(0.96, 0.62, 0.22, 0.34)
		var b_len := 22.0
		var pad_l := w * 0.17
		var pad_r := w - 22.0
		var pad_t := 58.0
		var pad_b := h - 118.0
		# Top-left bracket
		draw_line(Vector2(pad_l, pad_t), Vector2(pad_l + b_len, pad_t), brk_col, 1.5)
		draw_line(Vector2(pad_l, pad_t), Vector2(pad_l, pad_t + b_len), brk_col, 1.5)
		# Top-right bracket
		draw_line(Vector2(pad_r, pad_t), Vector2(pad_r - b_len, pad_t), brk_col, 1.5)
		draw_line(Vector2(pad_r, pad_t), Vector2(pad_r, pad_t + b_len), brk_col, 1.5)
		# Bottom-left bracket
		draw_line(Vector2(pad_l, pad_b), Vector2(pad_l + b_len, pad_b), brk_col, 1.5)
		draw_line(Vector2(pad_l, pad_b), Vector2(pad_l, pad_b - b_len), brk_col, 1.5)
		# Bottom-right bracket
		draw_line(Vector2(pad_r, pad_b), Vector2(pad_r - b_len, pad_b), brk_col, 1.5)
		draw_line(Vector2(pad_r, pad_b), Vector2(pad_r, pad_b - b_len), brk_col, 1.5)

		# Subtle vertical reticle ticks on right edge
		var tick_col := Color(0.62, 0.67, 0.73, 0.22)
		var mid_y := (pad_t + pad_b) * 0.5
		for k in range(-3, 4):
			var ty := mid_y + float(k) * 18.0
			var tw := 10.0 if k == 0 else 5.0
			draw_line(Vector2(pad_r - tw, ty), Vector2(pad_r, ty), tick_col, 1.2)


class ChamferPanel extends MarginContainer:
	var fill_color: Color = COL_PLATE_BG
	var border_color: Color = COL_BORDER
	var accent_color: Color = COL_AMBER
	var show_left_bar: bool = true
	var left_bar_width: float = 4.0
	var chamfer_tl: float = 0.0
	var chamfer_tr: float = 11.0
	var chamfer_br: float = 0.0
	var chamfer_bl: float = 11.0
	var border_width: float = 1.4

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var pts := _build_chamfer_points(w, h, chamfer_tl, chamfer_tr, chamfer_br, chamfer_bl)
		draw_colored_polygon(pts, fill_color)

		# Subtle top bevel sheen
		var sheen := PackedVector2Array([
			Vector2(chamfer_tl, 0.0),
			Vector2(w - chamfer_tr, 0.0),
			Vector2(w - chamfer_tr * 0.6, minf(14.0, h * 0.35)),
			Vector2(0.0, minf(14.0, h * 0.35)),
		])
		draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.03))

		if show_left_bar:
			var bw := left_bar_width
			var bar := PackedVector2Array([
				Vector2(0.0, chamfer_tl),
				Vector2(bw, chamfer_tl),
				Vector2(bw, h - maxf(0.0, chamfer_bl - bw)),
				Vector2(0.0, h - chamfer_bl),
			])
			draw_colored_polygon(bar, accent_color)

		var outline := PackedVector2Array(pts)
		outline.append(pts[0])
		draw_polyline(outline, border_color, border_width, true)

	static func _build_chamfer_points(w: float, h: float, tl: float, tr: float, br: float, bl: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		if tl > 0.0:
			pts.append(Vector2(0.0, tl))
			pts.append(Vector2(tl, 0.0))
		else:
			pts.append(Vector2(0.0, 0.0))
		if tr > 0.0:
			pts.append(Vector2(w - tr, 0.0))
			pts.append(Vector2(w, tr))
		else:
			pts.append(Vector2(w, 0.0))
		if br > 0.0:
			pts.append(Vector2(w, h - br))
			pts.append(Vector2(w - br, h))
		else:
			pts.append(Vector2(w, h))
		if bl > 0.0:
			pts.append(Vector2(bl, h))
			pts.append(Vector2(0.0, h - bl))
		else:
			pts.append(Vector2(0.0, h))
		return pts


class ChamferButton extends Button:
	var fill_normal: Color = COL_PLATE_BG
	var fill_hover: Color = COL_PLATE_HOVER
	var fill_pressed: Color = Color(0.20, 0.16, 0.11, 0.98)
	var border_normal: Color = COL_BORDER
	var border_hover: Color = COL_BORDER_HOVER
	var accent_color: Color = COL_AMBER
	var is_selected: bool = false
	var show_left_bar: bool = true
	var left_bar_width: float = 4.0
	var chamfer_tl: float = 0.0
	var chamfer_tr: float = 10.0
	var chamfer_br: float = 0.0
	var chamfer_bl: float = 10.0
	var slant_skew: float = 0.0
	var is_cta: bool = false

	var _hovered: bool = false
	var _pressed_down: bool = false
	var _label: Label = null

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		text = ""
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("disabled", empty)
		add_theme_stylebox_override("focus", empty)
		mouse_entered.connect(func():
			_hovered = true
			queue_redraw()
		)
		mouse_exited.connect(func():
			_hovered = false
			_pressed_down = false
			queue_redraw()
		)
		button_down.connect(func():
			_pressed_down = true
			queue_redraw()
		)
		button_up.connect(func():
			_pressed_down = false
			queue_redraw()
		)

	func set_label(p_text: String, p_font: Font, p_size: int, p_color: Color, p_outline: int = 0) -> Label:
		if _label == null:
			_label = Label.new()
			_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_label)
		_label.text = p_text
		_label.add_theme_font_override("font", p_font)
		_label.add_theme_font_size_override("font_size", p_size)
		_label.add_theme_color_override("font_color", p_color)
		_label.add_theme_constant_override("outline_size", p_outline)
		return _label

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return

		var pts: PackedVector2Array
		if slant_skew > 0.0:
			var sk := minf(slant_skew, w * 0.25)
			pts = PackedVector2Array([
				Vector2(sk, 0.0),
				Vector2(w, 0.0),
				Vector2(w - sk, h),
				Vector2(0.0, h),
			])
		else:
			pts = ChamferPanel._build_chamfer_points(w, h, chamfer_tl, chamfer_tr, chamfer_br, chamfer_bl)

		var bg := fill_normal
		var bdr := border_normal
		if _pressed_down:
			bg = fill_pressed
			bdr = accent_color
		elif _hovered:
			bg = fill_hover
			bdr = accent_color if (is_selected or is_cta) else border_hover
		elif is_selected:
			bdr = accent_color

		draw_colored_polygon(pts, bg)

		# Upper specular metallic band
		if slant_skew > 0.0:
			var sk := minf(slant_skew, w * 0.25)
			var mid_sk := sk * 0.55
			var sheen := PackedVector2Array([
				Vector2(sk, 0.0),
				Vector2(w, 0.0),
				Vector2(w - mid_sk, h * 0.45),
				Vector2(sk - mid_sk, h * 0.45),
			])
			draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.12 if is_cta else 0.04))
		else:
			var sheen := PackedVector2Array([
				Vector2(chamfer_tl, 0.0),
				Vector2(w - chamfer_tr, 0.0),
				Vector2(w, minf(16.0, h * 0.42)),
				Vector2(0.0, minf(16.0, h * 0.42)),
			])
			draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.09 if is_cta else 0.03))

		# CTA left hazard accent strip
		if is_cta and slant_skew > 0.0:
			var sk := minf(slant_skew, w * 0.25)
			var strip := PackedVector2Array([
				Vector2(sk, 0.0),
				Vector2(sk + 10.0, 0.0),
				Vector2(10.0, h),
				Vector2(0.0, h),
			])
			draw_colored_polygon(strip, Color(0.08, 0.06, 0.04, 0.55))
		elif show_left_bar and slant_skew <= 0.0:
			var bw := left_bar_width if is_selected else 3.0
			var bar_col := accent_color if is_selected else (border_hover if _hovered else Color(0.32, 0.36, 0.42, 0.85))
			var bar := PackedVector2Array([
				Vector2(0.0, chamfer_tl),
				Vector2(bw, chamfer_tl),
				Vector2(bw, h - maxf(0.0, chamfer_bl - bw)),
				Vector2(0.0, h - chamfer_bl),
			])
			draw_colored_polygon(bar, bar_col)

		# Selected top-right corner tactical notch
		if is_selected and chamfer_tr > 2.0 and slant_skew <= 0.0:
			var notch := PackedVector2Array([
				Vector2(w - chamfer_tr - 6.0, 0.0),
				Vector2(w - chamfer_tr, 0.0),
				Vector2(w, chamfer_tr),
				Vector2(w, chamfer_tr + 6.0),
			])
			draw_colored_polygon(notch, accent_color)

		var outline := PackedVector2Array(pts)
		outline.append(pts[0])
		draw_polyline(outline, bdr, 2.0 if (is_selected or is_cta) else 1.2, true)


class SlantedTag extends Control:
	var tag_text: String = "01"
	var bg_color: Color = COL_AMBER
	var text_color: Color = Color(0.05, 0.05, 0.06, 1.0)

	func _init(p_text: String = "01") -> void:
		tag_text = p_text
		custom_minimum_size = Vector2(30, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sk := 5.0
		var poly := PackedVector2Array([
			Vector2(sk, 0.0),
			Vector2(w, 0.0),
			Vector2(w - sk, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(poly, bg_color)
		var f_size := 11
		var t_size := FONT_BOLD.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size)
		var pos := Vector2((w - t_size.x) * 0.5, (h + t_size.y * 0.58) * 0.5)
		draw_string(FONT_BOLD, pos, tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, f_size, text_color)


class SlantedSwatch extends Control:
	var primary_color: Color = Color(0.3, 0.35, 0.25)
	var accent_color: Color = COL_AMBER

	func _init(c1: Color, c2: Color) -> void:
		primary_color = c1
		accent_color = c2
		custom_minimum_size = Vector2(0, 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 6.0 or h <= 2.0:
			return
		var sk := 6.0
		var split := w * 0.66
		var gap := 3.0

		var p1 := PackedVector2Array([
			Vector2(sk, 0.0),
			Vector2(split, 0.0),
			Vector2(split - sk, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(p1, primary_color)

		var p2 := PackedVector2Array([
			Vector2(split + gap, 0.0),
			Vector2(w, 0.0),
			Vector2(w - sk, h),
			Vector2(split + gap - sk, h),
		])
		draw_colored_polygon(p2, accent_color)


class TacticalRule extends Control:
	var line_color: Color = Color(0.34, 0.39, 0.46, 0.55)

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(20, 8)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var mid := size.y * 0.5
		if w <= 4.0:
			return
		draw_line(Vector2(0.0, mid), Vector2(w - 10.0, mid), line_color, 1.2)
		draw_line(Vector2(w - 10.0, mid), Vector2(w - 4.0, mid + 3.0), COL_AMBER * Color(1, 1, 1, 0.65), 1.4, true)


# ==============================================================================
# LIFECYCLE & UI CONSTRUCTION
# ==============================================================================

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

	GameState.selected_map_changed.connect(func(_id: String): refresh_all())
	GameState.character_appearance_changed.connect(_on_appearance_changed)
	GameState.stats_changed.connect(refresh_all)
	refresh_all()


func _make_section_header(parent: Control, index_tag: String, title_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)

	var tag := SlantedTag.new(index_tag)
	row.add_child(tag)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", FONT_BOLD)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.text = title_text
	row.add_child(lbl)

	var rule := TacticalRule.new()
	row.add_child(rule)


func _style_tactical_slider(slider: HSlider) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.048, 0.06, 0.95)
	bg.border_color = Color(0.28, 0.32, 0.38, 0.85)
	bg.set_border_width_all(1)
	bg.content_margin_top = 4.0
	bg.content_margin_bottom = 4.0

	var fill := StyleBoxFlat.new()
	fill.bg_color = COL_AMBER
	fill.content_margin_top = 4.0
	fill.content_margin_bottom = 4.0

	var fill_hl := StyleBoxFlat.new()
	fill_hl.bg_color = COL_AMBER_BRIGHT
	fill_hl.content_margin_top = 4.0
	fill_hl.content_margin_bottom = 4.0

	slider.add_theme_stylebox_override("slider", bg)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)


func _build_ui() -> void:
	# Base dark slate backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# ================= RIGHT: LIVE 3D OPERATIVE STAGE =================
	# Starts at 0.38 so it tucks cleanly behind the slanted left console edge
	var stage_root := Control.new()
	stage_root.anchor_left = 0.38
	stage_root.anchor_top = 0.0
	stage_root.anchor_right = 1.0
	stage_root.anchor_bottom = 1.0
	stage_root.offset_left = 0.0
	stage_root.offset_top = 0.0
	stage_root.offset_right = 0.0
	stage_root.offset_bottom = 0.0
	add_child(stage_root)

	_preview_container = SubViewportContainer.new()
	_preview_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_container.stretch = true
	_preview_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_preview_container.gui_input.connect(_on_preview_gui_input)
	stage_root.add_child(_preview_container)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_preview_container.add_child(vp)

	_preview_3d = Node3D.new()
	_preview_3d.set_script(PREVIEW_3D_SCRIPT)
	vp.add_child(_preview_3d)

	var stage_hud := StageHudOverlay.new()
	stage_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_root.add_child(stage_hud)

	# ================= LEFT: SLANTED TACTICAL COMMAND CONSOLE =================
	var left_root := Control.new()
	left_root.anchor_left = 0.0
	left_root.anchor_top = 0.0
	left_root.anchor_right = 0.50
	left_root.anchor_bottom = 1.0
	left_root.offset_left = 0.0
	left_root.offset_top = 0.0
	left_root.offset_right = 0.0
	left_root.offset_bottom = 0.0
	left_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(left_root)

	var console_hull := LeftConsoleHull.new()
	console_hull.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_root.add_child(console_hull)

	var left_margin := MarginContainer.new()
	left_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_margin.add_theme_constant_override("margin_left", 22)
	left_margin.add_theme_constant_override("margin_right", 56)
	left_margin.add_theme_constant_override("margin_top", 14)
	left_margin.add_theme_constant_override("margin_bottom", 12)
	left_root.add_child(left_margin)

	var left_vbox := VBoxContainer.new()
	left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_vbox)

	# --- Title Header (Open architectural typography, no boxy card) ---
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vbox.add_child(title_row)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", -2)
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.add_theme_font_override("font", FONT_BOLD)
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", COL_AMBER)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_lbl.text = "RUST AND RUIN"
	title_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.add_theme_font_override("font", FONT_REGULAR)
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", COL_MUTED)
	sub_lbl.text = "TACTICAL SURVIVAL DEFENSE  //  PRE-DEPLOYMENT BRIEFING"
	title_col.add_child(sub_lbl)

	# Scrollable container for all 5 left menu sections (fits cleanly without scrollbar at 1280x720)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	left_vbox.add_child(scroll)

	var menu_stack := VBoxContainer.new()
	menu_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_stack.add_theme_constant_override("separation", 10)
	scroll.add_child(menu_stack)

	_build_section_survivor(menu_stack)
	_build_section_skins(menu_stack)
	_build_section_map(menu_stack)
	_build_section_audio(menu_stack)
	_build_section_controls(menu_stack)

	# ================= RIGHT OVERLAYS: TOP TELEMETRY & BOTTOM LAUNCH DOCK =================
	_build_right_top_telemetry()
	_build_right_bottom_dock()


func _build_section_survivor(parent: VBoxContainer) -> void:
	var sec := VBoxContainer.new()
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 6)
	parent.add_child(sec)

	_make_section_header(sec, "01", "SURVIVOR & GENDER")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	sec.add_child(row)

	for char_id in GameState.CHARACTER_ORDER:
		var info: Dictionary = GameState.CHARACTER_CATALOG[char_id]
		var btn := ChamferButton.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.chamfer_tr = 11.0
		btn.chamfer_bl = 9.0
		btn.text = ""

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 5)
		m.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(m)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 1)
		m.add_child(cv)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(top)

		var t_lbl := Label.new()
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.add_theme_font_override("font", FONT_BOLD)
		t_lbl.add_theme_font_size_override("font_size", 14)
		t_lbl.text = String(info["short"])
		top.add_child(t_lbl)

		var b_lbl := Label.new()
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_lbl.add_theme_font_override("font", FONT_BOLD)
		b_lbl.add_theme_font_size_override("font_size", 10)
		b_lbl.text = "ACTIVE"
		top.add_child(b_lbl)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.add_theme_font_override("font", FONT_REGULAR)
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.text = String(info["tag"])
		cv.add_child(tag_lbl)

		var cid: String = char_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_character(cid)
		)
		row.add_child(btn)
		_char_cards[char_id] = {"btn": btn, "title": t_lbl, "tag": tag_lbl, "badge": b_lbl}


func _build_section_skins(parent: VBoxContainer) -> void:
	var sec := VBoxContainer.new()
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 6)
	parent.add_child(sec)

	_make_section_header(sec, "02", "TACTICAL SKINS")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	sec.add_child(grid)

	for skin_id in GameState.SKIN_ORDER:
		var info: Dictionary = GameState.SKIN_CATALOG[skin_id]
		var btn := ChamferButton.new()
		btn.custom_minimum_size = Vector2(0, 64)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.chamfer_tr = 11.0
		btn.chamfer_bl = 9.0
		btn.text = ""

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 6)
		m.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(m)

		var sv := VBoxContainer.new()
		sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 3)
		m.add_child(sv)

		var swatch := SlantedSwatch.new(
			info.get("ui_primary", Color(0.3, 0.35, 0.25)),
			info.get("ui_accent", COL_AMBER)
		)
		sv.add_child(swatch)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_override("font", FONT_BOLD)
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.text = String(info["name"])
		sv.add_child(name_lbl)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.add_theme_font_override("font", FONT_REGULAR)
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.text = String(info["tag"])
		sv.add_child(tag_lbl)

		var sid: String = skin_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_skin(sid)
		)
		grid.add_child(btn)
		_skin_cards[skin_id] = {"btn": btn, "name": name_lbl, "tag": tag_lbl}


func _build_section_map(parent: VBoxContainer) -> void:
	var sec := VBoxContainer.new()
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 6)
	parent.add_child(sec)

	_make_section_header(sec, "03", "DEPLOYMENT ZONE")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	sec.add_child(row)

	for map_id in GameState.MAP_ORDER:
		var info: Dictionary = GameState.MAP_CATALOG[map_id]
		var btn := ChamferButton.new()
		btn.custom_minimum_size = Vector2(0, 50)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.chamfer_tr = 11.0
		btn.chamfer_bl = 9.0
		btn.text = ""

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 5)
		m.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(m)

		var bv := VBoxContainer.new()
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 1)
		m.add_child(bv)

		var t_lbl := Label.new()
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.add_theme_font_override("font", FONT_BOLD)
		t_lbl.add_theme_font_size_override("font_size", 13)
		t_lbl.text = String(info["short"])
		bv.add_child(t_lbl)

		var sub_row := HBoxContainer.new()
		sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(sub_row)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_lbl.add_theme_font_override("font", FONT_REGULAR)
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.text = String(info["tag"])
		sub_row.add_child(tag_lbl)

		var b_lbl := Label.new()
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_lbl.add_theme_font_override("font", FONT_BOLD)
		b_lbl.add_theme_font_size_override("font_size", 10)
		b_lbl.text = "ACTIVE"
		sub_row.add_child(b_lbl)

		var mid: String = map_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_map(mid)
		)
		row.add_child(btn)
		_map_cards[map_id] = {"btn": btn, "title": t_lbl, "tag": tag_lbl, "badge": b_lbl}

	_map_desc_lbl = Label.new()
	_map_desc_lbl.add_theme_font_override("font", FONT_REGULAR)
	_map_desc_lbl.add_theme_font_size_override("font_size", 11)
	_map_desc_lbl.add_theme_color_override("font_color", COL_MUTED)
	_map_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sec.add_child(_map_desc_lbl)


func _build_section_audio(parent: VBoxContainer) -> void:
	var sec := VBoxContainer.new()
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 6)
	parent.add_child(sec)

	_make_section_header(sec, "04", "AUDIO & SETTINGS")

	# Compact side-by-side toggles for Master Audio & Camera Shake
	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", 10)
	sec.add_child(toggle_row)

	# Master Audio
	var audio_wrap := HBoxContainer.new()
	audio_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	audio_wrap.add_theme_constant_override("separation", 8)
	toggle_row.add_child(audio_wrap)

	var mute_lbl := Label.new()
	mute_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mute_lbl.add_theme_font_override("font", FONT_BOLD)
	mute_lbl.add_theme_font_size_override("font_size", 12)
	mute_lbl.add_theme_color_override("font_color", COL_TEXT)
	mute_lbl.text = "MASTER AUDIO"
	audio_wrap.add_child(mute_lbl)

	_audio_btn = ChamferButton.new()
	_audio_btn.custom_minimum_size = Vector2(68, 26)
	_audio_btn.slant_skew = 7.0
	_audio_btn.add_theme_font_override("font", FONT_BOLD)
	_audio_btn.add_theme_font_size_override("font_size", 12)
	_audio_btn.pressed.connect(func():
		AudioManager.set_muted(not GameState.muted)
		if not GameState.muted:
			AudioManager.play_sfx("ui_click", -3.0)
		refresh_all()
	)
	audio_wrap.add_child(_audio_btn)

	# Camera Shake
	var shake_wrap := HBoxContainer.new()
	shake_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_wrap.add_theme_constant_override("separation", 8)
	toggle_row.add_child(shake_wrap)

	var shake_lbl := Label.new()
	shake_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_lbl.add_theme_font_override("font", FONT_BOLD)
	shake_lbl.add_theme_font_size_override("font_size", 12)
	shake_lbl.add_theme_color_override("font_color", COL_TEXT)
	shake_lbl.text = "CAMERA SHAKE"
	shake_wrap.add_child(shake_lbl)

	_shake_btn = ChamferButton.new()
	_shake_btn.custom_minimum_size = Vector2(68, 26)
	_shake_btn.slant_skew = 7.0
	_shake_btn.add_theme_font_override("font", FONT_BOLD)
	_shake_btn.add_theme_font_size_override("font_size", 12)
	_shake_btn.pressed.connect(func():
		GameState.screen_shake_enabled = not GameState.screen_shake_enabled
		GameState.save_records()
		AudioManager.play_sfx("ui_click", -3.0)
		refresh_all()
	)
	shake_wrap.add_child(_shake_btn)

	# Music Volume Slider
	var music_row := HBoxContainer.new()
	music_row.add_theme_constant_override("separation", 10)
	sec.add_child(music_row)

	var music_lbl := Label.new()
	music_lbl.custom_minimum_size = Vector2(76, 0)
	music_lbl.add_theme_font_override("font", FONT_REGULAR)
	music_lbl.add_theme_font_size_override("font_size", 11)
	music_lbl.add_theme_color_override("font_color", COL_MUTED)
	music_lbl.text = "MUSIC VOL"
	music_row.add_child(music_lbl)

	_music_slider = HSlider.new()
	_music_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_music_slider.min_value = 0.0
	_music_slider.max_value = 100.0
	_music_slider.step = 5.0
	_music_slider.focus_mode = Control.FOCUS_NONE
	_style_tactical_slider(_music_slider)
	_music_slider.value_changed.connect(func(v: float):
		if _syncing_sliders:
			return
		AudioManager.set_music_volume(v / 100.0)
		_music_val_lbl.text = "%d%%" % int(round(v))
	)
	music_row.add_child(_music_slider)

	_music_val_lbl = Label.new()
	_music_val_lbl.custom_minimum_size = Vector2(38, 0)
	_music_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_music_val_lbl.add_theme_font_override("font", FONT_BOLD)
	_music_val_lbl.add_theme_font_size_override("font_size", 11)
	_music_val_lbl.text = "80%"
	music_row.add_child(_music_val_lbl)

	# SFX Volume Slider
	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 10)
	sec.add_child(sfx_row)

	var sfx_lbl := Label.new()
	sfx_lbl.custom_minimum_size = Vector2(76, 0)
	sfx_lbl.add_theme_font_override("font", FONT_REGULAR)
	sfx_lbl.add_theme_font_size_override("font_size", 11)
	sfx_lbl.add_theme_color_override("font_color", COL_MUTED)
	sfx_lbl.text = "SFX VOL"
	sfx_row.add_child(sfx_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 100.0
	_sfx_slider.step = 5.0
	_sfx_slider.focus_mode = Control.FOCUS_NONE
	_style_tactical_slider(_sfx_slider)
	_sfx_slider.value_changed.connect(func(v: float):
		if _syncing_sliders:
			return
		AudioManager.set_sfx_volume(v / 100.0)
		_sfx_val_lbl.text = "%d%%" % int(round(v))
	)
	_sfx_slider.drag_ended.connect(func(_changed: bool):
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
	)
	sfx_row.add_child(_sfx_slider)

	_sfx_val_lbl = Label.new()
	_sfx_val_lbl.custom_minimum_size = Vector2(38, 0)
	_sfx_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sfx_val_lbl.add_theme_font_override("font", FONT_BOLD)
	_sfx_val_lbl.add_theme_font_size_override("font_size", 11)
	_sfx_val_lbl.text = "85%"
	sfx_row.add_child(_sfx_val_lbl)


func _build_section_controls(parent: VBoxContainer) -> void:
	var sec := VBoxContainer.new()
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec.add_theme_constant_override("separation", 6)
	parent.add_child(sec)

	_make_section_header(sec, "05", "FIELD CONTROLS")

	var ctrl_grid := GridContainer.new()
	ctrl_grid.columns = 3
	ctrl_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_grid.add_theme_constant_override("h_separation", 8)
	ctrl_grid.add_theme_constant_override("v_separation", 5)
	sec.add_child(ctrl_grid)

	var bindings := [
		["WASD / SHF", "Walk / Run"],
		["LMB / R", "Fire / Reload"],
		["F", "Sword Slash"],
		["Q / WHL", "Swap Gun"],
		["SPACE", "Jump"],
		["1–8 / G", "Build / Frag"],
	]
	for pair in bindings:
		var item := HBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_constant_override("separation", 6)
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ctrl_grid.add_child(item)

		var cap := ChamferPanel.new()
		cap.fill_color = Color(0.11, 0.13, 0.16, 0.96)
		cap.border_color = Color(0.75, 0.48, 0.18, 0.85)
		cap.show_left_bar = false
		cap.chamfer_tr = 5.0
		cap.chamfer_bl = 5.0
		cap.border_width = 1.1
		cap.custom_minimum_size = Vector2(62, 22)
		cap.add_theme_constant_override("margin_left", 6)
		cap.add_theme_constant_override("margin_right", 6)
		cap.add_theme_constant_override("margin_top", 2)
		cap.add_theme_constant_override("margin_bottom", 2)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(cap)

		var key_lbl := Label.new()
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_lbl.add_theme_font_override("font", FONT_BOLD)
		key_lbl.add_theme_font_size_override("font_size", 10)
		key_lbl.add_theme_color_override("font_color", COL_AMBER)
		key_lbl.text = String(pair[0])
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.add_child(key_lbl)

		var act_lbl := Label.new()
		act_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		act_lbl.add_theme_font_override("font", FONT_REGULAR)
		act_lbl.add_theme_font_size_override("font_size", 11)
		act_lbl.add_theme_color_override("font_color", COL_TEXT)
		act_lbl.text = String(pair[1])
		act_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(act_lbl)


func _build_right_top_telemetry() -> void:
	var top_bar := MarginContainer.new()
	top_bar.anchor_left = 0.50
	top_bar.anchor_top = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 92.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("margin_left", 14)
	top_bar.add_theme_constant_override("margin_right", 22)
	top_bar.add_theme_constant_override("margin_top", 14)
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(hbox)

	var live_col := VBoxContainer.new()
	live_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	live_col.add_theme_constant_override("separation", 0)
	live_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(live_col)

	var live_tag := Label.new()
	live_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_tag.add_theme_font_override("font", FONT_BOLD)
	live_tag.add_theme_font_size_override("font_size", 11)
	live_tag.add_theme_color_override("font_color", COL_AMBER)
	live_tag.text = "● LIVE 3D OPERATIVE PREVIEW"
	live_col.add_child(live_tag)

	var drag_hint := Label.new()
	drag_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_hint.add_theme_font_override("font", FONT_REGULAR)
	drag_hint.add_theme_font_size_override("font_size", 10)
	drag_hint.add_theme_color_override("font_color", COL_MUTED)
	drag_hint.text = "DRAG STAGE TO ROTATE  //  360° INSPECT"
	live_col.add_child(drag_hint)

	var right_col := VBoxContainer.new()
	right_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	right_col.add_theme_constant_override("separation", 6)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(right_col)

	var badge := ChamferPanel.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.fill_color = Color(0.075, 0.088, 0.110, 0.90)
	badge.border_color = Color(0.76, 0.48, 0.20, 0.88)
	badge.accent_color = COL_AMBER
	badge.chamfer_tr = 10.0
	badge.chamfer_bl = 10.0
	badge.add_theme_constant_override("margin_left", 14)
	badge.add_theme_constant_override("margin_right", 14)
	badge.add_theme_constant_override("margin_top", 6)
	badge.add_theme_constant_override("margin_bottom", 6)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(badge)

	_record_badge_lbl = Label.new()
	_record_badge_lbl.add_theme_font_override("font", FONT_BOLD)
	_record_badge_lbl.add_theme_font_size_override("font_size", 12)
	_record_badge_lbl.add_theme_color_override("font_color", COL_AMBER)
	_record_badge_lbl.text = "STATUS: READY FOR DEPLOYMENT"
	_record_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(_record_badge_lbl)

	var offload_btn := ChamferButton.new()
	offload_btn.name = "DashboardOffloadBtn"
	offload_btn.custom_minimum_size = Vector2(160, 28)
	offload_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	offload_btn.slant_skew = 8.0
	offload_btn.fill_normal = Color(0.075, 0.115, 0.145, 0.94)
	offload_btn.fill_hover = Color(0.115, 0.175, 0.220, 0.98)
	offload_btn.fill_pressed = Color(0.055, 0.085, 0.110, 0.98)
	offload_btn.border_normal = Color(0.36, 0.72, 0.86, 0.88)
	offload_btn.border_hover = Color(0.55, 0.88, 1.0, 1.0)
	offload_btn.accent_color = Color(0.45, 0.88, 1.0, 1.0)
	offload_btn.tooltip_text = "Suspend 3D rendering, physics, and audio to free CPU/GPU [F10]"
	offload_btn.set_label("OFFLOAD (0% GPU)", FONT_BOLD, 11, Color(0.58, 0.90, 1.0, 1.0), 0)
	offload_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		PulpNoirTheme.enter_offload()
	)
	right_col.add_child(offload_btn)


func _build_right_bottom_dock() -> void:
	var bot_bar := MarginContainer.new()
	bot_bar.anchor_left = 0.48
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -104.0
	bot_bar.offset_bottom = 0.0
	bot_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	bot_bar.add_theme_constant_override("margin_left", 16)
	bot_bar.add_theme_constant_override("margin_right", 22)
	bot_bar.add_theme_constant_override("margin_bottom", 16)
	add_child(bot_bar)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_END
	dock_row.add_theme_constant_override("separation", 14)
	dock_row.mouse_filter = Control.MOUSE_FILTER_PASS
	bot_bar.add_child(dock_row)

	# --- Chamfered Operative Nameplate & Turntable Controls ---
	_nameplate_panel = ChamferPanel.new()
	_nameplate_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nameplate_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_nameplate_panel.fill_color = Color(0.062, 0.074, 0.094, 0.90)
	_nameplate_panel.border_color = Color(0.32, 0.37, 0.44, 0.85)
	_nameplate_panel.accent_color = COL_AMBER
	_nameplate_panel.chamfer_tr = 14.0
	_nameplate_panel.chamfer_bl = 10.0
	_nameplate_panel.add_theme_constant_override("margin_left", 14)
	_nameplate_panel.add_theme_constant_override("margin_right", 12)
	_nameplate_panel.add_theme_constant_override("margin_top", 8)
	_nameplate_panel.add_theme_constant_override("margin_bottom", 8)
	dock_row.add_child(_nameplate_panel)

	var np_row := HBoxContainer.new()
	np_row.add_theme_constant_override("separation", 8)
	_nameplate_panel.add_child(np_row)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 1)
	np_row.add_child(info_col)

	_preview_char_lbl = Label.new()
	_preview_char_lbl.add_theme_font_override("font", FONT_BOLD)
	_preview_char_lbl.add_theme_font_size_override("font_size", 16)
	_preview_char_lbl.add_theme_color_override("font_color", COL_TEXT)
	_preview_char_lbl.text = "MALE SURVIVOR"
	info_col.add_child(_preview_char_lbl)

	_preview_skin_lbl = Label.new()
	_preview_skin_lbl.add_theme_font_override("font", FONT_BOLD)
	_preview_skin_lbl.add_theme_font_size_override("font_size", 11)
	_preview_skin_lbl.add_theme_color_override("font_color", COL_AMBER)
	_preview_skin_lbl.text = "URBAN SCAVENGER"
	info_col.add_child(_preview_skin_lbl)

	_preview_zone_lbl = Label.new()
	_preview_zone_lbl.add_theme_font_override("font", FONT_REGULAR)
	_preview_zone_lbl.add_theme_font_size_override("font_size", 10)
	_preview_zone_lbl.add_theme_color_override("font_color", COL_MUTED)
	_preview_zone_lbl.text = "DROP ZONE: RUINED INTERSECTION"
	info_col.add_child(_preview_zone_lbl)

	var rot_l := ChamferButton.new()
	rot_l.custom_minimum_size = Vector2(34, 34)
	rot_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rot_l.show_left_bar = false
	rot_l.chamfer_tr = 7.0
	rot_l.chamfer_bl = 7.0
	rot_l.set_label("◀", FONT_BOLD, 13, COL_TEXT, 0)
	rot_l.pressed.connect(func():
		if is_instance_valid(_preview_3d) and _preview_3d.has_method("rotate_by"):
			_preview_3d.rotate_by(-0.65)
	)
	np_row.add_child(rot_l)

	var rot_r := ChamferButton.new()
	rot_r.custom_minimum_size = Vector2(34, 34)
	rot_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rot_r.show_left_bar = false
	rot_r.chamfer_tr = 7.0
	rot_r.chamfer_bl = 7.0
	rot_r.set_label("▶", FONT_BOLD, 13, COL_TEXT, 0)
	rot_r.pressed.connect(func():
		if is_instance_valid(_preview_3d) and _preview_3d.has_method("rotate_by"):
			_preview_3d.rotate_by(0.65)
	)
	np_row.add_child(rot_r)

	# --- Bottom-Right Slanted START Launch Block ---
	var start_col := VBoxContainer.new()
	start_col.size_flags_vertical = Control.SIZE_SHRINK_END
	start_col.add_theme_constant_override("separation", 3)
	dock_row.add_child(start_col)

	var ready_tag := Label.new()
	ready_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ready_tag.add_theme_font_override("font", FONT_BOLD)
	ready_tag.add_theme_font_size_override("font_size", 10)
	ready_tag.add_theme_color_override("font_color", COL_AMBER)
	ready_tag.text = "HELICOPTER INSERTION READY ▶"
	ready_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_col.add_child(ready_tag)

	_start_btn = ChamferButton.new()
	_start_btn.custom_minimum_size = Vector2(226, 56)
	_start_btn.slant_skew = 16.0
	_start_btn.is_cta = true
	_start_btn.fill_normal = Color(0.95, 0.58, 0.16, 1.0)
	_start_btn.fill_hover = Color(1.0, 0.69, 0.26, 1.0)
	_start_btn.fill_pressed = Color(0.72, 0.38, 0.10, 1.0)
	_start_btn.border_normal = Color(1.0, 0.80, 0.44, 1.0)
	_start_btn.border_hover = Color(1.0, 0.90, 0.62, 1.0)
	_start_btn.accent_color = Color(1.0, 0.88, 0.58, 1.0)
	_start_btn.set_label("START", FONT_BOLD, 25, Color(0.05, 0.04, 0.03), 0)
	_start_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -2.5, 0.02)
		start_pressed.emit()
	)
	start_col.add_child(_start_btn)


# ==============================================================================
# INPUT & STATE SYNCHRONIZATION
# ==============================================================================

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_preview = event.pressed
		_last_drag_x = event.position.x
		if is_instance_valid(_preview_3d) and _preview_3d.has_method("set_auto_rotate"):
			_preview_3d.set_auto_rotate(not _dragging_preview)
	elif event is InputEventMouseMotion and _dragging_preview:
		var dx: float = event.position.x - _last_drag_x
		_last_drag_x = event.position.x
		if is_instance_valid(_preview_3d) and _preview_3d.has_method("rotate_by"):
			_preview_3d.rotate_by(dx * 0.012)


func _on_appearance_changed(character_id: String, skin_id: String) -> void:
	if is_instance_valid(_preview_3d) and _preview_3d.has_method("apply_appearance"):
		_preview_3d.apply_appearance(character_id, skin_id)
	refresh_all()


func refresh_all() -> void:
	if not is_inside_tree():
		return

	# Sync 3D preview
	if is_instance_valid(_preview_3d) and _preview_3d.has_method("apply_appearance"):
		_preview_3d.apply_appearance(GameState.selected_character_id, GameState.selected_skin_id)

	# Best record badge
	if GameState.best_wave > 0 or GameState.high_score > 0:
		_record_badge_lbl.text = "BEST WAVE: %d   |   HIGH SCORE: %d" % [GameState.best_wave, GameState.high_score]
	else:
		_record_badge_lbl.text = "STATUS: READY FOR DEPLOYMENT"

	# Gender cards
	for char_id in GameState.CHARACTER_ORDER:
		var card: Dictionary = _char_cards.get(char_id, {})
		if card.is_empty():
			continue
		var is_sel: bool = (String(char_id) == GameState.selected_character_id)
		var btn: ChamferButton = card["btn"]
		var t_lbl: Label = card["title"]
		var tag_lbl: Label = card["tag"]
		var b_lbl: Label = card["badge"]
		btn.is_selected = is_sel
		btn.accent_color = COL_AMBER
		if is_sel:
			btn.fill_normal = COL_PLATE_ACTIVE
			btn.fill_hover = Color(0.21, 0.16, 0.11, 0.98)
			t_lbl.add_theme_color_override("font_color", COL_AMBER)
			tag_lbl.add_theme_color_override("font_color", COL_TEXT)
			b_lbl.text = "ACTIVE"
			b_lbl.add_theme_color_override("font_color", COL_AMBER)
		else:
			btn.fill_normal = COL_PLATE_BG
			btn.fill_hover = COL_PLATE_HOVER
			t_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88))
			tag_lbl.add_theme_color_override("font_color", COL_MUTED)
			b_lbl.text = "SELECT"
			b_lbl.add_theme_color_override("font_color", COL_MUTED)
		btn.queue_redraw()

	# Skin cards
	for skin_id in GameState.SKIN_ORDER:
		var card: Dictionary = _skin_cards.get(skin_id, {})
		if card.is_empty():
			continue
		var info: Dictionary = GameState.SKIN_CATALOG[skin_id]
		var is_sel: bool = (String(skin_id) == GameState.selected_skin_id)
		var accent: Color = info.get("ui_accent", COL_AMBER)
		var btn: ChamferButton = card["btn"]
		var name_lbl: Label = card["name"]
		var tag_lbl: Label = card["tag"]
		btn.is_selected = is_sel
		btn.accent_color = accent
		if is_sel:
			btn.fill_normal = Color(0.12, 0.15, 0.19, 0.98)
			btn.fill_hover = Color(0.16, 0.19, 0.24, 0.98)
			name_lbl.add_theme_color_override("font_color", accent)
			tag_lbl.add_theme_color_override("font_color", COL_TEXT)
		else:
			btn.fill_normal = COL_PLATE_BG
			btn.fill_hover = COL_PLATE_HOVER
			name_lbl.add_theme_color_override("font_color", Color(0.86, 0.87, 0.89))
			tag_lbl.add_theme_color_override("font_color", COL_MUTED)
		btn.queue_redraw()

	# Map cards
	for map_id in GameState.MAP_ORDER:
		var card: Dictionary = _map_cards.get(map_id, {})
		if card.is_empty():
			continue
		var info: Dictionary = GameState.MAP_CATALOG[map_id]
		var is_sel: bool = (String(map_id) == GameState.selected_map_id)
		var accent: Color = info.get("accent", COL_AMBER)
		var btn: ChamferButton = card["btn"]
		var t_lbl: Label = card["title"]
		var tag_lbl: Label = card["tag"]
		var b_lbl: Label = card["badge"]
		btn.is_selected = is_sel
		btn.accent_color = accent
		if is_sel:
			btn.fill_normal = Color(0.09, 0.15, 0.21, 0.98) if map_id == "frostbite_plaza" else COL_PLATE_ACTIVE
			btn.fill_hover = btn.fill_normal.lightened(0.08)
			t_lbl.add_theme_color_override("font_color", accent)
			tag_lbl.add_theme_color_override("font_color", COL_TEXT)
			b_lbl.text = "ACTIVE"
			b_lbl.add_theme_color_override("font_color", accent)
		else:
			btn.fill_normal = COL_PLATE_BG
			btn.fill_hover = COL_PLATE_HOVER
			t_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88))
			tag_lbl.add_theme_color_override("font_color", COL_MUTED)
			b_lbl.text = "SELECT"
			b_lbl.add_theme_color_override("font_color", COL_MUTED)
		btn.queue_redraw()

	# Nameplate & Map brief labels
	var c_info := GameState.get_selected_character_info()
	var s_info := GameState.get_selected_skin_info()
	var m_info := GameState.get_selected_map_info()
	var skin_accent: Color = s_info.get("ui_accent", COL_AMBER)

	_preview_char_lbl.text = String(c_info.get("name", "Male Survivor")).to_upper()
	_preview_skin_lbl.text = "%s  //  %s" % [String(s_info.get("name", "Urban Scavenger")).to_upper(), String(s_info.get("tag", ""))]
	_preview_skin_lbl.add_theme_color_override("font_color", skin_accent)
	_preview_zone_lbl.text = "DROP ZONE: %s" % String(m_info.get("name", "Ruined Intersection")).to_upper()
	_map_desc_lbl.text = String(m_info.get("desc", ""))

	if is_instance_valid(_nameplate_panel):
		_nameplate_panel.accent_color = skin_accent
		_nameplate_panel.queue_redraw()

	# Audio & Shake slanted toggles
	var audio_on := not GameState.muted
	_audio_btn.is_selected = audio_on
	_audio_btn.accent_color = COL_GREEN if audio_on else COL_RED
	_audio_btn.fill_normal = Color(0.09, 0.19, 0.13, 0.96) if audio_on else Color(0.22, 0.09, 0.09, 0.96)
	_audio_btn.fill_hover = _audio_btn.fill_normal.lightened(0.10)
	_audio_btn.border_normal = COL_GREEN if audio_on else COL_RED
	_audio_btn.set_label("ON" if audio_on else "OFF", FONT_BOLD, 12, COL_GREEN if audio_on else COL_RED, 0)
	_audio_btn.queue_redraw()

	var shake_on := GameState.screen_shake_enabled
	_shake_btn.is_selected = shake_on
	_shake_btn.accent_color = COL_GREEN if shake_on else COL_MUTED
	_shake_btn.fill_normal = Color(0.09, 0.19, 0.13, 0.96) if shake_on else COL_PLATE_BG
	_shake_btn.fill_hover = _shake_btn.fill_normal.lightened(0.10)
	_shake_btn.border_normal = COL_GREEN if shake_on else COL_BORDER
	_shake_btn.set_label("ON" if shake_on else "OFF", FONT_BOLD, 12, COL_GREEN if shake_on else COL_MUTED, 0)
	_shake_btn.queue_redraw()

	_syncing_sliders = true
	var mv_pct := int(round(GameState.music_volume * 100.0))
	var sv_pct := int(round(GameState.sfx_volume * 100.0))
	_music_slider.value = float(mv_pct)
	_music_val_lbl.text = "%d%%" % mv_pct
	_music_slider.editable = not GameState.muted
	_sfx_slider.value = float(sv_pct)
	_sfx_val_lbl.text = "%d%%" % sv_pct
	_sfx_slider.editable = not GameState.muted
	_syncing_sliders = false
