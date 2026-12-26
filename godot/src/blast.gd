class_name BlBlast
extends RefCounted
## Blast patterns + BFS chain resolver — ported 1:1 from pack/core/blast.ts.


class ChainStep extends RefCounted:
	var wave: int = 0
	var bomb_cells: Array = []   # Array of [r, c]
	var blast_cells: Array = []  # Array of [r, c]
	var is_large_wave: bool = false

	func _init(p_wave: int, p_bombs: Array, p_cells: Array, p_large: bool) -> void:
		wave = p_wave
		bomb_cells = p_bombs
		blast_cells = p_cells
		is_large_wave = p_large


class ExplosionResult extends RefCounted:
	var total_filled: int = 0
	var blast_type: String = ""
	var chain_steps: Array[ChainStep] = []
	var large_bombs: Array = []

	func _init(p_total: int, p_type: String, p_steps: Array[ChainStep], p_large: Array) -> void:
		total_filled = p_total
		blast_type = p_type
		chain_steps = p_steps
		large_bombs = p_large


static func range_2d(r_start: int, r_end: int, c_start: int, c_end: int) -> Array:
	var out: Array = []
	for r in range(r_start, r_end):
		for c in range(c_start, c_end):
			out.append([r, c])
	return out


static func blast_offsets(total: int) -> Array:
	if total == 1:
		return [[0, 0], [-1, 0], [1, 0], [0, -1], [0, 1]]
	if total == 2:
		var offs: Array = [[0, 0]]
		for d in [-2, -1, 1, 2]:
			offs.append([d, 0])
			offs.append([0, d])
		return offs
	if total == 3:
		return range_2d(-2, 3, -2, 3)
	if total == 4:
		return range_2d(-3, 4, -3, 4)
	return range_2d(-4, 5, -4, 5)


static func large_bomb_offsets() -> Array:
	return range_2d(-3, 4, -3, 4)


static func blast_type_name(total: int) -> String:
	if total == 1:
		return "Cross"
	if total == 2:
		return "Cross+"
	if total == 3:
		return "5x5"
	if total == 4:
		return "7x7"
	return "9x9"


static func resolve(grid: BlGrid) -> ExplosionResult:
	var large_bombs: Array = grid.merge_large_bombs()
	var f_rows: Array[int] = grid.filled_rows()
	var f_cols: Array[int] = grid.filled_cols()
	var total: int = f_rows.size() + f_cols.size()
	if total == 0:
		grid.undo_large_bombs(large_bombs)
		return null

	var initial_bombs: Array = grid.bombs_in_rc(f_rows, f_cols)
	if initial_bombs.is_empty():
		grid.undo_large_bombs(large_bombs)
		return null

	var chain_steps: Array[ChainStep] = []
	var all_exploded: Dictionary = {}
	var current_layer: Array = initial_bombs

	while not current_layer.is_empty():
		var wave_bombs: Array = []
		var wave_cells: Dictionary = {}  # key "r,c" -> [r, c], insertion-ordered
		var is_large: bool = false

		for b_pos in current_layer:
			var br: int = int(b_pos[0])
			var bc: int = int(b_pos[1])
			var key: String = "%d,%d" % [br, bc]
			if all_exploded.has(key):
				continue
			all_exploded[key] = true
			wave_bombs.append([br, bc])

			var is_large_cell: bool = grid.get_cell(br, bc) == BlConst.CELL_LARGE_BOMB
			var offsets: Array = large_bomb_offsets() if is_large_cell else blast_offsets(total)
			if is_large_cell:
				is_large = true

			for off in offsets:
				var gr: int = br + int(off[0])
				var gc: int = bc + int(off[1])
				if gr >= 0 and gr < BlConst.BOARD_ROWS and gc >= 0 and gc < BlConst.BOARD_COLS:
					wave_cells["%d,%d" % [gr, gc]] = [gr, gc]

		if wave_bombs.is_empty():
			break

		var blast_list: Array = []
		for cell in wave_cells.values():
			blast_list.append(cell)

		chain_steps.append(ChainStep.new(chain_steps.size(), wave_bombs, blast_list, is_large))

		var next_layer: Array = []
		for cell in blast_list:
			var r: int = int(cell[0])
			var c: int = int(cell[1])
			var key: String = "%d,%d" % [r, c]
			if all_exploded.has(key):
				continue
			var v: int = grid.get_cell(r, c)
			if v == BlConst.CELL_BOMB or v == BlConst.CELL_LARGE_BOMB:
				next_layer.append([r, c])
		current_layer = next_layer

	return ExplosionResult.new(total, blast_type_name(total), chain_steps, large_bombs)
