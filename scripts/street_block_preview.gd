extends Node3D
## Lightweight, isolated street-block preview. Does not touch gameplay systems.

const APARTMENT_PATH := "res://assets/environment/apartment_block_godot.glb"

# Editor-only preview camera state. Gameplay cameras are untouched.
var preview_camera: Camera3D
var preview_camera_mode: int = 0 # 0 = orbit, 1 = free, 2 = top
var preview_camera_dragging: bool = false
var preview_camera_yaw: float = 0.48
var preview_camera_pitch: float = 0.32
var preview_camera_distance: float = 104.0
var preview_camera_focus: Vector3 = Vector3(0.0, 5.0, 0.0)
var preview_camera_move_speed: float = 25.0
var preview_camera_help: Label

func _ready() -> void:
	_build_environment()
	_build_ground_and_distant_city()
	_build_road()
	_build_sidewalks()
	_build_markings()
	_build_street_lights()
	_build_urban_details()
	_build_varied_buildings()
	_build_street_furniture()
	_build_parking_and_roadside_props()
	_build_crossing_accessibility()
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
	# Realtime shadow maps are intentionally disabled for the mobile preview.
	# This keeps the Compatibility renderer lighter on mid-range phones.
	sun.shadow_enabled = false
	add_child(sun)


func _build_ground_and_distant_city() -> void:
	# A continuous terrain base removes the isolated floating-street look.
	var terrain := MeshInstance3D.new()
	terrain.name = "DistrictTerrain"
	var terrain_mesh := PlaneMesh.new()
	terrain_mesh.size = Vector2(420.0, 420.0)
	terrain.mesh = terrain_mesh
	terrain.position.y = -0.145
	terrain.material_override = _mat(Color(0.27, 0.31, 0.27), 1.0)
	add_child(terrain)

	# Quiet paved plots and low-rise blocks create a believable urban edge.
	var plot_material := _mat(Color(0.36, 0.38, 0.35), 1.0)
	var wall_materials: Array[Material] = [
		_mat(Color(0.47, 0.49, 0.48), 0.94),
		_mat(Color(0.55, 0.51, 0.45), 0.94),
		_mat(Color(0.40, 0.45, 0.46), 0.94)
	]
	var roof_material := _mat(Color(0.22, 0.25, 0.26), 0.9)
	var distant_specs: Array[Vector3] = [
		Vector3(-78.0, 0.0, -142.0), Vector3(78.0, 0.0, -142.0),
		Vector3(-78.0, 0.0, -48.0), Vector3(78.0, 0.0, -48.0),
		Vector3(-78.0, 0.0, 48.0), Vector3(78.0, 0.0, 48.0),
		Vector3(-78.0, 0.0, 142.0), Vector3(78.0, 0.0, 142.0),
		Vector3(-145.0, 0.0, -82.0), Vector3(145.0, 0.0, 82.0)
	]
	for i in range(distant_specs.size()):
		var center := distant_specs[i]
		var width := 18.0 + float(i % 3) * 4.0
		var depth := 15.0 + float(i % 2) * 3.0
		var height := 10.0 + float(i % 4) * 3.2
		var plot := MeshInstance3D.new()
		plot.name = "DistantPlot_%02d" % i
		var plot_mesh := BoxMesh.new()
		plot_mesh.size = Vector3(width + 5.0, 0.10, depth + 5.0)
		plot.mesh = plot_mesh
		plot.position = Vector3(center.x, -0.075, center.z)
		plot.material_override = plot_material
		add_child(plot)
		var block := MeshInstance3D.new()
		block.name = "DistantBuilding_%02d" % i
		var block_mesh := BoxMesh.new()
		block_mesh.size = Vector3(width, height, depth)
		block.mesh = block_mesh
		block.position = Vector3(center.x, height * 0.5, center.z)
		block.material_override = wall_materials[i % wall_materials.size()]
		add_child(block)
		var roof := MeshInstance3D.new()
		roof.name = "DistantRoof_%02d" % i
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(width + 0.35, 0.22, depth + 0.35)
		roof.mesh = roof_mesh
		roof.position = Vector3(center.x, height + 0.11, center.z)
		roof.material_override = roof_material
		add_child(roof)

func _build_road() -> void:
	var asphalt := _mat(Color(0.105, 0.115, 0.12))
	_box(self, "AsphaltRoad", Vector3(14.0, 0.12, 220.0), Vector3(0.0, -0.06, 0.0), asphalt)
	for road_z in [-70.0, 0.0, 70.0]:
		_box(self, "CrossStreet_%s" % road_z, Vector3(110.0, 0.12, 12.0), Vector3(0.0, -0.055, road_z), asphalt)
	var verge := _mat(Color(0.24, 0.27, 0.27))
	_box(self, "RoadShoulderLeft", Vector3(1.0, 0.1, 220.0), Vector3(-7.5, -0.055, 0.0), verge)
	_box(self, "RoadShoulderRight", Vector3(1.0, 0.1, 220.0), Vector3(7.5, -0.055, 0.0), verge)

func _build_sidewalks() -> void:
	var concrete := _mat(Color(0.48, 0.49, 0.47))
	var curb := _mat(Color(0.66, 0.67, 0.64))
	var paving := _mat(Color(0.39, 0.41, 0.40))
	for side in [-1.0, 1.0]:
		_box(self, "Sidewalk_%s" % side, Vector3(5.0, 0.24, 220.0), Vector3(side * 10.0, 0.04, 0.0), concrete)
		_box(self, "PavingStrip_%s" % side, Vector3(2.8, 0.025, 220.0), Vector3(side * 10.0, 0.175, 0.0), paving)
		_box(self, "Curb_%s" % side, Vector3(0.22, 0.32, 220.0), Vector3(side * 7.95, 0.12, 0.0), curb)
		for road_z in [-70.0, 0.0, 70.0]:
			_box(self, "CrossSidewalk_%s_%s" % [side, road_z], Vector3(110.0, 0.22, 2.0), Vector3(0.0, 0.11, road_z + side * 7.0), concrete)

func _build_markings() -> void:
	var paint := _mat(Color(0.86, 0.86, 0.81), 0.75)
	for z in range(-104, 108, 8):
		_box(self, "CenterDash_%d" % z, Vector3(0.14, 0.012, 3.8), Vector3(0.0, 0.008, float(z)), paint)
	for side in [-1.0, 1.0]:
		_box(self, "EdgeLine_%s" % side, Vector3(0.11, 0.012, 220.0), Vector3(side * 6.55, 0.008, 0.0), paint)
	for road_z in [-70.0, 0.0, 70.0]:
		for x in range(-48, 52, 8):
			_box(self, "CrossDash_%s_%d" % [road_z, x], Vector3(3.8, 0.012, 0.14), Vector3(float(x), 0.008, road_z), paint)
		for side in [-1.0, 1.0]:
			_box(self, "CrossEdge_%s_%s" % [road_z, side], Vector3(110.0, 0.012, 0.11), Vector3(0.0, 0.008, road_z + side * 5.5), paint)
		for stripe in range(6):
			var stripe_x := -5.0 + float(stripe) * 2.0
			_box(self, "Crosswalk_%s_%d" % [road_z, stripe], Vector3(1.0, 0.018, 3.0), Vector3(stripe_x, 0.014, road_z - 8.0), paint)

func _build_street_lights() -> void:
	var pole_material := _mat(Color(0.12, 0.14, 0.15), 0.55)
	var lamp_material := _mat(Color(0.82, 0.78, 0.62), 0.35)
	for side in [-1.0, 1.0]:
		for z in [-95.0, -65.0, -35.0, 35.0, 65.0, 95.0]:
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
	preview_camera = Camera3D.new()
	preview_camera.name = "StreetPreviewCamera"
	preview_camera.fov = 55.0
	preview_camera.near = 0.1
	preview_camera.far = 450.0
	add_child(preview_camera)
	_refresh_preview_camera()
	preview_camera.current = true
	_build_camera_controls()


func _build_camera_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PreviewCameraControls"
	layer.layer = 20
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.065, 0.88)
	panel_style.border_color = Color(0.20, 0.72, 0.82, 0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)

	preview_camera_help = Label.new()
	preview_camera_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_camera_help.add_theme_color_override("font_color", Color(0.88, 0.94, 0.98))
	preview_camera_help.add_theme_font_size_override("font_size", 15)
	panel.add_child(preview_camera_help)
	_update_camera_help()


func _update_camera_help() -> void:
	if not is_instance_valid(preview_camera_help):
		return
	var mode_text := "چرخش ۳۶۰ درجه" if preview_camera_mode == 0 else ("دوربین آزاد" if preview_camera_mode == 1 else "نمای بالا")
	preview_camera_help.text = "دوربین بررسی شهر — " + mode_text + "\n" + \
		"۱: چرخش  |  ۲: حرکت آزاد  |  ۳: نمای بالا\n" + \
		"دکمه راست ماوس + حرکت: چرخش/نگاه  |  چرخ اسکرول: زوم\n" + \
		"W A S D: حرکت  |  Q / E: پایین و بالا  |  Home: بازنشانی"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_set_preview_camera_mode(0)
			KEY_2:
				_set_preview_camera_mode(1)
			KEY_3:
				_set_preview_camera_mode(2)
			KEY_HOME:
				_reset_preview_camera()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			preview_camera_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			preview_camera_distance = maxf(8.0, preview_camera_distance * 0.88)
			if preview_camera_mode == 1:
				preview_camera.position += -preview_camera.global_basis.z * 3.0
			else:
				_refresh_preview_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			preview_camera_distance = minf(220.0, preview_camera_distance * 1.14)
			if preview_camera_mode == 1:
				preview_camera.position += preview_camera.global_basis.z * 3.0
			else:
				_refresh_preview_camera()
	elif event is InputEventMouseMotion and preview_camera_dragging:
		preview_camera_yaw -= event.relative.x * 0.005
		preview_camera_pitch = clampf(preview_camera_pitch - event.relative.y * 0.005, -1.35, 1.35)
		if preview_camera_mode == 1:
			preview_camera.rotation = Vector3(preview_camera_pitch, preview_camera_yaw, 0.0)
		else:
			_refresh_preview_camera()


func _process(delta: float) -> void:
	if preview_camera_mode != 1 or not is_instance_valid(preview_camera):
		return
	var move := Vector3.ZERO
	var forward := -preview_camera.global_basis.z
	var right := preview_camera.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	if Input.is_key_pressed(KEY_W):
		move += forward
	if Input.is_key_pressed(KEY_S):
		move -= forward
	if Input.is_key_pressed(KEY_D):
		move += right
	if Input.is_key_pressed(KEY_A):
		move -= right
	if Input.is_key_pressed(KEY_E):
		move += Vector3.UP
	if Input.is_key_pressed(KEY_Q):
		move -= Vector3.UP
	if move.length_squared() > 0.001:
		preview_camera.position += move.normalized() * preview_camera_move_speed * delta


func _set_preview_camera_mode(mode: int) -> void:
	preview_camera_mode = clampi(mode, 0, 2)
	if preview_camera_mode == 0:
		preview_camera_yaw = 0.48
		preview_camera_pitch = 0.32
		preview_camera_distance = 104.0
		_refresh_preview_camera()
	elif preview_camera_mode == 2:
		_refresh_preview_camera()
	else:
		preview_camera_yaw = preview_camera.rotation.y
		preview_camera_pitch = preview_camera.rotation.x
	_update_camera_help()


func _refresh_preview_camera() -> void:
	if not is_instance_valid(preview_camera):
		return
	if preview_camera_mode == 2:
		preview_camera.position = preview_camera_focus + Vector3(0.0, preview_camera_distance, 0.0)
		preview_camera.look_at(preview_camera_focus, Vector3(0.0, 0.0, -1.0))
	else:
		var horizontal := cos(preview_camera_pitch) * preview_camera_distance
		var offset := Vector3(
			sin(preview_camera_yaw) * horizontal,
			sin(preview_camera_pitch) * preview_camera_distance,
			cos(preview_camera_yaw) * horizontal
		)
		preview_camera.position = preview_camera_focus + offset
		preview_camera.look_at(preview_camera_focus, Vector3.UP)


func _reset_preview_camera() -> void:
	preview_camera_mode = 0
	preview_camera_yaw = 0.48
	preview_camera_pitch = 0.32
	preview_camera_distance = 58.0
	preview_camera_dragging = false
	_refresh_preview_camera()
	_update_camera_help()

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

func _build_varied_buildings() -> void:
	# Eight varied buildings frame the three cross streets without repeating one facade.
	var rows := [-100.0, -35.0, 35.0, 100.0]
	var wall_colors := [
		Color(0.62, 0.61, 0.56), Color(0.48, 0.51, 0.52),
		Color(0.70, 0.68, 0.62), Color(0.39, 0.44, 0.46)
	]
	var glass_colors := [
		Color(0.075, 0.15, 0.19), Color(0.065, 0.13, 0.17),
		Color(0.055, 0.12, 0.16), Color(0.09, 0.17, 0.20)
	]
	for side in [-1.0, 1.0]:
		for i in range(rows.size()):
			var floors := 3 + (i % 3)
			var depth := 8.5 + float(i % 2) * 1.0
			var width := 15.0 + float((i + 1) % 3) * 1.5
			var building_name := "District_%s_Building_%02d" % ["West" if side < 0.0 else "East", i + 1]
			_create_facade_building(
				building_name,
				Vector3(side * 20.5, 0.0, rows[i]),
				depth, width, floors,
				wall_colors[i], glass_colors[i],
				i % 2 == 0, 1.0 if side < 0.0 else -1.0
			)

func _create_facade_building(building_name: String, center: Vector3, depth: float, width: float, floors: int, wall_color: Color, glass_color: Color, balconies: bool, front_direction: float = 1.0) -> void:
	var root := Node3D.new()
	root.name = building_name
	root.position = center
	add_child(root)

	var floor_height := 3.15
	var total_height := float(floors) * floor_height + 0.55
	var wall := _mat(wall_color, 0.92)
	var dark_trim := _mat(Color(0.19, 0.22, 0.23), 0.72)
	var glass := _mat(glass_color, 0.28)
	var frame := _mat(Color(0.30, 0.34, 0.35), 0.58)
	var balcony_floor := _mat(Color(0.53, 0.55, 0.54), 0.82)

	_box(root, "MainFacade", Vector3(depth, total_height, width), Vector3(0.0, total_height * 0.5, 0.0), wall)
	_box(root, "GroundPlinth", Vector3(depth + 0.12, 0.42, width + 0.12), Vector3(0.0, 0.21, 0.0), dark_trim)
	_box(root, "RoofParapet", Vector3(depth + 0.28, 0.48, width + 0.28), Vector3(0.0, total_height + 0.22, 0.0), dark_trim)

	# A narrow glazed shopfront anchors the building at street level.
	var front_x := front_direction * (depth * 0.5 + 0.045)
	# Recessed entrance and a slim canopy add street-level scale.
	_box(root, "EntranceDoor", Vector3(0.10, 1.82, 0.92), Vector3(front_x + front_direction * 0.012, 1.02, width * 0.08), dark_trim)
	_box(root, "EntranceGlass", Vector3(0.035, 1.48, 0.62), Vector3(front_x + front_direction * 0.075, 1.08, width * 0.08), glass)
	_box(root, "ShopCanopy", Vector3(0.92, 0.13, width * 0.92), Vector3(front_x + front_direction * 0.52, 2.62, 0.0), frame)
	_box(root, "FacadeSignBand", Vector3(0.10, 0.34, width * 0.94), Vector3(front_x + front_direction * 0.08, 2.78, 0.0), dark_trim)
	var window_x := front_x
	for bay in range(4):
		var z := -width * 0.36 + float(bay) * width * 0.24
		_box(root, "ShopGlass_%d" % bay, Vector3(0.07, 2.05, width * 0.19), Vector3(window_x, 1.48, z), glass)
		_box(root, "ShopMullion_%d" % bay, Vector3(0.12, 2.12, 0.07), Vector3(window_x + front_direction * 0.045, 1.48, z), frame)

	# Repeated upper-floor windows and selected balconies; shared materials keep draw cost modest.
	for floor in range(1, floors):
		var y := float(floor) * floor_height + 1.75
		for bay in range(4):
			var z := -width * 0.36 + float(bay) * width * 0.24
			_box(root, "Window_%d_%d" % [floor, bay], Vector3(0.075, 1.55, width * 0.16), Vector3(front_x, y, z), glass)
			_box(root, "WindowSill_%d_%d" % [floor, bay], Vector3(0.16, 0.10, width * 0.18), Vector3(front_x + front_direction * 0.045, y - 0.84, z), frame)
			if balconies and floor < floors - 1 and bay % 2 == 0:
				_box(root, "BalconySlab_%d_%d" % [floor, bay], Vector3(1.05, 0.13, width * 0.19), Vector3(front_x + front_direction * 0.48, y - 0.62, z), balcony_floor)
				_box(root, "BalconyRail_%d_%d" % [floor, bay], Vector3(0.07, 0.58, width * 0.19), Vector3(front_x + front_direction * 0.94, y - 0.25, z), frame)

	# Side facade windows add depth when the player approaches from either end.
	for floor in range(1, floors):
		var y := float(floor) * floor_height + 1.75
		for side in [-1.0, 1.0]:
			_box(root, "SideWindow_%d_%s" % [floor, side], Vector3(depth * 0.12, 1.35, 0.08), Vector3(side * depth * 0.22, y, -width * 0.5 - 0.045), glass)

	# Simple rooftop service core and ventilation units.
	_box(root, "RooftopCore", Vector3(depth * 0.42, 1.25, width * 0.30), Vector3(-depth * 0.18, total_height + 1.0, 0.0), wall)
	for i in range(2):
		_box(root, "VentUnit_%d" % i, Vector3(0.8, 0.55, 0.9), Vector3(depth * 0.18, total_height + 0.55, -width * 0.22 + float(i) * width * 0.44), dark_trim)

func _build_street_furniture() -> void:
	var trunk_material := _mat(Color(0.25, 0.19, 0.14), 1.0)
	var foliage_material := _mat(Color(0.19, 0.31, 0.23), 1.0)
	var bench_material := _mat(Color(0.28, 0.25, 0.20), 0.86)
	var metal_material := _mat(Color(0.16, 0.19, 0.20), 0.62)

	# Low-poly-count street trees: one trunk and one canopy mesh per tree.
	for side in [-1.0, 1.0]:
		for z in [-95.0, -45.0, 45.0, 95.0]:
			var trunk := MeshInstance3D.new()
			trunk.name = "StreetTreeTrunk"
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.16
			trunk_mesh.bottom_radius = 0.22
			trunk_mesh.height = 2.6
			trunk.mesh = trunk_mesh
			trunk.position = Vector3(side * 9.7, 1.3, z)
			trunk.material_override = trunk_material
			add_child(trunk)
			var canopy := MeshInstance3D.new()
			canopy.name = "StreetTreeCanopy"
			var canopy_mesh := SphereMesh.new()
			canopy_mesh.radius = 1.35
			canopy_mesh.height = 2.5
			canopy.mesh = canopy_mesh
			canopy.position = Vector3(side * 9.7, 3.1, z)
			canopy.material_override = foliage_material
			add_child(canopy)

	# One simple bench and a compact bus-stop marker, without animated or realtime effects.
	_box(self, "BenchSeat", Vector3(1.35, 0.12, 0.48), Vector3(-11.8, 0.62, 8.0), bench_material)
	_box(self, "BenchBack", Vector3(0.12, 0.62, 0.48), Vector3(-12.35, 0.96, 8.0), bench_material)
	_box(self, "BenchLegA", Vector3(0.10, 0.58, 0.10), Vector3(-11.35, 0.30, 7.82), metal_material)
	_box(self, "BenchLegB", Vector3(0.10, 0.58, 0.10), Vector3(-11.35, 0.30, 8.18), metal_material)
	_box(self, "BusStopPost", Vector3(0.10, 2.5, 0.10), Vector3(12.0, 1.25, -15.0), metal_material)
	_box(self, "BusStopSign", Vector3(0.12, 0.72, 0.52), Vector3(12.0, 2.55, -15.0), _mat(Color(0.12, 0.36, 0.42), 0.7))

func _build_parking_and_roadside_props() -> void:
	var line_material := _mat(Color(0.78, 0.79, 0.74), 0.85)
	var bollard_material := _mat(Color(0.22, 0.25, 0.25), 0.68)
	var bin_body_material := _mat(Color(0.20, 0.29, 0.29), 0.78)
	var car_paint_a := _mat(Color(0.66, 0.16, 0.12), 0.42)
	var car_paint_b := _mat(Color(0.16, 0.23, 0.29), 0.4)
	var car_glass := _mat(Color(0.055, 0.10, 0.13), 0.22)
	var tire_material := _mat(Color(0.045, 0.05, 0.055), 0.96)

	# Two marked curbside parking spaces.
	for z in [-17.0, -8.0]:
		_box(self, "ParkingBaySideA_%s" % z, Vector3(0.09, 0.012, 7.0), Vector3(-5.9, 0.012, z), line_material)
		_box(self, "ParkingBaySideB_%s" % z, Vector3(0.09, 0.012, 7.0), Vector3(-2.0, 0.012, z), line_material)
		_box(self, "ParkingBayEnd_%s" % z, Vector3(3.9, 0.012, 0.09), Vector3(-3.95, 0.012, z - 3.5), line_material)

	# Simple static parked vehicles are built from a few shared-material meshes.
	_create_parked_car("ParkedSedan", Vector3(-3.95, 0.0, -17.0), car_paint_a, car_glass, tire_material)
	_create_parked_car("ParkedHatchback", Vector3(-3.95, 0.0, -8.0), car_paint_b, car_glass, tire_material)

	# Short protective bollards and a litter bin add human-scale street detail.
	for z in [-22.0, -19.5, 4.0, 6.5]:
		var bollard := MeshInstance3D.new()
		bollard.name = "SidewalkBollard"
		var bollard_mesh := CylinderMesh.new()
		bollard_mesh.top_radius = 0.075
		bollard_mesh.bottom_radius = 0.10
		bollard_mesh.height = 0.82
		bollard.mesh = bollard_mesh
		bollard.position = Vector3(-8.1, 0.41, z)
		bollard.material_override = bollard_material
		add_child(bollard)
	_box(self, "LitterBinBody", Vector3(0.48, 0.82, 0.48), Vector3(12.0, 0.59, 5.0), bin_body_material)
	_box(self, "LitterBinLid", Vector3(0.54, 0.10, 0.54), Vector3(12.0, 1.05, 5.0), bollard_material)

func _create_parked_car(car_name: String, origin: Vector3, paint: Material, glass: Material, tire: Material) -> void:
	var car := Node3D.new()
	car.name = car_name
	car.position = origin
	add_child(car)
	var trim := _mat(Color(0.035, 0.045, 0.052), 0.42)
	var chrome := _mat(Color(0.52, 0.60, 0.63), 0.22)
	var lamp := _mat(Color(0.82, 0.93, 1.0), 0.24)
	var red_lamp := _mat(Color(0.78, 0.055, 0.035), 0.28)
	_box(car, "LowerBody", Vector3(1.86, 0.48, 3.82), Vector3(0.0, 0.48, 0.0), paint)
	_box(car, "Hood", Vector3(1.76, 0.22, 1.12), Vector3(0.0, 0.76, -1.22), paint)
	_box(car, "RearDeck", Vector3(1.72, 0.20, 0.72), Vector3(0.0, 0.74, 1.47), paint)
	_box(car, "Roof", Vector3(1.46, 0.14, 1.30), Vector3(0.0, 1.45, -0.04), paint)
	_box(car, "CabinGlasshouse", Vector3(1.50, 0.58, 1.92), Vector3(0.0, 1.10, -0.02), glass)
	var windshield := _box(car, "FrontWindshield", Vector3(1.37, 0.50, 0.07), Vector3(0.0, 1.10, -1.00), glass)
	windshield.rotation_degrees.x = -24.0
	var rear_glass := _box(car, "RearWindshield", Vector3(1.34, 0.46, 0.07), Vector3(0.0, 1.10, 0.99), glass)
	rear_glass.rotation_degrees.x = 24.0
	for side in [-1.0, 1.0]:
		_box(car, "SideWindow_%s" % side, Vector3(0.06, 0.42, 1.30), Vector3(side * 0.77, 1.13, -0.02), glass)
		_box(car, "DoorSill_%s" % side, Vector3(0.09, 0.20, 2.25), Vector3(side * 0.94, 0.48, 0.08), trim)
		_box(car, "Mirror_%s" % side, Vector3(0.18, 0.12, 0.20), Vector3(side * 0.98, 1.13, -0.78), paint)
		_box(car, "DoorHandle_%s" % side, Vector3(0.035, 0.05, 0.30), Vector3(side * 0.975, 0.80, 0.35), chrome)
		_box(car, "Headlamp_%s" % side, Vector3(0.42, 0.14, 0.06), Vector3(side * 0.62, 0.72, -1.96), lamp)
		_box(car, "TailLamp_%s" % side, Vector3(0.40, 0.14, 0.06), Vector3(side * 0.63, 0.70, 1.96), red_lamp)
	_box(car, "FrontBumper", Vector3(1.90, 0.18, 0.16), Vector3(0.0, 0.34, -1.98), trim)
	_box(car, "RearBumper", Vector3(1.88, 0.18, 0.16), Vector3(0.0, 0.34, 1.98), trim)
	_box(car, "FrontGrille", Vector3(0.72, 0.20, 0.045), Vector3(0.0, 0.58, -2.00), trim)
	_box(car, "GrilleTrim", Vector3(0.48, 0.035, 0.025), Vector3(0.0, 0.59, -2.03), chrome)
	for side in [-1.0, 1.0]:
		for z in [-1.24, 1.24]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Wheel"
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.35
			wheel_mesh.bottom_radius = 0.35
			wheel_mesh.height = 0.23
			wheel_mesh.radial_segments = 20
			wheel.mesh = wheel_mesh
			wheel.rotation_degrees.z = 90.0
			wheel.position = Vector3(side * 0.94, 0.40, z)
			wheel.material_override = tire
			car.add_child(wheel)
			var rim_instance := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.23
			rim_mesh.bottom_radius = 0.23
			rim_mesh.height = 0.24
			rim_mesh.radial_segments = 20
			rim_instance.mesh = rim_mesh
			rim_instance.rotation_degrees.z = 90.0
			rim_instance.position = wheel.position
			rim_instance.material_override = chrome
			car.add_child(rim_instance)

func _build_crossing_accessibility() -> void:
	var ramp_material := _mat(Color(0.57, 0.57, 0.53), 0.95)
	var tactile_material := _mat(Color(0.72, 0.62, 0.36), 0.9)
	var pole_material := _mat(Color(0.12, 0.15, 0.16), 0.62)
	var sign_material := _mat(Color(0.12, 0.34, 0.38), 0.58)

	# Low-profile curb ramps connect both sidewalks to the marked crossing.
	for side in [-1.0, 1.0]:
		var ramp := _box(self, "CrossingCurbRamp_%s" % side, Vector3(1.15, 0.09, 4.6), Vector3(side * 8.45, 0.15, 25.0), ramp_material)
		ramp.rotation_degrees.z = side * -4.0
		_box(self, "TactilePaving_%s" % side, Vector3(1.0, 0.025, 1.15), Vector3(side * 9.65, 0.205, 25.0), tactile_material)

		# Static pedestrian signal housings: no real-time light nodes or animation.
		var signal_pole := MeshInstance3D.new()
		signal_pole.name = "PedestrianSignalPole"
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.055
		pole_mesh.bottom_radius = 0.075
		pole_mesh.height = 2.8
		signal_pole.mesh = pole_mesh
		signal_pole.position = Vector3(side * 8.9, 1.4, 22.2)
		signal_pole.material_override = pole_material
		add_child(signal_pole)
		_box(self, "PedestrianSignalHousing_%s" % side, Vector3(0.32, 0.52, 0.20), Vector3(side * 8.9, 2.72, 22.2), pole_material)
		_box(self, "PedestrianSignalFace_%s" % side, Vector3(0.025, 0.34, 0.24), Vector3(side * 8.72, 2.72, 22.2), sign_material)

	# A compact street-name plate on the sidewalk corner.
	_box(self, "StreetNamePlate", Vector3(0.10, 0.34, 1.15), Vector3(12.0, 3.0, 25.0), sign_material)
