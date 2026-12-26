extends SceneTree
## Input event injection tests:
## InputEventScreenTouch, InputEventScreenDrag, InputEventMouseButton, InputEventKey,
## InputEventJoypadButton, InputEventJoypadMotion.

var fails: int = 0
var checks: int = 0
var main: BlMain = null


func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())
	_run.call_deferred()


func ok(cond: bool, label: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("  ok    ", label)
	else:
		fails += 1
		printerr("  FAIL  ", label, (" :: " + detail) if not detail.is_empty() else "")


func _frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _to_win_pos(logical_pos: Vector2) -> Vector2:
	return root.get_final_transform() * logical_pos


func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = _to_win_pos(pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _drag(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = _to_win_pos(pos)
	Input.parse_input_event(ev)


func _mouse_btn(pos: Vector2, pressed: bool, btn: int = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	ev.position = _to_win_pos(pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _to_win_pos(pos)
	Input.parse_input_event(ev)


func _key_tap(kc: int) -> void:
	var ev_d := InputEventKey.new()
	ev_d.keycode = kc
	ev_d.physical_keycode = kc
	ev_d.pressed = true
	Input.parse_input_event(ev_d)
	var ev_u := InputEventKey.new()
	ev_u.keycode = kc
	ev_u.physical_keycode = kc
	ev_u.pressed = false
	Input.parse_input_event(ev_u)


func _joy_btn(btn: int, pressed: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _joy_axis(axis: int, val: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = val
	Input.parse_input_event(ev)


func _run() -> void:
	await _frames(3)
	main = root.get_child(root.get_child_count() - 1) as BlMain
	main.storage = BlStorage.new("/tmp/bl_input_ud_%d" % Time.get_ticks_usec())
	main.settings = main.storage.load_settings()
	main.audio.set_muted(true)
	main.speed_setting = 0.0
	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	main.start_new_game(BlConst.DIFF_NORMAL, null, 101)
	await _frames(2)

	var slot0: Array = main.scene3d.get_layout()["params"]["traySlots"][0]
	var s0 := Vector2(float(slot0[0]) + float(slot0[2]) * 0.5, float(slot0[1]) + float(slot0[3]) * 0.5)

	print("== 1. Touch drag lift + floating piece + invalid release keeps drag ==")
	var lift: Dictionary = main.compute_touch_lift()
	ok(float(lift["liftCells"]) == 2.0 and float(lift["liftPx"]) >= 56.0, "touch lift = max(56, 2.0*cell)")

	_touch(1, s0, true)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING and main.game.drag_idx == 0, "touch down on tray slot 0 picks piece")
	ok(main.get_drag_info()["floatVisible"], "floating 3D piece visible while dragging")

	# Drag off-board and release -> MUST stay in hand (DRAGGING)
	_drag(1, Vector2(10.0, 10.0))
	await _frames(1)
	_touch(1, Vector2(10.0, 10.0), false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING and main.game.drag_idx == 0, "touch release off-board keeps piece in hand")

	print("== 2. Tap occupied cell keeps drag ==")
	main.game.grid.set_cell(5, 5, BlConst.CELL_BLOCK)
	var occ_pt: Vector2 = main.scene3d.world_to_client(5.0 - 4.5, 0.0, 5.0 - 4.5)
	_touch(2, occ_pt, true)
	await _frames(1)
	_touch(2, occ_pt, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING and main.game.drag_idx == 0 and not main.game.valid_pos, "tapping occupied cell stays DRAGGING with red ghost")

	print("== 3. Explicit cancel methods (re-tap slot, CANCEL btn, Esc, Gamepad B) ==")
	# 3a. Re-tap same tray slot
	_touch(3, s0, true); _touch(3, s0, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE, "re-tapping same tray slot cancels drag")

	# 3b. CANCEL button
	_touch(4, s0, true); _touch(4, s0, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING, "re-picked slot 0")
	main.ui.btn_cancel.emit_signal("pressed")
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE, "CANCEL button cancels drag")

	# 3c. Mouse invalid release keeps drag, Esc cancels
	_mouse_btn(s0, true)
	await _frames(1)
	_mouse_move(Vector2(5.0, 5.0))
	_mouse_btn(Vector2(5.0, 5.0), false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING and main.game.drag_idx == 0, "mouse off-board release keeps drag")
	_key_tap(KEY_ESCAPE)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE, "Esc cancels drag")

	# 3d. Gamepad B cancels
	_touch(5, s0, true); _touch(5, s0, false)
	await _frames(1)
	_joy_btn(JOY_BUTTON_B, true); _joy_btn(JOY_BUTTON_B, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE, "Gamepad B cancels drag")

	print("== 4. Keyboard controls (WASD/Arrows, Enter, P, M, B, L) ==")
	main.start_new_game(BlConst.DIFF_NORMAL, null, 55)
	main.game.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	main.game.selected_piece_idx = 0
	_key_tap(KEY_ENTER)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING, "Enter picks selected piece")
	var r0: int = main.game.cursor_r
	var c0: int = main.game.cursor_c
	_key_tap(KEY_RIGHT)
	_key_tap(KEY_S)
	await _frames(1)
	ok(main.game.cursor_c == c0 + 1 and main.game.cursor_r == r0 + 1, "Arrows + WASD move cursor")
	_key_tap(KEY_SPACE)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE and main.game.turn_count == 1, "Space places piece")

	var lang_before: String = main.i18n.current_lang
	_key_tap(KEY_L)
	await _frames(1)
	ok(main.i18n.current_lang != lang_before, "L key cycles language")

	var bgm_before: bool = main.audio.bgm_enabled
	_key_tap(KEY_B)
	await _frames(1)
	ok(main.audio.bgm_enabled != bgm_before, "B key toggles BGM")
	_key_tap(KEY_B)

	var muted_before: bool = main.audio.muted
	_key_tap(KEY_M)
	await _frames(1)
	ok(main.audio.muted != muted_before, "M key toggles mute")
	_key_tap(KEY_M)

	_key_tap(KEY_P)
	await _frames(1)
	ok(main.screen == "pause", "P key opens pause")
	_key_tap(KEY_P)
	await _frames(1)
	ok(main.screen == "game", "P key resumes game")

	print("== 5. Gamepad D-pad, Left Stick, A/Start, Select+Start 0.6s hold ==")
	main.game.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	main.game.selected_piece_idx = 0
	_joy_btn(JOY_BUTTON_A, true); _joy_btn(JOY_BUTTON_A, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_DRAGGING, "Gamepad A picks piece")
	var jr0: int = main.game.cursor_r
	var jc0: int = main.game.cursor_c
	_joy_btn(JOY_BUTTON_DPAD_LEFT, true); _joy_btn(JOY_BUTTON_DPAD_LEFT, false)
	_joy_axis(JOY_AXIS_LEFT_Y, -0.8)
	await _frames(1)
	_joy_axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(main.game.cursor_c == jc0 - 1 and main.game.cursor_r == jr0 - 1, "Gamepad D-pad + Left Stick move cursor")
	_joy_btn(JOY_BUTTON_A, true); _joy_btn(JOY_BUTTON_A, false)
	await _frames(1)
	ok(main.game.state == BlConst.STATE_IDLE and main.game.turn_count == 2, "Gamepad A places piece")

	_joy_btn(JOY_BUTTON_START, true); _joy_btn(JOY_BUTTON_START, false)
	await _frames(1)
	ok(main.screen == "pause", "Gamepad Start pauses")
	_joy_btn(JOY_BUTTON_START, true); _joy_btn(JOY_BUTTON_START, false)
	await _frames(1)
	ok(main.screen == "game", "Gamepad Start resumes")

	# Hold Select + Start for >= 0.6s
	_joy_btn(JOY_BUTTON_BACK, true)
	_joy_btn(JOY_BUTTON_START, true)
	await _frames(1)
	for _k in range(10):
		main._process(0.08)
	_joy_btn(JOY_BUTTON_BACK, false)
	_joy_btn(JOY_BUTTON_START, false)
	await _frames(1)
	ok(main.screen == "quit_confirm", "Gamepad Select+Start 0.6s hold opens quit confirm")

	print("INPUT TEST %d/%d (fails=%d)" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)
