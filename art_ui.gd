extends RefCounted

const INK := Color("#111e24")
const TEXT := Color("#f1e8d8")
const MUTED := Color("#aebbbd")
const GOLD := Color("#dcb982")
const LINE := Color("#496166")
const OXIDE := Color("#df9c88")


static func font(names: PackedStringArray) -> SystemFont:
	var value := SystemFont.new()
	value.font_names = names
	return value


static func surface(background: Color, border: Color, radius: int, padding: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


static func panel(background := INK, edge := LINE, inset := 23.0) -> StyleBoxFlat:
	var style := surface(background, edge, 9, inset)
	style.border_width_top = 2
	style.shadow_color = Color("#07080b91")
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 7)
	return style


static func dress(button: BaseButton, primary: bool = false, accent := GOLD, quiet := false) -> void:
	var neutral := Color("#1a313a") if not quiet else Color("#14262d")
	var idle := accent if primary else neutral
	var hover := accent.lightened(0.15) if primary else neutral.lerp(accent, 0.13)
	var pressed := accent.darkened(0.18) if primary else neutral.lerp(accent, 0.23)
	var focus := surface(Color.TRANSPARENT, accent.lightened(0.36), 5, 0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	var theme_boxes := {
		"normal": surface(idle, accent.lightened(0.12) if primary else LINE.darkened(0.18 if quiet else 0.0), 6, 9),
		"hover": surface(hover, accent, 6, 9),
		"pressed": surface(pressed, accent, 6, 9),
		"hover_pressed": surface(pressed, accent, 6, 9),
		"disabled": surface(Color("#17272d"), Color("#34464a"), 6, 9),
		"focus": focus,
	}
	theme_boxes["normal"].border_width_bottom = 2
	theme_boxes["hover"].border_width_bottom = 2
	theme_boxes["pressed"].border_width_top = 2
	theme_boxes["hover_pressed"].border_width_top = 2
	for state in theme_boxes:
		button.add_theme_stylebox_override(state, theme_boxes[state])
	var foreground := Color("#221a11") if primary else TEXT
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_focus_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground if primary else accent.lightened(0.14))
	button.add_theme_color_override("font_hover_pressed_color", foreground if primary else accent.lightened(0.14))
	button.add_theme_color_override("font_disabled_color", Color("#899799"))


static func switch_texture(enabled: bool, disabled: bool, accent := GOLD) -> ImageTexture:
	var image := Image.create_empty(40, 20, false, Image.FORMAT_RGBA8)
	var fill := accent.darkened(0.55) if enabled else Color("#29343b")
	var knob_color := accent if enabled else Color("#a5b3b0")
	if disabled:
		fill = fill.darkened(0.36)
		knob_color = knob_color.darkened(0.42)
	for y in range(20):
		for x in range(40):
			var point := Vector2(x + 0.5, y + 0.5)
			var radius := point.distance_to(Vector2(clampf(point.x, 10.0, 30.0), 10))
			var disk := point.distance_to(Vector2(30.0 if enabled else 10.0, 10))
			var pixel := fill.lerp(LINE, smoothstep(7.85, 9.0, radius))
			pixel = pixel.lerp(knob_color, 1.0 - smoothstep(5.3, 6.4, disk))
			pixel.a = 1.0 - smoothstep(8.7, 9.6, radius)
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)


static func slider_knob(color: Color) -> ImageTexture:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var radius := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8))
			var pixel := color.lerp(Color("#392e20"), smoothstep(5.0, 6.6, radius))
			pixel.a = 1.0 - smoothstep(6.6, 7.6, radius)
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)
