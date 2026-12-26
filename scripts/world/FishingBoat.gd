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
var _has_pier_exit: bool = false


func _ready() -> void:
	_base_y = water_level
	position.y = _base_y
	if get_child_count() == 0:
		_build_mesh()


func set_pier_exit_pos(p: Vector3) -> void:
	_pier_exit_pos = p
	_has_pier_exit = true


func _build_mesh() -> void:
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.36, 0.24, 0.14)
	hull_mat.roughness = 0.88

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.16, 0.34, 0.46)
	trim_mat.roughness = 0.72

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.46, 0.34, 0.22)
	deck_mat.roughness = 0.90

	# Boden / Kiel
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "BoatFloor"
	var fm := BoxMesh.new()
	fm.size = Vector3(1.65, 0.18, 3.80)
	floor_mi.mesh = fm
	floor_mi.material_override = deck_mat
	floor_mi.position = Vector3(0.0, 0.08, 0.0)
	floor_mi.create_trimesh_collision()
	add_child(floor_mi)

	# Seitenwaende links & rechts
	for side in [-1.0, 1.0]:
		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.14, 0.56, 3.80)
		wall.mesh = wm
		wall.material_override = hull_mat
		wall.position = Vector3(side * 0.78, 0.36, 0.0)
		add_child(wall)

		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.16, 0.10, 3.82)
		stripe.mesh = sm
		stripe.material_override = trim_mat
		stripe.position = Vector3(side * 0.78, 0.58, 0.0)
		add_child(stripe)

	# Bug (spitz nach -Z) & Heck (+Z)
	var stern := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(1.70, 0.56, 0.16)
	stern.mesh = stm
	stern.material_override = hull_mat
	stern.position = Vector3(0.0, 0.36, 1.86)
	add_child(stern)

	var bow := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(1.68, 0.90, 0.62)
	bow.mesh = bm
	bow.material_override = hull_mat
	bow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	bow.position = Vector3(0.0, 0.36, -2.30)
	add_child(bow)

	# Zwei Sitzbaenke
	for bz in [-0.55, 0.85]:
		var bench := MeshInstance3D.new()
		var bem := BoxMesh.new()
		bem.size = Vector3(1.52, 0.08, 0.34)
		bench.mesh = bem
		bench.material_override = deck_mat
		bench.position = Vector3(0.0, 0.38, bz)
		add_child(bench)

	# Kleiner Laternenmast am Bug
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.035
	pm.bottom_radius = 0.045
	pm.height = 1.15
	pole.mesh = pm
	pole.material_override = hull_mat
	pole.position = Vector3(0.0, 0.92, -1.72)
	add_child(pole)

	var lantern := OmniLight3D.new()
	lantern.name = "BoatLantern"
	lantern.position = Vector3(0.0, 1.48, -1.72)
	lantern.light_color = Color(1.0, 0.78, 0.42)
	lantern.light_energy = 1.8
	lantern.omni_range = 8.0
	lantern.shadow_enabled = false
	add_child(lantern)

	var bulb := MeshInstance3D.new()
	var bum := SphereMesh.new()
	bum.radius = 0.09
	bum.height = 0.18
	bulb.mesh = bum
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.86, 0.56)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.74, 0.30)
	bmat.emission_energy_multiplier = 2.2
	bulb.material_override = bmat
	bulb.position = Vector3(0.0, 1.48, -1.72)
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
		if _has_pier_exit and global_position.distance_to(_pier_exit_pos) <= 12.0:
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
