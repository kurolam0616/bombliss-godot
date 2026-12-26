class_name BlMain
extends Node
## Main application controller for 1010! Bombliss 3D (Godot 4.7 native remake).

var i18n: BlI18n = null
var storage: BlStorage = null
var audio: BlAudio = null
var scene3d: BlScene3D = null
var ui: BlUiMgr = null

var settings: Dictionary = {}
var custom_cfg: BlPieces.CustomConfig = null
var game: BlGame = null
var last_diff: String = BlConst.DIFF_NORMAL
var last_custom: BlPieces.CustomConfig = null
var last_gameover_prev_best: int = 0

var screen: String = "title" # title | custom | guide | game | pause | gameover | quit_confirm
var guide_return_screen: String = "title"
var is_paused: bool = false
var is_new_best: bool = false
var speed_setting: float = 1.0
var startup_seed: int = 0
var has_cli_seed: bool = false
var cli_print_deal: bool = false
var cli_capture_dir: String = ""
var cli_screen: String = ""
var cli_diff: String = ""
var cli_lowperf_override: int = -1 # -1 unset, 0 high, 1 low
var cli_bgm_override: int = -1
var cli_lang_override: String = ""
var cli_userdir: String = ""
var cli_portrait_mode: String = ""
var cli_landscape_mode: String = ""
var manual_perf: bool = false

# Frame-time auto low-perf probe (2s avg > 26ms)
var perf_probe_done: bool = false
var perf_probe_elapsed: float = 0.0
var perf_probe_frames: int = 0
var perf_probe_sum_ms: float = 0.0

# Animation & feel state (non-wall-clock, driven by delta)
var fx: Dictionary = {}

# Pointer / Touch drag state (v1.3)
var active_drag_pointer: int = -1
var drag_pointer_type: String = "mouse" # "touch" | "mouse"
var drag_moved_to_board: bool = false
var drag_on_board: bool = false
var drag_moved: bool = false
var drag_started_on_tray: bool = false
var drag_start_pos: Vector2 = Vector2.ZERO
var picked_at_ms: float = -1000.0
var touch_points: Dictionary = {} # index -> Vector2
var orbit_active: bool = false
var orbit_start: Vector2 = Vector2.ZERO
var orbit_base_yaw: float = 0.0
var orbit_base_pitch: float = 0.0

# Keyboard / Gamepad repeat + Select+Start 0.6s quit hold
var held_keys: Dictionary = {}
var hold_dir: Vector2i = Vector2i.ZERO
var hold_repeat_at_ms: float = 0.0
var joy_axis_prev: Vector2i = Vector2i.ZERO
var joy_select_down: bool = false
var joy_start_down: bool = false
var quit_combo_elapsed: float = 0.0
var quit_combo_triggered: bool = false


func _ready() -> void:
	_parse_cli_args()
	_init_seed()
	print("[seed] %d" % startup_seed)

	i18n = BlI18n.new()
	storage = BlStorage.new(cli_userdir)
	settings = storage.load_settings()
	custom_cfg = storage.load_custom()

	# Resolve language: CLI > saved > OS > zh-Hant
	if not cli_lang_override.is_empty():
		i18n.set_lang(cli_lang_override)
	elif not str(settings.get("lang", "")).is_empty():
		i18n.set_lang(str(settings["lang"]))
	else:
		i18n.set_lang(BlI18n.detect_os_lang())

	audio = BlAudio.new()
	audio.name = "AudioMgr"
	add_child(audio)
	audio.set_muted(bool(settings.get("muted", false)))
	var bgm_init: bool = bool(settings.get("bgm", true))
	if cli_bgm_override == 0:
		bgm_init = false
	elif cli_bgm_override == 1:
		bgm_init = true
	audio.set_bgm_enabled(bgm_init)

	scene3d = BlScene3D.new()
	scene3d.name = "Scene3D"
	add_child(scene3d)

	ui = BlUiMgr.new()
	ui.name = "UiMgr"
	add_child(ui)
	ui.setup(i18n)
	ui.custom_cfg = custom_cfg.duplicate_cfg()
	_connect_ui_signals()

	# Resolve perf mode: CLI > saved > hardware auto-detect
	var initial_low: bool = false
	var auto_hw_low: bool = false
	if cli_lowperf_override == 1:
		initial_low = true
		manual_perf = true
	elif cli_lowperf_override == 0:
		initial_low = false
		manual_perf = true
	elif str(settings.get("perf", "")) != "":
		initial_low = (str(settings["perf"]) == "low")
		manual_perf = true
	elif OS.get_processor_count() <= 2:
		initial_low = true
		auto_hw_low = true
	perf_probe_done = manual_perf or initial_low
	set_low_perf(initial_low, false)
	if auto_hw_low:
		ui.show_toast(i18n.t("toast.lowPerf"))

	_reset_fx_state()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_sync_all_ui()

	if cli_print_deal:
		var deal_diff: String = cli_diff if BlConst.ALL_DIFFICULTIES.has(cli_diff) else BlConst.DIFF_NORMAL
		var g_deal := BlGame.new(deal_diff, null, DetRng.new(startup_seed))
		var p_names: PackedStringArray = []
		for p in g_deal.pieces:
			p_names.append("%s:%s" % [p.name, str(p.bombs)])
		print("[deal] seed=%d diff=%s pieces=%s rngState=%d" % [startup_seed, deal_diff, ",".join(p_names), g_deal.rng.s])
		get_tree().quit(0)
		return

	if not cli_capture_dir.is_empty():
		_run_capture_sequence.call_deferred()
		return

	if cli_screen == "game":
		var d: String = cli_diff if BlConst.ALL_DIFFICULTIES.has(cli_diff) else BlConst.DIFF_NORMAL
		start_new_game(d, null, startup_seed if has_cli_seed else -1)
	elif cli_screen == "custom":
		show_screen("custom")
	elif cli_screen == "guide":
		open_guide()
	else:
		show_screen("title")

	print("[ready] Bombliss-3D %s" % BlConst.VERSION)


func _parse_cli_args() -> void:
	var all_args: Array[String] = []
	for a in OS.get_cmdline_user_args():
		all_args.append(a)
	for a in OS.get_cmdline_args():
		all_args.append(a)

	for arg in all_args:
		if arg.begins_with("--seed="):
			startup_seed = int(arg.substr(7)) & 0xFFFFFFFF
			has_cli_seed = true
		elif arg == "--print-deal":
			cli_print_deal = true
		elif arg.begins_with("--lowperf="):
			var v: String = arg.substr(10).to_lower()
			cli_lowperf_override = 1 if (v == "1" or v == "true") else 0
		elif arg.begins_with("--lang="):
			cli_lang_override = BlI18n.normalize_lang(arg.substr(7))
		elif arg.begins_with("--bgm="):
			var bv: String = arg.substr(6).to_lower()
			cli_bgm_override = 0 if (bv == "0" or bv == "false") else 1
		elif arg.begins_with("--speed="):
			speed_setting = maxf(0.0, float(arg.substr(8)))
		elif arg.begins_with("--userdir="):
			cli_userdir = arg.substr(10)
		elif arg.begins_with("--capture="):
			cli_capture_dir = arg.substr(10)
		elif arg.begins_with("--screen="):
			cli_screen = arg.substr(9).to_lower()
		elif arg.begins_with("--difficulty="):
			cli_diff = arg.substr(13).to_lower()
		elif arg.begins_with("--portrait="):
			cli_portrait_mode = arg.substr(11).to_lower()
		elif arg.begins_with("--landscape="):
			cli_landscape_mode = arg.substr(12).to_lower()


func _init_seed() -> void:
	if has_cli_seed:
		return
	var r := RandomNumberGenerator.new()
	r.randomize()
	var t_usec: int = Time.get_ticks_usec()
	var unix_t: int = int(Time.get_unix_time_from_system() * 1000.0)
	var pid: int = OS.get_process_id()
	var mixed: int = (r.randi() ^ t_usec ^ (unix_t * 2654435761) ^ (pid * 2246822519)) & 0xFFFFFFFF
	if mixed == 0:
		mixed = 1
	startup_seed = mixed


func _next_run_seed() -> int:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return (r.randi() ^ Time.get_ticks_usec() ^ (startup_seed * 1664525)) & 0xFFFFFFFF


func _connect_ui_signals() -> void:
	ui.start_game_requested.connect(func(d: String):
		audio.play_sfx("confirm")
		start_new_game(d, null, -1)
	)
	ui.open_custom_requested.connect(func():
		audio.play_sfx("confirm")
		show_screen("custom")
	)
	ui.open_guide_requested.connect(func():
		audio.play_sfx("confirm")
		open_guide()
	)
	ui.close_guide_requested.connect(func():
		audio.play_sfx("cancel")
		close_guide()
	)
	ui.lang_selected.connect(func(code: String):
		set_lang(code)
		audio.play_sfx("menu_move")
	)
	ui.toggle_sound_requested.connect(func():
		toggle_mute()
	)
	ui.toggle_bgm_requested.connect(func():
		toggle_bgm()
	)
	ui.toggle_perf_requested.connect(func():
		audio.play_sfx("confirm")
		set_low_perf(not scene3d.is_low_perf, true)
	)
	ui.pause_requested.connect(func():
		open_pause_modal()
	)
	ui.resume_requested.connect(func():
		close_pause_modal()
	)
	ui.restart_requested.connect(func():
		start_new_game(last_diff, last_custom, -1)
	)
	ui.return_title_requested.connect(func():
		game = null
		is_paused = false
		audio.set_bgm_ducked(false)
		show_screen("title")
	)
	ui.play_again_requested.connect(func():
		start_new_game(last_diff, last_custom, -1)
	)
	ui.quit_game_requested.connect(func():
		open_quit_confirm_modal()
	)
	ui.place_or_skip_pressed.connect(func():
		if game == null:
			return
		if game.state == BlConst.STATE_EXPLODING:
			if float(fx["wave_timer"]) >= BlConst.WAVE_MIN_DWELL_MS or _get_speed_scale() == 0.0:
				advance_wave_with_fx()
			else:
				fx["buffered_at"] = float(fx["time_ms"])
		elif game.state == BlConst.STATE_DRAGGING:
			commit_placement_ui()
	)
	ui.cancel_or_pause_pressed.connect(func():
		if game == null:
			return
		if game.state == BlConst.STATE_DRAGGING:
			cancel_drag_ui()
		else:
			open_pause_modal()
	)
	ui.custom_start_requested.connect(func(cfg: BlPieces.CustomConfig):
		audio.play_sfx("confirm")
		custom_cfg = cfg.duplicate_cfg()
		storage.save_custom(custom_cfg)
		start_new_game(BlConst.DIFF_CUSTOM, custom_cfg, -1)
	)
	ui.custom_back_requested.connect(func():
		audio.play_sfx("cancel")
		show_screen("title")
	)
	ui.custom_changed.connect(func(cfg: BlPieces.CustomConfig):
		custom_cfg = cfg.duplicate_cfg()
		audio.play_sfx("menu_move")
	)
	ui.toast_dismiss_requested.connect(func():
		audio.play_sfx("confirm")
		set_low_perf(false, true)
	)
	ui.hud_layout_changed.connect(_refit_camera_for_hud)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_android_back()


func _handle_android_back() -> void:
	if screen == "guide":
		close_guide()
	elif screen == "custom":
		show_screen("title")
	elif screen == "pause" or screen == "quit_confirm":
		close_pause_modal()
	elif screen == "game":
		open_quit_confirm_modal()
	elif screen == "gameover":
		game = null
		show_screen("title")
	elif screen == "title":
		get_tree().quit()


func _on_viewport_resized() -> void:
	var vp: Viewport = get_viewport()
	if vp == null or scene3d == null or ui == null:
		return
	var sz: Vector2 = vp.get_visible_rect().size
	if sz.x < 10.0 or sz.y < 10.0:
		sz = Vector2(1920.0, 1080.0)
	ui.update_viewport_layout(sz.x, sz.y)
	var hh: Vector2 = ui.measure_hud_heights()
	scene3d.resize(sz.x, sz.y, hh.x, hh.y, float(ui.safe_margins["left"]), float(ui.safe_margins["right"]))


func _refit_camera_for_hud() -> void:
	if scene3d == null or ui == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var sz: Vector2 = vp.get_visible_rect().size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var hh: Vector2 = ui.measure_hud_heights()
	scene3d.resize(sz.x, sz.y, hh.x, hh.y, float(ui.safe_margins["left"]), float(ui.safe_margins["right"]))


func _reset_fx_state() -> void:
	fx = {
		"time_ms": 0.0,
		"wave_timer": 0.0,
		"chain_big": "",
		"chain_sub": "",
		"chain_style": "",
		"chain_hold_until": 0.0,
		"pops": [],
		"merges": [],
		"clears": [],
		"flash_alpha": 0.0,
		"shake_until": 0.0,
		"shake_dur": 240.0,
		"shake_amp": 0.0,
		"score_shown": game.score if game != null else 0,
		"reject_pulse_until": 0.0,
		"buffered_at": -1e9,
		"onboarding": false,
		"bomb_warned": false,
	}
	if scene3d != null:
		scene3d.clear_fx()


func _get_speed_scale() -> float:
	if speed_setting <= 0.0:
		return 0.0
	if speed_setting <= 10.0:
		return speed_setting
	return speed_setting / float(BlConst.WAVE_MS_CURVE[0])


func _effective_wave_ms(w: int) -> float:
	var sc: float = _get_speed_scale()
	if sc <= 0.0:
		return 0.0
	return maxf(16.0, BlConst.wave_ms(w) * sc)


func _sync_all_ui() -> void:
	ui.sync_chips(audio.muted, audio.bgm_enabled, scene3d.is_low_perf)
	ui.sync_lang_pills()
	ui.sync_title(settings)
	if game != null:
		fx["onboarding"] = _should_onboard()
		ui.sync_hud(game, fx, settings, is_new_best)


func _should_onboard() -> bool:
	if game == null:
		return false
	return game.turn_count < 2 and BlStorage.best_score(settings, game.difficulty) == 0 and game.state != BlConst.STATE_GAME_OVER


# ── Public State / Settings Controls ──

func show_screen(name: String) -> void:
	screen = name
	ui.show_screen(name, guide_return_screen == "pause")
	_sync_all_ui()
	_on_viewport_resized()


func open_guide() -> void:
	if screen != "guide":
		guide_return_screen = screen
	show_screen("guide")


func close_guide() -> void:
	var target: String = guide_return_screen if guide_return_screen != "guide" else "title"
	show_screen(target)


func set_lang(code: String) -> String:
	var applied: String = i18n.set_lang(code)
	settings["lang"] = applied
	storage.save_settings(settings)
	ui.apply_lang()
	_sync_all_ui()
	if screen == "pause" and game != null:
		ui.open_pause_modal(game)
	elif screen == "quit_confirm" and game != null:
		ui.open_quit_confirm_modal(game)
	elif screen == "gameover" and game != null:
		ui.open_gameover_modal(game, last_gameover_prev_best, is_new_best)
	return applied


func cycle_lang() -> String:
	var nxt: String = i18n.cycle_lang()
	return set_lang(nxt)


func toggle_mute() -> void:
	var m: bool = not audio.muted
	audio.set_muted(m)
	settings["muted"] = m
	storage.save_settings(settings)
	_sync_all_ui()
	audio.play_sfx("cancel" if m else "confirm")


func toggle_bgm() -> void:
	var en: bool = not audio.bgm_enabled
	set_bgm(en)
	audio.play_sfx("confirm" if en else "cancel")


func set_bgm(enabled: bool) -> Dictionary:
	audio.set_bgm_enabled(enabled)
	settings["bgm"] = enabled
	storage.save_settings(settings)
	_sync_all_ui()
	return audio.get_bgm_status()


func set_low_perf(enabled: bool, is_manual: bool = true) -> void:
	scene3d.set_low_perf(enabled)
	Engine.max_fps = 30 if enabled else 0
	if is_manual:
		manual_perf = true
		settings["perf"] = "low" if enabled else "high"
		storage.save_settings(settings)
		ui.hide_toast()
	_sync_all_ui()


func start_new_game(difficulty: String = BlConst.DIFF_NORMAL, custom_config: BlPieces.CustomConfig = null, seed_val: int = -1) -> Dictionary:
	last_diff = difficulty if BlConst.ALL_DIFFICULTIES.has(difficulty) else BlConst.DIFF_NORMAL
	if last_diff == BlConst.DIFF_CUSTOM:
		last_custom = custom_config.duplicate_cfg() if custom_config != null else custom_cfg.duplicate_cfg()
		storage.save_custom(last_custom)
	else:
		last_custom = null
	var use_seed: int = (seed_val & 0xFFFFFFFF) if seed_val >= 0 else _next_run_seed()
	game = BlGame.new(last_diff, last_custom, DetRng.new(use_seed))
	is_paused = false
	is_new_best = false
	_clear_pointer_drag_state()
	audio.set_bgm_ducked(false)
	audio.start_bgm_if_enabled()
	_reset_fx_state()
	show_screen("game")
	sync_scene_now()
	return game.snapshot()


func open_pause_modal() -> void:
	if game == null or game.state == BlConst.STATE_GAME_OVER:
		return
	is_paused = true
	audio.set_bgm_ducked(true)
	audio.play_sfx("pause")
	ui.open_pause_modal(game)
	show_screen("pause")


func open_quit_confirm_modal() -> void:
	if game == null:
		return
	is_paused = true
	audio.set_bgm_ducked(true)
	audio.play_sfx("pause")
	ui.open_quit_confirm_modal(game)
	show_screen("quit_confirm")


func close_pause_modal() -> void:
	is_paused = false
	audio.set_bgm_ducked(false)
	ui.hide_confirm_bar()
	audio.play_sfx("confirm")
	show_screen("game")


func open_gameover_modal() -> void:
	if game == null or screen == "gameover":
		return
	is_paused = false
	fx["score_shown"] = game.score
	audio.set_bgm_ducked(false)
	var sum: Dictionary = game.get_state_summary()
	var prev_best: int = BlStorage.best_score(settings, game.difficulty)
	last_gameover_prev_best = prev_best
	is_new_best = int(sum["score"]) > prev_best and int(sum["score"]) > 0
	if is_new_best:
		storage.record_best(settings, game.difficulty, int(sum["score"]))
	audio.play_sfx("newbest" if is_new_best else "gameover")
	ui.open_gameover_modal(game, prev_best, is_new_best)
	show_screen("gameover")


# ── Gameplay & FX ──

func _update_chain_banner() -> void:
	if game == null:
		return
	if game.state == BlConst.STATE_EXPLODING:
		var n: int = game.chain.size()
		var bt: String = i18n.localize_blast_type(game.blast_type)
		fx["chain_style"] = ""
		fx["chain_big"] = i18n.t("chain.x", {"n": n}) if n > 1 else bt
		fx["chain_sub"] = i18n.t("chain.wave", {"i": game.current_wave + 1, "n": n, "blast": bt}) if n > 1 else ""
		fx["chain_hold_until"] = float(fx["time_ms"]) + BlConst.CHAIN_LABEL_HOLD_MS
	elif float(fx["time_ms"]) > float(fx["chain_hold_until"]):
		fx["chain_big"] = ""
		fx["chain_sub"] = ""
		fx["chain_style"] = ""


func _trigger_wave_impact(step: BlBlast.ChainStep) -> void:
	if _get_speed_scale() <= 0.0:
		return
	var sr: float = 0.0
	var sc: float = 0.0
	for bp in step.bomb_cells:
		sr += float(bp[0])
		sc += float(bp[1])
	var n: float = maxf(1.0, float(step.bomb_cells.size()))
	scene3d.spawn_shockwave(sr / n, sc / n, step.is_large_wave, float(fx["time_ms"]))
	scene3d.spawn_wave_flames(step.bomb_cells, step.blast_cells, step.is_large_wave, float(fx["time_ms"]), false)
	scene3d.spawn_particles(step.blast_cells, step.is_large_wave)
	if not scene3d.is_low_perf:
		var amp: float = minf(9.0, 3.0 + float(step.blast_cells.size()) * 0.12) * (1.5 if step.is_large_wave else 1.0)
		fx["shake_amp"] = amp
		fx["shake_dur"] = 320.0 if step.is_large_wave else 230.0
		fx["shake_until"] = float(fx["time_ms"]) + float(fx["shake_dur"])
	fx["flash_alpha"] = maxf(float(fx["flash_alpha"]), 0.36 if step.is_large_wave else 0.25)
	if step.is_large_wave:
		audio.play_sfx("largeboom")
	else:
		audio.play_chain_explode(game.current_wave)
	_buzz(28 if step.is_large_wave else 14)


func advance_wave_with_fx() -> void:
	if game == null or game.state != BlConst.STATE_EXPLODING:
		return
	if game.current_wave < game.chain.size() and _get_speed_scale() > 0.0:
		var step: BlBlast.ChainStep = game.chain[game.current_wave]
		for cell in step.blast_cells:
			var r: int = int(cell[0])
			var c: int = int(cell[1])
			if game.grid.get_cell(r, c) != 0:
				fx["clears"].append({"r": r, "c": c, "t0": float(fx["time_ms"])})
	game.advance_wave()
	fx["wave_timer"] = 0.0
	_update_chain_banner()
	if game.state == BlConst.STATE_EXPLODING:
		if _get_speed_scale() > 0.0 and game.current_wave < game.chain.size():
			_trigger_wave_impact(game.chain[game.current_wave])
	else:
		fx["chain_hold_until"] = float(fx["time_ms"]) + (0.0 if _get_speed_scale() <= 0.0 else BlConst.CHAIN_LABEL_HOLD_MS)
		if _get_speed_scale() <= 0.0:
			fx["score_shown"] = game.score
		if game.state == BlConst.STATE_GAME_OVER:
			open_gameover_modal()
	_sync_all_ui()


func compute_touch_lift() -> Dictionary:
	var lay: Dictionary = scene3d.get_layout()
	var board_h: float = float(lay.get("board", [0, 0, 300, 300])[3])
	var cell_px: float = maxf(1.0, board_h / 10.0)
	var lift_px: float = maxf(BlConst.TOUCH_LIFT_MIN_PX, BlConst.TOUCH_LIFT_CELLS * cell_px)
	return {
		"liftCells": BlConst.TOUCH_LIFT_CELLS,
		"liftPx": round(lift_px * 10.0) / 10.0,
		"liftCellsEff": lift_px / cell_px,
	}


func get_drag_info() -> Dictionary:
	var lift: Dictionary = compute_touch_lift()
	var active: bool = game != null and game.state == BlConst.STATE_DRAGGING
	return {
		"active": active,
		"idx": game.drag_idx if active else -1,
		"liftCells": lift["liftCells"],
		"liftPx": lift["liftPx"],
		"floatVisible": scene3d.is_float_visible(),
		"cursor": [game.cursor_r, game.cursor_c] if game != null else [0, 0],
		"valid": active and game.valid_pos,
	}


func _buzz(ms: int) -> void:
	if scene3d != null and scene3d.is_low_perf:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _trigger_reject_feedback() -> void:
	audio.play_sfx("cancel")
	_buzz(4)
	fx["reject_pulse_until"] = float(fx["time_ms"]) + 140.0


func _clear_pointer_drag_state() -> void:
	active_drag_pointer = -1
	drag_moved_to_board = false
	drag_on_board = false
	drag_moved = false
	drag_started_on_tray = false


func cancel_drag_ui() -> void:
	_clear_pointer_drag_state()
	if game != null and game.state == BlConst.STATE_DRAGGING:
		game.cancel_drag()
		audio.play_sfx("cancel")
		_buzz(4)
		_sync_all_ui()
		sync_scene_now()


func commit_placement_ui() -> bool:
	if game == null or game.state != BlConst.STATE_DRAGGING:
		return false
	if game.dragged == null or not game.valid_pos:
		_trigger_reject_feedback()
		_sync_all_ui()
		sync_scene_now()
		return false
	var dragged_piece: BlPieces.Piece = game.dragged
	var dr: int = game.drag_r
	var dc: int = game.drag_c
	var placed: bool = game.place_piece()
	if not placed:
		_trigger_reject_feedback()
		_sync_all_ui()
		sync_scene_now()
		return false
	_clear_pointer_drag_state()
	var has_merge: bool = not game.last_merged.is_empty()
	if _get_speed_scale() > 0.0:
		for blk in dragged_piece.blocks:
			fx["pops"].append({"r": dr + int(blk[0]), "c": dc + int(blk[1]), "t0": float(fx["time_ms"])})
		if has_merge:
			for m in game.last_merged:
				fx["merges"].append({"r": int(m[0]), "c": int(m[1]), "t0": float(fx["time_ms"])})
	_buzz(8)

	if game.state == BlConst.STATE_EXPLODING:
		if _get_speed_scale() <= 0.0:
			while game.state == BlConst.STATE_EXPLODING:
				game.advance_wave()
			scene3d.clear_fx()
			fx["score_shown"] = game.score
			if game.state == BlConst.STATE_GAME_OVER:
				open_gameover_modal()
		else:
			fx["wave_timer"] = 0.0
			if not game.chain.is_empty():
				_trigger_wave_impact(game.chain[0])
			_update_chain_banner()
	else:
		if has_merge and _get_speed_scale() > 0.0:
			fx["chain_big"] = i18n.t("chain.bigBomb")
			fx["chain_sub"] = i18n.t("chain.bigBombSub")
			fx["chain_style"] = "big-bomb"
			fx["chain_hold_until"] = float(fx["time_ms"]) + BlConst.BIG_BOMB_BANNER_MS
			audio.play_sfx("bomb_warn")
		else:
			audio.play_sfx("place")
		if game.state == BlConst.STATE_GAME_OVER:
			open_gameover_modal()
	_sync_all_ui()
	sync_scene_now()
	return true


func sync_scene_now() -> void:
	if scene3d == null:
		return
	var t_sec: float = float(fx["time_ms"]) * 0.001
	if game != null and screen in ["game", "pause", "gameover", "quit_confirm"]:
		scene3d.sync_game(game, fx, t_sec, 0.0)
	else:
		scene3d.sync_title(t_sec)


# ── Input Handling (Touch, Mouse, Keyboard, Gamepad) ──

func _set_ui_mode(mode: String) -> void:
	if ui.ui_mode != mode:
		ui.ui_mode = mode
		_sync_all_ui()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_handle_key_event(event)
	elif event is InputEventJoypadButton:
		_handle_joy_button(event)
	elif event is InputEventJoypadMotion:
		_handle_joy_motion(event)
	elif event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)


func _is_point_over_hud_control(pos: Vector2) -> bool:
	if screen != "game":
		return true
	if ui.hud_top_bar.visible and ui.hud_top_bar.get_global_rect().has_point(pos):
		return true
	if ui.hud_actions_box.visible and ui.hud_actions_box.get_global_rect().has_point(pos):
		return true
	if ui.toast_panel.visible and ui.toast_panel.get_global_rect().has_point(pos):
		return true
	return false


func _pointer_down(pid: int, pos: Vector2, p_type: String) -> void:
	audio.start_bgm_if_enabled()
	if p_type == "touch":
		_set_ui_mode("touch")
	if screen != "game" or game == null or is_paused:
		return
	if _is_point_over_hud_control(pos):
		return

	if game.state == BlConst.STATE_EXPLODING:
		if float(fx["wave_timer"]) >= BlConst.WAVE_MIN_DWELL_MS or _get_speed_scale() <= 0.0:
			advance_wave_with_fx()
		else:
			fx["buffered_at"] = float(fx["time_ms"])
		return

	# 1. Tray hit
	var tray_idx: int = scene3d.hit_test_tray(pos.x, pos.y)
	if tray_idx >= 0 and tray_idx < game.pieces.size():
		if game.state == BlConst.STATE_DRAGGING and tray_idx == game.drag_idx:
			cancel_drag_ui()
			return
		game.selected_piece_idx = tray_idx
		game.select_piece(tray_idx)
		picked_at_ms = float(fx["time_ms"])
		active_drag_pointer = pid
		drag_pointer_type = p_type
		drag_moved_to_board = false
		drag_on_board = false
		drag_moved = false
		drag_started_on_tray = true
		drag_start_pos = pos
		audio.play_sfx("confirm")
		_buzz(6)
		_sync_all_ui()
		sync_scene_now()
		return

	# 2. Board hit
	var is_touch: bool = (p_type == "touch")
	var tol: float = BlConst.TOUCH_BOARD_TOL if is_touch else BlConst.MOUSE_BOARD_TOL
	var cell = scene3d.hit_test_board(pos.x, pos.y, 0.0, tol)
	if cell != null:
		if game.state == BlConst.STATE_DRAGGING:
			if not is_touch and (float(fx["time_ms"]) - picked_at_ms) < 120.0:
				game.set_cursor(cell.x, cell.y)
				_sync_all_ui()
				sync_scene_now()
				return
			game.set_cursor(cell.x, cell.y)
			if game.valid_pos:
				commit_placement_ui()
			else:
				# Occupied/invalid cell: stay DRAGGING, show red ghost + soft reject, allow drag from here
				active_drag_pointer = pid
				drag_pointer_type = p_type
				drag_start_pos = pos
				drag_moved = false
				drag_moved_to_board = true
				drag_on_board = true
				drag_started_on_tray = false
				_trigger_reject_feedback()
				_sync_all_ui()
				sync_scene_now()
		elif game.state == BlConst.STATE_IDLE:
			game.set_cursor(cell.x, cell.y)
			_sync_all_ui()
			sync_scene_now()
		return

	# 3. Off-board press while DRAGGING: stay DRAGGING and allow dragging back onto board
	if game.state == BlConst.STATE_DRAGGING:
		active_drag_pointer = pid
		drag_pointer_type = p_type
		drag_start_pos = pos
		drag_moved = false
		drag_moved_to_board = false
		drag_on_board = false
		drag_started_on_tray = false


func _pointer_move(pid: int, pos: Vector2, p_type: String) -> void:
	if screen != "game" or game == null or is_paused or game.state != BlConst.STATE_DRAGGING:
		return
	if active_drag_pointer == pid:
		if pos.distance_squared_to(drag_start_pos) >= 16.0:
			drag_moved = true
		var is_touch: bool = (drag_pointer_type == "touch")
		var lift: float = float(compute_touch_lift()["liftCellsEff"]) if is_touch else 0.0
		var tol: float = BlConst.TOUCH_BOARD_TOL if is_touch else BlConst.MOUSE_BOARD_TOL
		var cell = scene3d.hit_test_board(pos.x, pos.y, lift, tol)
		if cell != null:
			drag_moved_to_board = true
			drag_on_board = true
			var bb: Vector2i = game.dragged.bbox() if game.dragged != null else Vector2i(1, 1)
			var ar: int = clampi(cell.x - (bb.y - 1) / 2, 0, 9)
			var ac: int = clampi(cell.y - (bb.x - 1) / 2, 0, 9)
			game.set_cursor(ar, ac)
			_sync_all_ui()
			sync_scene_now()
		else:
			drag_on_board = false
	elif p_type == "mouse" and active_drag_pointer == -1:
		var h_cell = scene3d.hit_test_board(pos.x, pos.y, 0.0, BlConst.MOUSE_BOARD_TOL)
		if h_cell != null:
			game.set_cursor(h_cell.x, h_cell.y)
			_sync_all_ui()
			sync_scene_now()


func _pointer_up(pid: int) -> void:
	if active_drag_pointer != pid:
		return
	var was_moved_to_board: bool = drag_moved_to_board
	var was_on_board: bool = drag_on_board
	var was_moved: bool = drag_moved
	var was_from_tray: bool = drag_started_on_tray
	_clear_pointer_drag_state()
	if screen == "game" and game != null and game.state == BlConst.STATE_DRAGGING:
		if was_moved_to_board and was_on_board and game.valid_pos:
			commit_placement_ui()
		else:
			# NEVER cancelDrag on invalid / off-board release: piece stays in hand!
			if was_moved or (not was_from_tray and not was_on_board):
				_trigger_reject_feedback()
			_sync_all_ui()
			sync_scene_now()


func _handle_screen_touch(ev: InputEventScreenTouch) -> void:
	if ev.pressed:
		touch_points[ev.index] = ev.position
		if touch_points.size() == 2:
			_clear_pointer_drag_state()
			var vals: Array = touch_points.values()
			orbit_active = true
			orbit_start = (vals[0] + vals[1]) * 0.5
			orbit_base_yaw = scene3d.orbit_yaw_deg
			orbit_base_pitch = scene3d.orbit_pitch_deg
			return
		_pointer_down(1000 + ev.index, ev.position, "touch")
	else:
		touch_points.erase(ev.index)
		if touch_points.size() < 2:
			orbit_active = false
		_pointer_up(1000 + ev.index)


func _handle_screen_drag(ev: InputEventScreenDrag) -> void:
	touch_points[ev.index] = ev.position
	if orbit_active and touch_points.size() >= 2:
		var vals: Array = touch_points.values()
		var mid: Vector2 = (vals[0] + vals[1]) * 0.5
		var hh: Vector2 = ui.measure_hud_heights()
		scene3d.set_orbit(orbit_base_yaw + (mid.x - orbit_start.x) * 0.08, orbit_base_pitch + (mid.y - orbit_start.y) * 0.06, hh.x, hh.y)
		return
	_pointer_move(1000 + ev.index, ev.position, "touch")


func _handle_mouse_button(ev: InputEventMouseButton) -> void:
	if ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if ev.button_index == MOUSE_BUTTON_RIGHT:
		if ev.pressed:
			orbit_active = true
			orbit_start = ev.position
			orbit_base_yaw = scene3d.orbit_yaw_deg
			orbit_base_pitch = scene3d.orbit_pitch_deg
		else:
			orbit_active = false
		return
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed:
		_pointer_down(0, ev.position, "mouse")
	else:
		_pointer_up(0)


func _handle_mouse_motion(ev: InputEventMouseMotion) -> void:
	if ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if orbit_active:
		var hh: Vector2 = ui.measure_hud_heights()
		scene3d.set_orbit(orbit_base_yaw + (ev.position.x - orbit_start.x) * 0.08, orbit_base_pitch + (ev.position.y - orbit_start.y) * 0.06, hh.x, hh.y)
		return
	_pointer_move(0, ev.position, "mouse")


func _key_dir(kc: int) -> Vector2i:
	match kc:
		KEY_UP, KEY_W: return Vector2i(-1, 0)
		KEY_DOWN, KEY_S: return Vector2i(1, 0)
		KEY_LEFT, KEY_A: return Vector2i(0, -1)
		KEY_RIGHT, KEY_D: return Vector2i(0, 1)
	return Vector2i.ZERO


func _handle_key_event(ev: InputEventKey) -> void:
	var kc: int = ev.keycode if ev.keycode != 0 else ev.physical_keycode
	var d: Vector2i = _key_dir(kc)
	if not ev.pressed:
		held_keys.erase(kc)
		return
	audio.start_bgm_if_enabled()
	_set_ui_mode("key")
	if ev.echo:
		return

	if kc == KEY_R:
		var hh: Vector2 = ui.measure_hud_heights()
		scene3d.reset_orbit(hh.x, hh.y)
		return
	if kc == KEY_M:
		toggle_mute()
		return
	if kc == KEY_B:
		toggle_bgm()
		return
	if kc == KEY_L:
		cycle_lang()
		audio.play_sfx("menu_move")
		return

	if d != Vector2i.ZERO:
		held_keys[kc] = d
		_dispatch_nav(d)
		return

	match kc:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_dispatch_action("confirm")
		KEY_ESCAPE:
			_dispatch_action("back")
		KEY_P:
			_dispatch_action("pause")
		KEY_Q, KEY_TAB:
			_dispatch_action("cycleLeft")
		KEY_E:
			_dispatch_action("cycleRight")


func _handle_joy_button(ev: InputEventJoypadButton) -> void:
	if ev.button_index == JOY_BUTTON_BACK:
		joy_select_down = ev.pressed
		if not ev.pressed:
			quit_combo_elapsed = 0.0
			quit_combo_triggered = false
	elif ev.button_index == JOY_BUTTON_START:
		joy_start_down = ev.pressed
		if not ev.pressed:
			quit_combo_elapsed = 0.0
			quit_combo_triggered = false

	if not ev.pressed:
		return
	audio.start_bgm_if_enabled()
	_set_ui_mode("pad")

	match ev.button_index:
		JOY_BUTTON_A: _dispatch_action("confirm")
		JOY_BUTTON_B: _dispatch_action("back")
		JOY_BUTTON_Y: toggle_mute()
		JOY_BUTTON_START:
			if not joy_select_down:
				_dispatch_action("pause")
		JOY_BUTTON_LEFT_SHOULDER: _dispatch_action("cycleLeft")
		JOY_BUTTON_RIGHT_SHOULDER: _dispatch_action("cycleRight")
		JOY_BUTTON_DPAD_UP: _dispatch_nav(Vector2i(-1, 0))
		JOY_BUTTON_DPAD_DOWN: _dispatch_nav(Vector2i(1, 0))
		JOY_BUTTON_DPAD_LEFT: _dispatch_nav(Vector2i(0, -1))
		JOY_BUTTON_DPAD_RIGHT: _dispatch_nav(Vector2i(0, 1))


func _handle_joy_motion(ev: InputEventJoypadMotion) -> void:
	if ev.axis != JOY_AXIS_LEFT_X and ev.axis != JOY_AXIS_LEFT_Y:
		return
	var nx: int = joy_axis_prev.y
	var ny: int = joy_axis_prev.x
	if ev.axis == JOY_AXIS_LEFT_X:
		nx = (1 if ev.axis_value > 0.35 else (-1 if ev.axis_value < -0.35 else 0))
	elif ev.axis == JOY_AXIS_LEFT_Y:
		ny = (1 if ev.axis_value > 0.35 else (-1 if ev.axis_value < -0.35 else 0))
	var cur := Vector2i(ny, nx)
	if cur != joy_axis_prev:
		joy_axis_prev = cur
		if cur != Vector2i.ZERO:
			_set_ui_mode("pad")
			_dispatch_nav(cur)


func _dispatch_nav(dir: Vector2i) -> void:
	if screen == "title":
		if dir.x != 0:
			var idx: int = BlConst.ALL_DIFFICULTIES.find(ui.focused_diff)
			ui.set_focused_diff(BlConst.ALL_DIFFICULTIES[(idx + dir.x + 4) % 4])
			audio.play_sfx("menu_move")
		return
	if screen in ["pause", "gameover", "quit_confirm"]:
		if dir.x != 0 and ui.pending_destructive.is_empty():
			ui.move_modal_focus(dir.x)
			audio.play_sfx("menu_move")
		return
	if screen != "game" or game == null:
		return
	if game.state == BlConst.STATE_DRAGGING:
		game.move_cursor(dir.x, dir.y)
		hold_dir = dir
		hold_repeat_at_ms = float(fx["time_ms"]) + BlConst.MOVE_REPEAT_MS
		_sync_all_ui()
		sync_scene_now()
	elif game.state == BlConst.STATE_IDLE:
		if dir.y != 0:
			game.cycle_selection(dir.y)
			audio.play_sfx("menu_move")
		elif dir.x != 0:
			game.move_cursor(dir.x, 0)
		_sync_all_ui()
		sync_scene_now()


func _dispatch_action(act: String) -> void:
	if screen == "guide":
		if act == "back":
			audio.play_sfx("cancel")
			close_guide()
		return
	if screen == "title":
		if act == "confirm":
			audio.play_sfx("confirm")
			if ui.focused_diff == BlConst.DIFF_CUSTOM:
				show_screen("custom")
			else:
				start_new_game(ui.focused_diff, null, -1)
		return
	if screen == "custom":
		if act == "back":
			audio.play_sfx("cancel")
			show_screen("title")
		elif act == "confirm":
			audio.play_sfx("confirm")
			storage.save_custom(ui.custom_cfg)
			start_new_game(BlConst.DIFF_CUSTOM, ui.custom_cfg, -1)
		return
	if screen in ["pause", "gameover", "quit_confirm"]:
		if not ui.pending_destructive.is_empty():
			if act == "back":
				ui.hide_confirm_bar()
				audio.play_sfx("cancel")
			return
		if act == "confirm":
			ui.activate_modal_focus()
		elif act == "back" or act == "pause":
			if screen == "pause" or screen == "quit_confirm":
				close_pause_modal()
			else:
				start_new_game(last_diff, last_custom, -1)
		return

	if screen != "game" or game == null:
		return
	if game.state == BlConst.STATE_GAME_OVER:
		open_gameover_modal()
		return
	if act == "pause":
		open_pause_modal()
		return
	if game.state == BlConst.STATE_EXPLODING:
		if act == "confirm":
			if float(fx["wave_timer"]) >= BlConst.WAVE_MIN_DWELL_MS or _get_speed_scale() <= 0.0:
				advance_wave_with_fx()
			else:
				fx["buffered_at"] = float(fx["time_ms"])
		return
	if game.state == BlConst.STATE_DRAGGING:
		if act == "confirm":
			commit_placement_ui()
		elif act == "back":
			cancel_drag_ui()
		return
	# IDLE
	if act == "cycleLeft":
		game.cycle_selection(-1)
		audio.play_sfx("menu_move")
		_sync_all_ui()
		sync_scene_now()
	elif act == "cycleRight":
		game.cycle_selection(1)
		audio.play_sfx("menu_move")
		_sync_all_ui()
		sync_scene_now()
	elif act == "confirm":
		if game.selected_piece_idx >= 0 and game.selected_piece_idx < game.pieces.size():
			game.select_current()
			picked_at_ms = float(fx["time_ms"])
			audio.play_sfx("confirm")
			_buzz(6)
			_sync_all_ui()
			sync_scene_now()
	elif act == "back":
		open_pause_modal()


func _process(delta: float) -> void:
	var dt_ms: float = minf(100.0, delta * 1000.0)
	fx["time_ms"] = float(fx["time_ms"]) + dt_ms

	# Select + Start 0.6s hold to quit game
	if joy_select_down and joy_start_down:
		quit_combo_elapsed += delta
		if quit_combo_elapsed >= 0.6 and not quit_combo_triggered:
			quit_combo_triggered = true
			if screen == "game":
				open_quit_confirm_modal()
			else:
				get_tree().quit()
	else:
		quit_combo_elapsed = 0.0

	# 2-second frame-time probe for auto low-perf
	if not perf_probe_done and not manual_perf:
		var raw_ms: float = delta * 1000.0
		if raw_ms > 0.0 and raw_ms < 500.0:
			perf_probe_frames += 1
			perf_probe_sum_ms += raw_ms
		perf_probe_elapsed += delta
		if perf_probe_elapsed >= 2.0:
			perf_probe_done = true
			if perf_probe_frames >= 12 and (perf_probe_sum_ms / float(perf_probe_frames)) > 26.0:
				set_low_perf(true, false)
				ui.show_toast(i18n.t("toast.lowPerf"))

	# Held cursor repeat while dragging
	if screen == "game" and game != null and game.state == BlConst.STATE_DRAGGING:
		var h_dir: Vector2i = Vector2i.ZERO
		for d in held_keys.values():
			h_dir += d
		if joy_axis_prev != Vector2i.ZERO:
			h_dir = joy_axis_prev
		h_dir = Vector2i(clampi(h_dir.x, -1, 1), clampi(h_dir.y, -1, 1))
		if h_dir != Vector2i.ZERO and h_dir == hold_dir and float(fx["time_ms"]) >= hold_repeat_at_ms:
			game.move_cursor(h_dir.x, h_dir.y)
			hold_repeat_at_ms = float(fx["time_ms"]) + BlConst.MOVE_REPEAT_MS
			_sync_all_ui()
		elif h_dir == Vector2i.ZERO:
			hold_dir = Vector2i.ZERO

	# Game FX & explosion timer
	if game != null and not is_paused and screen == "game":
		if game.state == BlConst.STATE_EXPLODING:
			fx["wave_timer"] = float(fx["wave_timer"]) + dt_ms
			var can_skip: bool = float(fx["wave_timer"]) >= BlConst.WAVE_MIN_DWELL_MS and (float(fx["time_ms"]) - float(fx["buffered_at"]) <= BlConst.INPUT_BUFFER_MS)
			if can_skip or float(fx["wave_timer"]) >= _effective_wave_ms(game.current_wave):
				fx["buffered_at"] = -1e9
				advance_wave_with_fx()
		elif game.state == BlConst.STATE_IDLE:
			if float(fx["time_ms"]) - float(fx["buffered_at"]) <= BlConst.INPUT_BUFFER_MS and game.selected_piece_idx < game.pieces.size():
				fx["buffered_at"] = -1e9
				game.select_current()
				audio.play_sfx("confirm")
				_sync_all_ui()
			if not str(fx["chain_big"]).is_empty() and float(fx["time_ms"]) > float(fx["chain_hold_until"]):
				fx["chain_big"] = ""
				fx["chain_sub"] = ""
				fx["chain_style"] = ""
				_sync_all_ui()

		if int(fx["score_shown"]) != game.score:
			if _get_speed_scale() <= 0.0:
				fx["score_shown"] = game.score
			else:
				var diff_s: int = game.score - int(fx["score_shown"])
				var step_s: int = maxi(1, int(ceil(float(abs(diff_s)) * minf(1.0, dt_ms / BlConst.SCORE_ROLL_MS))))
				fx["score_shown"] = int(fx["score_shown"]) + (1 if diff_s > 0 else -1) * mini(abs(diff_s), step_s)
			ui.hud_score_lbl.text = BlConst.fmt_score(int(fx["score_shown"]))

		var has_all_bomb: bool = false
		for p in game.pieces:
			if p.is_bomb_piece:
				has_all_bomb = true
				break
		if has_all_bomb:
			if not bool(fx["bomb_warned"]):
				audio.play_sfx("bomb_warn")
				fx["bomb_warned"] = true
		else:
			fx["bomb_warned"] = false

	# Age FX arrays
	var now_ms: float = float(fx["time_ms"])
	for arr_spec in [["pops", BlConst.POP_MS], ["merges", BlConst.MERGE_ANIM_MS], ["clears", BlConst.CLEAR_MS]]:
		var arr: Array = fx[arr_spec[0]]
		var dur_ms: float = float(arr_spec[1])
		for i in range(arr.size() - 1, -1, -1):
			if now_ms - float(arr[i]["t0"]) >= dur_ms:
				arr.remove_at(i)
	if float(fx["flash_alpha"]) > 0.0:
		fx["flash_alpha"] = maxf(0.0, float(fx["flash_alpha"]) - dt_ms * 0.0045)
		ui.vignette_rect.alpha_val = float(fx["flash_alpha"])
		ui.vignette_rect.queue_redraw()

	# Sync 3D scene
	var t_sec: float = now_ms * 0.001
	if game != null and screen in ["game", "pause", "gameover", "quit_confirm"]:
		scene3d.sync_game(game, fx, t_sec, delta)
	else:
		scene3d.sync_title(t_sec)


# ── Auto-play helper & Screenshot capture harness ──

func choose_bot_move(g: BlGame) -> Dictionary:
	var best: Dictionary = {}
	var best_h: float = -1e9
	for pi in range(g.pieces.size()):
		var piece: BlPieces.Piece = g.pieces[pi]
		for r in range(BlConst.BOARD_ROWS):
			for c in range(BlConst.BOARD_COLS):
				if not g.grid.can_place(piece.blocks, r, c):
					continue
				var score_h: float = 0.0
				var r_counts: Dictionary = {}
				var c_counts: Dictionary = {}
				for blk in piece.blocks:
					var gr: int = r + int(blk[0])
					var gc: int = c + int(blk[1])
					r_counts[gr] = int(r_counts.get(gr, 0)) + 1
					c_counts[gc] = int(c_counts.get(gc, 0)) + 1
				for rk in r_counts.keys():
					var fr: int = int(r_counts[rk])
					for cc in range(10):
						if g.grid.get_cell(int(rk), cc) != 0:
							fr += 1
					score_h += 100.0 if fr == 10 else float(fr) * 1.2
				for ck in c_counts.keys():
					var fc: int = int(c_counts[ck])
					for rr in range(10):
						if g.grid.get_cell(rr, int(ck)) != 0:
							fc += 1
					score_h += 100.0 if fc == 10 else float(fc) * 1.2
				if piece.is_bomb_piece:
					score_h += 5.0
				score_h -= (float(r) * 0.05 + float(c) * 0.02)
				if best.is_empty() or score_h > best_h:
					best_h = score_h
					best = {"idx": pi, "r": r, "c": c}
	return best


func run_auto_play(max_turns: int = 100, diff: String = BlConst.DIFF_NORMAL, seed_val: int = 2) -> Dictionary:
	var prev_speed: float = speed_setting
	speed_setting = 0.0
	start_new_game(diff, null, seed_val)
	var total_waves: int = 0
	var turns: int = 0
	while game.state != BlConst.STATE_GAME_OVER and turns < max_turns:
		var mv: Dictionary = choose_bot_move(game)
		if mv.is_empty():
			break
		game.select_piece(int(mv["idx"]))
		game.set_cursor(int(mv["r"]), int(mv["c"]))
		game.place_piece()
		turns += 1
		while game.state == BlConst.STATE_EXPLODING:
			total_waves += 1
			game.advance_wave()
	fx["score_shown"] = game.score
	if game.state == BlConst.STATE_GAME_OVER:
		open_gameover_modal()
	else:
		_sync_all_ui()
	sync_scene_now()
	speed_setting = prev_speed
	return {
		"turns": game.turn_count,
		"score": game.score,
		"maxChain": game.max_chain,
		"waves": total_waves,
		"cellsCleared": game.total_cleared,
		"bombsUsed": game.bomb_count,
		"state": game.state,
	}


func _save_shot(dir_path: String, fname: String) -> void:
	for _i in range(4):
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_p: String = dir_path.path_join(fname)
		img.save_png(out_p)
		print("[capture] saved ", out_p, " (", img.get_width(), "x", img.get_height(), ")")


func _setup_demo_game_board(touch_mode: bool = false) -> void:
	speed_setting = 1.0
	set_low_perf(false, false)
	ui.ui_mode = "touch" if touch_mode else "key"
	start_new_game(BlConst.DIFF_NORMAL, null, 42)
	for pt in [[1,1,1],[1,2,1],[1,3,2],[2,1,1],[2,3,1],[4,4,3],[4,5,3],[5,4,3],[5,5,3],[7,2,2],[7,3,1],[7,4,1]]:
		game.grid.set_cell(pt[0], pt[1], pt[2])
	game.score = 1280
	fx["score_shown"] = 1280
	game.turn_count = 6
	game.select_piece(0)
	game.set_cursor(6, 6)
	_sync_all_ui()
	sync_scene_now()


func _resize_capture_window(sz: Vector2i) -> void:
	var win: Window = get_window()
	win.size = sz
	for _i in range(3):
		await get_tree().process_frame
	_on_viewport_resized()
	for _j in range(2):
		await get_tree().process_frame


func _run_capture_sequence() -> void:
	DirAccess.make_dir_recursive_absolute(cli_capture_dir)

	if cli_portrait_mode == "phone":
		await _resize_capture_window(Vector2i(1080, 2400))
		ui.ui_mode = "touch"
		show_screen("title")
		await _save_shot(cli_capture_dir, "title_portrait_phone.png")

		show_screen("custom")
		await _save_shot(cli_capture_dir, "custom_portrait_phone.png")

		open_guide()
		await _save_shot(cli_capture_dir, "guide_portrait_phone.png")
		close_guide()

		_setup_demo_game_board(true)
		_on_viewport_resized()
		await _save_shot(cli_capture_dir, "game_portrait_phone.png")

		open_pause_modal()
		await _save_shot(cli_capture_dir, "modal_portrait_phone.png")
		get_tree().quit(0)
		return

	if cli_portrait_mode == "phone_small":
		await _resize_capture_window(Vector2i(720, 1600))
		ui.ui_mode = "touch"
		show_screen("title")
		await _save_shot(cli_capture_dir, "title_portrait_small.png")

		_setup_demo_game_board(true)
		_on_viewport_resized()
		await _save_shot(cli_capture_dir, "game_portrait_small.png")
		get_tree().quit(0)
		return

	if cli_portrait_mode == "1" or cli_portrait_mode == "true":
		await _resize_capture_window(Vector2i(1080, 1920))
		speed_setting = 1.0
		start_new_game(BlConst.DIFF_NORMAL, null, 42)
		game.grid.set_cell(2, 2, BlConst.CELL_BLOCK)
		game.grid.set_cell(2, 3, BlConst.CELL_BLOCK)
		game.grid.set_cell(2, 4, BlConst.CELL_BOMB)
		game.grid.set_cell(4, 4, BlConst.CELL_LARGE_BOMB)
		game.grid.set_cell(4, 5, BlConst.CELL_LARGE_BOMB)
		game.grid.set_cell(5, 4, BlConst.CELL_LARGE_BOMB)
		game.grid.set_cell(5, 5, BlConst.CELL_LARGE_BOMB)
		game.select_piece(0)
		game.set_cursor(6, 3)
		_sync_all_ui()
		_on_viewport_resized()
		sync_scene_now()
		await _save_shot(cli_capture_dir, "game_portrait.png")
		get_tree().quit(0)
		return

	if cli_landscape_mode == "phone":
		await _resize_capture_window(Vector2i(2400, 1080))
		_setup_demo_game_board(true)
		_on_viewport_resized()
		await _save_shot(cli_capture_dir, "game_landscape_phone.png")
		get_tree().quit(0)
		return

	# Landscape 1920x1080 sequence: title, game, custom, guide, gameover, lowperf
	await _resize_capture_window(Vector2i(1920, 1080))

	# 1. Title
	show_screen("title")
	await _save_shot(cli_capture_dir, "title.png")

	# 2. Custom
	show_screen("custom")
	await _save_shot(cli_capture_dir, "custom.png")

	# 3. Guide
	open_guide()
	await _save_shot(cli_capture_dir, "guide.png")
	close_guide()

	# 4. Game (landscape, HIGH perf, with blocks, red bombs, 2x2 big bomb, floating piece + flames)
	set_low_perf(false, false)
	start_new_game(BlConst.DIFF_NORMAL, null, 42)
	for pt in [[1,1,1],[1,2,1],[1,3,2],[2,1,1],[2,3,1],[4,4,3],[4,5,3],[5,4,3],[5,5,3],[7,2,2],[7,3,1],[7,4,1]]:
		game.grid.set_cell(pt[0], pt[1], pt[2])
	game.select_piece(0)
	game.set_cursor(6, 6)
	scene3d.spawn_fx_demo(2, 6, false, float(fx["time_ms"]))
	_sync_all_ui()
	_on_viewport_resized()
	sync_scene_now()
	await _save_shot(cli_capture_dir, "game_landscape.png")

	# 5. Low-perf mode
	set_low_perf(true, false)
	scene3d.spawn_fx_demo(2, 6, true, float(fx["time_ms"]))
	_sync_all_ui()
	sync_scene_now()
	await _save_shot(cli_capture_dir, "game_lowperf.png")
	set_low_perf(false, false)

	# 6. Game Over
	game.state = BlConst.STATE_GAME_OVER
	game.score = 1280
	game.turn_count = 24
	game.bomb_count = 19
	game.max_chain = 4
	game.total_cleared = 96
	open_gameover_modal()
	await _save_shot(cli_capture_dir, "gameover.png")

	get_tree().quit(0)
