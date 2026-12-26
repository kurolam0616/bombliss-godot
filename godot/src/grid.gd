class_name BlGrid
extends RefCounted
## 10x10 board — ported 1:1 from pack/core/grid.ts.

var data: Array = []  # Array[Array[int]] 10x10


func _init() -> void:
	data = []
	for _r in range(BlConst.BOARD_ROWS):
		var row: Array = []
		for _c in range(BlConst.BOARD_COLS):
			row.append(BlConst.CELL_EMPTY)
		data.append(row)


func get_cell(r: int, c: int) -> int:
	return int(data[r][c])


func set_cell(r: int, c: int, val: int) -> void:
	data[r][c] = val


func can_place(blocks: Array, r: int, c: int) -> bool:
	for b in blocks:
		var gr: int = r + int(b[0])
		var gc: int = c + int(b[1])
		if gr < 0 or gr >= BlConst.BOARD_ROWS or gc < 0 or gc >= BlConst.BOARD_COLS:
			return false
		if int(data[gr][gc]) != BlConst.CELL_EMPTY:
			return false
	return true


func place(piece: BlPieces.Piece, r: int, c: int) -> void:
	for i in range(piece.blocks.size()):
		var b: Array = piece.blocks[i]
		data[r + int(b[0])][c + int(b[1])] = BlConst.CELL_BOMB if piece.bombs[i] == 1 else BlConst.CELL_BLOCK


func filled_rows() -> Array[int]:
	var rows: Array[int] = []
	for r in range(BlConst.BOARD_ROWS):
		var row: Array = data[r]
		var full: bool = true
		for c in range(BlConst.BOARD_COLS):
			if int(row[c]) == BlConst.CELL_EMPTY:
				full = false
				break
		if full:
			rows.append(r)
	return rows


func filled_cols() -> Array[int]:
	var cols: Array[int] = []
	for c in range(BlConst.BOARD_COLS):
		var full: bool = true
		for r in range(BlConst.BOARD_ROWS):
			if int(data[r][c]) == BlConst.CELL_EMPTY:
				full = false
				break
		if full:
			cols.append(c)
	return cols


func bombs_in_rc(row_list: Array[int], col_list: Array[int]) -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for r in row_list:
		for c in range(BlConst.BOARD_COLS):
			var v: int = int(data[r][c])
			if v == BlConst.CELL_BOMB or v == BlConst.CELL_LARGE_BOMB:
				var key: String = "%d,%d" % [r, c]
				if not seen.has(key):
					seen[key] = true
					out.append([r, c])
	for c in col_list:
		for r in range(BlConst.BOARD_ROWS):
			var v: int = int(data[r][c])
			if v == BlConst.CELL_BOMB or v == BlConst.CELL_LARGE_BOMB:
				var key: String = "%d,%d" % [r, c]
				if not seen.has(key):
					seen[key] = true
					out.append([r, c])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		return int(a[1]) < int(b[1])
	)
	return out


func merge_large_bombs() -> Array:
	var formed: Array = []
	for r in range(BlConst.BOARD_ROWS - 1):
		for c in range(BlConst.BOARD_COLS - 1):
			if (
				int(data[r][c]) == BlConst.CELL_BOMB
				and int(data[r][c + 1]) == BlConst.CELL_BOMB
				and int(data[r + 1][c]) == BlConst.CELL_BOMB
				and int(data[r + 1][c + 1]) == BlConst.CELL_BOMB
			):
				data[r][c] = BlConst.CELL_LARGE_BOMB
				data[r][c + 1] = BlConst.CELL_LARGE_BOMB
				data[r + 1][c] = BlConst.CELL_LARGE_BOMB
				data[r + 1][c + 1] = BlConst.CELL_LARGE_BOMB
				formed.append([r, c])
	return formed


func undo_large_bombs(positions: Array) -> void:
	for pos in positions:
		var r: int = int(pos[0])
		var c: int = int(pos[1])
		for d in [[0, 0], [0, 1], [1, 0], [1, 1]]:
			var cr: int = r + int(d[0])
			var cc: int = c + int(d[1])
			if cr < BlConst.BOARD_ROWS and cc < BlConst.BOARD_COLS and int(data[cr][cc]) == BlConst.CELL_LARGE_BOMB:
				data[cr][cc] = BlConst.CELL_BOMB


func count_val(val: int) -> int:
	var n: int = 0
	for row in data:
		for v in row:
			if int(v) == val:
				n += 1
	return n


func clone_grid() -> BlGrid:
	var g := BlGrid.new()
	for r in range(BlConst.BOARD_ROWS):
		for c in range(BlConst.BOARD_COLS):
			g.data[r][c] = int(data[r][c])
	return g
