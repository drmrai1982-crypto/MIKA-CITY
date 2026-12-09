extends SceneTree
## Captures the actual first-person driver view before the longer city diagnostics.

func _initialize() -> void:
	call_deferred("_capture_driver_view")


func _capture_driver_view() -> void:
	var packed_scene := load("res://scenes/gameplay.tscn") as PackedScene
	if packed_scene == null:
		push_error("Could not load gameplay scene for driver-view capture.")
		quit(1)
		return

	var gameplay := packed_scene.instantiate()
	root.add_child(gameplay)
	await process_frame
	await process_frame

	var startup_splash := gameplay.get_node_or_null("StartupSplash")
	if startup_splash != null:
		startup_splash.queue_free()
		await process_frame

	if not gameplay.has_method("_set_camera_mode"):
		push_error("Gameplay scene does not expose the first-person camera mode.")
		quit(1)
		return

	gameplay.call("_set_camera_mode", "first")
	await create_timer(1.0).timeout

	var output_dir := OS.get_environment("GITHUB_WORKSPACE").path_join("city-preview")
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
		push_error("Could not create driver-view output directory: %s" % mkdir_error)
		quit(1)
		return

	var driver_image := root.get_texture().get_image()
	var save_error := driver_image.save_png(output_dir.path_join("driver-view-no-dashboard.png"))
	if save_error != OK:
		push_error("Could not save the real first-person driver view: %s" % save_error)
		quit(1)
		return

	print("DRIVER_VIEW_CAPTURE_OK: real first-person gameplay frame saved.")
	quit()
