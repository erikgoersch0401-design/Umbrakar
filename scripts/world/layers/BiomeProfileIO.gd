class_name BiomeProfileIO
extends RefCounted

## Laedt und speichert versionierte Biom-Profile (JSON) inkl. Freigabe-Sperre.
## Ein freigegebenes Profil ("approved": true) darf nicht direkt ueberschrieben werden,
## sondern nur als neue Versionsnummer gespeichert werden.

const PROFILE_DIR := "res://data/biome_profiles/"


static func load_profile(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed
	return {}


static func save_profile(path: String, profile: Dictionary, force_new_version: bool = false) -> Dictionary:
	var target_path := path
	var existing := load_profile(path)
	if not existing.is_empty() and bool(existing.get("approved", false)) and not force_new_version:
		var old_ver := int(existing.get("version", 1))
		var next_ver := old_ver + 1
		profile["version"] = next_ver
		profile["approved"] = false
		target_path = path.replace("_v%d.json" % old_ver, "_v%d.json" % next_ver)
		if target_path == path:
			target_path = path.get_basename() + "_v%d.json" % next_ver
	profile["saved_at_utc"] = Time.get_datetime_string_from_system(true)
	var f := FileAccess.open(target_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "path": target_path, "error": "Konnte Datei nicht schreiben"}
	f.store_string(JSON.stringify(profile, "\t"))
	f.close()
	return {"ok": true, "path": target_path, "version": int(profile.get("version", 1))}


static func list_profiles() -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(PROFILE_DIR)
	if da == null:
		return out
	da.list_dir_begin()
	var fn := da.get_next()
	while not fn.is_empty():
		if not da.current_is_dir() and fn.ends_with(".json"):
			out.append(PROFILE_DIR + fn)
		fn = da.get_next()
	da.list_dir_end()
	out.sort()
	return out
