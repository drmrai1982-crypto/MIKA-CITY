extends Control

const MAIN_MENU_SCENE := "res://scenes/main.tscn"
const SPLASH_SECONDS := 5.0

func _ready() -> void:
	_build_splash()
	await get_tree().create_timer(SPLASH_SECONDS).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _build_splash() -> void:
	var background := ColorRect.new()
	background.color = Color(0.018, 0.035, 0.065, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.08, 0.30, 0.42, 0.20)
	glow.anchor_left = 0.0
	glow.anchor_top = 0.56
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 10)
	content.custom_minimum_size = Vector2(560, 0)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.layout_direction = Control.LAYOUT_DIRECTION_RTL
	center.add_child(content)

	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/mika-city-icon.png")
	emblem.custom_minimum_size = Vector2(230, 230)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(emblem)

	var game_title := Label.new()
	game_title.text = "شهر میکا"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_title.add_theme_font_size_override("font_size", 44)
	game_title.add_theme_color_override("font_color", Color(0.18, 0.92, 0.96))
	content.add_child(game_title)

	var subtitle := Label.new()
	subtitle.text = "یک ماجراجویی بزرگ در شهر"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.82, 0.90, 0.96))
	content.add_child(subtitle)

	var separator := HSeparator.new()
	content.add_child(separator)

	var studio := Label.new()
	studio.text = "شرکت سازنده: میکا ای آی تکنولوژی"
	studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	studio.add_theme_font_size_override("font_size", 18)
	studio.add_theme_color_override("font_color", Color(0.35, 0.82, 0.88))
	content.add_child(studio)

	var creators_title := Label.new()
	creators_title.text = "سازندگان"
	creators_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creators_title.add_theme_font_size_override("font_size", 17)
	creators_title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	content.add_child(creators_title)

	var creators := Label.new()
	creators.text = "محمود رزاززاده\nشمسی سوختانلو\nمیکائیل رزاززاده"
	creators.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creators.add_theme_font_size_override("font_size", 16)
	creators.add_theme_color_override("font_color", Color(0.78, 0.85, 0.92))
	content.add_child(creators)

	var asset_credit := Label.new()
	asset_credit.text = "مدل‌های سه‌بعدی: vinish.dev  |  CC BY 4.0"
	asset_credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	asset_credit.add_theme_font_size_override("font_size", 12)
	asset_credit.add_theme_color_override("font_color", Color(0.62, 0.72, 0.80))
	content.add_child(asset_credit)

	content.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(content, "modulate:a", 1.0, 0.7)
