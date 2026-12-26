extends SceneTree
## Comprehensive selftest (>= 70 checks mirroring web ?selftest=1) on real main.tscn.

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


func _rect_overlap(a: Array, b: Array) -> bool:
	return float(a[0]) < float(b[0]) + float(b[2]) and float(a[0]) + float(a[2]) > float(b[0]) and float(a[1]) < float(b[1]) + float(b[3]) and float(a[1]) + float(a[3]) > float(b[1])


func _rect_in_vp(r: Array, vw: float, vh: float) -> bool:
	return float(r[0]) >= -1.0 and float(r[1]) >= -1.0 and (float(r[0]) + float(r[2])) <= vw + 1.0 and (float(r[1]) + float(r[3])) <= vh + 1.0 and float(r[2]) > 0.0 and float(r[3]) > 0.0


func _run() -> void:
	await _frames(3)
	main = root.get_child(root.get_child_count() - 1) as BlMain
	var test_ud := "/tmp/bl_selftest_ud_%d" % Time.get_ticks_usec()
	main.storage = BlStorage.new(test_ud)
	main.settings = main.storage.load_settings()
	main.audio.set_muted(true)
	main.speed_setting = 0.0

	BlPieces.ensure_init()

	# 1-6: Shapes, groups, names, duplicate geometry, pools, custom default, version
	var exp_counts := [1, 2, 3, 8, 8, 2, 5, 7, 2, 3, 1]
	var exp_labels := ["1-block", "2-block", "3-block", "4-block", "4-block more", "5-straight", "5-shape", "5-shape more", "6-block", "6-block more", "9-block 3x3"]
	var grp_ok: bool = BlPieces.PIECE_GROUPS.size() == 11
	if grp_ok:
		for i in range(11):
			if BlPieces.PIECE_GROUPS[i]["pieces"].size() != exp_counts[i] or BlPieces.PIECE_GROUPS[i]["label"] != exp_labels[i]:
				grp_ok = false
	ok(BlPieces.ALL_PIECES.size() == 42 and grp_ok, "01_shapes_42_groups_11")

	var new_names := ["T4l", "T4d", "T4r", "J4", "J4r", "S4v", "Z4v", "J4d", "V5", "T5", "P5", "F5", "N5", "Y5", "Z5", "h6", "v6", "L6"]
	var all_new_ok: bool = true
	for nn in new_names:
		if not BlPieces.ALL_PIECES.has(nn):
			all_new_ok = false
	ok(all_new_ok, "02_new_names_present")

	var geom_seen: Dictionary = {}
	var dup_found: bool = false
	for k in BlPieces.ALL_PIECES.keys():
		var blks: Array = BlPieces.ALL_PIECES[k]["blocks"].duplicate()
		blks.sort_custom(func(a, b): return (int(a[0]) < int(b[0])) if int(a[0]) != int(b[0]) else (int(a[1]) < int(b[1])))
		var sig: String = JSON.stringify(blks)
		if geom_seen.has(sig):
			dup_found = true
		geom_seen[sig] = k
	ok(not dup_found and geom_seen.size() == 42, "03_no_duplicate_geometry")

	var ep: Array = BlPieces.get_pool(BlConst.DIFF_EXPERT)
	var eu: Dictionary = {}
	for d in ep:
		eu[d["name"]] = true
	ok(
		BlPieces.CASUAL_POOL.size() == 24 and BlPieces.CASUAL_LATE_POOL.size() == 29
		and BlPieces.NORMAL_POOL.size() == 38 and BlPieces.NORMAL_BOMBS.size() == 32
		and ep.size() == 165 and eu.size() == 41,
		"04_pools_v12"
	)

	var def_cust: BlPieces.CustomConfig = BlPieces.default_custom_config()
	ok(def_cust.selected_pieces.size() == 38 and def_cust.bomb_piece_interval == 8, "05_custom_default_38")
	ok(BlConst.VERSION == "1.1.0" and BlConst.ALL_BOMB_INTERVAL == 8, "06_version_and_constants")

	# 7-12: Blast offsets & names
	ok(BlBlast.blast_offsets(1).size() == 5 and BlBlast.blast_type_name(1) == "Cross", "07_blast_1_cross_5")
	ok(BlBlast.blast_offsets(2).size() == 9 and BlBlast.blast_type_name(2) == "Cross+", "08_blast_2_crossp_9")
	ok(BlBlast.blast_offsets(3).size() == 25 and BlBlast.blast_type_name(3) == "5x5", "09_blast_3_5x5_25")
	ok(BlBlast.blast_offsets(4).size() == 49 and BlBlast.blast_type_name(4) == "7x7", "10_blast_4_7x7_49")
	ok(BlBlast.blast_offsets(5).size() == 81 and BlBlast.blast_type_name(5) == "9x9", "11_blast_5_9x9_81")
	ok(BlBlast.large_bomb_offsets().size() == 49, "12_large_bomb_49")

	# 13: DetRng(1) bit-identical 5 draws
	var rng1 := DetRng.new(1)
	var exp_draws := [0.6270739405881613, 0.002735721180215478, 0.5274470399599522, 0.9810509674716741, 0.9683778982143849]
	var rng_ok: bool = true
	for ri in range(5):
		if absf(rng1.next() - exp_draws[ri]) > 1e-15:
			rng_ok = false
	ok(rng_ok, "13_detrng_seed1_exact")

	# 14: No rotation method
	var dummy_g := BlGame.new(BlConst.DIFF_NORMAL, null, DetRng.new(1))
	ok(not dummy_g.has_method("rotate_cw") and not dummy_g.pieces[0].has_method("rotate_cw"), "14_no_rotate_method")

	# 15-16: Scoring formula exact
	var gs := BlGame.new(BlConst.DIFF_CASUAL, null, DetRng.new(7))
	for sc in range(9):
		gs.grid.set_cell(0, sc, BlConst.CELL_BOMB if sc == 4 else BlConst.CELL_BLOCK)
	gs.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	gs.select_piece(0); gs.set_cursor(0, 9); gs.place_piece()
	ok(gs.state == BlConst.STATE_EXPLODING and gs.total_filled == 1 and gs.chain.size() == 1, "15_blast_triggers_wave0")
	gs.advance_wave()
	ok(gs.total_cleared == 3 and gs.score == 3 * (1 * (1 + 0) + 1), "16_scoring_formula_exact")

	# 17-19: BFS 2-wave chain
	var gc := BlGame.new(BlConst.DIFF_NORMAL, null, DetRng.new(9))
	for cc2 in range(9):
		gc.grid.set_cell(5, cc2, BlConst.CELL_BOMB if cc2 == 5 else BlConst.CELL_BLOCK)
	gc.grid.set_cell(6, 5, BlConst.CELL_BOMB)
	gc.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	gc.select_piece(0); gc.set_cursor(5, 9); gc.place_piece()
	ok(gc.state == BlConst.STATE_EXPLODING and gc.chain.size() == 2, "17_bfs_chain_2_waves")
	gc.advance_wave()
	ok(gc.state == BlConst.STATE_EXPLODING and gc.current_wave == 1, "18_bfs_wave1_active")
	gc.advance_wave()
	ok(gc.state == BlConst.STATE_IDLE and gc.max_chain == 2, "19_bfs_chain_completes")

	# 20: 2x2 merge immediate & permanent
	var gm := BlGame.new(BlConst.DIFF_NORMAL, null, DetRng.new(11))
	gm.grid.set_cell(2, 2, BlConst.CELL_BOMB)
	gm.grid.set_cell(2, 3, BlConst.CELL_BOMB)
	gm.grid.set_cell(3, 2, BlConst.CELL_BOMB)
	gm.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [1], false)
	gm.select_piece(0); gm.set_cursor(3, 3); gm.place_piece()
	ok(
		gm.state == BlConst.STATE_IDLE
		and gm.grid.get_cell(2, 2) == BlConst.CELL_LARGE_BOMB
		and gm.grid.get_cell(2, 3) == BlConst.CELL_LARGE_BOMB
		and gm.grid.get_cell(3, 2) == BlConst.CELL_LARGE_BOMB
		and gm.grid.get_cell(3, 3) == BlConst.CELL_LARGE_BOMB,
		"20_merge_2x2_permanent"
	)

	# 21-23: All-bomb piece counter & canon quirk
	var gb := BlGame.new(BlConst.DIFF_NORMAL, null, DetRng.new(13))
	gb.bomb_interval = 2; gb.bomb_piece_counter = 1
	gb.pieces[0] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	gb.pieces[1] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	gb.pieces[2] = BlPieces.Piece.new("dot", [[0, 0]], [0], false)
	gb.select_piece(0); gb.set_cursor(0, 0); gb.place_piece()
	var has_all1: bool = gb.pieces.any(func(p): return p.is_bomb_piece)
	ok(has_all1 and gb.bomb_piece_counter == 0, "21_allbomb_spawns_and_keeps_counter0")

	var norm_idx: int = -1
	for i in range(gb.pieces.size()):
		if not gb.pieces[i].is_bomb_piece:
			norm_idx = i; break
	gb.select_piece(norm_idx); gb.set_cursor(0, 2); gb.place_piece()
	var all_cnt: int = 0
	for p in gb.pieces:
		if p.is_bomb_piece: all_cnt += 1
	ok(all_cnt >= 2 and gb.bomb_piece_counter == 0, "22_allbomb_quirk_persists_until_placed")

	var ab_idx: int = -1
	for i in range(gb.pieces.size()):
		if gb.pieces[i].is_bomb_piece:
			ab_idx = i; break
	var placed_ab: bool = false
	for rr in range(2, 10):
		for cc3 in range(10):
			if not placed_ab and gb.grid.can_place(gb.pieces[ab_idx].blocks, rr, cc3):
				gb.select_piece(ab_idx); gb.set_cursor(rr, cc3); gb.place_piece()
				while gb.state == BlConst.STATE_EXPLODING:
					gb.advance_wave()
				placed_ab = true
	ok(placed_ab and gb.bomb_piece_counter == 2, "23_allbomb_resets_counter_on_place")

	# 24-25: Game over detection
	var ggo := BlGame.new(BlConst.DIFF_EXPERT, null, DetRng.new(17))
	for r2 in range(10):
		for c2 in range(10):
			ggo.grid.set_cell(r2, c2, BlConst.CELL_BLOCK if ((r2 + c2) % 2 == 0) else BlConst.CELL_EMPTY)
	ggo.pieces = [BlPieces.Piece.new("sq", [[0, 0], [0, 1], [1, 0], [1, 1]], [0, 0, 0, 0], false)]
	ok(not ggo.can_fit_any(), "24_gameover_canFitAny_false")

	for r3 in range(10):
		for c3 in range(10):
			ggo.grid.set_cell(r3, c3, BlConst.CELL_EMPTY if (r3 == 0 and c3 == 0) else BlConst.CELL_BLOCK)
	ggo.pieces = [
		BlPieces.Piece.new("dot", [[0, 0]], [0], false),
		BlPieces.Piece.new("sq9", BlPieces.ALL_PIECES["sq9"]["blocks"], [0, 0, 0, 0, 0, 0, 0, 0, 0], false),
		BlPieces.Piece.new("sq9", BlPieces.ALL_PIECES["sq9"]["blocks"], [0, 0, 0, 0, 0, 0, 0, 0, 0], false),
	]
	ggo.select_piece(0); ggo.set_cursor(0, 0); ggo.place_piece()
	ok(ggo.state == BlConst.STATE_GAME_OVER, "25_gameover_state_reached")

	# 26-27: Custom empty fallback + 11 group chips rendered
	var g_cust := BlGame.new(BlConst.DIFF_CUSTOM, BlPieces.CustomConfig.new([], 0, 0), DetRng.new(5))
	ok(g_cust.pieces.size() == 3 and g_cust.pieces[0].name == "dot" and g_cust.pieces[0].bombs[0] == 1, "26_custom_empty_fallback_dot")
	main.show_screen("custom")
	await _frames(2)
	ok(main.ui.custom_groups_box.get_child_count() == 11, "27_custom_11_chips_rendered")

	# 28-30: 20-step deterministic sequence + exact snapshot keys + replay
	var snap0: Dictionary = main.start_new_game(BlConst.DIFF_NORMAL, null, 42)
	var snap_keys := ["state", "score", "grid", "cursor", "selected", "dragIdx", "dragPos", "validPos", "pieces", "chain", "wave", "totalFilled", "blastType", "counter", "interval", "turns", "bombs", "cleared", "maxChain", "rngState"]
	var keys_ok: bool = snap0.size() == snap_keys.size()
	for k in snap_keys:
		if not snap0.has(k): keys_ok = false
	ok(keys_ok, "28_snapshot_exact_keys")

	var steps_done: int = 0
	for _s in range(20):
		if main.game.state == BlConst.STATE_GAME_OVER: break
		var mv: Dictionary = main.choose_bot_move(main.game)
		if mv.is_empty(): break
		main.game.select_piece(int(mv["idx"]))
		main.game.set_cursor(int(mv["r"]), int(mv["c"]))
		main.game.place_piece()
		while main.game.state == BlConst.STATE_EXPLODING:
			main.game.advance_wave()
		steps_done += 1
	var snap20_a: String = JSON.stringify(main.game.snapshot())
	main.start_new_game(BlConst.DIFF_NORMAL, null, 42)
	for _s2 in range(steps_done):
		var mv2: Dictionary = main.choose_bot_move(main.game)
		main.game.select_piece(int(mv2["idx"]))
		main.game.set_cursor(int(mv2["r"]), int(mv2["c"]))
		main.game.place_piece()
		while main.game.state == BlConst.STATE_EXPLODING:
			main.game.advance_wave()
	var snap20_b: String = JSON.stringify(main.game.snapshot())
	ok(steps_done == 20 and main.game.turn_count == 20, "29_scripted_20_steps_ran")
	ok(snap20_a == snap20_b, "30_seed_deterministic_replay")

	# 31-35: Landscape & Portrait Layouts
	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	var lay_l: Dictionary = main.scene3d.get_layout()
	ok(lay_l["orient"] == "landscape", "31_layout_landscape_orient")
	ok(_rect_in_vp(lay_l["board"], 1920.0, 1080.0) and _rect_in_vp(lay_l["tray"], 1920.0, 1080.0) and not _rect_overlap(lay_l["board"], lay_l["tray"]), "32_layout_landscape_fit_no_overlap")

	main.scene3d.resize(390.0, 844.0, 98.0, 54.0)
	var lay_p: Dictionary = main.scene3d.get_layout()
	var slots_ok: bool = lay_p["params"]["traySlots"].size() == 3
	for sr in lay_p["params"]["traySlots"]:
		if float(sr[2]) < 44.0 or float(sr[3]) < 44.0:
			slots_ok = false
	ok(lay_p["orient"] == "portrait", "33_layout_portrait_orient")
	ok(float(lay_p["board"][2]) >= 390.0 * 0.85, "34_layout_portrait_board_ge_85pct", "boardW=%s" % str(lay_p["board"][2]))
	ok(_rect_in_vp(lay_p["board"], 390.0, 844.0) and _rect_in_vp(lay_p["tray"], 390.0, 844.0) and not _rect_overlap(lay_p["board"], lay_p["tray"]) and slots_ok, "35_layout_portrait_fit_no_overlap_slots44")

	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)

	# 36-40: 3D Visuals (blocks, cube bombs, 2x2 big bomb, scattered large bomb, visual matches grid)
	main.start_new_game(BlConst.DIFF_NORMAL, null, 100)
	main.game.grid.set_cell(1, 1, BlConst.CELL_BLOCK)
	main.game.grid.set_cell(1, 2, BlConst.CELL_BOMB)
	main.game.grid.set_cell(1, 3, BlConst.CELL_BOMB)
	main.sync_scene_now()
	var vis_b: Dictionary = main.scene3d.get_visual()
	ok(int(vis_b["bombs"]) == 2 and int(vis_b["blocks"]) == 1 and int(vis_b["largeCells"]) == 0, "36_bomb_visual_shape")

	main.game.grid.set_cell(4, 4, BlConst.CELL_BOMB)
	main.game.grid.set_cell(4, 5, BlConst.CELL_BOMB)
	main.game.grid.set_cell(5, 4, BlConst.CELL_BOMB)
	main.game.grid.set_cell(5, 5, BlConst.CELL_BOMB)
	main.game.grid.merge_large_bombs()
	main.sync_scene_now()
	var vis_big: Dictionary = main.scene3d.get_visual()
	ok(int(vis_big["bigBombs"]) == 1 and int(vis_big["largeCells"]) == 4 and int(vis_big["singleLargeBombs"]) == 0, "37_bigbomb_single_visual")

	main.game.grid.set_cell(4, 4, BlConst.CELL_EMPTY)
	main.game.grid.set_cell(4, 5, BlConst.CELL_EMPTY)
	main.sync_scene_now()
	var vis_surv: Dictionary = main.scene3d.get_visual()
	ok(int(vis_surv["bigBombs"]) == 0 and int(vis_surv["singleLargeBombs"]) == 2 and int(vis_surv["largeCells"]) == 2, "38_bigbomb_survives_clear")

	for r4 in [7, 8]:
		for c4 in [7, 8]:
			main.game.grid.set_cell(r4, c4, BlConst.CELL_LARGE_BOMB)
	main.sync_scene_now()
	var vis_mix: Dictionary = main.scene3d.get_visual()
	var non_empty: int = 0
	for vr in range(10):
		for vc in range(10):
			if main.game.grid.get_cell(vr, vc) != 0: non_empty += 1
	var covered: int = int(vis_mix["blocks"]) + int(vis_mix["bombs"]) + int(vis_mix["bigBombs"]) * 4 + int(vis_mix["singleLargeBombs"])
	ok(covered == non_empty and int(vis_mix["bigBombs"]) == 1 and int(vis_mix["singleLargeBombs"]) == 2, "39_visual_matches_grid")
	ok(main.scene3d.mm_bomb_red.multimesh.mesh == main.scene3d.mm_tray_bomb.multimesh.mesh and main.scene3d.mesh_bomb_high is ArrayMesh, "40_bomb_cube_geometry")

	# 41-46: Flame system & Low-perf toggle & parity
	main.set_low_perf(false, false)
	var fx_norm: Dictionary = main.scene3d.spawn_fx_demo(5, 5, false, float(main.fx["time_ms"]))
	ok(int(fx_norm["flameSprites"]) >= 4 and int(fx_norm["fireballs"]) >= 1, "41_flames_spawn_normal")

	var fx_lrg: Dictionary = main.scene3d.spawn_fx_demo(5, 5, true, float(main.fx["time_ms"]))
	ok(int(fx_lrg["flameSprites"]) >= 10 and int(fx_lrg["fireballs"]) >= 2, "42_flames_spawn_large")

	main.set_low_perf(true, false)
	var fx_low: Dictionary = main.scene3d.spawn_fx_demo(5, 5, true, float(main.fx["time_ms"]))
	ok(int(fx_low["flameSprites"]) >= 4 and int(fx_low["fireballs"]) >= 1 and int(fx_low["embers"]) == 0, "43_flames_lowperf_still_fire")

	main.scene3d.clear_fx()
	var snap_low: String = JSON.stringify(main.game.snapshot())
	ok(main.scene3d.is_low_perf and not main.scene3d.dir_light.shadow_enabled and main.scene3d.active_particle_count == 0 and Engine.max_fps == 30, "44_lowperf_settings_active")

	main.set_low_perf(false, false)
	var snap_high: String = JSON.stringify(main.game.snapshot())
	ok(not main.scene3d.is_low_perf and main.scene3d.dir_light.shadow_enabled and Engine.max_fps == 0, "45_highperf_settings_restored")
	ok(snap_low == snap_high, "46_lowperf_snapshot_identical")

	# 47-48: Autoplay & FX pool stability
	var auto_res: Dictionary = main.run_auto_play(100, BlConst.DIFF_NORMAL, 2)
	ok(int(auto_res["turns"]) > 0 and (auto_res["state"] == BlConst.STATE_GAME_OVER or int(auto_res["turns"]) == 100), "47_autoplay_seed2_ok")
	for fi in range(20):
		main.scene3d.spawn_fx_demo(fi % 10, (fi * 3) % 10, fi % 2 == 0, float(main.fx["time_ms"]))
	ok(main.scene3d.flame_pool.size() == BlScene3D.MAX_FLAMES_HIGH, "48_fx_pool_fixed_size")

	# 49: Casual tap path places
	main.start_new_game(BlConst.DIFF_CASUAL, null, 3)
	main.game.select_piece(0)
	var placed_tap: bool = false
	for tr in range(10):
		for tc in range(10):
			if not placed_tap and main.game.grid.can_place(main.game.dragged.blocks, tr, tc):
				main.game.set_cursor(tr, tc)
				placed_tap = main.commit_placement_ui()
	ok(placed_tap and main.game.turn_count == 1 and main.game.difficulty == BlConst.DIFF_CASUAL, "49_ui_tap_path_places")

	# 50-62: v1.2 checks
	ok(BlConst.ALL_DIFFICULTIES == ["casual", "normal", "expert", "custom"], "50_v12_diff_keys")
	ok(
		BlPieces.get_pool(BlConst.DIFF_CASUAL, 0).size() == 24
		and BlPieces.get_pool(BlConst.DIFF_CASUAL, 19).size() == 24
		and BlPieces.get_pool(BlConst.DIFF_CASUAL, 20).size() == 29,
		"51_v12_casual_pools"
	)
	var gi_c := BlGame.new(BlConst.DIFF_CASUAL, null, DetRng.new(1))
	var gi_n := BlGame.new(BlConst.DIFF_NORMAL, null, DetRng.new(1))
	var gi_e := BlGame.new(BlConst.DIFF_EXPERT, null, DetRng.new(1))
	ok(gi_c.bomb_interval == 8 and gi_n.bomb_interval == 8 and gi_e.bomb_interval == 8 and BlConst.CUSTOM_BOMB_INTERVAL_OPTIONS == [0, 5, 8, 10, 12], "52_v12_allbomb_interval")
	ok(main.ui.custom_interval_btns.size() == 5, "53_v12_custom_screen_options")

	# Storage persistence
	main.settings["bestScores"]["casual"] = 321
	main.settings["muted"] = true
	main.settings["bgm"] = false
	main.settings["lang"] = "ja"
	main.settings["perf"] = "low"
	main.storage.save_settings(main.settings)
	var reloaded: Dictionary = main.storage.load_settings()
	ok(
		int(reloaded["bestScores"]["casual"]) == 321 and reloaded["muted"] == true
		and reloaded["bgm"] == false and reloaded["lang"] == "ja" and reloaded["perf"] == "low",
		"54_storage_settings_roundtrip"
	)

	# i18n 4 langs x 111 keys
	var en_keys: Array = main.i18n.get_table("en").keys()
	en_keys.sort()
	var i18n_ok: bool = en_keys.size() == 111
	for l in BlI18n.SUPPORTED_LANGS:
		var tbl: Dictionary = main.i18n.get_table(l)
		var ks: Array = tbl.keys()
		ks.sort()
		if ks.size() != 111 or ks != en_keys:
			i18n_ok = false
		for k in ks:
			if str(tbl[k]).is_empty():
				i18n_ok = false
	ok(i18n_ok, "55_i18n_four_langs_111_keys")

	# Live language switch & no leak
	var exp_starts := {"ja": "ゲーム開始", "zh-Hans": "开始游戏", "zh-Hant": "開始遊戲", "en": "START GAME"}
	var sw_ok: bool = true
	var leak_ok: bool = true
	main.show_screen("title")
	for lc in ["ja", "zh-Hans", "zh-Hant", "en"]:
		main.set_lang(lc)
		if main.ui.btn_start.text != exp_starts[lc]:
			sw_ok = false
		if main.ui.collect_visible_texts().contains("{"):
			leak_ok = false
	ok(sw_ok, "56_i18n_switch_live")
	ok(leak_ok, "57_i18n_no_placeholder_leak")

	# Guide opens (9 sections, 9 diagrams, updates with language)
	main.open_guide()
	var g_title_1: String = main.ui.guide_view.title_label.text
	main.set_lang("ja")
	var g_title_2: String = main.ui.guide_view.title_label.text
	var g_open_ok: bool = main.screen == "guide" and main.ui.guide_view.get_section_count() == 9 and g_title_1 != g_title_2
	var g_diag_ok: bool = main.ui.guide_view.get_diagram_count() == 9
	main.close_guide()
	ok(g_open_ok and main.screen == "title", "58_guide_opens_and_localizes")
	ok(g_diag_ok, "59_guide_9_diagrams")

	# BGM checks
	var bgm_st0: Dictionary = main.audio.get_bgm_status()
	ok(main.audio.bgm_player.stream != null and float(bgm_st0["duration"]) > 30.0, "60_bgm_asset_duration_gt_30s", "dur=%s" % str(bgm_st0["duration"]))
	main.set_bgm(false)
	var bgm_off: bool = not main.audio.get_bgm_status()["enabled"] and not main.audio.bgm_player.playing
	main.set_bgm(true)
	var bgm_on: bool = main.audio.get_bgm_status()["enabled"] and main.audio.bgm_player.playing
	ok(bgm_off and bgm_on, "61_bgm_toggle_and_playing")
	main.open_pause_modal() if main.game != null else null
	ok(main.audio.bgm_player.stream is AudioStreamMP3 and main.audio.bgm_player.stream.loop, "62_bgm_loop_enabled")

	# 63-72: v1.3 touch-friendly checks
	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	var lift_l: Dictionary = main.compute_touch_lift()
	main.scene3d.resize(390.0, 844.0, 98.0, 54.0)
	var lift_p: Dictionary = main.compute_touch_lift()
	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	ok(float(lift_l["liftCells"]) == 2.0 and float(lift_l["liftPx"]) >= 56.0 and float(lift_p["liftCells"]) == 2.0 and float(lift_p["liftPx"]) >= 56.0, "63_v13_touch_lift")

	main.start_new_game(BlConst.DIFF_NORMAL, null, 101)
	var idle_float: bool = main.get_drag_info()["floatVisible"]
	main.game.select_piece(0)
	main.sync_scene_now()
	var high_float: bool = main.get_drag_info()["floatVisible"]
	main.set_low_perf(true, false)
	main.sync_scene_now()
	var low_float: bool = main.get_drag_info()["floatVisible"]
	main.set_low_perf(false, false)
	ok(not idle_float and high_float and low_float, "64_v13_float_piece_visible_high_and_low")

	# Tray hit rects >= 44 & non-overlapping in both landscape and portrait
	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	var hr_l: Array = main.scene3d.get_tray_hit_rects()
	main.scene3d.resize(390.0, 844.0, 98.0, 54.0)
	var hr_p: Array = main.scene3d.get_tray_hit_rects()
	var hr_ok: bool = true
	for rects in [hr_l, hr_p]:
		if rects.size() != 3:
			hr_ok = false
		for a in range(3):
			if float(rects[a][2]) < 44.0 or float(rects[a][3]) < 44.0:
				hr_ok = false
			for b in range(a + 1, 3):
				if _rect_overlap(rects[a], rects[b]):
					hr_ok = false
	ok(hr_ok, "65_v13_tray_hit_rects_44_non_overlap")

	main.scene3d.resize(1920.0, 1080.0, 72.0, 76.0)
	var edge_pt: Vector2 = main.scene3d.world_to_client(-5.4, 0.0, 0.5)
	var edge_touch = main.scene3d.hit_test_board(edge_pt.x, edge_pt.y, 0.0, BlConst.TOUCH_BOARD_TOL)
	var edge_mouse = main.scene3d.hit_test_board(edge_pt.x, edge_pt.y, 0.0, BlConst.MOUSE_BOARD_TOL)
	ok(edge_touch != null and edge_touch.y == 0 and edge_touch.x == 5 and edge_mouse == null, "66_v13_board_touch_tolerance")

	# Buttons >= 44x44
	main.ui.ui_mode = "touch"
	main._sync_all_ui()
	await _frames(2)
	var btns_ok: bool = (
		main.ui.btn_place.size.x >= 44.0 and main.ui.btn_place.size.y >= 44.0
		and main.ui.btn_cancel.size.x >= 44.0 and main.ui.btn_cancel.size.y >= 44.0
		and main.ui.hud_pause_btn.size.x >= 44.0 and main.ui.hud_pause_btn.size.y >= 44.0
		and main.ui.hud_sound_btn.size.x >= 44.0 and main.ui.hud_sound_btn.size.y >= 44.0
		and main.ui.hud_quit_btn.size.x >= 44.0 and main.ui.hud_quit_btn.size.y >= 44.0
	)
	ok(btns_ok, "67_v13_touch_buttons_ge_44px")

	# v13 updated strings check
	var s_en: Dictionary = main.i18n.get_table("en")
	var s_tc: Dictionary = main.i18n.get_table("zh-Hant")
	var s_sc: Dictionary = main.i18n.get_table("zh-Hans")
	var s_ja: Dictionary = main.i18n.get_table("ja")
	ok(
		str(s_en["hint.dragging.touch"]).contains("stays in hand")
		and str(s_tc["hint.dragging.touch"]).contains("留在手上")
		and str(s_sc["hint.dragging.touch"]).contains("留在手上")
		and str(s_ja["hint.dragging.touch"]).contains("手元に残る")
		and str(s_en["guide.s2b"]).contains("CANCEL"),
		"68_v13_strings_111_copy"
	)

	# 69-72: Extra core & SFX & best-score-at-gameover checks
	ok(main.audio.sfx_bank.has("place") and main.audio.sfx_bank.has("largeboom") and main.audio.sfx_bank.has("chain_0"), "69_sfx_wav_bank_loaded")
	ok(main.ui.font_reg != null and main.ui.font_bold != null and main.ui.font_reg != ThemeDB.fallback_font, "70_noto_cjk_subset_font_loaded")

	# Best score updates ONLY at gameover
	var best_before: int = BlStorage.best_score(main.settings, BlConst.DIFF_EXPERT)
	main.start_new_game(BlConst.DIFF_EXPERT, null, 77)
	main.game.score = best_before + 500
	main._sync_all_ui()
	var best_midgame: int = BlStorage.best_score(main.settings, BlConst.DIFF_EXPERT)
	main.game.state = BlConst.STATE_GAME_OVER
	main.open_gameover_modal()
	var best_after_go: int = BlStorage.best_score(main.settings, BlConst.DIFF_EXPERT)
	ok(best_midgame == best_before and best_after_go == best_before + 500, "71_best_score_only_updated_at_gameover")

	# Cancel clears float visible
	main.start_new_game(BlConst.DIFF_NORMAL, null, 102)
	main.game.select_piece(0)
	main.sync_scene_now()
	var fv_drag: bool = main.get_drag_info()["floatVisible"]
	main.cancel_drag_ui()
	var fv_after: bool = main.get_drag_info()["floatVisible"]
	ok(fv_drag and not fv_after, "72_cancel_hides_float_piece")

	# 73-77: v1.1.0 Portrait phone + Font legibility + Safe area checks
	# 73: handheld orientation = 6 (Sensor)
	var orient_setting: int = int(ProjectSettings.get_setting("display/window/handheld/orientation", -1))
	var proj_txt: String = FileAccess.get_file_as_string("res://project.godot")
	ok(orient_setting == 6 and proj_txt.contains("window/handheld/orientation=6"), "73_handheld_orientation_sensor", "orient=%d" % orient_setting)

	# 74: Portrait phone 1080x2400 (logical 1920x4267) layout: board, HUD, tray non-overlapping
	main.ui.clear_safe_area_override()
	main.ui.ui_mode = "touch"
	main.start_new_game(BlConst.DIFF_NORMAL, null, 103)
	main.game.select_piece(0)
	main.ui.update_viewport_layout(1920.0, 4267.0)
	main._sync_all_ui()
	await _frames(2)
	var hh_pp: Vector2 = main.ui.measure_hud_heights()
	main.scene3d.resize(1920.0, 4267.0, hh_pp.x, hh_pp.y)
	var lay_pp: Dictionary = main.scene3d.get_layout()
	var top_rect_pp := [0.0, 0.0, 1920.0, hh_pp.x]
	var bot_rect_pp := [0.0, 4267.0 - hh_pp.y, 1920.0, hh_pp.y]
	var pp_ok: bool = (
		lay_pp["orient"] == "portrait"
		and _rect_in_vp(lay_pp["board"], 1920.0, 4267.0)
		and _rect_in_vp(lay_pp["tray"], 1920.0, 4267.0)
		and not _rect_overlap(lay_pp["board"], lay_pp["tray"])
		and not _rect_overlap(top_rect_pp, lay_pp["board"])
		and not _rect_overlap(top_rect_pp, lay_pp["tray"])
		and not _rect_overlap(bot_rect_pp, lay_pp["board"])
		and not _rect_overlap(bot_rect_pp, lay_pp["tray"])
		and float(lay_pp["board"][2]) >= 1920.0 * 0.85
	)
	ok(pp_ok, "74_portrait_phone_1080x2400_layout", "hh=%s board=%s tray=%s" % [str(hh_pp), str(lay_pp["board"]), str(lay_pp["tray"])])

	# 75: Portrait phone 1080x2400 font effective physical px >= 14 across all screens
	var phys_ratio: float = 1080.0 / 1920.0
	var min_pp_phys: float = 9999.0
	var worst_pp: String = ""
	var pp_screens := ["title", "custom", "guide", "game", "pause", "gameover"]
	for sc_name in pp_screens:
		if sc_name == "guide":
			main.open_guide()
		elif sc_name == "game":
			main.start_new_game(BlConst.DIFF_NORMAL, null, 104)
			main.fx["onboarding"] = true
			main.fx["chain_big"] = "CHAIN x2"
			main.fx["chain_sub"] = "WAVE 1/2"
			main.fx["chain_hold_until"] = float(main.fx["time_ms"]) + 5000.0
			main.ui.show_toast()
		elif sc_name == "pause":
			main.open_pause_modal()
			main.ui.ask_destructive("restart")
		elif sc_name == "gameover":
			main.ui.hide_confirm_bar()
			main.game.state = BlConst.STATE_GAME_OVER
			main.open_gameover_modal()
		else:
			main.show_screen(sc_name)
		main.ui.update_viewport_layout(1920.0, 4267.0)
		main._sync_all_ui()
		await _frames(1)
		for entry in main.ui.collect_visible_font_sizes():
			var eff_px: float = float(entry["size"]) * phys_ratio
			if eff_px < min_pp_phys:
				min_pp_phys = eff_px
				worst_pp = "%s:%s(%s)=%d->%.1fpx" % [sc_name, str(entry["type"]), str(entry["text"]), int(entry["size"]), eff_px]
	main.ui.hide_toast()
	ok(min_pp_phys >= 14.0, "75_portrait_phone_font_min_px", "min=%.2fpx (%s)" % [min_pp_phys, worst_pp])

	# 76: Landscape 1920x1080 minimum font size >= 16 across all screens
	var min_ls_fs: int = 9999
	var worst_ls: String = ""
	for sc_name in pp_screens:
		if sc_name == "guide":
			main.open_guide()
		elif sc_name == "game":
			main.start_new_game(BlConst.DIFF_NORMAL, null, 105)
			main.fx["onboarding"] = true
			main.fx["chain_big"] = "CHAIN x2"
			main.fx["chain_sub"] = "WAVE 1/2"
			main.fx["chain_hold_until"] = float(main.fx["time_ms"]) + 5000.0
			main.ui.show_toast()
		elif sc_name == "pause":
			main.open_pause_modal()
			main.ui.ask_destructive("restart")
		elif sc_name == "gameover":
			main.ui.hide_confirm_bar()
			main.game.state = BlConst.STATE_GAME_OVER
			main.open_gameover_modal()
		else:
			main.show_screen(sc_name)
		main.ui.update_viewport_layout(1920.0, 1080.0)
		main._sync_all_ui()
		await _frames(1)
		for entry in main.ui.collect_visible_font_sizes():
			var fsz: int = int(entry["size"])
			if fsz < min_ls_fs:
				min_ls_fs = fsz
				worst_ls = "%s:%s(%s)=%d" % [sc_name, str(entry["type"]), str(entry["text"]), fsz]
	main.ui.hide_toast()
	ok(min_ls_fs >= 16, "76_landscape_font_min_px", "min=%d (%s)" % [min_ls_fs, worst_ls])

	# 77: Safe area margin injection (e.g. top 96px cutout, bottom 64px gesture bar on 1080x2400)
	main.start_new_game(BlConst.DIFF_NORMAL, null, 106)
	main.ui.set_safe_area_override(Rect2i(0, 96, 1080, 2240), Vector2i(1080, 2400))
	main.ui.update_viewport_layout(1920.0, 4267.0)
	await _frames(2)
	var expected_top_logical: float = 96.0 * (4267.0 / 2400.0)
	var expected_bot_logical: float = 64.0 * (4267.0 / 2400.0)
	var hh_sa: Vector2 = main.ui.measure_hud_heights()
	main.scene3d.resize(1920.0, 4267.0, hh_sa.x, hh_sa.y)
	var lay_sa: Dictionary = main.scene3d.get_layout()
	var sa_applied: bool = (
		main.ui.hud_top_bar.offset_top >= expected_top_logical - 1.0
		and absf(main.ui.hud_bot_bar.offset_bottom) >= expected_bot_logical - 1.0
		and float(lay_sa["board"][1]) >= hh_sa.x
		and (float(lay_sa["tray"][1]) + float(lay_sa["tray"][3])) <= (4267.0 - hh_sa.y)
	)
	main.ui.clear_safe_area_override()
	main.ui.update_viewport_layout(1920.0, 1080.0)
	var desktop_zero: bool = float(main.ui.safe_margins["top"]) == 0.0 and float(main.ui.safe_margins["bottom"]) == 0.0
	ok(sa_applied and desktop_zero, "77_safe_area_margin", "top_off=%.1f bot_off=%.1f hh=%s board_y=%s" % [main.ui.hud_top_bar.offset_top, main.ui.hud_bot_bar.offset_bottom, str(hh_sa), str(lay_sa["board"][1])])

	print("SELFTEST %d/%d (fails=%d)" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)
