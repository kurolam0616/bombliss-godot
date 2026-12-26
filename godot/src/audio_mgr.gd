class_name BlAudio
extends Node
## BGM (embedded bgm.mp3 seamless loop) + procedural AudioStreamWAV SFX matching Bombliss-3D.html WebAudio synth.

const BGM_PATH := "res://assets/bgm.mp3"
const BGM_BASE_VOL := 0.32
const BGM_DUCK_FACTOR := 0.35
const SAMPLE_RATE := 22050
const SFX_POOL_SIZE := 6

var bgm_player: AudioStreamPlayer = null
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_bank: Dictionary = {}
var sfx_cursor: int = 0

var muted: bool = false
var bgm_enabled: bool = true
var bgm_ducked: bool = false
var bgm_duration: float = 0.0
var _sfx_rng_state: int = 2463534242


func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BgmPlayer"
	add_child(bgm_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		sfx_players.append(p)

	_load_bgm()
	_bake_sfx()
	_apply_bgm_volume()


func _load_bgm() -> void:
	if not ResourceLoader.exists(BGM_PATH):
		push_warning("BlAudio: BGM not found at " + BGM_PATH)
		return
	var stream = load(BGM_PATH)
	if stream == null:
		push_warning("BlAudio: failed to load BGM")
		return
	if stream is AudioStreamMP3:
		stream.loop = true
		bgm_duration = stream.get_length()
	else:
		bgm_duration = stream.get_length()
	bgm_player.stream = stream


func start_bgm_if_enabled() -> void:
	if bgm_player == null or bgm_player.stream == null:
		return
	_apply_bgm_volume()
	if bgm_enabled:
		if not bgm_player.playing:
			bgm_player.play()
	else:
		if bgm_player.playing:
			bgm_player.stop()


func set_bgm_enabled(enabled: bool) -> void:
	bgm_enabled = enabled
	start_bgm_if_enabled()


func set_bgm_ducked(ducked: bool) -> void:
	bgm_ducked = ducked
	_apply_bgm_volume()


func _apply_bgm_volume() -> void:
	if bgm_player == null:
		return
	var lin: float = BGM_BASE_VOL * (BGM_DUCK_FACTOR if bgm_ducked else 1.0)
	bgm_player.volume_db = linear_to_db(maxf(0.0001, lin))


func get_bgm_status() -> Dictionary:
	var lin: float = BGM_BASE_VOL * (BGM_DUCK_FACTOR if bgm_ducked else 1.0)
	return {
		"enabled": bgm_enabled,
		"playing": bgm_player != null and bgm_player.playing,
		"volume": lin,
		"currentTime": bgm_player.get_playback_position() if (bgm_player != null and bgm_player.playing) else 0.0,
		"duration": bgm_duration,
		"muted": false,
	}


func set_muted(m: bool) -> void:
	muted = m


func play_sfx(sfx_name: String) -> void:
	if muted:
		return
	if not sfx_bank.has(sfx_name):
		return
	if sfx_players.is_empty():
		return
	var p: AudioStreamPlayer = sfx_players[sfx_cursor]
	sfx_cursor = (sfx_cursor + 1) % sfx_players.size()
	p.stream = sfx_bank[sfx_name]
	p.volume_db = 0.0
	p.play()


func play_chain_explode(wave: int) -> void:
	var idx: int = clampi(wave, 0, 8)
	play_sfx("chain_%d" % idx)


# ── Procedural WAV synthesis (mirrors WebAudio synth in Bombliss-3D.html) ──

func _next_noise() -> float:
	var x: int = _sfx_rng_state
	x = (x ^ ((x << 13) & 0xFFFFFFFF)) & 0xFFFFFFFF
	x = (x ^ (x >> 17)) & 0xFFFFFFFF
	x = (x ^ ((x << 5) & 0xFFFFFFFF)) & 0xFFFFFFFF
	_sfx_rng_state = x
	return (float(x) / 2147483648.0) - 1.0


func _sample_wave(wave_type: String, phase: float) -> float:
	var frac: float = phase - floor(phase)
	if wave_type == "sine":
		return sin(frac * TAU)
	if wave_type == "triangle":
		return 1.0 - 4.0 * absf(frac - 0.5)
	if wave_type == "sawtooth":
		return 2.0 * frac - 1.0
	if wave_type == "square":
		return 1.0 if frac < 0.5 else -1.0
	return sin(frac * TAU)


func _mix_tone(buf: PackedFloat32Array, freq: float, dur: float, wave_type: String, vol: float, freq_end: float = 0.0, delay: float = 0.0) -> void:
	var start_idx: int = int(delay * SAMPLE_RATE)
	var count: int = int(dur * SAMPLE_RATE)
	if count <= 0:
		return
	var phase: float = 0.0
	var f0: float = maxf(20.0, freq)
	var f1: float = maxf(20.0, freq_end) if freq_end > 0.0 else f0
	var attack_s: float = minf(0.01, dur * 0.25)
	for i in range(count):
		var idx: int = start_idx + i
		if idx >= buf.size():
			break
		var t: float = float(i) / float(SAMPLE_RATE)
		var k: float = float(i) / float(count)
		var f: float = f0 * pow(f1 / f0, k)
		phase += f / float(SAMPLE_RATE)
		var env: float
		if t < attack_s:
			env = t / maxf(0.0001, attack_s)
		else:
			var rem: float = (t - attack_s) / maxf(0.0001, dur - attack_s)
			env = pow(0.001, clampf(rem, 0.0, 1.0))
		buf[idx] += _sample_wave(wave_type, phase) * vol * env


func _mix_noise(buf: PackedFloat32Array, dur: float, vol: float, cutoff: float = 900.0, delay: float = 0.0) -> void:
	var start_idx: int = int(delay * SAMPLE_RATE)
	var count: int = int(dur * SAMPLE_RATE)
	if count <= 0:
		return
	var rc: float = 1.0 / (TAU * maxf(60.0, cutoff))
	var dt: float = 1.0 / float(SAMPLE_RATE)
	var alpha: float = dt / (rc + dt)
	var lp: float = 0.0
	for i in range(count):
		var idx: int = start_idx + i
		if idx >= buf.size():
			break
		var k: float = float(i) / float(count)
		var raw: float = _next_noise() * (1.0 - k)
		lp = lp + alpha * (raw - lp)
		var env: float = pow(0.005, k)
		buf[idx] += lp * vol * env * 2.2


func _make_wav(total_dur: float, layers: Array) -> AudioStreamWAV:
	var n: int = maxi(1, int(ceil((total_dur + 0.02) * SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	for layer in layers:
		var kind: String = layer[0]
		if kind == "tone":
			_mix_tone(buf, float(layer[1]), float(layer[2]), str(layer[3]), float(layer[4]), float(layer[5]), float(layer[6]))
		elif kind == "noise":
			_mix_noise(buf, float(layer[1]), float(layer[2]), float(layer[3]), float(layer[4]))

	var pcm := PackedByteArray()
	pcm.resize(n * 2)
	for i in range(n):
		var s: int = clampi(int(round(clampf(buf[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		pcm[i * 2] = s & 0xFF
		pcm[i * 2 + 1] = (s >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


func _bake_sfx() -> void:
	sfx_bank["menu_move"] = _make_wav(0.06, [
		["tone", 420.0, 0.045, "triangle", 0.14, 520.0, 0.0],
	])
	sfx_bank["confirm"] = _make_wav(0.15, [
		["tone", 520.0, 0.07, "triangle", 0.20, 740.0, 0.0],
		["tone", 780.0, 0.09, "sine", 0.15, 880.0, 0.04],
	])
	sfx_bank["cancel"] = _make_wav(0.10, [
		["tone", 340.0, 0.08, "triangle", 0.18, 210.0, 0.0],
	])
	sfx_bank["place"] = _make_wav(0.10, [
		["tone", 190.0, 0.08, "triangle", 0.28, 110.0, 0.0],
		["tone", 380.0, 0.04, "sine", 0.14, 260.0, 0.0],
	])
	sfx_bank["pause"] = _make_wav(0.20, [
		["tone", 440.0, 0.07, "sine", 0.18, 0.0, 0.0],
		["tone", 330.0, 0.10, "sine", 0.18, 0.0, 0.07],
	])
	sfx_bank["bomb_warn"] = _make_wav(0.24, [
		["tone", 660.0, 0.08, "square", 0.12, 880.0, 0.0],
		["tone", 880.0, 0.12, "triangle", 0.16, 1040.0, 0.08],
	])
	sfx_bank["largeboom"] = _make_wav(0.42, [
		["tone", 110.0, 0.36, "sawtooth", 0.30, 34.0, 0.0],
		["tone", 220.0, 0.28, "triangle", 0.24, 65.0, 0.0],
		["noise", 0.32, 0.34, 650.0, 0.0],
	])
	sfx_bank["gameover"] = _make_wav(0.66, [
		["tone", 360.0, 0.16, "triangle", 0.22, 300.0, 0.0],
		["tone", 280.0, 0.18, "triangle", 0.22, 220.0, 0.14],
		["tone", 200.0, 0.32, "sine", 0.24, 140.0, 0.30],
	])
	sfx_bank["newbest"] = _make_wav(0.58, [
		["tone", 523.0, 0.10, "triangle", 0.20, 0.0, 0.0],
		["tone", 659.0, 0.10, "triangle", 0.20, 0.0, 0.09],
		["tone", 784.0, 0.12, "triangle", 0.22, 0.0, 0.18],
		["tone", 1046.0, 0.26, "sine", 0.26, 0.0, 0.28],
	])
	for w in range(9):
		var pitch: float = 1.0 + float(w) * 0.14
		sfx_bank["chain_%d" % w] = _make_wav(0.24, [
			["tone", 150.0 * pitch, 0.20, "sawtooth", 0.24, 52.0, 0.0],
			["tone", 420.0 * pitch, 0.15, "triangle", 0.20, 660.0 * pitch, 0.0],
			["noise", 0.18, 0.26, 1100.0 + float(w) * 140.0, 0.0],
		])
