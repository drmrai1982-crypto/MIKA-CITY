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

	print("B02 VALIDATION PASSED: exactly one hospital; authored root scale preserved; yaw=90 degrees; east-facing entrance; ambulance access=%.2f m; center=%s." % [ambulance_lane, str(pos)])
	gameplay.queue_free()
	quit(0)
