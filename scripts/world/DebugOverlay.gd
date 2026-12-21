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


func update_state(
	generator: TerrainGenerator,
	player_chunk: Vector2i,
	water_level: float,
	tide_label: String,
	loaded_chunks: int,
	pending_chunks: int,
	preset: String,
	radius: int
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
		var dist_m := int(_nearest_gigant.get("distance_m", 0))
		var peak_y := int(_nearest_gigant.get("peak_y", 0))
		gigant_line = "Chunk %d, %d (~%d m)" % [gc.x, gc.y, dist_m]
		peak_line = "Y %d" % peak_y

	stats_label.text = (
		"Gigant-Berg: %s\n" % gigant_line
		+ "Gipfelhöhe: %s  ·  Pegel: Y %.1f (%s)\n" % [peak_line, water_level, tide_label]
		+ "Chunks: %d (Queue %d)  ·  %s (%d)" % [loaded_chunks, pending_chunks, preset, radius]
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
			elif biome == TerrainGenerator.BIOME_SHORE:
				col = Color("#C4AF7C")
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
