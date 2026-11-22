extends SceneTree
## Captures genuine rendered frames from the current MIKA CITY gameplay scene.

func _initialize() -> void:
	call_deferred("_capture_city")

func _capture_city() -> void:
	var packed_scene := load("res://scenes/gameplay.tscn") as PackedScene
	if packed_scene == null:
		push_error("Could not load gameplay scene for preview capture.")
		quit(1)
		return

	var gameplay := packed_scene.instantiate()
	root.add_child(gameplay)
	await process_frame
	await process_frame

	var output_dir := OS.get_environment("GITHUB_WORKSPACE").path_join("city-preview")
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
		push_error("Could not create preview output directory: %s" % mkdir_error)
		quit(1)
		return

	# First capture: the normal third-person gameplay camera.
	var street_camera := gameplay.get_node_or_null("PlayerVehicle/ThirdPersonCamera") as Camera3D
	if street_camera == null:
		push_error("Third-person gameplay camera was not found.")
		quit(1)
		return
	street_camera.current = true
	await create_timer(1.0).timeout
	var street_image := root.get_texture().get_image()
	var street_error := street_image.save_png(output_dir.path_join("mika-city-street-level.png"))
	if street_error != OK:
		push_error("Could not save street-level preview: %s" % street_error)
		quit(1)
		return

	# Third capture: a close vehicle view for checking body and wheel details.
	var player_vehicle := gameplay.get_node_or_null("PlayerVehicle") as Node3D
	if player_vehicle == null:
		push_error("Player vehicle was not found for the close-up preview.")
		quit(1)
		return
	var vehicle_camera := Camera3D.new()
	vehicle_camera.name = "PreviewVehicleDetailCamera"
	gameplay.add_child(vehicle_camera)
	vehicle_camera.global_position = player_vehicle.global_position + Vector3(4.2, 2.1, 4.6)
	vehicle_camera.look_at(player_vehicle.global_position + Vector3(0.0, 0.38, 0.0), Vector3.UP)
	vehicle_camera.current = true
	await create_timer(1.0).timeout
	var vehicle_image := root.get_texture().get_image()
	var vehicle_error := vehicle_image.save_png(output_dir.path_join("mika-city-vehicle-detail.png"))
	if vehicle_error != OK:
		push_error("Could not save vehicle-detail preview: %s" % vehicle_error)
		quit(1)
		return

	# Second capture: the real in-game aerial overview camera.
	var overview_camera := gameplay.get_node_or_null("CityOverviewCamera") as Camera3D
	if overview_camera == null:
		push_error("City overview camera was not found.")
		quit(1)
		return
	overview_camera.current = true
	await create_timer(1.0).timeout
	var overview_image := root.get_texture().get_image()
	var overview_error := overview_image.save_png(output_dir.path_join("mika-city-aerial-overview.png"))
	if overview_error != OK:
		push_error("Could not save aerial preview: %s" % overview_error)
		quit(1)
		return

	print("MIKA CITY preview captures saved: ", output_dir)
	quit()
