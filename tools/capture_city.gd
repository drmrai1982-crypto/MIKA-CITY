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

	# Fourth capture: a clean six-vehicle lineup for silhouette and proportion review.
	var showcase := Node3D.new()
	showcase.name = "VehicleLineupShowcase"
	# Keep the lineup away from the live city blocks and traffic at the origin.
	showcase.position = Vector3(0.0, 0.0, 225.0)
	gameplay.add_child(showcase)
	# Hide gameplay HUD layers so the asset review image is clean.
	for child in gameplay.get_children():
		if child is CanvasLayer:
			child.visible = false
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(24.0, 20.0)
	ground.mesh = ground_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.105, 0.12, 0.13)
	ground_material.roughness = 0.92
	ground.material_override = ground_material
	ground.position = Vector3(0.0, -0.04, 0.0)
	showcase.add_child(ground)
	var vehicle_specs := [
		{"name": "Lamborghini", "model": "lamborghini", "color": Color(0.92, 0.68, 0.035)},
		{"name": "Ferrari", "model": "ferrari", "color": Color(0.78, 0.035, 0.025)},
		{"name": "Peugeot Pars", "model": "peugeot_pars", "color": Color(0.72, 0.74, 0.76)},
		{"name": "Peugeot 206", "model": "peugeot_206", "color": Color(0.045, 0.22, 0.72)},
		{"name": "Pride", "model": "pride", "color": Color(0.12, 0.14, 0.16)},
		{"name": "Blue Nissan", "model": "nissan_pickup", "color": Color(0.035, 0.22, 0.72)}
	]
	for index in range(vehicle_specs.size()):
		var spec: Dictionary = vehicle_specs[index]
		var display_car := Node3D.new()
		display_car.name = String(spec["name"]).replace(" ", "_")
		display_car.position = Vector3(float(index % 3) * 6.0 - 6.0, 0.0, float(index / 3) * 7.0 - 3.5)
		showcase.add_child(display_car)
		gameplay.call("_build_traffic_car_model", display_car, spec["color"], String(spec["model"]))
	var lineup_camera := Camera3D.new()
	lineup_camera.name = "PreviewVehicleLineupCamera"
	showcase.add_child(lineup_camera)
	lineup_camera.position = Vector3(11.5, 12.0, 17.5)
	lineup_camera.look_at(Vector3(0.0, 0.45, 0.0), Vector3.UP)
	lineup_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	lineup_camera.size = 20.5
	lineup_camera.current = true
	await create_timer(1.0).timeout
	var lineup_image := root.get_texture().get_image()
	var lineup_error := lineup_image.save_png(output_dir.path_join("mika-city-six-vehicles.png"))
	if lineup_error != OK:
		push_error("Could not save six-vehicle lineup preview: %s" % lineup_error)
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
