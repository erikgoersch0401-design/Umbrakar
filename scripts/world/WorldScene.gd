extends Node3D

## Hauptszene der prozeduralen 3D-Welt (Umbrakar: Hollow, Phase 3).
## Verbindet ChunkManager, DayNightCycle, TideCycle, PlayerController,
## DeltaStorage, WorldHUD, DebugOverlay (F3) & PauseMenu.

const AUTOSAVE_INTERVAL := 60.0
const OreCatalogRef := preload("res://scripts/world/OreCatalog.gd")
const CaveTreasureCatalogRef := preload("res://scripts/world/CaveTreasureCatalog.gd")

var world_data: Dictionary = {}
var delta_storage: DeltaStorage = null
var _autosave_timer: float = 0.0
var _hud_timer: float = 0.0
var _is_paused: bool = false
var _initialized: bool = false
var _distant_ocean: MeshInstance3D = null
var _distant_terrain: DistantTerrain = null

@onready var chunk_manager: ChunkManager = $ChunkManager
@onready var fallen_trees_root: Node3D = $FallenTrees
@onready var day_night: DayNightCycle = $DayNightCycle
@onready var tide_cycle: TideCycle = $TideCycle
@onready var weather_system: WeatherSystem = $WeatherSystem
@onready var sun_moon_light: DirectionalLight3D = $SunMoonLight
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $PlayerController
@onready var world_hud: Control = %WorldHUD
@onready var debug_overlay: Control = %DebugOverlay
@onready var dev_console: DevConsole = %DevConsole
@onready var pause_menu: Control = %WorldPauseMenu
@onready var settings_dialog: Control = %SettingsDialog
@onready var loading_overlay: Control = %WorldLoadingOverlay
@onready var loading_status_label: Label = %LoadingStatusLabel
@onready var loading_progress_bar: ProgressBar = %LoadingProgressBar

var _console_open: bool = false
var _inventory_open: bool = false
var _trade_open: bool = false
var _container_open: bool = false
var _active_boat: FishingBoat = null
var _active_trader: VillageResident = null
var _active_container_entry: Dictionary = {}
var inventory: PlayerInventory = null
var fauna_manager: FaunaManager = null
var inventory_panel: InventoryPanel = null
var trade_panel: TradePanel = null
var container_panel: ContainerInventoryPanel = null
var _preloading_world: bool = false
var _preload_elapsed: float = 0.0
var _preload_start_ms: int = 0
var _preload_title: String = "Welt & Biome werden geladen…"
var _preload_target_chunk := Vector2i.ZERO
var _is_region_load: bool = false
var _skip_preload_btn: Button = null
var _last_compass_chunk := Vector2i(999999, 999999)
var _cached_nearest_gigant: Dictionary = {}
var _mask_sync_timer: float = 1.0
var _struct_vis_timer: float = 1.0
var _last_uw_cell := Vector2i(999999, 999999)
var _last_uw_sy: int = 64
var _last_mask_info: Dictionary = {}
var _window_focused: bool = true
var _ash_footprints_root: Node3D = null
var _ash_footprints: Array[MeshInstance3D] = []
var _ash_fp_idx: int = 0
var _last_ash_step_pos: Vector3 = Vector3.INF
var build_ghost: BuildGhostController = null
var world_drops_root: Node3D = null
var _world_drops: Array[WorldItemDrop] = []
var _world_anim_time: float = 0.0
var _interact_prompt_timer: float = 0.0
var _ft_ring: PackedFloat32Array = PackedFloat32Array()
var _ft_ring_idx: int = 0
var _ft_ring_count: int = 0
const FT_RING_CAP: int = 180
var _deep_underground_occluded: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_distant_ocean()
	_ash_footprints_root = Node3D.new()
	_ash_footprints_root.name = "HollowAshFootprints"
	add_child(_ash_footprints_root)
	world_drops_root = Node3D.new()
	world_drops_root.name = "WorldDrops"
	add_child(world_drops_root)
	build_ghost = BuildGhostController.new()
	build_ghost.name = "BuildGhostController"
	add_child(build_ghost)
	inventory = PlayerInventory.new()
	fauna_manager = FaunaManager.new()
	fauna_manager.name = "FaunaManager"
	add_child(fauna_manager)
	fauna_manager.creature_attacked_player.connect(_on_creature_attacked_player)
	fauna_manager.village_status_message.connect(func(msg: String):
		if world_hud != null and is_instance_valid(world_hud):
			world_hud.show_status_toast(msg, 4.2)
	)

	for sim_node in [chunk_manager, fallen_trees_root, day_night, tide_cycle, weather_system, player, fauna_manager, _distant_ocean, _ash_footprints_root, world_drops_root, build_ghost, world_hud, debug_overlay]:
		if sim_node != null:
			sim_node.process_mode = Node.PROCESS_MODE_PAUSABLE

	inventory_panel = InventoryPanel.new()
	inventory_panel.name = "InventoryPanel"
	trade_panel = TradePanel.new()
	trade_panel.name = "TradePanel"
	container_panel = ContainerInventoryPanel.new()
	container_panel.name = "ContainerInventoryPanel"
	var ui_layer := get_node_or_null("UILayer")
	if ui_layer != null:
		ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		ui_layer.add_child(inventory_panel)
		ui_layer.move_child(inventory_panel, 2)
		ui_layer.add_child(trade_panel)
		ui_layer.move_child(trade_panel, 3)
		ui_layer.add_child(container_panel)
		ui_layer.move_child(container_panel, 4)
		build_ghost.attach_hud_to(ui_layer)
	for modal_node in [pause_menu, settings_dialog, dev_console, inventory_panel, trade_panel, container_panel, loading_overlay]:
		if modal_node != null:
			modal_node.process_mode = Node.PROCESS_MODE_ALWAYS
	inventory_panel.bind_inventory(inventory)
	inventory_panel.close_requested.connect(_close_inventory)
	inventory_panel.slot_consume_requested.connect(_on_consume_slot)
	inventory_panel.slot_drop_requested.connect(_on_drop_slot)
	inventory_panel.build_mode_requested.connect(_on_build_mode_from_inventory)
	inventory_panel.craft_requested.connect(_on_craft_recipe)
	trade_panel.close_requested.connect(_close_trade_panel)
	trade_panel.trade_executed.connect(_on_trade_executed)
	container_panel.closed.connect(func(_cid: String) -> void: _close_container_panel())
	container_panel.container_changed.connect(_on_container_changed)
	build_ghost.status_message.connect(func(msg: String): world_hud.show_status_toast(msg, 2.6))

	day_night.setup(sun_moon_light, world_env)
	tide_cycle.tide_changed.connect(_on_tide_changed)
	weather_system.weather_changed.connect(_on_weather_changed)
	weather_system.set_follow_target(player)
	player.chunk_manager = chunk_manager
	player.bind_inventory(inventory)
	world_hud.bind_inventory(inventory)
	player.target_block_changed.connect(world_hud.set_target_block)
	player.hotbar_changed.connect(world_hud.set_active_slot)
	player.pause_requested.connect(_toggle_pause)
	player.inventory_toggle_requested.connect(_toggle_inventory)
	player.health_changed.connect(world_hud.update_health)
	player.stamina_changed.connect(world_hud.update_stamina)
	player.player_damaged.connect(_on_player_damaged)
	player.player_died.connect(_on_player_died)
	player.status_message.connect(func(msg: String): world_hud.show_status_toast(msg, 2.3))
	player.world_drops_requested.connect(spawn_world_drops)
	world_hud.respawn_requested.connect(_respawn_player)
	player.block_modified.connect(_on_block_modified)
	player.tree_chopped.connect(_on_tree_chopped)
	chunk_manager.tree_undermined.connect(_on_tree_chopped)
	player.fly_mode_changed.connect(func(_e): _refresh_hud_meta())

	if dev_console != null:
		dev_console.command_submitted.connect(execute_console_command)
		dev_console.close_requested.connect(_close_console)

	if loading_overlay != null:
		_skip_preload_btn = loading_overlay.get_node_or_null("Center/Card/Pad/VBox/SkipPreloadButton") as Button
		if _skip_preload_btn != null:
			_skip_preload_btn.pressed.connect(_on_skip_preload_pressed)

	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.rescue_requested.connect(rescue_player_to_surface)
	pause_menu.save_requested.connect(_on_save_clicked)
	pause_menu.settings_requested.connect(func(): settings_dialog.open_dialog())
	pause_menu.save_and_quit_requested.connect(_save_and_return_to_menu)

	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null:
		ss.settings_changed.connect(_apply_performance_tuning)

	_setup_loading_overlay_style()
	if not _initialized:
		var selected := WorldStore.get_selected_world()
		if selected.is_empty():
			WorldStore.load_worlds()
			selected = WorldStore.get_selected_world()
		if DisplayServer.get_name() != "headless" and loading_overlay != null:
			loading_overlay.visible = true
			loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
			world_hud.visible = false
			if loading_status_label != null:
				loading_status_label.text = "Welt „%s“ wird vorbereitet…" % str(selected.get("name", "Welt"))
			if loading_progress_bar != null:
				loading_progress_bar.value = 5.0
			await get_tree().process_frame
		load_world(selected)


func _setup_loading_overlay_style() -> void:
	if loading_overlay == null:
		return
	var card := loading_overlay.get_node_or_null("Center/Card") as PanelContainer
	if card != null:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.043, 0.071, 0.102, 0.94)
		box.border_width_left = 1
		box.border_width_right = 1
		box.border_width_top = 1
		box.border_width_bottom = 1
		box.border_color = Color(0.79, 0.62, 0.33, 0.90)
		box.corner_radius_top_left = 4
		box.corner_radius_top_right = 4
		box.corner_radius_bottom_left = 4
		box.corner_radius_bottom_right = 4
		card.add_theme_stylebox_override("panel", box)
	if loading_progress_bar != null:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.063, 0.098, 0.133, 0.95)
		bg.border_width_left = 1
		bg.border_width_right = 1
		bg.border_width_top = 1
		bg.border_width_bottom = 1
		bg.border_color = Color(0.27, 0.35, 0.43, 0.92)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.082, 0.310, 0.376, 1.0)
		fill.border_width_top = 1
		fill.border_color = Color(0.79, 0.62, 0.33, 0.95)
		loading_progress_bar.add_theme_stylebox_override("background", bg)
		loading_progress_bar.add_theme_stylebox_override("fill", fill)


func _key_matches(event: InputEventKey, target: Key) -> bool:
	return event.keycode == target or event.physical_keycode == target


func _get_bound_key(action: String, fallback: Key) -> Key:
	var ss := get_node_or_null("/root/SettingsStore")
	if ss != null and ss.has_method("get_keybinding"):
		return int(ss.get_keybinding(action)) as Key
	return fallback


func _update_focus_banner() -> void:
	if world_hud == null:
		return
	var playable := _initialized and not _preloading_world and not _is_paused and not _console_open and not _inventory_open and not _trade_open and not _container_open and (player != null and not player.is_dead) and (settings_dialog == null or not settings_dialog.visible)
	var show_hint := playable and (not _window_focused)
	if world_hud.has_method("set_focus_hint_visible"):
		world_hud.set_focus_hint_visible(show_hint)
	if world_hud.has_method("set_window_focus_state"):
		world_hud.set_window_focus_state(_window_focused)


func _input(event: InputEvent) -> void:
	if _preloading_world or player.is_dead:
		return
	if settings_dialog != null and settings_dialog.visible:
		if event is InputEventKey and event.pressed and not event.echo and _key_matches(event as InputEventKey, KEY_ESCAPE):
			settings_dialog.close_dialog()
			get_viewport().set_input_as_handled()
		return
	if _is_paused:
		if event is InputEventKey and event.pressed and not event.echo and _key_matches(event as InputEventKey, KEY_ESCAPE):
			_resume_game()
			get_viewport().set_input_as_handled()
		return

	# Dual-Monitor-Fokus-Fang: Erster Klick ins inaktive/ungesperrte Spielfenster
	# holt das Fenster aktiv in den Vordergrund und bindet Tastatur & Maus sofort ein.
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			var playable := _initialized and not _is_paused and not _console_open and not _inventory_open and not _trade_open and not _container_open
			if playable and DisplayServer.get_name() != "headless":
				if not _window_focused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					var ss_f := get_node_or_null("/root/SettingsStore")
					var auto_f: bool = true if ss_f == null else bool(ss_f.auto_focus_on_click)
					if auto_f:
						DisplayServer.window_move_to_foreground()
						_window_focused = true
						if get_viewport() != null:
							get_viewport().gui_release_focus()
						Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
						_update_focus_banner()
						get_viewport().set_input_as_handled()
						return
			if playable and build_ghost != null and build_ghost.active:
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					build_ghost.place_active_direct(inventory, player.fly_mode)
					_refresh_hud_meta()
					get_viewport().set_input_as_handled()
					return
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					build_ghost.place_active_blueprint()
					get_viewport().set_input_as_handled()
					return
				elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					build_ghost.cycle_blueprint(1)
					get_viewport().set_input_as_handled()
					return
				elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					build_ghost.cycle_blueprint(-1)
					get_viewport().set_input_as_handled()
					return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var key_console := _get_bound_key("console_toggle", KEY_F1)
		var key_fly := _get_bound_key("fly_toggle", KEY_F2)
		var key_inv := _get_bound_key("inventory", KEY_I)
		var key_cam := _get_bound_key("camera_toggle", KEY_V)
		var key_int := _get_bound_key("interact", KEY_E)
		if _console_open:
			if _key_matches(ke, KEY_ESCAPE) or _key_matches(ke, key_console):
				_close_console()
				get_viewport().set_input_as_handled()
			return
		if _container_open:
			if _key_matches(ke, KEY_ESCAPE) or _key_matches(ke, KEY_F) or _key_matches(ke, key_int):
				_close_container_panel()
				get_viewport().set_input_as_handled()
			elif _key_matches(ke, key_console):
				_toggle_console()
				get_viewport().set_input_as_handled()
			return
		if _inventory_open:
			if _key_matches(ke, KEY_ESCAPE) or _key_matches(ke, key_inv) or _key_matches(ke, KEY_TAB):
				_close_inventory()
				get_viewport().set_input_as_handled()
			elif _key_matches(ke, key_console):
				_toggle_console()
				get_viewport().set_input_as_handled()
			return
		if _trade_open:
			if _key_matches(ke, KEY_ESCAPE) or _key_matches(ke, key_int):
				_close_trade_panel()
				get_viewport().set_input_as_handled()
			elif _key_matches(ke, key_console):
				_toggle_console()
				get_viewport().set_input_as_handled()
			return
		if _key_matches(ke, key_console):
			_toggle_console()
			get_viewport().set_input_as_handled()
			return
		elif _key_matches(ke, key_fly):
			player.toggle_fly_mode()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F3):
			debug_overlay.toggle_overlay()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F4):
			rescue_player_to_surface()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, key_cam) and not _is_paused:
			player.toggle_camera_mode()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_B) and not _is_paused and build_ghost != null:
			build_ghost.toggle_build_mode()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_R) and not _is_paused and build_ghost != null and build_ghost.active:
			build_ghost.rotate_90()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_N) and not _is_paused and build_ghost != null and build_ghost.active:
			build_ghost.cycle_blueprint(1)
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_TAB) and not _is_paused and build_ghost != null and build_ghost.active:
			build_ghost.toggle_single_piece_mode()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_X) and not _is_paused and build_ghost != null:
			if build_ghost.cancel_nearest_site(player.global_position):
				get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_Q) and not _is_paused:
			if _on_drop_slot(player.selected_slot):
				get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F6):
			tide_cycle.set_tide_phase(0.75) # Ebbe Y=62
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F7):
			tide_cycle.set_tide_phase(0.0) # Normal Y=64
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F8):
			tide_cycle.set_tide_phase(0.25) # Flut Y=66
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F9):
			tide_cycle.time_scale = 20.0 if tide_cycle.time_scale < 2.0 else 1.0
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F10):
			weather_system.cycle_weather()
			_refresh_hud_meta()
			get_viewport().set_input_as_handled()
		elif _key_matches(ke, KEY_F) and not _is_paused:
			if _handle_container_inspect_key():
				get_viewport().set_input_as_handled()
		elif _key_matches(ke, key_int) and not _is_paused:
			if _handle_interact_key():
				get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	_set_world_simulation_paused(false)
	HollowMaterials.shutdown_async_biome_maps()
	if _distant_terrain != null and is_instance_valid(_distant_terrain):
		_distant_terrain.shutdown()


func load_world(p_world_data: Dictionary, custom_base_dir: String = "", custom_render_radius: int = -1) -> void:
	_set_world_simulation_paused(false)
	world_data = p_world_data.duplicate(true)
	var world_id := str(world_data.get("id", "hollow-initial-world"))
	var world_seed := str(world_data.get("seed", "482917305"))
	var world_name := str(world_data.get("name", "Hollow - Erste Welt"))

	delta_storage = DeltaStorage.new(world_id, custom_base_dir)
	var state := delta_storage.load_world_state()

	var spawn_pos: Vector3
	var yaw := 0.25
	var pitch := -0.14
	var hotbar_slot := 0
	var tod := 7.0 / 24.0
	var day_num := 1
	var tide_phase := 0.0

	var temp_zone := TerrainGenerator.normalize_temperature_zone(str(world_data.get("temperature_zone", "zufaellig")))
	var temp_gen := TerrainGenerator.new(world_seed, temp_zone)
	if not state.is_empty():
		var pp = state.get("player_position", [])
		if typeof(pp) == TYPE_ARRAY and pp.size() == 3:
			spawn_pos = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		else:
			spawn_pos = temp_gen.find_spawn_position()
		yaw = float(state.get("player_yaw", 0.25))
		pitch = float(state.get("player_pitch", -0.14))
		hotbar_slot = int(state.get("selected_hotbar_slot", 0))
		tod = float(state.get("time_of_day", 7.0 / 24.0))
		day_num = int(state.get("day_count", 1))
		tide_phase = float(state.get("tide_phase", 0.0))
	else:
		spawn_pos = temp_gen.find_spawn_position()

	spawn_pos = _ensure_safe_spawn_position(spawn_pos, temp_gen, delta_storage)

	var old_ws := get_node_or_null("WorldStructures")
	if old_ws != null:
		remove_child(old_ws)
		old_ws.queue_free()
	var ws_node := WorldStructures.new()
	ws_node.name = "WorldStructures"
	ws_node.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ws_node)
	ws_node.populate(temp_gen, spawn_pos)
	ws_node.bunker_alarm_triggered.connect(func(vp: Vector3):
		if fauna_manager != null and is_instance_valid(fauna_manager):
			fauna_manager.alert_bunker_guards(vp)
		if world_hud != null:
			if player != null and not DifficultyRules.are_mobs_hostile(player.difficulty):
				world_hud.show_status_toast("Bunker-Alarm ausgelöst (Sanft: Wachen greifen nicht an).", 3.2)
			else:
				world_hud.show_status_toast("ALARM! Aktive Bunker-Wachen wurden alarmiert!", 3.2)
	)

	var interactive_async := (DisplayServer.get_name() != "headless")
	chunk_manager.initialize_world(world_seed, delta_storage, spawn_pos, custom_render_radius, interactive_async, temp_gen, temp_zone)
	HollowMaterials.update_biome_maps(chunk_manager.generator, spawn_pos, true)
	if _distant_terrain != null and is_instance_valid(_distant_terrain):
		_distant_terrain.shutdown()
		_distant_terrain.queue_free()
		_distant_terrain = null
	_distant_terrain = DistantTerrain.new()
	_distant_terrain.name = "DistantTerrain"
	_distant_terrain.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_distant_terrain)
	_distant_terrain.setup(chunk_manager.generator, spawn_pos, DisplayServer.get_name() == "headless")

	var diff_str := DifficultyRules.normalize(str(world_data.get("difficulty", "Normal")))
	player.difficulty = diff_str
	world_hud.set_difficulty_label(diff_str)
	if not state.is_empty() and state.has("inventory") and inventory.deserialize(state.get("inventory")):
		var saved_inv: Variant = state.get("inventory")
		if typeof(saved_inv) == TYPE_ARRAY and (saved_inv as Array).size() <= PlayerInventory.LEFT_HAND_SLOT and state.has("left_hand"):
			var lh_raw: Variant = state.get("left_hand", {})
			if typeof(lh_raw) == TYPE_DICTIONARY and not (lh_raw as Dictionary).is_empty():
				inventory.set_left_hand(str(lh_raw.get("id", "")), int(lh_raw.get("count", 0)))
		if state.has("clothing_slots") and inventory.has_method("deserialize_clothing"):
			inventory.deserialize_clothing(state.get("clothing_slots"))
		if state.has("equipped_armor_id"):
			var saved_arm := str(state.get("equipped_armor_id", ""))
			if not saved_arm.is_empty() and inventory.has_item(saved_arm, 1):
				inventory.equip_armor(saved_arm)
	else:
		inventory.setup_starter_loadout()
	var saved_hp := float(state.get("player_hp", PlayerController.MAX_HP)) if not state.is_empty() else PlayerController.MAX_HP
	if saved_hp <= 0.0:
		saved_hp = PlayerController.MAX_HP
	player.set_health_direct(saved_hp)
	world_hud.update_health(player.current_hp, PlayerController.MAX_HP)
	world_hud.update_stamina(player.stamina, PlayerController.MAX_STAMINA)
	world_hud.hide_death_screen()

	day_night.set_time_state(tod, day_num)
	ws_node.update_day_night_lights(day_night.time_of_day)
	tide_cycle.set_tide_phase(tide_phase)
	player.set_spawn_state(spawn_pos, yaw, pitch, hotbar_slot)
	world_hud.set_world_header(world_name, world_seed)
	if fauna_manager != null:
		fauna_manager.set_time_of_day(day_night.time_of_day)
		fauna_manager.set_difficulty(diff_str)
		fauna_manager.setup(chunk_manager, player, ws_node, world_seed)
		fauna_manager.set_time_of_day(day_night.time_of_day)
	var ss_w := get_node_or_null("/root/SettingsStore")
	if ss_w != null:
		player.set_third_person(bool(ss_w.default_third_person))
		player.apply_settings_from_store()
	_apply_performance_tuning()
	_refresh_hud_meta()

	_initialized = true
	_is_paused = false
	_console_open = false
	_inventory_open = false
	_trade_open = false
	_active_trader = null
	if inventory_panel != null:
		inventory_panel.close_panel()
	if trade_panel != null:
		trade_panel.close_panel()
	_preload_elapsed = 0.0
	_preload_start_ms = 0
	_last_compass_chunk = Vector2i(999999, 999999)
	_cached_nearest_gigant = {}
	_last_uw_cell = Vector2i(999999, 999999)
	_last_mask_info = {}
	_struct_vis_timer = 1.0
	_mask_sync_timer = 1.0
	if dev_console != null:
		dev_console.close_console()
	pause_menu.close_menu()

	var interactive_preload := (DisplayServer.get_name() != "headless") and (not chunk_manager.is_preload_complete())
	if interactive_preload and loading_overlay != null:
		_preload_title = "Welt & Biome werden geladen…"
		_is_region_load = false
		_preload_target_chunk = ChunkManager.world_to_chunk(spawn_pos)
		_preloading_world = true
		_preload_start_ms = Time.get_ticks_msec()
		loading_overlay.visible = true
		loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		world_hud.visible = false
		day_night.paused = true
		tide_cycle.paused = true
		if fauna_manager != null:
			fauna_manager.set_process(false)
		_sync_player_pause_state()
		_update_loading_overlay()
	else:
		_finish_world_preload()


func _begin_region_load(title: String, target_pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or loading_overlay == null:
		return
	var tc := ChunkManager.world_to_chunk(target_pos)
	var area := chunk_manager.get_local_area_progress(tc, 1)
	if int(area["loaded"]) >= int(area["total"]):
		return
	if _console_open:
		_console_open = false
		if dev_console != null:
			dev_console.close_console()
	if _inventory_open:
		_inventory_open = false
		if inventory_panel != null:
			inventory_panel.close_panel()
	if _trade_open:
		_close_trade_panel()
	_preload_title = title
	_is_region_load = true
	_preload_target_chunk = tc
	_preload_elapsed = 0.0
	_preload_start_ms = Time.get_ticks_msec()
	_preloading_world = true
	loading_overlay.visible = true
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	world_hud.visible = false
	if fauna_manager != null:
		fauna_manager.set_process(false)
	_sync_player_pause_state()
	_update_loading_overlay()


func _update_loading_overlay() -> void:
	if not _is_region_load and chunk_manager.is_preload_complete() and _distant_terrain != null and not _distant_terrain.is_ready():
		if loading_status_label != null:
			loading_status_label.text = "Horizont & Fern-Terrain werden fertiggestellt…"
		if loading_progress_bar != null:
			loading_progress_bar.value = 98.0
		return
	var loaded := 0
	var target := 1
	var phase := "Generieren"
	if _is_region_load:
		var area := chunk_manager.get_local_area_progress(_preload_target_chunk, 1)
		loaded = int(area.get("loaded", 0))
		target = maxi(1, int(area.get("total", 9)))
		phase = chunk_manager.get_loading_phase()
	else:
		var st := chunk_manager.get_preload_status()
		loaded = int(st.get("loaded", 0))
		target = maxi(1, int(st.get("target", ChunkManager.INTERACTIVE_PRELOAD_CHUNKS)))
		phase = str(st.get("phase", chunk_manager.get_loading_phase()))
	var pct := clampf(float(loaded) / float(target) * 100.0, 0.0, 100.0)
	if loading_status_label != null:
		loading_status_label.text = "%s %d / %d Chunks (%d %%) · Phase: %s" % [_preload_title, mini(loaded, target), target, int(round(pct)), phase]
	if loading_progress_bar != null:
		loading_progress_bar.value = pct


func _on_skip_preload_pressed() -> void:
	if not _initialized or not _preloading_world:
		return
	_finish_world_preload()


func _finish_world_preload() -> void:
	_preloading_world = false
	_is_region_load = false
	_preload_elapsed = 0.0
	_preload_start_ms = 0
	if loading_overlay != null:
		loading_overlay.visible = false
		loading_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if chunk_manager != null and player != null:
		chunk_manager.ensure_chunk_collision_sync(ChunkManager.world_to_chunk(player.global_position))
	day_night.paused = false
	tide_cycle.paused = false
	if fauna_manager != null:
		fauna_manager.set_process(true)
	var ws_vis := get_node_or_null("WorldStructures") as WorldStructures
	if ws_vis != null and player != null:
		ws_vis.update_visibility(player.global_position, _get_structure_visibility_radius_m())
	_update_distant_ocean(true)
	if DisplayServer.get_name() != "headless":
		var win := get_window()
		_window_focused = (win == null or win.has_focus())
		var ss_f := get_node_or_null("/root/SettingsStore")
		var auto_f: bool = true if ss_f == null else bool(ss_f.auto_focus_on_click)
		if _window_focused and auto_f:
			DisplayServer.window_move_to_foreground()
	_sync_player_pause_state()
	_update_focus_banner()
	_refresh_hud_meta()


func is_world_preloading() -> bool:
	return _preloading_world


func save_current_world() -> bool:
	if not _initialized or delta_storage == null:
		return false
	var ok_chunks := delta_storage.save_dirty_chunks()
	var pos := player.global_position
	var ok_state := delta_storage.save_world_state({
		"seed": str(world_data.get("seed", "482917305")),
		"difficulty": player.difficulty,
		"player_hp": player.current_hp,
		"inventory": inventory.serialize() if inventory != null else [],
		"left_hand": inventory.get_left_hand() if inventory != null else {},
		"clothing_slots": inventory.serialize_clothing() if (inventory != null and inventory.has_method("serialize_clothing")) else {},
		"equipped_armor_id": inventory.equipped_armor_id if inventory != null else "",
		"player_position": [pos.x, pos.y, pos.z],
		"player_yaw": player.get_yaw(),
		"player_pitch": player.get_pitch(),
		"selected_hotbar_slot": player.selected_slot,
		"time_of_day": day_night.time_of_day,
		"day_count": day_night.day_count,
		"tide_phase": tide_cycle.phase_normalized
	})
	WorldStore.update_world_play_stats(
		str(world_data.get("id", "")),
		delta_storage.get_modified_chunk_count()
	)
	return ok_chunks and ok_state


func _process(delta: float) -> void:
	if not _initialized:
		return
	if _preloading_world:
		_preload_elapsed += delta
		var wall_sec := float(Time.get_ticks_msec() - _preload_start_ms) / 1000.0 if _preload_start_ms > 0 else _preload_elapsed
		var elapsed_sec := maxf(_preload_elapsed, wall_sec)
		_update_loading_overlay()
		if _is_region_load:
			var area := chunk_manager.get_local_area_progress(_preload_target_chunk, 1)
			if int(area["loaded"]) >= int(area["total"]) or elapsed_sec >= 3.0:
				_finish_world_preload()
		else:
			var pc := ChunkManager.world_to_chunk(player.global_position)
			var center_col_ok := chunk_manager.has_chunk_collision(pc.x, pc.y)
			var dt_ready := (_distant_terrain == null or _distant_terrain.is_ready() or elapsed_sec >= 15.0)
			var col_done := (chunk_manager._pending_collision_queue.is_empty() or (center_col_ok and elapsed_sec >= 12.0))
			if (chunk_manager.is_preload_complete() and center_col_ok and dt_ready and col_done) or elapsed_sec >= 25.0:
				_finish_world_preload()
		return
	if _is_paused:
		return
	if _ft_ring.size() != FT_RING_CAP:
		_ft_ring.resize(FT_RING_CAP)
	if delta > 0.0001 and delta < 1.0:
		_ft_ring[_ft_ring_idx] = delta
		_ft_ring_idx = (_ft_ring_idx + 1) % FT_RING_CAP
		if _ft_ring_count < FT_RING_CAP:
			_ft_ring_count += 1
	HollowMaterials.poll_async_biome_maps()
	_world_anim_time += delta
	HollowMaterials.set_anim_time(_world_anim_time)
	if day_night != null:
		day_night.set_sky_anim_time(_world_anim_time)
	_mask_sync_timer += delta
	var force_mask := (_mask_sync_timer >= 0.25) or (chunk_manager != null and chunk_manager.is_mask_dirty())
	if force_mask:
		_mask_sync_timer = 0.0
	_update_distant_ocean(force_mask)
	_struct_vis_timer += delta
	if _struct_vis_timer >= 0.10:
		_struct_vis_timer = 0.0
		var ws_vis := get_node_or_null("WorldStructures") as WorldStructures
		if ws_vis != null:
			ws_vis.update_visibility(player.global_position, _get_structure_visibility_radius_m())
	_update_underwater_mood()
	if weather_system != null and day_night != null:
		if weather_system._transition_t < 1.0 or weather_system._lightning_flash > 0.001:
			var p_live: Dictionary = weather_system.get_state_params()
			day_night.set_weather_modifiers(
				float(p_live["sun_energy_mult"]),
				float(p_live["fog_density_mult"]),
				float(p_live["ambient_mult"]),
				p_live["sky_tint"]
			)
			var cp_live := weather_system.get_sky_cloud_params()
			day_night.set_sky_weather_profile(
				float(cp_live["cloud_fair"]),
				float(cp_live["cloud_normal"]),
				float(cp_live["cloud_storm"]),
				float(cp_live["cloud_density"]),
				float(cp_live["wind_strength"]),
				float(cp_live["lightning_flash"])
			)
	_update_compass_bar()
	_step_hollow_ash_footprints()
	_step_structures_and_interactions(delta)
	_step_world_drops_and_build_ghost(delta)
	_hud_timer += delta
	if _hud_timer >= 0.25:
		_hud_timer = 0.0
		_refresh_hud_meta()

	if not _is_paused:
		_autosave_timer += delta
		if _autosave_timer >= AUTOSAVE_INTERVAL:
			_autosave_timer = 0.0
			save_current_world()


func spawn_world_drops(drops: Array, world_pos: Vector3) -> void:
	if world_drops_root == null or drops.is_empty():
		return
	for i in drops.size():
		var d: Dictionary = drops[i]
		var iid := str(d.get("id", ""))
		var cnt := int(d.get("count", 0))
		if cnt <= 0 or not ItemCatalog.has_item(iid):
			continue
		var drop_node := WorldItemDrop.new()
		var ang := float(i) * 1.9 + randf() * 0.6
		var vel := Vector3(cos(ang) * 1.45, 3.1 + randf() * 0.6, sin(ang) * 1.45)
		world_drops_root.add_child(drop_node)
		drop_node.setup(iid, cnt, world_pos + Vector3(cos(ang) * 0.18, 0.12, sin(ang) * 0.18), vel)
		_world_drops.append(drop_node)


func _on_drop_slot(slot_idx: int) -> bool:
	if inventory == null or player == null:
		return false
	var sl := inventory.get_slot(slot_idx)
	if sl.is_empty():
		return false
	var iid := str(sl["id"])
	if not inventory.remove_from_slot(slot_idx, 1):
		return false
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var drop_pos := player.global_position + Vector3(0.0, 1.15, 0.0) + fwd * 1.35
	var drop_node := WorldItemDrop.new()
	world_drops_root.add_child(drop_node)
	drop_node.setup(iid, 1, drop_pos, fwd * 2.8 + Vector3(0.0, 2.2, 0.0))
	_world_drops.append(drop_node)
	if world_hud != null:
		world_hud.show_status_toast("Abgelegt (3D-Drop): %s" % ItemCatalog.get_item_name(iid), 1.8)
	return true


func _on_build_mode_from_inventory() -> void:
	_close_inventory()
	if build_ghost != null:
		build_ghost.set_build_mode(true)


func _step_world_drops_and_build_ghost(delta: float) -> void:
	if player == null:
		return
	var gen := chunk_manager.generator if chunk_manager != null else null
	if build_ghost != null and not _is_paused:
		var look_dir := -player.global_transform.basis.z
		if player._camera != null:
			look_dir = -player._camera.global_transform.basis.z
		build_ghost.update_preview(player.global_position, look_dir, gen)
	if _world_drops.is_empty():
		return
	var i := _world_drops.size() - 1
	while i >= 0:
		var dn := _world_drops[i]
		if dn == null or not is_instance_valid(dn):
			_world_drops.remove_at(i)
		elif dn.step_drop(delta, player.global_position, gen):
			var added := inventory.add_item(dn.item_id, dn.count) if inventory != null else dn.count
			if added > 0 and world_hud != null:
				world_hud.show_status_toast("Aufgesammelt: +%d %s" % [added, ItemCatalog.get_item_name(dn.item_id)], 1.6)
			dn.queue_free()
			_world_drops.remove_at(i)
		i -= 1


func _step_hollow_ash_footprints() -> void:
	if _ash_footprints_root == null or player == null or chunk_manager == null or chunk_manager.generator == null:
		return
	if _is_paused or _console_open or _inventory_open or _trade_open or player.is_dead or player.fly_mode or player.is_swimming:
		return
	var ppos := player.global_position
	if ppos.y > -15.0:
		return
	if not player.is_on_floor():
		return
	if _last_ash_step_pos != Vector3.INF and ppos.distance_squared_to(_last_ash_step_pos) < 0.95 * 0.95:
		return
	var pc := ChunkManager.world_to_chunk(ppos)
	var regions: Array[Dictionary] = chunk_manager.generator.get_planned_underground_regions_in_chunk(pc.x, pc.y)
	var in_feuer_wald := false
	for reg in regions:
		if str(reg.get("poi_kind", "")) == "hollow_feuer_wald":
			var c: Vector3 = reg.get("center", Vector3.ZERO)
			var rx := float(reg.get("rx", 20.0))
			var rz := float(reg.get("rz", 20.0))
			var min_y := float(reg.get("min_y", -999.0))
			var max_y := float(reg.get("max_y", 999.0))
			if ppos.y >= min_y and ppos.y <= max_y:
				var nx := (ppos.x - c.x) / maxf(1.0, rx)
				var nz := (ppos.z - c.z) / maxf(1.0, rz)
				if nx * nx + nz * nz <= 1.05:
					in_feuer_wald = true
					break
	if not in_feuer_wald:
		return
	_last_ash_step_pos = ppos
	var fp: MeshInstance3D = null
	if _ash_footprints.size() < 48:
		fp = MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.44)
		fp.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.05, 0.04, 0.04, 0.72)
		mat.roughness = 0.98
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		fp.material_override = mat
		fp.rotation.x = -PI * 0.5
		fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ash_footprints_root.add_child(fp)
		_ash_footprints.append(fp)
	else:
		fp = _ash_footprints[_ash_fp_idx]
		_ash_fp_idx = (_ash_fp_idx + 1) % _ash_footprints.size()
	var side_off := 0.14 if ((_ash_fp_idx % 2) == 0) else -0.14
	var yaw := player.get_yaw()
	var right_v := Vector3(cos(yaw), 0.0, -sin(yaw))
	fp.global_position = Vector3(ppos.x, ppos.y + 0.03, ppos.z) + right_v * side_off
	fp.rotation = Vector3(-PI * 0.5, yaw, 0.0)


func _force_dismount_boat() -> void:
	if _active_boat != null and is_instance_valid(_active_boat):
		_active_boat.dismount()
	_active_boat = null


func _resolve_world_interactable(ws_l: WorldStructures) -> Dictionary:
	# Step 5: Einheitliche Fokus-Prioritaet (Fadenkreuz-Raycast ZUERST, danach Distanz/Blick-Fallback).
	# Verhindert, dass das Etagenbett den Schrank daneben ueberlagert oder die Dorfbank als "Geschuetzt" geblockt wird!
	if player == null:
		return {}
	var ppos := player.global_position
	var cam_orig := player.get_camera_origin()
	var cam_fwd := player.get_camera_forward()
	var aimed_col := player.get_aimed_collider()
	var aimed_pos := player.get_aimed_hit_pos()
	var aimed_dist := aimed_pos.distance_to(ppos)

	# 1) Exakter Fadenkreuz-Treffer (<= 3.8 m Reichweite)
	if aimed_col != null and aimed_dist <= 3.8:
		if aimed_col.has_meta("interactable_seat"):
			var entries_v: Variant = aimed_col.get_meta("seat_entries", null)
			var chosen_seat: Dictionary = {}
			if entries_v is Array and not (entries_v as Array).is_empty():
				var best_sd := INF
				for sv in (entries_v as Array):
					if sv is Dictionary:
						var sd_d: Dictionary = sv
						if str(sd_d.get("occupied_by", "")) != "":
							continue
						var d := (sd_d.get("pos", Vector3.ZERO) as Vector3).distance_to(aimed_pos)
						if d < best_sd:
							best_sd = d
							chosen_seat = sd_d
				if chosen_seat.is_empty():
					chosen_seat = (entries_v as Array)[0] as Dictionary
			elif ws_l != null:
				chosen_seat = ws_l.find_nearest_seat(aimed_pos, 2.2)
			if not chosen_seat.is_empty():
				return {"kind": "seat", "seat": chosen_seat, "aimed": true}
		if aimed_col.has_meta("interactable_container"):
			var c_entry: Dictionary = aimed_col.get_meta("container_entry", {})
			if not c_entry.is_empty():
				var is_cab := (str(c_entry.get("container_type", "")) == "schrank")
				if is_cab or not bool(c_entry.get("opened", false)):
					return {"kind": "chest", "chest": c_entry, "aimed": true}
		if aimed_col.has_meta("interactable_bed") and ws_l != null:
			var b_hit := ws_l.find_nearest_bed(aimed_pos, 2.4)
			if not b_hit.is_empty():
				return {"kind": "bed", "bed": b_hit, "aimed": true}
		if aimed_col.has_meta("interactable_well"):
			var w_entry: Dictionary = aimed_col.get_meta("well_entry", {})
			if not w_entry.is_empty():
				return {"kind": "well", "well": w_entry, "aimed": true}
		if aimed_col.has_meta("village_resident"):
			var vr = aimed_col.get_meta("village_resident")
			if vr is VillageResident and is_instance_valid(vr) and not (vr as VillageResident).is_dead:
				return {"kind": "resident", "resident": vr, "aimed": true}
		if aimed_col is Node:
			var anc: Node = (aimed_col as Node).get_parent()
			for _d in 4:
				if anc == null:
					break
				if anc is BuildingDoor:
					return {"kind": "door", "door": anc, "aimed": true}
				anc = anc.get_parent()

	# 2) Fallback nach Distanz + Blickrichtung
	var near_res: VillageResident = fauna_manager.find_nearest_resident(ppos, 3.2) if fauna_manager != null else null
	var near_door: BuildingDoor = ws_l.find_nearest_building_door(ppos, 3.4, cam_orig, cam_fwd) if ws_l != null else null
	var near_chest: Dictionary = ws_l.find_nearest_village_chest(ppos, 3.2, cam_orig, cam_fwd) if ws_l != null else {}
	var near_well: Dictionary = ws_l.find_nearest_village_well(ppos, 3.6) if ws_l != null else {}
	var near_seat: Dictionary = ws_l.find_nearest_seat(ppos, 2.6, cam_orig, cam_fwd) if ws_l != null else {}
	var near_bed: Dictionary = ws_l.find_nearest_bed(ppos, 2.8, cam_orig, cam_fwd) if ws_l != null else {}

	var best_kind := ""
	var best_dist := INF
	if near_res != null:
		var d_r := near_res.global_position.distance_to(ppos)
		if d_r < best_dist:
			best_dist = d_r
			best_kind = "resident"
	if near_door != null:
		var d_d := near_door.get_interact_world_pos().distance_to(ppos)
		if d_d < best_dist:
			best_dist = d_d
			best_kind = "door"
	if not near_chest.is_empty():
		var d_c := WorldStructures.get_container_world_pos(near_chest).distance_to(ppos)
		if d_c < best_dist:
			best_dist = d_c
			best_kind = "chest"
	if not near_well.is_empty():
		var wp_check: Vector3 = near_well.get("pos", Vector3.ZERO) as Vector3
		var wn_check := near_well.get("node", null) as Node3D
		if wn_check != null and is_instance_valid(wn_check) and wn_check.is_inside_tree():
			wp_check = wn_check.global_position
		var d_w := wp_check.distance_to(ppos)
		if d_w < best_dist:
			best_dist = d_w
			best_kind = "well"
	if not near_seat.is_empty():
		var d_s := (near_seat.get("pos", Vector3.ZERO) as Vector3).distance_to(ppos)
		if d_s < best_dist:
			best_dist = d_s
			best_kind = "seat"
	if not near_bed.is_empty():
		var d_b := (near_bed.get("pos", Vector3.ZERO) as Vector3).distance_to(ppos)
		if d_b < best_dist:
			best_dist = d_b
			best_kind = "bed"
	return {
		"kind": best_kind,
		"resident": near_res,
		"door": near_door,
		"chest": near_chest,
		"well": near_well,
		"seat": near_seat,
		"bed": near_bed,
		"aimed": false,
	}


func _handle_container_inspect_key() -> bool:
	if player == null or container_panel == null or inventory == null:
		return false
	var ws_l := get_node_or_null("WorldStructures") as WorldStructures
	if ws_l == null:
		return false
	var focus := _resolve_world_interactable(ws_l)
	if str(focus.get("kind", "")) == "chest":
		var entry: Dictionary = focus.get("chest", {}) as Dictionary
		if str(entry.get("container_type", "")) == "schrank":
			if not bool(entry.get("is_open", false)):
				ws_l.toggle_cabinet_doors(entry)
			_open_container_panel(entry)
			return true
	return false


func _handle_interact_key() -> bool:
	if player == null:
		return false
	if player.is_sitting:
		player.stand_up_from_seat()
		world_hud.show_status_toast("Aufgestanden.", 1.5)
		return true
	if player.is_on_ladder():
		player.dismount_ladder(false)
		world_hud.show_status_toast("Von der Schachtleiter gelöst.", 1.8)
		return true
	if build_ghost != null:
		var bg_res := build_ghost.advance_nearest_site(player.global_position, inventory, player.fly_mode)
		if bool(bg_res.get("handled", false)):
			return true
	var ws_l := get_node_or_null("WorldStructures") as WorldStructures
	var ppos := player.global_position
	var focus := _resolve_world_interactable(ws_l)
	var best_kind := str(focus.get("kind", ""))
	var near_res := focus.get("resident", null) as VillageResident
	var near_door := focus.get("door", null) as BuildingDoor
	var near_chest: Dictionary = focus.get("chest", {}) as Dictionary
	var near_well: Dictionary = focus.get("well", {}) as Dictionary
	var near_seat: Dictionary = focus.get("seat", {}) as Dictionary
	var near_bed: Dictionary = focus.get("bed", {}) as Dictionary

	if ws_l == null:
		if near_res != null:
			world_hud.show_status_toast(near_res.interact_talk(ppos), 4.0)
			return true
		return false
	if _active_boat != null and is_instance_valid(_active_boat):
		_force_dismount_boat()
		world_hud.show_status_toast("Vom Fischerboot ausgestiegen.", 1.8)
		return true
	var ab_cp := ws_l.get_abandoned_bunker_console_pos()
	if ab_cp != Vector3.ZERO and ppos.distance_to(ab_cp) <= 3.4:
		var kc_res := ws_l.try_loot_abandoned_bunker_keycard(inventory)
		if bool(kc_res.get("handled", false)):
			world_hud.show_status_toast(str(kc_res.get("message", "")), 3.4)
			return true
	var has_kc := inventory != null and inventory.count_item("bunker_keycard") > 0
	var b_int := ws_l.try_interact_underground_bunker(ppos, has_kc)
	if bool(b_int.get("handled", false)):
		world_hud.show_status_toast(str(b_int.get("message", "")), 3.4 if bool(b_int.get("alarm", false)) else 2.6)
		return true
	if player != null and player.has_method("try_cook_at_aimed_station"):
		var cook_msg: String = str(player.try_cook_at_aimed_station())
		if not cook_msg.is_empty():
			world_hud.show_status_toast(cook_msg, 3.0)
			return true
	if best_kind == "well":
		var w_res := ws_l.interact_village_well(near_well, inventory)
		var w_msg := str(w_res.get("message", ""))
		if not w_msg.is_empty():
			world_hud.show_status_toast(w_msg, 3.0)
		return true
	if best_kind == "bed":
		if day_night != null:
			var next_day := day_night.day_count + (1 if day_night.time_of_day >= (6.5 / 24.0) else 0)
			day_night.set_time_state(6.5 / 24.0, next_day)
			ws_l.update_day_night_lights(day_night.time_of_day)
			if fauna_manager != null:
				fauna_manager.set_time_of_day(day_night.time_of_day)
		player.restore_stamina_after_sleep()
		var bed_lbl := str(near_bed.get("label", "Bett"))
		world_hud.show_status_toast("Ausgeruht im %s · Guten Morgen (06:30, Ausdauer voll)." % bed_lbl, 3.2)
		return true
	if best_kind == "seat":
		var s_lbl := str(near_seat.get("label", "Bank"))
		player.sit_on_seat(near_seat.get("pos", ppos) as Vector3, float(near_seat.get("yaw_deg", 0.0)), s_lbl)
		world_hud.show_status_toast("Auf %s gesetzt · [E] oder Bewegung zum Aufstehen" % s_lbl, 2.4)
		return true
	if best_kind == "chest":
		var c_msg := ws_l.open_village_chest(near_chest, inventory)
		if not c_msg.is_empty():
			world_hud.show_status_toast(c_msg, 3.4)
		return true
	if best_kind == "door" and near_door != null:
		var opened := near_door.toggle()
		world_hud.show_status_toast("%s %s." % [near_door.door_label, "geöffnet" if opened else "geschlossen"], 2.0)
		return true
	if best_kind == "resident" and near_res != null:
		if near_res.is_trader():
			var t_chk := near_res.can_trade_now()
			if bool(t_chk.get("ok", false)):
				_open_trade_panel(near_res)
			else:
				world_hud.show_status_toast(str(t_chk.get("reason", near_res.interact_talk(ppos))), 4.0)
		else:
			world_hud.show_status_toast(near_res.interact_talk(ppos), 4.0)
		return true
	if fauna_manager != null:
		var npc := fauna_manager.find_nearest_interactable_npc(ppos, 4.5)
		if npc != null:
			if npc.behavior == "friendly_npc":
				world_hud.show_status_toast("%s: „Hüte dich vor wilden Tieren — crafte Heilverbände mit [I]!“" % npc.label, 3.6)
				return true
			elif npc.behavior == "tameable_pack":
				if npc.is_tamed:
					world_hud.show_status_toast("Dein treuer Husky freut sich und folgt dir.", 2.2)
				elif inventory != null and inventory.remove_item("rohes_fleisch", 1):
					npc.is_tamed = true
					world_hud.show_status_toast("Husky gefüttert und gezähmt! Er begleitet dich ab sofort.", 3.0)
				else:
					world_hud.show_status_toast("Husky: Gib ihm 1× Rohes Fleisch zum Zähmen.", 2.5)
				return true
	var near_shaft := ws_l.find_nearest_shaft_interact(ppos, 2.0)
	var near_ladder := ws_l.find_nearest_shaft_ladder(ppos, 2.3)
	if not near_shaft.is_empty() or not near_ladder.is_empty():
		var d_shaft := INF
		if not near_shaft.is_empty():
			d_shaft = ws_l.get_nearest_shaft_lever_dist(near_shaft, ppos)
		var d_lad := INF
		if not near_ladder.is_empty():
			var lx := float(near_ladder.get("rung_x", 0.0))
			var lz := float(near_ladder.get("climb_z", 0.0))
			var ly := clampf(ppos.y, float(near_ladder.get("min_y", 0.0)), float(near_ladder.get("max_y", 0.0)) + 0.3)
			d_lad = Vector3(lx, ly, lz).distance_to(ppos)
		if d_shaft <= d_lad and not near_shaft.is_empty():
			var s_msg := ws_l.interact_shaft(near_shaft, player)
			if not s_msg.is_empty():
				world_hud.show_status_toast(s_msg, 2.8)
			return true
		elif not near_ladder.is_empty():
			player.mount_ladder(near_ladder)
			world_hud.show_status_toast("Schachtleiter aktiv · W/Leertaste hoch · S/Strg runter · E lösen", 2.8)
			return true
	var boat := ws_l.find_nearest_boat(ppos, 5.2)
	if boat != null:
		if boat.toggle_board(player):
			_active_boat = boat
			world_hud.show_status_toast("Fischerboot aktiv · W/S/A/D fahren · E aussteigen", 2.8)
			return true
	return false


func _step_structures_and_interactions(delta: float) -> void:
	var ws_l := get_node_or_null("WorldStructures") as WorldStructures
	if ws_l == null or player == null:
		return
	ws_l.step_animations(delta)
	ws_l.step_shaft_lifts(delta, player)
	if fauna_manager != null and is_instance_valid(fauna_manager):
		ws_l.step_npc_door_autoclose(delta, fauna_manager.get_active_residents(), player.global_position)
		if fauna_manager.has_method("step_village_alarms"):
			var day_len := float(DayNightCycle.DAY_CYCLE_SECONDS)
			var day_delta := (delta / maxf(1.0, day_len)) if (day_night == null or not day_night.paused) else 0.0
			fauna_manager.step_village_alarms(delta, day_delta)
	if day_night != null:
		ws_l.update_day_night_lights(day_night.time_of_day)
		if fauna_manager != null:
			fauna_manager.set_time_of_day(day_night.time_of_day)
	var fwd_in := 0.0
	var turn_in := 0.0
	if _active_boat != null and is_instance_valid(_active_boat) and not _is_paused and not _console_open and not _inventory_open and not _trade_open and not _container_open and not player.is_dead:
		if Input.is_action_pressed("move_forward") or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): fwd_in += 1.0
		if Input.is_action_pressed("move_back") or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): fwd_in -= 1.0
		if Input.is_action_pressed("move_right") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): turn_in += 1.0
		if Input.is_action_pressed("move_left") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): turn_in -= 1.0
	var live_wl := tide_cycle.get_water_level() if tide_cycle != null else float(TerrainGenerator.SEA_LEVEL)
	for b in ws_l.boats:
		if is_instance_valid(b):
			if b == _active_boat:
				b.step_boat(delta, fwd_in, turn_in, chunk_manager.generator, live_wl)
			else:
				b.step_boat(delta, 0.0, 0.0, chunk_manager.generator, live_wl)
	if world_hud != null and not _is_paused and not _console_open and not _inventory_open and not _trade_open and not _container_open:
		_interact_prompt_timer += delta
		var instant_mode := (_active_boat != null and is_instance_valid(_active_boat)) or player.is_sitting or player.is_on_ladder()
		if not instant_mode and _interact_prompt_timer < 0.10:
			return
		_interact_prompt_timer = 0.0
		var interact_key_lbl := "E"
		var ss_i := get_node_or_null("/root/SettingsStore")
		if ss_i != null and ss_i.has_method("get_keybinding"):
			interact_key_lbl = SettingsStore.key_to_label(int(ss_i.get_keybinding("interact")))
		var prompt_str := ""
		if _active_boat != null and is_instance_valid(_active_boat):
			prompt_str = "Fischerboot  ·  W/S Gas  ·  A/D Lenken  ·  [%s] Aussteigen" % interact_key_lbl
		elif player.is_sitting:
			prompt_str = "%s  ·  [%s] oder Bewegung zum Aufstehen" % [player.get_seat_label(), interact_key_lbl]
		elif player.is_on_ladder():
			prompt_str = "%s  ·  Schachtleiter  ·  W/Leertaste Hoch  ·  S/Strg Runter  ·  [%s] Lösen" % [WorldStructures.SHAFT_LIFT_DISPLAY_NAME, interact_key_lbl]
		else:
			var swp := ws_l.get_active_bunker_switch_pos()
			if swp != Vector3.ZERO and player.global_position.distance_to(swp) <= 3.6:
				prompt_str = "[%s] Sicherheitssystem %s" % [interact_key_lbl, "deaktivieren (entriegeln)" if ws_l.is_active_bunker_locked() else "(bereits aus)"]
			elif ws_l.can_interact_vault_door(player.global_position, 4.5):
				if ws_l.is_active_bunker_locked():
					var has_kc := inventory != null and inventory.count_item("bunker_keycard") > 0
					if has_kc:
						prompt_str = "[%s] Tresortür mit Bunker-Schlüsselkarte öffnen" % interact_key_lbl
					else:
						prompt_str = "[%s] Tresortür (verschlossen · Stromschalter rechts / Schlüsselkarte)" % interact_key_lbl
				else:
					prompt_str = "[%s] Tresortür %s" % [interact_key_lbl, "schließen" if ws_l.is_vault_open() else "öffnen"]
			else:
				var ab_cp := ws_l.get_abandoned_bunker_console_pos()
				if ab_cp != Vector3.ZERO and player.global_position.distance_to(ab_cp) <= 3.4:
					prompt_str = "[%s] Technik-Konsole untersuchen (Notiz / Schlüsselkarte)" % interact_key_lbl
				else:
					var focus_p := _resolve_world_interactable(ws_l)
					var p_kind := str(focus_p.get("kind", ""))
					var near_res := focus_p.get("resident", null) as VillageResident
					var near_door := focus_p.get("door", null) as BuildingDoor
					var near_chest: Dictionary = focus_p.get("chest", {}) as Dictionary
					var near_seat: Dictionary = focus_p.get("seat", {}) as Dictionary
					var near_bed: Dictionary = focus_p.get("bed", {}) as Dictionary
					if p_kind == "well":
						prompt_str = "[%s] Dorfbrunnen · Quellwasser schöpfen" % interact_key_lbl
					elif p_kind == "bed":
						prompt_str = "[%s] %s · Schlafen (bis Morgen 06:30)" % [interact_key_lbl, str(near_bed.get("label", "Holzbett"))]
					elif p_kind == "seat":
						prompt_str = "[%s] %s · Hinsetzen" % [interact_key_lbl, str(near_seat.get("label", "Dorfbank"))]
					elif p_kind == "chest":
						var c_lbl := str(near_chest.get("label", "Dorf-Vorratstruhe"))
						if str(near_chest.get("container_type", "")) == "schrank":
							if bool(near_chest.get("is_open", false)):
								prompt_str = "[%s] %s schließen  ·  [F] Inhalt ansehen" % [interact_key_lbl, c_lbl]
							else:
								prompt_str = "[%s] %s öffnen" % [interact_key_lbl, c_lbl]
						else:
							prompt_str = "[%s] %s öffnen" % [interact_key_lbl, c_lbl]
					elif p_kind == "door" and near_door != null:
						prompt_str = "[%s] %s %s" % [interact_key_lbl, near_door.door_label, "schließen" if near_door.is_open else "öffnen"]
					elif p_kind == "resident" and near_res != null:
						if near_res.is_sleeping:
							prompt_str = "[%s] %s (schläft)" % [interact_key_lbl, near_res.display_name]
						elif near_res.is_fetching_water:
							prompt_str = "[%s] %s (holt Wasser am Brunnen)" % [interact_key_lbl, near_res.display_name]
						elif near_res.is_trader() and bool(near_res.can_trade_now().get("ok", false)):
							var t_act := "Alchemie & Handeln" if near_res.is_magic_caster() else "Handeln"
							prompt_str = "[%s] %s · %s" % [interact_key_lbl, near_res.display_name, t_act]
						else:
							prompt_str = "[%s] %s ansprechen" % [interact_key_lbl, near_res.display_name]
					else:
						var near_shaft := ws_l.find_nearest_shaft_interact(player.global_position, 2.0)
						var near_ladder := ws_l.find_nearest_shaft_ladder(player.global_position, 2.3)
						if not near_shaft.is_empty() or not near_ladder.is_empty():
							var d_shaft := INF
							if not near_shaft.is_empty():
								d_shaft = ws_l.get_nearest_shaft_lever_dist(near_shaft, player.global_position)
							var d_lad := INF
							if not near_ladder.is_empty():
								var lx := float(near_ladder.get("rung_x", 0.0))
								var lz := float(near_ladder.get("climb_z", 0.0))
								var ly := clampf(player.global_position.y, float(near_ladder.get("min_y", 0.0)), float(near_ladder.get("max_y", 0.0)) + 0.3)
								d_lad = Vector3(lx, ly, lz).distance_to(player.global_position)
							if d_shaft <= d_lad and not near_shaft.is_empty():
								prompt_str = "%s  ·  [%s] Aufzug-Hebel %s" % [WorldStructures.SHAFT_LIFT_DISPLAY_NAME, interact_key_lbl, "hochziehen (Korb hoch)" if bool(near_shaft.get("at_bottom", false)) else "runterziehen (Korb ab)"]
							elif not near_ladder.is_empty():
								prompt_str = "%s  ·  [%s] Schachtleiter benutzen" % [WorldStructures.SHAFT_LIFT_DISPLAY_NAME, interact_key_lbl]
						else:
							var near_boat := ws_l.find_nearest_boat(player.global_position, 5.2)
							if near_boat != null:
								prompt_str = "[%s] Fischerboot fahren" % interact_key_lbl
		if prompt_str.is_empty():
			var near_struct_lbl := ws_l.get_nearby_structure_name(player.global_position)
			if not near_struct_lbl.is_empty():
				prompt_str = near_struct_lbl
		if prompt_str.begins_with("[") and player != null and player._selection_ring != null:
			player._selection_ring.visible = false
		world_hud.set_interaction_prompt(prompt_str)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_current_world()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_window_focused = true
		var ss_in := get_node_or_null("/root/SettingsStore")
		if ss_in != null and ss_in.has_method("set_background_muted"):
			ss_in.set_background_muted(false)
		if _initialized and not _preloading_world and not _is_paused and not _console_open and not _inventory_open and not _trade_open and player != null and not player.is_dead:
			if get_viewport() != null:
				get_viewport().gui_release_focus()
			_sync_player_pause_state()
		_update_focus_banner()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_window_focused = false
		var ss_out := get_node_or_null("/root/SettingsStore")
		if ss_out != null and bool(ss_out.mute_on_focus_loss) and ss_out.has_method("set_background_muted"):
			ss_out.set_background_muted(true)
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var can_blur_pause := _initialized and not _preloading_world and not _is_paused and not _console_open and not _inventory_open and not _trade_open and player != null and not player.is_dead
		if ss_out != null and bool(ss_out.pause_on_focus_loss) and can_blur_pause:
			_open_pause()
		_update_focus_banner()


func _setup_distant_ocean() -> void:
	_distant_ocean = MeshInstance3D.new()
	_distant_ocean.name = "DistantOcean"
	var plane := PlaneMesh.new()
	plane.size = Vector2(4800.0, 4800.0)
	plane.subdivide_width = 96
	plane.subdivide_depth = 96
	_distant_ocean.mesh = plane
	_distant_ocean.material_override = HollowMaterials.get_distant_water_material()
	_distant_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_distant_ocean.sorting_offset = -200.0
	_distant_ocean.position = Vector3(0.0, float(TerrainGenerator.SEA_LEVEL) + 0.14, 0.0)
	add_child(_distant_ocean)


func _update_distant_ocean(sync_mask: bool = true) -> void:
	if _distant_ocean == null or player == null:
		return
	var px := floorf(player.global_position.x / 16.0) * 16.0
	var pz := floorf(player.global_position.z / 16.0) * 16.0
	var wy := float(TerrainGenerator.SEA_LEVEL) + tide_cycle.get_tide_offset() + 0.14
	_distant_ocean.position = Vector3(px, wy, pz)
	var mat := _distant_ocean.material_override as ShaderMaterial
	if chunk_manager != null:
		if sync_mask or _last_mask_info.is_empty():
			_last_mask_info = chunk_manager.sync_loaded_mask_texture()
			var mask_tex: Texture2D = _last_mask_info.get("texture", null)
			var mask_origin: Vector2 = _last_mask_info.get("origin", Vector2.ZERO)
			var mask_size: float = float(_last_mask_info.get("size", 128.0))
			if mat != null:
				mat.set_shader_parameter("u_ocean_center", Vector2(player.global_position.x, player.global_position.z))
				var inner_r := maxf(24.0, chunk_manager.get_loaded_min_radius_meters() - 6.0)
				mat.set_shader_parameter("u_ocean_inner_radius", inner_r)
				if mask_tex != null:
					mat.set_shader_parameter("u_use_chunk_mask", 1.0)
					mat.set_shader_parameter("u_loaded_chunk_mask", mask_tex)
					mat.set_shader_parameter("u_mask_origin_chunk", mask_origin)
					mat.set_shader_parameter("u_mask_size", mask_size)
			var dt_mat := HollowMaterials.get_distant_terrain_material()
			if dt_mat != null and mask_tex != null:
				dt_mat.set_shader_parameter("u_is_distant_terrain", 1.0)
				dt_mat.set_shader_parameter("u_loaded_chunk_mask", mask_tex)
				dt_mat.set_shader_parameter("u_mask_origin_chunk", mask_origin)
				dt_mat.set_shader_parameter("u_mask_size", mask_size)
				dt_mat.set_shader_parameter("u_distant_center", Vector2(player.global_position.x, player.global_position.z))
				dt_mat.set_shader_parameter("u_distant_max_radius", DistantTerrain.MAX_RADIUS_M - 12.0)
	if _distant_terrain != null and is_instance_valid(_distant_terrain):
		var vel_xz := Vector3(player.velocity.x, 0.0, player.velocity.z)
		var lead_dir := Vector3.ZERO
		if player.fly_mode and vel_xz.length_squared() > 4.0:
			lead_dir = vel_xz.normalized()
		else:
			var cf := player.get_camera_forward()
			lead_dir = Vector3(cf.x, 0.0, cf.z)
		_distant_terrain.update_player_position(player.global_position, lead_dir)
	if chunk_manager != null and chunk_manager.generator != null:
		HollowMaterials.update_biome_maps(chunk_manager.generator, player.global_position, false)


func _update_underwater_mood() -> void:
	if day_night == null or player == null or chunk_manager == null or chunk_manager.generator == null:
		return
	var water_lvl := float(TerrainGenerator.SEA_LEVEL) + tide_cycle.get_tide_offset()
	var eye := player.get_eye_position()
	var eye_cell := Vector2i(int(floor(eye.x)), int(floor(eye.z)))
	if eye_cell != _last_uw_cell:
		_last_uw_cell = eye_cell
		_last_uw_sy = int(chunk_manager.generator.get_column_info(eye_cell.x, eye_cell.y)["surface_y"])
	var cave_pool := chunk_manager.generator.get_cave_water_info_at(eye)
	var in_cave_pool := bool(cave_pool.get("submerged", false))
	var surf_submerged := (eye.y < water_lvl - 0.05) and (float(_last_uw_sy) < water_lvl + 0.2) and (eye.y >= float(_last_uw_sy) - 2.2)
	var submerged := in_cave_pool or surf_submerged
	var sub_depth := (float(cave_pool.get("pool_y", eye.y)) - eye.y) if in_cave_pool else maxf(0.0, water_lvl - eye.y)
	var cur_layer := UndergroundLayerSystem.get_layer_id_at(eye.y, float(_last_uw_sy))
	var is_ug_cave := (eye.y < float(_last_uw_sy) - 5.5)
	if _distant_ocean != null and is_instance_valid(_distant_ocean):
		_distant_ocean.visible = not is_ug_cave
	# Tiefer Untergrund: Oberflaechen-DistantTerrain, Sonne, Oberflaechen-Chunks, Doerfer & Oberflaechen-NPCs ausblenden!
	var is_deep_ug := is_ug_cave and (eye.y < float(_last_uw_sy) - 9.0)
	if is_deep_ug:
		var h_ent := chunk_manager.generator.get_hollow_entrance_pos()
		var s_sh := chunk_manager.generator.get_surface_shaft_pos()
		var eye2 := Vector2(eye.x, eye.z)
		if eye2.distance_squared_to(Vector2(h_ent.x, h_ent.z)) < 26.0 * 26.0 and eye.y > float(_last_uw_sy) - 18.0:
			is_deep_ug = false
		elif s_sh != Vector3.ZERO and eye2.distance_squared_to(Vector2(s_sh.x, s_sh.z)) < 14.0 * 14.0 and eye.y > float(_last_uw_sy) - 24.0:
			is_deep_ug = false
	if is_deep_ug != _deep_underground_occluded:
		_deep_underground_occluded = is_deep_ug
		if _distant_terrain != null and is_instance_valid(_distant_terrain):
			_distant_terrain.visible = not is_deep_ug
		if sun_moon_light != null and is_instance_valid(sun_moon_light):
			sun_moon_light.visible = not is_deep_ug
		if chunk_manager.has_method("set_underground_occlusion"):
			chunk_manager.set_underground_occlusion(is_deep_ug)
		var ws_ug := get_node_or_null("WorldStructures") as WorldStructures
		if ws_ug != null:
			ws_ug.set_underground_mode(is_deep_ug)
		if fauna_manager != null:
			fauna_manager.set_underground_mode(is_deep_ug)
	day_night.set_underwater(submerged, sub_depth)
	day_night.set_underground_layer(cur_layer, is_ug_cave and not submerged)
	if world_hud != null:
		var warn := player.active_hazard_warning
		var kind := player.active_hazard_kind
		var ws_l := get_node_or_null("WorldStructures") as WorldStructures
		if warn.is_empty() and ws_l != null and ws_l.is_active_bunker_alarm_active():
			if player.global_position.distance_to(ws_l.get_vault_door_pos()) <= 24.0:
				warn = "BUNKER-ALARM AKTIV! Stromschalter im Nebenraum rechts deaktivieren."
				kind = "danger"
		if warn.is_empty() and player.fly_mode and chunk_manager.sample_density_world(player.get_eye_position()) > 0.25:
			warn = "Im massiven Fels (Flugmodus) — nutze Höhleneingang, Schacht oder Bunker"
			kind = "info"
		world_hud.set_hazard_warning(warn, kind)


func _on_tide_changed(_water_level: float, _label: String) -> void:
	if chunk_manager != null:
		chunk_manager.set_water_level_offset(tide_cycle.get_tide_offset())
	_update_distant_ocean(true)


func _on_weather_changed(state_name: String) -> void:
	if weather_system == null or day_night == null:
		return
	var p: Dictionary = weather_system.get_state_params(state_name)
	var cp := weather_system.get_sky_cloud_params()
	day_night.set_weather_modifiers(
		float(p["sun_energy_mult"]),
		float(p["fog_density_mult"]),
		float(p["ambient_mult"]),
		p["sky_tint"]
	)
	day_night.set_sky_weather_profile(
		float(cp["cloud_fair"]),
		float(cp["cloud_normal"]),
		float(cp["cloud_storm"]),
		float(cp["cloud_density"]),
		float(cp["wind_strength"]),
		float(cp["lightning_flash"])
	)


func _apply_performance_preset(preset_override: String = "") -> void:
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	var ss := get_node_or_null("/root/SettingsStore")
	var preset := preset_override if not preset_override.is_empty() else (str(ss.performance_preset) if ss != null else "Hoch")
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var vp := get_viewport()
	var lod_thresh := 1.25
	match preset:
		"Mittel":
			env.ssil_enabled = false
			env.ssr_enabled = false
			env.volumetric_fog_enabled = false
			env.ssao_radius = 1.1
			env.ssao_intensity = 1.35
			lod_thresh = 2.0
		"Ultra":
			env.ssil_enabled = true
			env.ssil_radius = 6.0
			env.ssil_intensity = 0.90
			env.ssr_enabled = true
			env.ssr_max_steps = 48
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0016
			env.volumetric_fog_length = 180.0
			env.ssao_radius = 1.6
			env.ssao_intensity = 1.85
			lod_thresh = 0.75
		_:
			env.ssil_enabled = true
			env.ssil_radius = 3.0
			env.ssil_intensity = 0.72
			env.ssr_enabled = true
			env.ssr_max_steps = 12
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0014
			env.volumetric_fog_length = 96.0
			env.ssao_radius = 1.35
			env.ssao_intensity = 1.65
			lod_thresh = 1.25

	var use_ssao: bool = true if ss == null else bool(ss.ssao_enabled)
	env.ssao_enabled = use_ssao

	var bright: float = 1.0 if ss == null else clampf(float(ss.brightness), 0.75, 1.35)
	env.adjustment_enabled = true
	env.adjustment_brightness = bright

	var use_override := not preset_override.is_empty()
	if sun_moon_light != null:
		sun_moon_light.directional_shadow_blend_splits = true
		sun_moon_light.directional_shadow_fade_start = 0.72
		var sq: String = preset if (use_override or ss == null) else str(ss.shadow_quality)
		match sq:
			"Niedrig":
				sun_moon_light.directional_shadow_max_distance = 70.0
				sun_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun_moon_light.directional_shadow_split_1 = 0.25
			"Mittel":
				sun_moon_light.directional_shadow_max_distance = 110.0
				sun_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun_moon_light.directional_shadow_split_1 = 0.24
			"Ultra":
				sun_moon_light.directional_shadow_max_distance = 220.0
				sun_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				sun_moon_light.directional_shadow_split_1 = 0.08
				sun_moon_light.directional_shadow_split_2 = 0.22
				sun_moon_light.directional_shadow_split_3 = 0.48
			_:
				# Hoch: 2-Split-Kaskade ueber volle 160 m (halbiert Shadow-Draw-Calls bei hoeherer Nah-Texeldichte!)
				sun_moon_light.directional_shadow_max_distance = 160.0
				sun_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun_moon_light.directional_shadow_split_1 = 0.22

	if vp != null:
		var ms: int = (0 if preset == "Mittel" else 2) if (use_override or ss == null) else int(ss.msaa_level)
		match ms:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
			4:
				vp.msaa_3d = Viewport.MSAA_4X
			_:
				vp.msaa_3d = Viewport.MSAA_2X
		vp.mesh_lod_threshold = lod_thresh
		vp.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
		vp.texture_mipmap_bias = -0.35
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if ms >= 2 else Viewport.SCREEN_SPACE_AA_FXAA


func _get_structure_visibility_radius_m() -> float:
	if chunk_manager != null:
		return maxf(480.0, float(chunk_manager.target_render_distance + ChunkManager.KEEP_VISIBLE_MARGIN) * float(ChunkManager.CHUNK_SIZE) + 128.0)
	return 512.0


func _apply_performance_tuning() -> void:
	if world_env == null or world_env.environment == null:
		return
	_apply_performance_preset()
	var ss := get_node_or_null("/root/SettingsStore")
	if player != null and player.has_method("apply_settings_from_store"):
		player.apply_settings_from_store()
	if world_hud != null and world_hud.has_method("apply_hud_settings") and ss != null:
		world_hud.apply_hud_settings(ss)
	var r := chunk_manager.target_render_distance
	day_night.base_fog_density = clampf(0.52 / maxf(240.0, float(r) * 48.0), 0.00046, 0.00088)
	if weather_system != null:
		_on_weather_changed(weather_system.current_weather)
	var ws_vis := get_node_or_null("WorldStructures") as WorldStructures
	if ws_vis != null and player != null:
		ws_vis.update_visibility(player.global_position, _get_structure_visibility_radius_m())
	_update_focus_banner()


func _update_compass_bar() -> void:
	if chunk_manager.generator == null or world_hud == null:
		return
	var ppos := player.global_position
	var pc := ChunkManager.world_to_chunk(ppos)
	if pc != _last_compass_chunk:
		_last_compass_chunk = pc
		_cached_nearest_gigant = chunk_manager.generator.gigant_mountain.find_nearest(pc, 2)
	var nearest := _cached_nearest_gigant
	var has_g := not nearest.is_empty()
	var g_bearing := 0.0
	var g_dist := 0
	if has_g:
		var gc: Vector2i = nearest["chunk"]
		var m_wx := float(nearest.get("center_wx", float(gc.x * 16 + 8)))
		var m_wz := float(nearest.get("center_wz", float(gc.y * 16 + 8)))
		var gdx := m_wx - ppos.x
		var gdz := m_wz - ppos.z
		g_bearing = atan2(gdx, -gdz)
		g_dist = int(round(sqrt(gdx * gdx + gdz * gdz)))
	var hpos := chunk_manager.generator.get_hollow_entrance_pos()
	var hdx := hpos.x - ppos.x
	var hdz := hpos.z - ppos.z
	var h_bearing := atan2(hdx, -hdz)
	var h_dist := int(round(sqrt(hdx * hdx + hdz * hdz)))
	var extra_pois: Array = []
	var bpos := chunk_manager.generator.get_surface_bunker_entry_pos()
	if bpos != Vector3.ZERO:
		var bdx := bpos.x - ppos.x
		var bdz := bpos.z - ppos.z
		var bd := sqrt(bdx * bdx + bdz * bdz)
		if bd <= 320.0:
			extra_pois.append({"label": "Bunker", "bearing": atan2(bdx, -bdz), "dist_m": int(round(bd)), "color": Color("#FF9E40")})
	var spos := chunk_manager.generator.get_surface_shaft_pos()
	if spos != Vector3.ZERO:
		var sdx := spos.x - ppos.x
		var sdz := spos.z - ppos.z
		var sd := sqrt(sdx * sdx + sdz * sdz)
		if sd <= 320.0:
			extra_pois.append({"label": WorldStructures.SHAFT_LIFT_DISPLAY_NAME, "bearing": atan2(sdx, -sdz), "dist_m": int(round(sd)), "color": Color("#64B5F6")})
	world_hud.update_compass(player.get_yaw(), has_g, g_bearing, g_dist, h_bearing, h_dist, extra_pois)


func get_perf_snapshot() -> Dictionary:
	var fps := float(Engine.get_frames_per_second())
	var low1_fps := fps
	if _ft_ring_count >= 5:
		var vals: Array[float] = []
		vals.resize(_ft_ring_count)
		for i in _ft_ring_count:
			vals[i] = _ft_ring[i]
		vals.sort()
		var idx99 := mini(_ft_ring_count - 1, int(floor(float(_ft_ring_count - 1) * 0.99)))
		var p99_dt := maxf(0.0001, vals[idx99])
		low1_fps = 1.0 / p99_dt
	var cm_perf: Dictionary = chunk_manager.get_perf_telemetry() if chunk_manager != null else {}
	var commit_last_ms := float(cm_perf.get("last_budget_usec", 0)) / 1000.0
	var commit_avg_ms := float(cm_perf.get("avg_budget_usec", 0.0)) / 1000.0
	var commit_peak_ms := float(cm_perf.get("peak_budget_usec", 0)) / 1000.0
	var ring_a_ready := _distant_terrain != null and is_instance_valid(_distant_terrain) and _distant_terrain.is_ready()
	var ring_b_ready := _distant_terrain != null and is_instance_valid(_distant_terrain) and _distant_terrain.is_far_ring_ready()
	var ring_a_v := _distant_terrain.get_vertex_count() if (_distant_terrain != null and is_instance_valid(_distant_terrain)) else 0
	var ring_b_v := _distant_terrain.get_far_ring_vertex_count() if (_distant_terrain != null and is_instance_valid(_distant_terrain)) else 0
	var horiz_status := ("A+B" if ring_b_ready else "A") if ring_a_ready else "laedt"
	var draw_calls := int(round(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var static_mem_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / (1024.0 * 1024.0)
	return {
		"fps": fps,
		"fps_1pct_low": low1_fps,
		"draw_calls": draw_calls,
		"commit_last_ms": commit_last_ms,
		"commit_avg_ms": commit_avg_ms,
		"commit_peak_ms": commit_peak_ms,
		"region_batches": int(cm_perf.get("region_batches", 0)),
		"loaded_chunks": int(cm_perf.get("loaded_chunks", 0)),
		"visible_chunks": int(cm_perf.get("visible_chunks", 0)),
		"pending_chunks": int(cm_perf.get("pending_chunks", 0)),
		"inflight_jobs": int(cm_perf.get("inflight_jobs", 0)),
		"horizon_status": horiz_status,
		"ring_a_verts": ring_a_v,
		"ring_b_verts": ring_b_v,
		"static_mem_mb": static_mem_mb,
	}


func _count_active_omni_lights(node: Node) -> int:
	var cnt := 0
	if node is OmniLight3D and (node as OmniLight3D).is_visible_in_tree():
		cnt += 1
	for ch in node.get_children():
		cnt += _count_active_omni_lights(ch)
	return cnt


func _refresh_hud_meta() -> void:
	var c := ChunkManager.world_to_chunk(player.global_position)
	var ss := get_node_or_null("/root/SettingsStore")
	var preset_lbl := str(ss.performance_preset) if ss != null else "Hoch"
	if chunk_manager.override_render_distance > 0:
		preset_lbl = "Sichtweite"
	var biome_lbl := ""
	if chunk_manager.generator != null:
		var info := chunk_manager.generator.get_column_info(int(floor(player.global_position.x)), int(floor(player.global_position.z)))
		var bid := int(info["biome"])
		var sy := float(info["surface_y"])
		var eye_y := player.get_eye_position().y
		var depth_m := maxf(0.0, sy - eye_y)
		var l_id := UndergroundLayerSystem.get_layer_id_at(eye_y, sy)
		if depth_m >= 6.0 and l_id != "oberboden":
			var l_prof := UndergroundLayerSystem.get_layer_visual_profile(l_id)
			var l_name := str(l_prof.get("display_name", l_id))
			var ct_hud := chunk_manager.generator.get_cave_type_at(player.global_position.x, eye_y, player.global_position.z)
			if l_id == "hollow":
				biome_lbl = "Ebene: Hollow (-%d m)" % int(round(depth_m))
			elif l_id == "kristalltiefe":
				biome_lbl = "Ebene: Kristalltiefe (-%d m)" % int(round(depth_m))
			elif ct_hud == "orvex":
				biome_lbl = "Ebene: %s · Orvex (-%d m)" % [l_name, int(round(depth_m))]
			elif ct_hud == "feuerhoehle":
				biome_lbl = "Ebene: %s · Feuerhöhle (-%d m)" % [l_name, int(round(depth_m))]
			else:
				biome_lbl = "Ebene: %s (-%d m)" % [l_name, int(round(depth_m))]
		else:
			biome_lbl = TerrainGenerator.get_biome_name(bid)
	world_hud.update_meta(
		day_night.day_count,
		day_night.get_time_string(),
		day_night.get_period_label(),
		c,
		int(floor(player.global_position.y)),
		preset_lbl,
		chunk_manager.target_render_distance,
		biome_lbl,
		player.fly_mode,
		player.get_game_mode_badge()
	)
	if debug_overlay != null and debug_overlay.visible:
		var w_lbl := weather_system.get_weather_summary() if weather_system != null else "Klar"
		var v_positions: Array[Vector3] = []
		var ws_m := get_node_or_null("WorldStructures") as WorldStructures
		if ws_m != null:
			for pm in ws_m.village_plaza_meta:
				v_positions.append(pm.get("center", Vector3.ZERO) as Vector3)
		var perf_snap := get_perf_snapshot()
		debug_overlay.update_state(
			chunk_manager.generator,
			c,
			tide_cycle.get_water_level(),
			tide_cycle.get_tide_label(),
			chunk_manager.get_loaded_chunk_count(),
			chunk_manager.get_pending_count(),
			preset_lbl,
			chunk_manager.target_render_distance,
			player.global_position,
			tide_cycle.time_scale,
			w_lbl,
			player.rotation.y,
			v_positions,
			chunk_manager.get_stream_layer_mode_name(),
			perf_snap
		)
	if world_hud != null and chunk_manager != null:
		var sp := chunk_manager.get_streaming_progress()
		world_hud.update_streaming_progress(
			bool(sp["active"]),
			int(sp["loaded"]),
			int(sp["total"]),
			float(sp["percent"]),
			"Umgebung wird geladen…"
		)
	_update_compass_bar()


func _on_block_modified() -> void:
	_refresh_hud_meta()


func _sync_player_pause_state() -> void:
	var should_pause := _preloading_world or _is_paused or _console_open or _inventory_open or _trade_open or _container_open or (player != null and player.is_dead)
	if not should_pause:
		if dev_console != null and dev_console.visible:
			dev_console.close_console()
		if inventory_panel != null and inventory_panel.visible:
			inventory_panel.close_panel()
		if trade_panel != null and trade_panel.visible:
			trade_panel.close_panel()
		if container_panel != null and container_panel.visible:
			container_panel.close_panel()
		if pause_menu != null and pause_menu.visible:
			pause_menu.close_menu()
		if settings_dialog != null and settings_dialog.visible:
			settings_dialog.close_dialog()
		if loading_overlay != null and loading_overlay.visible:
			loading_overlay.visible = false
			loading_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if get_viewport() != null:
			get_viewport().gui_release_focus()
	if player != null:
		player.set_paused(should_pause)
	if world_hud != null:
		world_hud.visible = (not _preloading_world) and (not _is_paused)
	_update_focus_banner()


func _toggle_pause() -> void:
	if _preloading_world or player.is_dead:
		return
	if _console_open:
		_close_console()
		return
	if _container_open:
		_close_container_panel()
		return
	if _trade_open:
		_close_trade_panel()
		return
	if _inventory_open:
		_close_inventory()
		return
	if settings_dialog.visible:
		settings_dialog.close_dialog()
		return
	if _is_paused:
		_resume_game()
	else:
		_open_pause()


func _toggle_inventory() -> void:
	if _preloading_world or _is_paused or player.is_dead:
		return
	if _container_open:
		_close_container_panel()
	if _trade_open:
		_close_trade_panel()
	if _inventory_open:
		_close_inventory()
	else:
		_open_inventory()


func _open_inventory() -> void:
	if _console_open:
		_console_open = false
		if dev_console != null:
			dev_console.close_console()
	if _container_open:
		_close_container_panel()
	if _trade_open:
		_close_trade_panel()
	_inventory_open = true
	if inventory_panel != null:
		inventory_panel.open_panel()
	_sync_player_pause_state()


func _close_inventory() -> void:
	_inventory_open = false
	if inventory_panel != null:
		inventory_panel.close_panel()
	_sync_player_pause_state()


func _open_container_panel(entry: Dictionary) -> void:
	if entry.is_empty() or container_panel == null or inventory == null:
		return
	if _console_open:
		_console_open = false
		if dev_console != null:
			dev_console.close_console()
	if _inventory_open:
		_inventory_open = false
		if inventory_panel != null:
			inventory_panel.close_panel()
	if _trade_open:
		_close_trade_panel()
	_active_container_entry = entry
	_container_open = true
	var cid := str(entry.get("container_id", "schrank"))
	var clbl := str(entry.get("label", "Holzschrank"))
	var cslots := int(entry.get("slot_count", ContainerInventoryPanel.default_slots_for_type(str(entry.get("container_type", "schrank")))))
	var items_arr: Array = entry.get("slots", []) as Array
	container_panel.open_container(cid, clbl, cslots, items_arr, inventory)
	_sync_player_pause_state()


func _close_container_panel() -> void:
	_container_open = false
	_active_container_entry = {}
	if container_panel != null and container_panel.visible:
		container_panel.close_panel()
	_sync_player_pause_state()


func _on_container_changed(cid: String, new_slots: Array) -> void:
	var ws_l := get_node_or_null("WorldStructures") as WorldStructures
	if ws_l != null and ws_l.has_method("update_cabinet_slots"):
		ws_l.update_cabinet_slots(cid, new_slots)
	if world_hud != null and world_hud.has_method("refresh_hotbar"):
		world_hud.refresh_hotbar()


func _open_trade_panel(res: VillageResident) -> void:
	if res == null or not is_instance_valid(res) or trade_panel == null or inventory == null:
		return
	if _console_open:
		_console_open = false
		if dev_console != null:
			dev_console.close_console()
	if _container_open:
		_close_container_panel()
	if _inventory_open:
		_inventory_open = false
		if inventory_panel != null:
			inventory_panel.close_panel()
	_active_trader = res
	res.set_trading_paused(true)
	_trade_open = true
	trade_panel.open_for_resident(res, inventory)
	_sync_player_pause_state()


func _close_trade_panel() -> void:
	_trade_open = false
	if trade_panel != null:
		trade_panel.close_panel()
	if _active_trader != null and is_instance_valid(_active_trader):
		_active_trader.set_trading_paused(false)
		_active_trader.trigger_pending_water_refill_if_needed()
	_active_trader = null
	_sync_player_pause_state()


func _on_trade_executed(res: Dictionary) -> void:
	var msg := str(res.get("message", ""))
	if not msg.is_empty() and world_hud != null:
		world_hud.show_status_toast(msg, 3.0 if bool(res.get("water_depleted", false)) else 2.2)
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.refresh()


func _on_consume_slot(slot_idx: int) -> void:
	if inventory == null or player == null:
		return
	var slot_id := inventory.get_slot_item_id(slot_idx)
	var need_hp := ItemCatalog.get_heal_amount(slot_id) > 0.0 and player.current_hp < PlayerController.MAX_HP
	var need_st := ItemCatalog.get_stamina_amount(slot_id) > 0.0 and player.stamina < PlayerController.MAX_STAMINA
	if not need_hp and not need_st:
		if ItemCatalog.get_stamina_amount(slot_id) > 0.0:
			world_hud.show_status_toast("Du hast bereits volle 10/10 LP und volle Ausdauer.", 1.8)
		else:
			world_hud.show_status_toast("Du hast bereits volle 10/10 LP.", 1.8)
		return
	var res := inventory.consume_slot(slot_idx)
	if bool(res.get("ok", false)):
		var gained := player.heal(float(res.get("heal", 0.0)))
		var st_gained := player.restore_stamina(float(res.get("stamina", 0.0)))
		var parts: Array[String] = []
		if gained > 0.0:
			parts.append("+%.1f LP" % gained)
		if st_gained > 0.0:
			parts.append("+%d Ausdauer" % int(round(st_gained)))
		world_hud.show_status_toast("%s genutzt (%s)" % [str(res["name"]), " · ".join(parts) if not parts.is_empty() else "erfrischt"], 2.2)
		if inventory_panel != null and inventory_panel.visible:
			inventory_panel.refresh()


func _on_craft_recipe(recipe_id: String) -> void:
	if inventory == null:
		return
	var res := inventory.craft(recipe_id)
	if bool(res.get("ok", false)):
		world_hud.show_status_toast("Hergestellt: %s (×%d)" % [str(res["name"]), int(res["output_qty"])], 2.4)
	else:
		world_hud.show_status_toast(str(res.get("reason", "Herstellung nicht möglich.")), 2.2)
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.refresh()


func _on_creature_attacked_player(damage: float, source_label: String, knockback_dir: Vector3) -> void:
	if player != null and not player.is_dead:
		if not DifficultyRules.are_mobs_hostile(player.difficulty):
			return
		player.apply_damage(damage, source_label, knockback_dir)


func _on_player_damaged(amount: float, source_label: String) -> void:
	if world_hud != null:
		world_hud.trigger_damage_flash()
		world_hud.show_status_toast("-%.1f LP (%s)" % [amount, source_label if not source_label.is_empty() else "Schaden"], 1.8)


func _on_player_died(cause: String) -> void:
	_force_dismount_boat()
	_inventory_open = false
	if inventory_panel != null:
		inventory_panel.close_panel()
	if _container_open:
		_close_container_panel()
	if _trade_open:
		_close_trade_panel()
	_console_open = false
	if dev_console != null:
		dev_console.close_console()
	day_night.paused = true
	tide_cycle.paused = true
	_sync_player_pause_state()
	if world_hud != null:
		world_hud.show_death_screen(cause)


func _respawn_player() -> void:
	_force_dismount_boat()
	var sp := chunk_manager.generator.find_spawn_position() if chunk_manager.generator != null else Vector3(0.0, 72.0, 0.0)
	sp = _ensure_safe_spawn_position(sp, chunk_manager.generator, delta_storage)
	chunk_manager.ensure_chunk_collision_sync(ChunkManager.world_to_chunk(sp))
	player.respawn_at(sp)
	chunk_manager.update_player_position(sp)
	if world_hud != null:
		world_hud.hide_death_screen()
		world_hud.show_status_toast("Wiederbelebt am Startpunkt (10/10 LP)", 2.5)
	day_night.paused = false
	tide_cycle.paused = false
	_sync_player_pause_state()
	_refresh_hud_meta()


func _set_world_simulation_paused(p: bool) -> void:
	if day_night != null:
		day_night.paused = p
	if tide_cycle != null:
		tide_cycle.paused = p
	if chunk_manager != null:
		chunk_manager.set_paused(p)
	if _distant_terrain != null and is_instance_valid(_distant_terrain):
		_distant_terrain.set_paused(p)
	if weather_system != null:
		weather_system.set_paused(p)
	if fauna_manager != null:
		fauna_manager.set_paused(p)
	if get_tree() != null:
		get_tree().paused = p


func _open_pause() -> void:
	if _console_open:
		_console_open = false
		if dev_console != null:
			dev_console.close_console()
	if _inventory_open:
		_inventory_open = false
		if inventory_panel != null:
			inventory_panel.close_panel()
	if _container_open:
		_container_open = false
		_active_container_entry = {}
		if container_panel != null:
			container_panel.close_panel()
	if _trade_open:
		_trade_open = false
		if trade_panel != null:
			trade_panel.close_panel()
		if _active_trader != null and is_instance_valid(_active_trader):
			_active_trader.set_trading_paused(false)
			_active_trader = null
	_is_paused = true
	_set_world_simulation_paused(true)
	_sync_player_pause_state()
	pause_menu.open_menu(
		str(world_data.get("seed", "482917305")),
		delta_storage.get_total_delta_blocks() if delta_storage != null else 0,
		delta_storage.get_modified_chunk_count() if delta_storage != null else 0
	)


func _resume_game() -> void:
	_is_paused = false
	settings_dialog.close_dialog()
	pause_menu.close_menu()
	_set_world_simulation_paused(false)
	_sync_player_pause_state()


func _on_save_clicked() -> void:
	if world_hud != null:
		world_hud.show_status_toast("Welt wird gespeichert…", 1.2)
	save_current_world()
	if world_hud != null:
		world_hud.show_status_toast("Welt gespeichert", 2.2)
	pause_menu.show_saved_feedback(
		delta_storage.get_total_delta_blocks(),
		delta_storage.get_modified_chunk_count()
	)


func _save_and_return_to_menu() -> void:
	if world_hud != null:
		world_hud.show_status_toast("Welt wird gespeichert…", 1.5)
	save_current_world()
	_set_world_simulation_paused(false)
	chunk_manager.shutdown()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")


func _sample_density_with_delta(pt: Vector3, gen: TerrainGenerator, ds: DeltaStorage) -> float:
	var wx := int(floor(pt.x))
	var wy := int(floor(pt.y))
	var wz := int(floor(pt.z))
	if wy <= int(TerrainGenerator.WORLD_BEDROCK_Y):
		return 10.0
	if wy >= TerrainGenerator.CHUNK_HEIGHT - 2:
		return -10.0
	if ds != null:
		var cx := int(floor(float(wx) / float(TerrainGenerator.CHUNK_SIZE)))
		var cz := int(floor(float(wz) / float(TerrainGenerator.CHUNK_SIZE)))
		var lx := posmod(wx, TerrainGenerator.CHUNK_SIZE)
		var lz := posmod(wz, TerrainGenerator.CHUNK_SIZE)
		var l_idx := TerrainGenerator.local_index(lx, wy, lz)
		var d := ds.get_block_delta(cx, cz, l_idx)
		if d >= 0:
			return -2.2 if d == BlockRegistry.AIR else 2.2
	return gen.sample_density(pt.x, pt.y, pt.z)


func _ensure_safe_spawn_position(pos: Vector3, gen: TerrainGenerator, ds: DeltaStorage) -> Vector3:
	if gen == null:
		return pos
	if pos.y < float(TerrainGenerator.WORLD_MIN_Y) + 4.0 or pos.y > 248.0:
		return gen.find_spawn_position()
	var d_feet := _sample_density_with_delta(pos + Vector3(0.0, 0.25, 0.0), gen, ds)
	var d_chest := _sample_density_with_delta(pos + Vector3(0.0, 0.95, 0.0), gen, ds)
	if d_feet > 0.45 and d_chest > 0.45:
		var info := gen.get_column_info(int(floor(pos.x)), int(floor(pos.z)))
		var sy := int(info["surface_y"])
		if sy >= TerrainGenerator.SEA_LEVEL + 2:
			var air_d := _sample_density_with_delta(Vector3(pos.x, float(sy) + 1.4, pos.z), gen, ds)
			if air_d < -0.1:
				return Vector3(pos.x, float(sy) + 1.25, pos.z)
		return gen.find_spawn_position()
	return pos


func rescue_player_to_surface() -> Vector3:
	_force_dismount_boat()
	if chunk_manager == null or chunk_manager.generator == null:
		return player.global_position
	var gen := chunk_manager.generator
	var px := player.global_position.x
	var pz := player.global_position.z
	var ent := gen.get_hollow_entrance_pos()
	var dx := px - ent.x
	var dz := pz - ent.z
	var sy := int(gen.get_column_info(int(floor(px)), int(floor(pz)))["surface_y"])
	var target: Vector3
	if (dx * dx + dz * dz) > 16.0 * 16.0 and sy >= TerrainGenerator.SEA_LEVEL + 2:
		target = Vector3(px, float(sy) + 1.5, pz)
		if gen.sample_density(target.x, target.y + 0.5, target.z) >= -0.1:
			target = gen.find_spawn_position()
	else:
		target = gen.find_spawn_position()
	var tc := ChunkManager.world_to_chunk(target)
	chunk_manager.ensure_chunk_collision_sync(tc)
	player.global_position = target
	player.velocity = Vector3.ZERO
	chunk_manager.update_player_position(target)
	if _console_open:
		_close_console()
	if _inventory_open:
		_close_inventory()
	if _container_open:
		_close_container_panel()
	if _trade_open:
		_close_trade_panel()
	if _is_paused:
		_resume_game()
	else:
		_sync_player_pause_state()
	_refresh_hud_meta()
	return target


func _toggle_console() -> void:
	if _console_open:
		_close_console()
	else:
		if _inventory_open:
			_inventory_open = false
			if inventory_panel != null:
				inventory_panel.close_panel()
		if _container_open:
			_close_container_panel()
		if _trade_open:
			_close_trade_panel()
		if _is_paused:
			_is_paused = false
			settings_dialog.close_dialog()
			pause_menu.close_menu()
			_set_world_simulation_paused(false)
		_console_open = true
		if dev_console != null:
			dev_console.open_console()
		_sync_player_pause_state()


func _close_console() -> void:
	_console_open = false
	if dev_console != null:
		dev_console.close_console()
	_sync_player_pause_state()


func _on_tree_chopped(tree_info: Dictionary, fall_dir: Vector3) -> void:
	if fallen_trees_root == null:
		return
	var sp := str(tree_info.get("species", ""))
	if sp == "stump" or sp == "fallen_log" or sp == "root_cluster" or sp == "futuro_pylon":
		return
	var stump_mi := MeshInstance3D.new()
	stump_mi.mesh = HollowFoliage.get_tree_mesh("stump")
	stump_mi.position = tree_info["world_pos"]
	stump_mi.rotation.y = float(tree_info["yaw"])
	var sc: Vector3 = tree_info["scale"]
	stump_mi.scale = Vector3(sc.x, maxf(0.8, sc.y * 0.9), sc.z)
	var s_body := StaticBody3D.new()
	s_body.name = "StumpCollider"
	s_body.collision_layer = 1
	s_body.set_meta("harvestable_stump", true)
	s_body.set_meta("stump_hits", 0)
	s_body.set_meta("stump_node", stump_mi)
	var s_cs := CollisionShape3D.new()
	var s_cyl := CylinderShape3D.new()
	s_cyl.radius = 0.38
	s_cyl.height = 1.05
	s_cs.shape = s_cyl
	s_cs.position = Vector3(0.0, 0.55, 0.0)
	s_body.add_child(s_cs)
	stump_mi.add_child(s_body)
	fallen_trees_root.add_child(stump_mi)
	var ft := FallenTree.new()
	fallen_trees_root.add_child(ft)
	ft.setup(sp, tree_info["world_pos"], tree_info["scale"], float(tree_info["yaw"]), fall_dir, false, chunk_manager.generator)


func _log_con(msg: String) -> String:
	if dev_console != null:
		dev_console.append_log(msg)
	return msg


static func _normalize_de(txt: String) -> String:
	return txt.to_lower().replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")


func execute_console_command(cmd_line: String) -> String:
	var clean := cmd_line.strip_edges()
	if clean.is_empty():
		return ""
	if not clean.begins_with("/"):
		return _log_con("Hinweis: Jeder Befehl muss mit '/' beginnen. Tippe '/list' fuer alle Befehle.")
	var body := clean.substr(1).strip_edges()
	if body.is_empty():
		return _log_con("Tippe '/list' + Enter fuer die komplette Befehlsliste.")
	var parts := body.split(" ", false)
	var cmd := _normalize_de(str(parts[0]))
	match cmd:
		"list", "liste", "help", "hilfe":
			var lines: Array[String] = [
				"[b][color=#E6B86E]=== Umbrakar Befehlsliste (alle Befehle mit '/') ===[/color][/b]",
				"[color=#7CD6FF]Allgemein:[/color]  /list · /clear · /speichern · /position · /seed · /status · /perf",
				"[color=#7CD6FF]Spielmodus:[/color] /spielmodus <survival|kreativ|spectator> (oder /gamemode · F2 = Spectator)",
				"[color=#7CD6FF]Bewegung:[/color]   /fliegen [an|aus] · /tempo <4..120> · /kamera · /befreien · /teleport <x> <y> <z>",
				"[color=#7CD6FF]Umwelt:[/color]     /zeit <0..24|morgen|tag|mittag|nachmittag|abend|nacht|pause|weiter>",
				"            /wetter <liste|name> · /gezeiten [normal|flut|ebbe] · /sichtweite [8..48]",
				"[color=#7CD6FF]Welt/Orte:[/color]  /biom <name> · /biominfo · /ebene <name> · /dorf [list|biom] · /ort <hafen|steg|boot|mine|iglu|bunker|hollow> · /tuer",
				"[color=#7CD6FF]Objekte:[/color]    /faellen · /verrottung <mult> · /formen <heben|senken|glaetten|reset> [radius] [staerke]",
				"[color=#7CD6FF]Survival:[/color]   /tiere [liste|biom|<art>] · /inventar · /geben <item> [anzahl] · /rezepte · /heilen [n] · /schaden <n> · /schwierigkeit [stufe]",
				"[color=#7CD6FF]Kataloge:[/color]   /baeume · /steine · /erze · /schaetze · /vorgrath"
			]
			return _log_con("\n".join(lines))
		"spielmodus", "gamemode", "gm", "modus":
			if parts.size() < 2:
				return _log_con("Aktueller Spielmodus: %s · Nutzung: /spielmodus <survival|kreativ|spectator>" % player.get_game_mode_name())
			var m_arg := _normalize_de(str(parts[1]))
			if m_arg in ["kreativ", "creative", "1", "k", "c"]:
				player.set_game_mode(PlayerController.GameMode.CREATIVE)
				if world_hud != null:
					world_hud.refresh_hotbar()
				if inventory_panel != null and inventory_panel.visible:
					inventory_panel.refresh()
				_refresh_hud_meta()
				return _log_con("Spielmodus: Kreativ (unendliche Items, Kreativ-Katalog in [I], freies Bauen & Fliegen).")
			elif m_arg in ["spectator", "zuschauer", "2", "sp", "spec"]:
				player.set_game_mode(PlayerController.GameMode.SPECTATOR)
				if world_hud != null:
					world_hud.refresh_hotbar()
				if inventory_panel != null and inventory_panel.visible:
					inventory_panel.refresh()
				_refresh_hud_meta()
				return _log_con("Spielmodus: Spectator (freier Zuschauer-Flugmodus, wie Taste F2).")
			elif m_arg in ["survival", "ueberleben", "0", "s", "normal"]:
				player.set_game_mode(PlayerController.GameMode.SURVIVAL)
				if world_hud != null:
					world_hud.refresh_hotbar()
				if inventory_panel != null and inventory_panel.visible:
					inventory_panel.refresh()
				_refresh_hud_meta()
				return _log_con("Spielmodus: Survival (10 LP ohne Auto-Regen, normales Survival-Inventar wiederhergestellt).")
			return _log_con("Unbekannter Spielmodus '%s'. Erlaubt: survival | kreativ | spectator" % str(parts[1]))
		"ebene", "layer", "hoehle":
			if chunk_manager == null or chunk_manager.generator == null:
				return _log_con("Weltgenerator nicht verfuegbar.")
			if parts.size() < 2:
				return _log_con("Ebenen: oberboden | erdschicht | schachtkopf | minenschacht_foerderaufzug | bunkertuer | fels | teich | schacht | bunker_verlassen | tiefenfels | bunker_aktiv | orvex | kristalltiefe | kristallregen | hollow | lavagraben | feuerwald | feuerpilze")
			var arg_e := _normalize_de(str(parts[1]))
			var gen_e := chunk_manager.generator
			var ws_e := get_node_or_null("WorldStructures") as WorldStructures
			var dest_e := Vector3.ZERO
			var label_e := arg_e
			var ok_e := false
			var note_e := ""
			match arg_e:
				"oberboden", "oben", "surface":
					dest_e = gen_e.find_spawn_position()
					label_e = "Oberboden (Start)"
					ok_e = true
				"erdschicht", "erde":
					var ent_e := gen_e.get_hollow_entrance_pos()
					dest_e = ent_e + Vector3(-1.5, -2.5, 0.0)
					label_e = "Erdschicht (massiver Eingangsbereich)"
					ok_e = true
				"schachtkopf", "minenschacht_foerderaufzug", "foerderaufzug", "mineeingang", "mineneingang":
					dest_e = gen_e.get_surface_shaft_pos() + Vector3(4.5, 1.5, 0.0)
					label_e = "Minenschacht mit Förderaufzug (Zugang Fels -> Tiefenfels)"
					ok_e = true
				"bunkertuer", "bunkereingang":
					dest_e = gen_e.get_surface_bunker_entry_pos() + Vector3(0.0, 1.5, 5.5)
					label_e = "Oberboden · Bunkertür (Zugang verlassener Fels-Bunker)"
					ok_e = true
				"fels", "faust":
					var fa_e := gen_e.find_faust_cave(player.global_position.x, player.global_position.z, 600)
					ok_e = bool(fa_e.get("found", false))
					dest_e = fa_e.get("pos", Vector3.ZERO)
					label_e = "Fels (Faust-Höhle)"
				"teich", "wasser", "pool":
					var pref := "tiefenfels" if parts.size() >= 3 and _normalize_de(str(parts[2])).begins_with("tief") else "fels"
					var pl_e := gen_e.find_cave_water_pool(player.global_position.x, player.global_position.z, pref)
					ok_e = bool(pl_e.get("found", false))
					dest_e = pl_e.get("pos", Vector3.ZERO)
					label_e = "Höhlen-Teich (%s)" % str(pl_e.get("layer_id", pref))
				"schacht", "shaft":
					var sh_e := gen_e.find_shaft(player.global_position.x, player.global_position.z)
					ok_e = bool(sh_e.get("found", false))
					dest_e = sh_e.get("pos", Vector3.ZERO)
					label_e = "Schacht (%s)" % str(sh_e.get("shaft_kind", "schacht_mine"))
				"bunker_verlassen", "verlassen":
					if ws_e != null and ws_e.has_landmark("bunker_verlassen"):
						dest_e = ws_e.get_landmark("bunker_verlassen")
						label_e = "Verlassener Fels-Bunker (4 Räume)"
						ok_e = true
				"tiefenfels", "bunker_aktiv", "aktiv", "bunker":
					if ws_e != null and ws_e.has_landmark("bunker_aktiv"):
						dest_e = ws_e.get_landmark("bunker_aktiv")
						label_e = "Aktiver Tiefenfels-Bunker (%s)" % ws_e.get_active_bunker_purpose()
						ok_e = true
				"orvex":
					var ov_e := gen_e.find_orvex_cavern(player.global_position.x, player.global_position.z, 900)
					ok_e = bool(ov_e.get("found", false))
					dest_e = ov_e.get("pos", Vector3.ZERO)
					label_e = "Orvex-Kaverne"
				"kristalltiefe", "kristall":
					var kr_e := gen_e.find_crystal_depths_chamber(player.global_position.x, player.global_position.z, false)
					ok_e = bool(kr_e.get("found", false))
					dest_e = kr_e.get("pos", Vector3.ZERO)
					label_e = "Kristalltiefe"
				"kristallregen", "regen":
					var krr_e := gen_e.find_crystal_depths_chamber(player.global_position.x, player.global_position.z, true)
					ok_e = bool(krr_e.get("found", false))
					dest_e = krr_e.get("pos", Vector3.ZERO)
					label_e = "Kristalltiefe (Kristalltropfen-Regen)"
				"hollow", "lavagraben", "lava":
					var lg_e := gen_e.find_hollow_poi("lava_graben")
					ok_e = bool(lg_e.get("found", false))
					dest_e = lg_e.get("pos", Vector3.ZERO)
					label_e = "Hollow · Lava-Graben"
					note_e = " [Debug-Zugang: direktes Hin-Graben ist noch versiegelt]"
				"feuerwald", "wald":
					var fw_e := gen_e.find_hollow_poi("hollow_feuer_wald")
					ok_e = bool(fw_e.get("found", false))
					dest_e = fw_e.get("pos", Vector3.ZERO)
					label_e = "Hollow · Hängender Feuer-Wald"
					note_e = " [Debug-Zugang: direktes Hin-Graben ist noch versiegelt]"
				"feuerpilze", "pilze":
					var fp_e := gen_e.find_hollow_poi("feuerpilze_plattform")
					ok_e = bool(fp_e.get("found", false))
					dest_e = fp_e.get("pos", Vector3.ZERO)
					label_e = "Hollow · Begehbare Feuerpilze"
					note_e = " [Debug-Zugang: direktes Hin-Graben ist noch versiegelt]"
				_:
					return _log_con("Unbekannte Ebene '%s'. Tippe '/ebene' fuer alle Optionen." % arg_e)
			if not ok_e:
				return _log_con("Ort '%s' konnte nicht gefunden werden." % label_e)
			player.headlamp_enabled = (arg_e != "oberboden" and arg_e != "oben" and arg_e != "surface")
			if player._headlamp != null:
				player._headlamp.visible = player.headlamp_enabled
			return _teleport_player_with_load(dest_e, label_e) + note_e
		"clear", "leeren":
			if dev_console != null:
				dev_console.clear_log()
			return "Chatfenster geleert."
		"speichern", "save":
			var ok_s := save_current_world()
			return _log_con("Welt gespeichert (%s)." % ("OK" if ok_s else "Fehler"))
		"position", "pos", "wo":
			var pp := player.global_position
			var pc := ChunkManager.world_to_chunk(pp)
			var ci := chunk_manager.generator.get_column_info(int(floor(pp.x)), int(floor(pp.z))) if chunk_manager.generator != null else {}
			var mc := chunk_manager.generator.get_macro_cell_info(pp.x, pp.z) if chunk_manager.generator != null else {}
			var bname_p := TerrainGenerator.get_biome_name(int(ci.get("biome", 0))) if not ci.is_empty() else "-"
			var sz_p := str(mc.get("size_name", "-"))
			var sy_p := int(ci.get("surface_y", 0))
			var temp_p := float(ci.get("temperature_c", 0.0))
			return _log_con("Position: X=%.1f Y=%.1f Z=%.1f · Chunk (%d, %d) · Biom: %s (%s) · Boden Y=%d · Temp: %.1f °C" % [
				pp.x, pp.y, pp.z, pc.x, pc.y, bname_p, sz_p, sy_p, temp_p
			])
		"seed":
			var w_name := str(world_data.get("name", "Welt"))
			var w_seed := str(world_data.get("seed", "-"))
			var start_b := TerrainGenerator.get_biome_name(chunk_manager.generator.get_start_biome()) if chunk_manager.generator != null else "-"
			return _log_con("Welt: %s · Seed: %s · Startbiom: %s" % [w_name, w_seed, start_b])
		"status", "fps", "info":
			var fps := Engine.get_frames_per_second()
			var dt_txt := ("aktiv (%d V)" % _distant_terrain.get_vertex_count()) if (_distant_terrain != null and _distant_terrain.is_ready()) else "laedt"
			var ci_s := chunk_manager.generator.get_column_info(int(floor(player.global_position.x)), int(floor(player.global_position.z))) if chunk_manager.generator != null else {}
			var temp_s := float(ci_s.get("temperature_c", 0.0))
			var move_st := "Schwimmen" if player.is_swimming else ("Fliegen" if player.fly_mode else ("Eis" if player.is_on_ice else "Laufen"))
			return _log_con("Status: %d FPS · Chunks: %d/%d · Sichtweite: %d (%d m) · Fern-Terrain: %s · %s Tag %d · Wetter: %s · %.1f °C · %s" % [
				fps, chunk_manager.get_loaded_chunk_count(), chunk_manager.get_loaded_chunk_count() + chunk_manager.get_pending_count(),
				chunk_manager.target_render_distance, chunk_manager.target_render_distance * ChunkManager.CHUNK_SIZE,
				dt_txt, day_night.get_time_string(), day_night.day_count, weather_system.current_weather, temp_s, move_st
			])
		"perf", "benchmark", "telemetrie":
			var ps := get_perf_snapshot()
			var omni_cnt := _count_active_omni_lights(self)
			return _log_con(
				"Perf: %.0f FPS (1%%-Low %.0f) · Draws=%d · Commit(last/avg/peak)=%.2f/%.2f/%.2f ms · Batches=%d · Chunks=%d vis/%d load (%d pend, %d jobs) · Horizont=%s (A:%dV B:%dV) · OmniLights=%d · Mem=%.1f MB" % [
					float(ps["fps"]), float(ps["fps_1pct_low"]), int(ps["draw_calls"]),
					float(ps["commit_last_ms"]), float(ps["commit_avg_ms"]), float(ps["commit_peak_ms"]),
					int(ps["region_batches"]), int(ps["visible_chunks"]), int(ps["loaded_chunks"]),
					int(ps["pending_chunks"]), int(ps["inflight_jobs"]),
					str(ps["horizon_status"]), int(ps["ring_a_verts"]), int(ps["ring_b_verts"]),
					omni_cnt, float(ps["static_mem_mb"])
				]
			)
		"sichtweite", "viewdist":
			if parts.size() >= 2:
				var req_r := clampi(int(parts[1]), 8, 48)
				chunk_manager.set_render_distance_override(req_r)
				_apply_performance_tuning()
				_refresh_hud_meta()
				var vr_new := chunk_manager.get_prop_visibility_ranges()
				return _log_con("Sichtweite gesetzt: %d Chunks (%d m) | Baeume=%.0f m | Felsen=%.0f m | Fern-Terrain=%.0f m" % [
					req_r, req_r * ChunkManager.CHUNK_SIZE, float(vr_new["tree_end"]), float(vr_new["rock_end"]), DistantTerrain.MAX_RADIUS_M
				])
			var vr_cur := chunk_manager.get_prop_visibility_ranges()
			var dt_info := ("aktiv (%d Vertices)" % _distant_terrain.get_vertex_count()) if (_distant_terrain != null and _distant_terrain.is_ready()) else "laedt"
			return _log_con("Sichtweite: %d Chunks (%d m) | Baeume=%.0f m | Felsen=%.0f m | Boden=%.0f m | Fern-Terrain=%.0f m (%s) | Cache-Limit=%d" % [
				chunk_manager.target_render_distance,
				chunk_manager.target_render_distance * ChunkManager.CHUNK_SIZE,
				float(vr_cur["tree_end"]),
				float(vr_cur["rock_end"]),
				float(vr_cur["ground_end"]),
				DistantTerrain.MAX_RADIUS_M,
				dt_info,
				chunk_manager.get_max_cached_chunks()
			])
		"biominfo":
			if chunk_manager.generator == null:
				return _log_con("Generator nicht verfuegbar.")
			var mc := chunk_manager.generator.get_macro_cell_info(player.global_position.x, player.global_position.z)
			var b_cur := TerrainGenerator.get_biome_name(int(mc["biome"]))
			var b_start := TerrainGenerator.get_biome_name(chunk_manager.generator.get_start_biome())
			var prob_pct := TerrainGenerator.get_spawn_biome_probability() * 100.0
			return _log_con("Biom hier: %s · Groesse: %s (%d %%, max %d Doerfer) · Startbiom dieser Welt: %s (1/%d = %.2f %%)" % [
				b_cur, str(mc["size_name"]), int(mc["size_share_percent"]), int(mc["max_villages"]),
				b_start, TerrainGenerator.SPAWN_BIOMES.size(), prob_pct
			])
		"tuer", "door", "tresortuer":
			var ws_d := get_node_or_null("WorldStructures") as WorldStructures
			if ws_d == null:
				return _log_con("WorldStructures nicht verfuegbar.")
			var opened := ws_d.toggle_vault_door()
			return _log_con("Tresortuer: %s" % ("GEOEFFNET (-95°)" if opened else "GESCHLOSSEN (0°)"))
		"ort":
			if parts.size() < 2:
				return _log_con("Nutzung: /ort <hafen|steg|boot|mine|iglu|bunker|tresor|hollow>")
			var target_ort := _normalize_de(str(parts[1]))
			if target_ort == "hollow":
				if chunk_manager.generator == null:
					return _log_con("Generator nicht verfuegbar.")
				var hp := chunk_manager.generator.get_hollow_entrance_pos() + Vector3(0.0, 2.0, 0.0)
				return _teleport_player_with_load(hp, "Hollow-Eingang")
			if target_ort == "bunker":
				target_ort = "tresor"
			return execute_console_command("/" + target_ort)
		"dorf", "mine", "iglu", "tresor", "bunker", "hafen", "steg", "boot":
			var ws_l := get_node_or_null("WorldStructures") as WorldStructures
			if ws_l == null:
				return _log_con("WorldStructures nicht verfuegbar.")
			var key := "tresor" if cmd == "bunker" else cmd
			if cmd == "dorf" and parts.size() >= 2:
				var arg_d := _normalize_de(str(parts[1]))
				if arg_d == "list" or arg_d == "liste":
					var entries: Array[String] = []
					for vk in ws_l.get_village_keys():
						var meta: Dictionary = ws_l.village_metadata.get(vk, {})
						if meta.is_empty():
							entries.append(vk)
						else:
							entries.append("%s (%s, max %d)" % [vk, str(meta.get("size_name", "Klein")), int(meta.get("max_villages", 1))])
					return _log_con("Doerfer (%d): %s" % [ws_l.village_count, ", ".join(entries)])
				key = "dorf_" + arg_d
				if not ws_l.has_landmark(key):
					for vk in ws_l.get_village_keys():
						if vk.contains(arg_d):
							key = vk
							break
			if not ws_l.has_landmark(key):
				return _log_con("Ort '%s' nicht gefunden. (/dorf list)" % key)
			var dest_l := ws_l.get_landmark(key)
			return _teleport_player_with_load(dest_l, key)
		"kamera", "cam":
			player.toggle_camera_mode()
			return _log_con("Kamera: %s (Taste V)" % ("3rd-Person" if player.third_person else "1st-Person"))
		"fliegen", "fly":
			if parts.size() >= 2:
				var arg := _normalize_de(str(parts[1]))
				if arg == "on" or arg == "1" or arg == "an":
					player.set_fly_mode(true)
				elif arg == "off" or arg == "0" or arg == "aus":
					player.set_fly_mode(false)
				else:
					player.toggle_fly_mode()
			else:
				player.toggle_fly_mode()
			_refresh_hud_meta()
			return _log_con("Flugmodus: %s (Tempo %.0f)" % ["AN" if player.fly_mode else "AUS", player.fly_speed])
		"tempo", "speed":
			if parts.size() >= 2:
				player.fly_speed = clampf(float(parts[1]), 4.0, 120.0)
				return _log_con("Flugtempo gesetzt auf %.1f m/s" % player.fly_speed)
			return _log_con("Aktuelles Flugtempo: %.1f m/s" % player.fly_speed)
		"befreien", "spawn", "retten":
			var sp := rescue_player_to_surface()
			return _log_con("Befreit zur Oberflaeche: %.1f, %.1f, %.1f" % [sp.x, sp.y, sp.z])
		"teleport", "tp":
			if parts.size() < 4:
				return _log_con("Nutzung: /teleport <x> <y> <z>")
			_force_dismount_boat()
			var target := Vector3(float(parts[1]), float(parts[2]), float(parts[3]))
			var prev_c := ChunkManager.world_to_chunk(player.global_position)
			var next_c := ChunkManager.world_to_chunk(target)
			chunk_manager.ensure_chunk_collision_sync(next_c)
			player.global_position = target
			player.velocity = Vector3.ZERO
			chunk_manager.update_player_position(target)
			var tp_msg := _log_con("Teleportiert nach %.1f, %.1f, %.1f" % [target.x, target.y, target.z])
			if _console_open:
				_close_console()
			if absi(next_c.x - prev_c.x) > 2 or absi(next_c.y - prev_c.y) > 2:
				_begin_region_load("Region wird geladen…", target)
			_refresh_hud_meta()
			return tp_msg
		"biom", "biome":
			if parts.size() < 2 or chunk_manager.generator == null:
				return _log_con("Biome: meer, glimmer, futuro, glimmerstrand, ascheforst, aschensaum, buchenwald, fichtenwald, frosttundra, bergwiese, steppe, strand, wiesen, berg, gigant, sandgebirge, zwergenwald, faust, orvex, feuerhoehle")
			var bname := _normalize_de(str(parts[1]))
			var target_id := -1
			if bname.begins_with("meer") or bname.begins_with("ozean") or bname.begins_with("ocean"): target_id = TerrainGenerator.BIOME_OCEAN
			elif bname.begins_with("glimmers") or bname.begins_with("kris"): target_id = TerrainGenerator.BIOME_CRYSTAL_SHORE
			elif bname.begins_with("glim"): target_id = TerrainGenerator.BIOME_GLIMMER
			elif bname.begins_with("fut"): target_id = TerrainGenerator.BIOME_FUTURO
			elif bname.begins_with("aschens"): target_id = TerrainGenerator.BIOME_ASH_BORDER
			elif bname.begins_with("asch"): target_id = TerrainGenerator.BIOME_ASH_FOREST
			elif bname.begins_with("buch"): target_id = TerrainGenerator.BIOME_BEECH_FOREST
			elif bname.begins_with("fich"): target_id = TerrainGenerator.BIOME_FOREST
			elif bname.begins_with("frost") or bname.begins_with("tund") or bname.begins_with("eis"): target_id = TerrainGenerator.BIOME_FROST_TUNDRA
			elif bname.begins_with("bergw"): target_id = TerrainGenerator.BIOME_ALPINE_MEADOW
			elif bname.begins_with("step"): target_id = TerrainGenerator.BIOME_STEPPE
			elif bname.begins_with("str"): target_id = TerrainGenerator.BIOME_SHORE
			elif bname.begins_with("wie") or bname.begins_with("pla"): target_id = TerrainGenerator.BIOME_PLAINS
			elif bname.begins_with("sand"): target_id = TerrainGenerator.BIOME_SAND_MOUNTAIN
			elif bname.begins_with("zwer"): target_id = TerrainGenerator.BIOME_DWARF_FOREST
			elif bname.begins_with("faus"): target_id = TerrainGenerator.BIOME_FAUST_CAVE
			elif bname.begins_with("orv"): target_id = TerrainGenerator.BIOME_ORVEX_CAVERN
			elif bname.begins_with("berg") or bname.begins_with("geb"): target_id = TerrainGenerator.BIOME_MOUNTAIN
			elif bname.begins_with("gig"): target_id = TerrainGenerator.BIOME_GIGANT
			elif bname.begins_with("feu") or bname.begins_with("lava"): target_id = TerrainGenerator.BIOME_FIRE_CAVE
			if target_id < 0:
				return _log_con("Unbekanntes Biom: %s" % bname)
			var dest := Vector3.ZERO
			var found := false
			if target_id == TerrainGenerator.BIOME_FIRE_CAVE:
				var fc_res := chunk_manager.generator.find_fire_cave_chamber(player.global_position.x, player.global_position.z, 900)
				found = bool(fc_res.get("found", false))
				dest = fc_res.get("pos", Vector3.ZERO)
			elif target_id == TerrainGenerator.BIOME_FAUST_CAVE:
				var fa_res := chunk_manager.generator.find_faust_cave(player.global_position.x, player.global_position.z, 600)
				found = bool(fa_res.get("found", false))
				dest = fa_res.get("pos", Vector3.ZERO)
			elif target_id == TerrainGenerator.BIOME_ORVEX_CAVERN:
				var ov_res := chunk_manager.generator.find_orvex_cavern(player.global_position.x, player.global_position.z, 900)
				found = bool(ov_res.get("found", false))
				dest = ov_res.get("pos", Vector3.ZERO)
			elif target_id == TerrainGenerator.BIOME_GIGANT:
				var near_g := chunk_manager.generator.gigant_mountain.find_nearest(ChunkManager.world_to_chunk(player.global_position), 3)
				if not near_g.is_empty():
					var gwx := float(near_g.get("center_wx", 0.0))
					var gwz := float(near_g.get("center_wz", 0.0))
					var gsy := int(chunk_manager.generator.get_column_info(int(round(gwx)), int(round(gwz)))["surface_y"])
					dest = Vector3(gwx, float(gsy) + 2.5, gwz)
					found = true
			else:
				var res := chunk_manager.generator.find_nearest_biome(player.global_position.x, player.global_position.z, target_id, 12000)
				found = bool(res.get("found", false))
				dest = res.get("pos", Vector3.ZERO)
			if not found:
				return _log_con("Kein %s im Umkreis gefunden." % TerrainGenerator.get_biome_name(target_id))
			_force_dismount_boat()
			dest.y += 1.2
			var prev_bc := ChunkManager.world_to_chunk(player.global_position)
			var next_bc := ChunkManager.world_to_chunk(dest)
			chunk_manager.ensure_chunk_collision_sync(next_bc)
			player.global_position = dest
			player.velocity = Vector3.ZERO
			chunk_manager.update_player_position(dest)
			var bm_msg := _log_con("Biom %s erreicht bei %.0f, %.0f, %.0f" % [TerrainGenerator.get_biome_name(target_id), dest.x, dest.y, dest.z])
			if _console_open:
				_close_console()
			if absi(next_bc.x - prev_bc.x) > 2 or absi(next_bc.y - prev_bc.y) > 2:
				_begin_region_load("%s wird geladen…" % TerrainGenerator.get_biome_name(target_id), dest)
			_update_underwater_mood()
			_refresh_hud_meta()
			return bm_msg
		"erze", "ores":
			var o_names: Array[String] = []
			for oid in OreCatalogRef.get_all_ores():
				var oi: Dictionary = OreCatalogRef.get_ore_info(oid)
				o_names.append("%s (%s, Y=%d..%d)" % [str(oi["name"]), str(oi["rarity"]), int(oi["min_y"]), int(oi["max_y"])])
			return _log_con("7 Erze: " + " | ".join(o_names))
		"schaetze", "treasures":
			var t_names: Array[String] = []
			for tid in CaveTreasureCatalogRef.get_all_treasures():
				t_names.append(str(CaveTreasureCatalogRef.get_treasure_info(tid)["name"]))
			return _log_con("6 Hoehlenschaetze: " + ", ".join(t_names))
		"zeit", "time":
			if parts.size() < 2:
				return _log_con("Zeit: %s (Tag %d, %s)" % [day_night.get_time_string(), day_night.day_count, "pausiert" if day_night.paused else "laeuft"])
			var arg_t := _normalize_de(str(parts[1]))
			if arg_t == "pause" or arg_t == "stop":
				day_night.paused = true
				return _log_con("Tageszeit pausiert bei %s Uhr." % day_night.get_time_string())
			elif arg_t == "weiter" or arg_t == "start":
				day_night.paused = false
				return _log_con("Tageszeit laeuft weiter (%s Uhr)." % day_night.get_time_string())
			var h := -1.0
			match arg_t:
				"morgen", "frueh": h = 7.0
				"tag", "mittag": h = 12.0
				"nachmittag": h = 15.0
				"abend", "sonnenuntergang": h = 19.0
				"nacht", "mitternacht": h = 23.5
				_: h = clampf(float(parts[1]), 0.0, 23.99)
			day_night.set_time_state(h / 24.0, day_night.day_count)
			var ws_z := get_node_or_null("WorldStructures") as WorldStructures
			if ws_z != null:
				ws_z.update_day_night_lights(day_night.time_of_day)
			if fauna_manager != null:
				fauna_manager.set_time_of_day(day_night.time_of_day)
			_refresh_hud_meta()
			return _log_con("Tageszeit gesetzt auf %.2f Uhr (%s)" % [h, day_night.get_period_label()])
		"gezeiten", "flut", "tide":
			if parts.size() < 2:
				return _log_con("Gezeiten: %s · Wasserstand Y=%.1f (Optionen: normal | flut | ebbe)" % [tide_cycle.get_tide_label(), tide_cycle.get_water_level()])
			var gt := _normalize_de(str(parts[1]))
			match gt:
				"normal": tide_cycle.set_tide_phase(0.0)
				"flut", "hoch": tide_cycle.set_tide_phase(0.25)
				"ebbe", "tief": tide_cycle.set_tide_phase(0.75)
				_: return _log_con("Nutzung: /gezeiten <normal|flut|ebbe>")
			_refresh_hud_meta()
			return _log_con("Gezeiten gesetzt: %s (Wasserstand Y=%.1f)" % [tide_cycle.get_tide_label(), tide_cycle.get_water_level()])
		"wetter", "weather":
			if parts.size() < 2:
				return _log_con("Wetter: %s" % ", ".join(WeatherSystem.WEATHER_ORDER))
			var wq := _normalize_de(" ".join(parts.slice(1)))
			if wq == "list" or wq == "liste":
				return _log_con("Wetter (%d): %s" % [WeatherSystem.WEATHER_ORDER.size(), ", ".join(WeatherSystem.WEATHER_ORDER)])
			for wname in WeatherSystem.WEATHER_ORDER:
				if _normalize_de(str(wname)).begins_with(wq):
					weather_system.apply_weather(str(wname))
					_refresh_hud_meta()
					return _log_con("Wetter: %s" % str(wname))
			return _log_con("Unbekanntes Wetter: %s (Tippe '/wetter liste')" % wq)
		"steine", "rocks":
			var bid := int(chunk_manager.generator.get_column_info(int(floor(player.global_position.x)), int(floor(player.global_position.z)))["biome"])
			var bkey := TerrainGenerator.get_biome_catalog_key(bid)
			var arr := BiomeRockCatalog.get_biome_rocks(bkey)
			var sample_names: Array[String] = []
			for i in mini(5, arr.size()):
				sample_names.append(str(arr[i]["name"]))
			return _log_con("Gesteine %s: %d Arten (gesamt %d) — z. B. %s" % [bkey, arr.size(), BiomeRockCatalog.get_total_rock_count(), ", ".join(sample_names)])
		"baeume", "trees":
			var tnames: Array[String] = []
			for sp in HollowFoliage.REAL_TREE_SPECIES:
				tnames.append(str(HollowFoliage.TREE_LABELS.get(sp, sp)))
			var f_cnt := fallen_trees_root.get_child_count() if fallen_trees_root != null else 0
			return _log_con("%d echte Baumarten: %s | Gefaellt aktiv: %d" % [tnames.size(), ", ".join(tnames), f_cnt])
		"verrottung", "decay":
			if parts.size() >= 2:
				TreeDecayCatalog.decay_time_scale = clampf(float(parts[1]), 0.1, 1000.0)
			var info_list: Array[String] = []
			if fallen_trees_root != null:
				for ch in fallen_trees_root.get_children():
					if ch is FallenTree:
						info_list.append((ch as FallenTree).get_status_text())
			var tail := (" | " + "; ".join(info_list)) if not info_list.is_empty() else " | Keine gefaellten Baeume aktiv."
			return _log_con("Verrottungs-Zeitraffer: %.1fx%s" % [TreeDecayCatalog.decay_time_scale, tail])
		"faellen", "chop":
			var fwd := -player.global_transform.basis.z
			fwd.y = 0.0
			if fwd.length_squared() < 0.001:
				fwd = Vector3.FORWARD
			fwd = fwd.normalized()
			var chop := chunk_manager.try_chop_tree_at(player.global_position, 8.0)
			if bool(chop.get("ok", false)):
				_on_tree_chopped(chop, fwd)
				return _log_con("Baum gefaellt: %s (6-Stufen-Verrottung gestartet)" % str(HollowFoliage.TREE_LABELS.get(str(chop["species"]), chop["species"])))
			var bid := int(chunk_manager.generator.get_column_info(int(floor(player.global_position.x)), int(floor(player.global_position.z)))["biome"])
			var demo_sp := "spruce"
			if bid == TerrainGenerator.BIOME_BEECH_FOREST: demo_sp = "beech"
			elif bid == TerrainGenerator.BIOME_GLIMMER: demo_sp = "glass_tree"
			elif bid == TerrainGenerator.BIOME_ASH_FOREST: demo_sp = "charred_tree"
			elif bid == TerrainGenerator.BIOME_PLAINS: demo_sp = "oak"
			var dpos := player.global_position + fwd * 4.2
			dpos.y = float(chunk_manager.generator.get_column_info(int(floor(dpos.x)), int(floor(dpos.z)))["surface_y"]) - 0.35
			_on_tree_chopped({"species": demo_sp, "world_pos": dpos, "scale": Vector3.ONE, "yaw": 0.0}, fwd)
			return _log_con("Demo-Baum gefaellt (%s) — 6-Stufen-Verrottung gestartet (testbar mit '/verrottung 60')." % str(HollowFoliage.TREE_LABELS.get(demo_sp, demo_sp)))
		"vorgrath":
			var pc := ChunkManager.world_to_chunk(player.global_position)
			var n := chunk_manager.generator.find_nearest_vorgrath_nest(pc.x, pc.y, 12)
			if bool(n.get("found", false)):
				var nc: Vector2i = n["chunk"]
				return _log_con("Vorgraths Nest (Phase 6 Vorbereitung): 5%% Chance, 70 Chunks (1.120 m) Sperrkreis. Naechster Nest-Chunk: %d, %d (%.0f Chunks, Biom: %s)" % [nc.x, nc.y, float(n["distance_chunks"]), str(n["biome"])])
			return _log_con("Vorgraths Nest (Phase 6 Vorbereitung): 5%% Chance, 70 Chunks (1.120 m) Sperrkreis. Kein Nest im Suchradius.")
		"formen", "terraform":
			if parts.size() < 2 or chunk_manager == null:
				return _log_con("Nutzung: /formen <heben|senken|glaetten|reset> [radius] [staerke]")
			var tmode := _normalize_de(str(parts[1]))
			if tmode == "heben": tmode = "raise"
			elif tmode == "senken": tmode = "lower"
			elif tmode == "glaetten" or tmode == "glatt": tmode = "smooth"
			if tmode == "reset":
				if chunk_manager.delta_storage != null:
					chunk_manager.delta_storage.clear_height_deltas()
					chunk_manager.delta_storage.save_height_deltas(true)
				var pc_r := ChunkManager.world_to_chunk(player.global_position)
				for dz_r in range(-2, 3):
					for dx_r in range(-2, 3):
						chunk_manager._remesh_loaded_chunk(Vector2i(pc_r.x + dx_r, pc_r.y + dz_r), true)
				return _log_con("Terraforming-Deltas im Umfeld zurueckgesetzt.")
			var trad := float(parts[2]) if parts.size() >= 3 else 4.5
			var tstr := float(parts[3]) if parts.size() >= 4 else (0.75 if tmode == "smooth" else 1.4)
			var fwd_t := -player.global_transform.basis.z
			fwd_t.y = 0.0
			fwd_t = fwd_t.normalized() if fwd_t.length_squared() > 0.001 else Vector3.FORWARD
			var target_t := player.global_position + fwd_t * 5.0
			var tres := chunk_manager.apply_terraform_brush(target_t, tmode, trad, tstr)
			if bool(tres.get("ok", false)):
				return _log_con("Formen %s: %d Zellen, %d Chunks aktualisiert (r=%.1f, s=%.2f)" % [tmode, int(tres["cells"]), int(tres["chunks"]), trad, tstr])
			return _log_con("Formen fehlgeschlagen. Nutzung: /formen <heben|senken|glaetten|reset> [radius] [staerke]")
		"tiere", "fauna":
			if fauna_manager == null:
				return _log_con("FaunaManager nicht verfuegbar.")
			if parts.size() < 2:
				return _log_con("Aktive Tiere: %d / %d (27 Arten im Katalog · '/tiere liste', '/tiere biom', '/tiere <art>')" % [fauna_manager.get_active_count(), fauna_manager.get_max_active_creatures()])
			var arg_f := _normalize_de(str(parts[1]))
			if arg_f == "liste" or arg_f == "list":
				return _log_con("Fauna-Arten (27): " + ", ".join(FaunaCatalog.get_all_ids()))
			if arg_f == "biom":
				var bi_f := int(chunk_manager.generator.get_column_info(int(floor(player.global_position.x)), int(floor(player.global_position.z)))["biome"])
				var sp_list := FaunaCatalog.get_species_for_biome(bi_f)
				return _log_con("Tiere im Biom %s (%d): %s" % [TerrainGenerator.get_biome_name(bi_f), sp_list.size(), ", ".join(sp_list)])
			if not FaunaCatalog.has_creature(arg_f):
				return _log_con("Unbekannte Tierart '%s'. Tippe '/tiere liste'." % arg_f)
			var fwd_f := -player.global_transform.basis.z
			fwd_f.y = 0.0
			fwd_f = fwd_f.normalized() if fwd_f.length_squared() > 0.001 else Vector3.FORWARD
			var sp_pos := player.global_position + fwd_f * 5.0
			sp_pos.y = chunk_manager.get_surface_height_world(sp_pos.x, sp_pos.z) + (1.8 if bool(FaunaCatalog.get_info(arg_f).get("flying", false)) else 0.0)
			var cr := fauna_manager.spawn_creature(arg_f, sp_pos)
			if cr != null:
				return _log_con("Gespawnt: %s bei %.0f, %.0f, %.0f" % [cr.label, sp_pos.x, sp_pos.y, sp_pos.z])
			return _log_con("Spawn fehlgeschlagen fuer '%s'." % arg_f)
		"inventar", "inv":
			if inventory == null:
				return _log_con("Inventar nicht verfuegbar.")
			return _log_con("Inventar: " + inventory.get_summary_text())
		"geben", "give":
			if inventory == null or parts.size() < 2:
				return _log_con("Nutzung: /geben <item_id> [anzahl] · Beispiel: /geben eisen 5")
			var gi := _normalize_de(str(parts[1]))
			if not ItemCatalog.has_item(gi):
				return _log_con("Unbekanntes Item '%s'. Verfuegbar: %s" % [gi, ", ".join(ItemCatalog.get_all_ids())])
			var gqty := clampi(int(parts[2]) if parts.size() >= 3 else 1, 1, 64)
			var added_g := inventory.add_item(gi, gqty)
			return _log_con("Erhalten: +%d %s" % [added_g, ItemCatalog.get_item_name(gi)])
		"heilen", "heal":
			var hamt := float(parts[1]) if parts.size() >= 2 else PlayerController.MAX_HP
			var hg := player.heal(hamt)
			return _log_con("Geheilt um +%.1f LP (aktuell %.1f / %.0f LP)" % [hg, player.current_hp, PlayerController.MAX_HP])
		"schaden", "dmg":
			if parts.size() < 2:
				return _log_con("Nutzung: /schaden <menge>")
			var sdmg := maxf(0.1, float(parts[1]))
			var applied := player.apply_damage(sdmg, "Konsole")
			return _log_con("Schaden %.1f LP (Schwierigkeit %s) -> %.1f / %.0f LP" % [applied, player.difficulty, player.current_hp, PlayerController.MAX_HP])
		"schwierigkeit", "difficulty":
			if parts.size() < 2:
				var cur_d := DifficultyRules.normalize(player.difficulty)
				return _log_con("Schwierigkeit: %s · %s · Schaden %.2f× · Spawnrate %.1f× · %s" % [
					cur_d,
					"Mobs greifen an" if DifficultyRules.are_mobs_hostile(cur_d) else "Friedlich (Mobs greifen nicht an)",
					DifficultyRules.get_damage_multiplier(cur_d),
					DifficultyRules.get_hostile_spawn_rate_multiplier(cur_d),
					DifficultyRules.get_short_regen_label(cur_d)
				])
			var raw_d := str(parts[1])
			var low_d := raw_d.strip_edges().to_lower()
			if not (low_d in ["sanft", "friedlich", "normal", "hart", "hard", "umbrakar", "umbracker"]):
				return _log_con("Unbekannte Schwierigkeit '%s'. Erlaubt: sanft, normal, hart, umbrakar" % raw_d)
			var next_d := DifficultyRules.normalize(raw_d)
			player.difficulty = next_d
			world_data["difficulty"] = next_d
			if world_hud != null:
				world_hud.set_difficulty_label(next_d)
				world_hud.update_health(player.current_hp, PlayerController.MAX_HP)
			if fauna_manager != null:
				fauna_manager.set_difficulty(next_d)
			var wid_s := str(world_data.get("id", ""))
			var wst := get_node_or_null("/root/WorldStore")
			if wst != null and not wid_s.is_empty():
				wst.update_world_difficulty(wid_s, next_d)
			return _log_con("Schwierigkeit gesetzt auf %s · %s" % [next_d, DifficultyRules.get_description(next_d)])
		"rezepte", "recipes":
			var r_names: Array[String] = []
			for r in CraftingCatalog.get_all_recipes():
				r_names.append(str(r["name"]))
			return _log_con("Rezepte (%d): %s" % [r_names.size(), ", ".join(r_names)])
		_:
			return _log_con("Unbekannter Befehl '/%s'. Tippe '/list' fuer alle Befehle." % cmd)


func _teleport_player_with_load(dest_l: Vector3, label: String) -> String:
	_force_dismount_boat()
	var prev_cl := ChunkManager.world_to_chunk(player.global_position)
	var next_cl := ChunkManager.world_to_chunk(dest_l)
	chunk_manager.ensure_chunk_collision_sync(next_cl)
	player.global_position = dest_l
	player.velocity = Vector3.ZERO
	HollowMaterials.update_biome_maps(chunk_manager.generator, dest_l, true)
	chunk_manager.update_player_position(dest_l)
	var ws_vis := get_node_or_null("WorldStructures") as WorldStructures
	if ws_vis != null:
		ws_vis.update_visibility(dest_l, _get_structure_visibility_radius_m())
	var msg := _log_con("Teleportiert zu '%s': %.1f, %.1f, %.1f" % [label, dest_l.x, dest_l.y, dest_l.z])
	if _console_open:
		_close_console()
	if absi(next_cl.x - prev_cl.x) > 2 or absi(next_cl.y - prev_cl.y) > 2:
		_begin_region_load("Gebaeude-Bereich wird geladen…", dest_l)
	_refresh_hud_meta()
	return msg
