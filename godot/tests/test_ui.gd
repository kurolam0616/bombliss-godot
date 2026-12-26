extends SceneTree
## End-to-end UI flow test on real main.tscn:
## title -> diff -> start -> place & score -> pause (BGM duck) -> resume -> gameover -> play again
## + custom toggles + lang switch + guide + quit confirm + Android back.

var fails: int = 0
var checks: int = 0
var main: BlMain = null


func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())
	_run.call_deferred()


func ok(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("  ok    ", label)
	else:
		fails += 1
		printerr("  FAIL  ", label)


func _frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	await _frames(3)
	main = root.get_child(root.get_child_count() - 1) as BlMain
	main.storage = BlStorage.new("/tmp/bl_ui_ud_%d" % Time.get_ticks_usec())
	main.settings = main.storage.load_settings()
	main.audio.set_muted(true)
	main.speed_setting = 0.0

	print("== 1. Title screen & difficulty selection ==")
	ok(main.screen == "title" and main.ui.title_overlay.visible, "title screen active on launch")
	main.ui.set_focused_diff(BlConst.DIFF_CASUAL)
	ok(main.ui.focused_diff == BlConst.DIFF_CASUAL, "focused difficulty changed to casual")
	main.ui.btn_start.emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "game" and main.game != null and main.game.difficulty == BlConst.DIFF_CASUAL, "start game enters game screen in casual")
	ok(main.ui.hud_root.visible and not main.ui.title_overlay.visible, "HUD visible and title hidden")

	print("== 2. Place piece & score via blast ==")
	main.start_new_game(BlConst.DIFF_NORMAL, null, 7)
	for c in range(9):
		main.game.grid.set_cell(0, c, BlConst.CELL_BOMB if c == 4 else BlConst.CELL_BLOCK)
	main.game.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	main.game.select_piece(0)
	main.game.set_cursor(0, 9)
	ok(main.commit_placement_ui(), "placed dot to trigger row clear")
	ok(main.game.score == 6 and main.ui.hud_score_lbl.text == "6", "score updated to 6 on HUD")

	print("== 3. Pause modal & BGM ducking ==")
	main.set_bgm(true)
	var vol_normal: float = float(main.audio.get_bgm_status()["volume"])
	ok(main.audio.bgm_player.playing, "BGM playing in game")
	main.ui.hud_pause_btn.emit_signal("pressed")
	await _frames(2)
	var vol_paused: float = float(main.audio.get_bgm_status()["volume"])
	ok(main.screen == "pause" and main.ui.modal_overlay.visible and main.is_paused, "pause modal opened")
	ok(vol_paused < vol_normal * 0.5, "BGM ducked during pause")
	main.ui.modal_action_btns[0].emit_signal("pressed") # Resume
	await _frames(2)
	ok(main.screen == "game" and not main.is_paused, "resumed game from pause")
	ok(absf(float(main.audio.get_bgm_status()["volume"]) - vol_normal) < 0.01, "BGM volume restored after resume")

	print("== 4. Quit confirmation modal & Android Back ==")
	main.ui.hud_quit_btn.emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "quit_confirm" and main.ui.modal_overlay.visible, "quit confirmation modal opened")
	ok(main.ui.modal_action_btns[0].text == main.i18n.t("btn.resume"), "quit confirm default button is Resume (safe)")
	main.ui.modal_action_btns[0].emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "game", "safe Resume keeps playing")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	ok(main.screen == "quit_confirm", "Android back key in game opens quit confirm")
	main.ui.modal_action_btns[1].emit_signal("pressed") # Confirm return to title
	await _frames(2)
	ok(main.screen == "title" and main.game == null, "confirm quit returns to title")

	print("== 5. Game over -> Play Again ==")
	main.start_new_game(BlConst.DIFF_NORMAL, null, 19)
	main.game.score = 420
	main.game.state = BlConst.STATE_GAME_OVER
	main.open_gameover_modal()
	await _frames(2)
	ok(main.screen == "gameover" and main.ui.modal_overlay.visible, "gameover modal shown")
	ok(BlStorage.best_score(main.settings, BlConst.DIFF_NORMAL) == 420, "best score recorded at gameover")
	main.ui.modal_action_btns[0].emit_signal("pressed") # Play Again
	await _frames(2)
	ok(main.screen == "game" and main.game != null and main.game.score == 0, "play again starts fresh game")

	print("== 6. Custom screen toggles ==")
	main.show_screen("custom")
	await _frames(2)
	var before_cnt: int = main.ui.custom_cfg.selected_pieces.size()
	main.ui.custom_focus_group = 0 # 1-block ("dot")
	main.ui.render_custom_ui()
	main.ui.custom_groups_box.get_child(0).emit_signal("pressed") # toggle off 1-block
	await _frames(1)
	ok(main.ui.custom_cfg.selected_pieces.size() == before_cnt - 1, "custom group toggle removes group")
	main.ui.custom_bomb_btns[2].emit_signal("pressed") # 2 bombs per piece
	main.ui.custom_interval_btns[3].emit_signal("pressed") # interval 10
	ok(main.ui.custom_cfg.bombs_per_piece == 2 and main.ui.custom_cfg.bomb_piece_interval == 10, "custom bomb & interval pills update config")
	main.ui.custom_start_btn.emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "game" and main.game.difficulty == BlConst.DIFF_CUSTOM and main.game.bomb_interval == 10, "custom start launches custom game")

	print("== 7. Guide & 4-language switching ==")
	main.show_screen("title")
	main.ui.btn_guide.emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "guide" and main.ui.guide_overlay.visible, "guide opened from title")
	main.ui.guide_view.close_bot_btn.emit_signal("pressed")
	await _frames(2)
	ok(main.screen == "title" and not main.ui.guide_overlay.visible, "guide closed back to title")

	for lang_pair in [["zh-Hant", "開始遊戲"], ["zh-Hans", "开始游戏"], ["en", "START GAME"], ["ja", "ゲーム開始"]]:
		main.ui.title_lang_btns[lang_pair[0]].emit_signal("pressed")
		await _frames(1)
		ok(main.i18n.current_lang == lang_pair[0] and main.ui.btn_start.text == lang_pair[1], "lang pill switch -> %s" % lang_pair[0])

	print("UI FLOW TEST %d/%d (fails=%d)" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)
