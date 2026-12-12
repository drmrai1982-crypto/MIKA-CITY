extends SceneTree

func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var packed := load("res://scenes/gameplay.tscn") as PackedScene
	if packed == null:
		push_error("B02 validation failed: gameplay scene could not be loaded.")
		quit(1)
		return

	var gameplay := packed.instantiate() as Node3D
	if gameplay == null:
		push_error("B02 validation failed: gameplay root is not Node3D.")
		quit(1)
		return

	root.add_child(gameplay)
	await process_frame

	# Diagnostic-only pass: inspect the imported hospital scene's actual node transforms
	# and each mesh-local AABB. This does not alter gameplay placement or asset scale.
	var diagnostic_scene := load("res://assets/tevy/city/hospital-building_lod1.glb") as PackedScene
	if diagnostic_scene != null:
		var diagnostic_root := diagnostic_scene.instantiate() as Node3D
		if diagnostic_root != null:
			root.add_child(diagnostic_root)
			await process_frame
			_dump_hospital_mesh_tree(diagnostic_root, diagnostic_root.name)
			diagnostic_root.queue_free()
			await process_frame

	var hospital := gameplay.get_node_or_null("B02_Hospital") as StaticBody3D
	if hospital == null:
		push_error("B02 validation failed: B02_Hospital was not created by gameplay _ready().")
		quit(1)
		return

	var b02_building_count := 0
	for child in gameplay.get_children():
		if child.has_meta("mika_block_id") and String(child.get_meta("mika_block_id")) == "B02":
			b02_building_count += 1
	if b02_building_count != 1:
		push_error("B02 validation failed: expected exactly one B02 building, found %d." % b02_building_count)
		quit(1)
		return

	var visual := hospital.get_child(0) as Node3D
	if visual == null:
		push_error("B02 validation failed: hospital visual node is missing.")
		quit(1)
		return
	if not visual.scale.is_equal_approx(Vector3.ONE):
		push_error("B02 validation failed: hospital root scale was changed: %s" % str(visual.scale))
		quit(1)
		return
	if not is_equal_approx(rad_to_deg(visual.rotation.y), 90.0):
		push_error("B02 validation failed: hospital yaw is not 90 degrees: %.3f" % rad_to_deg(visual.rotation.y))
		quit(1)
		return

	# Verify the imported mesh's final world-space bounds, not only the parent center.
	var bounds_result := _get_subtree_global_mesh_bounds(visual)
	if not bool(bounds_result.get("valid", false)):
		push_error("B02 validation failed: final hospital mesh bounds could not be measured.")
		quit(1)
		return
	var actual_bounds: AABB = bounds_result["bounds"]
	var actual_center := actual_bounds.get_center()
	# The visible imported mesh must sit on the city surface, not be vertically
	# centered around Y=0. Ground/asphalt top is Y=0.08 m in this scene.
	var expected_ground_y := 0.08
	if absf(actual_bounds.position.y - expected_ground_y) > 0.03:
		push_error("B02 validation failed: hospital floor is not grounded. mesh_min_y=%.4f expected=%.2f" % [actual_bounds.position.y, expected_ground_y])
		quit(1)
		return
	if actual_bounds.size.y < 32.0:
		push_error("B02 validation failed: expected full six-storey hospital height; measured height=%.3f m" % actual_bounds.size.y)
		quit(1)
		return
	var hospital_collision := hospital.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if hospital_collision == null:
		push_error("B02 validation failed: hospital CollisionShape3D is missing.")
		quit(1)
		return
	var collision_center_world_y := hospital_collision.global_position.y
	var mesh_center_world_y := actual_center.y
	print("B02_HOSPITAL_VERTICAL_ALIGNMENT mesh_min_y=%.6f mesh_max_y=%.6f mesh_center_y=%.6f collision_local_y=%.6f collision_world_y=%.6f collision_shape_size=%s" % [actual_bounds.position.y, actual_bounds.end.y, mesh_center_world_y, hospital_collision.position.y, collision_center_world_y, str((hospital_collision.shape as BoxShape3D).size) if hospital_collision.shape is BoxShape3D else "non-box"])
	if absf(collision_center_world_y - mesh_center_world_y) > 0.05:
		push_error("B02 validation failed: hospital collision center Y=%.4f does not match actual mesh center Y=%.4f." % [collision_center_world_y, mesh_center_world_y])
		quit(1)
		return
	if absf(actual_center.x - hospital.position.x) > 0.05 or absf(actual_center.z - hospital.position.z) > 0.05:
		push_error("B02 validation failed: rotated hospital mesh is not centered on its placement. mesh_center=%s placement=%s" % [str(actual_center), str(hospital.position)])
		quit(1)
		return

	# The B02 street/curb/sidewalk exclusion is 8.46 m from each road axis.
	# Check every side against the actual imported mesh, after the 90-degree turn.
	var safe_min_x := -60.0 + 8.46
	var safe_max_x := 0.0 - 8.46
	var safe_min_z := -320.0 + 8.46
	var safe_max_z := -220.0 - 8.46
	var bounds_tolerance := 0.02
	if actual_bounds.position.x < safe_min_x - bounds_tolerance or actual_bounds.end.x > safe_max_x + bounds_tolerance:
		push_error("B02 validation failed: actual hospital mesh overlaps an X road/sidewalk exclusion. bounds=%s safe=[%.2f, %.2f]" % [str(actual_bounds), safe_min_x, safe_max_x])
		quit(1)
		return
	if actual_bounds.position.z < safe_min_z - bounds_tolerance or actual_bounds.end.z > safe_max_z + bounds_tolerance:
		push_error("B02 validation failed: actual hospital mesh overlaps a Z road/sidewalk exclusion. bounds=%s safe=[%.2f, %.2f]" % [str(actual_bounds), safe_min_z, safe_max_z])
		quit(1)
		return

	var measured_ambulance_lane := safe_max_x - actual_bounds.end.x
	if measured_ambulance_lane < 4.5 - bounds_tolerance:
		push_error("B02 validation failed: measured entrance-side ambulance lane is below 4.5 m: %.3f" % measured_ambulance_lane)
		quit(1)
		return

	var ambulance_lane := float(hospital.get_meta("mika_ambulance_lane_width_m", 0.0))
	if ambulance_lane < 4.5:
		push_error("B02 validation failed: ambulance lane is below 4.5 m: %.3f" % ambulance_lane)
		quit(1)
		return
	if String(hospital.get_meta("mika_block_id", "")) != "B02":
		push_error("B02 validation failed: block metadata is not B02.")
		quit(1)
		return
	if String(hospital.get_meta("mika_building_role", "")) != "single_hospital":
		push_error("B02 validation failed: building role is not single_hospital.")
		quit(1)
		return

	var pos := hospital.position
	if pos.x < -60.0 or pos.x > 0.0 or pos.z < -320.0 or pos.z > -220.0:
		push_error("B02 validation failed: hospital center is outside the B02 block: %s" % str(pos))
		quit(1)
		return

	print("B02 VALIDATION PASSED: exactly one six-storey hospital; floor grounded at Y=%.2f m; authored scale preserved; yaw=90 degrees; entrance east; ambulance lane=%.2f m; actual mesh bounds=%s; center=%s." % [actual_bounds.position.y, measured_ambulance_lane, str(actual_bounds), str(pos)])
	gameplay.queue_free()
	quit(0)


func _dump_hospital_mesh_tree(node: Node, node_path: String) -> void:
	if node is Node3D:
		var spatial := node as Node3D
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			var local_aabb := mesh_instance.get_aabb()
			var world_aabb := mesh_instance.global_transform * local_aabb
			print("B02_HOSPITAL_MESH_DIAG path=%s local_transform=%s global_transform=%s local_aabb=%s world_aabb=%s" % [node_path, str(mesh_instance.transform), str(mesh_instance.global_transform), str(local_aabb), str(world_aabb)])
		else:
			print("B02_HOSPITAL_NODE_DIAG path=%s local_transform=%s global_transform=%s" % [node_path, str(spatial.transform), str(spatial.global_transform)])
	for child in node.get_children():
		_dump_hospital_mesh_tree(child, node_path + "/" + child.name)


func _get_subtree_global_mesh_bounds(node: Node) -> Dictionary:
	var bounds := AABB()
	var has_bounds := false
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var mesh_bounds: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
				bounds = bounds.merge(mesh_bounds) if has_bounds else mesh_bounds
				has_bounds = true
		for child in current.get_children():
			pending.append(child)
	return {"bounds": bounds, "valid": has_bounds}
