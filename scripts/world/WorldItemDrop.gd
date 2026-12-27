class_name WorldItemDrop
extends Node3D

## Organischer 3D-Item-Drop in der Spielwelt (v0.50.0).
## Keine kantigen Minecraft-Bloecke: nutzt geformte 3D-GLBs aus res://assets/models/item_drops/
## (Rundholzbuendel, Bretterstapel, Steinbrocken, Sandsteinblock, Schieferplatten, Reetbuendel,
## Eisenbarren, Kristallsplitter, Wollballen, rohes Fleisch, Glasflakon, Kaktusfrucht).
## Beim Abbauen von Gebaeudemodulen, Baeumen, Kakteen oder per [Q]-Drop in der Welt gespawnt,
## landet weich auf dem Boden, dreht sich dezent und wird bei Annaeherung automatisch eingesammelt.

const DROP_MODELS := {
	"holz": "res://assets/models/item_drops/drop_holzstamm.glb",
	"stock": "res://assets/models/item_drops/drop_holzstamm.glb",
	"holzbretter": "res://assets/models/item_drops/drop_holzbretter.glb",
	"stein": "res://assets/models/item_drops/drop_steinbrocken.glb",
	"feuerstein": "res://assets/models/item_drops/drop_steinbrocken.glb",
	"erde": "res://assets/models/item_drops/drop_steinbrocken.glb",
	"sandstein": "res://assets/models/item_drops/drop_sandsteinblock.glb",
	"sand": "res://assets/models/item_drops/drop_sandsteinblock.glb",
	"schiefer": "res://assets/models/item_drops/drop_schieferplatten.glb",
	"reet": "res://assets/models/item_drops/drop_reetbuendel.glb",
	"fasern": "res://assets/models/item_drops/drop_reetbuendel.glb",
	"eisen": "res://assets/models/item_drops/drop_eisenbarren.glb",
	"kupfer": "res://assets/models/item_drops/drop_eisenbarren.glb",
	"silber": "res://assets/models/item_drops/drop_eisenbarren.glb",
	"gold": "res://assets/models/item_drops/drop_eisenbarren.glb",
	"kohle": "res://assets/models/item_drops/drop_steinbrocken.glb",
	"kristall": "res://assets/models/item_drops/drop_kristallsplitter.glb",
	"umbrakit": "res://assets/models/item_drops/drop_kristallsplitter.glb",
	"glas_splitter": "res://assets/models/item_drops/drop_kristallsplitter.glb",
	"wolle": "res://assets/models/item_drops/drop_wolle_ballen.glb",
	"leder": "res://assets/models/item_drops/drop_wolle_ballen.glb",
	"pelz": "res://assets/models/item_drops/drop_wolle_ballen.glb",
	"rohes_fleisch": "res://assets/models/item_drops/drop_fleisch_roh.glb",
	"gefluegel": "res://assets/models/item_drops/drop_fleisch_roh.glb",
	"gebratenes_fleisch": "res://assets/models/item_drops/drop_fleisch_roh.glb",
	"heiltrank": "res://assets/models/item_drops/drop_glas_flakon.glb",
	"wasser": "res://assets/models/item_drops/drop_glas_flakon.glb",
	"ausdauertrank": "res://assets/models/item_drops/drop_glas_flakon.glb",
	"kraeuter_sud": "res://assets/models/item_drops/drop_glas_flakon.glb",
	"kristall_elixier": "res://assets/models/item_drops/drop_glas_flakon.glb",
	"heilverband": "res://assets/models/item_drops/drop_wolle_ballen.glb",
	"kaktusfrucht": "res://assets/models/item_drops/drop_kaktusfrucht.glb",
	"beeren": "res://assets/models/item_drops/drop_kaktusfrucht.glb",
	"pilz": "res://assets/models/item_drops/drop_kaktusfrucht.glb",
	"heilkraeuter": "res://assets/models/item_drops/drop_reetbuendel.glb",
	"blume": "res://assets/models/item_drops/drop_kaktusfrucht.glb",
}

const PICKUP_RADIUS := 2.25
const MAGNET_RADIUS := 3.60
const PICKUP_DELAY := 0.42
const MAX_LIFETIME := 420.0
const GRAVITY := 15.0

static var _scene_cache: Dictionary = {}

var item_id: String = "holz"
var count: int = 1
var velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _grounded: bool = false
var _base_y: float = 0.0
var _visual: Node3D = null
var _label: Label3D = null
var _collected: bool = false


static func get_drop_glb_path(p_item_id: String) -> String:
	return str(DROP_MODELS.get(p_item_id, "res://assets/models/item_drops/drop_steinbrocken.glb"))


static func has_drop_glb(p_item_id: String) -> bool:
	return ResourceLoader.exists(get_drop_glb_path(p_item_id))


static func clear_cache() -> void:
	_scene_cache.clear()


func setup(p_item_id: String, p_count: int, spawn_pos: Vector3, launch_vel: Vector3 = Vector3.ZERO) -> void:
	item_id = p_item_id
	count = maxi(1, p_count)
	position = spawn_pos
	_base_y = spawn_pos.y
	if launch_vel == Vector3.ZERO:
		var ang := randf() * TAU
		velocity = Vector3(cos(ang) * 1.4, 3.2, sin(ang) * 1.4)
	else:
		velocity = launch_vel
	name = "Drop_%s_%d" % [item_id, randi() % 99999]
	_build_visual()


func _build_visual() -> void:
	var path := get_drop_glb_path(item_id)
	if not _scene_cache.has(path) and ResourceLoader.exists(path):
		_scene_cache[path] = ResourceLoader.load(path)
	var packed := _scene_cache.get(path, null) as PackedScene
	if packed != null:
		_visual = packed.instantiate() as Node3D
		if _visual != null:
			_visual.scale = Vector3.ONE * 0.88
			add_child(_visual)
			_disable_drop_shadows(_visual)
	if _visual == null:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.18
		sp.height = 0.30
		mi.mesh = sp
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#2E86DE")
		mat.roughness = 0.55
		mi.material_override = mat
		_visual = mi
		add_child(_visual)

	_label = Label3D.new()
	var nm := ItemCatalog.get_item_name(item_id)
	_label.text = "%s ×%d" % [nm, count] if count > 1 else nm
	_label.font_size = 24
	_label.pixel_size = 0.0042
	_label.position = Vector3(0.0, 0.58, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Color("#E6F4FF")
	_label.outline_modulate = Color("#0B2545")
	_label.outline_size = 6
	_label.no_depth_test = false
	add_child(_label)


func _disable_drop_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ch in node.get_children():
		_disable_drop_shadows(ch)


func step_drop(delta: float, player_pos: Vector3, generator: TerrainGenerator) -> bool:
	if _collected:
		return false
	_age += delta
	if _age >= MAX_LIFETIME:
		queue_free()
		return false

	if not _grounded:
		velocity.y -= GRAVITY * delta
		global_position += velocity * delta
		velocity.x *= maxf(0.0, 1.0 - delta * 2.4)
		velocity.z *= maxf(0.0, 1.0 - delta * 2.4)
		var ground_y := _sample_ground_y(global_position, generator)
		if global_position.y <= ground_y + 0.16:
			global_position.y = ground_y + 0.16
			_base_y = global_position.y
			velocity = Vector3.ZERO
			_grounded = true
	else:
		if _visual != null and is_instance_valid(_visual):
			_visual.rotation.y += delta * 1.15
			_visual.position.y = sin(_age * 2.6) * 0.055

	var dist := global_position.distance_to(player_pos + Vector3(0.0, 0.75, 0.0))
	if _label != null and is_instance_valid(_label):
		_label.visible = dist <= 10.5

	if _age >= PICKUP_DELAY:
		if dist <= MAGNET_RADIUS and dist > PICKUP_RADIUS:
			var pull_dir := ((player_pos + Vector3(0.0, 0.85, 0.0)) - global_position).normalized()
			global_position += pull_dir * delta * 7.5
		if dist <= PICKUP_RADIUS:
			_collected = true
			return true
	return false


func _sample_ground_y(pos: Vector3, generator: TerrainGenerator) -> float:
	if generator != null:
		var col := generator.get_column_info(int(floor(pos.x)), int(floor(pos.z)))
		return float(col.get("surface_y_f", col.get("surface_y", pos.y)))
	return _base_y - 0.16
