extends SceneTree

const OUT_DIR := "/tmp/umbrakar_galerie"


func _init() -> void:
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save(cam: Camera3D, pos: Vector3, target: Vector3, fname: String) -> void:
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	await _wait_frames(10)
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(OUT_DIR.path_join(fname))
		print("Saved gallery shot: " + OUT_DIR.path_join(fname))


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/dev/GrafikGalerie.tscn") as PackedScene
	var gal := packed.instantiate()
	root.add_child(gal)
	await _wait_frames(6)
	var cam := gal.get_node("Camera3D") as Camera3D

	await _save(cam, Vector3(0.0, 9.5, 22.0), Vector3(0.0, 4.5, -8.0), "galerie_trees.png")
	await _save(cam, Vector3(0.0, 6.2, 34.0), Vector3(0.0, 0.8, 14.0), "galerie_rocks.png")
	await _save(cam, Vector3(-16.0, 10.5, -8.0), Vector3(0.0, 3.0, -26.0), "galerie_terrain_water.png")

	gal.queue_free()
	await _wait_frames(2)
	quit(0)
