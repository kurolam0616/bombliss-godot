class_name BlGame
extends RefCounted
## Pure game state machine — ported 1:1 from pack/core/game.ts.

var difficulty: String = BlConst.DIFF_NORMAL
var custom_config: BlPieces.CustomConfig = null
var rng: DetRng = null
var grid: BlGrid = null

var pieces: Array[BlPieces.Piece] = []
var score: int = 0
var state: String = BlConst.STATE_IDLE

var dragged: BlPieces.Piece = null
var drag_idx: int = -1
var cursor_r: int = BlConst.BOARD_ROWS / 2
var cursor_c: int = BlConst.BOARD_COLS / 2
var cursor_active: bool = false
var selected_piece_idx: int = 0
var valid_pos: bool = false
var drag_r: int = BlConst.BOARD_ROWS / 2
var drag_c: int = BlConst.BOARD_COLS / 2

var chain: Array[BlBlast.ChainStep] = []
var current_wave: int = 0
var total_filled: int = 0
var blast_type: String = ""

var total_cleared: int = 0
var turn_count: int = 0
var bomb_count: int = 0
var max_chain: int = 0

var bomb_interval: int = BlConst.ALL_BOMB_INTERVAL
var bomb_piece_counter: int = BlConst.ALL_BOMB_INTERVAL
var last_merged: Array = []


func _init(
	p_difficulty: String = BlConst.DIFF_NORMAL,
	p_custom_config: BlPieces.CustomConfig = null,
	p_rng: DetRng = null
) -> void:
	BlPieces.ensure_init()
	difficulty = p_difficulty
	if difficulty == BlConst.DIFF_CUSTOM:
		custom_config = p_custom_config.duplicate_cfg() if p_custom_config != null else BlPieces.default_custom_config()
	else:
		custom_config = null
	rng = p_rng if p_rng != null else DetRng.new(Time.get_ticks_usec() & 0xFFFFFFFF)
	grid = BlGrid.new()
	bomb_interval = custom_config.bomb_piece_interval if custom_config != null else BlConst.ALL_BOMB_INTERVAL
	bomb_piece_counter = bomb_interval
	pieces = _gen_pieces()


func _effective_config() -> BlPieces.CustomConfig:
	return custom_config if custom_config != null else BlPieces.default_custom_config()


func _gen_pieces() -> Array[BlPieces.Piece]:
	if difficulty == BlConst.DIFF_CUSTOM:
		return BlPieces.generate_3_custom_pieces(_effective_config(), rng)
	return BlPieces.generate_3_pieces(difficulty, rng, turn_count)


func select_piece(idx: int) -> void:
	if idx < 0 or idx >= pieces.size():
		return
	dragged = pieces[idx]
	drag_idx = idx
	state = BlConst.STATE_DRAGGING
	cursor_active = true
	sync_drag()


func cycle_selection(direction: int) -> void:
	if pieces.is_empty():
		selected_piece_idx = -1
		return
	var n: int = pieces.size()
	selected_piece_idx = (((selected_piece_idx + direction) % n) + n) % n
	cursor_active = true


func select_current() -> void:
	if selected_piece_idx >= 0 and selected_piece_idx < pieces.size():
		select_piece(selected_piece_idx)


func move_cursor(dr: int, dc: int) -> void:
	cursor_r = clampi(cursor_r + dr, 0, BlConst.BOARD_ROWS - 1)
	cursor_c = clampi(cursor_c + dc, 0, BlConst.BOARD_COLS - 1)
	cursor_active = true
	if state == BlConst.STATE_DRAGGING:
		sync_drag()


func set_cursor(r: int, c: int) -> void:
	cursor_r = clampi(r, 0, BlConst.BOARD_ROWS - 1)
	cursor_c = clampi(c, 0, BlConst.BOARD_COLS - 1)
	cursor_active = true
	sync_drag()


func cancel_drag() -> void:
	state = BlConst.STATE_IDLE
	dragged = null
	drag_idx = -1


func place_piece() -> bool:
	if dragged == null or not valid_pos:
		state = BlConst.STATE_IDLE
		dragged = null
		drag_idx = -1
		return false

	grid.place(dragged, drag_r, drag_c)
	var bombs: int = 0
	for b in dragged.bombs:
		if b == 1:
			bombs += 1
	bomb_count += bombs

	if dragged.is_bomb_piece:
		bomb_piece_counter = bomb_interval
	elif bomb_piece_counter > 0:
		bomb_piece_counter -= 1

	pieces.remove_at(drag_idx)
	dragged = null
	drag_idx = -1
	turn_count += 1

	last_merged = grid.merge_large_bombs()

	var result: BlBlast.ExplosionResult = BlBlast.resolve(grid)
	if result != null:
		state = BlConst.STATE_EXPLODING
		chain = result.chain_steps
		current_wave = 0
		total_filled = result.total_filled
		blast_type = result.blast_type
		max_chain = maxi(max_chain, result.chain_steps.size())
	else:
		end_turn()
	return true


func advance_wave() -> void:
	if current_wave < chain.size():
		for cell in chain[current_wave].blast_cells:
			var r: int = int(cell[0])
			var c: int = int(cell[1])
			if grid.get_cell(r, c) != 0:
				grid.set_cell(r, c, 0)
				total_cleared += 1
				score += 1 * (1 + current_wave) + total_filled
		current_wave += 1
	if current_wave >= chain.size():
		end_turn()


func end_turn() -> void:
	while pieces.size() < 3:
		if bomb_interval > 0 and bomb_piece_counter == 0:
			var p: BlPieces.Piece
			if difficulty == BlConst.DIFF_CUSTOM:
				p = BlPieces.generate_custom_piece(_effective_config(), rng)
			else:
				p = BlPieces.generate_piece(difficulty, BlPieces.get_pool(difficulty, turn_count), rng)
			BlPieces.make_all_bombs(p)
			pieces.append(p)
		else:
			if difficulty == BlConst.DIFF_CUSTOM:
				pieces.append(BlPieces.generate_custom_piece(_effective_config(), rng))
			else:
				pieces.append(BlPieces.generate_piece(difficulty, BlPieces.get_pool(difficulty, turn_count), rng))
	state = BlConst.STATE_IDLE if can_fit_any() else BlConst.STATE_GAME_OVER


func can_fit_any() -> bool:
	for piece in pieces:
		for r in range(BlConst.BOARD_ROWS):
			for c in range(BlConst.BOARD_COLS):
				if grid.can_place(piece.blocks, r, c):
					return true
	return false


func sync_drag() -> void:
	drag_r = cursor_r
	drag_c = cursor_c
	if dragged != null:
		valid_pos = grid.can_place(dragged.blocks, drag_r, drag_c)


func get_state_summary() -> Dictionary:
	return {
		"score": score,
		"difficulty": difficulty,
		"piecesPlaced": turn_count,
		"bombsUsed": bomb_count,
		"maxChain": max_chain,
		"cellsCleared": total_cleared,
	}


func snapshot() -> Dictionary:
	var grid_copy: Array = []
	for r in range(BlConst.BOARD_ROWS):
		var row_copy: Array = []
		for c in range(BlConst.BOARD_COLS):
			row_copy.append(int(grid.data[r][c]))
		grid_copy.append(row_copy)

	var pieces_arr: Array = []
	for p in pieces:
		var blks: Array = []
		for b in p.blocks:
			blks.append([int(b[0]), int(b[1])])
		var bmbs: Array = []
		for bv in p.bombs:
			bmbs.append(int(bv))
		pieces_arr.append({
			"name": p.name,
			"blocks": blks,
			"bombs": bmbs,
			"all": p.is_bomb_piece,
		})

	var chain_arr: Array = []
	for s in chain:
		var b_arr: Array = []
		for bp in s.bomb_cells:
			b_arr.append([int(bp[0]), int(bp[1])])
		var c_arr: Array = []
		for cp in s.blast_cells:
			c_arr.append([int(cp[0]), int(cp[1])])
		chain_arr.append({
			"wave": s.wave,
			"bombs": b_arr,
			"cells": c_arr,
			"large": s.is_large_wave,
		})

	return {
		"state": state,
		"score": score,
		"grid": grid_copy,
		"cursor": [cursor_r, cursor_c],
		"selected": selected_piece_idx,
		"dragIdx": drag_idx,
		"dragPos": [drag_r, drag_c],
		"validPos": valid_pos,
		"pieces": pieces_arr,
		"chain": chain_arr,
		"wave": current_wave,
		"totalFilled": total_filled,
		"blastType": blast_type,
		"counter": bomb_piece_counter,
		"interval": bomb_interval,
		"turns": turn_count,
		"bombs": bomb_count,
		"cleared": total_cleared,
		"maxChain": max_chain,
		"rngState": rng.s,
	}
