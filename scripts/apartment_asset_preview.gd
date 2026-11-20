extends Node3D
## Standalone preview for the candidate apartment GLB.
## Does not modify gameplay.tscn or the driving systems.

const MODEL_PATH := "res://assets/environment/apartment_block_godot.glb"

func _ready() -> void:
	_build_lighting()
	_build_ground()
	_build_camera()
	if ResourceLoader.exists(MODEL_PATH):
		var packed := load(MODEL_PATH) as PackedScene
		if packed != null:
			var model := packed.instantiate() as Node3D
			if model != null:
				model.name = "ApartmentBlockCandidate"
				add_child(model)
				_frame_model(model)
			else:
				_show_status("ریشه مدل سه‌بعدی از نوع Node3D نیست.")
		else:
			_show_status("مدل پیدا شد، اما Godot نتوانست آن را بارگذاری کند.")
	else:
		_show_status("فایل مدل هنوز در مسیر زیر قرار نگرفته است:\n" + MODEL_PATH)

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
	plane.size = Vector2(100.0, 100.0)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.21, 0.22)
	material.roughness = 0.94
	ground.material_override = material
	ground.position.y = -0.08
	add_child(ground)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "PreviewCamera"
	camera.position = Vector3(42.0, 29.0, 46.0)
	camera.fov = 48.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 8.0, 0.0), Vector3.UP)

func _frame_model(model: Node3D) -> void:
	# Keep the candidate's authored scale intact.
	model.position = Vector3.ZERO
	model.rotation_degrees.y = 0.0

func _show_status(message: String) -> void:
	var label := Label3D.new()
	label.text = message
	label.position = Vector3(0.0, 2.0, 0.0)
	label.font_size = 48
	label.pixel_size = 0.01
	label.modulate = Color(0.82, 0.92, 0.98)
	add_child(label)
