extends SceneTree

## Echte Live-Screenshots aus Godot 4.8 (Etappe 1 & 2, Welle 1):
## 1. v059_e1_vorlagen_vergleich.png (Maennlich & Weiblich: vorne, seite, hinten)
## 2. v059_e1_sitzen_gruessen_paar.png (Beide Vorlagen in Sitzen & Gruessen)
## 3. v059_e2_11_npcs_aufstellung.png (Alle 11 NPCs in separater Kleidung von vorne)
## 4. v059_e2_11_npcs_seite_hinten.png (Alle 11 NPCs von schraeg hinten/seite)
## 5. v059_e2_kleidung_teile_ohne_koerper.png (Alle separaten GLB-Kleidungsteile ohne Koerper!)

const OUT_DIR := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/8faf4804-1491-4d31-92ce-78a9ec3ceecb/v059_w1_shots"


func _init() -> void:
	call_deferred("_run")


func _pump(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var path := OUT_DIR.path_join(name)
	var err := img.save_png(path)
	print("[W1-SHOT] %s err=%d size=%dx%d" % [name, err, img.get_width(), img.get_height()])


func _clear_stage(stage: Node3D) -> void:
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()


func _make_studio() -> Dictionary:
	var studio := Node3D.new()
	root.add_child(studio)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.043, 0.145, 0.271) # Umbrakar Deep Navy #0B2545
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.84, 0.96)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env_node.environment = env
	studio.add_child(env_node)

	var key_l := DirectionalLight3D.new()
	key_l.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
	key_l.light_energy = 1.6
	key_l.shadow_enabled = true
	studio.add_child(key_l)

	var fill_l := DirectionalLight3D.new()
	fill_l.rotation_degrees = Vector3(-18.0, -140.0, 0.0)
	fill_l.light_color = Color(0.66, 0.82, 1.0)
	fill_l.light_energy = 0.65
	studio.add_child(fill_l)

	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(36.0, 18.0)
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.086, 0.227, 0.373) # Steel Blue #163A5F
	fmat.roughness = 0.88
	floor_mi.material_override = fmat
	studio.add_child(floor_mi)

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.current = true
	studio.add_child(cam)

	var stage := Node3D.new()
	studio.add_child(stage)
	return {"studio": studio, "cam": cam, "stage": stage}


func _spawn_base(parent: Node3D, path: String, pos: Vector3, yaw_deg: float, anim: String) -> Node3D:
	var ps := ResourceLoader.load(path) as PackedScene
	var inst := ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	parent.add_child(inst)
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation(anim):
		ap.play(anim)
		ap.advance(0.15)
	return inst


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var s := _make_studio()
	var cam: Camera3D = s["cam"]
	var stage: Node3D = s["stage"]

	var male_p := "res://assets/models/npcs/dorfbewohner_meshy_rig.glb"
	var fem_p := "res://assets/models/npcs/dorfbewohnerin_meshy_rig.glb"

	# 1) Vorlagen Vergleich (Male front/side/back | Female front/side/back)
	_spawn_base(stage, male_p, Vector3(-3.3, 0.0, 0.0), 0.0, "Idle")
	_spawn_base(stage, male_p, Vector3(-2.0, 0.0, 0.0), 90.0, "Idle")
	_spawn_base(stage, male_p, Vector3(-0.7, 0.0, 0.0), 180.0, "Idle")
	_spawn_base(stage, fem_p, Vector3(0.7, 0.0, 0.0), 0.0, "Idle")
	_spawn_base(stage, fem_p, Vector3(2.0, 0.0, 0.0), 90.0, "Idle")
	_spawn_base(stage, fem_p, Vector3(3.3, 0.0, 0.0), 180.0, "Idle")
	cam.look_at_from_position(Vector3(0.0, 1.35, 7.6), Vector3(0.0, 0.95, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e1_vorlagen_vergleich.png")

	# 2) Sitzen & Gruessen Paar (Male/Female sitting on simple bench + Male/Female waving)
	_clear_stage(stage)
	await _pump(2)
	var bench := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.6, 0.08, 0.46)
	bench.mesh = bm
	bench.position = Vector3(-1.6, 0.44, -0.05)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.42, 0.27, 0.14)
	bench.material_override = bmat
	stage.add_child(bench)
	_spawn_base(stage, male_p, Vector3(-2.2, 0.0, 0.08), 12.0, "Sitzen")
	_spawn_base(stage, fem_p, Vector3(-1.0, 0.0, 0.08), -12.0, "Sitzen")
	_spawn_base(stage, male_p, Vector3(1.1, 0.0, 0.0), -8.0, "Gruessen")
	_spawn_base(stage, fem_p, Vector3(2.3, 0.0, 0.0), 8.0, "Gruessen")
	cam.look_at_from_position(Vector3(0.0, 1.35, 6.2), Vector3(0.0, 0.85, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e1_sitzen_gruessen_paar.png")

	# 3) Alle 11 NPCs in separater Kleidung (front)
	_clear_stage(stage)
	await _pump(2)
	var order := ["zauberer", "bauer", "wache", "buergermeister", "schmied", "metzger", "haendler", "prediger", "hexe", "baeuerin", "laternenmeisterin"]
	for i in order.size():
		var oid: String = order[i]
		var od := NpcClothingCatalog.get_outfit(oid)
		var g := str(od.get("gender", "male"))
		var tpl := fem_p if g == "female" else male_p
		var npc := VillageResident.new()
		var x := -5.5 + float(i) * 1.1
		stage.add_child(npc)
		npc.position = Vector3(x, 0.0, 0.0)
		var ok := npc.setup(oid, str(od.get("label", oid)), Vector3(x, 0.0, 0.0), [Vector3(x, 0.0, 0.0)], false, {}, null, null, "lineup", "", Vector3.ZERO, Vector3.ZERO, "", {"gender": g})
		if ok:
			npc.apply_outfit(oid)
			npc.set_process(false)
			npc.set_physics_process(false)
	cam.look_at_from_position(Vector3(0.0, 1.65, 11.4), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	await _pump(8)
	await _save("v059_e2_11_npcs_aufstellung.png")

	# 4) Alle 11 NPCs von schraeg hinten
	cam.look_at_from_position(Vector3(-4.2, 2.2, -10.4), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e2_11_npcs_seite_hinten.png")

	# 5) Alle separaten Kleidungsteile OHNE Koerper als Teile-Uebersicht
	_clear_stage(stage)
	await _pump(2)
	var parts := NpcClothingCatalog.get_all_clothing_part_paths()
	var cols := 8
	for idx in parts.size():
		var pp: String = parts[idx]
		var inst := NpcClothingCatalog.load_part_instance(pp)
		if inst != null:
			var c := idx % cols
			var r := idx / cols
			inst.position = Vector3(-4.9 + float(c) * 1.4, 3.6 - float(r) * 0.85, 0.0)
			inst.rotation_degrees.y = 18.0
			stage.add_child(inst)
	cam.look_at_from_position(Vector3(0.0, 2.1, 10.6), Vector3(0.0, 1.9, 0.0), Vector3.UP)
	await _pump(6)
	await _save("v059_e2_kleidung_teile_ohne_koerper.png")

	quit(0)
