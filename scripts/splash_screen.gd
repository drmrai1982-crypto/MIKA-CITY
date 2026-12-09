extends Control

const MAIN_MENU_SCENE := "res://scenes/main.tscn"
const SPLASH_SECONDS := 5.0

func _ready() -> void:
	_build_splash()
	var timer := get_tree().create_timer(SPLASH_SECONDS)
	await timer.timeout
	if is_inside_tree():
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _build_splash() -> void:
	var background := ColorRect.new()
	background.color = Color("#071426")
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

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	center.add_child(stack)

	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/icon.svg")
	emblem.custom_minimum_size = Vector2(250, 250)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(emblem)

	var title := Label.new()
	title.text = "شهر میکا"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("#f4fbff"))
	stack.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "MIKA CITY"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color("#66dff2"))
	stack.add_child(subtitle)

	var credit := Label.new()
	credit.text = "MIKA AI TECHNOLOGY"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", 11)
	credit.add_theme_color_override("font_color", Color("#829eb2"))
	stack.add_child(credit)

	var creators := Label.new()
	creators.text = "MAHMOUD RAZZAZZADEH  •  SHAMSI SOKHTANLOO  •  MIKAIEL RAZZAZZADEH"
	creators.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creators.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	creators.add_theme_font_size_override("font_size", 9)
	creators.add_theme_color_override("font_color", Color("#627f96"))
	stack.add_child(creators)

	var fade := create_tween()
	fade.tween_property(stack, "modulate:a", 1.0, 0.7).from(0.0)
