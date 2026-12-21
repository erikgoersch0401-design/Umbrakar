class_name DebugOverlay
extends PanelContainer

## Read-only Debug-Overlay (F3) im blauen Umbrakar-Stil (Phase 3).
## Zeigt 2D-Biom-/Chunk-Karte, Gigant-Berg-Sonder-Chunk, Pegel und Chunk-Zaehler.
## Ausdruecklich KEIN Welteditor.

const MAP_CHUNKS := 16
const CELL_PX := 11.0

var _generator: TerrainGenerator = null
var _center_chunk := Vector2i(0, 0)
var _nearest_gigant: Dictionary = {}
var _map_canvas: Control = null

@onready var stats_label: Label = %DebugStatsLabel


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas = get_node_or_null("%MapCanvas") as Control
	if _map_canvas != null:
		_map_canvas.draw.connect(_draw_biome_map)


func toggle_overlay() -> void:
	visible = not visible
	if visible and _map_canvas != null:
		_map_canvas.queue_redraw()


static func compass_dir_label(dx: float, dz: float) -> String:
	var ang := atan2(dx, -dz) # 0 = Nord (-Z), PI/2 = Ost (+X)
	var deg := fposmod(rad_to_deg(ang), 360.0)
	var dirs := ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
	var idx := int(round(deg / 45.0)) % 8
	return dirs[idx]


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
	weather_name: String = "Klar"
) -> void:
	if generator == null:
		return
	var need_redraw := (_generator != generator or _center_chunk != player_chunk)
	_generator = generator
	_center_chunk = player_chunk
	if need_redraw:
		_nearest_gigant = generator.gigant_mountain.find_nearest(player_chunk, 2)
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

	stats_label.text = (
		"Biom: %s (40 Gesteinsarten)\n" % b_name
		+ "Gigant-Berg: %s  (%s)\n" % [gigant_line, peak_line]
		+ "Hollow-Eingang: %s · ~%d m\n" % [hdir, hdist]
		+ "Pegel: Y %.1f (%s, %.0fx) · Wetter: %s (F10)\n" % [water_level, tide_label, tide_speed, weather_name]
		+ "FPS: %d · Draws: %d · Chunks: %d (%d) · %s" % [fps, dc, loaded_chunks, pending_chunks, preset]
	)


func _draw_biome_map() -> void:
	if _generator == null or _map_canvas == null:
		return
	var half := MAP_CHUNKS / 2
	var nearest_gc := Vector2i(999999, 999999)
	if not _nearest_gigant.is_empty():
		nearest_gc = _nearest_gigant["chunk"]

	for gz in MAP_CHUNKS:
		for gx in MAP_CHUNKS:
			var cx := _center_chunk.x - half + gx
			var cz := _center_chunk.y - half + gz
			var wx := cx * 16 + 8
			var wz := cz * 16 + 8
			var info := _generator.get_column_info(wx, wz)
			var sy := int(info["surface_y"])
			var biome := int(info["biome"])
			var col := Color("#3D7234")
			if biome == TerrainGenerator.BIOME_GIGANT:
				col = Color("#DCE9F5") if sy >= 170 else Color("#7A8C9E")
			elif sy < TerrainGenerator.SEA_LEVEL:
				col = Color("#2476A8")
			elif biome == TerrainGenerator.BIOME_CRYSTAL_SHORE:
				col = Color("#F4EBD0")
			elif biome == TerrainGenerator.BIOME_SHORE:
				col = Color("#C4AF7C")
			elif biome == TerrainGenerator.BIOME_GLIMMER:
				col = Color("#2ED3C6")
			elif biome == TerrainGenerator.BIOME_FUTURO:
				col = Color("#4C6EF5")
			elif biome == TerrainGenerator.BIOME_ASH_FOREST:
				col = Color("#3C3A3D")
			elif biome == TerrainGenerator.BIOME_BEECH_FOREST:
				col = Color("#4F8A38")
			elif biome == TerrainGenerator.BIOME_FOREST:
				col = Color("#24572C")
			elif biome == TerrainGenerator.BIOME_MOUNTAIN:
				col = Color("#5E6B78")

			var rect := Rect2(float(gx) * CELL_PX, float(gz) * CELL_PX, CELL_PX, CELL_PX)
			_map_canvas.draw_rect(rect, col, true)
			_map_canvas.draw_rect(rect, Color(0.04, 0.14, 0.27, 0.26), false, 0.6)

			if Vector2i(cx, cz) == nearest_gc:
				_map_canvas.draw_rect(rect.grow(1.5), Color("#63C5EA"), false, 2.0)

	# Spieler-Position im Zentrum markieren
	var pc_pos := Vector2((float(half) + 0.5) * CELL_PX, (float(half) + 0.5) * CELL_PX)
	_map_canvas.draw_circle(pc_pos, 4.5, Color("#FFFFFF"))
	_map_canvas.draw_arc(pc_pos, 4.5, 0.0, TAU, 16, Color("#0B2545"), 1.6)
