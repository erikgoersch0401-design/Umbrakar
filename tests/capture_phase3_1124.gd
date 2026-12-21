extends SceneTree

## Echte 1280x720 Live-Screenshots fuer Umbrakar: Hollow v0.12.0 (Ergaenzung 21.12.2026, 11:24 Uhr):
## 1) Umbrakar_Phase3_1124_Baum-Massstab-Nahaufnahme.png (Fichte & Eiche Krone im Vergleich)
## 2) Umbrakar_Phase3_1124_Baumgruppen-Alle-Arten.png (Alle 14+ Baumarten & Zustaende nebeneinander)
## 3) Umbrakar_Phase3_1124_Abgerundet-Wald-Felsen.png (Gerundete Felsen, klares Forward+-Licht, Kronen im Wald)

const SEED_STR := "482917305"
const TEST_BASE := "user://test_cap_p3_1124"
const OUT_DIR := "res://docs/grafik-referenzen"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	HollowFoliage.clear_cache()
	HollowRocks.clear_cache()
	var packed := load("res://scenes/world/WorldScene.tscn") as PackedScene
	var world := packed.instantiate()
	world.set("_initialized", true)
	root.add_child(world)
	current_scene = world
	await process_frame
	world.load_world({"id": "cap-1124", "name": "Hollow 11:24 Vergleich", "seed": SEED_STR, "difficulty": "Normal"}, TEST_BASE, 8)
	world._finish_world_preload()
	world.player.mouse_captured_enabled = false
	world.day_night.set_time_state(11.2 / 24.0, 1)
	world.weather_system.apply_weather("Klar", true)
	if world.world_hud != null:
		world.world_hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.1
	cam.far = 600.0
	world.add_child(cam)
	cam.current = true

	# Flache Buehne hoch ueber dem Boden fuer sauberes Vergleichslicht (echte Welt im Hintergrund!)
	var stage_pos := Vector3(0.0, 185.0, 0.0)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(180.0, 80.0)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.24, 0.30, 0.21)
	fm.roughness = 0.96
	floor_mi.material_override = fm
	floor_mi.position = stage_pos + Vector3(0.0, -0.05, 0.0)
	world.add_child(floor_mi)

	var stage_root := Node3D.new()
	stage_root.position = stage_pos
	world.add_child(stage_root)

	# 1) Nahaufnahme Referenz-Baum (Fichte = Massstab aus Eriks Video) + aufgewertete Eiche & Zwergeneiche
	var close_specs := [
		["spruce", Vector3(-6.2, 0.0, 0.0)],
		["oak", Vector3(0.0, 0.0, 0.0)],
		["dwarf_oak", Vector3(6.8, 0.0, 0.0)],
	]
	for s in close_specs:
		var mi := MeshInstance3D.new()
		mi.mesh = HollowFoliage.get_tree_mesh(str(s[0]))
		mi.position = s[1]
		stage_root.add_child(mi)
	cam.position = stage_pos + Vector3(0.4, 7.6, 17.8)
	cam.look_at(stage_pos + Vector3(0.2, 5.4, 0.0), Vector3.UP)
	await _wait_frames(10)
	var out1 := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_1124_Baum-Massstab-Nahaufnahme.png"))
	root.get_texture().get_image().save_png(out1)
	print("SAVED: " + out1)

	# 2) Gruppen-Screenshot ALLER Baumarten & Zustaende bei gleichem Licht
	for ch in stage_root.get_children():
		ch.queue_free()
	await _wait_frames(2)
	var group_rows := [
		["spruce", "fir", "pine", "larch", "cedar", "dwarf_pine", "sapling"],
		["beech", "oak", "birch", "maple", "ash_tree", "alder", "willow", "linden", "chestnut"],
		["dwarf_oak", "dwarf_birch", "ancient_gnarled", "dead_tree", "burned_tree", "charred_tree", "decayed_tree", "bush"],
	]
	for r_idx in group_rows.size():
		var row: Array = group_rows[r_idx]
		var z_off := float(r_idx - 1) * 14.5
		var half_w := float(row.size() - 1) * 4.4
		for c_idx in row.size():
			var mi := MeshInstance3D.new()
			mi.mesh = HollowFoliage.get_tree_mesh(str(row[c_idx]))
			mi.position = Vector3(float(c_idx) * 8.8 - half_w, 0.0, z_off)
			stage_root.add_child(mi)
	cam.fov = 62.0
	cam.position = stage_pos + Vector3(0.0, 22.0, 48.0)
	cam.look_at(stage_pos + Vector3(0.0, 3.8, 0.0), Vector3.UP)
	await _wait_frames(12)
	var out2 := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_1124_Baumgruppen-Alle-Arten.png"))
	root.get_texture().get_image().save_png(out2)
	print("SAVED: " + out2)

	# 3) Echte abgerundete Weltansicht (Wald + Felsen + klares Forward+-Licht)
	stage_root.queue_free()
	floor_mi.queue_free()
	if world.world_hud != null:
		world.world_hud.visible = true
	cam.current = false
	cam.queue_free()
	var sp: Vector3 = world.player.global_position
	world.player.set_spawn_state(sp + Vector3(0.0, 12.0, 12.0), 0.38, -0.30, 0)
	world.player.set_fly_mode(true)
	world.chunk_manager.update_player_position(world.player.global_position, Vector3(-sin(0.38), 0.0, -cos(0.38)))
	await _wait_frames(18)
	var out3 := ProjectSettings.globalize_path(OUT_DIR.path_join("Umbrakar_Phase3_1124_Abgerundet-Wald-Felsen.png"))
	root.get_texture().get_image().save_png(out3)
	print("SAVED: " + out3)

	world.chunk_manager.shutdown()
	quit(0)
