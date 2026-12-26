class_name BlScene3D
extends Node3D
## 3D Board, Cube Bombs, 2x2 Big Bombs, Tray, Floating Dragged Piece, Ghost, Flames & Particles.
## Mirrors ref/Bombliss-3D.html visual styling, camera adaptive fit, and HIGH/LOW perf modes.

const MAX_PARTICLES_HIGH := 120
const MAX_SHOCKWAVES := 8
const MAX_CLEARS := 100
const MAX_FLAMES_HIGH := 96
const MAX_FLAMES_LOW := 24
const MAX_EMBERS_HIGH := 160

const SMALL_SPARK_X := 0.21
const SMALL_SPARK_Y := 1.075
const SMALL_SPARK_Z := -0.08
const BIG_SPARK_X := 0.44
const BIG_SPARK_Y := 1.95
const BIG_SPARK_Z := -0.15

var camera: Camera3D = null
var world_env: WorldEnvironment = null
var dir_light: DirectionalLight3D = null
var rim_light: DirectionalLight3D = null
var world_group: Node3D = null
var board_group: Node3D = null
var tray_group: Node3D = null

# Procedural textures
var tex_block: ImageTexture = null
var tex_bomb_red: ImageTexture = null
var tex_bomb_purple: ImageTexture = null
var tex_purple_halo: ImageTexture = null
var tex_glow: ImageTexture = null
var tex_flames: Array[ImageTexture] = []
var tex_ember: ImageTexture = null

# Shared meshes (HIGH vs LOW)
var mesh_block_high: Mesh = null
var mesh_block_low: BoxMesh = null
var mesh_bomb_high: Mesh = null
var mesh_bomb_low: BoxMesh = null
var mesh_cap_high: CylinderMesh = null
var mesh_cap_low: CylinderMesh = null
var mesh_fuse_high: ArrayMesh = null
var mesh_fuse_low: ArrayMesh = null
var mesh_spark_small: SphereMesh = null

var mesh_big_body_high: Mesh = null
var mesh_big_body_low: BoxMesh = null
var mesh_big_belt: BoxMesh = null
var mesh_big_cap_high: CylinderMesh = null
var mesh_big_cap_low: CylinderMesh = null
var mesh_big_fuse_high: ArrayMesh = null
var mesh_big_fuse_low: ArrayMesh = null
var mesh_big_spark: SphereMesh = null
var mesh_big_halo: QuadMesh = null

var mesh_ghost: BoxMesh = null
var mesh_xbar: BoxMesh = null
var mesh_blast_tile: BoxMesh = null
var mesh_clear_fx: BoxMesh = null
var mesh_particle: BoxMesh = null
var mesh_ember_quad: QuadMesh = null
var mesh_ring: ArrayMesh = null

# Shared materials (HIGH vs LOW)
var mats_high: Dictionary = {}
var mats_low: Dictionary = {}
var mat_spark_red: StandardMaterial3D = null
var mat_spark_purple: StandardMaterial3D = null
var mat_big_belt: StandardMaterial3D = null
var mat_big_halo: StandardMaterial3D = null
var mat_ghost_ok: StandardMaterial3D = null
var mat_ghost_no: StandardMaterial3D = null
var mat_x_dark: StandardMaterial3D = null
var mat_x_white: StandardMaterial3D = null
var mat_blast_cell: StandardMaterial3D = null
var mat_blast_bomb: StandardMaterial3D = null
var mat_clear_fx: StandardMaterial3D = null
var mat_particle: StandardMaterial3D = null
var mat_ember: StandardMaterial3D = null
var mat_tray_sel: StandardMaterial3D = null
var mat_tray_idle: StandardMaterial3D = null
var mat_float_halo: StandardMaterial3D = null
var mat_flame_shared: Array[StandardMaterial3D] = []

# Static board elements
var board_slab: MeshInstance3D = null
var board_rim: MeshInstance3D = null
var glow_plane: MeshInstance3D = null
var tile_mm: MultiMeshInstance3D = null
var grid_lines: MeshInstance3D = null

# Dynamic board MultiMeshes
var mm_block: MultiMeshInstance3D = null
var mm_bomb_red: MultiMeshInstance3D = null
var mm_single_large: MultiMeshInstance3D = null
var mm_bomb_cap: MultiMeshInstance3D = null
var mm_bomb_fuse: MultiMeshInstance3D = null
var mm_bomb_spark: MultiMeshInstance3D = null
var mm_single_large_spark: MultiMeshInstance3D = null

var mm_big_body: MultiMeshInstance3D = null
var mm_big_belt: MultiMeshInstance3D = null
var mm_big_cap: MultiMeshInstance3D = null
var mm_big_fuse: MultiMeshInstance3D = null
var mm_big_spark: MultiMeshInstance3D = null
var mm_big_halo: MultiMeshInstance3D = null
var mm_suck_bomb: MultiMeshInstance3D = null

var mm_clear: MultiMeshInstance3D = null
var mm_blast_cell: MultiMeshInstance3D = null
var mm_blast_bomb: MultiMeshInstance3D = null
var mm_ghost_ok: MultiMeshInstance3D = null
var mm_ghost_no: MultiMeshInstance3D = null
var mm_ghost_xd: MultiMeshInstance3D = null
var mm_ghost_xw: MultiMeshInstance3D = null

# Floating piece MultiMeshes + halo
var mm_float_block: MultiMeshInstance3D = null
var mm_float_bomb: MultiMeshInstance3D = null
var mm_float_cap: MultiMeshInstance3D = null
var mm_float_fuse: MultiMeshInstance3D = null
var mm_float_spark: MultiMeshInstance3D = null
var float_halo_mesh: MeshInstance3D = null
var float_visible_state: bool = false

# Cursor
var cursor_group: Node3D = null

# Tray
var tray_pads: Array[MeshInstance3D] = []
var tray_borders: Array[MeshInstance3D] = []
var mm_tray_block: MultiMeshInstance3D = null
var mm_tray_bomb: MultiMeshInstance3D = null
var mm_tray_cap: MultiMeshInstance3D = null
var mm_tray_fuse: MultiMeshInstance3D = null
var mm_tray_spark: MultiMeshInstance3D = null

# FX pools
var flame_pool: Array[Dictionary] = []
var shock_pool: Array[Dictionary] = []
var ember_pool: Array[Dictionary] = []
var mm_embers: MultiMeshInstance3D = null
var particles: Array[Dictionary] = []
var mm_particles: MultiMeshInstance3D = null
var active_particle_count: int = 0

# State & layout
var is_low_perf: bool = false
var orient: String = "landscape"
var viewport_w: float = 1920.0
var viewport_h: float = 1080.0
var orbit_yaw_deg: float = 0.0
var orbit_pitch_deg: float = 0.0
var cam_target: Vector3 = Vector3.ZERO
var cam_dist: float = 20.0
var cam_pitch_deg: float = 64.0
var cam_fov: float = 42.0
var cam_xform: Transform3D = Transform3D.IDENTITY

var tray_slot_centers: Array[Dictionary] = [
	{"x": 7.7, "z": -3.35, "w": 3.0, "d": 2.8},
	{"x": 7.7, "z": 0.0, "w": 3.0, "d": 2.8},
	{"x": 7.7, "z": 3.35, "w": 3.0, "d": 2.8},
]
var tray_hit_rects: Array = [[0.0, 0.0, 44.0, 44.0], [0.0, 0.0, 44.0, 44.0], [0.0, 0.0, 44.0, 44.0]]
var cached_layout: Dictionary = {}
var vis_stats: Dictionary = {
	"blocks": 0,
	"bombs": 0,
	"largeCells": 0,
	"bigBombs": 0,
	"singleLargeBombs": 0,
	"flameSprites": 0,
	"embers": 0,
	"fireballs": 0,
	"meshTotal": 0,
	"spriteTotal": MAX_FLAMES_HIGH,
}

var _fx_seed: int = 13579
var _title_demo_grid: Array = []

const PARTICLE_PALETTE: Array[Color] = [
	Color(1.0, 0.843, 0.0),
	Color(1.0, 0.549, 0.235),
	Color(1.0, 0.353, 0.353),
	Color(0.557, 0.753, 1.0),
	Color(1.0, 1.0, 1.0),
	Color(0.847, 0.533, 1.0),
]


func _ready() -> void:
	_build_title_demo_grid()
	_build_textures()
	_build_meshes()
	_build_materials()
	_build_scene_graph()
	fit_camera(64.0, 44.0)


func _fx_rand() -> float:
	var x: int = _fx_seed
	x = (x ^ ((x << 13) & 0xFFFFFFFF)) & 0xFFFFFFFF
	x = (x ^ (x >> 17)) & 0xFFFFFFFF
	x = (x ^ ((x << 5) & 0xFFFFFFFF)) & 0xFFFFFFFF
	_fx_seed = x
	return float(x) / 4294967296.0


func _build_title_demo_grid() -> void:
	_title_demo_grid = []
	for _r in range(10):
		var row: Array = []
		for _c in range(10):
			row.append(0)
		_title_demo_grid.append(row)
	var pts: Array = [
		[2, 2, 1], [2, 3, 1], [2, 4, 2], [3, 2, 1], [3, 4, 1],
		[4, 4, 3], [4, 5, 3], [5, 4, 3], [5, 5, 3],
		[6, 3, 1], [6, 6, 2], [7, 4, 1], [7, 5, 1], [7, 6, 1],
		[3, 7, 2], [4, 7, 1], [5, 7, 1],
	]
	for p in pts:
		_title_demo_grid[int(p[0])][int(p[1])] = int(p[2])


# ── Procedural Textures (1:1 match with Bombliss-3D.html canvas textures) ──

func _build_textures() -> void:
	tex_block = _create_block_texture()
	tex_bomb_red = _create_bomb_cube_texture(false)
	tex_bomb_purple = _create_bomb_cube_texture(true)
	tex_purple_halo = _create_purple_halo_texture()
	tex_glow = _create_glow_texture()
	tex_flames = [
		_create_flame_texture(0),
		_create_flame_texture(1),
		_create_flame_texture(2),
	]
	tex_ember = _create_ember_texture()


func _create_block_texture() -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c0 := Color(0.557, 0.753, 1.0)    # #8ec0ff
	var c1 := Color(0.357, 0.553, 0.937)  # #5b8def
	var c2 := Color(0.227, 0.408, 0.769)  # #3a68c4
	for y in range(sz):
		for x in range(sz):
			var t: float = clampf(float(x + y) / float(2 * sz - 2), 0.0, 1.0)
			var col: Color
			if t < 0.22:
				col = c0.lerp(c1, t / 0.22)
			else:
				col = c1.lerp(c2, (t - 0.22) / 0.78)
			# Subtle diagonal gloss sheen top-left
			if x >= 14 and y >= 14 and (x - 14) + (y - 14) <= 60:
				col = col.lerp(Color(1.0, 1.0, 1.0), 0.13)
			# Inner beveled highlight frame (7..120, width 5)
			var in_inner: bool = (x >= 6 and x <= 121 and y >= 6 and y <= 121) and (x <= 11 or x >= 116 or y <= 11 or y >= 116)
			if in_inner:
				col = col.lerp(Color(1.0, 1.0, 1.0), 0.42)
			# Outer dark border
			if x <= 3 or x >= 124 or y <= 3 or y >= 124:
				col = col.lerp(Color(0.04, 0.04, 0.11), 0.32)
			col.a = 1.0
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _create_bomb_cube_texture(is_purple: bool) -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var g0 := Color(0.541, 0.169, 0.886) if is_purple else Color(0.847, 0.157, 0.157)
	var g1 := Color(0.384, 0.106, 0.659) if is_purple else Color(0.714, 0.110, 0.110)
	var g2 := Color(0.227, 0.059, 0.322) if is_purple else Color(0.557, 0.078, 0.078)
	var g3 := Color(0.141, 0.027, 0.212) if is_purple else Color(0.408, 0.047, 0.047)
	var rim_col := Color(0.839, 0.549, 1.0) if is_purple else Color(1.0, 0.478, 0.416)
	var dark_edge := Color(0.07, 0.015, 0.12) if is_purple else Color(0.165, 0.015, 0.015)

	for y in range(sz):
		for x in range(sz):
			var dx: float = float(x) - 64.0
			var dy: float = float(y) - 64.0
			var dist: float = sqrt(dx * dx + dy * dy)
			var t: float = clampf((dist - 8.0) / 82.0, 0.0, 1.0)
			var col: Color
			if t < 0.55:
				col = g0.lerp(g1, t / 0.55)
			elif t < 0.84:
				col = g1.lerp(g2, (t - 0.55) / 0.29)
			else:
				col = g2.lerp(g3, (t - 0.84) / 0.16)

			# Rounded inner square SDF (center 64,64, half-size 49, corner radius 14)
			var qx: float = absf(dx) - 35.0
			var qy: float = absf(dy) - 35.0
			var sd: float = sqrt(maxf(qx, 0.0) * maxf(qx, 0.0) + maxf(qy, 0.0) * maxf(qy, 0.0)) + minf(maxf(qx, qy), 0.0) - 14.0
			if absf(sd) < 4.5:
				var glow_a: float = (1.0 - absf(sd) / 4.5) * 0.28
				col = col.lerp(rim_col, glow_a)
			if absf(sd) < 1.9:
				col = col.lerp(rim_col, 0.92)

			# Subtle embossed bomb emblem in center
			var ed: float = sqrt((float(x) - 64.0) * (float(x) - 64.0) + (float(y) - 70.0) * (float(y) - 70.0))
			if ed < 15.0:
				col = col.lerp(Color(1.0, 0.92, 0.95), 0.16)
			elif x >= 59 and x <= 69 and y >= 50 and y <= 56:
				col = col.lerp(Color(1.0, 0.92, 0.95), 0.16)

			# Specular top-left highlight
			var hd: float = sqrt((float(x) - 36.0) * (float(x) - 36.0) + (float(y) - 34.0) * (float(y) - 34.0))
			if hd < 28.0:
				var hk: float = clampf(1.0 - hd / 28.0, 0.0, 1.0)
				col = col.lerp(Color(1.0, 0.97, 0.98), hk * hk * 0.58)

			# Dark outer edge
			if x <= 4 or x >= 123 or y <= 4 or y >= 123:
				col = col.lerp(dark_edge, 0.52)

			col.a = 1.0
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _create_purple_halo_texture() -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var dx: float = float(x) - 64.0
			var dy: float = float(y) - 64.0
			var r: float = sqrt(dx * dx + dy * dy) / 63.0
			var col := Color(0.7, 0.25, 0.95, 0.0)
			if r < 1.0:
				if r < 0.48:
					var k: float = r / 0.48
					col = Color(0.70, 0.27, 0.98, lerpf(0.08, 0.32, k))
				elif r < 0.68:
					var k: float = (r - 0.48) / 0.20
					col = Color(0.70, 0.27, 0.98).lerp(Color(0.86, 0.47, 1.0), k)
					col.a = lerpf(0.32, 0.88, k)
				elif r < 0.82:
					var k: float = (r - 0.68) / 0.14
					col = Color(0.86, 0.47, 1.0).lerp(Color(0.61, 0.16, 0.92), k)
					col.a = lerpf(0.88, 0.48, k)
				else:
					var k: float = (r - 0.82) / 0.18
					col = Color(0.61, 0.16, 0.92, lerpf(0.48, 0.0, k))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _create_glow_texture() -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var dx: float = float(x) - 64.0
			var dy: float = float(y) - 64.0
			var r: float = clampf(sqrt(dx * dx + dy * dy) / 64.0, 0.0, 1.0)
			var a: float = pow(1.0 - r, 2.0) * 0.42
			var col := Color(0.357, 0.553, 0.937).lerp(Color(0.21, 0.19, 0.50), r)
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _create_flame_texture(variant: int) -> ImageTexture:
	var sz: int = 96
	var scale_f: float = float(sz) / 128.0
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var lobes: Array
	if variant == 0:
		lobes = [
			[64, 66, 52, 0.88], [46, 54, 34, 0.72], [84, 56, 33, 0.72],
			[62, 40, 32, 0.78], [52, 78, 30, 0.65], [78, 76, 28, 0.62], [64, 24, 18, 0.52],
		]
	elif variant == 1:
		lobes = [
			[64, 82, 42, 0.92], [50, 74, 28, 0.74], [78, 76, 28, 0.74],
			[62, 56, 32, 0.85], [56, 40, 24, 0.72], [70, 44, 22, 0.66], [60, 24, 16, 0.60], [66, 14, 10, 0.45],
		]
	else:
		lobes = [
			[60, 72, 44, 0.88], [76, 62, 36, 0.78], [44, 60, 30, 0.70],
			[68, 42, 30, 0.76], [52, 36, 22, 0.64], [84, 36, 18, 0.50], [64, 20, 14, 0.46],
		]

	for y in range(sz):
		var fy: float = float(y) / scale_f
		for x in range(sz):
			var fx: float = float(x) / scale_f
			var cr: float = 0.0
			var cg: float = 0.0
			var cb: float = 0.0
			var ca: float = 0.0
			for lb in lobes:
				var dx: float = fx - float(lb[0])
				var dy: float = fy - float(lb[1])
				var lr: float = float(lb[2])
				var la: float = float(lb[3])
				var d: float = sqrt(dx * dx + dy * dy) / lr
				if d < 1.0:
					var w: float = (1.0 - d) * (1.0 - d) * la
					cr += 1.0 * w
					cg += clampf(1.0 - d * 0.85, 0.1, 1.0) * w
					cb += clampf(0.95 - d * 1.6, 0.0, 0.95) * w
					ca += w
			var cy_core: float = 76.0 if variant == 1 else 64.0
			var dc: float = sqrt((fx - 64.0) * (fx - 64.0) + (fy - cy_core) * (fy - cy_core)) / 26.0
			if dc < 1.0:
				var wc: float = (1.0 - dc) * (1.0 - dc) * 0.9
				cr += wc
				cg += wc * 0.95
				cb += wc * 0.75
				ca += wc
			img.set_pixel(x, y, Color(clampf(cr, 0.0, 1.0), clampf(cg, 0.0, 1.0), clampf(cb, 0.0, 1.0), clampf(ca, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _create_ember_texture() -> ImageTexture:
	var sz: int = 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var dx: float = float(x) - 16.0
			var dy: float = float(y) - 16.0
			var r: float = clampf(sqrt(dx * dx + dy * dy) / 15.0, 0.0, 1.0)
			var a: float = pow(1.0 - r, 1.6)
			var col := Color(1.0, lerpf(1.0, 0.35, r), lerpf(0.9, 0.05, r), a)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ── Procedural Meshes (beveled cube, curved fuse tube, shockwave ring) ──

func _create_beveled_box_mesh(w: float, h: float, d: float, bevel: float, y_offset: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hx: float = w * 0.5
	var hy: float = h * 0.5
	var hz: float = d * 0.5
	var bx: float = maxf(0.01, hx - bevel)
	var by: float = maxf(0.01, hy - bevel)
	var bz: float = maxf(0.01, hz - bevel)

	var add_quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
		var n: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
		if n.length_squared() < 0.0001:
			n = Vector3.UP
		var off := Vector3(0.0, y_offset, 0.0)
		st.set_normal(n); st.set_uv(u0); st.add_vertex(p0 + off)
		st.set_normal(n); st.set_uv(u1); st.add_vertex(p1 + off)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(p2 + off)
		st.set_normal(n); st.set_uv(u0); st.add_vertex(p0 + off)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(p2 + off)
		st.set_normal(n); st.set_uv(u3); st.add_vertex(p3 + off)

	var add_tri := func(p0: Vector3, p1: Vector3, p2: Vector3, u0: Vector2, u1: Vector2, u2: Vector2) -> void:
		var n: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
		if n.length_squared() < 0.0001:
			n = Vector3.UP
		var off := Vector3(0.0, y_offset, 0.0)
		st.set_normal(n); st.set_uv(u0); st.add_vertex(p0 + off)
		st.set_normal(n); st.set_uv(u1); st.add_vertex(p1 + off)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(p2 + off)

	var bu: float = bevel / maxf(0.001, w)
	var bv: float = bevel / maxf(0.001, d)

	# 6 main flat faces (inward inset by bevel)
	# Top (+Y)
	add_quad.call(
		Vector3(-bx, hy, -bz), Vector3(bx, hy, -bz), Vector3(bx, hy, bz), Vector3(-bx, hy, bz),
		Vector2(bu, bv), Vector2(1.0 - bu, bv), Vector2(1.0 - bu, 1.0 - bv), Vector2(bu, 1.0 - bv)
	)
	# Bottom (-Y)
	add_quad.call(
		Vector3(-bx, -hy, bz), Vector3(bx, -hy, bz), Vector3(bx, -hy, -bz), Vector3(-bx, -hy, -bz),
		Vector2(bu, bv), Vector2(1.0 - bu, bv), Vector2(1.0 - bu, 1.0 - bv), Vector2(bu, 1.0 - bv)
	)
	# Front (+Z)
	add_quad.call(
		Vector3(-bx, by, hz), Vector3(bx, by, hz), Vector3(bx, -by, hz), Vector3(-bx, -by, hz),
		Vector2(bu, bu), Vector2(1.0 - bu, bu), Vector2(1.0 - bu, 1.0 - bu), Vector2(bu, 1.0 - bu)
	)
	# Back (-Z)
	add_quad.call(
		Vector3(bx, by, -hz), Vector3(-bx, by, -hz), Vector3(-bx, -by, -hz), Vector3(bx, -by, -hz),
		Vector2(bu, bu), Vector2(1.0 - bu, bu), Vector2(1.0 - bu, 1.0 - bu), Vector2(bu, 1.0 - bu)
	)
	# Right (+X)
	add_quad.call(
		Vector3(hx, by, bz), Vector3(hx, by, -bz), Vector3(hx, -by, -bz), Vector3(hx, -by, bz),
		Vector2(bu, bu), Vector2(1.0 - bu, bu), Vector2(1.0 - bu, 1.0 - bu), Vector2(bu, 1.0 - bu)
	)
	# Left (-X)
	add_quad.call(
		Vector3(-hx, by, -bz), Vector3(-hx, by, bz), Vector3(-hx, -by, bz), Vector3(-hx, -by, -bz),
		Vector2(bu, bu), Vector2(1.0 - bu, bu), Vector2(1.0 - bu, 1.0 - bu), Vector2(bu, 1.0 - bu)
	)

	# 12 chamfer edge strips
	var uv_edge := Vector2(0.05, 0.05)
	# Top 4 chamfers
	add_quad.call(Vector3(-bx, hy, bz), Vector3(bx, hy, bz), Vector3(bx, by, hz), Vector3(-bx, by, hz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(bx, hy, -bz), Vector3(-bx, hy, -bz), Vector3(-bx, by, -hz), Vector3(bx, by, -hz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(bx, hy, bz), Vector3(bx, hy, -bz), Vector3(hx, by, -bz), Vector3(hx, by, bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(-bx, hy, -bz), Vector3(-bx, hy, bz), Vector3(-hx, by, bz), Vector3(-hx, by, -bz), uv_edge, uv_edge, uv_edge, uv_edge)
	# Bottom 4 chamfers
	add_quad.call(Vector3(-bx, -by, hz), Vector3(bx, -by, hz), Vector3(bx, -hy, bz), Vector3(-bx, -hy, bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(bx, -by, -hz), Vector3(-bx, -by, -hz), Vector3(-bx, -hy, -bz), Vector3(bx, -hy, -bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(hx, -by, bz), Vector3(hx, -by, -bz), Vector3(bx, -hy, -bz), Vector3(bx, -hy, bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(-hx, -by, -bz), Vector3(-hx, -by, bz), Vector3(-bx, -hy, bz), Vector3(-bx, -hy, -bz), uv_edge, uv_edge, uv_edge, uv_edge)
	# Vertical 4 chamfers
	add_quad.call(Vector3(bx, by, hz), Vector3(hx, by, bz), Vector3(hx, -by, bz), Vector3(bx, -by, hz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(-hx, by, bz), Vector3(-bx, by, hz), Vector3(-bx, -by, hz), Vector3(-hx, -by, bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(hx, by, -bz), Vector3(bx, by, -hz), Vector3(bx, -by, -hz), Vector3(hx, -by, -bz), uv_edge, uv_edge, uv_edge, uv_edge)
	add_quad.call(Vector3(-bx, by, -hz), Vector3(-hx, by, -bz), Vector3(-hx, -by, -bz), Vector3(-bx, -by, -hz), uv_edge, uv_edge, uv_edge, uv_edge)

	# 8 corner triangles
	add_tri.call(Vector3(bx, hy, bz), Vector3(hx, by, bz), Vector3(bx, by, hz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(-bx, hy, bz), Vector3(-bx, by, hz), Vector3(-hx, by, bz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(bx, hy, -bz), Vector3(bx, by, -hz), Vector3(hx, by, -bz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(-bx, hy, -bz), Vector3(-hx, by, -bz), Vector3(-bx, by, -hz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(bx, -hy, bz), Vector3(bx, -by, hz), Vector3(hx, -by, bz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(-bx, -hy, bz), Vector3(-hx, -by, bz), Vector3(-bx, -by, hz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(bx, -hy, -bz), Vector3(hx, -by, -bz), Vector3(bx, -by, -hz), uv_edge, uv_edge, uv_edge)
	add_tri.call(Vector3(-bx, -hy, -bz), Vector3(-bx, -by, -hz), Vector3(-hx, -by, -bz), uv_edge, uv_edge, uv_edge)

	return st.commit()


func _create_tube_mesh(pts: Array[Vector3], radius: float, radial_segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		var tang: Vector3
		if i == 0:
			tang = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tang = (pts[i] - pts[i - 1]).normalized()
		else:
			tang = (pts[i + 1] - pts[i - 1]).normalized()
		var up := Vector3(0.0, 0.0, 1.0) if absf(tang.dot(Vector3.UP)) > 0.9 else Vector3.UP
		var right: Vector3 = tang.cross(up).normalized()
		var ortho: Vector3 = right.cross(tang).normalized()
		var ring: Array[Vector3] = []
		for s in range(radial_segs):
			var ang: float = (float(s) / float(radial_segs)) * TAU
			ring.append(p + (right * cos(ang) + ortho * sin(ang)) * radius)
		rings.append(ring)

	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for s in range(radial_segs):
			var sn: int = (s + 1) % radial_segs
			var p00: Vector3 = r0[s]
			var p01: Vector3 = r0[sn]
			var p10: Vector3 = r1[s]
			var p11: Vector3 = r1[sn]
			var n: Vector3 = (p10 - p00).cross(p01 - p00).normalized()
			st.set_normal(n); st.add_vertex(p00)
			st.set_normal(n); st.add_vertex(p10)
			st.set_normal(n); st.add_vertex(p01)
			st.set_normal(n); st.add_vertex(p01)
			st.set_normal(n); st.add_vertex(p10)
			st.set_normal(n); st.add_vertex(p11)
	return st.commit()


func _create_ring_mesh(r_in: float, r_out: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var p0 := Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var p1 := Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var p2 := Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		var p3 := Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		st.set_normal(Vector3.UP); st.add_vertex(p0)
		st.set_normal(Vector3.UP); st.add_vertex(p1)
		st.set_normal(Vector3.UP); st.add_vertex(p2)
		st.set_normal(Vector3.UP); st.add_vertex(p0)
		st.set_normal(Vector3.UP); st.add_vertex(p2)
		st.set_normal(Vector3.UP); st.add_vertex(p3)
	return st.commit()


func _create_square_frame_mesh(w: float, d: float, thickness: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	var iw: float = hw - thickness
	var id: float = hd - thickness
	var add_strip := func(x0: float, z0: float, x1: float, z1: float) -> void:
		var a := Vector3(x0, 0.0, z0)
		var b := Vector3(x1, 0.0, z0)
		var c := Vector3(x1, 0.0, z1)
		var e := Vector3(x0, 0.0, z1)
		st.set_normal(Vector3.UP); st.add_vertex(a)
		st.set_normal(Vector3.UP); st.add_vertex(b)
		st.set_normal(Vector3.UP); st.add_vertex(c)
		st.set_normal(Vector3.UP); st.add_vertex(a)
		st.set_normal(Vector3.UP); st.add_vertex(c)
		st.set_normal(Vector3.UP); st.add_vertex(e)
	add_strip.call(-hw, -hd, hw, -id)
	add_strip.call(-hw, id, hw, hd)
	add_strip.call(-hw, -id, -iw, id)
	add_strip.call(iw, -id, hw, id)
	return st.commit()


func _build_meshes() -> void:
	mesh_block_high = _create_beveled_box_mesh(0.88, 0.82, 0.88, 0.06, 0.0)
	mesh_block_low = BoxMesh.new()
	mesh_block_low.size = Vector3(0.88, 0.82, 0.88)

	mesh_bomb_high = _create_beveled_box_mesh(0.84, 0.80, 0.84, 0.065, 0.40)
	mesh_bomb_low = BoxMesh.new()
	mesh_bomb_low.size = Vector3(0.84, 0.80, 0.84)

	mesh_cap_high = CylinderMesh.new()
	mesh_cap_high.top_radius = 0.13
	mesh_cap_high.bottom_radius = 0.13
	mesh_cap_high.height = 0.10
	mesh_cap_high.radial_segments = 12
	mesh_cap_low = CylinderMesh.new()
	mesh_cap_low.top_radius = 0.13
	mesh_cap_low.bottom_radius = 0.13
	mesh_cap_low.height = 0.10
	mesh_cap_low.radial_segments = 8

	var small_fuse_pts: Array[Vector3] = [
		Vector3(0.0, 0.86, 0.0),
		Vector3(0.03, 0.97, -0.02),
		Vector3(0.12, 1.05, -0.05),
		Vector3(SMALL_SPARK_X, SMALL_SPARK_Y, SMALL_SPARK_Z),
	]
	mesh_fuse_high = _create_tube_mesh(small_fuse_pts, 0.032, 6)
	mesh_fuse_low = _create_tube_mesh(small_fuse_pts, 0.032, 5)

	mesh_spark_small = SphereMesh.new()
	mesh_spark_small.radius = 0.052
	mesh_spark_small.height = 0.104
	mesh_spark_small.radial_segments = 10
	mesh_spark_small.rings = 6

	mesh_big_body_high = _create_beveled_box_mesh(1.62, 1.30, 1.62, 0.11, 0.65)
	mesh_big_body_low = BoxMesh.new()
	mesh_big_body_low.size = Vector3(1.62, 1.30, 1.62)

	mesh_big_belt = BoxMesh.new()
	mesh_big_belt.size = Vector3(1.66, 0.07, 0.10)

	mesh_big_cap_high = CylinderMesh.new()
	mesh_big_cap_high.top_radius = 0.24
	mesh_big_cap_high.bottom_radius = 0.24
	mesh_big_cap_high.height = 0.18
	mesh_big_cap_high.radial_segments = 14
	mesh_big_cap_low = CylinderMesh.new()
	mesh_big_cap_low.top_radius = 0.24
	mesh_big_cap_low.bottom_radius = 0.24
	mesh_big_cap_low.height = 0.18
	mesh_big_cap_low.radial_segments = 8

	var big_fuse_pts: Array[Vector3] = [
		Vector3(0.0, 1.44, 0.0),
		Vector3(0.08, 1.70, -0.04),
		Vector3(0.26, 1.90, -0.10),
		Vector3(BIG_SPARK_X, BIG_SPARK_Y, BIG_SPARK_Z),
	]
	mesh_big_fuse_high = _create_tube_mesh(big_fuse_pts, 0.05, 7)
	mesh_big_fuse_low = _create_tube_mesh(big_fuse_pts, 0.05, 5)

	mesh_big_spark = SphereMesh.new()
	mesh_big_spark.radius = 0.115
	mesh_big_spark.height = 0.23
	mesh_big_spark.radial_segments = 12
	mesh_big_spark.rings = 6

	mesh_big_halo = QuadMesh.new()
	mesh_big_halo.size = Vector2(2.52, 2.52)
	mesh_big_halo.orientation = PlaneMesh.FACE_Y

	mesh_ghost = BoxMesh.new()
	mesh_ghost.size = Vector3(0.90, 0.84, 0.90)
	mesh_xbar = BoxMesh.new()
	mesh_xbar.size = Vector3(0.76, 0.06, 0.11)
	mesh_blast_tile = BoxMesh.new()
	mesh_blast_tile.size = Vector3(0.96, 0.08, 0.96)
	mesh_clear_fx = BoxMesh.new()
	mesh_clear_fx.size = Vector3(0.88, 0.82, 0.88)
	mesh_particle = BoxMesh.new()
	mesh_particle.size = Vector3(0.16, 0.16, 0.16)
	mesh_ember_quad = QuadMesh.new()
	mesh_ember_quad.size = Vector2(0.26, 0.26)
	mesh_ring = _create_ring_mesh(0.32, 0.56, 24)


func _std_mat(albedo: Color, tex: Texture2D = null, rough: float = 0.4, metal: float = 0.1, emissive: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	if tex != null:
		m.albedo_texture = tex
	m.roughness = rough
	m.metallic = metal
	if emissive.r > 0.0 or emissive.g > 0.0 or emissive.b > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = 1.0
	return m


func _unshaded_mat(col: Color, alpha: bool = false, additive: bool = false, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	if tex != null:
		m.albedo_texture = tex
	if alpha or additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_materials() -> void:
	mats_high = {
		"block": _std_mat(Color.WHITE, tex_block, 0.34, 0.12),
		"bombRed": _std_mat(Color.WHITE, tex_bomb_red, 0.24, 0.15, Color(0.165, 0.02, 0.02)),
		"bombPurple": _std_mat(Color.WHITE, tex_bomb_purple, 0.22, 0.18, Color(0.15, 0.03, 0.26)),
		"cap": _std_mat(Color(0.20, 0.20, 0.24), null, 0.28, 0.55),
		"fuse": _std_mat(Color(0.847, 0.784, 0.627), null, 0.72, 0.06),
		"board": _std_mat(Color(0.043, 0.043, 0.125), null, 0.78, 0.08),
		"frame": _std_mat(Color(0.102, 0.102, 0.243), null, 0.48, 0.32),
		"tileA": _std_mat(Color(0.067, 0.067, 0.180), null, 0.82, 0.05),
		"trayPad": _std_mat(Color(0.055, 0.055, 0.157), null, 0.72, 0.12),
	}
	mats_low = {
		"block": _std_mat(Color.WHITE, tex_block, 0.90, 0.0),
		"bombRed": _std_mat(Color.WHITE, tex_bomb_red, 0.90, 0.0, Color(0.12, 0.015, 0.015)),
		"bombPurple": _std_mat(Color.WHITE, tex_bomb_purple, 0.90, 0.0, Color(0.11, 0.02, 0.20)),
		"cap": _std_mat(Color(0.22, 0.22, 0.27), null, 0.90, 0.0),
		"fuse": _std_mat(Color(0.847, 0.784, 0.627), null, 0.90, 0.0),
		"board": _std_mat(Color(0.043, 0.043, 0.125), null, 0.92, 0.0),
		"frame": _std_mat(Color(0.102, 0.102, 0.243), null, 0.90, 0.0),
		"tileA": _std_mat(Color(0.067, 0.067, 0.180), null, 0.92, 0.0),
		"trayPad": _std_mat(Color(0.055, 0.055, 0.157), null, 0.90, 0.0),
	}

	mat_spark_red = _unshaded_mat(Color(1.0, 0.894, 0.420))
	mat_spark_purple = _unshaded_mat(Color(1.0, 0.902, 1.0))
	mat_big_belt = _unshaded_mat(Color(0.784, 0.361, 1.0))
	mat_big_halo = _unshaded_mat(Color(1.0, 1.0, 1.0, 0.86), true, true, tex_purple_halo)
	mat_ghost_ok = _unshaded_mat(Color(0.0, 0.863, 0.392, 0.48), true, false)
	mat_ghost_no = _unshaded_mat(Color(0.863, 0.0, 0.0, 0.48), true, false)
	mat_x_dark = _unshaded_mat(Color(0.02, 0.02, 0.06))
	mat_x_white = _unshaded_mat(Color(1.0, 1.0, 1.0))
	mat_blast_cell = _unshaded_mat(Color(1.0, 0.549, 0.141, 0.45), true, false)
	mat_blast_bomb = _unshaded_mat(Color(1.0, 0.941, 0.690, 0.68), true, false)
	mat_clear_fx = _unshaded_mat(Color(1.0, 0.941, 0.769, 0.85), true, false)

	mat_particle = _unshaded_mat(Color.WHITE)
	mat_particle.vertex_color_use_as_albedo = true

	mat_ember = _unshaded_mat(Color.WHITE, true, true, tex_ember)
	mat_ember.vertex_color_use_as_albedo = true
	mat_ember.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_ember.billboard_keep_scale = true

	mat_tray_sel = _unshaded_mat(Color(1.0, 0.843, 0.0, 0.95), true, false)
	mat_tray_idle = _unshaded_mat(Color(0.28, 0.29, 0.52, 0.78), true, false)
	mat_float_halo = _unshaded_mat(Color(0.376, 0.941, 0.690, 0.30), true, true, tex_glow)

	mat_flame_shared = []
	for ti in range(3):
		var fm := _unshaded_mat(Color.WHITE, true, true, tex_flames[ti])
		fm.vertex_color_use_as_albedo = true
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.billboard_keep_scale = true
		mat_flame_shared.append(fm)


func _make_mm(parent: Node3D, mesh: Mesh, mat: Material, max_count: int, use_colors: bool = false, cast_shadow: bool = false) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = use_colors
	mm.mesh = mesh
	mm.instance_count = max_count
	mm.visible_instance_count = 0
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


func _build_scene_graph() -> void:
	# Environment
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043137, 0.043137, 0.101961, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.66, 0.92)
	env.ambient_light_energy = 0.72
	world_env.environment = env
	add_child(world_env)

	# Camera
	camera = Camera3D.new()
	camera.fov = cam_fov
	camera.near = 0.5
	camera.far = 120.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	add_child(camera)

	# Warm Key Directional Light
	dir_light = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.965, 0.918)
	dir_light.light_energy = 1.02
	dir_light.shadow_enabled = not is_low_perf
	dir_light.shadow_bias = 0.04
	dir_light.directional_shadow_max_distance = 45.0
	dir_light.position = Vector3(7.5, 18.0, 9.5)
	add_child(dir_light)
	dir_light.look_at(Vector3.ZERO, Vector3.UP)

	# Cool Rim Light (no shadows; disabled in LOW)
	rim_light = DirectionalLight3D.new()
	rim_light.light_color = Color(0.55, 0.72, 1.0)
	rim_light.light_energy = 0.34
	rim_light.shadow_enabled = false
	rim_light.position = Vector3(-9.0, 10.0, -9.0)
	add_child(rim_light)
	rim_light.look_at(Vector3.ZERO, Vector3.UP)

	world_group = Node3D.new()
	add_child(world_group)
	board_group = Node3D.new()
	world_group.add_child(board_group)
	tray_group = Node3D.new()
	world_group.add_child(tray_group)

	var m: Dictionary = mats_low if is_low_perf else mats_high

	# Board slab & outer rim
	board_slab = MeshInstance3D.new()
	var slab_box := BoxMesh.new()
	slab_box.size = Vector3(10.16, 0.52, 10.16)
	board_slab.mesh = slab_box
	board_slab.material_override = m["board"]
	board_slab.position = Vector3(0.0, -0.26, 0.0)
	board_group.add_child(board_slab)

	board_rim = MeshInstance3D.new()
	var rim_box := BoxMesh.new()
	rim_box.size = Vector3(10.46, 0.38, 10.46)
	board_rim.mesh = rim_box
	board_rim.material_override = m["frame"]
	board_rim.position = Vector3(0.0, -0.34, 0.0)
	board_group.add_child(board_rim)

	glow_plane = MeshInstance3D.new()
	var glow_q := QuadMesh.new()
	glow_q.size = Vector2(16.0, 16.0)
	glow_q.orientation = PlaneMesh.FACE_Y
	glow_plane.mesh = glow_q
	glow_plane.material_override = _unshaded_mat(Color(1.0, 1.0, 1.0, 0.85), true, true, tex_glow)
	glow_plane.position = Vector3(0.0, -0.54, 0.0)
	glow_plane.visible = not is_low_perf
	board_group.add_child(glow_plane)

	# Checkerboard tiles (50 alternating)
	var tile_box := BoxMesh.new()
	tile_box.size = Vector3(0.92, 0.02, 0.92)
	tile_mm = _make_mm(board_group, tile_box, m["tileA"], 50)
	var ti: int = 0
	for rr in range(10):
		for cc in range(10):
			if (rr + cc) % 2 == 0:
				tile_mm.multimesh.set_instance_transform(ti, Transform3D(Basis.IDENTITY, Vector3(float(cc) - 4.5, 0.002, float(rr) - 4.5)))
				ti += 1
	tile_mm.multimesh.visible_instance_count = ti

	# 10x10 Grid Lines (thin quads or PRIMITIVE_LINES)
	grid_lines = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for gi in range(11):
		var p: float = float(gi) - 5.0
		st.add_vertex(Vector3(-5.0, 0.015, p))
		st.add_vertex(Vector3(5.0, 0.015, p))
		st.add_vertex(Vector3(p, 0.015, -5.0))
		st.add_vertex(Vector3(p, 0.015, 5.0))
	grid_lines.mesh = st.commit()
	grid_lines.material_override = _unshaded_mat(Color(0.18, 0.18, 0.36))
	board_group.add_child(grid_lines)

	# Board blocks & bombs MultiMeshes
	mm_block = _make_mm(board_group, mesh_block_high, m["block"], 100, false, true)
	mm_bomb_red = _make_mm(board_group, mesh_bomb_high, m["bombRed"], 100, false, true)
	mm_single_large = _make_mm(board_group, mesh_bomb_high, m["bombPurple"], 100, false, true)
	mm_bomb_cap = _make_mm(board_group, mesh_cap_high, m["cap"], 100)
	mm_bomb_fuse = _make_mm(board_group, mesh_fuse_high, m["fuse"], 100)
	mm_bomb_spark = _make_mm(board_group, mesh_spark_small, mat_spark_red, 100)
	mm_single_large_spark = _make_mm(board_group, mesh_spark_small, mat_spark_purple, 100)

	mm_big_body = _make_mm(board_group, mesh_big_body_high, m["bombPurple"], 25, false, true)
	mm_big_belt = _make_mm(board_group, mesh_big_belt, mat_big_belt, 100)
	mm_big_cap = _make_mm(board_group, mesh_big_cap_high, m["cap"], 25)
	mm_big_fuse = _make_mm(board_group, mesh_big_fuse_high, m["fuse"], 25)
	mm_big_spark = _make_mm(board_group, mesh_big_spark, mat_spark_purple, 25)
	mm_big_halo = _make_mm(board_group, mesh_big_halo, mat_big_halo, 25)
	mm_suck_bomb = _make_mm(board_group, mesh_bomb_high, m["bombRed"], 16)

	mm_clear = _make_mm(board_group, mesh_clear_fx, mat_clear_fx, MAX_CLEARS)
	mm_blast_cell = _make_mm(board_group, mesh_blast_tile, mat_blast_cell, 100)
	mm_blast_bomb = _make_mm(board_group, mesh_blast_tile, mat_blast_bomb, 40)
	mm_ghost_ok = _make_mm(board_group, mesh_ghost, mat_ghost_ok, 9)
	mm_ghost_no = _make_mm(board_group, mesh_ghost, mat_ghost_no, 9)
	mm_ghost_xd = _make_mm(board_group, mesh_xbar, mat_x_dark, 18)
	mm_ghost_xw = _make_mm(board_group, mesh_xbar, mat_x_white, 18)

	# Floating piece above ghost
	mm_float_block = _make_mm(board_group, mesh_block_high, m["block"], 9, false, true)
	mm_float_bomb = _make_mm(board_group, mesh_bomb_high, m["bombRed"], 9, false, true)
	mm_float_cap = _make_mm(board_group, mesh_cap_high, m["cap"], 9)
	mm_float_fuse = _make_mm(board_group, mesh_fuse_high, m["fuse"], 9)
	mm_float_spark = _make_mm(board_group, mesh_spark_small, mat_spark_red, 9)

	float_halo_mesh = MeshInstance3D.new()
	var fh_q := QuadMesh.new()
	fh_q.size = Vector2(1.0, 1.0)
	fh_q.orientation = PlaneMesh.FACE_Y
	float_halo_mesh.mesh = fh_q
	float_halo_mesh.material_override = mat_float_halo
	float_halo_mesh.visible = false
	board_group.add_child(float_halo_mesh)

	# Cursor (gold square ring + dark halo backing)
	cursor_group = Node3D.new()
	cursor_group.visible = false
	var c_dark := MeshInstance3D.new()
	c_dark.mesh = _create_square_frame_mesh(1.06, 1.06, 0.14)
	c_dark.material_override = _unshaded_mat(Color(0.02, 0.02, 0.07, 0.85), true, false)
	cursor_group.add_child(c_dark)
	var c_gold := MeshInstance3D.new()
	c_gold.mesh = _create_square_frame_mesh(1.02, 1.02, 0.085)
	c_gold.material_override = _unshaded_mat(BlConst.COL_GOLD)
	c_gold.position.y = 0.015
	cursor_group.add_child(c_gold)
	board_group.add_child(cursor_group)

	# Tray pads & borders
	var pad_box := BoxMesh.new()
	pad_box.size = Vector3(3.0, 0.24, 2.8)
	var border_mesh := _create_square_frame_mesh(3.12, 2.92, 0.09)
	tray_pads = []
	tray_borders = []
	for _si in range(3):
		var pad := MeshInstance3D.new()
		pad.mesh = pad_box
		pad.material_override = m["trayPad"]
		tray_group.add_child(pad)
		tray_pads.append(pad)

		var border := MeshInstance3D.new()
		border.mesh = border_mesh
		border.material_override = mat_tray_idle
		tray_group.add_child(border)
		tray_borders.append(border)

	mm_tray_block = _make_mm(tray_group, mesh_block_high, m["block"], 27, false, true)
	mm_tray_bomb = _make_mm(tray_group, mesh_bomb_high, m["bombRed"], 27, false, true)
	mm_tray_cap = _make_mm(tray_group, mesh_cap_high, m["cap"], 27)
	mm_tray_fuse = _make_mm(tray_group, mesh_fuse_high, m["fuse"], 27)
	mm_tray_spark = _make_mm(tray_group, mesh_spark_small, mat_spark_red, 27)

	# Pooled Flame Sprites
	flame_pool = []
	for fli in range(MAX_FLAMES_HIGH):
		var sp := Sprite3D.new()
		sp.texture = tex_flames[fli % 3]
		sp.pixel_size = 1.0 / 96.0
		sp.material_override = mat_flame_shared[fli % 3]
		sp.visible = false
		board_group.add_child(sp)
		flame_pool.append({
			"active": false,
			"is_fireball": false,
			"t0": 0.0,
			"delay": 0.0,
			"dur": 400.0,
			"x0": 0.0, "y0": 0.0, "z0": 0.0,
			"vx": 0.0, "vy": 0.0, "vz": 0.0,
			"ay": 0.0,
			"s0": 0.5, "s1": 1.4,
			"peak_alpha": 0.9,
			"cr0": 1.0, "cg0": 0.96, "cb0": 0.8,
			"cr1": 1.0, "cg1": 0.48, "cb1": 0.08,
			"cr2": 0.85, "cg2": 0.12, "cb2": 0.02,
			"sprite": sp,
		})

	# Pooled Embers
	mm_embers = _make_mm(board_group, mesh_ember_quad, mat_ember, MAX_EMBERS_HIGH, true)
	ember_pool = []
	for _ei in range(MAX_EMBERS_HIGH):
		ember_pool.append({
			"active": false, "t0": 0.0, "dur": 500.0,
			"x0": 0.0, "y0": 0.0, "z0": 0.0,
			"vx": 0.0, "vy": 0.0, "vz": 0.0,
			"cr": 1.0, "cg": 0.85, "cb": 0.3,
		})

	# Shockwaves
	shock_pool = []
	for _wi in range(MAX_SHOCKWAVES):
		var sm := MeshInstance3D.new()
		sm.mesh = mesh_ring
		var smat := _unshaded_mat(Color(1.0, 0.60, 0.12, 0.0), true, true)
		sm.material_override = smat
		sm.visible = false
		sm.position.y = 0.25
		board_group.add_child(sm)
		shock_pool.append({
			"mesh": sm, "mat": smat, "active": false,
			"t0": 0.0, "dur": 300.0, "x": 0.0, "z": 0.0, "max_r": 3.5,
		})

	# Debris particles
	mm_particles = _make_mm(board_group, mesh_particle, mat_particle, MAX_PARTICLES_HIGH, true)
	particles = []
	for _pi in range(MAX_PARTICLES_HIGH):
		particles.append({
			"active": false, "x": 0.0, "y": 0.0, "z": 0.0,
			"vx": 0.0, "vy": 0.0, "vz": 0.0,
			"life": 0.0, "max_life": 1.0, "rx": 0.0, "ry": 0.0,
			"color": Color.WHITE,
		})


func set_low_perf(enabled: bool) -> void:
	is_low_perf = enabled
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_scale = 0.75 if is_low_perf else 1.0
	if dir_light != null:
		dir_light.shadow_enabled = not is_low_perf
	if rim_light != null:
		rim_light.visible = not is_low_perf

	var m: Dictionary = mats_low if is_low_perf else mats_high
	var g_blk: Mesh = mesh_block_low if is_low_perf else mesh_block_high
	var g_bmb: Mesh = mesh_bomb_low if is_low_perf else mesh_bomb_high
	var g_cap: Mesh = mesh_cap_low if is_low_perf else mesh_cap_high
	var g_fus: Mesh = mesh_fuse_low if is_low_perf else mesh_fuse_high
	var g_big_b: Mesh = mesh_big_body_low if is_low_perf else mesh_big_body_high
	var g_big_c: Mesh = mesh_big_cap_low if is_low_perf else mesh_big_cap_high
	var g_big_f: Mesh = mesh_big_fuse_low if is_low_perf else mesh_big_fuse_high

	board_slab.material_override = m["board"]
	board_rim.material_override = m["frame"]
	tile_mm.material_override = m["tileA"]
	glow_plane.visible = not is_low_perf
	mm_big_halo.visible = not is_low_perf

	mm_block.multimesh.mesh = g_blk; mm_block.material_override = m["block"]
	mm_bomb_red.multimesh.mesh = g_bmb; mm_bomb_red.material_override = m["bombRed"]
	mm_single_large.multimesh.mesh = g_bmb; mm_single_large.material_override = m["bombPurple"]
	mm_bomb_cap.multimesh.mesh = g_cap; mm_bomb_cap.material_override = m["cap"]
	mm_bomb_fuse.multimesh.mesh = g_fus; mm_bomb_fuse.material_override = m["fuse"]
	mm_suck_bomb.multimesh.mesh = g_bmb; mm_suck_bomb.material_override = m["bombRed"]

	mm_big_body.multimesh.mesh = g_big_b; mm_big_body.material_override = m["bombPurple"]
	mm_big_cap.multimesh.mesh = g_big_c; mm_big_cap.material_override = m["cap"]
	mm_big_fuse.multimesh.mesh = g_big_f; mm_big_fuse.material_override = m["fuse"]

	mm_tray_block.multimesh.mesh = g_blk; mm_tray_block.material_override = m["block"]
	mm_tray_bomb.multimesh.mesh = g_bmb; mm_tray_bomb.material_override = m["bombRed"]
	mm_tray_cap.multimesh.mesh = g_cap; mm_tray_cap.material_override = m["cap"]
	mm_tray_fuse.multimesh.mesh = g_fus; mm_tray_fuse.material_override = m["fuse"]

	mm_float_block.multimesh.mesh = g_blk; mm_float_block.material_override = m["block"]
	mm_float_bomb.multimesh.mesh = g_bmb; mm_float_bomb.material_override = m["bombRed"]
	mm_float_cap.multimesh.mesh = g_cap; mm_float_cap.material_override = m["cap"]
	mm_float_fuse.multimesh.mesh = g_fus; mm_float_fuse.material_override = m["fuse"]
	if is_low_perf:
		float_halo_mesh.visible = false

	for pad in tray_pads:
		pad.material_override = m["trayPad"]

	vis_stats["spriteTotal"] = MAX_FLAMES_LOW if is_low_perf else MAX_FLAMES_HIGH
	if is_low_perf:
		for fi in range(MAX_FLAMES_LOW, MAX_FLAMES_HIGH):
			flame_pool[fi]["active"] = false
			flame_pool[fi]["sprite"].visible = false
		for ei in range(MAX_EMBERS_HIGH):
			ember_pool[ei]["active"] = false
		mm_embers.multimesh.visible_instance_count = 0
		vis_stats["embers"] = 0
		for pi in range(MAX_PARTICLES_HIGH):
			particles[pi]["active"] = false
		active_particle_count = 0
		mm_particles.multimesh.visible_instance_count = 0
		mm_particles.visible = false
		mm_embers.visible = false
	else:
		mm_particles.visible = true
		mm_embers.visible = true


func _configure_tray_layout() -> void:
	if orient == "landscape":
		tray_slot_centers[0] = {"x": 7.7, "z": -3.35, "w": 3.0, "d": 2.8}
		tray_slot_centers[1] = {"x": 7.7, "z": 0.0, "w": 3.0, "d": 2.8}
		tray_slot_centers[2] = {"x": 7.7, "z": 3.35, "w": 3.0, "d": 2.8}
	else:
		tray_slot_centers[0] = {"x": -3.15, "z": 7.05, "w": 2.85, "d": 2.7}
		tray_slot_centers[1] = {"x": 0.0, "z": 7.05, "w": 2.85, "d": 2.7}
		tray_slot_centers[2] = {"x": 3.15, "z": 7.05, "w": 2.85, "d": 2.7}
	for i in range(3):
		var sc: Dictionary = tray_slot_centers[i]
		var sx: float = float(sc["w"]) / 3.0
		var sz: float = float(sc["d"]) / 2.8
		tray_pads[i].position = Vector3(float(sc["x"]), -0.14, float(sc["z"]))
		tray_pads[i].scale = Vector3(sx, 1.0, sz)
		tray_borders[i].position = Vector3(float(sc["x"]), 0.02, float(sc["z"]))
		tray_borders[i].scale = Vector3(sx, 1.0, sz)


func _position_camera(dist: float, target_x: float, target_z: float) -> void:
	var pitch_rad: float = deg_to_rad(cam_pitch_deg + orbit_pitch_deg)
	var yaw_rad: float = deg_to_rad(orbit_yaw_deg)
	var horiz: float = dist * cos(pitch_rad)
	var dy: float = dist * sin(pitch_rad)
	var dx: float = horiz * sin(yaw_rad)
	var dz: float = horiz * cos(yaw_rad)
	cam_target = Vector3(target_x, 0.15, target_z)
	var cam_pos := Vector3(target_x + dx, 0.15 + dy, target_z + dz)
	cam_xform = Transform3D(Basis.looking_at(cam_target - cam_pos, Vector3.UP), cam_pos)
	if camera != null:
		camera.fov = cam_fov
		camera.transform = cam_xform


func _project_point(wp: Vector3) -> Vector2:
	var inv: Transform3D = cam_xform.affine_inverse()
	var local: Vector3 = inv * wp
	var d: float = maxf(0.001, -local.z)
	var tan_y: float = tan(deg_to_rad(cam_fov * 0.5))
	var aspect: float = viewport_w / maxf(1.0, viewport_h)
	var tan_x: float = tan_y * aspect
	var ndc_x: float = local.x / (d * tan_x)
	var ndc_y: float = local.y / (d * tan_y)
	return Vector2((ndc_x * 0.5 + 0.5) * viewport_w, (-ndc_y * 0.5 + 0.5) * viewport_h)


func _project_corners_rect(corners: Array) -> Array:
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for c in corners:
		var p: Vector2 = _project_point(c)
		if p.x < min_x: min_x = p.x
		if p.x > max_x: max_x = p.x
		if p.y < min_y: min_y = p.y
		if p.y > max_y: max_y = p.y
	return [
		round(min_x * 10.0) / 10.0,
		round(min_y * 10.0) / 10.0,
		round((max_x - min_x) * 10.0) / 10.0,
		round((max_y - min_y) * 10.0) / 10.0,
	]


func fit_camera(hud_top_px: float, hud_bottom_px: float, safe_left_px: float = 0.0, safe_right_px: float = 0.0) -> void:
	var vw: float = maxf(200.0, viewport_w)
	var vh: float = maxf(200.0, viewport_h)
	var aspect: float = vw / vh
	orient = "landscape" if aspect >= 0.95 else "portrait"
	_configure_tray_layout()

	cam_fov = 42.0
	cam_pitch_deg = 67.0 if orient == "portrait" else 64.0

	var top_safe: float = maxf(hud_top_px if hud_top_px > 0.0 else (110.0 if orient == "portrait" else 76.0), vh * 0.06)
	var bot_safe: float = maxf(hud_bottom_px if hud_bottom_px > 0.0 else (96.0 if orient == "portrait" else 68.0), vh * 0.058)
	var side_margin: float = maxf(10.0, vw * 0.032) if orient == "portrait" else maxf(28.0, vw * 0.052)
	var safe_l: float = maxf(side_margin, safe_left_px + 8.0)
	var safe_r: float = vw - maxf(side_margin, safe_right_px + 8.0)
	var safe_t: float = top_safe + 6.0
	var safe_b: float = vh - bot_safe - 6.0
	var safe_w: float = maxf(100.0, safe_r - safe_l)
	var safe_h: float = maxf(100.0, safe_b - safe_t)
	var safe_cx: float = (safe_l + safe_r) * 0.5
	var safe_cy: float = (safe_t + safe_b) * 0.5

	var all_corners: Array
	if orient == "landscape":
		all_corners = [
			Vector3(-5.23, -0.4, -5.23), Vector3(9.25, -0.4, -5.23), Vector3(-5.23, -0.4, 5.23), Vector3(9.25, -0.4, 5.23),
			Vector3(-5.23, 0.9, -5.23), Vector3(9.25, 0.9, -5.23), Vector3(-5.23, 0.9, 5.23), Vector3(9.25, 0.9, 5.23),
		]
	else:
		all_corners = [
			Vector3(-5.18, -0.4, -5.18), Vector3(5.18, -0.4, -5.18), Vector3(-5.18, -0.4, 5.18), Vector3(5.18, -0.4, 5.18),
			Vector3(-4.65, -0.4, 8.45), Vector3(4.65, -0.4, 8.45),
			Vector3(-5.18, 0.9, -5.18), Vector3(5.18, 0.9, -5.18), Vector3(-5.18, 0.9, 5.18), Vector3(5.18, 0.9, 5.18),
			Vector3(-4.65, 0.9, 8.45), Vector3(4.65, 0.9, 8.45),
		]

	var tx: float = 2.0 if orient == "landscape" else 0.0
	var tz: float = 0.0 if orient == "landscape" else 1.75

	var lo: float = 8.0
	var hi: float = 65.0
	for _iter in range(16):
		var mid: float = (lo + hi) * 0.5
		_position_camera(mid, tx, tz)
		var rect: Array = _project_corners_rect(all_corners)
		if float(rect[2]) <= safe_w and float(rect[3]) <= safe_h:
			hi = mid
		else:
			lo = mid
	cam_dist = hi

	for _pass in range(4):
		_position_camera(cam_dist, tx, tz)
		var r_now: Array = _project_corners_rect(all_corners)
		var cur_cx: float = float(r_now[0]) + float(r_now[2]) * 0.5
		var cur_cy: float = float(r_now[1]) + float(r_now[3]) * 0.5
		var err_x: float = cur_cx - safe_cx
		var err_y: float = cur_cy - safe_cy
		var world_per_px_x: float = (14.5 if orient == "landscape" else 10.5) / maxf(1.0, float(r_now[2]))
		var world_per_px_z: float = (10.5 if orient == "landscape" else 13.9) / maxf(1.0, float(r_now[3]))
		tx += err_x * world_per_px_x * 0.7
		tz += err_y * world_per_px_z * 0.7

	if orient == "portrait":
		_position_camera(cam_dist, tx, tz)
		var b_corners := [
			Vector3(-5.0, 0.0, -5.0), Vector3(5.0, 0.0, -5.0), Vector3(-5.0, 0.0, 5.0), Vector3(5.0, 0.0, 5.0),
			Vector3(-5.0, 0.82, -5.0), Vector3(5.0, 0.82, -5.0), Vector3(-5.0, 0.82, 5.0), Vector3(5.0, 0.82, 5.0),
		]
		var b_rect: Array = _project_corners_rect(b_corners)
		var target_bw: float = vw * 0.89
		if float(b_rect[2]) < target_bw:
			var scale_ratio: float = float(b_rect[2]) / target_bw
			var tighter: float = cam_dist * scale_ratio
			_position_camera(tighter, tx, tz)
			var r_test: Array = _project_corners_rect(all_corners)
			if float(r_test[3]) <= safe_h and float(r_test[2]) <= vw * 0.96:
				cam_dist = tighter
				var ey: float = (float(r_test[1]) + float(r_test[3]) * 0.5) - safe_cy
				tz += ey * (13.6 / maxf(1.0, float(r_test[3]))) * 0.75

	_position_camera(cam_dist, tx, tz)

	var board_corners := [
		Vector3(-5.0, 0.0, -5.0), Vector3(5.0, 0.0, -5.0), Vector3(-5.0, 0.0, 5.0), Vector3(5.0, 0.0, 5.0),
		Vector3(-5.0, 0.82, -5.0), Vector3(5.0, 0.82, -5.0), Vector3(-5.0, 0.82, 5.0), Vector3(5.0, 0.82, 5.0),
	]
	var board_rect: Array = _project_corners_rect(board_corners)

	var slot_rects: Array = []
	var t_min_x: float = INF
	var t_max_x: float = -INF
	var t_min_y: float = INF
	var t_max_y: float = -INF
	for k in range(3):
		var s: Dictionary = tray_slot_centers[k]
		var hw: float = float(s["w"]) * 0.5
		var hd: float = float(s["d"]) * 0.5
		var sx: float = float(s["x"])
		var sz: float = float(s["z"])
		var sr: Array = _project_corners_rect([
			Vector3(sx - hw, 0.0, sz - hd), Vector3(sx + hw, 0.0, sz - hd),
			Vector3(sx - hw, 0.0, sz + hd), Vector3(sx + hw, 0.0, sz + hd),
		])
		slot_rects.append(sr)
		if float(sr[0]) < t_min_x: t_min_x = float(sr[0])
		if float(sr[1]) < t_min_y: t_min_y = float(sr[1])
		if float(sr[0]) + float(sr[2]) > t_max_x: t_max_x = float(sr[0]) + float(sr[2])
		if float(sr[1]) + float(sr[3]) > t_max_y: t_max_y = float(sr[1]) + float(sr[3])

	var tray_rect: Array = [
		round(t_min_x * 10.0) / 10.0,
		round(t_min_y * 10.0) / 10.0,
		round((t_max_x - t_min_x) * 10.0) / 10.0,
		round((t_max_y - t_min_y) * 10.0) / 10.0,
	]

	# Non-overlapping expanded 2D tray hit rects (+10px padding, >= 44x44)
	var hit_pad: float = 10.0
	var raw_hits: Array = []
	for hk in range(3):
		var srh: Array = slot_rects[hk]
		var hx0: float = float(srh[0]) - hit_pad
		var hy0: float = float(srh[1]) - hit_pad
		var hx1: float = float(srh[0]) + float(srh[2]) + hit_pad
		var hy1: float = float(srh[1]) + float(srh[3]) + hit_pad
		if hx1 - hx0 < 44.0:
			var hcx: float = (hx0 + hx1) * 0.5
			hx0 = hcx - 22.0; hx1 = hcx + 22.0
		if hy1 - hy0 < 44.0:
			var hcy: float = (hy0 + hy1) * 0.5
			hy0 = hcy - 22.0; hy1 = hcy + 22.0
		raw_hits.append([hx0, hy0, hx1, hy1])

	if orient == "landscape":
		for hl in range(2):
			if float(raw_hits[hl][3]) > float(raw_hits[hl + 1][1]) - 1.0:
				var mid_y: float = (float(slot_rects[hl][1]) + float(slot_rects[hl][3]) + float(slot_rects[hl + 1][1])) * 0.5
				raw_hits[hl][3] = mid_y - 0.5
				raw_hits[hl + 1][1] = mid_y + 0.5
	else:
		for hp in range(2):
			if float(raw_hits[hp][2]) > float(raw_hits[hp + 1][0]) - 1.0:
				var mid_x: float = (float(slot_rects[hp][0]) + float(slot_rects[hp][2]) + float(slot_rects[hp + 1][0])) * 0.5
				raw_hits[hp][2] = mid_x - 0.5
				raw_hits[hp + 1][0] = mid_x + 0.5

	tray_hit_rects = []
	for b in raw_hits:
		tray_hit_rects.append([
			round(float(b[0]) * 10.0) / 10.0,
			round(float(b[1]) * 10.0) / 10.0,
			round((float(b[2]) - float(b[0])) * 10.0) / 10.0,
			round((float(b[3]) - float(b[1])) * 10.0) / 10.0,
		])

	cached_layout = {
		"orient": orient,
		"board": board_rect,
		"tray": tray_rect,
		"viewport": [vw, vh],
		"params": {
			"fov": cam_fov,
			"pitchDeg": round((cam_pitch_deg + orbit_pitch_deg) * 10.0) / 10.0,
			"yawDeg": round(orbit_yaw_deg * 10.0) / 10.0,
			"distance": round(cam_dist * 100.0) / 100.0,
			"target": [round(tx * 100.0) / 100.0, 0.15, round(tz * 100.0) / 100.0],
			"traySlots": slot_rects,
			"safeRect": [round(safe_l), round(safe_t), round(safe_w), round(safe_h)],
		},
	}


func resize(w: float, h: float, hud_top_px: float, hud_bottom_px: float, safe_left_px: float = 0.0, safe_right_px: float = 0.0) -> void:
	viewport_w = maxf(1.0, w)
	viewport_h = maxf(1.0, h)
	fit_camera(hud_top_px, hud_bottom_px, safe_left_px, safe_right_px)


func set_orbit(yaw_deg: float, pitch_deg: float, hud_top_px: float, hud_bottom_px: float) -> void:
	orbit_yaw_deg = clampf(yaw_deg, -10.0, 10.0)
	orbit_pitch_deg = clampf(pitch_deg, -8.0, 8.0)
	fit_camera(hud_top_px, hud_bottom_px)


func reset_orbit(hud_top_px: float, hud_bottom_px: float) -> void:
	set_orbit(0.0, 0.0, hud_top_px, hud_bottom_px)


func get_layout() -> Dictionary:
	return cached_layout


func get_tray_hit_rects() -> Array:
	return tray_hit_rects


func is_float_visible() -> bool:
	return float_visible_state


func get_visual() -> Dictionary:
	return vis_stats.duplicate()


# ── Raycasting & Screen Projection ──

func world_to_client(wx: float, wy: float, wz: float) -> Vector2:
	return _project_point(Vector3(wx, wy, wz))


func client_to_board_point(sx: float, sy: float) -> Variant:
	var ndc_x: float = (sx / maxf(1.0, viewport_w)) * 2.0 - 1.0
	var ndc_y: float = -(sy / maxf(1.0, viewport_h)) * 2.0 + 1.0
	var tan_y: float = tan(deg_to_rad(cam_fov * 0.5))
	var aspect: float = viewport_w / maxf(1.0, viewport_h)
	var tan_x: float = tan_y * aspect
	var dir_local := Vector3(ndc_x * tan_x, ndc_y * tan_y, -1.0).normalized()
	var dir_world: Vector3 = (cam_xform.basis * dir_local).normalized()
	if absf(dir_world.y) < 0.0001:
		return null
	var t_hit: float = -cam_xform.origin.y / dir_world.y
	if t_hit < 0.0:
		return null
	return cam_xform.origin + dir_world * t_hit


func hit_test_tray(sx: float, sy: float) -> int:
	for i in range(tray_hit_rects.size()):
		var r: Array = tray_hit_rects[i]
		if sx >= float(r[0]) and sx <= float(r[0]) + float(r[2]) and sy >= float(r[1]) and sy <= float(r[1]) + float(r[3]):
			return i
	var pt = client_to_board_point(sx, sy)
	if pt == null:
		return -1
	var best_idx: int = -1
	var best_dist: float = INF
	for j in range(3):
		var s: Dictionary = tray_slot_centers[j]
		var max_hx: float = minf(float(s["w"]) * 0.62, 1.56) if orient == "portrait" else float(s["w"]) * 0.62
		var max_hz: float = minf(float(s["d"]) * 0.62, 1.66) if orient == "landscape" else float(s["d"]) * 0.62
		var dx: float = absf(pt.x - float(s["x"]))
		var dz: float = absf(pt.z - float(s["z"]))
		if dx <= max_hx and dz <= max_hz:
			var d2: float = dx * dx + dz * dz
			if d2 < best_dist:
				best_dist = d2
				best_idx = j
	return best_idx


func hit_test_board(sx: float, sy: float, touch_lift_cells: float = 0.0, tolerance: float = -1.0) -> Variant:
	var pt = client_to_board_point(sx, sy)
	if pt == null:
		return null
	var tol: float = tolerance if tolerance >= 0.0 else (BlConst.TOUCH_BOARD_TOL if touch_lift_cells > 0.0 else BlConst.MOUSE_BOARD_TOL)
	var x: float = pt.x
	var z: float = pt.z - touch_lift_cells
	if x < -5.0 - tol or x > 5.0 + tol or z < -5.0 - tol or z > 5.0 + tol:
		return null
	var c: int = clampi(int(floor(x + 5.0)), 0, 9)
	var r: int = clampi(int(floor(z + 5.0)), 0, 9)
	return Vector2i(r, c)


# ── FX Spawners ──

func spawn_shockwave(r: float, c: float, is_large: bool, now_ms: float) -> void:
	for s in shock_pool:
		if not s["active"]:
			s["active"] = true
			s["t0"] = now_ms
			s["dur"] = 330.0 if is_large else 250.0
			s["x"] = c - 4.5
			s["z"] = r - 4.5
			s["max_r"] = 5.6 if is_large else 3.5
			var mat: StandardMaterial3D = s["mat"]
			mat.albedo_color = Color(1.0, 0.73, 0.33, 0.55) if is_large else Color(1.0, 0.67, 0.16, 0.52)
			var m: MeshInstance3D = s["mesh"]
			m.position = Vector3(s["x"], 0.25, s["z"])
			m.scale = Vector3(0.3, 1.0, 0.3)
			m.visible = true
			return


func _alloc_flame_slot(is_fireball: bool) -> Dictionary:
	var cap: int = MAX_FLAMES_LOW if is_low_perf else MAX_FLAMES_HIGH
	var oldest_idx: int = 0
	var oldest_score: float = INF
	for i in range(cap):
		if not flame_pool[i]["active"]:
			return flame_pool[i]
		var sc: float = float(flame_pool[i]["t0"]) + (1e6 if (flame_pool[i]["is_fireball"] and not is_fireball) else 0.0)
		if sc < oldest_score:
			oldest_score = sc
			oldest_idx = i
	return flame_pool[oldest_idx]


func _spawn_flame_sprite(opts: Dictionary) -> void:
	var slot: Dictionary = _alloc_flame_slot(bool(opts.get("is_fireball", false)))
	slot["active"] = true
	slot["is_fireball"] = bool(opts.get("is_fireball", false))
	slot["t0"] = float(opts.get("t0", 0.0))
	slot["delay"] = float(opts.get("delay", 0.0))
	slot["dur"] = float(opts.get("dur", 400.0))
	slot["x0"] = float(opts.get("x", 0.0))
	slot["y0"] = float(opts.get("y", 0.4))
	slot["z0"] = float(opts.get("z", 0.0))
	slot["vx"] = float(opts.get("vx", 0.0))
	slot["vy"] = float(opts.get("vy", 0.0))
	slot["vz"] = float(opts.get("vz", 0.0))
	slot["ay"] = float(opts.get("ay", 0.0))
	slot["s0"] = float(opts.get("s0", 0.5))
	slot["s1"] = float(opts.get("s1", 1.4))
	slot["peak_alpha"] = float(opts.get("peak_alpha", 0.92))
	slot["cr0"] = float(opts.get("cr0", 1.0))
	slot["cg0"] = float(opts.get("cg0", 0.98))
	slot["cb0"] = float(opts.get("cb0", 0.82))
	slot["cr1"] = float(opts.get("cr1", 1.0))
	slot["cg1"] = float(opts.get("cg1", 0.50))
	slot["cb1"] = float(opts.get("cb1", 0.08))
	slot["cr2"] = float(opts.get("cr2", 0.86))
	slot["cg2"] = float(opts.get("cg2", 0.12))
	slot["cb2"] = float(opts.get("cb2", 0.02))
	var tidx: int = int(opts.get("tex_idx", 0)) % 3
	var sp: Sprite3D = slot["sprite"]
	sp.texture = tex_flames[tidx]
	sp.material_override = mat_flame_shared[tidx]


func _spawn_embers_at(wx: float, wz: float, count: int, is_large: bool, now_ms: float) -> void:
	if is_low_perf or count <= 0:
		return
	for _i in range(count):
		var slot: Dictionary = ember_pool[0]
		var oldest: float = INF
		var found: bool = false
		for em in ember_pool:
			if not em["active"]:
				slot = em
				found = true
				break
			if float(em["t0"]) < oldest:
				oldest = float(em["t0"])
				slot = em
		var ang: float = _fx_rand() * TAU
		var spd: float = (1.5 if is_large else 0.8) + _fx_rand() * (3.2 if is_large else 1.9)
		slot["active"] = true
		slot["t0"] = now_ms
		slot["dur"] = (540.0 if is_large else 480.0) + _fx_rand() * 110.0
		slot["x0"] = wx + (_fx_rand() - 0.5) * (0.9 if is_large else 0.4)
		slot["y0"] = 0.45 + _fx_rand() * 0.45
		slot["z0"] = wz + (_fx_rand() - 0.5) * (0.9 if is_large else 0.4)
		slot["vx"] = cos(ang) * spd
		slot["vy"] = (4.2 if is_large else 3.1) + _fx_rand() * (3.8 if is_large else 2.8)
		slot["vz"] = sin(ang) * spd
		var hot: float = _fx_rand()
		slot["cr"] = 1.0
		slot["cg"] = 0.55 + hot * 0.42
		slot["cb"] = 0.10 + hot * 0.45


func spawn_wave_flames(bomb_cells: Array, blast_cells: Array, is_large_wave: bool, now_ms: float, immediate: bool = false) -> void:
	var cap: int = MAX_FLAMES_LOW if is_low_perf else MAX_FLAMES_HIGH
	var used: int = 0
	var bomb_count: int = maxi(1, bomb_cells.size())
	var tongues_per_bomb: int = (6 if is_low_perf else clampi(24 / bomb_count, 8, 18)) if is_large_wave else (3 if is_low_perf else clampi(18 / bomb_count, 4, 7))
	var fireballs_per_bomb: int = (2 if is_low_perf else 3) if is_large_wave else (1 if is_low_perf else 2)
	var embers_per_bomb: int = 0 if is_low_perf else (maxi(12, 24 / bomb_count) if is_large_wave else maxi(6, 12 / bomb_count))

	for bc in bomb_cells:
		var wx: float = float(bc[1]) - 4.5
		var wz: float = float(bc[0]) - 4.5
		for fb in range(fireballs_per_bomb):
			if used >= cap:
				break
			var ox: float = (_fx_rand() - 0.5) * (0.55 if is_large_wave else 0.25) if fb > 0 else 0.0
			var oz: float = (_fx_rand() - 0.5) * (0.55 if is_large_wave else 0.25) if fb > 0 else 0.0
			_spawn_flame_sprite({
				"is_fireball": true,
				"t0": now_ms,
				"delay": 0.0 if immediate else float(fb * 22),
				"dur": (440.0 if is_low_perf else (570.0 + fb * 35.0)) if is_large_wave else (340.0 if is_low_perf else (400.0 + fb * 30.0)),
				"x": wx + ox, "y": (0.95 if is_large_wave else 0.60) + fb * 0.18, "z": wz + oz,
				"vx": ox * 0.4, "vy": 0.85 if is_large_wave else 0.55, "vz": oz * 0.4, "ay": 0.4,
				"s0": (1.1 + fb * 0.15) if is_large_wave else (0.85 + fb * 0.1),
				"s1": (4.35 + fb * 0.22) if is_large_wave else (2.45 + fb * 0.28),
				"peak_alpha": 0.98 if is_large_wave else 0.95,
				"tex_idx": 0 if fb == 0 else 2,
			})
			used += 1

		for ti in range(tongues_per_bomb):
			if used >= cap:
				break
			var ang: float = (float(ti) / float(maxi(1, tongues_per_bomb))) * TAU + _fx_rand() * 0.45
			var rad: float = (0.35 if is_large_wave else 0.18) + _fx_rand() * (0.75 if is_large_wave else 0.35)
			var r_spd: float = (1.4 if is_large_wave else 0.7) + _fx_rand() * (2.2 if is_large_wave else 1.3)
			_spawn_flame_sprite({
				"is_fireball": false,
				"t0": now_ms,
				"delay": (0.0 if ti < 6 else floor(_fx_rand() * 35.0)) if immediate else floor(_fx_rand() * 65.0),
				"dur": (390.0 if is_low_perf else (520.0 + _fx_rand() * 120.0)) if is_large_wave else (300.0 if is_low_perf else (360.0 + _fx_rand() * 100.0)),
				"x": wx + cos(ang) * rad, "y": 0.38 + _fx_rand() * 0.28, "z": wz + sin(ang) * rad,
				"vx": cos(ang) * r_spd, "vy": (2.6 if is_large_wave else 2.1) + _fx_rand() * (2.6 if is_large_wave else 1.9),
				"vz": sin(ang) * r_spd, "ay": 1.2,
				"s0": 0.70 if is_large_wave else 0.52,
				"s1": (1.75 + _fx_rand() * 0.45) if is_large_wave else (1.28 + _fx_rand() * 0.25),
				"peak_alpha": 0.94,
				"tex_idx": 1 if (ti % 2 == 0) else 2,
			})
			used += 1

		_spawn_embers_at(wx, wz, embers_per_bomb, is_large_wave, now_ms)

	var remaining: int = maxi(0, cap - used)
	if not blast_cells.is_empty() and remaining > 0:
		var per_cell: int = 1 if is_low_perf else clampi(remaining / blast_cells.size(), 1, 3)
		var step_inc: float = float(blast_cells.size()) / float(remaining) if blast_cells.size() > remaining else 1.0
		var ci_f: float = 0.0
		while int(ci_f) < blast_cells.size() and used < cap:
			var cell: Array = blast_cells[int(ci_f)]
			var cx: float = float(cell[1]) - 4.5
			var cz: float = float(cell[0]) - 4.5
			for sub in range(per_cell):
				if used >= cap:
					break
				_spawn_flame_sprite({
					"is_fireball": false,
					"t0": now_ms,
					"delay": (0.0 if sub == 0 else floor(_fx_rand() * 50.0)) if immediate else floor(_fx_rand() * 120.0),
					"dur": (300.0 + _fx_rand() * 70.0) if is_low_perf else (380.0 + _fx_rand() * 140.0),
					"x": cx + (_fx_rand() - 0.5) * 0.5, "y": 0.36 + _fx_rand() * 0.24, "z": cz + (_fx_rand() - 0.5) * 0.5,
					"vx": (_fx_rand() - 0.5) * 0.45, "vy": 1.15 + _fx_rand() * 1.45, "vz": (_fx_rand() - 0.5) * 0.45, "ay": 0.8,
					"s0": 0.48, "s1": (1.22 + _fx_rand() * 0.18) if is_low_perf else (1.28 + _fx_rand() * 0.32),
					"peak_alpha": 0.90,
					"tex_idx": (sub + int(ci_f)) % 3,
				})
				used += 1
			ci_f += step_inc


func spawn_particles(blast_cells: Array, is_large: bool) -> void:
	if is_low_perf or blast_cells.is_empty():
		return
	var per_cell: int = clampi(36 / blast_cells.size(), 1, 3)
	for cell in blast_cells:
		var wx: float = float(cell[1]) - 4.5
		var wz: float = float(cell[0]) - 4.5
		for _k in range(per_cell):
			var slot: Dictionary = {}
			var found: bool = false
			for p in particles:
				if not p["active"]:
					slot = p
					found = true
					break
			if not found:
				return
			var ang: float = _fx_rand() * TAU
			var spd: float = (3.2 if is_large else 2.2) + _fx_rand() * 3.4
			slot["active"] = true
			slot["x"] = wx + (_fx_rand() - 0.5) * 0.5
			slot["y"] = 0.5 + _fx_rand() * 0.4
			slot["z"] = wz + (_fx_rand() - 0.5) * 0.5
			slot["vx"] = cos(ang) * spd
			slot["vy"] = 3.2 + _fx_rand() * 3.6
			slot["vz"] = sin(ang) * spd
			slot["max_life"] = 0.34 + _fx_rand() * 0.28
			slot["life"] = slot["max_life"]
			slot["rx"] = _fx_rand() * 6.0
			slot["ry"] = _fx_rand() * 6.0
			slot["color"] = PARTICLE_PALETTE[int(floor(_fx_rand() * PARTICLE_PALETTE.size())) % PARTICLE_PALETTE.size()]


func spawn_fx_demo(r: int, c: int, is_large: bool, now_ms: float) -> Dictionary:
	var cr: int = clampi(r, 0, 9)
	var cc: int = clampi(c, 0, 9)
	for f in flame_pool:
		f["active"] = false
		f["sprite"].visible = false
	for em in ember_pool:
		em["active"] = false
	var offs: Array = [
		[0, 0], [-1, 0], [1, 0], [0, -1], [0, 1],
		[-1, -1], [-1, 1], [1, -1], [1, 1],
		[-2, 0], [2, 0], [0, -2], [0, 2],
	] if is_large else [[0, 0], [-1, 0], [1, 0], [0, -1], [0, 1]]
	var blast_cells: Array = []
	for o in offs:
		var br: int = cr + int(o[0])
		var bc: int = cc + int(o[1])
		if br >= 0 and br < 10 and bc >= 0 and bc < 10:
			blast_cells.append([br, bc])
	spawn_shockwave(float(cr), float(cc), is_large, now_ms)
	spawn_wave_flames([[cr, cc]], blast_cells, is_large, now_ms, true)
	_sync_flames(now_ms)
	return {
		"flameSprites": vis_stats["flameSprites"],
		"embers": vis_stats["embers"],
		"fireballs": vis_stats["fireballs"],
	}


func clear_fx() -> void:
	for s in shock_pool:
		s["active"] = false
		s["mesh"].visible = false
	for p in particles:
		p["active"] = false
	for f in flame_pool:
		f["active"] = false
		f["sprite"].visible = false
	for em in ember_pool:
		em["active"] = false
	mm_embers.multimesh.visible_instance_count = 0
	mm_particles.multimesh.visible_instance_count = 0
	mm_clear.multimesh.visible_instance_count = 0
	mm_suck_bomb.multimesh.visible_instance_count = 0
	mm_blast_cell.multimesh.visible_instance_count = 0
	mm_blast_bomb.multimesh.visible_instance_count = 0
	active_particle_count = 0
	vis_stats["flameSprites"] = 0
	vis_stats["embers"] = 0
	vis_stats["fireballs"] = 0
	world_group.position = Vector3.ZERO


func _sync_flames(now_ms: float) -> void:
	var cap: int = MAX_FLAMES_LOW if is_low_perf else MAX_FLAMES_HIGH
	var active_flames: int = 0
	var active_fireballs: int = 0

	for i in range(MAX_FLAMES_HIGH):
		var f: Dictionary = flame_pool[i]
		var sp: Sprite3D = f["sprite"]
		if not f["active"] or i >= cap:
			if i >= cap:
				f["active"] = false
			if sp.visible:
				sp.visible = false
			continue
		var elapsed: float = now_ms - float(f["t0"]) - float(f["delay"])
		if elapsed >= float(f["dur"]):
			f["active"] = false
			sp.visible = false
			continue
		active_flames += 1
		if f["is_fireball"]:
			active_fireballs += 1
		if elapsed < 0.0:
			sp.visible = false
			continue

		var k: float = clampf(elapsed / float(f["dur"]), 0.0, 1.0)
		var age_sec: float = elapsed * 0.001
		var px: float = float(f["x0"]) + float(f["vx"]) * age_sec
		var py: float = float(f["y0"]) + float(f["vy"]) * age_sec + 0.5 * float(f["ay"]) * age_sec * age_sec
		var pz: float = float(f["z0"]) + float(f["vz"]) * age_sec
		var sc: float = lerpf(float(f["s0"]), float(f["s1"]), pow(k, 0.55))

		var env: float = (0.86 + 0.14 * (k / 0.14)) if k < 0.14 else pow(1.0 - (k - 0.14) / 0.86, 1.35)
		var alpha: float = clampf(env * float(f["peak_alpha"]), 0.0, 1.0)
		var cr: float
		var cg: float
		var cb: float
		if k < 0.35:
			var t1: float = k / 0.35
			cr = lerpf(float(f["cr0"]), float(f["cr1"]), t1)
			cg = lerpf(float(f["cg0"]), float(f["cg1"]), t1)
			cb = lerpf(float(f["cb0"]), float(f["cb1"]), t1)
		else:
			var t2: float = (k - 0.35) / 0.65
			cr = lerpf(float(f["cr1"]), float(f["cr2"]), t2)
			cg = lerpf(float(f["cg1"]), float(f["cg2"]), t2)
			cb = lerpf(float(f["cb1"]), float(f["cb2"]), t2)

		sp.position = Vector3(px, py, pz)
		sp.scale = Vector3(sc, sc, sc)
		sp.modulate = Color(cr, cg, cb, alpha)
		sp.visible = alpha > 0.01

	var active_embers: int = 0
	if not is_low_perf:
		for em in ember_pool:
			if not em["active"]:
				continue
			var e_el: float = now_ms - float(em["t0"])
			if e_el >= float(em["dur"]):
				em["active"] = false
				continue
			var ek: float = maxf(0.0, e_el / float(em["dur"]))
			var es: float = e_el * 0.001
			var ex: float = float(em["x0"]) + float(em["vx"]) * es
			var ey: float = maxf(0.06, float(em["y0"]) + float(em["vy"]) * es - 2.6 * es * es)
			var ez: float = float(em["z0"]) + float(em["vz"]) * es
			var fade: float = 1.0 - ek * ek
			mm_embers.multimesh.set_instance_transform(active_embers, Transform3D(Basis.IDENTITY, Vector3(ex, ey, ez)))
			mm_embers.multimesh.set_instance_color(active_embers, Color(float(em["cr"]) * fade, float(em["cg"]) * fade, float(em["cb"]) * fade, fade))
			active_embers += 1
		mm_embers.multimesh.visible_instance_count = active_embers
	else:
		mm_embers.multimesh.visible_instance_count = 0

	vis_stats["flameSprites"] = active_flames
	vis_stats["embers"] = active_embers
	vis_stats["fireballs"] = active_fireballs
	vis_stats["spriteTotal"] = cap


# ── Board & Game Sync ──

func _xf(pos: Vector3, sc: Vector3 = Vector3.ONE, rot_euler: Vector3 = Vector3.ZERO) -> Transform3D:
	var b: Basis = Basis.from_euler(rot_euler) if rot_euler != Vector3.ZERO else Basis.IDENTITY
	b = b.scaled(sc)
	return Transform3D(b, pos)


func _sync_board_from_grid(grid_data: Array, pops: Array, merges: Array, now_ms: float, t_sec: float, title_bob: bool) -> void:
	var visited := PackedByteArray()
	visited.resize(100)

	var bi: int = 0
	var rbi: int = 0
	var slbi: int = 0
	var capi: int = 0
	var fusi: int = 0
	var rspi: int = 0
	var slspi: int = 0
	var bigi: int = 0
	var big_belt_i: int = 0
	var sucki: int = 0
	var large_cell_count: int = 0
	var allow_anim: bool = not is_low_perf
	var low_y_small: float = 0.40 if is_low_perf else 0.0
	var low_y_big: float = 0.65 if is_low_perf else 0.0

	for r in range(10):
		for c in range(10):
			var v: int = int(grid_data[r][c])
			if v == 0:
				continue
			if v == BlConst.CELL_LARGE_BOMB:
				large_cell_count += 1
			var idx: int = r * 10 + c
			if visited[idx] != 0:
				continue

			# 2x2 LARGE_BOMB merge visual
			if (
				v == BlConst.CELL_LARGE_BOMB
				and r < 9 and c < 9
				and int(grid_data[r][c + 1]) == BlConst.CELL_LARGE_BOMB
				and int(grid_data[r + 1][c]) == BlConst.CELL_LARGE_BOMB
				and int(grid_data[r + 1][c + 1]) == BlConst.CELL_LARGE_BOMB
				and visited[idx + 1] == 0
				and visited[idx + 10] == 0
				and visited[idx + 11] == 0
			):
				visited[idx] = 1
				visited[idx + 1] = 1
				visited[idx + 10] = 1
				visited[idx + 11] = 1

				var bwx: float = float(c) - 4.0
				var bwz: float = float(r) - 4.0
				var bob_big: float = sin(t_sec * 1.8 + r * 0.5 + c * 0.7) * 0.08 if (title_bob and allow_anim) else 0.0
				var breath: float = (1.0 + 0.03 * sin(t_sec * (TAU / 1.2) + float(r + c))) if allow_anim else 1.0
				var merge_scale: float = 1.0

				for m in merges:
					if int(m["r"]) == r and int(m["c"]) == c:
						var mk: float = clampf((now_ms - float(m["t0"])) / BlConst.MERGE_ANIM_MS, 0.0, 1.0)
						if mk < 0.38:
							var sk: float = mk / 0.38
							var ease_in: float = sk * sk
							var offset: float = 0.5 * (1.0 - ease_in)
							var s_sub: float = maxf(0.15, 1.0 - ease_in * 0.65)
							var sub_d := [[-1, -1], [-1, 1], [1, -1], [1, 1]]
							for sd in sub_d:
								if sucki < 16:
									mm_suck_bomb.multimesh.set_instance_transform(
										sucki,
										_xf(Vector3(bwx + float(sd[1]) * offset, 0.05 + ease_in * 0.25 + low_y_small * s_sub, bwz + float(sd[0]) * offset), Vector3(s_sub, s_sub, s_sub))
									)
									sucki += 1
							merge_scale = 0.12 + 0.18 * ease_in
						else:
							var pk: float = (mk - 0.38) / 0.62
							merge_scale = (0.30 + (pk / 0.45) * 0.88) if pk < 0.45 else (1.18 - ((pk - 0.45) / 0.55) * 0.18)
						break

				var final_s: float = breath * merge_scale
				if bigi < 25:
					var sv := Vector3(final_s, final_s, final_s)
					mm_big_body.multimesh.set_instance_transform(bigi, _xf(Vector3(bwx, bob_big + low_y_big * final_s, bwz), sv))
					mm_big_cap.multimesh.set_instance_transform(bigi, _xf(Vector3(bwx, bob_big + 1.39 * final_s, bwz), sv))
					mm_big_fuse.multimesh.set_instance_transform(bigi, _xf(Vector3(bwx, bob_big, bwz), sv))

					var belt_y: float = bob_big + 0.65 * final_s
					var belt_off: float = 0.78 * final_s
					mm_big_belt.multimesh.set_instance_transform(big_belt_i, _xf(Vector3(bwx, belt_y, bwz + belt_off), sv)); big_belt_i += 1
					mm_big_belt.multimesh.set_instance_transform(big_belt_i, _xf(Vector3(bwx, belt_y, bwz - belt_off), sv)); big_belt_i += 1
					var side_sv := Vector3(final_s * 0.8795, final_s, final_s)
					mm_big_belt.multimesh.set_instance_transform(big_belt_i, _xf(Vector3(bwx + belt_off, belt_y, bwz), side_sv, Vector3(0.0, PI * 0.5, 0.0))); big_belt_i += 1
					mm_big_belt.multimesh.set_instance_transform(big_belt_i, _xf(Vector3(bwx - belt_off, belt_y, bwz), side_sv, Vector3(0.0, PI * 0.5, 0.0))); big_belt_i += 1

					var bsp: float = (1.05 + 0.28 * sin(t_sec * 6.0 * TAU + float(r) * 1.7 + float(c))) if allow_anim else 1.0
					mm_big_spark.multimesh.set_instance_transform(
						bigi,
						_xf(Vector3(bwx + BIG_SPARK_X * final_s, bob_big + BIG_SPARK_Y * final_s, bwz + BIG_SPARK_Z * final_s), Vector3.ONE * (final_s * bsp))
					)

					var halo_s: float = ((0.96 + 0.08 * sin(t_sec * (TAU / 1.2) + float(r))) if allow_anim else 1.0) * minf(1.1, final_s)
					mm_big_halo.multimesh.set_instance_transform(bigi, _xf(Vector3(bwx, 0.03, bwz), Vector3(halo_s, 1.0, halo_s)))
					bigi += 1
				continue

			visited[idx] = 1
			var scale_v: float = 1.0
			var drop_y: float = 0.0
			for p in pops:
				if int(p["r"]) == r and int(p["c"]) == c:
					var k: float = clampf((now_ms - float(p["t0"])) / BlConst.POP_MS, 0.0, 1.0)
					scale_v = 1.0 + 0.10 * sin(k * PI)
					if k < 0.45:
						drop_y = (1.0 - k / 0.45) * 0.55
					break

			var wx: float = float(c) - 4.5
			var wz: float = float(r) - 4.5
			var bob: float = sin(t_sec * 1.8 + float(r) * 0.5 + float(c) * 0.7) * 0.08 if (title_bob and allow_anim) else 0.0
			var sv2 := Vector3(scale_v, scale_v, scale_v)

			if v == BlConst.CELL_BLOCK:
				mm_block.multimesh.set_instance_transform(bi, _xf(Vector3(wx, 0.41 * scale_v + drop_y + bob, wz), sv2))
				bi += 1
			elif v == BlConst.CELL_BOMB or v == BlConst.CELL_LARGE_BOMB:
				var base_y: float = drop_y + bob
				var body_xf: Transform3D = _xf(Vector3(wx, base_y + low_y_small * scale_v, wz), sv2)
				if v == BlConst.CELL_BOMB:
					mm_bomb_red.multimesh.set_instance_transform(rbi, body_xf)
					rbi += 1
				else:
					mm_single_large.multimesh.set_instance_transform(slbi, body_xf)
					slbi += 1
				mm_bomb_cap.multimesh.set_instance_transform(capi, _xf(Vector3(wx, base_y + 0.85 * scale_v, wz), sv2))
				capi += 1
				mm_bomb_fuse.multimesh.set_instance_transform(fusi, _xf(Vector3(wx, base_y, wz), sv2))
				fusi += 1

				var spp: float = (1.05 + 0.25 * sin(t_sec * 6.0 * TAU + float(r) * 1.9 + float(c) * 2.3)) if allow_anim else 1.0
				var sp_xf: Transform3D = _xf(
					Vector3(wx + SMALL_SPARK_X * scale_v, base_y + SMALL_SPARK_Y * scale_v, wz + SMALL_SPARK_Z * scale_v),
					Vector3.ONE * (scale_v * spp)
				)
				if v == BlConst.CELL_BOMB:
					mm_bomb_spark.multimesh.set_instance_transform(rspi, sp_xf)
					rspi += 1
				else:
					mm_single_large_spark.multimesh.set_instance_transform(slspi, sp_xf)
					slspi += 1

	mm_block.multimesh.visible_instance_count = bi
	mm_bomb_red.multimesh.visible_instance_count = rbi
	mm_single_large.multimesh.visible_instance_count = slbi
	mm_bomb_cap.multimesh.visible_instance_count = capi
	mm_bomb_fuse.multimesh.visible_instance_count = fusi
	mm_bomb_spark.multimesh.visible_instance_count = rspi
	mm_single_large_spark.multimesh.visible_instance_count = slspi
	mm_big_body.multimesh.visible_instance_count = bigi
	mm_big_belt.multimesh.visible_instance_count = big_belt_i
	mm_big_cap.multimesh.visible_instance_count = bigi
	mm_big_fuse.multimesh.visible_instance_count = bigi
	mm_big_spark.multimesh.visible_instance_count = bigi
	mm_big_halo.multimesh.visible_instance_count = bigi
	mm_suck_bomb.multimesh.visible_instance_count = sucki

	vis_stats["blocks"] = bi
	vis_stats["bombs"] = rbi
	vis_stats["largeCells"] = large_cell_count
	vis_stats["bigBombs"] = bigi
	vis_stats["singleLargeBombs"] = slbi
	vis_stats["meshTotal"] = bi + rbi + slbi + bigi


func sync_title(t_sec: float) -> void:
	_sync_board_from_grid(_title_demo_grid, [], [], t_sec * 1000.0, t_sec, true)
	mm_tray_block.multimesh.visible_instance_count = 0
	mm_tray_bomb.multimesh.visible_instance_count = 0
	mm_tray_cap.multimesh.visible_instance_count = 0
	mm_tray_fuse.multimesh.visible_instance_count = 0
	mm_tray_spark.multimesh.visible_instance_count = 0
	mm_float_block.multimesh.visible_instance_count = 0
	mm_float_bomb.multimesh.visible_instance_count = 0
	mm_float_cap.multimesh.visible_instance_count = 0
	mm_float_fuse.multimesh.visible_instance_count = 0
	mm_float_spark.multimesh.visible_instance_count = 0
	float_halo_mesh.visible = false
	float_visible_state = false
	mm_ghost_ok.multimesh.visible_instance_count = 0
	mm_ghost_no.multimesh.visible_instance_count = 0
	mm_ghost_xd.multimesh.visible_instance_count = 0
	mm_ghost_xw.multimesh.visible_instance_count = 0
	mm_blast_cell.multimesh.visible_instance_count = 0
	mm_blast_bomb.multimesh.visible_instance_count = 0
	mm_clear.multimesh.visible_instance_count = 0
	cursor_group.visible = false
	for b in tray_borders:
		b.material_override = mat_tray_idle
	world_group.position = Vector3.ZERO


func sync_game(game: BlGame, fx: Dictionary, t_sec: float, dt_sec: float) -> void:
	var now_ms: float = float(fx["time_ms"])
	var low_y_small: float = 0.40 if is_low_perf else 0.0

	# 1. Board shake (HIGH only)
	if not is_low_perf and now_ms < float(fx["shake_until"]) and float(fx["shake_dur"]) > 0.0:
		var rem: float = (float(fx["shake_until"]) - now_ms) / float(fx["shake_dur"])
		var amp_w: float = (float(fx["shake_amp"]) * rem * rem) * 0.032
		world_group.position = Vector3((_fx_rand() - 0.5) * amp_w * 2.0, 0.0, (_fx_rand() - 0.5) * amp_w * 2.0)
	else:
		world_group.position = Vector3.ZERO

	# 2. Board cells
	_sync_board_from_grid(game.grid.data, fx["pops"], fx["merges"], now_ms, t_sec, false)

	# 3. Clear afterimage cubes
	var ci: int = 0
	for cl in fx["clears"]:
		if ci >= MAX_CLEARS:
			break
		var ck: float = (now_ms - float(cl["t0"])) / BlConst.CLEAR_MS
		if ck <= 0.0 or ck >= 1.0:
			continue
		var sv: float = (1.0 + ck * 0.52) if ck < 0.35 else maxf(0.02, 1.18 * (1.0 - (ck - 0.35) / 0.65))
		mm_clear.multimesh.set_instance_transform(
			ci,
			_xf(Vector3(float(cl["c"]) - 4.5, 0.42 + ck * 0.65, float(cl["r"]) - 4.5), Vector3.ONE * sv, Vector3(ck * 1.4, ck * 1.9, 0.0))
		)
		ci += 1
	mm_clear.multimesh.visible_instance_count = ci

	# 4. Active Wave Blast Highlights
	var bci: int = 0
	var bbi: int = 0
	if game.state == BlConst.STATE_EXPLODING and game.current_wave < game.chain.size():
		var step: BlBlast.ChainStep = game.chain[game.current_wave]
		var bomb_lookup: Dictionary = {}
		for bp in step.bomb_cells:
			bomb_lookup["%d,%d" % [int(bp[0]), int(bp[1])]] = true
		var b_pulse: float = 0.92 + 0.08 * sin(t_sec * 22.0)
		for cell in step.blast_cells:
			var r: int = int(cell[0])
			var c: int = int(cell[1])
			var is_b: bool = bomb_lookup.has("%d,%d" % [r, c])
			var occ: bool = game.grid.get_cell(r, c) != 0
			var yh: float = 0.92 if occ else 0.08
			var xf_b: Transform3D = _xf(Vector3(float(c) - 4.5, yh, float(r) - 4.5), Vector3(b_pulse, 1.0, b_pulse))
			if is_b and bbi < 40:
				mm_blast_bomb.multimesh.set_instance_transform(bbi, xf_b)
				bbi += 1
			elif bci < 100:
				mm_blast_cell.multimesh.set_instance_transform(bci, xf_b)
				bci += 1
	mm_blast_cell.multimesh.visible_instance_count = bci
	mm_blast_bomb.multimesh.visible_instance_count = bbi

	# 5. Ghost Preview + 140ms reject pulse
	var rej_rem: float = clampf((float(fx["reject_pulse_until"]) - now_ms) / 140.0, 0.0, 1.0) if now_ms < float(fx["reject_pulse_until"]) else 0.0
	mat_ghost_no.albedo_color = Color(1.0, 0.27, 0.27, 0.48 + 0.44 * rej_rem) if rej_rem > 0.25 else Color(0.863, 0.0, 0.0, 0.48 + 0.44 * rej_rem)
	mat_ghost_ok.albedo_color = Color(1.0, 0.33, 0.33, 0.48 + 0.34 * rej_rem) if rej_rem > 0.25 else Color(0.0, 0.863, 0.392, 0.48 + 0.34 * rej_rem)

	var g_ok: int = 0
	var g_no: int = 0
	var g_xd: int = 0
	var g_xw: int = 0
	if game.state == BlConst.STATE_DRAGGING and game.dragged != null:
		var valid: bool = game.valid_pos
		var g_pulse: float = 1.0 if valid else (0.94 + 0.06 * sin(t_sec * 14.0))
		for blk in game.dragged.blocks:
			var gr: int = game.drag_r + int(blk[0])
			var gc: int = game.drag_c + int(blk[1])
			var gx: float = float(gc) - 4.5
			var gz: float = float(gr) - 4.5
			var occ_g: bool = gr >= 0 and gr < 10 and gc >= 0 and gc < 10 and game.grid.get_cell(gr, gc) != 0
			var gy: float = 0.62 if occ_g else 0.45
			var gxf: Transform3D = _xf(Vector3(gx, gy, gz), Vector3.ONE * g_pulse)
			if valid and g_ok < 9:
				mm_ghost_ok.multimesh.set_instance_transform(g_ok, gxf)
				g_ok += 1
			elif not valid and g_no < 9:
				mm_ghost_no.multimesh.set_instance_transform(g_no, gxf)
				g_no += 1
				var xy: float = gy + 0.46
				for diag in [PI * 0.25, -PI * 0.25]:
					mm_ghost_xd.multimesh.set_instance_transform(g_xd, _xf(Vector3(gx, xy - 0.02, gz), Vector3(1.08, 1.0, 1.55), Vector3(0.0, diag, 0.0)))
					g_xd += 1
					mm_ghost_xw.multimesh.set_instance_transform(g_xw, _xf(Vector3(gx, xy + 0.02, gz), Vector3(0.95, 1.0, 0.85), Vector3(0.0, diag, 0.0)))
					g_xw += 1
	mm_ghost_ok.multimesh.visible_instance_count = g_ok
	mm_ghost_no.multimesh.visible_instance_count = g_no
	mm_ghost_xd.multimesh.visible_instance_count = g_xd
	mm_ghost_xw.multimesh.visible_instance_count = g_xw

	# 5b. Floating 3D Piece above ghost
	var fbi: int = 0
	var fbmi: int = 0
	if game.state == BlConst.STATE_DRAGGING and game.dragged != null:
		var fp: BlPieces.Piece = game.dragged
		var f_allow_bob: bool = not is_low_perf
		var f_bob: float = sin(t_sec * (TAU / 2.2)) * 0.04 if f_allow_bob else 0.0
		var f_base_y: float = 1.05 + f_bob
		var f_scale: float = 1.04
		var f_sv := Vector3.ONE * f_scale
		var f_min_x: float = INF
		var f_max_x: float = -INF
		var f_min_z: float = INF
		var f_max_z: float = -INF
		for i in range(fp.blocks.size()):
			var fr: int = game.drag_r + int(fp.blocks[i][0])
			var fc: int = game.drag_c + int(fp.blocks[i][1])
			var fxw: float = float(fc) - 4.5
			var fzw: float = float(fr) - 4.5
			if fxw < f_min_x: f_min_x = fxw
			if fxw > f_max_x: f_max_x = fxw
			if fzw < f_min_z: f_min_z = fzw
			if fzw > f_max_z: f_max_z = fzw
			if fp.bombs[i] == 1 and fbmi < 9:
				mm_float_bomb.multimesh.set_instance_transform(fbmi, _xf(Vector3(fxw, f_base_y + low_y_small * f_scale, fzw), f_sv))
				mm_float_cap.multimesh.set_instance_transform(fbmi, _xf(Vector3(fxw, f_base_y + 0.85 * f_scale, fzw), f_sv))
				mm_float_fuse.multimesh.set_instance_transform(fbmi, _xf(Vector3(fxw, f_base_y, fzw), f_sv))
				var fsp: float = (1.05 + 0.25 * sin(t_sec * 6.0 * TAU + float(i) * 1.7)) if f_allow_bob else 1.0
				mm_float_spark.multimesh.set_instance_transform(
					fbmi,
					_xf(Vector3(fxw + SMALL_SPARK_X * f_scale, f_base_y + SMALL_SPARK_Y * f_scale, fzw + SMALL_SPARK_Z * f_scale), Vector3.ONE * (f_scale * fsp))
				)
				fbmi += 1
			elif fbi < 9:
				mm_float_block.multimesh.set_instance_transform(fbi, _xf(Vector3(fxw, 0.41 * f_scale + f_base_y, fzw), f_sv))
				fbi += 1
		float_visible_state = (fbi + fbmi) > 0
		if not is_low_perf and float_visible_state:
			var fcx: float = (f_min_x + f_max_x) * 0.5
			var fcz: float = (f_min_z + f_max_z) * 0.5
			var f_span_x: float = maxf(1.8, (f_max_x - f_min_x) + 2.2)
			var f_span_z: float = maxf(1.8, (f_max_z - f_min_z) + 2.2)
			float_halo_mesh.position = Vector3(fcx, 0.06, fcz)
			float_halo_mesh.scale = Vector3(f_span_x, 1.0, f_span_z)
			var h_col := Color(0.376, 0.941, 0.690) if (game.valid_pos and rej_rem <= 0.2) else Color(1.0, 0.298, 0.333)
			var h_a: float = (0.45 + 0.35 * rej_rem) if rej_rem > 0.1 else (0.30 + (sin(t_sec * (TAU / 2.2)) * 0.05 if f_allow_bob else 0.0))
			mat_float_halo.albedo_color = Color(h_col.r, h_col.g, h_col.b, h_a)
			float_halo_mesh.visible = true
		else:
			float_halo_mesh.visible = false
	else:
		float_visible_state = false
		float_halo_mesh.visible = false

	mm_float_block.multimesh.visible_instance_count = fbi
	mm_float_bomb.multimesh.visible_instance_count = fbmi
	mm_float_cap.multimesh.visible_instance_count = fbmi
	mm_float_fuse.multimesh.visible_instance_count = fbmi
	mm_float_spark.multimesh.visible_instance_count = fbmi

	# 6. 3D Cursor
	if (game.cursor_active or bool(fx["onboarding"])) and (game.state == BlConst.STATE_IDLE or game.state == BlConst.STATE_DRAGGING):
		cursor_group.visible = true
		var cv: int = game.grid.get_cell(game.cursor_r, game.cursor_c)
		var cy: float = 0.99 if cv == BlConst.CELL_LARGE_BOMB else (0.87 if cv != BlConst.CELL_EMPTY else 0.04)
		var cs: float = 1.0 + 0.04 * sin(t_sec * 6.5)
		cursor_group.position = Vector3(float(game.cursor_c) - 4.5, cy, float(game.cursor_r) - 4.5)
		cursor_group.scale = Vector3(cs, 1.0, cs)
	else:
		cursor_group.visible = false

	# 7. Tray 3D Pieces (dragged slot hidden)
	var tbi: int = 0
	var tbmi: int = 0
	var tray_pulse: bool = not is_low_perf
	for si in range(3):
		var slot: Dictionary = tray_slot_centers[si]
		var is_sel: bool = (game.state == BlConst.STATE_IDLE and si == game.selected_piece_idx) or (game.state == BlConst.STATE_DRAGGING and si == game.drag_idx)
		tray_borders[si].material_override = mat_tray_sel if is_sel else mat_tray_idle
		tray_borders[si].position.y = 0.03 if is_sel else 0.02

		if si >= game.pieces.size():
			continue
		if game.state == BlConst.STATE_DRAGGING and si == game.drag_idx:
			continue
		var piece: BlPieces.Piece = game.pieces[si]
		var bb: Vector2i = piece.bbox()
		var max_span: int = maxi(bb.x, bb.y)
		var base_cell: float = minf(0.62, 2.38 / float(maxi(1, max_span)))
		var p_scale: float = base_cell * (1.12 if is_sel else 1.0)
		var lift_y: float = (0.42 + (sin(t_sec * 4.5) * 0.06 if tray_pulse else 0.0)) if is_sel else 0.08
		var cx0: float = float(bb.x - 1) * 0.5
		var cz0: float = float(bb.y - 1) * 0.5
		var p_sv := Vector3.ONE * p_scale

		for pb in range(piece.blocks.size()):
			var br: int = int(piece.blocks[pb][0])
			var bc: int = int(piece.blocks[pb][1])
			var px: float = float(slot["x"]) + (float(bc) - cx0) * p_scale
			var pz: float = float(slot["z"]) + (float(br) - cz0) * p_scale
			if piece.bombs[pb] == 1 and tbmi < 27:
				mm_tray_bomb.multimesh.set_instance_transform(tbmi, _xf(Vector3(px, lift_y + low_y_small * p_scale, pz), p_sv))
				mm_tray_cap.multimesh.set_instance_transform(tbmi, _xf(Vector3(px, lift_y + 0.85 * p_scale, pz), p_sv))
				mm_tray_fuse.multimesh.set_instance_transform(tbmi, _xf(Vector3(px, lift_y, pz), p_sv))
				var tsp: float = (1.05 + 0.25 * sin(t_sec * 6.0 * TAU + float(si) * 2.1 + float(pb))) if tray_pulse else 1.0
				mm_tray_spark.multimesh.set_instance_transform(
					tbmi,
					_xf(Vector3(px + SMALL_SPARK_X * p_scale, lift_y + SMALL_SPARK_Y * p_scale, pz + SMALL_SPARK_Z * p_scale), Vector3.ONE * (p_scale * tsp))
				)
				tbmi += 1
			elif tbi < 27:
				mm_tray_block.multimesh.set_instance_transform(tbi, _xf(Vector3(px, lift_y + 0.41 * p_scale, pz), p_sv))
				tbi += 1

	mm_tray_block.multimesh.visible_instance_count = tbi
	mm_tray_bomb.multimesh.visible_instance_count = tbmi
	mm_tray_cap.multimesh.visible_instance_count = tbmi
	mm_tray_fuse.multimesh.visible_instance_count = tbmi
	mm_tray_spark.multimesh.visible_instance_count = tbmi
	vis_stats["meshTotal"] = int(vis_stats["blocks"]) + int(vis_stats["bombs"]) + int(vis_stats["singleLargeBombs"]) + int(vis_stats["bigBombs"]) + tbi + tbmi + fbi + fbmi

	# 8. Shockwaves
	for sw in shock_pool:
		if not sw["active"]:
			continue
		var sk: float = (now_ms - float(sw["t0"])) / float(sw["dur"])
		if sk >= 1.0:
			sw["active"] = false
			sw["mesh"].visible = false
		else:
			var ease_v: float = 1.0 - pow(1.0 - sk, 2.0)
			var r_now: float = 0.4 + ease_v * float(sw["max_r"])
			sw["mesh"].scale = Vector3(r_now, 1.0, r_now)
			var smat: StandardMaterial3D = sw["mat"]
			smat.albedo_color.a = maxf(0.0, (1.0 - sk) * 0.52)

	# 9. Flames & Embers
	_sync_flames(now_ms)

	# 10. Debris Particles (HIGH only)
	if not is_low_perf:
		var p_count: int = 0
		for pt in particles:
			if not pt["active"]:
				continue
			pt["life"] = float(pt["life"]) - dt_sec
			if float(pt["life"]) <= 0.0:
				pt["active"] = false
				continue
			pt["x"] = float(pt["x"]) + float(pt["vx"]) * dt_sec
			pt["y"] = float(pt["y"]) + float(pt["vy"]) * dt_sec
			pt["z"] = float(pt["z"]) + float(pt["vz"]) * dt_sec
			pt["vy"] = float(pt["vy"]) - 11.5 * dt_sec
			if float(pt["y"]) < 0.08:
				pt["y"] = 0.08
				pt["vy"] = float(pt["vy"]) * -0.35
				pt["vx"] = float(pt["vx"]) * 0.7
				pt["vz"] = float(pt["vz"]) * 0.7
			pt["rx"] = float(pt["rx"]) + 5.0 * dt_sec
			pt["ry"] = float(pt["ry"]) + 4.0 * dt_sec
			var ps: float = maxf(0.05, float(pt["life"]) / maxf(0.001, float(pt["max_life"])))
			mm_particles.multimesh.set_instance_transform(
				p_count,
				_xf(Vector3(float(pt["x"]), float(pt["y"]), float(pt["z"])), Vector3.ONE * ps, Vector3(float(pt["rx"]), float(pt["ry"]), 0.0))
			)
			mm_particles.multimesh.set_instance_color(p_count, pt["color"])
			p_count += 1
		active_particle_count = p_count
		mm_particles.multimesh.visible_instance_count = p_count
	else:
		active_particle_count = 0
		mm_particles.multimesh.visible_instance_count = 0
