extends Node3D
## Standalone preview for the candidate apartment GLB.
## Frames imported geometry automatically so large authored model scales do not
## leave the asset outside the camera view. Does not modify gameplay scenes.

const MODEL_PATH := "res://assets/environment/apartment_block_godot.glb"

var preview_camera: Camera3D


func _ready() -> void:
	_build_lighting()
	_build_ground()
	_build_camera()
	if not ResourceLoader.exists(MODEL_PATH):
		_show_status("فایل مدل هنوز در مسیر زیر قرار نگرفته است:\n" + MODEL_PATH)
		return

	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		_show_status("مدل پیدا شد، اما Godot نتوانست آن را بارگذاری کند.")
		return

	var model := packed.instantiate() as Node3D
	if model == null:
		_show_status("ریشه مدل سه‌بعدی از نوع Node3D نیست.")
		return

	model.name = "ApartmentBlockCandidate"
	add_child(model)
	_frame_model(model)


func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.075, 0.095)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68, 0.73, 0.80)
	environment.ambient_light_energy = 0.7
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500.0, 500.0)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.21, 0.22)
	material.roughness = 0.94
	ground.material_override = material
	ground.position.y = -0.04
	add_child(ground)


func _build_camera() -> void:
	preview_camera = Camera3D.new()
	preview_camera.name = "PreviewCamera"
	preview_camera.fov = 48.0
	preview_camera.current = true
	add_child(preview_camera)


func _frame_model(model: Node3D) -> void:
	var combined_bounds := AABB()
	var has_bounds := false
	var inverse_model_transform := model.global_transform.affine_inverse()

	for item in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative_transform := inverse_model_transform * mesh_instance.global_transform
		var mesh_bounds := mesh_instance.get_aabb() * relative_transform
		if not has_bounds:
			combined_bounds = mesh_bounds
			has_bounds = true
		else:
			combined_bounds = combined_bounds.merge(mesh_bounds)

	if not has_bounds or combined_bounds.size.length() < 0.01:
		_show_status("مدل بارگذاری شد، اما هندسه قابل نمایش پیدا نشد.")
		return

	# Center the asset horizontally and place its lowest point on the ground.
	var bounds_center := combined_bounds.position + combined_bounds.size * 0.5
	model.position = Vector3(-bounds_center.x, -combined_bounds.position.y, -bounds_center.z)

	var target := Vector3(0.0, combined_bounds.size.y * 0.46, 0.0)
	var largest_dimension := maxf(combined_bounds.size.x, maxf(combined_bounds.size.y, combined_bounds.size.z))
	var safe_dimension := maxf(largest_dimension, 2.0)
	var distance := (safe_dimension * 0.72) / tan(deg_to_rad(preview_camera.fov * 0.5))
	preview_camera.position = target + Vector3(distance * 0.82, distance * 0.56, distance)
	preview_camera.look_at(target, Vector3.UP)


func _show_status(message: String) -> void:
	var label := Label3D.new()
	label.text = message
	label.position = Vector3(0.0, 2.0, 0.0)
	label.font_size = 48
	label.pixel_size = 0.01
	label.modulate = Color(0.82, 0.92, 0.98)
	add_child(label)
