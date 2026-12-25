extends Node3D

## Biom-Labor (Etappe 2 — Plan 22.12.2026, 18:20 Uhr MEZ)
## Isolierte Testszene pro Biom mit festem Seed, fester Groesse, fester Startkamera,
## 3-Schichten-Fundament (Erde, Wiese, Felsen), nicht-destruktiven Pinseln,
## Pruef-Ansichten, Zielreferenz-Vergleich, Sicherungsstaenden und Spielen-Modus.

const DEFAULT_PROFILE_PATH := "res://data/biome_profiles/wiesen_hochland_v1.json"

var profile_path: String = DEFAULT_PROFILE_PATH
var profile: Dictionary = {}
var layer_data: TerrainLayerData = TerrainLayerData.new()
var brush: BiomLaborBrush = BiomLaborBrush.new()
var terrain_mat: ShaderMaterial

var _terrain_body: StaticBody3D
var _terrain_mi: MeshInstance3D
var _terrain_col: CollisionShape3D
var _water_mi: MeshInstance3D
var _foliage_root: Node3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _cam: Camera3D
var _player_body: CharacterBody3D

# Kamera & Modus
var _play_mode: bool = false
var _orbit_yaw: float = 0.65
var _orbit_pitch: float = -0.32
var _orbit_dist: float = 52.0
var _orbit_focus: Vector3 = Vector3(4.0, 68.0, 8.0)
var _cam_preset_idx: int = 0
var _saved_cameras: Dictionary = {}

# Pinsel-Zustand
var _active_mode: String = BiomLaborBrush.MODE_RAISE
var _brush_radius: float = 6.0
var _brush_strength: float = 0.65
var _painting: bool = false
var _show_foliage: bool = true
var _show_ref_overlay: bool = false
var _ref_alpha: float = 0.45

# UI
var _ui_layer: CanvasLayer
var _status_label: Label
var _metrics_label: Label
var _ref_tex_rect: TextureRect
var _snap_input: LineEdit
var _snap_opt: OptionButton
var _play_btn: Button
var _mode_btn_group: Dictionary = {}
var _debug_mode: int = TerrainLayerMaterial.DEBUG_NORMAL


func _ready() -> void:
	HollowMaterials.ensure_initialized()
	_setup_world_nodes()
	_setup_environment()
	if not DisplayServer.get_name().begins_with("headless"):
		_setup_ui()
	load_biome_profile(profile_path)
	_apply_camera_preset("overview")


func _setup_world_nodes() -> void:
	_terrain_body = StaticBody3D.new()
	_terrain_body.name = "LayeredTerrainBody"
	add_child(_terrain_body)

	_terrain_mi = MeshInstance3D.new()
	_terrain_mi.name = "LayeredTerrainMesh"
	terrain_mat = TerrainLayerMaterial.get_layered_terrain_material(true)
	_terrain_mi.material_override = terrain_mat
	_terrain_body.add_child(_terrain_mi)

	_terrain_col = CollisionShape3D.new()
	_terrain_col.name = "LayeredTerrainCollision"
	_terrain_body.add_child(_terrain_col)

	_water_mi = MeshInstance3D.new()
	_water_mi.name = "LabWaterPlane"
	var wp := PlaneMesh.new()
	wp.size = Vector2(180.0, 180.0)
	wp.subdivide_width = 24
	wp.subdivide_depth = 24
	_water_mi.mesh = wp
	_water_mi.material_override = HollowMaterials.get_water_material()
	add_child(_water_mi)

	_foliage_root = Node3D.new()
	_foliage_root.name = "LabFoliage"
	add_child(_foliage_root)

	_cam = Camera3D.new()
	_cam.name = "LabCamera"
	_cam.far = 650.0
	_cam.fov = 62.0
	add_child(_cam)
	_cam.current = true

	_player_body = CharacterBody3D.new()
	_player_body.name = "LabPlayer"
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0, 0.875, 0)
	_player_body.add_child(col)
	add_child(_player_body)


func _setup_environment() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-34.0, 132.0, 0.0)
	_sun.light_color = Color(1.0, 0.96, 0.88)
	_sun.light_energy = 1.42
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 180.0
	add_child(_sun)

	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ShaderMaterial.new()
	var sh := load("res://shaders/hollow_sky.gdshader") as Shader
	if sh != null:
		smat.shader = sh
		DayNightCycle.apply_sky_textures(smat)
	sky.sky_material = smat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.38
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.92
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 1.4
	e.ssil_enabled = true
	e.ssil_intensity = 0.6
	e.ssr_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.12
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.07
	e.adjustment_saturation = 1.06
	e.fog_enabled = true
	e.fog_density = 0.00052
	e.fog_light_color = Color("#A8B2B8")
	_env.environment = e
	add_child(_env)


func load_biome_profile(path: String) -> bool:
	var loaded := BiomeProfileIO.load_profile(path)
	if loaded.is_empty():
		return false
	profile_path = path
	profile = loaded
	var shape: Dictionary = profile.get("shape", {})
	var size_m := int(shape.get("size_m", 128))
	var cell_m := float(shape.get("cell_size_m", 1.0))
	var half := float(size_m) * 0.5
	layer_data.allocate(size_m + 1, size_m + 1, cell_m, Vector2(-half, -half))
	var seed_val := int(profile.get("seed", 482917305))
	layer_data.river_points.clear()
	LayeredTerrainBuilder.populate_from_profile(layer_data, profile, seed_val)
	TerrainLayerMaterial.apply_profile_materials(terrain_mat, profile)
	var water_cfg: Dictionary = profile.get("water", {})
	var wl := float(water_cfg.get("level_m", TerrainLayerData.DEFAULT_WATER_LEVEL))
	layer_data.water_level = wl
	terrain_mat.set_shader_parameter("u_water_level", wl)
	_water_mi.position = Vector3(0.0, wl, 0.0)
	_water_mi.visible = bool(water_cfg.get("has_stream", false)) or bool(water_cfg.get("has_ocean", false))

	var lw: Dictionary = profile.get("lighting_weather", {})
	_sun.light_energy = float(lw.get("sun_energy", 1.42))
	_sun.rotation_degrees = Vector3(-float(lw.get("sun_elevation_deg", 34.0)), float(lw.get("sun_azimuth_deg", 132.0)), 0.0)
	if _env.environment != null:
		_env.environment.ambient_light_energy = float(lw.get("ambient_energy", 0.38))
		_env.environment.fog_density = float(lw.get("fog_density", 0.00052))

	_saved_cameras = profile.get("camera_presets", {}).duplicate(true)
	rebuild_terrain_visuals(true)
	if _ui_layer != null:
		var t_node := _ui_layer.find_child("LabTitleLabel", true, false) as Label
		if t_node != null:
			t_node.text = "Biom-Labor · %s (v%d)" % [str(profile.get("name_de", "Biom")), int(profile.get("version", 1))]
	if _ref_tex_rect != null:
		var rp := str(profile.get("reference_image", ""))
		if ResourceLoader.exists(rp):
			_ref_tex_rect.texture = load(rp) as Texture2D
	return true


func regenerate_base_keep_overrides() -> void:
	var saved_ov := layer_data.export_overrides()
	var seed_val := int(profile.get("seed", 482917305))
	LayeredTerrainBuilder.populate_from_profile(layer_data, profile, seed_val)
	layer_data.import_overrides(saved_ov)
	rebuild_terrain_visuals(true)
	_set_status("Grundlage neu erzeugt (Handkorrekturen erhalten)")


func set_debug_mode(mode: int) -> void:
	_debug_mode = mode
	terrain_mat.set_shader_parameter("u_debug_mode", mode)
	_set_status("Pruef-Ansicht: " + TerrainLayerMaterial.get_debug_mode_label(mode))


func set_foliage_visible(vis: bool) -> void:
	_show_foliage = vis
	_foliage_root.visible = vis
	if vis and _foliage_root.get_child_count() == 0:
		_rebuild_foliage_preview()


func rebuild_terrain_visuals(rebuild_foliage: bool = false) -> Dictionary:
	var res := LayeredTerrainBuilder.build_mesh_and_collision(layer_data, true)
	_terrain_mi.mesh = res["mesh"]
	_terrain_col.shape = res["collision_shape"]
	if rebuild_foliage and _show_foliage:
		_rebuild_foliage_preview()
	_update_metrics_label(res)
	return res


func _rebuild_foliage_preview() -> void:
	for c in _foliage_root.get_children():
		c.queue_free()
	var fol: Dictionary = profile.get("foliage", {})
	var min_tree_sp := float(fol.get("min_tree_spacing_m", 7.5))
	var min_rock_sp := float(fol.get("min_rock_spacing_m", 4.2))
	var tree_pts: Array[Vector2] = []
	var rock_pts: Array[Vector2] = []
	var grass_trs: Array[Transform3D] = []
	var flower_trs: Array[Transform3D] = []
	var bush_trs: Array[Transform3D] = []
	var tree_trs_by_sp: Dictionary = {}
	var rock_trs: Array[Transform3D] = []

	var rng := RandomNumberGenerator.new()
	rng.seed = int(profile.get("seed", 482917305)) + 77

	var step := 2
	for iz in range(4, layer_data.depth - 4, step):
		for ix in range(4, layer_data.width - 4, step):
			var i := iz * layer_data.width + ix
			var wm := layer_data.w_meadow[i]
			var wr := layer_data.w_rock[i]
			var h := layer_data.total_height[i]
			var wp := layer_data.grid_to_world_xz(ix, iz)
			if h <= layer_data.water_level + 0.35:
				continue

			var g_dens := clampf(wm + layer_data.override_grass_density[i], 0.0, 1.0)
			var b_dens := clampf(wm * 0.45 + layer_data.override_bush_density[i], 0.0, 1.0)
			var t_dens := clampf(wm * 0.35 + layer_data.override_tree_density[i], 0.0, 1.0)

			# Grasbueschel folgen der Wiesen-Schichtstaerke (duennen an Raendern aus)
			if g_dens > 0.22 and rng.randf() < g_dens * 0.62:
				var ox := rng.randf_range(-0.7, 0.7)
				var oz := rng.randf_range(-0.7, 0.7)
				var gy := layer_data.sample_height_world(wp.x + ox, wp.y + oz)
				var gs := rng.randf_range(0.65, 1.18) * (0.55 + g_dens * 0.45)
				grass_trs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * gs), Vector3(wp.x + ox, gy - 0.04, wp.y + oz)))
				if g_dens > 0.50 and rng.randf() < 0.22:
					flower_trs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.0)), Vector3(wp.x - ox * 0.6, gy - 0.03, wp.y - oz * 0.6)))

			# Buesche in kleinen Gruppen
			if b_dens > 0.28 and rng.randf() < b_dens * 0.035:
				bush_trs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), Vector3(wp.x, h - 0.08, wp.y)))

			# Baeume mit Abstandsregel (nie ineinander)
			if t_dens > 0.24 and layer_data.slope_deg[i] < 24.0 and rng.randf() < t_dens * 0.018:
				var ok := true
				for tp in tree_pts:
					if tp.distance_to(wp) < min_tree_sp:
						ok = false; break
				if ok:
					tree_pts.append(wp)
					var allowed: Array = fol.get("allowed_trees", [])
					if not allowed.is_empty():
						var sp := str(allowed[rng.randi() % allowed.size()])
						if not tree_trs_by_sp.has(sp):
							tree_trs_by_sp[sp] = []
						tree_trs_by_sp[sp].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.82, 1.18)), Vector3(wp.x, h - 0.14, wp.y)))

			# Felsen-Findlinge eingebettet nur auf Felsen/Haengen
			if wr > 0.42 and rng.randf() < 0.04:
				var rok := true
				for rp in rock_pts:
					if rp.distance_to(wp) < min_rock_sp:
						rok = false; break
				if rok:
					rock_pts.append(wp)
					rock_trs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.55, 0.95), rng.randf_range(0.8, 1.4))), Vector3(wp.x, h - 0.35, wp.y)))

	_spawn_mm(HollowFoliage.get_ground_mesh("grass_tuft"), grass_trs, null, false)
	_spawn_mm(HollowFoliage.get_ground_mesh("flower_daisy"), flower_trs, null, false)
	_spawn_mm(HollowFoliage.get_tree_mesh("bush"), bush_trs, null, true)
	for sp in tree_trs_by_sp.keys():
		_spawn_mm(HollowFoliage.get_tree_mesh(str(sp)), tree_trs_by_sp[sp], null, true)
	_spawn_mm(HollowRocks.get_rock_mesh("granit"), rock_trs, HollowMaterials.get_rock_material("granit"), true)


func _spawn_mm(mesh: Mesh, trs: Array, mat_ov: Material, cast_shadow: bool) -> void:
	if mesh == null or trs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = trs.size()
	for i in trs.size():
		mm.set_instance_transform(i, trs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat_ov != null:
		mmi.material_override = mat_ov
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foliage_root.add_child(mmi)


func _apply_camera_preset(preset_name: String) -> void:
	if _saved_cameras.has(preset_name):
		var c: Dictionary = _saved_cameras[preset_name]
		var p: Array = c["pos"]
		var t: Array = c["target"]
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var tgt := Vector3(float(t[0]), float(t[1]), float(t[2]))
		var gh := layer_data.sample_height_world(pos.x, pos.z)
		var min_clear := 12.0 if preset_name == "overview" else 1.65
		if pos.y < gh + min_clear:
			pos.y = gh + min_clear + 1.0
		_cam.global_position = pos
		_cam.look_at(tgt, Vector3.UP)
		_orbit_focus = tgt
		_orbit_dist = pos.distance_to(tgt)
		var dir := (tgt - pos).normalized()
		_orbit_yaw = atan2(-dir.x, -dir.z)
		_orbit_pitch = asin(clampf(dir.y, -0.95, 0.95))
	else:
		_update_orbit_cam()


func _update_orbit_cam() -> void:
	var dir := Vector3(
		-sin(_orbit_yaw) * cos(_orbit_pitch),
		sin(_orbit_pitch),
		-cos(_orbit_yaw) * cos(_orbit_pitch)
	)
	_cam.global_position = _orbit_focus - dir * _orbit_dist
	_cam.look_at(_orbit_focus, Vector3.UP)


func set_play_mode(enabled: bool) -> void:
	_play_mode = enabled
	if _play_btn != null:
		_play_btn.text = "Zurueck in Editor" if enabled else "Spielen (Augenhoehe)"
	if enabled:
		var sp := Vector3(_cam.global_position.x, 0.0, _cam.global_position.z)
		sp.y = layer_data.sample_height_world(sp.x, sp.z) + 0.15
		_player_body.global_position = sp
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_set_status("Spielen-Modus aktiv: WASD bewegen, Shift rennen, Esc = zurueck")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_set_status("Editor-Modus aktiv")


func _physics_process(delta: float) -> void:
	if not _play_mode:
		return
	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): inp.y -= 1.0
	if Input.is_key_pressed(KEY_S): inp.y += 1.0
	if Input.is_key_pressed(KEY_A): inp.x -= 1.0
	if Input.is_key_pressed(KEY_D): inp.x += 1.0
	var speed := 10.5 if Input.is_key_pressed(KEY_SHIFT) else 5.2
	var basis := Basis(Vector3.UP, _orbit_yaw)
	var move := (basis * Vector3(inp.x, 0.0, inp.y)).normalized() * speed
	_player_body.velocity.x = move.x
	_player_body.velocity.z = move.z
	if _player_body.is_on_floor():
		if Input.is_key_pressed(KEY_SPACE):
			_player_body.velocity.y = 5.4
	else:
		_player_body.velocity.y -= 16.0 * delta
	_player_body.move_and_slide()
	_cam.global_position = _player_body.global_position + Vector3(0.0, 1.72, 0.0)
	_cam.rotation = Vector3(_orbit_pitch, _orbit_yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _play_mode:
		set_play_mode(false)
		return
	if _play_mode:
		if event is InputEventMouseMotion:
			_orbit_yaw -= event.relative.x * 0.004
			_orbit_pitch = clampf(_orbit_pitch - event.relative.y * 0.004, -1.2, 1.1)
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_orbit_yaw -= event.relative.x * 0.005
		_orbit_pitch = clampf(_orbit_pitch - event.relative.y * 0.005, -1.35, 0.35)
		_update_orbit_cam()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_orbit_dist = maxf(6.0, _orbit_dist - 3.5); _update_orbit_cam()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_orbit_dist = minf(160.0, _orbit_dist + 3.5); _update_orbit_cam()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_painting = event.pressed
			if event.pressed:
				_try_paint_at_mouse(event.position, true)
	elif event is InputEventMouseMotion and _painting:
		_try_paint_at_mouse(event.position, false)


func _try_paint_at_mouse(screen_pos: Vector2, first_stroke: bool) -> void:
	var origin := _cam.project_ray_origin(screen_pos)
	var dir := _cam.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 320.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var pos: Vector3 = hit["position"]
		brush.apply_brush(layer_data, _active_mode, pos, _brush_radius, _brush_strength, first_stroke)
		rebuild_terrain_visuals(first_stroke and _active_mode.begins_with("foliage_"))


func _update_metrics_label(build_info: Dictionary) -> void:
	if _metrics_label == null:
		return
	var rep := layer_data.get_integrity_report()
	_metrics_label.text = (
		"Schichten-Pruefung (live, %s)\n" +
		"Hohlraeume/Stapelfehler: %d\n" +
		"Gewichts-Summe Abweichung: %.5f\n" +
		"Kollisions-Abweichung max: %.4f m\n" +
		"Flache Anteile: Wiese %.1f%% | Erde %.1f%% | Fels %.1f%%\n" +
		"Begehbarkeit: Laufen %.1f%% | Rutschen %.1f%% | Klettern %.1f%%\n" +
		"Dreiecke: %d (Kollision: %d)"
	) % [
		Time.get_datetime_string_from_system(false),
		int(rep["gap_count"]),
		float(rep["max_weight_err"]),
		float(build_info.get("max_collision_deviation_m", 0.0)),
		float(rep["meadow_pct"]),
		float(rep["earth_pct"]),
		float(rep["rock_pct"]),
		float(rep["walkable_pct"]),
		float(rep["slide_pct"]),
		float(rep["climb_pct"]),
		int(build_info.get("triangle_count", 0)),
		int(build_info.get("collision_triangles", 0)),
	]


func _set_status(msg: String) -> void:
	if _status_label != null:
		_status_label.text = msg


func _setup_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	# Zielreferenz-Ueberblendung
	_ref_tex_rect = TextureRect.new()
	_ref_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ref_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ref_tex_rect.modulate = Color(1, 1, 1, _ref_alpha)
	_ref_tex_rect.visible = false
	_ref_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_ref_tex_rect)

	# Linke feste Werkzeugflaeche (deutsch, klare Beschriftung)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(288, 690)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.11, 0.19, 0.90)
	sb.border_color = Color(0.22, 0.56, 0.88, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	_ui_layer.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	scroll.add_child(vb)

	var title := Label.new()
	title.name = "LabTitleLabel"
	title.text = "Biom-Labor · %s (v%d)" % [str(profile.get("name_de", "Biom")), int(profile.get("version", 1))]
	title.add_theme_color_override("font_color", Color("#7CC4FF"))
	vb.add_child(title)

	_play_btn = Button.new()
	_play_btn.text = "Spielen (Augenhoehe)"
	_play_btn.pressed.connect(func(): set_play_mode(not _play_mode))
	vb.add_child(_play_btn)

	var back_btn := Button.new()
	back_btn.text = "Zurueck ins Hauptmenue"
	back_btn.pressed.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
	)
	vb.add_child(back_btn)

	_add_section(vb, "Biom-Auswahl (alle 12 Profile)")
	var prof_opt := OptionButton.new()
	prof_opt.name = "BiomeProfileDropdown"
	var prof_paths := BiomeProfileIO.list_profiles()
	var sel_idx := 0
	for p_i in prof_paths.size():
		var pp := prof_paths[p_i]
		var pdata := BiomeProfileIO.load_profile(pp)
		prof_opt.add_item("%s (v%d)" % [str(pdata.get("name_de", pp.get_file())), int(pdata.get("version", 1))], p_i)
		prof_opt.set_item_metadata(p_i, pp)
		if pp == profile_path:
			sel_idx = p_i
	if prof_opt.item_count > 0:
		prof_opt.select(sel_idx)
	prof_opt.item_selected.connect(func(idx):
		var chosen := str(prof_opt.get_item_metadata(idx))
		if load_biome_profile(chosen):
			_apply_camera_preset("overview")
			_set_status("Biom geladen: " + str(profile.get("name_de", chosen)))
	)
	vb.add_child(prof_opt)

	_add_section(vb, "1. Formen-Pinsel")
	_add_mode_row(vb, [["Heben", BiomLaborBrush.MODE_RAISE], ["Senken", BiomLaborBrush.MODE_LOWER]])
	_add_mode_row(vb, [["Glaetten", BiomLaborBrush.MODE_SMOOTH], ["Abflachen", BiomLaborBrush.MODE_FLATTEN]])
	_add_mode_row(vb, [["Boeschung", BiomLaborBrush.MODE_SLOPE], ["Felsstufe", BiomLaborBrush.MODE_ROCK_STEP]])

	_add_section(vb, "2. Schicht-Pinsel (Dicke & Gewicht)")
	_add_mode_row(vb, [["Erde +", BiomLaborBrush.MODE_EARTH_ADD], ["Erde -", BiomLaborBrush.MODE_EARTH_REMOVE]])
	_add_mode_row(vb, [["Wiese +", BiomLaborBrush.MODE_MEADOW_ADD], ["Wiese -", BiomLaborBrush.MODE_MEADOW_REMOVE]])
	_add_mode_row(vb, [["Felsen frei", BiomLaborBrush.MODE_ROCK_EXPOSE]])

	_add_section(vb, "3. Bewuchs- & Wasser-Werkzeug")
	_add_mode_row(vb, [["Gras", BiomLaborBrush.MODE_FOLIAGE_GRASS], ["Buesche", BiomLaborBrush.MODE_FOLIAGE_BUSH]])
	_add_mode_row(vb, [["Baeume", BiomLaborBrush.MODE_FOLIAGE_TREE], ["Radieren", BiomLaborBrush.MODE_FOLIAGE_ERASE]])
	_add_mode_row(vb, [["Ufer formen", BiomLaborBrush.MODE_WATER_SHORE], ["Flusspunkt", BiomLaborBrush.MODE_RIVER_POINT]])

	_add_section(vb, "Pinselgroesse (m) & Staerke")
	var r_lbl := Label.new(); r_lbl.text = "Groesse: %.1f m" % _brush_radius; vb.add_child(r_lbl)
	var r_sl := HSlider.new(); r_sl.min_value = 1.5; r_sl.max_value = 24.0; r_sl.step = 0.5; r_sl.value = _brush_radius
	r_sl.value_changed.connect(func(v): _brush_radius = v; r_lbl.text = "Groesse: %.1f m" % v)
	vb.add_child(r_sl)
	var s_lbl := Label.new(); s_lbl.text = "Staerke: %.0f %%" % (_brush_strength * 100.0); vb.add_child(s_lbl)
	var s_sl := HSlider.new(); s_sl.min_value = 0.1; s_sl.max_value = 1.0; s_sl.step = 0.05; s_sl.value = _brush_strength
	s_sl.value_changed.connect(func(v): _brush_strength = v; s_lbl.text = "Staerke: %.0f %%" % (v * 100.0))
	vb.add_child(s_sl)

	_add_section(vb, "Pruef-Ansichten")
	var dbg_opt := OptionButton.new()
	for dm in range(6):
		dbg_opt.add_item(TerrainLayerMaterial.get_debug_mode_label(dm), dm)
	dbg_opt.item_selected.connect(func(idx): set_debug_mode(idx))
	vb.add_child(dbg_opt)

	var ov_chk := CheckButton.new(); ov_chk.text = "Korrektur-Ebene aktiv"; ov_chk.button_pressed = true
	ov_chk.toggled.connect(func(on): layer_data.override_enabled = on; layer_data.recompute(); rebuild_terrain_visuals(true))
	vb.add_child(ov_chk)

	var fol_chk := CheckButton.new(); fol_chk.text = "Bewuchs anzeigen"; fol_chk.button_pressed = _show_foliage
	fol_chk.toggled.connect(func(on): set_foliage_visible(on))
	vb.add_child(fol_chk)

	var ref_chk := CheckButton.new(); ref_chk.text = "Zielreferenz ueberblenden"
	ref_chk.toggled.connect(func(on): _show_ref_overlay = on; _ref_tex_rect.visible = on)
	vb.add_child(ref_chk)

	_add_section(vb, "Rueckgaengig & Sicherungsstaende")
	var ur_row := HBoxContainer.new()
	var b_u := Button.new(); b_u.text = "Rueckgaengig"; b_u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_u.pressed.connect(func(): if brush.undo(layer_data): rebuild_terrain_visuals(true); _set_status("Rueckgaengig ausgefuehrt"))
	var b_r := Button.new(); b_r.text = "Wiederholen"; b_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_r.pressed.connect(func(): if brush.redo(layer_data): rebuild_terrain_visuals(true); _set_status("Wiederholen ausgefuehrt"))
	ur_row.add_child(b_u); ur_row.add_child(b_r); vb.add_child(ur_row)

	_snap_input = LineEdit.new(); _snap_input.placeholder_text = "Name (z.B. vor Ufer-Korrektur)"; vb.add_child(_snap_input)
	_snap_opt = OptionButton.new(); vb.add_child(_snap_opt)
	var sn_row := HBoxContainer.new()
	var b_ss := Button.new(); b_ss.text = "Sichern"; b_ss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ss.pressed.connect(func():
		var nm := _snap_input.text.strip_edges()
		if nm.is_empty(): nm = "Stand_%d" % (brush.snapshots.size() + 1)
		brush.save_snapshot(nm, layer_data)
		_refresh_snap_dropdown()
		_set_status("Sicherungsstand gespeichert: " + nm)
	)
	var b_sr := Button.new(); b_sr.text = "Laden"; b_sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_sr.pressed.connect(func():
		if _snap_opt.item_count > 0:
			var nm := _snap_opt.get_item_text(_snap_opt.selected)
			if brush.restore_snapshot(nm, layer_data):
				rebuild_terrain_visuals(true)
				_set_status("Sicherungsstand geladen: " + nm)
	)
	sn_row.add_child(b_ss); sn_row.add_child(b_sr); vb.add_child(sn_row)

	var b_regen := Button.new(); b_regen.text = "Grundlage neu erzeugen (ohne Verlust)"
	b_regen.pressed.connect(regenerate_base_keep_overrides)
	vb.add_child(b_regen)

	var b_save := Button.new(); b_save.text = "Biom-Profil speichern (v+1 bei Sperre)"
	b_save.pressed.connect(func():
		var res := BiomeProfileIO.save_profile(profile_path, profile)
		_set_status("Profil gespeichert: %s (v%d)" % [str(res.get("path", "")), int(res.get("version", 1))])
	)
	vb.add_child(b_save)

	# Rechte obere Messwert-Anzeige
	var mp := PanelContainer.new()
	mp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mp.offset_left = -384
	mp.offset_top = 12
	mp.offset_right = -12
	mp.offset_bottom = 172
	mp.add_theme_stylebox_override("panel", sb.duplicate())
	_ui_layer.add_child(mp)
	_metrics_label = Label.new()
	_metrics_label.add_theme_font_size_override("font_size", 12)
	_metrics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mp.add_child(_metrics_label)

	# Statuszeile unten rechts neben der Werkzeugleiste
	_status_label = Label.new()
	_status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status_label.offset_left = 320
	_status_label.offset_top = -34
	_status_label.offset_right = 1260
	_status_label.offset_bottom = -8
	_status_label.text = "Bereit · Rechtsklick ziehen = Kamera drehen · Mausrad = Zoom · Linksklick = malen"
	_ui_layer.add_child(_status_label)


func _refresh_snap_dropdown() -> void:
	_snap_opt.clear()
	for s in brush.list_snapshots():
		_snap_opt.add_item(s)


func _add_section(parent: VBoxContainer, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", Color("#9FD3FF"))
	l.add_theme_font_size_override("font_size", 13)
	parent.add_child(l)


func _add_mode_row(parent: VBoxContainer, items: Array) -> void:
	var row := HBoxContainer.new()
	for it in items:
		var lbl := str(it[0])
		var mode := str(it[1])
		var b := Button.new()
		b.text = lbl
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _active_mode = mode; _set_status("Werkzeug aktiv: " + lbl))
		row.add_child(b)
		_mode_btn_group[mode] = b
	parent.add_child(row)
