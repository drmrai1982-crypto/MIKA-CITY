extends RefCounted
## Optional GLB loader for the two vehicle quality tiers.
## Missing or invalid assets return false so the existing procedural builders remain usable.

static func attach_player_model(
	parent: Node3D,
	vehicle_id: String,
	wheel_roll_nodes: Array[Node3D],
	front_wheel_pivots: Array[Node3D]
) -> bool:
	var path := "res://assets/vehicles/player/%s/model.glb" % vehicle_id
	if not ResourceLoader.exists(path):
		return false
	var packed_scene := load(path) as PackedScene
	if packed_scene == null:
		push_warning("Vehicle asset is not a valid PackedScene: " + path)
		return false
	var instance := packed_scene.instantiate()
	if not (instance is Node3D):
		instance.free()
		push_warning("Vehicle asset root must inherit Node3D: " + path)
		return false
	instance.name = "ImportedPlayerVehicle"
	parent.add_child(instance)
	_collect_wheel_nodes(instance, wheel_roll_nodes, front_wheel_pivots)
	return true


static func attach_traffic_model(parent: Node3D, vehicle_id: String) -> bool:
	var path := "res://assets/vehicles/traffic/%s/model.glb" % vehicle_id
	if not ResourceLoader.exists(path):
		return false
	var packed_scene := load(path) as PackedScene
	if packed_scene == null:
		push_warning("Traffic asset is not a valid PackedScene: " + path)
		return false
	var instance := packed_scene.instantiate()
	if not (instance is Node3D):
		instance.free()
		push_warning("Traffic asset root must inherit Node3D: " + path)
		return false
	instance.name = "ImportedTrafficVehicle"
	parent.add_child(instance)
	return true


static func _collect_wheel_nodes(
	root: Node,
	wheel_roll_nodes: Array[Node3D],
	front_wheel_pivots: Array[Node3D]
) -> void:
	for child in root.get_children():
		if child is Node3D:
			var node_name := String(child.name).to_lower()
			if node_name.contains("wheel") and node_name.contains("pivot") and node_name.contains("front"):
				front_wheel_pivots.append(child)
			elif child is MeshInstance3D:
				var is_rolling_wheel := node_name.contains("wheel") or node_name.contains("tire") or node_name.contains("tyre")
				var is_non_rolling_wheel := node_name.contains("steering") or node_name.contains("spare")
				if is_rolling_wheel and not is_non_rolling_wheel:
					wheel_roll_nodes.append(child)
		_collect_wheel_nodes(child, wheel_roll_nodes, front_wheel_pivots)
