extends SceneTree
## Replay all traces from ref/parity_expected_v12.json and dump JSON for exact field-by-field parity comparison.
## Usage: godot --headless --path . --script tests/parity_dump.gd -- <expected.json> <out.json>


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Usage: -- <expected.json> <out.json>")
		quit(2)
		return
	var in_path: String = args[0]
	var out_path: String = args[1]

	var f := FileAccess.open(in_path, FileAccess.READ)
	if f == null:
		printerr("Cannot open input: ", in_path)
		quit(2)
		return
	var expected = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(expected) != TYPE_DICTIONARY:
		printerr("Invalid JSON in ", in_path)
		quit(2)
		return

	BlPieces.ensure_init()
	var groups_meta: Array = []
	for g in BlPieces.PIECE_GROUPS:
		groups_meta.append([g["label"], g["pieces"].size()])

	var expert_pool: Array = BlPieces.get_pool(BlConst.DIFF_EXPERT)
	var expert_names: Dictionary = {}
	for d in expert_pool:
		expert_names[d["name"]] = true

	var cust_intervals: Array = []
	for v in BlConst.CUSTOM_BOMB_INTERVAL_OPTIONS:
		cust_intervals.append(v)

	var meta: Dictionary = {
		"shapes": BlPieces.ALL_PIECES.size(),
		"groups": groups_meta,
		"casual": BlPieces.CASUAL_POOL.size(),
		"casualLate": BlPieces.CASUAL_LATE_POOL.size(),
		"casualLateTurn": BlConst.CASUAL_LATE_TURN,
		"normal": BlPieces.NORMAL_POOL.size(),
		"normalBombs": BlPieces.NORMAL_BOMBS.size(),
		"expert": expert_pool.size(),
		"expertShapes": expert_names.size(),
		"allBombInterval": BlConst.ALL_BOMB_INTERVAL,
		"customIntervals": cust_intervals,
		"customDefault": BlPieces.default_custom_config().selected_pieces.size(),
	}

	var rng1 := DetRng.new(1)
	var rng5: Array = [rng1.next(), rng1.next(), rng1.next(), rng1.next(), rng1.next()]

	var out_traces: Array = []
	for tr in expected["traces"]:
		var diff: String = str(tr["difficulty"])
		var seed_val: int = int(tr["seed"])
		var actions: Array = tr["actions"]
		var game := BlGame.new(diff, null, DetRng.new(seed_val))
		var snaps: Array = [game.snapshot()]
		for act in actions:
			var kind: String = str(act[0])
			if kind == "pick":
				game.select_piece(int(act[1]))
			elif kind == "moveTo":
				game.set_cursor(int(act[1]), int(act[2]))
			elif kind == "place":
				game.place_piece()
			elif kind == "wave":
				game.advance_wave()
			else:
				printerr("Unknown action: ", act)
				quit(3)
				return
			snaps.append(game.snapshot())
		out_traces.append({
			"difficulty": diff,
			"seed": seed_val,
			"actions": actions,
			"snaps": snaps,
		})

	var out := {
		"version": "1.2",
		"meta": meta,
		"rng5": rng5,
		"traces": out_traces,
	}
	var wf := FileAccess.open(out_path, FileAccess.WRITE)
	if wf == null:
		printerr("Cannot write output: ", out_path)
		quit(2)
		return
	wf.store_string(JSON.stringify(out))
	wf.close()
	print("[parity_dump] wrote ", out_traces.size(), " traces -> ", out_path)
	quit(0)
