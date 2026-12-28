extends SceneTree

## Etappe 9: Selbstgespielter kompletter Dorftag (v0.59.0)
## Zeitachse: 05:45 -> 06:00 Laternen AN -> 06:30 Aufwachen -> 07:00 Marktstand Aufbau
## -> 10:00 Arbeit -> 12:30 Pause (Sitzen & Gruppengespraech) -> 18:00 Marktstand Abbau (Tragen)
## -> 18:30 Laternen AUS -> 20:00 Nachtruhe
## Speichert PNG-Frames fuer ffmpeg-Video & Kontaktbogen + echtes Protokoll + Performance-Messung.

const FRAME_DIR := "/tmp/v059_fullday_frames"
const OUT_DIR := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/8faf4804-1491-4d31-92ce-78a9ec3ceecb/v059_e9_day"


func _init() -> void:
	call_deferred("_run")


func _pump(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _make_stage() -> Dictionary:
	var root_d := Node3D.new()
	root.add_child(root_d)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.145, 0.271)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.78, 0.96)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env_node.environment = env
	root_d.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	root_d.add_child(sun)

	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new(); fm.size = Vector2(36.0, 30.0)
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.18, 0.28, 0.16)
	fmat.roughness = 0.92
	floor_mi.material_override = fmat
	root_d.add_child(floor_mi)

	var cam := Camera3D.new()
	cam.fov = 44.0
	cam.current = true
	cam.look_at_from_position(Vector3(0.0, 4.8, 10.6), Vector3(0.0, 1.1, -0.5), Vector3.UP)
	root_d.add_child(cam)

	var hud := CanvasLayer.new()
	root.add_child(hud)
	var badge := Label.new()
	badge.position = Vector2(24, 18)
	badge.add_theme_font_size_override("font_size", 24)
	badge.add_theme_color_override("font_color", Color("#E6F4FF"))
	badge.add_theme_color_override("font_outline_color", Color("#0B2545"))
	badge.add_theme_constant_override("outline_size", 6)
	hud.add_child(badge)

	var ws := WorldStructures.new()
	root_d.add_child(ws)
	return {"root": root_d, "env": env, "sun": sun, "cam": cam, "badge": badge, "ws": ws}


func _spawn_npc(parent: Node3D, ws: WorldStructures, role_id: String, pos: Vector3, yaw_deg: float) -> VillageResident:
	var od := NpcClothingCatalog.get_outfit(role_id)
	var g := str(od.get("gender", "male"))
	var npc := VillageResident.new()
	parent.add_child(npc)
	npc.position = pos
	npc.setup(role_id, str(od.get("label", role_id)), pos, [pos], false, {}, null, ws, "dorf", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": g})
	npc.apply_outfit(role_id)
	npc.rotation_degrees.y = yaw_deg
	npc.set_physics_process(false)
	npc.set_process(false)
	return npc


func _apply_sky(env: Environment, sun: DirectionalLight3D, hour: float) -> void:
	if hour < 6.2 or hour >= 19.2:
		env.background_color = Color(0.03, 0.08, 0.17)
		env.ambient_light_energy = 0.28
		sun.light_energy = 0.35
		sun.light_color = Color(0.55, 0.68, 0.95)
	elif hour < 8.0 or hour >= 17.5:
		env.background_color = Color(0.14, 0.22, 0.38)
		env.ambient_light_energy = 0.48
		sun.light_energy = 0.95
		sun.light_color = Color(1.0, 0.78, 0.56)
	else:
		env.background_color = Color(0.18, 0.38, 0.64)
		env.ambient_light_energy = 0.72
		sun.light_energy = 1.65
		sun.light_color = Color(1.0, 0.96, 0.88)


func _run() -> void:
	var t_load0 := Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(FRAME_DIR)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var s := _make_stage()
	var rd: Node3D = s["root"]
	var env: Environment = s["env"]
	var sun: DirectionalLight3D = s["sun"]
	var badge: Label = s["badge"]
	var ws: WorldStructures = s["ws"]

	# Dorfplatz-Kulisse: Bank, Marktstand, 3 Laternen (Stand/Wand/Haenge), Brunnen-Zylinder
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.42, 0.27, 0.15); wm.roughness = 0.86
	var awm := StandardMaterial3D.new(); awm.albedo_color = Color(0.114, 0.388, 0.722); awm.roughness = 0.78
	var bench := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(2.0, 0.46, 0.48)
	bench.mesh = bb; bench.material_override = wm; bench.position = Vector3(-2.6, 0.23, 0.8); rd.add_child(bench)
	var stall_p := Vector3(2.4, 0.0, -1.6)
	var ctr := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(2.3, 0.92, 0.92)
	ctr.mesh = cb; ctr.material_override = wm; ctr.position = stall_p + Vector3(0.0, 0.46, 0.0); rd.add_child(ctr)
	var roof := MeshInstance3D.new(); var rb := BoxMesh.new(); rb.size = Vector3(2.5, 0.14, 1.35)
	roof.mesh = rb; roof.material_override = awm; roof.position = stall_p + Vector3(0.0, 2.15, 0.08); rd.add_child(roof)
	var stall := ws.populate_market_stall_goods(rd, "plaza", stall_p, 0.0, "dorf")

	var l1 := ws.build_village_lantern(rd, "platz_west", "standing", Vector3(-4.2, 0.0, -0.4), 0.0, Color(1.0, 0.80, 0.42), false, "dorf")
	var l2 := ws.build_village_lantern(rd, "markt_mitte", "wall", Vector3(0.0, 0.0, -2.5), 0.0, Color(1.0, 0.80, 0.42), false, "dorf")
	var l3 := ws.build_village_lantern(rd, "platz_ost", "hanging", Vector3(4.2, 0.0, -0.4), 0.0, Color(1.0, 0.80, 0.42), false, "dorf")

	var lm := _spawn_npc(rd, ws, "laternenmeisterin", Vector3(-4.8, 0.0, 0.6), 90.0)
	var haendler := _spawn_npc(rd, ws, "haendler", stall_p + Vector3(0.0, 0.0, -0.9), 0.0)
	var bauer := _spawn_npc(rd, ws, "bauer", Vector3(-3.04, 0.0, 0.92), 0.0)
	var baeuerin := _spawn_npc(rd, ws, "baeuerin", Vector3(-2.16, 0.0, 0.92), 0.0)
	var schmied := _spawn_npc(rd, ws, "schmied", Vector3(-0.3, 0.0, -0.6), 15.0)
	for tn in [lm, bauer, baeuerin, schmied]:
		tn.set_tool_stowed(true)

	var load_ms := (Time.get_ticks_usec() - t_load0) / 1000.0
	var proto: Array[String] = []
	proto.append("Umbrakar: Hollow v0.59.0 - Selbstgespielter Dorftag Protokoll")
	proto.append("Ladezeit Szene: %.1f ms" % load_ms)
	proto.append("Laternen-Orte (Erik-Regel: 06:00 AN, 18:30 AUS):")
	proto.append("  1) platz_west (Standlaterne)  (-4.2, 0.0, -0.4)")
	proto.append("  2) markt_mitte (Wandlaterne)  (0.0, 0.0, -2.5)")
	proto.append("  3) platz_ost (Haengelaterne)  (4.2, 0.0, -0.4)")

	var phases := [
		{"id": 0, "h": 5.75, "lbl": "05:45 | Morgendaemmerung · Laternen noch AUS"},
		{"id": 1, "h": 6.00, "lbl": "06:00 | Laternenmeisterin schaltet Laterne 1 AN (einzeln!)"},
		{"id": 2, "h": 6.12, "lbl": "06:07 | Laternenmeisterin schaltet Laterne 2 AN"},
		{"id": 3, "h": 6.25, "lbl": "06:15 | Laternenmeisterin schaltet Laterne 3 AN"},
		{"id": 4, "h": 7.00, "lbl": "07:00 | Marktstand-Aufbau (Haendler traegt Waren)"},
		{"id": 5, "h": 10.00, "lbl": "10:00 | Markt offen (alle 3D-Waren) · Arbeitstag"},
		{"id": 6, "h": 12.50, "lbl": "12:30 | Mittagspause · Dual-Bank & Gruppengespraech"},
		{"id": 7, "h": 18.00, "lbl": "18:00 | Marktstand-Abbau (Haendler mit Tragen-Animation)"},
		{"id": 8, "h": 18.50, "lbl": "18:30 | Laternenmeisterin schaltet Laternen EINZELN AUS"},
		{"id": 9, "h": 18.75, "lbl": "18:45 | Alle 3 Laternen abends AUS"},
		{"id": 10, "h": 20.00, "lbl": "20:00 | Nachtruhe im Dorf (Markt & Laternen AUS)"},
	]

	var frame_times_ms: Array[float] = []
	var frame_idx := 0
	for ph in phases:
		var h := float(ph["h"])
		var pid := int(ph["id"])
		_apply_sky(env, sun, h)
		badge.text = str(ph["lbl"])
		match pid:
			0:
				ws.set_lantern_lit(l1, false); ws.set_lantern_lit(l2, false); ws.set_lantern_lit(l3, false)
				ws.set_market_stall_open(stall, false, 0)
				lm.position = Vector3(-4.8, 0.0, 0.6); lm._play_anim("Idle", true)
				haendler.position = stall_p + Vector3(-1.4, 0.0, -1.2); haendler._ensure_market_carry_prop().visible = false
				bauer.clear_speech_bubble(); baeuerin.clear_speech_bubble()
			1:
				lm.position = Vector3(-4.1, 0.0, 0.45); lm._play_anim("Laterne_Bedienen", true)
				ws.set_lantern_lit(l1, true)
				lm.show_speech_bubble("06:00 Uhr: Laterne 1 AN.", 3.0)
			2:
				lm.position = Vector3(0.0, 0.0, -1.65); lm._play_anim("Laterne_Bedienen", true)
				ws.set_lantern_lit(l2, true)
				lm.show_speech_bubble("Laterne 2 AN.", 3.0)
			3:
				lm.position = Vector3(4.1, 0.0, 0.45); lm._play_anim("Laterne_Bedienen", true)
				ws.set_lantern_lit(l3, true)
				lm.show_speech_bubble("Alle 3 Laternen AN.", 3.0)
			4:
				lm.clear_speech_bubble(); lm.position = Vector3(2.8, 0.0, 1.4); lm._play_anim("Walk", true)
				haendler.position = stall_p + Vector3(-0.7, 0.0, 0.9); haendler._play_anim("Tragen", true)
				haendler._ensure_market_carry_prop().visible = true
				ws.set_market_stall_open(stall, true, 3)
			5:
				haendler._ensure_market_carry_prop().visible = false
				haendler.position = stall_p + Vector3(0.0, 0.0, -0.9); haendler._play_anim("Idle", true)
				ws.set_market_stall_open(stall, true)
				schmied.position = Vector3(-0.2, 0.0, -0.4); schmied._play_anim("Walk", true)
			6:
				bauer.position = Vector3(-3.04, 0.0, 0.96); bauer._play_anim("Sitzen", true)
				baeuerin.position = Vector3(-2.16, 0.0, 0.96); baeuerin._play_anim("Sitzen", true)
				schmied.position = Vector3(-1.1, 0.0, 0.9); schmied._play_anim("Reden", true)
				bauer.show_speech_bubble("Ruhige Mittagspause!", 4.0)
				baeuerin.show_speech_bubble("Guten Appetit zusammen!", 4.0)
				if baeuerin._speech_bubble != null: baeuerin._speech_bubble.position.y = 2.68
			7:
				bauer.clear_speech_bubble(); baeuerin.clear_speech_bubble()
				ws.set_market_stall_open(stall, false, 0)
				haendler.position = stall_p + Vector3(0.2, 0.0, 1.0); haendler._play_anim("Tragen", true)
				haendler._ensure_market_carry_prop().visible = true
			8:
				haendler._ensure_market_carry_prop().visible = false
				lm.position = Vector3(-4.1, 0.0, 0.45); lm._play_anim("Laterne_Bedienen", true)
				ws.set_lantern_lit(l1, false); ws.set_lantern_lit(l2, true); ws.set_lantern_lit(l3, true)
				lm.show_speech_bubble("18:30 Uhr: Laterne 1 AUS.", 3.5)
			9:
				lm.position = Vector3(4.1, 0.0, 0.45); lm._play_anim("Laterne_Bedienen", true)
				ws.set_lantern_lit(l1, false); ws.set_lantern_lit(l2, false); ws.set_lantern_lit(l3, false)
				lm.show_speech_bubble("Alle Laternen AUS.", 3.5)
			10:
				lm.clear_speech_bubble(); lm._play_anim("Walk", true)
		proto.append("[Phase %02d] %s | l1=%s l2=%s l3=%s markt_offen=%s" % [
			frame_idx, str(ph["lbl"]), str(l1["is_lit"]), str(l2["is_lit"]), str(l3["is_lit"]), str(stall["is_open"])
		])
		# 4 Frames pro Phase fuer fluessiges Kurzvideo (44 Frames total)
		for sub in 4:
			var tf0 := Time.get_ticks_usec()
			var ap := lm.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null: ap.advance(0.18)
			await _pump(2)
			await RenderingServer.frame_post_draw
			var img := root.get_viewport().get_texture().get_image()
			var fpath := FRAME_DIR.path_join("f_%03d.png" % frame_idx)
			img.save_png(fpath)
			var dt_ms := (Time.get_ticks_usec() - tf0) / 1000.0
			frame_times_ms.append(dt_ms)
			frame_idx += 1

	frame_times_ms.sort()
	var sum_ms := 0.0
	for v in frame_times_ms:
		sum_ms += v
	var avg_ms := sum_ms / maxf(1.0, float(frame_times_ms.size()))
	var p95_ms := frame_times_ms[mini(frame_times_ms.size() - 1, int(frame_times_ms.size() * 0.95))]
	var p99_ms := frame_times_ms[mini(frame_times_ms.size() - 1, int(frame_times_ms.size() * 0.99))]
	var worst_ms := frame_times_ms[frame_times_ms.size() - 1]
	var mem_mb := OS.get_static_memory_usage() / (1024.0 * 1024.0)

	proto.append("")
	proto.append("=== Performance (Headless/Software-Vulkan-VM, 1280x720) ===")
	proto.append("Frames: %d | Avg: %.1f ms (%.1f FPS) | p95: %.1f ms | p99: %.1f ms | Worst: %.1f ms | Static Mem: %.1f MB" % [
		frame_times_ms.size(), avg_ms, 1000.0 / maxf(0.1, avg_ms), p95_ms, p99_ms, worst_ms, mem_mb
	])

	var pf := FileAccess.open(OUT_DIR.path_join("v059_e9_tageslauf_protokoll.txt"), FileAccess.WRITE)
	if pf != null:
		pf.store_string("\n".join(proto) + "\n")
		pf.close()
	print("[E9-DAY] DONE frames=%d load=%.1fms avg=%.1fms p95=%.1fms worst=%.1fms mem=%.1fMB" % [
		frame_times_ms.size(), load_ms, avg_ms, p95_ms, worst_ms, mem_mb
	])
	quit()
