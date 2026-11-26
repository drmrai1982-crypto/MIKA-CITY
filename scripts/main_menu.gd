extends Node3D
## MIKA CITY main menu. Gameplay is loaded only after the player presses Start.

const GAMEPLAY_SCENE := "res://scenes/gameplay.tscn"
var menu_layer: CanvasLayer
var menu_panel: PanelContainer
var info_panel: PanelContainer

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 20
	add_child(menu_layer)

	var background := ColorRect.new()
	background.color = Color(0.018, 0.035, 0.065, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.02, 0.25, 0.31, 0.22)
	glow.position = Vector2(0, 0)
	glow.anchor_left = 0.0
	glow.anchor_top = 0.55
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(glow)

	var layout := CenterContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(layout)

	menu_panel = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(440, 0)
	menu_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_panel.add_theme_stylebox_override("panel", _panel_style())
	layout.add_child(menu_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.add_theme_constant_override("margin_left", 30)
	content.add_theme_constant_override("margin_right", 30)
	content.add_theme_constant_override("margin_top", 28)
	content.add_theme_constant_override("margin_bottom", 28)
	content.layout_direction = Control.LAYOUT_DIRECTION_RTL
	menu_panel.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "OPEN WORLD • OFFLINE DRIVING"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 13)
	eyebrow.add_theme_color_override("font_color", Color(0.25, 0.82, 0.88))
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "MIKA CITY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "شهر میکا؛ شهر آزاد، رانندگی و ماجراجویی"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.78, 0.85))
	content.add_child(subtitle)

	var line := HSeparator.new()
	content.add_child(line)

	_add_menu_button(content, "شروع بازی", _start_game, true)
	_add_menu_button(content, "راهنمای کنترل‌ها", _show_controls, false)
	_add_menu_button(content, "درباره بازی", _show_about, false)
	_add_menu_button(content, "خروج", _exit_game, false)

	var footer := Label.new()
	footer.text = "نسخه آزمایشی • تک‌نفره کاملاً آفلاین"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.42, 0.57, 0.65))
	content.add_child(footer)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.065, 0.09, 0.96)
	style.border_color = Color(0.08, 0.55, 0.64, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	return style

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable, primary: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 54)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	button.add_theme_font_size_override("font_size", 19)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.02, 0.34, 0.40, 0.95) if primary else Color(0.055, 0.12, 0.16, 0.96)
	normal.border_color = Color(0.12, 0.78, 0.84, 0.9) if primary else Color(0.16, 0.35, 0.40, 0.8)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.04, 0.48, 0.54, 1.0) if primary else Color(0.08, 0.20, 0.24, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(callback)
	parent.add_child(button)

func _show_info(title_text: String, body_text: String) -> void:
	if is_instance_valid(info_panel):
		info_panel.queue_free()
	info_panel = PanelContainer.new()
	info_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	info_panel.position = Vector2(-210, -145)
	info_panel.custom_minimum_size = Vector2(420, 290)
	info_panel.add_theme_stylebox_override("panel", _panel_style())
	menu_layer.add_child(info_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content.layout_direction = Control.LAYOUT_DIRECTION_RTL
	info_panel.add_child(content)
	var heading := Label.new()
	heading.text = title_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color(0.25, 0.88, 0.92))
	content.add_child(heading)
	var body := Label.new()
	body.text = body_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", Color(0.83, 0.90, 0.94))
	content.add_child(body)
	var close := Button.new()
	close.text = "بازگشت"
	close.custom_minimum_size.y = 46
	close.pressed.connect(func() -> void:
		if is_instance_valid(info_panel):
			info_panel.queue_free()
	)
	content.add_child(close)

func _show_controls() -> void:
	_show_info("راهنمای کنترل‌ها", "حرکت: W / کلیدهای جهت‌نما\nگاز: W یا دکمه گاز\nترمز: Space یا دکمه ترمز\nفرمان: A و D\nتعویض دوربین: C\nتعویض ماشین و موتور: V\nپیاده‌شدن / سوارشدن: F\nنمای هوایی شهر: F2\nشروع مسابقه: R\n\nدر موبایل از دکمه‌های لمسی روی صفحه استفاده کنید.")

func _show_about() -> void:
	_show_info("درباره MIKA CITY", "MIKA CITY یک بازی رانندگی و موتورسواری جهان‌باز با محیط سه‌بعدی است. حالت تک‌نفره بدون اینترنت اجرا می‌شود. بازی گروهی محلی از طریق Wi-Fi یا هات‌اسپات، با هدف پشتیبانی از ۲ تا ۱۶ بازیکن، در مراحل بعدی توسعه می‌یابد.\n\nاعتبار مدل‌ها:\nWedge Supercar، GT Race Supercar، Electric Hypercar، Electric Super GT، V12 Grand Tourer، Front-Engine Track Supercar، American V8 Supercar و Four-Door Super Saloon از vinish.dev، مجوز CC BY 4.0. همچنین Rallycross Car، Rally Raid Pickup، GT Endurance Car، Touring Race Car، Touring Race Sedan و Oval Stock Car از vinish.dev، مجوز CC BY 4.0.\nمدل‌های محیطی و خودروهای Tevy از tevy.dev، مجوز CC0 1.0.")

func _start_game() -> void:
	var error := get_tree().change_scene_to_file(GAMEPLAY_SCENE)
	if error != OK:
		_show_info("خطا", "بارگذاری بازی انجام نشد. لطفاً وجود صحنه gameplay.tscn را بررسی کنید.")

func _exit_game() -> void:
	get_tree().quit()
