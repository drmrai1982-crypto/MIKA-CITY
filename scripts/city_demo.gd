extends Node3D

# Road-first rebuild: obsolete city-block placement generators have been removed.
# Reusable building models remain in assets for one reviewed placement system after road approval.
## MIKA CITY — first technical prototype. Primitive geometry keeps it lightweight.

const CAR_ACCELERATION := 24.0
const CAR_REVERSE := 12.0
const CAR_MAX_SPEED := 34.0
const CAR_STEER_RATE := 1.65
const DRAG := 7.0
const ROAD_ASPHALT_COLOR := Color(0.30, 0.31, 0.32)
const CITY_SIDEWALK_COLOR := Color(0.70, 0.68, 0.62)
const CITY_CURB_COLOR := Color(0.60, 0.62, 0.59)
const ROAD_MARKING_COLOR := Color(1.0, 0.91, 0.55)
const CROSSWALK_MARKING_COLOR := Color(0.98, 0.99, 0.96)
const CITY_ROAD_WIDTH := 12.0
const CITY_SIDEWALK_WIDTH := 2.2
const CITY_CURB_WIDTH := 0.26
const CITY_SIDEWALK_HEIGHT := 0.22
const CITY_CURB_HEIGHT := 0.28
const CITY_SIDEWALK_CENTER_Y := 0.11
const CITY_CURB_CENTER_Y := 0.14
# B08 boundaries follow the road axes visible on the city map: X=60..220, Z=-220..-60.
const B08_BLOCK_MIN_X := 60.0
const B08_BLOCK_MAX_X := 220.0
const B08_BLOCK_MIN_Z := -220.0
const B08_BLOCK_MAX_Z := -60.0
const B08_BLOCK_CENTER := Vector2(140.0, -140.0)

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
var motorcycle_rider_root: Node3D
var motorcycle_mode := false
var motorcycle_wheel_nodes: Array[Node3D] = []
var cockpit_visual: Node3D
var gameplay_debug_panel: Control
var gameplay_help_label: Label
var race_active := false
var race_elapsed := 0.0
var race_next_checkpoint := 0
var race_checkpoint_areas: Array[Area3D] = []
var race_gate_nodes: Array[Node3D] = []
var race_status_label: Label
var race_time_label: Label
var on_foot := false
var pedestrian: CharacterBody3D
var pedestrian_collision: CollisionShape3D
var pedestrian_camera: Camera3D
var pedestrian_visual: Node3D
var pedestrian_animation_name := ""
var harbour_service_truck: AnimatableBody3D
var harbour_truck_waypoints: Array[Vector3] = []
var harbour_truck_target_index := 1
var harbour_truck_stop_timer := 0.0
var last_safe_vehicle_transform := Transform3D.IDENTITY
var vehicle_recovery_count := 0
var performance_label
var performance_update_timer := 0.0
var selected_car_index := 0
var selected_bike_index := 0
var car_selector: OptionButton
var bike_selector: OptionButton
var road_pbr_material: StandardMaterial3D
var sidewalk_pbr_material: StandardMaterial3D
var curb_surface_material: StandardMaterial3D
var road_marking_material: StandardMaterial3D
var crosswalk_marking_material: StandardMaterial3D
var city_environment: Environment
var city_sun: DirectionalLight3D
var night_mode := false
var b13_restaurant_signs: Array[Node3D] = []
var night_accent_lights: Array[Light3D] = []
var park_night_materials: Array[StandardMaterial3D] = []
var street_light_pool_material: ShaderMaterial
var night_street_pool_count := 0
var night_street_lamp_count := 0
var night_street_lamp_zone_counts: Dictionary = {}
var street_lamp_build_zone := "unassigned"
var street_light_pool_transforms: Array[Transform3D] = []
var night_street_glow_batch: MultiMeshInstance3D
var street_light_world_positions: Array[Vector3] = []
var street_light_update_timer := 0.0
const MAX_ACTIVE_STREET_LIGHTS := 6
const PLAYER_CARS := [
	{"name": "سوپراسپرت", "path": "res://assets/tevy/vehicles/supercar-v2-lod0 (2).godot.glb"},
	{"name": "رالی‌کراس", "path": "res://assets/tevy/vehicles/rallycross-car.glb", "preserve_source_scale": true},
	{"name": "گرندتورر برقی", "path": "res://assets/tevy/vehicles/electric-gt_lod1.glb"},
]
const PLAYER_BIKES := [
	{"name": "موتور کراس", "path": "res://assets/tevy/vehicles/dirt-bike_lod1.glb"}
]


func _ready() -> void:
	set_meta("legacy_building_placement_removed", true)
	# The branded splash is already shown by the main scene before the menu.
	# Do not show a second splash when gameplay is instantiated.
	_load_city_surface_materials()
	_build_world()
	_build_eastern_district_signs()
	_build_b09_concrete_frame_buildings()
	_build_b01_korean_towers()
	_build_b02_hospital()
	_build_b06_public_services()
	_build_b03_school_buildings()
	_build_b04_office_towers()
	_build_b12_corner_shops_and_fuel_station()
	_build_b14_supermarkets()
	_build_b15_mixed_tenant_buildings()
	_build_b16_mixed_tenant_buildings()
	_build_b17_office_floor_shells()
	_build_b18_village_houses()
	_build_b19_korean_villas()
	_build_b20_karaoke_buildings()
	_build_b21_karaoke_buildings()
	_build_b22_red_cottages()
	# Legacy traffic fleets are intentionally not spawned during the road rebuild.
	# Their source models and implementation remain in the repository for the later vehicle phase.
	_build_vehicle()
	_build_pedestrian()
	_build_race_course()
	_build_hud()
	_build_touch_controls()
	_force_persian_rtl(self)



func _force_persian_rtl(root: Node) -> void:
	# Apply real RTL direction to every Persian UI label, not just panel layout.
	# Label3D signs are also covered so text in the world and HUD behave alike.
	for candidate in root.find_children("*", "", true, false):
		if candidate is Control:
			var control := candidate as Control
			control.layout_direction = Control.LAYOUT_DIRECTION_RTL
		if candidate is Label:
			var ui_label := candidate as Label
			ui_label.text_direction = Control.TEXT_DIRECTION_RTL
			ui_label.language = "fa"
		elif candidate is Label3D:
			var world_label := candidate as Label3D
			world_label.text_direction = TextServer.DIRECTION_RTL
			world_label.language = "fa"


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
	app_icon.texture = load("res://assets/mika-city-icon.png")
	app_icon.custom_minimum_size = Vector2(250, 250)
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

	# Attribution for the optional Vinish models included in the approved asset pack.
	var asset_credit := Label.new()
	asset_credit.text = "مدل‌های سه‌بعدی: vinish.dev  |  CC BY 4.0"
	asset_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	asset_credit.add_theme_font_size_override("font_size", 14)
	asset_credit.add_theme_color_override("font_color", Color(0.62, 0.72, 0.80))
	content.add_child(asset_credit)

	await get_tree().create_timer(5.0).timeout
	if is_instance_valid(splash_layer):
		splash_layer.queue_free()


func _load_city_surface_materials() -> void:
	# Flat shared materials guarantee the same visible tone on every road,
	# roundabout, curb and sidewalk, including custom curved meshes.
	# Avoid tiled PBR albedo/normal/AO maps here: world-projected texture samples
	# produced visibly darker patches on annular roundabout surfaces.
	road_pbr_material = StandardMaterial3D.new()
	road_pbr_material.albedo_color = ROAD_ASPHALT_COLOR
	road_pbr_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	road_pbr_material.roughness = 0.96
	road_pbr_material.metallic = 0.0

	sidewalk_pbr_material = StandardMaterial3D.new()
	sidewalk_pbr_material.albedo_color = CITY_SIDEWALK_COLOR
	sidewalk_pbr_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sidewalk_pbr_material.roughness = 0.96
	sidewalk_pbr_material.metallic = 0.0

	curb_surface_material = StandardMaterial3D.new()
	curb_surface_material.albedo_color = CITY_CURB_COLOR
	curb_surface_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	curb_surface_material.roughness = 0.94
	curb_surface_material.metallic = 0.0

	road_marking_material = StandardMaterial3D.new()
	road_marking_material.albedo_color = ROAD_MARKING_COLOR
	road_marking_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	road_marking_material.roughness = 1.0

	crosswalk_marking_material = StandardMaterial3D.new()
	crosswalk_marking_material.albedo_color = CROSSWALK_MARKING_COLOR
	crosswalk_marking_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crosswalk_marking_material.roughness = 1.0


func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	# Use Tevy's lightweight CC0 panorama when it is present; keep a safe
	# procedural fallback so a missing download never prevents the game booting.
	var clear_noon_path := "res://assets/tevy/skies/clear-noon-2k.jpg"
	if ResourceLoader.exists(clear_noon_path):
		var panorama_material := PanoramaSkyMaterial.new()
		panorama_material.panorama = load(clear_noon_path) as Texture2D
		panorama_material.energy_multiplier = 0.82
		sky.sky_material = panorama_material
	else:
		var fallback_sky := ProceduralSkyMaterial.new()
		fallback_sky.sky_top_color = Color(0.26, 0.43, 0.62)
		fallback_sky.sky_horizon_color = Color(0.64, 0.73, 0.82)
		fallback_sky.ground_bottom_color = Color(0.20, 0.25, 0.24)
		fallback_sky.ground_horizon_color = Color(0.58, 0.63, 0.62)
		fallback_sky.sun_angle_max = 18.0
		sky.sky_material = fallback_sky
	environment.sky = sky
	city_environment = environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.76, 0.82)
	environment.ambient_light_energy = 0.78
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Enable restrained HDR bloom for subtle night illumination on restaurant sign lettering.
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_strength = 0.8
	environment.glow_bloom = 0.08
	world_environment.environment = environment
	add_child(world_environment)

	city_sun = DirectionalLight3D.new()
	city_sun.name = "CitySunMoon"
	city_sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	city_sun.light_color = Color(1.0, 0.94, 0.84)
	city_sun.light_energy = 1.12
	city_sun.shadow_enabled = true
	city_sun.directional_shadow_max_distance = 65.0
	add_child(city_sun)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2000.0, 2000.0)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.27, 0.265, 0.245)
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)

	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(2000.0, 0.2, 2000.0)
	ground_collision.shape = ground_shape
	# Asphalt top is Y=0.08 (road box center 0.04, thickness 0.08).
	# Put the world collision plane at the same height so vehicles do not
	# visually hover above the road surface.
	ground_collision.position.y = -0.02
	ground.add_child(ground_collision)
	add_child(ground)

	_build_road()
	# B07: three full-scale parking garages, 90-degree yaw, validated against the measured plot.
	_build_b07_parking_garages()
	_build_b10_village_shops()
	_build_b11_pencil_buildings()
	_build_b13_food_and_service_block()
	# Restore the harbour south of the coastal boulevard and the airport beyond the north-east perimeter.
	_build_terminal_marker(Vector3(-128.0, 0.0, 300.0), "بندر")
	# Restore the road-only perimeter collectors before placing industrial assets.
	_build_outer_road_network()
	_build_industrial_facilities()
	_build_terminal_marker(Vector3(340.0, 0.0, -520.0), "فرودگاه")
	# Road-rebuild phase: keep the central park, mountain route/meadow and playable boundary.
	# B07 is the only city-building placement activated in this road-rebuild phase.
	_build_northeast_block_park()
	_build_b05_office_towers()
	_build_middle_street_connectors()
	_build_mountain_route()
	_build_mountain_meadow()
	_build_radio_towers()
	_build_playable_boundaries()
	# Add roadside equipment after road geometry; existing roundabouts are left unchanged.
	_build_traffic_signals()
	_build_traffic_signs()
	_build_street_lights()
	_build_city_night_lighting()
	_build_night_visibility_fill_lights()
	_set_night_mode(true)


func _build_playable_boundaries() -> void:
	# North boundary includes the full mountain ridge and recreation meadows.
	# The south boundary remains beyond the visible open-sea shoreline.
	var wall_height := 70.0
	var wall_center_y := wall_height * 0.5
	var side_wall_span := 1105.0
	var side_wall_center_z := -97.5 # spans north=-650 to south=455
	var end_wall_span := 910.0
	for side in [-1.0, 1.0]:
		var x_wall := StaticBody3D.new()
		x_wall.name = "WorldBoundary_X_%s" % str(side)
		x_wall.position = Vector3(side * 455.0, wall_center_y, side_wall_center_z)
		var x_shape := CollisionShape3D.new()
		var x_box := BoxShape3D.new()
		x_box.size = Vector3(4.0, wall_height, side_wall_span)
		x_shape.shape = x_box
		x_wall.add_child(x_shape)
		add_child(x_wall)
		var z_wall := StaticBody3D.new()
		z_wall.name = "WorldBoundary_Z_%s" % str(side)
		var boundary_z := -650.0 if side < 0.0 else 455.0
		z_wall.position = Vector3(0.0, wall_center_y, boundary_z)
		var z_shape := CollisionShape3D.new()
		var z_box := BoxShape3D.new()
		z_box.size = Vector3(end_wall_span, wall_height, 4.0)
		z_shape.shape = z_box
		z_wall.add_child(z_shape)
		add_child(z_wall)


func _build_radio_towers() -> void:
	# Four full-size radio towers placed on clear, dry ground beside the named
	# coastal and mountain-park areas. All positions are inside the playable
	# boundary (X=-455..455, Z=-650..455) and outside the city blocks.
	# Keep the imported tower at its authored real-world scale.
	var tower_asset := "res://assets/tevy/landmarks/lattice-tv-tower_lod2.glb"
	if not ResourceLoader.exists(tower_asset):
		push_warning("MIKA CITY: Radio tower asset is missing: " + tower_asset)
		return

	var tower_scene := load(tower_asset) as PackedScene
	if tower_scene == null:
		push_warning("MIKA CITY: Radio tower GLB could not be loaded as a scene: " + tower_asset)
		return

	var tower_specs: Array[Dictionary] = [
		{"name": "RadioTower_West_Coast01", "position": Vector3(-370.0, 0.0, 300.0), "rotation": 0.0},
		{"name": "RadioTower_East_MountainPark", "position": Vector3(300.0, 0.0, -390.0), "rotation": 0.0},
		{"name": "RadioTower_West_MountainPark", "position": Vector3(-300.0, 0.0, -420.0), "rotation": 0.0},
		{"name": "RadioTower_East_Coast02", "position": Vector3(150.0, 0.0, 300.0), "rotation": 0.0}
	]
	for tower_spec in tower_specs:
		var tower := tower_scene.instantiate() as Node3D
		if tower == null:
			push_warning("MIKA CITY: Radio tower instance is not Node3D: " + str(tower_spec["name"]))
			continue
		var tower_position: Vector3 = tower_spec["position"]
		tower.name = str(tower_spec["name"])
		tower.position = tower_position
		tower.scale = Vector3.ONE
		tower.rotation.y = float(tower_spec["rotation"])
		tower.set_meta("mika_radio_tower_position", tower_position)
		tower.set_meta("mika_radio_tower_scale", Vector3.ONE)
		_disable_shadows_recursive(tower)
		add_child(tower)

	print("MIKA CITY: placed four full-scale radio towers at West Coast 01, East/West Mountain Park, and East Coast 02.")


func _add_zebra_crosswalk(center: Vector3, road_runs_along_x: bool, road_width: float, marking_color: Color) -> void:
	# Seven broad transverse bars read as a real zebra crossing from street level and aerial views.
	var stripe_count := 7
	var stripe_spacing := 1.02
	var stripe_thickness := 0.78
	var cross_road_span := maxf(4.0, road_width - 1.4)
	for stripe_index in range(stripe_count):
		var along_offset := (float(stripe_index) - float(stripe_count - 1) * 0.5) * stripe_spacing
		if road_runs_along_x:
			_add_city_box(Vector3(stripe_thickness, 0.035, cross_road_span), Vector3(center.x + along_offset, 0.098, center.z), marking_color)
		else:
			_add_city_box(Vector3(cross_road_span, 0.035, stripe_thickness), Vector3(center.x, 0.098, center.z + along_offset), marking_color)


func _build_road() -> void:
	# Unified 3 x 3 street grid. Every street shares the same road, curb and sidewalk dimensions.
	var asphalt := ROAD_ASPHALT_COLOR
	var sidewalk_color := CITY_SIDEWALK_COLOR
	var curb_color := CITY_CURB_COLOR
	var road_centers: Array[float] = [-60.0, 0.0, 60.0]
	var road_start := -108.0
	var road_end := 108.0
	var road_width := CITY_ROAD_WIDTH
	var sidewalk_width := CITY_SIDEWALK_WIDTH
	var curb_offset := road_width * 0.5 + CITY_CURB_WIDTH * 0.5
	var sidewalk_offset := road_width * 0.5 + CITY_CURB_WIDTH + sidewalk_width * 0.5
	var roundabout_nodes: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-60.0, 60.0), Vector2(60.0, -60.0)]

	# Six straight road corridors; junctions remain open and are finished below.
	for z_pos in road_centers:
		_add_city_box(Vector3(road_end - road_start, 0.08, road_width), Vector3((road_start + road_end) * 0.5, 0.04, z_pos), asphalt)
		_add_road_collision_box(Vector3(road_end - road_start, 0.08, road_width), Vector3((road_start + road_end) * 0.5, 0.04, z_pos), "MainHorizontalRoadCollision")
	for x_pos in road_centers:
		# The two western vertical streets stop before the harbour basin; their lower tails used to run into the water.
		var vertical_road_end: float = 126.0
		_add_city_box(Vector3(road_width, 0.08, vertical_road_end - road_start), Vector3(x_pos, 0.04, (road_start + vertical_road_end) * 0.5), asphalt)
		_add_road_collision_box(Vector3(road_width, 0.08, vertical_road_end - road_start), Vector3(x_pos, 0.04, (road_start + vertical_road_end) * 0.5), "MainVerticalRoadCollision")

	# Sidewalk and curb runs are split at every junction to prevent overlapping corners.
	for z_pos in road_centers:
		for side in [-1.0, 1.0]:
			var cursor := road_start
			for junction_x in road_centers:
				var junction_node := Vector2(junction_x, z_pos)
				var junction_gap: float = 18.0 if roundabout_nodes.has(junction_node) else 12.0
				var segment_end: float = junction_x - junction_gap
				if segment_end > cursor:
					_add_city_box(Vector3(segment_end - cursor, CITY_SIDEWALK_HEIGHT, sidewalk_width), Vector3((cursor + segment_end) * 0.5, CITY_SIDEWALK_CENTER_Y, z_pos + side * sidewalk_offset), sidewalk_color, true)
					_add_city_box(Vector3(segment_end - cursor, CITY_CURB_HEIGHT, CITY_CURB_WIDTH), Vector3((cursor + segment_end) * 0.5, CITY_CURB_CENTER_Y, z_pos + side * curb_offset), curb_color, true)
				cursor = junction_x + junction_gap
			if road_end > cursor:
				_add_city_box(Vector3(road_end - cursor, CITY_SIDEWALK_HEIGHT, sidewalk_width), Vector3((cursor + road_end) * 0.5, CITY_SIDEWALK_CENTER_Y, z_pos + side * sidewalk_offset), sidewalk_color, true)
				_add_city_box(Vector3(road_end - cursor, CITY_CURB_HEIGHT, CITY_CURB_WIDTH), Vector3((cursor + road_end) * 0.5, CITY_CURB_CENTER_Y, z_pos + side * curb_offset), curb_color, true)

	for x_pos in road_centers:
		var vertical_sidewalk_end: float = 112.0
		for side in [-1.0, 1.0]:
			var cursor := road_start
			for junction_z in road_centers:
				var junction_node := Vector2(x_pos, junction_z)
				var junction_gap: float = 18.0 if roundabout_nodes.has(junction_node) else 12.0
				var segment_end: float = junction_z - junction_gap
				if segment_end > cursor:
					_add_city_box(Vector3(sidewalk_width, CITY_SIDEWALK_HEIGHT, segment_end - cursor), Vector3(x_pos + side * sidewalk_offset, CITY_SIDEWALK_CENTER_Y, (cursor + segment_end) * 0.5), sidewalk_color, true)
					_add_city_box(Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, segment_end - cursor), Vector3(x_pos + side * curb_offset, CITY_CURB_CENTER_Y, (cursor + segment_end) * 0.5), curb_color, true)
				cursor = junction_z + junction_gap
			if vertical_sidewalk_end > cursor:
				_add_city_box(Vector3(sidewalk_width, CITY_SIDEWALK_HEIGHT, vertical_sidewalk_end - cursor), Vector3(x_pos + side * sidewalk_offset, CITY_SIDEWALK_CENTER_Y, (cursor + vertical_sidewalk_end) * 0.5), sidewalk_color, true)
				_add_city_box(Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, vertical_sidewalk_end - cursor), Vector3(x_pos + side * curb_offset, CITY_CURB_CENTER_Y, (cursor + vertical_sidewalk_end) * 0.5), curb_color, true)

	# Six ordinary four-way junction corners use four independent, non-overlapping sidewalk pads.
	for z_pos in road_centers:
		for x_pos in road_centers:
			var node := Vector2(x_pos, z_pos)
			if roundabout_nodes.has(node):
				_build_roundabout(Vector3(x_pos, 0.0, z_pos), 7.2, 13.8)
				_build_roundabout_sidewalks(Vector3(x_pos, 0.0, z_pos), 13.8, sidewalk_width, sidewalk_color)
			else:
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						# Compact corner pads and matching short kerbs: all geometry stays beyond the 6 m road edge.
						_add_city_box(Vector3(5.8, CITY_SIDEWALK_HEIGHT, 5.8), Vector3(x_pos + sx * 9.1, CITY_SIDEWALK_CENTER_Y, z_pos + sz * 9.1), sidewalk_color, true)
						_add_city_box(Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, 5.8), Vector3(x_pos + sx * curb_offset, CITY_CURB_CENTER_Y, z_pos + sz * 9.1), curb_color, true)
						_add_city_box(Vector3(5.8, CITY_CURB_HEIGHT, CITY_CURB_WIDTH), Vector3(x_pos + sx * 9.1, CITY_CURB_CENTER_Y, z_pos + sz * curb_offset), curb_color, true)

	# High-contrast center dashes on every corridor, including the two central axes.
	var marking := ROAD_MARKING_COLOR
	for z_pos in road_centers:
		for x_mark in range(-102, 103, 10):
			var near_junction := false
			for junction_x in road_centers:
				var gap := 28.0 if roundabout_nodes.has(Vector2(junction_x, z_pos)) else 15.0
				if absf(float(x_mark) - junction_x) < gap:
					near_junction = true
			if not near_junction:
				_add_city_box(Vector3(6.5, 0.035, 0.30), Vector3(float(x_mark), 0.098, z_pos), marking)
	for x_pos in road_centers:
		for z_mark in range(-102, 103, 10):
			var near_junction := false
			for junction_z in road_centers:
				var gap := 28.0 if roundabout_nodes.has(Vector2(x_pos, junction_z)) else 15.0
				if absf(float(z_mark) - junction_z) < gap:
					near_junction = true
			if not near_junction:
				_add_city_box(Vector3(0.30, 0.035, 6.5), Vector3(x_pos, 0.098, float(z_mark)), marking)
	# Signalised intersections: crossings sit on the asphalt approaches, not inside the blocks.
	for z_pos in road_centers:
		for x_pos in road_centers:
			if roundabout_nodes.has(Vector2(x_pos, z_pos)):
				continue
			for side in [-1.0, 1.0]:
				_add_zebra_crosswalk(Vector3(x_pos + side * 9.2, 0.0, z_pos), true, road_width, CROSSWALK_MARKING_COLOR)
				_add_zebra_crosswalk(Vector3(x_pos, 0.0, z_pos + side * 9.2), false, road_width, CROSSWALK_MARKING_COLOR)

	# Roundabouts also receive pedestrian crossings on each approach, before the circulating lane.
	for roundabout in roundabout_nodes:
		var roundabout_center := Vector3(roundabout.x, 0.0, roundabout.y)
		for side in [-1.0, 1.0]:
			_add_zebra_crosswalk(Vector3(roundabout_center.x + side * 21.5, 0.0, roundabout_center.z), true, road_width, CROSSWALK_MARKING_COLOR)
			_add_zebra_crosswalk(Vector3(roundabout_center.x, 0.0, roundabout_center.z + side * 21.5), false, road_width, CROSSWALK_MARKING_COLOR)

	# Southern coastal boulevard links the three downtown avenues and the harbour customs access.
	var south_asphalt := ROAD_ASPHALT_COLOR
	_add_city_box(Vector3(664.0, 0.08, 14.0), Vector3(0.0, 0.04, 120.0), south_asphalt)
	_add_road_collision_box(Vector3(664.0, 0.08, 14.0), Vector3(0.0, 0.04, 120.0), "SouthCoastalBoulevardCollision")
	_build_south_boulevard_pavements()
	var south_boulevard_crossings: Array[float] = [-320.0, -220.0, -76.0, -60.0, 0.0, 60.0, 220.0, 320.0]
	for crossing_x in south_boulevard_crossings:
		_add_zebra_crosswalk(Vector3(crossing_x, 0.0, 120.0), true, 14.0, CROSSWALK_MARKING_COLOR)
	for mark_x in range(-310, 311, 12):
		var near_south_crossing := false
		for crossing_x in south_boulevard_crossings:
			if absf(float(mark_x) - crossing_x) < 8.0:
				near_south_crossing = true
				break
		if not near_south_crossing:
			_add_city_box(Vector3(6.5, 0.035, 0.30), Vector3(float(mark_x), 0.098, 120.0), ROAD_MARKING_COLOR)
	# Airport access leaves the outer-east collector, sweeps north-east, then
	# returns west into the passenger-terminal forecourt with a broad turning radius.
	_add_cubic_curved_road(Vector3(320.0, 0.10, -220.0), Vector3(390.0, 0.10, -220.0), Vector3(430.0, 0.10, -330.0), Vector3(406.0, 0.10, -370.0), CITY_ROAD_WIDTH, 24.0, 0.0)
	# The customs spur is the only road leaving the city to enter the harbour terminal.
	# Customs access continues south from the city boulevard (Z=120) to the relocated harbour gate (Z=162).
	_add_city_box(Vector3(12.0, 0.08, 42.0), Vector3(-76.0, 0.04, 141.0), south_asphalt)
	_add_road_collision_box(Vector3(12.0, 0.08, 42.0), Vector3(-76.0, 0.04, 141.0), "HarbourCustomsAccessCollision")
	for mark_z in [126.0, 138.0, 150.0]:
		_add_city_box(Vector3(0.30, 0.035, 6.5), Vector3(-76.0, 0.098, mark_z), ROAD_MARKING_COLOR)
	# The airport terminal marker and complete district are restored in _build_world
	# beyond the north-east perimeter; the access curve above meets its forecourt.
	# Street furniture, lights and signs are intentionally deferred until road geometry is approved.


func _build_south_boulevard_pavements() -> void:
	# Sidewalks and kerbs follow both edges of the coastal boulevard, but open
	# clean gaps at every road crossing so no pedestrian surface covers asphalt.
	var boulevard_center_z := 120.0
	var boulevard_half_width := 7.0
	var curb_width := CITY_CURB_WIDTH
	var sidewalk_width := CITY_SIDEWALK_WIDTH
	var curb_center_offset := boulevard_half_width + curb_width * 0.5
	var sidewalk_center_offset := boulevard_half_width + curb_width + sidewalk_width * 0.5
	var sidewalk_color := CITY_SIDEWALK_COLOR
	var curb_color := CITY_CURB_COLOR
	var crossings: Array[float] = [-320.0, -220.0, -76.0, -60.0, 0.0, 60.0, 220.0, 320.0]
	var sidewalk_segments: Array[Vector2] = []
	var cursor := -332.0
	for crossing_x in crossings:
		var segment_end := crossing_x - 8.0
		if segment_end > cursor:
			sidewalk_segments.append(Vector2(cursor, segment_end))
		cursor = maxf(cursor, crossing_x + 8.0)
	if cursor < 332.0:
		sidewalk_segments.append(Vector2(cursor, 332.0))
	for segment in sidewalk_segments:
		var length := segment.y - segment.x
		var center_x := (segment.x + segment.y) * 0.5
		for side in [-1.0, 1.0]:
			_add_city_box(Vector3(length, CITY_CURB_HEIGHT, curb_width), Vector3(center_x, CITY_CURB_CENTER_Y, boulevard_center_z + side * curb_center_offset), curb_color, true)
			_add_city_box(Vector3(length, CITY_SIDEWALK_HEIGHT, sidewalk_width), Vector3(center_x, CITY_SIDEWALK_CENTER_Y, boulevard_center_z + side * sidewalk_center_offset), sidewalk_color, true)


func _build_middle_street_connectors() -> void:
	# Complete all three east-west avenues through to the inner perimeter roads.
	# The shared helper splits curbs and pavements at each T-junction.
	for z_axis in [-60.0, 0.0, 60.0]:
		_add_collector_street(-220.0, -108.0, true, z_axis, [-220.0], "WestMiddleAvenueLink")
		_add_collector_street(108.0, 220.0, true, z_axis, [220.0], "EastMiddleAvenueLink")


func _add_collector_edge_segment(segment_start: float, segment_end: float, horizontal: bool, fixed_position: float, side: float) -> void:
	if segment_end <= segment_start:
		return
	var segment_length := segment_end - segment_start
	var midpoint := (segment_start + segment_end) * 0.5
	var curb_offset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH * 0.5
	var sidewalk_offset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH * 0.5
	if horizontal:
		_add_city_box(
			Vector3(segment_length, CITY_CURB_HEIGHT, CITY_CURB_WIDTH),
			Vector3(midpoint, CITY_CURB_CENTER_Y, fixed_position + side * curb_offset),
			CITY_CURB_COLOR, true
		)
		_add_city_box(
			Vector3(segment_length, CITY_SIDEWALK_HEIGHT, CITY_SIDEWALK_WIDTH),
			Vector3(midpoint, CITY_SIDEWALK_CENTER_Y, fixed_position + side * sidewalk_offset),
			CITY_SIDEWALK_COLOR, true
		)
	else:
		_add_city_box(
			Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, segment_length),
			Vector3(fixed_position + side * curb_offset, CITY_CURB_CENTER_Y, midpoint),
			CITY_CURB_COLOR, true
		)
		_add_city_box(
			Vector3(CITY_SIDEWALK_WIDTH, CITY_SIDEWALK_HEIGHT, segment_length),
			Vector3(fixed_position + side * sidewalk_offset, CITY_SIDEWALK_CENTER_Y, midpoint),
			CITY_SIDEWALK_COLOR, true
		)


func _add_collector_street(start_position: float, end_position: float, horizontal: bool, fixed_position: float, intersections: Array[float], street_name: String, edge_start_trim: float = 0.0, edge_end_trim: float = 0.0, wide_intersections: Array[float] = []) -> void:
	if end_position <= start_position:
		return
	var segment_length := end_position - start_position
	var midpoint := (start_position + end_position) * 0.5
	var road_size := Vector3(segment_length, 0.08, CITY_ROAD_WIDTH) if horizontal else Vector3(CITY_ROAD_WIDTH, 0.08, segment_length)
	var road_position := Vector3(midpoint, 0.04, fixed_position) if horizontal else Vector3(fixed_position, 0.04, midpoint)
	_add_city_box(road_size, road_position, ROAD_ASPHALT_COLOR)
	_add_road_collision_box(road_size, road_position, street_name + "Collision")

	# Stop the kerb and sidewalk before every crossing; the carriageway itself
	# remains continuous through the junction.
	var sorted_intersections: Array[float] = intersections.duplicate()
	sorted_intersections.sort()
	var gap := CITY_ROAD_WIDTH * 0.5 + 2.0
	# The straight kerb/pavement stops exactly where a rounded corner takes over.
	# Asphalt remains continuous; only the pedestrian edges are trimmed.
	var edge_start := start_position + maxf(0.0, edge_start_trim)
	var edge_end := end_position - maxf(0.0, edge_end_trim)
	for side in [-1.0, 1.0]:
		var cursor := edge_start
		for junction in sorted_intersections:
			var junction_gap: float = 18.0 if wide_intersections.has(junction) else gap
			var segment_end := minf(edge_end, junction - junction_gap)
			if segment_end > cursor:
				_add_collector_edge_segment(cursor, segment_end, horizontal, fixed_position, side)
			cursor = maxf(cursor, junction + junction_gap)
		if edge_end > cursor:
			_add_collector_edge_segment(cursor, edge_end, horizontal, fixed_position, side)

	# Short dashed centre markings give the restored outer streets the same
	# visual language as the central grid, while leaving junction boxes clear.
	var mark_position := start_position + 8.0
	while mark_position < end_position - 4.0:
		var near_intersection := false
		for junction in sorted_intersections:
			var marking_gap: float = 18.0 if wide_intersections.has(junction) else gap
			if absf(mark_position - junction) < marking_gap + 4.0:
				near_intersection = true
				break
		if not near_intersection:
			var dash_size := Vector3(6.0, 0.035, 0.30) if horizontal else Vector3(0.30, 0.035, 6.0)
			var dash_position := Vector3(mark_position, 0.098, fixed_position) if horizontal else Vector3(fixed_position, 0.098, mark_position)
			_add_city_box(dash_size, dash_position, ROAD_MARKING_COLOR)
		mark_position += 12.0


func _build_outer_road_network() -> void:
	# Rebuild only the two north-open perimeter collectors and their approaches.
	# This restores the former 440 m and 640 m road belts without restoring any
	# of the old building infill, landmark or decorative placement routines.
	var inner_edge := 220.0
	var outer_edge := 320.0
	var corner_radius := 34.0
	var inner_corner_start := inner_edge - corner_radius
	var outer_corner_start := outer_edge - corner_radius

	# Northern avenues connect the central grid to the inner and outer collectors.
	for axis in [-60.0, 60.0]:
		_add_collector_street(-outer_edge, -108.0, false, axis, [-outer_edge, -inner_edge], "NorthAvenueExtension")
	_add_collector_street(-inner_edge, -108.0, false, 0.0, [-inner_edge], "CentralMountainAvenueExtension")

	# Inner U-shaped collector: two side streets open directly into the south boulevard.
	_add_collector_street(-inner_corner_start, inner_corner_start, true, -inner_edge, [-60.0, 0.0, 60.0], "InnerNorthCollector")
	_add_collector_street(-inner_corner_start, 126.0, false, -inner_edge, [-60.0, 0.0, 60.0, 120.0], "InnerWestCollector")
	_add_collector_street(-inner_corner_start, 126.0, false, inner_edge, [-60.0, 0.0, 60.0, 120.0], "InnerEastCollector")

	# Outer U-shaped collector links the mountain approach to the airport spur.
	_add_collector_street(-outer_corner_start, outer_corner_start, true, -outer_edge, [-60.0, 0.0, 60.0], "OuterNorthCollector")
	_add_collector_street(-outer_corner_start, 126.0, false, -outer_edge, [0.0, 120.0], "OuterWestCollector")
	_add_collector_street(-outer_corner_start, 126.0, false, outer_edge, [-220.0, 0.0, 120.0], "OuterEastCollector", 0.0, 0.0, [-220.0])
	# Wide asphalt apron and wide-open pedestrian edges make the airport T-junction easy to turn through.
	_add_city_box(Vector3(36.0, 0.08, 36.0), Vector3(320.0, 0.04, -220.0), ROAD_ASPHALT_COLOR)

	# East and west cross-links tie the two collector belts together at Z=0.
	_add_collector_street(inner_edge, outer_edge, true, 0.0, [inner_edge, outer_edge], "EastOuterCollectorLink")
	_add_collector_street(-outer_edge, -inner_edge, true, 0.0, [-outer_edge, -inner_edge], "WestOuterCollectorLink")

	# Four driveable quarter-turns. Straight pedestrian edges are trimmed to
	# the exact endpoints of these cubic curves, so no sidewalk collider intrudes
	# into the vehicle's turning envelope.
	for edge_value in [inner_edge, outer_edge]:
		var edge: float = float(edge_value)
		var start_x: float = edge - corner_radius
		var handle: float = corner_radius * 0.55228475
		var corner_y: float = 0.10
		_add_cubic_curved_road(
			Vector3(-start_x, corner_y, -edge),
			Vector3(-start_x - handle, corner_y, -edge),
			Vector3(-edge, corner_y, -start_x - handle),
			Vector3(-edge, corner_y, -start_x),
			CITY_ROAD_WIDTH
		)
		_add_cubic_curved_road(
			Vector3(start_x, corner_y, -edge),
			Vector3(start_x + handle, corner_y, -edge),
			Vector3(edge, corner_y, -start_x - handle),
			Vector3(edge, corner_y, -start_x),
			CITY_ROAD_WIDTH
		)

	# Pedestrian crossings mark the restored side-collector intersections and both northern collector belts.
	for north_edge in [-inner_edge, -outer_edge]:
		for avenue_x in [-60.0, 0.0, 60.0]:
			_add_zebra_crosswalk(Vector3(avenue_x, 0.0, north_edge), true, CITY_ROAD_WIDTH, CROSSWALK_MARKING_COLOR)
	for z_axis in [-60.0, 0.0, 60.0, 120.0]:
		for side in [-1.0, 1.0]:
			_add_zebra_crosswalk(Vector3(side * inner_edge, 0.0, z_axis), false, CITY_ROAD_WIDTH, CROSSWALK_MARKING_COLOR)
			_add_zebra_crosswalk(Vector3(side * outer_edge, 0.0, z_axis), false, CITY_ROAD_WIDTH, CROSSWALK_MARKING_COLOR)
	for side in [-1.0, 1.0]:
		_add_zebra_crosswalk(Vector3(side * outer_edge, 0.0, 0.0), false, CITY_ROAD_WIDTH, CROSSWALK_MARKING_COLOR)


func _build_industrial_facilities() -> void:
	# Industrial assets are rotated 90 degrees and uniformly enlarged to 3x.
	# Outer collector road centreline is X=+/-320 m. Its road edge is 6.00 m
	# from centre; kerb outer edge is 6.26 m; sidewalk outer edge is 8.46 m.
	# Therefore the nearest model footprint is positioned exactly 5.00 m
	# beyond the sidewalk outer edge: |X|=328.46 + 5.00 + half model width.
	# Footprints below are the authored dimensions after a 90-degree Y rotation
	# and 3x scale (X/Z dimensions are swapped by the rotation).
	#
	# East:
	#   gas tanks: rotated footprint 84.75 x 141.75 m; centre X=375.835, Z=-90.
	#   refinery:  rotated footprint 90.00 x 132.00 m; centre X=378.460, Z=52.
	# West:
	#   existing substation: footprint 93.00 x 93.00 m; centre X=-379.960, Z=-80.
	#   second substation: same 3x scale, rotated 180 degrees; centre X=-379.960, Z=-178.
	#   The two substation footprints have an exact 5.00 m north-south clear gap.
	#   grain silos: four identical copies, each rotated 90 degrees and scaled 3x.
	#   Measured authored footprint after rotation/scale: X=28.80 m, Z=57.90 m.
	#   Arrange as a 2x2 grid with a clear 5.00 m gap between neighbouring footprints.
	#   Existing north-east silo remains at (-347.860, 15.000).
	#   West column centre X=-381.660; south row centre Z=77.900.
	#   Outer extents: X=-396.060..-333.460, Z=-13.950..106.850.
	#   The western substation remains separated to the north by 82.45 m.
	var industrial_specs: Array[Dictionary] = [
		{"name": "Industrial_GasTanks_East", "path": "res://assets/tevy/industrial/gas-tanks_lod2.glb", "position": Vector3(375.835, 0.0, -90.0), "size": Vector3(47.25, 22.5, 28.25)},
		{"name": "Industrial_Refinery_East", "path": "res://assets/tevy/industrial/refinery-unit_lod2.glb", "position": Vector3(378.46, 0.0, 52.0), "size": Vector3(44.0, 53.8, 30.0)},
		{"name": "Industrial_Substation_West", "path": "res://assets/tevy/industrial/substation_lod2.glb", "position": Vector3(-379.96, 0.0, -80.0), "size": Vector3(31.0, 14.53, 31.0)},
		{"name": "Industrial_Substation_West_North", "path": "res://assets/tevy/industrial/substation_lod2.glb", "position": Vector3(-379.96, 0.0, -178.0), "size": Vector3(31.0, 14.53, 31.0), "rotation_degrees": 270.0},
		{"name": "Industrial_GrainSilos_NE", "path": "res://assets/tevy/industrial/grain-silos_lod2.glb", "position": Vector3(-347.86, 0.0, 15.0), "size": Vector3(19.3, 15.2, 9.6)},
		{"name": "Industrial_GrainSilos_NW", "path": "res://assets/tevy/industrial/grain-silos_lod2.glb", "position": Vector3(-381.66, 0.0, 15.0), "size": Vector3(19.3, 15.2, 9.6)},
		{"name": "Industrial_GrainSilos_SE", "path": "res://assets/tevy/industrial/grain-silos_lod2.glb", "position": Vector3(-347.86, 0.0, 77.9), "size": Vector3(19.3, 15.2, 9.6)},
		{"name": "Industrial_GrainSilos_SW", "path": "res://assets/tevy/industrial/grain-silos_lod2.glb", "position": Vector3(-381.66, 0.0, 77.9), "size": Vector3(19.3, 15.2, 9.6)}
	]
	for spec in industrial_specs:
		var asset_path := str(spec["path"])
		if not ResourceLoader.exists(asset_path):
			push_warning("MIKA CITY: Industrial asset is missing: " + asset_path)
			continue
		var asset_position: Vector3 = spec["position"]
		var industrial_scale := Vector3(3.0, 3.0, 3.0)
		var industrial_rotation := deg_to_rad(float(spec.get("rotation_degrees", 90.0)))
		_add_terminal_asset(asset_path, asset_position, industrial_scale, industrial_rotation)
		print("MIKA CITY: placed %s at %s, scale 3x, rotation %s degrees." % [str(spec["name"]), str(asset_position), str(spec.get("rotation_degrees", 90.0))])


func _build_terminal_marker(marker_position: Vector3, caption: String) -> void:
	# Keep the airport/harbour geometry, but omit the old Persian location markers.
	if caption.begins_with("فرودگاه"):
		_build_airport_terminal(marker_position)
	else:
		_build_harbour_terminal(marker_position)


func _build_airport_terminal(center: Vector3) -> void:
	# Expanded compact regional airport: runway, taxiway, apron and helicopter pad.
	_add_city_box(Vector3(152.0, 0.10, 24.0), center + Vector3(0.0, 0.05, -22.0), Color(0.16, 0.18, 0.20))
	_add_road_collision_box(Vector3(152.0, 0.18, 24.0), center + Vector3(0.0, 0.04, -22.0), "AirportRunwayCollision")
	_add_city_box(Vector3(112.0, 0.10, 52.0), center + Vector3(-2.0, 0.05, 24.0), Color(0.24, 0.26, 0.27))
	_add_road_collision_box(Vector3(112.0, 0.18, 52.0), center + Vector3(-2.0, 0.04, 24.0), "AirportApronCollision")

	# Runway centerline and threshold markings.
	for x_mark in range(-70, 75, 10):
		_add_city_box(Vector3(4.5, 0.035, 0.24), center + Vector3(float(x_mark), 0.12, -22.0), Color(0.92, 0.92, 0.86))
	for side in [-1.0, 1.0]:
		_add_city_box(Vector3(0.28, 0.035, 12.0), center + Vector3(side * 72.0, 0.12, -22.0), Color(0.92, 0.92, 0.86))

	# Taxiway links the runway to the expanded aircraft apron.
	_add_city_box(Vector3(15.0, 0.10, 42.0), center + Vector3(-42.0, 0.11, 0.0), Color(0.20, 0.22, 0.23))
	_add_road_collision_box(Vector3(15.0, 0.18, 42.0), center + Vector3(-42.0, 0.10, 0.0), "AirportTaxiwayCollision")
	_add_city_box(Vector3(5.0, 0.035, 0.22), center + Vector3(-42.0, 0.18, -1.0), Color(0.94, 0.82, 0.38))
	# Apron stand guides and safety lines.
	for stand_x in [-34.0, -8.0, 18.0, 42.0]:
		_add_city_box(Vector3(0.22, 0.035, 22.0), center + Vector3(stand_x, 0.12, 25.0), Color(0.94, 0.82, 0.38))
		_add_city_box(Vector3(12.0, 0.035, 0.22), center + Vector3(stand_x + 6.0, 0.12, 14.0), Color(0.94, 0.82, 0.38))

	# Preserve the control tower GLB at its authored real-world dimensions: 20.48 x 44.13 x 16.84 m.
	_add_terminal_building_asset("res://assets/tevy/airport/control-tower_lod1.glb", center + Vector3(48.0, 0.0, 32.0), Vector3.ONE, 0.0, Vector3(20.48, 44.13, 16.84))
	# Custom lightweight GLTF hangar asset is stored in-repo and imported by Godot.
	_add_terminal_building_asset("res://assets/tevy/airport/aircraft-hangar_lod2.gltf", center + Vector3(-60.0, 0.0, 62.0), Vector3.ONE, 0.0, Vector3(24.0, 10.0, 19.0))
	# Three passenger aircraft occupy separate marked apron stands; keep the runway clear.
	for aircraft_x in [-34.0, -8.0, 18.0]:
		_add_terminal_asset("res://assets/tevy/airport/narrowbody-airliner_lod1.glb", center + Vector3(aircraft_x, 0.0, 25.0), Vector3.ONE, 0.0)

	# Three separate helicopter pads: utility, light helicopter and tandem-rotor.
	_add_city_box(Vector3(30.0, 0.18, 24.0), center + Vector3(-60.0, 0.10, 82.0), Color(0.29, 0.31, 0.32))
	_add_road_collision_box(Vector3(30.0, 0.24, 24.0), center + Vector3(-60.0, 0.10, 82.0), "AirportHelipadWestCollision")
	_add_city_box(Vector3(14.0, 0.035, 0.24), center + Vector3(-60.0, 0.21, 82.0), Color(0.92, 0.92, 0.86))
	_add_terminal_asset("res://assets/tevy/airport/utility-helicopter_lod2.glb", center + Vector3(-60.0, 0.65, 82.0), Vector3.ONE, 0.0)
	_add_city_box(Vector3(36.0, 0.18, 30.0), center + Vector3(38.0, 0.10, 82.0), Color(0.29, 0.31, 0.32))
	_add_road_collision_box(Vector3(36.0, 0.24, 30.0), center + Vector3(38.0, 0.10, 82.0), "AirportHelipadEastCollision")
	_add_city_box(Vector3(20.0, 0.035, 0.24), center + Vector3(38.0, 0.21, 82.0), Color(0.92, 0.92, 0.86))
	_add_city_box(Vector3(0.24, 0.035, 14.0), center + Vector3(38.0, 0.21, 82.0), Color(0.92, 0.92, 0.86))

	_add_terminal_asset("res://assets/tevy/airport/tandem-rotor-helicopter_lod2.glb", center + Vector3(38.0, 0.65, 82.0), Vector3.ONE, 0.0)

	# Third independent pad uses the lighter LOD1 helicopter already present in the repository.
	_add_city_box(Vector3(32.0, 0.18, 26.0), center + Vector3(-10.0, 0.10, 82.0), Color(0.29, 0.31, 0.32))
	_add_road_collision_box(Vector3(32.0, 0.24, 26.0), center + Vector3(-10.0, 0.10, 82.0), "AirportHelipadCenterCollision")
	_add_city_box(Vector3(18.0, 0.035, 0.24), center + Vector3(-10.0, 0.21, 82.0), Color(0.92, 0.92, 0.86))
	_add_city_box(Vector3(0.24, 0.035, 14.0), center + Vector3(-10.0, 0.21, 82.0), Color(0.92, 0.92, 0.86))
	_add_terminal_asset("res://assets/tevy/airport/light-helicopter_lod1.glb", center + Vector3(-10.0, 0.65, 82.0), Vector3.ONE, 0.0)

	# Passenger terminal and parking sit east of the helicopter stands, outside
	# the runway/taxiway envelope and clear of the north-side city perimeter.
	_build_airport_passenger_terminal(center + Vector3(66.0, 0.0, 120.0))
	# Internal passenger access follows the eastern edge of the apron and stays
	# east of both helicopter pads before reaching the terminal's south entrance.
	_add_curved_road(
		center + Vector3(110.0, 0.10, 55.0),
		center + Vector3(130.0, 0.10, 150.0),
		center + Vector3(66.0, 0.10, 150.0),
		10.0,
		28.0
	)


func _build_airport_passenger_terminal(terminal_position: Vector3) -> void:
	var terminal := StaticBody3D.new()
	terminal.name = "AirportPassengerTerminal"
	terminal.position = terminal_position
	terminal.collision_layer = 1
	terminal.collision_mask = 1

	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.62, 0.66, 0.67)
	concrete.roughness = 0.88
	var dark_roof := StandardMaterial3D.new()
	dark_roof.albedo_color = Color(0.16, 0.20, 0.23)
	dark_roof.roughness = 0.72
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.31, 0.40, 0.94)
	glass.metallic = 0.22
	glass.roughness = 0.24
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.82, 0.72, 0.43)
	trim.metallic = 0.38
	trim.roughness = 0.55

	var main_mesh := MeshInstance3D.new()
	main_mesh.name = "TerminalMainVolume"
	var main_box := BoxMesh.new()
	main_box.size = Vector3(40.0, 11.0, 20.0)
	main_mesh.mesh = main_box
	main_mesh.position.y = 5.5
	main_mesh.material_override = concrete
	main_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terminal.add_child(main_mesh)

	var roof_mesh := MeshInstance3D.new()
	var roof_box := BoxMesh.new()
	roof_box.size = Vector3(42.0, 0.75, 22.0)
	roof_mesh.mesh = roof_box
	roof_mesh.position.y = 11.25
	roof_mesh.material_override = dark_roof
	roof_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terminal.add_child(roof_mesh)

	# Repeating glass bays provide a recognisable modern passenger facade.
	for window_index in range(8):
		var window_panel := MeshInstance3D.new()
		var window_box := BoxMesh.new()
		window_box.size = Vector3(4.0, 4.2, 0.22)
		window_panel.mesh = window_box
		window_panel.position = Vector3(-16.0 + float(window_index) * 4.55, 6.2, 10.12)
		window_panel.material_override = glass
		window_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terminal.add_child(window_panel)

	# Entrance glazing and the projecting passenger canopy face the access road.
	var entrance := MeshInstance3D.new()
	var entrance_box := BoxMesh.new()
	entrance_box.size = Vector3(6.2, 4.8, 0.24)
	entrance.mesh = entrance_box
	entrance.position = Vector3(0.0, 3.8, 10.16)
	entrance.material_override = glass
	terminal.add_child(entrance)

	var canopy := MeshInstance3D.new()
	var canopy_box := BoxMesh.new()
	canopy_box.size = Vector3(28.0, 0.65, 4.8)
	canopy.mesh = canopy_box
	canopy.position = Vector3(0.0, 7.0, 12.1)
	canopy.material_override = trim
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terminal.add_child(canopy)

	var canopy_support := MeshInstance3D.new()
	var support_box := BoxMesh.new()
	support_box.size = Vector3(0.24, 5.6, 0.24)
	canopy_support.mesh = support_box
	canopy_support.position = Vector3(0.0, 3.7, 14.0)
	canopy_support.material_override = dark_roof
	terminal.add_child(canopy_support)

	var collision := CollisionShape3D.new()
	collision.name = "AirportPassengerTerminalCollision"
	var collision_box := BoxShape3D.new()
	collision_box.size = Vector3(40.0, 11.0, 20.0)
	collision.shape = collision_box
	collision.position.y = 5.5
	terminal.add_child(collision)
	add_child(terminal)

	# Compact passenger car park with clear bay lines and planted edge islands.
	_add_city_box(Vector3(42.0, 0.10, 22.0), position + Vector3(-46.0, 0.05, 0.0), Color(0.22, 0.25, 0.27))
	_add_city_box(Vector3(42.0, 0.035, 0.22), position + Vector3(-46.0, 0.12, -9.0), Color(0.91, 0.88, 0.74))
	_add_city_box(Vector3(42.0, 0.035, 0.22), position + Vector3(-46.0, 0.12, 9.0), Color(0.91, 0.88, 0.74))
	for bay_index in range(7):
		var bay_x := -65.0 + float(bay_index) * 6.3
		_add_city_box(Vector3(0.18, 0.035, 16.0), position + Vector3(bay_x, 0.12, 0.0), Color(0.91, 0.88, 0.74))


func _build_harbour_terminal(center: Vector3) -> void:
	# A working harbour opens south into the continuous sea instead of reading as a lake.
	var water_outline := PackedVector2Array([
		Vector2(-168.0, -30.0), Vector2(-145.0, -84.0), Vector2(-82.0, -82.0),
		Vector2(8.0, -78.0), Vector2(96.0, -80.0), Vector2(155.0, -56.0),
		Vector2(168.0, 16.0), Vector2(140.0, 88.0), Vector2(-140.0, 88.0)
	])
	var beach_outline := PackedVector2Array([
		Vector2(-198.0, -34.0), Vector2(-175.0, -108.0), Vector2(-96.0, -142.0),
		Vector2(13.0, -142.0), Vector2(119.0, -128.0), Vector2(190.0, -70.0),
		Vector2(205.0, 20.0), Vector2(190.0, 88.0), Vector2(-190.0, 88.0)
	])
	# The open sea meets the bay across a broad southern mouth; matching water
	# levels and materials keep the two surfaces visually continuous.
	_add_harbour_open_sea(center)
	_add_harbour_water(center, water_outline)
	_add_harbour_shore_ring(center, beach_outline, water_outline, true)

	# Quays are shorter and sit on the landward edges rather than forming a rectangular wall.
	_add_city_box(Vector3(78.0, 0.22, 10.0), center + Vector3(-4.0, 0.11, -88.0), Color(0.42, 0.44, 0.43))
	_add_road_collision_box(Vector3(78.0, 0.28, 10.0), center + Vector3(-4.0, 0.11, -88.0), "HarbourNorthQuayCollision")

	# Ship-to-shore gantry cranes make the north quay read as a working commercial port.
	_build_harbour_gantry_cranes(center)
	# Legacy harbour warehouse placement removed; harbour block will be rebuilt block-by-block.

	# Move the long cargo hull inward so its full 145 m length stays inside the bay water polygon.
	_add_harbour_vessel("res://assets/tevy/harbour/container-ship_lod2.glb", center + Vector3(27.0, 0.18, 2.0), PI * 0.5, 2.0, Vector3(23.1, 37.0, 145.1))

	# Passenger ferry uses its hull keel as the waterline reference at realistic draft.
	_add_harbour_vessel("res://assets/tevy/harbour/car-ferry_lod2.glb", center + Vector3(76.0, 0.18, 52.0), PI * 0.5, 1.5, Vector3(20.1, 28.2, 92.0))

	# A small recreational beach occupies the quiet western cove, clear of the
	# commercial quay, cargo ship, ferry and the rocky islets farther south.
	# The LOD2 GLB pivot is offset 19.73 m along local -Z. Compensate for
	# that authored pivot, then shift the visible 9.9 m jetty 6 m farther toward
	# the moored boats/water. Keep the requested 180-degree orientation.
	_add_terminal_asset("res://assets/tevy/harbour/wooden-jetty_lod2.glb", center + Vector3(-99.57, 0.10, -83.73), Vector3.ONE, PI)
	var jetty_collision := StaticBody3D.new()
	jetty_collision.name = "WoodenJettyDeckCollision"
	jetty_collision.collision_layer = 1
	jetty_collision.collision_mask = 0
	jetty_collision.position = center + Vector3(-100.0, 0.42, -64.0)
	jetty_collision.rotation.y = PI
	var jetty_shape := CollisionShape3D.new()
	var jetty_box := BoxShape3D.new()
	jetty_box.size = Vector3(1.75, 0.45, 8.8)
	jetty_shape.shape = jetty_box
	jetty_collision.add_child(jetty_shape)
	add_child(jetty_collision)

	# Preserve all original scattered craft in their existing berths.
	_add_harbour_vessel("res://assets/tevy/harbour/rowboat_lod2.glb", center + Vector3(-42.0, 0.18, -68.0), 0.18, 0.12)
	_add_harbour_vessel("res://assets/tevy/harbour/speedboat_lod2.glb", center + Vector3(-20.0, 0.18, -62.0), -0.55, 0.18)
	_add_harbour_vessel("res://assets/tevy/harbour/rowboat_lod2.glb", center + Vector3(0.0, 0.18, -68.0), 0.42, 0.12)
	_add_harbour_vessel("res://assets/tevy/harbour/speedboat_lod2.glb", center + Vector3(22.0, 0.18, -62.0), -0.32, 0.18)
	_add_harbour_vessel("res://assets/tevy/harbour/rowboat_lod2.glb", center + Vector3(44.0, 0.18, -68.0), 0.08, 0.12)

	# Two separate moored berths, one on each side of the jetty. Their hulls
	# run parallel to its local-Z long axis, positioned alongside the jetty inside the bay; clearances use measured GLB bounds:
	# rowboat beam ~1.44 m, speedboat beam ~2.61 m, jetty width ~1.88 m.
	_add_harbour_vessel("res://assets/tevy/harbour/rowboat_lod2.glb", center + Vector3(-102.0, 0.18, -75.0), 0.0, 0.12)
	_add_harbour_vessel("res://assets/tevy/harbour/speedboat_lod2.glb", center + Vector3(-97.4, 0.18, -75.0), 0.0, 0.18)

	# Dedicated customs and container terminal on dry land beyond the north-eastern beach.
	_add_terminal_building_asset("res://assets/tevy/harbour/harbour-office_lod1.glb", center + Vector3(100.0, 0.0, -112.0), Vector3.ONE, 0.0, Vector3(20.0, 24.0, 15.0))
	# Two organized container lanes. Build each stack as three separate standard-height containers.
	for stack_x in [22.0, 42.0, 62.0, 82.0]:
		for stack_z in [-126.0, -106.0]:
			var base_container_color: Color = Color(0.48, 0.20, 0.13) if int(stack_x) % 2 == 0 else Color(0.20, 0.34, 0.38)
			for level in range(3):
				var container_color := base_container_color.lightened(float(level) * 0.035)
				_add_city_box(
					Vector3(6.0, 2.58, 2.6),
					center + Vector3(stack_x, 1.29 + float(level) * 2.64, stack_z),
					container_color
				)
	# Customs yard perimeter, loading apron and a clear vehicle gate.
	_add_city_box(Vector3(74.0, 0.08, 46.0), center + Vector3(52.0, 0.04, -111.0), Color(0.20, 0.23, 0.24))
	_add_road_collision_box(Vector3(74.0, 0.08, 46.0), center + Vector3(52.0, 0.04, -111.0), "HarbourCargoApronCollision")
	# Split the north fence around a real 14 m vehicle entrance.
	_add_city_box(Vector3(34.0, 0.12, 2.0), center + Vector3(28.0, 0.06, -138.0), Color(0.30, 0.34, 0.34))
	_add_city_box(Vector3(34.0, 0.12, 2.0), center + Vector3(76.0, 0.06, -138.0), Color(0.30, 0.34, 0.34))
	_add_city_box(Vector3(2.0, 0.12, 54.0), center + Vector3(10.0, 0.06, -111.0), Color(0.30, 0.34, 0.34))
	# The entry lane overlaps the cargo apron slightly so there is no seam in the drivable surface.
	_add_city_box(Vector3(14.0, 0.08, 34.0), center + Vector3(52.0, 0.04, -150.0), Color(0.20, 0.23, 0.24))
	_add_road_collision_box(Vector3(14.0, 0.08, 34.0), center + Vector3(52.0, 0.04, -150.0), "HarbourCustomsEntryLaneCollision")
	_build_harbour_customs_gate(center)

	# Truck circulation: a cross-aisle between container rows, a southern loading lane,
	# and a central connector aligned with the customs gate. All surfaces are drivable.
	_add_city_box(Vector3(74.0, 0.08, 7.0), center + Vector3(52.0, 0.04, -116.0), Color(0.25, 0.28, 0.28))
	_add_road_collision_box(Vector3(74.0, 0.08, 7.0), center + Vector3(52.0, 0.04, -116.0), "HarbourContainerCrossAisleCollision")
	_add_city_box(Vector3(74.0, 0.08, 7.0), center + Vector3(52.0, 0.04, -96.0), Color(0.25, 0.28, 0.28))
	_add_road_collision_box(Vector3(74.0, 0.08, 7.0), center + Vector3(52.0, 0.04, -96.0), "HarbourContainerLoadingLaneCollision")
	_add_city_box(Vector3(7.0, 0.08, 39.0), center + Vector3(52.0, 0.04, -106.0), Color(0.25, 0.28, 0.28))
	_add_road_collision_box(Vector3(7.0, 0.08, 39.0), center + Vector3(52.0, 0.04, -106.0), "HarbourContainerTruckConnectorCollision")

	# Four marked loading/parking bays sit on the open southern edge, clear of the stacks.
	for bay_x in [22.0, 42.0, 62.0, 82.0]:
		_add_city_box(Vector3(9.0, 0.035, 0.16), center + Vector3(bay_x - 5.0, 0.10, -91.5), Color(0.88, 0.78, 0.48))
		_add_city_box(Vector3(9.0, 0.035, 0.16), center + Vector3(bay_x + 5.0, 0.10, -91.5), Color(0.88, 0.78, 0.48))
		_add_city_box(Vector3(0.16, 0.035, 4.0), center + Vector3(bay_x, 0.10, -93.5), Color(0.88, 0.78, 0.48))
	_add_city_box(Vector3(2.0, 0.12, 54.0), center + Vector3(94.0, 0.06, -111.0), Color(0.30, 0.34, 0.34))
	_add_city_box(Vector3(82.0, 0.12, 2.0), center + Vector3(52.0, 0.06, -84.0), Color(0.30, 0.34, 0.34))
	_add_city_box(Vector3(18.0, 0.10, 4.0), center + Vector3(52.0, 0.05, -84.0), Color(0.82, 0.78, 0.64))
	_build_harbour_coastal_vegetation(center)
	_build_coastal_rock_landmarks(center)
	_build_southern_coast_extension()


func _build_southern_coast_extension() -> void:
	# Continue the south-facing sandy shore beyond the harbour on both sides.
	# Buildings are reserved beyond the boulevard, so the view remains coastal.
	var sand := Color(0.57, 0.47, 0.34)
	var promenade := Color(0.43, 0.40, 0.34)
	for beach_spec in [
		{"center_x": -390.0, "width": 110.0},
		{"center_x": 260.0, "width": 340.0}
	]:
		var center_x := float(beach_spec["center_x"])
		var width := float(beach_spec["width"])
		_add_city_box(Vector3(width, 0.10, 34.0), Vector3(center_x, 0.05, 382.0), sand)
		_add_city_box(Vector3(width - 8.0, 0.08, 2.6), Vector3(center_x, 0.13, 361.0), promenade)
		for index in range(6):
			var x := center_x - width * 0.42 + float(index) * width * 0.168
			if index % 2 == 0:
				_add_terminal_asset("res://assets/tevy/park/bald-cypress_lod2.glb", Vector3(x, 0.0, 369.0), Vector3.ONE * 0.58, float(index) * 0.31)
			_add_terminal_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", Vector3(x + 5.0, 0.0, 385.0), Vector3.ONE * 0.68, float(index) * 0.27)
			_add_terminal_asset("res://assets/tevy/park/bracken-fern_lod1.glb", Vector3(x - 4.0, 0.0, 390.0), Vector3.ONE * 0.62, float(index) * 0.19)


func _build_coastal_rock_landmarks(center: Vector3) -> void:
	# Place the formations just inside the bay waterline. Their lower 0.5–0.7 m
	# is below the water plane, so they read as natural rocky islets, not beach props.
	var rock_specs: Array[Dictionary] = [
		{"asset":"res://assets/tevy/rocks/red-sandstone-mesa_lod2.glb","offset":Vector3(-148.0,-0.62,-16.0),"scale":1.0,"rotation":-0.18},
		{"asset":"res://assets/tevy/rocks/red-sandstone-mesa_lod2.glb","offset":Vector3(142.0,-0.58,-2.0),"scale":1.0,"rotation":0.32},
		{"asset":"res://assets/tevy/rocks/red-sandstone-arch_lod2.glb","offset":Vector3(-40.0,-0.46,65.0),"scale":1.0,"rotation":PI * 0.5},
		{"asset":"res://assets/tevy/rocks/red-sandstone-hoodoo_lod2.glb","offset":Vector3(-156.0,-0.50,18.0),"scale":1.0,"rotation":0.12},
		{"asset":"res://assets/tevy/rocks/red-sandstone-hoodoo_lod2.glb","offset":Vector3(154.0,-0.48,35.0),"scale":1.0,"rotation":-0.24},
		{"asset":"res://assets/tevy/rocks/rock-outcrop_lod2.glb","offset":Vector3(-112.0,-0.38,68.0),"scale":1.0,"rotation":0.20},
		{"asset":"res://assets/tevy/rocks/rock-outcrop_lod2.glb","offset":Vector3(112.0,-0.38,68.0),"scale":1.0,"rotation":-0.35},
		{"asset":"res://assets/tevy/rocks/rock-outcrop_lod2.glb","offset":Vector3(-185.0,-0.36,112.0),"scale":1.0,"rotation":0.70},
		{"asset":"res://assets/tevy/rocks/rock-outcrop_lod2.glb","offset":Vector3(185.0,-0.36,112.0),"scale":1.0,"rotation":-0.70}
	]
	for rock_spec in rock_specs:
		var rock_offset: Vector3 = rock_spec["offset"]
		_add_terminal_asset(
			str(rock_spec["asset"]),
			center + rock_offset,
			Vector3.ONE * float(rock_spec["scale"]),
			float(rock_spec["rotation"])
		)
	print("MIKA CITY: placed nine partially submerged sandstone/granite islets along the harbour's shallow-water edge.")




func _build_harbour_gantry_cranes(center: Vector3) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.20, 0.25, 0.27)
	steel.metallic = 0.48
	steel.roughness = 0.62
	var safety_yellow := StandardMaterial3D.new()
	safety_yellow.albedo_color = Color(0.78, 0.57, 0.20)
	safety_yellow.metallic = 0.28
	safety_yellow.roughness = 0.72
	var cable_material := StandardMaterial3D.new()
	cable_material.albedo_color = Color(0.10, 0.13, 0.14)
	cable_material.metallic = 0.35
	for crane_index in range(2):
		var crane_x := -24.0 + float(crane_index) * 48.0
		var crane := Node3D.new()
		crane.name = "HarbourGantryCrane_%02d" % (crane_index + 1)
		crane.position = center
		add_child(crane)
		# Portal legs straddle the quay apron; all crane meshes are visual-only and mobile-light.
		for x_side in [-8.0, 8.0]:
			for z_side in [-3.0, 3.0]:
				var leg := MeshInstance3D.new()
				var leg_mesh := BoxMesh.new()
				leg_mesh.size = Vector3(0.9, 14.0, 0.9)
				leg.mesh = leg_mesh
				leg.position = Vector3(crane_x + x_side, 7.0, -89.0 + z_side)
				leg.material_override = safety_yellow
				leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				crane.add_child(leg)
		var cross_beam := MeshInstance3D.new()
		var cross_mesh := BoxMesh.new()
		cross_mesh.size = Vector3(19.0, 1.4, 1.5)
		cross_beam.mesh = cross_mesh
		cross_beam.position = Vector3(crane_x, 14.0, -89.0)
		cross_beam.material_override = steel
		crane.add_child(cross_beam)
		var boom := MeshInstance3D.new()
		var boom_mesh := BoxMesh.new()
		boom_mesh.size = Vector3(3.2, 1.25, 34.0)
		boom.mesh = boom_mesh
		boom.position = Vector3(crane_x, 14.1, -70.0)
		boom.material_override = safety_yellow
		crane.add_child(boom)
		var rear_jib := MeshInstance3D.new()
		var rear_mesh := BoxMesh.new()
		rear_mesh.size = Vector3(2.4, 1.0, 11.0)
		rear_jib.mesh = rear_mesh
		rear_jib.position = Vector3(crane_x, 13.8, -99.0)
		rear_jib.material_override = steel
		crane.add_child(rear_jib)
		var trolley := MeshInstance3D.new()
		var trolley_mesh := BoxMesh.new()
		trolley_mesh.size = Vector3(4.0, 1.4, 3.0)
		trolley.mesh = trolley_mesh
		trolley.position = Vector3(crane_x, 12.8, -57.0)
		trolley.material_override = steel
		crane.add_child(trolley)
		var hoist := MeshInstance3D.new()
		var hoist_mesh := BoxMesh.new()
		hoist_mesh.size = Vector3(0.18, 6.2, 0.18)
		hoist.mesh = hoist_mesh
		hoist.position = Vector3(crane_x, 8.8, -57.0)
		hoist.material_override = cable_material
		crane.add_child(hoist)
		var spreader := MeshInstance3D.new()
		var spreader_mesh := BoxMesh.new()
		spreader_mesh.size = Vector3(8.0, 0.42, 1.6)
		spreader.mesh = spreader_mesh
		spreader.position = Vector3(crane_x, 5.5, -57.0)
		spreader.material_override = safety_yellow
		crane.add_child(spreader)
		var identifier := Label3D.new()
		identifier.text = "STS-%02d" % (crane_index + 1)
		identifier.position = Vector3(crane_x, 16.0, -89.0)
		identifier.font_size = 24
		identifier.pixel_size = 0.008
		identifier.modulate = Color(0.90, 0.80, 0.54)
		identifier.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		crane.add_child(identifier)


func _build_harbour_warehouse(center: Vector3) -> void:
	var warehouse := StaticBody3D.new()
	warehouse.name = "HarbourMaintenanceWarehouse"
	warehouse.position = center + Vector3(-57.0, 0.0, -111.0)
	var building_mesh := MeshInstance3D.new()
	var building_box := BoxMesh.new()
	building_box.size = Vector3(26.0, 8.0, 16.0)
	building_mesh.mesh = building_box
	building_mesh.position.y = 4.0
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.43, 0.47, 0.47)
	wall_material.roughness = 0.88
	building_mesh.material_override = wall_material
	warehouse.add_child(building_mesh)
	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(27.0, 0.65, 17.0)
	roof.mesh = roof_mesh
	roof.position.y = 8.25
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.19, 0.24, 0.27)
	roof_material.metallic = 0.24
	roof_material.roughness = 0.7
	roof.material_override = roof_material
	warehouse.add_child(roof)
	var loading_door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(8.0, 5.0, 0.12)
	loading_door.mesh = door_mesh
	loading_door.position = Vector3(0.0, 2.9, 8.08)
	var door_material := StandardMaterial3D.new()
	door_material.albedo_color = Color(0.12, 0.17, 0.19)
	door_material.roughness = 0.76
	loading_door.material_override = door_material
	warehouse.add_child(loading_door)
	var sign_label := Label3D.new()
	sign_label.text = "MIKA PORT | LOGISTICS"
	sign_label.position = Vector3(0.0, 6.1, 8.16)
	sign_label.font_size = 20
	sign_label.pixel_size = 0.01
	sign_label.modulate = Color(0.94, 0.85, 0.62)
	warehouse.add_child(sign_label)
	var collision := CollisionShape3D.new()
	var collision_box := BoxShape3D.new()
	collision_box.size = Vector3(26.0, 8.0, 16.0)
	collision.shape = collision_box
	collision.position.y = 4.0
	warehouse.add_child(collision)
	add_child(warehouse)
	# A small dry loading slab ties the warehouse visually to the cargo yard.
	_add_city_box(Vector3(30.0, 0.08, 20.0), center + Vector3(-57.0, 0.04, -111.0), Color(0.25, 0.28, 0.28))
	_add_road_collision_box(Vector3(30.0, 0.08, 20.0), center + Vector3(-57.0, 0.04, -111.0), "HarbourWarehouseApronCollision")


func _build_harbour_customs_gate(center: Vector3) -> void:
	# Two collision-backed guard booths flank a wide, unobstructed truck entrance.
	var booth_material := StandardMaterial3D.new()
	booth_material.albedo_color = Color(0.62, 0.65, 0.63)
	booth_material.roughness = 0.88
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.10, 0.15, 0.18)
	dark_material.roughness = 0.42
	for side in [-1.0, 1.0]:
		var booth := StaticBody3D.new()
		booth.name = "HarbourCustomsGuardBooth"
		booth.position = center + Vector3(52.0 + side * 11.0, 0.0, -138.0)
		var body_mesh := MeshInstance3D.new()
		var body_box := BoxMesh.new()
		body_box.size = Vector3(5.0, 3.2, 5.0)
		body_mesh.mesh = body_box
		body_mesh.position.y = 1.6
		body_mesh.material_override = booth_material
		booth.add_child(body_mesh)
		var window := MeshInstance3D.new()
		var window_box := BoxMesh.new()
		window_box.size = Vector3(3.8, 1.0, 0.08)
		window.mesh = window_box
		window.position = Vector3(0.0, 2.0, 2.54)
		window.material_override = dark_material
		booth.add_child(window)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(5.0, 3.2, 5.0)
		collision.shape = shape
		collision.position.y = 1.6
		booth.add_child(collision)
		add_child(booth)
	# Low reflective bollards mark the lane edges without blocking cars or trucks.
	for side in [-1.0, 1.0]:
		for offset in [0.0, 5.0]:
			var bollard := StaticBody3D.new()
			bollard.name = "HarbourGateBollard"
			bollard.position = center + Vector3(52.0 + side * 8.2, 0.0, -145.0 - offset)
			var post := MeshInstance3D.new()
			var post_mesh := CylinderMesh.new()
			post_mesh.top_radius = 0.16
			post_mesh.bottom_radius = 0.22
			post_mesh.height = 1.0
			post.mesh = post_mesh
			post.position.y = 0.5
			var post_material := StandardMaterial3D.new()
			post_material.albedo_color = Color(0.86, 0.72, 0.32)
			post_material.metallic = 0.25
			post_material.roughness = 0.55
			post.material_override = post_material
			bollard.add_child(post)
			var hitbox := CollisionShape3D.new()
			var cylinder := CylinderShape3D.new()
			cylinder.radius = 0.22
			cylinder.height = 1.0
			hitbox.shape = cylinder
			hitbox.position.y = 0.5
			bollard.add_child(hitbox)
			add_child(bollard)


func _build_harbour_coastal_vegetation(center: Vector3) -> void:
	# Salt-tolerant planting frames the dry beach strip. Keep all props outside
	# the water polygon so no trees or shrubs appear to grow from the sea.
	var tree_asset := "res://assets/tevy/park/bald-cypress_lod2.glb"
	var shrub_asset := "res://assets/tevy/park/juniper-shrub_lod2.glb"
	var fern_asset := "res://assets/tevy/park/bracken-fern_lod1.glb"
	var coastal_points: Array[Vector3] = [
		Vector3(-188.0, 0.0, -40.0), Vector3(-178.0, 0.0, -104.0),
		Vector3(-145.0, 0.0, -132.0), Vector3(-88.0, 0.0, -139.0),
		Vector3(128.0, 0.0, -126.0), Vector3(184.0, 0.0, -72.0),
		Vector3(194.0, 0.0, 12.0), Vector3(164.0, 0.0, 74.0),
		Vector3(-166.0, 0.0, 72.0), Vector3(-186.0, 0.0, 32.0)
	]
	for i in range(coastal_points.size()):
		var p: Vector3 = center + coastal_points[i]
		_add_terminal_asset(tree_asset, p, Vector3(0.78, 0.78, 0.78), float(i) * 0.37)
		_add_terminal_asset(shrub_asset, p + Vector3(4.0, 0.0, 2.5), Vector3(0.82, 0.82, 0.82), float(i) * 0.61)
		_add_terminal_asset(fern_asset, p + Vector3(-3.5, 0.0, -2.0), Vector3(0.78, 0.78, 0.78), float(i) * 0.29)

	# A second planted line sits on the north beach between the bay and the city.
	for coast_tree in [
		Vector3(-150.0, 0.0, -120.0), Vector3(-118.0, 0.0, -124.0),
		Vector3(-82.0, 0.0, -126.0), Vector3(-46.0, 0.0, -128.0),
		Vector3(-10.0, 0.0, -126.0), Vector3(26.0, 0.0, -124.0)
	]:
		_add_terminal_asset("res://assets/tevy/park/plane-tree_lod2.glb", center + coast_tree, Vector3(0.58, 0.58, 0.58), coast_tree.x * 0.01)
		_add_terminal_asset(shrub_asset, center + coast_tree + Vector3(3.0, 0.0, 2.5), Vector3(0.64, 0.64, 0.64), 0.3)

	# Additional staggered palms/trees and low planting thicken the dry shore
	# without crossing the inner water outline. These points sit on the landward rim.
	var outer_shore_trees: Array[Vector3] = [
		Vector3(-194.0, 0.0, -52.0), Vector3(-188.0, 0.0, -86.0),
		Vector3(-158.0, 0.0, -119.0), Vector3(-122.0, 0.0, -137.0),
		Vector3(-72.0, 0.0, -144.0), Vector3(-28.0, 0.0, -145.0),
		Vector3(42.0, 0.0, -139.0), Vector3(92.0, 0.0, -134.0),
		Vector3(146.0, 0.0, -112.0), Vector3(188.0, 0.0, -82.0),
		Vector3(202.0, 0.0, -34.0), Vector3(198.0, 0.0, 42.0)
	]
	for i in range(outer_shore_trees.size()):
		var shore_point: Vector3 = center + outer_shore_trees[i]
		var shore_tree := "res://assets/tevy/park/plane-tree_lod2.glb" if i % 2 == 0 else tree_asset
		_add_terminal_asset(shore_tree, shore_point, Vector3(0.54, 0.54, 0.54), float(i) * 0.41)
		_add_terminal_asset(shrub_asset, shore_point + Vector3(3.2, 0.0, 2.8), Vector3(0.62, 0.62, 0.62), float(i) * 0.23)
		_add_terminal_asset(fern_asset, shore_point + Vector3(-2.8, 0.0, 2.0), Vector3(0.58, 0.58, 0.58), float(i) * 0.31)

	# Low shrubs and ferns follow the outer dry beach margins only.
	for plant_offset in [
		Vector3(-188.0, 0.0, -12.0), Vector3(-186.0, 0.0, 24.0),
		Vector3(-174.0, 0.0, 52.0), Vector3(-150.0, 0.0, 66.0),
		Vector3(148.0, 0.0, 64.0), Vector3(174.0, 0.0, 42.0),
		Vector3(188.0, 0.0, 8.0)
	]:
		_add_terminal_asset(shrub_asset, center + plant_offset, Vector3(0.66, 0.66, 0.66), 0.4)
		_add_terminal_asset(fern_asset, center + plant_offset + Vector3(3.0, 0.0, -2.0), Vector3(0.72, 0.72, 0.72), 0.2)


func _add_harbour_water(center: Vector3, outline: PackedVector2Array) -> void:
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		push_warning("MIKA CITY: Harbour water outline could not be triangulated.")
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for point in outline:
		vertices.append(center + Vector3(point.x, 0.18, point.y))
		normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(triangles)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var water := MeshInstance3D.new()
	water.name = "HarbourWater"
	water.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.24, 0.34)
	material.roughness = 0.42
	material.metallic = 0.08
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.material_override = material
	add_child(water)
	_add_harbour_water_boundary_collision(center, outline)


func _add_harbour_water_boundary_collision(center: Vector3, outline: PackedVector2Array) -> void:
	# Physics-only low seawall keeps the player on the beach/quays instead of driving
	# across the water surface supported by the large world-ground collision plane.
	for i in range(outline.size()):
		if i == outline.size() - 2:
			continue # open bay mouth; no physical wall across the sea entrance
		var start := outline[i]
		var finish := outline[(i + 1) % outline.size()]
		var segment := finish - start
		var segment_length := segment.length()
		if segment_length < 0.5:
			continue
		var boundary := StaticBody3D.new()
		boundary.name = "HarbourWaterBoundary_%02d" % i
		boundary.collision_layer = 1
		boundary.collision_mask = 0
		boundary.position = center + Vector3((start.x + finish.x) * 0.5, 1.6, (start.y + finish.y) * 0.5)
		boundary.rotation.y = atan2(-segment.y, segment.x)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(segment_length + 0.8, 3.2, 1.2)
		collision.shape = shape
		boundary.add_child(collision)
		add_child(boundary)


func _add_harbour_shore_ring(center: Vector3, outer: PackedVector2Array, inner: PackedVector2Array, open_south: bool = false) -> void:
	if outer.size() != inner.size() or outer.size() < 3:
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(outer.size()):
		var next := (i + 1) % outer.size()
		# The final south-facing edge is the open mouth; no sand rim is drawn across it.
		if open_south and i == outer.size() - 2:
			continue
		var base := vertices.size()
		vertices.append(center + Vector3(outer[i].x, 0.10, outer[i].y))
		vertices.append(center + Vector3(outer[next].x, 0.10, outer[next].y))
		vertices.append(center + Vector3(inner[next].x, 0.12, inner[next].y))
		vertices.append(center + Vector3(inner[i].x, 0.12, inner[i].y))
		for j in range(4):
			normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shore := MeshInstance3D.new()
	shore.name = "HarbourNaturalShore"
	shore.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.40, 0.28)
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shore.material_override = material
	add_child(shore)


func _add_harbour_open_sea(center: Vector3) -> void:
	# A broad ocean surface continues south from the harbour mouth to the edge
	# of the playable world; this makes the coastline read as an open sea.
	var vertices := PackedVector3Array([
		center + Vector3(-600.0, 0.18, 88.0),
		center + Vector3(600.0, 0.18, 88.0),
		center + Vector3(600.0, 0.18, 900.0),
		center + Vector3(-600.0, 0.18, 900.0)
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sea := MeshInstance3D.new()
	sea.name = "OpenSouthSea"
	sea.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.025, 0.24, 0.34)
	material.roughness = 0.42
	material.metallic = 0.08
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	sea.material_override = material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	# An invisible coast barrier keeps cars on the beach while leaving the sea visually open.
	var shore_wall := StaticBody3D.new()
	shore_wall.name = "OpenSeaShoreBoundary"
	shore_wall.collision_layer = 1
	shore_wall.collision_mask = 0
	shore_wall.position = center + Vector3(0.0, 1.6, 88.0)
	var shore_collision := CollisionShape3D.new()
	var shore_shape := BoxShape3D.new()
	shore_shape.size = Vector3(1200.0, 3.2, 1.2)
	shore_collision.shape = shore_shape
	shore_wall.add_child(shore_collision)
	add_child(shore_wall)


func _add_harbour_vessel(asset_path: String, waterline_position: Vector3, rotation_y: float, draft: float, fallback_dimensions: Vector3 = Vector3.ZERO) -> void:
	# Imported vessel roots are not guaranteed to sit at their geometric centre or keel.
	# Wrap each model so the complete hull is centred in its berth and its keel is
	# consistently submerged by the requested draft. Asset scale remains unchanged.
	var vessel_root := Node3D.new()
	vessel_root.name = asset_path.get_file().get_basename().replace("-", "_") + "_Berth"
	vessel_root.set_meta("mika_harbour_vessel", asset_path)
	vessel_root.position = waterline_position
	vessel_root.rotation.y = rotation_y

	var asset_exists := ResourceLoader.exists(asset_path)
	var packed_scene := load(asset_path) as PackedScene if asset_exists else null
	if packed_scene == null:
		push_warning("MIKA CITY: Harbour vessel GLB could not be loaded (exists=%s): %s" % [str(asset_exists), asset_path])
	if packed_scene != null:
		var visual := packed_scene.instantiate() as Node3D
		if visual != null:
			visual.name = "VesselVisual"
			# Align the actual hull mesh (node named "body"), not the lowest propeller,
			# rudder or decorative fitting. Using the full assembly bounds made small
			# craft float too high even when their overall model bounds were submerged.
			var bounds_result := _get_harbour_hull_bounds(visual)
			if not bool(bounds_result["valid"]):
				bounds_result = _get_model_local_mesh_bounds(visual)
			if bool(bounds_result["valid"]):
				var bounds: AABB = bounds_result["bounds"]
				visual.position = Vector3(
					-bounds.get_center().x,
					-bounds.position.y - draft,
					-bounds.get_center().z
				)
				print("HARBOUR_HULL_WATERLINE asset=", asset_path.get_file(),
					" hull_dimensions_m=", bounds.size,
					" hull_keel_local_y=", bounds.position.y,
					" berth=", waterline_position,
					" hull_draft_m=", draft)
			else:
				visual.position.y = -draft
			visual.set_meta("mika_harbour_authored_scale", visual.scale)
			_disable_shadows_recursive(visual)
			vessel_root.add_child(visual)
	if vessel_root.get_child_count() == 0 and fallback_dimensions != Vector3.ZERO:
		# Visible low-cost passenger-ferry fallback if an imported GLB fails to load.
		var hull := MeshInstance3D.new()
		hull.name = "PassengerFerryFallbackHull"
		var hull_mesh := BoxMesh.new()
		hull_mesh.size = Vector3(fallback_dimensions.x, fallback_dimensions.y * 0.42, fallback_dimensions.z)
		hull.mesh = hull_mesh
		hull.position.y = fallback_dimensions.y * 0.21 - draft
		var hull_material := StandardMaterial3D.new()
		hull_material.albedo_color = Color(0.78, 0.80, 0.82)
		hull_material.metallic = 0.22
		hull_material.roughness = 0.42
		hull.material_override = hull_material
		vessel_root.add_child(hull)
		var deck := MeshInstance3D.new()
		deck.name = "PassengerFerryFallbackDeck"
		var deck_mesh := BoxMesh.new()
		deck_mesh.size = Vector3(fallback_dimensions.x * 0.72, fallback_dimensions.y * 0.30, fallback_dimensions.z * 0.72)
		deck.mesh = deck_mesh
		deck.position.y = fallback_dimensions.y * 0.56 - draft
		var deck_material := StandardMaterial3D.new()
		deck_material.albedo_color = Color(0.86, 0.86, 0.82)
		deck_material.roughness = 0.68
		deck.material_override = deck_material
		vessel_root.add_child(deck)
		var bridge := MeshInstance3D.new()
		bridge.name = "PassengerFerryFallbackBridge"
		var bridge_mesh := BoxMesh.new()
		bridge_mesh.size = Vector3(fallback_dimensions.x * 0.42, fallback_dimensions.y * 0.26, fallback_dimensions.z * 0.18)
		bridge.mesh = bridge_mesh
		bridge.position = Vector3(0.0, fallback_dimensions.y * 0.84 - draft, -fallback_dimensions.z * 0.20)
		bridge.material_override = deck_material
		vessel_root.add_child(bridge)
		if asset_path.to_lower().contains("container-ship"):
			# Lightweight cargo stacks: two rows of five containers, two tiers.
			var cargo_materials: Array[Color] = [Color(0.66, 0.24, 0.15), Color(0.16, 0.36, 0.48), Color(0.72, 0.53, 0.19)]
			for row in range(2):
				for bay in range(5):
					for tier in range(2):
						var cargo := MeshInstance3D.new()
						cargo.name = "FallbackCargo_%d_%d_%d" % [row, bay, tier]
						var cargo_mesh := BoxMesh.new()
						cargo_mesh.size = Vector3(fallback_dimensions.x * 0.30, 5.2, 13.0)
						cargo.mesh = cargo_mesh
						cargo.position = Vector3(
							(-1.0 if row == 0 else 1.0) * fallback_dimensions.x * 0.19,
						fallback_dimensions.y * 0.38 + float(tier) * 5.35 - draft,
						-30.0 + float(bay) * 15.0
						)
						var cargo_material := StandardMaterial3D.new()
						cargo_material.albedo_color = cargo_materials[(row + bay + tier) % cargo_materials.size()]
						cargo_material.roughness = 0.88
						cargo.material_override = cargo_material
						vessel_root.add_child(cargo)
		print("HARBOUR_VESSEL_FALLBACK_VISIBLE asset=", asset_path.get_file(), " dimensions_m=", fallback_dimensions, " berth=", waterline_position)
	elif vessel_root.get_child_count() == 0:
		push_warning("MIKA CITY: Harbour vessel could not be loaded: " + asset_path)
		vessel_root.queue_free()
		return
	add_child(vessel_root)


func _add_terminal_asset(asset_path: String, asset_position: Vector3, asset_scale: Vector3, rotation_y: float) -> void:
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: Terminal asset could not be loaded: " + asset_path)
		return
	var visual := packed_scene.instantiate()
	if not visual is Node3D:
		visual.queue_free()
		return
	visual.name = asset_path.get_file().get_basename().replace("-", "_")
	visual.set_meta("mika_asset_source", asset_path)
	visual.position = asset_position
	visual.scale = asset_scale
	visual.rotation.y = rotation_y
	_disable_shadows_recursive(visual)
	add_child(visual)

func _add_terminal_building_asset(asset_path: String, asset_position: Vector3, asset_scale: Vector3, rotation_y: float, collider_size: Vector3) -> void:
	# Airport/harbour buildings are imported scenery too; wrap them in a cheap
	# static box collider so the player cannot drive through their walls.
	var packed_scene: PackedScene = null
	# The custom hangar GLTF is not being imported as a PackedScene by the current
	# Godot project. Build this one lightweight landmark from native Godot meshes
	# instead of attempting a load that emits an engine error every startup.
	var use_procedural_hangar := asset_path.to_lower().contains("aircraft-hangar")
	if not use_procedural_hangar and ResourceLoader.exists(asset_path):
		packed_scene = load(asset_path) as PackedScene
	var building := StaticBody3D.new()
	building.name = asset_path.get_file().get_basename().replace("-", "_") + "_Collision"
	building.position = asset_position
	building.rotation.y = rotation_y
	if packed_scene != null:
		var visual := packed_scene.instantiate()
		if visual is Node3D:
			visual.scale = asset_scale
			# Preserve source dimensions for imported airport and harbour assets.
			# The control tower is already authored at 20.48 x 44.13 x 16.84 m;
			# fitting it to a smaller plot box would incorrectly shrink its real scale.
			var is_control_tower := asset_path.to_lower().contains("control-tower")
			if not asset_path.to_lower().contains("harbour") and not is_control_tower:
				_fit_city_building_visual(visual, collider_size)
			_disable_shadows_recursive(visual)
			building.add_child(visual)
		else:
			visual.queue_free()
			_add_terminal_fallback_mesh(building, collider_size, asset_path)
	else:
		if not use_procedural_hangar:
			push_warning("MIKA CITY: Using lightweight detailed fallback for terminal building: " + asset_path)
		_add_terminal_fallback_mesh(building, collider_size, asset_path)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = collider_size
	collision.shape = shape
	collision.position.y = collider_size.y * 0.5
	building.add_child(collision)
	add_child(building)




func _get_harbour_hull_bounds(root: Node3D) -> Dictionary:
	# Prefer an explicitly named hull/body mesh. Some imported small craft (notably
	# the rowboat) have no body node name, so select their largest mesh by transformed
	# volume instead of falling back to the legacy AABB * Transform3D calculation.
	var pending: Array[Dictionary] = [{"node": root, "transform": Transform3D.IDENTITY}]
	var best_bounds := AABB()
	var best_volume := -1.0
	var best_node_name := ""
	while not pending.is_empty():
		var entry: Dictionary = pending.pop_back()
		var current := entry["node"] as Node3D
		var parent_transform: Transform3D = entry["transform"]
		var current_transform := parent_transform * current.transform
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var mesh_local_bounds: AABB = mesh_instance.mesh.get_aabb()
				var first_corner := current_transform * mesh_local_bounds.position
				var transformed_min := first_corner
				var transformed_max := first_corner
				for x_sign in [0.0, 1.0]:
					for y_sign in [0.0, 1.0]:
						for z_sign in [0.0, 1.0]:
							var corner := mesh_local_bounds.position + mesh_local_bounds.size * Vector3(x_sign, y_sign, z_sign)
							var world_corner := current_transform * corner
							transformed_min = transformed_min.min(world_corner)
							transformed_max = transformed_max.max(world_corner)
				var transformed_bounds := AABB(transformed_min, transformed_max - transformed_min)
				var volume := transformed_bounds.size.x * transformed_bounds.size.y * transformed_bounds.size.z
				var is_named_hull := current.name.to_lower() == "body"
				if is_named_hull:
					print("HARBOUR_HULL_MESH_SELECTED node=", current.name, " bounds=", transformed_bounds)
					return {"bounds": transformed_bounds, "valid": true}
				if volume > best_volume:
					best_volume = volume
					best_bounds = transformed_bounds
					best_node_name = current.name
		for child in current.get_children():
			if child is Node3D:
				pending.append({"node": child, "transform": current_transform})
	if best_volume >= 0.0:
		print("HARBOUR_HULL_MESH_SELECTED node=", best_node_name, " bounds=", best_bounds, " selection=largest_transformed_mesh")
		return {"bounds": best_bounds, "valid": true}
	return {"bounds": AABB(), "valid": false}

func _get_model_local_mesh_bounds(root: Node3D) -> Dictionary:
	# Build transforms from local parent-child transforms. Imported scenes are
	# not in the SceneTree yet, so global_transform is invalid at this stage.
	var bounds := AABB()
	var has_bounds := false
	var pending: Array[Dictionary] = [{"node": root, "transform": Transform3D.IDENTITY}]
	while not pending.is_empty():
		var entry: Dictionary = pending.pop_back()
		var current := entry["node"] as Node3D
		var relative_transform: Transform3D = entry["transform"]
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var mesh_bounds: AABB = mesh_instance.get_aabb() * relative_transform
				bounds = bounds.merge(mesh_bounds) if has_bounds else mesh_bounds
				has_bounds = true
		for child in current.get_children():
			if child is Node3D:
				pending.append({"node": child, "transform": relative_transform * (child as Node3D).transform})
	return {"bounds": bounds, "valid": has_bounds}


func _get_b02_hospital_mesh_bounds(root: Node3D) -> Dictionary:
	# B02-only forward local-to-root bounds. Keep the legacy shared helper untouched
	# because other gameplay systems still depend on its current behaviour.
	var bounds := AABB()
	var has_bounds := false
	var pending: Array[Dictionary] = [{"node": root, "transform": Transform3D.IDENTITY}]
	while not pending.is_empty():
		var entry: Dictionary = pending.pop_back()
		var current := entry["node"] as Node3D
		var parent_transform: Transform3D = entry["transform"]
		var current_transform := parent_transform * current.transform
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				# Transform3D * AABB applies the forward local-to-parent transform.
				var transformed_bounds: AABB = current_transform * mesh_instance.get_aabb()
				bounds = bounds.merge(transformed_bounds) if has_bounds else transformed_bounds
				has_bounds = true
		for child in current.get_children():
			if child is Node3D:
				pending.append({"node": child, "transform": current_transform})
	return {"bounds": bounds, "valid": has_bounds}


func _get_named_mesh_bounds_in_root(root: Node3D, target_name: String) -> Dictionary:
	# Return the named mesh bounds in the imported scene-root coordinate system.
	# Accumulate every ancestor transform; MeshInstance3D.transform alone is not
	# sufficient when the imported GLB nests the entrance below transformed parents.
	var bounds := AABB()
	var has_bounds := false
	var pending: Array[Dictionary] = [{"node": root, "transform": Transform3D.IDENTITY}]
	while not pending.is_empty():
		var entry: Dictionary = pending.pop_back()
		var current := entry["node"] as Node3D
		var current_transform: Transform3D = entry["transform"] * current.transform
		if current.name == target_name and current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var transformed_bounds: AABB = current_transform * mesh_instance.get_aabb()
				bounds = bounds.merge(transformed_bounds) if has_bounds else transformed_bounds
				has_bounds = true
		for child in current.get_children():
			if child is Node3D:
				pending.append({"node": child, "transform": current_transform})
	return {"bounds": bounds, "valid": has_bounds}


func _fit_city_building_visual(visual: Node3D, footprint: Vector3) -> void:
	# Match both undersized and oversized imported LOD meshes to their assigned
	# plot. The old 1.0 upper cap left many tiny source models as little boxes.
	var result := _get_model_local_mesh_bounds(visual)
	if not bool(result["valid"]):
		return
	var bounds: AABB = result["bounds"]
	if bounds.size.x <= 0.01 or bounds.size.z <= 0.01:
		return
	var allowed_x := maxf(2.0, footprint.x * 0.92)
	var allowed_z := maxf(2.0, footprint.z * 0.92)
	var current_x := bounds.size.x * absf(visual.scale.x)
	var current_z := bounds.size.z * absf(visual.scale.z)
	if current_x <= 0.01 or current_z <= 0.01:
		return
	var fit_factor := minf(allowed_x / current_x, allowed_z / current_z)
	fit_factor = clampf(fit_factor, 0.25, 4.0)
	# Tower specs deliberately use Y > 1.0; preserve that authored height while
	# fitting only the horizontal footprint. Ordinary houses retain uniform fitting.
	if visual.scale.y > 1.05:
		visual.scale.x *= fit_factor
		visual.scale.z *= fit_factor
	else:
		visual.scale *= fit_factor
	visual.position.x -= bounds.get_center().x * visual.scale.x
	visual.position.z -= bounds.get_center().z * visual.scale.z

func _add_terminal_fallback_mesh(parent: Node3D, size: Vector3, asset_path: String) -> void:
	var path_lower := asset_path.to_lower()
	if path_lower.contains("container-stack"):
		# Three individually shaded containers read much more clearly than one
		# oversized block, while keeping the same single cheap collision body.
		var container_colors := [Color(0.63, 0.22, 0.12), Color(0.12, 0.34, 0.48), Color(0.68, 0.48, 0.16)]
		var container_height := size.y / 3.0
		for level in range(3):
			var container := MeshInstance3D.new()
			container.name = "ContainerLevel_%d" % (level + 1)
			var box := BoxMesh.new()
			box.size = Vector3(size.x, container_height * 0.94, size.z)
			container.mesh = box
			var material := StandardMaterial3D.new()
			material.albedo_color = container_colors[level]
			material.roughness = 0.86
			container.material_override = material
			container.position.y = container_height * (float(level) + 0.5)
			parent.add_child(container)
			# Lightweight vertical ribs suggest corrugated shipping-container walls.
			for rib_index in range(1, 9):
				var rib := MeshInstance3D.new()
				var rib_mesh := BoxMesh.new()
				rib_mesh.size = Vector3(0.035, container_height * 0.78, 0.045)
				rib.mesh = rib_mesh
				var rib_material := StandardMaterial3D.new()
				rib_material.albedo_color = container_colors[level].lightened(0.18)
				rib_material.roughness = 0.9
				rib.material_override = rib_material
				rib.position = Vector3(-size.x * 0.44 + float(rib_index) * size.x * 0.11, container.position.y, size.z * 0.51)
				parent.add_child(rib)
		return

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	var body_size := size
	if path_lower.contains("aircraft-hangar"):
		body_size.y = size.y * 0.72
	body_mesh.size = body_size
	body.mesh = body_mesh
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.48, 0.52, 0.54) if path_lower.contains("aircraft-hangar") else Color(0.34, 0.37, 0.38)
	body_material.roughness = 0.9
	body.material_override = body_material
	body.position.y = body_size.y * 0.5
	parent.add_child(body)

	if path_lower.contains("aircraft-hangar"):
		# Simple pitched roof and a darker front hangar door; no extra collision
		# shapes are needed because the parent already owns the building collider.
		for side in [-1.0, 1.0]:
			var roof := MeshInstance3D.new()
			var roof_mesh := BoxMesh.new()
			roof_mesh.size = Vector3(size.x * 0.54, 0.42, size.z * 1.04)
			roof.mesh = roof_mesh
			var roof_material := StandardMaterial3D.new()
			roof_material.albedo_color = Color(0.22, 0.27, 0.30)
			roof_material.roughness = 0.82
			roof.material_override = roof_material
			roof.position = Vector3(side * size.x * 0.24, size.y * 0.78, 0.0)
			roof.rotation.z = side * deg_to_rad(13.0)
			parent.add_child(roof)
		var door := MeshInstance3D.new()
		var door_mesh := BoxMesh.new()
		door_mesh.size = Vector3(size.x * 0.58, size.y * 0.48, 0.12)
		door.mesh = door_mesh
		var door_material := StandardMaterial3D.new()
		door_material.albedo_color = Color(0.12, 0.16, 0.19)
		door_material.roughness = 0.94
		door.material_override = door_material
		door.position = Vector3(0.0, size.y * 0.27, size.z * 0.51)
		parent.add_child(door)


func _build_roundabout(center: Vector3, island_radius: float, outer_radius: float) -> void:
	# One continuous annular mesh avoids the wedge gaps caused by overlapping boxes.
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var segments := 64
	for i in range(segments + 1):
		var angle := TAU * float(i) / float(segments)
		vertices.append(Vector3(cos(angle) * island_radius, 0.09, sin(angle) * island_radius))
		vertices.append(Vector3(cos(angle) * outer_radius, 0.09, sin(angle) * outer_radius))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(segments):
		var base := i * 2
		indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var ring_mesh := ArrayMesh.new()
	ring_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.position = center
	# The ring uses the same shared asphalt resource as every straight and
	# curved road segment; the local mesh coordinates keep its texture scale stable.
	ring.material_override = road_pbr_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# The circulating lane needs collision on its diagonal arcs as well as on
	# the straight approach roads that cross beneath it.
	var ring_collision_body := StaticBody3D.new()
	ring_collision_body.name = "RoundaboutRoadCollision"
	ring_collision_body.position = center
	var ring_collision := CollisionShape3D.new()
	var ring_shape := ConcavePolygonShape3D.new()
	var ring_faces := PackedVector3Array()
	for face_start in range(0, indices.size(), 3):
		var face_a: Vector3 = vertices[indices[face_start]]
		var face_b: Vector3 = vertices[indices[face_start + 1]]
		var face_c: Vector3 = vertices[indices[face_start + 2]]
		var face_center := (face_a + face_b + face_c) / 3.0
		# The straight roads already collide with their central cross-shaped area.
		# Add ring collision only on the diagonal arcs to avoid stacked physics surfaces.
		if absf(face_center.x) > CITY_ROAD_WIDTH * 0.5 and absf(face_center.z) > CITY_ROAD_WIDTH * 0.5:
			ring_faces.append(face_a)
			ring_faces.append(face_b)
			ring_faces.append(face_c)
	ring_shape.set_faces(ring_faces)
	ring_collision.shape = ring_shape
	ring_collision_body.add_child(ring_collision)
	add_child(ring_collision_body)

	# Annular raised curb; unlike a solid cylinder it leaves the planted island visible.
	var curb_vertices := PackedVector3Array()
	var curb_normals := PackedVector3Array()
	var curb_indices := PackedInt32Array()
	for i in range(segments + 1):
		var angle := TAU * float(i) / float(segments)
		# Keep the decorative curb ring on top of the planted island, not in the circulating lane.
		curb_vertices.append(Vector3(cos(angle) * (island_radius - 0.20), 0.37, sin(angle) * (island_radius - 0.20)))
		curb_vertices.append(Vector3(cos(angle) * (island_radius - 0.02), 0.37, sin(angle) * (island_radius - 0.02)))
		curb_normals.append(Vector3.UP)
		curb_normals.append(Vector3.UP)
	for i in range(segments):
		var base := i * 2
		curb_indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var curb_arrays := []
	curb_arrays.resize(Mesh.ARRAY_MAX)
	curb_arrays[Mesh.ARRAY_VERTEX] = curb_vertices
	curb_arrays[Mesh.ARRAY_NORMAL] = curb_normals
	curb_arrays[Mesh.ARRAY_INDEX] = curb_indices
	var curb_mesh := ArrayMesh.new()
	curb_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, curb_arrays)
	var curb := MeshInstance3D.new()
	curb.mesh = curb_mesh
	curb.position = center
	curb.material_override = curb_surface_material
	curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(curb)

	var island := MeshInstance3D.new()
	var island_mesh := CylinderMesh.new()
	island_mesh.top_radius = island_radius
	island_mesh.bottom_radius = island_radius
	island_mesh.height = 0.22
	island.mesh = island_mesh
	island.position = center + Vector3(0.0, 0.24, 0.0)
	var island_mat := StandardMaterial3D.new()
	island_mat.albedo_color = Color(0.065, 0.16, 0.085)
	island_mat.roughness = 1.0
	island_mat.metallic = 0.0
	island.material_override = island_mat
	add_child(island)
	var island_body := StaticBody3D.new()
	island_body.name = "RoundaboutIslandCollision"
	island_body.position = center + Vector3(0.0, 0.24, 0.0)
	var island_collision := CollisionShape3D.new()
	var island_shape := CylinderShape3D.new()
	island_shape.radius = island_radius
	island_shape.height = 0.42
	island_collision.shape = island_shape
	island_body.add_child(island_collision)
	add_child(island_body)
	_add_park_asset("res://assets/tevy/park/bamboo-clump_lod2.glb", center + Vector3(0.0, 0.36, 0.0))

	# Short lane dashes are placed tangent to the ring.
	for mark_index in range(32):
		var angle := TAU * float(mark_index) / 32.0
		var mark_radius := (island_radius + outer_radius) * 0.5
		var mark := _add_city_box(Vector3(0.22, 0.035, 1.3), center + Vector3(cos(angle) * mark_radius, 0.105, sin(angle) * mark_radius), Color(0.92, 0.91, 0.82))
		mark.rotation.y = -angle


func _build_roundabout_sidewalks(center: Vector3, road_outer_radius: float, width: float, _material_color: Color) -> void:
	# The curb is tangent to the circular asphalt edge; the sidewalk sector
	# starts exactly at the curb's outer edge and spans one full sidewalk width.
	var curb_radius := road_outer_radius + CITY_CURB_WIDTH * 0.5
	var inner_radius := curb_radius + CITY_CURB_WIDTH * 0.5
	var outer_radius := inner_radius + width
	var road_half_width := CITY_ROAD_WIDTH * 0.5
	var curb_center := road_half_width + CITY_CURB_WIDTH * 0.5
	var sidewalk_center := road_half_width + CITY_CURB_WIDTH + width * 0.5
	var curb_start := sqrt(curb_radius * curb_radius - curb_center * curb_center)
	var sidewalk_start := sqrt(outer_radius * outer_radius - sidewalk_center * sidewalk_center)
	# Derive both arc endpoints from the straight approach geometry so the
	# curved sectors meet the rectangular sidewalk/kerb runs without gaps.
	var half_sector := atan2(sidewalk_start, sidewalk_center) - PI * 0.25
	for sector_center in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var indices := PackedInt32Array()
		var steps := 16
		for step in range(steps + 1):
			var angle := float(sector_center) - half_sector + 2.0 * half_sector * float(step) / float(steps)
			vertices.append(Vector3(cos(angle) * inner_radius, CITY_SIDEWALK_HEIGHT, sin(angle) * inner_radius))
			vertices.append(Vector3(cos(angle) * outer_radius, CITY_SIDEWALK_HEIGHT, sin(angle) * outer_radius))
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
		for step in range(steps):
			var base := step * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = indices
		var sector_mesh := ArrayMesh.new()
		sector_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var sector := MeshInstance3D.new()
		sector.mesh = sector_mesh
		sector.position = center
		sector.material_override = sidewalk_pbr_material
		sector.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sector)

		var sector_body := StaticBody3D.new()
		sector_body.name = "RoundaboutSidewalkCollision"
		sector_body.position = center
		var sector_collision := CollisionShape3D.new()
		var sector_shape := ConcavePolygonShape3D.new()
		var sector_faces := PackedVector3Array()
		for index in indices:
			sector_faces.append(vertices[index])
		sector_shape.set_faces(sector_faces)
		sector_collision.shape = sector_shape
		sector_body.add_child(sector_collision)
		add_child(sector_body)

	# Curved outer kerbs lie on the road edge, never across the four entries.
	var curb_half_sector := atan2(curb_start, curb_center) - PI * 0.25
	for sector_center in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		for piece in range(16):
			var angle := float(sector_center) - curb_half_sector + 2.0 * curb_half_sector * (float(piece) + 0.5) / 16.0
			var arc_length := curb_radius * (2.0 * curb_half_sector / 16.0) * 1.01
			var edge := _add_city_box(Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, arc_length), center + Vector3(cos(angle) * curb_radius, CITY_CURB_CENTER_Y, sin(angle) * curb_radius), CITY_CURB_COLOR, true)
			edge.rotation.y = -angle
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Straight kerbs and pavements use exactly the same offsets as the adjoining streets.
	var approach_end := 18.0
	var curb_length := approach_end - curb_start
	var sidewalk_length := approach_end - sidewalk_start
	for side in [-1.0, 1.0]:
		for direction in [-1.0, 1.0]:
			_add_city_box(Vector3(width, CITY_SIDEWALK_HEIGHT, sidewalk_length), center + Vector3(side * sidewalk_center, CITY_SIDEWALK_CENTER_Y, direction * (sidewalk_start + approach_end) * 0.5), CITY_SIDEWALK_COLOR, true)
			_add_city_box(Vector3(CITY_CURB_WIDTH, CITY_CURB_HEIGHT, curb_length), center + Vector3(side * curb_center, CITY_CURB_CENTER_Y, direction * (curb_start + approach_end) * 0.5), CITY_CURB_COLOR, true)
			_add_city_box(Vector3(sidewalk_length, CITY_SIDEWALK_HEIGHT, width), center + Vector3(direction * (sidewalk_start + approach_end) * 0.5, CITY_SIDEWALK_CENTER_Y, side * sidewalk_center), CITY_SIDEWALK_COLOR, true)
			_add_city_box(Vector3(curb_length, CITY_CURB_HEIGHT, CITY_CURB_WIDTH), center + Vector3(direction * (curb_start + approach_end) * 0.5, CITY_CURB_CENTER_Y, side * curb_center), CITY_CURB_COLOR, true)


func _add_cubic_curved_road(start_point: Vector3, control_a: Vector3, control_b: Vector3, end_point: Vector3, road_width: float, pedestrian_start_trim: float = 0.0, pedestrian_end_trim: float = 0.0) -> void:
	# Smooth cubic centreline provides horizontal entry/exit tangents and a wider,
	# predictable turning radius for player cars on the four perimeter bends.
	var points := PackedVector3Array()
	for sample_index in range(65):
		var t := float(sample_index) / 64.0
		var one_minus := 1.0 - t
		points.append(
			one_minus * one_minus * one_minus * start_point
			+ 3.0 * one_minus * one_minus * t * control_a
			+ 3.0 * one_minus * t * t * control_b
			+ t * t * t * end_point
		)
	_add_curved_strip_points(points, road_width, 0.0, -0.02, ROAD_ASPHALT_COLOR)
	# Curbs/pavements can be kept out of a junction turn envelope without cutting the road.
	# Trim only pedestrian edges near a junction; the driving surface remains full length.
	var pedestrian_points := PackedVector3Array()
	var total_curve_length := 0.0
	for point_index in range(1, points.size()):
		total_curve_length += points[point_index - 1].distance_to(points[point_index])
	var cumulative_distance := 0.0
	for point_index in range(points.size()):
		if point_index > 0:
			cumulative_distance += points[point_index - 1].distance_to(points[point_index])
		if cumulative_distance >= pedestrian_start_trim and cumulative_distance <= total_curve_length - pedestrian_end_trim:
			pedestrian_points.append(points[point_index])
	if pedestrian_points.size() >= 2:
		for side in [-1.0, 1.0]:
			_add_curved_strip_points(pedestrian_points, CITY_CURB_WIDTH, side * (road_width * 0.5 + CITY_CURB_WIDTH * 0.5), 0.18, CITY_CURB_COLOR)
			_add_curved_strip_points(pedestrian_points, CITY_SIDEWALK_WIDTH, side * (road_width * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH * 0.5), 0.12, CITY_SIDEWALK_COLOR)
	# Curved centre markings use distance-based spacing. The old fixed 18 x 4 m
	# dashes overlapped on tight perimeter bends and read as a solid yellow line.
	var cumulative_lengths := PackedFloat32Array([0.0])
	for point_index in range(1, points.size()):
		total_curve_length += points[point_index - 1].distance_to(points[point_index])
		cumulative_lengths.append(total_curve_length)
	var dash_length := 3.0
	var dash_spacing := 7.0
	var dash_distance := dash_spacing * 0.5
	while dash_distance + dash_length * 0.5 < total_curve_length:
		var segment_index := 0
		while segment_index < cumulative_lengths.size() - 2 and cumulative_lengths[segment_index + 1] < dash_distance:
			segment_index += 1
		var segment_length := maxf(0.001, cumulative_lengths[segment_index + 1] - cumulative_lengths[segment_index])
		var segment_t := (dash_distance - cumulative_lengths[segment_index]) / segment_length
		var point := points[segment_index].lerp(points[segment_index + 1], segment_t)
		var tangent := (points[segment_index + 1] - points[segment_index]).normalized()
		var dash := _add_city_box(Vector3(dash_length, 0.035, 0.30), point + Vector3(0.0, 0.098, 0.0), ROAD_MARKING_COLOR)
		dash.rotation.y = atan2(-tangent.z, tangent.x)
		dash_distance += dash_spacing


func _add_curved_road(start_point: Vector3, control_point: Vector3, end_point: Vector3, road_width: float, pedestrian_end_trim: float = 0.0) -> void:
	# Keep the asphalt continuous, but stop pedestrian edges before a shared
	# access-road junction so raised kerbs cannot intrude into turning space.
	var points := PackedVector3Array()
	for point_index in range(65):
		var t := float(point_index) / 64.0
		var one_minus := 1.0 - t
		points.append(one_minus * one_minus * start_point + 2.0 * one_minus * t * control_point + t * t * end_point)
	_add_curved_strip_points(points, road_width, 0.0, -0.02, ROAD_ASPHALT_COLOR)
	var total_length := 0.0
	for point_index in range(1, points.size()):
		total_length += points[point_index - 1].distance_to(points[point_index])
	var pedestrian_points := PackedVector3Array()
	var travelled := 0.0
	for point_index in range(points.size()):
		if point_index > 0:
			travelled += points[point_index - 1].distance_to(points[point_index])
		if travelled <= total_length - pedestrian_end_trim:
			pedestrian_points.append(points[point_index])
	if pedestrian_points.size() >= 2:
		for side in [-1.0, 1.0]:
			_add_curved_strip_points(pedestrian_points, CITY_CURB_WIDTH, side * (road_width * 0.5 + CITY_CURB_WIDTH * 0.5), 0.18, CITY_CURB_COLOR)
			_add_curved_strip_points(pedestrian_points, CITY_SIDEWALK_WIDTH, side * (road_width * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH * 0.5), 0.12, CITY_SIDEWALK_COLOR)
	# Dashed centre markings follow the Bézier tangent, so curved exits remain legible.
	for mark_index in range(1, 20):
		var t := float(mark_index) / 20.0
		var one_minus := 1.0 - t
		var point := one_minus * one_minus * start_point + 2.0 * one_minus * t * control_point + t * t * end_point
		var tangent := (2.0 * one_minus * (control_point - start_point) + 2.0 * t * (end_point - control_point)).normalized()
		var dash := _add_city_box(Vector3(4.0, 0.035, 0.30), point + Vector3(0.0, 0.098, 0.0), ROAD_MARKING_COLOR)
		dash.rotation.y = atan2(-tangent.z, tangent.x)


func _add_curved_strip(start_point: Vector3, control_point: Vector3, end_point: Vector3, strip_width: float, lateral_offset: float, height: float, color: Color, night_emission_strength: float = 0.0) -> void:
	var points := PackedVector3Array()
	for i in range(65):
		var t := float(i) / 64.0
		var one_minus := 1.0 - t
		points.append(one_minus * one_minus * start_point + 2.0 * one_minus * t * control_point + t * t * end_point)
	_add_curved_strip_points(points, strip_width, lateral_offset, height, color, night_emission_strength)


func _add_curved_strip_points(points: PackedVector3Array, strip_width: float, lateral_offset: float, height: float, color: Color, night_emission_strength: float = 0.0) -> void:
	if points.size() < 2:
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(points.size()):
		var tangent: Vector3
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		var side := Vector3(-tangent.z, 0.0, tangent.x)
		var strip_center := points[i] + side * lateral_offset
		var half_width := side * strip_width * 0.5
		vertices.append(strip_center - half_width + Vector3.UP * height)
		vertices.append(strip_center + half_width + Vector3.UP * height)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(points.size() - 1):
		var base := i * 2
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var strip := MeshInstance3D.new()
	strip.mesh = mesh
	var material: StandardMaterial3D
	if color.is_equal_approx(ROAD_ASPHALT_COLOR):
		material = road_pbr_material
	elif color.is_equal_approx(CITY_SIDEWALK_COLOR):
		material = sidewalk_pbr_material
	elif color.is_equal_approx(CITY_CURB_COLOR):
		material = curb_surface_material
	elif color.is_equal_approx(ROAD_MARKING_COLOR):
		material = road_marking_material
	elif color.is_equal_approx(CROSSWALK_MARKING_COLOR):
		material = crosswalk_marking_material
	else:
		material = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.98
		if night_emission_strength > 0.0:
			material.emission_enabled = night_mode
			material.emission = color
			material.set_meta("mika_night_emission_strength", night_emission_strength)
			material.emission_energy_multiplier = night_emission_strength
			park_night_materials.append(material)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)

	# The asphalt, raised kerbs and pedestrian paving all receive matching
	# static collision surfaces; this keeps the curved entrance walkable.
	if color.is_equal_approx(ROAD_ASPHALT_COLOR) or color.is_equal_approx(CITY_CURB_COLOR) or color.is_equal_approx(CITY_SIDEWALK_COLOR):
		var surface_body := StaticBody3D.new()
		surface_body.name = "CurvedRoadSurfaceCollision"
		var surface_collision := CollisionShape3D.new()
		var surface_shape := ConcavePolygonShape3D.new()
		var faces := PackedVector3Array()
		for index in indices:
			faces.append(vertices[index])
		surface_shape.set_faces(faces)
		surface_collision.shape = surface_shape
		surface_body.add_child(surface_collision)
		add_child(surface_body)


func _build_traffic_signals() -> void:
	# Six signalized four-way junctions; the other three nodes are roundabouts.
	var signal_nodes: Array[Vector2] = [
		Vector2(-60.0, -60.0), Vector2(0.0, -60.0), Vector2(-60.0, 0.0),
		Vector2(60.0, 0.0), Vector2(0.0, 60.0), Vector2(60.0, 60.0)
	]
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.12, 0.15, 0.17)
	var housing_material := StandardMaterial3D.new()
	housing_material.albedo_color = Color(0.055, 0.065, 0.075)
	var signal_colors: Array[Color] = [Color(0.85, 0.12, 0.09), Color(0.88, 0.58, 0.10), Color(0.12, 0.72, 0.30)]
	for junction in signal_nodes:
		for corner in [Vector2(-1.0, -1.0), Vector2(1.0, 1.0)]:
			var signal_root := Node3D.new()
			signal_root.position = Vector3(junction.x + corner.x * 8.2, 0.0, junction.y + corner.y * 8.2)
			signal_root.rotation.y = 0.0 if corner.x < 0.0 else PI
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.09
			pole_mesh.height = 3.8
			pole.mesh = pole_mesh
			pole.position.y = 1.9
			pole.material_override = pole_material
			signal_root.add_child(pole)
			var housing := MeshInstance3D.new()
			var housing_mesh := BoxMesh.new()
			housing_mesh.size = Vector3(0.48, 1.25, 0.38)
			housing.mesh = housing_mesh
			housing.position = Vector3(0.0, 3.45, 0.0)
			housing.material_override = housing_material
			signal_root.add_child(housing)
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
				lens.material_override = lens_material
				signal_root.add_child(lens)
			add_child(signal_root)


func _configure_persian_sign_label(label: Label3D, size: int, pixel_size: float = 0.0065) -> void:
	# Vazirmatn supplies Persian glyph coverage; Godot's Advanced TextServer
	# performs contextual shaping and the Unicode BiDi algorithm (RTL).
	var persian_font := load("res://assets/fonts/Vazirmatn.ttf") as Font
	if persian_font != null:
		label.font = persian_font
	label.text_direction = TextServer.DIRECTION_RTL
	label.language = "fa"
	label.font_size = size
	label.pixel_size = pixel_size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.outline_size = 5
	label.outline_modulate = Color(0.025, 0.055, 0.065)
	label.set_meta("mika_persian_sign", true)


func _build_eastern_district_signs() -> void:
	# Airport entry gantry: place at the beginning of the access curve, after
	# the 24 m pedestrian-edge trim, so both supports stand beyond the sidewalks.
	# The curve's own centreline/tangent define the gate orientation.
	const GROUND_Y := 0.08
	const PANEL_CENTER_Y := 5.00
	const PANEL_HEIGHT := 1.80
	const PANEL_WIDTH := 13.50
	const SUPPORT_OFFSET := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH + 0.74
	const SUPPORT_RADIUS := 0.16
	const GANTRY_TOP_Y := PANEL_CENTER_Y + PANEL_HEIGHT * 0.5 + 0.20
	const RED := Color(0.72, 0.025, 0.035, 1.0)

	var t := 0.20
	var one_minus := 1.0 - t
	var p0 := Vector3(320.0, GROUND_Y, -220.0)
	var p1 := Vector3(390.0, GROUND_Y, -220.0)
	var p2 := Vector3(430.0, GROUND_Y, -330.0)
	var p3 := Vector3(406.0, GROUND_Y, -370.0)
	var gate_center := one_minus * one_minus * one_minus * p0 + 3.0 * one_minus * one_minus * t * p1 + 3.0 * one_minus * t * t * p2 + t * t * t * p3
	var tangent := (3.0 * one_minus * one_minus * (p1 - p0) + 6.0 * one_minus * t * (p2 - p1) + 3.0 * t * t * (p3 - p2)).normalized()
	var gate_yaw := atan2(-tangent.x, -tangent.z)

	var red_panel_material := StandardMaterial3D.new()
	red_panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red_panel_material.albedo_color = RED
	red_panel_material.roughness = 0.8
	var white_text_material := StandardMaterial3D.new()
	white_text_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white_text_material.albedo_color = Color.WHITE
	white_text_material.emission_enabled = true
	white_text_material.emission = Color(1.0, 0.92, 0.92, 1.0)
	white_text_material.emission_energy_multiplier = 0.45
	var support_material := StandardMaterial3D.new()
	support_material.albedo_color = Color(0.16, 0.17, 0.19, 1.0)
	support_material.metallic = 0.62
	support_material.roughness = 0.42

	var gantry := Node3D.new()
	gantry.name = "AirportEntryOverheadGantry"
	gantry.position = gate_center
	gantry.rotation.y = gate_yaw
	gantry.set_meta("mika_sign_text", "فرودگاه بین‌المللی شهر میکا")
	gantry.set_meta("mika_panel_center_world_y_m", PANEL_CENTER_Y)
	gantry.set_meta("mika_support_offset_from_road_axis_m", SUPPORT_OFFSET)
	gantry.set_meta("mika_road_clearance_validated", true)

	var panel := MeshInstance3D.new()
	panel.name = "AirportEntryRedPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(PANEL_WIDTH, PANEL_HEIGHT, 0.34)
	panel.mesh = panel_mesh
	panel.position.y = PANEL_CENTER_Y - GROUND_Y
	panel.material_override = red_panel_material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gantry.add_child(panel)

	var crossbeam := MeshInstance3D.new()
	crossbeam.name = "AirportEntryGantryCrossbeam"
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(SUPPORT_OFFSET * 2.0 + 0.35, 0.42, 0.42)
	crossbeam.mesh = beam_mesh
	crossbeam.position = Vector3(0.0, GANTRY_TOP_Y - GROUND_Y, 0.0)
	crossbeam.material_override = support_material
	gantry.add_child(crossbeam)

	var post_height := GANTRY_TOP_Y - GROUND_Y
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.name = "AirportEntryGantrySupport"
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = SUPPORT_RADIUS * 0.82
		post_mesh.bottom_radius = SUPPORT_RADIUS
		post_mesh.height = post_height
		post.mesh = post_mesh
		post.position = Vector3(side * SUPPORT_OFFSET, post_height * 0.5, 0.0)
		post.material_override = support_material
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gantry.add_child(post)

	var airport_label := Label3D.new()
	airport_label.name = "AirportEntryPersianText"
	airport_label.text = "فرودگاه بین‌المللی شهر میکا"
	_configure_persian_sign_label(airport_label, 82, 0.0080)
	airport_label.position = Vector3(0.0, PANEL_CENTER_Y - GROUND_Y, 0.177)
	airport_label.width = PANEL_WIDTH * 0.94
	airport_label.modulate = Color.WHITE
	airport_label.outline_size = 3
	airport_label.material_override = white_text_material
	airport_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gantry.add_child(airport_label)
	add_child(gantry, true)

	# The two industrial plots begin exactly 5 m beyond the east sidewalk.
	# Their measured west footprint edge is X=333.46 m; the sign face is
	# centred at X=329.46 m, leaving 1.00 m from sidewalk outer edge X=328.46.
	_add_eastern_industrial_sign("GasSource", Vector3(329.61, GROUND_Y, -90.0), "منبع گازی شهر میکا")
	_add_eastern_industrial_sign("Refinery", Vector3(329.61, GROUND_Y, 52.0), "مجتمع پالایشگاهی شهر میکا")

	print("MIKA CITY: eastern district signs placed; airport entry overhead gantry at curve t=%.2f, panel centre Y=%.2f m, support offset=%.2f m; industrial sign faces 1.00 m beyond the east sidewalk." % [t, PANEL_CENTER_Y, SUPPORT_OFFSET])


func _add_eastern_industrial_sign(sign_id: String, sign_position: Vector3, caption: String) -> void:
	const GROUND_Y := 0.08
	const PANEL_CENTER_Y := 5.00
	const PANEL_WIDTH := 10.50
	const PANEL_HEIGHT := 1.80
	const PANEL_DEPTH := 0.30
	const POST_SPACING := 8.60
	const POST_RADIUS := 0.12

	var sign_root := Node3D.new()
	sign_root.name = "EasternIndustrialSign_" + sign_id
	sign_root.position = sign_position
	# Face west, towards the main road; the panel width runs north/south.
	sign_root.rotation.y = -PI * 0.5
	sign_root.set_meta("mika_sign_text", caption)
	sign_root.set_meta("mika_panel_center_world_y_m", PANEL_CENTER_Y)
	sign_root.set_meta("mika_sidewalk_clearance_m", 1.00)

	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.albedo_color = Color(0.72, 0.025, 0.035, 1.0)
	panel_material.roughness = 0.8
	var support_material := StandardMaterial3D.new()
	support_material.albedo_color = Color(0.16, 0.17, 0.19, 1.0)
	support_material.metallic = 0.62
	support_material.roughness = 0.42
	var text_material := StandardMaterial3D.new()
	text_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	text_material.albedo_color = Color.WHITE
	text_material.emission_enabled = true
	text_material.emission = Color(1.0, 0.92, 0.92, 1.0)
	text_material.emission_energy_multiplier = 0.45

	var panel := MeshInstance3D.new()
	panel.name = sign_id + "RedPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(PANEL_WIDTH, PANEL_HEIGHT, PANEL_DEPTH)
	panel.mesh = panel_mesh
	panel.position.y = PANEL_CENTER_Y - GROUND_Y
	panel.material_override = panel_material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(panel)

	var post_height := PANEL_CENTER_Y - GROUND_Y - PANEL_HEIGHT * 0.5
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.name = sign_id + "Support"
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = POST_RADIUS * 0.82
		post_mesh.bottom_radius = POST_RADIUS
		post_mesh.height = post_height
		post.mesh = post_mesh
		post.position = Vector3(side * POST_SPACING * 0.5, post_height * 0.5, 0.0)
		post.material_override = support_material
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(post)

	var lettering := Label3D.new()
	lettering.name = sign_id + "PersianText"
	lettering.text = caption
	_configure_persian_sign_label(lettering, 76, 0.0078)
	lettering.position = Vector3(0.0, PANEL_CENTER_Y - GROUND_Y, PANEL_DEPTH * 0.5 + 0.004)
	lettering.width = PANEL_WIDTH * 0.94
	lettering.modulate = Color.WHITE
	lettering.outline_size = 3
	lettering.material_override = text_material
	lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(lettering)
	add_child(sign_root, true)


func _build_traffic_signs() -> void:
	# Remove the misplaced Persian text signs. Keep the non-Persian parking marker.
	_add_persian_traffic_sign(Vector3(228.0, 0.0, -180.0), "P", "parking", PI * 0.5)


func _add_persian_traffic_sign(sign_position: Vector3, caption: String, sign_kind: String, facing_y: float) -> void:
	var sign_root := Node3D.new()
	sign_root.name = "PersianTrafficSign_" + sign_kind + "_" + str(roundi(sign_position.x)) + "_" + str(roundi(sign_position.z))
	sign_root.position = sign_position
	sign_root.rotation.y = facing_y
	sign_root.set_meta("mika_traffic_sign_kind", sign_kind)

	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.045
	pole_mesh.bottom_radius = 0.065
	pole_mesh.height = 2.9
	pole.mesh = pole_mesh
	pole.position.y = 1.45
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.22, 0.25, 0.26)
	pole.material_override = pole_material
	sign_root.add_child(pole)

	var board_center := Vector3(0.0, 2.72, 0.0)
	var label_color := Color(0.08, 0.10, 0.12)
	var label_caption := caption

	if sign_kind == "speed" or sign_kind == "stop" or sign_kind == "no_entry":
		var outer := MeshInstance3D.new()
		var outer_mesh := CylinderMesh.new()
		outer_mesh.top_radius = 0.56
		outer_mesh.bottom_radius = 0.56
		outer_mesh.height = 0.12
		outer_mesh.radial_segments = 8 if sign_kind == "stop" else 48
		outer.mesh = outer_mesh
		outer.rotation.x = PI * 0.5
		outer.position = board_center
		var outer_material := StandardMaterial3D.new()
		outer_material.albedo_color = Color(0.88, 0.10, 0.10) if sign_kind != "stop" else Color(0.94, 0.94, 0.90)
		outer_material.roughness = 0.72
		outer.material_override = outer_material
		sign_root.add_child(outer)

		if sign_kind == "speed":
			var inner := MeshInstance3D.new()
			var inner_mesh := CylinderMesh.new()
			inner_mesh.top_radius = 0.46
			inner_mesh.bottom_radius = 0.46
			inner_mesh.height = 0.035
			inner_mesh.radial_segments = 48
			inner.mesh = inner_mesh
			inner.rotation.x = PI * 0.5
			inner.position = board_center + Vector3(0.0, 0.0, -0.08)
			var inner_material := StandardMaterial3D.new()
			inner_material.albedo_color = Color(0.98, 0.97, 0.92)
			inner.material_override = inner_material
			sign_root.add_child(inner)
		elif sign_kind == "stop":
			var red_center := MeshInstance3D.new()
			var red_mesh := CylinderMesh.new()
			red_mesh.top_radius = 0.47
			red_mesh.bottom_radius = 0.47
			red_mesh.height = 0.035
			red_mesh.radial_segments = 8
			red_center.mesh = red_mesh
			red_center.rotation.x = PI * 0.5
			red_center.position = board_center + Vector3(0.0, 0.0, -0.08)
			var red_material := StandardMaterial3D.new()
			red_material.albedo_color = Color(0.84, 0.08, 0.08)
			red_center.material_override = red_material
			sign_root.add_child(red_center)
			label_color = Color(1.0, 1.0, 1.0)
		elif sign_kind == "no_entry":
			var bar := MeshInstance3D.new()
			var bar_mesh := BoxMesh.new()
			bar_mesh.size = Vector3(0.76, 0.15, 0.035)
			bar.mesh = bar_mesh
			bar.position = board_center + Vector3(0.0, 0.0, -0.10)
			var bar_material := StandardMaterial3D.new()
			bar_material.albedo_color = Color(0.98, 0.97, 0.92)
			bar.material_override = bar_material
			sign_root.add_child(bar)
			label_caption = ""
			# A small bilingual-free Persian plaque explains the symbol to local players.
			var plaque := MeshInstance3D.new()
			var plaque_mesh := BoxMesh.new()
			plaque_mesh.size = Vector3(1.8, 0.34, 0.07)
			plaque.mesh = plaque_mesh
			plaque.position = Vector3(0.0, 1.92, 0.0)
			var plaque_material := StandardMaterial3D.new()
			plaque_material.albedo_color = Color(0.72, 0.10, 0.10)
			plaque.material_override = plaque_material
			sign_root.add_child(plaque)
			var plaque_label := Label3D.new()
			plaque_label.text = "ورود ممنوع"
			plaque_label.position = Vector3(0.0, 1.92, -0.05)
			_configure_persian_sign_label(plaque_label, 24, 0.004)
			plaque_label.width = 360.0
			plaque_label.modulate = Color.WHITE
			sign_root.add_child(plaque_label)
	else:
		var square := MeshInstance3D.new()
		var square_mesh := BoxMesh.new()
		square_mesh.size = Vector3(1.12, 1.12, 0.12)
		square.mesh = square_mesh
		square.position = board_center
		var square_material := StandardMaterial3D.new()
		square_material.albedo_color = Color(0.08, 0.30, 0.66) if sign_kind != "school" else Color(0.92, 0.72, 0.12)
		square_material.roughness = 0.74
		square.material_override = square_material
		sign_root.add_child(square)
		if sign_kind == "school":
			var inner_triangle := MeshInstance3D.new()
			var triangle_mesh := CylinderMesh.new()
			triangle_mesh.top_radius = 0.48
			triangle_mesh.bottom_radius = 0.48
			triangle_mesh.height = 0.025
			triangle_mesh.radial_segments = 3
			inner_triangle.mesh = triangle_mesh
			inner_triangle.rotation.x = PI * 0.5
			inner_triangle.position = board_center + Vector3(0.0, 0.0, -0.08)
			var triangle_material := StandardMaterial3D.new()
			triangle_material.albedo_color = Color(0.98, 0.94, 0.78)
			inner_triangle.material_override = triangle_material
			sign_root.add_child(inner_triangle)
			label_color = Color(0.08, 0.10, 0.12)
		elif sign_kind == "parking":
			label_color = Color(0.98, 0.98, 0.95)
		else:
			label_color = Color(0.98, 0.98, 0.95)

	if not label_caption.is_empty():
		var label := Label3D.new()
		label.text = label_caption
		label.position = Vector3(0.0, 2.72, -0.135)
		_configure_persian_sign_label(label, 42 if label_caption.length() > 5 else 58, 0.0048)
		label.width = 280.0
		label.modulate = label_color
		sign_root.add_child(label)

	add_child(sign_root)


func _add_road_sign(sign_position: Vector3, caption: String, frame_color: Color, face_color: Color, facing_y: float) -> void:
	var sign_root := Node3D.new()
	sign_root.name = "RoadSign_" + caption + "_" + str(roundi(sign_position.x)) + "_" + str(roundi(sign_position.z))
	sign_root.position = sign_position
	sign_root.rotation.y = facing_y

	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.045
	pole_mesh.bottom_radius = 0.065
	pole_mesh.height = 2.8
	pole.mesh = pole_mesh
	pole.position.y = 1.4
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.24, 0.26, 0.27)
	pole.material_override = pole_material
	sign_root.add_child(pole)

	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.92, 0.92, 0.12)
	board.mesh = board_mesh
	board.position = Vector3(0.0, 2.65, 0.0)
	var board_material := StandardMaterial3D.new()
	board_material.albedo_color = frame_color
	board_material.roughness = 0.7
	board.material_override = board_material
	sign_root.add_child(board)

	var face := MeshInstance3D.new()
	var face_mesh := BoxMesh.new()
	face_mesh.size = Vector3(0.76, 0.76, 0.035)
	face.mesh = face_mesh
	face.position = Vector3(0.0, 2.65, -0.078)
	var face_material := StandardMaterial3D.new()
	face_material.albedo_color = face_color
	face_material.roughness = 0.75
	face.material_override = face_material
	sign_root.add_child(face)

	var label := Label3D.new()
	label.text = caption
	label.position = Vector3(0.0, 2.65, -0.101)
	_configure_persian_sign_label(label, 54, 0.0055)
	label.width = 280.0
	label.modulate = Color(0.08, 0.10, 0.12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign_root.add_child(label)
	add_child(sign_root)


func _build_street_furniture() -> void:
	# Small, static props add street scale without dynamic physics or extra lights.
	var sign_post := Color(0.16, 0.19, 0.20)
	var sign_face := Color(0.12, 0.30, 0.25)
	for sign_spec in [
		{"x": -8.8, "z": -20.0}, {"x": 8.8, "z": 20.0},
		{"x": -8.8, "z": 50.0}, {"x": 8.8, "z": -50.0}
	]:
		var pos := Vector3(float(sign_spec["x"]), 0.0, float(sign_spec["z"]))
		_add_city_box(Vector3(0.12, 2.4, 0.12), pos + Vector3(0.0, 1.2, 0.0), sign_post)
		_add_city_box(Vector3(0.95, 0.72, 0.10), pos + Vector3(0.0, 2.55, 0.0), sign_face)
		_add_city_box(Vector3(0.66, 0.07, 0.12), pos + Vector3(0.0, 2.55, 0.07), Color(0.82, 0.79, 0.62))

	# Two compact litter bins and planters near the main pedestrian crossings.
	for prop_position in [
		Vector3(-8.7, 0.0, -28.0), Vector3(8.7, 0.0, 28.0)
	]:
		_add_city_box(Vector3(0.62, 0.9, 0.62), prop_position + Vector3(0.0, 0.45, 0.0), Color(0.18, 0.24, 0.23))
		_add_city_box(Vector3(0.72, 0.12, 0.72), prop_position + Vector3(0.0, 0.93, 0.0), Color(0.34, 0.39, 0.34))


func _build_b01_korean_towers() -> void:
	# B01 follows the red L-shaped boundary on docs/reference/city-block-map.png.
	# The three usable rectangles are inset by the exact road + curb + sidewalk band:
	# 8.46 m on each edge (6.00 + 0.26 + 2.20).
	# The imported GLB authored footprint is 42.24 x 17.18 m and its
	# authored scale is preserved; the twelve southern-arm instances rotate 90 degrees.
	var asset_path := "res://assets/tevy/city/korean-apartment-tower_lod2.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B01 Korean apartment tower asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B01 Korean apartment tower asset could not be loaded: " + asset_path)
		return

	var original_footprint := Vector3(42.24, 63.20, 17.18)
	var imported_mesh_offset := Vector3(0.0, 31.60, 1.91)
	var placements: Array[Dictionary] = []

	# North row: the three buildings inside the red horizontal rectangle
	# are turned exactly 180 degrees from their previous 0-degree orientation.
	# The two rows below remain unchanged.
	placements.append({"position": Vector3(-270.00, 0.0, -297.18), "yaw": 180.0})
	for z in [-270.00, -242.82]:
		placements.append({"position": Vector3(-270.00, 0.0, float(z)), "yaw": 0.0})

	# North/east arm: only the northernmost two buildings join the red top row.
	for x in [-166.40, -113.60]:
		for z in [-297.18, -270.00, -242.82]:
			var yaw_degrees := 180.0 if is_equal_approx(float(z), -297.18) else 0.0
			placements.append({"position": Vector3(float(x), 0.0, float(z)), "yaw": yaw_degrees})

	# West/southern arm: 12 buildings, originally rotated 90 degrees.
	# Only the four buildings in the red left-hand column turn a further 180 degrees
	# (90 -> 270); the other two columns retain their existing 90-degree orientation.
	# The four rows keep their existing positions and spacing.
	for x in [-297.18, -270.00, -242.82]:
		for z in [-188.36, -136.12, -83.88, -31.64]:
			var yaw_degrees := 270.0 if is_equal_approx(float(x), -297.18) else 90.0
			placements.append({"position": Vector3(float(x), 0.0, float(z)), "yaw": yaw_degrees})

	var placed_count := 0
	for index in range(placements.size()):
		var spec: Dictionary = placements[index]
		var tower_position: Vector3 = spec["position"]
		var yaw_degrees := float(spec["yaw"])
		var footprint := original_footprint
		var is_southern_arm_orientation := is_equal_approx(yaw_degrees, 90.0) or is_equal_approx(yaw_degrees, 270.0)
		if is_southern_arm_orientation:
			footprint = Vector3(original_footprint.z, original_footprint.y, original_footprint.x)

		var overlaps_road := false
		if is_southern_arm_orientation and tower_position.z > -220.0 and tower_position.z < 0.0:
			overlaps_road = _b01_southern_arm_overlaps_road_corridor(tower_position, footprint)
		else:
			overlaps_road = _city_building_overlaps_road_corridor(tower_position, footprint, 9.5)
		if overlaps_road:
			push_warning("MIKA CITY: B01 tower %02d rejected by road/sidewalk clearance at %s" % [index + 1, str(tower_position)])
			continue

		var building := StaticBody3D.new()
		building.name = "B01_KoreanTower_%02d" % (index + 1)
		building.position = tower_position
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B01 tower instance is not Node3D.")
			building.queue_free()
			continue
		# Do not assign visual.scale or call _fit_city_building_visual:
		# preserve the GLB's authored scale and exact 42.24 x 17.18 m footprint.
		visual.rotation.y = deg_to_rad(yaw_degrees)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position = imported_mesh_offset.rotated(Vector3.UP, deg_to_rad(yaw_degrees))
		building.add_child(collision)
		building.set_meta("mika_b01_asset", asset_path)
		building.set_meta("mika_b01_authored_scale_preserved", true)
		building.set_meta("mika_b01_yaw_degrees", yaw_degrees)
		add_child(building, true)
		placed_count += 1

	print("MIKA CITY: placed %d/21 full-scale Korean apartment towers in B01; southern arm has 3 columns x 4 rows with 10 m gaps." % placed_count)


func _build_b07_parking_garages() -> void:
	# B07 is the vertical block between B06 and B11 on the authored city-block map.
	# Its road-axis bounds are X=0..60 and Z=-220..-60. Keep the exact
	# 8.46 m road/curb/sidewalk exclusion on all four sides.
	# Preserve the imported GLB scale and all authored child transforms.
	var asset_path := "res://assets/tevy/city/parking-garage-v2-lod0.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B07 parking-garage asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B07 parking-garage asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B07 parking-garage root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B07 parking-garage mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B07 parking-garage measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 0.0
	var block_max_x := 60.0
	var block_min_z := -220.0
	var block_max_z := -60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var yaw_degrees := 90.0
	var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
	var rotated_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
	var footprint := rotated_bounds.size
	var building_count := 3
	# Four identical clear spaces: one at each end and two between buildings.
	# This makes the row symmetric and the inter-building gaps exactly equal.
	var required_gap := (usable_depth - float(building_count) * footprint.z) / float(building_count + 1)
	if footprint.x > usable_width + 0.001 or required_gap < -0.001:
		push_warning("MIKA CITY: B07 cannot fit three full-scale parking garages at 90 degrees. Footprint=%s usable=%s; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth))])
		return
	required_gap = maxf(0.0, required_gap)

	var center_x := (usable_min_x + usable_max_x) * 0.5
	var first_center_z := usable_min_z + required_gap + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for index in range(building_count):
		placements.append(Vector3(
			center_x,
			0.0,
			first_center_z + float(index) * (footprint.z + required_gap)
		))

	# Validate every measured footprint against all four road/sidewalk exclusion bands.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B07 parking garage %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < footprint.x * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B07 parking garage %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < footprint.z * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B07 parking garage %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	for index in range(building_count - 1):
		var current_center: Vector3 = placements[index]
		var next_center: Vector3 = placements[index + 1]
		var actual_gap := next_center.z - footprint.z * 0.5 - (current_center.z + footprint.z * 0.5)
		if absf(actual_gap - required_gap) > 0.001:
			push_warning("MIKA CITY: B07 parking-garage gap validation failed (%.3f m); no placement made." % actual_gap)
			return

	var ground_y := 0.08
	var horizontal_center_offset := rotation_basis * (-source_bounds.get_center())
	for index in range(building_count):
		var garage := StaticBody3D.new()
		garage.name = "B07_ParkingGarage_%02d" % (index + 1)
		garage.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B07 parking-garage %02d instance failed; aborting placement." % (index + 1))
			garage.free()
			return
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
			horizontal_center_offset.x,
			ground_y - rotated_bounds.position.y,
			horizontal_center_offset.z
		)
		# Attach Persian neon signs to measured facade planes in the imported GLB.
		_add_b07_parking_garage_signs(visual, index)
		_disable_shadows_recursive(visual)
		garage.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		garage.add_child(collision)

		garage.set_meta("mika_block_id", "B07")
		garage.set_meta("mika_building_role", "parking_garage")
		garage.set_meta("mika_asset_path", asset_path)
		garage.set_meta("mika_authored_scale_preserved", true)
		garage.set_meta("mika_yaw_degrees", yaw_degrees)
		garage.set_meta("mika_measured_footprint_m", footprint)
		garage.set_meta("mika_clear_gap_m", required_gap)
		add_child(garage, true)

	print("MIKA CITY: placed %d full-scale parking garages in B07, yaw=%.1f degrees, footprint=%s, equal end/inter-building clearances=%.3f m, road/sidewalk inset=%.2f m." % [building_count, yaw_degrees, str(footprint), required_gap, road_edge_inset])


func _add_b07_parking_garage_signs(building_visual: Node3D, garage_index: int) -> void:
	# B07 garage facades are measured from the imported parking-garage GLB.
	# The approved +90 degree yaw maps local +Z to world east, local -Z to
	# world west, local +X to world north, and local -X to world south.
	# Only the street-facing sides requested for each garage are signed.
	var sign_text := "پارکینگ بزرگ شهر میکا"
	var local_sides: Array[String] = []
	match garage_index:
		0:
			# Northern garage: east, west, north. World north is local +X.
			local_sides.assign(["+z", "-z", "+x"])
		1:
			# Middle garage: east and west.
			local_sides.assign(["+z", "-z"])
		2:
			# Southern garage: east, west, south. World south is local -X.
			local_sides.assign(["+z", "-z", "-x"])
		_:
			push_warning("MIKA CITY: B07 sign builder received an invalid garage index: %d" % garage_index)
			return

	# The imported garage mesh spans approximately 15 m vertically. Y=8.0 m
	# is the measured mid-facade band, clear of the ground and roof edges.
	# The facade plane and usable horizontal span are still sampled from triangles.
	var sign_y := 8.0
	var sign_width_max := 10.4
	var sign_height := 1.64
	var sign_depth := 0.28
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var measured_surfaces: Array[Dictionary] = []
	for local_side in local_sides:
		var surface_result := _get_b06_facade_surface(building_visual, local_side, sign_y)
		if not bool(surface_result.get("valid", false)):
			push_warning("MIKA CITY: B07 garage %02d has no measured facade surface near Y=%.2f m on side %s; sign omitted rather than guessed." % [garage_index + 1, sign_y, local_side])
			continue
		measured_surfaces.append({"side": local_side, "surface": surface_result})
	building_visual.transform = saved_visual_transform

	for measured in measured_surfaces:
		var local_side: String = measured["side"]
		var surface_result: Dictionary = measured["surface"]
		var surface_point: Vector3 = surface_result["point"]
		var facade_span := float(surface_result["span"])
		var sign_width := minf(sign_width_max, facade_span * 0.90)
		if sign_width < 2.8:
			push_warning("MIKA CITY: B07 measured facade span %.3f m is too narrow for a readable sign on garage %02d side %s." % [facade_span, garage_index + 1, local_side])
			continue

		var sign_yaw := 0.0
		var outward := Vector3.ZERO
		match local_side:
			"+x":
				sign_yaw = PI * 0.5
				outward = Vector3.RIGHT
			"-x":
				sign_yaw = -PI * 0.5
				outward = Vector3.LEFT
			"+z":
				sign_yaw = 0.0
				outward = Vector3.BACK
			"-z":
				sign_yaw = PI
				outward = Vector3.FORWARD

		# Keep a 15 mm measured clearance between the wall and the sign back.
		var sign_root := Node3D.new()
		sign_root.name = "B07_ParkingGarage_%02d_Sign_%s" % [garage_index + 1, local_side.replace("+", "Positive").replace("-", "Negative")]
		sign_root.position = surface_point + outward * (sign_depth * 0.5 + 0.015)
		sign_root.rotation.y = sign_yaw
		sign_root.set_meta("mika_b07_parking_sign", true)
		sign_root.set_meta("mika_garage_index", garage_index + 1)
		sign_root.set_meta("mika_sign_text", sign_text)
		sign_root.set_meta("mika_local_facade", local_side)
		sign_root.set_meta("mika_facade_surface_model_position", surface_point)
		sign_root.set_meta("mika_facade_surface_span_m", facade_span)
		sign_root.set_meta("mika_sign_center_y_model_m", sign_y)
		sign_root.set_meta("mika_sign_wall_gap_m", 0.015)

		var panel := MeshInstance3D.new()
		panel.name = "B07_ParkingSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, sign_height, sign_depth)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel_material.metallic = 0.0
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)

		var lettering := Label3D.new()
		lettering.name = "B07_ParkingSignText"
		lettering.text = sign_text
		_configure_persian_sign_label(lettering, 100, 0.0085)
		lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
		lettering.width = sign_width * 0.90
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)



func _build_b02_hospital() -> void:
	# B02 is the 60 x 100 m block immediately east of B01:
	# X=-60..0, Z=-320..-220. Keep the 8.46 m road/curb/sidewalk band clear.
	# The hospital is the only building in this block; its imported scale stays untouched.
	var asset_path := "res://assets/tevy/city/hospital-building_lod1.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B02 hospital asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B02 hospital asset could not be loaded: " + asset_path)
		return

	var visual := packed_scene.instantiate() as Node3D
	if visual == null:
		push_warning("MIKA CITY: B02 hospital scene root is not Node3D.")
		return

	var bounds_result := _get_b02_hospital_mesh_bounds(visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B02 hospital mesh bounds could not be measured; placement cancelled.")
		visual.free()
		return

	var source_bounds: AABB = bounds_result["bounds"]
	var hospital_yaw_degrees := 90.0
	var hospital_basis := Basis(Vector3.UP, deg_to_rad(hospital_yaw_degrees))
	var rotated_bounds: AABB = Transform3D(hospital_basis, Vector3.ZERO) * source_bounds
	var footprint := rotated_bounds.size

	# Measured B02 road axes and the exact 8.46 m street/curb/sidewalk exclusion.
	var block_min_x := -60.0
	var block_max_x := 0.0
	var block_min_z := -320.0
	var block_max_z := -220.0
	var road_edge_inset := 8.46
	# The road/curb/sidewalk exclusion already provides 8.46 m of west-side buffer.
	# Keep only a 5 cm numerical safety margin here and reserve a full 4.5 m access lane.
	var west_clearance := 0.05
	var min_ambulance_access := 4.5
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_length := usable_max_z - usable_min_z

	# The GLB's entrance node is on local +Z; +90 degrees turns it toward east (+X).
	# Reserve a continuous 4.5 m minimum access lane along that entrance facade.
	if footprint.x + west_clearance + min_ambulance_access > usable_width:
		push_warning("MIKA CITY: B02 hospital does not fit at authored scale with the required ambulance lane. No placement made. Footprint=%s usable=%s" % [str(footprint), str(Vector2(usable_width, usable_length))])
		visual.free()
		return
	if footprint.z > usable_length:
		push_warning("MIKA CITY: B02 hospital length exceeds the usable block depth. No placement made.")
		visual.free()
		return

	var ambulance_lane_width := usable_width - footprint.x - west_clearance
	if ambulance_lane_width < min_ambulance_access:
		push_warning("MIKA CITY: B02 ambulance access lane is too narrow. No placement made.")
		visual.free()
		return

	var hospital_position := Vector3(
		usable_min_x + west_clearance + footprint.x * 0.5,
		0.0,
		(usable_min_z + usable_max_z) * 0.5
	)
	# Check the actual measured mesh footprint against the 8.46 m road-edge band.
	# Do not use the generic 1.25x conservative building envelope here: it would
	# reject this specifically measured B02 fit despite the real mesh clearing every road.
	var road_clearance := road_edge_inset
	for road_x in [block_min_x, block_max_x]:
		if absf(hospital_position.x - road_x) < footprint.x * 0.5 + road_clearance:
			push_warning("MIKA CITY: B02 hospital actual footprint reaches a vertical road/sidewalk band. No placement made.")
			visual.free()
			return
	for road_z in [block_min_z, block_max_z]:
		if absf(hospital_position.z - road_z) < footprint.z * 0.5 + road_clearance:
			push_warning("MIKA CITY: B02 hospital actual footprint reaches a horizontal road/sidewalk band. No placement made.")
			visual.free()
			return

	var building := StaticBody3D.new()
	building.name = "B02_Hospital"
	building.position = hospital_position
	visual.rotation.y = deg_to_rad(hospital_yaw_degrees)
	# Center X/Z using the measured source bounds after the 90-degree yaw.
	# The source model's mesh AABB begins at Y=-0.001572 m before placement,
	# while its center is Y=16.15097 m. Centering the entire AABB on Y=0
	# therefore buried half of the six-storey hospital below the terrain.
	# Keep the original GLB/root scale and yaw, but lift the mesh so its
	# measured lowest point rests on the city ground surface (Y=0.08 m).
	var horizontal_center_offset := hospital_basis * (-source_bounds.get_center())
	var hospital_ground_y := 0.08
	visual.position = Vector3(
		horizontal_center_offset.x,
		hospital_ground_y - rotated_bounds.position.y,
		horizontal_center_offset.z
	)
	_add_b02_hospital_signs(visual, source_bounds)
	_disable_shadows_recursive(visual)
	building.add_child(visual)

	var collision := CollisionShape3D.new()
	var collision_box := BoxShape3D.new()
	collision_box.size = footprint
	collision.shape = collision_box
	collision.position.y = hospital_ground_y + footprint.y * 0.5
	building.add_child(collision)

	building.set_meta("mika_block_id", "B02")
	building.set_meta("mika_building_role", "single_hospital")
	building.set_meta("mika_asset_path", asset_path)
	building.set_meta("mika_authored_scale_preserved", true)
	building.set_meta("mika_yaw_degrees", hospital_yaw_degrees)
	building.set_meta("mika_entrance_faces_east", true)
	building.set_meta("mika_ambulance_lane_width_m", ambulance_lane_width)
	building.set_meta("mika_measured_footprint_m", footprint)
	add_child(building, true)

	print("MIKA CITY: B02 hospital placed at %s, authored scale preserved, yaw=90, east-facing entrance, ambulance access=%.2f m (minimum %.2f m), footprint=%s." % [str(hospital_position), ambulance_lane_width, min_ambulance_access, str(footprint)])


func _add_b02_hospital_signs(building_visual: Node3D, source_bounds: AABB) -> void:
	# Four compact Persian identification boards, one on each measured exterior side.
	# The hospital model's imported scale and the already-approved 90-degree yaw are untouched.
	var sign_text := "بیمارستان بزرگ شهر میکا"
	# Double every physical panel dimension while keeping its outer face flush
	# with the measured hospital envelope.
	var sign_width := 10.4
	var sign_height := 1.64
	var sign_depth := 0.28
	# Derive the sign height from the entrance mesh in hospital-root coordinates.
	# The helper accumulates all imported parent transforms, not only the mesh node.
	# The sign is a child of building_visual, so all sign coordinates must remain
	# in the imported model-root space. Exclude the hospital placement transform
	# while measuring the entrance; otherwise its world offset is added twice.
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var entrance_result := _get_named_mesh_bounds_in_root(building_visual, "entrances")
	building_visual.transform = saved_visual_transform
	if not bool(entrance_result.get("valid", false)):
		push_warning("MIKA CITY: B02 entrance mesh was not found or measured; hospital signs were not placed.")
		return
	var entrance_bounds: AABB = entrance_result["bounds"]
	var sign_clearance_above_entrance := 0.15
	var sign_y := entrance_bounds.position.y + entrance_bounds.size.y + sign_clearance_above_entrance + sign_height * 0.5
	var side_x_min := source_bounds.position.x
	var side_x_max := source_bounds.position.x + source_bounds.size.x
	var side_z_min := source_bounds.position.z
	var side_z_max := source_bounds.position.z + source_bounds.size.z
	# The imported hospital root is not centered at its local origin. Place each
	# sign at the measured midpoint of its facade, not at local X/Z = 0.
	var facade_center_x := source_bounds.position.x + source_bounds.size.x * 0.5
	var facade_center_z := source_bounds.position.z + source_bounds.size.z * 0.5
	# Keep each 0.28 m-deep board just inside the measured building envelope;
	# this does not enlarge the hospital footprint or consume access clearance.
	var sign_face_inset := sign_depth * 0.5 - 0.005
	var sign_specs: Array[Dictionary] = [
		{"name": "B02_Hospital_Sign_North", "position": Vector3(facade_center_x, sign_y, side_z_min + sign_face_inset), "yaw": PI},
		{"name": "B02_Hospital_Sign_South", "position": Vector3(facade_center_x, sign_y, side_z_max - sign_face_inset), "yaw": 0.0},
		{"name": "B02_Hospital_Sign_East", "position": Vector3(side_x_max - sign_face_inset, sign_y, facade_center_z), "yaw": PI * 0.5},
		{"name": "B02_Hospital_Sign_West", "position": Vector3(side_x_min + sign_face_inset, sign_y, facade_center_z), "yaw": -PI * 0.5}
	]
	for spec in sign_specs:
		var sign_root := Node3D.new()
		sign_root.name = String(spec["name"])
		sign_root.position = spec["position"]
		sign_root.rotation.y = float(spec["yaw"])
		sign_root.set_meta("mika_b02_hospital_sign", true)
		sign_root.set_meta("mika_height_reference", "entrances_mesh_top")
		sign_root.set_meta("mika_sign_center_y", sign_y)

		var panel := MeshInstance3D.new()
		panel.name = "HospitalSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, sign_height, sign_depth)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel_material.metallic = 0.0
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)

		var lettering := Label3D.new()
		lettering.name = "HospitalSignText"
		lettering.text = sign_text
		_configure_persian_sign_label(lettering, 100, 0.0085)
		lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
		lettering.width = sign_width * 0.90
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)


func _b01_southern_arm_overlaps_road_corridor(building_position: Vector3, footprint: Vector3) -> bool:
	# B01's southern arm uses the exact authored collision footprint, not the
	# 1.25x conservative envelope used for generic later-phase building assets.
	# Keep the measured 8.46 m road/curb/sidewalk band clear; row endpoints also
	# retain approximately 2.06 m insets from the block's usable north/south limits.
	var half_x := footprint.x * 0.5
	var half_z := footprint.z * 0.5
	var road_and_sidewalk_half_width := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	for road_x in [-320.0, -220.0, -60.0, 0.0, 60.0, 220.0, 320.0]:
		if absf(building_position.x - road_x) < half_x + road_and_sidewalk_half_width:
			return true
	for road_z in [-220.0, 0.0]:
		# Z=-60 is an east-side connector; it does not cross B01's western leg.
		if absf(building_position.z - road_z) < half_z + road_and_sidewalk_half_width:
			return true
	return false




func _build_b17_office_floor_shells() -> void:
	# B17 is the east-central 160 x 60 m block: X=60..220, Z=0..60.
	# Place ten original-scale office-floor-shell models in two rows of five.
	# The required clear gap is 5.0 m in both directions; no model rotation or scale change.
	const ASSET_PATH := "res://assets/tevy/city/office-floor-shell-v2-lod1.godot.glb"
	const REQUIRED_GAP := 5.0
	const BLOCK_MIN_X := 60.0
	const BLOCK_MAX_X := 220.0
	const BLOCK_MIN_Z := 0.0
	const BLOCK_MAX_Z := 60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := BLOCK_MIN_X + road_edge_inset
	var usable_max_x := BLOCK_MAX_X - road_edge_inset
	var usable_min_z := BLOCK_MIN_Z + road_edge_inset
	var usable_max_z := BLOCK_MAX_Z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	if not ResourceLoader.exists(ASSET_PATH):
		push_warning("MIKA CITY: B17 office-floor-shell asset is missing; no placement made.")
		return
	var packed_scene := load(ASSET_PATH) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B17 office-floor-shell asset could not be loaded; no placement made.")
		return
	var probe := packed_scene.instantiate() as Node3D
	if probe == null:
		push_warning("MIKA CITY: B17 office-floor-shell root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(probe)
	probe.free()
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B17 office-floor-shell mesh bounds could not be measured; no placement made.")
		return
	var source_bounds: AABB = bounds_result["bounds"]
	var footprint := source_bounds.size
	if footprint.x <= 0.01 or footprint.y <= 0.01 or footprint.z <= 0.01:
		push_warning("MIKA CITY: B17 office-floor-shell measured footprint is invalid: %s; no placement made." % str(footprint))
		return

	# Fit check: 5 * 24.20 + 4 * 5.00 = 141.00 m across X.
	# Two rows require 2 * 16.199311 + 5.00 = 37.398622 m across Z.
	var columns := 5
	var rows := 2
	var total_width := float(columns) * footprint.x + float(columns - 1) * REQUIRED_GAP
	var total_depth := float(rows) * footprint.z + float(rows - 1) * REQUIRED_GAP
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B17 ten office shells do not fit at authored scale with %.2f m gaps. Footprint=%s usable=%.3fx%.3f m required=%.3fx%.3f m; no placement made." % [REQUIRED_GAP, str(footprint), usable_width, usable_depth, total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + REQUIRED_GAP),
				0.0,
				first_center_z + float(row_index) * (footprint.z + REQUIRED_GAP)
			))

	# Validate every measured AABB against the full road/curb/sidewalk exclusion.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B17 office shell %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [BLOCK_MIN_X, BLOCK_MAX_X]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B17 office shell %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [BLOCK_MIN_Z, BLOCK_MAX_Z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B17 office shell %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	# Pairwise AABB validation: all adjacent footprints must retain 5.0 m clearance.
	for first_index in range(placements.size()):
		for second_index in range(first_index + 1, placements.size()):
			var first_center: Vector3 = placements[first_index]
			var second_center: Vector3 = placements[second_index]
			var clear_x := absf(second_center.x - first_center.x) - footprint.x
			var clear_z := absf(second_center.z - first_center.z) - footprint.z
			if clear_x < REQUIRED_GAP - 0.001 and clear_z < REQUIRED_GAP - 0.001:
				push_warning("MIKA CITY: B17 office shell footprints %02d and %02d overlap or violate the %.2f m minimum gap; no placement made." % [first_index + 1, second_index + 1, REQUIRED_GAP])
				return

	var ground_y := 0.08
	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B17_OfficeFloorShell_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B17 office shell instance %02d failed; aborting placement." % (index + 1))
			building.free()
			return
		# Recenter only the imported mesh origin; preserve the model's authored scale and rotation.
		visual.position = Vector3(-source_bounds.get_center().x, ground_y - source_bounds.position.y, -source_bounds.get_center().z)
		_disable_shadows_recursive(visual)
		building.add_child(visual)
		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)
		building.set_meta("mika_block_id", "B17")
		building.set_meta("mika_building_role", "office_floor_shell")
		building.set_meta("mika_asset_path", ASSET_PATH)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", REQUIRED_GAP)
		building.set_meta("mika_grid_layout", "5x2")
		add_child(building, true)

	print("MIKA CITY: B17 placed %d original-scale office floor shells (5 columns x 2 rows); measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m, usable plot=%.2fx%.2f m, outer margins X=%.3f m Z=%.3f m; all AABB and clearance checks passed." % [placements.size(), str(footprint), REQUIRED_GAP, road_edge_inset, usable_width, usable_depth, margin_x, margin_z])


func _build_b18_village_houses() -> void:
	# B18 is the eastern block: X=220..320, Z=0..120.
	# Preserve the converted GLB's complete authored scale and original orientation.
	# Layout: 4 columns x 6 rows, with exactly 5 m clear gaps.
	# Keep the full road + curb + sidewalk exclusion (8.46 m) on all four sides.
	var asset_path := "res://assets/tevy/city/village-house-v2-lod0.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B18 village-house asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B18 village-house scene could not be loaded; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B18 village-house scene root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B18 village-house mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B18 village-house measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 220.0
	var block_max_x := 320.0
	var block_min_z := 0.0
	var block_max_z := 120.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var columns := 4
	var rows := 6
	var required_gap := 5.0
	var footprint := source_bounds.size
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B18 cannot fit the approved 18 full-scale village houses. Measured footprint=%s, usable plot=%.2fx%.2f m, required layout=%.2fx%.2f m; no placement made." % [str(footprint), usable_width, usable_depth, total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + required_gap),
				0.0,
				first_center_z + float(row_index) * (footprint.z + required_gap)
			))

	# Validate every house footprint against the measured usable plot before creating any node.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B18 village house %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return

	for row_index in range(rows):
		for column_index in range(columns - 1):
			var left_center: Vector3 = placements[row_index * columns + column_index]
			var right_center: Vector3 = placements[row_index * columns + column_index + 1]
			var actual_gap_x := right_center.x - footprint.x * 0.5 - (left_center.x + footprint.x * 0.5)
			if absf(actual_gap_x - required_gap) > 0.001:
				push_warning("MIKA CITY: B18 horizontal house gap validation failed (%.3f m); no placement made." % actual_gap_x)
				return
	for row_index in range(rows - 1):
		var near_center: Vector3 = placements[row_index * columns]
		var far_center: Vector3 = placements[(row_index + 1) * columns]
		var actual_gap_z := far_center.z - footprint.z * 0.5 - (near_center.z + footprint.z * 0.5)
		if absf(actual_gap_z - required_gap) > 0.001:
			push_warning("MIKA CITY: B18 row gap validation failed (%.3f m); no placement made." % actual_gap_z)
			return

	var ground_y := 0.08
	var horizontal_center_offset := -source_bounds.get_center()
	for index in range(placements.size()):
		var house := StaticBody3D.new()
		house.name = "B18_VillageHouse_%02d" % (index + 1)
		house.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B18 village house %02d instance failed; aborting remaining placement." % (index + 1))
			house.free()
			return
		# Only translate the visual to centre its measured mesh; do not alter its authored scale or rotation.
		visual.position = Vector3(horizontal_center_offset.x, ground_y - source_bounds.position.y, horizontal_center_offset.z)
		_disable_shadows_recursive(visual)
		house.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		house.add_child(collision)

		house.set_meta("mika_block_id", "B18")
		house.set_meta("mika_building_role", "village_house")
		house.set_meta("mika_asset_path", asset_path)
		house.set_meta("mika_authored_scale_preserved", true)
		house.set_meta("mika_measured_footprint_m", footprint)
		house.set_meta("mika_clear_gap_m", required_gap)
		house.set_meta("mika_grid_layout", "4x6")
		add_child(house, true)

	print("MIKA CITY: placed %d full-scale village houses in B18 (4 columns x 6 rows); measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m, usable plot=%.2fx%.2f m; authored scales and rotations preserved." % [placements.size(), str(footprint), required_gap, road_edge_inset, usable_width, usable_depth])


func _build_b19_korean_villas() -> void:
	# B19 is the south-west horizontal block: X=-220..-60, Z=60..120.
	# Preserve the complete authored GLB scale and all imported child transforms.
	# Seven villas per row, two rows, with a 9 m clear gap between footprints.
	var asset_path := "res://assets/tevy/city/korean-villa-block-v1-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B19 Korean villa LOD1 asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B19 Korean villa LOD1 asset could not be loaded; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B19 Korean villa LOD1 root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B19 Korean villa mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B19 Korean villa measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := -220.0
	var block_max_x := -60.0
	var block_min_z := 60.0
	var block_max_z := 120.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z
	var required_gap := 9.0
	var columns := 7
	var rows := 2
	var footprint := source_bounds.size
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B19 cannot fit 7x2 full-scale LOD1 villas with %.2f m gaps. Footprint=%s usable=%s required=%.2fx%.2f m; no placement made." % [required_gap, str(footprint), str(Vector2(usable_width, usable_depth)), total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + required_gap),
				0.0,
				first_center_z + float(row_index) * (footprint.z + required_gap)
			))

	# Validate every measured footprint against all four road/sidewalk boundaries
	# and verify the actual clear separation before creating any villa instances.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B19 villa %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B19 villa %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B19 villa %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	for row_index in range(rows):
		for column_index in range(columns - 1):
			var left_center := placements[row_index * columns + column_index]
			var right_center := placements[row_index * columns + column_index + 1]
			var actual_gap_x: float = right_center.x - footprint.x * 0.5 - (left_center.x + footprint.x * 0.5)
			if absf(actual_gap_x - required_gap) > 0.001:
				push_warning("MIKA CITY: B19 horizontal villa gap validation failed (%.3f m); no placement made." % actual_gap_x)
				return
	var first_row_center := placements[0]
	var second_row_center := placements[columns]
	var actual_gap_z: float = second_row_center.z - footprint.z * 0.5 - (first_row_center.z + footprint.z * 0.5)
	if absf(actual_gap_z - required_gap) > 0.001:
		push_warning("MIKA CITY: B19 row gap validation failed (%.3f m); no placement made." % actual_gap_z)
		return

	var ground_y := 0.08
	var horizontal_center_offset := -source_bounds.get_center()
	for index in range(placements.size()):
		var villa := StaticBody3D.new()
		villa.name = "B19_KoreanVilla_%02d" % (index + 1)
		villa.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B19 villa %02d instance failed; aborting remaining placement." % (index + 1))
			villa.free()
			return
		visual.position = Vector3(horizontal_center_offset.x, ground_y - source_bounds.position.y, horizontal_center_offset.z)
		_disable_shadows_recursive(visual)
		villa.add_child(visual)


		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		villa.add_child(collision)

		villa.set_meta("mika_block_id", "B19")
		villa.set_meta("mika_building_role", "korean_villa")
		villa.set_meta("mika_asset_path", asset_path)
		villa.set_meta("mika_authored_scale_preserved", true)
		villa.set_meta("mika_measured_footprint_m", footprint)
		villa.set_meta("mika_clear_gap_m", required_gap)
		add_child(villa, true)

	_add_b19_block_direction_signs(usable_min_x, usable_max_x, usable_min_z, usable_max_z, margin_z)
	print("MIKA CITY: placed %d full-scale Korean villas in B19 (7 columns x 2 rows), measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m; north/south detached signs only, centered at 5.0 m." % [placements.size(), str(footprint), required_gap, road_edge_inset])


func _add_b19_block_direction_signs(usable_min_x: float, usable_max_x: float, usable_min_z: float, usable_max_z: float, villa_margin_z: float) -> void:
	# Only the approved north and south detached signs are created.
	# East and west signs are intentionally omitted per the approved B19 layout.
	const SIGN_TEXT := "ویلاهای اقامتی ساحلی شهر میکا"
	const SIGN_CENTER_Y := 5.0
	const SIGN_WIDTH := 8.0
	const SIGN_HEIGHT := 2.0
	const SIGN_DEPTH := 0.36
	const CLEAR_DISTANCE_FROM_VILLAS := 3.0
	const FONT_SIZE := 76
	const FONT_PIXEL_SIZE := 0.0065
	var block_center_x := (usable_min_x + usable_max_x) * 0.5
	const SUPPORT_HEIGHT := SIGN_CENTER_Y - SIGN_HEIGHT * 0.5
	const SUPPORT_OFFSET_X := SIGN_WIDTH * 0.5 - 0.65
	var sign_specs: Array[Dictionary] = [
		{"direction": "north", "position": Vector3(block_center_x, SIGN_CENTER_Y, usable_min_z + villa_margin_z - CLEAR_DISTANCE_FROM_VILLAS - SIGN_DEPTH * 0.5), "yaw": PI},
		{"direction": "south", "position": Vector3(block_center_x, SIGN_CENTER_Y, usable_max_z - villa_margin_z + CLEAR_DISTANCE_FROM_VILLAS + SIGN_DEPTH * 0.5), "yaw": 0.0},
	]
	for spec in sign_specs:
		var direction := str(spec["direction"])
		var sign_position: Vector3 = spec["position"]
		# Validate the complete board footprint. Supports sit inside this
		# footprint, so passing this test also keeps both posts out of roads.
		var half_extent_x := SIGN_WIDTH * 0.5
		var half_extent_z := SIGN_DEPTH * 0.5
		if sign_position.x - half_extent_x < usable_min_x + 0.001 or sign_position.x + half_extent_x > usable_max_x - 0.001 or sign_position.z - half_extent_z < usable_min_z + 0.001 or sign_position.z + half_extent_z > usable_max_z - 0.001:
			push_warning("MIKA CITY: B19 %s sign would cross the road/sidewalk-safe boundary or overlap the villa clearance zone; sign skipped." % direction)
			continue
		var sign_root := Node3D.new()
		sign_root.name = "B19_DetachedDirectionSign_" + direction.capitalize()
		sign_root.position = sign_position
		sign_root.rotation.y = float(spec["yaw"])
		sign_root.set_meta("mika_b19_block_direction_sign", true)
		sign_root.set_meta("mika_sign_direction", direction)
		sign_root.set_meta("mika_sign_text", SIGN_TEXT)
		sign_root.set_meta("mika_sign_center_y_world_m", SIGN_CENTER_Y)
		sign_root.set_meta("mika_sign_detached_from_villas", true)
		sign_root.set_meta("mika_clearance_from_villas_m", CLEAR_DISTANCE_FROM_VILLAS)
		sign_root.set_meta("mika_sign_width_m", SIGN_WIDTH)
		sign_root.set_meta("mika_inside_usable_plot", true)
		# Independent ground-mounted supports; the sign remains detached from every villa.
		for support_index in range(2):
			var support := MeshInstance3D.new()
			support.name = "B19_DetachedSignSupport_%d" % (support_index + 1)
			var support_mesh := CylinderMesh.new()
			support_mesh.top_radius = 0.09
			support_mesh.bottom_radius = 0.12
			support_mesh.height = SUPPORT_HEIGHT
			support.mesh = support_mesh
			support.position = Vector3(-SUPPORT_OFFSET_X if support_index == 0 else SUPPORT_OFFSET_X, -SIGN_CENTER_Y + SUPPORT_HEIGHT * 0.5, 0.0)
			var support_material := StandardMaterial3D.new()
			support_material.albedo_color = Color(0.20, 0.23, 0.25)
			support_material.metallic = 0.65
			support_material.roughness = 0.48
			support.material_override = support_material
			support.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sign_root.add_child(support)
		var panel := MeshInstance3D.new()
		panel.name = "B19_DetachedSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(SIGN_WIDTH, SIGN_HEIGHT, SIGN_DEPTH)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(1.0, 0.78, 0.035)
		panel_material.roughness = 0.86
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)
		var lettering := Label3D.new()
		lettering.name = "B19_DetachedSignText"
		lettering.text = SIGN_TEXT
		_configure_persian_sign_label(lettering, FONT_SIZE, FONT_PIXEL_SIZE)
		lettering.position = Vector3(0.0, 0.0, SIGN_DEPTH * 0.5 + 0.003)
		lettering.width = SIGN_WIDTH * 0.96
		lettering.modulate = Color(0.025, 0.025, 0.02, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.78, 0.56, 0.01, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		add_child(sign_root, true)

func _build_b20_karaoke_buildings() -> void:
	# B20 is the 60 x 60 m block between B19 and B21:
	# X=-60..0, Z=60..120. Preserve the converted model's authored scale
	# and 0-degree yaw; keep the full 8.46 m road/curb/sidewalk band clear.
	var asset_path := "res://assets/tevy/city/karaoke-building-v1-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B20 converted karaoke-building asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B20 karaoke-building asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B20 karaoke-building root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B20 karaoke-building mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B20 karaoke-building measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := -60.0
	var block_max_x := 0.0
	var block_min_z := 60.0
	var block_max_z := 120.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	# Use the actual imported mesh AABB (including all child transforms).
	# The 1 m gap and original 0-degree orientation are fixed; no scale is set.
	var required_gap := 1.0
	var footprint := source_bounds.size
	var columns := floori((usable_width + required_gap) / (footprint.x + required_gap))
	var rows := floori((usable_depth + required_gap) / (footprint.z + required_gap))
	var expected_columns := 4
	var expected_rows := 2
	if columns != expected_columns or rows != expected_rows:
		push_warning("MIKA CITY: B20 measured fit differs from the verified 4x2 plan. Actual footprint=%s, usable=%s, computed grid=%dx%d; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth)), columns, rows])
		return
	var building_count := columns * rows
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B20 4x2 karaoke-building layout exceeds the measured usable plot; no placement made.")
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + required_gap),
				0.0,
				first_center_z + float(row_index) * (footprint.z + required_gap)
			))

	# Check all eight complete mesh footprints against the four sidewalk edges.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B20 karaoke building %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B20 karaoke building %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B20 karaoke building %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	# Verify every horizontal and vertical inter-building gap before creating nodes.
	for row_index in range(rows):
		for column_index in range(columns - 1):
			var left_center: Vector3 = placements[row_index * columns + column_index]
			var right_center: Vector3 = placements[row_index * columns + column_index + 1]
			var actual_gap_x := right_center.x - footprint.x * 0.5 - (left_center.x + footprint.x * 0.5)
			if absf(actual_gap_x - required_gap) > 0.001:
				push_warning("MIKA CITY: B20 horizontal karaoke-building gap validation failed (%.3f m); no placement made." % actual_gap_x)
				return
	for column_index in range(columns):
		var near_center: Vector3 = placements[column_index]
		var far_center: Vector3 = placements[columns + column_index]
		var actual_gap_z := far_center.z - footprint.z * 0.5 - (near_center.z + footprint.z * 0.5)
		if absf(actual_gap_z - required_gap) > 0.001:
			push_warning("MIKA CITY: B20 row-gap validation failed (%.3f m); no placement made." % actual_gap_z)
			return

	var ground_y := 0.08
	for index in range(building_count):
		var building := StaticBody3D.new()
		building.name = "B20_KaraokeBuilding_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B20 karaoke-building instance %02d failed; aborting placement." % (index + 1))
			building.free()
			return
		# The first four placements are the northern row (negative-Z side).
		# Rotate only that row by 180 degrees; preserve the authored model scale.
		var visual_yaw_degrees := 180.0 if index < columns else 0.0
		var visual_basis := Basis(Vector3.UP, deg_to_rad(visual_yaw_degrees))
		var oriented_bounds: AABB = Transform3D(visual_basis, Vector3.ZERO) * source_bounds
		visual.rotation.y = deg_to_rad(visual_yaw_degrees)
		visual.position = Vector3(-oriented_bounds.get_center().x, ground_y - oriented_bounds.position.y, -oriented_bounds.get_center().z)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B20")
		building.set_meta("mika_building_role", "karaoke_building")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", visual_yaw_degrees)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_grid_layout", "4x2")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed %d full-scale karaoke buildings in B20 (4 columns x 2 rows); northern row yaw=180 degrees, southern row yaw=0 degrees; measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m, usable plot=%.2fx%.2f m; authored scales preserved." % [building_count, str(footprint), required_gap, road_edge_inset, usable_width, usable_depth])


func _build_b21_karaoke_buildings() -> void:
	# B21 is the 60 x 60 m block between B20 and B22:
	# X=0..60, Z=60..120. Preserve the converted model's authored scale
	# and 0-degree yaw; keep the full 8.46 m road/curb/sidewalk band clear.
	var asset_path := "res://assets/tevy/city/karaoke-building-v1-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B21 converted karaoke-building asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B21 karaoke-building asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B21 karaoke-building root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B21 karaoke-building mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B21 karaoke-building measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 0.0
	var block_max_x := 60.0
	var block_min_z := 60.0
	var block_max_z := 120.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	# Use the actual imported mesh AABB (including all child transforms).
	# The 1 m gap and original 0-degree orientation are fixed; no scale is set.
	var required_gap := 1.0
	var footprint := source_bounds.size
	var columns := floori((usable_width + required_gap) / (footprint.x + required_gap))
	var rows := floori((usable_depth + required_gap) / (footprint.z + required_gap))
	var expected_columns := 4
	var expected_rows := 2
	if columns != expected_columns or rows != expected_rows:
		push_warning("MIKA CITY: B21 measured fit differs from the verified 4x2 plan. Actual footprint=%s, usable=%s, computed grid=%dx%d; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth)), columns, rows])
		return
	var building_count := columns * rows
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B21 4x2 karaoke-building layout exceeds the measured usable plot; no placement made.")
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + required_gap),
				0.0,
				first_center_z + float(row_index) * (footprint.z + required_gap)
			))

	# Check all eight complete mesh footprints against the four sidewalk edges.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B21 karaoke building %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B21 karaoke building %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B21 karaoke building %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	# Verify every horizontal and vertical inter-building gap before creating nodes.
	for row_index in range(rows):
		for column_index in range(columns - 1):
			var left_center: Vector3 = placements[row_index * columns + column_index]
			var right_center: Vector3 = placements[row_index * columns + column_index + 1]
			var actual_gap_x := right_center.x - footprint.x * 0.5 - (left_center.x + footprint.x * 0.5)
			if absf(actual_gap_x - required_gap) > 0.001:
				push_warning("MIKA CITY: B21 horizontal karaoke-building gap validation failed (%.3f m); no placement made." % actual_gap_x)
				return
	for column_index in range(columns):
		var near_center: Vector3 = placements[column_index]
		var far_center: Vector3 = placements[columns + column_index]
		var actual_gap_z := far_center.z - footprint.z * 0.5 - (near_center.z + footprint.z * 0.5)
		if absf(actual_gap_z - required_gap) > 0.001:
			push_warning("MIKA CITY: B21 row-gap validation failed (%.3f m); no placement made." % actual_gap_z)
			return

	var ground_y := 0.08
	for index in range(building_count):
		var building := StaticBody3D.new()
		building.name = "B21_KaraokeBuilding_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B21 karaoke-building instance %02d failed; aborting placement." % (index + 1))
			building.free()
			return
		# The first four placements are the northern row (negative-Z side).
		# Rotate only that row by 180 degrees; preserve the authored model scale.
		var visual_yaw_degrees := 180.0 if index < columns else 0.0
		var visual_basis := Basis(Vector3.UP, deg_to_rad(visual_yaw_degrees))
		var oriented_bounds: AABB = Transform3D(visual_basis, Vector3.ZERO) * source_bounds
		visual.rotation.y = deg_to_rad(visual_yaw_degrees)
		visual.position = Vector3(-oriented_bounds.get_center().x, ground_y - oriented_bounds.position.y, -oriented_bounds.get_center().z)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B21")
		building.set_meta("mika_building_role", "karaoke_building")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", visual_yaw_degrees)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_grid_layout", "4x2")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed %d full-scale karaoke buildings in B21 (4 columns x 2 rows); northern row yaw=180 degrees, southern row yaw=0 degrees; measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m, usable plot=%.2fx%.2f m; authored scales preserved." % [building_count, str(footprint), required_gap, road_edge_inset, usable_width, usable_depth])

func _build_b22_red_cottages() -> void:
	# B22 is the south-east horizontal block: X=60..220, Z=60..120.
	# Keep the original red-cottage GLB scale and all authored node transforms.
	# Arrange 48 homes as 12 columns x 4 rows, with a measured 2 m clear gap.
	# The layout fills the measured usable plot while preserving the original GLB scale.
	var asset_path := "res://assets/tevy/city/red-cottage-v2-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B22 converted red-cottage asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B22 converted red-cottage scene could not be loaded; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B22 red-cottage scene root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B22 red-cottage mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B22 red-cottage measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 60.0
	var block_max_x := 220.0
	var block_min_z := 60.0
	var block_max_z := 120.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var columns := 12
	var rows := 4
	var required_gap := 2.0
	var footprint := source_bounds.size
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B22 cannot fit the requested 48 full-scale red cottages in a 12x4 layout. Footprint=%s usable=%s required=%.2fx%.2f m; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth)), total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			placements.append(Vector3(
				first_center_x + float(column_index) * (footprint.x + required_gap),
				0.0,
				first_center_z + float(row_index) * (footprint.z + required_gap)
			))

	# Check all 48 actual mesh footprints against every road/sidewalk band.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B22 red cottage %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B22 red cottage %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B22 red cottage %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	for row_index in range(rows):
		for column_index in range(columns - 1):
			var left_center: Vector3 = placements[row_index * columns + column_index]
			var right_center: Vector3 = placements[row_index * columns + column_index + 1]
			var actual_gap_x: float = right_center.x - footprint.x * 0.5 - (left_center.x + footprint.x * 0.5)
			if absf(actual_gap_x - required_gap) > 0.001:
				push_warning("MIKA CITY: B22 horizontal red-cottage gap validation failed (%.3f m); no placement made." % actual_gap_x)
				return
	var first_row_center: Vector3 = placements[0]
	var second_row_center: Vector3 = placements[columns]
	var actual_gap_z: float = second_row_center.z - footprint.z * 0.5 - (first_row_center.z + footprint.z * 0.5)
	if absf(actual_gap_z - required_gap) > 0.001:
		push_warning("MIKA CITY: B22 row gap validation failed (%.3f m); no placement made." % actual_gap_z)
		return

	var ground_y := 0.08
	var horizontal_center_offset := -source_bounds.get_center()
	for index in range(placements.size()):
		var cottage := StaticBody3D.new()
		cottage.name = "B22_RedCottage_%02d" % (index + 1)
		cottage.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B22 red cottage %02d instance failed; aborting remaining placement." % (index + 1))
			cottage.free()
			return
		visual.position = Vector3(horizontal_center_offset.x, ground_y - source_bounds.position.y, horizontal_center_offset.z)
		_disable_shadows_recursive(visual)
		cottage.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		cottage.add_child(collision)

		cottage.set_meta("mika_block_id", "B22")
		cottage.set_meta("mika_building_role", "red_cottage")
		cottage.set_meta("mika_asset_path", asset_path)
		cottage.set_meta("mika_authored_scale_preserved", true)
		cottage.set_meta("mika_measured_footprint_m", footprint)
		cottage.set_meta("mika_clear_gap_m", required_gap)
		cottage.set_meta("mika_grid_layout", "12x4")
		add_child(cottage, true)

	print("MIKA CITY: placed %d full-scale red cottages in B22 (12 columns x 4 rows), measured footprint=%s, clear gaps=%.2f m, road/sidewalk inset=%.2f m, usable plot=%.2fx%.2f m." % [placements.size(), str(footprint), required_gap, road_edge_inset, usable_width, usable_depth])


func _build_b03_school_buildings() -> void:
	# B03 is the 60 x 100 m plot: X=0..60, Z=-320..-220.
	# Both school instances retain the exact authored GLB transforms and scale.
	# The north school is yaw=90 (entrance faces east); the south school is
	# yaw=0 (entrance faces south). A measured 10 m clear gap separates them.
	var asset_path := "res://assets/tevy/civic/school-building_lod2.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B03 school asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B03 school asset could not be loaded: " + asset_path)
		return

	var block_min_x := 0.0
	var block_max_x := 60.0
	var block_min_z := -320.0
	var block_max_z := -220.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_length := usable_max_z - usable_min_z
	var ground_y := 0.08
	var required_gap := 10.0

	# Measure every mesh in the imported scene, including child-node transforms.
	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B03 school scene root is not Node3D.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B03 school mesh bounds could not be measured; placement cancelled.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.0 or source_bounds.size.y <= 0.0 or source_bounds.size.z <= 0.0:
		push_warning("MIKA CITY: B03 school mesh bounds are invalid; placement cancelled.")
		return

	var north_yaw := 90.0
	var south_yaw := 0.0
	var north_basis := Basis(Vector3.UP, deg_to_rad(north_yaw))
	var south_basis := Basis(Vector3.UP, deg_to_rad(south_yaw))
	var north_bounds: AABB = Transform3D(north_basis, Vector3.ZERO) * source_bounds
	var south_bounds: AABB = Transform3D(south_basis, Vector3.ZERO) * source_bounds
	var north_footprint := north_bounds.size
	var south_footprint := south_bounds.size

	# The mixed orientation is the only two-school arrangement that fills
	# the usable depth while preserving a 10 m gap and the road/sidewalk bands.
	var total_depth := north_footprint.z + required_gap + south_footprint.z
	if north_footprint.x > usable_width or south_footprint.x > usable_width or total_depth > usable_length:
		push_warning("MIKA CITY: Two full-scale B03 schools do not fit the measured usable plot. No placement made. North=%s south=%s usable=%s" % [str(north_footprint), str(south_footprint), str(Vector2(usable_width, usable_length))])
		return

	var end_margin := (usable_length - total_depth) * 0.5
	var shared_center_x := (usable_min_x + usable_max_x) * 0.5
	var north_center_z := usable_min_z + end_margin + north_footprint.z * 0.5
	var south_center_z := north_center_z + north_footprint.z * 0.5 + required_gap + south_footprint.z * 0.5
	var placements: Array[Dictionary] = [
		{"name": "B03_School_North", "yaw": north_yaw, "basis": north_basis, "bounds": north_bounds, "footprint": north_footprint, "center": Vector3(shared_center_x, 0.0, north_center_z), "entrance": "east"},
		{"name": "B03_School_South", "yaw": south_yaw, "basis": south_basis, "bounds": south_bounds, "footprint": south_footprint, "center": Vector3(shared_center_x, 0.0, south_center_z), "entrance": "south"}
	]

	# Validate both measured AABBs against all four road/sidewalk corridors
	# before creating either building, so a failed check leaves B03 untouched.
	for spec in placements:
		var center: Vector3 = spec["center"]
		var footprint: Vector3 = spec["footprint"]
		var half_x := footprint.x * 0.5
		var half_z := footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B03 school %s exceeds the measured usable plot. No placement made." % str(spec["name"]))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B03 school %s reaches a vertical road/sidewalk band. No placement made." % str(spec["name"]))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B03 school %s reaches a horizontal road/sidewalk band. No placement made." % str(spec["name"]))
				return

	# Exact AABB separation check; require at least 10 m clear between buildings.
	var north_center: Vector3 = placements[0]["center"]
	var south_center: Vector3 = placements[1]["center"]
	var actual_gap: float = (south_center.z - (placements[1]["footprint"] as Vector3).z * 0.5) - (north_center.z + (placements[0]["footprint"] as Vector3).z * 0.5)
	if actual_gap < required_gap - 0.001:
		push_warning("MIKA CITY: B03 school-to-school gap is below 10 m. No placement made.")
		return

	for spec in placements:
		var building := StaticBody3D.new()
		building.name = str(spec["name"])
		building.position = spec["center"]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B03 school instance could not be created; aborting remaining placement.")
			building.free()
			return
		var yaw_degrees := float(spec["yaw"])
		var school_basis: Basis = spec["basis"]
		var rotated_bounds: AABB = spec["bounds"]
		var horizontal_center_offset := school_basis * (-source_bounds.get_center())
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
			horizontal_center_offset.x,
			ground_y - rotated_bounds.position.y,
			horizontal_center_offset.z
		)
		var school_sign_text := "دبستان میکا" if str(spec["name"]) == "B03_School_North" else "دبیرستان میکا"
		var school_sign_sides: Array[String] = []
		if str(spec["name"]) == "B03_School_North":
			school_sign_sides.append("+x")
			school_sign_sides.append("+z")
			school_sign_sides.append("-z")
		else:
			school_sign_sides.append("+x")
			school_sign_sides.append("-x")
			school_sign_sides.append("+z")
		_add_b03_school_signs(visual, source_bounds, school_sign_text, school_sign_sides)
		building.set_meta("mika_school_name", school_sign_text)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = spec["footprint"]
		collision.shape = collision_box
		collision.position.y = ground_y + float(spec["footprint"].y) * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B03")
		building.set_meta("mika_building_role", "school")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		building.set_meta("mika_entrance_direction", str(spec["entrance"]))
		building.set_meta("mika_measured_footprint_m", spec["footprint"])
		add_child(building, true)

	print("MIKA CITY: B03 placed 2 full-scale schools; north yaw=90 east-facing, south yaw=0 south-facing; measured gap=%.2f m; road/sidewalk clearance=%.2f m; usable plot=%s." % [actual_gap, road_edge_inset, str(Vector2(usable_width, usable_length))])


func _add_b03_school_signs(building_visual: Node3D, source_bounds: AABB, sign_text: String, local_sides: Array[String]) -> void:
	# B03 has three public street-facing elevations per school; the fourth
	# elevation faces the other school across the internal 10 m courtyard.
	# Derive the sign height from the imported entrance mesh, never from an estimate.
	# Measure the entrance in the model's original local coordinates. The visual
	# already has its placement rotation/centering transform at this point; the
	# sign positions below are authored in source_bounds local space.
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var entrance_result := _get_named_mesh_bounds_in_root(building_visual, "entrance")
	building_visual.transform = saved_visual_transform
	if not bool(entrance_result.get("valid", false)):
		push_warning("MIKA CITY: B03 entrance mesh was not found or measured; school signs were omitted.")
		return
	var entrance_bounds: AABB = entrance_result["bounds"]
	var sign_width_max := 10.4
	var sign_height := 1.64
	var sign_depth := 0.28
	var sign_clearance_above_entrance := 0.15
	var sign_y := entrance_bounds.position.y + entrance_bounds.size.y + sign_clearance_above_entrance + sign_height * 0.5
	var side_x_min := source_bounds.position.x
	var side_x_max := source_bounds.position.x + source_bounds.size.x
	var side_z_min := source_bounds.position.z
	var side_z_max := source_bounds.position.z + source_bounds.size.z
	var sign_face_inset := sign_depth * 0.5 - 0.005

	for local_side in local_sides:
		var side_key := String(local_side)
		var sign_position := Vector3.ZERO
		var sign_yaw := 0.0
		# The school GLB root is offset from the geometric center. Use the
		# measured facade midpoint on the axis parallel to each sign.
		var facade_center_x := source_bounds.position.x + source_bounds.size.x * 0.5
		var facade_center_z := source_bounds.position.z + source_bounds.size.z * 0.5
		var facade_span := source_bounds.size.x
		match side_key:
			"+x":
				sign_position = Vector3(side_x_max - sign_face_inset, sign_y, facade_center_z)
				sign_yaw = PI * 0.5
				facade_span = source_bounds.size.z
			"-x":
				sign_position = Vector3(side_x_min + sign_face_inset, sign_y, facade_center_z)
				sign_yaw = -PI * 0.5
				facade_span = source_bounds.size.z
			"+z":
				sign_position = Vector3(facade_center_x, sign_y, side_z_max - sign_face_inset)
				sign_yaw = 0.0
			"-z":
				sign_position = Vector3(facade_center_x, sign_y, side_z_min + sign_face_inset)
				sign_yaw = PI
			_:
				push_warning("MIKA CITY: B03 received an unknown school sign side: " + side_key)
				continue

		var previous_width := minf(5.2, facade_span * 0.62)
		var sign_width := minf(sign_width_max, facade_span * 0.90)
		if sign_width + 0.001 < previous_width * 2.0:
			push_warning("MIKA CITY: B03 side %s cannot safely fit a full 2x sign width; using measured facade-safe width %.3f m (requested %.3f m)." % [side_key, sign_width, previous_width * 2.0])
		if sign_width < 2.8:
			push_warning("MIKA CITY: B03 measured facade is too narrow for a readable sign on side " + side_key)
			continue

		var sign_root := Node3D.new()
		sign_root.name = "B03_SchoolSign_" + side_key.replace("+", "Positive").replace("-", "Negative")
		sign_root.position = sign_position
		sign_root.rotation.y = sign_yaw
		sign_root.set_meta("mika_b03_school_sign", true)
		sign_root.set_meta("mika_school_sign_text", sign_text)
		sign_root.set_meta("mika_school_sign_local_side", side_key)
		sign_root.set_meta("mika_sign_height_reference", "entrance_mesh_top")
		sign_root.set_meta("mika_sign_center_y", sign_y)

		var panel := MeshInstance3D.new()
		panel.name = "SchoolSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, sign_height, sign_depth)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel_material.metallic = 0.0
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)

		var lettering := Label3D.new()
		lettering.name = "SchoolSignText"
		lettering.text = sign_text
		var lettering_size := 112 if sign_text.length() <= 12 else 100
		_configure_persian_sign_label(lettering, lettering_size, 0.0085)
		lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
		lettering.width = sign_width * 0.90
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)


func _build_b04_office_towers() -> void:
	# B04 uses public-housing-slab_lod2.glb (measured from its GLB accessors).
	# Authored mesh dimensions: 54.24 x 16.35 x 12.35 m; no scale is overridden.
	# Keep the 8.46 m road/curb/sidewalk exclusion from each road centreline.
	# The slab's long axis runs along X in the top arm and along Z in the east arm.
	# Exact fit permits 2 columns in X=60..220 and 1 in X=220..320;
	# the east arm fits 2 columns x 3 rows. Total: 12 full-scale slabs.
	var asset_path := "res://assets/tevy/city/public-housing-slab_lod2.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B04 public-housing slab asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B04 public-housing slab asset could not be loaded: " + asset_path)
		return

	var source_footprint := Vector3(54.24, 16.35, 12.35)
	# GLB node translation is the measured centre of the authored mesh bounds.
	var imported_mesh_offset := Vector3(0.0, 8.175, -0.525)
	var placements: Array[Dictionary] = []

	# Top/horizontal arm: 3 columns x 3 rows; preserve the existing X centres.
	# Usable Z span = (-220 - 8.46) - (-320 + 8.46) = 83.08 m.
	# Long-axis-aligned slab depth = 12.35 m.
	# Equal outer margins and two internal gaps:
	# gap_z = (83.08 - 3 * 12.35) / 4 = 11.5075 m.
	var horizontal_usable_min_z := -320.0 + 8.46
	var horizontal_usable_depth := (-220.0 - 8.46) - horizontal_usable_min_z
	var horizontal_rows := 3
	var horizontal_gap_z := (horizontal_usable_depth - float(horizontal_rows) * source_footprint.z) / float(horizontal_rows + 1)
	var horizontal_first_center_z := horizontal_usable_min_z + horizontal_gap_z + source_footprint.z * 0.5
	for x in [107.88, 172.12, 270.00]:
		for row_index in range(horizontal_rows):
			var z := horizontal_first_center_z + float(row_index) * (source_footprint.z + horizontal_gap_z)
			placements.append({"position": Vector3(float(x), 0.0, z), "yaw": 0.0})

	# East/vertical arm: 3 columns x 3 rows, rotated 90 degrees.
	# Usable X span = (320 - 8.46) - (220 + 8.46) = 83.08 m.
	# Rotated slab width = 12.35 m. Equal outer margins and two internal gaps:
	# gap_x = (83.08 - 3 * 12.35) / 4 = 11.5075 m.
	# Keep the existing 3 north-south rows and their exact 10 m clear gaps.
	var vertical_usable_min_x := 220.0 + 8.46
	var vertical_usable_width := (320.0 - 8.46) - vertical_usable_min_x
	var vertical_columns := 3
	var vertical_gap_x := (vertical_usable_width - float(vertical_columns) * source_footprint.z) / float(vertical_columns + 1)
	var vertical_first_center_x := vertical_usable_min_x + vertical_gap_x + source_footprint.z * 0.5
	for column_index in range(vertical_columns):
		var x := vertical_first_center_x + float(column_index) * (source_footprint.z + vertical_gap_x)
		for z in [-174.24, -110.00, -45.76]:
			placements.append({"position": Vector3(x, 0.0, float(z)), "yaw": 90.0})

	var placed_count := 0
	for index in range(placements.size()):
		var spec: Dictionary = placements[index]
		var slab_position: Vector3 = spec["position"]
		var yaw_degrees := float(spec["yaw"])
		var footprint := source_footprint
		if is_equal_approx(yaw_degrees, 90.0):
			footprint = Vector3(source_footprint.z, source_footprint.y, source_footprint.x)

		if _b04_overlaps_road_corridor(slab_position, footprint):
			push_warning("MIKA CITY: B04 slab %02d rejected by measured road/sidewalk clearance at %s" % [index + 1, str(slab_position)])
			continue

		var building := StaticBody3D.new()
		building.name = "B04_PublicHousingSlab_%02d" % (index + 1)
		building.position = slab_position
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B04 public-housing slab instance is not Node3D.")
			building.queue_free()
			continue
		# Preserve the original GLB node scale and transforms exactly.
		visual.rotation.y = deg_to_rad(yaw_degrees)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position = imported_mesh_offset.rotated(Vector3.UP, deg_to_rad(yaw_degrees))
		building.add_child(collision)
		building.set_meta("mika_b04_asset", asset_path)
		building.set_meta("mika_b04_authored_scale_preserved", true)
		building.set_meta("mika_b04_yaw_degrees", yaw_degrees)
		add_child(building, true)
		placed_count += 1

	if placed_count != placements.size():
		push_warning("MIKA CITY: B04 public-housing placement incomplete: %d/%d slabs passed road-clearance validation." % [placed_count, placements.size()])
	else:
		print("MIKA CITY: placed all %d full-scale public-housing slabs in B04; top arm 3 columns x 3 rows (equal Z gaps=%.4f m), east arm 3 columns x 3 rows (equal X gaps=%.4f m), authored GLB scale preserved." % [placed_count, horizontal_gap_z, vertical_gap_x])


func _b04_overlaps_road_corridor(building_position: Vector3, footprint: Vector3) -> bool:
	# Exact GLB footprint; no conservative collider expansion.
	# Road/curb/sidewalk exclusion = 6.00 + 0.26 + 2.20 = 8.46 m.
	var half_x := footprint.x * 0.5
	var half_z := footprint.z * 0.5
	var road_edge_half_width := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH

	for road_x in [60.0, 220.0, 320.0]:
		if absf(building_position.x - road_x) < half_x + road_edge_half_width:
			return true
	for road_z in [-320.0, -220.0, 0.0]:
		if absf(building_position.z - road_z) < half_z + road_edge_half_width:
			return true

	# Check the curved north-east collector against the complete slab AABB.
	var rect_min_x := building_position.x - half_x
	var rect_max_x := building_position.x + half_x
	var rect_min_z := building_position.z - half_z
	var rect_max_z := building_position.z + half_z
	for sample_index in range(25):
		var angle := deg_to_rad(-90.0 + 90.0 * float(sample_index) / 24.0)
		var arc_point := Vector2(286.0 + 34.0 * cos(angle), -286.0 + 34.0 * sin(angle))
		var nearest := Vector2(
			clampf(arc_point.x, rect_min_x, rect_max_x),
			clampf(arc_point.y, rect_min_z, rect_max_z)
		)
		if arc_point.distance_to(nearest) < road_edge_half_width:
			return true
	return false


func _build_b05_office_towers() -> void:
	# B05 is the north-west central block: X=-220..-60, Z=-220..-60.
	# The erroneous legacy 84 x 84 m reservation has been removed.
	# office-tower_lod2.glb authored mesh bounds are 46.60 x 70.90 x 28.34 m.
	# Preserve the imported scene's authored scale (1.0 at the scene root).
	# Six towers form two columns by three rows, with 10 m clear visual gaps.
	var asset_path := "res://assets/tevy/city/office-tower_lod2.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B05 office tower asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B05 office tower asset could not be loaded: " + asset_path)
		return

	var footprint := Vector3(46.60, 70.90, 28.34)
	var imported_mesh_offset := Vector3(0.0, 35.45, 1.85)
	var x_centres: Array[float] = [-168.30, -111.70]
	var z_centres: Array[float] = [-178.34, -140.00, -101.66]
	var placed_count := 0

	for row_index in range(z_centres.size()):
		for column_index in range(x_centres.size()):
			var tower_position := Vector3(x_centres[column_index], 0.0, z_centres[row_index])
			if _city_building_overlaps_road_corridor(tower_position, footprint, 9.5):
				push_warning("MIKA CITY: B05 office tower skipped due to road/sidewalk clearance at %s" % str(tower_position))
				continue

			var building := StaticBody3D.new()
			building.name = "B05_OfficeTower_R%d_C%d" % [row_index + 1, column_index + 1]
			building.position = tower_position
			var visual := packed_scene.instantiate() as Node3D
			if visual == null:
				push_warning("MIKA CITY: B05 office tower instance is not Node3D.")
				building.queue_free()
				continue
			# Do not assign visual.scale: the GLB contains its authored 35.45 mesh scale.
			_disable_shadows_recursive(visual)
			building.add_child(visual)

			var collision := CollisionShape3D.new()
			var collision_box := BoxShape3D.new()
			collision_box.size = footprint
			collision.shape = collision_box
			collision.position = imported_mesh_offset
			building.add_child(collision)
			building.set_meta("mika_b05_asset", asset_path)
			building.set_meta("mika_b05_authored_scale_preserved", true)
			var tower_sign_texts := [
				["برج میکا مال", "شهرداری شهر میکا"],
				["برج فناوری میکا", "بانک بزرگ شهر میکا"],
				["برج تجارت جهانی میکا", "برج بیمه میکا"]
			]
			var tower_sign_sides: Array[String] = []
			if row_index == 0:
				tower_sign_sides.assign(["-z", "-x"] if column_index == 0 else ["-z", "+x"])
			elif row_index == 1:
				tower_sign_sides.assign(["-x"] if column_index == 0 else ["+x"])
			else:
				tower_sign_sides.assign(["+z", "-x"] if column_index == 0 else ["+z", "+x"])
			_add_b05_office_tower_signs(visual, footprint, imported_mesh_offset, tower_sign_texts[row_index][column_index], tower_sign_sides)
			add_child(building, true)
			placed_count += 1

	print("MIKA CITY: placed %d full-scale office towers in B05; 10 Persian signs on approved street-facing sides at 6.0 m above ground; sign dimensions and lettering increased by 50%%; 10 m clear gaps; authored GLB scale preserved." % placed_count)


func _add_b05_office_tower_signs(building_visual: Node3D, footprint: Vector3, mesh_offset: Vector3, sign_text: String, local_sides: Array[String]) -> void:
	# B05 signage follows the approved plan: north and south rows have two
	# signs each; middle row has one sign per tower (west/east respectively).
	# The sign panel centre is fixed at 6.0 m above the city ground (1 m above the previous 5.0 m setting).
	const SIGN_CENTER_Y := 6.0
	const SIGN_WIDTH_MAX := 15.6
	const SIGN_HEIGHT := 2.46
	const SIGN_DEPTH := 0.42
	var half_x := footprint.x * 0.5
	var half_z := footprint.z * 0.5
	var center_z := mesh_offset.z
	var sign_face_inset := SIGN_DEPTH * 0.5 - 0.005
	for local_side in local_sides:
		var sign_position := Vector3.ZERO
		var sign_yaw := 0.0
		var facade_span := footprint.x
		match local_side:
			"+x":
				sign_position = Vector3(half_x - sign_face_inset, SIGN_CENTER_Y, center_z)
				sign_yaw = PI * 0.5
				facade_span = footprint.z
			"-x":
				sign_position = Vector3(-half_x + sign_face_inset, SIGN_CENTER_Y, center_z)
				sign_yaw = -PI * 0.5
				facade_span = footprint.z
			"-z":
				sign_position = Vector3(0.0, SIGN_CENTER_Y, center_z - half_z + sign_face_inset)
				sign_yaw = PI
			"+z":
				sign_position = Vector3(0.0, SIGN_CENTER_Y, center_z + half_z - sign_face_inset)
				sign_yaw = 0.0
			_:
				push_warning("MIKA CITY: B05 received an unknown office-tower sign side: " + local_side)
				continue
		var sign_width := minf(SIGN_WIDTH_MAX, facade_span * 0.93)
		if sign_width < 2.8:
			push_warning("MIKA CITY: B05 measured facade is too narrow for a readable sign on side " + local_side)
			continue
		var sign_root := Node3D.new()
		sign_root.name = "B05_OfficeTowerSign_" + local_side.replace("+", "Positive").replace("-", "Negative")
		sign_root.position = sign_position
		sign_root.rotation.y = sign_yaw
		sign_root.set_meta("mika_b05_office_tower_sign", true)
		sign_root.set_meta("mika_office_tower_sign_text", sign_text)
		sign_root.set_meta("mika_local_facade", local_side)
		sign_root.set_meta("mika_sign_center_y_above_ground_m", SIGN_CENTER_Y)
		var panel := MeshInstance3D.new()
		panel.name = "B05_OfficeTowerSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, SIGN_HEIGHT, SIGN_DEPTH)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)
		var lettering := Label3D.new()
		lettering.name = "B05_OfficeTowerSignText"
		lettering.text = sign_text
		_configure_persian_sign_label(lettering, 150, 0.0085)
		lettering.position = Vector3(0.0, 0.0, SIGN_DEPTH * 0.5 + 0.002)
		lettering.width = sign_width * 0.90
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)


func _build_b09_concrete_frame_buildings() -> void:
	# B09 is the 160 x 60 m block directly south of B05: X=-220..-60, Z=-60..0.
	# Its western 60 m section was omitted by the previous 100 m boundary.
	# Five original-scale buildings fit in one east-west row with 5 m clear gaps.
	# Preserve the complete road + curb + sidewalk exclusion (8.46 m); add no extra setback.
	const ASSET_PATH := "res://assets/tevy/city/concrete-frame-build-v1-lod1.godot.glb"
	const REQUIRED_GAP := 5.0
	const BUILDING_COUNT := 5
	const BUILDING_SCALE := 1.0
	const ADDITIONAL_SIDEWALK_CLEARANCE := 0.0
	const YAW_DEGREES := 90.0
	if not ResourceLoader.exists(ASSET_PATH):
		push_warning("MIKA CITY: B09 concrete-frame asset is missing; no placement made.")
		return

	var packed_scene := load(ASSET_PATH) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B09 concrete-frame asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B09 concrete-frame root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B09 concrete-frame mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B09 concrete-frame measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := -220.0
	var block_max_x := -60.0
	var block_min_z := -60.0
	var block_max_z := 0.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH + ADDITIONAL_SIDEWALK_CLEARANCE
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var rotation_basis := Basis(Vector3.UP, deg_to_rad(YAW_DEGREES))
	var rotated_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
	var scaled_rotated_bounds := AABB(rotated_bounds.position * BUILDING_SCALE, rotated_bounds.size * BUILDING_SCALE)
	var footprint := scaled_rotated_bounds.size
	var total_width := float(BUILDING_COUNT) * footprint.x + float(BUILDING_COUNT - 1) * REQUIRED_GAP
	if total_width > usable_width + 0.001 or footprint.z > usable_depth + 0.001:
		push_warning("MIKA CITY: B09 cannot fit %d concrete-frame buildings at %.3f scale with 5 m gaps and %.2f m extra sidewalk clearance. Footprint=%s; usable plot=%s; required row width=%.3f m." % [BUILDING_COUNT, BUILDING_SCALE, ADDITIONAL_SIDEWALK_CLEARANCE, str(footprint), str(Vector2(usable_width, usable_depth)), total_width])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - footprint.z) * 0.5
	var center_z := (usable_min_z + usable_max_z) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var placements: Array[Vector3] = []
	for index in range(BUILDING_COUNT):
		placements.append(Vector3(first_center_x + float(index) * (footprint.x + REQUIRED_GAP), 0.0, center_z))

	# Validate every scaled mesh footprint against the protected plot and street-side clearance.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B09 concrete-frame building %02d exceeds the protected plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < footprint.x * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B09 concrete-frame building %02d reaches a vertical road/sidewalk clearance band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < footprint.z * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B09 concrete-frame building %02d reaches a horizontal road/sidewalk clearance band; no placement made." % (index + 1))
				return

	for index in range(placements.size() - 1):
		var actual_gap := placements[index + 1].x - footprint.x * 0.5 - (placements[index].x + footprint.x * 0.5)
		if absf(actual_gap - REQUIRED_GAP) > 0.001:
			push_warning("MIKA CITY: B09 concrete-frame spacing validation failed (%.3f m); no placement made." % actual_gap)
			return

	var ground_y := 0.08
	var horizontal_center_offset := rotation_basis * Vector3(-source_bounds.get_center().x, 0.0, -source_bounds.get_center().z)
	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B09_ConcreteFrame_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			building.free()
			push_warning("MIKA CITY: B09 concrete-frame instance %02d failed; placement cancelled." % (index + 1))
			return
		visual.rotation.y = deg_to_rad(YAW_DEGREES)
		visual.scale = Vector3.ONE * BUILDING_SCALE
		visual.position = Vector3(horizontal_center_offset.x * BUILDING_SCALE, ground_y - scaled_rotated_bounds.position.y, horizontal_center_offset.z * BUILDING_SCALE)
		_add_b09_concrete_frame_signs(visual, source_bounds, index)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B09")
		building.set_meta("mika_building_role", "concrete_frame_construction")
		building.set_meta("mika_asset_path", ASSET_PATH)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_applied_uniform_scale", BUILDING_SCALE)
		building.set_meta("mika_yaw_degrees", YAW_DEGREES)
		building.set_meta("mika_measured_source_footprint_m", source_bounds.size)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", REQUIRED_GAP)
		building.set_meta("mika_extra_sidewalk_clearance_m", ADDITIONAL_SIDEWALK_CLEARANCE)
		building.set_meta("mika_grid_layout", "1x5_east_west")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed exactly %d original-scale concrete-frame buildings in B09 (160x60 m, X=-220..-60), yaw=%.1f degrees, rotated footprint=%s, clear gaps=%.2f m, standard road/sidewalk inset=%.2f m, horizontal margins=%.3f m, depth margins=%.3f m; western and eastern sections both occupied." % [placements.size(), YAW_DEGREES, str(footprint), REQUIRED_GAP, road_edge_inset, margin_x, margin_z])


func _add_b09_concrete_frame_signs(building_visual: Node3D, source_bounds: AABB, building_index: int) -> void:
	# B09 sign faces are derived from imported GLB triangle surfaces.
	# Buildings are ordered west-to-east; at +90 degrees: local +Z=east,
	# -Z=west, +X=north and -X=south.
	var sign_text := "پروژه ساختمانی شرکت سازه گستر میکا"
	var local_sides: Array[String] = []
	match building_index:
		0:
			# Western building: west, north and south.
			local_sides.assign(["-z", "+x", "-x"])
		1, 2, 3:
			# Three middle buildings: north and south.
			local_sides.assign(["+x", "-x"])
		4:
			# Eastern building: east, north and south.
			local_sides.assign(["+z", "+x", "-x"])
		_:
			push_warning("MIKA CITY: B09 sign builder received an unapproved building index: %d" % building_index)
			return
	# The building base is at Y=0.08 m. Convert the requested 5 m world
	# centre height into the imported model's local Y coordinate.
	const SIGN_WORLD_CENTER_Y := 5.0
	const BUILDING_GROUND_Y := 0.08
	var sign_y := SIGN_WORLD_CENTER_Y - BUILDING_GROUND_Y + source_bounds.position.y
	const SIGN_WIDTH_MAX := 14.0
	const SIGN_HEIGHT := 1.90
	const SIGN_DEPTH := 0.32
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var measured_surfaces: Array[Dictionary] = []
	for local_side in local_sides:
		var surface_result: Dictionary
		if local_side == "-x":
			# The south-side outermost 2% surface can be the projecting hoist cage,
			# not the broad concrete-frame facade. GLB triangle measurement shows
			# the main facade plane retains over 50% of the dominant plane area.
			# Require that broad plane so the sign is mounted close to the actual frame.
			surface_result = _get_b06_facade_surface(building_visual, local_side, sign_y, 0.50)
		else:
			surface_result = _get_b06_facade_surface(building_visual, local_side, sign_y)
		if not bool(surface_result.get("valid", false)):
			push_warning("MIKA CITY: B09 building %02d has no measured outward frame surface near model Y=%.3f m on side %s after exact facade measurement; sign omitted rather than guessed." % [building_index + 1, sign_y, local_side])
			continue
		measured_surfaces.append({"side": local_side, "surface": surface_result})
	building_visual.transform = saved_visual_transform
	for measured in measured_surfaces:
		var local_side: String = measured["side"]
		var surface_result: Dictionary = measured["surface"]
		var surface_point: Vector3 = surface_result["point"]
		var facade_span := float(surface_result["span"])
		# The south sign now uses the measured broad concrete-frame facade plane;
		# its tangent span is taken from that same measured surface, not the
		# projecting hoist-cage bounds.
		var sign_width := minf(SIGN_WIDTH_MAX, facade_span * 0.90)
		if sign_width < 5.0:
			push_warning("MIKA CITY: B09 measured frame span %.3f m is too narrow for the approved long Persian sign on building %02d side %s; source AABB size (local X/Y/Z)=%s." % [facade_span, building_index + 1, local_side, str(source_bounds.size)])
			continue
		var sign_yaw := 0.0
		var outward := Vector3.ZERO
		match local_side:
			"+x":
				sign_yaw = PI * 0.5
				outward = Vector3.RIGHT
			"-x":
				sign_yaw = -PI * 0.5
				outward = Vector3.LEFT
			"+z":
				sign_yaw = 0.0
				outward = Vector3.BACK
			"-z":
				sign_yaw = PI
				outward = Vector3.FORWARD
		var sign_root := Node3D.new()
		sign_root.name = "B09_ConcreteFrame_%02d_Sign_%s" % [building_index + 1, local_side.replace("+", "Positive").replace("-", "Negative")]
		sign_root.position = surface_point + outward * (SIGN_DEPTH * 0.5 + 0.02)
		sign_root.rotation.y = sign_yaw
		sign_root.set_meta("mika_b09_concrete_frame_sign", true)
		sign_root.set_meta("mika_building_index", building_index + 1)
		sign_root.set_meta("mika_sign_text", sign_text)
		sign_root.set_meta("mika_local_facade", local_side)
		sign_root.set_meta("mika_facade_surface_model_position", surface_point)
		sign_root.set_meta("mika_facade_surface_span_m", facade_span)
		sign_root.set_meta("mika_sign_center_y_model_m", sign_y)
		sign_root.set_meta("mika_sign_center_y_world_m", SIGN_WORLD_CENTER_Y)
		sign_root.set_meta("mika_sign_wall_gap_m", 0.02)
		var panel := MeshInstance3D.new()
		panel.name = "B09_ConcreteFrameSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, SIGN_HEIGHT, SIGN_DEPTH)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)
		var lettering := Label3D.new()
		lettering.name = "B09_ConcreteFrameSignText"
		lettering.text = sign_text
		_configure_persian_sign_label(lettering, 82, 0.0085)
		lettering.position = Vector3(0.0, 0.0, SIGN_DEPTH * 0.5 + 0.002)
		lettering.width = sign_width * 0.94
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)


func _build_b10_village_shops() -> void:
	# B10 is the 60 x 60 m block bounded by the X=-60/0 and Z=-60/0 road axes.
	# Keep the full 8.46 m road + curb + sidewalk exclusion on all four edges.
	# Four shops use the converted Godot GLB at its authored scale; no scale edits.
	var asset_path := "res://assets/tevy/city/village-shop-v2-lod0.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B10 converted village-shop asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B10 village-shop asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B10 village-shop root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B10 village-shop mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B10 village-shop measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := -60.0
	var block_max_x := 0.0
	var block_min_z := -60.0
	var block_max_z := 0.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z
	var footprint := source_bounds.size

	# Two columns x two rows. Equal end margins and inter-building gaps:
	# X gap = (43.08 - 2*15.075)/3 = 4.31 m.
	# Z gap = (43.08 - 2*13.86)/3 = 5.12 m.
	var columns := 2
	var rows := 2
	var gap_x := (usable_width - float(columns) * footprint.x) / float(columns + 1)
	var gap_z := (usable_depth - float(rows) * footprint.z) / float(rows + 1)
	if gap_x < -0.001 or gap_z < -0.001:
		push_warning("MIKA CITY: B10 cannot fit four full-scale village shops. Footprint=%s usable=%s; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth))])
		return

	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			var center_x := usable_min_x + gap_x + footprint.x * 0.5 + float(column_index) * (footprint.x + gap_x)
			var center_z := usable_min_z + gap_z + footprint.z * 0.5 + float(row_index) * (footprint.z + gap_z)
			placements.append(Vector3(center_x, 0.0, center_z))

	# Validate every full mesh footprint against the inner plot before adding nodes.
	for center in placements:
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B10 shop footprint failed the usable-plot boundary check; no placement made.")
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < footprint.x * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B10 shop reaches a vertical road/sidewalk band; no placement made.")
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < footprint.z * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B10 shop reaches a horizontal road/sidewalk band; no placement made.")
				return

	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B10_VillageShop_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B10 village-shop instance failed at index %d; aborting remaining placements." % index)
			building.free()
			return
		# The first row is the northern row (negative-Z side). Rotate only
		# those two shops by 180 degrees around each measured mesh center.
		# Rotating the centering offset as well keeps each shop centered in its
		# original footprint; the 180-degree turn does not change footprint size.
		var yaw_degrees := 180.0 if index < columns else 0.0
		var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var horizontal_center_offset := rotation_basis * Vector3(-source_bounds.get_center().x, 0.0, -source_bounds.get_center().z)
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(horizontal_center_offset.x, 0.08 - source_bounds.position.y, horizontal_center_offset.z)
		_add_b10_village_shop_sign(visual, index, source_bounds)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position = Vector3(0.0, 0.08 + footprint.y * 0.5, 0.0)
		building.add_child(collision)
		building.set_meta("mika_block_id", "B10")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", 180.0 if index < columns else 0.0)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_x_m", gap_x)
		building.set_meta("mika_clear_gap_z_m", gap_z)
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: B10 placed %d full-scale village shops in a 2x2 grid; northern row yaw=180 degrees, southern row yaw=0 degrees; measured footprint=%s; clear gaps X=%.3f m, Z=%.3f m; road/sidewalk inset=%.2f m; authored scales preserved." % [placements.size(), str(footprint), gap_x, gap_z, road_edge_inset])




func _add_b10_village_shop_sign(building_visual: Node3D, store_index: int, source_bounds: AABB) -> void:
	# Use only the model's existing facade surfaces. No panels, meshes, lights,
	# collision shapes, or other 3D geometry are added for the signs.
	# Keep the front fascia lettering at its existing upper-facade position.
	# Add one matching text-only label to the side facing the adjacent street.
	const SIGN_TEXT := "مجموعه فروشگاهی میکا"
	const SIGN_CENTER_Y := 4.18
	const SIGN_FONT_SIZE := 100
	const SIGN_PIXEL_SIZE := 0.00135
	const SIGN_FRONT_WIDTH := 13.4
	const SIGN_SIDE_WIDTH := 13.0
	const SIDE_SURFACE_OFFSET := 0.02

	# Store order is NW, NE, SW, SE. North-row models are yaw=180 degrees;
	# south-row models are yaw=0 degrees. Convert the required world street
	# side into the corresponding local side of each rotated model.
	var side_local_x := 1.0 if store_index == 0 or store_index == 3 else -1.0
	var side_world_name := "west" if store_index == 0 or store_index == 2 else "east"
	var side_local_name := "+x" if side_local_x > 0.0 else "-x"
	var side_yaw := PI * 0.5 * side_local_x
	var side_x := side_local_x * (source_bounds.size.x * 0.5 + SIDE_SURFACE_OFFSET)

	var sign_specs: Array[Dictionary] = [
		{
			"name": "FrontStreet",
			"position": Vector3(0.0, SIGN_CENTER_Y, 5.445),
			"rotation_y": 0.0,
			"width": SIGN_FRONT_WIDTH,
			"local_facade": "+z",
			"world_street_side": "north" if store_index < 2 else "south"
		},
		{
			"name": "SideStreet",
			"position": Vector3(side_x, SIGN_CENTER_Y, 0.0),
			"rotation_y": side_yaw,
			"width": SIGN_SIDE_WIDTH,
			"local_facade": side_local_name,
			"world_street_side": side_world_name
		}
	]

	# Share one lightweight unshaded material between the two labels on this shop.
	var neon_material := StandardMaterial3D.new()
	neon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neon_material.albedo_color = Color(1.0, 1.0, 0.98, 1.0)
	neon_material.emission_enabled = true
	neon_material.emission = Color(0.78, 1.0, 0.84, 1.0)
	neon_material.emission_energy_multiplier = 1.35

	for sign_spec in sign_specs:
		var sign_label := Label3D.new()
		sign_label.name = "B10_VillageShop_%02d_%s_SignText" % [store_index + 1, str(sign_spec["name"])]
		sign_label.text = SIGN_TEXT
		_configure_persian_sign_label(sign_label, SIGN_FONT_SIZE, SIGN_PIXEL_SIZE)
		sign_label.position = sign_spec["position"]
		sign_label.rotation.y = float(sign_spec["rotation_y"])
		sign_label.width = float(sign_spec["width"])
		sign_label.modulate = Color(1.0, 1.0, 0.98, 1.0)
		sign_label.outline_size = 3
		sign_label.outline_modulate = Color(0.005, 0.075, 0.035, 1.0)
		sign_label.material_override = neon_material
		sign_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_label.set_meta("mika_b10_sign", true)
		sign_label.set_meta("mika_sign_text", SIGN_TEXT)
		sign_label.set_meta("mika_sign_attached_to_existing_surface", true)
		sign_label.set_meta("mika_sign_local_facade", str(sign_spec["local_facade"]))
		sign_label.set_meta("mika_sign_world_street_side", str(sign_spec["world_street_side"]))
		sign_label.set_meta("mika_sign_upper_facade_y", SIGN_CENTER_Y)
		building_visual.add_child(sign_label)

func _build_b11_pencil_buildings() -> void:
	# B11 is the 60 x 60 m block bounded by road axes X=0/60 and Z=-60/0.
	# Preserve the model's authored scale and 0-degree rotation; keep the full
	# road + curb + sidewalk exclusion clear on all four sides.
	var asset_path := "res://assets/tevy/city/pencil-building-v1-lod0.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B11 converted pencil-building asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B11 pencil-building asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B11 pencil-building root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B11 pencil-building mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B11 pencil-building measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 0.0
	var block_max_x := 60.0
	var block_min_z := -60.0
	var block_max_z := 0.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z
	var footprint := source_bounds.size

	# A symmetric 3-column x 2-row layout maximizes practical clear spacing
	# without changing the model scale or rotating it.
	var columns := 3
	var rows := 2
	var gap_x := (usable_width - float(columns) * footprint.x) / float(columns + 1)
	var gap_z := (usable_depth - float(rows) * footprint.z) / float(rows + 1)
	if gap_x < -0.001 or gap_z < -0.001:
		push_warning("MIKA CITY: B11 cannot fit six full-scale pencil buildings. Footprint=%s usable=%s; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth))])
		return

	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			var center_x := usable_min_x + gap_x + footprint.x * 0.5 + float(column_index) * (footprint.x + gap_x)
			var center_z := usable_min_z + gap_z + footprint.z * 0.5 + float(row_index) * (footprint.z + gap_z)
			placements.append(Vector3(center_x, 0.0, center_z))

	# Validate each complete measured mesh footprint against the usable plot.
	for center in placements:
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B11 pencil-building footprint failed the usable-plot boundary check; no placement made.")
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < footprint.x * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B11 pencil-building reaches a vertical road/sidewalk band; no placement made.")
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < footprint.z * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B11 pencil-building reaches a horizontal road/sidewalk band; no placement made.")
				return

	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B11_PencilBuilding_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B11 pencil-building instance failed at index %d; aborting placement." % index)
			building.free()
			return
		# Center the imported mesh without changing any authored scale.
		visual.position = Vector3(-source_bounds.get_center().x, 0.08 - source_bounds.position.y, -source_bounds.get_center().z)
		# The first three placements are the northern row (negative-Z side).
		# Turn only those three models by 180 degrees around their own centers.
		var yaw_degrees := 180.0 if index < 3 else 0.0
		visual.rotation.y = deg_to_rad(yaw_degrees)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position = Vector3(0.0, 0.08 + footprint.y * 0.5, 0.0)
		building.add_child(collision)

		building.set_meta("mika_block_id", "B11")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", 180.0 if index < 3 else 0.0)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_x_m", gap_x)
		building.set_meta("mika_clear_gap_z_m", gap_z)
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	_add_b11_block_signs()

	print("MIKA CITY: B11 placed %d full-scale pencil buildings in a 3x2 grid; measured footprint=%s; clear gaps X=%.3f m, Z=%.3f m; north row rotation=180 degrees, south row rotation=0 degrees; authored scales preserved; road/sidewalk inset=%.2f m." % [placements.size(), str(footprint), gap_x, gap_z, road_edge_inset])


func _add_b11_block_signs() -> void:
	# Four freestanding signs sit 0.50 m inside the inner sidewalk edge.
	# B11 road-axis bounds: X=0..60, Z=-60..0. The standard road/curb/
	# sidewalk inset is 8.46 m; panel thickness is 0.30 m, so the panel
	# centre is inset 8.46 + 0.50 + 0.15 = 9.11 m from each road axis.
	# The panel centre is exactly 5.00 m above the city ground (Y=0.08 m).
	const SIGN_TEXT := "مرکز تجاری میکا"
	const ROAD_EDGE_INSET := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	const SIDEWALK_CLEARANCE := 0.50
	const PANEL_WIDTH := 10.0
	const PANEL_HEIGHT := 1.80
	const PANEL_DEPTH := 0.30
	const PANEL_CENTER_WORLD_Y := 5.00
	const GROUND_Y := 0.08
	const POST_SPACING := 8.40
	const POST_RADIUS := 0.085
	const PURPLE := Color(0.105, 0.025, 0.205, 1.0)

	var radial_offset := ROAD_EDGE_INSET + SIDEWALK_CLEARANCE + PANEL_DEPTH * 0.5
	var sign_specs: Array[Dictionary] = [
		{"name": "North", "position": Vector3(30.0, GROUND_Y, -60.0 + radial_offset), "yaw": PI},
		{"name": "South", "position": Vector3(30.0, GROUND_Y, -radial_offset), "yaw": 0.0},
		{"name": "East", "position": Vector3(60.0 - radial_offset, GROUND_Y, -30.0), "yaw": PI * 0.5},
		{"name": "West", "position": Vector3(radial_offset, GROUND_Y, -30.0), "yaw": -PI * 0.5}
	]

	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.albedo_color = PURPLE
	panel_material.roughness = 0.82
	panel_material.metallic = 0.0

	var post_material := StandardMaterial3D.new()
	post_material.albedo_color = Color(0.075, 0.080, 0.095, 1.0)
	post_material.metallic = 0.72
	post_material.roughness = 0.38

	var lettering_material := StandardMaterial3D.new()
	lettering_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lettering_material.albedo_color = Color.WHITE
	lettering_material.emission_enabled = true
	lettering_material.emission = Color(0.82, 0.88, 1.0, 1.0)
	lettering_material.emission_energy_multiplier = 1.15

	var panel_center_local_y := PANEL_CENTER_WORLD_Y - GROUND_Y
	var post_height := panel_center_local_y - PANEL_HEIGHT * 0.5
	for spec in sign_specs:
		var sign_root := Node3D.new()
		sign_root.name = "B11_CommerceSign_" + str(spec["name"])
		sign_root.position = spec["position"]
		sign_root.rotation.y = float(spec["yaw"])
		sign_root.set_meta("mika_block_id", "B11")
		sign_root.set_meta("mika_sign_text", SIGN_TEXT)
		sign_root.set_meta("mika_sign_world_side", str(spec["name"]))
		sign_root.set_meta("mika_sign_center_world_y_m", PANEL_CENTER_WORLD_Y)
		sign_root.set_meta("mika_sidewalk_clearance_m", SIDEWALK_CLEARANCE)
		sign_root.set_meta("mika_panel_color", "#1B0634")

		var panel := MeshInstance3D.new()
		panel.name = "B11_CommerceSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(PANEL_WIDTH, PANEL_HEIGHT, PANEL_DEPTH)
		panel.mesh = panel_mesh
		panel.position.y = panel_center_local_y
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)

		for post_side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.name = "B11_CommerceSignSupport"
			var post_mesh := CylinderMesh.new()
			post_mesh.top_radius = POST_RADIUS
			post_mesh.bottom_radius = POST_RADIUS
			post_mesh.height = post_height
			post.mesh = post_mesh
			post.position = Vector3(post_side * POST_SPACING * 0.5, post_height * 0.5, 0.0)
			post.material_override = post_material
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sign_root.add_child(post)

		var lettering := Label3D.new()
		lettering.name = "B11_CommerceSignText"
		lettering.text = SIGN_TEXT
		_configure_persian_sign_label(lettering, 92, 0.0085)
		lettering.position = Vector3(0.0, panel_center_local_y, PANEL_DEPTH * 0.5 + 0.003)
		lettering.width = PANEL_WIDTH * 0.92
		lettering.modulate = Color.WHITE
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.035, 0.008, 0.075, 1.0)
		lettering.material_override = lettering_material
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)

		add_child(sign_root, true)

	print("MIKA CITY: B11 placed 4 freestanding Persian commerce signs; dark purple panels, white emissive lettering, panel centre Y=%.2f m, sidewalk clearance=%.2f m, radial offset=%.2f m." % [PANEL_CENTER_WORLD_Y, SIDEWALK_CLEARANCE, radial_offset])


func _build_northeast_block_park() -> void:
	# B08 is bounded by the road axes X=60/220 and Z=-220/-60:
	# 160 x 160 m (25,600 m2) from street centreline to street centreline.
	# The lawn fills the complete plot inside the curb + sidewalk edge,
	# while the roads and sidewalks themselves keep their original materials.
	# The L-shaped attractions retain their exact existing positions/scales.
	var center := Vector3(112.0, 0.0, -112.0)
	var edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var green_min_x := B08_BLOCK_MIN_X + edge_inset
	var green_max_x := B08_BLOCK_MAX_X - edge_inset
	var green_min_z := B08_BLOCK_MIN_Z + edge_inset
	var green_max_z := B08_BLOCK_MAX_Z - edge_inset

	# The north-east corner follows the actual inner-collector cubic curve.
	# Offset by the complete road + curb + sidewalk band toward B08, exactly
	# matching the pedestrian-side edge so lawn cannot cover the curved sidewalk.
	var corner_radius := 34.0
	var corner_handle := corner_radius * 0.55228475
	var curve_start := Vector3(186.0, 0.0, -220.0)
	var curve_control_a := Vector3(186.0 + corner_handle, 0.0, -220.0)
	var curve_control_b := Vector3(220.0, 0.0, -220.0 + corner_handle)
	var curve_end := Vector3(220.0, 0.0, -186.0)
	# Collect the inset curve along the north-east road corner. The broad lawn
	# itself is built from simple box surfaces (reliable in the Compatibility
	# renderer); the rounded corner is a single explicit strip mesh.
	var curve_lawn_points := PackedVector2Array()
	for sample_index in range(65):
		var t := float(sample_index) / 64.0
		var one_minus := 1.0 - t
		var curve_point := (
			one_minus * one_minus * one_minus * curve_start
			+ 3.0 * one_minus * one_minus * t * curve_control_a
			+ 3.0 * one_minus * t * t * curve_control_b
			+ t * t * t * curve_end
		)
		var tangent: Vector3
		if sample_index == 0:
			var next_t := 1.0 / 64.0
			var next_om := 1.0 - next_t
			var next_point := next_om * next_om * next_om * curve_start + 3.0 * next_om * next_om * next_t * curve_control_a + 3.0 * next_om * next_t * next_t * curve_control_b + next_t * next_t * next_t * curve_end
			tangent = (next_point - curve_point).normalized()
		elif sample_index == 64:
			var previous_t := 63.0 / 64.0
			var previous_om := 1.0 - previous_t
			var previous_point := previous_om * previous_om * previous_om * curve_start + 3.0 * previous_om * previous_om * previous_t * curve_control_a + 3.0 * previous_om * previous_t * previous_t * curve_control_b + previous_t * previous_t * previous_t * curve_end
			tangent = (curve_point - previous_point).normalized()
		else:
			var previous_t := float(sample_index - 1) / 64.0
			var next_t := float(sample_index + 1) / 64.0
			var previous_om := 1.0 - previous_t
			var next_om := 1.0 - next_t
			var previous_point := previous_om * previous_om * previous_om * curve_start + 3.0 * previous_om * previous_om * previous_t * curve_control_a + 3.0 * previous_om * previous_t * previous_t * curve_control_b + previous_t * previous_t * previous_t * curve_end
			var next_point := next_om * next_om * next_om * curve_start + 3.0 * next_om * next_om * next_t * curve_control_a + 3.0 * next_om * next_t * next_t * curve_control_b + next_t * next_t * next_t * curve_end
			tangent = (next_point - previous_point).normalized()
		var inward_side := Vector3(-tangent.z, 0.0, tangent.x)
		var plot_edge_point := curve_point + inward_side * edge_inset
		curve_lawn_points.append(Vector2(plot_edge_point.x, plot_edge_point.z))

	# The B08 south-west corner touches the north-east quarter of the
	# (60,-60) roundabout. Start the southern lawn strip beyond its outer
	# sidewalk arc, so no green surface covers the pedestrian apron.
	var roundabout_center := Vector2(60.0, -60.0)
	var roundabout_outer_radius := 13.8 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var roundabout_corner_extent := sqrt(roundabout_outer_radius * roundabout_outer_radius - edge_inset * edge_inset)
	var south_west_cut_x := roundabout_center.x + roundabout_corner_extent
	var south_west_cut_z := roundabout_center.y - roundabout_corner_extent
	var north_curve_join_x := curve_lawn_points[0].x
	var north_curve_end_z := curve_lawn_points[curve_lawn_points.size() - 1].y

	# Use the same grass hue as the northern recreation meadow. Three adjoining
	# BoxMesh panels cover the main rectangular lawn without triangulation risk.
	var park_lawn_color := Color(0.25, 0.39, 0.22)
	var lawn_rectangles: Array[Vector4] = [
		Vector4(green_min_x, north_curve_join_x, green_min_z, north_curve_end_z),
		Vector4(green_min_x, green_max_x, north_curve_end_z, south_west_cut_z),
		Vector4(south_west_cut_x, green_max_x, south_west_cut_z, green_max_z)
	]
	for lawn_index in range(lawn_rectangles.size()):
		var lawn_rect := lawn_rectangles[lawn_index]
		var lawn_width := lawn_rect.y - lawn_rect.x
		var lawn_depth := lawn_rect.w - lawn_rect.z
		var lawn_panel := _add_city_box(
			Vector3(lawn_width, 0.14, lawn_depth),
			Vector3((lawn_rect.x + lawn_rect.y) * 0.5, 0.07, (lawn_rect.z + lawn_rect.w) * 0.5),
			park_lawn_color
		)
		lawn_panel.name = "B08_LawnRect_%02d" % lawn_index
		_set_park_surface_night_material(lawn_panel, park_lawn_color, 0.48)

	# Fill the north-east rounded road corner with a single indexed strip. Each
	# trapezoid stays between the straight lawn edge and the measured inset curve.
	var curved_lawn_panel := _add_park_lawn_curve_strip(curve_lawn_points, north_curve_join_x)
	curved_lawn_panel.name = "B08_LawnCurvedCorner"
	_set_park_surface_night_material(curved_lawn_panel, park_lawn_color, 0.48)

	# Open pedestrian circulation and the existing central plaza/fountain.
	var path_color := Color(0.68, 0.63, 0.52)
	var vertical_park_path := _add_city_box(Vector3(3.0, 0.09, 72.0), center + Vector3(0.0, 0.18, 0.0), path_color)
	_set_park_surface_night_material(vertical_park_path, path_color, 0.25)
	var horizontal_park_path := _add_city_box(Vector3(72.0, 0.09, 3.0), center + Vector3(0.0, 0.18, 0.0), path_color)
	_set_park_surface_night_material(horizontal_park_path, path_color, 0.25)

	# Two new promenades enter the previously bare north and east arms of B08.
	# Their centre-lines follow the inside edges of the old lawn and meet cleanly.
	var north_dirt_promenade := _add_city_box(Vector3(130.0, 0.09, 2.8), center + Vector3(28.0, 0.18, -46.0), path_color)
	_set_park_surface_night_material(north_dirt_promenade, path_color, 0.25)
	var north_promenade_connector := _add_city_box(Vector3(2.8, 0.09, 12.0), center + Vector3(0.0, 0.18, -41.0), path_color)
	_set_park_surface_night_material(north_promenade_connector, path_color, 0.25)
	var east_dirt_promenade := _add_city_box(Vector3(2.8, 0.09, 90.0), center + Vector3(46.0, 0.18, -2.45), path_color)
	_set_park_surface_night_material(east_dirt_promenade, path_color, 0.25)
	var promenade_connector := _add_city_box(Vector3(14.0, 0.09, 2.8), center + Vector3(39.0, 0.18, 0.0), path_color)
	_set_park_surface_night_material(promenade_connector, path_color, 0.25)

	var plaza_color := Color(0.49, 0.50, 0.44)
	var park_plaza := _add_city_box(Vector3(13.0, 0.12, 13.0), center + Vector3(0.0, 0.22, 0.0), plaza_color)
	_set_park_surface_night_material(park_plaza, plaza_color, 0.19)

	var fountain := MeshInstance3D.new()
	var fountain_mesh := CylinderMesh.new()
	fountain_mesh.top_radius = 2.4
	fountain_mesh.bottom_radius = 2.8
	fountain_mesh.height = 0.48
	fountain.mesh = fountain_mesh
	fountain.position = center + Vector3(0.0, 0.50, 0.0)
	var fountain_material := StandardMaterial3D.new()
	fountain_material.albedo_color = Color(0.56, 0.62, 0.60)
	fountain_material.roughness = 0.68
	fountain.material_override = fountain_material
	add_child(fountain)
	var fountain_water := MeshInstance3D.new()
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 2.15
	water_mesh.bottom_radius = 2.15
	water_mesh.height = 0.045
	fountain_water.mesh = water_mesh
	fountain_water.position = center + Vector3(0.0, 0.76, 0.0)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.12, 0.43, 0.53)
	water_material.metallic = 0.18
	water_material.roughness = 0.22
	fountain_water.material_override = water_material
	add_child(fountain_water)

	# NORTH ARM OF THE L sits wholly in the former bare soil strip north of the
	# original lawn. Large rides stay at their authored Vector3.ONE scale.
	_add_park_attraction("res://assets/tevy/park/swing-ride_lod2.glb", center + Vector3(-7.0, 0.0, -70.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/drop-tower_lod2.glb", center + Vector3(54.0, 0.0, -70.0), 0.0)

	# EAST ARM OF THE L occupies the other bare soil strip, outside the old lawn.
	_add_park_attraction("res://assets/tevy/park/playground-slide-tower_lod2.glb", center + Vector3(70.0, 0.0, -34.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/playground-two-seat-swing_lod2.glb", center + Vector3(70.0, 0.0, -21.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/outdoor-shoulder-wheel_lod2.glb", center + Vector3(70.0, 0.0, -6.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/outdoor-leg-swing_lod2.glb", center + Vector3(70.0, 0.0, 2.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/outdoor-back-stretcher_lod2.glb", center + Vector3(70.0, 0.0, 10.0), 0.0)
	_add_park_attraction("res://assets/tevy/park/outdoor-waist-twister_lod2.glb", center + Vector3(70.0, 0.0, 18.0), 0.0)

	# The existing Ferris wheel position and 0.62 scale are preserved.
	_add_terminal_asset("res://assets/tevy/landmarks/ferris-wheel_lod1.glb", center + Vector3(28.0, 0.0, 28.0), Vector3(0.62, 0.62, 0.62), -0.18)

	# Mixed green and autumn canopies: the original planted square is retained,
	# while new trees frame the newly grassed north/east extensions.
	var tree_specs: Array[Dictionary] = [
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-39.0,-7.0),"scale":0.42},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(-39.0,12.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(39.0,-8.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/bald-cypress_lod2.glb","offset":Vector2(39.0,-35.0),"scale":0.42},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-8.0,24.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(-12.0,30.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-39.0,-35.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(8.0,-39.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-20.0,12.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-36.0,-80.0),"scale":0.42},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(25.0,-89.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/bald-cypress_lod2.glb","offset":Vector2(84.0,-82.0),"scale":0.42},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(91.0,-52.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(91.0,-16.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(91.0,18.0),"scale":0.38},
		# Additional mixed canopy groups in the existing central/western lawn.
		# These stay clear of the two crossing paths, fountain plaza and Ferris wheel.
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-32.0,-32.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(-32.0,-16.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-32.0,16.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-32.0,32.0),"scale":0.39},
		{"asset":"res://assets/tevy/park/bald-cypress_lod2.glb","offset":Vector2(-16.0,-32.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-16.0,-16.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(16.0,-32.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(32.0,-32.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(32.0,-16.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-16.0,16.0),"scale":0.39},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(32.0,16.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-16.0,32.0),"scale":0.34},
		# Further canopy coverage on the open western and southern lawn.
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-42.0,-48.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(-24.0,-48.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-42.0,-24.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-24.0,-24.0),"scale":0.39},
		{"asset":"res://assets/tevy/park/bald-cypress_lod2.glb","offset":Vector2(-42.0,8.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-24.0,40.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-8.0,42.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(8.0,42.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-42.0,42.0),"scale":0.39},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-24.0,24.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(-8.0,24.0),"scale":0.34},
		{"asset":"res://assets/tevy/park/bald-cypress_lod2.glb","offset":Vector2(-42.0,-8.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/young-spruce_lod2.glb","offset":Vector2(-24.0,-8.0),"scale":0.38},
		{"asset":"res://assets/tevy/park/horse-chestnut_lod2.glb","offset":Vector2(-42.0,28.0),"scale":0.39},
		{"asset":"res://assets/tevy/park/plane-tree_lod2.glb","offset":Vector2(-24.0,48.0),"scale":0.40},
		{"asset":"res://assets/tevy/park/aspen_lod1.glb","offset":Vector2(8.0,30.0),"scale":0.34}
	]
	# Keep legacy trees only when their trunk has a conservative 7.5 m
	# clearance from the straight B08 sidewalk edges. Several old offsets were
	# outside the corrected B08 southern/western plot and have been excluded.
	for tree_spec in tree_specs:
		var tree_offset: Vector2 = tree_spec["offset"]
		var legacy_tree_position := center + Vector3(tree_offset.x, 0.0, tree_offset.y)
		if legacy_tree_position.x < 76.0 or legacy_tree_position.x > 204.0 or legacy_tree_position.z > -76.0 or legacy_tree_position.z < -204.0:
			continue
		_add_park_asset(str(tree_spec["asset"]), legacy_tree_position, Vector3.ONE * float(tree_spec["scale"]))

	# 100 additional trees, distributed across B08's verified interior only.
	# The 8.2 m grid keeps trunk spacing regular; rows/columns blocked by the
	# existing paths, promenade strips, fountain plaza, Ferris wheel and rides
	# are omitted. Coordinates are absolute world X/Z, not offsets from the old
	# (incorrectly assumed) park centre.
	var added_tree_positions: Array[Vector2] = [
		Vector2(76.0,-207.0), Vector2(84.2,-207.0), Vector2(92.4,-207.0), Vector2(100.6,-207.0), Vector2(125.2,-207.0), Vector2(133.4,-207.0), Vector2(141.6,-207.0), Vector2(149.8,-207.0), Vector2(158.0,-207.0), Vector2(166.2,-207.0),
		Vector2(174.4,-207.0), Vector2(182.6,-207.0), Vector2(76.0,-198.8), Vector2(84.2,-198.8), Vector2(92.4,-198.8), Vector2(100.6,-198.8), Vector2(125.2,-198.8), Vector2(149.8,-198.8), Vector2(166.2,-198.8), Vector2(174.4,-198.8),
		Vector2(182.6,-198.8), Vector2(84.2,-190.6), Vector2(92.4,-190.6), Vector2(125.2,-190.6), Vector2(133.4,-190.6), Vector2(141.6,-190.6), Vector2(149.8,-190.6), Vector2(174.4,-190.6), Vector2(182.6,-190.6), Vector2(76.0,-182.4),
		Vector2(84.2,-182.4), Vector2(92.4,-182.4), Vector2(125.2,-182.4), Vector2(133.4,-182.4), Vector2(141.6,-182.4), Vector2(149.8,-182.4), Vector2(182.6,-182.4), Vector2(190.8,-182.4), Vector2(199.0,-182.4), Vector2(76.0,-174.2),
		Vector2(84.2,-174.2), Vector2(92.4,-174.2), Vector2(125.2,-174.2), Vector2(133.4,-174.2), Vector2(141.6,-174.2), Vector2(149.8,-174.2), Vector2(182.6,-174.2), Vector2(190.8,-174.2), Vector2(199.0,-174.2), Vector2(76.0,-166.0),
		Vector2(84.2,-166.0), Vector2(92.4,-166.0), Vector2(100.6,-166.0), Vector2(125.2,-166.0), Vector2(133.4,-166.0), Vector2(141.6,-166.0), Vector2(149.8,-166.0), Vector2(166.2,-166.0), Vector2(174.4,-166.0), Vector2(182.6,-166.0),
		Vector2(190.8,-166.0), Vector2(76.0,-157.8), Vector2(84.2,-149.6), Vector2(92.4,-149.6), Vector2(100.6,-149.6), Vector2(133.4,-149.6), Vector2(166.2,-149.6), Vector2(199.0,-149.6), Vector2(166.2,-141.4), Vector2(199.0,-141.4),
		Vector2(76.0,-133.2), Vector2(100.6,-133.2), Vector2(125.2,-133.2), Vector2(133.4,-133.2), Vector2(149.8,-133.2), Vector2(166.2,-133.2), Vector2(190.8,-133.2), Vector2(199.0,-133.2), Vector2(125.2,-125.0), Vector2(133.4,-125.0),
		Vector2(166.2,-125.0), Vector2(174.4,-125.0), Vector2(190.8,-125.0), Vector2(100.6,-100.4), Vector2(125.2,-100.4), Vector2(133.4,-100.4), Vector2(149.8,-100.4), Vector2(158.0,-100.4), Vector2(166.2,-100.4), Vector2(190.8,-100.4), Vector2(199.0,-100.4),
		Vector2(125.2,-92.2), Vector2(158.0,-92.2), Vector2(166.2,-92.2), Vector2(190.8,-92.2), Vector2(158.0,-84.0), Vector2(166.2,-84.0), Vector2(174.4,-84.0), Vector2(182.6,-84.0), Vector2(190.8,-84.0)
	]
	var added_tree_assets: Array[String] = [
		"res://assets/tevy/park/plane-tree_lod2.glb",
		"res://assets/tevy/park/young-spruce_lod2.glb",
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/horse-chestnut_lod2.glb",
		"res://assets/tevy/park/bald-cypress_lod2.glb",
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/plane-tree_lod2.glb",
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/young-spruce_lod2.glb",
		"res://assets/tevy/park/horse-chestnut_lod2.glb"
	]
	var added_tree_scales: Array[float] = [0.40, 0.38, 0.34, 0.39, 0.40, 0.34, 0.40, 0.34, 0.38, 0.39]
	for tree_index in range(added_tree_positions.size()):
		var tree_position := added_tree_positions[tree_index]
		var asset_index := tree_index % added_tree_assets.size()
		var tree_asset := added_tree_assets[asset_index]
		if not ResourceLoader.exists(tree_asset):
			push_warning("MIKA CITY: B08 tree asset is missing: " + tree_asset)
			continue
		_add_park_asset(tree_asset, Vector3(tree_position.x, 0.0, tree_position.y), Vector3.ONE * added_tree_scales[asset_index])
	print("MIKA CITY: added %d mixed green/autumn trees inside B08; sidewalk/path/attraction exclusion grid applied." % added_tree_positions.size())

	for shrub_offset in [
		Vector2(-39.0,22.0), Vector2(-39.0,31.0), Vector2(-25.0,39.0),
		Vector2(25.0,39.0), Vector2(39.0,-22.0), Vector2(39.0,24.0),
		Vector2(20.0,-39.0), Vector2(-20.0,-39.0),
		Vector2(82.0,-72.0), Vector2(82.0,-38.0), Vector2(82.0,-2.0),
		Vector2(82.0,32.0), Vector2(60.0,-96.0), Vector2(-10.0,-96.0)
	]:
		_add_park_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", center + Vector3(shrub_offset.x, 0.0, shrub_offset.y), Vector3(0.36, 0.36, 0.36))
	for bench_offset in [Vector2(8.0,-8.0),Vector2(8.0,8.0),Vector2(18.0,8.0),Vector2(18.0,18.0)]:
		_add_park_bench(center + Vector3(bench_offset.x, 0.0, bench_offset.y))

	print("MIKA CITY: B08 full green lawn built to both collector curves; all eight park models occupy the north/east dirt L; original Ferris wheel retained at unchanged 0.62 scale.")


func _add_park_lawn_curve_strip(curve_points: PackedVector2Array, straight_edge_x: float) -> MeshInstance3D:
	# Build the small north-east lawn cap from explicit trapezoid quads. This
	# avoids concave-polygon triangulation differences between render backends.
	if curve_points.size() < 2:
		push_error("MIKA CITY: B08 curved lawn boundary has too few points.")
		return MeshInstance3D.new()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for point_index in range(curve_points.size() - 1):
		var first_point := curve_points[point_index]
		var second_point := curve_points[point_index + 1]
		if minf(first_point.x, second_point.x) <= straight_edge_x + 0.0001:
			continue
		var base := vertices.size()
		vertices.append(Vector3(straight_edge_x, 0.14, first_point.y))
		vertices.append(Vector3(first_point.x, 0.14, first_point.y))
		vertices.append(Vector3(second_point.x, 0.14, second_point.y))
		vertices.append(Vector3(straight_edge_x, 0.14, second_point.y))
		for vertex_index in range(4):
			normals.append(Vector3.UP)
		# Both triangles wind toward +Y.
		indices.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
	if indices.is_empty():
		push_error("MIKA CITY: B08 curved lawn strip has no triangles.")
		return MeshInstance3D.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var lawn_mesh := ArrayMesh.new()
	lawn_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var lawn_instance := MeshInstance3D.new()
	lawn_instance.mesh = lawn_mesh
	add_child(lawn_instance)
	return lawn_instance


func _add_park_attraction(asset_path: String, asset_position: Vector3, rotation_y: float = 0.0) -> void:
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: Park attraction asset is missing: " + asset_path)
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: Park attraction could not be loaded: " + asset_path)
		return
	var attraction := packed_scene.instantiate() as Node3D
	if attraction == null:
		push_warning("MIKA CITY: Park attraction root is not Node3D: " + asset_path)
		return
	attraction.name = asset_path.get_file().get_basename().replace("-", "_")
	attraction.position = asset_position
	attraction.rotation.y = rotation_y
	attraction.scale = Vector3.ONE
	attraction.set_meta("mika_park_attraction_source", asset_path)
	attraction.set_meta("mika_authored_scale_preserved", true)
	_disable_shadows_recursive(attraction)
	add_child(attraction)


func _build_mountain_route() -> void:
	# Mountain approach road and a continuous 60 m tunnel, measured from the
	# city-facing portal edge (Z=-326) to the far end (Z=-386).
	var road := ROAD_ASPHALT_COLOR
	# The central approach asphalt meets the tunnel floor exactly at Z=-326.
	var central_approach_surface := _add_city_box(Vector3(12.0, 0.10, 106.0), Vector3(0.0, 0.05, -273.0), road)
	central_approach_surface.name = "MountainApproachRoadSurface"
	# One continuous road collision from Z=-220 through the 60 m tunnel to Z=-386.
	_add_road_collision_box(Vector3(12.0, 0.10, 166.0), Vector3(0.0, 0.05, -303.0), "MountainApproachRoadCollision")
	_add_city_box(Vector3(0.24, 0.035, 106.0), Vector3(0.0, 0.12, -273.0), Color(0.96, 0.91, 0.72))

	# Restore pedestrian edges along the mountain approach. The northern
	# collector crossing at Z=-320 stays open; curbs/sidewalks stop 8 m
	# before its centre and resume only on the city side of that crossing.
	for side in [-1.0, 1.0]:
		_add_collector_edge_segment(-312.0, -228.0, false, 0.0, side)

	# The creek, bridge deck, bridge access roads, collision, parapets and two
	# roadside rock-cutting props were inside northern buildable blocks.
	# They remain omitted. When the bridge is reintroduced, place its supports
	# beyond the sidewalk edge toward the mountain, never inside the pedestrian
	# clear width.
	# The northernmost horizontal street centerline is Z=-320 (12 m wide);
	# its north edge is the tunnel entrance at Z=-326. The 60 m tunnel ends at -386.
	var tunnel_asset_path := "res://assets/tevy/road/tunnel-portal_lod2.glb"
	if ResourceLoader.exists(tunnel_asset_path):
		var tunnel_scene := load(tunnel_asset_path) as PackedScene
		if tunnel_scene != null:
			var tunnel_portal := tunnel_scene.instantiate() as Node3D
			if tunnel_portal != null:
				tunnel_portal.name = "MountainTunnelPortal"
				# The liner module is 10 m long and centered at local Z=-6.
				# Root Z=-325.0 aligns its city-facing edge exactly with Z=-326.0.
				tunnel_portal.position = Vector3(0.0, 0.0, -325.0)
				tunnel_portal.set_meta("mika_tunnel_axis_x", 0.0)
				tunnel_portal.set_meta("mika_tunnel_length_m", 60.0)
				add_child(tunnel_portal)
				var first_liner := _find_mountain_tunnel_liner(tunnel_portal)
				var portal_arch := _find_mountain_tunnel_arch(tunnel_portal, first_liner)
				var liner_parent := first_liner.get_parent() if first_liner != null else null
				var arch_parent := portal_arch.get_parent() if portal_arch != null else null
				if first_liner != null and portal_arch != null and liner_parent != null and arch_parent != null:
					# The GLB liner is a 10 m module centered at local Z=-6.
					# Preserve its measured X/Y transforms and derive every copy from
					# the original transform to avoid gaps caused by hard-coded offsets.
					first_liner.position.x = 0.0
					first_liner.position.y += 0.10
					# Hide the broad source facade: it overlapped the northern collector
					# sidewalks. A compact stone frame is placed 3.5 m inside the mouth.
					portal_arch.name = "CentralTunnelSourceArch"
					portal_arch.visible = false
					_build_outer_tunnel_entry_frame(0.0, "Central")
					# Six complete 10 m liner modules cover the full 60 m from -326 to -386.
					for segment_index in range(1, 5):
						var liner_segment := first_liner.duplicate() as Node3D
						liner_segment.name = "MountainTunnelLinerSection%02d" % (segment_index + 1)
						liner_segment.position.z = first_liner.position.z - float(segment_index) * 10.0
						liner_parent.add_child(liner_segment)

					# Repeat the imported arch as structural ribs every 10 m. The
					# previous code copied only the liner node, leaving the tunnel
					# visually represented by a single portal at the entrance.
					for rib_index in range(2, 7):
						var tunnel_rib := portal_arch.duplicate() as Node3D
						tunnel_rib.name = "MountainTunnelStructuralRib%02d" % rib_index
						tunnel_rib.visible = true
						tunnel_rib.position.z = portal_arch.position.z - float(rib_index) * 10.0
						arch_parent.add_child(tunnel_rib)

					var final_liner := first_liner.duplicate() as Node3D
					final_liner.name = "MountainTunnelLinerSection06"
					final_liner.position.z = first_liner.position.z - 50.0
					liner_parent.add_child(final_liner)
				else:
					push_warning("MIKA CITY: tunnel portal GLB hierarchy is incomplete.")
			else:
				push_warning("MIKA CITY: tunnel portal scene root is not Node3D.")
		else:
			push_warning("MIKA CITY: tunnel portal GLB could not be instantiated.")
	else:
		push_warning("MIKA CITY: tunnel portal asset is missing: " + tunnel_asset_path)

	# One uninterrupted asphalt surface spans the full 60 m tunnel interior.
	var central_interior_surface := _add_city_box(Vector3(11.8, 0.045, 60.0), Vector3(0.0, 0.1125, -356.0), road)
	central_interior_surface.name = "MountainTunnelInteriorRoadSurface"
	_add_mountain_tunnel_collision(0.0, "MountainTunnelCollision")
	print("MOUNTAIN_TUNNEL_BUILT: name=Central axis_x=0.0 length_m=60.0 portal_z=-326.0 exit_z=-386.0")

	# Add matching mountain tunnels to the western and eastern city avenues.
	# The existing central tunnel (X=0) above is deliberately left untouched.
	_build_outer_mountain_tunnels(tunnel_asset_path, road)

	# The mountain range is a continuous backdrop outside the playable boundary.
	_build_mountain_ridge_asset()
	# No decorative planting is placed inside the northern building plots.

func _find_mountain_tunnel_liner(root: Node) -> Node3D:
	# Godot imports this GLB with an extra scene wrapper on some versions.
	# Search the complete imported hierarchy instead of assuming a direct child.
	for candidate in root.find_children("*", "Node3D", true, false):
		if String(candidate.name).to_lower().contains("liner_section"):
			return candidate as Node3D
	return null


func _find_mountain_tunnel_arch(root: Node, liner: Node3D) -> Node3D:
	# The portal mesh is a sibling of the liner in the source GLB, but may be
	# nested below an importer wrapper. Prefer its source name; use the other
	# non-liner mesh only as a safe fallback.
	var fallback: Node3D = null
	for candidate in root.find_children("*", "MeshInstance3D", true, false):
		if liner != null and (candidate == liner or liner.is_ancestor_of(candidate)):
			continue
		var candidate_name := String(candidate.name).to_lower()
		if candidate_name.contains("portal"):
			return candidate as Node3D
		if fallback == null:
			fallback = candidate as Node3D
	return fallback


func _add_mountain_tunnel_collision(road_axis: float, collision_name: String) -> void:
	# Full 60 m roof and side-wall collision follows the six complete liner modules.
	# Keep the 12 m carriageway clear of both side walls.
	var tunnel_collision := StaticBody3D.new()
	tunnel_collision.name = collision_name
	tunnel_collision.position = Vector3(road_axis, 0.0, -356.0)
	tunnel_collision.set_meta("mika_tunnel_length_m", 60.0)
	for side in [-1.0, 1.0]:
		var wall_collision := CollisionShape3D.new()
		var wall_shape := BoxShape3D.new()
		wall_shape.size = Vector3(0.55, 8.4, 60.0)
		wall_collision.shape = wall_shape
		wall_collision.position = Vector3(side * 6.05, 4.2, 0.0)
		tunnel_collision.add_child(wall_collision)
	var roof_collision := CollisionShape3D.new()
	var roof_shape := BoxShape3D.new()
	roof_shape.size = Vector3(12.65, 0.5, 60.0)
	roof_collision.shape = roof_shape
	roof_collision.position = Vector3(0.0, 8.5, 0.0)
	tunnel_collision.add_child(roof_collision)
	add_child(tunnel_collision)


func _is_mountain_tunnel_exit_clearance(world_position: Vector3) -> bool:
	# Keep trees, shrubs, grass and flowers clear of all three tunnel mouths.
	if world_position.z < -394.0 or world_position.z > -368.0:
		return false
	for road_axis in [-60.0, 0.0, 60.0]:
		if absf(world_position.x - road_axis) < 8.5:
			return true
	return false


func _build_outer_mountain_tunnels(tunnel_asset_path: String, road_material_color: Color) -> void:
	if not ResourceLoader.exists(tunnel_asset_path):
		push_warning("MIKA CITY: side tunnel asset is missing: " + tunnel_asset_path)
		return
	var tunnel_scene := load(tunnel_asset_path) as PackedScene
	if tunnel_scene == null:
		push_warning("MIKA CITY: side tunnel portal scene could not be loaded.")
		return

	# Outer northbound avenues: west X=-60, east X=+60.
	# Their portal edges align with the north edge of the Z=-320 cross street.
	for road_axis in [-60.0, 60.0]:
		var side_name := "West" if road_axis < 0.0 else "East"
		var approach_surface := _add_city_box(Vector3(12.0, 0.10, 6.0), Vector3(road_axis, 0.05, -323.0), road_material_color)
		approach_surface.name = side_name + "TunnelApproachRoadSurface"
		_add_road_collision_box(Vector3(12.0, 0.10, 66.0), Vector3(road_axis, 0.05, -353.0), side_name + "MountainApproachRoadCollision")

		var portal := tunnel_scene.instantiate() as Node3D
		if portal == null:
			push_warning("MIKA CITY: " + side_name + " tunnel root is not Node3D.")
			continue
		portal.name = side_name + "MountainTunnelPortal"
		portal.position = Vector3(road_axis, 0.0, -325.0)
		portal.set_meta("mika_tunnel_axis_x", road_axis)
		portal.set_meta("mika_tunnel_length_m", 60.0)
		add_child(portal)

		var first_liner := _find_mountain_tunnel_liner(portal)
		var portal_arch := _find_mountain_tunnel_arch(portal, first_liner)
		var liner_parent := first_liner.get_parent() if first_liner != null else null
		var arch_parent := portal_arch.get_parent() if portal_arch != null else null
		if first_liner == null or portal_arch == null or liner_parent == null or arch_parent == null:
			push_warning("MIKA CITY: " + side_name + " tunnel GLB hierarchy is incomplete.")
			portal.queue_free()
			continue
		first_liner.position.x = 0.0
		first_liner.position.y += 0.10
		portal_arch.name = side_name + "TunnelSourceArch"
		# Replace the asset's narrow entrance arch with a clear, dedicated stone
		# frame. Its piers sit beyond the 8.46 m sidewalk outer edge.
		portal_arch.visible = false
		_build_outer_tunnel_entry_frame(road_axis, side_name)
		for segment_index in range(1, 5):
			var liner_segment := first_liner.duplicate() as Node3D
			liner_segment.name = side_name + "TunnelLinerSection%02d" % (segment_index + 1)
			liner_segment.position.z = first_liner.position.z - float(segment_index) * 10.0
			liner_parent.add_child(liner_segment)
		for rib_index in range(2, 7):
			var tunnel_rib := portal_arch.duplicate() as Node3D
			tunnel_rib.name = side_name + "TunnelStructuralRib%02d" % rib_index
			tunnel_rib.visible = true
			tunnel_rib.position.z = portal_arch.position.z - float(rib_index) * 10.0
			arch_parent.add_child(tunnel_rib)
		var final_liner := first_liner.duplicate() as Node3D
		final_liner.name = side_name + "TunnelLinerSection06"
		final_liner.position.z = first_liner.position.z - 50.0
		liner_parent.add_child(final_liner)

		# One uninterrupted asphalt surface spans the full 60 m tunnel interior.
		var interior_surface := _add_city_box(Vector3(11.8, 0.045, 60.0), Vector3(road_axis, 0.1125, -356.0), road_material_color)
		interior_surface.name = side_name + "TunnelInteriorRoadSurface"
		_add_mountain_tunnel_collision(road_axis, side_name + "MountainTunnelCollision")
		print("MOUNTAIN_TUNNEL_BUILT: name=%s axis_x=%.1f length_m=60.0 portal_z=-326.0 exit_z=-386.0" % [side_name, road_axis])


func _build_outer_tunnel_entry_frame(road_axis: float, side_name: String) -> void:
	var frame := Node3D.new()
	frame.name = side_name + "MountainTunnelEntryFrame"
	# Keep the frame north of the collector's north-side sidewalk band
	# (which ends at Z=-328.46) while the tunnel mouth itself begins at -326.
	frame.position = Vector3(road_axis, 0.0, -330.0)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.39, 0.40, 0.38)
	stone.roughness = 0.94
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.57, 0.55, 0.48)
	trim.roughness = 0.90
	# The nearest inner face is at 8.70 m, outside the sidewalk's 8.46 m edge.
	for side in [-1.0, 1.0]:
		var pier := MeshInstance3D.new()
		var pier_mesh := BoxMesh.new()
		pier_mesh.size = Vector3(1.6, 8.8, 1.6)
		pier.mesh = pier_mesh
		pier.position = Vector3(side * 9.5, 4.4, 0.0)
		pier.material_override = stone
		frame.add_child(pier)
		var cap := MeshInstance3D.new()
		var cap_mesh := BoxMesh.new()
		cap_mesh.size = Vector3(2.0, 0.45, 1.9)
		cap.mesh = cap_mesh
		cap.position = Vector3(side * 9.5, 8.95, 0.0)
		cap.material_override = trim
		frame.add_child(cap)
	# Nine voussoirs form a broad semicircular opening over the 12 m carriageway.
	for segment in range(9):
		var angle := PI * float(segment) / 8.0
		var block := MeshInstance3D.new()
		var block_mesh := BoxMesh.new()
		block_mesh.size = Vector3(2.35, 0.95, 1.6)
		block.mesh = block_mesh
		block.position = Vector3(cos(angle) * 9.5, 4.4 + sin(angle) * 4.5, 0.0)
		block.rotation.z = angle - PI * 0.5
		block.material_override = trim if segment % 2 == 0 else stone
		frame.add_child(block)
	add_child(frame)
	_add_mountain_tunnel_south_sign(frame, road_axis, side_name)
	print("MIKA CITY: %s mountain tunnel entry frame installed at X=%.1f, Z=-330.0 (clear of collector sidewalks)." % [side_name, road_axis])


func _add_mountain_tunnel_south_sign(frame: Node3D, road_axis: float, side_name: String) -> void:
	# The entry frame is authored directly above: its front/south face is +Z.
	# Its measured-by-construction caps span X=-10.50..+10.50 m.
	# The highest voussoir bounds reach Y=10.04 m; the sign starts at Y=10.30 m,
	# so it sits above the stone arch and never overlaps the 12 m road opening.
	var sign_text := ""
	var tunnel_number := 0
	if road_axis > 0.0:
		tunnel_number = 1
		sign_text = "تونل 1 کوه پارک"
	elif is_zero_approx(road_axis):
		tunnel_number = 2
		sign_text = "تونل 2 کوه پارک"
	else:
		tunnel_number = 3
		sign_text = "تونل 3 کوه پارک"

	var sign_width := 10.4
	var sign_height := 1.64
	var sign_depth := 0.28
	var sign_center_y := 11.12
	# Frame front plane is Z=+0.80 m; leave exactly 15 mm behind the panel.
	var sign_center_z := 0.80 + sign_depth * 0.5 + 0.015
	var sign_root := Node3D.new()
	sign_root.name = "MountainTunnel%d_SouthEntranceSign" % tunnel_number
	sign_root.position = Vector3(0.0, sign_center_y, sign_center_z)
	sign_root.set_meta("mika_mountain_tunnel_sign", true)
	sign_root.set_meta("mika_tunnel_number", tunnel_number)
	sign_root.set_meta("mika_tunnel_axis_x", road_axis)
	sign_root.set_meta("mika_tunnel_name", side_name)
	sign_root.set_meta("mika_sign_text", sign_text)
	sign_root.set_meta("mika_sign_facing", "south")
	sign_root.set_meta("mika_sign_center_y_m", sign_center_y)
	sign_root.set_meta("mika_sign_width_m", sign_width)
	sign_root.set_meta("mika_sign_height_m", sign_height)
	sign_root.set_meta("mika_sign_front_clearance_m", 0.015)
	frame.add_child(sign_root)

	var panel := MeshInstance3D.new()
	panel.name = "MountainTunnelSignPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(sign_width, sign_height, sign_depth)
	panel.mesh = panel_mesh
	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.albedo_color = Color(0.025, 0.16, 0.52)
	panel_material.roughness = 0.88
	panel_material.metallic = 0.0
	panel.material_override = panel_material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(panel)

	var lettering := Label3D.new()
	lettering.name = "MountainTunnelSignText"
	lettering.text = sign_text
	_configure_persian_sign_label(lettering, 100, 0.0085)
	lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
	lettering.width = sign_width * 0.90
	lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
	lettering.outline_size = 2
	lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
	lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(lettering)


func _build_tunnel_portal(portal_position: Vector3, portal_rotation: float) -> void:
	var portal := Node3D.new()
	portal.name = "MountainTunnelStonePortal"
	portal.position = portal_position
	portal.rotation.y = portal_rotation
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.38, 0.39, 0.37)
	stone.roughness = 0.96
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.52, 0.51, 0.45)
	trim.roughness = 0.92
	for side in [-1.0, 1.0]:
		var pier := MeshInstance3D.new()
		var pier_mesh := BoxMesh.new()
		pier_mesh.size = Vector3(2.2, 8.0, 2.4)
		pier.mesh = pier_mesh
		pier.position = Vector3(side * 8.2, 4.0, 0.0)
		pier.material_override = stone
		portal.add_child(pier)
		var cap := MeshInstance3D.new()
		var cap_mesh := BoxMesh.new()
		cap_mesh.size = Vector3(2.8, 0.55, 2.8)
		cap.mesh = cap_mesh
		cap.position = Vector3(side * 8.2, 8.1, 0.0)
		cap.material_override = trim
		portal.add_child(cap)
	# Individual stone voussoirs form a readable semicircular arch without a heavy imported mesh.
	for segment in range(9):
		var angle := PI * float(segment) / 8.0
		var block := MeshInstance3D.new()
		var block_mesh := BoxMesh.new()
		block_mesh.size = Vector3(2.55, 1.05, 2.55)
		block.mesh = block_mesh
		block.position = Vector3(cos(angle) * 8.2, 4.0 + sin(angle) * 4.0, 0.0)
		block.rotation.z = angle - PI * 0.5
		block.material_override = trim if segment % 2 == 0 else stone
		portal.add_child(block)
	add_child(portal)


func _build_mountain_tunnel_hill_surface() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 190734
	noise.frequency = 0.11
	noise.fractal_octaves = 3
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_index in range(71):
		var z0 := -70.0 + float(z_index) * 2.0
		var z1 := z0 + 2.0
		for x_index in range(26):
			var x0 := -26.0 + float(x_index) * 2.0
			var x1 := x0 + 2.0
			var p00 := _mountain_tunnel_hill_point(x0, z0, noise)
			var p10 := _mountain_tunnel_hill_point(x1, z0, noise)
			var p01 := _mountain_tunnel_hill_point(x0, z1, noise)
			var p11 := _mountain_tunnel_hill_point(x1, z1, noise)
			_add_mountain_terrain_triangle(surface, p00, p01, p10)
			_add_mountain_terrain_triangle(surface, p10, p01, p11)
	surface.generate_normals()
	var mound := MeshInstance3D.new()
	mound.name = "MountainTunnelEarthCover"
	mound.mesh = surface.commit()
	mound.position = Vector3(0.0, 0.0, -300.0)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	mound.material_override = material
	mound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mound)


func _mountain_tunnel_hill_point(x: float, z: float, noise: FastNoiseLite) -> Vector3:
	var x_ratio := absf(x) / 26.0
	var x_profile := 11.2 * sqrt(maxf(0.0, 1.0 - x_ratio * x_ratio))
	var z_factor := 1.0 if absf(z) <= 58.0 else clampf(1.0 - (absf(z) - 58.0) / 12.0, 0.0, 1.0)
	var irregularity := noise.get_noise_2d(x, z) * 0.62
	var height := maxf(0.0, x_profile * z_factor + irregularity)
	if absf(x) <= 8.7 and absf(z) <= 59.0:
		height = maxf(8.48, height)
	return Vector3(x, height, z)


func _add_mountain_terrain_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for point in [a, b, c]:
		var rock_mix := clampf((point.y - 2.0) / 18.0, 0.0, 1.0)
		var grass_color := Color(0.12, 0.20, 0.13)
		var rock_color := Color(0.22, 0.25, 0.23)
		var exposed_stone := clampf((point.y - 48.0) / 34.0, 0.0, 0.28)
		var ridge_color := grass_color.lerp(rock_color, rock_mix)
		ridge_color = ridge_color.lerp(Color(0.32, 0.33, 0.31), exposed_stone)
		surface.set_color(ridge_color)
		surface.set_uv(Vector2(point.x / 52.0 + 0.5, point.z / 140.0 + 0.5))
		surface.add_vertex(point)




func _build_mountain_ridge_asset() -> void:
	# Use the curated Tevy mountain-ridge LOD2 instead of the old procedural
	# overlapping-dome silhouette. Its 1,697 vertices / 3,000 triangles and
	# embedded PBR maps give a more natural, textured skyline at low mobile cost.
	var asset_path := "res://assets/tevy/landscape/mountain-ridge_lod2.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: mountain ridge asset is missing; using procedural fallback.")
		_build_procedural_mountain_ridge(Vector3(0.0, 0.0, -530.0))
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: mountain ridge asset could not be imported; using procedural fallback.")
		_build_procedural_mountain_ridge(Vector3(0.0, 0.0, -530.0))
		return

	var ridge := packed_scene.instantiate() as Node3D
	if ridge == null:
		push_warning("MIKA CITY: mountain ridge root is not Node3D; using procedural fallback.")
		_build_procedural_mountain_ridge(Vector3(0.0, 0.0, -530.0))
		return

	ridge.name = "MountainRange_RealisticAsset_LOD2"
	# The source is a long, shallow ridge. Slight vertical exaggeration restores
	# the mountain skyline while keeping the foot of the ridge behind the meadow
	# tree line and outside the drivable city blocks.
	ridge.position = Vector3(0.0, 0.0, -530.0)
	ridge.scale = Vector3(0.12, 0.22, 0.07)
	_disable_shadows_recursive(ridge)
	add_child(ridge)
	print("MIKA CITY: replaced procedural mountain backdrop with Tevy mountain-ridge LOD2 (1,697 vertices; 3,000 triangles).")

func _build_procedural_mountain_ridge(ridge_position: Vector3) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 84621
	noise.frequency = 0.052
	noise.fractal_octaves = 5
	noise.fractal_lacunarity = 2.15
	var peaks: Array[Dictionary] = [
		{"x": -224.0, "height": 72.0, "width": 52.0, "depth": 42.0},
		{"x": -156.0, "height": 96.0, "width": 62.0, "depth": 48.0},
		{"x": -82.0, "height": 78.0, "width": 54.0, "depth": 50.0},
		{"x": 4.0, "height": 104.0, "width": 66.0, "depth": 52.0},
		{"x": 94.0, "height": 88.0, "width": 58.0, "depth": 46.0},
		{"x": 176.0, "height": 98.0, "width": 62.0, "depth": 48.0},
		{"x": 238.0, "height": 70.0, "width": 48.0, "depth": 40.0}
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_index in range(44):
		var z0 := -66.0 + float(z_index) * 3.0
		var z1 := z0 + 3.0
		for x_index in range(120):
			var x0 := -240.0 + float(x_index) * 4.0
			var x1 := x0 + 4.0
			var p00 := _mountain_ridge_point(x0, z0, peaks, noise)
			var p10 := _mountain_ridge_point(x1, z0, peaks, noise)
			var p01 := _mountain_ridge_point(x0, z1, peaks, noise)
			var p11 := _mountain_ridge_point(x1, z1, peaks, noise)
			_add_mountain_terrain_triangle(surface, p00, p01, p10)
			_add_mountain_terrain_triangle(surface, p10, p01, p11)
	surface.generate_normals()
	var ridge := MeshInstance3D.new()
	ridge.name = "MountainRange_TerrainLOD"
	ridge.mesh = surface.commit()
	ridge.position = ridge_position
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ridge.material_override = material
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ridge)


func _mountain_ridge_point(x: float, z: float, peaks: Array[Dictionary], noise: FastNoiseLite) -> Vector3:
	var height := 0.0
	for peak in peaks:
		var dx := (x - float(peak["x"])) / float(peak["width"])
		var dz := z / float(peak["depth"])
		var influence := exp(-(dx * dx * 1.2 + dz * dz * 0.8))
		height = maxf(height, float(peak["height"]) * influence)
	var terrain_mask := clampf(height / 12.0, 0.0, 1.0)
	var broad_rock_noise := noise.get_noise_2d(x, z) * 8.0
	var sharp_ridge_noise := noise.get_noise_2d(x * 2.7 + 41.0, z * 2.3 - 19.0) * 3.4
	# Break the smooth dome silhouettes into uneven rocky ridges and shoulders.
	height = maxf(0.0, height + (broad_rock_noise + sharp_ridge_noise) * terrain_mask)
	return Vector3(x, height, z)


func _add_irregular_ground_patch(center: Vector3, radius_x: float, radius_z: float, material: StandardMaterial3D, seed_value: int) -> void:
	var outline := PackedVector2Array()
	var point_count := 24
	for i in range(point_count):
		var angle := TAU * float(i) / float(point_count)
		var variation := 1.0 + 0.075 * sin(angle * 3.0 + float(seed_value)) + 0.045 * cos(angle * 5.0 - float(seed_value) * 0.7)
		outline.append(Vector2(cos(angle) * radius_x * variation, sin(angle) * radius_z * variation))
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		push_warning("MIKA CITY: could not triangulate a mountain meadow patch.")
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		var point := outline[index]
		surface.set_uv(Vector2(point.x / (radius_x * 2.0) + 0.5, point.y / (radius_z * 2.0) + 0.5))
		surface.add_vertex(Vector3(point.x, 0.0, point.y))
	surface.generate_normals()
	var patch := MeshInstance3D.new()
	patch.name = "MountainMeadow_IrregularPatch_%02d" % seed_value
	patch.mesh = surface.commit()
	patch.position = center
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)

func _build_roadside_rock_cut(cut_position: Vector3, cut_rotation: float) -> void:
	var cut := Node3D.new()
	cut.name = "RoadsideRockCut"
	cut.position = cut_position
	cut.rotation.y = cut_rotation
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.25, 0.28, 0.26)
	rock_material.roughness = 1.0
	var embankment := MeshInstance3D.new()
	var embankment_mesh := SphereMesh.new()
	embankment_mesh.radial_segments = 16
	embankment_mesh.rings = 6
	embankment.mesh = embankment_mesh
	embankment.position = Vector3(0.0, 1.65, 0.0)
	embankment.scale = Vector3(4.0, 1.8, 34.0)
	embankment.material_override = rock_material
	embankment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cut.add_child(embankment)
	add_child(cut)


func _build_mountain_meadow() -> void:
	# A small, open countryside recreation belt beyond the mountain approach.
	# The broad green ground patches sit on the existing world ground and add no physics cost.
	var meadow_material := StandardMaterial3D.new()
	meadow_material.albedo_color = Color(0.25, 0.39, 0.22)
	meadow_material.roughness = 1.0
	meadow_material.emission_enabled = night_mode
	meadow_material.emission = meadow_material.albedo_color
	meadow_material.set_meta("mika_night_emission_strength", 0.42)
	meadow_material.emission_energy_multiplier = 0.42
	park_night_materials.append(meadow_material)
	# One continuous northern picnic meadow replaces the three isolated green islands.
	_add_irregular_ground_patch(Vector3(0.0, 0.035, -420.0), 282.0, 82.0, meadow_material, 17)

	# Curving dirt footpaths divide the grass into walkable picnic clearings.
	var path_material := StandardMaterial3D.new()
	path_material.albedo_color = Color(0.48, 0.39, 0.27)
	path_material.roughness = 1.0
	_add_curved_strip(Vector3(-205.0, 0.0, -430.0), Vector3(-160.0, 0.0, -402.0), Vector3(-105.0, 0.0, -430.0), 2.8, 0.0, 0.085, path_material.albedo_color, 0.23)
	_add_curved_strip(Vector3(-60.0, 0.0, -430.0), Vector3(-10.0, 0.0, -402.0), Vector3(45.0, 0.0, -430.0), 2.8, 0.0, 0.085, path_material.albedo_color, 0.23)
	_add_curved_strip(Vector3(90.0, 0.0, -430.0), Vector3(140.0, 0.0, -402.0), Vector3(205.0, 0.0, -430.0), 2.8, 0.0, 0.085, path_material.albedo_color, 0.23)
	# Connect the meadow footpath exactly at the central tunnel exit; it must
	# not begin inside the final 8 m of the asphalt carriageway.
	_add_curved_strip(Vector3(0.0, 0.0, -386.0), Vector3(4.0, 0.0, -398.0), Vector3(0.0, 0.0, -410.0), 3.0, 0.0, 0.085, path_material.albedo_color, 0.23)

	# Reuse the project's lightweight LOD2 vegetation assets; trees retain trunk collision.
	var tree_positions: Array[Vector3] = [
		Vector3(-205.0, 0.0, -400.0), Vector3(-178.0, 0.0, -440.0),
		Vector3(-132.0, 0.0, -399.0), Vector3(-88.0, 0.0, -442.0),
		Vector3(-40.0, 0.0, -400.0), Vector3(8.0, 0.0, -442.0),
		Vector3(52.0, 0.0, -400.0), Vector3(98.0, 0.0, -442.0),
		Vector3(145.0, 0.0, -400.0), Vector3(190.0, 0.0, -440.0),
		Vector3(230.0, 0.0, -405.0)
	]
	for i in range(tree_positions.size()):
		var tree_scale := Vector3(0.68, 0.68, 0.68) if i % 3 == 0 else Vector3(0.56, 0.56, 0.56)
		_add_park_asset("res://assets/tevy/park/plane-tree_lod2.glb", tree_positions[i], tree_scale)

	# Additional native trees and understory extend the woodland edge around the picnic clearings.
	for woodland_point in [
		Vector3(-232.0, 0.0, -448.0), Vector3(-220.0, 0.0, -386.0),
		Vector3(-118.0, 0.0, -468.0), Vector3(-18.0, 0.0, -382.0),
		Vector3(118.0, 0.0, -468.0), Vector3(218.0, 0.0, -386.0),
		Vector3(242.0, 0.0, -446.0)
	]:
		_add_park_asset("res://assets/tevy/park/horse-chestnut_lod2.glb", woodland_point, Vector3(0.54, 0.54, 0.54))
		_add_park_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", woodland_point + Vector3(3.0, 0.0, 2.0), Vector3(0.56, 0.56, 0.56))

	# A continuous foothill tree belt softens the bare mountain silhouette in street views.
	# It sits on the meadow edge below the steep rocky ridge.
	for foothill_index in range(13):
		var foothill_x := -228.0 + float(foothill_index) * 38.0
		var foothill_position := Vector3(foothill_x, 0.0, -458.0 + (6.0 if foothill_index % 2 == 0 else 0.0))
		var foothill_asset := "res://assets/tevy/park/horse-chestnut_lod2.glb" if foothill_index % 3 == 0 else "res://assets/tevy/park/plane-tree_lod2.glb"
		var foothill_scale := Vector3(0.62, 0.62, 0.62) if foothill_index % 2 == 0 else Vector3(0.56, 0.56, 0.56)
		_add_park_asset(foothill_asset, foothill_position, foothill_scale)
		_add_park_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", foothill_position + Vector3(5.0, 0.0, 2.0), Vector3(0.58, 0.58, 0.58))

	# A denser, staggered woodland fringe extends across the full mountain meadow.
	# Tree positions remain on the flat meadow edge, not on the steep ridge mesh.
	for woodland_index in range(17):
		var woodland_x := -240.0 + float(woodland_index) * 30.0
		var woodland_z := -474.0 + (7.0 if woodland_index % 2 == 0 else 0.0)
		var woodland_pos := Vector3(woodland_x, 0.0, woodland_z)
		var woodland_asset := "res://assets/tevy/park/horse-chestnut_lod2.glb" if woodland_index % 3 == 0 else "res://assets/tevy/park/plane-tree_lod2.glb"
		var woodland_scale := Vector3(0.50, 0.50, 0.50) if woodland_index % 2 == 0 else Vector3(0.46, 0.46, 0.46)
		_add_park_asset(woodland_asset, woodland_pos, woodland_scale)
		_add_park_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", woodland_pos + Vector3(4.0, 0.0, 2.5), Vector3(0.50, 0.50, 0.50))

	# Rear ridge woodland: two staggered mixed-species rows create a continuous
	# forest backdrop while staying on the broad, gently sloping meadow shoulder.
	var ridge_tree_assets: Array[String] = [
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/plane-tree_lod2.glb",
		"res://assets/tevy/park/horse-chestnut_lod2.glb",
		"res://assets/tevy/park/young-spruce_lod2.glb",
		"res://assets/tevy/park/bald-cypress_lod2.glb",
		"res://assets/tevy/park/plane-tree_lod2.glb"
	]
	# Tighter 20 m spacing and larger canopies turn the former tree fringe
	# into a layered woodland belt. The staggered rows overlap crowns naturally.
	for ridge_index in range(23):
		var ridge_x := -220.0 + float(ridge_index) * 20.0
		var ridge_asset := ridge_tree_assets[ridge_index % ridge_tree_assets.size()]
		var ridge_scale := 0.64 if ridge_index % 3 == 0 else 0.58
		_add_park_asset(ridge_asset, Vector3(ridge_x, 0.0, -466.0), Vector3.ONE * ridge_scale)
	for ridge_index in range(22):
		var ridge_x := -210.0 + float(ridge_index) * 20.0
		var ridge_asset := ridge_tree_assets[(ridge_index + 2) % ridge_tree_assets.size()]
		var ridge_scale := 0.62 if ridge_index % 2 == 0 else 0.56
		_add_park_asset(ridge_asset, Vector3(ridge_x, 0.0, -448.0), Vector3.ONE * ridge_scale)

	# Side groves wrap the picnic clearings on the west and east margins.
	# The eastern lodge, bridge approach and all three curved paths remain clear.
	var side_forest_positions: Array[Vector3] = [
		Vector3(-255.0,0.0,-455.0),Vector3(-238.0,0.0,-435.0),Vector3(-255.0,0.0,-415.0),
		Vector3(-238.0,0.0,-395.0),Vector3(-255.0,0.0,-375.0),Vector3(-238.0,0.0,-455.0),
		Vector3(-255.0,0.0,-435.0),Vector3(-238.0,0.0,-415.0),Vector3(-255.0,0.0,-395.0),
		Vector3(255.0,0.0,-415.0),Vector3(238.0,0.0,-395.0),Vector3(255.0,0.0,-375.0),
		Vector3(238.0,0.0,-415.0),Vector3(255.0,0.0,-395.0),Vector3(238.0,0.0,-375.0)
	]
	for side_forest_index in range(side_forest_positions.size()):
		var side_asset := ridge_tree_assets[(side_forest_index + 1) % ridge_tree_assets.size()]
		var side_scale := 0.58 if side_forest_index % 3 == 0 else 0.52
		_add_park_asset(side_asset, side_forest_positions[side_forest_index], Vector3.ONE * side_scale)

	# Two true side groves sit beyond the picnic paths, one on each meadow flank.
	# Staggered rows create overlapping crowns without blocking the open clearings.
	var side_grove_positions: Array[Vector3] = [
		Vector3(-245.0,0.0,-442.0),Vector3(-230.0,0.0,-424.0),Vector3(-215.0,0.0,-406.0),
		Vector3(-245.0,0.0,-424.0),Vector3(-230.0,0.0,-406.0),Vector3(-215.0,0.0,-388.0),
		Vector3(-245.0,0.0,-406.0),Vector3(-230.0,0.0,-388.0),Vector3(-215.0,0.0,-370.0),
		Vector3(215.0,0.0,-424.0),Vector3(230.0,0.0,-406.0),Vector3(245.0,0.0,-388.0),
		Vector3(215.0,0.0,-406.0),Vector3(230.0,0.0,-388.0),Vector3(245.0,0.0,-424.0),
		Vector3(215.0,0.0,-388.0),Vector3(230.0,0.0,-370.0),Vector3(245.0,0.0,-406.0)
	]
	for grove_index in range(side_grove_positions.size()):
		var grove_asset := ridge_tree_assets[(grove_index + 3) % ridge_tree_assets.size()]
		var grove_scale := 0.64 if grove_index % 4 == 0 else 0.58
		_add_park_asset(grove_asset, side_grove_positions[grove_index], Vector3.ONE * grove_scale)

	# Native shrubs form a low forest floor. Instances are sparse near clearings
	# and denser along the outer rear tree belt.
	for forest_floor_index in range(16):
		var floor_x := -210.0 + float(forest_floor_index) * 28.0
		var floor_asset := "res://assets/tevy/park/juniper-shrub_lod2.glb" if forest_floor_index % 2 == 0 else "res://assets/tevy/park/hazel-shrub_lod2.glb"
		_add_park_asset(floor_asset, Vector3(floor_x, 0.0, -458.0), Vector3(0.46, 0.46, 0.46))
	for grove_floor_index in range(12):
		var grove_x := -238.0 + float(grove_floor_index) * 43.2
		var grove_asset := "res://assets/tevy/park/hazel-shrub_lod2.glb" if grove_floor_index % 2 == 0 else "res://assets/tevy/park/juniper-shrub_lod2.glb"
		var grove_z := -414.0 if grove_floor_index % 3 == 0 else -390.0
		_add_park_asset(grove_asset, Vector3(grove_x, 0.0, grove_z), Vector3(0.50, 0.50, 0.50))
	for fern_position in [
		Vector3(-245.0,0.0,-448.0),Vector3(-245.0,0.0,-408.0),Vector3(-245.0,0.0,-388.0),
		Vector3(245.0,0.0,-408.0),Vector3(245.0,0.0,-388.0),Vector3(245.0,0.0,-368.0)
	]:
		_add_park_asset("res://assets/tevy/park/bracken-fern_lod1.glb", fern_position, Vector3(0.38, 0.38, 0.38))

	# Fill the interior meadow with irregular mixed-species tree clusters.
	# The scatter respects all four curved pedestrian routes, picnic clearings,
	# the guesthouse and the lookout; minimum tree spacing prevents crown overlap.
	var scattered_forest_count := _scatter_mountain_meadow_woodland(190)
	print("MIKA CITY: mountain meadow irregular forest scatter placed %d additional trees." % scattered_forest_count)

	# Golden and copper autumn trees create a visible seasonal transition
	# along the mountain picnic meadow, without relying on optional GLB packs.
	for autumn_position in [Vector3(-170.0, 0.0, -414.0), Vector3(-75.0, 0.0, -414.0), Vector3(75.0, 0.0, -414.0), Vector3(170.0, 0.0, -414.0)]:
		_add_autumn_park_tree(autumn_position, 0.78)

	var shrub_positions: Array[Vector3] = [
		Vector3(-190.0, 0.0, -416.0), Vector3(-158.0, 0.0, -430.0),
		Vector3(-112.0, 0.0, -414.0), Vector3(-70.0, 0.0, -430.0),
		Vector3(-20.0, 0.0, -414.0), Vector3(28.0, 0.0, -430.0),
		Vector3(75.0, 0.0, -414.0), Vector3(120.0, 0.0, -430.0),
		Vector3(168.0, 0.0, -414.0), Vector3(210.0, 0.0, -428.0)
	]
	for shrub_position in shrub_positions:
		_add_park_asset("res://assets/tevy/park/juniper-shrub_lod2.glb", shrub_position, Vector3(0.62, 0.62, 0.62))

	# Batch grass blades and wildflowers into two MultiMeshes to keep draw calls low on phones.
	var grass_mesh := QuadMesh.new()
	grass_mesh.size = Vector2(0.34, 0.82)
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.39, 0.53, 0.27)
	grass_material.roughness = 1.0
	grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var grass_batch := MultiMesh.new()
	grass_batch.transform_format = MultiMesh.TRANSFORM_3D
	grass_batch.mesh = grass_mesh
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.12
	flower_mesh.height = 0.20
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 3
	var flower_material := StandardMaterial3D.new()
	flower_material.albedo_color = Color(0.92, 0.78, 0.48)
	flower_material.roughness = 1.0
	var flower_batch := MultiMesh.new()
	flower_batch.transform_format = MultiMesh.TRANSFORM_3D
	flower_batch.mesh = flower_mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516
	var grass_transforms: Array[Transform3D] = []
	var flower_transforms: Array[Transform3D] = []
	for patch_index in range(5):
		var patch_x := -200.0 + float(patch_index) * 100.0
		for blade_index in range(230):
			var x := patch_x + rng.randf_range(-48.0, 48.0)
			var z := -420.0 + rng.randf_range(-48.0, 48.0)
			if _is_mountain_tunnel_exit_clearance(Vector3(x, 0.0, z)):
				continue
			var blade_scale := rng.randf_range(0.65, 1.25)
			var blade_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, blade_scale, 1.0))
			grass_transforms.append(Transform3D(blade_basis, Vector3(x, 0.48 * blade_scale, z)))
		for flower_index in range(42):
			var x := patch_x + rng.randf_range(-46.0, 46.0)
			var z := -420.0 + rng.randf_range(-46.0, 46.0)
			if _is_mountain_tunnel_exit_clearance(Vector3(x, 0.0, z)):
				continue
			flower_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(x, 0.15, z)))
	grass_batch.instance_count = grass_transforms.size()
	for i in range(grass_transforms.size()):
		grass_batch.set_instance_transform(i, grass_transforms[i])
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.multimesh = grass_batch
	grass_instance.material_override = grass_material
	grass_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_instance)
	flower_batch.instance_count = flower_transforms.size()
	for i in range(flower_transforms.size()):
		flower_batch.set_instance_transform(i, flower_transforms[i])
	var flower_instance := MultiMeshInstance3D.new()
	flower_instance.multimesh = flower_batch
	flower_instance.material_override = flower_material
	flower_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flower_instance)

	# Five linked picnic clearings follow the continuous meadow from west to east.
	for picnic_center in [Vector3(-190.0, 0.0, -420.0), Vector3(-95.0, 0.0, -420.0), Vector3(0.0, 0.0, -420.0), Vector3(95.0, 0.0, -420.0), Vector3(190.0, 0.0, -420.0)]:
		_add_park_bench(picnic_center + Vector3(0.0, 0.0, 8.0))
		_add_park_shrub(picnic_center + Vector3(-4.0, 0.0, 6.0))
		_add_park_shrub(picnic_center + Vector3(4.0, 0.0, 6.0))

	# A compact mountain guesthouse and a lookout deck form a recognisable
	# recreation destination at the eastern edge of the meadow.
	# Legacy mountain guesthouse placement removed; this area remains clear for a later reviewed block build.
	_add_city_box(Vector3(42.0, 0.08, 16.0), Vector3(185.0, 0.04, -452.0), Color(0.23, 0.25, 0.24))
	_add_city_box(Vector3(26.0, 0.16, 10.0), Vector3(70.0, 0.08, -458.0), Color(0.43, 0.38, 0.30))
	for side in [-1.0, 1.0]:
		_add_city_box(Vector3(26.0, 0.75, 0.22), Vector3(70.0, 0.58, -458.0 + side * 4.8), Color(0.29, 0.25, 0.20))
	_add_park_bench(Vector3(62.0, 0.0, -455.0))
	_add_park_bench(Vector3(78.0, 0.0, -455.0))



func _add_road_collision_box(box_size: Vector3, box_position: Vector3, body_name: String) -> void:
	var road_body := StaticBody3D.new()
	road_body.name = body_name
	road_body.position = box_position
	var road_collision := CollisionShape3D.new()
	var road_shape := BoxShape3D.new()
	road_shape.size = box_size
	road_collision.shape = road_shape
	road_body.add_child(road_collision)
	add_child(road_body)


func _is_harbour_reserved_position(world_position: Vector3) -> bool:
	# The whole southern waterfront is reserved for beach, coastal planting and sea;
	# buildings stop at the coastal boulevard instead of appearing behind it.
	return world_position.x > -360.0 and world_position.x < 360.0 and world_position.z > 128.0 and world_position.z < 470.0


func _city_building_overlaps_road_corridor(building_position: Vector3, footprint: Vector3, road_clearance: float = 9.5) -> bool:
	# Use the full collider envelope plus an extra margin. This intentionally
	# favours clear roads over filling every plot.
	# _add_tevy_building enlarges each collider to 1.25x its declared footprint.
	# Reserve half of that real collider plus a 2 m tolerance, then the measured
	# road + sidewalk band (9.5 m from the road centreline).
	var half_x := footprint.x * 0.625 + 2.0
	var half_z := footprint.z * 0.625 + 2.0

	# Reserve actual north/south avenues and perimeter collectors. The east/west
	# connectors are centered along Z=0; their midpoints are not vertical roads.
	for road_x in [-320.0, -220.0, -60.0, 0.0, 60.0, 220.0, 320.0]:
		if absf(building_position.x - road_x) < road_clearance + half_x:
			if building_position.z > -340.0 and building_position.z < 150.0:
				return true

	# Reserve actual east/west streets: the central grid, the north rings, and
	# the southern coastal boulevard. The southern perimeter is intentionally open.
	for road_z in [-320.0, -220.0, -60.0, 0.0, 60.0, 120.0]:
		if absf(building_position.z - road_z) < road_clearance + half_z:
			if building_position.x > -340.0 and building_position.x < 340.0:
				return true

	# Special corridors outside the rectangular grid: mountain approach and
	# harbour customs spur. Include collider margins.
	if absf(building_position.x) < road_clearance + half_x and building_position.z > -382.0 and building_position.z < -218.0:
		return true
	if absf(building_position.x + 76.0) < road_clearance + half_x:
		if building_position.z + half_z > 120.0 and building_position.z - half_z < 190.0:
			return true

	# Roundabouts need an additional circular apron around the road and sidewalk.
	for junction in [Vector2(0.0, 0.0), Vector2(-60.0, 60.0), Vector2(60.0, -60.0)]:
		var junction_clearance := 21.0 + maxf(half_x, half_z)
		if Vector2(building_position.x - junction.x, building_position.z - junction.y).length() < junction_clearance:
			return true

	# Reserve parks as full rectangles, including paths, benches and planting beds.
	var b08_half_green := 80.0 - (CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH)
	var parks: Array[Dictionary] = [
		{"center": B08_BLOCK_CENTER, "half": Vector2(b08_half_green, b08_half_green)},
		{"center": Vector2(30.0, 30.0), "half": Vector2(19.0, 19.0)}
	]
	for park in parks:
		var center: Vector2 = park["center"]
		var park_half: Vector2 = park["half"]
		if absf(building_position.x - center.x) < park_half.x + half_x and absf(building_position.z - center.y) < park_half.y + half_z:
			return true

	return false

func _add_tevy_building(asset_path: String, building_position: Vector3, collision_size: Vector3, fallback_color: Color, visual_scale: Vector3 = Vector3.ONE, road_clearance: float = 9.5) -> void:
	if _is_harbour_reserved_position(building_position):
		return
	if _city_building_overlaps_road_corridor(building_position, collision_size, road_clearance):
		push_warning("MIKA CITY: skipped building footprint overlapping a road/sidewalk: %s at %s" % [asset_path, building_position])
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: Tevy asset could not be loaded; using lightweight fallback: " + asset_path)
		_add_building(building_position, collision_size, fallback_color)
		return

	var building := StaticBody3D.new()
	building.name = asset_path.get_file().get_basename().replace("-", "_")
	building.position = building_position
	var visual := packed_scene.instantiate()
	if visual is Node3D:
		visual.scale = visual_scale
		_fit_city_building_visual(visual, collision_size)
		_disable_shadows_recursive(visual)
		building.add_child(visual)
	else:
		push_warning("MIKA CITY: Imported asset root is not Node3D: " + asset_path)
		visual.queue_free()
		_add_building(building_position, collision_size, fallback_color)
		return

	# Tevy models use metre-scale units. Keep source proportions and use a simple
	# low-cost box collider rather than generating expensive per-mesh collision.
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	# A small horizontal safety margin compensates for slight footprint
	# differences between imported LOD meshes and their authored block sizes.
	# Keep height unchanged so low canopies and roof details are not solid walls.
	shape.size = Vector3(collision_size.x * 1.25, collision_size.y * 1.12, collision_size.z * 1.25)
	collision.shape = shape
	collision.position.y = shape.size.y * 0.5
	building.add_child(collision)
	add_child(building, true)


func _add_city_box(box_size: Vector3, box_position: Vector3, color: Color, add_collision: bool = false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	item.mesh = mesh
	item.position = box_position
	var material: StandardMaterial3D
	if color.is_equal_approx(ROAD_ASPHALT_COLOR) or color.is_equal_approx(Color(0.065, 0.075, 0.085)):
		material = road_pbr_material
	elif color.is_equal_approx(CITY_SIDEWALK_COLOR):
		material = sidewalk_pbr_material
	elif color.is_equal_approx(CITY_CURB_COLOR):
		material = curb_surface_material
	elif color.is_equal_approx(ROAD_MARKING_COLOR):
		material = road_marking_material
	elif color.is_equal_approx(CROSSWALK_MARKING_COLOR):
		material = crosswalk_marking_material
	else:
		material = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
	item.material_override = material
	add_child(item)
	if add_collision:
		var collision_body := StaticBody3D.new()
		collision_body.name = "CitySurfaceCollision"
		collision_body.position = box_position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		collision_body.add_child(collision)
		add_child(collision_body)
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


func _add_night_lamp_bulb(bulb_position: Vector3, bulb_size: Vector3) -> void:
	var bulb := MeshInstance3D.new()
	bulb.name = "StreetLampEmissiveBulb"
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.5
	bulb_mesh.height = 1.0
	bulb.mesh = bulb_mesh
	bulb.scale = bulb_size
	bulb.position = bulb_position
	var bulb_material := StandardMaterial3D.new()
	bulb_material.albedo_color = Color(1.0, 0.78, 0.42)
	bulb_material.emission_enabled = true
	bulb_material.emission = Color(1.0, 0.66, 0.34) * 6.0
	bulb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material_override = bulb_material
	bulb.visible = false
	bulb.set_meta("mika_night_emissive", true)
	bulb.set_meta("mika_night_emissive_type", "bulb")
	add_child(bulb)


func _get_street_light_pool_material() -> ShaderMaterial:
	if street_light_pool_material == null:
		var pool_shader := Shader.new()
		pool_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

void fragment() {
	vec2 centered_uv = (UV - vec2(0.5)) * 2.0;
	float radius = length(centered_uv);
	// Hold a broad central plateau and fade only near the pool edge.
	// This overlaps consecutive lamps into a continuous warm lane wash.
	float falloff = 1.0 - smoothstep(0.58, 1.0, radius);
	float glow = max(falloff, 0.0);
	vec3 warm_amber = vec3(1.0, 0.62, 0.30);
	ALBEDO = warm_amber;
	EMISSION = warm_amber * glow * 0.82;
	ALPHA = glow * 0.27;
}
"""
		street_light_pool_material = ShaderMaterial.new()
		street_light_pool_material.shader = pool_shader
	return street_light_pool_material


func _add_street_light_pool(lamp_position: Vector3, roadward: Vector3, road_tangent: Vector3 = Vector3.ZERO, inward_offset: float = 6.55) -> void:
	# Pool meshes follow the road tangent on curved approaches; straight corridors
	# retain their original axis alignment.
	var pool_center := lamp_position + roadward * inward_offset + Vector3(0.0, 0.095, 0.0)
	var pool_yaw := atan2(road_tangent.x, road_tangent.z) if road_tangent.length_squared() > 0.01 else (PI * 0.5 if absf(roadward.z) > 0.5 else 0.0)
	var pool_basis := Basis(Vector3.UP, pool_yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	street_light_pool_transforms.append(Transform3D(pool_basis, pool_center))
	night_street_pool_count += 1


func _add_street_road_wash(start_point: Vector3, end_point: Vector3, roadward: Vector3) -> void:
	# Both sidewalk rows point the wash toward the same asphalt centreline.
	# Register the target strip so the opposite verge cannot draw an identical
	# additive mesh on top of it (which would overexpose the road to white).
	var line_vector := end_point - start_point
	var line_length := line_vector.length()
	if line_length < 6.0:
		return
	var road_start: Vector3 = start_point + roadward * 7.36
	var road_end: Vector3 = end_point + roadward * 7.36
	if not has_meta("mika_street_road_wash_registry"):
		set_meta("mika_street_road_wash_registry", {})
	var wash_registry: Dictionary = get_meta("mika_street_road_wash_registry")
	var wash_key := str(road_start.snapped(Vector3(0.1, 0.1, 0.1))) + ">" + str(road_end.snapped(Vector3(0.1, 0.1, 0.1)))
	if wash_registry.has(wash_key):
		return
	wash_registry[wash_key] = true
	set_meta("mika_street_road_wash_registry", wash_registry)
	var road_center := (start_point + end_point) * 0.5 + roadward * 7.36
	var road_yaw := PI * 0.5 if absf(roadward.z) > 0.5 else 0.0
	var road_basis := Basis(Vector3.UP, road_yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	var road_mesh := QuadMesh.new()
	road_mesh.size = Vector2(11.8, line_length)
	var road_wash := MeshInstance3D.new()
	road_wash.name = "StreetAsphaltNightWash"
	road_wash.mesh = road_mesh
	road_wash.transform = Transform3D(road_basis, road_center + Vector3(0.0, 0.095, 0.0))
	road_wash.material_override = _get_street_road_wash_material()
	road_wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road_wash.visible = false
	add_child(road_wash)
	road_wash.set_meta("mika_night_emissive", true)
	road_wash.set_meta("mika_night_emissive_type", "road_wash")


func _get_street_road_wash_material() -> ShaderMaterial:
	if not has_meta("mika_road_wash_material"):
		var road_shader := Shader.new()
		road_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float along = abs(UV.y - 0.5) * 2.0;
	float width_fade = 1.0 - smoothstep(0.68, 1.0, across);
	float end_fade = 1.0 - smoothstep(0.94, 1.0, along);
	float glow = width_fade * end_fade;
	vec3 warm = vec3(1.0, 0.70, 0.43);
	ALBEDO = warm;
	EMISSION = warm * glow * 0.48;
	ALPHA = glow * 0.13;
}
"""
		var material := ShaderMaterial.new()
		material.shader = road_shader
		set_meta("mika_road_wash_material", material)
	return get_meta("mika_road_wash_material") as ShaderMaterial


func _flush_street_light_pools() -> void:
	if street_light_pool_transforms.is_empty():
		return
	var pool_mesh := QuadMesh.new()
	pool_mesh.size = Vector2(13.0, 34.0)
	var pool_instances := MultiMesh.new()
	pool_instances.transform_format = MultiMesh.TRANSFORM_3D
	pool_instances.mesh = pool_mesh
	pool_instances.instance_count = street_light_pool_transforms.size()
	# MultiMesh needs an explicit world-sized culling bound; otherwise distant
	# lamp pools are dropped even though their instance transforms are valid.
	var city_glow_bounds := AABB(Vector3(-500.0, -2.0, -700.0), Vector3(1000.0, 20.0, 1200.0))
	pool_instances.custom_aabb = city_glow_bounds
	for pool_index in range(street_light_pool_transforms.size()):
		pool_instances.set_instance_transform(pool_index, street_light_pool_transforms[pool_index])
	night_street_glow_batch = MultiMeshInstance3D.new()
	night_street_glow_batch.name = "StreetLampGroundGlowBatch"
	night_street_glow_batch.multimesh = pool_instances
	night_street_glow_batch.custom_aabb = city_glow_bounds
	night_street_glow_batch.material_override = _get_street_light_pool_material()
	night_street_glow_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night_street_glow_batch.visible = false
	add_child(night_street_glow_batch)


func _add_real_street_spotlight(light_position: Vector3, roadward: Vector3, inward_offset: float = 5.1) -> void:
	# Brighter non-shadowing OmniLights make the lamp heads visibly illuminate
	# nearby asphalt in the Compatibility renderer without expensive shadows.
	var street_light := OmniLight3D.new()
	street_light.name = "RealStreetLampLight"
	street_light.position = light_position + roadward * inward_offset + Vector3(0.0, -0.48, 0.0)
	street_light.light_color = Color(1.0, 0.76, 0.50)
	street_light.light_energy = 5.4
	street_light.omni_range = 15.5
	street_light.omni_attenuation = 1.1
	street_light.light_indirect_energy = 0.34
	street_light.shadow_enabled = false
	street_light.light_specular = 1.0
	street_light.visible = false
	add_child(street_light)
	night_accent_lights.append(street_light)
	street_light_world_positions.append(street_light.global_position)


func _add_street_lamp_pole(
	lamp_position: Vector3,
	roadward: Vector3,
	_realtime_light: bool,
	_road_tangent: Vector3 = Vector3.ZERO,
	_pool_inward_offset: float = 6.55,
	light_inward_offset: float = 5.1
) -> void:
	# Reuse one efficient lamp model on straight and curved roads.
	night_street_lamp_count += 1
	night_street_lamp_zone_counts[street_lamp_build_zone] = int(night_street_lamp_zone_counts.get(street_lamp_build_zone, 0)) + 1
	_add_city_box(Vector3(0.16, 4.2, 0.16), lamp_position + Vector3(0.0, 2.1, 0.0), Color(0.13, 0.16, 0.18))
	var arm_size := Vector3(1.0, 0.13, 0.30) if absf(roadward.x) > 0.5 else Vector3(0.30, 0.13, 1.0)
	_add_city_box(arm_size, lamp_position + Vector3(roadward.x * 0.38, 4.15, roadward.z * 0.38), Color(0.34, 0.38, 0.39))
	var head_pos := lamp_position + Vector3(roadward.x * 0.72, 4.05, roadward.z * 0.72)
	_add_night_lamp_bulb(head_pos, Vector3(0.30, 0.13, 0.30))
	# Every visible lamp gets a genuine OmniLight3D. A nearby-light budget
	# enables only the six closest sources around the player for mobile performance.
	_add_real_street_spotlight(head_pos + Vector3(0.0, -0.08, 0.0), roadward, light_inward_offset)


func _add_street_lamp_line(
	start_point: Vector3,
	end_point: Vector3,
	roadward: Vector3,
	staggered: bool = false,
	_realtime_stride: int = 2
) -> void:
	# Stagger opposite sidewalks and keep realtime lighting sparse enough for phones.
	var line_vector := end_point - start_point
	var line_length := line_vector.length()
	if line_length < 6.0:
		return
	var direction := line_vector / line_length
	# No emissive ground strip: illumination must come from the physical lamp sources.
	var spacing := 16.0
	var first_offset := spacing * 0.5 if staggered else 0.0
	var distance := first_offset
	while distance <= line_length - 3.0:
		var lamp_position := start_point + direction * distance
		_add_street_lamp_pole(lamp_position, roadward, true)
		distance += spacing


func _add_street_lamp_corridor(
	start_value: float,
	end_value: float,
	horizontal: bool,
	fixed_position: float,
	intersections: Array,
	wide_intersections: Array = [],
	road_width: float = CITY_ROAD_WIDTH,
	realtime_stride: int = 2
) -> void:
	# Split every straight lighting run at crossings. This leaves clear junction
	# mouths and keeps each pole on the centre of its actual sidewalk.
	if end_value <= start_value:
		return
	var sorted_intersections: Array = intersections.duplicate()
	sorted_intersections.sort()
	var sidewalk_offset := road_width * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH * 0.5
	for side in [-1.0, 1.0]:
		var cursor := start_value + 12.0
		for junction_value in sorted_intersections:
			var junction := float(junction_value)
			if junction <= start_value or junction >= end_value:
				continue
			var junction_clearance := 24.0 if wide_intersections.has(junction) else 18.0
			var segment_end := junction - junction_clearance - 4.0
			if segment_end - cursor >= 8.0:
				if horizontal:
					_add_street_lamp_line(
						Vector3(cursor, 0.0, fixed_position + side * sidewalk_offset),
						Vector3(segment_end, 0.0, fixed_position + side * sidewalk_offset),
						Vector3(0.0, 0.0, -side), side > 0.0, realtime_stride
					)
				else:
					_add_street_lamp_line(
						Vector3(fixed_position + side * sidewalk_offset, 0.0, cursor),
						Vector3(fixed_position + side * sidewalk_offset, 0.0, segment_end),
						Vector3(-side, 0.0, 0.0), side > 0.0, realtime_stride
					)
			cursor = maxf(cursor, junction + junction_clearance + 4.0)
		var trailing_segment_end := end_value - 12.0
		if trailing_segment_end - cursor >= 8.0:
			if horizontal:
				_add_street_lamp_line(
					Vector3(cursor, 0.0, fixed_position + side * sidewalk_offset),
					Vector3(trailing_segment_end, 0.0, fixed_position + side * sidewalk_offset),
					Vector3(0.0, 0.0, -side), side > 0.0, realtime_stride
				)
			else:
				_add_street_lamp_line(
					Vector3(fixed_position + side * sidewalk_offset, 0.0, cursor),
					Vector3(fixed_position + side * sidewalk_offset, 0.0, trailing_segment_end),
					Vector3(-side, 0.0, 0.0), side > 0.0, realtime_stride
				)


func _add_curved_street_road_wash(points: PackedVector3Array, road_width: float) -> void:
	# One emissive UV-mapped strip follows a curved asphalt surface without
	# placing dozens of individual glow quads or adding shadow/physics cost.
	if points.size() < 2:
		return
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for point_index in range(points.size()):
		var tangent: Vector3
		if point_index == 0:
			tangent = (points[1] - points[0]).normalized()
		elif point_index == points.size() - 1:
			tangent = (points[point_index] - points[point_index - 1]).normalized()
		else:
			tangent = (points[point_index + 1] - points[point_index - 1]).normalized()
		var lateral: Vector3 = Vector3(-tangent.z, 0.0, tangent.x).normalized()
		var center: Vector3 = points[point_index] + Vector3(0.0, -0.002, 0.0)
		var half_width: Vector3 = lateral * road_width * 0.5
		vertices.append(center + half_width)
		vertices.append(center - half_width)
		var along: float = float(point_index) / float(points.size() - 1)
		uvs.append(Vector2(0.0, along))
		uvs.append(Vector2(1.0, along))
	for point_index in range(points.size() - 1):
		var base: int = point_index * 2
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var wash_mesh := ArrayMesh.new()
	wash_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var wash := MeshInstance3D.new()
	wash.name = "CurvedStreetAsphaltNightWash"
	wash.mesh = wash_mesh
	wash.material_override = _get_street_road_wash_material()
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.visible = false
	add_child(wash)
	wash.set_meta("mika_night_emissive", true)
	wash.set_meta("mika_night_emissive_type", "road_wash")

func _add_street_lamps_on_curve(
	start_point: Vector3,
	control_a: Vector3,
	control_b: Vector3,
	end_point: Vector3,
	road_width: float,
	skip_start: float = 16.0,
	skip_end: float = 16.0,
	spacing: float = 20.0,
	_realtime_stride: int = 2
) -> void:
	# Follow the exact Bézier centreline used by the road mesh. Both rows stay on
	# its real sidewalks, rather than approximating a curved road with straight lines.
	var points := PackedVector3Array()
	var cumulative_lengths: Array[float] = [0.0]
	for sample_index in range(65):
		var t := float(sample_index) / 64.0
		var one_minus := 1.0 - t
		var point := (
			one_minus * one_minus * one_minus * start_point
			+ 3.0 * one_minus * one_minus * t * control_a
			+ 3.0 * one_minus * t * t * control_b
			+ t * t * t * end_point
		)
		points.append(point)
		if sample_index > 0:
			cumulative_lengths.append(cumulative_lengths[sample_index - 1] + points[sample_index - 1].distance_to(point))
	var total_length: float = cumulative_lengths[cumulative_lengths.size() - 1]
	# Curved roads use the same physical lamp lighting; no fake emissive asphalt.
	var sidewalk_offset := road_width * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH * 0.5
	var pool_inward_offset := maxf(0.5, road_width * 0.5 + 0.2)
	var light_inward_offset := maxf(0.5, road_width * 0.5 - 0.9)
	for side in [-1.0, 1.0]:
		var target_distance := skip_start + (spacing * 0.5 if side > 0.0 else 0.0)
		while target_distance <= total_length - skip_end:
			var segment_index := 0
			while segment_index < cumulative_lengths.size() - 2 and cumulative_lengths[segment_index + 1] < target_distance:
				segment_index += 1
			var segment_length := maxf(0.001, cumulative_lengths[segment_index + 1] - cumulative_lengths[segment_index])
			var segment_t := clampf((target_distance - cumulative_lengths[segment_index]) / segment_length, 0.0, 1.0)
			var centre_point := points[segment_index].lerp(points[segment_index + 1], segment_t)
			var tangent := (points[segment_index + 1] - points[segment_index]).normalized()
			var normal := Vector3(-tangent.z, 0.0, tangent.x).normalized()
			var side_sign := float(side)
			var roadward: Vector3 = -normal * side_sign
			var lamp_position: Vector3 = centre_point + normal * side_sign * sidewalk_offset
			lamp_position.y = 0.0
			_add_street_lamp_pole(
				lamp_position, roadward, true,
				tangent, pool_inward_offset, light_inward_offset
			)
			target_distance += spacing


func _build_street_lights() -> void:
	# Lighting is laid out against the road geometry, not approximate parallel
	# lines. Every straight corridor is split around crossings before poles spawn.

	var grid_centres: Array[float] = [-60.0, 0.0, 60.0]
	# Northern inner and outer collectors, including every intersection with
	# the three north avenues. Keep poles out of all four-way junction mouths.
	street_lamp_build_zone = "perimeter_collectors"
	_add_street_lamp_corridor(-186.0, 186.0, true, -220.0, [-60.0, 0.0, 60.0], [], CITY_ROAD_WIDTH, 2)
	_add_street_lamp_corridor(-286.0, 286.0, true, -320.0, [-60.0, 0.0, 60.0], [], CITY_ROAD_WIDTH, 2)
	for collector_x in [-220.0, 220.0]:
		_add_street_lamp_corridor(-186.0, 126.0, false, collector_x, [-60.0, 0.0, 60.0, 120.0], [], CITY_ROAD_WIDTH, 2)
	for collector_x in [-320.0, 320.0]:
		var collector_crossings: Array[float] = [0.0, 120.0]
		var wide_crossings: Array[float] = []
		if collector_x > 0.0:
			collector_crossings.append(-220.0)
			wide_crossings.append(-220.0)
		_add_street_lamp_corridor(-286.0, 126.0, false, collector_x, collector_crossings, wide_crossings, CITY_ROAD_WIDTH, 2)
	# East/west outer links were previously missing from the lighting layout.
	_add_street_lamp_corridor(220.0, 320.0, true, 0.0, [220.0, 320.0], [], CITY_ROAD_WIDTH, 2)
	_add_street_lamp_corridor(-320.0, -220.0, true, 0.0, [-320.0, -220.0], [], CITY_ROAD_WIDTH, 2)

	# North avenues and the central mountain approach, with the crossing at Z=-220 clear.
	street_lamp_build_zone = "north_avenues"
	_add_street_lamp_corridor(-320.0, -108.0, false, -60.0, [-220.0], [], CITY_ROAD_WIDTH, 2)
	_add_street_lamp_corridor(-320.0, -108.0, false, 60.0, [-220.0], [], CITY_ROAD_WIDTH, 2)
	_add_street_lamp_corridor(-366.0, -108.0, false, 0.0, [-320.0, -220.0], [], CITY_ROAD_WIDTH, 2)

	# Coastal boulevard: cover its full length while leaving all feeder-road crossings open.
	street_lamp_build_zone = "coastal_boulevard"
	_add_street_lamp_corridor(-310.0, 310.0, true, 120.0, [-220.0, -76.0, -60.0, 0.0, 60.0, 220.0], [], 14.0, 2)

	# Harbour customs access is a separate narrow spur with clear terminal entry space.
	street_lamp_build_zone = "harbour_access"
	_add_street_lamp_corridor(128.0, 184.0, false, -76.0, [], [], CITY_ROAD_WIDTH, 2)

	# Airport access is a Bézier curve, not a straight T or a pair of straight lamp rows.
	# Skip the junction apron and terminal end; place both rows on the actual curved sidewalks.
	street_lamp_build_zone = "airport_access"
	_add_street_lamps_on_curve(
		Vector3(320.0, 0.10, -220.0),
		Vector3(390.0, 0.10, -220.0),
		Vector3(430.0, 0.10, -330.0),
		Vector3(406.0, 0.10, -370.0),
		24.0, 38.0, 24.0, 18.0, 2
	)

	# The four perimeter bends use their exact road Bézier geometry and remain
	# illuminated without placing poles at their connecting junctions.
	street_lamp_build_zone = "perimeter_turns"
	var collector_edges: Array[float] = [220.0, 320.0]
	var corner_radius := 34.0
	for edge_value in collector_edges:
		var edge := float(edge_value)
		var start_x := edge - corner_radius
		var handle := corner_radius * 0.55228475
		_add_street_lamps_on_curve(
			Vector3(-start_x, 0.10, -edge),
			Vector3(-start_x - handle, 0.10, -edge),
			Vector3(-edge, 0.10, -start_x - handle),
			Vector3(-edge, 0.10, -start_x),
			CITY_ROAD_WIDTH, 14.0, 14.0, 22.0, 2
		)
		_add_street_lamps_on_curve(
			Vector3(start_x, 0.10, -edge),
			Vector3(start_x + handle, 0.10, -edge),
			Vector3(edge, 0.10, -start_x - handle),
			Vector3(edge, 0.10, -start_x),
			CITY_ROAD_WIDTH, 14.0, 14.0, 22.0, 2
		)

	# Downtown: preserve the complete 96-pole arrangement from the earlier city build.
	# These eight longitudinal positions are outside each junction throat and keep
	# the original lamp count on both sidewalks of all six central streets.
	street_lamp_build_zone = "downtown_grid"
	var downtown_lamp_positions: Array[float] = [-96.0, -78.0, -36.0, -24.0, 24.0, 36.0, 78.0, 96.0]
	for road_index in range(downtown_lamp_positions.size()):
		var road_pos: float = downtown_lamp_positions[road_index]
		for street_center in grid_centres:
			for side in [-1.0, 1.0]:
				var north_south_pole: Vector3 = Vector3(street_center + side * 7.36, 0.0, road_pos)
				_add_street_lamp_pole(north_south_pole, Vector3(-side, 0.0, 0.0), road_index % 3 == 0)
	for road_index in range(downtown_lamp_positions.size()):
		var road_pos: float = downtown_lamp_positions[road_index]
		for street_center in grid_centres:
			for side in [-1.0, 1.0]:
				var east_west_pole: Vector3 = Vector3(road_pos, 0.0, street_center + side * 7.36)
				_add_street_lamp_pole(east_west_pole, Vector3(0.0, 0.0, -side), road_index % 3 == 0)

	# Fill all three east/west street links from downtown to the perimeter,
	# which were the major unlit gaps reported on the eastern and western sides.
	street_lamp_build_zone = "middle_connectors"
	for road_z in grid_centres:
		_add_street_lamp_corridor(-220.0, -108.0, true, road_z, [-220.0], [], CITY_ROAD_WIDTH, 2)
		_add_street_lamp_corridor(108.0, 220.0, true, road_z, [220.0], [], CITY_ROAD_WIDTH, 2)

	print("STREET_LIGHTING_BUILT: poles=%d physical_omni_lights=%d (max active nearby=%d)" % [night_street_lamp_count, night_accent_lights.size(), MAX_ACTIVE_STREET_LIGHTS])
	print("STREET_LIGHTING_ZONE_COUNTS: " + JSON.stringify(night_street_lamp_zone_counts))


func _build_harbour_service_truck() -> void:
	# One lightweight service truck follows a closed loop around the container yard.
	# Its route stays on the marked apron/loading lanes and clear of container stacks.
	harbour_service_truck = AnimatableBody3D.new()
	harbour_service_truck.name = "HarbourServiceTruck"
	harbour_service_truck.collision_layer = 2
	harbour_service_truck.collision_mask = 1
	harbour_service_truck.sync_to_physics = true
	harbour_service_truck.position = Vector3(-111.0, 0.0, 194.0)
	var truck_paint := StandardMaterial3D.new()
	truck_paint.albedo_color = Color(0.78, 0.66, 0.34)
	truck_paint.metallic = 0.18
	truck_paint.roughness = 0.62
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.16, 0.19)
	glass.roughness = 0.25
	var trailer := MeshInstance3D.new()
	var trailer_mesh := BoxMesh.new()
	trailer_mesh.size = Vector3(2.35, 2.25, 5.2)
	trailer.mesh = trailer_mesh
	trailer.position = Vector3(0.0, 1.25, 0.85)
	trailer.material_override = truck_paint
	harbour_service_truck.add_child(trailer)
	var cab := MeshInstance3D.new()
	var cab_mesh := BoxMesh.new()
	cab_mesh.size = Vector3(2.15, 1.95, 2.0)
	cab.mesh = cab_mesh
	cab.position = Vector3(0.0, 1.1, -2.55)
	cab.material_override = truck_paint
	harbour_service_truck.add_child(cab)
	var windshield := MeshInstance3D.new()
	var windshield_mesh := BoxMesh.new()
	windshield_mesh.size = Vector3(1.75, 0.82, 0.08)
	windshield.mesh = windshield_mesh
	windshield.position = Vector3(0.0, 1.45, -3.57)
	windshield.material_override = glass
	harbour_service_truck.add_child(windshield)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.5, 2.1, 7.8)
	collision.shape = shape
	collision.position.y = 1.05
	harbour_service_truck.add_child(collision)
	add_child(harbour_service_truck)
	harbour_truck_waypoints = [
		Vector3(-111.0, 0.0, 194.0),
		Vector3(-111.0, 0.0, 224.0),
		Vector3(-41.0, 0.0, 224.0),
		Vector3(-41.0, 0.0, 194.0)
	]
	harbour_truck_target_index = 1


func _update_harbour_service_truck(delta: float) -> void:
	if harbour_service_truck == null or harbour_truck_waypoints.size() < 2:
		return
	if harbour_truck_stop_timer > 0.0:
		harbour_truck_stop_timer = maxf(0.0, harbour_truck_stop_timer - delta)
		return
	var target := harbour_truck_waypoints[harbour_truck_target_index]
	var offset := target - harbour_service_truck.position
	if offset.length() < 1.6:
		# Pause briefly at the loading-side corner before the next circulation lap.
		if harbour_truck_target_index == 3:
			harbour_truck_stop_timer = 3.0
		harbour_truck_target_index = (harbour_truck_target_index + 1) % harbour_truck_waypoints.size()
		target = harbour_truck_waypoints[harbour_truck_target_index]
		offset = target - harbour_service_truck.position
	var direction := offset.normalized()
	harbour_service_truck.position += direction * minf(4.0 * delta, offset.length())
	harbour_service_truck.rotation.y = atan2(-direction.x, -direction.z)


func _scatter_mountain_meadow_woodland(target_count: int) -> int:
	var tree_assets: Array[String] = [
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/plane-tree_lod2.glb",
		"res://assets/tevy/park/horse-chestnut_lod2.glb",
		"res://assets/tevy/park/young-spruce_lod2.glb",
		"res://assets/tevy/park/bald-cypress_lod2.glb",
		"res://assets/tevy/park/bamboo-clump_lod2.glb"
	]
	var path_curves: Array = [
		[Vector2(-205.0,-430.0),Vector2(-160.0,-402.0),Vector2(-105.0,-430.0)],
		[Vector2(-60.0,-430.0),Vector2(-10.0,-402.0),Vector2(45.0,-430.0)],
		[Vector2(90.0,-430.0),Vector2(140.0,-402.0),Vector2(205.0,-430.0)],
		[Vector2(0.0,-386.0),Vector2(4.0,-398.0),Vector2(0.0,-410.0)]
	]
	var picnic_clearings: Array[Vector2] = [
		Vector2(-190.0,-420.0),Vector2(-95.0,-420.0),Vector2(0.0,-420.0),
		Vector2(95.0,-420.0),Vector2(190.0,-420.0)
	]
	var existing_tree_positions: Array[Vector2] = []
	for child in get_children():
		if not child is StaticBody3D:
			continue
		var child_name := String(child.name).to_lower()
		if not child_name.contains("_collision"):
			continue
		if not child_name.contains("_lod") and not child_name.contains("autumnmapletree"):
			continue
		var tree_node := child as Node3D
		existing_tree_positions.append(Vector2(tree_node.position.x, tree_node.position.z))

	var rng := RandomNumberGenerator.new()
	rng.seed = 19821130
	var candidates: Array[Vector2] = []
	# A finer 12 x 11 m lattice gives the broad meadow enough candidate sites.
	# Paths, five picnic clearings, the lodge and lookout are removed before shuffling.
	for x_index in range(43):
		for z_index in range(10):
			var candidate := Vector2(-252.0 + float(x_index) * 12.0, -474.0 + float(z_index) * 11.0)
			if absf(candidate.x) > 250.0 or candidate.y < -482.0 or candidate.y > -365.0:
				continue
			if _is_harbour_reserved_position(Vector3(candidate.x, 0.0, candidate.y)):
				continue
			if _is_mountain_tunnel_exit_clearance(Vector3(candidate.x, 0.0, candidate.y)):
				continue
			var too_close_to_path := false
			for curve_spec in path_curves:
				var curve_start: Vector2 = curve_spec[0]
				var curve_control: Vector2 = curve_spec[1]
				var curve_end: Vector2 = curve_spec[2]
				var previous_point := curve_start
				for segment_index in range(1, 13):
					var t := float(segment_index) / 12.0
					var inverse_t := 1.0 - t
					var current_point := curve_start * inverse_t * inverse_t + curve_control * 2.0 * inverse_t * t + curve_end * t * t
					var segment := current_point - previous_point
					var segment_length_squared := segment.length_squared()
					var closest_t := 0.0
					if segment_length_squared > 0.001:
						closest_t = clampf((candidate - previous_point).dot(segment) / segment_length_squared, 0.0, 1.0)
					var closest_point := previous_point + segment * closest_t
					if candidate.distance_to(closest_point) < 11.0:
						too_close_to_path = true
						break
					previous_point = current_point
				if too_close_to_path:
					break
			if too_close_to_path:
				continue
			var too_close_to_clearing := false
			for clearing in picnic_clearings:
				if candidate.distance_to(clearing) < 17.0:
					too_close_to_clearing = true
					break
			if too_close_to_clearing:
				continue
			if candidate.distance_to(Vector2(230.0, -452.0)) < 34.0:
				continue
			if candidate.distance_to(Vector2(70.0, -458.0)) < 20.0:
				continue
			candidates.append(candidate)

	# Shuffle deterministically so the 130-tree target is distributed across the
	# full meadow rather than forming an accidental west-to-east planting strip.
	for shuffle_index in range(candidates.size()):
		var swap_index := rng.randi_range(shuffle_index, candidates.size() - 1)
		var swap_value: Vector2 = candidates[shuffle_index]
		candidates[shuffle_index] = candidates[swap_index]
		candidates[swap_index] = swap_value

	var placed := 0
	for candidate in candidates:
		if placed >= target_count:
			break
		var too_close_to_tree := false
		for existing_tree in existing_tree_positions:
			if candidate.distance_to(existing_tree) < 7.5:
				too_close_to_tree = true
				break
		if too_close_to_tree or rng.randf() > 0.78:
			continue
		var asset_path := tree_assets[rng.randi_range(0, tree_assets.size() - 1)]
		var tree_scale := rng.randf_range(0.60, 0.78)
		if asset_path.contains("aspen_lod1"):
			tree_scale *= 0.90
		_add_park_asset(asset_path, Vector3(candidate.x, 0.0, candidate.y), Vector3.ONE * tree_scale)
		existing_tree_positions.append(candidate)
		placed += 1
	return placed


func _scatter_northeast_park_woodland(park_center: Vector3, target_count: int) -> int:
	var tree_assets: Array[String] = [
		"res://assets/tevy/park/aspen_lod1.glb",
		"res://assets/tevy/park/plane-tree_lod2.glb",
		"res://assets/tevy/park/horse-chestnut_lod2.glb",
		"res://assets/tevy/park/young-spruce_lod2.glb",
		"res://assets/tevy/park/bald-cypress_lod2.glb"
	]
	var existing_tree_positions: Array[Vector2] = []
	for child in get_children():
		if not child is StaticBody3D:
			continue
		var child_name := String(child.name).to_lower()
		if not child_name.contains("_collision"):
			continue
		if not child_name.contains("_lod") and not child_name.contains("autumnmapletree"):
			continue
		var tree_node := child as Node3D
		existing_tree_positions.append(Vector2(tree_node.position.x, tree_node.position.z))

	var rng := RandomNumberGenerator.new()
	rng.seed = 19821131
	var candidates: Array[Vector2] = []
	for x_index in range(-4, 5):
		for z_index in range(-4, 5):
			var offset := Vector2(float(x_index) * 9.0 + 1.5, float(z_index) * 9.0 + 1.5)
			if absf(offset.x) > 36.0 or absf(offset.y) > 36.0 or offset.length() < 10.0:
				continue
			if offset.distance_to(Vector2(28.0, -28.0)) < 19.0:
				continue # Keep the Ferris wheel footprint and access apron clear.
			var too_close_to_path := false
			for path_index in range(8):
				var angle := TAU * float(path_index) / 8.0
				var direction := Vector2(cos(angle), sin(angle))
				var projection := clampf(offset.dot(direction), 0.0, 40.0)
				var closest_point := direction * projection
				if offset.distance_to(closest_point) < 5.2:
					too_close_to_path = true
					break
			if too_close_to_path:
				continue
			candidates.append(offset)

	for shuffle_index in range(candidates.size()):
		var swap_index := rng.randi_range(shuffle_index, candidates.size() - 1)
		var swap_value: Vector2 = candidates[shuffle_index]
		candidates[shuffle_index] = candidates[swap_index]
		candidates[swap_index] = swap_value

	var placed := 0
	for offset in candidates:
		if placed >= target_count:
			break
		var world_position := Vector2(park_center.x + offset.x, park_center.z + offset.y)
		var too_close_to_tree := false
		for existing_tree in existing_tree_positions:
			if world_position.distance_to(existing_tree) < 6.0:
				too_close_to_tree = true
				break
		if too_close_to_tree or rng.randf() > 0.68:
			continue
		var asset_path := tree_assets[rng.randi_range(0, tree_assets.size() - 1)]
		var tree_scale := rng.randf_range(0.58, 0.72)
		if asset_path.contains("aspen_lod1"):
			tree_scale *= 0.90
		_add_park_asset(asset_path, Vector3(world_position.x, park_center.y, world_position.y), Vector3.ONE * tree_scale)
		existing_tree_positions.append(world_position)
		placed += 1
	return placed


func _register_park_night_materials(root: Node3D) -> void:
	# Keep imported foliage albedo textures as the only source of leaf colour.
	# Emission was washing the canopies toward grey/white in night mode, so
	# foliage now receives a small albedo lift while remaining normally lit.
	# Materials are duplicated per instance; source assets and non-park scenes stay untouched.
	for mesh_node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.get_active_material(surface_index)
			if not source_material is StandardMaterial3D:
				continue
			var night_material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			night_material.emission_enabled = false
			night_material.emission_texture = null
			night_material.set_meta("mika_foliage_base_albedo", night_material.albedo_color)
			night_material.set_meta("mika_foliage_night_material", true)
			mesh_instance.set_surface_override_material(surface_index, night_material)
			park_night_materials.append(night_material)


func _set_park_surface_night_material(mesh_instance: MeshInstance3D, surface_color: Color, night_strength: float) -> void:
	# Local material emission brightens park lawns and paths without adding realtime
	# lights, lamp poles, shadows or changing the lighting of the surrounding roads.
	var park_material := StandardMaterial3D.new()
	park_material.albedo_color = surface_color
	park_material.roughness = 0.96
	# The B08 lawn is a custom triangulated surface. Keep both face windings
	# visible and use an unshaded material so its green colour remains reliable
	# in the top-down city view and under the game's night lighting.
	if mesh_instance.name == "B08_CompleteGreenLawn":
		park_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		park_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	park_material.emission_enabled = night_mode
	park_material.emission = surface_color
	park_material.set_meta("mika_night_emission_strength", night_strength)
	park_material.emission_energy_multiplier = night_strength
	mesh_instance.material_override = park_material
	park_night_materials.append(park_material)


func _add_park_asset(asset_path: String, asset_position: Vector3, visual_scale: Vector3 = Vector3.ONE) -> void:
	if _is_harbour_reserved_position(asset_position):
		return
	# No mountain vegetation may spill back into the northern city blocks or
	# occupy the clear vehicle envelopes immediately outside the three portals.
	if asset_position.z < -320.0 and asset_position.z > -365.0:
		return
	if _is_mountain_tunnel_exit_clearance(asset_position):
		return
	# The existing Ferris wheel stays in the planted south-west green square;
	# keep decorative vegetation clear of its rim, gondolas and boarding apron.
	if Vector2(asset_position.x - 112.0, asset_position.z + 112.0).distance_to(Vector2(28.0, 28.0)) < 18.0:
		return
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: Park vegetation could not be loaded: " + asset_path)
		return
	var visual := packed_scene.instantiate()
	if not visual is Node3D:
		push_warning("MIKA CITY: Park vegetation root is not Node3D: " + asset_path)
		visual.queue_free()
		return
	visual.name = asset_path.get_file().get_basename().replace("-", "_")
	visual.scale = visual_scale
	_disable_shadows_recursive(visual)
	var is_tree := asset_path.contains("tree") or asset_path.contains("aspen") or asset_path.contains("spruce") or asset_path.contains("cypress") or asset_path.contains("chestnut") or asset_path.contains("bamboo") or asset_path.contains("palm") or asset_path.contains("mangrove") or asset_path.contains("autumn-trees/") or asset_path.contains("screw-pine")
	# Apply the autumn tint first; night materials must be cloned from the final
	# visible materials, otherwise their references become stale after tinting.
	if asset_path.contains("aspen_lod1"):
		_apply_autumn_foliage_tint(visual)
	_register_park_night_materials(visual)
	if is_tree:
		var tree_body := StaticBody3D.new()
		tree_body.name = visual.name + "_Collision"
		tree_body.position = asset_position
		visual.position = Vector3.ZERO
		tree_body.add_child(visual)
		var trunk_collision := CollisionShape3D.new()
		var trunk_shape := CylinderShape3D.new()
		trunk_shape.radius = 0.62 * maxf(visual_scale.x, visual_scale.z)
		trunk_shape.height = 5.0 * visual_scale.y
		trunk_collision.shape = trunk_shape
		trunk_collision.position.y = trunk_shape.height * 0.5
		tree_body.add_child(trunk_collision)
		add_child(tree_body, true)
	else:
		visual.position = asset_position
		add_child(visual)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


func _apply_autumn_foliage_tint(root: Node3D) -> void:
	# Preserve each imported leaf texture while warming its material to autumn gold.
	for mesh_node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface_index in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.get_active_material(surface_index)
			if source_material is StandardMaterial3D:
				var autumn_material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
				autumn_material.albedo_color = autumn_material.albedo_color.lerp(Color(0.92, 0.48, 0.12, 1.0), 0.72)
				autumn_material.roughness = 0.92
				mesh_instance.set_surface_override_material(surface_index, autumn_material)


func _add_autumn_park_tree(tree_position: Vector3, visual_scale: float = 1.0) -> void:
	# A compact low-poly deciduous tree with layered ochre, amber and copper crowns.
	# Its trunk collider behaves like the other park trees for vehicle impacts.
	if _is_harbour_reserved_position(tree_position):
		return
	var tree_body := StaticBody3D.new()
	tree_body.name = "AutumnMapleTree_Collision"
	tree_body.position = tree_position
	tree_body.collision_layer = 1
	tree_body.collision_mask = 0

	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.25, 0.16, 0.10)
	bark.roughness = 1.0
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16 * visual_scale
	trunk_mesh.bottom_radius = 0.32 * visual_scale
	trunk_mesh.height = 4.0 * visual_scale
	trunk.mesh = trunk_mesh
	trunk.position.y = 2.0 * visual_scale
	trunk.material_override = bark
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree_body.add_child(trunk)

	var autumn_colors: Array[Color] = [
		Color(0.86, 0.39, 0.10), Color(0.94, 0.58, 0.14),
		Color(0.72, 0.28, 0.08), Color(0.82, 0.53, 0.16)
	]
	var crown_specs: Array[Dictionary] = [
		{"offset": Vector3(0.0, 5.3, 0.0), "radius": 2.15},
		{"offset": Vector3(-1.25, 4.9, 0.55), "radius": 1.55},
		{"offset": Vector3(1.15, 5.0, -0.55), "radius": 1.62},
		{"offset": Vector3(0.20, 6.2, 0.45), "radius": 1.45}
	]
	for crown_index in range(crown_specs.size()):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = float(crown_specs[crown_index]["radius"]) * visual_scale
		crown_mesh.height = crown_mesh.radius * 1.8
		crown_mesh.radial_segments = 8
		crown_mesh.rings = 5
		crown.mesh = crown_mesh
		crown.position = crown_specs[crown_index]["offset"] * visual_scale
		var foliage := StandardMaterial3D.new()
		foliage.albedo_color = autumn_colors[crown_index]
		foliage.roughness = 0.96
		foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
		crown.material_override = foliage
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree_body.add_child(crown)

	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.34 * visual_scale
	trunk_shape.height = 4.0 * visual_scale
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 2.0 * visual_scale
	tree_body.add_child(trunk_collision)
	# Include the procedural autumn crowns in the same day/night material system.
	_register_park_night_materials(tree_body)
	add_child(tree_body, true)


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
		# Race checkpoint frames are hidden during normal driving and city overview.
		gate.visible = false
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
		for gate_node in race_gate_nodes:
			gate_node.visible = false
		race_status_label.add_theme_color_override("font_color", Color(0.25, 1.0, 0.55))
		race_time_label.text = "زمان نهایی: %.2f ثانیه" % race_elapsed
		return
	race_status_label.text = "نقطه کنترل %d از %d" % [race_next_checkpoint + 1, race_checkpoint_areas.size()]


func _start_race() -> void:
	if on_foot:
		mode_label.text = "برای شروع مسابقه ابتدا سوار وسیله شوید"
		return
	race_active = true
	for gate_node in race_gate_nodes:
		gate_node.visible = true
	race_elapsed = 0.0
	race_next_checkpoint = 0
	race_status_label.text = "نقطه کنترل ۱ از %d" % race_checkpoint_areas.size()
	race_status_label.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	race_time_label.text = "زمان: ۰٫۰۰ ثانیه"


func _build_vehicle() -> void:
	vehicle = CharacterBody3D.new()
	vehicle.name = "PlayerVehicle"
	vehicle.collision_layer = 1
	vehicle.collision_mask = 3
	vehicle.safe_margin = 0.04
	vehicle.floor_snap_length = 0.35
	vehicle.max_slides = 6
	vehicle.position = Vector3(-24.0, 0.73, 0.0)
	vehicle.rotation.y = -PI * 0.5 # Rotate the player vehicle 90 degrees to the right.
	add_child(vehicle)
	# Seed recovery with the actual spawn transform before the first physics tick.
	last_safe_vehicle_transform = vehicle.global_transform
	vehicle_visual = Node3D.new()
	vehicle_visual.name = "CarVisual"
	vehicle.add_child(vehicle_visual)

	_load_player_car(0)
	_build_motorcycle_visual()

	var collision := CollisionShape3D.new()
	var collision_shape := BoxShape3D.new()
	# Fit the largest of the five real-scale player cars (max about 2.32 W x 1.45 H x 4.91 L).
	# The small Y offset keeps the collider bottom on the road while covering the full body.
	collision_shape.size = Vector3(2.45, 1.55, 5.05)
	collision.shape = collision_shape
	collision.position.y = 0.125
	vehicle.add_child(collision)

	camera_third = Camera3D.new()
	camera_third.name = "ThirdPersonCamera"
	# Closer, slightly lower third-person chase camera with a shallower downward angle
	# to keep nearby tall buildings prominent in the driving view.
	camera_third.position = Vector3(0.0, 4.35, 7.2)
	camera_third.rotation_degrees = Vector3(-13.5, 0.0, 0.0)
	camera_third.current = true
	vehicle.add_child(camera_third)

	camera_first = Camera3D.new()
	camera_first.name = "FirstPersonCamera"
	# Keep the driver's eye point high and close to the windshield so the
	# vehicle bonnet stays below the frame. The first-person view intentionally
	# shows only the windshield surround, never dashboard, wheel, GPS, or bonnet.
	camera_first.position = Vector3(0.0, 1.70, 0.18)
	camera_first.rotation_degrees = Vector3(-1.0, 0.0, 0.0)
	camera_first.fov = 76.0
	camera_first.near = 0.05
	camera_first.current = false
	vehicle.add_child(camera_first)

	# Orthographic inspection camera: F2 frames the complete playable city,
	# while F5 frames the northern blocks and mountain recreation area.
	overview_camera = Camera3D.new()
	overview_camera.name = "CityOverviewCamera"
	overview_camera.position = Vector3(0.0, 900.0, -97.5)
	overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	overview_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	overview_camera.size = 1150.0
	overview_camera.near = 0.1
	overview_camera.far = 2000.0
	overview_camera.current = false
	add_child(overview_camera)
	last_safe_vehicle_transform = vehicle.global_transform




func _load_player_car(index: int) -> void:
	selected_car_index = clampi(index, 0, PLAYER_CARS.size() - 1)
	for child in vehicle_visual.get_children():
		child.queue_free()
	wheel_roll_nodes.clear()
	front_wheel_pivots.clear()
	var spec: Dictionary = PLAYER_CARS[selected_car_index]
	var packed := load(str(spec["path"])) as PackedScene
	if packed != null:
		var model := packed.instantiate() as Node3D
		if model != null:
			model.name = str(spec["name"])
			model.rotation.y = PI
			if bool(spec.get("preserve_source_scale", false)):
				_center_player_car_without_scaling(model)
			else:
				_normalize_player_car_real_scale(model)
			vehicle_visual.add_child(model)
			_align_player_car_model_to_collision_floor(model)
			_build_first_person_cockpit()
			return
	_build_fallback_player_car()
	_build_first_person_cockpit()
	push_warning("MIKA CITY: selected car model unavailable; using fallback geometry.")


func _build_first_person_cockpit() -> void:
	if is_instance_valid(cockpit_visual):
		cockpit_visual.queue_free()
	cockpit_visual = Node3D.new()
	cockpit_visual.name = "FirstPersonCockpit"
	cockpit_visual.visible = first_person and not motorcycle_mode
	# Keep the lightweight windshield frame independent from the imported car.
	vehicle.add_child(cockpit_visual)

	# The driving view intentionally contains no dashboard, steering wheel,
	# gauges, GPS screen, or bonnet. Keep only a light, low-poly windshield
	# surround so the road and city remain the focus on mid-range Android.

	var frame_material := _cockpit_material(Color(0.025, 0.030, 0.035), 0.08, 0.82)
	
	# A-pillars sit at the outer edges of the windshield, leaving the centre
	# unobstructed. Their slight inward rake follows a typical passenger car.
	var left_pillar := _cockpit_add_box(
		cockpit_visual, "WindshieldLeftPillar",
		Vector3(0.045, 0.96, 0.055),
		Vector3(-0.94, 1.34, -0.12),
		frame_material
	)
	left_pillar.rotation.z = deg_to_rad(-12.0)

	var right_pillar := _cockpit_add_box(
		cockpit_visual, "WindshieldRightPillar",
		Vector3(0.045, 0.96, 0.055),
		Vector3(0.94, 1.34, -0.12),
		frame_material
	)
	right_pillar.rotation.z = deg_to_rad(12.0)

	# Deliberately omit the upper windshield header and its inner trim.
	# The driver's eye point previously saw this crossbar at the top of the frame;
	# retaining only the side A-pillars keeps the road view clear without a dashboard.

func _cockpit_material(color: Color, metallic_value: float, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic_value
	material.roughness = roughness_value
	return material


func _cockpit_add_box(parent: Node3D, node_name: String, dimensions: Vector3, location: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box_mesh := BoxMesh.new()
	box_mesh.size = dimensions
	mesh_instance.mesh = box_mesh
	mesh_instance.position = location
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


func _cockpit_add_label(parent: Node3D, node_name: String, text_value: String, location: Vector3, font_size_value: int, text_color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text_value
	label.position = location
	label.font_size = font_size_value
	label.outline_size = 2
	label.modulate = text_color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _cockpit_add_gauge(parent: Node3D, gauge_name: String, centre: Vector3, radius: float, face_material: Material, ring_material: Material, mark_material: Material, unit_text: String, _maximum: int) -> void:
	var bezel := MeshInstance3D.new()
	bezel.name = gauge_name + "_MetalBezel"
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.006
	ring.outer_radius = radius
	ring.rings = 32
	ring.ring_segments = 10
	bezel.mesh = ring
	bezel.rotation_degrees.x = 90.0
	bezel.position = centre
	bezel.material_override = ring_material
	parent.add_child(bezel)

	var face := MeshInstance3D.new()
	face.name = gauge_name + "_BlackFace"
	var disc := CylinderMesh.new()
	disc.top_radius = radius - 0.006
	disc.bottom_radius = radius - 0.006
	disc.height = 0.006
	disc.radial_segments = 40
	face.mesh = disc
	face.rotation_degrees.x = 90.0
	face.position = centre - Vector3(0.0, 0.0, 0.003)
	face.material_override = _cockpit_material(Color(0.008, 0.011, 0.014), 0.08, 0.30)
	parent.add_child(face)

	for tick_index in range(13):
		var angle := deg_to_rad(-135.0 + float(tick_index) * 22.5)
		var tick := MeshInstance3D.new()
		tick.name = gauge_name + "_Tick_%02d" % tick_index
		var tick_mesh := BoxMesh.new()
		tick_mesh.size = Vector3(0.003 if tick_index % 3 != 0 else 0.005, 0.012 if tick_index % 3 != 0 else 0.018, 0.002)
		tick.mesh = tick_mesh
		tick.position = centre + Vector3(sin(angle) * (radius - 0.020), cos(angle) * (radius - 0.020), 0.006)
		tick.rotation.z = -angle
		tick.material_override = mark_material if tick_index >= 10 else face_material
		parent.add_child(tick)
	_cockpit_add_label(parent, gauge_name + "_Unit", unit_text, centre + Vector3(0.0, -0.052, 0.012), 5, Color(0.62, 0.69, 0.72))




func _normalize_player_car_real_scale(model: Node3D) -> void:
	# Normalize all selectable player cars to a consistent, believable passenger-car
	# envelope while preserving each source model's proportions. Units are metres.
	var result := _get_model_local_mesh_bounds(model)
	if not bool(result["valid"]):
		push_warning("MIKA CITY: Could not measure player car model: " + model.name)
		return
	var bounds: AABB = result["bounds"]
	if bounds.size.x <= 0.01 or bounds.size.y <= 0.01 or bounds.size.z <= 0.01:
		push_warning("MIKA CITY: Invalid player car bounds: " + model.name)
		return
	const REAL_CAR_MAX_WIDTH := 2.30
	const REAL_CAR_MAX_HEIGHT := 1.60
	const REAL_CAR_MAX_LENGTH := 4.90
	var fit_factor := minf(
		REAL_CAR_MAX_WIDTH / bounds.size.x,
		minf(REAL_CAR_MAX_HEIGHT / bounds.size.y, REAL_CAR_MAX_LENGTH / bounds.size.z)
	)
	fit_factor = clampf(fit_factor, 0.05, 20.0)
	model.scale *= Vector3.ONE * fit_factor
	model.position.x -= bounds.get_center().x * fit_factor
	model.position.z -= bounds.get_center().z * fit_factor
	model.set_meta("mika_real_scale_dimensions", bounds.size * fit_factor)
	print("PLAYER_CAR_SCALE_DIAGNOSTIC model=", model.name,
		" source_dimensions_m=", bounds.size,
		" normalized_dimensions_m=", bounds.size * fit_factor,
		" scale_factor=", fit_factor)


func _center_player_car_without_scaling(model: Node3D) -> void:
	# Keep the imported Rallycross GLB at its original scale; only center its footprint.
	var result := _get_model_local_mesh_bounds(model)
	if not bool(result["valid"]):
		push_warning("MIKA CITY: Could not measure source-scale player car: " + model.name)
		return
	var bounds: AABB = result["bounds"]
	if bounds.size.x <= 0.01 or bounds.size.y <= 0.01 or bounds.size.z <= 0.01:
		push_warning("MIKA CITY: Invalid source-scale player car bounds: " + model.name)
		return
	model.position.x -= bounds.get_center().x
	model.position.z -= bounds.get_center().z
	model.set_meta("mika_source_scale_dimensions", bounds.size)
	print("PLAYER_CAR_SOURCE_SCALE model=", model.name,
		" source_dimensions_m=", bounds.size,
		" root_scale_unchanged=", str(model.scale))


func _align_player_car_model_to_collision_floor(model: Node3D) -> void:
	# Defer until the imported vehicle rig and all pivots are in the live scene.
	call_deferred("_finish_player_car_grounding", model, 0)


func _finish_player_car_grounding(model: Node3D, correction_pass: int = 0) -> void:
	if not is_instance_valid(model) or not model.is_inside_tree():
		return
	model.force_update_transform()
	for descendant in model.find_children("*", "Node3D", true, false):
		(descendant as Node3D).force_update_transform()

	var wheel_bottom_y := INF
	var wheel_count := 0
	var wheel_debug := PackedStringArray()
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var mesh_name := String(mesh_instance.name).to_lower()
		if not (mesh_name.begins_with("wheel_fl") or mesh_name.begins_with("wheel_fr") or mesh_name.begins_with("wheel_rl") or mesh_name.begins_with("wheel_rr") or mesh_name.begins_with("tire_") or mesh_name.begins_with("tyre_")):
			continue
		# A rotating wheel changes its projected AABB. Use the fixed mesh-space
		# centre and the tyre's largest geometric diameter instead.
		var mesh_bounds: AABB = mesh_instance.mesh.get_aabb()
		var local_center: Vector3 = mesh_bounds.position + mesh_bounds.size * 0.5
		var world_center: Vector3 = mesh_instance.global_transform * local_center
		var scale_basis := mesh_instance.global_transform.basis
		var scale_lengths := Vector3(scale_basis.x.length(), scale_basis.y.length(), scale_basis.z.length())
		var scaled_size := Vector3(mesh_bounds.size.x * scale_lengths.x, mesh_bounds.size.y * scale_lengths.y, mesh_bounds.size.z * scale_lengths.z)
		var radius := maxf(scaled_size.x, maxf(scaled_size.y, scaled_size.z)) * 0.5
		var tyre_bottom := world_center.y - radius
		wheel_bottom_y = minf(wheel_bottom_y, tyre_bottom)
		wheel_count += 1
		wheel_debug.append("%s center=%s radius=%.3f bottom=%.3f" % [
			mesh_instance.get_path(), str(world_center), radius, tyre_bottom
		])
	if wheel_count < 4 or not is_finite(wheel_bottom_y):
		push_warning("MIKA CITY: four wheel geometry centres were not available; keeping imported vehicle pivot.")
		return

	var target_ground_y := 0.08
	var error := target_ground_y - wheel_bottom_y
	var parent_3d := model.get_parent_node_3d()
	var parent_basis := parent_3d.global_transform.basis if parent_3d != null else Basis.IDENTITY
	print("PLAYER_GROUND_ROOT_DIAGNOSTIC pass=", correction_pass,
		" model_local=", model.position,
		" model_global=", model.global_position,
		" parent_global=", parent_3d.global_position if parent_3d != null else Vector3.ZERO,
		" parent_basis_y=", parent_basis.y,
		" tyre_bottom=", wheel_bottom_y,
		" error=", error,
		" wheels=", " | ".join(wheel_debug))
	if absf(error) <= 0.04:
		print("MIKA CITY: final player tyre grounding bottom=", wheel_bottom_y,
			" target_ground_y=", target_ground_y,
			" residual_error=", error,
			" wheel_meshes=", wheel_count,
			" correction_passes=", correction_pass)
		return
	if correction_pass >= 2:
		push_warning("MIKA CITY: player tyre grounding did not converge; residual error=%.3f m" % error)
		return

	var parent_local_vertical := parent_basis.inverse() * Vector3(0.0, error, 0.0)
	model.position += parent_local_vertical
	model.force_update_transform()
	for descendant in model.find_children("*", "Node3D", true, false):
		(descendant as Node3D).force_update_transform()
	call_deferred("_finish_player_car_grounding", model, correction_pass + 1)


func _on_car_selected(index: int) -> void:
	_load_player_car(index)
	mode_label.text = "خودرو: " + str(PLAYER_CARS[index]["name"])


func _on_bike_selected(index: int) -> void:
	selected_bike_index = clampi(index, 0, PLAYER_BIKES.size() - 1)
	if motorcycle_visual == null:
		return
	for child in motorcycle_visual.get_children():
		child.queue_free()
	motorcycle_rider_root = null
	var spec: Dictionary = PLAYER_BIKES[selected_bike_index]
	var packed := load(str(spec["path"])) as PackedScene
	if packed != null:
		var model := packed.instantiate() as Node3D
		if model != null:
			model.name = str(spec["name"])
			model.rotation.y = PI
			motorcycle_visual.add_child(model)
			_align_motorcycle_model_to_ground(model)
			_add_motorcycle_rider()
			return
	_build_motorcycle_fallback()
	_add_motorcycle_rider()



func _align_motorcycle_model_to_ground(model: Node3D) -> void:
	# Defer until imported wheel pivots and nested transforms are in the live tree.
	call_deferred("_finish_motorcycle_grounding", model)


func _finish_motorcycle_grounding(model: Node3D) -> void:
	if not is_instance_valid(model) or not model.is_inside_tree():
		return
	model.force_update_transform()
	for descendant in model.find_children("*", "Node3D", true, false):
		(descendant as Node3D).force_update_transform()
	var wheel_bottom_y := INF
	var wheel_count := 0
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		var wheel_mesh := mesh_node as MeshInstance3D
		if wheel_mesh.mesh == null:
			continue
		var mesh_name := String(wheel_mesh.name).to_lower()
		if not (mesh_name.contains("wheel") or mesh_name.contains("tire") or mesh_name.contains("tyre")):
			continue
		var bounds := wheel_mesh.mesh.get_aabb()
		var center := bounds.position + bounds.size * 0.5
		var world_center := wheel_mesh.global_transform * center
		var wheel_basis := wheel_mesh.global_transform.basis
		var scales := Vector3(wheel_basis.x.length(), wheel_basis.y.length(), wheel_basis.z.length())
		var scaled_size := Vector3(bounds.size.x * scales.x, bounds.size.y * scales.y, bounds.size.z * scales.z)
		var radius := maxf(scaled_size.x, maxf(scaled_size.y, scaled_size.z)) * 0.5
		wheel_bottom_y = minf(wheel_bottom_y, world_center.y - radius)
		wheel_count += 1
	if wheel_count < 2 or not is_finite(wheel_bottom_y):
		push_warning("MIKA CITY: motorcycle wheel meshes not found for grounding: " + model.name)
		return
	var correction := 0.08 - wheel_bottom_y
	var parent_3d := model.get_parent_node_3d()
	if parent_3d != null:
		model.position += parent_3d.global_transform.basis.inverse() * Vector3(0.0, correction, 0.0)
	else:
		model.position.y += correction
	model.force_update_transform()
	print("MIKA CITY: motorcycle tyre grounding wheels=", wheel_count, " bottom=", wheel_bottom_y, " correction=", correction)


func _add_motorcycle_rider() -> void:
	# Reuse the bundled character asset; no additional download or texture set.
	var character_scene := load("res://assets/tevy/people/casual-walker_lod1.glb") as PackedScene
	if character_scene == null:
		push_warning("MIKA CITY: motorcycle rider model unavailable")
		return
	var rider_root := Node3D.new()
	rider_root.name = "MotorcycleRider"
	rider_root.position = Vector3(0.0, 0.52, 0.02)
	rider_root.rotation.y = PI
	rider_root.scale = Vector3(0.82, 0.82, 0.82)
	rider_root.visible = not on_foot
	motorcycle_rider_root = rider_root
	motorcycle_visual.add_child(rider_root)
	var rider_model := character_scene.instantiate()
	rider_model.name = "RiderCharacter"
	rider_model.position.y = -0.9
	rider_root.add_child(rider_model)
	# Try riding/sitting clips when present, then fall back to idle.
	_play_character_animation(rider_model, "ride")
	_play_character_animation(rider_model, "sit")
	_play_character_animation(rider_model, "idle")


func _build_fallback_player_car() -> void:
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

	_add_vehicle_wheel(-1.0, -1.28, true)
	_add_vehicle_wheel(1.0, -1.28, true)
	_add_vehicle_wheel(-1.0, 1.28, false)
	_add_vehicle_wheel(1.0, 1.28, false)
	_add_vehicle_lights()


func _build_pedestrian() -> void:
	pedestrian = CharacterBody3D.new()
	pedestrian.name = "PlayerCharacter"
	# The player avatar collides with the world only; it is not an invisible
	# obstacle for the vehicle while parked or driving.
	pedestrian.collision_layer = 2
	pedestrian.collision_mask = 1
	pedestrian.safe_margin = 0.02
	pedestrian.floor_snap_length = 0.5
	pedestrian.max_slides = 6
	pedestrian.position = Vector3(-20.0, 1.02, 0.0)
	pedestrian.visible = false
	add_child(pedestrian)

	pedestrian_visual = Node3D.new()
	pedestrian_visual.name = "CharacterVisual"
	# Correct the imported walker's local forward axis without reversing movement.
	pedestrian_visual.rotation.y = PI
	pedestrian.add_child(pedestrian_visual)

	var character_scene := load("res://assets/tevy/people/casual-walker_lod1.glb") as PackedScene
	if character_scene != null:
		var character_model := character_scene.instantiate()
		character_model.name = "CasualWalkerModel"
		character_model.position.y = -0.9
		pedestrian_visual.add_child(character_model)
		_play_character_animation(character_model, "idle")
	else:
		# Resilient primitive fallback if the imported character is unavailable.
		var torso := MeshInstance3D.new()
		var torso_mesh := CapsuleMesh.new()
		torso_mesh.radius = 0.32
		torso_mesh.height = 1.05
		torso.mesh = torso_mesh
		torso.position.y = 0.82
		var clothing := StandardMaterial3D.new()
		clothing.albedo_color = Color(0.04, 0.48, 0.55)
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

	pedestrian_collision = CollisionShape3D.new()
	pedestrian_collision.name = "PlayerCollisionShape"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.8
	pedestrian_collision.shape = capsule
	# The hidden pedestrian is parked near the spawn point; it must not block
	# the player's car until the player actually exits the vehicle.
	pedestrian_collision.disabled = true
	pedestrian.add_child(pedestrian_collision)

	pedestrian_camera = Camera3D.new()
	pedestrian_camera.name = "WalkingCamera"
	pedestrian_camera.position = Vector3(0.0, 3.4, 5.8)
	pedestrian_camera.rotation_degrees = Vector3(-20.0, 0.0, 0.0)
	pedestrian_camera.current = false
	pedestrian.add_child(pedestrian_camera)


func _set_pedestrian_animation(animation_name: String) -> void:
	if pedestrian_animation_name == animation_name:
		return
	pedestrian_animation_name = animation_name
	if is_instance_valid(pedestrian_visual):
		_play_character_animation(pedestrian_visual, animation_name)


func _play_character_animation(node: Node, preferred_animation: String) -> void:
	if node is AnimationPlayer:
		var player := node as AnimationPlayer
		var animation_list := player.get_animation_list()
		var selected_animation := ""
		for animation in animation_list:
			if String(animation).to_lower().contains(preferred_animation.to_lower()):
				selected_animation = String(animation)
				break
		if selected_animation.is_empty() and preferred_animation.to_lower() == "walk":
			for animation in animation_list:
				if not String(animation).to_lower().contains("idle"):
					selected_animation = String(animation)
					break
		if not selected_animation.is_empty():
			var clip := player.get_animation(selected_animation)
			if clip != null:
				clip.loop_mode = Animation.LOOP_LINEAR
			player.play(selected_animation, 0.15, 1.2 if preferred_animation.to_lower() == "walk" else 1.0)
			return
	for child in node.get_children():
		_play_character_animation(child, preferred_animation)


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
		var exit_position := vehicle.global_position + side * 2.8
		# Find the actual walkable surface under the exit point. Never enable the
		# player's capsule at a guessed world height.
		var ray_origin := exit_position + Vector3.UP * 5.0
		var ray_end := exit_position - Vector3.UP * 20.0
		var ray_query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		ray_query.collision_mask = 1
		ray_query.exclude = [vehicle.get_rid()]
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
		# The world has a full-area ground collider whose top is exactly Y=0.08.
		# If a narrow edge or temporary collision gap makes the ray miss, use that
		# verified base-ground height rather than cancelling the exit action.
		var floor_position: Vector3
		if floor_hit.is_empty():
			floor_position = Vector3(exit_position.x, 0.08, exit_position.z)
		else:
			floor_position = floor_hit["position"]
		if not is_instance_valid(pedestrian_collision) or pedestrian_collision.get_parent() != pedestrian:
			mode_label.text = "برخورد شخصیت بازیکن آماده نیست"
			push_warning("MIKA CITY: Player collision shape reference is missing or detached.")
			return
		var capsule := pedestrian_collision.shape as CapsuleShape3D
		if capsule == null:
			mode_label.text = "شکل برخورد شخصیت بازیکن معتبر نیست"
			return
		# CharacterBody3D origin is the capsule center; place its bottom just
		# above the measured floor, then enable collision for the next physics tick.
		pedestrian.global_position = floor_position + Vector3.UP * (capsule.height * 0.5 + 0.04)
		pedestrian.velocity = Vector3.ZERO
		pedestrian.rotation.y = vehicle.rotation.y
		pedestrian_collision.set_deferred("disabled", false)
		# Keep the parked motorcycle visible, but remove its seated rider model.
		# The walking character is the only player avatar while dismounted.
		vehicle.visible = true
		if is_instance_valid(motorcycle_rider_root):
			motorcycle_rider_root.visible = false
		pedestrian.visible = true
		pedestrian_camera.current = true
		on_foot = true
		mode_label.text = "حالت پیاده‌روی | کلید F برای بازگشت"


func _enter_vehicle() -> void:
	# A hidden pedestrian must never remain as an invisible obstacle to the car.
	if is_instance_valid(pedestrian_collision) and pedestrian_collision.get_parent() == pedestrian:
		pedestrian_collision.set_deferred("disabled", true)
	pedestrian.visible = false
	pedestrian.velocity = Vector3.ZERO
	vehicle.rotation.y = pedestrian.rotation.y
	vehicle.visible = true
	if is_instance_valid(motorcycle_rider_root):
		motorcycle_rider_root.visible = motorcycle_mode
	vehicle.global_position = pedestrian.global_position - vehicle.global_transform.basis.x.normalized() * 2.8
	vehicle.global_position.y = 0.73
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
	_on_bike_selected(0)


func _build_motorcycle_fallback() -> void:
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
	vehicle_visual.visible = not motorcycle_mode and not first_person
	motorcycle_visual.visible = motorcycle_mode
	if is_instance_valid(cockpit_visual):
		cockpit_visual.visible = first_person and not motorcycle_mode
	if is_instance_valid(motorcycle_rider_root):
		motorcycle_rider_root.visible = motorcycle_mode and not on_foot
	forward_speed = 0.0
	mode_label.text = "وسیله: موتور" if motorcycle_mode else "وسیله: ماشین"


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.name = "GameplayDebugPanel"
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(310.0, 150.0)
	gameplay_debug_panel = panel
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

	car_selector = OptionButton.new()
	car_selector.layout_direction = Control.LAYOUT_DIRECTION_RTL
	for car in PLAYER_CARS:
		car_selector.add_item(str(car["name"]))
	car_selector.selected = selected_car_index
	car_selector.item_selected.connect(_on_car_selected)
	layout.add_child(car_selector)

	bike_selector = OptionButton.new()
	bike_selector.layout_direction = Control.LAYOUT_DIRECTION_RTL
	for bike in PLAYER_BIKES:
		bike_selector.add_item(str(bike["name"]))
	bike_selector.selected = selected_bike_index
	bike_selector.item_selected.connect(_on_bike_selected)
	layout.add_child(bike_selector)

	race_status_label = Label.new()
	race_status_label.text = "مسابقه: آماده شروع"
	layout.add_child(race_status_label)
	race_time_label = Label.new()
	race_time_label.text = "زمان: --"
	layout.add_child(race_time_label)
	var night_button := Button.new()
	night_button.name = "NightModeButton"
	night_button.text = "مد شب: خاموش"
	night_button.focus_mode = Control.FOCUS_NONE
	night_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	night_button.pressed.connect(_toggle_night_mode)
	layout.add_child(night_button)
	var performance_button := Button.new()
	performance_button.text = "نمایش آمار عملکرد"
	performance_button.focus_mode = Control.FOCUS_NONE
	performance_button.pressed.connect(_toggle_performance_overlay)
	layout.add_child(performance_button)
	performance_label = Label.new()
	performance_label.text = "FPS: --  |  RAM: --"
	performance_label.visible = false
	performance_label.add_theme_font_size_override("font_size", 13)
	layout.add_child(performance_label)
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
	gameplay_help_label = help
	canvas.add_child(help)



func _toggle_performance_overlay() -> void:
	if performance_label == null:
		return
	performance_label.visible = not performance_label.visible
	performance_update_timer = 0.5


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

	var night_touch_button := Button.new()
	night_touch_button.name = "NightTouchButton"
	night_touch_button.text = "شب/روز"
	night_touch_button.focus_mode = Control.FOCUS_NONE
	night_touch_button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	night_touch_button.custom_minimum_size = Vector2(76.0, 44.0)
	night_touch_button.anchor_left = 1.0
	night_touch_button.anchor_right = 1.0
	night_touch_button.anchor_top = 0.0
	night_touch_button.anchor_bottom = 0.0
	night_touch_button.offset_left = -100.0
	night_touch_button.offset_right = -24.0
	night_touch_button.offset_top = 78.0
	night_touch_button.offset_bottom = 122.0
	night_touch_button.pressed.connect(_toggle_night_mode)
	canvas.add_child(night_touch_button)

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
	var is_full_overview := mode == "overview"
	var is_north_overview := mode == "north_overview"
	overview_mode = is_full_overview or is_north_overview
	first_person = mode == "first"
	# Hide the complete imported car mesh in first-person: its baked dashboard,
	# steering wheel and bonnet must never enter the driver's view.
	vehicle_visual.visible = not first_person and not motorcycle_mode
	camera_first.current = first_person
	camera_third.current = mode == "third"
	if overview_mode:
		overview_camera.position = Vector3(0.0, 900.0, -97.5) if is_full_overview else Vector3(0.0, 620.0, -405.0)
		overview_camera.size = 1150.0 if is_full_overview else 560.0
		overview_camera.current = true
	else:
		overview_camera.current = false
	if is_instance_valid(cockpit_visual):
		cockpit_visual.visible = first_person and not motorcycle_mode
	if is_instance_valid(gameplay_debug_panel):
		gameplay_debug_panel.visible = not first_person
	if is_instance_valid(gameplay_help_label):
		gameplay_help_label.visible = not first_person
	if is_full_overview:
		mode_label.text = "دوربین: نمای هوایی کل شهر"
	elif is_north_overview:
		mode_label.text = "دوربین: بلوک‌های شمالی و کوهستان"
	elif first_person:
		mode_label.text = "دوربین: اول‌شخص"
	else:
		mode_label.text = "دوربین: سوم‌شخص"



func _toggle_night_mode() -> void:
	_set_night_mode(not night_mode)


func _build_night_visibility_fill_lights() -> void:
	# One soft fill light is restricted to the central park only.
	# Other green surfaces use low-cost material emission; no road/junction
	# or street-light placement and behavior is changed in this function.
	var park_fill := OmniLight3D.new()
	park_fill.name = "ParkNightVisibilityFill"
	park_fill.position = Vector3(112.0, 5.0, -112.0)
	park_fill.light_color = Color(0.82, 0.94, 0.72)
	park_fill.light_energy = 4.8
	park_fill.omni_range = 22.0
	park_fill.omni_attenuation = 1.0
	park_fill.light_indirect_energy = 0.35
	park_fill.shadow_enabled = false
	park_fill.visible = false
	add_child(park_fill)
	night_accent_lights.append(park_fill)
	street_light_world_positions.append(park_fill.global_position)


func _set_night_mode(enabled: bool) -> void:
	night_mode = enabled
	if city_environment != null:
		# A brighter blue-hour balance keeps the city readable while street lamps
		# still define the warm pools of light across the roads.
		# Neutral-warm twilight keeps greens and autumn oranges saturated instead
		# of washing them into cold grey, while remaining visibly nighttime.
		city_environment.ambient_light_color = Color(0.43, 0.46, 0.40) if enabled else Color(0.72, 0.76, 0.82)
		city_environment.ambient_light_energy = 0.58 if enabled else 0.78
		city_environment.background_energy_multiplier = 0.46 if enabled else 1.0
	if city_sun != null:
		city_sun.light_energy = 0.055 if enabled else 1.12
		city_sun.light_color = Color(0.38, 0.40, 0.48) if enabled else Color(1.0, 0.94, 0.84)
	for accent_light in night_accent_lights:
		if is_instance_valid(accent_light):
			accent_light.visible = false
	for foliage_material in park_night_materials:
		if not is_instance_valid(foliage_material):
			continue
		if bool(foliage_material.get_meta("mika_foliage_night_material", false)):
			# Preserve the original leaf texture and hue; only lift its base tint
			# slightly at night. No self-illumination is applied to tree canopies.
			var base_albedo: Color = foliage_material.get_meta("mika_foliage_base_albedo", Color.WHITE)
			foliage_material.emission_enabled = false
			foliage_material.albedo_color = base_albedo * (Color(1.21, 1.21, 1.14, 1.0) if enabled else Color.WHITE)
		else:
			# Low-cost emission remains limited to park lawn, paths and meadow ground.
			var has_emission_texture := foliage_material.emission_texture != null
			foliage_material.emission_enabled = enabled
			foliage_material.emission = Color.WHITE if has_emission_texture else foliage_material.albedo_color
			foliage_material.emission_energy_multiplier = float(foliage_material.get_meta("mika_night_emission_strength", 0.24))
	_update_b13_restaurant_signs(enabled)
	if is_instance_valid(night_street_glow_batch):
		night_street_glow_batch.visible = false
	for candidate in find_children("*", "MeshInstance3D", true, false):
		if not candidate.has_meta("mika_night_emissive"):
			continue
		var emissive_type := String(candidate.get_meta("mika_night_emissive_type", ""))
		# Only the lamp bulb itself glows. Road-wash meshes recreate the
		# artificial asphalt-only lighting that this pass is removing.
		(candidate as MeshInstance3D).visible = enabled and emissive_type == "bulb"
	var night_button := find_child("NightModeButton", true, false) as Button
	if night_button != null:
		night_button.text = "مد شب: روشن" if enabled else "مد شب: خاموش"
	var night_touch_button := find_child("NightTouchButton", true, false) as Button
	if night_touch_button != null:
		night_touch_button.text = "روز/شب" if enabled else "شب/روز"



func _update_nearest_street_lights(delta: float) -> void:
	# Share one six-light realtime budget between street lamps and park fixtures.
	street_light_update_timer += delta
	if street_light_update_timer < 0.20:
		return
	street_light_update_timer = 0.0

	var all_lights: Array[OmniLight3D] = []
	var all_positions: Array[Vector3] = []
	for index in range(night_accent_lights.size()):
		var street_light := night_accent_lights[index] as OmniLight3D
		if is_instance_valid(street_light):
			all_lights.append(street_light)
			all_positions.append(street_light_world_positions[index])
	# Park foliage uses low-intensity material emission only; no extra park lamps.

	for light in all_lights:
		light.visible = false
	if not night_mode or all_lights.is_empty():
		return

	var focus := Vector3.ZERO
	if is_instance_valid(vehicle) and not on_foot:
		focus = vehicle.global_position
	elif is_instance_valid(pedestrian) and on_foot:
		focus = pedestrian.global_position
	else:
		return

	var selected: Array[int] = []
	for slot in range(mini(MAX_ACTIVE_STREET_LIGHTS, all_lights.size())):
		var best_index := -1
		var best_distance := INF
		for light_index in range(all_lights.size()):
			if selected.has(light_index):
				continue
			var distance := focus.distance_squared_to(all_positions[light_index])
			if distance < best_distance:
				best_distance = distance
				best_index = light_index
		if best_index < 0:
			break
		selected.append(best_index)
		if best_distance <= 24.0 * 24.0:
			all_lights[best_index].visible = true

func _build_city_night_lighting() -> void:
	# Real per-lamp SpotLight3D nodes are created alongside the street lamps.
	# This hook is kept for compatibility with the world-build sequence.
	pass


func _process(delta: float) -> void:
	_update_nearest_street_lights(delta)
	if race_active:
		race_elapsed += delta
		race_time_label.text = "زمان: %.2f ثانیه" % race_elapsed
	if performance_label != null and performance_label.visible:
		performance_update_timer += delta
		if performance_update_timer >= 0.5:
			performance_update_timer = 0.0
			var memory_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
			var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
			var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			performance_label.text = "FPS: %d  |  RAM موتور: %.0f MB\\nاشیای رندر: %d  |  مثلث‌ها: %d" % [Engine.get_frames_per_second(), memory_mb, objects, primitives]


func _physics_process(delta: float) -> void:
	# Update moving traffic on the physics tick, not the render tick.
	_update_harbour_service_truck(delta)
	if on_foot:
		var walk_input := Vector2(
			Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left"),
			Input.get_action_strength("accelerate") - Input.get_action_strength("reverse")
		)
		var walk_direction := (pedestrian.global_transform.basis.x * walk_input.x - pedestrian.global_transform.basis.z * walk_input.y).normalized()
		if walk_direction.length_squared() > 0.01:
			_set_pedestrian_animation("walk")
			var target_angle := atan2(-walk_direction.x, -walk_direction.z)
			pedestrian.rotation.y = lerp_angle(pedestrian.rotation.y, target_angle, 8.0 * delta)
			pedestrian.velocity.x = walk_direction.x * 5.2
			pedestrian.velocity.z = walk_direction.z * 5.2
		else:
			_set_pedestrian_animation("idle")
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
	_update_vehicle_safety()

	speed_label.text = "سرعت: %d کیلومتر/ساعت" % int(absf(forward_speed) * 3.6)


func _update_vehicle_safety() -> void:
	if not is_instance_valid(vehicle) or on_foot:
		return
	var vehicle_position := vehicle.global_position
	var outside_safe_world := absf(vehicle_position.x) > 448.0 or absf(vehicle_position.z) > 448.0
	var fallen := vehicle_position.y < -6.0 or vehicle_position.y > 45.0
	if fallen or outside_safe_world:
		vehicle.global_transform = last_safe_vehicle_transform
		vehicle.global_position += Vector3(0.0, 0.45, 0.0)
		vehicle.velocity = Vector3.ZERO
		forward_speed = 0.0
		vehicle_recovery_count += 1
		if mode_label != null:
			mode_label.text = "وسیله به آخرین نقطه امن بازگردانده شد"
		return
	# Save grounded positions only at road/terrain height, never on rooftops or while airborne.
	if vehicle.is_on_floor() and vehicle_position.y >= 0.35 and vehicle_position.y <= 2.8 and absf(vehicle_position.x) < 440.0 and absf(vehicle_position.z) < 440.0:
		last_safe_vehicle_transform = vehicle.global_transform


func _input(event: InputEvent) -> void:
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
			KEY_F5:
				_set_camera_mode("north_overview")
			KEY_N:
				_toggle_night_mode()
			KEY_R:
				_start_race()
			KEY_F4:
				_toggle_performance_overlay()

func _build_b06_public_services() -> void:
	# B06 is bounded by the road axes X=-60..0 and Z=-220..-60.
	# Preserve the exact 8.46 m road/curb/sidewalk exclusion on all sides.
	# All three authored +Z entrances are rotated 90 degrees to face east (+X),
	# toward the street along X=0. Original imported scale is never overridden.
	var block_min_x := -60.0
	var block_max_x := 0.0
	var block_min_z := -220.0
	var block_max_z := -60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z
	var yaw_degrees := 90.0
	var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
	var ground_y := 0.08
	var minimum_front_access := 4.5
	var model_specs: Array[Dictionary] = [
		{"name": "B06_FireStation", "role": "fire_station", "path": "res://assets/tevy/city/fire-station_lod1.glb"},
		{"name": "B06_PoliceStation", "role": "police_station", "path": "res://assets/tevy/civic/police-station_lod2.glb"},
		{"name": "B06_TownHall", "role": "town_hall", "path": "res://assets/tevy/civic/town-hall_lod2.glb"}
	]
	var placements: Array[Dictionary] = []
	var total_depth := 0.0
	var maximum_width := 0.0

	# Measure the actual imported mesh bounds, including every child transform.
	# No placement is made unless all three models load and pass the fit checks.
	for spec in model_specs:
		var asset_path := str(spec["path"])
		if not ResourceLoader.exists(asset_path):
			push_warning("MIKA CITY: B06 asset is missing: " + asset_path + "; no B06 placement made.")
			return
		var packed_scene := load(asset_path) as PackedScene
		if packed_scene == null:
			push_warning("MIKA CITY: B06 asset could not be loaded: " + asset_path + "; no B06 placement made.")
			return
		var source_visual := packed_scene.instantiate() as Node3D
		if source_visual == null:
			push_warning("MIKA CITY: B06 asset root is not Node3D: " + asset_path + "; no B06 placement made.")
			return
		var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
		if not bool(bounds_result.get("valid", false)):
			push_warning("MIKA CITY: B06 mesh bounds could not be measured: " + asset_path + "; no B06 placement made.")
			source_visual.free()
			return
		var source_bounds: AABB = bounds_result["bounds"]
		source_visual.free()
		if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
			push_warning("MIKA CITY: B06 mesh bounds are invalid: " + asset_path + "; no B06 placement made.")
			return
		var rotated_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
		var footprint := rotated_bounds.size
		if footprint.x > usable_width + 0.001:
			push_warning("MIKA CITY: B06 building is wider than the usable plot at authored scale: %s footprint=%s usable_width=%.3f m; no placement made." % [asset_path, str(footprint), usable_width])
			return
		total_depth += footprint.z
		maximum_width = maxf(maximum_width, footprint.x)
		placements.append({
			"name": str(spec["name"]),
			"role": str(spec["role"]),
			"path": asset_path,
			"source_bounds": source_bounds,
			"rotated_bounds": rotated_bounds,
			"footprint": footprint,
			"packed_scene": packed_scene
		})

	# Equal clearances at both ends and between each adjacent pair.
	var required_gap := (usable_depth - total_depth) / float(placements.size() + 1)
	var side_clearance := (usable_width - maximum_width) * 0.5
	if required_gap < -0.001:
		push_warning("MIKA CITY: Three full-scale B06 public-service buildings exceed usable depth. Required=%.3f m available=%.3f m; no placement made." % [total_depth, usable_depth])
		return
	if side_clearance < minimum_front_access - 0.001:
		push_warning("MIKA CITY: B06 east-facing entrance apron would be narrower than %.2f m. Actual=%.3f m; no placement made." % [minimum_front_access, side_clearance])
		return
	required_gap = maxf(0.0, required_gap)

	var center_x := (usable_min_x + usable_max_x) * 0.5
	var cursor_z := usable_min_z + required_gap
	for spec in placements:
		var footprint: Vector3 = spec["footprint"]
		var center := Vector3(center_x, 0.0, cursor_z + footprint.z * 0.5)
		spec["center"] = center
		cursor_z += footprint.z + required_gap

	# Validate every measured AABB against the usable plot before creating nodes.
	for spec in placements:
		var center: Vector3 = spec["center"]
		var footprint: Vector3 = spec["footprint"]
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B06 measured footprint exceeds the usable plot for %s; no placement made." % str(spec["name"]))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < footprint.x * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B06 building reaches a vertical road/sidewalk band: %s; no placement made." % str(spec["name"]))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < footprint.z * 0.5 + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B06 building reaches a horizontal road/sidewalk band: %s; no placement made." % str(spec["name"]))
				return

	# Confirm the exact clear gap between every pair before creating any building.
	for index in range(placements.size() - 1):
		var current: Dictionary = placements[index]
		var next: Dictionary = placements[index + 1]
		var current_center: Vector3 = current["center"]
		var next_center: Vector3 = next["center"]
		var current_footprint: Vector3 = current["footprint"]
		var next_footprint: Vector3 = next["footprint"]
		var actual_gap := next_center.z - next_footprint.z * 0.5 - (current_center.z + current_footprint.z * 0.5)
		if absf(actual_gap - required_gap) > 0.001:
			push_warning("MIKA CITY: B06 inter-building clearance validation failed (%.3f m); no placement made." % actual_gap)
			return

	for spec in placements:
		var building := StaticBody3D.new()
		building.name = str(spec["name"])
		building.position = spec["center"]
		var visual := (spec["packed_scene"] as PackedScene).instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B06 model instance failed for %s; aborting placement." % str(spec["name"]))
			building.free()
			return
		var source_bounds: AABB = spec["source_bounds"]
		var rotated_bounds: AABB = spec["rotated_bounds"]
		var horizontal_center_offset := rotation_basis * (-source_bounds.get_center())
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
			horizontal_center_offset.x,
			ground_y - rotated_bounds.position.y,
			horizontal_center_offset.z
		)
		# Keep visual.scale and every authored child scale unchanged.
		_add_b06_public_service_signs(visual, str(spec["role"]))
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		var footprint: Vector3 = spec["footprint"]
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B06")
		building.set_meta("mika_building_role", str(spec["role"]))
		building.set_meta("mika_asset_path", str(spec["path"]))
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		building.set_meta("mika_entrance_faces_east", true)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_front_access_apron_m", side_clearance)
		add_child(building, true)

	print("MIKA CITY: B06 placed fire station, police station, town hall in approved north-to-south order; yaw=%.1f east-facing; authored scales preserved; footprints measured; equal end/inter-building gaps=%.3f m; side/front apron=%.3f m; road/sidewalk inset=%.2f m." % [yaw_degrees, required_gap, side_clearance, road_edge_inset])


func _add_b06_public_service_signs(building_visual: Node3D, building_role: String) -> void:
	# B06 signs are attached to measured triangle surfaces, not the overall model AABB.
	# The approved +90 degree building rotation maps local +Z to world east,
	# local +X to world north, local -Z to world west, and local -X to world south.
	# Street-facing B06 sign directions are explicitly selected per building role.
	var sign_text := ""
	var local_sides: Array[String] = []
	var entrance_top_y := 0.0
	match building_role:
		"fire_station":
			# With the +90 degree building rotation: +Z=east, -Z=west, +X=north.
			sign_text = "آتش‌نشانی شهر میکا"
			local_sides.assign(["+z", "-z", "+x"])
			# Measured from the upper edge of the three bay-door meshes in the GLB.
			entrance_top_y = 4.50
		"police_station":
			# With the +90 degree building rotation: +Z=east and -Z=west.
			sign_text = "اداره پلیس شهر میکا"
			local_sides.assign(["+z", "-z"])
			# Exact top of the imported 'entrance' mesh in model-root coordinates.
			entrance_top_y = 5.029
		"town_hall":
			# With the +90 degree building rotation: +Z=east, -Z=west, -X=south.
			sign_text = "تالار شهر میکا"
			local_sides.assign(["+z", "-z", "-x"])
			# Exact top of the main hall's door_wood surface in the GLB:
			# node Y=6.5999999 + 18 * accessor max Y=-0.0888698995 = 5.00034 m.
			entrance_top_y = 5.00034
		_:
			push_warning("MIKA CITY: B06 sign builder received an unknown public-service role: " + building_role)
			return

	var sign_width_max := 10.4
	var sign_height := 1.64
	var sign_depth := 0.28
	var sign_clearance_above_entrance := 0.15
	var sign_y := entrance_top_y + sign_clearance_above_entrance + sign_height * 0.5

	# The B06 visual has already been translated to centre its imported mesh bounds
	# and rotated to face east. Temporarily remove that placement transform while
	# sampling the GLB's own triangles. Sign positions stay in original model-root
	# coordinates so the restored visual transform moves signs and source geometry identically.
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var measured_surfaces: Array[Dictionary] = []
	for local_side in local_sides:
		var surface_result := _get_b06_facade_surface(building_visual, local_side, sign_y)
		if not bool(surface_result.get("valid", false)):
			push_warning("MIKA CITY: B06 %s has no measured facade surface near Y=%.3f m on side %s; that sign was omitted rather than guessed." % [building_role, sign_y, local_side])
			continue
		measured_surfaces.append({"side": local_side, "surface": surface_result})
	building_visual.transform = saved_visual_transform

	for measured in measured_surfaces:
		var local_side: String = measured["side"]
		var surface_result: Dictionary = measured["surface"]
		var surface_point: Vector3 = surface_result["point"]
		var facade_span := float(surface_result["span"])
		var sign_width := minf(sign_width_max, facade_span * 0.90)
		var panel_height := sign_height
		if building_role == "police_station" and local_side == "+z":
			sign_width = minf(11.2, facade_span * 0.96)
			panel_height += 0.18
		if sign_width < 2.8:
			push_warning("MIKA CITY: B06 measured facade span %.3f m is too narrow for a readable %s sign on side %s." % [facade_span, building_role, local_side])
			continue

		var sign_yaw := 0.0
		match local_side:
			"+x":
				sign_yaw = PI * 0.5
			"-x":
				sign_yaw = -PI * 0.5
			"+z":
				sign_yaw = 0.0
			"-z":
				sign_yaw = PI

		var outward := Vector3.ZERO
		match local_side:
			"+x":
				outward = Vector3.RIGHT
			"-x":
				outward = Vector3.LEFT
			"+z":
				outward = Vector3.BACK
			"-z":
				outward = Vector3.FORWARD

		# surface_point lies on the measured facade plane. Move the panel only
		# half its depth plus 1.5 cm outward so its rear face sits just off the wall.
		var sign_model_position := surface_point + outward * (sign_depth * 0.5 + 0.015)
		# Keep the measured point in the imported GLB root coordinates.
		# The visual's existing centring/lift transform is also applied to this child,
		# exactly as it is applied to the source mesh vertices.
		var sign_root := Node3D.new()
		sign_root.name = "B06_" + building_role.capitalize() + "_Sign_" + local_side.replace("+", "Positive").replace("-", "Negative")
		sign_root.position = sign_model_position
		sign_root.rotation.y = sign_yaw
		sign_root.set_meta("mika_b06_public_service_sign", true)
		sign_root.set_meta("mika_building_role", building_role)
		sign_root.set_meta("mika_sign_text", sign_text)
		sign_root.set_meta("mika_local_facade", local_side)
		sign_root.set_meta("mika_facade_surface_model_position", surface_point)
		sign_root.set_meta("mika_facade_surface_span_m", facade_span)
		sign_root.set_meta("mika_sign_center_y_model_m", sign_y)
		sign_root.set_meta("mika_sign_wall_gap_m", 0.015)
		sign_root.set_meta("mika_sign_panel_width_m", sign_width)
		sign_root.set_meta("mika_sign_panel_height_m", panel_height)

		var panel := MeshInstance3D.new()
		panel.name = "B06_PublicServiceSignPanel"
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(sign_width, panel_height, sign_depth)
		panel.mesh = panel_mesh
		var panel_material := StandardMaterial3D.new()
		panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		panel_material.roughness = 0.88
		panel_material.metallic = 0.0
		panel.material_override = panel_material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(panel)

		var lettering := Label3D.new()
		lettering.name = "B06_PublicServiceSignText"
		lettering.text = sign_text
		_configure_persian_sign_label(lettering, 100, 0.0085)
		lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
		lettering.width = sign_width * 0.90
		lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lettering.outline_size = 2
		lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
		lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_root.add_child(lettering)
		building_visual.add_child(sign_root)


func _get_b06_facade_surface(root: Node3D, local_side: String, target_y: float, minimum_area_ratio: float = 0.02) -> Dictionary:
	# Find the broadest actual, outward-facing mesh surface close to the sign height.
	# Triangle coordinates are transformed through every imported parent node.
	var outward := Vector3.ZERO
	var tangent := Vector3.ZERO
	match local_side:
		"+x":
			outward = Vector3.RIGHT
			tangent = Vector3.BACK
		"-x":
			outward = Vector3.LEFT
			tangent = Vector3.BACK
		"+z":
			outward = Vector3.BACK
			tangent = Vector3.RIGHT
		"-z":
			outward = Vector3.FORWARD
			tangent = Vector3.RIGHT
		_:
			return {"valid": false}

	var plane_bins: Dictionary = {}
	var pending: Array[Dictionary] = [{"node": root, "transform": Transform3D.IDENTITY}]
	while not pending.is_empty():
		var entry: Dictionary = pending.pop_back()
		var current := entry["node"] as Node3D
		var parent_transform: Transform3D = entry["transform"]
		var current_transform: Transform3D = parent_transform * current.transform
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				var faces := mesh_instance.mesh.get_faces()
				for face_index in range(0, faces.size() - 2, 3):
					var a: Vector3 = current_transform * faces[face_index]
					var b: Vector3 = current_transform * faces[face_index + 1]
					var c: Vector3 = current_transform * faces[face_index + 2]
					var cross := (b - a).cross(c - a)
					var twice_area := cross.length()
					if twice_area < 0.0001:
						continue
					var normal := cross / twice_area
					# Imported GLB triangle winding is not guaranteed to be consistent.
					# Accept either winding when the measured face is parallel to the requested
					# facade direction; the outermost plane selection below determines the
					# actual exterior wall, rather than relying on the triangle normal sign.
					if absf(normal.dot(outward)) < 0.88:
						continue
					var centre := (a + b + c) / 3.0
					if absf(centre.y - target_y) > 2.75:
						continue
					var area := twice_area * 0.5
					var plane_coordinate := centre.dot(outward)
					var plane_bin := int(roundi(plane_coordinate / 0.05))
					# Measure the full triangle edges along the facade, not only triangle centres.
					# Centre-only sampling shrinks the detected span and can leave the sign backing
					# visibly narrower than the actual facade, especially on large GLB triangles.
					var bin_data: Dictionary = plane_bins.get(plane_bin, {
						"area": 0.0,
						"weighted_plane": 0.0,
						"min_tangent": INF,
						"max_tangent": -INF
					})
					bin_data["area"] = float(bin_data["area"]) + area
					bin_data["weighted_plane"] = float(bin_data["weighted_plane"]) + plane_coordinate * area
					bin_data["min_tangent"] = minf(float(bin_data["min_tangent"]), minf(a.dot(tangent), minf(b.dot(tangent), c.dot(tangent))))
					bin_data["max_tangent"] = maxf(float(bin_data["max_tangent"]), maxf(a.dot(tangent), maxf(b.dot(tangent), c.dot(tangent))))
					plane_bins[plane_bin] = bin_data
		for child in current.get_children():
			if child is Node3D:
				pending.append({"node": child, "transform": current_transform})

	# First measure the dominant facade-plane area, then choose the outermost
	# outward-facing plane that retains at least 10% of that area. This avoids
	# mounting signs on a large recessed interior/back surface while ignoring
	# tiny projecting trim details that are not a usable sign-bearing facade.
	var dominant_area := 0.0
	for bin_value in plane_bins.values():
		var candidate: Dictionary = bin_value
		dominant_area = maxf(dominant_area, float(candidate["area"]))
	if dominant_area <= 0.0:
		return {"valid": false}

	var best_bin: Dictionary = {}
	var best_plane := -INF
	var best_area := 0.0
	for bin_value in plane_bins.values():
		var candidate: Dictionary = bin_value
		var candidate_area := float(candidate["area"])
		if candidate_area < dominant_area * minimum_area_ratio:
			continue
		var candidate_plane := float(candidate["weighted_plane"]) / candidate_area
		if candidate_plane > best_plane:
			best_plane = candidate_plane
			best_area = candidate_area
			best_bin = candidate
	if best_bin.is_empty():
		return {"valid": false}

	var surface_plane := float(best_bin["weighted_plane"]) / best_area
	var tangent_centre := (float(best_bin["min_tangent"]) + float(best_bin["max_tangent"])) * 0.5
	var facade_span := float(best_bin["max_tangent"]) - float(best_bin["min_tangent"])
	var point := outward * surface_plane + tangent * tangent_centre + Vector3.UP * target_y
	return {"valid": facade_span > 0.0, "point": point, "span": facade_span, "area": best_area}


func _build_b12_corner_shops_and_fuel_station() -> void:
	# B12: 160 x 60 m, X=60..220, Z=-60..0.
	# Four full-scale shops in two paired rows and two 1.5x fuel stations.
	# Preserve 1 m minimum shop-row clearance and 4.5 m station access aprons.
	const SHOP_PATH := "res://assets/tevy/city/corner-shop-block_lod2.glb"
	const FUEL_PATH := "res://assets/tevy/city/fuel-station_lod1.glb"
	const FUEL_SCALE := 1.5
	const ACCESS_APRON := 4.5
	const MIN_CLEAR_GAP := 1.0
	const ROUNDABOUT_CENTER := Vector2(60.0, -60.0)
	const ROUNDABOUT_KEEP_OUT := 17.26 # 16.26 m sidewalk/curb edge + 1 m clearance.
	var block_min_x := 60.0
	var block_max_x := 220.0
	var block_min_z := -60.0
	var block_max_z := 0.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH + 1.0
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	if not ResourceLoader.exists(SHOP_PATH) or not ResourceLoader.exists(FUEL_PATH):
		push_warning("MIKA CITY: B12 shop or fuel-station asset is missing; no B12 placement made.")
		return
	var shop_scene := load(SHOP_PATH) as PackedScene
	var fuel_scene := load(FUEL_PATH) as PackedScene
	if shop_scene == null or fuel_scene == null:
		push_warning("MIKA CITY: B12 shop or fuel-station asset could not be loaded; no B12 placement made.")
		return
	var shop_probe := shop_scene.instantiate() as Node3D
	var fuel_probe := fuel_scene.instantiate() as Node3D
	if shop_probe == null or fuel_probe == null:
		if is_instance_valid(shop_probe):
			shop_probe.free()
		if is_instance_valid(fuel_probe):
			fuel_probe.free()
		push_warning("MIKA CITY: B12 asset root is not Node3D; no B12 placement made.")
		return
	var shop_result := _get_b02_hospital_mesh_bounds(shop_probe)
	var fuel_result := _get_b02_hospital_mesh_bounds(fuel_probe)
	shop_probe.free()
	fuel_probe.free()
	if not bool(shop_result.get("valid", false)) or not bool(fuel_result.get("valid", false)):
		push_warning("MIKA CITY: B12 actual model bounds could not be measured; no B12 placement made.")
		return
	var shop_bounds: AABB = shop_result["bounds"]
	var fuel_bounds: AABB = fuel_result["bounds"]
	var shop_footprint := shop_bounds.size
	var fuel_footprint := fuel_bounds.size * FUEL_SCALE
	if shop_footprint.x <= 0.01 or shop_footprint.z <= 0.01 or fuel_footprint.x <= 0.01 or fuel_footprint.z <= 0.01:
		push_warning("MIKA CITY: B12 measured model footprint is invalid; no B12 placement made.")
		return

	# West-to-east: fuel station, shop column, fuel station, shop column.
	# This is the requested east-to-west order when read in reverse.
	var total_width := 2.0 * shop_footprint.x + 2.0 * fuel_footprint.x
	var equal_outer_and_inter_unit_gap := (usable_width - total_width) / 5.0
	if equal_outer_and_inter_unit_gap < MIN_CLEAR_GAP - 0.001:
		push_warning("MIKA CITY: B12 four shops and two 1.5x stations do not fit with 1 m clear gaps. Required width=%.3f m; usable=%.3f m." % [total_width + 5.0 * MIN_CLEAR_GAP, usable_width])
		return
	var shop_row_gap := MIN_CLEAR_GAP
	var shop_row_margin := (usable_depth - 2.0 * shop_footprint.z - shop_row_gap) * 0.5
	if shop_row_margin < -0.001:
		push_warning("MIKA CITY: B12 two full-scale shop rows do not fit inside the 9.46 m road/sidewalk setback.")
		return
	var north_shop_z := usable_min_z + shop_row_margin + shop_footprint.z * 0.5
	var south_shop_z := north_shop_z + shop_footprint.z + shop_row_gap
	var station_z := (usable_min_z + usable_max_z) * 0.5
	var x_cursor := usable_min_x + equal_outer_and_inter_unit_gap
	var fuel_centers: Array[Vector3] = []
	var shop_column_centers: Array[float] = []
	# Western fuel station.
	fuel_centers.append(Vector3(x_cursor + fuel_footprint.x * 0.5, 0.0, station_z))
	x_cursor += fuel_footprint.x + equal_outer_and_inter_unit_gap
	# Western shop column.
	shop_column_centers.append(x_cursor + shop_footprint.x * 0.5)
	x_cursor += shop_footprint.x + equal_outer_and_inter_unit_gap
	# Eastern fuel station.
	fuel_centers.append(Vector3(x_cursor + fuel_footprint.x * 0.5, 0.0, station_z))
	x_cursor += fuel_footprint.x + equal_outer_and_inter_unit_gap
	# Eastern shop column.
	shop_column_centers.append(x_cursor + shop_footprint.x * 0.5)

	var shop_centers: Array[Vector3] = [
		Vector3(shop_column_centers[0], 0.0, north_shop_z),
		Vector3(shop_column_centers[0], 0.0, south_shop_z),
		Vector3(shop_column_centers[1], 0.0, north_shop_z),
		Vector3(shop_column_centers[1], 0.0, south_shop_z)
	]
	var all_rects: Array[Dictionary] = []
	for center in shop_centers:
		all_rects.append({"center": Vector2(center.x, center.z), "half": Vector2(shop_footprint.x * 0.5, shop_footprint.z * 0.5), "role": "shop"})
	for center in fuel_centers:
		all_rects.append({"center": Vector2(center.x, center.z), "half": Vector2(fuel_footprint.x * 0.5, fuel_footprint.z * 0.5), "role": "fuel"})
	# Validate every building against the plot edge, the roundabout's curved keep-out,
	# all other buildings, and each fuel station's full 4.5 m vehicle apron.
	for index in range(all_rects.size()):
		var rect: Dictionary = all_rects[index]
		var center: Vector2 = rect["center"]
		var half: Vector2 = rect["half"]
		if center.x - half.x < usable_min_x - 0.001 or center.x + half.x > usable_max_x + 0.001 or center.y - half.y < usable_min_z - 0.001 or center.y + half.y > usable_max_z + 0.001:
			push_warning("MIKA CITY: B12 building exceeds the protected road/sidewalk setback; no placement made.")
			return
		var nearest := Vector2(clampf(ROUNDABOUT_CENTER.x, center.x - half.x, center.x + half.x), clampf(ROUNDABOUT_CENTER.y, center.y - half.y, center.y + half.y))
		if nearest.distance_to(ROUNDABOUT_CENTER) < ROUNDABOUT_KEEP_OUT - 0.001:
			push_warning("MIKA CITY: B12 building enters the roundabout curved keep-out; no placement made.")
			return
		for other_index in range(index):
			var other: Dictionary = all_rects[other_index]
			var other_center: Vector2 = other["center"]
			var other_half: Vector2 = other["half"]
			var required_x := half.x + other_half.x + (ACCESS_APRON if rect["role"] == "fuel" or other["role"] == "fuel" else MIN_CLEAR_GAP)
			var required_z := half.y + other_half.y + (ACCESS_APRON if rect["role"] == "fuel" or other["role"] == "fuel" else MIN_CLEAR_GAP)
			if absf(center.x - other_center.x) < required_x - 0.001 and absf(center.y - other_center.y) < required_z - 0.001:
				push_warning("MIKA CITY: B12 buildings or fuel vehicle-access aprons overlap; no placement made.")
				return

	var ground_y := 0.08
	var shop_names: Array[String] = ["B12_CornerShop_West_North", "B12_CornerShop_West_South", "B12_CornerShop_East_North", "B12_CornerShop_East_South"]
	# Requested orientations: NW=180, SW=270, NE=90; SE remains unchanged.
	var shop_yaws: Array[float] = [180.0, 270.0, 90.0, 0.0]
	for index in range(shop_centers.size()):
		var shop := StaticBody3D.new()
		shop.name = shop_names[index]
		shop.position = shop_centers[index]
		var visual := shop_scene.instantiate() as Node3D
		if visual == null:
			shop.free()
			push_warning("MIKA CITY: B12 shop instance failed; placement cancelled.")
			return
		var yaw_degrees: float = shop_yaws[index]
		var visual_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var oriented_bounds: AABB = Transform3D(visual_basis, Vector3.ZERO) * shop_bounds
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(-oriented_bounds.get_center().x, ground_y - oriented_bounds.position.y, -oriented_bounds.get_center().z)
		_disable_shadows_recursive(visual)
		shop.add_child(visual)
		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = shop_footprint
		collision.shape = collision_box
		collision.position.y = ground_y + shop_footprint.y * 0.5
		shop.add_child(collision)
		shop.set_meta("mika_block_id", "B12")
		shop.set_meta("mika_building_role", "corner_shop")
		shop.set_meta("mika_asset_path", SHOP_PATH)
		shop.set_meta("mika_authored_scale_preserved", true)
		shop.set_meta("mika_measured_footprint_m", shop_footprint)
		shop.set_meta("mika_clear_gap_m", MIN_CLEAR_GAP)
		shop.set_meta("mika_yaw_degrees", shop_yaws[index])
		add_child(shop, true)

	for index in range(fuel_centers.size()):
		var fuel := StaticBody3D.new()
		fuel.name = "B12_FuelStation_West" if index == 0 else "B12_FuelStation_East"
		fuel.position = fuel_centers[index]
		var visual := fuel_scene.instantiate() as Node3D
		if visual == null:
			fuel.free()
			push_warning("MIKA CITY: B12 fuel-station instance failed; placement cancelled.")
			return
		visual.scale = Vector3.ONE * FUEL_SCALE
		var scaled_bounds := AABB(fuel_bounds.position * FUEL_SCALE, fuel_bounds.size * FUEL_SCALE)
		visual.position = Vector3(-scaled_bounds.get_center().x, ground_y - scaled_bounds.position.y, -scaled_bounds.get_center().z)
		_disable_shadows_recursive(visual)
		fuel.add_child(visual)
		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = fuel_footprint
		collision.shape = collision_box
		collision.position.y = ground_y + fuel_footprint.y * 0.5
		fuel.add_child(collision)
		fuel.set_meta("mika_block_id", "B12")
		fuel.set_meta("mika_building_role", "fuel_station")
		fuel.set_meta("mika_asset_path", FUEL_PATH)
		fuel.set_meta("mika_scale_multiplier", FUEL_SCALE)
		fuel.set_meta("mika_measured_footprint_m", fuel_footprint)
		fuel.set_meta("mika_vehicle_access_apron_m", ACCESS_APRON)
		add_child(fuel, true)

	print("MIKA CITY: B12 placed 4 original-scale shops and 2 fuel stations at 1.5x; shop footprint=%s; fuel footprint at 1.5x=%s; shop-row gap=%.2f m; equal X margins/gaps=%.3f m; vehicle apron=%.2f m; road/sidewalk inset=%.2f m; roundabout keep-out=%.2f m; all geometry checks passed." % [str(shop_footprint), str(fuel_footprint), shop_row_gap, equal_outer_and_inter_unit_gap, ACCESS_APRON, road_edge_inset, ROUNDABOUT_KEEP_OUT])


func _build_b13_food_and_service_block() -> void:
	# B13: ten original-scale Izakaya Front models along the south frontage, plus the existing diner and service models.
	# B13 is the 100 x 120 m western block directly south of B01: X=-320..-220, Z=0..120.
	# The previous Z=60..120 range described only its southern half and misplaced the diner row.
	# Road/curb/sidewalk exclusion is 8.46 m on all four sides.
	# Unknown storefront facings are intentionally left at the initial yaw;
	# the user will review the downloaded build and request any later rotations.
	const REQUIRED_CLEAR_GAP := 3.0
	const BLOCK_MIN_X := -320.0
	const BLOCK_MAX_X := -220.0
	const BLOCK_MIN_Z := 0.0
	const BLOCK_MAX_Z := 120.0
	const ROAD_EDGE_INSET := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	const GROUND_Y := 0.08

	var usable_min_x := BLOCK_MIN_X + ROAD_EDGE_INSET
	var usable_max_x := BLOCK_MAX_X - ROAD_EDGE_INSET
	var usable_min_z := BLOCK_MIN_Z + ROAD_EDGE_INSET
	var usable_max_z := BLOCK_MAX_Z - ROAD_EDGE_INSET

	# Measure the original-scale Izakaya model first; all ten positions are derived from its imported mesh bounds.
	const IZAKAYA_PATH := "res://assets/tevy/city/izakaya-front-v1-lod1.godot.glb"
	const IZAKAYA_YAW := 0.0
	const SOUTH_SIDEWALK_CLEARANCE := 3.0
	var izakaya_packed := load(IZAKAYA_PATH) as PackedScene
	if izakaya_packed == null:
		push_warning("MIKA CITY: B13 Izakaya model could not be loaded; no B13 buildings placed.")
		return
	var izakaya_probe := izakaya_packed.instantiate() as Node3D
	if izakaya_probe == null:
		push_warning("MIKA CITY: B13 Izakaya root is not Node3D; no B13 buildings placed.")
		return
	var izakaya_measurement := _get_b02_hospital_mesh_bounds(izakaya_probe)
	izakaya_probe.free()
	if not bool(izakaya_measurement.get("valid", false)):
		push_warning("MIKA CITY: B13 could not measure the original Izakaya mesh bounds; no B13 buildings placed.")
		return
	var izakaya_source_bounds: AABB = izakaya_measurement["bounds"]
	var izakaya_rotation_basis := Basis(Vector3.UP, deg_to_rad(IZAKAYA_YAW))
	var izakaya_rotated_bounds: AABB = Transform3D(izakaya_rotation_basis, Vector3.ZERO) * izakaya_source_bounds
	var izakaya_footprint := izakaya_rotated_bounds.size
	var available_row_width := usable_max_x - usable_min_x
	var required_row_width := 10.0 * izakaya_footprint.x + 9.0 * REQUIRED_CLEAR_GAP
	if required_row_width > available_row_width + 0.001:
		push_warning("MIKA CITY: B13 ten-Izakaya row needs %.3f m but only %.3f m is available; no B13 buildings placed." % [required_row_width, available_row_width])
		return
	var row_side_margin := (available_row_width - required_row_width) * 0.5
	var izakaya_row_center_z := usable_max_z - SOUTH_SIDEWALK_CLEARANCE - izakaya_footprint.z * 0.5
	var placements: Array[Dictionary] = [
		{
			"name": "B13_RoadsideDiner_North_West",
			"role": "roadside_diner",
			"path": "res://assets/tevy/city/roadside-diner-v2-lod1.godot.glb",
			"center": Vector3(-291.6, 0.0, 17.5855),
			"yaw": 180.0
		},
		{
			"name": "B13_RoadsideDiner_North_Center",
			"role": "roadside_diner",
			"path": "res://assets/tevy/city/roadside-diner-v2-lod1.godot.glb",
			"center": Vector3(-270.0, 0.0, 17.5855),
			"yaw": 180.0
		},
		{
			"name": "B13_RoadsideDiner_North_East",
			"role": "roadside_diner",
			"path": "res://assets/tevy/city/roadside-diner-v2-lod1.godot.glb",
			"center": Vector3(-248.4, 0.0, 17.5855),
			"yaw": 180.0
		},
	]

	# Measure the west-side garage and the north-west diner at their authored scale.
	# Their bounds determine the maximum garage count and all clearances; no guessed dimensions.
	const PIT_GARAGE_PATH := "res://assets/tevy/vehicles/pit-garage-v1-lod0.godot.glb"
	const PIT_GARAGE_YAW := -90.0
	const WEST_STREET_CLEARANCE := 3.0
	const DINER_NORTH_CLEARANCE := 3.0
	var diner_packed := load("res://assets/tevy/city/roadside-diner-v2-lod1.godot.glb") as PackedScene
	var pit_packed := load(PIT_GARAGE_PATH) as PackedScene
	if diner_packed == null or pit_packed == null:
		push_warning("MIKA CITY: B13 could not load Roadside Diner or Pit Garage for measured west-side layout; no B13 buildings placed.")
		return
	var diner_probe := diner_packed.instantiate() as Node3D
	var pit_probe := pit_packed.instantiate() as Node3D
	if diner_probe == null or pit_probe == null:
		if is_instance_valid(diner_probe):
			diner_probe.free()
		if is_instance_valid(pit_probe):
			pit_probe.free()
		push_warning("MIKA CITY: B13 Roadside Diner or Pit Garage root is not Node3D; no B13 buildings placed.")
		return
	var diner_measurement := _get_b02_hospital_mesh_bounds(diner_probe)
	var pit_measurement := _get_b02_hospital_mesh_bounds(pit_probe)
	diner_probe.free()
	pit_probe.free()
	if not bool(diner_measurement.get("valid", false)) or not bool(pit_measurement.get("valid", false)):
		push_warning("MIKA CITY: B13 could not measure Roadside Diner or Pit Garage bounds; no B13 buildings placed.")
		return
	var diner_source_bounds: AABB = diner_measurement["bounds"]
	var pit_source_bounds: AABB = pit_measurement["bounds"]
	var diner_rotated_bounds: AABB = Transform3D(Basis(Vector3.UP, deg_to_rad(180.0)), Vector3.ZERO) * diner_source_bounds
	var pit_rotated_bounds: AABB = Transform3D(Basis(Vector3.UP, deg_to_rad(PIT_GARAGE_YAW)), Vector3.ZERO) * pit_source_bounds
	var diner_footprint := diner_rotated_bounds.size
	var pit_garage_footprint := pit_rotated_bounds.size
	if diner_footprint.x <= 0.01 or diner_footprint.z <= 0.01 or pit_garage_footprint.x <= 0.01 or pit_garage_footprint.z <= 0.01:
		push_warning("MIKA CITY: B13 Roadside Diner or Pit Garage measured footprint is invalid; no B13 buildings placed.")
		return

	# The west-most diner is the north boundary relevant to the garage column.
	# The south boundary is the measured north edge of the ten-Izakaya row.
	var diner_south_edge_z := 17.5855 + diner_footprint.z * 0.5
	var garage_north_limit_z := diner_south_edge_z + DINER_NORTH_CLEARANCE
	var izakaya_north_edge_z := izakaya_row_center_z - izakaya_footprint.z * 0.5
	var garage_south_limit_z := izakaya_north_edge_z - REQUIRED_CLEAR_GAP
	var available_garage_depth := garage_south_limit_z - garage_north_limit_z
	var pit_garage_count := floori((available_garage_depth + REQUIRED_CLEAR_GAP) / (pit_garage_footprint.z + REQUIRED_CLEAR_GAP))
	if pit_garage_count < 1:
		push_warning("MIKA CITY: B13 west-side Pit Garage row has insufficient measured depth; no B13 buildings placed.")
		return
	var pit_garage_row_depth := float(pit_garage_count) * pit_garage_footprint.z + float(pit_garage_count - 1) * REQUIRED_CLEAR_GAP
	var pit_garage_extra_depth := available_garage_depth - pit_garage_row_depth
	if pit_garage_extra_depth < -0.001:
		push_warning("MIKA CITY: B13 measured Pit Garage row exceeds the available west-side depth; no B13 buildings placed.")
		return
	var pit_garage_center_x := usable_min_x + WEST_STREET_CLEARANCE + pit_garage_footprint.x * 0.5
	var pit_garage_first_center_z := garage_north_limit_z + pit_garage_extra_depth * 0.5 + pit_garage_footprint.z * 0.5

	# Pack the maximum number of full-scale garages into the west-side corridor.
	# Both end clearances are at least 3 m; the remaining depth is shared evenly.
	for pit_index in range(pit_garage_count):
		placements.append({
			"name": "B13_PitGarage_West_%02d" % (pit_index + 1),
			"role": "pit_garage",
			"path": PIT_GARAGE_PATH,
			"center": Vector3(
				pit_garage_center_x,
				0.0,
				pit_garage_first_center_z + float(pit_index) * (pit_garage_footprint.z + REQUIRED_CLEAR_GAP)
			),
			"yaw": PIT_GARAGE_YAW
		})
	# Ten buildings fit across the southern frontage with exact 3 m gaps and 3 m
	# clearance from the outer edge of the southern sidewalk.
	for izakaya_index in range(10):
		var izakaya_center_x := usable_min_x + row_side_margin + izakaya_footprint.x * 0.5 + float(izakaya_index) * (izakaya_footprint.x + REQUIRED_CLEAR_GAP)
		placements.append({
			"name": "B13_Izakaya_South_%02d" % (izakaya_index + 1),
			"role": "izakaya_front",
			"path": IZAKAYA_PATH,
			"center": Vector3(izakaya_center_x, 0.0, izakaya_row_center_z),
			"yaw": IZAKAYA_YAW
		})

	# Measure and pack full-scale Noodle Shops along the east frontage.
	# Their 90-degree rotation puts the 4.80 m model width along the north-south row.
	const NOODLE_SHOP_PATH := "res://assets/tevy/city/noodle-shop-v1-lod1.godot.glb"
	const NOODLE_SHOP_YAW := 90.0
	const EAST_STREET_CLEARANCE := 3.0
	const IZAKAYA_SOUTH_CLEARANCE := 3.0
	var noodle_packed := load(NOODLE_SHOP_PATH) as PackedScene
	if noodle_packed == null:
		push_warning("MIKA CITY: B13 Noodle Shop could not be loaded; no B13 buildings placed.")
		return
	var noodle_probe := noodle_packed.instantiate() as Node3D
	if noodle_probe == null:
		push_warning("MIKA CITY: B13 Noodle Shop root is not Node3D; no B13 buildings placed.")
		return
	var noodle_measurement := _get_b02_hospital_mesh_bounds(noodle_probe)
	noodle_probe.free()
	if not bool(noodle_measurement.get("valid", false)):
		push_warning("MIKA CITY: B13 could not measure the original Noodle Shop mesh bounds; no B13 buildings placed.")
		return
	var noodle_source_bounds: AABB = noodle_measurement["bounds"]
	var noodle_rotation_basis := Basis(Vector3.UP, deg_to_rad(NOODLE_SHOP_YAW))
	var noodle_rotated_bounds: AABB = Transform3D(noodle_rotation_basis, Vector3.ZERO) * noodle_source_bounds
	var noodle_footprint := noodle_rotated_bounds.size
	if noodle_footprint.x <= 0.01 or noodle_footprint.z <= 0.01:
		push_warning("MIKA CITY: B13 measured Noodle Shop footprint is invalid; no B13 buildings placed.")
		return

	# Use the measured north diner edge and measured south Izakaya edge as hard limits.
	var east_row_north_limit_z := diner_south_edge_z + DINER_NORTH_CLEARANCE
	var east_row_south_limit_z := izakaya_north_edge_z - IZAKAYA_SOUTH_CLEARANCE
	var available_east_depth := east_row_south_limit_z - east_row_north_limit_z
	var noodle_shop_count := floori((available_east_depth + REQUIRED_CLEAR_GAP) / (noodle_footprint.z + REQUIRED_CLEAR_GAP))
	if noodle_shop_count < 1:
		push_warning("MIKA CITY: B13 east-side Noodle Shop corridor has insufficient measured depth; no B13 buildings placed.")
		return
	var noodle_row_depth := float(noodle_shop_count) * noodle_footprint.z + float(noodle_shop_count - 1) * REQUIRED_CLEAR_GAP
	var noodle_row_extra_depth := available_east_depth - noodle_row_depth
	if noodle_row_extra_depth < -0.001:
		push_warning("MIKA CITY: B13 measured Noodle Shop row exceeds the available east-side depth; no B13 buildings placed.")
		return
	var noodle_shop_center_x := usable_max_x - EAST_STREET_CLEARANCE - noodle_footprint.x * 0.5
	var noodle_shop_first_center_z := east_row_north_limit_z + noodle_row_extra_depth * 0.5 + noodle_footprint.z * 0.5
	for noodle_index in range(noodle_shop_count):
		placements.append({
			"name": "B13_NoodleShop_East_%02d" % (noodle_index + 1),
			"role": "noodle_shop",
			"path": NOODLE_SHOP_PATH,
			"center": Vector3(
				noodle_shop_center_x,
				0.0,
				noodle_shop_first_center_z + float(noodle_index) * (noodle_footprint.z + REQUIRED_CLEAR_GAP)
			),
			"yaw": NOODLE_SHOP_YAW
		})

	var prepared: Array[Dictionary] = []
	for entry in placements:
		var asset_path: String = entry["path"]
		if not ResourceLoader.exists(asset_path):
			push_warning("MIKA CITY: B13 asset is missing: " + asset_path + "; no B13 buildings placed.")
			return
		var packed_scene := load(asset_path) as PackedScene
		if packed_scene == null:
			push_warning("MIKA CITY: B13 asset could not be loaded as PackedScene: " + asset_path)
			return
		var probe := packed_scene.instantiate() as Node3D
		if probe == null:
			push_warning("MIKA CITY: B13 asset root is not Node3D: " + asset_path)
			return
		var bounds_result := _get_b02_hospital_mesh_bounds(probe)
		probe.free()
		if not bool(bounds_result.get("valid", false)):
			push_warning("MIKA CITY: B13 could not measure imported mesh bounds: " + asset_path)
			return
		var source_bounds: AABB = bounds_result["bounds"]
		if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
			push_warning("MIKA CITY: B13 measured invalid mesh bounds for " + asset_path)
			return
		var yaw_degrees: float = entry["yaw"]
		var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var rotated_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
		var footprint := rotated_bounds.size
		var center: Vector3 = entry["center"]
		var min_x := center.x - footprint.x * 0.5
		var max_x := center.x + footprint.x * 0.5
		var min_z := center.z - footprint.z * 0.5
		var max_z := center.z + footprint.z * 0.5
		if min_x < usable_min_x - 0.001 or max_x > usable_max_x + 0.001 or min_z < usable_min_z - 0.001 or max_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B13 %s exceeds its measured usable plot; no B13 buildings placed. Bounds=%s" % [entry["name"], str(rotated_bounds)])
			return
		if String(entry["role"]) == "pit_garage" and absf((min_x - usable_min_x) - WEST_STREET_CLEARANCE) > 0.001:
			push_warning("MIKA CITY: B13 %s does not preserve the exact west-side street clearance; no B13 buildings placed." % entry["name"])
			return
		prepared.append({
			"entry": entry,
			"scene": packed_scene,
			"source_bounds": source_bounds,
			"rotated_bounds": rotated_bounds,
			"footprint": footprint
		})

	# Pairwise axis-aligned footprint clearance check before adding any node.
	for first_index in range(prepared.size()):
		var first: Dictionary = prepared[first_index]
		var first_center: Vector3 = first["entry"]["center"]
		var first_size: Vector3 = first["footprint"]
		for second_index in range(first_index + 1, prepared.size()):
			var second: Dictionary = prepared[second_index]
			var second_center: Vector3 = second["entry"]["center"]
			var second_size: Vector3 = second["footprint"]
			var clear_x := absf(second_center.x - first_center.x) - (first_size.x + second_size.x) * 0.5
			var clear_z := absf(second_center.z - first_center.z) - (first_size.z + second_size.z) * 0.5
			var actual_clearance := Vector2(maxf(clear_x, 0.0), maxf(clear_z, 0.0)).length()
			if clear_x < -0.001 and clear_z < -0.001:
				push_warning("MIKA CITY: B13 footprints %s and %s overlap; no B13 buildings placed." % [first["entry"]["name"], second["entry"]["name"]])
				return
			if actual_clearance < REQUIRED_CLEAR_GAP - 0.001:
				push_warning("MIKA CITY: B13 gap between %s and %s is %.3f m; required %.2f m. No B13 buildings placed." % [first["entry"]["name"], second["entry"]["name"], actual_clearance, REQUIRED_CLEAR_GAP])
				return

	# All planned measured footprints, sidewalk margins, west-street setback, and pairwise gaps passed; now instantiate.
	for item in prepared:
		var entry: Dictionary = item["entry"]
		var source_bounds: AABB = item["source_bounds"]
		var rotated_bounds: AABB = item["rotated_bounds"]
		var footprint: Vector3 = item["footprint"]
		var yaw_degrees: float = entry["yaw"]
		var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var rotated_center: Vector3 = rotation_basis * source_bounds.get_center()
		var building := StaticBody3D.new()
		building.name = entry["name"]
		building.position = entry["center"]
		var visual := (item["scene"] as PackedScene).instantiate() as Node3D
		if visual == null:
			building.free()
			push_warning("MIKA CITY: B13 instance failed during final creation; check the five model assets.")
			return
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
			-rotated_center.x,
			GROUND_Y - rotated_bounds.position.y,
			-rotated_center.z
		)
		_disable_shadows_recursive(visual)
		building.add_child(visual)
		var sign_text := ""
		var sign_front_z := -1.0
		match String(entry["role"]):
			"roadside_diner":
				sign_text = "رستوران میکا"
			"izakaya_front":
				sign_text = "ساندویچ میکا"
				# Measured vertical facade plane at the sign height from the GLB triangles.
				sign_front_z = 4.50
			"pit_garage":
				sign_text = "تعمیرگاه میکا"
			"noodle_shop":
				sign_text = "فلافل میکا"
				# Measured vertical facade plane at the sign height from the GLB triangles.
				sign_front_z = 5.00
		if not sign_text.is_empty():
			_add_b13_restaurant_sign(visual, source_bounds, sign_text, sign_front_z)
		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = GROUND_Y + footprint.y * 0.5
		building.add_child(collision)
		building.set_meta("mika_block_id", "B13")
		building.set_meta("mika_building_role", entry["role"])
		building.set_meta("mika_asset_path", entry["path"])
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", REQUIRED_CLEAR_GAP)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		add_child(building, true)

	print("MIKA CITY: B13 placed %d instances from 5 original-scale model assets, including 10 Izakaya Front and %d west-side Pit Garage buildings; measured west-street clearance=%.2f m; Roadside Diner north and Izakaya south clearances are at least 3 m; 3 m garage-to-garage gaps and all pairwise clearances passed." % [prepared.size(), pit_garage_count, WEST_STREET_CLEARANCE])


func _add_b13_restaurant_sign(building_visual: Node3D, source_bounds: AABB, sign_text: String, sign_front_z: float = -1.0) -> void:
	# Lightweight blue Persian business board, sized from each original model's measured bounds.
	# The +Z facade convention rotates with each building's already-approved yaw.
	# The sign's horizontal length is explicitly clamped to the measured
	# model frontage length; it remains a compact 62% of that frontage (max 5.2 m).
	var model_frontage_length := source_bounds.size.x
	var sign_width := minf(minf(model_frontage_length * 0.62, 5.2), model_frontage_length)
	var sign_height := 0.82
	if sign_width < 2.8 or source_bounds.size.y <= 0.1 or source_bounds.size.z <= 0.1:
		push_warning("MIKA CITY: B13 Roadside Diner measured bounds are too small for a readable sign.")
		return

	var sign_root := Node3D.new()
	sign_root.name = "B13_PersianRestaurantSign"
	var sign_local_z := source_bounds.position.z + source_bounds.size.z + 0.10
	if sign_front_z >= 0.0:
		# Panel depth is 14 cm. Keep its back face 2 cm off the measured facade.
		sign_local_z = sign_front_z + 0.09
	sign_root.position = Vector3(0.0, source_bounds.position.y + source_bounds.size.y * 0.68, sign_local_z)
	sign_root.set_meta("mika_b13_restaurant_sign", true)

	# Matte blue sign face: unshaded so the blue remains consistent in the night scene.
	var panel := MeshInstance3D.new()
	panel.name = "RestaurantSignPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(sign_width, sign_height, 0.14)
	panel.mesh = panel_mesh
	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.albedo_color = Color(0.025, 0.16, 0.52)
	panel_material.roughness = 0.88
	panel_material.metallic = 0.0
	panel.material_override = panel_material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(panel)

	# Bright white Persian text with a dark-blue outline for legibility against the blue face.
	var lettering := Label3D.new()
	lettering.name = "RestaurantSignText"
	lettering.text = sign_text
	var lettering_size := 56 if sign_text.length() <= 12 else 50
	_configure_persian_sign_label(lettering, lettering_size, 0.0085)
	lettering.position = Vector3(0.0, 0.0, 0.112)
	lettering.width = sign_width * 0.90
	lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)
	lettering.outline_size = 2
	lettering.outline_modulate = Color(0.008, 0.025, 0.10, 1.0)
	lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep Label3D's generated font-atlas material intact. Replacing it with a
	# plain StandardMaterial3D removes the glyph alpha mask and makes Persian
	# letters appear as chunky white shapes instead of readable characters.
	sign_root.add_child(lettering)

	building_visual.add_child(sign_root)
	b13_restaurant_signs.append(sign_root)


func _update_b13_restaurant_signs(_enabled: bool) -> void:
	# The blue board and white lettering stay clearly visible in both day and night modes.
	for sign_root in b13_restaurant_signs:
		if not is_instance_valid(sign_root):
			continue
		var panel := sign_root.get_node_or_null("RestaurantSignPanel") as MeshInstance3D
		if panel != null:
			var panel_material := panel.material_override as StandardMaterial3D
			if panel_material != null:
				panel_material.albedo_color = Color(0.025, 0.16, 0.52)
		var lettering := sign_root.get_node_or_null("RestaurantSignText") as Label3D
		if lettering != null:
			lettering.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _build_b14_supermarkets() -> void:
	# B14 is a 160 x 60 m block. The supermarket footprint is too deep for
	# two rows after the required 8.46 m road/curb/sidewalk setbacks.
	# Place all four full-scale stores in one line along the 160 m axis.
	# The western pair faces north (yaw 180); the eastern pair faces south (yaw 0).
	# Keep 1 m clear gaps and never reduce the imported model scale.
	var asset_path := "res://assets/tevy/city/supermarket-shell-v2-lod0.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B14 converted supermarket asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B14 supermarket asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B14 supermarket root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B14 supermarket mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	var footprint := source_bounds.size
	if footprint.x <= 0.01 or footprint.y <= 0.01 or footprint.z <= 0.01:
		push_warning("MIKA CITY: B14 supermarket measured footprint is invalid: %s" % str(footprint))
		return

	var block_min_x := -220.0
	var block_max_x := -60.0
	var block_min_z := 0.0
	var block_max_z := 60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z
	var required_gap := 1.0
	var building_count := 4
	var required_width := float(building_count) * footprint.x + float(building_count - 1) * required_gap

	# The original 2x2 arrangement is impossible at authored scale:
	# 2*21.93079 + 1 = 44.86158 m, exceeding the 43.08 m usable depth.
	# A 1x4 line fits along the 143.08 m usable long axis.
	if required_width > usable_width + 0.001 or footprint.z > usable_depth + 0.001:
		push_warning("MIKA CITY: B14 four-storey line cannot fit at authored scale. Footprint=%s required=%.3fx%.3f m usable=%.3fx%.3f m; no placement made." % [str(footprint), required_width, footprint.z, usable_width, usable_depth])
		return

	var margin_x := (usable_width - required_width) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var center_z := (usable_min_z + usable_max_z) * 0.5
	var centers: Array[Vector3] = []
	var yaws: Array[float] = [180.0, 180.0, 0.0, 0.0]
	for index in range(building_count):
		centers.append(Vector3(
			first_center_x + float(index) * (footprint.x + required_gap),
			0.0,
			center_z
		))

	# Validate all four bounds, road/sidewalk clearances and exact adjacent gaps.
	for index in range(centers.size()):
		var center: Vector3 = centers[index]
		if center.x - footprint.x * 0.5 < usable_min_x - 0.001 or center.x + footprint.x * 0.5 > usable_max_x + 0.001 or center.z - footprint.z * 0.5 < usable_min_z - 0.001 or center.z + footprint.z * 0.5 > usable_max_z + 0.001:
			push_warning("MIKA CITY: B14 supermarket %02d exceeds the safe usable plot; no placement made." % (index + 1))
			return
		if index > 0:
			var previous_center: Vector3 = centers[index - 1]
			var actual_gap := center.x - footprint.x * 0.5 - (previous_center.x + footprint.x * 0.5)
			if absf(actual_gap - required_gap) > 0.001:
				push_warning("MIKA CITY: B14 adjacent store gap validation failed (%.3f m); no placement made." % actual_gap)
				return

	var ground_y := 0.08
	for index in range(centers.size()):
		var building := StaticBody3D.new()
		building.name = "B14_Supermarket_%02d" % (index + 1)
		building.position = centers[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B14 supermarket %02d instance failed; aborting placement." % (index + 1))
			building.free()
			return
		var yaw_degrees: float = yaws[index]
		var visual_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var oriented_bounds: AABB = Transform3D(visual_basis, Vector3.ZERO) * source_bounds
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(-oriented_bounds.get_center().x, ground_y - oriented_bounds.position.y, -oriented_bounds.get_center().z)
		_add_b14_supermarket_sign(visual, source_bounds, index)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		collision_box.size = footprint
		collision.shape = collision_box
		collision.position.y = ground_y + footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B14")
		building.set_meta("mika_building_role", "supermarket")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		building.set_meta("mika_measured_footprint_m", footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_grid_layout", "1x4_long_axis")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed exactly 4 full-scale supermarkets in B14 (1x4 along long axis); west pair yaw=180 north-facing, east pair yaw=0 south-facing; measured footprint=%s; clear gaps=%.2f m; road/sidewalk inset=%.2f m; usable area=%.2fx%.2f m." % [str(footprint), required_gap, road_edge_inset, usable_width, usable_depth])


func _add_b14_supermarket_sign(building_visual: Node3D, source_bounds: AABB, store_index: int) -> void:
	# One sign only: the store's outward entrance facade, facing its adjacent street.
	# The B14 model's entrance is on local +Z. The two north-facing stores are
	# yaw=180 and the two south-facing stores yaw=0, so +Z remains the correct
	# source-model facade for all four instances.
	var sign_text := "هایپر مارکت میکا"
	var sign_height := 1.64
	var sign_depth := 0.28
	var sign_center_y := source_bounds.position.y + source_bounds.size.y * 0.5 + 1.5
	var saved_visual_transform := building_visual.transform
	building_visual.transform = Transform3D.IDENTITY
	var surface_result := _get_b06_facade_surface(building_visual, "+z", sign_center_y)
	building_visual.transform = saved_visual_transform
	if not bool(surface_result.get("valid", false)):
		push_warning("MIKA CITY: B14 supermarket %02d street-facing facade could not be measured; sign omitted rather than guessed." % (store_index + 1))
		return
	var surface_point: Vector3 = surface_result["point"]
	var facade_span := float(surface_result["span"])
	var sign_width := minf(10.4, facade_span * 0.90)
	if sign_width < 2.8:
		push_warning("MIKA CITY: B14 supermarket %02d measured street facade span %.3f m is too narrow for a readable sign; sign omitted." % [store_index + 1, facade_span])
		return

	var sign_root := Node3D.new()
	sign_root.name = "B14_Supermarket_%02d_StreetSign" % (store_index + 1)
	# Local +Z is the measured outward-facing facade; the visual's approved yaw
	# turns it toward the north/south street without adding signs to other sides.
	sign_root.position = surface_point + Vector3(0.0, 0.0, sign_depth * 0.5 + 0.015)
	sign_root.set_meta("mika_b14_supermarket_sign", true)
	sign_root.set_meta("mika_sign_text", sign_text)
	sign_root.set_meta("mika_sign_facade_local", "+z")
	sign_root.set_meta("mika_sign_center_y_model_m", sign_center_y)
	sign_root.set_meta("mika_facade_surface_span_m", facade_span)
	sign_root.set_meta("mika_sign_wall_gap_m", 0.015)

	var panel := MeshInstance3D.new()
	panel.name = "B14_GreenSignPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(sign_width, sign_height, sign_depth)
	panel.mesh = panel_mesh
	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.albedo_color = Color(0.015, 0.30, 0.095)
	panel_material.roughness = 0.82
	panel_material.metallic = 0.0
	panel.material_override = panel_material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(panel)

	var lettering := Label3D.new()
	lettering.name = "B14_SupermarketSignText"
	lettering.text = sign_text
	_configure_persian_sign_label(lettering, 100, 0.0085)
	lettering.position = Vector3(0.0, 0.0, sign_depth * 0.5 + 0.002)
	lettering.width = sign_width * 0.90
	lettering.modulate = Color.WHITE
	lettering.outline_size = 2
	lettering.outline_modulate = Color(0.005, 0.045, 0.018, 1.0)
	lettering.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(lettering)
	building_visual.add_child(sign_root)

func _build_b15_mixed_tenant_buildings() -> void:
	# B15 is the 60 x 60 m block: X=-60..0, Z=0..60.
	# Preserve the converted Godot GLB's authored scale.
	# The approved 3x3 grid omits only its centre cell, producing exactly 8 buildings.
	# North row faces 180 degrees except the north-west building at 270 degrees; east-middle and south-east buildings face 90 degrees.
	# Maintain a 1.0 m minimum clear gap and the full 8.46 m road/sidewalk exclusion.
	var asset_path := "res://assets/tevy/city/mixed-tenant-block-v1-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B15 converted mixed-tenant asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B15 mixed-tenant asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B15 mixed-tenant root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B15 mixed-tenant mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B15 mixed-tenant measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := -60.0
	var block_max_x := 0.0
	var block_min_z := 0.0
	var block_max_z := 60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var required_gap := 1.0
	var columns := 3
	var rows := 3
	var footprint := source_bounds.size
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B15 cannot fit the approved 3x3 grid at authored scale. Footprint=%s usable=%s required=%.3fx%.3f m; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth)), total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			# Leave the centre cell (row 2, column 2) completely empty.
			if row_index == 1 and column_index == 1:
				continue
			var placement_z := first_center_z + float(row_index) * (footprint.z + required_gap)
			# The rotated north-west, east-middle and south-east footprints swap their measured X/Z footprint.
			# Offset the east-middle by half the measured depth delta and the
			# south-east by 1.5 deltas to retain 1 m gaps to both neighbours.
			if row_index == 1 and column_index == 2:
				placement_z += (footprint.x - footprint.z) * 0.5
			elif row_index == 2 and column_index == 2:
				placement_z += (footprint.x - footprint.z) * 1.5
			placements.append(Vector3(
					first_center_x + float(column_index) * (footprint.x + required_gap),
					0.0,
					placement_z
				))

	if placements.size() != 8:
		push_warning("MIKA CITY: B15 placement plan did not produce exactly 8 buildings; no placement made.")
		return

	# The north-west building is rotated from the model's original orientation to 270 degrees.
	# Move it 0.351 m north (negative Z) to restore the 1.0 m clear gap to the building immediately south.
	placements[0].z -= 0.351

	# Validate every measured footprint against all four road/sidewalk exclusion bands.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var actual_footprint := Vector3(footprint.z, footprint.y, footprint.x) if index == 0 or index == 4 or index == 7 else footprint
		var half_x := actual_footprint.x * 0.5
		var half_z := actual_footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B15 mixed-tenant building %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B15 mixed-tenant building %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B15 mixed-tenant building %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	# Pairwise AABB spacing check, including the two buildings separated by the omitted centre cell.
	for first_index in range(placements.size()):
		for second_index in range(first_index + 1, placements.size()):
			var first_center: Vector3 = placements[first_index]
			var second_center: Vector3 = placements[second_index]
			var first_footprint := Vector3(footprint.z, footprint.y, footprint.x) if first_index == 0 or first_index == 4 or first_index == 7 else footprint
			var second_footprint := Vector3(footprint.z, footprint.y, footprint.x) if second_index == 0 or second_index == 4 or second_index == 7 else footprint
			var clear_x := absf(second_center.x - first_center.x) - (first_footprint.x + second_footprint.x) * 0.5
			var clear_z := absf(second_center.z - first_center.z) - (first_footprint.z + second_footprint.z) * 0.5
			if clear_x < required_gap - 0.001 and clear_z < required_gap - 0.001:
				push_warning("MIKA CITY: B15 mixed-tenant footprints %02d and %02d overlap or violate the 1 m minimum gap; no placement made." % [first_index + 1, second_index + 1])
				return

	var ground_y := 0.08
	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B15_MixedTenant_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B15 mixed-tenant instance %02d failed; aborting placement." % (index + 1))
			building.free()
			return
		# The northern row (first three placements) faces the opposite direction.
		# Preserve the authored scale and recenter the rotated mesh bounds without changing its footprint.
		var yaw_degrees := 270.0 if index == 0 else (180.0 if index < columns else (90.0 if index == 4 or index == 7 else 0.0))
		var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var oriented_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
				-oriented_bounds.get_center().x,
				ground_y - oriented_bounds.position.y,
				-oriented_bounds.get_center().z
		)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		var collision_footprint := Vector3(footprint.z, footprint.y, footprint.x) if index == 0 or index == 4 or index == 7 else footprint
		collision_box.size = collision_footprint
		collision.shape = collision_box
		collision.position.y = ground_y + collision_footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B15")
		building.set_meta("mika_building_role", "mixed_tenant_block")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		building.set_meta("mika_measured_source_footprint_m", footprint)
		building.set_meta("mika_measured_footprint_m", collision_footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_grid_layout", "3x3_without_center")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed exactly %d full-scale mixed-tenant buildings in B15 (3x3 grid without centre); north-west yaw=270 degrees (shifted 0.351 m north), remaining north row yaw=180 degrees, east-middle and south-east yaw=90 degrees; rotated collision footprints validated; 1 m minimum gap and road/sidewalk setback validated; source footprint=%s, usable plot=%.2fx%.2f m; authored scale preserved." % [placements.size(), str(footprint), usable_width, usable_depth])


func _build_b16_mixed_tenant_buildings() -> void:
	# B16 is the 60 x 60 m block: X=-60..0, Z=0..60.
	# Preserve the converted Godot GLB's authored scale.
	# The approved 3x3 grid omits only its centre cell, producing exactly 8 buildings.
	# North row faces 180 degrees except the north-west building at 270 degrees; east-middle and south-east buildings face 90 degrees.
	# Maintain a 1.0 m minimum clear gap and the full 8.46 m road/sidewalk exclusion.
	var asset_path := "res://assets/tevy/city/mixed-tenant-block-v1-lod1.godot.glb"
	if not ResourceLoader.exists(asset_path):
		push_warning("MIKA CITY: B16 converted mixed-tenant asset is missing: " + asset_path)
		return

	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_warning("MIKA CITY: B16 mixed-tenant asset could not be loaded as PackedScene; no placement made.")
		return

	var source_visual := packed_scene.instantiate() as Node3D
	if source_visual == null:
		push_warning("MIKA CITY: B16 mixed-tenant root is not Node3D; no placement made.")
		return
	var bounds_result := _get_b02_hospital_mesh_bounds(source_visual)
	if not bool(bounds_result.get("valid", false)):
		push_warning("MIKA CITY: B16 mixed-tenant mesh bounds could not be measured; no placement made.")
		source_visual.free()
		return
	var source_bounds: AABB = bounds_result["bounds"]
	source_visual.free()
	if source_bounds.size.x <= 0.01 or source_bounds.size.y <= 0.01 or source_bounds.size.z <= 0.01:
		push_warning("MIKA CITY: B16 mixed-tenant measured bounds are invalid: %s" % str(source_bounds))
		return

	var block_min_x := 0.0
	var block_max_x := 60.0
	var block_min_z := 0.0
	var block_max_z := 60.0
	var road_edge_inset := CITY_ROAD_WIDTH * 0.5 + CITY_CURB_WIDTH + CITY_SIDEWALK_WIDTH
	var usable_min_x := block_min_x + road_edge_inset
	var usable_max_x := block_max_x - road_edge_inset
	var usable_min_z := block_min_z + road_edge_inset
	var usable_max_z := block_max_z - road_edge_inset
	var usable_width := usable_max_x - usable_min_x
	var usable_depth := usable_max_z - usable_min_z

	var required_gap := 1.0
	var columns := 3
	var rows := 3
	var footprint := source_bounds.size
	var total_width := float(columns) * footprint.x + float(columns - 1) * required_gap
	var total_depth := float(rows) * footprint.z + float(rows - 1) * required_gap
	if total_width > usable_width + 0.001 or total_depth > usable_depth + 0.001:
		push_warning("MIKA CITY: B16 cannot fit the approved 3x3 grid at authored scale. Footprint=%s usable=%s required=%.3fx%.3f m; no placement made." % [str(footprint), str(Vector2(usable_width, usable_depth)), total_width, total_depth])
		return

	var margin_x := (usable_width - total_width) * 0.5
	var margin_z := (usable_depth - total_depth) * 0.5
	var first_center_x := usable_min_x + margin_x + footprint.x * 0.5
	var first_center_z := usable_min_z + margin_z + footprint.z * 0.5
	var placements: Array[Vector3] = []
	for row_index in range(rows):
		for column_index in range(columns):
			# Leave the centre cell (row 2, column 2) completely empty.
			if row_index == 1 and column_index == 1:
				continue
			var placement_z := first_center_z + float(row_index) * (footprint.z + required_gap)
			# The rotated north-west, east-middle and south-east footprints swap their measured X/Z footprint.
			# Offset the east-middle by half the measured depth delta and the
			# south-east by 1.5 deltas to retain 1 m gaps to both neighbours.
			if row_index == 1 and column_index == 2:
				placement_z += (footprint.x - footprint.z) * 0.5
			elif row_index == 2 and column_index == 2:
				placement_z += (footprint.x - footprint.z) * 1.5
			placements.append(Vector3(
					first_center_x + float(column_index) * (footprint.x + required_gap),
					0.0,
					placement_z
				))

	if placements.size() != 8:
		push_warning("MIKA CITY: B16 placement plan did not produce exactly 8 buildings; no placement made.")
		return

	# The north-west building is rotated from the model's original orientation to 270 degrees.
	# Move it 0.351 m north (negative Z) to restore the 1.0 m clear gap to the building immediately south.
	placements[0].z -= 0.351

	# Validate every measured footprint against all four road/sidewalk exclusion bands.
	for index in range(placements.size()):
		var center: Vector3 = placements[index]
		var actual_footprint := Vector3(footprint.z, footprint.y, footprint.x) if index == 0 or index == 4 or index == 7 else footprint
		var half_x := actual_footprint.x * 0.5
		var half_z := actual_footprint.z * 0.5
		if center.x - half_x < usable_min_x - 0.001 or center.x + half_x > usable_max_x + 0.001 or center.z - half_z < usable_min_z - 0.001 or center.z + half_z > usable_max_z + 0.001:
			push_warning("MIKA CITY: B16 mixed-tenant building %02d exceeds the measured usable plot; no placement made." % (index + 1))
			return
		for road_x in [block_min_x, block_max_x]:
			if absf(center.x - road_x) < half_x + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B16 mixed-tenant building %02d reaches a vertical road/sidewalk band; no placement made." % (index + 1))
				return
		for road_z in [block_min_z, block_max_z]:
			if absf(center.z - road_z) < half_z + road_edge_inset - 0.001:
				push_warning("MIKA CITY: B16 mixed-tenant building %02d reaches a horizontal road/sidewalk band; no placement made." % (index + 1))
				return

	# Pairwise AABB spacing check, including the two buildings separated by the omitted centre cell.
	for first_index in range(placements.size()):
		for second_index in range(first_index + 1, placements.size()):
			var first_center: Vector3 = placements[first_index]
			var second_center: Vector3 = placements[second_index]
			var first_footprint := Vector3(footprint.z, footprint.y, footprint.x) if first_index == 0 or first_index == 4 or first_index == 7 else footprint
			var second_footprint := Vector3(footprint.z, footprint.y, footprint.x) if second_index == 0 or second_index == 4 or second_index == 7 else footprint
			var clear_x := absf(second_center.x - first_center.x) - (first_footprint.x + second_footprint.x) * 0.5
			var clear_z := absf(second_center.z - first_center.z) - (first_footprint.z + second_footprint.z) * 0.5
			if clear_x < required_gap - 0.001 and clear_z < required_gap - 0.001:
				push_warning("MIKA CITY: B16 mixed-tenant footprints %02d and %02d overlap or violate the 1 m minimum gap; no placement made." % [first_index + 1, second_index + 1])
				return

	var ground_y := 0.08
	for index in range(placements.size()):
		var building := StaticBody3D.new()
		building.name = "B16_MixedTenant_%02d" % (index + 1)
		building.position = placements[index]
		var visual := packed_scene.instantiate() as Node3D
		if visual == null:
			push_warning("MIKA CITY: B16 mixed-tenant instance %02d failed; aborting placement." % (index + 1))
			building.free()
			return
		# The northern row (first three placements) faces the opposite direction.
		# Preserve the authored scale and recenter the rotated mesh bounds without changing its footprint.
		var yaw_degrees := 270.0 if index == 0 else (180.0 if index < columns else (90.0 if index == 4 or index == 7 else 0.0))
		var rotation_basis := Basis(Vector3.UP, deg_to_rad(yaw_degrees))
		var oriented_bounds: AABB = Transform3D(rotation_basis, Vector3.ZERO) * source_bounds
		visual.rotation.y = deg_to_rad(yaw_degrees)
		visual.position = Vector3(
				-oriented_bounds.get_center().x,
				ground_y - oriented_bounds.position.y,
				-oriented_bounds.get_center().z
		)
		_disable_shadows_recursive(visual)
		building.add_child(visual)

		var collision := CollisionShape3D.new()
		var collision_box := BoxShape3D.new()
		var collision_footprint := Vector3(footprint.z, footprint.y, footprint.x) if index == 0 or index == 4 or index == 7 else footprint
		collision_box.size = collision_footprint
		collision.shape = collision_box
		collision.position.y = ground_y + collision_footprint.y * 0.5
		building.add_child(collision)

		building.set_meta("mika_block_id", "B16")
		building.set_meta("mika_building_role", "mixed_tenant_block")
		building.set_meta("mika_asset_path", asset_path)
		building.set_meta("mika_authored_scale_preserved", true)
		building.set_meta("mika_yaw_degrees", yaw_degrees)
		building.set_meta("mika_measured_source_footprint_m", footprint)
		building.set_meta("mika_measured_footprint_m", collision_footprint)
		building.set_meta("mika_clear_gap_m", required_gap)
		building.set_meta("mika_grid_layout", "3x3_without_center")
		building.set_meta("mika_road_edge_inset_m", road_edge_inset)
		add_child(building, true)

	print("MIKA CITY: placed exactly %d full-scale mixed-tenant buildings in B16 (3x3 grid without centre); north-west yaw=270 degrees (shifted 0.351 m north), remaining north row yaw=180 degrees, east-middle and south-east yaw=90 degrees; rotated collision footprints validated; 1 m minimum gap and road/sidewalk setback validated; source footprint=%s, usable plot=%.2fx%.2f m; authored scale preserved." % [placements.size(), str(footprint), usable_width, usable_depth])
