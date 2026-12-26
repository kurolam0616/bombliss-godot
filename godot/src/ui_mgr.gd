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

const FONT_REG_PATH := "res://assets/fonts/Bombliss-Regular.otf"
const FONT_BOLD_PATH := "res://assets/fonts/Bombliss-Bold.otf"

var i18n: BlI18n = null
var font_reg: Font = null
var font_bold: Font = null
var app_theme: Theme = null

# Root containers
var ui_root: Control = null
var vignette_rect: Control = null
var chain_panel: PanelContainer = null
var chain_big_lbl: Label = null
var chain_sub_lbl: Label = null

# In-Game HUD
var hud_root: Control = null
var hud_top_bar: PanelContainer = null
var hud_diff_lbl: Label = null
var hud_score_caption: Label = null
var hud_score_lbl: Label = null
var hud_best_lbl: Label = null
var hud_turn_lbl: Label = null
var hud_bomb_ring: Control = null
var hud_bomb_lbl: Label = null
var hud_sound_btn: Button = null
var hud_perf_btn: Button = null
var hud_pause_btn: Button = null
var hud_quit_btn: Button = null

var hud_bot_bar: VBoxContainer = null
var onboard_box: HBoxContainer = null
var ob_chips: Array[PanelContainer] = []
var ob_labels: Array[Label] = []
var hud_hint_rtl: RichTextLabel = null
var hud_actions_box: HBoxContainer = null
var btn_place: Button = null
var btn_cancel: Button = null

# Title Screen
var title_overlay: ColorRect = null
var title_card: PanelContainer = null
var title_sound_btn: Button = null
var title_bgm_btn: Button = null
var title_perf_btn: Button = null
var title_lang_lbl: Label = null
var title_lang_btns: Dictionary = {}
var diff_btns: Dictionary = {}
var diff_name_lbls: Dictionary = {}
var diff_desc_lbls: Dictionary = {}
var diff_best_lbls: Dictionary = {}
var btn_start: Button = null
var btn_guide: Button = null
var how_tags: Array[Label] = []
var how_texts: Array[Label] = []
var title_hint_lbl: Label = null
var focused_diff: String = BlConst.DIFF_NORMAL

# Custom Screen
var custom_overlay: ColorRect = null
var custom_card: PanelContainer = null
var custom_title_lbl: Label = null
var custom_pieces_lbl: Label = null
var custom_pieces_hint_lbl: Label = null
var custom_groups_box: HFlowContainer = null
var custom_detail_box: HFlowContainer = null
var custom_bombs_lbl: Label = null
var custom_bomb_btns: Array[Button] = []
var custom_interval_lbl: Label = null
var custom_interval_btns: Array[Button] = []
var custom_start_btn: Button = null
var custom_back_btn: Button = null
var custom_cfg: BlPieces.CustomConfig = null
var custom_focus_group: int = 0

# Guide Screen
var guide_overlay: ColorRect = null
var guide_view: BlGuideView = null

# Modal Overlay (Pause / Game Over / Quit confirm)
var modal_overlay: ColorRect = null
var modal_card: PanelContainer = null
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
var modal_action_fns: Array[Callable] = []
var modal_focus_idx: int = 0
var confirm_box: PanelContainer = null
var confirm_msg_lbl: Label = null
var confirm_no_btn: Button = null
var confirm_yes_btn: Button = null
var pending_destructive: String = ""

# Low-perf Toast
var toast_panel: PanelContainer = null
var toast_lbl: Label = null
var toast_close_btn: Button = null

# Visual FX state
var vignette_alpha: float = 0.0
var bomb_ring_progress: float = 0.0
var bomb_ring_ready: bool = false
var is_portrait: bool = false
var ui_mode: String = "key"
var current_screen: String = "title"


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
		draw_arc(c, r, 0.0, TAU, 28, Color(0.32, 0.35, 0.56, 0.7), 3.2, true)
		var col: Color = BlConst.COL_GOLD if is_ready else BlConst.COL_ACC
		if is_ready:
			draw_arc(c, r, 0.0, TAU, 28, col, 3.6, true)
		elif progress > 0.001:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0), 28, col, 3.6, true)
		draw_circle(c, r * 0.35, col)


func setup(p_i18n: BlI18n) -> void:
	i18n = p_i18n
	custom_cfg = BlPieces.default_custom_config()
	_load_fonts()
	_build_theme()
	_build_all_ui()
	apply_lang()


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


func _style_btn(btn: Button, bg: Color, border: Color, text_col: Color, radius: int = 12, bw: int = 2) -> void:
	btn.add_theme_stylebox_override("normal", _style_box(bg, border, bw, radius, 14, 8))
	btn.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.12), border.lightened(0.15), bw, radius, 14, 8))
	btn.add_theme_stylebox_override("pressed", _style_box(bg.darkened(0.08), BlConst.COL_GOLD, bw, radius, 14, 8))
	btn.add_theme_stylebox_override("focus", _style_box(bg.lightened(0.08), BlConst.COL_GOLD, bw, radius, 14, 8))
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
	hud_root.add_child(hud_top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 12)
	hud_top_bar.add_child(top_hbox)

	var left_flow := HFlowContainer.new()
	left_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_flow.add_theme_constant_override("h_separation", 12)
	left_flow.add_theme_constant_override("v_separation", 6)
	top_hbox.add_child(left_flow)

	var diff_pill := PanelContainer.new()
	diff_pill.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.14, 0.33, 0.95), BlConst.COL_ACC, 2, 16, 12, 5))
	hud_diff_lbl = Label.new()
	hud_diff_lbl.add_theme_font_override("font", font_bold)
	hud_diff_lbl.add_theme_font_size_override("font_size", 16)
	hud_diff_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	diff_pill.add_child(hud_diff_lbl)
	left_flow.add_child(diff_pill)

	var score_wrap := HBoxContainer.new()
	score_wrap.add_theme_constant_override("separation", 8)
	hud_score_caption = Label.new()
	hud_score_caption.add_theme_font_override("font", font_bold)
	hud_score_caption.add_theme_font_size_override("font_size", 15)
	hud_score_caption.add_theme_color_override("font_color", BlConst.COL_DIM)
	hud_score_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_wrap.add_child(hud_score_caption)

	hud_score_lbl = Label.new()
	hud_score_lbl.text = "0"
	hud_score_lbl.add_theme_font_override("font", font_bold)
	hud_score_lbl.add_theme_font_size_override("font_size", 28)
	hud_score_lbl.add_theme_color_override("font_color", Color.WHITE)
	score_wrap.add_child(hud_score_lbl)
	left_flow.add_child(score_wrap)

	hud_best_lbl = Label.new()
	hud_best_lbl.add_theme_font_override("font", font_bold)
	hud_best_lbl.add_theme_font_size_override("font_size", 16)
	hud_best_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	hud_best_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left_flow.add_child(hud_best_lbl)

	hud_turn_lbl = Label.new()
	hud_turn_lbl.add_theme_font_override("font", font_reg)
	hud_turn_lbl.add_theme_font_size_override("font_size", 16)
	hud_turn_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	hud_turn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left_flow.add_child(hud_turn_lbl)

	var right_box := HBoxContainer.new()
	right_box.add_theme_constant_override("separation", 8)
	top_hbox.add_child(right_box)

	var bomb_pill := PanelContainer.new()
	bomb_pill.add_theme_stylebox_override("panel", _style_box(Color(0.09, 0.10, 0.24, 0.92), Color(0.35, 0.38, 0.62, 0.55), 1, 16, 10, 4))
	var bomb_hb := HBoxContainer.new()
	bomb_hb.add_theme_constant_override("separation", 6)
	hud_bomb_ring = BombRingControl.new()
	bomb_hb.add_child(hud_bomb_ring)
	hud_bomb_lbl = Label.new()
	hud_bomb_lbl.text = "8"
	hud_bomb_lbl.add_theme_font_override("font", font_bold)
	hud_bomb_lbl.add_theme_font_size_override("font_size", 16)
	hud_bomb_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	bomb_hb.add_child(hud_bomb_lbl)
	bomb_pill.add_child(bomb_hb)
	right_box.add_child(bomb_pill)

	hud_perf_btn = Button.new()
	hud_perf_btn.custom_minimum_size = Vector2(48, 46)
	hud_perf_btn.add_theme_font_override("font", font_bold)
	hud_perf_btn.add_theme_font_size_override("font_size", 14)
	hud_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	right_box.add_child(hud_perf_btn)

	hud_sound_btn = Button.new()
	hud_sound_btn.custom_minimum_size = Vector2(48, 46)
	hud_sound_btn.add_theme_font_override("font", font_bold)
	hud_sound_btn.add_theme_font_size_override("font_size", 14)
	hud_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	right_box.add_child(hud_sound_btn)

	hud_pause_btn = Button.new()
	hud_pause_btn.custom_minimum_size = Vector2(56, 46)
	hud_pause_btn.add_theme_font_override("font", font_bold)
	hud_pause_btn.add_theme_font_size_override("font_size", 15)
	hud_pause_btn.pressed.connect(func(): pause_requested.emit())
	right_box.add_child(hud_pause_btn)

	hud_quit_btn = Button.new()
	hud_quit_btn.custom_minimum_size = Vector2(56, 46)
	hud_quit_btn.add_theme_font_override("font", font_bold)
	hud_quit_btn.add_theme_font_size_override("font_size", 15)
	hud_quit_btn.pressed.connect(func(): quit_game_requested.emit())
	right_box.add_child(hud_quit_btn)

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
	hud_root.add_child(hud_bot_bar)

	onboard_box = HBoxContainer.new()
	onboard_box.alignment = BoxContainer.ALIGNMENT_CENTER
	onboard_box.add_theme_constant_override("separation", 10)
	onboard_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_bot_bar.add_child(onboard_box)
	for _i in range(3):
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.11, 0.26, 0.88), Color(0.4, 0.45, 0.72, 0.55), 1, 14, 12, 4))
		var lbl := Label.new()
		lbl.add_theme_font_override("font", font_bold)
		lbl.add_theme_font_size_override("font_size", 15)
		chip.add_child(lbl)
		onboard_box.add_child(chip)
		ob_chips.append(chip)
		ob_labels.append(lbl)

	var hint_panel := PanelContainer.new()
	hint_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.055, 0.14, 0.78), Color(0.32, 0.35, 0.55, 0.35), 1, 12, 16, 5))
	hud_hint_rtl = RichTextLabel.new()
	hud_hint_rtl.bbcode_enabled = true
	hud_hint_rtl.fit_content = true
	hud_hint_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_hint_rtl.custom_minimum_size = Vector2(560, 22)
	hud_hint_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_hint_rtl.add_theme_font_override("normal_font", font_reg)
	hud_hint_rtl.add_theme_font_override("bold_font", font_bold)
	hud_hint_rtl.add_theme_font_size_override("normal_font_size", 15)
	hud_hint_rtl.add_theme_font_size_override("bold_font_size", 15)
	hud_hint_rtl.add_theme_color_override("default_color", BlConst.COL_FG)
	hint_panel.add_child(hud_hint_rtl)
	hud_bot_bar.add_child(hint_panel)

	hud_actions_box = HBoxContainer.new()
	hud_actions_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_actions_box.add_theme_constant_override("separation", 14)
	hud_bot_bar.add_child(hud_actions_box)

	btn_place = Button.new()
	btn_place.custom_minimum_size = Vector2(140, 48)
	btn_place.add_theme_font_override("font", font_bold)
	btn_place.add_theme_font_size_override("font_size", 17)
	_style_btn(btn_place, Color(0.14, 0.42, 0.28, 0.95), Color(0.32, 0.90, 0.58), Color.WHITE, 12, 2)
	btn_place.pressed.connect(func(): place_or_skip_pressed.emit())
	hud_actions_box.add_child(btn_place)

	btn_cancel = Button.new()
	btn_cancel.custom_minimum_size = Vector2(140, 48)
	btn_cancel.add_theme_font_override("font", font_bold)
	btn_cancel.add_theme_font_size_override("font_size", 17)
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

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chain_panel.add_child(vb)

	chain_big_lbl = Label.new()
	chain_big_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chain_big_lbl.add_theme_font_override("font", font_bold)
	chain_big_lbl.add_theme_font_size_override("font_size", 34)
	chain_big_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	vb.add_child(chain_big_lbl)

	chain_sub_lbl = Label.new()
	chain_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chain_sub_lbl.add_theme_font_override("font", font_bold)
	chain_sub_lbl.add_theme_font_size_override("font_size", 17)
	chain_sub_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	vb.add_child(chain_sub_lbl)


func _build_title_screen() -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.03, 0.035, 0.09, 0.58)
	ui_root.add_child(title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(center)

	title_card = PanelContainer.new()
	title_card.custom_minimum_size = Vector2(560, 0)
	title_card.add_theme_stylebox_override("panel", _style_box(Color(0.055, 0.060, 0.165, 0.93), Color(0.45, 0.52, 0.85, 0.45), 2, 20, 28, 22))
	center.add_child(title_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	title_card.add_child(vb)

	var logo := Label.new()
	logo.text = "1010!"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_override("font", font_bold)
	logo.add_theme_font_size_override("font_size", 58)
	logo.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(logo)

	var sub := Label.new()
	sub.text = "BOMBLISS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", font_bold)
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", BlConst.COL_ACC)
	vb.add_child(sub)

	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 6)
	vb.add_child(chips)

	title_sound_btn = Button.new()
	title_sound_btn.custom_minimum_size = Vector2(44, 44)
	title_sound_btn.add_theme_font_override("font", font_bold)
	title_sound_btn.add_theme_font_size_override("font_size", 14)
	title_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	chips.add_child(title_sound_btn)

	title_bgm_btn = Button.new()
	title_bgm_btn.custom_minimum_size = Vector2(44, 44)
	title_bgm_btn.add_theme_font_override("font", font_bold)
	title_bgm_btn.add_theme_font_size_override("font_size", 14)
	title_bgm_btn.pressed.connect(func(): toggle_bgm_requested.emit())
	chips.add_child(title_bgm_btn)

	title_perf_btn = Button.new()
	title_perf_btn.custom_minimum_size = Vector2(44, 44)
	title_perf_btn.add_theme_font_override("font", font_bold)
	title_perf_btn.add_theme_font_size_override("font_size", 14)
	title_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	chips.add_child(title_perf_btn)

	# Language pills bar
	var lang_bar := HBoxContainer.new()
	lang_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_bar.add_theme_constant_override("separation", 6)
	vb.add_child(lang_bar)

	title_lang_lbl = Label.new()
	title_lang_lbl.add_theme_font_override("font", font_bold)
	title_lang_lbl.add_theme_font_size_override("font_size", 14)
	title_lang_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	lang_bar.add_child(title_lang_lbl)

	var lang_key_map := {
		"zh-Hant": "lang.zhHant",
		"zh-Hans": "lang.zhHans",
		"en": "lang.en",
		"ja": "lang.ja",
	}
	for code in BlI18n.SUPPORTED_LANGS:
		var lb := Button.new()
		lb.custom_minimum_size = Vector2(56, 36)
		lb.add_theme_font_override("font", font_bold)
		lb.add_theme_font_size_override("font_size", 14)
		lb.set_meta("lang_key", lang_key_map[code])
		var captured_code: String = code
		lb.pressed.connect(func(): lang_selected.emit(captured_code))
		lang_bar.add_child(lb)
		title_lang_btns[code] = lb

	# Difficulty list
	var diff_vbox := VBoxContainer.new()
	diff_vbox.add_theme_constant_override("separation", 8)
	vb.add_child(diff_vbox)

	for d in BlConst.ALL_DIFFICULTIES:
		var db := Button.new()
		db.custom_minimum_size = Vector2(0, 62)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		diff_vbox.add_child(db)
		diff_btns[d] = db

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14; hb.offset_right = -14
		hb.offset_top = 6; hb.offset_bottom = -6
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		db.add_child(hb)

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(txt_vb)

		var dn := Label.new()
		dn.add_theme_font_override("font", font_bold)
		dn.add_theme_font_size_override("font_size", 18)
		dn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(dn)
		diff_name_lbls[d] = dn

		var dd := Label.new()
		dd.add_theme_font_override("font", font_reg)
		dd.add_theme_font_size_override("font_size", 13)
		dd.add_theme_color_override("font_color", BlConst.COL_DIM)
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(dd)
		diff_desc_lbls[d] = dd

		var best_l := Label.new()
		best_l.add_theme_font_override("font", font_bold)
		best_l.add_theme_font_size_override("font_size", 15)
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
	vb.add_child(btn_start)

	btn_guide = Button.new()
	btn_guide.custom_minimum_size = Vector2(0, 46)
	btn_guide.add_theme_font_override("font", font_bold)
	btn_guide.add_theme_font_size_override("font_size", 17)
	_style_btn(btn_guide, Color(0.12, 0.16, 0.36, 0.95), Color(0.48, 0.62, 0.95), Color(0.85, 0.92, 1.0), 12, 2)
	btn_guide.pressed.connect(func(): open_guide_requested.emit())
	vb.add_child(btn_guide)

	# 3-step how strip
	var how_hb := HBoxContainer.new()
	how_hb.add_theme_constant_override("separation", 8)
	vb.add_child(how_hb)
	how_tags = []
	how_texts = []
	for _hi in range(3):
		var hp := PanelContainer.new()
		hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.09, 0.22, 0.85), Color(0.30, 0.34, 0.55, 0.35), 1, 10, 8, 6))
		var hvb := VBoxContainer.new()
		var ht := Label.new()
		ht.add_theme_font_override("font", font_bold)
		ht.add_theme_font_size_override("font_size", 14)
		ht.add_theme_color_override("font_color", BlConst.COL_GOLD)
		ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var hx := Label.new()
		hx.add_theme_font_override("font", font_reg)
		hx.add_theme_font_size_override("font_size", 12)
		hx.add_theme_color_override("font_color", BlConst.COL_DIM)
		hx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hvb.add_child(ht)
		hvb.add_child(hx)
		hp.add_child(hvb)
		how_hb.add_child(hp)
		how_tags.append(ht)
		how_texts.append(hx)

	title_hint_lbl = Label.new()
	title_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_hint_lbl.add_theme_font_override("font", font_reg)
	title_hint_lbl.add_theme_font_size_override("font_size", 13)
	title_hint_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	vb.add_child(title_hint_lbl)

	_refresh_diff_highlights()


func _build_custom_screen() -> void:
	custom_overlay = ColorRect.new()
	custom_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_overlay.color = Color(0.03, 0.035, 0.09, 0.88)
	custom_overlay.visible = false
	ui_root.add_child(custom_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_overlay.add_child(center)

	custom_card = PanelContainer.new()
	custom_card.custom_minimum_size = Vector2(740, 0)
	custom_card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.065, 0.175, 0.96), Color(0.45, 0.52, 0.85, 0.5), 2, 18, 24, 20))
	center.add_child(custom_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	custom_card.add_child(vb)

	custom_title_lbl = Label.new()
	custom_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_title_lbl.add_theme_font_override("font", font_bold)
	custom_title_lbl.add_theme_font_size_override("font_size", 28)
	custom_title_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	vb.add_child(custom_title_lbl)

	custom_pieces_lbl = Label.new()
	custom_pieces_lbl.add_theme_font_override("font", font_bold)
	custom_pieces_lbl.add_theme_font_size_override("font_size", 16)
	custom_pieces_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	vb.add_child(custom_pieces_lbl)

	custom_pieces_hint_lbl = Label.new()
	custom_pieces_hint_lbl.add_theme_font_override("font", font_reg)
	custom_pieces_hint_lbl.add_theme_font_size_override("font_size", 13)
	custom_pieces_hint_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	vb.add_child(custom_pieces_hint_lbl)

	custom_groups_box = HFlowContainer.new()
	custom_groups_box.add_theme_constant_override("h_separation", 8)
	custom_groups_box.add_theme_constant_override("v_separation", 8)
	vb.add_child(custom_groups_box)

	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.09, 0.22, 0.85), Color(0.32, 0.36, 0.60, 0.4), 1, 10, 10, 8))
	custom_detail_box = HFlowContainer.new()
	custom_detail_box.add_theme_constant_override("h_separation", 6)
	custom_detail_box.add_theme_constant_override("v_separation", 6)
	detail_panel.add_child(custom_detail_box)
	vb.add_child(detail_panel)

	custom_bombs_lbl = Label.new()
	custom_bombs_lbl.add_theme_font_override("font", font_bold)
	custom_bombs_lbl.add_theme_font_size_override("font_size", 16)
	custom_bombs_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	vb.add_child(custom_bombs_lbl)

	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 10)
	vb.add_child(b_row)
	custom_bomb_btns = []
	for bv in [0, 1, 2]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(84, 44)
		btn.set_meta("val", bv)
		btn.add_theme_font_override("font", font_bold)
		var cap_bv: int = bv
		btn.pressed.connect(func():
			custom_cfg.bombs_per_piece = cap_bv
			custom_changed.emit(custom_cfg)
			render_custom_ui()
		)
		b_row.add_child(btn)
		custom_bomb_btns.append(btn)

	custom_interval_lbl = Label.new()
	custom_interval_lbl.add_theme_font_override("font", font_bold)
	custom_interval_lbl.add_theme_font_size_override("font_size", 16)
	custom_interval_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 1.0))
	vb.add_child(custom_interval_lbl)

	var iv_row := HBoxContainer.new()
	iv_row.add_theme_constant_override("separation", 10)
	vb.add_child(iv_row)
	custom_interval_btns = []
	for iv in BlConst.CUSTOM_BOMB_INTERVAL_OPTIONS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(78, 44)
		btn.set_meta("val", iv)
		btn.add_theme_font_override("font", font_bold)
		var cap_iv: int = iv
		btn.pressed.connect(func():
			custom_cfg.bomb_piece_interval = cap_iv
			custom_changed.emit(custom_cfg)
			render_custom_ui()
		)
		iv_row.add_child(btn)
		custom_interval_btns.append(btn)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 16)
	vb.add_child(act_row)

	custom_start_btn = Button.new()
	custom_start_btn.custom_minimum_size = Vector2(180, 48)
	custom_start_btn.add_theme_font_override("font", font_bold)
	custom_start_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(custom_start_btn, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 12, 2)
	custom_start_btn.pressed.connect(func(): custom_start_requested.emit(custom_cfg))
	act_row.add_child(custom_start_btn)

	custom_back_btn = Button.new()
	custom_back_btn.custom_minimum_size = Vector2(160, 48)
	custom_back_btn.add_theme_font_override("font", font_bold)
	custom_back_btn.add_theme_font_size_override("font_size", 18)
	custom_back_btn.pressed.connect(func(): custom_back_requested.emit())
	act_row.add_child(custom_back_btn)


func _build_guide_screen() -> void:
	guide_overlay = ColorRect.new()
	guide_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	guide_overlay.color = Color(0.02, 0.025, 0.08, 0.85)
	guide_overlay.visible = false
	ui_root.add_child(guide_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	guide_overlay.add_child(margin)

	guide_view = BlGuideView.new()
	guide_view.setup(i18n, font_reg, font_bold)
	guide_view.closed.connect(func(): close_guide_requested.emit())
	margin.add_child(guide_view)


func _build_modal_overlay() -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.02, 0.025, 0.08, 0.76)
	modal_overlay.visible = false
	ui_root.add_child(modal_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(center)

	modal_card = PanelContainer.new()
	modal_card.custom_minimum_size = Vector2(460, 0)
	modal_card.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.065, 0.18, 0.96), Color(0.45, 0.52, 0.85, 0.55), 2, 18, 28, 24))
	center.add_child(modal_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	modal_card.add_child(vb)

	modal_title_lbl = Label.new()
	modal_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_title_lbl.add_theme_font_override("font", font_bold)
	modal_title_lbl.add_theme_font_size_override("font_size", 32)
	modal_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(modal_title_lbl)

	modal_badge_lbl = Label.new()
	modal_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_badge_lbl.add_theme_font_override("font", font_bold)
	modal_badge_lbl.add_theme_font_size_override("font_size", 18)
	modal_badge_lbl.add_theme_color_override("font_color", BlConst.COL_GOLD)
	vb.add_child(modal_badge_lbl)

	modal_score_lbl = Label.new()
	modal_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_score_lbl.add_theme_font_override("font", font_bold)
	modal_score_lbl.add_theme_font_size_override("font_size", 26)
	modal_score_lbl.add_theme_color_override("font_color", BlConst.COL_ACC)
	vb.add_child(modal_score_lbl)

	modal_sub_lbl = Label.new()
	modal_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_sub_lbl.add_theme_font_override("font", font_reg)
	modal_sub_lbl.add_theme_font_size_override("font_size", 15)
	modal_sub_lbl.add_theme_color_override("font_color", BlConst.COL_DIM)
	vb.add_child(modal_sub_lbl)

	modal_chips_box = HFlowContainer.new()
	modal_chips_box.alignment = FlowContainer.ALIGNMENT_CENTER
	modal_chips_box.add_theme_constant_override("h_separation", 8)
	modal_chips_box.add_theme_constant_override("v_separation", 8)
	vb.add_child(modal_chips_box)

	modal_sound_btn = Button.new()
	modal_sound_btn.custom_minimum_size = Vector2(44, 42)
	modal_sound_btn.add_theme_font_override("font", font_bold)
	modal_sound_btn.add_theme_font_size_override("font_size", 14)
	modal_sound_btn.pressed.connect(func(): toggle_sound_requested.emit())
	modal_chips_box.add_child(modal_sound_btn)

	modal_bgm_btn = Button.new()
	modal_bgm_btn.custom_minimum_size = Vector2(44, 42)
	modal_bgm_btn.add_theme_font_override("font", font_bold)
	modal_bgm_btn.add_theme_font_size_override("font_size", 14)
	modal_bgm_btn.pressed.connect(func(): toggle_bgm_requested.emit())
	modal_chips_box.add_child(modal_bgm_btn)

	modal_perf_btn = Button.new()
	modal_perf_btn.custom_minimum_size = Vector2(44, 42)
	modal_perf_btn.add_theme_font_override("font", font_bold)
	modal_perf_btn.add_theme_font_size_override("font_size", 14)
	modal_perf_btn.pressed.connect(func(): toggle_perf_requested.emit())
	modal_chips_box.add_child(modal_perf_btn)

	var lang_key_map := {"zh-Hant": "lang.zhHant", "zh-Hans": "lang.zhHans", "en": "lang.en", "ja": "lang.ja"}
	for code in BlI18n.SUPPORTED_LANGS:
		var lb := Button.new()
		lb.custom_minimum_size = Vector2(52, 36)
		lb.add_theme_font_override("font", font_bold)
		lb.add_theme_font_size_override("font_size", 13)
		lb.set_meta("lang_key", lang_key_map[code])
		var cap_c: String = code
		lb.pressed.connect(func(): lang_selected.emit(cap_c))
		modal_chips_box.add_child(lb)
		modal_lang_btns[code] = lb

	modal_actions_box = VBoxContainer.new()
	modal_actions_box.add_theme_constant_override("separation", 10)
	vb.add_child(modal_actions_box)

	confirm_box = PanelContainer.new()
	confirm_box.visible = false
	confirm_box.add_theme_stylebox_override("panel", _style_box(Color(0.22, 0.08, 0.12, 0.95), Color(1.0, 0.45, 0.45, 0.8), 2, 12, 14, 12))
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 10)
	confirm_msg_lbl = Label.new()
	confirm_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_msg_lbl.add_theme_font_override("font", font_bold)
	confirm_msg_lbl.add_theme_font_size_override("font_size", 16)
	cvb.add_child(confirm_msg_lbl)
	var chb := HBoxContainer.new()
	chb.alignment = BoxContainer.ALIGNMENT_CENTER
	chb.add_theme_constant_override("separation", 14)
	confirm_no_btn = Button.new()
	confirm_no_btn.custom_minimum_size = Vector2(120, 44)
	confirm_no_btn.add_theme_font_override("font", font_bold)
	confirm_no_btn.pressed.connect(func(): hide_confirm_bar())
	chb.add_child(confirm_no_btn)
	confirm_yes_btn = Button.new()
	confirm_yes_btn.custom_minimum_size = Vector2(120, 44)
	confirm_yes_btn.add_theme_font_override("font", font_bold)
	_style_btn(confirm_yes_btn, Color(0.60, 0.14, 0.16, 0.95), Color(1.0, 0.55, 0.55), Color.WHITE, 10, 2)
	confirm_yes_btn.pressed.connect(func():
		var kind: String = pending_destructive
		hide_confirm_bar()
		if kind == "restart":
			restart_requested.emit()
		elif kind == "title":
			return_title_requested.emit()
	)
	chb.add_child(confirm_yes_btn)
	cvb.add_child(chb)
	confirm_box.add_child(cvb)
	vb.add_child(confirm_box)


func _build_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5; toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 0.0; toast_panel.anchor_bottom = 0.0
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.offset_top = 74
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _style_box(Color(0.28, 0.21, 0.07, 0.96), BlConst.COL_GOLD, 2, 14, 16, 8))
	ui_root.add_child(toast_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	toast_panel.add_child(hb)

	toast_lbl = Label.new()
	toast_lbl.add_theme_font_override("font", font_bold)
	toast_lbl.add_theme_font_size_override("font_size", 15)
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	hb.add_child(toast_lbl)

	toast_close_btn = Button.new()
	toast_close_btn.custom_minimum_size = Vector2(68, 36)
	toast_close_btn.add_theme_font_override("font", font_bold)
	toast_close_btn.add_theme_font_size_override("font_size", 14)
	toast_close_btn.pressed.connect(func(): toast_dismiss_requested.emit())
	hb.add_child(toast_close_btn)


# ── Layout & Sync ──

func update_viewport_layout(vw: float, vh: float) -> void:
	is_portrait = (vw / maxf(1.0, vh)) < 0.95
	var p_scale: float = clampf(vw / 1080.0, 1.0, 1.65) if is_portrait else 1.0
	var card_w: float = clampf(vw - 36.0, 320.0, 560.0 * p_scale)
	title_card.custom_minimum_size.x = card_w
	custom_card.custom_minimum_size.x = clampf(vw - 36.0, 340.0, 740.0 * p_scale)
	modal_card.custom_minimum_size.x = clampf(vw - 48.0, 320.0, 480.0 * p_scale)
	hud_hint_rtl.custom_minimum_size.x = clampf(vw - 64.0, 300.0, 680.0 * p_scale)

	# Scale HUD controls proportionally in expanded portrait viewport so buttons/text stay crisp
	var btn_h: float = round(48.0 * p_scale)
	var act_w: float = round(140.0 * p_scale)
	btn_place.custom_minimum_size = Vector2(act_w, btn_h)
	btn_cancel.custom_minimum_size = Vector2(act_w, btn_h)
	hud_perf_btn.custom_minimum_size = Vector2(round(48.0 * p_scale), btn_h)
	hud_sound_btn.custom_minimum_size = Vector2(round(48.0 * p_scale), btn_h)
	hud_pause_btn.custom_minimum_size = Vector2(round(56.0 * p_scale), btn_h)
	hud_quit_btn.custom_minimum_size = Vector2(round(56.0 * p_scale), btn_h)
	hud_score_lbl.add_theme_font_size_override("font_size", int(round(28.0 * p_scale)))
	hud_diff_lbl.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	hud_score_caption.add_theme_font_size_override("font_size", int(round(15.0 * p_scale)))
	hud_best_lbl.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	hud_turn_lbl.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	hud_bomb_lbl.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	hud_perf_btn.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)))
	hud_sound_btn.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)))
	hud_pause_btn.add_theme_font_size_override("font_size", int(round(15.0 * p_scale)))
	hud_quit_btn.add_theme_font_size_override("font_size", int(round(15.0 * p_scale)))
	btn_place.add_theme_font_size_override("font_size", int(round(17.0 * p_scale)))
	btn_cancel.add_theme_font_size_override("font_size", int(round(17.0 * p_scale)))
	hud_hint_rtl.add_theme_font_size_override("normal_font_size", int(round(15.0 * p_scale)))
	hud_hint_rtl.add_theme_font_size_override("bold_font_size", int(round(15.0 * p_scale)))

	if guide_view != null:
		guide_view.set_portrait(is_portrait)


func measure_hud_heights() -> Vector2:
	var top_h: float = 112.0 if is_portrait else 72.0
	var bot_h: float = 110.0 if is_portrait else 76.0
	if hud_root.visible:
		if hud_top_bar.size.y > 20.0:
			top_h = ceil(hud_top_bar.size.y)
		if hud_bot_bar.size.y > 20.0:
			bot_h = ceil(hud_bot_bar.size.y) + 12.0
	return Vector2(top_h, bot_h)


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
			_style_btn(btn, Color(0.14, 0.17, 0.42, 0.98), BlConst.COL_GOLD, Color.WHITE, 12, 2)
		else:
			_style_btn(btn, Color(0.08, 0.09, 0.22, 0.90), Color(0.32, 0.36, 0.58, 0.45), BlConst.COL_FG, 12, 1)
		diff_name_lbls[d].add_theme_color_override("font_color", BlConst.COL_GOLD if sel else Color.WHITE)


func set_focused_diff(d: String) -> void:
	if BlConst.ALL_DIFFICULTIES.has(d):
		focused_diff = d
		_refresh_diff_highlights()


func sync_chips(muted: bool, bgm_on: bool, low_perf: bool) -> void:
	var s_lbl: String = i18n.t("sound.off") if muted else i18n.t("sound.on")
	for sb in [hud_sound_btn, title_sound_btn, modal_sound_btn]:
		sb.text = s_lbl
		if muted:
			_style_btn(sb, Color(0.33, 0.10, 0.10, 0.92), Color(1.0, 0.54, 0.54), Color(1.0, 0.79, 0.79), 15, 2)
		else:
			_style_btn(sb, Color(0.08, 0.25, 0.18, 0.92), Color(0.38, 0.91, 0.63), Color(0.66, 0.96, 0.80), 15, 2)

	var b_lbl: String = i18n.t("bgm.on") if bgm_on else i18n.t("bgm.off")
	for bb in [title_bgm_btn, modal_bgm_btn]:
		bb.text = b_lbl
		if bgm_on:
			_style_btn(bb, Color(0.14, 0.12, 0.34, 0.92), Color(0.66, 0.55, 1.0), Color(0.88, 0.83, 1.0), 15, 2)
		else:
			_style_btn(bb, Color(0.28, 0.11, 0.15, 0.92), Color(0.90, 0.53, 0.61), Color(1.0, 0.79, 0.83), 15, 2)

	var p_lbl: String = i18n.t("perf.low") if low_perf else i18n.t("perf.high")
	for pb in [title_perf_btn, modal_perf_btn, hud_perf_btn]:
		pb.text = p_lbl
		if low_perf:
			_style_btn(pb, Color(0.29, 0.21, 0.07, 0.92), BlConst.COL_GOLD, Color(1.0, 0.91, 0.54), 15, 2)
		else:
			_style_btn(pb, Color(0.11, 0.17, 0.35, 0.92), Color(0.48, 0.69, 1.0), Color(0.78, 0.87, 1.0), 15, 2)


func sync_lang_pills() -> void:
	for tbl in [title_lang_btns, modal_lang_btns]:
		for code in tbl.keys():
			var lb: Button = tbl[code]
			lb.text = i18n.t(str(lb.get_meta("lang_key")))
			var act: bool = (code == i18n.current_lang)
			if act:
				_style_btn(lb, Color(0.26, 0.42, 0.78, 0.95), Color(0.55, 0.75, 1.0), Color.WHITE, 12, 2)
			else:
				_style_btn(lb, Color(0.08, 0.09, 0.22, 0.85), Color(0.32, 0.36, 0.58, 0.45), BlConst.COL_DIM, 12, 1)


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
		btn.custom_minimum_size = Vector2(118, 44)
		btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 14)
		var is_foc: bool = (gi == custom_focus_group)
		if st == "all":
			_style_btn(btn, Color(0.14, 0.34, 0.28, 0.95), BlConst.COL_GOLD if is_foc else BlConst.COL_GREEN, Color.WHITE, 10, 2)
		elif st == "partial":
			_style_btn(btn, Color(0.24, 0.22, 0.44, 0.95), BlConst.COL_GOLD if is_foc else BlConst.COL_BLUE, Color.WHITE, 10, 2)
		else:
			_style_btn(btn, Color(0.10, 0.10, 0.22, 0.85), BlConst.COL_GOLD if is_foc else Color(0.35, 0.38, 0.55), BlConst.COL_DIM, 10, 2 if is_foc else 1)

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
	all_btn.custom_minimum_size = Vector2(0, 40)
	all_btn.add_theme_font_override("font", font_bold)
	all_btn.add_theme_font_size_override("font_size", 14)
	_style_btn(all_btn, Color(0.18, 0.24, 0.48, 0.95), BlConst.COL_BLUE, Color.WHITE, 10, 1)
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
		pill.custom_minimum_size = Vector2(76, 40)
		pill.add_theme_font_override("font", font_bold)
		pill.add_theme_font_size_override("font_size", 14)
		if on:
			_style_btn(pill, Color(0.18, 0.38, 0.62, 0.95), Color(0.55, 0.78, 1.0), Color.WHITE, 10, 2)
		else:
			_style_btn(pill, Color(0.09, 0.09, 0.20, 0.85), Color(0.32, 0.35, 0.50), BlConst.COL_DIM, 10, 1)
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
			_style_btn(b, Color(0.24, 0.36, 0.68, 0.95), BlConst.COL_GOLD, Color.WHITE, 10, 2)
		else:
			_style_btn(b, Color(0.09, 0.10, 0.22, 0.88), Color(0.35, 0.38, 0.58), BlConst.COL_DIM, 10, 1)

	for ivb in custom_interval_btns:
		var inv: int = int(ivb.get_meta("val"))
		ivb.text = i18n.t("opt.off") if inv == 0 else str(inv)
		if inv == custom_cfg.bomb_piece_interval:
			_style_btn(ivb, Color(0.24, 0.36, 0.68, 0.95), BlConst.COL_GOLD, Color.WHITE, 10, 2)
		else:
			_style_btn(ivb, Color(0.09, 0.10, 0.22, 0.88), Color(0.35, 0.38, 0.58), BlConst.COL_DIM, 10, 1)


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
				ob_chips[i].add_theme_stylebox_override("panel", _style_box(Color(0.24, 0.30, 0.62, 0.95), BlConst.COL_GOLD, 2, 14, 12, 4))
				ob_labels[i].add_theme_color_override("font_color", BlConst.COL_GOLD)
			elif st_i < step:
				ob_chips[i].add_theme_stylebox_override("panel", _style_box(Color(0.09, 0.28, 0.20, 0.90), BlConst.COL_GREEN, 1, 14, 12, 4))
				ob_labels[i].add_theme_color_override("font_color", BlConst.COL_GREEN)
			else:
				ob_chips[i].add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.09, 0.22, 0.82), Color(0.32, 0.36, 0.55, 0.45), 1, 14, 12, 4))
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
		chain_panel.add_theme_stylebox_override("panel", _style_box(
			Color(0.05, 0.03, 0.12, 0.88),
			Color(0.83, 0.46, 1.0, 0.92) if is_big else Color(1.0, 0.77, 0.36, 0.85),
			2, 14, 24, 10
		))

	vignette_rect.alpha_val = float(fx["flash_alpha"])
	vignette_rect.queue_redraw()


func _set_modal_buttons(defs: Array) -> void:
	for child in modal_actions_box.get_children():
		child.queue_free()
	modal_action_btns = []
	modal_action_fns = []
	modal_focus_idx = 0
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var btn := Button.new()
		btn.text = str(d["label"])
		btn.custom_minimum_size = Vector2(0, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 18)
		var kind: String = str(d.get("kind", ""))
		if kind == "primary":
			_style_btn(btn, Color(0.85, 0.34, 0.16, 1.0), Color(1.0, 0.62, 0.35), Color.WHITE, 12, 2)
		elif kind == "danger":
			_style_btn(btn, Color(0.32, 0.12, 0.16, 0.92), Color(0.88, 0.40, 0.44), Color(1.0, 0.84, 0.84), 12, 2)
		else:
			_style_btn(btn, Color(0.12, 0.14, 0.32, 0.95), Color(0.45, 0.52, 0.82), Color.WHITE, 12, 2)
		var fn: Callable = d["fn"]
		btn.pressed.connect(fn)
		modal_actions_box.add_child(btn)
		modal_action_btns.append(btn)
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
