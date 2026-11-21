extends Node3D
## MIKA CITY — first technical prototype. Primitive geometry keeps it lightweight.

const CAR_ACCELERATION := 24.0
const CAR_REVERSE := 12.0
const CAR_MAX_SPEED := 34.0
const CAR_STEER_RATE := 1.65
const DRAG := 7.0

var vehicle: CharacterBody3D
var camera_third: Camera3D
var camera_first: Camera3D
var overview_camera: Camera3D
var overview_mode := false
var speed_label: Label
var mode_label: Label
var first_person := false
var forward_speed := 0.0
var wheel_roll_nodes: Array[Node3D] = []
var front_wheel_pivots: Array[Node3D] = []
var vehicle_visual: Node3D
var motorcycle_visual: Node3D
var motorcycle_mode := false
var motorcycle_wheel_nodes: Array[Node3D] = []
var race_active := false
var race_elapsed := 0.0
var race_next_checkpoint := 0
var race_checkpoint_areas: Array[Area3D] = []
var race_gate_nodes: Array[Node3D] = []
var race_status_label: Label
var race_time_label: Label
var on_foot := false
var pedestrian: CharacterBody3D
var pedestrian_camera: Camera3D
var pedestrian_visual: Node3D
var ambient_traffic: Array[Node3D] = []
var ambient_traffic_speeds: Array[float] = []

# Low-cost ambient pedestrians: waypoint movement, proximity dialogue and pooled timing.
var ambient_pedestrians: Array[Node3D] = []
var ambient_pedestrian_routes: Array = []
var ambient_pedestrian_targets: Array[int] = []
var ambient_pedestrian_speeds: Array[float] = []
var ambient_pedestrian_labels: Array[Label3D] = []
var ambient_pedestrian_cooldowns: Array[float] = []
var ambient_pedestrian_bubble_timers: Array[float] = []
var pedestrian_update_accumulator := 0.0
var pedestrian_global_speech_cooldown := 0.0
var pedestrian_dialogue_index := 0
var pedestrian_dialogue_lines: Array[String] = [
	"سلام میکا! چطوری؟",
	"به شهر میکا خوش آمدی!",
	"روز خوبی داشته باشی میکا!",
	"چه ماشین قشنگی!",
	"از قدم زدن در شهر لذت ببر!",
	"موفق باشی میکا!"
]

# Procedural, tiny engine loops; no large per-vehicle audio files are required.
var car_engine_player: AudioStreamPlayer3D
var motorcycle_engine_player: AudioStreamPlayer3D


func _ready() -> void:
	_build_world()
	_build_ambient_traffic()
	_build_ambient_pedestrians()
	_build_vehicle()
	_build_pedestrian()
	_build_race_course()
	_build_hud()
	_build_touch_controls()


func _show_splash_screen() -> void:
	var splash_layer := CanvasLayer.new()
	splash_layer.name = "StartupSplash"
	splash_layer.layer = 100
	add_child(splash_layer)

	var background := ColorRect.new()
	background.name = "SplashBackground"
	background.color = Color(0.018, 0.035, 0.065, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_layer.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_layer.add_child(center)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 22)
	content.custom_minimum_size = Vector2(560, 420)
	content.layout_direction = Control.LAYOUT_DIRECTION_RTL
	center.add_child(content)

	var app_icon := TextureRect.new()
	app_icon.texture = load("res://assets/icon.svg")
	app_icon.custom_minimum_size = Vector2(190, 190)
	app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	app_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(app_icon)

	var game_title := Label.new()
	game_title.text = "شهر میکا"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game_title.add_theme_font_size_override("font_size", 64)
	game_title.add_theme_color_override("font_color", Color(0.18, 0.92, 0.96))
	content.add_child(game_title)

	var subtitle := Label.new()
	subtitle.text = "یک ماجراجویی بزرگ در شهر"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.82, 0.90, 0.96))
	content.add_child(subtitle)

	var separator := HSeparator.new()
	content.add_child(separator)

	var studio := Label.new()
	studio.text = "شرکت سازنده: میکا ای آی تکنولوژی"
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	studio.add_theme_font_size_override("font_size", 22)
	studio.add_theme_color_override("font_color", Color(0.35, 0.82, 0.88))
	content.add_child(studio)

	var creators_title := Label.new()
	creators_title.text = "سازندگان"
	creators_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creators_title.add_theme_font_size_override("font_size", 20)
	creators_title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	content.add_child(creators_title)

	var creators := Label.new()
	creators.text = "محمود رزاززاده\nشمسی سوختانلو\nمیکائیل رزاززاده"
	creators.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creators.add_theme_font_size_override("font_size", 19)
	creators.add_theme_color_override("font_color", Color(0.78, 0.85, 0.92))
	content.add_child(creators)

	await get_tree().create_timer(5.0).timeout
	if is_instance_valid(splash_layer):
		splash_layer.queue_free()


func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.72, 0.82)
	environment.ambient_light_energy = 0.65
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240.0, 240.0)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.16, 0.22, 0.20)
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)

	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(240.0, 0.2, 240.0)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground.add_child(ground_collision)
	add_child(ground)

	_build_road()
	_build_test_buildings()


func _build_road() -> void:
	# Main north-south avenue and two east-west connecting streets.
	_add_city_box(Vector3(12.0, 0.08, 180.0), Vector3(0.0, 0.04, -18.0), Color(0.075, 0.085, 0.10))
	for road_z in [-35.0, 35.0]:
		_add_city_box(Vector3(140.0, 0.08, 12.0), Vector3(0.0, 0.04, road_z), Color(0.075, 0.085, 0.10))

	# Raised sidewalks along the central avenue.
	for side in [-1.0, 1.0]:
		_add_city_box(Vector3(2.2, 0.22, 180.0), Vector3(side * 7.2, 0.11, -18.0), Color(0.43, 0.46, 0.44))
	# Sidewalks along the two cross streets.
	for road_z in [-35.0, 35.0]:
		for side in [-1.0, 1.0]:
			_add_city_box(Vector3(140.0, 0.22, 2.2), Vector3(0.0, 0.11, road_z + side * 7.2), Color(0.43, 0.46, 0.44))

	# Dashed lane markings, kept simple to reduce rendering cost.
	for z_pos in range(-100, 80, 12):
		_add_city_box(Vector3(0.18, 0.025, 5.0), Vector3(0.0, 0.095, float(z_pos)), Color(0.92, 0.88, 0.66))
	for road_z in [-35.0, 35.0]:
		for x_pos in range(-60, 70, 12):
			_add_city_box(Vector3(5.0, 0.025, 0.18), Vector3(float(x_pos), 0.095, road_z), Color(0.92, 0.88, 0.66))

	# Short crosswalk bars at the two main intersections.
	for road_z in [-35.0, 35.0]:
		for stripe in range(5):
			var x_pos := -4.5 + float(stripe) * 2.25
			_add_city_box(Vector3(1.1, 0.035, 2.4), Vector3(x_pos, 0.105, road_z - 8.0), Color(0.82, 0.85, 0.84))
			_add_city_box(Vector3(1.1, 0.035, 2.4), Vector3(x_pos, 0.105, road_z + 8.0), Color(0.82, 0.85, 0.84))

	_build_street_lights()
	_build_traffic_signals()


func _build_traffic_signals() -> void:
	# Compact traffic_signal_node poles at the two main intersections.
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.12, 0.15, 0.17)
	pole_material.roughness = 0.72
	var housing_material := StandardMaterial3D.new()
	housing_material.albedo_color = Color(0.055, 0.065, 0.075)
	housing_material.roughness = 0.55
	var signal_colors: Array[Color] = [
		Color(0.85, 0.12, 0.09),
		Color(0.88, 0.58, 0.10),
		Color(0.12, 0.72, 0.30)
	]
	for road_z in [-35.0, 35.0]:
		for signal_spec in [
			{"x": -7.8, "z": road_z - 7.8, "facing": 1.0},
			{"x": 7.8, "z": road_z + 7.8, "facing": -1.0}
		]:
			var traffic_signal_node := Node3D.new()
			traffic_signal_node.position = Vector3(float(signal_spec["x"]), 0.0, float(signal_spec["z"]))
			traffic_signal_node.rotation.y = 0.0 if float(signal_spec["facing"]) > 0.0 else PI
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.09
			pole_mesh.height = 3.8
			pole.mesh = pole_mesh
			pole.position.y = 1.9
			pole.material_override = pole_material
			traffic_signal_node.add_child(pole)
			var housing := MeshInstance3D.new()
			var housing_mesh := BoxMesh.new()
			housing_mesh.size = Vector3(0.48, 1.25, 0.38)
			housing.mesh = housing_mesh
			housing.position = Vector3(0.0, 3.45, 0.0)
			housing.material_override = housing_material
			traffic_signal_node.add_child(housing)
			for light_index in range(3):
				var lens := MeshInstance3D.new()
				var lens_mesh := SphereMesh.new()
				lens_mesh.radius = 0.115
				lens_mesh.height = 0.23
				lens.mesh = lens_mesh
				lens.position = Vector3(0.0, 3.88 - float(light_index) * 0.42, 0.205)
				var lens_material := StandardMaterial3D.new()
				lens_material.albedo_color = signal_colors[light_index]
				lens_material.emission_enabled = true
				lens_material.emission = signal_colors[light_index] * 0.35
				lens_material.emission_energy_multiplier = 0.45
				lens.material_override = lens_material
				traffic_signal_node.add_child(lens)
			add_child(traffic_signal_node)


func _build_test_buildings() -> void:
	var colors: Array[Color] = [
		Color(0.22, 0.32, 0.40),
		Color(0.34, 0.38, 0.43),
		Color(0.27, 0.35, 0.34),
		Color(0.39, 0.34, 0.29),
		Color(0.30, 0.31, 0.39)
	]
	var positions: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		for x_offset in [22.0, 43.0]:
			for z_pos in [-70.0, 0.0, 70.0]:
				positions.append(Vector3(side * x_offset, 0.0, z_pos))

	for i in range(positions.size()):
		var width := 11.0 + float(i % 3) * 2.0
		var depth := 12.0 + float(i % 2) * 3.0
		var height := 10.0 + float(i % 4) * 5.0
		_add_building(positions[i], Vector3(width, height, depth), colors[i % colors.size()])

	_build_park()


func _add_city_box(box_size: Vector3, box_position: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	item.mesh = mesh
	item.position = box_position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	item.material_override = material
	add_child(item)
	return item


func _add_building(building_position: Vector3, building_size: Vector3, color: Color) -> void:
	var building := StaticBody3D.new()
	building.position = Vector3(building_position.x, building_size.y * 0.5, building_position.z)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = building_size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	mesh_instance.material_override = material
	building.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = building_size
	collision.shape = shape
	building.add_child(collision)
	add_child(building)

	# One MultiMesh batches all facade windows for this building into a single draw call.
	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3(1.7, 1.35, 0.08)
	var window_material := StandardMaterial3D.new()
	window_material.albedo_color = Color(0.16, 0.34, 0.43)
	window_material.metallic = 0.18
	window_material.roughness = 0.28
	window_material.emission_enabled = true
	window_material.emission = Color(0.025, 0.075, 0.10)
	window_material.emission_energy_multiplier = 0.35
	var window_transforms: Array[Transform3D] = []
	var floor_count := maxi(1, int(building_size.y / 3.2))
	for floor_index in range(floor_count):
		var window_y := -building_size.y * 0.5 + 2.0 + float(floor_index) * 3.2
		for column_side in [-1.0, 1.0]:
			var window_x: float = float(column_side) * building_size.x * 0.25
			for facade_side in [-1.0, 1.0]:
				var window_z: float = float(facade_side) * (building_size.z * 0.5 + 0.045)
				window_transforms.append(Transform3D(Basis.IDENTITY, Vector3(window_x, window_y, window_z)))
	var window_multimesh := MultiMesh.new()
	window_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	window_multimesh.mesh = window_mesh
	window_multimesh.instance_count = window_transforms.size()
	for window_index in range(window_transforms.size()):
		window_multimesh.set_instance_transform(window_index, window_transforms[window_index])
	var windows := MultiMeshInstance3D.new()
	windows.multimesh = window_multimesh
	windows.material_override = window_material
	building.add_child(windows)

	# Lightweight storefront details make the street-facing facades feel lived-in.
	var facade_trim_material := StandardMaterial3D.new()
	facade_trim_material.albedo_color = color.lightened(0.22)
	facade_trim_material.metallic = 0.28
	facade_trim_material.roughness = 0.42
	for trim_side in [-1.0, 1.0]:
		var facade_pillar := MeshInstance3D.new()
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.18, building_size.y, 0.16)
		facade_pillar.mesh = pillar_mesh
		facade_pillar.position = Vector3(trim_side * building_size.x * 0.43, 0.0, building_size.z * 0.5 + 0.08)
		facade_pillar.material_override = facade_trim_material
		building.add_child(facade_pillar)

	var storefront_glass := MeshInstance3D.new()
	var storefront_mesh := BoxMesh.new()
	storefront_mesh.size = Vector3(building_size.x * 0.58, 1.85, 0.07)
	storefront_glass.mesh = storefront_mesh
	storefront_glass.position = Vector3(0.0, -building_size.y * 0.5 + 1.12, building_size.z * 0.5 + 0.07)
	var storefront_material := StandardMaterial3D.new()
	storefront_material.albedo_color = Color(0.055, 0.16, 0.20)
	storefront_material.metallic = 0.38
	storefront_material.roughness = 0.22
	storefront_material.emission_enabled = true
	storefront_material.emission = Color(0.012, 0.045, 0.055)
	storefront_material.emission_energy_multiplier = 0.3
	storefront_glass.material_override = storefront_material
	building.add_child(storefront_glass)

	var entrance_canopy := MeshInstance3D.new()
	var canopy_mesh := BoxMesh.new()
	canopy_mesh.size = Vector3(building_size.x * 0.66, 0.16, 0.72)
	entrance_canopy.mesh = canopy_mesh
	entrance_canopy.position = Vector3(0.0, -building_size.y * 0.5 + 2.12, building_size.z * 0.5 + 0.34)
	entrance_canopy.material_override = facade_trim_material
	building.add_child(entrance_canopy)

	# A restrained roof rim gives each block a little visual definition.
	_add_city_box(Vector3(building_size.x + 0.35, 0.28, building_size.z + 0.35), Vector3(building_position.x, building_size.y + 0.14, building_position.z), color.lightened(0.12))


func _build_street_lights() -> void:
	for z_pos in [-82.0, -52.0, -18.0, 18.0, 52.0, 82.0]:
		for side in [-1.0, 1.0]:
			var x_pos: float = float(side) * 8.8
			_add_city_box(Vector3(0.18, 4.2, 0.18), Vector3(x_pos, 2.1, z_pos), Color(0.20, 0.24, 0.27))
			_add_city_box(Vector3(1.0, 0.14, 0.35), Vector3(x_pos + side * 0.38, 4.15, z_pos), Color(0.72, 0.76, 0.72))


func _build_ambient_traffic() -> void:
	# Lightweight decorative traffic on the two cross streets.
	var traffic_specs: Array[Dictionary] = [
		{"x": -48.0, "z": -37.0, "direction": 1.0, "speed": 7.0, "color": Color(0.72, 0.20, 0.16)},
		{"x": 22.0, "z": -33.0, "direction": -1.0, "speed": 8.0, "color": Color(0.78, 0.78, 0.72)},
		{"x": -18.0, "z": 33.0, "direction": 1.0, "speed": 6.5, "color": Color(0.16, 0.38, 0.58)},
		{"x": 55.0, "z": 37.0, "direction": -1.0, "speed": 7.5, "color": Color(0.68, 0.55, 0.20)}
	]
	for spec in traffic_specs:
		var traffic_car := Node3D.new()
		traffic_car.name = "AmbientTrafficCar"
		traffic_car.position = Vector3(float(spec["x"]), 0.0, float(spec["z"]))
		traffic_car.rotation.y = -PI * 0.5 if float(spec["direction"]) > 0.0 else PI * 0.5
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(1.85, 0.72, 3.6)
		body.mesh = body_mesh
		body.position.y = 0.72
		var body_material := StandardMaterial3D.new()
		body_material.albedo_color = spec["color"]
		body_material.metallic = 0.28
		body_material.roughness = 0.34
		body.material_override = body_material
		traffic_car.add_child(body)
		var cabin := MeshInstance3D.new()
		var cabin_mesh := BoxMesh.new()
		cabin_mesh.size = Vector3(1.48, 0.62, 1.75)
		cabin.mesh = cabin_mesh
		cabin.position = Vector3(0.0, 1.36, -0.12)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.10, 0.19, 0.24)
		glass.metallic = 0.35
		glass.roughness = 0.2
		cabin.material_override = glass
		traffic_car.add_child(cabin)
		add_child(traffic_car)
		ambient_traffic.append(traffic_car)
		ambient_traffic_speeds.append(float(spec["speed"]) * float(spec["direction"]))


func _update_ambient_traffic(delta: float) -> void:
	for index in range(ambient_traffic.size()):
		var traffic_car := ambient_traffic[index]
		traffic_car.position.x += ambient_traffic_speeds[index] * delta
		if traffic_car.position.x > 76.0:
			traffic_car.position.x = -76.0
		elif traffic_car.position.x < -76.0:
			traffic_car.position.x = 76.0


func _build_park() -> void:
	# Central park on the eastern side of the starter district.
	_add_city_box(Vector3(34.0, 0.16, 36.0), Vector3(87.0, 0.08, 0.0), Color(0.12, 0.32, 0.18))
	var path_material := Color(0.68, 0.62, 0.49)
	# Two intersecting pedestrian paths and a small entrance plaza.
	_add_city_box(Vector3(2.4, 0.10, 31.0), Vector3(87.0, 0.20, 0.0), path_material)
	_add_city_box(Vector3(29.0, 0.10, 2.4), Vector3(87.0, 0.20, 0.0), path_material)
	_add_city_box(Vector3(5.0, 0.12, 3.0), Vector3(87.0, 0.22, -17.0), path_material)

	# Tree groups frame the park while keeping the centre visible.
	for tree_position in [
		Vector3(73.0, 0.0, -14.0), Vector3(101.0, 0.0, -14.0),
		Vector3(73.0, 0.0, 14.0), Vector3(101.0, 0.0, 14.0),
		Vector3(79.0, 0.0, -15.0), Vector3(95.0, 0.0, -15.0),
		Vector3(79.0, 0.0, 15.0), Vector3(95.0, 0.0, 15.0)
	]:
		_add_tree(tree_position)

	# Seating, bins, low planting and warm, low-cost park lights.
	for bench_position in [
		Vector3(78.0, 0.0, -4.0), Vector3(96.0, 0.0, -4.0),
		Vector3(78.0, 0.0, 4.0), Vector3(96.0, 0.0, 4.0)
	]:
		_add_park_bench(bench_position)
	for shrub_position in [
		Vector3(75.0, 0.0, -8.0), Vector3(99.0, 0.0, -8.0),
		Vector3(75.0, 0.0, 8.0), Vector3(99.0, 0.0, 8.0),
		Vector3(84.0, 0.0, -15.0), Vector3(90.0, 0.0, 15.0)
	]:
		_add_park_shrub(shrub_position)
	for lamp_position in [
		Vector3(75.0, 0.0, 0.0), Vector3(99.0, 0.0, 0.0),
		Vector3(87.0, 0.0, -13.0), Vector3(87.0, 0.0, 13.0)
	]:
		_add_park_lamp(lamp_position)

	_add_park_fountain(Vector3(87.0, 0.0, -7.0))
	_add_park_playground(Vector3(96.0, 0.0, 7.0))


func _add_park_lamp(lamp_position: Vector3) -> void:
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.13, 0.16, 0.17)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.045
	pole_mesh.bottom_radius = 0.075
	pole_mesh.height = 3.2
	pole.mesh = pole_mesh
	pole.position = lamp_position + Vector3(0.0, 1.6, 0.0)
	pole.material_override = pole_material
	add_child(pole)
	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.18
	lamp_mesh.height = 0.36
	lamp.mesh = lamp_mesh
	lamp.position = lamp_position + Vector3(0.0, 3.25, 0.0)
	var lamp_material := StandardMaterial3D.new()
	lamp_material.albedo_color = Color(1.0, 0.82, 0.48)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(0.9, 0.62, 0.28)
	lamp_material.emission_energy_multiplier = 0.55
	lamp.material_override = lamp_material
	add_child(lamp)


func _add_park_fountain(fountain_position: Vector3) -> void:
	var basin := MeshInstance3D.new()
	var basin_mesh := CylinderMesh.new()
	basin_mesh.top_radius = 2.25
	basin_mesh.bottom_radius = 2.4
	basin_mesh.height = 0.32
	basin.mesh = basin_mesh
	basin.position = fountain_position + Vector3(0.0, 0.22, 0.0)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.65, 0.63)
	stone.roughness = 0.82
	basin.material_override = stone
	add_child(basin)
	var water := MeshInstance3D.new()
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 1.92
	water_mesh.bottom_radius = 1.92
	water_mesh.height = 0.055
	water.mesh = water_mesh
	water.position = fountain_position + Vector3(0.0, 0.40, 0.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.10, 0.48, 0.62, 0.88)
	water_material.roughness = 0.22
	water_material.metallic = 0.12
	water.material_override = water_material
	add_child(water)
	var jet := MeshInstance3D.new()
	var jet_mesh := CylinderMesh.new()
	jet_mesh.top_radius = 0.10
	jet_mesh.bottom_radius = 0.16
	jet_mesh.height = 0.9
	jet.mesh = jet_mesh
	jet.position = fountain_position + Vector3(0.0, 0.83, 0.0)
	jet.material_override = water_material
	add_child(jet)


func _add_park_playground(playground_position: Vector3) -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.92, 0.56, 0.16)
	frame_material.metallic = 0.22
	var slide_material := StandardMaterial3D.new()
	slide_material.albedo_color = Color(0.10, 0.48, 0.72)
	# Compact climbing frame and slide; decorative geometry has no physics bodies.
	_add_city_box(Vector3(0.14, 2.2, 0.14), playground_position + Vector3(-1.4, 1.1, 0.0), frame_material.albedo_color)
	_add_city_box(Vector3(0.14, 2.2, 0.14), playground_position + Vector3(1.4, 1.1, 0.0), frame_material.albedo_color)
	_add_city_box(Vector3(3.0, 0.14, 0.14), playground_position + Vector3(0.0, 2.1, 0.0), frame_material.albedo_color)
	var slide := MeshInstance3D.new()
	var slide_mesh := BoxMesh.new()
	slide_mesh.size = Vector3(0.85, 0.12, 2.1)
	slide.mesh = slide_mesh
	slide.position = playground_position + Vector3(0.0, 1.0, -1.5)
	slide.rotation.x = -0.35
	slide.material_override = slide_material
	add_child(slide)
	_add_city_box(Vector3(3.4, 0.08, 3.0), playground_position + Vector3(0.0, 0.08, 0.0), Color(0.70, 0.48, 0.28))


func _add_park_bench(bench_position: Vector3) -> void:
	var wood := Color(0.40, 0.25, 0.14)
	var metal := Color(0.16, 0.20, 0.22)
	_add_city_box(Vector3(2.3, 0.14, 0.62), bench_position + Vector3(0.0, 0.52, 0.0), wood)
	_add_city_box(Vector3(2.3, 0.72, 0.14), bench_position + Vector3(0.0, 0.91, 0.24), wood)
	for leg_x in [-0.85, 0.85]:
		_add_city_box(Vector3(0.12, 0.5, 0.48), bench_position + Vector3(leg_x, 0.25, 0.0), metal)


func _add_park_shrub(shrub_position: Vector3) -> void:
	var shrub := MeshInstance3D.new()
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.62
	shrub_mesh.height = 1.05
	shrub.mesh = shrub_mesh
	shrub.position = shrub_position + Vector3(0.0, 0.48, 0.0)
	var shrub_material := StandardMaterial3D.new()
	shrub_material.albedo_color = Color(0.16, 0.43, 0.23)
	shrub_material.roughness = 1.0
	shrub.material_override = shrub_material
	add_child(shrub)


func _add_tree(tree_position: Vector3) -> void:
	_add_city_box(Vector3(0.55, 2.4, 0.55), tree_position + Vector3(0.0, 1.2, 0.0), Color(0.30, 0.20, 0.12))
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.7
	sphere.height = 3.4
	crown.mesh = sphere
	crown.position = tree_position + Vector3(0.0, 3.1, 0.0)
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = Color(0.12, 0.38, 0.20)
	foliage.roughness = 1.0
	crown.material_override = foliage
	add_child(crown)



func _build_ambient_pedestrians() -> void:
	var routes: Array = [
		[Vector3(7.35, 0.0, -70.0), Vector3(7.35, 0.0, -25.0), Vector3(7.35, 0.0, 25.0), Vector3(7.35, 0.0, 70.0)],
		[Vector3(-7.35, 0.0, 65.0), Vector3(-7.35, 0.0, 20.0), Vector3(-7.35, 0.0, -25.0), Vector3(-7.35, 0.0, -65.0)],
		[Vector3(82.0, 0.0, -12.0), Vector3(82.0, 0.0, 0.0), Vector3(82.0, 0.0, 12.0), Vector3(82.0, 0.0, 0.0)],
		[Vector3(92.0, 0.0, 12.0), Vector3(92.0, 0.0, 0.0), Vector3(92.0, 0.0, -12.0), Vector3(92.0, 0.0, 0.0)],
		[Vector3(74.0, 0.0, -2.0), Vector3(87.0, 0.0, -2.0), Vector3(100.0, 0.0, -2.0), Vector3(87.0, 0.0, -2.0)],
		[Vector3(100.0, 0.0, 3.0), Vector3(87.0, 0.0, 3.0), Vector3(74.0, 0.0, 3.0), Vector3(87.0, 0.0, 3.0)]
	]
	var clothing_colors: Array[Color] = [
		Color(0.12, 0.34, 0.62), Color(0.62, 0.20, 0.16),
		Color(0.78, 0.58, 0.18), Color(0.22, 0.48, 0.34),
		Color(0.42, 0.28, 0.58), Color(0.68, 0.38, 0.24)
	]
	for index in range(routes.size()):
		var npc := Node3D.new()
		npc.name = "AmbientPedestrian_%02d" % (index + 1)
		npc.position = routes[index][0]
		var torso := MeshInstance3D.new()
		var torso_mesh := CapsuleMesh.new()
		torso_mesh.radius = 0.27
		torso_mesh.height = 1.12
		torso.mesh = torso_mesh
		torso.position.y = 0.78
		var clothing := StandardMaterial3D.new()
		clothing.albedo_color = clothing_colors[index % clothing_colors.size()]
		clothing.roughness = 0.88
		torso.material_override = clothing
		npc.add_child(torso)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.19
		head_mesh.height = 0.38
		head.mesh = head_mesh
		head.position.y = 1.48
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(0.72, 0.56, 0.43)
		head.material_override = skin
		npc.add_child(head)
		var speech_label := Label3D.new()
		speech_label.name = "DialogueBubble"
		speech_label.position.y = 2.15
		speech_label.font_size = 32
		speech_label.outline_size = 5
		speech_label.modulate = Color(1.0, 0.97, 0.84)
		speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		speech_label.no_depth_test = true
		speech_label.visible = false
		npc.add_child(speech_label)
		add_child(npc)
		ambient_pedestrians.append(npc)
		ambient_pedestrian_routes.append(routes[index])
		ambient_pedestrian_targets.append(1)
		ambient_pedestrian_speeds.append(1.0 + float(index % 3) * 0.16)
		ambient_pedestrian_labels.append(speech_label)
		ambient_pedestrian_cooldowns.append(4.0 + float(index) * 1.7)
		ambient_pedestrian_bubble_timers.append(0.0)


func _update_ambient_pedestrians(delta: float) -> void:
	pedestrian_global_speech_cooldown = maxf(0.0, pedestrian_global_speech_cooldown - delta)
	var listener_position := vehicle.global_position
	var listener_is_walking := on_foot and is_instance_valid(pedestrian)
	if listener_is_walking:
		listener_position = pedestrian.global_position
	var listener_speed := pedestrian.velocity.length() if listener_is_walking else absf(forward_speed)

	for index in range(ambient_pedestrians.size()):
		var npc := ambient_pedestrians[index]
		var route: Array = ambient_pedestrian_routes[index]
		var target_index := ambient_pedestrian_targets[index]
		var target_position: Vector3 = route[target_index]
		var offset := target_position - npc.position
		if offset.length_squared() < 0.8:
			target_index = (target_index + 1) % route.size()
			ambient_pedestrian_targets[index] = target_index
			target_position = route[target_index]
			offset = target_position - npc.position
		if offset.length_squared() > 0.01:
			var direction := offset.normalized()
			npc.position = npc.position.move_toward(target_position, ambient_pedestrian_speeds[index] * delta)
			npc.rotation.y = lerp_angle(npc.rotation.y, atan2(-direction.x, -direction.z), 4.0 * delta)

		ambient_pedestrian_cooldowns[index] = maxf(0.0, ambient_pedestrian_cooldowns[index] - delta)
		ambient_pedestrian_bubble_timers[index] = maxf(0.0, ambient_pedestrian_bubble_timers[index] - delta)
		var bubble := ambient_pedestrian_labels[index]
		bubble.visible = ambient_pedestrian_bubble_timers[index] > 0.0
		if not bubble.visible:
			bubble.text = ""

		var distance_to_player := npc.global_position.distance_to(listener_position)
		var talk_distance := 11.0 if listener_is_walking else 9.0
		var can_greet := distance_to_player <= talk_distance and listener_speed < 16.0
		if can_greet and ambient_pedestrian_cooldowns[index] <= 0.0 and pedestrian_global_speech_cooldown <= 0.0:
			var line := pedestrian_dialogue_lines[pedestrian_dialogue_index % pedestrian_dialogue_lines.size()]
			pedestrian_dialogue_index += 1
			bubble.text = line
			bubble.visible = true
			ambient_pedestrian_bubble_timers[index] = 2.8
			ambient_pedestrian_cooldowns[index] = 18.0
			pedestrian_global_speech_cooldown = 3.2
			var to_player := listener_position - npc.global_position
			if to_player.length_squared() > 0.1:
				npc.rotation.y = atan2(-to_player.x, -to_player.z)


func _build_race_course() -> void:
	# A compact loop using the existing cross streets; no external assets required.
	var checkpoints: Array[Vector3] = [
		Vector3(0.0, 0.0, -35.0),
		Vector3(65.0, 0.0, -35.0),
		Vector3(65.0, 0.0, 35.0),
		Vector3(0.0, 0.0, 35.0),
		Vector3(0.0, 0.0, 12.0)
	]
	for i in range(checkpoints.size()):
		var gate := Node3D.new()
		gate.name = "RaceGate_%02d" % (i + 1)
		gate.position = checkpoints[i]
		if i == 1 or i == 2 or i == 3:
			gate.rotation.y = PI * 0.5
		add_child(gate)
		race_gate_nodes.append(gate)
		var gate_material := StandardMaterial3D.new()
		gate_material.albedo_color = Color(0.04, 0.78, 0.88)
		gate_material.emission_enabled = true
		gate_material.emission = Color(0.02, 0.42, 0.55)
		gate_material.emission_energy_multiplier = 1.1
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.35, 3.2, 0.35)
			post.mesh = post_mesh
			post.position = Vector3(side * 5.5, 1.6, 0.0)
			post.material_override = gate_material
			gate.add_child(post)
		var top_bar := MeshInstance3D.new()
		var bar_mesh := BoxMesh.new()
		bar_mesh.size = Vector3(11.35, 0.3, 0.35)
		top_bar.mesh = bar_mesh
		top_bar.position.y = 3.2
		top_bar.material_override = gate_material
		gate.add_child(top_bar)
		var trigger := Area3D.new()
		trigger.name = "CheckpointTrigger"
		var trigger_shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(12.0, 4.0, 2.5)
		trigger_shape.shape = box
		trigger.add_child(trigger_shape)
		gate.add_child(trigger)
		trigger.body_entered.connect(_on_race_checkpoint_entered.bind(i))
		race_checkpoint_areas.append(trigger)


func _on_race_checkpoint_entered(body: Node3D, checkpoint_index: int) -> void:
	if body != vehicle or not race_active or checkpoint_index != race_next_checkpoint:
		return
	race_next_checkpoint += 1
	if race_next_checkpoint >= race_checkpoint_areas.size():
		race_active = false
		race_status_label.text = "مسابقه تمام شد!"
		race_status_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.55))
		race_time_label.text = "زمان نهایی: %.2f ثانیه" % race_elapsed
		return
	race_status_label.text = "نقطه کنترل %d از %d" % [race_next_checkpoint + 1, race_checkpoint_areas.size()]


func _start_race() -> void:
	if on_foot:
		mode_label.text = "برای شروع مسابقه ابتدا سوار وسیله شوید"
		return
	race_active = true
	race_elapsed = 0.0
	race_next_checkpoint = 0
	race_status_label.text = "نقطه کنترل ۱ از %d" % race_checkpoint_areas.size()
	race_status_label.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	race_time_label.text = "زمان: ۰٫۰۰ ثانیه"


func _build_vehicle() -> void:
	vehicle = CharacterBody3D.new()
	vehicle.name = "PlayerVehicle"
	vehicle.position = Vector3(0.0, 0.9, 12.0)
	add_child(vehicle)
	vehicle_visual = Node3D.new()
	vehicle_visual.name = "CarVisual"
	vehicle.add_child(vehicle_visual)

	var body_mesh := MeshInstance3D.new()
	var body_shape := BoxMesh.new()
	body_shape.size = Vector3(2.0, 0.65, 4.0)
	body_mesh.mesh = body_shape
	body_mesh.position.y = 0.25
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.02, 0.72, 0.78)
	body_material.metallic = 0.35
	body_material.roughness = 0.32
	body_mesh.material_override = body_material
	vehicle_visual.add_child(body_mesh)

	var cabin := MeshInstance3D.new()
	var cabin_shape := BoxMesh.new()
	cabin_shape.size = Vector3(1.55, 0.65, 1.8)
	cabin.mesh = cabin_shape
	cabin.position = Vector3(0.0, 0.82, -0.25)
	var cabin_material := StandardMaterial3D.new()
	cabin_material.albedo_color = Color(0.08, 0.15, 0.20)
	cabin_material.metallic = 0.2
	cabin.material_override = cabin_material
	vehicle_visual.add_child(cabin)

	# Four low-poly wheels with visible hubs; front pair can steer independently.
	_add_vehicle_wheel(-1.0, -1.28, true)
	_add_vehicle_wheel(1.0, -1.28, true)
	_add_vehicle_wheel(-1.0, 1.28, false)
	_add_vehicle_wheel(1.0, 1.28, false)
	_add_vehicle_lights()
	_build_motorcycle_visual()
	_build_vehicle_audio()

	var collision := CollisionShape3D.new()
	var collision_shape := BoxShape3D.new()
	collision_shape.size = Vector3(2.0, 1.3, 4.0)
	collision.shape = collision_shape
	vehicle.add_child(collision)

	camera_third = Camera3D.new()
	camera_third.name = "ThirdPersonCamera"
	camera_third.position = Vector3(0.0, 5.2, 9.0)
	camera_third.rotation_degrees = Vector3(-19.0, 0.0, 0.0)
	camera_third.current = true
	vehicle.add_child(camera_third)

	camera_first = Camera3D.new()
	camera_first.name = "FirstPersonCamera"
	camera_first.position = Vector3(0.0, 1.15, -0.55)
	camera_first.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	camera_first.current = false
	vehicle.add_child(camera_first)

	# Lightweight fixed aerial camera for quickly inspecting the starter district.
	overview_camera = Camera3D.new()
	overview_camera.name = "CityOverviewCamera"
	overview_camera.position = Vector3(0.0, 112.0, 18.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 68.0
	overview_camera.current = false
	add_child(overview_camera)



func _build_vehicle_audio() -> void:
	car_engine_player = AudioStreamPlayer3D.new()
	car_engine_player.name = "CarEngineAudio"
	car_engine_player.stream = _make_engine_loop(110.0, 0.48)
	car_engine_player.volume_db = -18.0
	car_engine_player.max_distance = 48.0
	car_engine_player.unit_size = 8.0
	car_engine_player.autoplay = false
	vehicle.add_child(car_engine_player)
	car_engine_player.play()

	motorcycle_engine_player = AudioStreamPlayer3D.new()
	motorcycle_engine_player.name = "MotorcycleEngineAudio"
	motorcycle_engine_player.stream = _make_engine_loop(147.0, 0.40)
	motorcycle_engine_player.volume_db = -80.0
	motorcycle_engine_player.max_distance = 42.0
	motorcycle_engine_player.unit_size = 7.0
	motorcycle_engine_player.autoplay = false
	vehicle.add_child(motorcycle_engine_player)
	motorcycle_engine_player.play()


func _make_engine_loop(base_frequency: float, amplitude: float) -> AudioStreamWAV:
	# One second of mono 11.025 kHz PCM is generated once and reused as a seamless loop.
	const SAMPLE_RATE := 11025
	var sample_count := SAMPLE_RATE
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for sample_index in range(sample_count):
		var phase := TAU * base_frequency * float(sample_index) / float(SAMPLE_RATE)
		var sample_value := sin(phase) * 0.58 + sin(phase * 2.0) * 0.27 + sin(phase * 3.0) * 0.15
		var pcm_value := int(clampf(sample_value * amplitude, -1.0, 1.0) * 26000.0)
		pcm.encode_s16(sample_index * 2, pcm_value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	stream.data = pcm
	return stream


func _update_vehicle_audio() -> void:
	if not is_instance_valid(car_engine_player) or not is_instance_valid(motorcycle_engine_player):
		return
	var speed_ratio := clampf(absf(forward_speed) / (27.0 if motorcycle_mode else CAR_MAX_SPEED), 0.0, 1.0)
	var engine_is_active := not on_foot and vehicle.visible
	if motorcycle_mode:
		car_engine_player.volume_db = -80.0
		motorcycle_engine_player.volume_db = -23.0 if engine_is_active else -80.0
		motorcycle_engine_player.pitch_scale = 0.92 + speed_ratio * 1.42
	else:
		motorcycle_engine_player.volume_db = -80.0
		car_engine_player.volume_db = -21.0 if engine_is_active else -80.0
		car_engine_player.pitch_scale = 0.82 + speed_ratio * 1.18


func _build_pedestrian() -> void:
	pedestrian = CharacterBody3D.new()
	pedestrian.name = "PlayerCharacter"
	pedestrian.position = Vector3(3.2, 0.95, 12.0)
	pedestrian.visible = false
	add_child(pedestrian)

	pedestrian_visual = Node3D.new()
	pedestrian_visual.name = "CharacterVisual"
	pedestrian.add_child(pedestrian_visual)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.32
	torso_mesh.height = 1.05
	torso.mesh = torso_mesh
	torso.position.y = 0.82
	var clothing := StandardMaterial3D.new()
	clothing.albedo_color = Color(0.04, 0.48, 0.55)
	clothing.roughness = 0.82
	torso.material_override = clothing
	pedestrian_visual.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position.y = 1.52
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.57, 0.43)
	head.material_override = skin
	pedestrian_visual.add_child(head)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	collision.shape = capsule
	pedestrian.add_child(collision)

	pedestrian_camera = Camera3D.new()
	pedestrian_camera.name = "WalkingCamera"
	pedestrian_camera.position = Vector3(0.0, 3.4, 5.8)
	pedestrian_camera.rotation_degrees = Vector3(-20.0, 0.0, 0.0)
	pedestrian_camera.current = false
	pedestrian.add_child(pedestrian_camera)


func _toggle_on_foot() -> void:
	if race_active and not on_foot:
		mode_label.text = "تا پایان مسابقه نمی‌توانید پیاده شوید"
		return
	if not is_instance_valid(pedestrian):
		return
	if on_foot:
		var distance_to_vehicle := pedestrian.global_position.distance_to(vehicle.global_position)
		if distance_to_vehicle > 5.0:
			mode_label.text = "برای سوارشدن به خودرو نزدیک شوید"
			return
		_enter_vehicle()
	else:
		if absf(forward_speed) > 1.0:
			mode_label.text = "ابتدا خودرو را متوقف کنید"
			return
		var side := vehicle.global_transform.basis.x.normalized()
		pedestrian.global_position = vehicle.global_position + side * 2.8
		pedestrian.global_position.y = 0.95
		pedestrian.rotation.y = vehicle.rotation.y
		vehicle.visible = false
		pedestrian.visible = true
		pedestrian_camera.current = true
		on_foot = true
		mode_label.text = "حالت پیاده‌روی | کلید F برای بازگشت"


func _enter_vehicle() -> void:
	pedestrian.visible = false
	pedestrian.velocity = Vector3.ZERO
	vehicle.rotation.y = pedestrian.rotation.y
	vehicle.visible = true
	vehicle.global_position = pedestrian.global_position - vehicle.global_transform.basis.x.normalized() * 2.8
	vehicle.global_position.y = 0.9
	pedestrian_camera.current = false
	camera_third.current = true
	first_person = false
	overview_mode = false
	on_foot = false
	forward_speed = 0.0
	mode_label.text = "وسیله: موتور" if motorcycle_mode else "وسیله: ماشین"


func _add_vehicle_wheel(side: float, z_pos: float, is_front: bool) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 1.02, 0.02, z_pos)
	vehicle_visual.add_child(pivot)
	if is_front:
		front_wheel_pivots.append(pivot)

	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.43
	tire_mesh.bottom_radius = 0.43
	tire_mesh.height = 0.28
	tire_mesh.radial_segments = 12
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90.0
	var tire_material := StandardMaterial3D.new()
	tire_material.albedo_color = Color(0.025, 0.03, 0.035)
	tire_material.roughness = 0.96
	tire.material_override = tire_material
	pivot.add_child(tire)
	wheel_roll_nodes.append(tire)

	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.20
	hub_mesh.bottom_radius = 0.20
	hub_mesh.height = 0.295
	hub_mesh.radial_segments = 12
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90.0
	var hub_material := StandardMaterial3D.new()
	hub_material.albedo_color = Color(0.12, 0.78, 0.82)
	hub_material.metallic = 0.65
	hub_material.roughness = 0.28
	hub.material_override = hub_material
	pivot.add_child(hub)


func _add_vehicle_lights() -> void:
	var headlight_material := StandardMaterial3D.new()
	headlight_material.albedo_color = Color(0.82, 0.94, 1.0)
	headlight_material.emission_enabled = true
	headlight_material.emission = Color(0.55, 0.82, 1.0)
	headlight_material.emission_energy_multiplier = 1.4
	for side in [-1.0, 1.0]:
		var headlight := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.42, 0.16, 0.08)
		headlight.mesh = lamp_mesh
		headlight.position = Vector3(side * 0.62, 0.34, -2.02)
		headlight.material_override = headlight_material
		vehicle_visual.add_child(headlight)

	var taillight_material := StandardMaterial3D.new()
	taillight_material.albedo_color = Color(0.9, 0.08, 0.045)
	taillight_material.emission_enabled = true
	taillight_material.emission = Color(0.8, 0.025, 0.01)
	taillight_material.emission_energy_multiplier = 0.8
	for side in [-1.0, 1.0]:
		var taillight := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.38, 0.15, 0.08)
		taillight.mesh = lamp_mesh
		taillight.position = Vector3(side * 0.65, 0.34, 2.02)
		taillight.material_override = taillight_material
		vehicle_visual.add_child(taillight)


func _build_motorcycle_visual() -> void:
	motorcycle_visual = Node3D.new()
	motorcycle_visual.name = "MotorcycleVisual"
	motorcycle_visual.visible = false
	vehicle.add_child(motorcycle_visual)

	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.035, 0.12, 0.15)
	frame_material.metallic = 0.72
	frame_material.roughness = 0.3
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.02, 0.72, 0.78)
	body_material.metallic = 0.42
	body_material.roughness = 0.28

	_add_bike_wheel(-1.05, frame_material)
	_add_bike_wheel(1.05, frame_material)
	_add_bike_part(Vector3(0.18, 0.18, 1.45), Vector3(0.0, 0.68, 0.0), frame_material)
	_add_bike_part(Vector3(0.72, 0.34, 0.62), Vector3(0.0, 1.05, -0.28), body_material)
	_add_bike_part(Vector3(0.62, 0.16, 0.75), Vector3(0.0, 1.15, 0.62), frame_material)
	_add_bike_part(Vector3(0.12, 0.78, 0.12), Vector3(-0.30, 0.88, -0.92), frame_material)
	_add_bike_part(Vector3(0.12, 0.78, 0.12), Vector3(0.30, 0.88, -0.92), frame_material)
	_add_bike_part(Vector3(1.0, 0.09, 0.09), Vector3(0.0, 1.43, -0.82), frame_material)
	_add_bike_part(Vector3(0.48, 0.14, 0.22), Vector3(0.0, 1.18, -1.03), body_material)


func _add_bike_wheel(z_pos: float, material: StandardMaterial3D) -> void:
	var wheel := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.48
	mesh.bottom_radius = 0.48
	mesh.height = 0.18
	mesh.radial_segments = 16
	wheel.mesh = mesh
	wheel.rotation_degrees.z = 90.0
	wheel.position = Vector3(0.0, 0.48, z_pos)
	var tire_material := StandardMaterial3D.new()
	tire_material.albedo_color = Color(0.018, 0.022, 0.025)
	tire_material.roughness = 0.98
	wheel.material_override = tire_material
	motorcycle_visual.add_child(wheel)
	motorcycle_wheel_nodes.append(wheel)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.15
	hub_mesh.bottom_radius = 0.15
	hub_mesh.height = 0.20
	hub_mesh.radial_segments = 12
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90.0
	hub.position = wheel.position
	hub.material_override = material
	motorcycle_visual.add_child(hub)


func _add_bike_part(part_size: Vector3, part_position: Vector3, material: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = part_size
	part.mesh = mesh
	part.position = part_position
	part.material_override = material
	motorcycle_visual.add_child(part)


func _toggle_vehicle_mode() -> void:
	if on_foot:
		return
	motorcycle_mode = not motorcycle_mode
	vehicle_visual.visible = not motorcycle_mode
	motorcycle_visual.visible = motorcycle_mode
	forward_speed = 0.0
	mode_label.text = "وسیله: موتور" if motorcycle_mode else "وسیله: ماشین"


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(310.0, 150.0)
	panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	canvas.add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)

	var title := Label.new()
	title.text = "MIKA CITY  |  نسخه آزمایشی"
	title.add_theme_font_size_override("font_size", 18)
	layout.add_child(title)

	speed_label = Label.new()
	speed_label.text = "سرعت: ۰ کیلومتر/ساعت"
	layout.add_child(speed_label)

	mode_label = Label.new()
	mode_label.text = "دوربین: سوم‌شخص"
	layout.add_child(mode_label)

	race_status_label = Label.new()
	race_status_label.text = "مسابقه: آماده شروع"
	layout.add_child(race_status_label)
	race_time_label = Label.new()
	race_time_label.text = "زمان: --"
	layout.add_child(race_time_label)
	var race_button := Button.new()
	race_button.text = "شروع مسابقه"
	race_button.focus_mode = Control.FOCUS_NONE
	race_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	race_button.pressed.connect(_start_race)
	layout.add_child(race_button)

	var help := Label.new()
	help.layout_direction = Control.LAYOUT_DIRECTION_RTL
	help.text = "حرکت: W A S D  |  دوربین: C  |  خودرو/موتور: V  |  پیاده‌روی: F  |  نمای شهر: F2"
	help.position = Vector2(18.0, 680.0)
	canvas.add_child(help)



func _build_touch_controls() -> void:
	# On-screen controls are only shown on Android/touch devices.
	if not OS.has_feature("android") and not DisplayServer.is_touchscreen_available():
		return

	var canvas := get_node_or_null("TouchControls") as CanvasLayer
	if canvas == null:
		canvas = CanvasLayer.new()
		canvas.name = "TouchControls"
		add_child(canvas)

	_add_hold_button(canvas, "◀", "steer_left", false, 24.0, 24.0)
	_add_hold_button(canvas, "▶", "steer_right", false, 112.0, 24.0)
	_add_hold_button(canvas, "گاز", "accelerate", true, 24.0, 24.0)
	_add_hold_button(canvas, "ترمز", "handbrake", true, 112.0, 24.0)
	_add_hold_button(canvas, "عقب", "reverse", true, 24.0, 112.0)

	var camera_button := Button.new()
	camera_button.text = "دوربین"
	camera_button.focus_mode = Control.FOCUS_NONE
	camera_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	camera_button.custom_minimum_size = Vector2(76.0, 44.0)
	camera_button.anchor_left = 1.0
	camera_button.anchor_right = 1.0
	camera_button.anchor_top = 0.0
	camera_button.anchor_bottom = 0.0
	camera_button.offset_left = -100.0
	camera_button.offset_right = -24.0
	camera_button.offset_top = 24.0
	camera_button.offset_bottom = 68.0
	camera_button.pressed.connect(_toggle_camera)
	canvas.add_child(camera_button)

	var vehicle_button := Button.new()
	vehicle_button.text = "وسیله"
	vehicle_button.focus_mode = Control.FOCUS_NONE
	vehicle_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	vehicle_button.custom_minimum_size = Vector2(76.0, 44.0)
	vehicle_button.anchor_left = 1.0
	vehicle_button.anchor_right = 1.0
	vehicle_button.anchor_top = 0.0
	vehicle_button.anchor_bottom = 0.0
	vehicle_button.offset_left = -190.0
	vehicle_button.offset_right = -114.0
	vehicle_button.offset_top = 24.0
	vehicle_button.offset_bottom = 68.0
	vehicle_button.pressed.connect(_toggle_vehicle_mode)
	canvas.add_child(vehicle_button)

	var walk_button := Button.new()
	walk_button.text = "پیاده"
	walk_button.focus_mode = Control.FOCUS_NONE
	walk_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	walk_button.custom_minimum_size = Vector2(76.0, 44.0)
	walk_button.anchor_left = 1.0
	walk_button.anchor_right = 1.0
	walk_button.anchor_top = 0.0
	walk_button.anchor_bottom = 0.0
	walk_button.offset_left = -370.0
	walk_button.offset_right = -294.0
	walk_button.offset_top = 24.0
	walk_button.offset_bottom = 68.0
	walk_button.pressed.connect(_toggle_on_foot)
	canvas.add_child(walk_button)

	var map_button := Button.new()
	map_button.text = "نقشه"
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	map_button.custom_minimum_size = Vector2(76.0, 44.0)
	map_button.anchor_left = 1.0
	map_button.anchor_right = 1.0
	map_button.anchor_top = 0.0
	map_button.anchor_bottom = 0.0
	map_button.offset_left = -280.0
	map_button.offset_right = -204.0
	map_button.offset_top = 24.0
	map_button.offset_bottom = 68.0
	map_button.pressed.connect(_toggle_overview_camera)
	canvas.add_child(map_button)


func _add_hold_button(canvas: CanvasLayer, caption: String, action: String, from_right: bool, x_margin: float, y_margin: float) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	button.custom_minimum_size = Vector2(78.0, 78.0)
	button.add_theme_font_size_override("font_size", 18)
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	if from_right:
		button.anchor_left = 1.0
		button.anchor_right = 1.0
		button.offset_left = -x_margin - 78.0
		button.offset_right = -x_margin
	else:
		button.anchor_left = 0.0
		button.anchor_right = 0.0
		button.offset_left = x_margin
		button.offset_right = x_margin + 78.0
	button.offset_top = -y_margin - 78.0
	button.offset_bottom = -y_margin
	button.button_down.connect(_set_drive_action.bind(action, true))
	button.button_up.connect(_set_drive_action.bind(action, false))
	button.tree_exiting.connect(_set_drive_action.bind(action, false))
	canvas.add_child(button)


func _set_drive_action(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _toggle_camera() -> void:
	if on_foot:
		mode_label.text = "دوربین پیاده‌روی فعال است"
		return
	if overview_mode:
		_set_camera_mode("third")
		return
	_set_camera_mode("third" if first_person else "first")


func _toggle_overview_camera() -> void:
	if on_foot:
		mode_label.text = "نمای هوایی در حالت پیاده‌روی در دسترس نیست"
		return
	if overview_mode:
		_set_camera_mode("third")
	else:
		_set_camera_mode("overview")


func _set_camera_mode(mode: String) -> void:
	overview_mode = mode == "overview"
	first_person = mode == "first"
	camera_first.current = first_person
	camera_third.current = mode == "third"
	overview_camera.current = overview_mode
	if mode == "overview":
		mode_label.text = "دوربین: نمای شهر"
	elif first_person:
		mode_label.text = "دوربین: اول‌شخص"
	else:
		mode_label.text = "دوربین: سوم‌شخص"


func _process(delta: float) -> void:
	_update_ambient_traffic(delta)
	_update_vehicle_audio()
	pedestrian_update_accumulator += delta
	if pedestrian_update_accumulator >= 0.12:
		var pedestrian_delta := pedestrian_update_accumulator
		pedestrian_update_accumulator = 0.0
		_update_ambient_pedestrians(pedestrian_delta)
	if race_active:
		race_elapsed += delta
		race_time_label.text = "زمان: %.2f ثانیه" % race_elapsed


func _physics_process(delta: float) -> void:
	if on_foot:
		var walk_input := Vector2(
			Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left"),
			Input.get_action_strength("accelerate") - Input.get_action_strength("reverse")
		)
		var walk_direction := (pedestrian.global_transform.basis.x * walk_input.x - pedestrian.global_transform.basis.z * walk_input.y).normalized()
		if walk_direction.length_squared() > 0.01:
			var target_angle := atan2(-walk_direction.x, -walk_direction.z)
			pedestrian.rotation.y = lerp_angle(pedestrian.rotation.y, target_angle, 8.0 * delta)
			pedestrian.velocity.x = walk_direction.x * 5.2
			pedestrian.velocity.z = walk_direction.z * 5.2
		else:
			pedestrian.velocity.x = move_toward(pedestrian.velocity.x, 0.0, 18.0 * delta)
			pedestrian.velocity.z = move_toward(pedestrian.velocity.z, 0.0, 18.0 * delta)
		pedestrian.velocity.y -= 24.0 * delta
		pedestrian.move_and_slide()
		speed_label.text = "سرعت پیاده‌روی: %d" % int(Vector2(pedestrian.velocity.x, pedestrian.velocity.z).length() * 3.6)
		return
	var max_speed := 27.0 if motorcycle_mode else CAR_MAX_SPEED
	var acceleration := 18.0 if motorcycle_mode else CAR_ACCELERATION
	var reverse_speed := 8.0 if motorcycle_mode else CAR_REVERSE
	var steering_rate := 2.0 if motorcycle_mode else CAR_STEER_RATE
	var throttle := Input.get_action_strength("accelerate")
	var reverse_input := Input.get_action_strength("reverse")
	var steering := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var braking := Input.is_action_pressed("handbrake")

	if throttle > 0.0:
		forward_speed = move_toward(forward_speed, max_speed, acceleration * throttle * delta)
	elif reverse_input > 0.0:
		forward_speed = move_toward(forward_speed, -reverse_speed, acceleration * reverse_input * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, DRAG * delta)

	if braking:
		forward_speed = move_toward(forward_speed, 0.0, acceleration * 2.2 * delta)

	if absf(forward_speed) > 0.5:
		vehicle.rotate_y(-steering * steering_rate * delta * signf(forward_speed))

	for wheel_pivot in front_wheel_pivots:
		wheel_pivot.rotation.y = -steering * 0.38
	for wheel in wheel_roll_nodes:
		wheel.rotate_x((forward_speed / 0.43) * delta)
	for wheel in motorcycle_wheel_nodes:
		wheel.rotate_x((forward_speed / 0.48) * delta)
	if motorcycle_mode:
		motorcycle_visual.rotation.z = -steering * clampf(absf(forward_speed) / 14.0, 0.0, 1.0) * 0.16
	else:
		motorcycle_visual.rotation.z = 0.0

	var forward := -vehicle.global_transform.basis.z
	vehicle.velocity.x = forward.x * forward_speed
	vehicle.velocity.z = forward.z * forward_speed
	vehicle.velocity.y -= 24.0 * delta
	vehicle.move_and_slide()

	speed_label.text = "سرعت: %d کیلومتر/ساعت" % int(absf(forward_speed) * 3.6)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		_toggle_camera()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F:
				_toggle_on_foot()
			KEY_V:
				_toggle_vehicle_mode()
			KEY_F1:
				_set_camera_mode("third")
			KEY_F2:
				_set_camera_mode("overview")
			KEY_F3:
				_set_camera_mode("first")
			KEY_R:
				_start_race()
