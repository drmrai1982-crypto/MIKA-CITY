extends Node3D

const VehicleAssetLoader = preload("res://scripts/vehicle_asset_loader.gd")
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
var tire_smoke_emitters: Array[GPUParticles3D] = []
var traffic_update_accumulator := 0.0
var business_scan_accumulator := 0.0
var nearby_business_index := -1
var business_interact_button: Button
var business_panel: PanelContainer
var business_panel_title: Label
var business_panel_description: Label
var business_locations: Array[Dictionary] = [
	{"name": "MIKA PIZZA", "position": Vector3(-22.0, 0.0, -72.0), "description": "به پیتزا میکا خوش آمدید! اینجا محل استراحت و سفارش غذا در شهر است."},
	{"name": "MIKA STORE", "position": Vector3(22.0, 0.0, -72.0), "description": "فروشگاه میکا؛ در نسخه‌های بعدی خرید تجهیزات و لوازم شهری به اینجا اضافه می‌شود."},
	{"name": "MIKA CAFE", "position": Vector3(64.0, 0.0, -72.0), "description": "کافه میکا؛ مکانی برای توقف کوتاه و دیدار دوستان."},
	{"name": "MIKA MOTORS", "position": Vector3(-64.0, 0.0, 72.0), "description": "نمایشگاه میکا موتورز؛ در آینده انتخاب و خرید خودرو از این مکان فعال می‌شود."}
]


func _ready() -> void:
	_build_world()
	_build_ambient_traffic()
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
	plane.size = Vector2(520.0, 520.0)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.16, 0.22, 0.20)
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)

	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(520.0, 0.2, 520.0)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.1
	ground.add_child(ground_collision)
	add_child(ground)

	_build_road()
	_build_test_buildings()
	_build_distant_city_silhouette()
	_build_coastal_port()
	_build_airport_district()
	_build_district_connectors()
	_build_mika_branding()


func _build_mika_branding() -> void:
	# Consistent MIKA identity across key city destinations; lightweight static signage.
	_add_district_sign(Vector3(-205.0, 0.0, -119.0), "MIKA CITY AIRPORT", Color(0.08, 0.24, 0.20))
	_add_district_sign(Vector3(205.0, 0.0, 0.0), "MIKA CITY PORT", Color(0.06, 0.20, 0.30))
	_add_district_sign(Vector3(-22.0, 0.0, -76.0), "MIKA PIZZA", Color(0.55, 0.18, 0.08))
	_add_district_sign(Vector3(22.0, 0.0, -76.0), "MIKA STORE", Color(0.12, 0.27, 0.42))
	_add_district_sign(Vector3(64.0, 0.0, -76.0), "MIKA CAFE", Color(0.30, 0.20, 0.12))
	_add_district_sign(Vector3(-64.0, 0.0, 76.0), "MIKA MOTORS", Color(0.12, 0.25, 0.28))
	_add_district_sign(Vector3(0.0, 0.0, 112.0), "MIKA CENTRAL PARK", Color(0.10, 0.30, 0.20))


func _build_district_connectors() -> void:
	# Two short access roads connect the city grid to the airport and harbor.
	var asphalt := Color(0.075, 0.085, 0.10)
	var lane_paint := Color(0.92, 0.88, 0.66)
	var curb := Color(0.43, 0.46, 0.44)

	# Western airport access: joins the outer city street to the terminal apron.
	_add_city_box(Vector3(104.0, 0.09, 10.0), Vector3(-158.0, 0.045, -119.0), asphalt)
	_add_city_box(Vector3(104.0, 0.18, 1.4), Vector3(-158.0, 0.10, -125.0), curb)
	_add_city_box(Vector3(104.0, 0.18, 1.4), Vector3(-158.0, 0.10, -113.0), curb)
	for x_pos in range(-202, -108, 14):
		_add_city_box(Vector3(6.0, 0.025, 0.16), Vector3(float(x_pos), 0.105, -119.0), lane_paint)

	# Eastern harbor access: a short arterial from the city edge to the port apron.
	_add_city_box(Vector3(58.0, 0.09, 10.0), Vector3(139.0, 0.045, 0.0), asphalt)
	_add_city_box(Vector3(58.0, 0.18, 1.4), Vector3(139.0, 0.10, -6.0), curb)
	_add_city_box(Vector3(58.0, 0.18, 1.4), Vector3(139.0, 0.10, 6.0), curb)
	for x_pos in range(114, 164, 12):
		_add_city_box(Vector3(5.5, 0.025, 0.16), Vector3(float(x_pos), 0.105, 0.0), lane_paint)

	# Simple, low-cost wayfinding boards at the two branch points.
	_add_district_sign(Vector3(-112.0, 0.0, -119.0), "فرودگاه میکا", Color(0.08, 0.30, 0.22))
	_add_district_sign(Vector3(111.0, 0.0, 0.0), "بندر تجاری", Color(0.06, 0.24, 0.34))


func _add_district_sign(sign_position: Vector3, caption: String, sign_color: Color) -> void:
	var sign_root := Node3D.new()
	sign_root.position = sign_position
	add_child(sign_root)
	var post := _add_city_box(Vector3(0.22, 3.0, 0.22), Vector3(0.0, 1.5, 0.0), Color(0.16, 0.18, 0.18))
	post.reparent(sign_root)
	var board := _add_city_box(Vector3(5.8, 1.25, 0.18), Vector3(0.0, 3.1, 0.0), sign_color)
	board.reparent(sign_root)
	var label := Label3D.new()
	label.text = caption
	label.position = Vector3(0.0, 3.1, 0.13)
	label.font_size = 32
	label.modulate = Color(0.95, 0.96, 0.88)
	label.outline_size = 4
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_root.add_child(label)


func _build_distant_city_silhouette() -> void:
	# Low-detail perimeter blocks extend the skyline without expensive facade geometry.
	var wall_colors: Array[Color] = [
		Color(0.34, 0.38, 0.39),
		Color(0.43, 0.41, 0.37),
		Color(0.31, 0.36, 0.40),
		Color(0.48, 0.46, 0.41)
	]
	var perimeter: Array[Vector3] = []
	for z_pos in [-190.0, -120.0, -50.0, 50.0, 120.0, 190.0]:
		perimeter.append(Vector3(-188.0, 0.0, z_pos))
		perimeter.append(Vector3(188.0, 0.0, z_pos))
	for x_pos in [-125.0, -55.0, 15.0, 85.0, 155.0]:
		perimeter.append(Vector3(x_pos, 0.0, -218.0))
		perimeter.append(Vector3(x_pos, 0.0, 218.0))
	for i in range(perimeter.size()):
		var center := perimeter[i]
		var width := 22.0 + float(i % 3) * 5.0
		var depth := 18.0 + float(i % 2) * 5.0
		var height := 13.0 + float(i % 5) * 4.0
		_add_city_box(
			Vector3(width + 1.2, 0.18, depth + 1.2),
			Vector3(center.x, 0.09, center.z),
			Color(0.29, 0.32, 0.30)
		)
		_add_city_box(
			Vector3(width, height, depth),
			Vector3(center.x, height * 0.5, center.z),
			wall_colors[i % wall_colors.size()]
		)
		_add_city_box(
			Vector3(width + 0.3, 0.24, depth + 0.3),
			Vector3(center.x, height + 0.12, center.z),
			wall_colors[i % wall_colors.size()].lightened(0.12)
		)


func _build_road() -> void:
	# Main north-south avenue and two east-west connecting streets.
	_add_city_box(Vector3(12.0, 0.08, 260.0), Vector3(0.0, 0.04, -18.0), Color(0.075, 0.085, 0.10))
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
		_add_city_box(Vector3(220.0, 0.08, 12.0), Vector3(0.0, 0.04, road_z), Color(0.075, 0.085, 0.10))

	# Sidewalks are split at every junction so they never cover the road surface.
	var sidewalk_color := Color(0.43, 0.46, 0.44)
	var avenue_start := -148.0
	var avenue_end := 112.0
	var cursor_z := avenue_start
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
		var segment_end: float = float(road_z) - 6.0
		if segment_end > cursor_z:
			var segment_length: float = segment_end - cursor_z
			for side in [-1.0, 1.0]:
				_add_city_box(Vector3(2.2, 0.22, segment_length), Vector3(side * 7.2, 0.11, (cursor_z + segment_end) * 0.5), sidewalk_color)
		cursor_z = road_z + 6.0
	if avenue_end > cursor_z:
		for side in [-1.0, 1.0]:
			_add_city_box(Vector3(2.2, 0.22, avenue_end - cursor_z), Vector3(side * 7.2, 0.11, (cursor_z + avenue_end) * 0.5), sidewalk_color)

	# Cross-street sidewalks stop at both edges of the central avenue.
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
		for side in [-1.0, 1.0]:
			_add_city_box(Vector3(104.0, 0.22, 2.2), Vector3(-58.0, 0.11, road_z + side * 7.2), sidewalk_color)
			_add_city_box(Vector3(104.0, 0.22, 2.2), Vector3(58.0, 0.11, road_z + side * 7.2), sidewalk_color)

	# Dashed lane markings, kept simple to reduce rendering cost.
	for z_pos in range(-145, 120, 12):
		_add_city_box(Vector3(0.18, 0.025, 5.0), Vector3(0.0, 0.095, float(z_pos)), Color(0.92, 0.88, 0.66))
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
		for x_pos in range(-100, 110, 12):
			_add_city_box(Vector3(5.0, 0.025, 0.18), Vector3(float(x_pos), 0.095, road_z), Color(0.92, 0.88, 0.66))

	# Short crosswalk bars at the two main intersections.
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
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
	for road_z in [-95.0, -35.0, 35.0, 95.0]:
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
	# Four building rows on each side of the avenue create a larger, readable district.
	var colors: Array[Color] = [
		Color(0.22, 0.32, 0.40),
		Color(0.34, 0.38, 0.43),
		Color(0.27, 0.35, 0.34),
		Color(0.39, 0.34, 0.29),
		Color(0.30, 0.31, 0.39),
		Color(0.48, 0.43, 0.36)
	]
	var positions: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		for x_offset in [22.0, 43.0, 64.0, 85.0]:
			for z_pos in [-65.0, 0.0, 65.0]:
				positions.append(Vector3(side * x_offset, 0.0, z_pos))

	for i in range(positions.size()):
		var width := 10.0 + float(i % 4) * 1.8
		var depth := 11.0 + float(i % 3) * 1.6
		var height := 11.0 + float(i % 5) * 4.2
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
	# Keep lamp posts on the central-avenue sidewalks and clear of junction mouths.
	for z_pos in [-125.0, -65.0, -18.0, 18.0, 65.0, 108.0]:
		for side in [-1.0, 1.0]:
			var x_pos: float = float(side) * 7.35
			_add_city_box(Vector3(0.18, 4.2, 0.18), Vector3(x_pos, 2.1, z_pos), Color(0.20, 0.24, 0.27))
			_add_city_box(Vector3(1.0, 0.14, 0.35), Vector3(x_pos - side * 0.38, 4.15, z_pos), Color(0.72, 0.76, 0.72))


func _build_ambient_traffic() -> void:
	# A compact mix of international sports cars and familiar Iranian road cars.
	var traffic_specs: Array[Dictionary] = [
		{"x": -58.0, "z": -37.0, "direction": 1.0, "speed": 7.0, "color": Color(0.82, 0.12, 0.08), "model": "lamborghini"},
		{"x": 28.0, "z": -33.0, "direction": -1.0, "speed": 8.0, "color": Color(0.78, 0.08, 0.06), "model": "ferrari"},
		{"x": -20.0, "z": 33.0, "direction": 1.0, "speed": 6.5, "color": Color(0.15, 0.34, 0.62), "model": "peugeot_pars"},
		{"x": 62.0, "z": 37.0, "direction": -1.0, "speed": 7.5, "color": Color(0.72, 0.72, 0.68), "model": "peugeot_206"},
		{"x": -78.0, "z": -95.0, "direction": 1.0, "speed": 6.0, "color": Color(0.18, 0.20, 0.22), "model": "pride"},
		{"x": 82.0, "z": 95.0, "direction": -1.0, "speed": 6.8, "color": Color(0.05, 0.20, 0.48), "model": "nissan_pickup"},
	]
	for spec in traffic_specs:
		var traffic_car := Node3D.new()
		traffic_car.name = "Traffic_" + String(spec["model"])
		traffic_car.position = Vector3(float(spec["x"]), 0.0, float(spec["z"]))
		traffic_car.rotation.y = -PI * 0.5 if float(spec["direction"]) > 0.0 else PI * 0.5
		if not VehicleAssetLoader.attach_traffic_model(traffic_car, String(spec["model"])):
			_build_traffic_car_model(traffic_car, spec["color"], String(spec["model"]))
		add_child(traffic_car)
		ambient_traffic.append(traffic_car)
		ambient_traffic_speeds.append(float(spec["speed"]) * float(spec["direction"]))


func _build_traffic_car_model(parent: Node3D, paint_color: Color, model_name: String = "peugeot_pars") -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = paint_color
	paint.metallic = 0.38
	paint.roughness = 0.34
	# Distinct paint response keeps sports cars glossy while local traffic looks less metallic.
	match model_name:
		"lamborghini", "ferrari":
			paint.metallic = 0.62
			paint.roughness = 0.23
		"peugeot_pars", "peugeot_206":
			paint.metallic = 0.36
			paint.roughness = 0.34
		"pride":
			paint.metallic = 0.28
			paint.roughness = 0.40
		"nissan_pickup":
			paint.metallic = 0.24
			paint.roughness = 0.46
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.105, 0.13, 0.68)
	glass.metallic = 0.22
	glass.roughness = 0.12
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.035, 0.045, 0.052)
	trim.roughness = 0.42
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.52, 0.58, 0.60)
	chrome.metallic = 0.82
	chrome.roughness = 0.22
	var headlamp_material := StandardMaterial3D.new()
	headlamp_material.albedo_color = Color(0.86, 0.92, 1.0)
	headlamp_material.emission_enabled = true
	headlamp_material.emission = Color(0.72, 0.84, 1.0)
	headlamp_material.emission_energy_multiplier = 0.7
	var taillamp_material := StandardMaterial3D.new()
	taillamp_material.albedo_color = Color(0.72, 0.035, 0.025)
	taillamp_material.emission_enabled = true
	taillamp_material.emission = Color(0.48, 0.012, 0.008)
	taillamp_material.emission_energy_multiplier = 0.45

	var body_width := 1.82
	var body_length := 3.78
	var body_height := 0.48
	var roof_width := 1.42
	var roof_length := 1.62
	var roof_y := 1.34
	var cabin_y := 1.03
	var cabin_height := 0.54
	var wheel_z_front := -1.22
	var wheel_z_rear := 1.22
	match model_name:
		"lamborghini":
			body_width = 1.98
			body_length = 4.30
			body_height = 0.38
			roof_width = 1.38
			roof_length = 1.28
			roof_y = 1.13
			cabin_y = 0.96
			cabin_height = 0.40
			wheel_z_front = -1.43
			wheel_z_rear = 1.38
		"ferrari":
			body_width = 1.94
			body_length = 4.22
			body_height = 0.40
			roof_width = 1.40
			roof_length = 1.42
			roof_y = 1.18
			cabin_y = 0.98
			cabin_height = 0.43
			wheel_z_front = -1.38
			wheel_z_rear = 1.36
		"peugeot_pars":
			body_width = 1.82
			body_length = 3.90
			roof_width = 1.43
			roof_length = 1.70
			roof_y = 1.40
			cabin_y = 1.06
			cabin_height = 0.58
		"peugeot_206":
			body_width = 1.76
			body_length = 3.55
			roof_width = 1.45
			roof_length = 1.78
			roof_y = 1.37
			cabin_y = 1.04
			cabin_height = 0.55
			wheel_z_front = -1.12
			wheel_z_rear = 1.10
		"pride":
			body_width = 1.66
			body_length = 3.48
			roof_width = 1.34
			roof_length = 1.58
			roof_y = 1.30
			cabin_y = 0.99
			cabin_height = 0.52
			wheel_z_front = -1.08
			wheel_z_rear = 1.08
		"nissan_pickup":
			body_width = 1.86
			body_length = 4.20
			roof_width = 1.45
			roof_length = 1.42
			roof_y = 1.40
			cabin_y = 1.06
			cabin_height = 0.57
			wheel_z_front = -1.38
			wheel_z_rear = 1.42

	_add_vehicle_panel(parent, "TrafficBody", Vector3(body_width, body_height, body_length), Vector3(0.0, 0.42, 0.0), paint)
	_add_vehicle_panel(parent, "TrafficHood", Vector3(body_width * 0.94, 0.18, body_length * 0.29), Vector3(0.0, 0.66, -body_length * 0.34), paint)
	_add_vehicle_panel(parent, "TrafficRoof", Vector3(roof_width, 0.13, roof_length), Vector3(0.0, roof_y, -0.02), paint)
	# Subtle hood creases and side character lines give the body more definition.
	for side in [-1.0, 1.0]:
		_add_vehicle_panel(parent, "TrafficHoodCrease_%s" % side, Vector3(0.045, 0.025, body_length * 0.24), Vector3(side * body_width * 0.29, 0.765, -body_length * 0.34), paint)
		_add_vehicle_panel(parent, "TrafficBodyCharacterLine_%s" % side, Vector3(0.035, 0.045, body_length * 0.62), Vector3(side * body_width * 0.493, 0.48, 0.02), chrome)
		_add_vehicle_panel(parent, "TrafficWheelArchFront_%s" % side, Vector3(0.11, 0.16, 0.76), Vector3(side * body_width * 0.505, 0.64, wheel_z_front), trim)
		_add_vehicle_panel(parent, "TrafficWheelArchRear_%s" % side, Vector3(0.11, 0.16, 0.76), Vector3(side * body_width * 0.505, 0.64, wheel_z_rear), trim)
	_add_vehicle_panel(parent, "TrafficLowerFrontGrille", Vector3(body_width * 0.56, 0.09, 0.045), Vector3(0.0, 0.34, -body_length * 0.525), trim)
	# Separate angled windshields and side panes replace the old solid glass block.
	_add_vehicle_panel(parent, "TrafficFrontWindshield", Vector3(roof_width * 0.88, cabin_height * 0.78, 0.055), Vector3(0.0, cabin_y + 0.015, -roof_length * 0.43), glass, Vector3(-22.0, 0.0, 0.0))
	_add_vehicle_panel(parent, "TrafficRearWindshield", Vector3(roof_width * 0.86, cabin_height * 0.74, 0.055), Vector3(0.0, cabin_y + 0.015, roof_length * 0.43), glass, Vector3(22.0, 0.0, 0.0))
	_add_vehicle_panel(parent, "TrafficFrontBumper", Vector3(body_width * 0.98, 0.16, 0.14), Vector3(0.0, 0.30, -body_length * 0.51), trim)
	_add_vehicle_panel(parent, "TrafficRearBumper", Vector3(body_width * 0.98, 0.16, 0.14), Vector3(0.0, 0.30, body_length * 0.51), trim)
	_add_vehicle_panel(parent, "TrafficGrille", Vector3(0.62, 0.16, 0.045), Vector3(0.0, 0.52, -body_length * 0.52), chrome)
	_add_vehicle_panel(parent, "TrafficFrontLip", Vector3(body_width * 0.86, 0.07, 0.16), Vector3(0.0, 0.22, -body_length * 0.52), trim)
	_add_vehicle_panel(parent, "TrafficRearValance", Vector3(body_width * 0.82, 0.09, 0.10), Vector3(0.0, 0.22, body_length * 0.52), trim)
	for side in [-1.0, 1.0]:
		_add_vehicle_panel(parent, "TrafficSideGlass_%s" % side, Vector3(0.055, cabin_height * 0.70, roof_length * 0.68), Vector3(side * roof_width * 0.51, cabin_y + 0.015, -0.02), glass)
		# Slim dark pillars frame the glass and visually connect the roof to the body.
		_add_vehicle_panel(parent, "TrafficFrontPillar_%s" % side, Vector3(0.075, cabin_height * 0.94, 0.09), Vector3(side * roof_width * 0.47, cabin_y + 0.01, -roof_length * 0.39), trim, Vector3(-12.0, 0.0, 0.0))
		_add_vehicle_panel(parent, "TrafficRearPillar_%s" % side, Vector3(0.075, cabin_height * 0.94, 0.09), Vector3(side * roof_width * 0.47, cabin_y + 0.01, roof_length * 0.39), trim, Vector3(12.0, 0.0, 0.0))
		_add_vehicle_panel(parent, "TrafficCenterPillar_%s" % side, Vector3(0.065, cabin_height * 0.92, 0.075), Vector3(side * roof_width * 0.51, cabin_y + 0.01, 0.02), trim)
		_add_vehicle_panel(parent, "TrafficHeadlamp_%s" % side, Vector3(0.34, 0.12, 0.055), Vector3(side * body_width * 0.32, 0.58, -body_length * 0.52), headlamp_material)
		_add_vehicle_panel(parent, "TrafficTaillamp_%s" % side, Vector3(0.28, 0.13, 0.055), Vector3(side * body_width * 0.34, 0.58, body_length * 0.52), taillamp_material)
		_add_vehicle_panel(parent, "TrafficSideSill_%s" % side, Vector3(0.09, 0.13, body_length * 0.58), Vector3(side * body_width * 0.50, 0.28, 0.0), trim)
		_add_vehicle_panel(parent, "TrafficMirrorStem_%s" % side, Vector3(0.07, 0.07, 0.16), Vector3(side * (roof_width * 0.55), cabin_y - 0.06, -roof_length * 0.43), trim)
		_add_vehicle_panel(parent, "TrafficMirror_%s" % side, Vector3(0.19, 0.13, 0.23), Vector3(side * (roof_width * 0.61), cabin_y + 0.02, -roof_length * 0.46), paint)
	if model_name == "lamborghini":
		_add_vehicle_panel(parent, "LamboFrontSplitter", Vector3(body_width * 1.04, 0.055, 0.30), Vector3(0.0, 0.19, -body_length * 0.53), trim)
		for side in [-1.0, 1.0]:
			_add_vehicle_panel(parent, "LamboSideIntake_%s" % side, Vector3(0.045, 0.20, 0.56), Vector3(side * body_width * 0.505, 0.57, 0.52), trim)
	elif model_name == "ferrari":
		_add_vehicle_panel(parent, "FerrariFrontNose", Vector3(body_width * 0.72, 0.10, 0.34), Vector3(0.0, 0.57, -body_length * 0.43), paint)
		_add_vehicle_panel(parent, "FerrariRearDiffuser", Vector3(body_width * 0.72, 0.10, 0.20), Vector3(0.0, 0.23, body_length * 0.50), trim)
	elif model_name == "peugeot_pars":
		_add_vehicle_panel(parent, "ParsChromeGrille", Vector3(0.92, 0.12, 0.055), Vector3(0.0, 0.55, -body_length * 0.525), chrome)
		_add_vehicle_panel(parent, "ParsTrunkTrim", Vector3(0.90, 0.055, 0.045), Vector3(0.0, 0.72, body_length * 0.48), chrome)
	elif model_name == "peugeot_206":
		_add_vehicle_panel(parent, "206HatchGlass", Vector3(roof_width * 0.92, 0.34, 0.06), Vector3(0.0, cabin_y + 0.04, body_length * 0.31), glass, Vector3(18.0, 0.0, 0.0))
	elif model_name == "pride":
		_add_vehicle_panel(parent, "PrideFrontGrille", Vector3(0.72, 0.12, 0.055), Vector3(0.0, 0.51, -body_length * 0.525), chrome)
	elif model_name == "nissan_pickup":
		_add_vehicle_panel(parent, "PickupBedFloor", Vector3(1.55, 0.10, 1.22), Vector3(0.0, 0.72, 1.35), trim)
		for side in [-1.0, 1.0]:
			_add_vehicle_panel(parent, "PickupBedSide_%s" % side, Vector3(0.10, 0.42, 1.35), Vector3(side * 0.82, 0.88, 1.34), paint)
		_add_vehicle_panel(parent, "PickupTailgate", Vector3(1.65, 0.42, 0.10), Vector3(0.0, 0.88, 2.00), paint)
		_add_vehicle_panel(parent, "PickupBedFrontBulkhead", Vector3(1.62, 0.40, 0.10), Vector3(0.0, 0.88, 0.70), paint)
		for rail_side in [-1.0, 1.0]:
			_add_vehicle_panel(parent, "PickupBedRail_%s" % rail_side, Vector3(0.12, 0.12, 1.48), Vector3(rail_side * 0.82, 1.14, 1.34), chrome)
		_add_vehicle_panel(parent, "PickupRearBumperStep", Vector3(1.78, 0.10, 0.20), Vector3(0.0, 0.55, 2.12), chrome)

	# Model-specific silhouette accents: restrained geometry, no extra physics or lights.
	match model_name:
		"lamborghini":
			# Low wedge nose, sharply raked screen and broad rear haunch.
			_add_vehicle_panel(parent, "LamboNoseUpper", Vector3(body_width * 0.78, 0.11, 0.72), Vector3(0.0, 0.57, -1.55), paint, Vector3(-7.0, 0.0, 0.0))
			_add_vehicle_panel(parent, "LamboRearDeck", Vector3(body_width * 0.82, 0.10, 0.62), Vector3(0.0, 0.68, 1.48), paint, Vector3(5.0, 0.0, 0.0))
			for side in [-1.0, 1.0]:
				_add_vehicle_panel(parent, "LamboCanopyRail_%s" % side, Vector3(0.075, 0.11, 1.15), Vector3(side * roof_width * 0.49, 1.02, -0.02), chrome, Vector3(-8.0, 0.0, 0.0))
		"ferrari":
			# Longer rounded-looking bonnet and a separate rear engine-cover accent.
			_add_vehicle_panel(parent, "FerrariLongBonnet", Vector3(body_width * 0.84, 0.09, 1.02), Vector3(0.0, 0.69, -1.25), paint, Vector3(-3.0, 0.0, 0.0))
			_add_vehicle_panel(parent, "FerrariRearDeck", Vector3(body_width * 0.80, 0.09, 0.70), Vector3(0.0, 0.67, 1.43), paint, Vector3(3.0, 0.0, 0.0))
			for side in [-1.0, 1.0]:
				_add_vehicle_panel(parent, "FerrariSideVent_%s" % side, Vector3(0.045, 0.22, 0.42), Vector3(side * body_width * 0.505, 0.53, 0.72), chrome)
		"peugeot_pars":
			# Sedan boot and shoulder line emphasize the three-box profile.
			_add_vehicle_panel(parent, "ParsBootLid", Vector3(roof_width * 0.96, 0.10, 0.62), Vector3(0.0, 0.69, 1.48), paint)
			_add_vehicle_panel(parent, "ParsRearPlateRecess", Vector3(0.54, 0.18, 0.045), Vector3(0.0, 0.47, 1.99), trim)
		"peugeot_206":
			# Tall hatchback tail and compact roof spoiler.
			_add_vehicle_panel(parent, "206HatchTail", Vector3(roof_width * 0.94, 0.42, 0.12), Vector3(0.0, 0.91, 1.62), paint, Vector3(14.0, 0.0, 0.0))
			_add_vehicle_panel(parent, "206RoofSpoiler", Vector3(roof_width * 1.02, 0.09, 0.28), Vector3(0.0, 1.42, 1.32), trim)
			_add_vehicle_panel(parent, "206RearPlateRecess", Vector3(0.48, 0.16, 0.045), Vector3(0.0, 0.48, 1.83), trim)
		"pride":
			# Narrow compact-sedan boot and simple rear lamp bar.
			_add_vehicle_panel(parent, "PrideBootLid", Vector3(roof_width * 0.94, 0.08, 0.52), Vector3(0.0, 0.67, 1.40), paint)
			_add_vehicle_panel(parent, "PrideRearTrim", Vector3(0.82, 0.06, 0.045), Vector3(0.0, 0.60, 1.78), chrome)

	# Small shared details improve scale and readability without adding physics.
	for door_side in [-1.0, 1.0]:
		_add_vehicle_panel(parent, "DoorHandle_%s" % door_side, Vector3(0.22, 0.045, 0.035), Vector3(door_side * body_width * 0.505, 0.78, 0.22), chrome)
		_add_vehicle_panel(parent, "LowerSill_%s" % door_side, Vector3(0.10, 0.13, body_length * 0.48), Vector3(door_side * body_width * 0.50, 0.30, 0.0), trim)
	match model_name:
		"lamborghini":
			for side in [-1.0, 1.0]:
				_add_vehicle_panel(parent, "LamboFrontCanard_%s" % side, Vector3(0.38, 0.055, 0.18), Vector3(side * 0.70, 0.28, -2.08), trim, Vector3(0.0, side * 10.0, 0.0))
			_add_vehicle_panel(parent, "LamboRearDiffuser", Vector3(1.36, 0.12, 0.20), Vector3(0.0, 0.25, 2.12), trim)
		"ferrari":
			for side in [-1.0, 1.0]:
				_add_vehicle_panel(parent, "FerrariExhaust_%s" % side, Vector3(0.18, 0.12, 0.07), Vector3(side * 0.52, 0.43, 2.12), chrome)
		"peugeot_pars":
			_add_vehicle_panel(parent, "ParsFrontLowerIntake", Vector3(0.78, 0.10, 0.055), Vector3(0.0, 0.34, -2.02), trim)
		"peugeot_206":
			_add_vehicle_panel(parent, "206RearWiper", Vector3(0.58, 0.035, 0.045), Vector3(0.0, 1.12, 1.72), trim)
		"pride":
			_add_vehicle_panel(parent, "PrideFrontLowerIntake", Vector3(0.66, 0.09, 0.055), Vector3(0.0, 0.32, -1.98), trim)
		"nissan_pickup":
			_add_vehicle_panel(parent, "PickupFrontBumper", Vector3(1.78, 0.16, 0.18), Vector3(0.0, 0.39, -2.02), chrome)
	# Four visible wheels complete each traffic-car silhouette with low-cost meshes.
	for wheel_side in [-1.0, 1.0]:
		_add_traffic_wheel(parent, wheel_side * body_width * 0.49, wheel_z_front, trim, chrome)
		_add_traffic_wheel(parent, wheel_side * body_width * 0.49, wheel_z_rear, trim, chrome)

func _update_ambient_traffic(delta: float) -> void:
	# Ambient traffic is intentionally simulated at a lower rate than rendering.
	var active_position := vehicle.global_position
	if on_foot and is_instance_valid(pedestrian):
		active_position = pedestrian.global_position
	for index in range(ambient_traffic.size()):
		var traffic_car := ambient_traffic[index]
		# Cars outside the active play area do not need per-frame movement updates.
		if traffic_car.global_position.distance_squared_to(active_position) > 27225.0:
			continue
		traffic_car.position.x += ambient_traffic_speeds[index] * delta
		if traffic_car.position.x > 112.0:
			traffic_car.position.x = -112.0
		elif traffic_car.position.x < -112.0:
			traffic_car.position.x = 112.0


func _build_park() -> void:
	# Small green pocket park on the eastern edge of the starter district.
	_add_city_box(Vector3(25.0, 0.12, 27.0), Vector3(124.0, 0.07, 0.0), Color(0.12, 0.34, 0.20))
	# A warm stone walkway divides the lawn without blocking pedestrian movement.
	_add_city_box(Vector3(2.0, 0.08, 23.0), Vector3(124.0, 0.16, 0.0), Color(0.65, 0.59, 0.43))
	for tree_position in [
		Vector3(115.0, 0.0, -9.0), Vector3(133.0, 0.0, -9.0),
		Vector3(115.0, 0.0, 9.0), Vector3(133.0, 0.0, 9.0),
		Vector3(124.0, 0.0, -10.0), Vector3(124.0, 0.0, 10.0)
	]:
		_add_tree(tree_position)

	# Two simple benches face the central path.
	_add_park_bench(Vector3(118.0, 0.0, -1.5))
	_add_park_bench(Vector3(130.0, 0.0, 1.5))
	# Low shrubs add greenery while keeping sightlines open.
	for shrub_position in [
		Vector3(112.5, 0.0, -5.0), Vector3(135.5, 0.0, -5.0),
		Vector3(112.5, 0.0, 5.0), Vector3(135.5, 0.0, 5.0)
	]:
		_add_park_shrub(shrub_position)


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

	var imported_player_model := VehicleAssetLoader.attach_player_model(
		vehicle_visual, "lamborghini", wheel_roll_nodes, front_wheel_pivots
	)

	if not imported_player_model:
		# The player's signature car is a yellow, low-profile supercar inspired by the chosen Lamborghini theme.
		var body_material := StandardMaterial3D.new()
		body_material.albedo_color = Color(0.96, 0.68, 0.035)
		body_material.metallic = 0.68
		body_material.roughness = 0.22
		var trim_material := StandardMaterial3D.new()
		trim_material.albedo_color = Color(0.035, 0.045, 0.052)
		trim_material.metallic = 0.42
		trim_material.roughness = 0.34
		var glass_material := StandardMaterial3D.new()
		glass_material.albedo_color = Color(0.025, 0.075, 0.095)
		glass_material.metallic = 0.48
		glass_material.roughness = 0.16
		var chrome_material := StandardMaterial3D.new()
		chrome_material.albedo_color = Color(0.48, 0.58, 0.62)
		chrome_material.metallic = 0.82
		chrome_material.roughness = 0.2

		_add_vehicle_panel(vehicle_visual, "LowerBody", Vector3(1.92, 0.48, 3.86), Vector3(0.0, 0.43, 0.0), body_material)
		_add_vehicle_panel(vehicle_visual, "Hood", Vector3(1.82, 0.24, 1.12), Vector3(0.0, 0.72, -1.25), body_material)
		_add_vehicle_panel(vehicle_visual, "RearDeck", Vector3(1.78, 0.22, 0.78), Vector3(0.0, 0.73, 1.48), body_material)
		_add_vehicle_panel(vehicle_visual, "Roof", Vector3(1.48, 0.14, 1.34), Vector3(0.0, 1.43, -0.05), body_material)
		_add_vehicle_panel(vehicle_visual, "CabinGlasshouse", Vector3(1.52, 0.58, 1.92), Vector3(0.0, 1.08, -0.02), glass_material)
		_add_vehicle_panel(vehicle_visual, "FrontWindshield", Vector3(1.38, 0.52, 0.075), Vector3(0.0, 1.08, -1.00), glass_material, Vector3(-24.0, 0.0, 0.0))
		_add_vehicle_panel(vehicle_visual, "RearWindshield", Vector3(1.36, 0.48, 0.075), Vector3(0.0, 1.08, 0.99), glass_material, Vector3(24.0, 0.0, 0.0))
		for side in [-1.0, 1.0]:
			_add_vehicle_panel(vehicle_visual, "SideWindow_%s" % side, Vector3(0.065, 0.42, 1.30), Vector3(side * 0.785, 1.12, -0.02), glass_material)
			_add_vehicle_panel(vehicle_visual, "DoorSill_%s" % side, Vector3(0.10, 0.22, 2.35), Vector3(side * 0.94, 0.48, 0.08), trim_material)
			_add_vehicle_panel(vehicle_visual, "SideMirror_%s" % side, Vector3(0.18, 0.13, 0.22), Vector3(side * 0.98, 1.12, -0.77), body_material)
			_add_vehicle_panel(vehicle_visual, "DoorHandle_%s" % side, Vector3(0.035, 0.055, 0.34), Vector3(side * 0.975, 0.79, 0.36), chrome_material)
		_add_vehicle_panel(vehicle_visual, "FrontBumper", Vector3(1.92, 0.20, 0.18), Vector3(0.0, 0.34, -1.99), trim_material)
		_add_vehicle_panel(vehicle_visual, "RearBumper", Vector3(1.90, 0.18, 0.18), Vector3(0.0, 0.34, 1.99), trim_material)
		_add_vehicle_panel(vehicle_visual, "FrontGrille", Vector3(0.82, 0.22, 0.045), Vector3(0.0, 0.58, -2.015), trim_material)
		_add_vehicle_panel(vehicle_visual, "GrilleAccent", Vector3(0.48, 0.035, 0.025), Vector3(0.0, 0.59, -2.045), chrome_material)
		_add_vehicle_panel(vehicle_visual, "RearDiffuser", Vector3(1.0, 0.12, 0.06), Vector3(0.0, 0.28, 2.03), trim_material)
		# Low splitter, angular hood creases and deep side intakes give the flagship car a sharper supercar silhouette.
		_add_vehicle_panel(vehicle_visual, "FrontSplitter", Vector3(2.02, 0.065, 0.30), Vector3(0.0, 0.22, -2.02), trim_material)
		_add_vehicle_panel(vehicle_visual, "HoodCenterCrease", Vector3(0.075, 0.035, 0.92), Vector3(0.0, 0.855, -1.28), chrome_material)
		for side in [-1.0, 1.0]:
			_add_vehicle_panel(vehicle_visual, "HoodVent_%s" % side, Vector3(0.30, 0.035, 0.48), Vector3(side * 0.58, 0.855, -1.30), trim_material, Vector3(-8.0, 0.0, side * -8.0))
			_add_vehicle_panel(vehicle_visual, "SideAirIntake_%s" % side, Vector3(0.055, 0.22, 0.62), Vector3(side * 0.975, 0.61, 0.72), trim_material)
			_add_vehicle_panel(vehicle_visual, "RearVent_%s" % side, Vector3(0.28, 0.045, 0.40), Vector3(side * 0.57, 0.855, 1.48), trim_material)
		_add_vehicle_panel(vehicle_visual, "RearWing", Vector3(1.55, 0.075, 0.22), Vector3(0.0, 1.02, 1.83), trim_material)
		_add_vehicle_panel(vehicle_visual, "RearWingSupport_L", Vector3(0.07, 0.25, 0.08), Vector3(-0.48, 0.88, 1.82), chrome_material)
		_add_vehicle_panel(vehicle_visual, "RearWingSupport_R", Vector3(0.07, 0.25, 0.08), Vector3(0.48, 0.88, 1.82), chrome_material)

		# Emissive headlights and rear lamps are added by _add_vehicle_lights().

		# Four low-poly wheels with visible hubs; front pair can steer independently.
		_add_vehicle_wheel(-1.0, -1.28, true)
		_add_vehicle_wheel(1.0, -1.28, true)
		_add_vehicle_wheel(-1.0, 1.28, false)
		_add_vehicle_wheel(1.0, 1.28, false)
		_add_vehicle_lights()
	_build_tire_smoke_emitter(vehicle_visual, "RearLeftTireSmoke", Vector3(-1.0, 0.18, 1.48), 6)
	_build_tire_smoke_emitter(vehicle_visual, "RearRightTireSmoke", Vector3(1.0, 0.18, 1.48), 6)
	_build_motorcycle_visual()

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
	overview_camera.position = Vector3(0.0, 158.0, 18.0)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.fov = 68.0
	overview_camera.current = false
	add_child(overview_camera)



func _build_tire_smoke_emitter(parent: Node3D, emitter_name: String, emitter_position: Vector3, particle_count: int) -> void:
	var smoke := GPUParticles3D.new()
	smoke.name = emitter_name
	smoke.position = emitter_position
	smoke.amount = particle_count
	smoke.lifetime = 0.58
	smoke.explosiveness = 0.0
	smoke.emitting = false
	smoke.local_coords = true
	smoke.visibility_aabb = AABB(Vector3(-1.8, -0.4, -1.8), Vector3(3.6, 2.6, 3.6))
	var particle_material := ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0.0, 0.35, 1.0)
	particle_material.spread = 28.0
	particle_material.initial_velocity_min = 0.45
	particle_material.initial_velocity_max = 1.25
	particle_material.gravity = Vector3(0.0, 0.65, 0.0)
	particle_material.scale_min = 0.18
	particle_material.scale_max = 0.38
	particle_material.color = Color(0.62, 0.65, 0.66, 0.48)
	smoke.process_material = particle_material
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	smoke.draw_pass_1 = puff
	parent.add_child(smoke)
	tire_smoke_emitters.append(smoke)


func _set_tire_smoke_active(active: bool) -> void:
	for emitter in tire_smoke_emitters:
		emitter.emitting = active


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


func _add_traffic_wheel(parent: Node3D, x_pos: float, z_pos: float, tire_material: Material, rim_material: Material) -> void:
	var wheel_root := Node3D.new()
	wheel_root.name = "TrafficWheel"
	wheel_root.position = Vector3(x_pos, 0.34, z_pos)
	parent.add_child(wheel_root)

	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.36
	tire_mesh.bottom_radius = 0.36
	tire_mesh.height = 0.22
	tire_mesh.radial_segments = 16
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90.0
	tire.material_override = tire_material
	wheel_root.add_child(tire)

	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.235
	rim_mesh.bottom_radius = 0.235
	rim_mesh.height = 0.235
	rim_mesh.radial_segments = 12
	rim.mesh = rim_mesh
	rim.rotation_degrees.z = 90.0
	rim.material_override = rim_material
	wheel_root.add_child(rim)

	# Five-spoke alloy face, batched into one MultiMesh draw call per wheel.
	# The outward face is selected so the detail remains visible on both sides of the car.
	var spoke_mesh := BoxMesh.new()
	spoke_mesh.size = Vector3(0.035, 0.29, 0.065)
	var spoke_multimesh := MultiMesh.new()
	spoke_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	spoke_multimesh.mesh = spoke_mesh
	spoke_multimesh.instance_count = 5
	var outer_face := signf(x_pos) * 0.128
	for spoke_index in range(5):
		var spoke_angle := TAU * float(spoke_index) / 5.0
		var spoke_basis := Basis(Vector3.RIGHT, spoke_angle)
		var spoke_origin := Vector3(outer_face, cos(spoke_angle) * 0.12, sin(spoke_angle) * 0.12)
		spoke_multimesh.set_instance_transform(spoke_index, Transform3D(spoke_basis, spoke_origin))
	var spokes := MultiMeshInstance3D.new()
	spokes.name = "FiveSpokeAlloy"
	spokes.multimesh = spoke_multimesh
	spokes.material_override = rim_material
	wheel_root.add_child(spokes)

	var center := MeshInstance3D.new()
	var center_mesh := CylinderMesh.new()
	center_mesh.top_radius = 0.085
	center_mesh.bottom_radius = 0.085
	center_mesh.height = 0.245
	center_mesh.radial_segments = 10
	center.mesh = center_mesh
	center.rotation_degrees.z = 90.0
	center.material_override = rim_material
	wheel_root.add_child(center)


func _add_vehicle_panel(parent: Node3D, panel_name: String, panel_size: Vector3, panel_position: Vector3, material: Material, panel_rotation_degrees: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var panel := MeshInstance3D.new()
	panel.name = panel_name
	var mesh := BoxMesh.new()
	mesh.size = panel_size
	panel.mesh = mesh
	panel.position = panel_position
	panel.rotation_degrees = panel_rotation_degrees
	panel.material_override = material
	parent.add_child(panel)
	return panel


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
	tire_mesh.radial_segments = 20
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
	hub_mesh.top_radius = 0.27
	hub_mesh.bottom_radius = 0.27
	hub_mesh.height = 0.30
	hub_mesh.radial_segments = 20
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90.0
	var hub_material := StandardMaterial3D.new()
	hub_material.albedo_color = Color(0.48, 0.57, 0.62)
	hub_material.metallic = 0.88
	hub_material.roughness = 0.20
	hub.material_override = hub_material
	pivot.add_child(hub)

	var center_cap := MeshInstance3D.new()
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.105
	cap_mesh.bottom_radius = 0.105
	cap_mesh.height = 0.31
	cap_mesh.radial_segments = 16
	center_cap.mesh = cap_mesh
	center_cap.rotation_degrees.z = 90.0
	center_cap.material_override = hub_material
	pivot.add_child(center_cap)


func _add_vehicle_lights() -> void:
	# Slim LED headlamps and compact projector details; static meshes keep the cost low.
	var headlight_material := StandardMaterial3D.new()
	headlight_material.albedo_color = Color(0.82, 0.94, 1.0)
	headlight_material.emission_enabled = true
	headlight_material.emission = Color(0.55, 0.82, 1.0)
	headlight_material.emission_energy_multiplier = 1.4
	var projector_material := StandardMaterial3D.new()
	projector_material.albedo_color = Color(0.92, 0.97, 1.0)
	projector_material.emission_enabled = true
	projector_material.emission = Color(0.72, 0.88, 1.0)
	projector_material.emission_energy_multiplier = 1.8
	for side in [-1.0, 1.0]:
		var headlight := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.48, 0.105, 0.075)
		headlight.mesh = lamp_mesh
		headlight.position = Vector3(side * 0.62, 0.37, -2.02)
		headlight.rotation.z = side * -0.10
		headlight.material_override = headlight_material
		vehicle_visual.add_child(headlight)

		var projector := MeshInstance3D.new()
		var projector_mesh := SphereMesh.new()
		projector_mesh.radius = 0.075
		projector_mesh.height = 0.15
		projector.mesh = projector_mesh
		projector.position = Vector3(side * 0.62, 0.37, -2.075)
		projector.material_override = projector_material
		vehicle_visual.add_child(projector)

		var lower_drl := MeshInstance3D.new()
		var drl_mesh := BoxMesh.new()
		drl_mesh.size = Vector3(0.30, 0.045, 0.055)
		lower_drl.mesh = drl_mesh
		lower_drl.position = Vector3(side * 0.66, 0.245, -1.99)
		lower_drl.material_override = headlight_material
		vehicle_visual.add_child(lower_drl)

	var taillight_material := StandardMaterial3D.new()
	taillight_material.albedo_color = Color(0.9, 0.08, 0.045)
	taillight_material.emission_enabled = true
	taillight_material.emission = Color(0.8, 0.025, 0.01)
	taillight_material.emission_energy_multiplier = 0.8
	for side in [-1.0, 1.0]:
		var taillight := MeshInstance3D.new()
		var lamp_mesh := BoxMesh.new()
		lamp_mesh.size = Vector3(0.38, 0.12, 0.075)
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
	_build_tire_smoke_emitter(motorcycle_visual, "MotorcycleRearTireSmoke", Vector3(0.0, 0.18, 1.12), 4)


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

	business_interact_button = Button.new()
	business_interact_button.text = "تعامل با مکان"
	business_interact_button.visible = false
	business_interact_button.focus_mode = Control.FOCUS_NONE
	business_interact_button.pressed.connect(_open_nearby_business)
	layout.add_child(business_interact_button)

	business_panel = PanelContainer.new()
	business_panel.visible = false
	business_panel.anchor_left = 0.5
	business_panel.anchor_top = 0.5
	business_panel.anchor_right = 0.5
	business_panel.anchor_bottom = 0.5
	business_panel.offset_left = -210.0
	business_panel.offset_top = -105.0
	business_panel.offset_right = 210.0
	business_panel.offset_bottom = 105.0
	var business_layout := VBoxContainer.new()
	business_panel.add_child(business_layout)
	business_panel_title = Label.new()
	business_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	business_panel_title.add_theme_font_size_override("font_size", 24)
	business_layout.add_child(business_panel_title)
	business_panel_description = Label.new()
	business_panel_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	business_panel_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	business_layout.add_child(business_panel_description)
	var close_business_button := Button.new()
	close_business_button.text = "بازگشت به شهر"
	close_business_button.pressed.connect(_close_business_panel)
	business_layout.add_child(close_business_button)
	canvas.add_child(business_panel)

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
	# Keep non-critical world logic off the every-frame path on mid-range phones.
	traffic_update_accumulator += delta
	if traffic_update_accumulator >= 0.05:
		var traffic_step := traffic_update_accumulator
		traffic_update_accumulator = 0.0
		_update_ambient_traffic(traffic_step)
	business_scan_accumulator += delta
	if business_scan_accumulator >= 0.15:
		business_scan_accumulator = 0.0
		_update_business_proximity()
	if race_active:
		race_elapsed += delta
		race_time_label.text = "زمان: %.2f ثانیه" % race_elapsed


func _update_business_proximity() -> void:
	if not is_instance_valid(business_interact_button):
		return
	var next_index := -1
	if on_foot and not business_panel.visible:
		for index in range(business_locations.size()):
			var shop_position: Vector3 = business_locations[index]["position"]
			if pedestrian.global_position.distance_to(shop_position) <= 8.0:
				next_index = index
				break
	nearby_business_index = next_index
	business_interact_button.visible = nearby_business_index >= 0 and not business_panel.visible


func _open_nearby_business() -> void:
	if not on_foot or nearby_business_index < 0 or business_panel.visible:
		return
	var business: Dictionary = business_locations[nearby_business_index]
	business_panel_title.text = str(business["name"])
	business_panel_description.text = str(business["description"])
	business_panel.visible = true
	business_interact_button.visible = false


func _close_business_panel() -> void:
	business_panel.visible = false
	_update_business_proximity()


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
	var smoke_active := not on_foot and absf(forward_speed) > 8.0 and absf(steering) > 0.32 and (braking or throttle > 0.55)
	_set_tire_smoke_active(smoke_active)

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
			KEY_E:
				_open_nearby_business()


func _build_coastal_port() -> void:
	# A compact east-coast harbor district. All scenery is static and collision-free.
	var sea_material := StandardMaterial3D.new()
	sea_material.albedo_color = Color(0.035, 0.25, 0.34)
	sea_material.metallic = 0.18
	sea_material.roughness = 0.24
	sea_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea_material.albedo_color.a = 0.94
	_add_city_box(Vector3(92.0, 0.12, 430.0), Vector3(214.0, 0.08, 0.0), Color(0.035, 0.25, 0.34)).material_override = sea_material

	var sand_material := StandardMaterial3D.new()
	sand_material.albedo_color = Color(0.68, 0.61, 0.45)
	sand_material.roughness = 1.0
	_add_city_box(Vector3(12.0, 0.18, 430.0), Vector3(164.0, 0.02, 0.0), Color(0.68, 0.61, 0.45)).material_override = sand_material

	var apron_material := StandardMaterial3D.new()
	apron_material.albedo_color = Color(0.34, 0.36, 0.35)
	apron_material.roughness = 0.96
	_add_city_box(Vector3(28.0, 0.22, 250.0), Vector3(184.0, 0.04, 0.0), Color(0.34, 0.36, 0.35)).material_override = apron_material

	var dock_material := StandardMaterial3D.new()
	dock_material.albedo_color = Color(0.25, 0.29, 0.30)
	dock_material.roughness = 0.88
	for dock_index in range(2):
		var dock_z := -58.0 + float(dock_index) * 116.0
		_add_city_box(Vector3(62.0, 0.7, 10.0), Vector3(207.0, 0.28, dock_z), Color(0.25, 0.29, 0.30)).material_override = dock_material
		for post_x in [180.0, 205.0, 232.0]:
			for post_side in [-1.0, 1.0]:
				_add_city_box(Vector3(1.0, 1.8, 1.0), Vector3(post_x, -0.2, dock_z + post_side * 4.2), Color(0.18, 0.21, 0.22))

	# Stacked freight containers: repeated simple meshes, no physics or scripts.
	var container_colors: Array[Color] = [
		Color(0.62, 0.16, 0.10), Color(0.12, 0.28, 0.42),
		Color(0.68, 0.52, 0.18), Color(0.20, 0.38, 0.29)
	]
	for i in range(12):
		var row := int(i / 4)
		var column := i % 4
		var container_size := Vector3(12.0, 2.6, 2.5)
		var container_pos := Vector3(171.0 + float(row) * 13.0, 1.35, -92.0 + float(column) * 7.0)
		_add_city_box(container_size, container_pos, container_colors[i % container_colors.size()])
		if i % 3 == 0:
			_add_city_box(Vector3(12.0, 2.6, 2.5), container_pos + Vector3(0.0, 2.65, 0.0), container_colors[(i + 1) % container_colors.size()])

	# One static cargo vessel silhouette alongside the outer pier.
	var ship_root := Node3D.new()
	ship_root.name = "HarborCargoShip"
	ship_root.position = Vector3(235.0, 0.0, 5.0)
	add_child(ship_root)
	_add_city_box(Vector3(30.0, 2.0, 7.5), Vector3(0.0, 0.35, 0.0), Color(0.12, 0.19, 0.24)).reparent(ship_root)
	_add_city_box(Vector3(7.0, 4.0, 6.0), Vector3(9.0, 3.0, 0.0), Color(0.82, 0.82, 0.76)).reparent(ship_root)
	for i in range(3):
		var cargo := _add_city_box(Vector3(5.2, 2.4, 5.6), Vector3(-7.0 + float(i) * 5.8, 2.55, 0.0), container_colors[i])
		cargo.reparent(ship_root)

	# Two simplified gantry cranes give the harbor a recognizable skyline.
	for crane_index in range(2):
		var crane_z := -72.0 + float(crane_index) * 142.0
		var crane_color := Color(0.78, 0.48, 0.13)
		_add_city_box(Vector3(1.1, 17.0, 1.1), Vector3(195.0, 8.5, crane_z - 5.0), crane_color)
		_add_city_box(Vector3(1.1, 17.0, 1.1), Vector3(195.0, 8.5, crane_z + 5.0), crane_color)
		_add_city_box(Vector3(1.4, 1.0, 12.0), Vector3(195.0, 17.0, crane_z), crane_color)
		_add_city_box(Vector3(15.0, 0.8, 1.0), Vector3(202.0, 17.0, crane_z), crane_color)
		_add_city_box(Vector3(0.45, 7.0, 0.45), Vector3(207.0, 13.0, crane_z), Color(0.20, 0.22, 0.23))


func _build_airport_district() -> void:
	# Compact airport on the western edge, outside the dense street grid.
	var airport_root := Node3D.new()
	airport_root.name = "MikaInternationalAirport"
	add_child(airport_root)

	var asphalt := Color(0.105, 0.12, 0.13)
	var concrete := Color(0.38, 0.40, 0.39)
	var white := Color(0.88, 0.88, 0.81)
	var yellow := Color(0.92, 0.72, 0.18)

	var runway := _add_city_box(Vector3(22.0, 0.16, 168.0), Vector3(-230.0, 0.08, 18.0), asphalt)
	runway.reparent(airport_root)
	var apron := _add_city_box(Vector3(54.0, 0.18, 54.0), Vector3(-230.0, 0.09, -102.0), concrete)
	apron.reparent(airport_root)
	var taxiway := _add_city_box(Vector3(14.0, 0.15, 48.0), Vector3(-230.0, 0.08, -48.0), asphalt)
	taxiway.reparent(airport_root)

	# Runway centerline and threshold bars.
	for z_pos in range(-56, 96, 14):
		var dash := _add_city_box(Vector3(0.32, 0.035, 7.0), Vector3(-230.0, 0.18, float(z_pos)), white)
		dash.reparent(airport_root)
	for side in [-1.0, 1.0]:
		for z_pos in [-58.0, 94.0]:
			for stripe in range(5):
				var mark := _add_city_box(Vector3(2.2, 0.035, 1.0), Vector3(-230.0 + (float(stripe) - 2.0) * 3.0, 0.18, z_pos + side * 2.0), white)
				mark.reparent(airport_root)
		for light_index in range(13):
			var light_z := -62.0 + float(light_index) * 13.0
			var edge_light := _add_city_box(Vector3(0.35, 0.42, 0.35), Vector3(-230.0 + side * 12.0, 0.28, light_z), Color(0.82, 0.88, 0.78))
			edge_light.reparent(airport_root)

	# Terminal building and glass frontage.
	var terminal := _add_city_box(Vector3(38.0, 7.0, 13.0), Vector3(-230.0, 3.5, -119.0), Color(0.58, 0.61, 0.60))
	terminal.reparent(airport_root)
	var terminal_roof := _add_city_box(Vector3(40.0, 0.8, 15.0), Vector3(-230.0, 7.4, -119.0), Color(0.20, 0.27, 0.31))
	terminal_roof.reparent(airport_root)
	var glass := _add_city_box(Vector3(30.0, 3.2, 0.18), Vector3(-230.0, 3.9, -112.35), Color(0.10, 0.28, 0.36))
	glass.reparent(airport_root)
	for gate_x in [-242.0, -230.0, -218.0]:
		var gate := _add_city_box(Vector3(2.2, 2.5, 7.0), Vector3(gate_x, 1.25, -105.0), Color(0.48, 0.52, 0.52))
		gate.reparent(airport_root)

	# Static passenger aircraft: low-poly silhouette, no flight physics.
	var airliner := Node3D.new()
	airliner.name = "ParkedPassengerAircraft"
	airliner.position = Vector3(-230.0, 0.0, -88.0)
	airport_root.add_child(airliner)
	for spec in [
		{"size": Vector3(3.2, 2.6, 23.0), "pos": Vector3(0.0, 3.2, 0.0), "color": Color(0.83, 0.85, 0.83)},
		{"size": Vector3(31.0, 0.48, 5.2), "pos": Vector3(0.0, 2.8, 1.0), "color": Color(0.78, 0.81, 0.80)},
		{"size": Vector3(10.0, 0.32, 3.2), "pos": Vector3(0.0, 4.3, 9.0), "color": Color(0.75, 0.79, 0.78)},
		{"size": Vector3(1.0, 4.2, 3.4), "pos": Vector3(0.0, 4.2, 10.0), "color": Color(0.78, 0.81, 0.80)},
		{"size": Vector3(1.0, 1.0, 2.4), "pos": Vector3(0.0, 3.0, -9.0), "color": Color(0.12, 0.25, 0.34)}
	]:
		var part := _add_city_box(spec["size"], spec["pos"], spec["color"])
		part.reparent(airliner)
	for engine_side in [-1.0, 1.0]:
		var engine := _add_city_box(Vector3(1.5, 1.5, 4.0), Vector3(engine_side * 8.5, 1.8, 0.0), Color(0.30, 0.34, 0.36))
		engine.reparent(airliner)
		var gear := _add_city_box(Vector3(0.55, 1.1, 0.55), Vector3(engine_side * 1.1, 0.6, 2.0), Color(0.10, 0.11, 0.12))
		gear.reparent(airliner)

	# Helipad with a parked helicopter.
	var helipad := _add_city_box(Vector3(25.0, 0.18, 25.0), Vector3(-194.0, 0.10, -111.0), Color(0.24, 0.28, 0.29))
	helipad.reparent(airport_root)
	var pad_mark := _add_city_box(Vector3(0.35, 0.04, 15.0), Vector3(-194.0, 0.22, -111.0), white)
	pad_mark.reparent(airport_root)
	var helicopter := Node3D.new()
	helicopter.name = "ParkedHelicopter"
	helicopter.position = Vector3(-194.0, 0.0, -111.0)
	airport_root.add_child(helicopter)
	for spec in [
		{"size": Vector3(2.6, 2.2, 5.0), "pos": Vector3(0.0, 2.0, 0.0), "color": Color(0.20, 0.34, 0.31)},
		{"size": Vector3(1.9, 1.2, 2.1), "pos": Vector3(0.0, 2.5, -1.8), "color": Color(0.12, 0.27, 0.34)},
		{"size": Vector3(0.55, 0.55, 6.0), "pos": Vector3(0.0, 3.5, 0.0), "color": Color(0.12, 0.14, 0.15)},
		{"size": Vector3(7.0, 0.28, 0.35), "pos": Vector3(0.0, 3.5, 0.0), "color": Color(0.12, 0.14, 0.15)},
		{"size": Vector3(0.3, 0.3, 4.0), "pos": Vector3(0.0, 2.8, 3.0), "color": Color(0.12, 0.14, 0.15)}
	]:
		var part := _add_city_box(spec["size"], spec["pos"], spec["color"])
		part.reparent(helicopter)

	# A static fighter display stand near the terminal.
	var display_pad := _add_city_box(Vector3(22.0, 0.22, 18.0), Vector3(-194.0, 0.11, -151.0), concrete)
	display_pad.reparent(airport_root)
	var fighter := Node3D.new()
	fighter.name = "StaticFighterDisplay"
	fighter.position = Vector3(-194.0, 0.0, -151.0)
	fighter.rotation.y = PI * 0.5
	airport_root.add_child(fighter)
	for spec in [
		{"size": Vector3(1.8, 1.4, 12.0), "pos": Vector3(0.0, 2.0, 0.0), "color": Color(0.32, 0.37, 0.39)},
		{"size": Vector3(17.0, 0.28, 3.2), "pos": Vector3(0.0, 1.8, 0.8), "color": Color(0.29, 0.34, 0.36)},
		{"size": Vector3(5.0, 0.24, 2.0), "pos": Vector3(0.0, 2.0, 5.0), "color": Color(0.30, 0.35, 0.37)},
		{"size": Vector3(0.35, 1.4, 2.5), "pos": Vector3(0.0, 2.6, 5.0), "color": Color(0.30, 0.35, 0.37)}
	]:
		var part := _add_city_box(spec["size"], spec["pos"], spec["color"])
		part.reparent(fighter)
