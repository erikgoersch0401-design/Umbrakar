class_name BiomLaborBrush
extends RefCounted

## Reine Pinsel-, Rueckgaengig/Wiederholen- und Sicherungsstand-Logik fuer das Biom-Labor.
## Alle Handkorrekturen landen ausschliesslich auf der nicht-destruktiven Korrektur-Ebene
## von TerrainLayerData (override_*). Die prozedurale Grundlage bleibt unberuehrt.

const MODE_NONE := "none"
# Formen-Pinsel
const MODE_RAISE := "raise"
const MODE_LOWER := "lower"
const MODE_SMOOTH := "smooth"
const MODE_FLATTEN := "flatten"
const MODE_SLOPE := "slope"
const MODE_ROCK_STEP := "rock_step"
# Schicht-Pinsel
const MODE_EARTH_ADD := "earth_add"
const MODE_EARTH_REMOVE := "earth_remove"
const MODE_MEADOW_ADD := "meadow_add"
const MODE_MEADOW_REMOVE := "meadow_remove"
const MODE_ROCK_EXPOSE := "rock_expose"
# Bewuchs-Pinsel
const MODE_FOLIAGE_GRASS := "foliage_grass"
const MODE_FOLIAGE_BUSH := "foliage_bush"
const MODE_FOLIAGE_TREE := "foliage_tree"
const MODE_FOLIAGE_ERASE := "foliage_erase"
# Wasser-Werkzeug
const MODE_WATER_SHORE := "water_shore"
const MODE_RIVER_POINT := "river_point"

const MAX_UNDO := 32

var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var snapshots: Dictionary = {} # name -> Dictionary (export_overrides())


func push_undo_state(data: TerrainLayerData) -> void:
	undo_stack.append(data.export_overrides())
	if undo_stack.size() > MAX_UNDO:
		undo_stack.pop_front()
	redo_stack.clear()


func undo(data: TerrainLayerData) -> bool:
	if undo_stack.is_empty():
		return false
	redo_stack.append(data.export_overrides())
	var prev: Dictionary = undo_stack.pop_back()
	data.import_overrides(prev)
	return true


func redo(data: TerrainLayerData) -> bool:
	if redo_stack.is_empty():
		return false
	undo_stack.append(data.export_overrides())
	var nxt: Dictionary = redo_stack.pop_back()
	data.import_overrides(nxt)
	return true


func save_snapshot(snap_name: String, data: TerrainLayerData) -> void:
	if snap_name.strip_edges().is_empty():
		return
	snapshots[snap_name.strip_edges()] = data.export_overrides()


func restore_snapshot(snap_name: String, data: TerrainLayerData) -> bool:
	if not snapshots.has(snap_name):
		return false
	push_undo_state(data)
	data.import_overrides(snapshots[snap_name])
	return true


func list_snapshots() -> Array[String]:
	var out: Array[String] = []
	for k in snapshots.keys():
		out.append(str(k))
	out.sort()
	return out


func apply_brush(
	data: TerrainLayerData,
	mode: String,
	world_pos: Vector3,
	radius_m: float,
	strength: float,
	record_undo: bool = true
) -> int:
	if mode == MODE_NONE or data == null:
		return 0
	if record_undo:
		push_undo_state(data)

	if mode == MODE_RIVER_POINT:
		data.river_points.append(Vector2(world_pos.x, world_pos.z))
		data.recompute()
		return 1

	var r := maxf(1.0, radius_m)
	var center_xz := Vector2(world_pos.x, world_pos.z)
	var min_ix := clampi(int(floor((world_pos.x - r - data.origin_xz.x) / data.cell_size)), 0, data.width - 1)
	var max_ix := clampi(int(ceil((world_pos.x + r - data.origin_xz.x) / data.cell_size)), 0, data.width - 1)
	var min_iz := clampi(int(floor((world_pos.z - r - data.origin_xz.y) / data.cell_size)), 0, data.depth - 1)
	var max_iz := clampi(int(ceil((world_pos.z + r - data.origin_xz.y) / data.cell_size)), 0, data.depth - 1)

	var target_h := data.sample_height_world(world_pos.x, world_pos.z)
	var affected := 0

	for iz in range(min_iz, max_iz + 1):
		for ix in range(min_ix, max_ix + 1):
			var wp := data.grid_to_world_xz(ix, iz)
			var dist := wp.distance_to(center_xz)
			if dist > r:
				continue
			var t := 1.0 - dist / r
			var falloff := t * t * (3.0 - 2.0 * t) # weiche Kante (smoothstep)
			var amt := falloff * strength
			var i := iz * data.width + ix

			match mode:
				MODE_RAISE:
					data.override_rock_delta[i] += amt * 0.55
				MODE_LOWER:
					data.override_rock_delta[i] -= amt * 0.55
				MODE_SMOOTH:
					var avg := (
						data.total_height[data.idx(ix - 1, iz)] +
						data.total_height[data.idx(ix + 1, iz)] +
						data.total_height[data.idx(ix, iz - 1)] +
						data.total_height[data.idx(ix, iz + 1)]
					) * 0.25
					data.override_rock_delta[i] += (avg - data.total_height[i]) * clampf(amt * 0.65, 0.0, 1.0)
				MODE_FLATTEN:
					data.override_rock_delta[i] += (target_h - data.total_height[i]) * clampf(amt * 0.55, 0.0, 1.0)
				MODE_SLOPE:
					var slope_target := lerpf(data.total_height[i], world_pos.y + (wp.y - world_pos.z) * 0.22, clampf(amt * 0.35, 0.0, 1.0))
					data.override_rock_delta[i] += slope_target - data.total_height[i]
				MODE_ROCK_STEP:
					var cur_h := data.total_height[i]
					var stepped := roundf(cur_h / maxf(0.4, data.micro_rock_step_m)) * data.micro_rock_step_m
					data.override_rock_delta[i] += (stepped - cur_h) * clampf(amt * 0.65, 0.0, 1.0)
				MODE_EARTH_ADD:
					data.override_earth_delta[i] = clampf(data.override_earth_delta[i] + amt * 0.25, -0.5, 4.0)
				MODE_EARTH_REMOVE:
					# Verhindert negative Gesamtdicke (Stapelregel: legt Felsen darunter frei)
					var next_e := maxf(-data.base_earth_thickness[i], data.override_earth_delta[i] - amt * 0.25)
					data.override_earth_delta[i] = next_e
				MODE_MEADOW_ADD:
					data.override_meadow_delta[i] = clampf(data.override_meadow_delta[i] + amt * 0.14, -0.3, 1.2)
				MODE_MEADOW_REMOVE:
					var next_m := maxf(-data.base_meadow_thickness[i], data.override_meadow_delta[i] - amt * 0.14)
					data.override_meadow_delta[i] = next_m
				MODE_ROCK_EXPOSE:
					data.override_meadow_delta[i] = maxf(-data.base_meadow_thickness[i], data.override_meadow_delta[i] - amt * 0.22)
					data.override_earth_delta[i] = maxf(-data.base_earth_thickness[i], data.override_earth_delta[i] - amt * 0.32)
				MODE_FOLIAGE_GRASS:
					data.override_grass_density[i] = clampf(data.override_grass_density[i] + amt * 0.45, -1.0, 1.0)
				MODE_FOLIAGE_BUSH:
					data.override_bush_density[i] = clampf(data.override_bush_density[i] + amt * 0.45, -1.0, 1.0)
				MODE_FOLIAGE_TREE:
					data.override_tree_density[i] = clampf(data.override_tree_density[i] + amt * 0.45, -1.0, 1.0)
				MODE_FOLIAGE_ERASE:
					data.override_grass_density[i] = clampf(data.override_grass_density[i] - amt * 0.55, -1.0, 1.0)
					data.override_bush_density[i] = clampf(data.override_bush_density[i] - amt * 0.55, -1.0, 1.0)
					data.override_tree_density[i] = clampf(data.override_tree_density[i] - amt * 0.55, -1.0, 1.0)
				MODE_WATER_SHORE:
					var shore_t := data.water_level - 0.15
					data.override_rock_delta[i] += (shore_t - data.total_height[i]) * clampf(amt * 0.35, 0.0, 1.0)
					data.override_meadow_delta[i] = maxf(-data.base_meadow_thickness[i], data.override_meadow_delta[i] - amt * 0.12)
			affected += 1

	data.recompute()
	return affected
