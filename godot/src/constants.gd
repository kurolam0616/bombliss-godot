class_name BlConst
extends RefCounted

const VERSION := "1.0.0"
const BOARD_ROWS := 10
const BOARD_COLS := 10

const CELL_EMPTY := 0
const CELL_BLOCK := 1
const CELL_BOMB := 2
const CELL_LARGE_BOMB := 3

const DIFF_CASUAL := "casual"
const DIFF_NORMAL := "normal"
const DIFF_EXPERT := "expert"
const DIFF_CUSTOM := "custom"
const ALL_DIFFICULTIES: Array[String] = [DIFF_CASUAL, DIFF_NORMAL, DIFF_EXPERT, DIFF_CUSTOM]

const CASUAL_LATE_TURN := 20
const ALL_BOMB_INTERVAL := 8
const CUSTOM_BOMB_INTERVAL_OPTIONS: Array[int] = [0, 5, 8, 10, 12]

const STATE_IDLE := "idle"
const STATE_DRAGGING := "dragging"
const STATE_EXPLODING := "exploding"
const STATE_GAME_OVER := "game_over"

# Presentation & feel constants (from RULES.md §10 / Bombliss-3D.html)
const WAVE_MS_CURVE: Array[int] = [340, 250, 210, 190, 170, 160, 150, 140, 130, 120]
const WAVE_MIN_DWELL_MS := 90.0
const INPUT_BUFFER_MS := 220.0
const MOVE_REPEAT_MS := 180.0
const POP_MS := 160.0
const CLEAR_MS := 220.0
const SCORE_ROLL_MS := 260.0
const CHAIN_LABEL_HOLD_MS := 380.0
const MERGE_ANIM_MS := 380.0
const BIG_BOMB_BANNER_MS := 600.0
const TOUCH_LIFT_CELLS := 2.0
const TOUCH_LIFT_MIN_PX := 56.0
const TOUCH_BOARD_TOL := 0.6
const MOUSE_BOARD_TOL := 0.25

# Palette (matches C in constants.ts & Bombliss-3D.html CSS)
const COL_BG := Color(0.043137, 0.043137, 0.101961, 1.0)         # #0b0b1a
const COL_BG2 := Color(0.078431, 0.078431, 0.188235, 1.0)        # #141430
const COL_PANEL := Color(0.062745, 0.062745, 0.156863, 0.90)     # rgba(16,16,40,0.9)
const COL_FG := Color(0.847059, 0.847059, 0.909804, 1.0)         # #d8d8e8
const COL_DIM := Color(0.572549, 0.572549, 0.682353, 1.0)        # #9292ae
const COL_ACC := Color(1.0, 0.419608, 0.207843, 1.0)             # #ff6b35
const COL_BLUE := Color(0.356863, 0.552941, 0.937255, 1.0)       # #5b8def
const COL_RED := Color(0.878431, 0.250980, 0.250980, 1.0)        # #e04040
const COL_PURPLE := Color(0.690196, 0.250980, 0.878431, 1.0)     # #b040e0
const COL_GOLD := Color(1.0, 0.843137, 0.0, 1.0)                 # #ffd700
const COL_GREEN := Color(0.282353, 0.898039, 0.580392, 1.0)      # #48e594
const COL_GHOST_OK := Color(0.0, 0.862745, 0.392157, 0.48)       # #00dc64
const COL_GHOST_NO := Color(0.862745, 0.0, 0.0, 0.48)            # #dc0000
const COL_BORDER := Color(0.572549, 0.572549, 0.682353, 0.30)


static func wave_ms(w: int) -> float:
	if w < 0:
		return float(WAVE_MS_CURVE[0])
	if w >= WAVE_MS_CURVE.size():
		return float(WAVE_MS_CURVE[WAVE_MS_CURVE.size() - 1])
	return float(WAVE_MS_CURVE[w])


static func fmt_score(n: int) -> String:
	var neg: bool = n < 0
	var s: String = str(abs(n))
	var out: String = ""
	var length: int = s.length()
	for i in range(length):
		if i > 0 and (length - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" + out) if neg else out
