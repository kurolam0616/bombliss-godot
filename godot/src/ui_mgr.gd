class_name BlUiMgr
extends CanvasLayer
## Complete 4-language UI overlay (Title, Custom, Guide, Game HUD, Pause/GameOver/Quit Modals, Toast).
## All player-facing strings strictly come from BlI18n (res://assets/strings.json).

signal start_game_requested(difficulty: String)
signal open_custom_requested
signal open_guide_requested
signal close_guide_requested
signal lang_selected(code: String)
signal toggle_sound_requested
signal toggle_bgm_requested
signal toggle_perf_requested
signal pause_requested
signal resume_requested
signal restart_requested
signal return_title_requested
signal play_again_requested
signal quit_game_requested
signal place_or_skip_pressed
signal cancel_or_pause_pressed
signal custom_start_requested(cfg: BlPieces.CustomConfig)
signal custom_back_requested
signal custom_changed(cfg: BlPieces.CustomConfig)
signal toast_dismiss_requested
signal hud_layout_changed

const FONT_REG_PATH := "res://assets/fonts/Bombliss-Regular.otf"
const FONT_BOLD_PATH := "res://assets/fonts/Bombliss-Bold.otf"
const PORTRAIT_DESIGN_WIDTH := 720.0
const PORTRAIT_SCALE_MAX := 3.2

var i18n: BlI18n = null
var font_reg: Font = null
var font_bold: Font = null
var app_theme: Theme = null

# Root containers
var ui_root: Control = null
var vignette_rect: Control = null
var chain_panel: PanelContainer = null
var chain_vbox: VBoxContainer = null
var chain_big_lbl: Label = null
var chain_sub_lbl: Label = null

# In-Game HUD
var hud_root: Control = null
var hud_top_bar: PanelContainer = null
var hud_top_box: BoxContainer = null
var hud_left_flow: HFlowContainer = null
var hud_diff_pill: PanelContainer = null
var hud_diff_lbl: Label = null
var hud_score_wrap: HBoxContainer = null
var hud_score_caption: Label = null
var hud_score_lbl: Label = null
var hud_best_lbl: Label = null
var hud_turn_lbl: Label = null
var hud_right_box: HBoxContainer = null
var hud_bomb_pill: PanelContainer = null
var hud_bomb_hb: HBoxContainer = null
var hud_bomb_ring: Control = null
var hud_bomb_lbl: Label = null
var hud_sound_btn: Button = null
var hud_perf_btn: Button = null
var hud_pause_btn: Button = null
var hud_quit_btn: Button = null

var hud_bot_bar: VBoxContainer = null
var onboard_box: HFlowContainer = null
var ob_chips: Array[PanelContainer] = []
var ob_labels: Array[Label] = []
var hud_hint_panel: PanelContainer = null
var hud_hint_rtl: RichTextLabel = null
var hud_actions_box: HBoxContainer = null
var btn_place: Button = null
var btn_cancel: Button = null

# Title Screen
var title_overlay: ColorRect = null
var title_center: CenterContainer = null
var title_card: PanelContainer = null
var title_vbox: VBoxContainer = null
var title_logo_lbl: Label = null
var title_sub_lbl: Label = null
var title_chips_flow: HFlowContainer = null
var title_sound_btn: Button = null
var title_bgm_btn: Button = null
var title_perf_btn: Button = null
var title_lang_bar: HFlowContainer = null
var title_lang_lbl: Label = null
var title_lang_btns: Dictionary = {}
var title_diff_vbox: VBoxContainer = null
var diff_btns: Dictionary = {}
var diff_hbs: Dictionary = {}
var diff_name_lbls: Dictionary = {}
var diff_desc_lbls: Dictionary = {}
var diff_best_lbls: Dictionary = {}
var btn_start: Button = null
var btn_guide: Button = null
var title_how_hb: HBoxContainer = null
var how_panels: Array[PanelContainer] = []
var how_tags: Array[Label] = []
var how_texts: Array[Label] = []
var title_hint_lbl: Label = null
var focused_diff: String = BlConst.DIFF_NORMAL

# Custom Screen
var custom_overlay: ColorRect = null
var custom_center: CenterContainer = null
var custom_card: PanelContainer = null
var custom_vbox: VBoxContainer = null
var custom_title_lbl: Label = null
var custom_pieces_lbl: Label = null
var custom_pieces_hint_lbl: Label = null
var custom_groups_box: HFlowContainer = null
var custom_detail_panel: PanelContainer = null
var custom_detail_box: HFlowContainer = null
var custom_bombs_lbl: Label = null
var custom_bomb_row: HBoxContainer = null
var custom_bomb_btns: Array[Button] = []
var custom_interval_lbl: Label = null
var custom_interval_row: HBoxContainer = null
var custom_interval_btns: Array[Button] = []
var custom_act_row: HBoxContainer = null
var custom_start_btn: Button = null
var custom_back_btn: Button = null
var custom_cfg: BlPieces.CustomConfig = null
var custom_focus_group: int = 0

# Guide Screen
var guide_overlay: ColorRect = null
var guide_margin: MarginContainer = null
var guide_view: BlGuideView = null

# Modal Overlay (Pause / Game Over / Quit confirm)
var modal_overlay: ColorRect = null
var modal_center: CenterContainer = null
var modal_card: PanelContainer = null
var modal_vbox: VBoxContainer = null
var modal_title_lbl: Label = null
var modal_badge_lbl: Label = null
var modal_score_lbl: Label = null
var modal_sub_lbl: Label = null
var modal_chips_box: HFlowContainer = null
var modal_sound_btn: Button = null
var modal_bgm_btn: Button = null
var modal_perf_btn: Button = null
var modal_lang_btns: Dictionary = {}
var modal_actions_box: VBoxContainer = null
var modal_action_btns: Array[Button] = []
var modal_action_kinds: Array[String] = []
var modal_action_fns: Array[Callable] = []
var modal_focus_idx: int = 0
var confirm_box: PanelContainer = null
var confirm_vbox: VBoxContainer = null
var confirm_msg_lbl: Label = null
var confirm_hbox: HBoxContainer = null
var confirm_no_btn: Button = null
var confirm_yes_btn: Button = null
var pending_destructive: String = ""

# Low-perf Toast
var toast_panel: PanelContainer = null
var toast_hbox: HBoxContainer = null
var toast_lbl: Label = null
var toast_close_btn: Button = null

# Visual FX & Layout state
var vignette_alpha: float = 0.0
var bomb_ring_progress: float = 0.0
var bomb_ring_ready: bool = false
var is_portrait: bool = false
var ui_scale: float = 1.0
var last_vp_size: Vector2 = Vector2(1920.0, 1080.0)
var ui_mode: String = "key"
var current_screen: String = "title"

# Cached chip states so re-styling on resize keeps exact colors
var _last_muted: bool = false
var _last_bgm_on: bool = true
var _last_low_perf: bool = false
var _hud_layout_queued: bool = false

# Safe-area state (logical viewport px) + injectable override for headless tests
var safe_area_override: Rect2i = Rect2i(0, 0, 0, 0)
var safe_area_override_window_size: Vector2i = Vector2i.ZERO
var safe_margins: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}


class VignetteControl extends Control:
	var alpha_val: float = 0.0
	func _draw() -> void:
		if alpha_val <= 0.01:
			return
		var a: float = clampf(alpha_val * 0.65, 0.0, 0.72)
		var col := Color(1.0, 0.78, 0.42, a)
		var border: float = 28.0
		draw_rect(Rect2(0, 0, size.x, border), col, true)
		draw_rect(Rect2(0, size.y - border, size.x, border), col, true)
		draw_rect(Rect2(0, border, border, size.y - border * 2.0), col, true)
		draw_rect(Rect2(size.x - border, border, border, size.y - border * 2.0), col, true)


class BombRingControl extends Control:
	var progress: float = 0.0
	var is_ready: bool = false
	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)
	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.40
		var stroke: float = maxf(3.0, r * 0.28)
		draw_arc(c, r, 0.0, TAU, 28, Color(0.32, 0.35, 0.56, 0.7), stroke * 0.9, true)
		var col: Color = BlConst.COL_GOLD if is_ready else BlConst.COL_ACC
		if is_ready:
			draw_arc(c, r, 0.0, TAU, 28, col, stroke, true)
		elif progress > 0.001:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0), 28, col, stroke, true)
		draw_circle(c, r * 0.35, col)


func setup(p_i18n: BlI18n) -> void:
	i18n = p_i18n
	custom_cfg = BlPieces.default_custom_config()
	_load_fonts()
	_build_theme()
	_build_all_ui()
	apply_lang()
	update_viewport_layout(1920.0, 1080.0)


func _s(v: float) -> int:
	return maxi(1, int(round(v * ui_scale)))


func _fs(base_px: float) -> int:
	return maxi(16, int(round(base_px * ui_scale)))


func _load_fonts() -> void:
	if ResourceLoader.exists(FONT_REG_PATH):
		font_reg = load(FONT_REG_PATH)
	if ResourceLoader.exists(FONT_BOLD_PATH):
		font_bold = load(FONT_BOLD_PATH)
	if font_reg == null:
		font_reg = ThemeDB.fallback_font
	if font_bold == null:
		font_bold = font_reg


func _style_box(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 10, pad_h: int = 12, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	if bw > 0:
		sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_box_scaled(bg: Color, border: Color = Color(0, 0, 0, 0), bw: float = 0.0, radius: float = 10.0, pad_h: float = 12.0, pad_v: float = 8.0) -> StyleBoxFlat:
	return _style_box(bg, border, _s(bw) if bw > 0.0 else 0, _s(radius) if radius > 0.0 else 0, _s(pad_h), _s(pad_v))


func _build_theme() -> void:
	app_theme = Theme.new()
	app_theme.default_font = font_reg
	app_theme.default_font_size = 18
	app_theme.set_color("font_color", "Label", BlConst.COL_FG)
	app_theme.set_color("font_color", "Button", BlConst.COL_FG)
	app_theme.set_color("font_hover_color", "Button", Color.WHITE)
	app_theme.set_color("font_pressed_color", "Button", Color.WHITE)
	app_theme.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.62, 0.55))
	app_theme.set_stylebox("normal", "Button", _style_box(Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), 1, 10, 12, 8))
	app_theme.set_stylebox("hover", "Button", _style_box(Color(0.16, 0.19, 0.40, 0.96), Color(0.62, 0.72, 0.98, 0.85), 2, 10, 12, 8))
	app_theme.set_stylebox("pressed", "Button", _style_box(Color(0.20, 0.24, 0.48, 1.0), BlConst.COL_GOLD, 2, 10, 12, 8))
	app_theme.set_stylebox("focus", "Button", _style_box(Color(0.15, 0.18, 0.38, 0.95), BlConst.COL_GOLD, 2, 10, 12, 8))
	app_theme.set_stylebox("disabled", "Button", _style_box(Color(0.08, 0.08, 0.18, 0.60), Color(0.28, 0.30, 0.45, 0.3), 1, 10, 12, 8))


func _style_btn(btn: Button, bg: Color, border: Color, text_col: Color, radius: float = 12.0, bw: float = 2.0, pad_h: float = 14.0, pad_v: float = 8.0) -> void:
	btn.add_theme_stylebox_override("normal", _style_box_scaled(bg, border, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", _style_box_scaled(bg.lightened(0.12), border.lightened(0.15), bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", _style_box_scaled(bg.darkened(0.08), BlConst.COL_GOLD, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("focus", _style_box_scaled(bg.lightened(0.08), BlConst.COL_GOLD, bw, radius, pad_h, pad_v))
	btn.add_theme_stylebox_override("disabled", _style_box_scaled(Color(0.08, 0.08, 0.18, 0.60), Color(0.28, 0.30, 0.45, 0.3), 1.0, radius, pad_h, pad_v))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)


func _build_all_ui() -> void:
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = app_theme
	add_child(ui_root)

	# Vignette
	vignette_rect = VignetteControl.new()
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(vignette_rect)

	_build_hud()
	_build_chain_banner()
	_build_title_screen()
	_build_custom_screen()
	_build_guide_screen()
	_build_modal_overlay()
	_build_toast()


func _notify_hud_resized() -> void:
	if _hud_layout_queued:
		return
	_hud_layout_queued = true
	_emit_hud_layout_changed.call_deferred()


func _emit_hud_layout_changed() -> void:
	_hud_layout_queued = false
	_update_toast_position()
	hud_layout_changed.emit()


func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	ui_root.add_child(hud_root)

	# Top bar
	hud_top_bar = PanelContainer.new()
	hud_top_bar.anchor_left = 0.0; hud_top_bar.anchor_right = 1.0
	hud_top_bar.anchor_top = 0.0; hud_top_bar.anchor_bottom = 0.0
	hud_top_bar.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.045, 0.12, 0.88), Color(0.28, 0.32, 0.56, 0.35), 1, 0, 16, 10))
	hud_top_bar.resized.connect(_notify_hud_resized)
	hud_root.add_child(hud_top_bar)

	hud_top_box = BoxContainer.new()
	hud_top_box.vertical = false
	hud_top_box.add_theme_constant_override("separation", 12)
	hud_top_bar.add_child(hud_top_box)

	hud_left_flow = HFlowContainer.new()
	hud_left_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_left_flow.add_theme_constant_override("h_separation", 12)
	hud_left_flow.add_theme_constant_override("v_separation", 6)
	hud_top_box.add_child(hud_left_flow)

	hud_diff_pill = PanelContainer.new()
	hud_diff_pill.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.14, 0.33, 0.95), BlConst.COL_ACC, 2, 16, 12, 5))
	hud_diff_lbl = Label.new()
	hud_diff_lbl.add_theme_font_override("font", font_bold)
	hud_diff_lbl.add_theme_font_size_override("font_size", 17)
	hud_diff_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	hud_diff_pill.add_child(hud_diff_lbl)
	hud_left_flow.add_child(hud_diff_pill)

	hud_score_wrap = HBoxContainer.new()
	hud_score_wrap.add_theme_constant_override("separation", 8)
	hud_score_caption = Label.new()
	hud_score_caption.add_theme_font_override("font", font_bold)
	hud_score_caption.add_theme_font_size_override("font_size", 16)
	hud_score_caption.add_theme_color_override("font_color", BlConst.COL_DIM)
	hud_score_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_score_wrap.add_child(hud_score_caption)

	hud_score_lbl = Label.new()
	hud_score_lbl.text = "0"
	hud_score_lbl.add_theme_font_override("font", font_bold)
	hud_score_lbl.add_theme_font_size_override("font_size", 28)
	hud_score_lbl.add_theme_color_override("font_color", Color.WHITE)
	hud_score_wrap.add_child(hud_score_lbl)
	hud_left_flow.add_child(hud_score_wrap)

	hud_best_lbl = Label.new()
	hud_best_lbl.add_theme_font_override("font", font_bold)
	hud_best_lbl.add_theme_font_size_override("font_size", 17)
	hud_best_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	hud_best_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_left_flow.add_child(hud_best_lbl)

	hud_turn_lbl = Label.new()
	hud_turn_lbl.add_theme_font_override("font", font_reg)
	hud_turn_lbl.add_theme_font_size_override("font_size", 17)
	hud_turn_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	hud_turn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_left_flow.add_child(hud_turn_lbl)

	hud_right_box = HBoxContainer.new()
	hud_right_box.add_theme_constant_override("separation", 8)
	hud_top_box.add_child(hud_right_box)

	hud_bomb_pill = PanelContainer.new()
	hud_bomb_pill.add_theme_stylebox_override("panel", _style_box(Color(0.09, 0.10, 0.24, 0.92), Color(0.35, 0.38, 0.62, 0.55), 1, 16, 10, 4))
	hud_bomb_hb = HBoxContainer.new()
	hud_bomb_hb.add_theme_constant_override("separation", 6)
	hud_bomb_ring = BombRingControl.new()
	hud_bomb_hb.add_child(hud_bomb_ring)
	hud_bomb_lbl = Label.new()
	hud_bomb_lbl.text = "8"
	hud_bomb_lbl.add_theme_font_override("font", font_bold)
	hud_bomb_lbl.add_theme_font_size_override("font_size", 17)
	hud_bomb_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	hud_bomb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_bomb_hb.add_child(hud_bomb_lbl)
	hud_bomb_pill.add_child(hud_bomb_hb)
	hud_right_box.add_child(hud_bomb_pill)

	hud_perf_btn = Button.new()
	hud_perf_btn.custom_minimum_size = Vector2(48, 46)
	hud_perf_btn.add_theme_font_override("font", font_bold)
	hud_perf_btn.add_theme_font_size_override("font_size", 16)
	hud_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	hud_right_box.add_child(hud_perf_btn)

	hud_sound_btn = Button.new()
	hud_sound_btn.custom_minimum_size = Vector2(48, 46)
	hud_sound_btn.add_theme_font_override("font", font_bold)
	hud_sound_btn.add_theme_font_size_override("font_size", 16)
	hud_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	hud_right_box.add_child(hud_sound_btn)

	hud_pause_btn = Button.new()
	hud_pause_btn.custom_minimum_size = Vector2(56, 46)
	hud_pause_btn.add_theme_font_override("font", font_bold)
	hud_pause_btn.add_theme_font_size_override("font_size", 16)
	hud_pause_btn.pressed.connect(func(): pause_requested.emit())
	hud_right_box.add_child(hud_pause_btn)

	hud_quit_btn = Button.new()
	hud_quit_btn.custom_minimum_size = Vector2(56, 46)
	hud_quit_btn.add_theme_font_override("font", font_bold)
	hud_quit_btn.add_theme_font_size_override("font_size", 16)
	hud_quit_btn.pressed.connect(func(): quit_game_requested.emit())
	hud_right_box.add_child(hud_quit_btn)

	# Bottom HUD bar
	hud_bot_bar = VBoxContainer.new()
	hud_bot_bar.anchor_left = 0.0; hud_bot_bar.anchor_right = 1.0
	hud_bot_bar.anchor_top = 1.0; hud_bot_bar.anchor_bottom = 1.0
	hud_bot_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud_bot_bar.offset_bottom = -10
	hud_bot_bar.offset_left = 16
	hud_bot_bar.offset_right = -16
	hud_bot_bar.add_theme_constant_override("separation", 6)
	hud_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bot_bar.resized.connect(_notify_hud_resized)
	hud_root.add_child(hud_bot_bar)

	onboard_box = HFlowContainer.new()
	onboard_box.alignment = FlowContainer.ALIGNMENT_CENTER
	onboard_box.add_theme_constant_override("h_separation", 10)
	onboard_box.add_theme_constant_override("v_separation", 6)
	onboard_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bot_bar.add_child(onboard_box)
	for _i in range(3):
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.11, 0.26, 0.88), Color(0.4, 0.45, 0.72, 0.55), 1, 14, 12, 4))
		var lbl := Label.new()
		lbl.add_theme_font_override("font", font_bold)
		lbl.add_theme_font_size_override("font_size", 16)
		chip.add_child(lbl)
		onboard_box.add_child(chip)
		ob_chips.append(chip)
		ob_labels.append(lbl)

	hud_hint_panel = PanelContainer.new()
	hud_hint_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hud_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_hint_panel.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.055, 0.14, 0.78), Color(0.32, 0.35, 0.55, 0.35), 1, 12, 16, 5))
	hud_hint_rtl = RichTextLabel.new()
	hud_hint_rtl.bbcode_enabled = true
	hud_hint_rtl.fit_content = true
	hud_hint_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_hint_rtl.custom_minimum_size = Vector2(680, 24)
	hud_hint_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_hint_rtl.add_theme_font_override("normal_font", font_reg)
	hud_hint_rtl.add_theme_font_override("bold_font", font_bold)
	hud_hint_rtl.add_theme_font_size_override("normal_font_size", 18)
	hud_hint_rtl.add_theme_font_size_override("bold_font_size", 18)
	hud_hint_rtl.add_theme_color_override("default_color", BlConst.COL_FG)
	hud_hint_panel.add_child(hud_hint_rtl)
	hud_bot_bar.add_child(hud_hint_panel)

	hud_actions_box = HBoxContainer.new()
	hud_actions_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_actions_box.add_theme_constant_override("separation", 14)
	hud_bot_bar.add_child(hud_actions_box)

	btn_place = Button.new()
	btn_place.custom_minimum_size = Vector2(150, 48)
	btn_place.add_theme_font_override("font", font_bold)
	btn_place.add_theme_font_size_override("font_size", 18)
	_style_btn(btn_place, Color(0.14, 0.42, 0.28, 0.95), Color(0.32, 0.90, 0.58), Color.WHITE, 12, 2)
	btn_place.pressed.connect(func(): place_or_skip_pressed.emit())
	hud_actions_box.add_child(btn_place)

	btn_cancel = Button.new()
	btn_cancel.custom_minimum_size = Vector2(150, 48)
	btn_cancel.add_theme_font_override("font", font_bold)
	btn_cancel.add_theme_font_size_override("font_size", 18)
	_style_btn(btn_cancel, Color(0.28, 0.14, 0.18, 0.95), BlConst.COL_ACC, Color.WHITE, 12, 2)
	btn_cancel.pressed.connect(func(): cancel_or_pause_pressed.emit())
	hud_actions_box.add_child(btn_cancel)


func _build_chain_banner() -> void:
	chain_panel = PanelContainer.new()
	chain_panel.anchor_left = 0.5; chain_panel.anchor_right = 0.5
	chain_panel.anchor_top = 0.20; chain_panel.anchor_bottom = 0.20
	chain_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chain_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	chain_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chain_panel.visible = false
	chain_panel.add_theme_stylebox_override("panel", _style_box(Color(0.03, 0.03, 0.10, 0.85), Color(1.0, 0.77, 0.36, 0.85), 2, 14, 24, 10))
	ui_root.add_child(chain_panel)

	chain_vbox = VBoxContainer.new()
	chain_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	chain_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chain_panel.add_child(chain_vbox)

	chain_big_lbl = Label.new()
	chain_big_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chain_big_lbl.add_theme_font_override("font", font_bold)
	chain_big_lbl.add_theme_font_size_override("font_size", 34)
	chain_big_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	chain_vbox.add_child(chain_big_lbl)

	chain_sub_lbl = Label.new()
	chain_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chain_sub_lbl.add_theme_font_override("font", font_bold)
	chain_sub_lbl.add_theme_font_size_override("font_size", 18)
	chain_sub_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	chain_vbox.add_child(chain_sub_lbl)


func _build_title_screen() -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.03, 0.035, 0.09, 0.58)
	ui_root.add_child(title_overlay)

	title_center = CenterContainer.new()
	title_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(title_center)

	title_card = PanelContainer.new()
	title_card.custom_minimum_size = Vector2(640, 0)
	title_card.add_theme_stylebox_override("panel", _style_box(Color(0.055, 0.060, 0.165, 0.93), Color(0.45, 0.52, 0.85, 0.45), 2, 20, 26, 20))
	title_center.add_child(title_card)

	title_vbox = VBoxContainer.new()
	title_vbox.add_theme_constant_override("separation", 9)
	title_card.add_child(title_vbox)

	title_logo_lbl = Label.new()
	title_logo_lbl.text = "1010!"
	title_logo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_logo_lbl.add_theme_font_override("font", font_bold)
	title_logo_lbl.add_theme_font_size_override("font_size", 52)
	title_logo_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_vbox.add_child(title_logo_lbl)

	title_sub_lbl = Label.new()
	title_sub_lbl.text = "BOMBLISS"
	title_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_sub_lbl.add_theme_font_override("font", font_bold)
	title_sub_lbl.add_theme_font_size_override("font_size", 24)
	title_sub_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	title_vbox.add_child(title_sub_lbl)

	title_chips_flow = HFlowContainer.new()
	title_chips_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	title_chips_flow.add_theme_constant_override("h_separation", 8)
	title_chips_flow.add_theme_constant_override("v_separation", 6)
	title_vbox.add_child(title_chips_flow)

	title_sound_btn = Button.new()
	title_sound_btn.custom_minimum_size = Vector2(44, 44)
	title_sound_btn.add_theme_font_override("font", font_bold)
	title_sound_btn.add_theme_font_size_override("font_size", 17)
	title_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	title_chips_flow.add_child(title_sound_btn)

	title_bgm_btn = Button.new()
	title_bgm_btn.custom_minimum_size = Vector2(44, 44)
	title_bgm_btn.add_theme_font_override("font", font_bold)
	title_bgm_btn.add_theme_font_size_override("font_size", 17)
	title_bgm_btn.pressed.connect(func(): toggle_bgm_requested.emit())
	title_chips_flow.add_child(title_bgm_btn)

	title_perf_btn = Button.new()
	title_perf_btn.custom_minimum_size = Vector2(44, 44)
	title_perf_btn.add_theme_font_override("font", font_bold)
	title_perf_btn.add_theme_font_size_override("font_size", 17)
	title_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	title_chips_flow.add_child(title_perf_btn)

	# Language pills bar
	title_lang_bar = HFlowContainer.new()
	title_lang_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	title_lang_bar.add_theme_constant_override("h_separation", 6)
	title_lang_bar.add_theme_constant_override("v_separation", 6)
	title_vbox.add_child(title_lang_bar)

	title_lang_lbl = Label.new()
	title_lang_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lang_lbl.add_theme_font_override("font", font_bold)
	title_lang_lbl.add_theme_font_size_override("font_size", 16)
	title_lang_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	title_lang_bar.add_child(title_lang_lbl)

	var lang_key_map := {
		"zh-Hant": "lang.zhHant",
		"zh-Hans": "lang.zhHans",
		"en": "lang.en",
		"ja": "lang.ja",
	}
	for code in BlI18n.SUPPORTED_LANGS:
		var lb := Button.new()
		lb.custom_minimum_size = Vector2(60, 38)
		lb.add_theme_font_override("font", font_bold)
		lb.add_theme_font_size_override("font_size", 16)
		lb.set_meta("lang_key", lang_key_map[code])
		var captured_code: String = code
		lb.pressed.connect(func(): lang_selected.emit(captured_code))
		title_lang_bar.add_child(lb)
		title_lang_btns[code] = lb

	# Difficulty list
	title_diff_vbox = VBoxContainer.new()
	title_diff_vbox.add_theme_constant_override("separation", 8)
	title_vbox.add_child(title_diff_vbox)

	for d in BlConst.ALL_DIFFICULTIES:
		var db := Button.new()
		db.custom_minimum_size = Vector2(0, 74)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.add_theme_font_override("font", font_bold)
		db.add_theme_font_size_override("font_size", 16)
		var captured_d: String = d
		db.pressed.connect(func():
			if focused_diff == captured_d:
				if captured_d == BlConst.DIFF_CUSTOM:
					open_custom_requested.emit()
				else:
					start_game_requested.emit(captured_d)
			else:
				focused_diff = captured_d
				_refresh_diff_highlights()
		)
		title_diff_vbox.add_child(db)
		diff_btns[d] = db

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14; hb.offset_right = -14
		hb.offset_top = 6; hb.offset_bottom = -6
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		db.add_child(hb)
		diff_hbs[d] = hb

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_vb.add_theme_constant_override("separation", 2)
		txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(txt_vb)

		var dn := Label.new()
		dn.add_theme_font_override("font", font_bold)
		dn.add_theme_font_size_override("font_size", 19)
		dn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(dn)
		diff_name_lbls[d] = dn

		var dd := Label.new()
		dd.add_theme_font_override("font", font_reg)
		dd.add_theme_font_size_override("font_size", 16)
		dd.add_theme_color_override("font_color", BlConst.COL_DIM)
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(dd)
		diff_desc_lbls[d] = dd

		var best_l := Label.new()
		best_l.add_theme_font_override("font", font_bold)
		best_l.add_theme_font_size_override("font_size", 16)
		best_l.add_theme_color_override("font_color", BlConst.COL_GOLD)
		best_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		best_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(best_l)
		diff_best_lbls[d] = best_l

	btn_start = Button.new()
	btn_start.custom_minimum_size = Vector2(0, 54)
	btn_start.add_theme_font_override("font", font_bold)
	btn_start.add_theme_font_size_override("font_size", 22)
	_style_btn(btn_start, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 14, 2)
	btn_start.pressed.connect(func():
		if focused_diff == BlConst.DIFF_CUSTOM:
			open_custom_requested.emit()
		else:
			start_game_requested.emit(focused_diff)
	)
	title_vbox.add_child(btn_start)

	btn_guide = Button.new()
	btn_guide.custom_minimum_size = Vector2(0, 46)
	btn_guide.add_theme_font_override("font", font_bold)
	btn_guide.add_theme_font_size_override("font_size", 18)
	_style_btn(btn_guide, Color(0.12, 0.16, 0.36, 0.95), Color(0.48, 0.62, 0.95), Color(0.85, 0.92, 1.0), 12, 2)
	btn_guide.pressed.connect(func(): open_guide_requested.emit())
	title_vbox.add_child(btn_guide)

	# 3-step how strip
	title_how_hb = HBoxContainer.new()
	title_how_hb.add_theme_constant_override("separation", 8)
	title_vbox.add_child(title_how_hb)
	how_panels = []
	how_tags = []
	how_texts = []
	for _hi in range(3):
		var hp := PanelContainer.new()
		hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.09, 0.22, 0.85), Color(0.30, 0.34, 0.55, 0.35), 1, 10, 8, 6))
		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 2)
		var ht := Label.new()
		ht.add_theme_font_override("font", font_bold)
		ht.add_theme_font_size_override("font_size", 16)
		ht.add_theme_color_override("font_color", BlConst.COL_GOLD)
		ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var hx := Label.new()
		hx.add_theme_font_override("font", font_reg)
		hx.add_theme_font_size_override("font_size", 16)
		hx.add_theme_color_override("font_color", BlConst.COL_DIM)
		hx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hvb.add_child(ht)
		hvb.add_child(hx)
		hp.add_child(hvb)
		title_how_hb.add_child(hp)
		how_panels.append(hp)
		how_tags.append(ht)
		how_texts.append(hx)

	title_hint_lbl = Label.new()
	title_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_hint_lbl.add_theme_font_override("font", font_reg)
	title_hint_lbl.add_theme_font_size_override("font_size", 16)
	title_hint_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	title_vbox.add_child(title_hint_lbl)

	_refresh_diff_highlights()


func _build_custom_screen() -> void:
	custom_overlay = ColorRect.new()
	custom_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_overlay.color = Color(0.03, 0.035, 0.09, 0.88)
	custom_overlay.visible = false
	ui_root.add_child(custom_overlay)

	custom_center = CenterContainer.new()
	custom_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_overlay.add_child(custom_center)

	custom_card = PanelContainer.new()
	custom_card.custom_minimum_size = Vector2(860, 0)
	custom_card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.065, 0.175, 0.96), Color(0.45, 0.52, 0.85, 0.5), 2, 18, 24, 20))
	custom_center.add_child(custom_card)

	custom_vbox = VBoxContainer.new()
	custom_vbox.add_theme_constant_override("separation", 10)
	custom_card.add_child(custom_vbox)

	custom_title_lbl = Label.new()
	custom_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_title_lbl.add_theme_font_override("font", font_bold)
	custom_title_lbl.add_theme_font_size_override("font_size", 28)
	custom_title_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	custom_vbox.add_child(custom_title_lbl)

	custom_pieces_lbl = Label.new()
	custom_pieces_lbl.add_theme_font_override("font", font_bold)
	custom_pieces_lbl.add_theme_font_size_override("font_size", 17)
	custom_pieces_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	custom_vbox.add_child(custom_pieces_lbl)

	custom_pieces_hint_lbl = Label.new()
	custom_pieces_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_pieces_hint_lbl.add_theme_font_override("font", font_reg)
	custom_pieces_hint_lbl.add_theme_font_size_override("font_size", 16)
	custom_pieces_hint_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	custom_vbox.add_child(custom_pieces_hint_lbl)

	custom_groups_box = HFlowContainer.new()
	custom_groups_box.add_theme_constant_override("h_separation", 8)
	custom_groups_box.add_theme_constant_override("v_separation", 8)
	custom_vbox.add_child(custom_groups_box)

	custom_detail_panel = PanelContainer.new()
	custom_detail_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.09, 0.22, 0.85), Color(0.32, 0.36, 0.60, 0.4), 1, 10, 10, 8))
	custom_detail_box = HFlowContainer.new()
	custom_detail_box.add_theme_constant_override("h_separation", 6)
	custom_detail_box.add_theme_constant_override("v_separation", 6)
	custom_detail_panel.add_child(custom_detail_box)
	custom_vbox.add_child(custom_detail_panel)

	custom_bombs_lbl = Label.new()
	custom_bombs_lbl.add_theme_font_override("font", font_bold)
	custom_bombs_lbl.add_theme_font_size_override("font_size", 17)
	custom_bombs_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	custom_vbox.add_child(custom_bombs_lbl)

	custom_bomb_row = HBoxContainer.new()
	custom_bomb_row.add_theme_constant_override("separation", 10)
	custom_vbox.add_child(custom_bomb_row)
	custom_bomb_btns = []
	for bv in [0, 1, 2]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 44)
		btn.set_meta("val", bv)
		btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 17)
		var cap_bv: int = bv
		btn.pressed.connect(func():
			custom_cfg.bombs_per_piece = cap_bv
			custom_changed.emit(custom_cfg)
			render_custom_ui()
		)
		custom_bomb_row.add_child(btn)
		custom_bomb_btns.append(btn)

	custom_interval_lbl = Label.new()
	custom_interval_lbl.add_theme_font_override("font", font_bold)
	custom_interval_lbl.add_theme_font_size_override("font_size", 17)
	custom_interval_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	custom_vbox.add_child(custom_interval_lbl)

	custom_interval_row = HBoxContainer.new()
	custom_interval_row.add_theme_constant_override("separation", 10)
	custom_vbox.add_child(custom_interval_row)
	custom_interval_btns = []
	for iv in BlConst.CUSTOM_BOMB_INTERVAL_OPTIONS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(82, 44)
		btn.set_meta("val", iv)
		btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 17)
		var cap_iv: int = iv
		btn.pressed.connect(func():
			custom_cfg.bomb_piece_interval = cap_iv
			custom_changed.emit(custom_cfg)
			render_custom_ui()
		)
		custom_interval_row.add_child(btn)
		custom_interval_btns.append(btn)

	custom_act_row = HBoxContainer.new()
	custom_act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	custom_act_row.add_theme_constant_override("separation", 16)
	custom_vbox.add_child(custom_act_row)

	custom_start_btn = Button.new()
	custom_start_btn.custom_minimum_size = Vector2(180, 48)
	custom_start_btn.add_theme_font_override("font", font_bold)
	custom_start_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(custom_start_btn, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 12, 2)
	custom_start_btn.pressed.connect(func(): custom_start_requested.emit(custom_cfg))
	custom_act_row.add_child(custom_start_btn)

	custom_back_btn = Button.new()
	custom_back_btn.custom_minimum_size = Vector2(160, 48)
	custom_back_btn.add_theme_font_override("font", font_bold)
	custom_back_btn.add_theme_font_size_override("font_size", 18)
	custom_back_btn.pressed.connect(func(): custom_back_requested.emit())
	custom_act_row.add_child(custom_back_btn)


func _build_guide_screen() -> void:
	guide_overlay = ColorRect.new()
	guide_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	guide_overlay.color = Color(0.02, 0.025, 0.08, 0.85)
	guide_overlay.visible = false
	ui_root.add_child(guide_overlay)

	guide_margin = MarginContainer.new()
	guide_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	guide_margin.add_theme_constant_override("margin_left", 60)
	guide_margin.add_theme_constant_override("margin_right", 60)
	guide_margin.add_theme_constant_override("margin_top", 36)
	guide_margin.add_theme_constant_override("margin_bottom", 36)
	guide_overlay.add_child(guide_margin)

	guide_view = BlGuideView.new()
	guide_view.setup(i18n, font_reg, font_bold)
	guide_view.closed.connect(func(): close_guide_requested.emit())
	guide_margin.add_child(guide_view)


func _build_modal_overlay() -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.02, 0.025, 0.08, 0.76)
	modal_overlay.visible = false
	ui_root.add_child(modal_overlay)

	modal_center = CenterContainer.new()
	modal_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(modal_center)

	modal_card = PanelContainer.new()
	modal_card.custom_minimum_size = Vector2(520, 0)
	modal_card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.065, 0.18, 0.96), Color(0.45, 0.52, 0.85, 0.55), 2, 18, 28, 24))
	modal_center.add_child(modal_card)

	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 12)
	modal_card.add_child(modal_vbox)

	modal_title_lbl = Label.new()
	modal_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_title_lbl.add_theme_font_override("font", font_bold)
	modal_title_lbl.add_theme_font_size_override("font_size", 32)
	modal_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	modal_vbox.add_child(modal_title_lbl)

	modal_badge_lbl = Label.new()
	modal_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_badge_lbl.add_theme_font_override("font", font_bold)
	modal_badge_lbl.add_theme_font_size_override("font_size", 19)
	modal_badge_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	modal_vbox.add_child(modal_badge_lbl)

	modal_score_lbl = Label.new()
	modal_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_score_lbl.add_theme_font_override("font", font_bold)
	modal_score_lbl.add_theme_font_size_override("font_size", 26)
	modal_score_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	modal_vbox.add_child(modal_score_lbl)

	modal_sub_lbl = Label.new()
	modal_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_sub_lbl.add_theme_font_override("font", font_reg)
	modal_sub_lbl.add_theme_font_size_override("font_size", 16)
	modal_sub_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	modal_vbox.add_child(modal_sub_lbl)

	modal_chips_box = HFlowContainer.new()
	modal_chips_box.alignment = FlowContainer.ALIGNMENT_CENTER
	modal_chips_box.add_theme_constant_override("h_separation", 8)
	modal_chips_box.add_theme_constant_override("v_separation", 8)
	modal_vbox.add_child(modal_chips_box)

	modal_sound_btn = Button.new()
	modal_sound_btn.custom_minimum_size = Vector2(44, 42)
	modal_sound_btn.add_theme_font_override("font", font_bold)
	modal_sound_btn.add_theme_font_size_override("font_size", 16)
	modal_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	modal_chips_box.add_child(modal_sound_btn)

	modal_bgm_btn = Button.new()
	modal_bgm_btn.custom_minimum_size = Vector2(44, 42)
	modal_bgm_btn.add_theme_font_override("font", font_bold)
	modal_bgm_btn.add_theme_font_size_override("font_size", 16)
	modal_bgm_btn.pressed.connect(func(): toggle_bgm_requested.emit())
	modal_chips_box.add_child(modal_bgm_btn)

	modal_perf_btn = Button.new()
	modal_perf_btn.custom_minimum_size = Vector2(44, 42)
	modal_perf_btn.add_theme_font_override("font", font_bold)
	modal_perf_btn.add_theme_font_size_override("font_size", 16)
	modal_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	modal_chips_box.add_child(modal_perf_btn)

	var lang_key_map := {"zh-Hant": "lang.zhHant", "zh-Hans": "lang.zhHans", "en": "lang.en", "ja": "lang.ja"}
	for code in BlI18n.SUPPORTED_LANGS:
		var lb := Button.new()
		lb.custom_minimum_size = Vector2(56, 38)
		lb.add_theme_font_override("font", font_bold)
		lb.add_theme_font_size_override("font_size", 16)
		lb.set_meta("lang_key", lang_key_map[code])
		var cap_c: String = code
		lb.pressed.connect(func(): lang_selected.emit(cap_c))
		modal_chips_box.add_child(lb)
		modal_lang_btns[code] = lb

	modal_actions_box = VBoxContainer.new()
	modal_actions_box.add_theme_constant_override("separation", 10)
	modal_vbox.add_child(modal_actions_box)

	confirm_box = PanelContainer.new()
	confirm_box.visible = false
	confirm_box.add_theme_stylebox_override("panel", _style_box(Color(0.22, 0.08, 0.12, 0.95), Color(1.0, 0.45, 0.45, 0.8), 2, 12, 14, 12))
	confirm_vbox = VBoxContainer.new()
	confirm_vbox.add_theme_constant_override("separation", 10)
	confirm_msg_lbl = Label.new()
	confirm_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_msg_lbl.add_theme_font_override("font", font_bold)
	confirm_msg_lbl.add_theme_font_size_override("font_size", 17)
	confirm_vbox.add_child(confirm_msg_lbl)
	confirm_hbox = HBoxContainer.new()
	confirm_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	confirm_hbox.add_theme_constant_override("separation", 14)
	confirm_no_btn = Button.new()
	confirm_no_btn.custom_minimum_size = Vector2(120, 44)
	confirm_no_btn.add_theme_font_override("font", font_bold)
	confirm_no_btn.add_theme_font_size_override("font_size", 17)
	confirm_no_btn.pressed.connect(func(): hide_confirm_bar())
	confirm_hbox.add_child(confirm_no_btn)
	confirm_yes_btn = Button.new()
	confirm_yes_btn.custom_minimum_size = Vector2(120, 44)
	confirm_yes_btn.add_theme_font_override("font", font_bold)
	confirm_yes_btn.add_theme_font_size_override("font_size", 17)
	_style_btn(confirm_yes_btn, Color(0.60, 0.14, 0.16, 0.95), Color(1.0, 0.55, 0.55), Color.WHITE, 10, 2)
	confirm_yes_btn.pressed.connect(func():
		var kind: String = pending_destructive
		hide_confirm_bar()
		if kind == "restart":
			restart_requested.emit()
		elif kind == "title":
			return_title_requested.emit()
	)
	confirm_hbox.add_child(confirm_yes_btn)
	confirm_vbox.add_child(confirm_hbox)
	confirm_box.add_child(confirm_vbox)
	modal_vbox.add_child(confirm_box)


func _build_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5; toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 0.0; toast_panel.anchor_bottom = 0.0
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.offset_top = 74
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _style_box(Color(0.28, 0.21, 0.07, 0.96), BlConst.COL_GOLD, 2, 14, 16, 8))
	ui_root.add_child(toast_panel)

	toast_hbox = HBoxContainer.new()
	toast_hbox.add_theme_constant_override("separation", 12)
	toast_panel.add_child(toast_hbox)

	toast_lbl = Label.new()
	toast_lbl.add_theme_font_override("font", font_bold)
	toast_lbl.add_theme_font_size_override("font_size", 16)
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_hbox.add_child(toast_lbl)

	toast_close_btn = Button.new()
	toast_close_btn.custom_minimum_size = Vector2(76, 38)
	toast_close_btn.add_theme_font_override("font", font_bold)
	toast_close_btn.add_theme_font_size_override("font_size", 16)
	toast_close_btn.pressed.connect(func(): toast_dismiss_requested.emit())
	toast_hbox.add_child(toast_close_btn)


# ── Safe Area Helpers ──

func set_safe_area_override(safe_rect: Rect2i, win_size: Vector2i = Vector2i.ZERO) -> void:
	safe_area_override = safe_rect
	safe_area_override_window_size = win_size


func clear_safe_area_override() -> void:
	safe_area_override = Rect2i(0, 0, 0, 0)
	safe_area_override_window_size = Vector2i.ZERO


static func compute_safe_margins(vp_size: Vector2, safe_rect: Rect2i, win_size: Vector2i) -> Dictionary:
	if safe_rect.size.x <= 0 or safe_rect.size.y <= 0 or win_size.x <= 0 or win_size.y <= 0:
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var px_l: float = maxf(0.0, float(safe_rect.position.x))
	var px_t: float = maxf(0.0, float(safe_rect.position.y))
	var px_r: float = maxf(0.0, float(win_size.x - (safe_rect.position.x + safe_rect.size.x)))
	var px_b: float = maxf(0.0, float(win_size.y - (safe_rect.position.y + safe_rect.size.y)))
	var sx: float = vp_size.x / float(win_size.x)
	var sy: float = vp_size.y / float(win_size.y)
	return {
		"top": minf(px_t * sy, vp_size.y * 0.25),
		"bottom": minf(px_b * sy, vp_size.y * 0.25),
		"left": minf(px_l * sx, vp_size.x * 0.20),
		"right": minf(px_r * sx, vp_size.x * 0.20),
	}


func _resolve_safe_margins(vw: float, vh: float) -> Dictionary:
	var vp_sz := Vector2(maxf(1.0, vw), maxf(1.0, vh))
	if safe_area_override.size.x > 0 and safe_area_override.size.y > 0:
		var ws: Vector2i = safe_area_override_window_size
		if ws.x <= 0 or ws.y <= 0:
			ws = DisplayServer.window_get_size()
		if ws.x <= 0 or ws.y <= 0:
			ws = Vector2i(int(round(vw)), int(round(vh)))
		return compute_safe_margins(vp_sz, safe_area_override, ws)
	if not (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
		return {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	var sa: Rect2i = DisplayServer.get_display_safe_area()
	var win_sz: Vector2i = DisplayServer.window_get_size()
	return compute_safe_margins(vp_sz, sa, win_sz)


func _update_toast_position() -> void:
	if toast_panel == null:
		return
	var top_bar_h: float = hud_top_bar.get_combined_minimum_size().y if hud_top_bar != null else float(_s(72.0))
	if hud_top_bar != null and hud_top_bar.visible and hud_top_bar.size.y > top_bar_h:
		top_bar_h = hud_top_bar.size.y
	toast_panel.offset_top = float(safe_margins["top"]) + ceil(top_bar_h) + float(_s(8.0))


# ── Layout & Sync ──

func update_viewport_layout(vw: float, vh: float) -> void:
	last_vp_size = Vector2(maxf(1.0, vw), maxf(1.0, vh))
	var prev_portrait: bool = is_portrait
	var prev_scale: float = ui_scale
	is_portrait = (vw / maxf(1.0, vh)) < 0.95
	ui_scale = clampf(vw / PORTRAIT_DESIGN_WIDTH, 1.0, PORTRAIT_SCALE_MAX) if is_portrait else 1.0
	safe_margins = _resolve_safe_margins(vw, vh)

	var sm_t: float = float(safe_margins["top"])
	var sm_b: float = float(safe_margins["bottom"])
	var sm_l: float = float(safe_margins["left"])
	var sm_r: float = float(safe_margins["right"])
	var avail_w: float = maxf(300.0, vw - sm_l - sm_r)

	# 1. Safe-area inset for overlay centers
	for ctr in [title_center, custom_center, modal_center]:
		ctr.offset_left = sm_l
		ctr.offset_right = -sm_r
		ctr.offset_top = sm_t
		ctr.offset_bottom = -sm_b

	# 2. HUD Top Bar (responsive 1-row landscape vs 2-row portrait) + Safe Area
	hud_top_bar.offset_left = sm_l
	hud_top_bar.offset_right = -sm_r
	hud_top_bar.offset_top = sm_t
	hud_top_bar.offset_bottom = maxf(hud_top_bar.offset_bottom, sm_t + float(_s(72.0)))
	hud_top_bar.add_theme_stylebox_override("panel", _style_box_scaled(
		Color(0.04, 0.045, 0.12, 0.88), Color(0.28, 0.32, 0.56, 0.35), 1.0, 0.0,
		12.0 if is_portrait else 16.0, 8.0 if is_portrait else 10.0
	))
	hud_top_box.vertical = is_portrait
	hud_top_box.add_theme_constant_override("separation", _s(8.0 if is_portrait else 12.0))
	hud_left_flow.alignment = FlowContainer.ALIGNMENT_CENTER if is_portrait else FlowContainer.ALIGNMENT_BEGIN
	hud_left_flow.add_theme_constant_override("h_separation", _s(10.0 if is_portrait else 12.0))
	hud_left_flow.add_theme_constant_override("v_separation", _s(5.0))
	hud_right_box.alignment = BoxContainer.ALIGNMENT_CENTER if is_portrait else BoxContainer.ALIGNMENT_END
	hud_right_box.add_theme_constant_override("separation", _s(7.0 if is_portrait else 8.0))
	hud_score_wrap.add_theme_constant_override("separation", _s(7.0))
	hud_bomb_hb.add_theme_constant_override("separation", _s(5.0))

	hud_diff_pill.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.14, 0.14, 0.33, 0.95), BlConst.COL_ACC, 2.0, 14.0, 10.0, 4.0))
	hud_bomb_pill.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.09, 0.10, 0.24, 0.92), Color(0.35, 0.38, 0.62, 0.55), 1.0, 14.0, 9.0, 4.0))
	hud_bomb_ring.custom_minimum_size = Vector2(_s(28.0), _s(28.0))
	hud_bomb_ring.queue_redraw()

	var hud_btn_h: int = _s(44.0 if is_portrait else 46.0)
	hud_perf_btn.custom_minimum_size = Vector2(_s(46.0), hud_btn_h)
	hud_sound_btn.custom_minimum_size = Vector2(_s(46.0), hud_btn_h)
	hud_pause_btn.custom_minimum_size = Vector2(_s(54.0), hud_btn_h)
	hud_quit_btn.custom_minimum_size = Vector2(_s(54.0), hud_btn_h)

	hud_score_lbl.add_theme_font_size_override("font_size", _fs(28.0))
	hud_diff_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	hud_score_caption.add_theme_font_size_override("font_size", _fs(16.0))
	hud_best_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	hud_turn_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	hud_bomb_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	hud_perf_btn.add_theme_font_size_override("font_size", _fs(16.0))
	hud_sound_btn.add_theme_font_size_override("font_size", _fs(16.0))
	hud_pause_btn.add_theme_font_size_override("font_size", _fs(16.0))
	hud_quit_btn.add_theme_font_size_override("font_size", _fs(16.0))
	_style_btn(hud_pause_btn, Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), BlConst.COL_FG, 10.0, 1.0, 10.0 if is_portrait else 12.0, 6.0 if is_portrait else 8.0)
	_style_btn(hud_quit_btn, Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), BlConst.COL_FG, 10.0, 1.0, 10.0 if is_portrait else 12.0, 6.0 if is_portrait else 8.0)

	# 3. HUD Bottom Bar + Safe Area
	var bot_pad: float = float(_s(10.0))
	var bot_off: float = -(bot_pad + sm_b)
	hud_bot_bar.offset_bottom = bot_off
	hud_bot_bar.offset_top = minf(hud_bot_bar.offset_top, bot_off - float(_s(76.0)))
	hud_bot_bar.offset_left = float(_s(12.0)) + sm_l
	hud_bot_bar.offset_right = -(float(_s(12.0)) + sm_r)
	hud_bot_bar.add_theme_constant_override("separation", _s(6.0))

	onboard_box.add_theme_constant_override("h_separation", _s(8.0))
	onboard_box.add_theme_constant_override("v_separation", _s(5.0))
	for i in range(ob_labels.size()):
		ob_labels[i].add_theme_font_size_override("font_size", _fs(16.0))

	hud_hint_panel.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.05, 0.055, 0.14, 0.78), Color(0.32, 0.35, 0.55, 0.35), 1.0, 12.0, 14.0, 5.0))
	var hint_w: float = clampf(avail_w - float(_s(40.0)), 300.0, 660.0 * ui_scale if is_portrait else 860.0)
	hud_hint_rtl.custom_minimum_size = Vector2(hint_w, float(_s(24.0)))
	var hint_fs: int = _fs(18.0)
	hud_hint_rtl.add_theme_font_size_override("normal_font_size", hint_fs)
	hud_hint_rtl.add_theme_font_size_override("bold_font_size", hint_fs)

	hud_actions_box.add_theme_constant_override("separation", _s(14.0))
	var act_w: int = _s(160.0)
	var act_h: int = _s(48.0)
	btn_place.custom_minimum_size = Vector2(act_w, act_h)
	btn_cancel.custom_minimum_size = Vector2(act_w, act_h)
	btn_place.add_theme_font_size_override("font_size", _fs(18.0))
	btn_cancel.add_theme_font_size_override("font_size", _fs(18.0))
	_style_btn(btn_place, Color(0.14, 0.42, 0.28, 0.95), Color(0.32, 0.90, 0.58), Color.WHITE, 12.0, 2.0)
	_style_btn(btn_cancel, Color(0.28, 0.14, 0.18, 0.95), BlConst.COL_ACC, Color.WHITE, 12.0, 2.0)

	# 4. Chain Banner
	chain_big_lbl.add_theme_font_size_override("font_size", _fs(34.0))
	chain_sub_lbl.add_theme_font_size_override("font_size", _fs(18.0))

	# 5. Title Screen
	var title_w: float = clampf(avail_w - float(_s(20.0)), 320.0, 660.0 * ui_scale if is_portrait else 660.0)
	title_card.custom_minimum_size.x = title_w
	title_card.add_theme_stylebox_override("panel", _style_box_scaled(
		Color(0.055, 0.060, 0.165, 0.93), Color(0.45, 0.52, 0.85, 0.45), 2.0, 20.0,
		20.0 if is_portrait else 26.0, 18.0 if is_portrait else 20.0
	))
	title_vbox.add_theme_constant_override("separation", _s(9.0))
	title_logo_lbl.add_theme_font_size_override("font_size", _fs(48.0 if is_portrait else 52.0))
	title_sub_lbl.add_theme_font_size_override("font_size", _fs(24.0))

	title_chips_flow.add_theme_constant_override("h_separation", _s(8.0))
	title_chips_flow.add_theme_constant_override("v_separation", _s(6.0))
	for tb in [title_sound_btn, title_bgm_btn, title_perf_btn]:
		tb.custom_minimum_size = Vector2(_s(44.0), _s(44.0))
		tb.add_theme_font_size_override("font_size", _fs(17.0))

	title_lang_bar.add_theme_constant_override("h_separation", _s(6.0))
	title_lang_bar.add_theme_constant_override("v_separation", _s(6.0))
	title_lang_lbl.add_theme_font_size_override("font_size", _fs(16.0))
	for code in title_lang_btns.keys():
		var lb: Button = title_lang_btns[code]
		lb.custom_minimum_size = Vector2(_s(60.0), _s(38.0))
		lb.add_theme_font_size_override("font_size", _fs(16.0))

	title_diff_vbox.add_theme_constant_override("separation", _s(8.0))
	for d in BlConst.ALL_DIFFICULTIES:
		var db: Button = diff_btns[d]
		db.custom_minimum_size = Vector2(0.0, float(_s(76.0)))
		db.add_theme_font_size_override("font_size", _fs(16.0))
		var hb: HBoxContainer = diff_hbs[d]
		hb.offset_left = float(_s(14.0))
		hb.offset_right = -float(_s(14.0))
		hb.offset_top = float(_s(6.0))
		hb.offset_bottom = -float(_s(6.0))
		hb.add_theme_constant_override("separation", _s(8.0))
		diff_name_lbls[d].add_theme_font_size_override("font_size", _fs(19.0))
		diff_desc_lbls[d].add_theme_font_size_override("font_size", _fs(16.0))
		diff_best_lbls[d].add_theme_font_size_override("font_size", _fs(16.0))

	btn_start.custom_minimum_size = Vector2(0.0, float(_s(54.0)))
	btn_start.add_theme_font_size_override("font_size", _fs(22.0))
	_style_btn(btn_start, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 14.0, 2.0)

	btn_guide.custom_minimum_size = Vector2(0.0, float(_s(46.0)))
	btn_guide.add_theme_font_size_override("font_size", _fs(18.0))
	_style_btn(btn_guide, Color(0.12, 0.16, 0.36, 0.95), Color(0.48, 0.62, 0.95), Color(0.85, 0.92, 1.0), 12.0, 2.0)

	title_how_hb.add_theme_constant_override("separation", _s(8.0))
	for i in range(how_panels.size()):
		how_panels[i].add_theme_stylebox_override("panel", _style_box_scaled(Color(0.08, 0.09, 0.22, 0.85), Color(0.30, 0.34, 0.55, 0.35), 1.0, 10.0, 8.0, 6.0))
		how_tags[i].add_theme_font_size_override("font_size", _fs(16.0))
		how_texts[i].add_theme_font_size_override("font_size", _fs(16.0))

	title_hint_lbl.add_theme_font_size_override("font_size", _fs(16.0))

	# 6. Custom Screen
	var custom_w: float = clampf(avail_w - float(_s(20.0)), 340.0, 680.0 * ui_scale if is_portrait else 880.0)
	custom_card.custom_minimum_size.x = custom_w
	custom_card.add_theme_stylebox_override("panel", _style_box_scaled(
		Color(0.06, 0.065, 0.175, 0.96), Color(0.45, 0.52, 0.85, 0.5), 2.0, 18.0,
		18.0 if is_portrait else 24.0, 16.0 if is_portrait else 20.0
	))
	custom_vbox.add_theme_constant_override("separation", _s(10.0))
	custom_title_lbl.add_theme_font_size_override("font_size", _fs(28.0))
	custom_pieces_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	custom_pieces_hint_lbl.add_theme_font_size_override("font_size", _fs(16.0))
	custom_groups_box.add_theme_constant_override("h_separation", _s(8.0))
	custom_groups_box.add_theme_constant_override("v_separation", _s(8.0))
	custom_detail_panel.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.08, 0.09, 0.22, 0.85), Color(0.32, 0.36, 0.60, 0.4), 1.0, 10.0, 10.0, 8.0))
	custom_detail_box.add_theme_constant_override("h_separation", _s(6.0))
	custom_detail_box.add_theme_constant_override("v_separation", _s(6.0))
	custom_bombs_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	custom_bomb_row.add_theme_constant_override("separation", _s(10.0))
	for b in custom_bomb_btns:
		b.custom_minimum_size = Vector2(_s(88.0), _s(44.0))
		b.add_theme_font_size_override("font_size", _fs(17.0))
	custom_interval_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	custom_interval_row.add_theme_constant_override("separation", _s(10.0))
	for ivb in custom_interval_btns:
		ivb.custom_minimum_size = Vector2(_s(82.0), _s(44.0))
		ivb.add_theme_font_size_override("font_size", _fs(17.0))
	custom_act_row.add_theme_constant_override("separation", _s(16.0))
	custom_start_btn.custom_minimum_size = Vector2(_s(180.0), _s(48.0))
	custom_start_btn.add_theme_font_size_override("font_size", _fs(18.0))
	_style_btn(custom_start_btn, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 12.0, 2.0)
	custom_back_btn.custom_minimum_size = Vector2(_s(160.0), _s(48.0))
	custom_back_btn.add_theme_font_size_override("font_size", _fs(18.0))
	_style_btn(custom_back_btn, Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), BlConst.COL_FG, 12.0, 1.0)

	# 7. Guide Screen
	var gm_h: int = _s(14.0) if is_portrait else 60
	var gm_v: int = _s(14.0) if is_portrait else 36
	guide_margin.add_theme_constant_override("margin_left", gm_h + int(round(sm_l)))
	guide_margin.add_theme_constant_override("margin_right", gm_h + int(round(sm_r)))
	guide_margin.add_theme_constant_override("margin_top", gm_v + int(round(sm_t)))
	guide_margin.add_theme_constant_override("margin_bottom", gm_v + int(round(sm_b)))
	if guide_view != null:
		guide_view.set_layout(is_portrait, ui_scale)

	# 8. Modal Overlay
	var modal_w: float = clampf(avail_w - float(_s(24.0)), 320.0, 620.0 * ui_scale if is_portrait else 520.0)
	modal_card.custom_minimum_size.x = modal_w
	modal_card.add_theme_stylebox_override("panel", _style_box_scaled(
		Color(0.06, 0.065, 0.18, 0.96), Color(0.45, 0.52, 0.85, 0.55), 2.0, 18.0,
		22.0 if is_portrait else 28.0, 20.0 if is_portrait else 24.0
	))
	modal_vbox.add_theme_constant_override("separation", _s(12.0))
	modal_title_lbl.add_theme_font_size_override("font_size", _fs(32.0))
	modal_badge_lbl.add_theme_font_size_override("font_size", _fs(19.0))
	modal_score_lbl.add_theme_font_size_override("font_size", _fs(26.0))
	modal_sub_lbl.add_theme_font_size_override("font_size", _fs(16.0))
	modal_chips_box.add_theme_constant_override("h_separation", _s(8.0))
	modal_chips_box.add_theme_constant_override("v_separation", _s(8.0))
	for mb in [modal_sound_btn, modal_bgm_btn, modal_perf_btn]:
		mb.custom_minimum_size = Vector2(_s(44.0), _s(42.0))
		mb.add_theme_font_size_override("font_size", _fs(16.0))
	for code in modal_lang_btns.keys():
		var mlb: Button = modal_lang_btns[code]
		mlb.custom_minimum_size = Vector2(_s(56.0), _s(38.0))
		mlb.add_theme_font_size_override("font_size", _fs(16.0))
	modal_actions_box.add_theme_constant_override("separation", _s(10.0))
	for ai in range(modal_action_btns.size()):
		_apply_modal_action_style(modal_action_btns[ai], modal_action_kinds[ai] if ai < modal_action_kinds.size() else "")
	confirm_box.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.22, 0.08, 0.12, 0.95), Color(1.0, 0.45, 0.45, 0.8), 2.0, 12.0, 14.0, 12.0))
	confirm_vbox.add_theme_constant_override("separation", _s(10.0))
	confirm_msg_lbl.add_theme_font_size_override("font_size", _fs(17.0))
	confirm_hbox.add_theme_constant_override("separation", _s(14.0))
	confirm_no_btn.custom_minimum_size = Vector2(_s(120.0), _s(44.0))
	confirm_no_btn.add_theme_font_size_override("font_size", _fs(17.0))
	_style_btn(confirm_no_btn, Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), BlConst.COL_FG, 10.0, 1.0)
	confirm_yes_btn.custom_minimum_size = Vector2(_s(120.0), _s(44.0))
	confirm_yes_btn.add_theme_font_size_override("font_size", _fs(17.0))
	_style_btn(confirm_yes_btn, Color(0.60, 0.14, 0.16, 0.95), Color(1.0, 0.55, 0.55), Color.WHITE, 10.0, 2.0)

	# 9. Toast
	toast_panel.add_theme_stylebox_override("panel", _style_box_scaled(Color(0.28, 0.21, 0.07, 0.96), BlConst.COL_GOLD, 2.0, 14.0, 16.0, 8.0))
	toast_hbox.add_theme_constant_override("separation", _s(12.0))
	toast_lbl.add_theme_font_size_override("font_size", _fs(16.0))
	toast_close_btn.custom_minimum_size = Vector2(_s(76.0), _s(38.0))
	toast_close_btn.add_theme_font_size_override("font_size", _fs(16.0))
	_style_btn(toast_close_btn, Color(0.11, 0.12, 0.28, 0.92), Color(0.42, 0.46, 0.72, 0.55), BlConst.COL_FG, 10.0, 1.0)

	# Re-apply dynamic button styles at new scale
	_refresh_diff_highlights()
	if i18n != null:
		sync_chips(_last_muted, _last_bgm_on, _last_low_perf)
		sync_lang_pills()
		if custom_overlay.visible or custom_groups_box.get_child_count() > 0:
			render_custom_ui()

	# Clear stale HUD heights when orientation, scale, or safe area changes so offsets & measure_hud_heights() are immediately accurate
	var top_min_h: float = hud_top_bar.get_combined_minimum_size().y
	hud_top_bar.offset_top = sm_t
	hud_top_bar.offset_bottom = sm_t + maxf(top_min_h, float(_s(72.0)))
	var bot_min_h: float = hud_bot_bar.get_combined_minimum_size().y
	hud_bot_bar.offset_bottom = bot_off
	hud_bot_bar.offset_top = bot_off - maxf(bot_min_h, float(_s(76.0)))
	if prev_portrait != is_portrait or absf(prev_scale - ui_scale) > 0.01:
		hud_top_bar.queue_sort()
		hud_bot_bar.queue_sort()

	_update_toast_position()


func measure_hud_heights() -> Vector2:
	var sm_t: float = float(safe_margins["top"])
	var sm_b: float = float(safe_margins["bottom"])
	var bot_pad: float = float(_s(10.0))
	var top_bar_h: float = float(_s(122.0)) if is_portrait else 72.0
	var bot_bar_h: float = float(_s(118.0)) if is_portrait else 76.0
	if hud_root != null and hud_root.visible:
		var top_min: float = hud_top_bar.get_combined_minimum_size().y
		var top_cur: float = hud_top_bar.size.y if hud_top_bar.size.y > 20.0 else 0.0
		if maxf(top_min, top_cur) > 20.0:
			top_bar_h = ceil(maxf(top_min, top_cur))
		var bot_min: float = hud_bot_bar.get_combined_minimum_size().y
		var bot_cur: float = hud_bot_bar.size.y if hud_bot_bar.size.y > 20.0 else 0.0
		if maxf(bot_min, bot_cur) > 20.0:
			bot_bar_h = ceil(maxf(bot_min, bot_cur))
	return Vector2(sm_t + top_bar_h, sm_b + bot_pad + bot_bar_h)


func show_screen(screen_name: String, guide_from_pause: bool = false) -> void:
	current_screen = screen_name
	title_overlay.visible = (screen_name == "title")
	custom_overlay.visible = (screen_name == "custom")
	guide_overlay.visible = (screen_name == "guide")
	var in_game: bool = screen_name in ["game", "pause", "gameover", "quit_confirm"] or (screen_name == "guide" and guide_from_pause)
	hud_root.visible = in_game
	modal_overlay.visible = screen_name in ["pause", "gameover", "quit_confirm"]
	if screen_name == "custom":
		render_custom_ui()
	if screen_name == "guide" and guide_view != null:
		guide_view.reset_scroll()


func _refresh_diff_highlights() -> void:
	for d in BlConst.ALL_DIFFICULTIES:
		var btn: Button = diff_btns[d]
		var sel: bool = (d == focused_diff)
		if sel:
			_style_btn(btn, Color(0.14, 0.17, 0.42, 0.98), BlConst.COL_GOLD, Color.WHITE, 12.0, 2.0)
		else:
			_style_btn(btn, Color(0.08, 0.09, 0.22, 0.90), Color(0.32, 0.36, 0.58, 0.45), BlConst.COL_FG, 12.0, 1.0)
		diff_name_lbls[d].add_theme_color_override("font_color", BlConst.COL_GOLD if sel else Color.WHITE)


func set_focused_diff(d: String) -> void:
	if BlConst.ALL_DIFFICULTIES.has(d):
		focused_diff = d
		_refresh_diff_highlights()


func sync_chips(muted: bool, bgm_on: bool, low_perf: bool) -> void:
	_last_muted = muted
	_last_bgm_on = bgm_on
	_last_low_perf = low_perf
	var chip_pad_h: float = 10.0 if is_portrait else 12.0
	var chip_pad_v: float = 6.0 if is_portrait else 8.0

	var s_lbl: String = i18n.t("sound.off") if muted else i18n.t("sound.on")
	for sb in [hud_sound_btn, title_sound_btn, modal_sound_btn]:
		sb.text = s_lbl
		var ph: float = chip_pad_h if sb == hud_sound_btn else 14.0
		var pv: float = chip_pad_v if sb == hud_sound_btn else 8.0
		if muted:
			_style_btn(sb, Color(0.33, 0.10, 0.10, 0.92), Color(1.0, 0.54, 0.54), Color(1.0, 0.79, 0.79), 15.0, 2.0, ph, pv)
		else:
			_style_btn(sb, Color(0.08, 0.25, 0.18, 0.92), Color(0.38, 0.91, 0.63), Color(0.66, 0.96, 0.80), 15.0, 2.0, ph, pv)

	var b_lbl: String = i18n.t("bgm.on") if bgm_on else i18n.t("bgm.off")
	for bb in [title_bgm_btn, modal_bgm_btn]:
		bb.text = b_lbl
		if bgm_on:
			_style_btn(bb, Color(0.14, 0.12, 0.34, 0.92), Color(0.66, 0.55, 1.0), Color(0.88, 0.83, 1.0), 15.0, 2.0)
		else:
			_style_btn(bb, Color(0.28, 0.11, 0.15, 0.92), Color(0.90, 0.53, 0.61), Color(1.0, 0.79, 0.83), 15.0, 2.0)

	var p_lbl: String = i18n.t("perf.low") if low_perf else i18n.t("perf.high")
	for pb in [title_perf_btn, modal_perf_btn, hud_perf_btn]:
		pb.text = p_lbl
		var ph2: float = chip_pad_h if pb == hud_perf_btn else 14.0
		var pv2: float = chip_pad_v if pb == hud_perf_btn else 8.0
		if low_perf:
			_style_btn(pb, Color(0.29, 0.21, 0.07, 0.92), BlConst.COL_GOLD, Color(1.0, 0.91, 0.54), 15.0, 2.0, ph2, pv2)
		else:
			_style_btn(pb, Color(0.11, 0.17, 0.35, 0.92), Color(0.48, 0.69, 1.0), Color(0.78, 0.87, 1.0), 15.0, 2.0, ph2, pv2)


func sync_lang_pills() -> void:
	for tbl in [title_lang_btns, modal_lang_btns]:
		for code in tbl.keys():
			var lb: Button = tbl[code]
			lb.text = i18n.t(str(lb.get_meta("lang_key")))
			var act: bool = (code == i18n.current_lang)
			if act:
				_style_btn(lb, Color(0.26, 0.42, 0.78, 0.95), Color(0.55, 0.75, 1.0), Color.WHITE, 12.0, 2.0, 12.0, 6.0)
			else:
				_style_btn(lb, Color(0.08, 0.09, 0.22, 0.85), Color(0.32, 0.36, 0.58, 0.45), BlConst.COL_DIM, 12.0, 1.0, 12.0, 6.0)


func sync_title(settings: Dictionary) -> void:
	for d in BlConst.ALL_DIFFICULTIES:
		diff_name_lbls[d].text = i18n.t("diff." + d)
		diff_desc_lbls[d].text = i18n.t("diff." + d + ".desc")
		var b: int = BlStorage.best_score(settings, d)
		diff_best_lbls[d].text = i18n.t("best", {"score": BlConst.fmt_score(b)}) if b > 0 else ""
	title_hint_lbl.text = i18n.t("title.hint." + ui_mode)
	_refresh_diff_highlights()


func render_custom_ui() -> void:
	BlPieces.ensure_init()
	for child in custom_groups_box.get_children():
		child.queue_free()
	for child in custom_detail_box.get_children():
		child.queue_free()

	for gi in range(BlPieces.PIECE_GROUPS.size()):
		var grp: Dictionary = BlPieces.PIECE_GROUPS[gi]
		var grp_label: String = i18n.t("group.%d" % (gi + 1))
		var p_list: Array = grp["pieces"]
		var count: int = 0
		for pdef in p_list:
			if custom_cfg.selected_pieces.has(str(pdef["name"])):
				count += 1
		var st: String = "none" if count == 0 else ("all" if count == p_list.size() else "partial")
		var badge: String = i18n.t("opt.off") if st == "none" else ("%d/%d" % [count, p_list.size()])
		var btn := Button.new()
		btn.text = "%s (%s)" % [grp_label, badge]
		btn.custom_minimum_size = Vector2(_s(124.0), _s(44.0))
		btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", _fs(16.0))
		var is_foc: bool = (gi == custom_focus_group)
		if st == "all":
			_style_btn(btn, Color(0.14, 0.34, 0.28, 0.95), BlConst.COL_GOLD if is_foc else BlConst.COL_GREEN, Color.WHITE, 10.0, 2.0, 12.0, 6.0)
		elif st == "partial":
			_style_btn(btn, Color(0.24, 0.22, 0.44, 0.95), BlConst.COL_GOLD if is_foc else BlConst.COL_BLUE, Color.WHITE, 10.0, 2.0, 12.0, 6.0)
		else:
			_style_btn(btn, Color(0.10, 0.10, 0.22, 0.85), BlConst.COL_GOLD if is_foc else Color(0.35, 0.38, 0.55), BlConst.COL_DIM, 10.0, 2.0 if is_foc else 1.0, 12.0, 6.0)

		var cap_gi: int = gi
		var cap_st: String = st
		var cap_list: Array = p_list
		btn.pressed.connect(func():
			if custom_focus_group == cap_gi:
				if cap_st == "all":
					for pd in cap_list:
						custom_cfg.selected_pieces.erase(str(pd["name"]))
				else:
					for pd in cap_list:
						var pn: String = str(pd["name"])
						if not custom_cfg.selected_pieces.has(pn):
							custom_cfg.selected_pieces.append(pn)
				custom_changed.emit(custom_cfg)
			else:
				custom_focus_group = cap_gi
			render_custom_ui()
		)
		custom_groups_box.add_child(btn)

	# Detail pieces for focused group
	var active_grp: Dictionary = BlPieces.PIECE_GROUPS[custom_focus_group]
	var active_label: String = i18n.t("group.%d" % (custom_focus_group + 1))
	var all_btn := Button.new()
	all_btn.text = i18n.t("custom.groupAll", {"group": active_label})
	all_btn.custom_minimum_size = Vector2(0.0, float(_s(42.0)))
	all_btn.add_theme_font_override("font", font_bold)
	all_btn.add_theme_font_size_override("font_size", _fs(16.0))
	_style_btn(all_btn, Color(0.18, 0.24, 0.48, 0.95), BlConst.COL_BLUE, Color.WHITE, 10.0, 1.0, 12.0, 6.0)
	all_btn.pressed.connect(func():
		var pl: Array = active_grp["pieces"]
		var all_on: bool = true
		for pd in pl:
			if not custom_cfg.selected_pieces.has(str(pd["name"])):
				all_on = false
				break
		if all_on:
			for pd in pl:
				custom_cfg.selected_pieces.erase(str(pd["name"]))
		else:
			for pd in pl:
				var pn: String = str(pd["name"])
				if not custom_cfg.selected_pieces.has(pn):
					custom_cfg.selected_pieces.append(pn)
		custom_changed.emit(custom_cfg)
		render_custom_ui()
	)
	custom_detail_box.add_child(all_btn)

	for pdef in active_grp["pieces"]:
		var pname: String = str(pdef["name"])
		var bcount: int = pdef["blocks"].size()
		var on: bool = custom_cfg.selected_pieces.has(pname)
		var pill := Button.new()
		pill.text = "%s (%d)" % [pname, bcount]
		pill.custom_minimum_size = Vector2(_s(82.0), _s(42.0))
		pill.add_theme_font_override("font", font_bold)
		pill.add_theme_font_size_override("font_size", _fs(16.0))
		if on:
			_style_btn(pill, Color(0.18, 0.38, 0.62, 0.95), Color(0.55, 0.78, 1.0), Color.WHITE, 10.0, 2.0, 10.0, 6.0)
		else:
			_style_btn(pill, Color(0.09, 0.09, 0.20, 0.85), Color(0.32, 0.35, 0.50), BlConst.COL_DIM, 10.0, 1.0, 10.0, 6.0)
		var cap_pn: String = pname
		pill.pressed.connect(func():
			if custom_cfg.selected_pieces.has(cap_pn):
				custom_cfg.selected_pieces.erase(cap_pn)
			else:
				custom_cfg.selected_pieces.append(cap_pn)
			custom_changed.emit(custom_cfg)
			render_custom_ui()
		)
		custom_detail_box.add_child(pill)

	for b in custom_bomb_btns:
		var bv: int = int(b.get_meta("val"))
		b.text = i18n.t("opt.off") if bv == 0 else str(bv)
		if bv == custom_cfg.bombs_per_piece:
			_style_btn(b, Color(0.24, 0.36, 0.68, 0.95), BlConst.COL_GOLD, Color.WHITE, 10.0, 2.0)
		else:
			_style_btn(b, Color(0.09, 0.10, 0.22, 0.88), Color(0.35, 0.38, 0.58), BlConst.COL_DIM, 10.0, 1.0)

	for ivb in custom_interval_btns:
		var inv: int = int(ivb.get_meta("val"))
		ivb.text = i18n.t("opt.off") if inv == 0 else str(inv)
		if inv == custom_cfg.bomb_piece_interval:
			_style_btn(ivb, Color(0.24, 0.36, 0.68, 0.95), BlConst.COL_GOLD, Color.WHITE, 10.0, 2.0)
		else:
			_style_btn(ivb, Color(0.09, 0.10, 0.22, 0.88), Color(0.35, 0.38, 0.58), BlConst.COL_DIM, 10.0, 1.0)


func sync_hud(game: BlGame, fx: Dictionary, settings: Dictionary, is_new_best: bool) -> void:
	if game == null:
		return
	hud_diff_lbl.text = i18n.diff_label(game.difficulty)
	hud_score_lbl.text = BlConst.fmt_score(int(fx["score_shown"]))
	var b: int = BlStorage.best_score(settings, game.difficulty)
	if is_new_best:
		hud_best_lbl.text = i18n.t("newBest")
	elif b > 0:
		hud_best_lbl.text = i18n.t("best", {"score": BlConst.fmt_score(b)})
	else:
		hud_best_lbl.text = ""
	hud_best_lbl.visible = not hud_best_lbl.text.is_empty()
	hud_turn_lbl.text = i18n.t("hud.turn", {"n": game.turn_count})

	var ready: bool = false
	for p in game.pieces:
		if p.is_bomb_piece:
			ready = true
			break
	if ready:
		hud_bomb_ring.progress = 1.0
		hud_bomb_ring.is_ready = true
		hud_bomb_lbl.text = i18n.t("hud.bombReady")
	elif game.bomb_interval > 0:
		hud_bomb_ring.progress = 1.0 - minf(1.0, float(game.bomb_piece_counter) / float(maxi(1, game.bomb_interval)))
		hud_bomb_ring.is_ready = false
		hud_bomb_lbl.text = str(game.bomb_piece_counter)
	else:
		hud_bomb_ring.progress = 0.0
		hud_bomb_ring.is_ready = false
		hud_bomb_lbl.text = i18n.t("hud.bombOff")
	hud_bomb_ring.queue_redraw()

	var ob: bool = bool(fx["onboarding"])
	onboard_box.visible = ob
	if ob:
		var step: int = (3 if game.valid_pos else 2) if game.state == BlConst.STATE_DRAGGING else 1
		for i in range(3):
			var st_i: int = i + 1
			if st_i == step:
				ob_chips[i].add_theme_stylebox_override("panel", _style_box_scaled(Color(0.24, 0.30, 0.62, 0.95), BlConst.COL_GOLD, 2.0, 14.0, 12.0, 4.0))
				ob_labels[i].add_theme_color_override("font_color", BlConst.COL_GOLD)
			elif st_i < step:
				ob_chips[i].add_theme_stylebox_override("panel", _style_box_scaled(Color(0.09, 0.28, 0.20, 0.90), BlConst.COL_GREEN, 1.0, 14.0, 12.0, 4.0))
				ob_labels[i].add_theme_color_override("font_color", BlConst.COL_GREEN)
			else:
				ob_chips[i].add_theme_stylebox_override("panel", _style_box_scaled(Color(0.08, 0.09, 0.22, 0.82), Color(0.32, 0.36, 0.55, 0.45), 1.0, 14.0, 12.0, 4.0))
				ob_labels[i].add_theme_color_override("font_color", BlConst.COL_DIM)

	var hint_key: String
	if game.state == BlConst.STATE_EXPLODING:
		hint_key = "hint.exploding." + ui_mode
	elif game.state == BlConst.STATE_DRAGGING:
		hint_key = "hint.dragging." + ui_mode
	else:
		hint_key = "hint.idle." + ui_mode
	hud_hint_rtl.text = "[center]" + i18n.t_bbcode(hint_key) + "[/center]"

	hud_actions_box.visible = (ui_mode == "touch" or game.state == BlConst.STATE_DRAGGING or game.state == BlConst.STATE_EXPLODING)
	btn_place.disabled = not (game.state == BlConst.STATE_DRAGGING and game.valid_pos) and game.state != BlConst.STATE_EXPLODING
	btn_place.text = i18n.t("btn.skip") if game.state == BlConst.STATE_EXPLODING else i18n.t("btn.place")
	btn_cancel.text = i18n.t("btn.cancel") if game.state == BlConst.STATE_DRAGGING else i18n.t("btn.pause")

	var show_chain: bool = not str(fx["chain_big"]).is_empty() and (game.state == BlConst.STATE_EXPLODING or float(fx["time_ms"]) <= float(fx["chain_hold_until"]))
	chain_panel.visible = show_chain
	if show_chain:
		var is_big: bool = str(fx["chain_style"]) == "big-bomb"
		chain_big_lbl.text = str(fx["chain_big"])
		chain_sub_lbl.text = str(fx["chain_sub"])
		chain_sub_lbl.visible = not str(fx["chain_sub"]).is_empty()
		chain_big_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 1.0) if is_big else BlConst.COL_GOLD)
		chain_panel.add_theme_stylebox_override("panel", _style_box_scaled(
			Color(0.05, 0.03, 0.12, 0.88),
			Color(0.83, 0.46, 1.0, 0.92) if is_big else Color(1.0, 0.77, 0.36, 0.85),
			2.0, 14.0, 24.0, 10.0
		))

	vignette_rect.alpha_val = float(fx["flash_alpha"])
	vignette_rect.queue_redraw()


func _apply_modal_action_style(btn: Button, kind: String) -> void:
	btn.custom_minimum_size = Vector2(0.0, float(_s(48.0)))
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_font_size_override("font_size", _fs(18.0))
	if kind == "primary":
		_style_btn(btn, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 12.0, 2.0)
	elif kind == "danger":
		_style_btn(btn, Color(0.32, 0.12, 0.16, 0.92), Color(0.88, 0.40, 0.44), Color(1.0, 0.84, 0.84), 12.0, 2.0)
	else:
		_style_btn(btn, Color(0.12, 0.14, 0.32, 0.95), Color(0.45, 0.52, 0.82), Color.WHITE, 12.0, 2.0)


func _set_modal_buttons(defs: Array) -> void:
	for child in modal_actions_box.get_children():
		child.queue_free()
	modal_action_btns = []
	modal_action_kinds = []
	modal_action_fns = []
	modal_focus_idx = 0
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var btn := Button.new()
		btn.text = str(d["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kind: String = str(d.get("kind", ""))
		_apply_modal_action_style(btn, kind)
		var fn: Callable = d["fn"]
		btn.pressed.connect(fn)
		modal_actions_box.add_child(btn)
		modal_action_btns.append(btn)
		modal_action_kinds.append(kind)
		modal_action_fns.append(fn)
	if not modal_action_btns.is_empty():
		modal_action_btns[0].grab_focus()


func move_modal_focus(delta: int) -> void:
	if modal_action_btns.is_empty():
		return
	var n: int = modal_action_btns.size()
	modal_focus_idx = (((modal_focus_idx + delta) % n) + n) % n
	modal_action_btns[modal_focus_idx].grab_focus()


func activate_modal_focus() -> void:
	if modal_focus_idx >= 0 and modal_focus_idx < modal_action_fns.size():
		modal_action_fns[modal_focus_idx].call()


func hide_confirm_bar() -> void:
	pending_destructive = ""
	confirm_box.visible = false


func ask_destructive(kind: String) -> void:
	pending_destructive = kind
	confirm_msg_lbl.text = i18n.t("confirm.restart") if kind == "restart" else i18n.t("confirm.title")
	confirm_no_btn.text = i18n.t("confirm.cancel")
	confirm_yes_btn.text = i18n.t("confirm.ok")
	confirm_box.visible = true
	confirm_no_btn.grab_focus()


func open_pause_modal(game: BlGame) -> void:
	hide_confirm_bar()
	modal_chips_box.visible = true
	modal_title_lbl.text = i18n.t("modal.paused")
	modal_badge_lbl.text = i18n.diff_label(game.difficulty)
	modal_score_lbl.text = i18n.t("modal.score", {"score": BlConst.fmt_score(game.score)})
	modal_sub_lbl.text = i18n.t("modal.pausedSub", {"turn": game.turn_count, "cleared": game.total_cleared})
	_set_modal_buttons([
		{"label": i18n.t("btn.resume"), "kind": "primary", "fn": func(): resume_requested.emit()},
		{"label": i18n.t("btn.restart"), "kind": "danger", "fn": func(): ask_destructive("restart")},
		{"label": i18n.t("btn.title"), "kind": "danger", "fn": func(): ask_destructive("title")},
	])


func open_quit_confirm_modal(game: BlGame) -> void:
	hide_confirm_bar()
	modal_chips_box.visible = false
	modal_title_lbl.text = i18n.t("btn.title")
	modal_badge_lbl.text = i18n.diff_label(game.difficulty)
	modal_score_lbl.text = i18n.t("modal.score", {"score": BlConst.fmt_score(game.score)})
	modal_sub_lbl.text = i18n.t("confirm.title")
	# Default button (index 0) is safe "Resume / Continue"
	_set_modal_buttons([
		{"label": i18n.t("btn.resume"), "kind": "primary", "fn": func(): resume_requested.emit()},
		{"label": i18n.t("confirm.ok"), "kind": "danger", "fn": func(): return_title_requested.emit()},
	])


func open_gameover_modal(game: BlGame, prev_best: int, is_new_best: bool) -> void:
	hide_confirm_bar()
	modal_chips_box.visible = false
	var s: Dictionary = game.get_state_summary()
	modal_title_lbl.text = i18n.t("modal.gameOver")
	if is_new_best:
		modal_badge_lbl.text = i18n.t("newBest")
	elif prev_best > 0:
		modal_badge_lbl.text = i18n.t("best", {"score": BlConst.fmt_score(prev_best)})
	else:
		modal_badge_lbl.text = ""
	modal_score_lbl.text = "%s · %s" % [BlConst.fmt_score(int(s["score"])), i18n.diff_label(game.difficulty)]
	modal_sub_lbl.text = i18n.t("modal.gameOverSub", {
		"pieces": int(s["piecesPlaced"]),
		"bombs": int(s["bombsUsed"]),
		"chain": int(s["maxChain"]),
		"cleared": int(s["cellsCleared"]),
	})
	_set_modal_buttons([
		{"label": i18n.t("btn.playAgain"), "kind": "primary", "fn": func(): play_again_requested.emit()},
		{"label": i18n.t("btn.title"), "kind": "", "fn": func(): return_title_requested.emit()},
	])


func show_toast(msg: String = "") -> void:
	toast_lbl.text = msg if not msg.is_empty() else i18n.t("toast.lowPerf")
	toast_close_btn.text = i18n.t("toast.close")
	_update_toast_position()
	toast_panel.visible = true


func hide_toast() -> void:
	toast_panel.visible = false


func apply_lang() -> void:
	if i18n == null:
		return
	hud_score_caption.text = i18n.t("hud.score")
	hud_pause_btn.text = i18n.t("btn.pause")
	hud_quit_btn.text = i18n.t("btn.title")
	for i in range(3):
		ob_labels[i].text = i18n.t("how%d.tag" % (i + 1))
		how_tags[i].text = i18n.t("how%d.tag" % (i + 1))
		how_texts[i].text = i18n.t("how%d.text" % (i + 1))
	title_lang_lbl.text = i18n.t("lang.label")
	btn_start.text = i18n.t("start")
	btn_guide.text = i18n.t("guide.btn")
	custom_title_lbl.text = i18n.t("custom.title")
	custom_pieces_lbl.text = i18n.t("custom.piecesLabel")
	custom_pieces_hint_lbl.text = i18n.t("custom.piecesHint")
	custom_bombs_lbl.text = i18n.t("custom.bombsLabel")
	custom_interval_lbl.text = i18n.t("custom.intervalLabel")
	custom_start_btn.text = i18n.t("custom.start")
	custom_back_btn.text = i18n.t("custom.back")
	confirm_no_btn.text = i18n.t("confirm.cancel")
	confirm_yes_btn.text = i18n.t("confirm.ok")
	toast_lbl.text = i18n.t("toast.lowPerf")
	toast_close_btn.text = i18n.t("toast.close")
	sync_lang_pills()
	if guide_view != null:
		guide_view.apply_lang()
	if custom_overlay.visible:
		render_custom_ui()


func collect_visible_texts() -> String:
	var out: PackedStringArray = []
	_walk_texts(ui_root, out)
	return "\n".join(out)


func _walk_texts(node: Node, out: PackedStringArray) -> void:
	if node is Control and not node.visible:
		return
	if node is Label:
		out.append(node.text)
	elif node is Button:
		out.append(node.text)
	elif node is RichTextLabel:
		out.append(node.get_parsed_text())
	for c in node.get_children():
		_walk_texts(c, out)


func collect_visible_font_sizes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_walk_font_sizes(ui_root, out)
	return out


func _walk_font_sizes(node: Node, out: Array[Dictionary]) -> void:
	if node is Control and not node.visible:
		return
	if node is Label and not node.text.is_empty():
		out.append({"type": "Label", "name": node.name, "text": node.text.substr(0, 24), "size": node.get_theme_font_size("font_size")})
	elif node is Button and not node.text.is_empty():
		out.append({"type": "Button", "name": node.name, "text": node.text.substr(0, 24), "size": node.get_theme_font_size("font_size")})
	elif node is RichTextLabel and not node.get_parsed_text().is_empty():
		out.append({"type": "RichTextLabel", "name": node.name, "text": node.get_parsed_text().substr(0, 24), "size": node.get_theme_font_size("normal_font_size")})
	for c in node.get_children():
		_walk_font_sizes(c, out)
