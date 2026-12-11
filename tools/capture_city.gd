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

	# The five-second branded splash is part of the player experience, but
	# automated screenshots must show the actual city rather than the overlay.
	var startup_splash := gameplay.get_node_or_null("StartupSplash")
	if startup_splash != null:
		startup_splash.queue_free()
		await process_frame
	if gameplay.get_node_or_null("StartupSplash") != null:
		push_error("Startup splash still covers the gameplay preview.")
		quit(1)
		return

	# Preserve diagnostic screenshots even when a later physics assertion fails.
	var early_output_dir := OS.get_environment("GITHUB_WORKSPACE").path_join("city-preview")
	var early_mkdir_error := DirAccess.make_dir_recursive_absolute(early_output_dir)
	if early_mkdir_error != OK and early_mkdir_error != ERR_ALREADY_EXISTS:
		push_error("Could not create early preview output directory: %s" % early_mkdir_error)
		quit(1)
		return
	var early_street_camera := gameplay.get_node_or_null("PlayerVehicle/ThirdPersonCamera") as Camera3D
	var early_player_vehicle := gameplay.get_node_or_null("PlayerVehicle") as Node3D
	var early_overview_camera := gameplay.get_node_or_null("CityOverviewCamera") as Camera3D
	if early_street_camera != null and early_player_vehicle != null:
		early_street_camera.current = true
		early_street_camera.global_position = early_player_vehicle.global_position + Vector3(0.8, 4.6, 10.5)
		early_street_camera.look_at(early_player_vehicle.global_position + Vector3(0.0, 1.0, -12.0), Vector3.UP)
		early_street_camera.fov = 62.0
		await create_timer(0.6).timeout
		var early_street_image := root.get_texture().get_image()
		var early_street_error := early_street_image.save_png(early_output_dir.path_join("diagnostic-car-grounding.png"))
		if early_street_error != OK:
			push_warning("Could not save early car diagnostic view: %s" % early_street_error)
	# Driver cockpit review capture (current first-person camera and real dashboard).
# Dedicated first-person cockpit capture: use the real gameplay camera and
	# the live dashboard, not a mock-up or an editor viewport.
	if early_player_vehicle != null and gameplay.has_method("_set_camera_mode"):
		gameplay.call("_set_camera_mode", "first")
		await create_timer(0.9).timeout
		var first_person_image := root.get_texture().get_image()
		if first_person_image.save_png(early_output_dir.path_join("driver-cockpit-first-person.png")) != OK:
			push_error("Could not save first-person cockpit preview.")
			quit(1)
			return
	if early_overview_camera != null:
		early_overview_camera.current = true
		early_overview_camera.global_position = Vector3(0.0, 660.0, 0.0)
		early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		early_overview_camera.fov = 72.0
		await create_timer(0.6).timeout
		var early_aerial_image := root.get_texture().get_image()
		var early_aerial_error := early_aerial_image.save_png(early_output_dir.path_join("diagnostic-city-aerial.png"))
		if early_aerial_error != OK:
			push_warning("Could not save early city aerial view: %s" % early_aerial_error)
	await process_frame

	# Phase 1 has its own focused validation and preview set. Do not run
	# later-phase checks for traffic, signage, landmarks, planters or density.
	var mountain_tunnel_specs: Array[Dictionary] = [
		{"label": "west", "axis": -60.0, "portal": "WestMountainTunnelPortal", "collision": "WestMountainTunnelCollision", "frame": "WestMountainTunnelEntryFrame", "approach_surface": "WestTunnelApproachRoadSurface", "interior_surface": "WestTunnelInteriorRoadSurface"},
		{"label": "central", "axis": 0.0, "portal": "MountainTunnelPortal", "collision": "MountainTunnelCollision", "frame": "CentralMountainTunnelEntryFrame", "approach_surface": "MountainApproachRoadSurface", "interior_surface": "MountainTunnelInteriorRoadSurface"},
		{"label": "east", "axis": 60.0, "portal": "EastMountainTunnelPortal", "collision": "EastMountainTunnelCollision", "frame": "EastMountainTunnelEntryFrame", "approach_surface": "EastTunnelApproachRoadSurface", "interior_surface": "EastTunnelInteriorRoadSurface"}
	]
	var legacy_building_placement_removed := bool(gameplay.get_meta("legacy_building_placement_removed", false))
	if legacy_building_placement_removed:
		var reusable_building_paths: Array[String] = [
			"res://assets/tevy/city/apartment-block_lod1.glb",
			"res://assets/tevy/city/office-tower_lod1.glb",
			"res://assets/tevy/city/corner-shop-block_lod1.glb",
			"res://assets/tevy/city/hospital-building_lod1.glb",
			"res://assets/tevy/city/fire-station_lod1.glb",
			"res://assets/tevy/city/fuel-station_lod1.glb"
		]
		for reusable_path in reusable_building_paths:
			if not ResourceLoader.exists(reusable_path):
				push_error("Reusable building source asset is missing: " + reusable_path)
				quit(1)
				return
		print("Legacy city-block placement generators removed; reusable building models retained.")
		if early_overview_camera != null:
			early_overview_camera.global_position = Vector3(0.0, 660.0, 0.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 72.0
			await create_timer(0.6).timeout
			var phase1_aerial := root.get_texture().get_image()
			if phase1_aerial.save_png(early_output_dir.path_join("phase1-city-aerial.png")) != OK:
				push_error("Could not save phase 1 aerial preview.")
				quit(1)
				return

			# One true full-map frame, wide enough to include the city, harbour,
			# airport approaches and northern recreation/mountain edge together.
			early_overview_camera.global_position = Vector3(70.0, 900.0, 110.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 84.0
			await create_timer(0.8).timeout
			var whole_city_day := root.get_texture().get_image()
			if whole_city_day.save_png(early_output_dir.path_join("whole-city-overview.png")) != OK:
				push_error("Could not save whole-city overview.")
				quit(1)
				return
			early_overview_camera.global_position = Vector3(30.0, 78.0, 30.0)
			early_overview_camera.fov = 42.0
			await create_timer(0.6).timeout
			var phase1_park := root.get_texture().get_image()
			if phase1_park.save_png(early_output_dir.path_join("phase1-park-area.png")) != OK:
				push_error("Could not save phase 1 park preview.")
				quit(1)
				return

			# Capture B08 itself in the early rebuild branch. The generic park frame
			# above looks at the central park, not the north-east B08 parcel.
			early_overview_camera.global_position = Vector3(140.0, 195.0, -140.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 42.0
			await create_timer(0.8).timeout
			var b08_complete_park_image := root.get_texture().get_image()
			if b08_complete_park_image.save_png(early_output_dir.path_join("b08-complete-park-aerial.png")) != OK:
				push_error("Could not save complete B08 park aerial preview.")
				quit(1)
				return

			early_overview_camera.global_position = Vector3(238.0, 145.0, -12.0)
			early_overview_camera.look_at(Vector3(140.0, 1.0, -140.0), Vector3.UP)
			early_overview_camera.fov = 54.0
			await create_timer(0.8).timeout
			var b08_perspective_image := root.get_texture().get_image()
			if b08_perspective_image.save_png(early_output_dir.path_join("b08-park-perspective.png")) != OK:
				push_error("Could not save B08 park perspective preview.")
				quit(1)
				return

			# Road-focused captures make curb/sidewalk continuity and roundabout geometry
			# reviewable without reactivating any legacy building placement code.
			early_overview_camera.global_position = Vector3(8.0, 115.0, 34.0)
			early_overview_camera.look_at(Vector3(0.0, 0.0, 22.0), Vector3.UP)
			early_overview_camera.fov = 58.0
			await create_timer(0.6).timeout
			var phase1_roads := root.get_texture().get_image()
			if phase1_roads.save_png(early_output_dir.path_join("phase1-road-network.png")) != OK:
				push_error("Could not save phase 1 road network preview.")
				quit(1)
				return
			early_overview_camera.global_position = Vector3(20.0, 34.0, 26.0)
			early_overview_camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
			early_overview_camera.fov = 54.0
			await create_timer(0.6).timeout
			var phase1_roundabout := root.get_texture().get_image()
			if phase1_roundabout.save_png(early_output_dir.path_join("phase1-roundabout-detail.png")) != OK:
				push_error("Could not save phase 1 roundabout detail preview.")
				quit(1)
				return

		# Capture real night-mode street lighting at road level and from above.
		# This makes lamp direction, bulb visibility and the actual road illumination
		# easy to review without changing the saved daytime environment.
		if gameplay.has_method("_set_night_mode"):
			gameplay.call("_set_night_mode", true)
			await create_timer(0.8).timeout
			early_overview_camera.global_position = Vector3(-39.0, 7.5, -46.0)
			early_overview_camera.look_at(Vector3(-60.0, 1.0, -60.0), Vector3.UP)
			early_overview_camera.fov = 68.0
			await create_timer(0.8).timeout
			var night_street_image := root.get_texture().get_image()
			if night_street_image.save_png(early_output_dir.path_join("night-street-lighting-closeup.png")) != OK:
				push_error("Could not save night street-lighting close-up.")
				quit(1)
				return

			# Dedicated east/west middle-link views verify the formerly sparse lamp runs.
			early_overview_camera.global_position = Vector3(150.0, 9.0, 0.0)
			early_overview_camera.look_at(Vector3(190.0, 0.0, 0.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_east_middle_link := root.get_texture().get_image()
			if night_east_middle_link.save_png(early_output_dir.path_join("night-east-middle-connector.png")) != OK:
				push_error("Could not save east middle connector night view.")
				quit(1)
				return

			early_overview_camera.global_position = Vector3(-150.0, 9.0, 0.0)
			early_overview_camera.look_at(Vector3(-190.0, 0.0, 0.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_west_middle_link := root.get_texture().get_image()
			if night_west_middle_link.save_png(early_output_dir.path_join("night-west-middle-connector.png")) != OK:
				push_error("Could not save west middle connector night view.")
				quit(1)
				return

			# Route-level night views make it possible to verify the perimeter,
			# harbour, mountain and airport approaches rather than judging only downtown.
			early_overview_camera.global_position = Vector3(245.0, 10.0, -224.0)
			early_overview_camera.look_at(Vector3(270.0, 0.0, -220.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_east_collector := root.get_texture().get_image()
			if night_east_collector.save_png(early_output_dir.path_join("night-east-collector-road.png")) != OK:
				push_error("Could not save east collector night view.")
				quit(1)
				return

			early_overview_camera.global_position = Vector3(-76.0, 11.0, 145.0)
			early_overview_camera.look_at(Vector3(-76.0, 0.0, 174.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_harbour_access := root.get_texture().get_image()
			if night_harbour_access.save_png(early_output_dir.path_join("night-harbour-access-road.png")) != OK:
				push_error("Could not save harbour access night view.")
				quit(1)
				return

			early_overview_camera.global_position = Vector3(105.0, 12.0, -305.0)
			early_overview_camera.look_at(Vector3(128.0, 0.0, -300.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_mountain_road := root.get_texture().get_image()
			if night_mountain_road.save_png(early_output_dir.path_join("night-mountain-approach.png")) != OK:
				push_error("Could not save mountain approach night view.")
				quit(1)
				return

			# Validate all three imported tunnel hierarchies before taking screenshots.
			# The source GLB may contain an importer wrapper, so the gameplay builder
			# must find the liner and portal recursively rather than assuming child indices.
			for tunnel_spec in mountain_tunnel_specs:
				var tunnel_label := String(tunnel_spec["label"])
				var tunnel_portal := gameplay.get_node_or_null(String(tunnel_spec["portal"])) as Node3D
				if tunnel_portal == null:
					push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: missing " + tunnel_label + " portal root.")
					quit(1)
					return
				var liner_count := 0
				var rib_count := 0
				for tunnel_node in tunnel_portal.find_children("*", "Node3D", true, false):
					var tunnel_node_name := String(tunnel_node.name).to_lower().replace("_", "")
					if tunnel_node_name.contains("linersection"):
						liner_count += 1
					if tunnel_node_name.contains("structuralrib"):
						rib_count += 1
				if liner_count != 6 or rib_count != 5:
					push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s liner_count=%d rib_count=%d." % [tunnel_label, liner_count, rib_count])
					quit(1)
					return
				if absf(float(tunnel_portal.get_meta("mika_tunnel_length_m", 0.0)) - 60.0) > 0.01 or absf(tunnel_portal.position.z + 325.0) > 0.01:
					push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s portal must start at Z=-326 and span 60 m." % tunnel_label)
					quit(1)
					return
				var tunnel_frame := gameplay.get_node_or_null(String(tunnel_spec["frame"])) as Node3D
				if tunnel_frame == null or absf(tunnel_frame.position.z + 330.0) > 0.01:
					push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s entry frame is missing or not clear of the collector sidewalk." % tunnel_label)
					quit(1)
					return
				var tunnel_collision := gameplay.get_node_or_null(String(tunnel_spec["collision"])) as StaticBody3D
				if tunnel_collision == null or tunnel_collision.get_child_count() != 3:
					push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s needs two wall colliders and one roof collider." % tunnel_label)
					quit(1)
					return
				for collision_child in tunnel_collision.get_children():
					var collision_shape_node := collision_child as CollisionShape3D
					if collision_shape_node == null or not (collision_shape_node.shape is BoxShape3D):
						push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s contains a non-box tunnel collider." % tunnel_label)
						quit(1)
						return
					if absf((collision_shape_node.shape as BoxShape3D).size.z - 60.0) > 0.01:
						push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s collision does not span the full 60 m." % tunnel_label)
						quit(1)
						return
				for surface_key in ["approach_surface", "interior_surface"]:
					if gameplay.get_node_or_null(String(tunnel_spec[surface_key])) == null:
						push_error("MOUNTAIN_TUNNEL_STRUCTURE_FAIL: %s is missing %s." % [tunnel_label, surface_key])
						quit(1)
						return
			for forbidden_node_name in ["RoadsideRockCut", "MountainBridge", "CreekBridge"]:
				if gameplay.find_child(forbidden_node_name, true, false) != null:
					push_error("MOUNTAIN_TUNNEL_CLEANUP_FAIL: obsolete north-side prop remains: " + forbidden_node_name)
					quit(1)
					return
			print("MOUNTAIN_TUNNEL_STRUCTURE_OK: three portals; six full liner modules, 60 m road/collision each, entry frames clear of collector sidewalks.")

			# Use an independent camera attached directly to the SceneTree root.
			# The gameplay overview camera can be overridden by gameplay camera logic,
			# which caused the previous tunnel captures to show the wrong distant view.
			var tunnel_inspection_camera := Camera3D.new()
			tunnel_inspection_camera.name = "TunnelInspectionCamera"
			tunnel_inspection_camera.near = 0.05
			tunnel_inspection_camera.far = 1200.0
			tunnel_inspection_camera.fov = 58.0
			root.add_child(tunnel_inspection_camera)

			tunnel_inspection_camera.global_position = Vector3(0.0, 5.2, -312.0)
			tunnel_inspection_camera.look_at(Vector3(0.0, 3.2, -342.0), Vector3.UP)
			tunnel_inspection_camera.make_current()
			await process_frame
			await create_timer(0.8).timeout
			var tunnel_approach_image := root.get_texture().get_image()
			if tunnel_approach_image.save_png(early_output_dir.path_join("mountain-tunnel-approach-detail.png")) != OK:
				push_error("Could not save mountain tunnel approach detail.")
				quit(1)
				return

			tunnel_inspection_camera.global_position = Vector3(0.0, 4.4, -337.0)
			tunnel_inspection_camera.look_at(Vector3(0.0, 4.4, -382.0), Vector3.UP)
			tunnel_inspection_camera.make_current()
			await process_frame
			await create_timer(0.8).timeout
			var tunnel_interior_image := root.get_texture().get_image()
			if tunnel_interior_image.save_png(early_output_dir.path_join("mountain-tunnel-interior-detail.png")) != OK:
				push_error("Could not save mountain tunnel interior detail.")
				quit(1)
				return

			tunnel_inspection_camera.global_position = Vector3(13.5, 6.0, -356.0)
			tunnel_inspection_camera.look_at(Vector3(0.0, 4.2, -356.0), Vector3.UP)
			tunnel_inspection_camera.make_current()
			await process_frame
			await create_timer(0.8).timeout
			var tunnel_side_image := root.get_texture().get_image()
			if tunnel_side_image.save_png(early_output_dir.path_join("mountain-tunnel-side-clearance.png")) != OK:
				push_error("Could not save mountain tunnel side-clearance view.")
				quit(1)
				return
			# Separate real rendered frames for the western and eastern entrances and interiors.
			for side_tunnel_spec in mountain_tunnel_specs:
				if String(side_tunnel_spec["label"]) == "central":
					continue
				var side_axis := float(side_tunnel_spec["axis"])
				var side_label := String(side_tunnel_spec["label"])
				tunnel_inspection_camera.global_position = Vector3(side_axis, 5.2, -312.0)
				tunnel_inspection_camera.look_at(Vector3(side_axis, 3.2, -342.0), Vector3.UP)
				tunnel_inspection_camera.make_current()
				await process_frame
				await create_timer(0.8).timeout
				var side_approach_image := root.get_texture().get_image()
				if side_approach_image.save_png(early_output_dir.path_join("mountain-tunnel-" + side_label + "-approach.png")) != OK:
					push_error("Could not save " + side_label + " tunnel approach preview.")
					quit(1)
					return
				tunnel_inspection_camera.global_position = Vector3(side_axis, 4.4, -337.0)
				tunnel_inspection_camera.look_at(Vector3(side_axis, 4.4, -382.0), Vector3.UP)
				tunnel_inspection_camera.make_current()
				await process_frame
				await create_timer(0.8).timeout
				var side_interior_image := root.get_texture().get_image()
				if side_interior_image.save_png(early_output_dir.path_join("mountain-tunnel-" + side_label + "-interior.png")) != OK:
					push_error("Could not save " + side_label + " tunnel interior preview.")
					quit(1)
					return
			tunnel_inspection_camera.queue_free()

			early_overview_camera.global_position = Vector3(365.0, 12.0, -270.0)
			early_overview_camera.look_at(Vector3(370.0, 0.0, -300.0), Vector3.UP)
			early_overview_camera.fov = 66.0
			await create_timer(0.7).timeout
			var night_airport_access := root.get_texture().get_image()
			if night_airport_access.save_png(early_output_dir.path_join("night-airport-access-road.png")) != OK:
				push_error("Could not save airport access night view.")
				quit(1)
				return
			early_overview_camera.global_position = Vector3(0.0, 185.0, 0.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 72.0
			await create_timer(0.8).timeout
			var night_aerial_image := root.get_texture().get_image()
			if night_aerial_image.save_png(early_output_dir.path_join("night-city-lighting-aerial.png")) != OK:
				push_error("Could not save night city-lighting aerial preview.")
				quit(1)
				return

			# Matching full-map night frame for inspection of perimeter lamp coverage.
			early_overview_camera.global_position = Vector3(70.0, 900.0, 110.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 84.0
			await create_timer(0.8).timeout
			var whole_city_night := root.get_texture().get_image()
			if whole_city_night.save_png(early_output_dir.path_join("whole-city-night-overview.png")) != OK:
				push_error("Could not save whole-city night overview.")
				quit(1)
				return
			gameplay.call("_set_night_mode", false)
		else:
			push_error("Night-mode control is missing; cannot capture night lighting.")
			quit(1)
			return

		# Real vehicle-collider driveability tests must run in this early phase too.
		# The old later-phase validation is intentionally skipped while legacy
		# building placement is disabled; do not let that skip the road tests.
		var player_body := gameplay.get_node_or_null("PlayerVehicle") as CharacterBody3D
		if player_body == null:
			push_error("Player vehicle is missing; cannot run curve clearance tests.")
			quit(1)
			return
		var saved_mask := player_body.collision_mask
		player_body.collision_mask = 1
		var route_failure := ""
		var tested_samples := 0

		# Sweep the actual player collider along each of the three northbound
		# avenues, across the Z=-320 collector, through the complete tunnel and
		# just beyond its exit into the mountain recreation area.
		for tunnel_spec in mountain_tunnel_specs:
			var tunnel_points := PackedVector3Array()
			var tunnel_axis := float(tunnel_spec["axis"])
			for sample_index in range(142):
				var tunnel_z := -300.0 - float(sample_index) * 0.65
				tunnel_points.append(Vector3(tunnel_axis, 0.10, tunnel_z))
			var tunnel_sweep_result := _sweep_vehicle_route(player_body, tunnel_points)
			if not tunnel_sweep_result.is_empty():
				route_failure = "mountain tunnel %s axis_x=%.1f %s" % [String(tunnel_spec["label"]), tunnel_axis, tunnel_sweep_result]
				break
			tested_samples += tunnel_points.size() - 1
		if route_failure.is_empty():
			print("MOUNTAIN_TUNNEL_DRIVEABILITY_OK: three full-size vehicle sweeps from Z=-300 to Z=-391.65.")

		# Four north-perimeter cubic quarter-turns.
		for edge_value in [220.0, 320.0]:
			var edge: float = float(edge_value)
			var radius := 34.0
			var start_x := edge - radius
			var handle := radius * 0.55228475
			for corner_side in [-1.0, 1.0]:
				var p0 := Vector3(corner_side * start_x, 0.10, -edge)
				var p1 := Vector3(corner_side * (start_x + handle), 0.10, -edge)
				var p2 := Vector3(corner_side * edge, 0.10, -start_x - handle)
				var p3 := Vector3(corner_side * edge, 0.10, -start_x)
				var route_points := PackedVector3Array()
				for sample_index in range(65):
					var t := float(sample_index) / 64.0
					var one_minus := 1.0 - t
					route_points.append(
						one_minus * one_minus * one_minus * p0
						+ 3.0 * one_minus * one_minus * t * p1
						+ 3.0 * one_minus * t * t * p2
						+ t * t * t * p3
					)
				var route_result := _sweep_vehicle_route(player_body, route_points)
				if not route_result.is_empty():
					route_failure = "perimeter edge=%d side=%d %s" % [int(edge), int(corner_side), route_result]
					break
				tested_samples += route_points.size() - 1
			if not route_failure.is_empty():
				break

		# Airport-to-city S-curve: both ends are tangent to the northbound road axis.
		if route_failure.is_empty():
			var airport_p0 := Vector3(320.0, 0.10, -220.0)
			var airport_p1 := Vector3(390.0, 0.10, -220.0)
			var airport_p2 := Vector3(430.0, 0.10, -330.0)
			var airport_p3 := Vector3(406.0, 0.10, -370.0)
			var airport_points := PackedVector3Array()
			for sample_index in range(65):
				var t := float(sample_index) / 64.0
				var one_minus := 1.0 - t
				airport_points.append(
					one_minus * one_minus * one_minus * airport_p0
					+ 3.0 * one_minus * one_minus * t * airport_p1
					+ 3.0 * one_minus * t * t * airport_p2
					+ t * t * t * airport_p3
				)
			var airport_result := _sweep_vehicle_route(player_body, airport_points)
			if not airport_result.is_empty():
				route_failure = "airport access " + airport_result
			else:
				tested_samples += airport_points.size() - 1

		# Airport-to-city merge turn: westbound approach arcs south into the
		# north/south collector inside the 36 m asphalt apron.
		if route_failure.is_empty():
			var merge_p0 := Vector3(336.0, 0.10, -220.0)
			var merge_p1 := Vector3(327.163, 0.10, -220.0)
			var merge_p2 := Vector3(320.0, 0.10, -212.837)
			var merge_p3 := Vector3(320.0, 0.10, -204.0)
			var merge_points := PackedVector3Array()
			for sample_index in range(65):
				var t := float(sample_index) / 64.0
				var one_minus := 1.0 - t
				merge_points.append(
					one_minus * one_minus * one_minus * merge_p0
					+ 3.0 * one_minus * one_minus * t * merge_p1
					+ 3.0 * one_minus * t * t * merge_p2
					+ t * t * t * merge_p3
				)
			var merge_result := _sweep_vehicle_route(player_body, merge_points)
			if not merge_result.is_empty():
				route_failure = "airport-to-city right turn " + merge_result
			else:
				tested_samples += merge_points.size() - 1

		# Sweep a full-size player vehicle around every roundabout lane. This
		# catches island/kerb intrusions and missing collision on diagonal arcs.
		if route_failure.is_empty():
			var roundabout_centres: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-60.0, 60.0), Vector2(60.0, -60.0)]
			var roundabout_lane_radius := (7.2 + 13.8) * 0.5
			for roundabout_center in roundabout_centres:
				var ring_points := PackedVector3Array()
				for sample_index in range(65):
					var angle := TAU * float(sample_index) / 64.0
					ring_points.append(Vector3(
						roundabout_center.x + cos(angle) * roundabout_lane_radius,
						0.10,
						roundabout_center.y + sin(angle) * roundabout_lane_radius
					))
				var ring_result := _sweep_vehicle_route(player_body, ring_points)
				if not ring_result.is_empty():
					route_failure = "roundabout centre=%s %s" % [str(roundabout_center), ring_result]
					break
				tested_samples += ring_points.size() - 1

		player_body.collision_mask = saved_mask
		if not route_failure.is_empty():
			push_error("Driveability test failed: player-car collider contacts world geometry: " + route_failure)
			quit(1)
			return
		print("DRIVEABILITY_CLEARANCE_OK: %d car-sized sweep samples across four perimeter turns, three roundabouts and airport access." % tested_samples)

		# Capture each perimeter corner and the airport access bend only after
		# all full-size vehicle collision sweeps have passed.
		if early_overview_camera == null:
			push_error("City overview camera is missing for corner/airport screenshots.")
			quit(1)
			return
		var corner_checks: Array[Dictionary] = [
			{"name": "inner-west", "position": Vector3(-203.0, 86.0, -203.0)},
			{"name": "inner-east", "position": Vector3(203.0, 86.0, -203.0)},
			{"name": "outer-west", "position": Vector3(-303.0, 100.0, -303.0)},
			{"name": "outer-east", "position": Vector3(303.0, 100.0, -303.0)}
		]
		for corner_check in corner_checks:
			var corner_position: Vector3 = corner_check["position"]
			early_overview_camera.global_position = corner_position
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 46.0
			await create_timer(0.6).timeout
			var corner_image := root.get_texture().get_image()
			var corner_error := corner_image.save_png(early_output_dir.path_join("perimeter-corner-" + str(corner_check["name"]) + ".png"))
			if corner_error != OK:
				push_error("Could not save perimeter corner preview: " + str(corner_check["name"]))
				quit(1)
				return

		early_overview_camera.global_position = Vector3(355.0, 210.0, -310.0)
		early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		early_overview_camera.fov = 50.0
		await create_timer(0.6).timeout
		var airport_turn_image := root.get_texture().get_image()
		if airport_turn_image.save_png(early_output_dir.path_join("airport-access-junction.png")) != OK:
			push_error("Could not save airport access turn preview.")
			quit(1)
			return

		# Dedicated harbour gameplay-camera diagnostics. These run in the early
		# rebuild branch too (the later full-city capture suite is intentionally skipped).
		var harbour_player := gameplay.get_node_or_null("PlayerVehicle") as Node3D
		var harbour_third_camera := gameplay.get_node_or_null("PlayerVehicle/ThirdPersonCamera") as Camera3D
		if harbour_player == null or harbour_third_camera == null:
			push_error("HARBOUR_CAMERA_TEST_FAILED: player or third-person camera is missing.")
			quit(1)
			return
		# Identify vessels by explicit metadata, not by a name suffix. Godot
		# automatically appends a numeric suffix to repeated sibling names, so
		# *_Berth silently missed all but the first rowboat and speedboat.
		var harbour_roots: Array[Node] = []
		for harbour_node in gameplay.find_children("*", "Node3D", true, false):
			if harbour_node.has_meta("mika_harbour_vessel"):
				harbour_roots.append(harbour_node)
		var harbour_mesh_total := 0
		var harbour_visible_roots := 0
		for vessel_candidate in harbour_roots:
			var vessel := vessel_candidate as Node3D
			var vessel_meshes := vessel.find_children("*", "MeshInstance3D", true, false)
			var vessel_visible_meshes := 0
			for vessel_mesh_candidate in vessel_meshes:
				var vessel_mesh := vessel_mesh_candidate as MeshInstance3D
				if vessel_mesh.is_visible_in_tree():
					vessel_visible_meshes += 1
			harbour_mesh_total += vessel_meshes.size()
			if vessel.is_visible_in_tree() and vessel_visible_meshes > 0:
				harbour_visible_roots += 1
			print("HARBOUR_VISIBILITY_AUDIT asset=", vessel.get_meta("mika_harbour_vessel"),
				" name=", vessel.name,
				" global_position=", vessel.global_position,
				" visible_in_tree=", vessel.is_visible_in_tree(),
				" mesh_count=", vessel_meshes.size(),
				" visible_mesh_count=", vessel_visible_meshes)
		print("HARBOUR_VISIBILITY_AUDIT_SUMMARY roots=", harbour_roots.size(),
			" visible_roots=", harbour_visible_roots, " total_meshes=", harbour_mesh_total)

		# Measure actual world-space mesh bounds after the vessels are inside the live
		# scene. This distinguishes a bad waterline from a camera/water occlusion issue.
		for vessel_candidate in harbour_roots:
			var vessel := vessel_candidate as Node3D
			var world_bounds := AABB()
			var has_world_bounds := false
			var hull_body_bounds := AABB()
			var has_hull_body := false
			for mesh_candidate in vessel.find_children("*", "MeshInstance3D", true, false):
				var mesh_node := mesh_candidate as MeshInstance3D
				if mesh_node.mesh == null:
					continue
				var mesh_world_bounds: AABB = mesh_node.mesh.get_aabb() * mesh_node.global_transform
				world_bounds = world_bounds.merge(mesh_world_bounds) if has_world_bounds else mesh_world_bounds
				has_world_bounds = true
				if mesh_node.name.to_lower() == "body":
					hull_body_bounds = mesh_world_bounds
					has_hull_body = true
			print("HARBOUR_WORLD_BOUNDS asset=", vessel.get_meta("mika_harbour_vessel"),
				" all_mesh_bounds=", world_bounds,
				" body_bounds_valid=", has_hull_body,
				" body_bounds=", hull_body_bounds,
				" water_surface_y=0.18")
		print("HARBOUR_CAMERA_TRANSFORM position=", harbour_third_camera.global_position,
			" forward=", -harbour_third_camera.global_basis.z,
			" fov=", harbour_third_camera.fov,
			" near=", harbour_third_camera.near, " far=", harbour_third_camera.far)
		if harbour_roots.size() != 9 or harbour_visible_roots != 9:
			push_error("HARBOUR_CAMERA_TEST_FAILED: expected nine loaded and visible vessel roots; found %d roots and %d visible." % [harbour_roots.size(), harbour_visible_roots])
			quit(1)
			return

		# Snapshot all live gameplay transforms/settings before temporary camera tests.
		# The capture tool must leave the instantiated scene in its original state.
		var saved_player_transform: Transform3D = harbour_player.global_transform
		var saved_camera_transform: Transform3D = harbour_third_camera.global_transform
		var saved_camera_fov: float = harbour_third_camera.fov
		var saved_camera_near: float = harbour_third_camera.near
		var saved_camera_far: float = harbour_third_camera.far
		var saved_camera_current: bool = harbour_third_camera.current

		# Dedicated close inspection of the corrected wooden jetty and its two
		# moored craft. Aim at the deck collider centre so the visual and collision
		# alignment can be judged together in an actual rendered frame.
		var jetty_deck := gameplay.find_child("WoodenJettyDeckCollision", true, false) as Node3D
		if jetty_deck == null:
			push_error("JETTY_BERTHING_TEST_FAILED: wooden jetty deck/collider is missing.")
			quit(1)
			return
		var jetty_target := jetty_deck.global_position + Vector3(0.0, 0.6, 0.0)
		var jetty_camera := harbour_third_camera
		jetty_camera.current = true
		jetty_camera.global_position = jetty_target + Vector3(13.0, 9.0, 13.0)
		jetty_camera.look_at(jetty_target, Vector3.UP)
		jetty_camera.fov = 48.0
		await create_timer(0.8).timeout
		var jetty_oblique_image := root.get_texture().get_image()
		if jetty_oblique_image.save_png(early_output_dir.path_join("harbour-wooden-jetty-berthing-oblique.png")) != OK:
			push_error("Could not save wooden jetty berthing oblique preview.")
			quit(1)
			return
		jetty_camera.global_position = jetty_target + Vector3(0.0, 18.0, 1.5)
		jetty_camera.look_at(jetty_target, Vector3.FORWARD)
		jetty_camera.fov = 42.0
		await create_timer(0.8).timeout
		var jetty_topdown_image := root.get_texture().get_image()
		if jetty_topdown_image.save_png(early_output_dir.path_join("harbour-wooden-jetty-berthing-topdown.png")) != OK:
			push_error("Could not save wooden jetty berthing top-down preview.")
			quit(1)
			return

		# Put the actual player car at the southern beach edge, facing into the bay.
		# Explicitly aim the real third-person camera along the vehicle's forward
		# sightline; changing the parent vehicle yaw alone does not guarantee that
		# a camera whose transform was temporarily overridden is aimed at the ships.
		harbour_player.global_position = Vector3(-128.0, 0.73, 420.0)
		harbour_player.global_rotation = Vector3(0.0, -0.22, 0.0)
		harbour_third_camera.current = true
		harbour_third_camera.far = 1500.0
		harbour_third_camera.global_position = harbour_player.global_transform * Vector3(0.0, 5.2, 9.0)
		harbour_third_camera.look_at(Vector3(-101.0, 7.0, 302.0), Vector3.UP)
		await create_timer(0.9).timeout
		var harbour_cargo_third_person := root.get_texture().get_image()
		if harbour_cargo_third_person.save_png(early_output_dir.path_join("harbour-third-person-south-beach.png")) != OK:
			push_error("Could not save southern-beach third-person harbour view.")
			quit(1)
			return

		# Turn the player and camera toward the passenger ferry from the same beach point.
		harbour_player.global_rotation = Vector3(0.0, -0.84, 0.0)
		harbour_third_camera.global_position = harbour_player.global_transform * Vector3(0.0, 5.2, 9.0)
		harbour_third_camera.look_at(Vector3(-52.0, 7.0, 352.0), Vector3.UP)
		await create_timer(0.9).timeout
		var harbour_ferry_third_person := root.get_texture().get_image()
		if harbour_ferry_third_person.save_png(early_output_dir.path_join("harbour-third-person-ferry-view.png")) != OK:
			push_error("Could not save passenger-ferry third-person harbour view.")
			quit(1)
			return

		# A camera placed just above the waterline isolates occlusion from shoreline geometry.
		harbour_third_camera.global_position = Vector3(-128.0, 8.0, 405.0)
		harbour_third_camera.look_at(Vector3(-101.0, 8.0, 302.0), Vector3.UP)
		await create_timer(0.9).timeout
		var harbour_low_oblique := root.get_texture().get_image()
		if harbour_low_oblique.save_png(early_output_dir.path_join("harbour-low-oblique-visibility.png")) != OK:
			push_error("Could not save low-oblique harbour visibility view.")
			quit(1)
			return

		# Underwater inspection requested for the harbour vessels. Keep the
		# camera below the 0.18 m waterline and aim through the basin at the ships.
		# Capture once with water present, then once with water hidden so the opaque
		# water surface cannot mask the actual hull elevation.
		var underwater_camera_position := Vector3(-128.0, -4.0, 405.0)
		var underwater_look_target := Vector3(-76.0, -2.0, 348.0)
		harbour_third_camera.global_position = underwater_camera_position
		harbour_third_camera.look_at(underwater_look_target, Vector3.UP)
		harbour_third_camera.fov = 68.0
		await create_timer(0.7).timeout
		var underwater_with_water := root.get_texture().get_image()
		if underwater_with_water.save_png(early_output_dir.path_join("harbour-underwater-camera-water-visible.png")) != OK:
			push_error("Could not save underwater harbour view with water visible.")
			quit(1)
			return
		var underwater_harbour_water := gameplay.get_node_or_null("HarbourWater") as MeshInstance3D
		var underwater_open_sea := gameplay.get_node_or_null("OpenSouthSea") as MeshInstance3D
		var underwater_harbour_was_visible := underwater_harbour_water.visible if underwater_harbour_water != null else false
		var underwater_open_sea_was_visible := underwater_open_sea.visible if underwater_open_sea != null else false
		if underwater_harbour_water != null:
			underwater_harbour_water.visible = false
		if underwater_open_sea != null:
			underwater_open_sea.visible = false
		await create_timer(0.7).timeout
		var underwater_no_water := root.get_texture().get_image()
		if underwater_no_water.save_png(early_output_dir.path_join("harbour-underwater-camera-water-hidden.png")) != OK:
			push_error("Could not save underwater harbour view with water hidden.")
			quit(1)
			return
		if underwater_harbour_water != null:
			underwater_harbour_water.visible = underwater_harbour_was_visible
		if underwater_open_sea != null:
			underwater_open_sea.visible = underwater_open_sea_was_visible
		await process_frame

		# Repeat the identical view with both opaque water meshes hidden. If ships
		# become readable here, the water plane/shoreline is the occluder, not their height.
		var harbour_water := gameplay.get_node_or_null("HarbourWater") as MeshInstance3D
		var open_sea := gameplay.get_node_or_null("OpenSouthSea") as MeshInstance3D
		var harbour_water_was_visible := harbour_water.visible if harbour_water != null else false
		var open_sea_was_visible := open_sea.visible if open_sea != null else false
		if harbour_water != null:
			harbour_water.visible = false
		if open_sea != null:
			open_sea.visible = false
		await create_timer(0.7).timeout
		var harbour_no_water_image := root.get_texture().get_image()
		if harbour_no_water_image.save_png(early_output_dir.path_join("harbour-third-person-no-water.png")) != OK:
			push_error("Could not save harbour no-water diagnostic view.")
			quit(1)
			return
		if harbour_water != null:
			harbour_water.visible = harbour_water_was_visible
		if open_sea != null:
			open_sea.visible = open_sea_was_visible
		await process_frame

		# Raise the same third-person camera while keeping the player and vessel
		# positions unchanged. This isolates camera sightline from vessel placement.
		var ferry_root: Node3D = null
		var cargo_root: Node3D = null
		for vessel_candidate in harbour_roots:
			var vessel := vessel_candidate as Node3D
			var source_path := str(vessel.get_meta("mika_harbour_vessel"))
			if source_path.contains("car-ferry"):
				ferry_root = vessel
			elif source_path.contains("container-ship"):
				cargo_root = vessel
		var target_point := Vector3(-101.0, 8.0, 302.0)
		if ferry_root != null and cargo_root != null:
			target_point = (ferry_root.global_position + cargo_root.global_position) * 0.5 + Vector3(0.0, 8.0, 0.0)
		harbour_third_camera.global_position = Vector3(-128.0, 27.0, 405.0)
		harbour_third_camera.look_at(target_point, Vector3.UP)
		await create_timer(0.7).timeout
		var harbour_elevated_camera := root.get_texture().get_image()
		if harbour_elevated_camera.save_png(early_output_dir.path_join("harbour-third-person-elevated-camera.png")) != OK:
			push_error("Could not save elevated third-person harbour view.")
			quit(1)
			return


		# Temporary inverse test requested for harbour visibility:
		# compare a low top-down view with a higher one, without moving any vessel.
		harbour_third_camera.current = true
		harbour_third_camera.global_position = Vector3(-128.0, 92.0, 320.0)
		harbour_third_camera.look_at(Vector3(-128.0, 0.18, 320.0), Vector3.FORWARD)
		harbour_third_camera.fov = 58.0
		await create_timer(0.8).timeout
		var harbour_high_topdown := root.get_texture().get_image()
		if harbour_high_topdown.save_png(early_output_dir.path_join("harbour-topdown-high-normal-water.png")) != OK:
			push_error("Could not save high top-down harbour diagnostic.")
			quit(1)
			return

		harbour_third_camera.global_position = Vector3(-128.0, 34.0, 320.0)
		harbour_third_camera.look_at(Vector3(-128.0, 0.18, 320.0), Vector3.FORWARD)
		harbour_third_camera.fov = 52.0
		await create_timer(0.8).timeout
		var harbour_low_topdown := root.get_texture().get_image()
		if harbour_low_topdown.save_png(early_output_dir.path_join("harbour-topdown-low-normal-water.png")) != OK:
			push_error("Could not save low top-down harbour diagnostic.")
			quit(1)
			return

		# Replace only the two water surfaces' materials for one frame set.
		# The original material overrides are restored immediately afterwards;
		# no saved scene/resource or vessel transform is edited by this test.
		var opaque_test_material := StandardMaterial3D.new()
		opaque_test_material.albedo_color = Color(0.95, 0.08, 0.72, 1.0)
		opaque_test_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		opaque_test_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		opaque_test_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		opaque_test_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var diagnostic_harbour_water := gameplay.get_node_or_null("HarbourWater") as MeshInstance3D
		var diagnostic_open_sea := gameplay.get_node_or_null("OpenSouthSea") as MeshInstance3D
		var saved_harbour_override: Material = diagnostic_harbour_water.material_override if diagnostic_harbour_water != null else null
		var saved_open_sea_override: Material = diagnostic_open_sea.material_override if diagnostic_open_sea != null else null
		if diagnostic_harbour_water != null:
			diagnostic_harbour_water.material_override = opaque_test_material
		if diagnostic_open_sea != null:
			diagnostic_open_sea.material_override = opaque_test_material
		harbour_third_camera.global_position = Vector3(-128.0, 92.0, 320.0)
		harbour_third_camera.look_at(Vector3(-128.0, 0.18, 320.0), Vector3.FORWARD)
		await create_timer(0.8).timeout
		var harbour_opaque_water_topdown := root.get_texture().get_image()
		if harbour_opaque_water_topdown.save_png(early_output_dir.path_join("harbour-topdown-opaque-water-test.png")) != OK:
			push_error("Could not save opaque-water harbour diagnostic.")
			if diagnostic_harbour_water != null:
				diagnostic_harbour_water.material_override = saved_harbour_override
			if diagnostic_open_sea != null:
				diagnostic_open_sea.material_override = saved_open_sea_override
			quit(1)
			return
		if diagnostic_harbour_water != null:
			diagnostic_harbour_water.material_override = saved_harbour_override
		if diagnostic_open_sea != null:
			diagnostic_open_sea.material_override = saved_open_sea_override
		await process_frame
		# Restore the normal gameplay camera and player state after all diagnostics.
		harbour_player.global_transform = saved_player_transform
		harbour_third_camera.global_transform = saved_camera_transform
		harbour_third_camera.fov = saved_camera_fov
		harbour_third_camera.near = saved_camera_near
		harbour_third_camera.far = saved_camera_far
		harbour_third_camera.current = saved_camera_current
		await process_frame
		print("HARBOUR_TEMP_DIAGNOSTICS: captured diagnostic views; original water materials, visibility, player transform and gameplay camera settings restored.")

		print("HARBOUR_CAMERA_TEST: PASS — nine vessel roots are loaded and visible; third-person beach views captured.")

		# Dedicated B08 views belong in this early phase because the legacy
		# building-placement guard intentionally exits below. Capture the full
		# park from the current real gameplay scene after restoring daytime light.
		if gameplay.has_method("_set_night_mode"):
			gameplay.call("_set_night_mode", false)
		if early_overview_camera != null:
			early_overview_camera.current = true
			early_overview_camera.global_position = Vector3(140.0, 205.0, -140.0)
			early_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			early_overview_camera.fov = 50.0
			await process_frame
			await create_timer(0.9).timeout
			var b08_aerial := root.get_texture().get_image()
			if b08_aerial.save_png(early_output_dir.path_join("b08-complete-park-aerial.png")) != OK:
				push_error("Could not save complete B08 park aerial preview.")
				quit(1)
				return

			early_overview_camera.global_position = Vector3(238.0, 145.0, -12.0)
			early_overview_camera.look_at(Vector3(140.0, 1.0, -140.0), Vector3.UP)
			early_overview_camera.fov = 54.0
			await process_frame
			await create_timer(0.9).timeout
			var b08_oblique := root.get_texture().get_image()
			if b08_oblique.save_png(early_output_dir.path_join("b08-park-perspective.png")) != OK:
				push_error("Could not save B08 park perspective preview.")
				quit(1)
				return
		print("B08_PARK_PREVIEWS: saved complete top-down and oblique gameplay renders.")
		print("Post-cleanup city preview captures and driveability tests saved.")
		quit()
		return

	# Asset integration is part of validation: fail instead of silently
	# accepting primitive fallbacks when imported GLB models are missing.
	var car_visual := gameplay.get_node_or_null("PlayerVehicle/CarVisual") as Node3D
	if car_visual == null or car_visual.get_child_count() == 0:
		push_error("Selected player car GLB did not load; refusing to capture fallback vehicle.")
		quit(1)
		return
	var hero_car := car_visual.get_child(0)
	if hero_car.name == "FallbackPlayerCar":
		push_error("Player car fell back to primitive geometry; refusing to capture.")
		quit(1)
		return

	# Verify every newly requested CC0 model is both importable and instantiated
	# in the live scene; a successful file download alone is not enough.
	var new_city_asset_paths: Array[String] = [
		"res://assets/tevy/rocks/rock-outcrop_lod2.glb",
		"res://assets/tevy/rocks/red-sandstone-mesa_lod2.glb",
		"res://assets/tevy/rocks/red-sandstone-hoodoo_lod2.glb",
		"res://assets/tevy/rocks/red-sandstone-arch_lod2.glb",
		"res://assets/tevy/landmarks/lattice-tv-tower_lod2.glb",
		"res://assets/tevy/landmarks/ferris-wheel_lod1.glb",
		"res://assets/tevy/props/foam-box-herb-planter_lod2.glb"
	]
	for asset_path in new_city_asset_paths:
		if not ResourceLoader.exists(asset_path) or not (load(asset_path) is PackedScene):
			push_error("New city asset is missing or failed to import: " + asset_path)
			quit(1)
			return
	var placed_asset_counts := {}
	var tower_instance: Node3D = null
	var planter_instances: Array[Node3D] = []
	for placed_node in gameplay.find_children("*", "Node3D", true, false):
		if placed_node.has_meta("mika_asset_source"):
			var source_path := str(placed_node.get_meta("mika_asset_source"))
			placed_asset_counts[source_path] = int(placed_asset_counts.get(source_path, 0)) + 1
			if source_path == "res://assets/tevy/landmarks/lattice-tv-tower_lod2.glb":
				tower_instance = placed_node
			elif source_path == "res://assets/tevy/props/foam-box-herb-planter_lod2.glb":
				planter_instances.append(placed_node)
	var required_placements := {
		"res://assets/tevy/rocks/rock-outcrop_lod2.glb": 4,
		"res://assets/tevy/rocks/red-sandstone-mesa_lod2.glb": 2,
		"res://assets/tevy/rocks/red-sandstone-hoodoo_lod2.glb": 2,
		"res://assets/tevy/rocks/red-sandstone-arch_lod2.glb": 1,
		"res://assets/tevy/landmarks/lattice-tv-tower_lod2.glb": 1,
		"res://assets/tevy/landmarks/ferris-wheel_lod1.glb": 1,
		"res://assets/tevy/props/foam-box-herb-planter_lod2.glb": 18
	}
	for asset_path in required_placements:
		var actual_count := int(placed_asset_counts.get(asset_path, 0))
		if actual_count < int(required_placements[asset_path]):
			push_error("Expected at least %d placed instances of %s; found %d." % [int(required_placements[asset_path]), asset_path, actual_count])
			quit(1)
			return
		print("Verified %d placed instances of %s." % [actual_count, asset_path])

	# Persian wayfinding is a release gate: font, shaping direction and named service boards.
	var persian_font := load("res://assets/fonts/Vazirmatn.ttf") as Font
	if persian_font == null:
		push_error("Vazirmatn Persian sign font failed to load.")
		quit(1)
		return
	var facility_sign_ids := {}
	var rtl_sign_label_count := 0
	var traffic_sign_count := 0
	for sign_root in gameplay.find_children("*", "Node3D", true, false):
		if sign_root.has_meta("mika_facility_sign_id"):
			facility_sign_ids[str(sign_root.get_meta("mika_facility_sign_id"))] = true
		if sign_root.has_meta("mika_traffic_sign_kind"):
			traffic_sign_count += 1
	for sign_label_node in gameplay.find_children("*", "Label3D", true, false):
		var sign_label := sign_label_node as Label3D
		if not sign_label.has_meta("mika_persian_sign"):
			continue
		if sign_label.text_direction != TextServer.DIRECTION_RTL:
			push_error("Persian sign is not configured for RTL text: " + sign_label.name)
			quit(1)
			return
		if sign_label.font == null:
			push_error("Persian sign is missing Vazirmatn font: " + sign_label.name)
			quit(1)
			return
		rtl_sign_label_count += 1
	var required_facility_signs := ["hospital", "fire", "police", "fuel", "resort", "town_hall", "school"]
	for facility_id in required_facility_signs:
		if not facility_sign_ids.has(facility_id):
			push_error("Missing Persian city-service sign: " + facility_id)
			quit(1)
			return
	if traffic_sign_count < 8 or rtl_sign_label_count < 25:
		push_error("Persian signage coverage is incomplete: traffic=%d RTL labels=%d." % [traffic_sign_count, rtl_sign_label_count])
		quit(1)
		return
	print("Verified Vazirmatn font, %d RTL sign labels, %d traffic signs and all seven city-service destinations." % [rtl_sign_label_count, traffic_sign_count])

	# The tower must be full height and visible as a real imported mesh, not a file-only check.
	if tower_instance == null:
		push_error("The full-scale lattice TV tower is not instantiated in the city.")
		quit(1)
		return
	tower_instance.force_update_transform()
	var tower_bounds := AABB()
	var tower_has_bounds := false
	for tower_mesh_node in tower_instance.find_children("*", "MeshInstance3D", true, false):
		var tower_mesh := tower_mesh_node as MeshInstance3D
		if tower_mesh.mesh == null:
			continue
		tower_mesh.force_update_transform()
		var mesh_to_tower: Transform3D = tower_instance.global_transform.affine_inverse() * tower_mesh.global_transform
		var mesh_bounds: AABB = tower_mesh.get_aabb() * mesh_to_tower
		if tower_has_bounds:
			tower_bounds = tower_bounds.merge(mesh_bounds)
		else:
			tower_bounds = mesh_bounds
			tower_has_bounds = true
	var tower_world_height := tower_bounds.size.y * tower_instance.global_transform.basis.y.length() if tower_has_bounds else 0.0
	if not tower_has_bounds or tower_world_height < 235.0 or tower_world_height > 265.0:
		push_error("Lattice TV tower does not match the 250.56 m source scale: %s" % str(tower_world_height))
		quit(1)
		return
	print("Verified calibrated lattice tower height: %.2f m (source target 250.56 m)." % tower_world_height)

	var legacy_planter_count := 0
	for green_node in gameplay.find_children("*", "MeshInstance3D", true, false):
		if green_node.has_meta("mika_city_green_planter"):
			legacy_planter_count += 1
	if legacy_planter_count < 60:
		push_error("Expected at least 60 legacy street garden beds, found %d." % legacy_planter_count)
		quit(1)
		return
	if planter_instances.size() < 60:
		push_error("Too few new enlarged street planters were placed: %d/60." % planter_instances.size())
		quit(1)
		return
	print("Verified at least %d legacy beds plus %d enlarged Tevy planters (120+ green fixtures)." % [legacy_planter_count, planter_instances.size()])
	var planter_scale := planter_instances[0].global_transform.basis.get_scale().x
	if planter_scale < 2.0:
		push_error("Street planters are still too small: scale %.2f." % planter_scale)
		quit(1)
		return
	print("Verified %d visible planters at scale %.2f." % [planter_instances.size(), planter_scale])

	# Report imported model bounds relative to the vehicle origin. This exposes
	# pivot/scale mismatches before making any visual-height adjustment.
	var car_mesh_bounds := AABB()
	var has_car_mesh_bounds := false
	for mesh_node in hero_car.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var mesh_to_car: Transform3D = hero_car.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = mesh_instance.mesh.get_aabb() * mesh_to_car
		if has_car_mesh_bounds:
			car_mesh_bounds = car_mesh_bounds.merge(mesh_bounds)
		else:
			car_mesh_bounds = mesh_bounds
			has_car_mesh_bounds = true
	if has_car_mesh_bounds:
		print("PLAYER_CAR_MODEL_BOUNDS local_min=", car_mesh_bounds.position, " local_max=", car_mesh_bounds.position + car_mesh_bounds.size, " size=", car_mesh_bounds.size)
	else:
		push_error("Selected player car has no measurable MeshInstance3D bounds.")
		quit(1)
		return
	var vehicle_body := gameplay.get_node("PlayerVehicle") as CharacterBody3D
	print("PLAYER_VEHICLE_INITIAL_Y=", vehicle_body.global_position.y, " COLLIDER_SIZE=(2.0, 1.3, 4.0); ROAD_TOP_Y=0.08; GROUND_COLLISION_TOP_Y=0.08")

	var building_placement_enabled := bool(gameplay.get_meta("city_building_placement_enabled", true))
	var expected_building_assets := [
		"res://assets/tevy/city/apartment-block_lod1.glb",
		"res://assets/tevy/city/office-tower_lod1.glb",
		"res://assets/tevy/city/corner-shop-block_lod1.glb",
		"res://assets/tevy/city/hospital-building_lod1.glb",
		"res://assets/tevy/city/fire-station_lod1.glb",
		"res://assets/tevy/city/fuel-station_lod1.glb"
	]
	for asset_path in expected_building_assets:
		if not ResourceLoader.exists(asset_path):
			push_error("Reusable city building source asset is missing: " + asset_path)
			quit(1)
			return
	if building_placement_enabled:
		for asset_path in expected_building_assets:
			var building_name: String = asset_path.get_file().get_basename()
			if gameplay.get_node_or_null(building_name) == null:
				push_error("Imported city building is missing: " + building_name)
				quit(1)
				return
		print("Verified selected player car GLB, reusable building assets and six placed Tevy city buildings.")
	else:
		print("PHASE 1 RESET: verified reusable building source assets remain available; city building instances are intentionally disabled.")

	# Parcel-density gates apply only after block-by-block rebuilding is enabled.
	if building_placement_enabled:
		var marked_block_checks: Array[Dictionary] = [
			{"name":"north-west-wide","bounds":Rect2(Vector2(-220.0,-60.0),Vector2(160.0,60.0)),"minimum":36},
			{"name":"north-inner-west","bounds":Rect2(Vector2(-60.0,-60.0),Vector2(60.0,60.0)),"minimum":16},
			{"name":"north-inner-east","bounds":Rect2(Vector2(0.0,-60.0),Vector2(60.0,60.0)),"minimum":12},
			{"name":"north-east-wide","bounds":Rect2(Vector2(60.0,-60.0),Vector2(160.0,60.0)),"minimum":36},
			{"name":"middle-west-wide","bounds":Rect2(Vector2(-220.0,0.0),Vector2(160.0,60.0)),"minimum":34},
			{"name":"middle-inner-west","bounds":Rect2(Vector2(-60.0,0.0),Vector2(60.0,60.0)),"minimum":12},
			{"name":"middle-east-wide","bounds":Rect2(Vector2(60.0,0.0),Vector2(160.0,60.0)),"minimum":31},
			{"name":"middle-west-wide","bounds":Rect2(Vector2(-220.0,0.0),Vector2(160.0,60.0)),"minimum":34},
			{"name":"middle-east-wide","bounds":Rect2(Vector2(60.0,0.0),Vector2(160.0,60.0)),"minimum":31},
			{"name":"south-inner-west","bounds":Rect2(Vector2(-60.0,60.0),Vector2(60.0,60.0)),"minimum":11},
			{"name":"south-inner-east","bounds":Rect2(Vector2(0.0,60.0),Vector2(60.0,60.0)),"minimum":10}
		]
		for block_check in marked_block_checks:
			var parcel_bounds: Rect2 = block_check["bounds"]
			var parcel_count := 0
			for candidate in gameplay.find_children("*", "StaticBody3D", true, false):
				var building := candidate as StaticBody3D
				if not String(building.name).to_lower().contains("_lod"):
					continue
				if parcel_bounds.has_point(Vector2(building.global_position.x, building.global_position.z)):
					parcel_count += 1
			print("MARKED_PARCEL_DIAGNOSTIC name=%s buildings=%d minimum=%d" % [str(block_check["name"]), parcel_count, int(block_check["minimum"])])
			if parcel_count < int(block_check["minimum"]):
				push_error("Red-marked parcel is still underfilled: %s (%d/%d buildings)." % [str(block_check["name"]), parcel_count, int(block_check["minimum"])])
				quit(1)
				return
		print("Verified all nine red-marked city parcels meet their minimum building counts.")


	# Landmark wayfinding must exist in the actual gameplay scene, with readable text.
	var landmark_sign_count := 0
	for candidate in gameplay.find_children("*", "Node3D", true, false):
		if not candidate.name.begins_with("LandmarkSign_"):
			continue
		var sign_labels := candidate.find_children("*", "Label3D", true, false)
		var has_caption := false
		for sign_label in sign_labels:
			var label_3d := sign_label as Label3D
			if not label_3d.text.strip_edges().is_empty():
				has_caption = true
				break
		if not has_caption:
			push_error("Landmark sign has no visible text: " + str(candidate.name))
			quit(1)
			return
		landmark_sign_count += 1
	if landmark_sign_count < 9:
		push_error("Expected at least nine Persian city landmark/directional signs; found %d." % landmark_sign_count)
		quit(1)
		return
	print("Verified %d Persian landmark and directional signs." % landmark_sign_count)

	# Check every landmark sign support against the six main carriageways.
	# Sidewalk placement is valid; a support inside a 12 m road corridor is not.
	var sign_post_conflicts := 0
	for candidate in gameplay.find_children("*", "Node3D", true, false):
		if not candidate.name.begins_with("LandmarkSign_"):
			continue
		for support in candidate.find_children("SupportPost", "MeshInstance3D", true, false):
			var post_position := (support as Node3D).global_position
			for road_center in [-60.0, 0.0, 60.0]:
				if (absf(post_position.x - road_center) < 6.15 and absf(post_position.z) <= 108.0) or (absf(post_position.z - road_center) < 6.15 and absf(post_position.x) <= 108.0):
					sign_post_conflicts += 1
					push_error("Landmark sign support is inside a main road: %s at %s" % [candidate.name, post_position])
	if sign_post_conflicts > 0:
		quit(1)
		return
	print("Verified all landmark sign supports clear of the six main road corridors.")

	var road_sign_count := 0
	var traffic_sign_kinds := {}
	for candidate in gameplay.find_children("*", "Node3D", true, false):
		if not candidate.has_meta("mika_traffic_sign_kind"):
			continue
		var sign_kind := str(candidate.get_meta("mika_traffic_sign_kind"))
		var road_labels := candidate.find_children("*", "Label3D", true, false)
		var has_caption := false
		for road_label_node in road_labels:
			var road_label := road_label_node as Label3D
			if not road_label.text.strip_edges().is_empty():
				has_caption = true
				break
		if not has_caption:
			push_error("Persian traffic sign has no visible symbol: " + str(candidate.name))
			quit(1)
			return
		traffic_sign_kinds[sign_kind] = true
		road_sign_count += 1
	var required_traffic_sign_kinds := ["speed", "stop", "no_entry", "pedestrian", "school", "parking"]
	for sign_kind in required_traffic_sign_kinds:
		if not traffic_sign_kinds.has(sign_kind):
			push_error("Missing Persian traffic sign category: " + str(sign_kind))
			quit(1)
			return
	if road_sign_count < 8:
		push_error("Expected at least eight Persian traffic signs; found %d." % road_sign_count)
		quit(1)
		return
	print("Verified %d visible Persian speed, stop, no-entry, pedestrian, school and parking signs." % road_sign_count)

	# Structural gameplay checks: traffic must have physics bodies, park trees
	# must have trunk colliders, and ambient pedestrians must actually move.
	# The gameplay script keeps the authoritative list of traffic bodies.
	# Do not infer the count from root child names: Godot may normalize or
	# suffix duplicate names, and scene wrappers can change tree depth.
	var player_physics_body := gameplay.get_node_or_null("PlayerVehicle") as CharacterBody3D
	if player_physics_body == null:
		push_error("Player vehicle physics body is missing.")
		quit(1)
		return
	if (player_physics_body.collision_mask & 3) != 3:
		push_error("Player vehicle collision mask must include world geometry and traffic (layers 1 and 2).")
		quit(1)
		return
	var traffic_nodes := gameplay.get("ambient_traffic") as Array
	var traffic_count := traffic_nodes.size()
	if traffic_count < 4:
		var traffic_debug := PackedStringArray()
		for candidate in gameplay.find_children("*", "AnimatableBody3D", true, false):
			traffic_debug.append("%s (%s)" % [candidate.get_path(), candidate.get_class()])
		push_error("Expected four physical ambient traffic vehicles; gameplay list contains %d. Scene-tree bodies: %s" % [traffic_count, ", ".join(traffic_debug)])
		quit(1)
		return
	var traffic_speeds := gameplay.get("ambient_traffic_speeds") as Array
	var traffic_roundabout := gameplay.get("ambient_traffic_roundabout") as Array
	if traffic_speeds.size() != traffic_count or traffic_roundabout.size() != traffic_count:
		push_error("Ambient traffic metadata does not match the physical traffic list.")
		quit(1)
		return
	for traffic_index in range(traffic_count):
		var traffic_candidate: Variant = traffic_nodes[traffic_index]
		if not is_instance_valid(traffic_candidate) or not traffic_candidate is AnimatableBody3D:
			push_error("Ambient traffic list contains an invalid or non-physical node.")
			quit(1)
			return
		var traffic_node := traffic_candidate as AnimatableBody3D
		if (traffic_node.collision_layer & 2) == 0 or (traffic_node.collision_mask & 1) == 0:
			push_error("Traffic collision layers do not interact with the player vehicle: %s" % traffic_node.name)
			quit(1)
			return
		# Every straight-lane traffic model must face along its actual X velocity.
		if not bool(traffic_roundabout[traffic_index]):
			var expected_forward := Vector3(signf(float(traffic_speeds[traffic_index])), 0.0, 0.0)
			var actual_forward := -traffic_node.global_transform.basis.z.normalized()
			if actual_forward.dot(expected_forward) < 0.98:
				push_error("Linear traffic vehicle is facing against its travel direction: %s" % traffic_node.name)
				quit(1)
				return
		var has_valid_traffic_collider := false
		for traffic_child in traffic_node.get_children():
			if traffic_child is CollisionShape3D:
				var traffic_shape_node := traffic_child as CollisionShape3D
				if traffic_shape_node.shape != null and not traffic_shape_node.disabled:
					has_valid_traffic_collider = true
					break
		if not has_valid_traffic_collider:
			var child_types := PackedStringArray()
			for traffic_child in traffic_node.get_children():
				child_types.append("%s (%s)" % [traffic_child.name, traffic_child.get_class()])
			push_error("Ambient traffic car has no enabled CollisionShape3D with a Shape3D resource. Children: %s" % ", ".join(child_types))
			quit(1)
			return

	# Verify each traffic car's visible tyres touch the same road height as the player car.
	for traffic_index in range(traffic_count):
		var traffic_node := traffic_nodes[traffic_index] as AnimatableBody3D
		var traffic_visual: Node3D = null
		for traffic_child in traffic_node.get_children():
			if traffic_child is Node3D and not traffic_child is CollisionShape3D:
				traffic_visual = traffic_child as Node3D
				break
		if traffic_visual == null:
			push_error("Traffic car has no visible imported model: %s" % traffic_node.name)
			quit(1)
			return
		traffic_visual.force_update_transform()
		var traffic_wheel_bottom := INF
		var traffic_wheel_count := 0
		var traffic_mesh_bottom := INF
		for traffic_mesh_node in traffic_visual.find_children("*", "MeshInstance3D", true, false):
			var traffic_mesh := traffic_mesh_node as MeshInstance3D
			if traffic_mesh.mesh == null:
				continue
			var mesh_bounds: AABB = traffic_mesh.mesh.get_aabb()
			var world_bounds: AABB = mesh_bounds * traffic_mesh.global_transform
			traffic_mesh_bottom = minf(traffic_mesh_bottom, world_bounds.position.y)
			var mesh_name := String(traffic_mesh.name).to_lower()
			if mesh_name.contains("wheel") or mesh_name.contains("tire") or mesh_name.contains("tyre"):
				var mesh_center := traffic_mesh.global_transform * (mesh_bounds.position + mesh_bounds.size * 0.5)
				var basis := traffic_mesh.global_transform.basis
				var scale_lengths := Vector3(basis.x.length(), basis.y.length(), basis.z.length())
				var scaled_size := Vector3(mesh_bounds.size.x * scale_lengths.x, mesh_bounds.size.y * scale_lengths.y, mesh_bounds.size.z * scale_lengths.z)
				var tyre_radius := maxf(scaled_size.x, maxf(scaled_size.y, scaled_size.z)) * 0.5
				traffic_wheel_bottom = minf(traffic_wheel_bottom, mesh_center.y - tyre_radius)
				traffic_wheel_count += 1
		var measured_bottom := traffic_wheel_bottom if traffic_wheel_count >= 4 else traffic_mesh_bottom
		var grounding_error := measured_bottom - 0.08
		print("TRAFFIC_GROUNDING_DIAGNOSTIC index=", traffic_index, " wheel_meshes=", traffic_wheel_count, " tyre_bottom_y=", measured_bottom, " road_top_y=0.080 error=", grounding_error)
		if not is_finite(grounding_error) or absf(grounding_error) > 0.08:
			push_error("Traffic vehicle tyres do not meet the road surface: %s (error %.3f m)." % [traffic_node.name, grounding_error])
			quit(1)
			return

	# Confirm no imported city building collider intrudes into a road or sidewalk.
	var road_overlap_count := 0
	for candidate in gameplay.find_children("*", "StaticBody3D", true, false):
		var candidate_name := String(candidate.name).to_lower()
		if not candidate_name.contains("_lod") or candidate_name.ends_with("_collision"):
			continue
		var building_box: BoxShape3D = null
		for candidate_child in candidate.get_children():
			if candidate_child is CollisionShape3D and (candidate_child as CollisionShape3D).shape is BoxShape3D:
				building_box = (candidate_child as CollisionShape3D).shape as BoxShape3D
				break
		if building_box == null:
			continue
		var p := (candidate as Node3D).global_position
		var half_x := building_box.size.x * 0.5 + 0.6
		var half_z := building_box.size.z * 0.5 + 0.6
		var overlaps_road := false
		for axis in [-60.0, 0.0, 60.0]:
			if absf(p.x - axis) < 8.8 + half_x and p.z + half_z > -320.0 and p.z - half_z < 126.0:
				overlaps_road = true
			if absf(p.z - axis) < 8.8 + half_z and p.x + half_x > -108.0 and p.x - half_x < 108.0:
				overlaps_road = true
		if absf(p.z) < 8.8 + half_z and p.x + half_x > -320.0 and p.x - half_x < 320.0:
			overlaps_road = true
		if absf(p.z - 120.0) < 8.8 + half_z and p.x + half_x > -332.0 and p.x - half_x < 332.0:
			overlaps_road = true
		for road_z in [-220.0, -320.0]:
			var road_half_span := 220.0 if is_equal_approx(road_z, -220.0) else 320.0
			if absf(p.z - road_z) < 8.8 + half_z and p.x + half_x > -road_half_span and p.x - half_x < road_half_span:
				overlaps_road = true
		for road_x in [-220.0, 220.0, -320.0, 320.0]:
			var road_z_min := -320.0 if absf(road_x) > 300.0 else -220.0
			if absf(p.x - road_x) < 8.8 + half_x and p.z + half_z > road_z_min and p.z - half_z < 126.0:
				overlaps_road = true
		if overlaps_road:
			road_overlap_count += 1
			push_error("City building overlaps a street/sidewalk: %s at %s" % [candidate.name, p])
	if road_overlap_count > 0:
		quit(1)
		return
	print("Verified all city building footprints remain clear of the main roads and sidewalks.")

	var tree_collision_count := 0
	for child in gameplay.get_children():
		if child is StaticBody3D and child.name.contains("_Collision"):
			if ((child as StaticBody3D).collision_layer & player_physics_body.collision_mask) == 0:
				push_error("Tree collision layer is not visible to the player vehicle: %s" % child.name)
				quit(1)
				return
			for tree_child in child.get_children():
				if tree_child is CollisionShape3D:
					var tree_shape := tree_child as CollisionShape3D
					if tree_shape.shape != null and not tree_shape.disabled:
						tree_collision_count += 1
						break
	if tree_collision_count < 1:
		push_error("No park tree trunk collision bodies were created.")
		quit(1)
		return

	# Confirm the imported player-car mesh really reaches the road surface;
	# this catches a visual pivot error that a correctly placed physics box cannot.
	var player_car_model := gameplay.get_node_or_null("PlayerVehicle/CarVisual/سوپرکار") as Node3D
	if player_car_model == null:
		push_error("Selected player-car visual node was not found for grounding validation.")
		quit(1)
		return
	var wheel_bottom_y := INF
	var wheel_mesh_count := 0
	var all_mesh_bottom_y := INF
	for car_mesh_node in player_car_model.find_children("*", "MeshInstance3D", true, false):
		var car_mesh := car_mesh_node as MeshInstance3D
		if car_mesh.mesh == null:
			continue
		var mesh_bounds: AABB = car_mesh.mesh.get_aabb()
		var mesh_center: Vector3 = car_mesh.global_transform * (mesh_bounds.position + mesh_bounds.size * 0.5)
		var basis := car_mesh.global_transform.basis
		var scales := Vector3(basis.x.length(), basis.y.length(), basis.z.length())
		var scaled_size := Vector3(mesh_bounds.size.x * scales.x, mesh_bounds.size.y * scales.y, mesh_bounds.size.z * scales.z)
		var lower_name := String(car_mesh.name).to_lower()
		if lower_name.begins_with("wheel_fl") or lower_name.begins_with("wheel_fr") or lower_name.begins_with("wheel_rl") or lower_name.begins_with("wheel_rr") or lower_name.begins_with("tire_") or lower_name.begins_with("tyre_"):
			var tyre_radius := maxf(scaled_size.x, maxf(scaled_size.y, scaled_size.z)) * 0.5
			var tyre_bottom := mesh_center.y - tyre_radius
			wheel_bottom_y = minf(wheel_bottom_y, tyre_bottom)
			wheel_mesh_count += 1
			print("PLAYER_WHEEL_DIAGNOSTIC name=%s center_y=%.3f radius=%.3f tyre_bottom_y=%.3f" % [car_mesh.get_path(), mesh_center.y, tyre_radius, tyre_bottom])
		else:
			all_mesh_bottom_y = minf(all_mesh_bottom_y, mesh_center.y - maxf(scaled_size.x, maxf(scaled_size.y, scaled_size.z)) * 0.5)
	if wheel_mesh_count < 4 or not is_finite(wheel_bottom_y):
		push_error("At least four measurable wheel meshes are required for grounding validation; found %d." % wheel_mesh_count)
		quit(1)
		return
	var ground_error := wheel_bottom_y - 0.08
	print("PLAYER_GROUNDING_DIAGNOSTIC tyre_bottom_y=%.3f all_mesh_bottom_y=%.3f road_top_y=0.080 error=%.3f vehicle_y=%.3f wheel_meshes=%d" % [wheel_bottom_y, all_mesh_bottom_y, ground_error, player_physics_body.global_position.y, wheel_mesh_count])
	if absf(ground_error) > 0.16:
		push_error("Player tyres do not visually meet the road surface (grounding error %.3f m)." % ground_error)
		quit(1)
		return

	# Real shape sweeps verify that a car-sized collider is blocked by both
	# moving traffic and a tree trunk, not just that CollisionShape nodes exist.
	var traffic_probe := player_physics_body.global_transform
	var traffic_target := traffic_nodes[0] as AnimatableBody3D
	traffic_probe.origin = traffic_target.global_position + Vector3(6.0, 0.0, 0.0)
	if not player_physics_body.test_move(traffic_probe, Vector3(-8.0, 0.0, 0.0)):
		push_error("A car-sized sweep passed through the first traffic vehicle; collision response is not working.")
		quit(1)
		return
	print("Verified player-car shape sweep is blocked by live traffic.")

	var tree_target: StaticBody3D = null
	for candidate in gameplay.get_children():
		if candidate is StaticBody3D and String(candidate.name).to_lower().contains("plane_tree"):
			tree_target = candidate as StaticBody3D
			break
	if tree_target == null:
		push_error("A named park tree collision body was not found for the physical sweep test.")
		quit(1)
		return
	var original_collision_mask := player_physics_body.collision_mask
	player_physics_body.collision_mask = 1
	var tree_probe := player_physics_body.global_transform
	tree_probe.origin = tree_target.global_position + Vector3(4.0, 2.1, 0.0)
	var tree_blocked := player_physics_body.test_move(tree_probe, Vector3(-5.0, 0.0, 0.0))
	player_physics_body.collision_mask = original_collision_mask
	if not tree_blocked:
		push_error("A car-sized sweep passed through a park tree trunk; tree collision is not working.")
		quit(1)
		return
	print("Verified player-car shape sweep is blocked by park tree trunks.")

	# Driveability regression test: sweep the real player-car box along all four
	# perimeter bends. The probe follows the cubic centreline and checks every
	# short segment against world geometry; a curb/sidewalk entering the lane fails.
	var saved_corner_collision_mask := player_physics_body.collision_mask
	player_physics_body.collision_mask = 1
	var corner_failure := ""
	var corner_test_count := 0
	for edge_value in [220.0, 320.0]:
		var edge: float = float(edge_value)
		var corner_radius := 34.0
		var start_x := edge - corner_radius
		var handle := corner_radius * 0.55228475
		for corner_side in [-1.0, 1.0]:
			var p0 := Vector3(corner_side * start_x, 0.10, -edge)
			var p1 := Vector3(corner_side * (start_x + handle), 0.10, -edge)
			var p3 := Vector3(corner_side * edge, 0.10, -start_x)
			var p2 := Vector3(corner_side * edge, 0.10, -start_x - handle)
			var points := PackedVector3Array()
			for sample_index in range(65):
				var t := float(sample_index) / 64.0
				var one_minus := 1.0 - t
				points.append(
					one_minus * one_minus * one_minus * p0
					+ 3.0 * one_minus * one_minus * t * p1
					+ 3.0 * one_minus * t * t * p2
					+ t * t * t * p3
				)
			for sample_index in range(64):
				var tangent := (points[sample_index + 1] - points[sample_index]).normalized()
				var probe_transform := player_physics_body.global_transform
				probe_transform.origin = points[sample_index] + Vector3.UP * 0.68
				probe_transform.basis = Basis(Vector3.UP, atan2(-tangent.x, -tangent.z))
				if player_physics_body.test_move(probe_transform, tangent * 0.65, null, 0.001):
					corner_failure = "edge=%d side=%d sample=%d point=%s" % [int(edge), int(corner_side), sample_index, str(points[sample_index])]
					break
				corner_test_count += 1
			if not corner_failure.is_empty():
				break
		if not corner_failure.is_empty():
			break
	player_physics_body.collision_mask = saved_corner_collision_mask
	if not corner_failure.is_empty():
		push_error("Player-car collider is blocked on a perimeter turn: " + corner_failure)
		quit(1)
		return
	print("Verified player-car clearance along %d samples across all four perimeter turns." % corner_test_count)

	# The airport exit joins the outer-east collector at its actual tangent point.
	# Sweep the same full-size player-car collider along this complete access bend.
	var airport_points := PackedVector3Array()
	var airport_p0 := Vector3(320.0, 0.10, -286.0)
	var airport_p1 := Vector3(320.0, 0.10, -322.0)
	var airport_p2 := Vector3(350.0, 0.10, -364.0)
	var airport_p3 := Vector3(350.0, 0.10, -400.0)
	for sample_index in range(65):
		var t := float(sample_index) / 64.0
		var one_minus := 1.0 - t
		airport_points.append(
			one_minus * one_minus * one_minus * airport_p0
			+ 3.0 * one_minus * one_minus * t * airport_p1
			+ 3.0 * one_minus * t * t * airport_p2
			+ t * t * t * airport_p3
		)
	var airport_turn_failure := ""
	for sample_index in range(64):
		var tangent := (airport_points[sample_index + 1] - airport_points[sample_index]).normalized()
		var probe_transform := player_physics_body.global_transform
		probe_transform.origin = airport_points[sample_index] + Vector3.UP * 0.68
		probe_transform.basis = Basis(Vector3.UP, atan2(-tangent.x, -tangent.z))
		if player_physics_body.test_move(probe_transform, tangent * 0.65, null, 0.001):
			airport_turn_failure = "sample=%d point=%s" % [sample_index, str(airport_points[sample_index])]
			break
	player_physics_body.collision_mask = saved_corner_collision_mask
	if not airport_turn_failure.is_empty():
		push_error("Player-car collider is blocked on the airport access turn: " + airport_turn_failure)
		quit(1)
		return
	print("Verified player-car clearance along the complete airport access turn.")

	# The harbour is surrounded by a physics-only seawall. Verify every segment
	# exists, then sweep the player collider from the beach toward open water.
	var harbour_boundaries: Array[StaticBody3D] = []
	for candidate in gameplay.get_children():
		if candidate is StaticBody3D and String(candidate.name).begins_with("HarbourWaterBoundary_"):
			harbour_boundaries.append(candidate as StaticBody3D)
	if harbour_boundaries.size() < 8:
		push_error("Harbour landward shoreline is incomplete; expected at least 8 collision segments, found %d." % harbour_boundaries.size())
		quit(1)
		return
	var harbour_wall := harbour_boundaries[0]
	var harbour_outward := Vector3(harbour_wall.global_position.x + 128.0, 0.0, harbour_wall.global_position.z - 320.0).normalized()
	var harbour_probe := player_physics_body.global_transform
	harbour_probe.origin = Vector3(harbour_wall.global_position.x, 0.73, harbour_wall.global_position.z) + harbour_outward * 5.0
	var harbour_wall_blocked := player_physics_body.test_move(harbour_probe, -harbour_outward * 10.0)
	if not harbour_wall_blocked:
		push_error("Player car can drive through the harbour shoreline barrier into the water.")
		quit(1)
		return
	print("Verified %d landward harbour boundary segments." % harbour_boundaries.size())

	# The harbour mouth is visually open, but cars must stop at the coast.
	var open_sea_wall := gameplay.get_node_or_null("OpenSeaShoreBoundary") as StaticBody3D
	if open_sea_wall == null:
		push_error("Open southern coastline is missing its invisible vehicle boundary.")
		quit(1)
		return
	var sea_probe := player_physics_body.global_transform
	sea_probe.origin = Vector3(-128.0, 0.73, 402.0)
	var sea_original_mask := player_physics_body.collision_mask
	player_physics_body.collision_mask = 1
	var sea_blocked := player_physics_body.test_move(sea_probe, Vector3(0.0, 0.0, 14.0))
	player_physics_body.collision_mask = sea_original_mask
	if not sea_blocked:
		push_error("Player car can drive straight from the southern beach into the open sea.")
		quit(1)
		return
	print("Verified open southern sea is visually open and physically bounded for vehicles.")

	# The expanded airport must include a collision-backed passenger terminal,
	# separated from both the runway and apron so the airport has a usable layout.
	var airport_terminal := gameplay.get_node_or_null("AirportPassengerTerminal") as StaticBody3D
	var airport_runway := gameplay.get_node_or_null("AirportRunwayCollision") as StaticBody3D
	var airport_apron := gameplay.get_node_or_null("AirportApronCollision") as StaticBody3D
	if airport_terminal == null or airport_runway == null or airport_apron == null:
		push_error("Airport terminal, runway or apron collision is missing.")
		quit(1)
		return
	var airport_terminal_collision := airport_terminal.get_node_or_null("AirportPassengerTerminalCollision") as CollisionShape3D
	if airport_terminal_collision == null or airport_terminal_collision.shape == null:
		push_error("Airport passenger terminal is missing its building collision.")
		quit(1)
		return
	var terminal_runway_gap := Vector2(
		airport_terminal.global_position.x - airport_runway.global_position.x,
		airport_terminal.global_position.z - airport_runway.global_position.z
	).length()
	var terminal_apron_gap := Vector2(
		airport_terminal.global_position.x - airport_apron.global_position.x,
		airport_terminal.global_position.z - airport_apron.global_position.z
	).length()
	if terminal_runway_gap < 90.0 or terminal_apron_gap < 55.0:
		push_error("Airport terminal is too close to the runway/apron; check aircraft and vehicle clearance.")
		quit(1)
		return
	print("Verified airport passenger terminal collision and clear separation from runway/apron.")

	# Leaving the playable boundary must restore the last grounded vehicle transform.
	var last_safe_before: Transform3D = player_physics_body.global_transform
	var recovery_count_before := int(gameplay.get("vehicle_recovery_count"))
	player_physics_body.global_position = Vector3(500.0, 0.73, 0.0)
	gameplay.call("_update_vehicle_safety")
	var recovered_transform: Transform3D = player_physics_body.global_transform
	var recovery_count_after := int(gameplay.get("vehicle_recovery_count"))
	if recovery_count_after != recovery_count_before + 1 or recovered_transform.origin.distance_to(last_safe_before.origin) > 3.0:
		push_error("Player vehicle did not recover to its last safe position after leaving the playable world.")
		quit(1)
		return
	print("Verified vehicle recovery from outside the playable city boundary.")

	var pedestrians := gameplay.get("city_pedestrians") as Array
	var pedestrian_axes := gameplay.get("city_pedestrian_axes") as Array
	if pedestrians.is_empty():
		push_error("No ambient pedestrians were created.")
		quit(1)
		return
	if pedestrians.size() != pedestrian_axes.size():
		push_error("Pedestrian patrol axes do not match the ambient pedestrian list.")
		quit(1)
		return
	for axis_value in pedestrian_axes:
		var pedestrian_axis: Vector3 = axis_value
		if pedestrian_axis.length_squared() < 0.99:
			push_error("An ambient pedestrian has an invalid or zero-length patrol axis.")
			quit(1)
			return

	# Log the actual imported animation clips so a stopped/sliding walker can
	# be diagnosed from CI rather than assuming that a GLB contains a walk loop.
	for walker in pedestrians:
		for animation_node in walker.find_children("*", "AnimationPlayer", true, false):
			var animation_player := animation_node as AnimationPlayer
			var clip_report := PackedStringArray()
			for clip_name in animation_player.get_animation_list():
				var animation_clip := animation_player.get_animation(clip_name)
				clip_report.append("%s(loop=%s,duration=%.2f)" % [clip_name, str(animation_clip.loop_mode) if animation_clip != null else "missing", animation_clip.length if animation_clip != null else 0.0])
			print("PEDESTRIAN_ANIMATION_DIAGNOSTIC node=%s playing=%s current=%s clips=%s" % [animation_player.get_path(), str(animation_player.is_playing()), animation_player.current_animation, ", ".join(clip_report)])
	var player_character := gameplay.get_node_or_null("PlayerCharacter")
	if player_character != null:
		for animation_node in player_character.find_children("*", "AnimationPlayer", true, false):
			var animation_player := animation_node as AnimationPlayer
			var clip_report := PackedStringArray()
			for clip_name in animation_player.get_animation_list():
				var animation_clip := animation_player.get_animation(clip_name)
				clip_report.append("%s(loop=%s,duration=%.2f)" % [clip_name, str(animation_clip.loop_mode) if animation_clip != null else "missing", animation_clip.length if animation_clip != null else 0.0])
			print("PLAYER_ANIMATION_DIAGNOSTIC node=%s playing=%s current=%s clips=%s" % [animation_player.get_path(), str(animation_player.is_playing()), animation_player.current_animation, ", ".join(clip_report)])
	var first_walker := pedestrians[0] as Node3D
	var first_axis: Vector3 = pedestrian_axes[0]
	var first_direction := float((gameplay.get("city_pedestrian_directions") as Array)[0])
	var walker_start := first_walker.global_position
	await create_timer(1.0).timeout
	var walker_displacement := first_walker.global_position - walker_start
	if walker_displacement.length() < 0.2 or walker_displacement.normalized().dot(first_axis * first_direction) < 0.90:
		push_error("Ambient pedestrian did not move along its assigned sidewalk axis.")
		quit(1)
		return
	print("Verified %d traffic colliders, %d tree colliders, correctly facing linear traffic and axis-aligned moving pedestrians." % [traffic_count, tree_collision_count])

	# Imported airport/harbour buildings must block the player vehicle as well.
	var terminal_building_colliders := 0
	var terminal_names := ["control_tower", "aircraft_hangar", "harbour_office", "container_stack"]
	for candidate in gameplay.find_children("*", "StaticBody3D", true, false):
		var candidate_name := String(candidate.name)
		var is_terminal_building := false
		for expected_name in terminal_names:
			if candidate_name.contains(expected_name):
				is_terminal_building = true
				break
		if not is_terminal_building:
			continue
		for candidate_child in candidate.get_children():
			if candidate_child is CollisionShape3D:
				var terminal_shape := candidate_child as CollisionShape3D
				if terminal_shape.shape != null and not terminal_shape.disabled:
					terminal_building_colliders += 1
					break
	print("Terminal collision bodies found: %d" % terminal_building_colliders)
	for candidate in gameplay.find_children("*", "StaticBody3D", true, false):
		if String(candidate.name).ends_with("_Collision"):
			print("Terminal collision node: " + String(candidate.name))
	if terminal_building_colliders < 4:
		push_error("Expected at least four solid terminal/container collision bodies; found %d." % terminal_building_colliders)
		quit(1)
		return
	print("Verified %d solid airport/harbour building and container bodies." % terminal_building_colliders)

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
	# Frame the player car and the avenue ahead instead of the nearby facade.
	var player_vehicle := gameplay.get_node("PlayerVehicle") as Node3D
	street_camera.global_position = player_vehicle.global_position + Vector3(0.8, 4.6, 10.5)
	street_camera.look_at(player_vehicle.global_position + Vector3(0.0, 1.0, -12.0), Vector3.UP)
	street_camera.fov = 62.0
	await create_timer(1.0).timeout
	var street_image := root.get_texture().get_image()
	var street_error := street_image.save_png(output_dir.path_join("mika-city-street-level.png"))
	if street_error != OK:
		push_error("Could not save street-level preview: %s" % street_error)
		quit(1)
		return

	# Keep the normal game HUD in the driving screenshot, but remove on-screen
	# controls from planning views so the road layout can be judged edge-to-edge.
	for layer in gameplay.find_children("*", "CanvasLayer", true, false):
		if layer.name == "StartupSplash":
			continue
		for control in layer.get_children():
			if control is Control:
				(control as Control).visible = false

	# Second capture: the real in-game aerial overview camera.
	var overview_camera := gameplay.get_node_or_null("CityOverviewCamera") as Camera3D
	if overview_camera == null:
		push_error("City overview camera was not found.")
		quit(1)
		return
	overview_camera.current = true
	# A high orthographic-like perspective frame includes the full expanded
	# city envelope: downtown, outer ring, mountain access and southern coast.
	overview_camera.global_position = Vector3(0.0, 660.0, 0.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 72.0
	await create_timer(1.0).timeout
	var overview_image := root.get_texture().get_image()
	var overview_error := overview_image.save_png(output_dir.path_join("mika-city-aerial-overview.png"))
	if overview_error != OK:
		push_error("Could not save aerial preview: %s" % overview_error)
		quit(1)
		return

	# Close top-down inspection of the northern four-way junction.
	overview_camera.global_position = Vector3(-60.0, 58.0, -60.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 38.0
	await create_timer(0.6).timeout
	var north_image := root.get_texture().get_image()
	var north_error := north_image.save_png(output_dir.path_join("signalized-junction-zoom.png"))
	if north_error != OK:
		push_error("Could not save north-junction zoom: %s" % north_error)
		quit(1)
		return

	# Airport exit bend: inspect the T-junction, outer-edge kerb gap and curved access lane.
	overview_camera.global_position = Vector3(340.0, 170.0, -343.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 50.0
	await create_timer(0.6).timeout
	var airport_turn_image := root.get_texture().get_image()
	var airport_turn_error := airport_turn_image.save_png(output_dir.path_join("airport-access-turn.png"))
	if airport_turn_error != OK:
		push_error("Could not save airport access turn preview: %s" % airport_turn_error)
		quit(1)
		return

	# Downtown close-up: city blocks, main roundabouts, park and south boulevard.
	overview_camera.global_position = Vector3(0.0, 230.0, 0.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 72.0
	await create_timer(0.6).timeout
	var downtown_image := root.get_texture().get_image()
	var downtown_error := downtown_image.save_png(output_dir.path_join("downtown-district-aerial.png"))
	if downtown_error != OK:
		push_error("Could not save downtown aerial preview: %s" % downtown_error)
		quit(1)
		return

	# A low oblique view shows actual building heights, façades and street canyons.
	overview_camera.global_position = Vector3(-185.0, 165.0, 205.0)
	overview_camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	overview_camera.fov = 66.0
	await create_timer(0.6).timeout
	var downtown_perspective_image := root.get_texture().get_image()
	var downtown_perspective_error := downtown_perspective_image.save_png(output_dir.path_join("downtown-perspective.png"))
	if downtown_perspective_error != OK:
		push_error("Could not save downtown perspective preview: %s" % downtown_perspective_error)
		quit(1)
		return

	# Harbour: the expanded basin, cargo apron, customs gate and coast must all
	# appear in a real gameplay render before the city is considered ready.
	overview_camera.global_position = Vector3(-128.0, 350.0, 380.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 66.0
	await create_timer(0.6).timeout
	var harbour_image := root.get_texture().get_image()
	var harbour_error := harbour_image.save_png(output_dir.path_join("harbour-aerial-detail.png"))
	if harbour_error != OK:
		push_error("Could not save harbour aerial preview: %s" % harbour_error)
		quit(1)
		return

	# Oblique harbour view reveals crane height, ship scale and customs-side access.
	overview_camera.global_position = Vector3(-360.0, 210.0, 420.0)
	overview_camera.look_at(Vector3(-128.0, 3.0, 320.0), Vector3.UP)
	overview_camera.fov = 58.0
	await create_timer(0.6).timeout
	var harbour_perspective_image := root.get_texture().get_image()
	var harbour_perspective_error := harbour_perspective_image.save_png(output_dir.path_join("harbour-port-perspective.png"))
	if harbour_perspective_error != OK:
		push_error("Could not save harbour perspective preview: %s" % harbour_perspective_error)
		quit(1)
		return

	# Mountain access and creek bridge.
	overview_camera.global_position = Vector3(0.0, 245.0, -320.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var mountain_image := root.get_texture().get_image()
	var mountain_error := mountain_image.save_png(output_dir.path_join("mountain-route-aerial.png"))
	if mountain_error != OK:
		push_error("Could not save mountain-route aerial preview: %s" % mountain_error)
		quit(1)
		return

	# A separate high view frames the distant ridge as a continuous terrain feature.
	overview_camera.global_position = Vector3(0.0, 390.0, -520.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 60.0
	await create_timer(0.6).timeout
	var ridge_image := root.get_texture().get_image()
	var ridge_error := ridge_image.save_png(output_dir.path_join("mountain-range-aerial.png"))
	if ridge_error != OK:
		push_error("Could not save mountain-range aerial preview: %s" % ridge_error)
		quit(1)
		return

	# Airport overview checks the new north-east plateau entrance and keeps the runway
	# visibly separate from every city avenue and perimeter road.
	overview_camera.global_position = Vector3(385.0, 250.0, -390.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 60.0
	await create_timer(0.6).timeout
	var airport_image := root.get_texture().get_image()
	var airport_error := airport_image.save_png(output_dir.path_join("airport-aerial-detail.png"))
	if airport_error != OK:
		push_error("Could not save airport aerial detail: %s" % airport_error)
		quit(1)
		return

	# Oblique passenger-terminal view reveals the glazed facade, canopy, parking
	# and the dedicated access road instead of showing the terminal only from above.
	overview_camera.global_position = Vector3(450.0, 72.0, -255.0)
	overview_camera.look_at(Vector3(416.0, 4.0, -330.0), Vector3.UP)
	overview_camera.fov = 52.0
	await create_timer(0.6).timeout
	var airport_terminal_image := root.get_texture().get_image()
	var airport_terminal_error := airport_terminal_image.save_png(output_dir.path_join("airport-terminal-perspective.png"))
	if airport_terminal_error != OK:
		push_error("Could not save airport terminal perspective preview: %s" % airport_terminal_error)
		quit(1)
		return

	# The active compact city park at (30, 30): frame the fountain, paths and autumn trees.
	overview_camera.global_position = Vector3(30.0, 78.0, 30.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 42.0
	await create_timer(0.6).timeout
	var park_image := root.get_texture().get_image()
	var park_error := park_image.save_png(output_dir.path_join("central-park-aerial.png"))
	if park_error != OK:
		push_error("Could not save central-park aerial preview: %s" % park_error)
		quit(1)
		return

	# Dedicated top-down review of the developed north-west residential block.
	# The full 104 m parcel is framed so road setbacks and building spacing are visible.
	overview_camera.global_position = Vector3(-112.0, 112.0, -112.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 50.0
	await create_timer(0.6).timeout
	var northwest_block_image := root.get_texture().get_image()
	var northwest_block_error := northwest_block_image.save_png(output_dir.path_join("northwest-residential-block.png"))
	if northwest_block_error != OK:
		push_error("Could not save north-west residential block preview: %s" % northwest_block_error)
		quit(1)
		return

	# Dedicated top-down review of the COMPLETE B08 parcel, not just the former
	# 84 m lawn patch. Frame the full 160 m block inside its road/sidewalk envelope.
	overview_camera.global_position = Vector3(140.0, 195.0, -140.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 42.0
	await create_timer(0.8).timeout
	var b08_complete_park_image := root.get_texture().get_image()
	var b08_complete_park_error := b08_complete_park_image.save_png(output_dir.path_join("b08-complete-park-aerial.png"))
	if b08_complete_park_error != OK:
		push_error("Could not save complete B08 park aerial preview: %s" % b08_complete_park_error)
		quit(1)
		return

	# Oblique B08 view shows the attraction layout, Ferris wheel and the mix of
	# evergreen and autumn canopies while retaining enough of the block boundary.
	overview_camera.global_position = Vector3(238.0, 145.0, -12.0)
	overview_camera.look_at(Vector3(140.0, 1.0, -140.0), Vector3.UP)
	overview_camera.fov = 54.0
	await create_timer(0.8).timeout
	var b08_perspective_image := root.get_texture().get_image()
	var b08_perspective_error := b08_perspective_image.save_png(output_dir.path_join("b08-park-perspective.png"))
	if b08_perspective_error != OK:
		push_error("Could not save B08 park perspective preview: %s" % b08_perspective_error)
		quit(1)
		return

	# Close top-down inspection of the central roundabout and four open entries.
	overview_camera.global_position = Vector3(0.0, 58.0, 0.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 38.0
	await create_timer(0.6).timeout
	var roundabout_image := root.get_texture().get_image()
	var roundabout_error := roundabout_image.save_png(output_dir.path_join("central-roundabout-zoom.png"))
	if roundabout_error != OK:
		push_error("Could not save roundabout zoom: %s" % roundabout_error)
		quit(1)
		return

	# Dedicated top-down checks of each of the four repaired perimeter corners.
	# These frames expose the asphalt turning lane and the trimmed kerb/sidewalk seams.
	for corner_check in [
		{"name": "inner-west", "center": Vector3(-203.0, 86.0, -203.0)},
		{"name": "inner-east", "center": Vector3(203.0, 86.0, -203.0)},
		{"name": "outer-west", "center": Vector3(-303.0, 100.0, -303.0)},
		{"name": "outer-east", "center": Vector3(303.0, 100.0, -303.0)}
	]:
		overview_camera.global_position = corner_check["center"]
		overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		overview_camera.fov = 46.0
		await create_timer(0.6).timeout
		var corner_image := root.get_texture().get_image()
		var corner_error := corner_image.save_png(output_dir.path_join("perimeter-corner-" + corner_check["name"] + ".png"))
		if corner_error != OK:
			push_error("Could not save perimeter corner preview " + corner_check["name"])
			quit(1)
			return

	# New sandstone formations are deliberately partly submerged along the harbour's shallow-water edge.
	overview_camera.global_position = Vector3(-430.0, 160.0, 205.0)
	overview_camera.look_at(Vector3(-128.0, 0.0, 320.0), Vector3.UP)
	overview_camera.fov = 56.0
	await create_timer(0.6).timeout
	var coastal_rocks_image := root.get_texture().get_image()
	var coastal_rocks_error := coastal_rocks_image.save_png(output_dir.path_join("harbour-new-sandstone-rocks.png"))
	if coastal_rocks_error != OK:
		push_error("Could not save harbour sandstone rock preview: %s" % coastal_rocks_error)
		quit(1)
		return

	# Municipal and service wayfinding boards: inspect Persian line shaping and legibility.
	overview_camera.global_position = Vector3(95.0, 20.0, -138.0)
	overview_camera.look_at(Vector3(76.0, 3.0, -184.0), Vector3.UP)
	overview_camera.fov = 48.0
	await create_timer(0.6).timeout
	var service_signs_image := root.get_texture().get_image()
	var service_signs_error := service_signs_image.save_png(output_dir.path_join("mika-city-service-signs-persian.png"))
	if service_signs_error != OK:
		push_error("Could not save Persian city-service sign preview: %s" % service_signs_error)
		quit(1)
		return

	# Main-intersection traffic signs: speed, stop, no-entry and pedestrian warnings.
	overview_camera.global_position = Vector3(-18.0, 15.0, -18.0)
	overview_camera.look_at(Vector3(-8.8, 2.6, -36.0), Vector3.UP)
	overview_camera.fov = 54.0
	await create_timer(0.6).timeout
	var traffic_signs_image := root.get_texture().get_image()
	var traffic_signs_error := traffic_signs_image.save_png(output_dir.path_join("mika-city-persian-traffic-signs.png"))
	if traffic_signs_error != OK:
		push_error("Could not save Persian traffic-sign preview: %s" % traffic_signs_error)
		quit(1)
		return

	# The new full-height 250 m broadcast tower, framed separately from the city skyline.
	overview_camera.global_position = Vector3(610.0, 245.0, 30.0)
	overview_camera.look_at(Vector3(372.0, 125.0, -160.0), Vector3.UP)
	overview_camera.fov = 50.0
	await create_timer(0.6).timeout
	var tower_image := root.get_texture().get_image()
	var tower_error := tower_image.save_png(output_dir.path_join("lattice-tv-tower-full-height.png"))
	if tower_error != OK:
		push_error("Could not save full-height tower preview: %s" % tower_error)
		quit(1)
		return

	# Follow an actually placed planter down to street level, rather than a city-wide zoom.
	var first_planter := planter_instances[0]
	var planter_target := first_planter.global_position
	overview_camera.global_position = planter_target + Vector3(5.5, 5.2, 8.0)
	overview_camera.look_at(planter_target + Vector3(0.0, 0.45, 0.0), Vector3.UP)
	overview_camera.fov = 38.0
	await create_timer(0.6).timeout
	var planter_close_image := root.get_texture().get_image()
	var planter_close_error := planter_close_image.save_png(output_dir.path_join("street-planter-closeup.png"))
	if planter_close_error != OK:
		push_error("Could not save street planter close-up: %s" % planter_close_error)
		quit(1)
		return

	# Two outer granite outcrops sit beyond the harbour mouth in the open sea.
	overview_camera.global_position = Vector3(-420.0, 130.0, 265.0)
	overview_camera.look_at(Vector3(-128.0, 0.0, 430.0), Vector3.UP)
	overview_camera.fov = 56.0
	await create_timer(0.6).timeout
	var open_sea_rocks_image := root.get_texture().get_image()
	var open_sea_rocks_error := open_sea_rocks_image.save_png(output_dir.path_join("coastal-islets-open-sea.png"))
	if open_sea_rocks_error != OK:
		push_error("Could not save open-sea rock islets preview: %s" % open_sea_rocks_error)
		quit(1)
		return

	# Low oblique view of the Ferris wheel, central fountain and park canopy.
	overview_camera.global_position = Vector3(205.0, 86.0, -68.0)
	overview_camera.look_at(Vector3(140.0, 8.0, -140.0), Vector3.UP)
	overview_camera.fov = 52.0
	await create_timer(0.6).timeout
	var ferris_wheel_image := root.get_texture().get_image()
	var ferris_wheel_error := ferris_wheel_image.save_png(output_dir.path_join("northeast-park-ferris-wheel-perspective.png"))
	if ferris_wheel_error != OK:
		push_error("Could not save Ferris wheel park preview: %s" % ferris_wheel_error)
		quit(1)
		return

	# Mid-height city view checks whether enlarged planters remain readable between buildings.
	overview_camera.global_position = Vector3(-220.0, 24.0, 34.0)
	overview_camera.look_at(Vector3(-220.0, 0.0, -80.0), Vector3.UP)
	overview_camera.fov = 48.0
	await create_timer(0.6).timeout
	var planter_street_image := root.get_texture().get_image()
	var planter_street_error := planter_street_image.save_png(output_dir.path_join("street-planter-detail.png"))
	if planter_street_error != OK:
		push_error("Could not save street planter preview: %s" % planter_street_error)
		quit(1)
		return

	# South-facing coastline view: verify the harbour mouth continues into open sea.
	overview_camera.global_position = Vector3(-80.0, 235.0, 760.0)
	overview_camera.look_at(Vector3(-80.0, 0.0, 430.0), Vector3.UP)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var open_sea_image := root.get_texture().get_image()
	var open_sea_error := open_sea_image.save_png(output_dir.path_join("southern-open-sea-coastline.png"))
	if open_sea_error != OK:
		push_error("Could not save open-sea coastline preview: %s" % open_sea_error)
		quit(1)
		return

	# Northern recreation meadow and mountain backdrop, viewed obliquely to show relief.
	overview_camera.global_position = Vector3(0.0, 155.0, -315.0)
	overview_camera.look_at(Vector3(0.0, 26.0, -535.0), Vector3.UP)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var mountain_meadow_image := root.get_texture().get_image()
	var mountain_meadow_error := mountain_meadow_image.save_png(output_dir.path_join("north-mountain-recreation-aerial.png"))
	if mountain_meadow_error != OK:
		push_error("Could not save north mountain recreation preview: %s" % mountain_meadow_error)
		quit(1)
		return

	# High top-down view confirms the meadow is one connected recreation area.
	overview_camera.global_position = Vector3(0.0, 250.0, -420.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var meadow_topdown_image := root.get_texture().get_image()
	var meadow_topdown_error := meadow_topdown_image.save_png(output_dir.path_join("north-meadow-topdown.png"))
	if meadow_topdown_error != OK:
		push_error("Could not save north meadow top-down preview: %s" % meadow_topdown_error)
		quit(1)
		return

	# Ground-level oblique inspection of the mixed woodland belt against the mountain ridge.
	overview_camera.global_position = Vector3(-142.0, 72.0, -392.0)
	overview_camera.look_at(Vector3(-142.0, 3.0, -452.0), Vector3.UP)
	overview_camera.fov = 58.0
	await create_timer(0.6).timeout
	var mountain_forest_image := root.get_texture().get_image()
	var mountain_forest_error := mountain_forest_image.save_png(output_dir.path_join("mountain-forest-oblique.png"))
	if mountain_forest_error != OK:
		push_error("Could not save mountain forest oblique preview: %s" % mountain_forest_error)
		quit(1)
		return

	# Skyline view shows the new residential and office towers in their street context.
	overview_camera.global_position = Vector3(-310.0, 190.0, 235.0)
	overview_camera.look_at(Vector3(0.0, 24.0, -75.0), Vector3.UP)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var skyline_image := root.get_texture().get_image()
	var skyline_error := skyline_image.save_png(output_dir.path_join("modern-city-skyline.png"))
	if skyline_error != OK:
		push_error("Could not save modern city skyline preview: %s" % skyline_error)
		quit(1)
		return

	# Aerial of the northern high-rise belt between the city and the recreation hills.
	overview_camera.global_position = Vector3(0.0, 205.0, -245.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 62.0
	await create_timer(0.6).timeout
	var north_skyline_image := root.get_texture().get_image()
	var north_skyline_error := north_skyline_image.save_png(output_dir.path_join("northern-highrise-belt.png"))
	if north_skyline_error != OK:
		push_error("Could not save northern high-rise belt preview: %s" % north_skyline_error)
		quit(1)
		return

	print("MIKA CITY preview captures saved: ", output_dir)
	quit()


func _sweep_vehicle_route(player_body: CharacterBody3D, route_points: PackedVector3Array) -> String:
	if route_points.size() < 2:
		return "route has fewer than two samples"
	for sample_index in range(route_points.size() - 1):
		var tangent := (route_points[sample_index + 1] - route_points[sample_index]).normalized()
		var probe_transform := player_body.global_transform
		# The real player collider is 2.0 x 1.3 x 4.0 m. Raise it 5 cm above
		# the ground plane so floor contact is not mistaken for a curb impact.
		probe_transform.origin = route_points[sample_index] + Vector3.UP * 0.68
		probe_transform.basis = Basis(Vector3.UP, atan2(-tangent.x, -tangent.z))
		var collision_info := KinematicCollision3D.new()
		if player_body.test_move(probe_transform, tangent * 0.65, collision_info, 0.001):
			var collider_name := "unknown"
			var collider_object := collision_info.get_collider()
			if collider_object is Node:
				collider_name = (collider_object as Node).name
			return "sample=%d point=%s collider=%s contact=%s normal=%s" % [
				sample_index,
				str(route_points[sample_index]),
				collider_name,
				str(collision_info.get_position()),
				str(collision_info.get_normal())
			]
	return ""
