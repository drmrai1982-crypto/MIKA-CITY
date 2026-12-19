extends SceneTree
## Runs the real gameplay scene, enables night mode near a real street lamp,
## and verifies that physical lights (not fake asphalt glow) are active.

func _initialize() -> void:
	call_deferred("_run_lamp_audit")


func _run_lamp_audit() -> void:
	var packed_scene := load("res://scenes/gameplay.tscn") as PackedScene
	if packed_scene == null:
		push_error("LAMP_AUDIT_FAILED: gameplay scene could not be loaded")
		quit(1)
		return

	var gameplay := packed_scene.instantiate() as Node3D
	root.add_child(gameplay)
	await process_frame
	await process_frame

	var player_vehicle := gameplay.get_node_or_null("PlayerVehicle") as Node3D
	var lamp_positions: Array = gameplay.get("street_light_world_positions")
	if player_vehicle == null or lamp_positions.is_empty():
		push_error("LAMP_AUDIT_FAILED: player vehicle or physical lamp positions are missing")
		quit(1)
		return

	# Put the audit vehicle beside a real lamp so the nearby-light selector is
	# tested deterministically, regardless of the gameplay spawn location.
	player_vehicle.global_position = lamp_positions[0]
	gameplay.set("vehicle", player_vehicle)
	gameplay.set("on_foot", false)
	gameplay.call("_set_night_mode", true)
	gameplay.call("_update_nearest_street_lights", 0.21)
	await process_frame

	var registered_poles := int(gameplay.get("night_street_lamp_count"))
	var ground_pools := int(gameplay.get("night_street_pool_count"))
	var zone_counts: Dictionary = gameplay.get("night_street_lamp_zone_counts")
	var realtime_nodes: Array = gameplay.get("night_accent_lights")
	var enabled_realtime := 0
	for candidate in realtime_nodes:
		var light := candidate as Light3D
		if is_instance_valid(light) and light.visible:
			enabled_realtime += 1

	var visible_bulbs := 0
	var visible_road_washes := 0
	var emissive_meshes := 0
	for candidate in gameplay.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := candidate as MeshInstance3D
		if not mesh_node.has_meta("mika_night_emissive") or not mesh_node.visible:
			continue
		emissive_meshes += 1
		var emissive_type := String(mesh_node.get_meta("mika_night_emissive_type", ""))
		if emissive_type == "bulb":
			visible_bulbs += 1
		elif emissive_type == "road_wash":
			visible_road_washes += 1

	var pool_batch := gameplay.get("night_street_glow_batch") as MultiMeshInstance3D
	var rendered_pool_instances := 0
	if is_instance_valid(pool_batch) and pool_batch.multimesh != null and pool_batch.visible:
		rendered_pool_instances = pool_batch.multimesh.instance_count

	var zone_total := 0
	for zone_name in zone_counts.keys():
		zone_total += int(zone_counts[zone_name])

	var report := {
		"registered_pole_count": registered_poles,
		"visible_emissive_bulbs_in_night_mode": visible_bulbs,
		"enabled_realtime_3d_lights_near_audit_vehicle": enabled_realtime,
		"registered_realtime_3d_lights": realtime_nodes.size(),
		"ground_glow_pool_count": ground_pools,
		"visible_multimesh_pool_instances": rendered_pool_instances,
		"visible_road_wash_strips": visible_road_washes,
		"visible_emissive_mesh_total": emissive_meshes,
		"route_pole_counts": zone_counts,
		"route_count_sum": zone_total
	}
	var report_json := JSON.stringify(report)
	print("MIKA_LAMP_AUDIT_JSON: " + report_json)

	var workspace := OS.get_environment("GITHUB_WORKSPACE")
	if workspace != "":
		var out_dir := workspace.path_join("dist")
		DirAccess.make_dir_recursive_absolute(out_dir)
		var audit_file := FileAccess.open(out_dir.path_join("lamp-audit.json"), FileAccess.WRITE)
		if audit_file != null:
			audit_file.store_string(report_json + "\n")
			audit_file.close()

	var passed := (
		registered_poles > 0
		and visible_bulbs == registered_poles
		and ground_pools == 0
		and rendered_pool_instances == 0
		and visible_road_washes == 0
		and zone_total == registered_poles
		and realtime_nodes.size() == registered_poles
		and enabled_realtime > 0
		and enabled_realtime <= 6
	)
	if not passed:
		push_error("LAMP_AUDIT_FAILED: physical light activation or no-fake-glow checks did not pass")
		quit(1)
		return

	print("MIKA_LAMP_AUDIT: PASS")
	quit(0)
