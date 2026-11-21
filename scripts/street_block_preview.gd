extends Node3D
## Lightweight, isolated street-block preview. Does not touch gameplay systems.

const APARTMENT_PATH := "res://assets/environment/apartment_block_godot.glb"

func _ready() -> void:
	_build_environment()
	_build_road()
	_build_sidewalks()
	_build_markings()
	_build_street_lights()
	_build_urban_details()
	_add_apartment_candidate()
	_build_camera()

func _mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _box(parent: Node3D, name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = position
	item.material_override = material
	parent.add_child(item)
	return item

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.43, 0.58, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.84)
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

func _build_road() -> void:
	var asphalt := _mat(Color(0.105, 0.115, 0.12))
	_box(self, "AsphaltRoad", Vector3(14.0, 0.12, 72.0), Vector3(0.0, -0.06, 0.0), asphalt)
	var verge := _mat(Color(0.24, 0.27, 0.27))
	_box(self, "RoadShoulderLeft", Vector3(1.0, 0.1, 72.0), Vector3(-7.5, -0.055, 0.0), verge)
	_box(self, "RoadShoulderRight", Vector3(1.0, 0.1, 72.0), Vector3(7.5, -0.055, 0.0), verge)

func _build_sidewalks() -> void:
	var concrete := _mat(Color(0.48, 0.49, 0.47))
	var curb := _mat(Color(0.66, 0.67, 0.64))
	var paving := _mat(Color(0.39, 0.41, 0.40))
	for side in [-1.0, 1.0]:
		_box(self, "Sidewalk_%s" % side, Vector3(5.0, 0.24, 72.0), Vector3(side * 10.0, 0.04, 0.0), concrete)
		_box(self, "PavingStrip_%s" % side, Vector3(2.8, 0.025, 72.0), Vector3(side * 10.0, 0.175, 0.0), paving)
		_box(self, "Curb_%s" % side, Vector3(0.22, 0.32, 72.0), Vector3(side * 7.95, 0.12, 0.0), curb)

func _build_markings() -> void:
	var paint := _mat(Color(0.86, 0.86, 0.81), 0.75)
	for z in range(-32, 36, 8):
		_box(self, "CenterDash_%d" % z, Vector3(0.14, 0.012, 3.8), Vector3(0.0, 0.008, float(z)), paint)
	for side in [-1.0, 1.0]:
		_box(self, "EdgeLine_%s" % side, Vector3(0.11, 0.012, 72.0), Vector3(side * 6.55, 0.008, 0.0), paint)

func _build_street_lights() -> void:
	var pole_material := _mat(Color(0.12, 0.14, 0.15), 0.55)
	var lamp_material := _mat(Color(0.82, 0.78, 0.62), 0.35)
	for side in [-1.0, 1.0]:
		for z in [-25.0, -5.0, 15.0, 35.0]:
			var pole := MeshInstance3D.new()
			pole.name = "StreetLightPole"
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.075
			cylinder.bottom_radius = 0.11
			cylinder.height = 6.2
			pole.mesh = cylinder
			pole.position = Vector3(side * 11.7, 3.1, z)
			pole.material_override = pole_material
			add_child(pole)
			_box(self, "LampArm", Vector3(1.25, 0.09, 0.09), Vector3(side * 11.15, 6.05, z), pole_material)
			var head := MeshInstance3D.new()
			head.name = "LampHead"
			var head_mesh := BoxMesh.new()
			head_mesh.size = Vector3(0.42, 0.12, 0.28)
			head.mesh = head_mesh
			head.position = Vector3(side * 10.55, 5.98, z)
			head.material_override = lamp_material
			add_child(head)

func _add_apartment_candidate() -> void:
	if not ResourceLoader.exists(APARTMENT_PATH):
		return
	var packed := load(APARTMENT_PATH) as PackedScene
	if packed == null:
		return
	var building := packed.instantiate() as Node3D
	if building == null:
		return
	building.name = "ApprovedApartmentCandidate"
	building.position = Vector3(28.0, 0.0, -12.0)
	add_child(building)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "StreetPreviewCamera"
	camera.position = Vector3(30.0, 22.0, 34.0)
	camera.fov = 55.0
	add_child(camera)
	camera.look_at(Vector3(2.0, 3.0, 0.0), Vector3.UP)
	camera.current = true

func _build_urban_details() -> void:
	# Subtle construction joints make the sidewalks read as real paving slabs.
	var joint_material := _mat(Color(0.29, 0.31, 0.30), 1.0)
	for side in [-1.0, 1.0]:
		for z in range(-32, 36, 4):
			_box(self, "PavingJoint_%s_%d" % [side, z], Vector3(2.75, 0.008, 0.035), Vector3(side * 10.0, 0.191, float(z)), joint_material)

	# A compact pedestrian crossing near the far end of the sample block.
	var crossing_material := _mat(Color(0.88, 0.88, 0.82), 0.82)
	for i in range(7):
		var x := -5.4 + float(i) * 1.8
		_box(self, "CrosswalkStripe_%d" % i, Vector3(1.05, 0.018, 4.2), Vector3(x, 0.012, 25.0), crossing_material)

	# Manhole cover and restrained drainage details add scale without heavy effects.
	var metal_material := _mat(Color(0.20, 0.22, 0.23), 0.62)
	var manhole := MeshInstance3D.new()
	manhole.name = "RoadManhole"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.48
	disc.bottom_radius = 0.48
	disc.height = 0.035
	manhole.mesh = disc
	manhole.position = Vector3(4.8, 0.025, -13.0)
	manhole.material_override = metal_material
	add_child(manhole)

	for side in [-1.0, 1.0]:
		for z in [-28.0, -8.0, 12.0, 32.0]:
			_box(self, "DrainageSlot_%s_%s" % [side, z], Vector3(0.34, 0.012, 0.9), Vector3(side * 7.55, 0.012, z), metal_material)
