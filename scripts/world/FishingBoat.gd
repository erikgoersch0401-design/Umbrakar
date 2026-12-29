class_name FishingBoat
extends Node3D

## Kleines benutzbares Fischerboot am Meer-Steg (v0.28.0).
## E-Taste zum Einsteigen / Aussteigen, W/S Vor/Zurueck, A/D Lenken auf dem Wasser.

@export var max_speed: float = 9.5
@export var turn_speed: float = 1.65
@export var water_level: float = float(TerrainGenerator.SEA_LEVEL) + 0.14

var is_occupied: bool = false
var _speed: float = 0.0
var _bob_time: float = 0.0
var _base_y: float = 0.0
var _rider: PlayerController = null
var _rider_prev_fly: bool = false
var _exit_offset := Vector3(0.0, 1.5, 2.2)
var _pier_exit_pos: Vector3 = Vector3.ZERO
var _pier_low_exit_pos: Vector3 = Vector3.ZERO
var _has_pier_exit: bool = false
var _has_low_exit: bool = false


func _ready() -> void:
	_base_y = water_level
	position.y = _base_y
	if get_child_count() == 0:
		_build_mesh()


func set_pier_exit_pos(p: Vector3) -> void:
	_pier_exit_pos = p
	_has_pier_exit = true


func set_landing_positions(low_landing: Vector3, high_landing: Vector3) -> void:
	_pier_low_exit_pos = low_landing
	_pier_exit_pos = high_landing
	_has_low_exit = true
	_has_pier_exit = true


static func _make_boat_pbr(diff_p: String, nor_p: String, rough_p: String, tint: Color, metal: float = 0.0, rough_v: float = 0.88, tri_s: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(diff_p):
		m.albedo_texture = ResourceLoader.load(diff_p) as Texture2D
	m.albedo_color = tint
	if ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = ResourceLoader.load(nor_p) as Texture2D
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = ResourceLoader.load(rough_p) as Texture2D
	m.metallic = metal
	m.roughness = rough_v
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tri_s
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _build_mesh() -> void:
	var hull_mat := _make_boat_pbr(
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_diff.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_nor.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_rough.png",
		Color(0.82, 0.68, 0.54), 0.0, 0.84, 0.85)

	var oak_mat := _make_boat_pbr(
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_diff.jpg",
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_nor.jpg",
		"res://assets/models/structures/schacht_eingang_timber_oak_beam_rough.png",
		Color(0.76, 0.60, 0.44), 0.0, 0.88, 0.90)

	var trim_mat := _make_boat_pbr(
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_diff.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_nor.jpg",
		"res://assets/models/structures/schiene_gerade_iron_rail_rust_rough.png",
		Color(0.45, 0.52, 0.58), 0.68, 0.48, 1.4)

	var deck_mat := _make_boat_pbr(
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_diff.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_nor.jpg",
		"res://assets/models/buildings/haus_schmied_wood_planks_floor_rough.png",
		Color(0.95, 0.84, 0.70), 0.0, 0.86, 0.95)

	# Boden / Kiel
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "BoatFloor"
	var fm := BoxMesh.new()
	fm.size = Vector3(1.66, 0.16, 3.84)
	floor_mi.mesh = fm
	floor_mi.material_override = deck_mat
	floor_mi.position = Vector3(0.0, 0.08, 0.0)
	floor_mi.create_trimesh_collision()
	add_child(floor_mi)

	# Kielbalken unter dem Boden
	var keel := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.18, 0.16, 4.45)
	keel.mesh = km
	keel.material_override = oak_mat
	keel.position = Vector3(0.0, -0.04, -0.15)
	add_child(keel)

	# Leicht ausgestellte Bordwaende links & rechts + Dollbord + Eisenbeschlag
	for side in [-1.0, 1.0]:
		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.12, 0.58, 3.82)
		wall.mesh = wm
		wall.material_override = hull_mat
		wall.position = Vector3(side * 0.81, 0.36, 0.0)
		wall.rotation.z = side * -0.14
		add_child(wall)

		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.18, 0.09, 3.92)
		rail.mesh = rm
		rail.material_override = oak_mat
		rail.position = Vector3(side * 0.85, 0.64, 0.0)
		add_child(rail)

		# Rudergabeln
		var oarlock := MeshInstance3D.new()
		var om := CylinderMesh.new()
		om.top_radius = 0.035
		om.bottom_radius = 0.035
		om.height = 0.11
		oarlock.mesh = om
		oarlock.material_override = trim_mat
		oarlock.position = Vector3(side * 0.85, 0.72, 0.12)
		add_child(oarlock)

		# Ruder liegt quer ueber Baenken
		var oar := MeshInstance3D.new()
		var orm := CylinderMesh.new()
		orm.top_radius = 0.025
		orm.bottom_radius = 0.032
		orm.height = 2.15
		oar.mesh = orm
		oar.material_override = oak_mat
		oar.rotation_degrees = Vector3(88.0, side * 12.0, 0.0)
		oar.position = Vector3(side * 0.42, 0.50, 0.20)
		add_child(oar)

		var blade := MeshInstance3D.new()
		var blm := BoxMesh.new()
		blm.size = Vector3(0.18, 0.03, 0.56)
		blade.mesh = blm
		blade.material_override = deck_mat
		blade.rotation_degrees = Vector3(0.0, side * 12.0, 0.0)
		blade.position = Vector3(side * 0.62, 0.46, 1.18)
		add_child(blade)

	# Spanten / Rippen innen fuer echte Bootsstruktur
	for rz in [-1.15, -0.35, 0.45, 1.25]:
		var rib := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(1.56, 0.08, 0.08)
		rib.mesh = rbm
		rib.material_override = oak_mat
		rib.position = Vector3(0.0, 0.19, rz)
		add_child(rib)

	# Heck (+Z) & Bug-Spitze (-Z) mit Deckkappe
	var stern := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(1.74, 0.60, 0.14)
	stern.mesh = stm
	stern.material_override = oak_mat
	stern.position = Vector3(0.0, 0.37, 1.88)
	add_child(stern)

	var bow := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(1.72, 0.96, 0.64)
	bow.mesh = bm
	bow.material_override = hull_mat
	bow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	bow.position = Vector3(0.0, 0.37, -2.35)
	add_child(bow)

	var bow_cap := MeshInstance3D.new()
	var bcm := BoxMesh.new()
	bcm.size = Vector3(1.48, 0.08, 0.72)
	bow_cap.mesh = bcm
	bow_cap.material_override = oak_mat
	bow_cap.position = Vector3(0.0, 0.64, -1.62)
	add_child(bow_cap)

	# Festmach-Klampe am Bug
	var cleat := MeshInstance3D.new()
	var clm := CylinderMesh.new()
	clm.top_radius = 0.06
	clm.bottom_radius = 0.07
	clm.height = 0.22
	cleat.mesh = clm
	cleat.material_override = trim_mat
	cleat.position = Vector3(0.0, 0.78, -1.66)
	add_child(cleat)

	# Zwei robuste Sitzbaenke
	for bz in [-0.52, 0.86]:
		var bench := MeshInstance3D.new()
		var bem := BoxMesh.new()
		bem.size = Vector3(1.62, 0.09, 0.38)
		bench.mesh = bem
		bench.material_override = deck_mat
		bench.position = Vector3(0.0, 0.42, bz)
		add_child(bench)

	# Laternenmast am Bug mit geschmiedetem Kaefig & warmem Glas
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.036
	pm.bottom_radius = 0.048
	pm.height = 1.22
	pole.mesh = pm
	pole.material_override = oak_mat
	pole.position = Vector3(0.0, 0.98, -1.78)
	add_child(pole)

	var l_cap := MeshInstance3D.new()
	var lcm := CylinderMesh.new()
	lcm.top_radius = 0.06
	lcm.bottom_radius = 0.14
	lcm.height = 0.08
	l_cap.mesh = lcm
	l_cap.material_override = trim_mat
	l_cap.position = Vector3(0.0, 1.66, -1.78)
	add_child(l_cap)

	var lantern := OmniLight3D.new()
	lantern.name = "BoatLantern"
	lantern.position = Vector3(0.0, 1.54, -1.78)
	lantern.light_color = Color(1.0, 0.78, 0.42)
	lantern.light_energy = 1.6
	lantern.omni_range = 8.0
	lantern.shadow_enabled = false
	lantern.distance_fade_enabled = true
	lantern.distance_fade_begin = 36.0
	lantern.distance_fade_length = 10.0
	add_child(lantern)

	var bulb := MeshInstance3D.new()
	var bum := BoxMesh.new()
	bum.size = Vector3(0.14, 0.20, 0.14)
	bulb.mesh = bum
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.86, 0.56)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.74, 0.30)
	bmat.emission_energy_multiplier = 1.9
	bulb.material_override = bmat
	bulb.position = Vector3(0.0, 1.54, -1.78)
	add_child(bulb)


func toggle_board(player: PlayerController) -> bool:
	if is_occupied:
		dismount()
		return false
	if player == null:
		return false
	_rider = player
	_rider_prev_fly = player.fly_mode
	player.set_fly_mode(true)
	player.velocity = Vector3.ZERO
	is_occupied = true
	return true


func dismount() -> void:
	if not is_occupied:
		return
	if _rider != null:
		_rider.set_fly_mode(_rider_prev_fly)
		if _has_low_exit and water_level < 63.45 and global_position.distance_to(_pier_low_exit_pos) <= 12.0:
			_rider.global_position = _pier_low_exit_pos
		elif _has_pier_exit and global_position.distance_to(_pier_exit_pos) <= 12.0:
			_rider.global_position = _pier_exit_pos
		else:
			_rider.global_position = global_position + global_transform.basis * _exit_offset
		_rider.velocity = Vector3.ZERO
	_rider = null
	is_occupied = false
	_speed = 0.0


func step_boat(delta: float, forward_in: float, turn_in: float, generator: TerrainGenerator, live_water_y: float = -9999.0) -> void:
	_bob_time += delta
	if live_water_y > -9000.0:
		var target_y := live_water_y + 0.14
		if generator != null:
			var seabed_y := generator.get_surface_height_smooth(global_position.x, global_position.z)
			target_y = maxf(target_y, seabed_y + 0.22)
		_base_y = lerpf(_base_y, target_y, minf(1.0, delta * 3.5))
		water_level = _base_y
	# Sanftes Wellen-Schaukeln auf dem Meer
	position.y = _base_y + sin(_bob_time * 1.9) * 0.09
	rotation.z = sin(_bob_time * 1.45 + 0.6) * 0.035
	rotation.x = sin(_bob_time * 1.2) * 0.020

	if not is_occupied:
		return

	if absf(turn_in) > 0.01:
		rotation.y -= turn_in * turn_speed * delta
	var target_spd := forward_in * max_speed
	_speed = move_toward(_speed, target_spd, (6.5 if absf(forward_in) > 0.05 else 4.0) * delta)

	if absf(_speed) > 0.02:
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() > 0.001:
			fwd = fwd.normalized()
		var next_pos := global_position + fwd * _speed * delta
		# Bleibe im Wasser (erlaube aber Wegfahren/Rueckwaertsfahren aus zu flachem Uferbereich!)
		if generator != null:
			var cur_sy := float(generator.get_column_info(int(floor(global_position.x)), int(floor(global_position.z)))["surface_y"])
			var sy := float(generator.get_column_info(int(floor(next_pos.x)), int(floor(next_pos.z)))["surface_y"])
			if sy < float(TerrainGenerator.SEA_LEVEL) - 0.5 or sy < cur_sy:
				global_position.x = next_pos.x
				global_position.z = next_pos.z
			else:
				_speed = 0.0
		else:
			global_position.x = next_pos.x
			global_position.z = next_pos.z

	if _rider != null:
		_rider.global_position = global_position + Vector3(0.0, 1.05, 0.0)
		_rider.velocity = Vector3.ZERO


func get_rider() -> PlayerController:
	return _rider
