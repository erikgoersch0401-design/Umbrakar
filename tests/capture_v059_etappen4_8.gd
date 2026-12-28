extends SceneTree

## Echte Live-Test-Screenshots aus Godot 4.8 (Etappen 4-8, v0.59.0):
## 1. v059_e4_sitzen_bank_vorne_seite.png (2 NPCs nebeneinander auf Dorfbank, vorne + seite)
## 2. v059_e4_sitzen_stuhl_hocker_brunnen.png (Stuhl, Hocker, Brunnenrand)
## 3. v059_e5_gruessen_und_gruppengespraech.png (3 NPCs mit lesbaren deutschen 3D-Sprechblasen)
## 4. v059_e6_truhen_15_8_fass_3_hohl_und_ui.png (Offene hohle 15/8-Slot-Truhen & 3-Slot-Fass + UI)
## 5. v059_e7_marktstand_tag_vs_abend_tragen.png (Tag: bestueckt | Abend: Tragen-Animation & zu)
## 6. v059_e8_laternen_an_aus_und_meisterin.png (Stand/Wand/Haenge-Laternen AN/AUS + Laternenmeisterin)

const OUT_DIR := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/8faf4804-1491-4d31-92ce-78a9ec3ceecb/v059_e4_8_shots"


func _init() -> void:
	call_deferred("_run")


func _pump(n: int = 5) -> void:
	for _i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png(OUT_DIR.path_join(name))
	print("[E4-8-SHOT] %s err=%d size=%dx%d" % [name, err, img.get_width(), img.get_height()])


func _clear(stage: Node3D) -> void:
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()


func _make_studio() -> Dictionary:
	var studio := Node3D.new()
	root.add_child(studio)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.145, 0.271) # Deep Navy #0B2545
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.85, 0.96)
	env.ambient_light_energy = 0.70
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env_node.environment = env
	studio.add_child(env_node)

	var key_l := DirectionalLight3D.new()
	key_l.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	key_l.light_energy = 1.65
	key_l.shadow_enabled = true
	studio.add_child(key_l)

	var fill_l := DirectionalLight3D.new()
	fill_l.rotation_degrees = Vector3(-20.0, -145.0, 0.0)
	fill_l.light_color = Color(0.66, 0.82, 1.0)
	fill_l.light_energy = 0.65
	studio.add_child(fill_l)

	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new(); fm.size = Vector2(36.0, 20.0)
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.086, 0.227, 0.373) # Steel Blue #163A5F
	fmat.roughness = 0.88
	floor_mi.material_override = fmat
	studio.add_child(floor_mi)

	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.current = true
	studio.add_child(cam)

	var stage := Node3D.new()
	studio.add_child(stage)
	var ws := WorldStructures.new()
	studio.add_child(ws)
	return {"studio": studio, "cam": cam, "stage": stage, "ws": ws}


func _spawn_npc(stage: Node3D, role_id: String, pos: Vector3, yaw_deg: float, anim: String = "Idle") -> VillageResident:
	var od := NpcClothingCatalog.get_outfit(role_id)
	var g := str(od.get("gender", "male"))
	var npc := VillageResident.new()
	stage.add_child(npc)
	npc.position = pos
	npc.setup(role_id, str(od.get("label", role_id)), pos, [pos], false, {}, null, null, "shot", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": g})
	npc.apply_outfit(role_id)
	npc.rotation_degrees.y = yaw_deg
	npc.set_physics_process(false)
	npc.set_process(false)
	if anim != "":
		npc._play_anim(anim, true)
		var ap := npc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null:
			ap.advance(0.18)
	return npc


func _make_bench(stage: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	stage.add_child(g)
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.46, 0.30, 0.16); wm.roughness = 0.82
	var seat := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(1.96, 0.08, 0.46)
	seat.mesh = sb; seat.material_override = wm; seat.position = Vector3(0.0, 0.44, 0.0); g.add_child(seat)
	var back := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(1.96, 0.44, 0.07)
	back.mesh = bb; back.material_override = wm; back.position = Vector3(0.0, 0.72, -0.22); g.add_child(back)
	for lx in [-0.82, 0.82]:
		var leg := MeshInstance3D.new(); var lb := BoxMesh.new(); lb.size = Vector3(0.10, 0.44, 0.40)
		leg.mesh = lb; leg.material_override = wm; leg.position = Vector3(lx, 0.22, 0.0); g.add_child(leg)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var s := _make_studio()
	var cam: Camera3D = s["cam"]
	var stage: Node3D = s["stage"]
	var ws: WorldStructures = s["ws"]
	var style := {"key": "wald", "light_color": Color(1.0, 0.80, 0.42)}

	# 1) Etappe 4a: 2 NPCs nebeneinander auf Dorfbank (links Frontansicht, rechts Seitenansicht)
	_make_bench(stage, Vector3(-1.7, 0.0, 0.0), 0.0)
	_spawn_npc(stage, "bauer", Vector3(-2.14, 0.0, 0.14), 0.0, "Sitzen")
	_spawn_npc(stage, "baeuerin", Vector3(-1.26, 0.0, 0.14), 0.0, "Sitzen")
	_make_bench(stage, Vector3(1.9, 0.0, 0.0), 90.0)
	_spawn_npc(stage, "buergermeister", Vector3(2.06, 0.0, -0.44), 90.0, "Sitzen")
	_spawn_npc(stage, "prediger", Vector3(2.06, 0.0, 0.44), 90.0, "Sitzen")
	cam.look_at_from_position(Vector3(0.0, 1.45, 6.2), Vector3(0.0, 0.72, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e4_sitzen_bank_vorne_seite.png")

	# 2) Etappe 4b: Stuhl, Hocker, Brunnenrand
	_clear(stage); await _pump(2)
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.45, 0.29, 0.16); wm.roughness = 0.82
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.48, 0.50, 0.54); sm.roughness = 0.88
	# Stuhl
	var ch_s := MeshInstance3D.new(); var cb := BoxMesh.new(); cb.size = Vector3(0.46, 0.06, 0.46)
	ch_s.mesh = cb; ch_s.material_override = wm; ch_s.position = Vector3(-2.4, 0.45, 0.0); stage.add_child(ch_s)
	var ch_b := MeshInstance3D.new(); var cbb := BoxMesh.new(); cbb.size = Vector3(0.46, 0.48, 0.06)
	ch_b.mesh = cbb; ch_b.material_override = wm; ch_b.position = Vector3(-2.4, 0.72, -0.20); stage.add_child(ch_b)
	_spawn_npc(stage, "haendler", Vector3(-2.4, 0.0, 0.10), 14.0, "Sitzen")
	# Hocker
	var stool := MeshInstance3D.new(); var stb := BoxMesh.new(); stb.size = Vector3(0.38, 0.44, 0.38)
	stool.mesh = stb; stool.material_override = wm; stool.position = Vector3(0.0, 0.22, 0.0); stage.add_child(stool)
	_spawn_npc(stage, "schmied", Vector3(0.0, 0.0, 0.08), -8.0, "Sitzen")
	# Brunnenrand
	var wrim := MeshInstance3D.new(); var wcm := CylinderMesh.new(); wcm.top_radius = 1.05; wcm.bottom_radius = 1.05; wcm.height = 0.68
	wrim.mesh = wcm; wrim.material_override = sm; wrim.position = Vector3(2.8, 0.34, -0.45); stage.add_child(wrim)
	_spawn_npc(stage, "hexe", Vector3(1.92, 0.22, 0.08), -36.0, "Sitzen")
	cam.look_at_from_position(Vector3(0.1, 1.55, 6.4), Vector3(0.1, 0.78, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e4_sitzen_stuhl_hocker_brunnen.png")

	# 3) Etappe 5: 3 NPCs im Gruppengespraech mit lesbaren deutschen 3D-Sprechblasen (ohne Ueberlappung)
	_clear(stage); await _pump(2)
	var n1 := _spawn_npc(stage, "bauer", Vector3(-2.15, 0.0, 0.0), 38.0, "Reden")
	var n2 := _spawn_npc(stage, "baeuerin", Vector3(0.0, 0.0, -0.45), 0.0, "Gruessen")
	var n3 := _spawn_npc(stage, "laternenmeisterin", Vector3(2.15, 0.0, 0.0), -38.0, "Reden")
	for tn in [n1, n2, n3]:
		tn.set_tool_stowed(true)
	n1.show_speech_bubble("Guten Morgen! Die Felder\nstehen heute gut.", 8.0)
	n2.show_speech_bubble("Hallo ihr zwei! Habt ihr\nschon Brot vom Markt?", 8.0)
	if n2._speech_bubble != null:
		n2._speech_bubble.position.y = 2.68
	n3.show_speech_bubble("Ja! Ab 18:30 Uhr mache ich\ndie Laternen aus.", 8.0)
	cam.look_at_from_position(Vector3(0.0, 1.55, 6.4), Vector3(0.0, 1.48, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e5_gruessen_und_gruppengespraech.png")

	# 4) Etappe 6: Hohle 15-Slot-Truhe, 8-Slot-Truhe & 3-Slot-Fass + offenes blaues UI
	_clear(stage); await _pump(2)
	var c15 := ws._build_openable_crate(stage, "Truhe15", "Große Truhe", "kiste", Vector3(-1.6, 0.0, -0.2), 18.0, style, "dorf")
	var c8 := ws._build_openable_crate(stage, "Truhe8", "Kleine Truhe", "kleine_kiste", Vector3(0.0, 0.0, -0.2), 0.0, style, "dorf")
	var b3 := ws._build_openable_barrel(stage, "Fass3", "Holzfass", Vector3(1.4, 0.0, -0.2), -14.0, style, "dorf")
	for ce in [c15, c8, b3]:
		var lid := ce.get("lid") as Node3D
		if lid != null:
			if str(ce.get("container_type")) == "fass":
				lid.position = Vector3(0.42, 0.42, 0.16)
				lid.rotation_degrees = Vector3(0.0, -18.0, -78.0)
			else:
				lid.rotation_degrees.x = -102.0
		var hol := ce.get("hollow") as Node3D
		if hol != null:
			hol.visible = true
	var ui_layer := CanvasLayer.new()
	root.add_child(ui_layer)
	var panel := ContainerInventoryPanel.new()
	ui_layer.add_child(panel)
	var inv := PlayerInventory.new()
	inv.add_item("holz", 12); inv.add_item("eisen", 6); inv.add_item("beeren", 8)
	panel.open_container("dorf_Truhe15", "Große Holztruhe (15 Slots)", 15, [
		{"id": "holzbretter", "count": 6},
		{"id": "eisen", "count": 4},
		{"id": "heiltrank", "count": 2},
		{"id": "beeren", "count": 5},
	], inv)
	panel.position = Vector2(330, 310)
	cam.look_at_from_position(Vector3(0.0, 2.15, 4.1), Vector3(0.0, 0.25, -0.2), Vector3.UP)
	await _pump(8)
	await _save("v059_e6_truhen_15_8_fass_3_hohl_und_ui.png")
	ui_layer.queue_free()

	# 5) Etappe 7: Marktstand Tag (bestueckt) vs Abend (Tragen + zu)
	_clear(stage); await _pump(2)
	var make_stall_frame := func(pos: Vector3):
		var st := Node3D.new(); st.position = pos; stage.add_child(st)
		var wm2 := StandardMaterial3D.new(); wm2.albedo_color = Color(0.42, 0.27, 0.15); wm2.roughness = 0.85
		var awm := StandardMaterial3D.new(); awm.albedo_color = Color(0.114, 0.388, 0.722); awm.roughness = 0.75
		var ctr := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(2.3, 0.92, 0.92)
		ctr.mesh = cm; ctr.material_override = wm2; ctr.position = Vector3(0.0, 0.46, 0.0); st.add_child(ctr)
		var roof := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = Vector3(2.5, 0.14, 1.35)
		roof.mesh = rm; roof.material_override = awm; roof.position = Vector3(0.0, 2.15, 0.08); roof.rotation_degrees.x = 12.0; st.add_child(roof)
		for px in [-1.08, 1.08]:
			var p := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.11, 2.15, 0.11)
			p.mesh = pm; p.material_override = wm2; p.position = Vector3(px, 1.075, -0.38); st.add_child(p)
	make_stall_frame.call(Vector3(-2.1, 0.0, -0.2))
	var st_day := ws.populate_market_stall_goods(stage, "day", Vector3(-2.1, 0.0, -0.2), 0.0, "dorf")
	ws.set_market_stall_open(st_day, true)
	_spawn_npc(stage, "haendler", Vector3(-2.1, 0.0, -1.0), 0.0, "Idle")

	make_stall_frame.call(Vector3(2.1, 0.0, -0.2))
	var st_eve := ws.populate_market_stall_goods(stage, "eve", Vector3(2.1, 0.0, -0.2), 0.0, "dorf")
	ws.set_market_stall_open(st_eve, false, 0)
	var m_eve := _spawn_npc(stage, "haendler", Vector3(2.1, 0.0, 0.95), 42.0, "Tragen")
	m_eve._ensure_market_carry_prop().visible = true
	cam.look_at_from_position(Vector3(0.0, 1.85, 7.2), Vector3(0.0, 1.05, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e7_marktstand_tag_vs_abend_tragen.png")

	# 6) Etappe 8: Stand-, Wand- & Haengelaternen AN vs AUS + Laternenmeisterin
	_clear(stage); await _pump(2)
	ws.build_village_lantern(stage, "s_on", "standing", Vector3(-2.8, 0.0, 0.0), 0.0, Color(1.0, 0.80, 0.42), true, "dorf")
	ws.build_village_lantern(stage, "w_on", "wall", Vector3(-1.3, 0.0, -0.4), 0.0, Color(1.0, 0.80, 0.42), true, "dorf")
	ws.build_village_lantern(stage, "h_on", "hanging", Vector3(0.0, 0.0, 0.0), 0.0, Color(1.0, 0.80, 0.42), true, "dorf")
	ws.build_village_lantern(stage, "s_off", "standing", Vector3(1.5, 0.0, 0.0), 0.0, Color(1.0, 0.80, 0.42), false, "dorf")
	ws.build_village_lantern(stage, "w_off", "wall", Vector3(2.8, 0.0, -0.4), 0.0, Color(1.0, 0.80, 0.42), false, "dorf")
	_spawn_npc(stage, "laternenmeisterin", Vector3(-2.15, 0.0, 0.65), -38.0, "Laterne_Bedienen")
	cam.look_at_from_position(Vector3(0.0, 1.65, 6.8), Vector3(0.0, 1.35, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e8_laternen_an_aus_und_meisterin.png")

	quit()
