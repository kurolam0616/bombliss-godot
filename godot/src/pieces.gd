class_name BlPieces
extends RefCounted
## Piece definitions, pools, and generators — ported 1:1 from pack/core/pieces.ts.


class Piece extends RefCounted:
	var name: String = ""
	var blocks: Array = []       # Array of [r, c]
	var bombs: Array[int] = []
	var is_bomb_piece: bool = false

	func _init(p_name: String, p_blocks: Array, p_bombs: Array = [], p_is_bomb_piece: bool = false) -> void:
		name = p_name
		blocks = []
		for b in p_blocks:
			blocks.append([int(b[0]), int(b[1])])
		bombs = []
		if p_bombs.size() > 0:
			for v in p_bombs:
				bombs.append(int(v))
		else:
			for _i in range(blocks.size()):
				bombs.append(0)
		is_bomb_piece = p_is_bomb_piece

	func bbox() -> Vector2i:
		var max_r: int = 0
		var max_c: int = 0
		for b in blocks:
			if int(b[0]) > max_r:
				max_r = int(b[0])
			if int(b[1]) > max_c:
				max_c = int(b[1])
		return Vector2i(max_c + 1, max_r + 1)


class CustomConfig extends RefCounted:
	var selected_pieces: Array[String] = []
	var bombs_per_piece: int = 1
	var bomb_piece_interval: int = BlConst.ALL_BOMB_INTERVAL

	func _init(p_selected: Array = [], p_bombs: int = 1, p_interval: int = BlConst.ALL_BOMB_INTERVAL) -> void:
		selected_pieces = []
		for s in p_selected:
			selected_pieces.append(String(s))
		bombs_per_piece = p_bombs
		bomb_piece_interval = p_interval

	func duplicate_cfg() -> CustomConfig:
		return CustomConfig.new(selected_pieces, bombs_per_piece, bomb_piece_interval)

	func to_dict() -> Dictionary:
		var arr: Array = []
		for s in selected_pieces:
			arr.append(s)
		return {
			"selectedPieces": arr,
			"bombsPerPiece": bombs_per_piece,
			"bombPieceInterval": bomb_piece_interval,
		}


static var _initialized: bool = false
static var P1: Array = []
static var P2: Array = []
static var P3: Array = []
static var P4: Array = []
static var P4_MORE: Array = []
static var P5_LINE: Array = []
static var P5_OTHER: Array = []
static var P5_MORE: Array = []
static var P6: Array = []
static var P6_MORE: Array = []
static var P9: Array = []

static var ALL_PIECES: Dictionary = {}
static var PIECE_GROUPS: Array = []
static var CASUAL_POOL: Array = []
static var CASUAL_LATE_POOL: Array = []
static var NORMAL_POOL: Array = []
static var NORMAL_BOMBS: Array = []
static var _hard_pool: Array = []


static func _def(p_name: String, p_blocks: Array) -> Dictionary:
	return {"name": p_name, "blocks": p_blocks}


static func ensure_init() -> void:
	if _initialized:
		return
	_initialized = true

	P1 = [
		_def("dot", [[0, 0]]),
	]
	P2 = [
		_def("h2", [[0, 0], [0, 1]]),
		_def("v2", [[0, 0], [1, 0]]),
	]
	P3 = [
		_def("h3", [[0, 0], [0, 1], [0, 2]]),
		_def("v3", [[0, 0], [1, 0], [2, 0]]),
		_def("L3", [[0, 0], [1, 0], [1, 1]]),
	]
	P4 = [
		_def("sq", [[0, 0], [0, 1], [1, 0], [1, 1]]),
		_def("h4", [[0, 0], [0, 1], [0, 2], [0, 3]]),
		_def("v4", [[0, 0], [1, 0], [2, 0], [3, 0]]),
		_def("L4", [[0, 0], [1, 0], [2, 0], [2, 1]]),
		_def("L4r", [[0, 0], [0, 1], [1, 0], [2, 0]]),
		_def("T4", [[0, 0], [0, 1], [0, 2], [1, 1]]),
		_def("S4", [[0, 1], [0, 2], [1, 0], [1, 1]]),
		_def("Z4", [[0, 0], [0, 1], [1, 1], [1, 2]]),
	]
	P5_LINE = [
		_def("h5", [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]]),
		_def("v5", [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0]]),
	]
	P5_OTHER = [
		_def("L5", [[0, 0], [0, 1], [1, 0], [2, 0], [2, 1]]),
		_def("L5r", [[0, 0], [0, 1], [1, 1], [2, 1], [2, 0]]),
		_def("X5", [[0, 1], [1, 0], [1, 1], [1, 2], [2, 1]]),
		_def("U5", [[0, 0], [0, 2], [1, 0], [1, 1], [1, 2]]),
		_def("W5", [[0, 0], [1, 0], [1, 1], [2, 1], [2, 2]]),
	]
	P6 = [
		_def("r23", [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2]]),
		_def("r32", [[0, 0], [0, 1], [1, 0], [1, 1], [2, 0], [2, 1]]),
	]
	P9 = [
		_def("sq9", [
			[0, 0], [0, 1], [0, 2],
			[1, 0], [1, 1], [1, 2],
			[2, 0], [2, 1], [2, 2],
		]),
	]
	P4_MORE = [
		_def("T4l", [[0, 0], [1, 0], [1, 1], [2, 0]]),
		_def("T4d", [[0, 1], [1, 0], [1, 1], [1, 2]]),
		_def("T4r", [[0, 1], [1, 0], [1, 1], [2, 1]]),
		_def("J4", [[0, 1], [1, 1], [2, 1], [2, 0]]),
		_def("J4r", [[0, 0], [0, 1], [1, 1], [2, 1]]),
		_def("S4v", [[0, 0], [1, 0], [1, 1], [2, 1]]),
		_def("Z4v", [[0, 1], [1, 0], [1, 1], [2, 0]]),
		_def("J4d", [[0, 0], [1, 0], [1, 1], [1, 2]]),
	]
	P5_MORE = [
		_def("V5", [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]]),
		_def("T5", [[0, 0], [0, 1], [0, 2], [1, 1], [2, 1]]),
		_def("P5", [[0, 0], [0, 1], [1, 0], [1, 1], [2, 0]]),
		_def("F5", [[0, 1], [0, 2], [1, 0], [1, 1], [2, 1]]),
		_def("N5", [[0, 0], [1, 0], [1, 1], [2, 1], [3, 1]]),
		_def("Y5", [[0, 0], [1, 0], [2, 0], [3, 0], [1, 1]]),
		_def("Z5", [[0, 0], [0, 1], [1, 1], [2, 1], [2, 2]]),
	]
	P6_MORE = [
		_def("h6", [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4], [0, 5]]),
		_def("v6", [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [5, 0]]),
		_def("L6", [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [4, 1]]),
	]

	PIECE_GROUPS = [
		{"label": "1-block", "pieces": P1},
		{"label": "2-block", "pieces": P2},
		{"label": "3-block", "pieces": P3},
		{"label": "4-block", "pieces": P4},
		{"label": "4-block more", "pieces": P4_MORE},
		{"label": "5-straight", "pieces": P5_LINE},
		{"label": "5-shape", "pieces": P5_OTHER},
		{"label": "5-shape more", "pieces": P5_MORE},
		{"label": "6-block", "pieces": P6},
		{"label": "6-block more", "pieces": P6_MORE},
		{"label": "9-block 3x3", "pieces": P9},
	]

	ALL_PIECES = {}
	for grp in PIECE_GROUPS:
		for d in grp["pieces"]:
			ALL_PIECES[d["name"]] = d

	CASUAL_POOL = []
	CASUAL_POOL.append_array(P1)
	CASUAL_POOL.append_array(P2)
	CASUAL_POOL.append_array(P3)
	CASUAL_POOL.append_array(P4)
	CASUAL_POOL.append_array(P5_LINE)
	CASUAL_POOL.append_array(P4_MORE)

	CASUAL_LATE_POOL = CASUAL_POOL.duplicate()
	CASUAL_LATE_POOL.append_array(P5_OTHER)

	NORMAL_POOL = []
	NORMAL_POOL.append_array(P1)
	NORMAL_POOL.append_array(P2)
	NORMAL_POOL.append_array(P3)
	NORMAL_POOL.append_array(P4)
	NORMAL_POOL.append_array(P5_LINE)
	NORMAL_POOL.append_array(P4_MORE)
	NORMAL_POOL.append_array(P5_OTHER)
	NORMAL_POOL.append_array(P6)
	NORMAL_POOL.append_array(P5_MORE)

	var sq := _def("sq", [[0, 0], [0, 1], [1, 0], [1, 1]])
	var l4 := _def("L4", [[0, 0], [1, 0], [2, 0], [2, 1]])
	var l4r := _def("L4r", [[0, 0], [0, 1], [1, 0], [2, 0]])
	var t4 := _def("T4", [[0, 0], [0, 1], [0, 2], [1, 1]])

	NORMAL_BOMBS = []
	NORMAL_BOMBS.append_array(P1)
	NORMAL_BOMBS.append_array(P2)
	NORMAL_BOMBS.append_array(P3)
	NORMAL_BOMBS.append(sq)
	NORMAL_BOMBS.append(l4)
	NORMAL_BOMBS.append(l4r)
	NORMAL_BOMBS.append(t4)
	NORMAL_BOMBS.append_array(P5_LINE)
	NORMAL_BOMBS.append_array(P5_OTHER)
	NORMAL_BOMBS.append_array(P4_MORE)
	NORMAL_BOMBS.append_array(P5_MORE)

	_hard_pool = []
	var weighted: Array = [
		[P2, 1], [P3, 2], [P4, 3], [P4_MORE, 2], [P5_LINE, 4],
		[P5_OTHER, 6], [P5_MORE, 6], [P6, 8], [P6_MORE, 5], [P9, 6],
	]
	for pair in weighted:
		var group: Array = pair[0]
		var w: int = int(pair[1])
		for entry in group:
			for _k in range(w):
				_hard_pool.append(entry)


static func get_pool(difficulty: String, turn_count: int = 0) -> Array:
	ensure_init()
	if difficulty == BlConst.DIFF_CASUAL:
		return CASUAL_LATE_POOL if turn_count >= BlConst.CASUAL_LATE_TURN else CASUAL_POOL
	if difficulty == BlConst.DIFF_EXPERT:
		return _hard_pool
	return NORMAL_POOL


static func _add_bombs(n: int, min_bombs: int, max_bombs: int, rng: DetRng) -> Array[int]:
	var bombs: Array[int] = []
	for _i in range(n):
		bombs.append(0)
	var n_bombs: int = rng.randint(min_bombs, max_bombs)
	if n_bombs > 0:
		var idx: Array = []
		for i in range(n):
			idx.append(i)
		rng.shuffle(idx)
		for k in range(mini(n_bombs, n)):
			bombs[int(idx[k])] = 1
	return bombs


static func generate_piece(difficulty: String, pool: Array = [], rng: DetRng = null) -> Piece:
	ensure_init()
	var r: DetRng = rng if rng != null else DetRng.new(Time.get_ticks_usec() & 0xFFFFFFFF)
	var p: Array = pool if pool.size() > 0 else get_pool(difficulty)
	var d: Dictionary = p[r.randrange(p.size())]
	var blks: Array = d["blocks"]
	var n: int = blks.size()
	var min_b: int = 1 if difficulty == BlConst.DIFF_CASUAL else 0
	var max_b: int = mini(2, n) if difficulty == BlConst.DIFF_CASUAL else 1
	return Piece.new(d["name"], blks, _add_bombs(n, min_b, max_b, r), false)


static func generate_3_pieces(difficulty: String, rng: DetRng = null, turn_count: int = 0) -> Array[Piece]:
	ensure_init()
	var r: DetRng = rng if rng != null else DetRng.new(Time.get_ticks_usec() & 0xFFFFFFFF)
	var pieces: Array[Piece] = []
	for _i in range(3):
		if difficulty == BlConst.DIFF_CASUAL:
			pieces.append(generate_piece(BlConst.DIFF_CASUAL, get_pool(BlConst.DIFF_CASUAL, turn_count), r))
		elif difficulty == BlConst.DIFF_NORMAL:
			var pool: Array = NORMAL_BOMBS if r.random() < 0.4 else NORMAL_POOL
			pieces.append(generate_piece(BlConst.DIFF_NORMAL, pool, r))
		else:
			pieces.append(generate_piece(BlConst.DIFF_EXPERT, [], r))
	return pieces


static func default_custom_config() -> CustomConfig:
	ensure_init()
	var names: Array = []
	for d in NORMAL_POOL:
		names.append(d["name"])
	return CustomConfig.new(names, 1, BlConst.ALL_BOMB_INTERVAL)


static func _build_custom_pool(config: CustomConfig) -> Array:
	ensure_init()
	var pool: Array = []
	for p_name in config.selected_pieces:
		if ALL_PIECES.has(p_name):
			pool.append(ALL_PIECES[p_name])
	return pool


static func generate_custom_piece(config: CustomConfig, rng: DetRng = null) -> Piece:
	ensure_init()
	var r: DetRng = rng if rng != null else DetRng.new(Time.get_ticks_usec() & 0xFFFFFFFF)
	var pool: Array = _build_custom_pool(config)
	if pool.is_empty():
		return Piece.new("dot", [[0, 0]], [1], false)
	var d: Dictionary = pool[r.randrange(pool.size())]
	var blks: Array = d["blocks"]
	var n: int = blks.size()
	var bp: int = config.bombs_per_piece
	var min_b: int = 0
	var max_b: int = 0
	if bp == 1:
		max_b = 1
	elif bp >= 2:
		min_b = 1
		max_b = 2
	return Piece.new(d["name"], blks, _add_bombs(n, min_b, max_b, r), false)


static func generate_3_custom_pieces(config: CustomConfig, rng: DetRng = null) -> Array[Piece]:
	var r: DetRng = rng if rng != null else DetRng.new(Time.get_ticks_usec() & 0xFFFFFFFF)
	var out: Array[Piece] = [
		generate_custom_piece(config, r),
		generate_custom_piece(config, r),
		generate_custom_piece(config, r),
	]
	return out


static func make_all_bombs(piece: Piece) -> Piece:
	var all_b: Array[int] = []
	for _i in range(piece.blocks.size()):
		all_b.append(1)
	piece.bombs = all_b
	piece.is_bomb_piece = true
	return piece
