class_name MapElementSupportSystem
extends RefCounted

## Klare Trennung zwischen Umgebung (Boden-Schichten) und Map-Elementen (v0.25.0).
## - Kleine Elemente (<= 5 cm / 0.05 m): loesen sich bei fehlendem Untergrund sofort ohne Fallanimation auf.
## - Groessere Elemente (> 5 cm / 0.05 m): kippen sobald >= 70 % des Untergrunds fehlen
##   in Richtung der fehlenden Stuetze und rollen (bei Baeumen/Felsbrocken) hangabwaerts weiter.

const SMALL_ELEMENT_MAX_HEIGHT_M := 0.05    # 5 cm Grenze
const MISSING_SUPPORT_THRESHOLD := 0.70     # >= 70 % fehlender Untergrund -> aufloesen / kippen

const CATEGORY_ENVIRONMENT := "umgebung_schicht"
const CATEGORY_ELEMENT_SMALL := "element_klein"
const CATEGORY_ELEMENT_LARGE := "element_gross"

const ENVIRONMENT_KINDS: Array[String] = [
	"gras", "erde", "sand", "glimmersand", "kies", "stein", "fels", "tiefenfels", "basalt", "grundgestein", "ascheboden"
]


static func classify_element(kind: String, height_m: float) -> String:
	var k := kind.to_lower()
	if k in ENVIRONMENT_KINDS:
		return CATEGORY_ENVIRONMENT
	if height_m <= SMALL_ELEMENT_MAX_HEIGHT_M:
		return CATEGORY_ELEMENT_SMALL
	return CATEGORY_ELEMENT_LARGE


static func should_dissolve_instantly(kind: String, height_m: float) -> bool:
	return classify_element(kind, height_m) == CATEGORY_ELEMENT_SMALL


## Prueft 9 Stuetzpunkte unter dem Fussabdruck (Zentrum + 8 Ringpunkte).
## Nur bei Abbau in der Naehe aufrufen (performancefreundlich).
static func evaluate_ground_support(element_pos: Vector3, footprint_radius: float, is_solid_fn: Callable) -> Dictionary:
	var r := maxf(0.35, footprint_radius)
	var sample_y := element_pos.y - 0.35
	var offsets: Array[Vector2] = [Vector2.ZERO]
	for i in 8:
		var ang := float(i) * (TAU / 8.0)
		offsets.append(Vector2(cos(ang) * r, sin(ang) * r))

	var missing_count := 0
	var missing_sum := Vector2.ZERO
	for off in offsets:
		var sp := Vector3i(
			int(floor(element_pos.x + off.x)),
			int(floor(sample_y)),
			int(floor(element_pos.z + off.y))
		)
		if not bool(is_solid_fn.call(sp)):
			missing_count += 1
			missing_sum += off

	var total := offsets.size()
	var missing_ratio := float(missing_count) / float(total)
	var tip_dir := Vector3(1.0, 0.0, 0.0)
	if missing_sum.length_squared() > 0.0001:
		var norm2 := missing_sum.normalized()
		tip_dir = Vector3(norm2.x, 0.0, norm2.y)

	return {
		"supported": missing_ratio < MISSING_SUPPORT_THRESHOLD,
		"missing_ratio": missing_ratio,
		"support_ratio": 1.0 - missing_ratio,
		"missing_count": missing_count,
		"total": total,
		"tip_direction": tip_dir,
	}


## Berechnet die natuerliche Roll-Richtung (hangabwaerts) fuer umgekippte Baeume/Felsbrocken.
static func compute_downhill_roll_dir(pos: Vector3, fallback_dir: Vector3, generator: TerrainGenerator) -> Dictionary:
	var fb := Vector3(fallback_dir.x, 0.0, fallback_dir.z)
	if fb.length_squared() < 0.0001:
		fb = Vector3.RIGHT
	fb = fb.normalized()
	if generator == null:
		return {"dir": fb, "slope": 0.0}
	var d := 2.0
	var px := int(floor(pos.x))
	var pz := int(floor(pos.z))
	var hx_p := float(generator.get_column_info(px + int(d), pz)["surface_y"])
	var hx_m := float(generator.get_column_info(px - int(d), pz)["surface_y"])
	var hz_p := float(generator.get_column_info(px, pz + int(d))["surface_y"])
	var hz_m := float(generator.get_column_info(px, pz - int(d))["surface_y"])
	var grad := Vector3(-(hx_p - hx_m) / (2.0 * d), 0.0, -(hz_p - hz_m) / (2.0 * d))
	var slope := grad.length()
	if slope < 0.05:
		return {"dir": fb, "slope": slope}
	return {"dir": grad / slope, "slope": slope}
