class_name BlGuideView
extends PanelContainer
## 9-section illustrated How-to-Play overlay with custom Control._draw() vector/mini-grid diagrams.

signal closed

var i18n: BlI18n = null
var font_reg: Font = null
var font_bold: Font = null

var card_style: StyleBoxFlat = null
var root_vbox: VBoxContainer = null
var header_hbox: HBoxContainer = null
var title_label: Label = null
var close_top_btn: Button = null
var close_bot_btn: Button = null
var scroll: ScrollContainer = null
var sections_vbox: VBoxContainer = null
var section_panels: Array[PanelContainer] = []
var section_styles: Array[StyleBoxFlat] = []
var section_rows: Array[BoxContainer] = []
var section_txt_boxes: Array[VBoxContainer] = []
var section_titles: Array[Label] = []
var section_bodies: Array[Label] = []
var diagram_widgets: Array[Control] = []
var is_portrait_layout: bool = false
var ui_scale: float = 1.0


class GuideDiagram extends Control:
	const BASE_W := 280.0
	const BASE_H := 128.0
	var sec_idx: int = 1
	var i18n_ref: BlI18n = null
	var font_b: Font = null
	var diag_scale: float = 1.0

	func _init(p_idx: int, p_i18n: BlI18n, p_font: Font) -> void:
		sec_idx = p_idx
		i18n_ref = p_i18n
		font_b = p_font
		custom_minimum_size = Vector2(BASE_W, BASE_H)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_diag_scale(sc: float) -> void:
		diag_scale = maxf(1.0, sc)
		custom_minimum_size = Vector2(round(BASE_W * diag_scale), round(BASE_H * diag_scale))
		queue_redraw()

	func _draw_mini_grid(origin: Vector2, rows: int, cols: int, cell_sz: float, gap: float, cells: Dictionary) -> Vector2:
		var total_w: float = float(cols) * cell_sz + float(cols - 1) * gap + 8.0
		var total_h: float = float(rows) * cell_sz + float(rows - 1) * gap + 8.0
		draw_rect(Rect2(origin, Vector2(total_w, total_h)), Color(0.055, 0.06, 0.145, 0.95), true)
		draw_rect(Rect2(origin, Vector2(total_w, total_h)), Color(0.28, 0.30, 0.52, 0.7), false, 1.5)
		for r in range(rows):
			for c in range(cols):
				var p := origin + Vector2(4.0 + float(c) * (cell_sz + gap), 4.0 + float(r) * (cell_sz + gap))
				var kind: String = str(cells.get("%d,%d" % [r, c], ""))
				var col := Color(0.11, 0.12, 0.24, 1.0)
				if kind == "blk":
					col = BlConst.COL_BLUE
				elif kind == "bmb":
					col = BlConst.COL_RED
				elif kind == "gold":
					col = BlConst.COL_GOLD
				elif kind == "gh":
					col = Color(0.18, 0.85, 0.48, 0.72)
				elif kind == "bst":
					col = Color(1.0, 0.62, 0.16, 0.95)
				elif kind == "bst2":
					col = Color(1.0, 0.86, 0.28, 0.95)
				elif kind == "lrg":
					col = BlConst.COL_PURPLE
				elif kind == "pbst":
					col = Color(0.68, 0.34, 0.92, 0.58)
				draw_rect(Rect2(p, Vector2(cell_sz, cell_sz)), col, true)
				if kind == "bmb":
					draw_circle(p + Vector2(cell_sz * 0.5, cell_sz * 0.5), cell_sz * 0.22, Color(0.25, 0.04, 0.04))
		return Vector2(total_w, total_h)

	func _draw_arrow(p0: Vector2, p1: Vector2, col: Color = Color(1.0, 0.84, 0.25)) -> void:
		draw_line(p0, p1, col, 2.5, true)
		var dir: Vector2 = (p1 - p0).normalized()
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([p1, p1 - dir * 7.0 + perp * 4.5, p1 - dir * 7.0 - perp * 4.5]), col)

	func _draw() -> void:
		var sx: float = size.x / BASE_W if size.x > 1.0 else diag_scale
		var sy: float = size.y / BASE_H if size.y > 1.0 else diag_scale
		var sc: float = minf(sx, sy)
		var ox: float = (size.x - BASE_W * sc) * 0.5
		var oy: float = (size.y - BASE_H * sc) * 0.5
		draw_set_transform(Vector2(ox, oy), 0.0, Vector2(sc, sc))

		var w: float = BASE_W
		var h: float = BASE_H
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.05, 0.055, 0.135, 0.85), true)
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.32, 0.35, 0.58, 0.45), false, 1.0)

		if sec_idx == 1:
			# 10x10 mini board with filled golden row
			var m1: Dictionary = {}
			for pt in [[1,2],[1,3],[2,2],[2,6],[2,7],[3,1],[3,6],[6,2],[6,3],[6,4],[7,3],[7,7],[7,8],[8,7]]:
				m1["%d,%d" % [pt[0], pt[1]]] = "blk"
			m1["2,7"] = "bmb"; m1["7,3"] = "bmb"
			for c in range(10):
				m1["4,%d" % c] = "bmb" if c == 5 else "gold"
			var gw: float = 10.0 * 9.0 + 9.0 * 1.5 + 8.0
			_draw_mini_grid(Vector2((w - gw) * 0.5, (h - gw) * 0.5), 10, 10, 9.0, 1.5, m1)
		elif sec_idx == 2:
			# 3 steps: pick -> ghost -> placed
			var m_pick := {"0,0": "blk", "1,0": "bmb", "1,1": "blk"}
			var m_gh := {"0,0": "blk", "2,0": "blk", "1,1": "gh", "2,1": "gh", "2,2": "gh"}
			var m_done := {"0,0": "blk", "2,0": "blk", "1,1": "blk", "2,1": "bmb", "2,2": "blk"}
			var cy: float = h * 0.5
			_draw_mini_grid(Vector2(18.0, cy - 22.0), 2, 2, 16.0, 2.0, m_pick)
			_draw_arrow(Vector2(68.0, cy), Vector2(88.0, cy))
			_draw_mini_grid(Vector2(94.0, cy - 29.0), 3, 3, 14.0, 2.0, m_gh)
			_draw_arrow(Vector2(158.0, cy), Vector2(178.0, cy))
			_draw_mini_grid(Vector2(184.0, cy - 29.0), 3, 3, 14.0, 2.0, m_done)
		elif sec_idx == 3:
			# 5 mini blast grids: Cross, Cross+, 5x5, 7x7, 9x9
			var specs := [
				[1, 5, 6.0, "1"],
				[2, 5, 6.0, "2"],
				[3, 5, 6.0, "3"],
				[4, 7, 4.5, "4"],
				[5, 9, 3.6, "5+"],
			]
			var x_cur: float = 8.0
			for sp in specs:
				var total_v: int = int(sp[0])
				var sz: int = int(sp[1])
				var cpx: float = float(sp[2])
				var mid: int = sz / 2
				var cmap: Dictionary = {}
				for off in BlBlast.blast_offsets(total_v):
					var rr: int = mid + int(off[0])
					var cc: int = mid + int(off[1])
					if rr >= 0 and rr < sz and cc >= 0 and cc < sz:
						cmap["%d,%d" % [rr, cc]] = "bst"
				cmap["%d,%d" % [mid, mid]] = "bmb"
				var box_sz: Vector2 = _draw_mini_grid(Vector2(x_cur, 18.0), sz, sz, cpx, 1.0, cmap)
				if font_b != null:
					draw_string(font_b, Vector2(x_cur + box_sz.x * 0.5 - 8.0, 18.0 + box_sz.y + 18.0), str(sp[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, BlConst.COL_GOLD)
				x_cur += box_sz.x + 8.0
		elif sec_idx == 4:
			# Bombs & 2-wave chain
			var m4 := {
				"1,1": "bst", "3,1": "bst", "2,0": "bst", "2,2": "bst",
				"1,3": "bst2", "3,3": "bst2", "2,4": "bst2",
				"2,1": "bmb", "2,3": "bmb",
			}
			var sz4: Vector2 = _draw_mini_grid(Vector2(20.0, (h - 90.0) * 0.5), 5, 6, 14.0, 2.0, m4)
			if font_b != null:
				draw_string(font_b, Vector2(20.0 + sz4.x + 14.0, h * 0.5 - 8.0), "×1", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BlConst.COL_ACC)
				_draw_arrow(Vector2(20.0 + sz4.x + 42.0, h * 0.5 - 14.0), Vector2(20.0 + sz4.x + 68.0, h * 0.5 - 14.0))
				draw_string(font_b, Vector2(20.0 + sz4.x + 74.0, h * 0.5 - 8.0), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, BlConst.COL_GOLD)
		elif sec_idx == 5:
			# 2x2 red -> big purple bomb -> 7x7 purple blast
			var cy5: float = h * 0.5
			_draw_mini_grid(Vector2(14.0, cy5 - 22.0), 2, 2, 16.0, 2.0, {"0,0": "bmb", "0,1": "bmb", "1,0": "bmb", "1,1": "bmb"})
			_draw_arrow(Vector2(64.0, cy5), Vector2(84.0, cy5), Color(0.84, 0.55, 1.0))
			draw_rect(Rect2(Vector2(90.0, cy5 - 24.0), Vector2(48.0, 48.0)), BlConst.COL_PURPLE, true)
			draw_rect(Rect2(Vector2(90.0, cy5 - 24.0), Vector2(48.0, 48.0)), Color(0.88, 0.65, 1.0), false, 2.5)
			if font_b != null:
				draw_string(font_b, Vector2(100.0, cy5 + 6.0), "2×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
			_draw_arrow(Vector2(144.0, cy5), Vector2(164.0, cy5), Color(0.84, 0.55, 1.0))
			var m5: Dictionary = {}
			for r in range(7):
				for c in range(7):
					m5["%d,%d" % [r, c]] = "pbst"
			m5["3,3"] = "lrg"; m5["3,4"] = "lrg"; m5["4,3"] = "lrg"; m5["4,4"] = "lrg"
			_draw_mini_grid(Vector2(170.0, cy5 - 32.0), 7, 7, 7.5, 1.0, m5)
		elif sec_idx == 6:
			# Counter ring "8" -> all-bomb piece
			var cy6: float = h * 0.5
			var rc := Vector2(68.0, cy6)
			draw_circle(rc, 28.0, Color(0.08, 0.09, 0.22))
			draw_arc(rc, 28.0, 0.0, TAU, 32, Color(0.32, 0.36, 0.56), 5.0, true)
			draw_arc(rc, 28.0, -PI * 0.5, PI * 1.2, 28, BlConst.COL_GOLD, 5.0, true)
			if font_b != null:
				draw_string(font_b, Vector2(rc.x - 6.0, rc.y + 7.0), "8", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, BlConst.COL_GOLD)
			_draw_arrow(Vector2(110.0, cy6), Vector2(142.0, cy6))
			_draw_mini_grid(Vector2(154.0, cy6 - 30.0), 3, 2, 16.0, 2.0, {"0,0": "bmb", "1,0": "bmb", "2,0": "bmb", "2,1": "bmb"})
		elif sec_idx == 7:
			# Scoring formula card
			draw_rect(Rect2(Vector2(18.0, 22.0), Vector2(w - 36.0, h - 44.0)), Color(0.09, 0.10, 0.24), true)
			draw_rect(Rect2(Vector2(18.0, 22.0), Vector2(w - 36.0, h - 44.0)), BlConst.COL_GOLD, false, 1.8)
			if font_b != null:
				draw_string(font_b, Vector2(44.0, 62.0), "1 × (1 + W) + L", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, BlConst.COL_GOLD)
				draw_string(font_b, Vector2(48.0, 92.0), "5 × (1 + 1) + 5 = 15", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, BlConst.COL_FG)
		elif sec_idx == 8:
			# Difficulty comparison bars
			var rows8 := [
				[i18n_ref.t("diff.casual") if i18n_ref != null else "", "1–2 · 24→29", BlConst.COL_GREEN, 0.55],
				[i18n_ref.t("diff.normal") if i18n_ref != null else "", "0–1 · 38", BlConst.COL_BLUE, 0.78],
				[i18n_ref.t("diff.expert") if i18n_ref != null else "", "0–1 · 41", BlConst.COL_ACC, 1.0],
			]
			for i in range(3):
				var y0: float = 16.0 + float(i) * 34.0
				var bar_col: Color = rows8[i][2]
				var frac: float = float(rows8[i][3])
				draw_rect(Rect2(Vector2(16.0, y0), Vector2(w - 32.0, 26.0)), Color(0.09, 0.10, 0.23), true)
				draw_rect(Rect2(Vector2(16.0, y0), Vector2((w - 32.0) * frac * 0.45, 26.0)), Color(bar_col.r, bar_col.g, bar_col.b, 0.35), true)
				draw_rect(Rect2(Vector2(16.0, y0), Vector2(4.0, 26.0)), bar_col, true)
				if font_b != null:
					draw_string(font_b, Vector2(28.0, y0 + 18.0), str(rows8[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, BlConst.COL_FG)
					draw_string(font_b, Vector2(w - 118.0, y0 + 18.0), str(rows8[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, BlConst.COL_GOLD)
		elif sec_idx == 9:
			# Vector icons for Keyboard / Touch / Gamepad + keycaps (no emoji font)
			var y_rows := [22.0, 56.0, 90.0]
			# Row 1: Keyboard icon + keycaps
			draw_rect(Rect2(Vector2(16.0, y_rows[0]), Vector2(26.0, 18.0)), Color(0.62, 0.76, 1.0), false, 2.0)
			for kx in [20.0, 25.0, 30.0, 35.0]:
				draw_rect(Rect2(Vector2(kx, y_rows[0] + 5.0), Vector2(3.0, 3.0)), Color(0.62, 0.76, 1.0), true)
			draw_rect(Rect2(Vector2(21.0, y_rows[0] + 11.0), Vector2(16.0, 3.0)), Color(0.62, 0.76, 1.0), true)
			# Row 2: Touch pointer icon
			draw_circle(Vector2(29.0, y_rows[1] + 9.0), 8.0, Color(0.48, 0.90, 0.67))
			draw_circle(Vector2(29.0, y_rows[1] + 9.0), 4.0, Color(0.08, 0.14, 0.22))
			# Row 3: Gamepad icon
			draw_rect(Rect2(Vector2(16.0, y_rows[2] + 2.0), Vector2(26.0, 15.0)), BlConst.COL_GOLD, false, 2.0)
			draw_line(Vector2(21.0, y_rows[2] + 9.5), Vector2(27.0, y_rows[2] + 9.5), BlConst.COL_GOLD, 2.0)
			draw_line(Vector2(24.0, y_rows[2] + 6.5), Vector2(24.0, y_rows[2] + 12.5), BlConst.COL_GOLD, 2.0)
			draw_circle(Vector2(36.0, y_rows[2] + 8.0), 2.0, BlConst.COL_GOLD)
			draw_circle(Vector2(38.0, y_rows[2] + 12.0), 2.0, BlConst.COL_GOLD)
			if font_b != null:
				var caps := [
					["←→", "WASD", "ENTER", "P", "M", "B"],
					["1 → 2 → 3"],
					["D-PAD", "A", "B", "START", "Y"],
				]
				for ri in range(3):
					var cx: float = 52.0
					for cap in caps[ri]:
						var tw: float = maxf(24.0, float(cap.length()) * 9.0 + 12.0)
						draw_rect(Rect2(Vector2(cx, y_rows[ri] - 1.0), Vector2(tw, 21.0)), Color(0.14, 0.16, 0.34), true)
						draw_rect(Rect2(Vector2(cx, y_rows[ri] - 1.0), Vector2(tw, 21.0)), Color(0.45, 0.50, 0.78), false, 1.2)
						draw_string(font_b, Vector2(cx + 6.0, y_rows[ri] + 14.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, BlConst.COL_FG)
						cx += tw + 5.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _s(v: float) -> int:
	return maxi(1, int(round(v * ui_scale)))


func setup(p_i18n: BlI18n, p_font_reg: Font, p_font_bold: Font) -> void:
	i18n = p_i18n
	font_reg = p_font_reg
	font_bold = p_font_bold

	card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.065, 0.070, 0.18, 0.97)
	card_style.border_color = Color(0.45, 0.52, 0.82, 0.55)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(18)
	card_style.content_margin_left = 24
	card_style.content_margin_right = 24
	card_style.content_margin_top = 18
	card_style.content_margin_bottom = 18
	add_theme_stylebox_override("panel", card_style)

	root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	add_child(root_vbox)

	header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header_hbox)

	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_override("font", font_bold)
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", BlConst.COL_GOLD)
	header_hbox.add_child(title_label)

	close_top_btn = Button.new()
	close_top_btn.text = "×"
	close_top_btn.custom_minimum_size = Vector2(48, 48)
	close_top_btn.add_theme_font_override("font", font_bold)
	close_top_btn.add_theme_font_size_override("font_size", 24)
	close_top_btn.pressed.connect(func(): closed.emit())
	header_hbox.add_child(close_top_btn)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(scroll)

	sections_vbox = VBoxContainer.new()
	sections_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections_vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(sections_vbox)

	section_panels = []
	section_styles = []
	section_rows = []
	section_txt_boxes = []
	section_titles = []
	section_bodies = []
	diagram_widgets = []

	for idx in range(1, 10):
		var sec_panel := PanelContainer.new()
		sec_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sp_style := StyleBoxFlat.new()
		sp_style.bg_color = Color(0.09, 0.095, 0.24, 0.90)
		sp_style.border_color = Color(0.35, 0.40, 0.65, 0.35)
		sp_style.set_border_width_all(1)
		sp_style.set_corner_radius_all(12)
		sp_style.content_margin_left = 14
		sp_style.content_margin_right = 14
		sp_style.content_margin_top = 12
		sp_style.content_margin_bottom = 12
		sec_panel.add_theme_stylebox_override("panel", sp_style)
		sections_vbox.add_child(sec_panel)
		section_panels.append(sec_panel)
		section_styles.append(sp_style)

		var row := BoxContainer.new()
		row.vertical = false
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 16)
		sec_panel.add_child(row)
		section_rows.append(row)

		var diag := GuideDiagram.new(idx, i18n, font_bold)
		row.add_child(diag)
		diagram_widgets.append(diag)

		var txt_box := VBoxContainer.new()
		txt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_box.add_theme_constant_override("separation", 6)
		row.add_child(txt_box)
		section_txt_boxes.append(txt_box)

		var st := Label.new()
		st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st.add_theme_font_override("font", font_bold)
		st.add_theme_font_size_override("font_size", 20)
		st.add_theme_color_override("font_color", Color(0.62, 0.78, 1.0))
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt_box.add_child(st)
		section_titles.append(st)

		var sb := Label.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_override("font", font_reg)
		sb.add_theme_font_size_override("font_size", 17)
		sb.add_theme_color_override("font_color", BlConst.COL_FG)
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt_box.add_child(sb)
		section_bodies.append(sb)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_child(footer)

	close_bot_btn = Button.new()
	close_bot_btn.custom_minimum_size = Vector2(200, 48)
	close_bot_btn.add_theme_font_override("font", font_bold)
	close_bot_btn.add_theme_font_size_override("font_size", 18)
	close_bot_btn.pressed.connect(func(): closed.emit())
	footer.add_child(close_bot_btn)

	apply_lang()
	set_layout(false, 1.0)


func set_portrait(p_portrait: bool) -> void:
	set_layout(p_portrait, ui_scale)


func set_layout(p_portrait: bool, p_scale: float) -> void:
	is_portrait_layout = p_portrait
	ui_scale = maxf(1.0, p_scale)

	if card_style != null:
		card_style.set_border_width_all(_s(2.0))
		card_style.set_corner_radius_all(_s(18.0))
		var pad_h: int = _s(16.0 if p_portrait else 24.0)
		var pad_v: int = _s(16.0 if p_portrait else 18.0)
		card_style.content_margin_left = pad_h
		card_style.content_margin_right = pad_h
		card_style.content_margin_top = pad_v
		card_style.content_margin_bottom = pad_v

	if root_vbox != null:
		root_vbox.add_theme_constant_override("separation", _s(12.0))
	if header_hbox != null:
		header_hbox.add_theme_constant_override("separation", _s(12.0))
	if sections_vbox != null:
		sections_vbox.add_theme_constant_override("separation", _s(12.0))

	if title_label != null:
		title_label.add_theme_font_size_override("font_size", _s(30.0))
	if close_top_btn != null:
		close_top_btn.custom_minimum_size = Vector2(_s(48.0), _s(48.0))
		close_top_btn.add_theme_font_size_override("font_size", _s(24.0))
	if close_bot_btn != null:
		close_bot_btn.custom_minimum_size = Vector2(_s(200.0), _s(48.0))
		close_bot_btn.add_theme_font_size_override("font_size", _s(18.0))

	var diag_sc: float = clampf(ui_scale * 0.88, 1.0, 2.35) if p_portrait else 1.0
	for i in range(section_rows.size()):
		section_rows[i].vertical = p_portrait
		section_rows[i].add_theme_constant_override("separation", _s(14.0 if p_portrait else 16.0))
		section_txt_boxes[i].add_theme_constant_override("separation", _s(6.0))
		section_titles[i].add_theme_font_size_override("font_size", _s(20.0))
		section_bodies[i].add_theme_font_size_override("font_size", _s(17.0))
		var sp_style: StyleBoxFlat = section_styles[i]
		sp_style.set_border_width_all(_s(1.0))
		sp_style.set_corner_radius_all(_s(12.0))
		sp_style.content_margin_left = _s(14.0)
		sp_style.content_margin_right = _s(14.0)
		sp_style.content_margin_top = _s(12.0)
		sp_style.content_margin_bottom = _s(12.0)
		var dg: GuideDiagram = diagram_widgets[i] as GuideDiagram
		if dg != null:
			dg.set_diag_scale(diag_sc)


func apply_lang() -> void:
	if i18n == null:
		return
	title_label.text = i18n.t("guide.title")
	close_bot_btn.text = i18n.t("guide.close")
	for i in range(9):
		section_titles[i].text = i18n.t("guide.s%dt" % (i + 1))
		section_bodies[i].text = i18n.t("guide.s%db" % (i + 1))
		diagram_widgets[i].queue_redraw()


func reset_scroll() -> void:
	if scroll != null:
		scroll.scroll_vertical = 0


func get_section_count() -> int:
	return section_rows.size()


func get_diagram_count() -> int:
	return diagram_widgets.size()
