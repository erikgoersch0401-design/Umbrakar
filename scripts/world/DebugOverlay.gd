class_name DebugOverlay
extends PanelContainer

## Read-only Weltkarte & Diagnose-Overlay (F3) im blauen Umbrakar-Stil (v0.55.0).
## Zeichnet eine echte, hoehenschattierte 2D-Topografie- & Biom-Karte aller 16 Biome
## inkl. Kuestenlinie, Doerfern, Hollow-Eingang, Gigant-Berg und Live-Blickrichtungspfeil.
## Ausdruecklich KEIN Welteditor.

const MAP_CHUNKS := 16
const CELL_PX := 11.0
const MAP_TEX_RES := 96
const MAP_WORLD_SPAN_M := 384.0 # 192 m Radius rund um den Spieler (4.0 m pro Texturpixel)

var _generator: TerrainGenerator = null
var _center_chunk := Vector2i(0, 0)
var _last_tex_pos := Vector2(999999.0, 999999.0)
var _last_tex_water_y: float = -999.0
var _player_pos := Vector3.ZERO
var _player_yaw: float = 0.0
var _water_level: float = float(TerrainGenerator.SEA_LEVEL)
var _nearest_gigant: Dictionary = {}
var _village_positions: Array[Vector3] = []
var _stream_mode_label: String = "Oberfläche"
var _map_canvas: Control = null
var _map_tex: ImageTexture = null

@onready var stats_label: Label = %DebugStatsLabel


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas = get_node_or_null("%MapCanvas") as Control
	if _map_canvas != null:
		_map_canvas.draw.connect(_draw_biome_map)


func toggle_overlay() -> void:
	visible = not visible
	if visible:
		if _generator != null and _map_tex == null:
			_rebuild_map_texture()
		if _map_canvas != null:
			_map_canvas.queue_redraw()


static func compass_dir_label(dx: float, dz: float) -> String:
	var ang := atan2(dx, -dz) # 0 = Nord (-Z), PI/2 = Ost (+X)
	var deg := fposmod(rad_to_deg(ang), 360.0)
	var dirs := ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
	var idx := int(round(deg / 45.0)) % 8
	return dirs[idx]


static func get_biome_map_color(biome: int, sy: float, water_y: float = float(TerrainGenerator.SEA_LEVEL)) -> Color:
	if sy < water_y - 0.15:
		var depth_t := clampf((water_y - sy) / 14.0, 0.0, 1.0)
		var shallow := Color(0.22, 0.62, 0.78)
		var deep := Color(0.06, 0.25, 0.46)
		var c_w := shallow.lerp(deep, depth_t)
		if water_y - sy < 0.75:
			c_w = c_w.lerp(Color(0.76, 0.90, 0.96), 0.36)
		return c_w
	match biome:
		TerrainGenerator.BIOME_OCEAN:
			return Color(0.09, 0.34, 0.56)
		TerrainGenerator.BIOME_SHORE:
			return Color(0.84, 0.75, 0.54)
		TerrainGenerator.BIOME_CRYSTAL_SHORE:
			return Color(0.91, 0.87, 0.76)
		TerrainGenerator.BIOME_SAND_MOUNTAIN:
			return Color(0.88, 0.75, 0.46)
		TerrainGenerator.BIOME_STEPPE:
			return Color(0.67, 0.60, 0.34)
		TerrainGenerator.BIOME_PLAINS:
			return Color(0.38, 0.60, 0.26)
		TerrainGenerator.BIOME_ALPINE_MEADOW:
			return Color(0.47, 0.66, 0.33)
		TerrainGenerator.BIOME_BEECH_FOREST:
			return Color(0.31, 0.53, 0.24)
		TerrainGenerator.BIOME_FOREST:
			return Color(0.18, 0.39, 0.21)
		TerrainGenerator.BIOME_DWARF_FOREST:
			return Color(0.22, 0.43, 0.27)
		TerrainGenerator.BIOME_FROST_TUNDRA:
			return Color(0.84, 0.91, 0.97)
		TerrainGenerator.BIOME_MOUNTAIN:
			return Color(0.86, 0.91, 0.96) if sy >= 112.0 else Color(0.45, 0.50, 0.56)
		TerrainGenerator.BIOME_GIGANT:
			return Color(0.93, 0.97, 1.0) if sy >= 145.0 else Color(0.54, 0.62, 0.70)
		TerrainGenerator.BIOME_GLIMMER:
			return Color(0.18, 0.78, 0.74)
		TerrainGenerator.BIOME_FUTURO:
			return Color(0.26, 0.44, 0.78)
		TerrainGenerator.BIOME_ASH_FOREST:
			return Color(0.25, 0.23, 0.26)
		TerrainGenerator.BIOME_ASH_BORDER:
			return Color(0.37, 0.34, 0.31)
		_:
			return Color(0.36, 0.56, 0.28)


func get_map_texture() -> ImageTexture:
	return _map_tex


func update_state(
	generator: TerrainGenerator,
	player_chunk: Vector2i,
	water_level: float,
	tide_label: String,
	loaded_chunks: int,
	pending_chunks: int,
	preset: String,
	radius: int,
	player_pos: Vector3 = Vector3.ZERO,
	tide_speed: float = 1.0,
	weather_name: String = "Klar",
	player_yaw: float = 0.0,
	village_positions: Array[Vector3] = [],
	stream_mode_label: String = "Oberfläche",
	perf_info: Dictionary = {}
) -> void:
	if generator == null:
		return
	var gen_changed := (_generator != generator)
	var chunk_changed := (_center_chunk != player_chunk)
	_generator = generator
	_center_chunk = player_chunk
	_player_pos = player_pos
	_player_yaw = player_yaw
	_water_level = water_level
	_village_positions = village_positions
	_stream_mode_label = stream_mode_label
	if gen_changed or chunk_changed:
		_nearest_gigant = generator.gigant_mountain.find_nearest(player_chunk, 2)

	var p2 := Vector2(player_pos.x, player_pos.z)
	var moved_far := p2.distance_to(_last_tex_pos) >= 8.0 or absf(water_level - _last_tex_water_y) >= 0.35
	if visible and (gen_changed or _map_tex == null or moved_far):
		_rebuild_map_texture()
	if visible and _map_canvas != null:
		_map_canvas.queue_redraw()

	var gigant_line := "keiner im Suchradius"
	var peak_line := "-"
	if not _nearest_gigant.is_empty():
		var gc: Vector2i = _nearest_gigant["chunk"]
		var m_wx := float(_nearest_gigant.get("center_wx", float(gc.x * 16 + 8)))
		var m_wz := float(_nearest_gigant.get("center_wz", float(gc.y * 16 + 8)))
		var gdx := m_wx - player_pos.x
		var gdz := m_wz - player_pos.z
		var dist_m := int(round(sqrt(gdx * gdx + gdz * gdz)))
		var gdir := compass_dir_label(gdx, gdz)
		var peak_y := int(_nearest_gigant.get("peak_y", 0))
		gigant_line = "%s · ~%d m (Chunk %d,%d)" % [gdir, dist_m, gc.x, gc.y]
		peak_line = "Y %d" % peak_y

	var h_pos := generator.get_hollow_entrance_pos()
	var hdx := h_pos.x - player_pos.x
	var hdz := h_pos.z - player_pos.z
	var hdist := int(round(sqrt(hdx * hdx + hdz * hdz)))
	var hdir := compass_dir_label(hdx, hdz)
	var fps := int(round(Performance.get_monitor(Performance.TIME_FPS)))
	var dc := int(round(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))

	var p_info := generator.get_column_info(int(floor(player_pos.x)), int(floor(player_pos.z)))
	var b_name := TerrainGenerator.get_biome_name(int(p_info["biome"]))

	var perf_line := ""
	if not perf_info.is_empty():
		var low1 := int(round(float(perf_info.get("fps_1pct_low", float(fps)))))
		var commit_ms := float(perf_info.get("commit_avg_ms", 0.0))
		var batches := int(perf_info.get("region_batches", 0))
		var horiz := str(perf_info.get("horizon_status", "A"))
		perf_line = "\n1%%-Low: %d · Commit: %.2f ms · Batches: %d · Horizont: %s" % [low1, commit_ms, batches, horiz]

	stats_label.text = (
		"Biom: %s · Lade-Ebene: %s\n" % [b_name, _stream_mode_label]
		+ "Gigant-Berg: %s  (%s)\n" % [gigant_line, peak_line]
		+ "Hollow-Eingang: %s · ~%d m\n" % [hdir, hdist]
		+ "Pegel: Y %.1f (%s, %.0fx) · Wetter: %s (F10)\n" % [water_level, tide_label, tide_speed, weather_name]
		+ "FPS: %d · Draws: %d · Chunks: %d (%d) · %s (R%d)" % [fps, dc, loaded_chunks, pending_chunks, preset, radius]
		+ perf_line
	)


func _rebuild_map_texture() -> void:
	if _generator == null:
		return
	var res := MAP_TEX_RES
	var step_m := MAP_WORLD_SPAN_M / float(res)
	var half_m := MAP_WORLD_SPAN_M * 0.5
	var origin_x := _player_pos.x - half_m
	var origin_z := _player_pos.z - half_m

	var heights := PackedFloat32Array()
	heights.resize(res * res)
	var biomes := PackedInt32Array()
	biomes.resize(res * res)
	for py in res:
		var wz := origin_z + (float(py) + 0.5) * step_m
		var wze := int(floor(wz))
		var row := py * res
		for px in res:
			var wx := origin_x + (float(px) + 0.5) * step_m
			var info := _generator.get_column_info(int(floor(wx)), wze)
			heights[row + px] = float(info.get("surface_y_f", float(info["surface_y"])))
			biomes[row + px] = int(info["biome"])

	var img := Image.create(res, res, false, Image.FORMAT_RGB8)
	var sun_dir := Vector3(-0.62, 0.72, -0.44).normalized()
	for py in res:
		var row := py * res
		var py_u := maxi(0, py - 1) * res
		var py_d := mini(res - 1, py + 1) * res
		for px in res:
			var h := heights[row + px]
			var b := biomes[row + px]
			var base_col := get_biome_map_color(b, h, _water_level)
			if h >= _water_level - 0.15:
				var h_l := heights[row + maxi(0, px - 1)]
				var h_r := heights[row + mini(res - 1, px + 1)]
				var h_u := heights[py_u + px]
				var h_d := heights[py_d + px]
				var nrm := Vector3((h_l - h_r) / (step_m * 1.4), 1.0, (h_u - h_d) / (step_m * 1.4)).normalized()
				var ndl := clampf(nrm.dot(sun_dir), 0.35, 1.0)
				var shade := lerpf(0.68, 1.18, (ndl - 0.35) / 0.65)
				# Leichte Hoehen-Aufhellung fuer plastische Berge & Duenen
				var elev_t := clampf((h - _water_level) / 70.0, 0.0, 1.0)
				var col := Color(
					clampf(base_col.r * shade + elev_t * 0.06, 0.0, 1.0),
					clampf(base_col.g * shade + elev_t * 0.06, 0.0, 1.0),
					clampf(base_col.b * shade + elev_t * 0.07, 0.0, 1.0)
				)
				# Feine Kuestenkante direkt am Wasser
				if h < _water_level + 1.0:
					col = col.lerp(Color(0.92, 0.87, 0.72), 0.22)
				img.set_pixel(px, py, col)
			else:
				img.set_pixel(px, py, base_col)

	if _map_tex == null:
		_map_tex = ImageTexture.create_from_image(img)
	else:
		_map_tex.update(img)
	_last_tex_pos = Vector2(_player_pos.x, _player_pos.z)
	_last_tex_water_y = _water_level


func _world_to_map_uv(world_xz: Vector2, map_size: Vector2) -> Vector2:
	var half_m := MAP_WORLD_SPAN_M * 0.5
	var rx := (world_xz.x - _last_tex_pos.x + half_m) / MAP_WORLD_SPAN_M
	var rz := (world_xz.y - _last_tex_pos.y + half_m) / MAP_WORLD_SPAN_M
	return Vector2(rx * map_size.x, rz * map_size.y)


func _draw_biome_map() -> void:
	if _generator == null or _map_canvas == null:
		return
	var sz := _map_canvas.size
	if sz.x < 4.0 or sz.y < 4.0:
		sz = _map_canvas.custom_minimum_size
	if _map_tex == null:
		_rebuild_map_texture()
	if _map_tex != null:
		_map_canvas.draw_texture_rect(_map_tex, Rect2(Vector2.ZERO, sz), false)

	# Dezentes Umbrakar-Blau-Koordinatenraster & Rahmen
	var grid_col := Color(0.90, 0.96, 1.0, 0.12)
	for gi in range(1, 4):
		var gx := sz.x * float(gi) * 0.25
		var gy := sz.y * float(gi) * 0.25
		_map_canvas.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), grid_col, 1.0)
		_map_canvas.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), grid_col, 1.0)
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color("#2E86DE"), false, 2.0)

	# Doerfer (goldene Rauten)
	for vp in _village_positions:
		var mp := _world_to_map_uv(Vector2(vp.x, vp.z), sz)
		if mp.x >= 5.0 and mp.x <= sz.x - 5.0 and mp.y >= 5.0 and mp.y <= sz.y - 5.0:
			var pts := PackedVector2Array([
				mp + Vector2(0.0, -4.5), mp + Vector2(4.5, 0.0),
				mp + Vector2(0.0, 4.5), mp + Vector2(-4.5, 0.0)
			])
			_map_canvas.draw_colored_polygon(pts, Color("#F5C156"))
			_map_canvas.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color("#0B2545"), 1.2)

	# Hollow-Eingang (leuchtender Cyan-Kreis)
	var h_pos := _generator.get_hollow_entrance_pos()
	var h_mp := _world_to_map_uv(Vector2(h_pos.x, h_pos.z), sz)
	if h_mp.x >= 5.0 and h_mp.x <= sz.x - 5.0 and h_mp.y >= 5.0 and h_mp.y <= sz.y - 5.0:
		_map_canvas.draw_circle(h_mp, 4.5, Color("#33C9FF"))
		_map_canvas.draw_arc(h_mp, 4.5, 0.0, TAU, 14, Color("#0B2545"), 1.4)

	# Gigant-Berg-Marker (Ice-Blue Gipfel-Dreieck)
	if not _nearest_gigant.is_empty():
		var gc: Vector2i = _nearest_gigant["chunk"]
		var m_wx := float(_nearest_gigant.get("center_wx", float(gc.x * 16 + 8)))
		var m_wz := float(_nearest_gigant.get("center_wz", float(gc.y * 16 + 8)))
		var g_mp := _world_to_map_uv(Vector2(m_wx, m_wz), sz)
		if g_mp.x >= 6.0 and g_mp.x <= sz.x - 6.0 and g_mp.y >= 6.0 and g_mp.y <= sz.y - 6.0:
			var g_pts := PackedVector2Array([
				g_mp + Vector2(0.0, -6.0), g_mp + Vector2(5.5, 4.5), g_mp + Vector2(-5.5, 4.5)
			])
			_map_canvas.draw_colored_polygon(g_pts, Color("#E6F4FF"))
			_map_canvas.draw_polyline(PackedVector2Array([g_pts[0], g_pts[1], g_pts[2], g_pts[0]]), Color("#1D63B8"), 1.5)

	# Spieler-Position & Blickrichtungs-Pfeil (dreht live mit Spieler-Yaw)
	var pc_pos := _world_to_map_uv(Vector2(_player_pos.x, _player_pos.z), sz)
	pc_pos.x = clampf(pc_pos.x, 8.0, sz.x - 8.0)
	pc_pos.y = clampf(pc_pos.y, 8.0, sz.y - 8.0)
	var fwd := Vector2(-sin(_player_yaw), -cos(_player_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var arrow_pts := PackedVector2Array([
		pc_pos + fwd * 8.0,
		pc_pos - fwd * 5.0 + right * 5.0,
		pc_pos - fwd * 2.5,
		pc_pos - fwd * 5.0 - right * 5.0,
	])
	_map_canvas.draw_colored_polygon(arrow_pts, Color("#FFFFFF"))
	_map_canvas.draw_polyline(PackedVector2Array([arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3], arrow_pts[0]]), Color("#0B2545"), 1.5)

	# Nord-Badge oben in der Mitte
	var font := ThemeDB.fallback_font
	if font != null:
		var n_rect := Rect2(sz.x * 0.5 - 9.0, 3.0, 18.0, 14.0)
		_map_canvas.draw_rect(n_rect, Color(0.043, 0.145, 0.271, 0.86), true)
		_map_canvas.draw_rect(n_rect, Color("#2E86DE"), false, 1.0)
		_map_canvas.draw_string(font, Vector2(sz.x * 0.5 - 4.0, 14.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#E6F4FF"))
