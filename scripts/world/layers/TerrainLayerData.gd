class_name TerrainLayerData
extends RefCounted

## Datenmodell fuer das 3-Schichten-Terrain-Fundament (Erde, Wiese, Felsen).
## Verbindliche Begriffe (Plan 22.12.2026, 18:20 Uhr):
##   - "Ebenen"    = Unterwelt-Bereiche (Oberboden, Erdschicht, Fels, Tiefenfels, Kristalltiefe, Hollow)
##   - "Schichten" = kleine Oberflaechen-Hoehenunterschiede (Felsen unten, Erde darueber, Wiese oben)

const LAYER_ROCK := "felsen"
const LAYER_EARTH := "erde"
const LAYER_MEADOW := "wiese"

const TRAVERSAL_WALK := "laufen"
const TRAVERSAL_SLIDE := "rutschen"
const TRAVERSAL_CLIMB := "klettern"

const DEFAULT_WATER_LEVEL := 64.0

var width: int = 0
var depth: int = 0
var cell_size: float = 1.0
var origin_xz: Vector2 = Vector2.ZERO
var water_level: float = DEFAULT_WATER_LEVEL

# Prozedurale Grundlage (wird nie durch Handkorrekturen ueberschrieben)
var base_rock_height: PackedFloat32Array = PackedFloat32Array()
var base_earth_thickness: PackedFloat32Array = PackedFloat32Array()
var base_meadow_thickness: PackedFloat32Array = PackedFloat32Array()
var base_moisture: PackedFloat32Array = PackedFloat32Array()

# Nicht-destruktive Korrektur-Ebene (Editor-Pinsel)
var override_enabled: bool = true
var override_rock_delta: PackedFloat32Array = PackedFloat32Array()
var override_earth_delta: PackedFloat32Array = PackedFloat32Array()
var override_meadow_delta: PackedFloat32Array = PackedFloat32Array()
var override_grass_density: PackedFloat32Array = PackedFloat32Array()
var override_bush_density: PackedFloat32Array = PackedFloat32Array()
var override_tree_density: PackedFloat32Array = PackedFloat32Array()

# Optionaler Flusslauf (als Liste von Welt-XZ-Punkten)
var river_points: Array[Vector2] = []
var river_depth: float = 1.8
var river_width: float = 5.5

# Abgeleitete Endwerte (werden bei recompute() synchronisiert)
var total_height: PackedFloat32Array = PackedFloat32Array()
var slope_deg: PackedFloat32Array = PackedFloat32Array()
var w_rock: PackedFloat32Array = PackedFloat32Array()
var w_earth: PackedFloat32Array = PackedFloat32Array()
var w_meadow: PackedFloat32Array = PackedFloat32Array()
var gap_flag: PackedByteArray = PackedByteArray() # 1 = Stapelfehler / Hohlraum

# Optionale 1-Zellen-Randhoehen (damit Chunk-Raender dieselbe Hangneigung & Gewichte liefern)
var border_h_left: PackedFloat32Array = PackedFloat32Array()
var border_h_right: PackedFloat32Array = PackedFloat32Array()
var border_h_down: PackedFloat32Array = PackedFloat32Array()
var border_h_up: PackedFloat32Array = PackedFloat32Array()

# Schwellenwerte (Startwerte, im Biom-Profil / Editor einstellbar)
var rock_slope_start_deg: float = 24.0
var rock_slope_full_deg: float = 42.0
var earth_slope_full_deg: float = 30.0
var meadow_min_moisture: float = 0.22
var meadow_max_height: float = 112.0
var walk_max_slope_deg: float = 30.0
var slide_max_slope_deg: float = 46.0
var micro_meadow_amp_m: float = 0.08  # wenige cm bis Handbreit
var micro_earth_amp_m: float = 0.35   # Stufe bis kleine Hanghoehe
var micro_rock_step_m: float = 0.90   # Felsstufen / Vorspruenge


func allocate(p_width: int, p_depth: int, p_cell_size: float = 1.0, p_origin_xz: Vector2 = Vector2.ZERO) -> void:
	width = maxi(2, p_width)
	depth = maxi(2, p_depth)
	cell_size = maxf(0.25, p_cell_size)
	origin_xz = p_origin_xz
	var n := width * depth
	base_rock_height.resize(n); base_rock_height.fill(66.0)
	base_earth_thickness.resize(n); base_earth_thickness.fill(0.45)
	base_meadow_thickness.resize(n); base_meadow_thickness.fill(0.12)
	base_moisture.resize(n); base_moisture.fill(0.55)
	override_rock_delta.resize(n); override_rock_delta.fill(0.0)
	override_earth_delta.resize(n); override_earth_delta.fill(0.0)
	override_meadow_delta.resize(n); override_meadow_delta.fill(0.0)
	override_grass_density.resize(n); override_grass_density.fill(0.0)
	override_bush_density.resize(n); override_bush_density.fill(0.0)
	override_tree_density.resize(n); override_tree_density.fill(0.0)
	total_height.resize(n); total_height.fill(66.57)
	slope_deg.resize(n); slope_deg.fill(0.0)
	w_rock.resize(n); w_rock.fill(0.0)
	w_earth.resize(n); w_earth.fill(0.0)
	w_meadow.resize(n); w_meadow.fill(1.0)
	gap_flag.resize(n); gap_flag.fill(0)


func idx(ix: int, iz: int) -> int:
	return clampi(iz, 0, depth - 1) * width + clampi(ix, 0, width - 1)


func grid_to_world_xz(ix: int, iz: int) -> Vector2:
	return origin_xz + Vector2(float(ix) * cell_size, float(iz) * cell_size)


func get_effective_layers(i: int) -> Dictionary:
	var r_h := base_rock_height[i]
	var e_t := base_earth_thickness[i]
	var m_t := base_meadow_thickness[i]
	if override_enabled:
		r_h += override_rock_delta[i]
		e_t += override_earth_delta[i]
		m_t += override_meadow_delta[i]
	# Stapelregel: keine negative Schichtdicke (keine Schicht sinkt unter die darunterliegende)
	var raw_gap := (e_t < -0.001) or (m_t < -0.001)
	e_t = maxf(0.0, e_t)
	m_t = maxf(0.0, m_t)
	return {
		"rock_h": r_h,
		"earth_t": e_t,
		"meadow_t": m_t,
		"total_h": r_h + e_t + m_t,
		"raw_gap": raw_gap,
	}


func recompute() -> void:
	var n := width * depth
	if n <= 0:
		return
	# 1. Gesamthoehe aus Felsen + Erde + Wiese (+ optionaler Flusslauf)
	for iz in depth:
		for ix in width:
			var i := iz * width + ix
			var l := get_effective_layers(i)
			var h: float = float(l["total_h"])
			if river_points.size() >= 2:
				var wp := grid_to_world_xz(ix, iz)
				var d := _dist_to_polyline(wp, river_points)
				if d < river_width:
					var t := clampf(1.0 - d / river_width, 0.0, 1.0)
					var smooth := t * t * (3.0 - 2.0 * t)
					h -= smooth * river_depth
			total_height[i] = h
			gap_flag[i] = 1 if bool(l["raw_gap"]) else 0

	# 2. Hangneigung und Schicht-Gewichte (Summe immer exakt 1.0)
	var inv_2c := 1.0 / (2.0 * cell_size)
	for iz in depth:
		for ix in width:
			var i := iz * width + ix
			var h_l := border_h_left[iz] if (ix == 0 and border_h_left.size() == depth) else total_height[idx(ix - 1, iz)]
			var h_r := border_h_right[iz] if (ix == width - 1 and border_h_right.size() == depth) else total_height[idx(ix + 1, iz)]
			var h_d := border_h_down[ix] if (iz == 0 and border_h_down.size() == width) else total_height[idx(ix, iz - 1)]
			var h_u := border_h_up[ix] if (iz == depth - 1 and border_h_up.size() == width) else total_height[idx(ix, iz + 1)]
			var gx := (h_r - h_l) * inv_2c
			var gz := (h_u - h_d) * inv_2c
			var s_deg := rad_to_deg(atan(sqrt(gx * gx + gz * gz)))
			slope_deg[i] = s_deg

			var l := get_effective_layers(i)
			var e_t: float = float(l["earth_t"])
			var m_t: float = float(l["meadow_t"])
			var h: float = total_height[i]
			var moist: float = clampf(base_moisture[i], 0.0, 1.0)

			# Unter Wasser oder direkt an der Wasserlinie liegt Erde/nasser Grund (keine Wiese)
			var shore_fade := clampf((h - (water_level + 0.35)) / 1.4, 0.0, 1.0)
			var height_fade := clampf((meadow_max_height - h) / 14.0, 0.0, 1.0)
			var moist_fade := clampf((moist - (meadow_min_moisture - 0.12)) / 0.25, 0.0, 1.0)
			var slope_rock := clampf((s_deg - rock_slope_start_deg) / maxf(1.0, rock_slope_full_deg - rock_slope_start_deg), 0.0, 1.0)
			var slope_meadow := clampf(1.0 - s_deg / maxf(1.0, earth_slope_full_deg), 0.0, 1.0)

			var wr := clampf(slope_rock + (1.0 if e_t <= 0.02 else 0.0) * 0.92, 0.0, 1.0)
			var wm := clampf(m_t / 0.12, 0.0, 1.0) * slope_meadow * shore_fade * height_fade * moist_fade * (1.0 - slope_rock)
			var we := clampf(e_t / 0.22, 0.0, 1.0) * (1.0 - wr * 0.85) * (1.0 - wm * 0.88)

			# Sicherstellen: Felsen unten, Summe exakt 1.0
			var sum := wr + we + wm
			if sum <= 0.0001:
				wr = 1.0
				we = 0.0
				wm = 0.0
			else:
				wr /= sum
				we /= sum
				wm /= sum

			w_rock[i] = wr
			w_earth[i] = we
			w_meadow[i] = wm


func get_traversal_at(ix: int, iz: int) -> String:
	var s := slope_deg[idx(ix, iz)]
	if s <= walk_max_slope_deg:
		return TRAVERSAL_WALK
	if s <= slide_max_slope_deg:
		return TRAVERSAL_SLIDE
	return TRAVERSAL_CLIMB


func get_dominant_layer(ix: int, iz: int) -> String:
	var i := idx(ix, iz)
	var wr := w_rock[i]
	var we := w_earth[i]
	var wm := w_meadow[i]
	if wm >= we and wm >= wr:
		return LAYER_MEADOW
	if we >= wr:
		return LAYER_EARTH
	return LAYER_ROCK


func sample_height_world(wx: float, wz: float) -> float:
	var fx := clampf((wx - origin_xz.x) / cell_size, 0.0, float(width - 1))
	var fz := clampf((wz - origin_xz.y) / cell_size, 0.0, float(depth - 1))
	var x0 := int(floor(fx))
	var z0 := int(floor(fz))
	var x1 := mini(x0 + 1, width - 1)
	var z1 := mini(z0 + 1, depth - 1)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var h00 := total_height[z0 * width + x0]
	var h10 := total_height[z0 * width + x1]
	var h01 := total_height[z1 * width + x0]
	var h11 := total_height[z1 * width + x1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func get_integrity_report() -> Dictionary:
	var n := width * depth
	var max_weight_err := 0.0
	var gap_count := 0
	var walkable_count := 0
	var slide_count := 0
	var climb_count := 0
	var min_h := INF
	var max_h := -INF
	var rock_dom := 0
	var earth_dom := 0
	var meadow_dom := 0

	for iz in depth:
		for ix in width:
			var i := iz * width + ix
			var sum := w_rock[i] + w_earth[i] + w_meadow[i]
			max_weight_err = maxf(max_weight_err, absf(sum - 1.0))
			if gap_flag[i] != 0:
				gap_count += 1
			var h := total_height[i]
			if h < min_h:
				min_h = h
			if h > max_h:
				max_h = h
			var s := slope_deg[i]
			if s <= walk_max_slope_deg:
				walkable_count += 1
			elif s <= slide_max_slope_deg:
				slide_count += 1
			else:
				climb_count += 1
			var dom := get_dominant_layer(ix, iz)
			if dom == LAYER_MEADOW:
				meadow_dom += 1
			elif dom == LAYER_EARTH:
				earth_dom += 1
			else:
				rock_dom += 1

	var inv_n := 1.0 / float(maxi(1, n))
	return {
		"samples": n,
		"max_weight_err": max_weight_err,
		"gap_count": gap_count,
		"min_height_m": min_h,
		"max_height_m": max_h,
		"walkable_pct": float(walkable_count) * inv_n * 100.0,
		"slide_pct": float(slide_count) * inv_n * 100.0,
		"climb_pct": float(climb_count) * inv_n * 100.0,
		"rock_pct": float(rock_dom) * inv_n * 100.0,
		"earth_pct": float(earth_dom) * inv_n * 100.0,
		"meadow_pct": float(meadow_dom) * inv_n * 100.0,
	}


func export_overrides() -> Dictionary:
	return {
		"override_enabled": override_enabled,
		"rock_delta": Array(override_rock_delta),
		"earth_delta": Array(override_earth_delta),
		"meadow_delta": Array(override_meadow_delta),
		"grass_density": Array(override_grass_density),
		"bush_density": Array(override_bush_density),
		"tree_density": Array(override_tree_density),
		"river_depth": river_depth,
		"river_width": river_width,
		"river_points": _vec2_array_to_json(river_points),
	}


func import_overrides(d: Dictionary) -> void:
	override_enabled = bool(d.get("override_enabled", true))
	var n := width * depth
	if d.has("rock_delta") and d["rock_delta"].size() == n:
		override_rock_delta = PackedFloat32Array(d["rock_delta"])
	if d.has("earth_delta") and d["earth_delta"].size() == n:
		override_earth_delta = PackedFloat32Array(d["earth_delta"])
	if d.has("meadow_delta") and d["meadow_delta"].size() == n:
		override_meadow_delta = PackedFloat32Array(d["meadow_delta"])
	if d.has("grass_density") and d["grass_density"].size() == n:
		override_grass_density = PackedFloat32Array(d["grass_density"])
	if d.has("bush_density") and d["bush_density"].size() == n:
		override_bush_density = PackedFloat32Array(d["bush_density"])
	if d.has("tree_density") and d["tree_density"].size() == n:
		override_tree_density = PackedFloat32Array(d["tree_density"])
	river_depth = float(d.get("river_depth", river_depth))
	river_width = float(d.get("river_width", river_width))
	if d.has("river_points"):
		river_points.clear()
		for p in d["river_points"]:
			if p is Array and p.size() >= 2:
				river_points.append(Vector2(float(p[0]), float(p[1])))
	recompute()


func reset_overrides() -> void:
	override_rock_delta.fill(0.0)
	override_earth_delta.fill(0.0)
	override_meadow_delta.fill(0.0)
	override_grass_density.fill(0.0)
	override_bush_density.fill(0.0)
	override_tree_density.fill(0.0)
	river_points.clear()
	recompute()


static func _dist_to_polyline(p: Vector2, pts: Array[Vector2]) -> float:
	var best := INF
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var ab := b - a
		var len_sq := ab.length_squared()
		var t := 0.0 if len_sq <= 0.0001 else clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
		var proj := a + ab * t
		best = minf(best, p.distance_to(proj))
	return best


static func _vec2_array_to_json(pts: Array[Vector2]) -> Array:
	var out: Array = []
	for p in pts:
		out.append([p.x, p.y])
	return out
