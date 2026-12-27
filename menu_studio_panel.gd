extends Control
## Full-screen menu and skin gallery. The owner supplies the selected skin.

const Art = preload("res://art_ui.gd")
const Pack = preload("res://presentation_pack.gd")
const Rail = preload("res://menu_previews/rail_marble.res")
const BUTTON_NORMAL = preload("res://menu_previews/button_normal.res")
const BUTTON_HOVER = preload("res://menu_previews/button_hover.res")
const BUTTON_PRESSED = preload("res://menu_previews/button_pressed.res")
const CARDS := {
	"stone": preload("res://menu_previews/cards/stone.res"),
	"forest": preload("res://menu_previews/cards/forest.res"),
	"forge": preload("res://menu_previews/cards/forge.res"),
	"winter": preload("res://menu_previews/cards/winter.res"),
	"clockwork": preload("res://menu_previews/cards/clockwork.res"),
	"coral": preload("res://menu_previews/cards/coral.res"),
	"astral": preload("res://menu_previews/cards/astral.res"),
	"porcelain": preload("res://menu_previews/cards/porcelain.res"),
	"jade": preload("res://menu_previews/cards/jade.res"),
	"aurora": preload("res://menu_previews/cards/aurora.res"),
}

signal page_requested(skins: bool)
signal skin_chosen(id: String)
signal new_requested
signal resume_requested
signal settings_requested(opener: Button)
signal preview_feedback

var choices: Array[Pack] = []
var headline: Font
var selected := "stone"
var skins_page := false
var can_resume := false
var suspended := false
var reduced_motion := false
var intense_lights := true
var built := false
var home_view: Control
var home_plate: Panel
var emblem: TextureRect
var brand: Label
var home_caption: Label
var rail_line: HSeparator
var play_nav: Button
var skin_nav: Button
var settings_button: Button
var footer: Label
var eyebrow: Label
var world_title: Label
var world_subtitle: Label
var shelf: Panel
var shelf_title: Label
var count: Label
var scroller: ScrollContainer
var cards: GridContainer
var action: Button
var resume: Button
var buttons: Dictionary[String, Button] = {}
var icons: Dictionary[String, Texture2D] = {}
var motion_targets: Array[Control] = []
var shelf_fade: Tween
var feedback_timer: Timer
var pending_feedback := ""
var last_feedback := ""
var card_idle: StyleBoxFlat
var card_selected: StyleBoxFlat
var card_focus: StyleBoxFlat
var card_selected_focus: StyleBoxFlat
var card_hover: StyleBoxFlat
var card_pressed: StyleBoxFlat

func configure(packs: Array[Pack], title_font: Font) -> void:
	choices = packs
	headline = title_font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_prepare_styles()
	feedback_timer = Timer.new()
	feedback_timer.one_shot = true
	feedback_timer.wait_time = 0.18
	feedback_timer.timeout.connect(_send_card_feedback)
	add_child(feedback_timer)
	_make_home()
	_make_gallery()
	built = true
	resized.connect(_layout)
	visibility_changed.connect(_activity)
	_sync()
	_layout()

func _prepare_styles() -> void:
	card_idle = Art.surface(Color("#152a31"), Color("#3d6269"), 12, 0)
	card_selected = Art.surface(Color("#382e20"), Art.GOLD, 12, 0)
	card_selected.set_border_width_all(2)
	card_selected.shadow_color = Color("#dcb98235")
	card_selected.shadow_size = 8
	card_hover = Art.surface(Color("#234047"), Color("#8ab9b9"), 12, 0)
	card_pressed = Art.surface(Color("#3a3425"), Art.GOLD, 12, 0)
	card_focus = Art.surface(Color.TRANSPARENT, Color("#71c5ca"), 12, 0)
	card_focus.draw_center = false
	card_focus.set_border_width_all(2)
	card_selected_focus = Art.surface(Color.TRANSPARENT, Color("#ffe0a0"), 12, 0)
	card_selected_focus.draw_center = false
	card_selected_focus.set_border_width_all(2)

func _label(words: String, font_size: int, display_font := false, parent: Node = null) -> Label:
	var label := Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Art.TEXT)
	if display_font and headline != null:
		label.add_theme_font_override("font", headline)
	(parent if parent != null else self).add_child(label)
	return label

func _button(words: String, icon_name: String, callback: Callable, parent: Node, primary := false) -> Button:
	var button := Button.new()
	button.text = words
	if not icon_name.is_empty():
		button.icon = _icon(icon_name)
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_constant_override("h_separation", 13)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Art.dress(button, primary, Art.GOLD, not primary)
	if primary and not icon_name.is_empty():
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_color_override("icon_%s_color" % state, Color("#48321b"))
	button.pressed.connect(callback)
	parent.add_child(button)
	_wire_motion(button, button)
	return button

func _make_home() -> void:
	home_view = Control.new()
	home_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(home_view)
	home_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_plate = Panel.new()
	home_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_plate.add_theme_stylebox_override("panel", Art.surface(Color("#102127d9"), Color("#38545b"), 18, 0))
	home_view.add_child(home_plate)
	emblem = TextureRect.new()
	emblem.texture = _icon("crown")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_view.add_child(emblem)
	brand = _label("Stein & Krone", 46, true, home_view)
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_color_override("font_color", Color("#f0d19a"))
	rail_line = HSeparator.new()
	rail_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := StyleBoxLine.new()
	line.color = Color("#a17f50")
	rail_line.add_theme_stylebox_override("separator", line)
	home_view.add_child(rail_line)
	home_caption = _label("3D-SCHACH  /  LOKALES SPIEL", 12, false, home_view)
	home_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_caption.add_theme_color_override("font_color", Art.MUTED)
	play_nav = _button("Spielen", "play", func() -> void: page_requested.emit(true), home_view, true)
	resume = _button("Fortsetzen", "resume", func() -> void: resume_requested.emit(), home_view)
	resume.tooltip_text = "Gespeicherte Partie fortsetzen"
	settings_button = _button("Einstellungen", "settings", func() -> void: settings_requested.emit(settings_button), home_view)
	footer = _label("STEIN & KRONE  ·  LOKALES 3D-SCHACH", 11)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Art.MUTED)

func _make_gallery() -> void:
	shelf = Panel.new()
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.clip_contents = true
	shelf.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(shelf)
	shelf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shelf.hide()
	skin_nav = _button("Zurück", "left", func() -> void: page_requested.emit(false), shelf)
	eyebrow = _label("STEIN & KRONE  /  PARTIE", 12, false, shelf)
	eyebrow.add_theme_color_override("font_color", Art.GOLD)
	shelf_title = _label("Spielwelt wählen", 36, true, shelf)
	shelf_title.add_theme_color_override("font_color", Color("#f0d19a"))
	count = _label("", 13, false, shelf)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_color", Art.MUTED)
	scroller = ScrollContainer.new()
	# A disabled horizontal axis propagates the grid's previous minimum width
	# into the scroll container during a resize. Keep that axis hidden instead.
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroller.follow_focus = true
	scroller.clip_contents = true
	shelf.add_child(scroller)
	cards = GridContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 12)
	scroller.add_child(cards)
	for pack in choices:
		_make_card(pack)
	world_title = _label("", 20, true, shelf)
	world_title.add_theme_color_override("font_color", Art.GOLD)
	world_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	world_subtitle = _label("", 13, false, shelf)
	world_subtitle.add_theme_color_override("font_color", Art.MUTED)
	world_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	action = _button("Partie starten", "", func() -> void: new_requested.emit(), shelf, true)
	action.add_theme_font_override("font", headline if headline != null else ThemeDB.fallback_font)
	action.add_theme_font_size_override("font_size", 17)
	action.add_theme_stylebox_override("normal", _metal_button(BUTTON_NORMAL))
	action.add_theme_stylebox_override("hover", _metal_button(BUTTON_HOVER))
	action.add_theme_stylebox_override("pressed", _metal_button(BUTTON_PRESSED))
	action.add_theme_stylebox_override("hover_pressed", _metal_button(BUTTON_PRESSED))

func _make_card(pack: Pack) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.tooltip_text = pack.display_name
	button.accessibility_name = pack.display_name
	button.pressed.connect(func() -> void:
		feedback_timer.stop()
		pending_feedback = ""
		skin_chosen.emit(pack.id))
	button.mouse_entered.connect(_queue_card_feedback.bind(pack.id))
	button.focus_entered.connect(_queue_card_feedback.bind(pack.id))
	button.mouse_exited.connect(_end_card_feedback.bind(pack.id))
	button.focus_exited.connect(_end_card_feedback.bind(pack.id))
	cards.add_child(button)
	buttons[pack.id] = button
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.texture = CARDS.get(pack.id, pack.menu_portrait) as Texture2D
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 10
	picture.offset_right = -10
	picture.offset_top = 9
	picture.offset_bottom = -43
	var caption := _label(pack.display_name, 15, false, button)
	caption.name = "Caption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -40
	caption.offset_bottom = -4
	caption.offset_left = 8
	caption.offset_right = -8
	var mark := TextureRect.new()
	mark.name = "SelectionMark"
	mark.texture = _icon("check")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.offset_left = -27
	mark.offset_right = -7
	mark.offset_top = 5
	mark.offset_bottom = 27
	_wire_motion(button, picture)

func _metal_button(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 13)
		style.set_content_margin(side, 9)
	return style


func _wire_motion(button: Button, visual: Control) -> void:
	motion_targets.append(visual)
	visual.resized.connect(func() -> void: visual.pivot_offset = visual.size * 0.5)
	button.mouse_entered.connect(_motion_state.bind(button, visual))
	button.mouse_exited.connect(_motion_state.bind(button, visual))
	button.focus_entered.connect(_motion_state.bind(button, visual))
	button.focus_exited.connect(_motion_state.bind(button, visual))
	button.button_down.connect(_motion_to.bind(visual, 0.975))
	button.button_up.connect(_motion_state.bind(button, visual))

func _motion_state(button: Button, visual: Control) -> void:
	var highlighted := button.is_hovered() or button.has_focus()
	var amount := 1.025 if highlighted else 1.0
	_motion_to(visual, amount)

func _motion_to(visual: Control, amount: float) -> void:
	var previous_tween: Tween = visual.get_meta("menu_motion") if visual.has_meta("menu_motion") else null
	if previous_tween != null:
		previous_tween.kill()
	if reduced_motion or not is_visible_in_tree() or suspended:
		visual.scale = Vector2.ONE
		return
	visual.pivot_offset = visual.size * 0.5
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "scale", Vector2.ONE * amount, 0.12)
	visual.set_meta("menu_motion", tween)

func _icon(kind: String) -> Texture2D:
	if icons.has(kind):
		return icons[kind]
	if kind == "crown":
		var emblem_svg := '''<svg xmlns="http://www.w3.org/2000/svg" width="96" height="80" viewBox="0 0 64 52">
			<defs><linearGradient id="gold" x1="0" y1="0" x2="0.16" y2="1">
			<stop offset="0" stop-color="#fff1bb"/><stop offset="0.29" stop-color="#e8b866"/>
			<stop offset="0.52" stop-color="#a56b26"/><stop offset="0.71" stop-color="#f3d28a"/>
			<stop offset="1" stop-color="#b27c32"/></linearGradient></defs>
			<path d="M8 16l11 9 6-14 7 11 7-11 6 14 11-9-5 20H13z" fill="url(#gold)" stroke="#f4d28c" stroke-width="1.5" stroke-linejoin="round"/>
			<path d="M14 37q18-4 36 0l-1 6q-17-3-34 0z" fill="url(#gold)" stroke="#976026" stroke-width="1.2"/>
			<path d="M16 46q16-3 32 0" fill="none" stroke="#e9bb69" stroke-width="2" stroke-linecap="round"/>
			<g fill="#fbe3a0" stroke="#a76c2b" stroke-width="1"><circle cx="8" cy="15" r="2.5"/>
			<circle cx="25" cy="10" r="2.5"/><circle cx="39" cy="10" r="2.5"/><circle cx="56" cy="15" r="2.5"/></g>
			<path d="M32 23l3 5-3 5-3-5z" fill="#1e676c" stroke="#f9d991" stroke-width="1.2"/>
			<path d="M16 32q16-4 32 0" fill="none" stroke="#fff0ad" stroke-width="1" opacity="0.85"/>
			</svg>'''
		var emblem_image := Image.new()
		if emblem_image.load_svg_from_string(emblem_svg) == OK:
			var emblem_texture := ImageTexture.create_from_image(emblem_image)
			icons[kind] = emblem_texture
			return emblem_texture
	var paths := {
		"crown": '<path fill="#dcb982" stroke="#f6db9e" stroke-width="1" d="M3 8l5 4 4-8 4 8 5-4-2 10H5z"/><path d="M5 21h14"/>',
		"play": '<path fill="#dcb982" d="M7 4l13 8-13 8z"/>',
		"resume": '<path d="M4 10a8 8 0 1 1 2 8M4 5v5h5m3-3v5l3 2"/>',
		"skins": '<path d="M4 19h16M6 17c0-4 3-6 6-7l-3-3 5-4 5 5-2 3 2 6z"/><circle cx="15" cy="7" r="1"/>',
		"settings": '<path d="M12 2v3m0 14v3M2 12h3m14 0h3M5 5l2 2m10 10 2 2M5 19l2-2M17 7l2-2"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/>',
		"left": '<path d="M15 5l-7 7 7 7"/>',
		"right": '<path d="M9 5l7 7-7 7"/>',
		"check": '<path d="M4.5 12l5 5L19.5 7"/>',
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><g fill="none" stroke="#dcb982" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % paths[kind]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	icons[kind] = texture
	return texture


func set_state(id: String, show_skins: bool, has_resume: bool) -> void:
	var changed := selected != id or skins_page != show_skins or can_resume != has_resume
	selected = id
	skins_page = show_skins
	can_resume = has_resume
	if built and changed:
		_sync()
		_layout()
		if skins_page and buttons.has(id):
			scroller.ensure_control_visible.call_deferred(buttons[id])

func set_suspended(value: bool) -> void:
	suspended = value
	_activity()

func set_light_preference(enabled: bool) -> void:
	intense_lights = enabled
	queue_redraw()

func set_motion_preference(reduced: bool) -> void:
	reduced_motion = reduced
	if reduced:
		_reset_motion()

func _reset_motion() -> void:
	if shelf_fade != null:
		shelf_fade.kill()
	if is_instance_valid(shelf):
		shelf.modulate.a = 1.0
	for visual in motion_targets:
		var tween: Tween = visual.get_meta("menu_motion") if visual.has_meta("menu_motion") else null
		if tween != null:
			tween.kill()
		visual.scale = Vector2.ONE

func _activity() -> void:
	if suspended or not is_visible_in_tree():
		if is_instance_valid(feedback_timer):
			feedback_timer.stop()
		pending_feedback = ""
		last_feedback = ""
		_reset_motion()

func _queue_card_feedback(id: String) -> void:
	if not skins_page or suspended or not is_visible_in_tree() or id == selected or id == last_feedback:
		return
	pending_feedback = id
	feedback_timer.start()

func _end_card_feedback(id: String) -> void:
	if not buttons.has(id):
		return
	var button := buttons[id]
	if button.has_focus() or button.is_hovered():
		return
	if pending_feedback == id:
		feedback_timer.stop()
		pending_feedback = ""
	if last_feedback == id:
		last_feedback = ""

func _send_card_feedback() -> void:
	var id := pending_feedback
	pending_feedback = ""
	if not skins_page or suspended or not is_visible_in_tree() or id == selected or not buttons.has(id):
		return
	var button := buttons[id]
	if button.has_focus() or button.is_hovered():
		last_feedback = id
		preview_feedback.emit()

func _sync() -> void:
	if not built:
		return
	var was_gallery := shelf.visible
	if not skins_page:
		feedback_timer.stop()
		pending_feedback = ""
		last_feedback = ""
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and ((not skins_page and shelf.is_ancestor_of(focused)) or (skins_page and home_view.is_ancestor_of(focused))):
		focused.release_focus()
	home_view.visible = not skins_page
	footer.visible = not skins_page
	shelf.visible = skins_page
	if shelf_fade != null:
		shelf_fade.kill()
	shelf.modulate.a = 1.0
	if skins_page and not was_gallery and not reduced_motion and not suspended and is_visible_in_tree():
		shelf.modulate.a = 0.0
		shelf_fade = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		shelf_fade.tween_property(shelf, "modulate:a", 1.0, 0.2)
	resume.visible = can_resume
	for id in buttons:
		var button := buttons[id]
		var picked := id == selected
		button.add_theme_stylebox_override("normal", card_selected if picked else card_idle)
		button.add_theme_stylebox_override("hover", card_hover)
		button.add_theme_stylebox_override("pressed", card_pressed)
		button.add_theme_stylebox_override("hover_pressed", card_pressed)
		button.add_theme_stylebox_override("focus", card_selected_focus if picked else card_focus)
		(button.get_node("SelectionMark") as Control).visible = picked
		(button.get_node("Caption") as Label).add_theme_color_override("font_color", Color("#ffe0a0") if picked else Art.TEXT)
	for i in range(choices.size()):
		var pack := choices[i]
		if pack.id == selected:
			world_title.text = pack.display_name
			world_subtitle.text = pack.menu_summary
			count.text = "%02d / %02d" % [i + 1, choices.size()]
			break

func focus_default() -> void:
	if not built:
		return
	var target: Control = buttons.get(selected, skin_nav) if skins_page else play_nav
	if target.is_visible_in_tree():
		target.grab_focus()
		if skins_page and buttons.has(selected):
			scroller.ensure_control_visible.call_deferred(target)

func _layout() -> void:
	if not built or size.x < 10 or size.y < 10:
		return
	_layout_home()
	_layout_gallery()
	queue_redraw()

func _layout_home() -> void:
	var short := size.y < 490
	var width := minf(440, maxf(120, size.x - 32))
	var x := (size.x - width) * 0.5
	var logo_h := 46.0 if short else 66.0
	var title_h := 38.0 if short else 59.0
	var button_h := 42.0 if short else 51.0
	var gap := 6.0 if short else 10.0
	var nav_count := 3 if can_resume else 2
	var plate_h := logo_h + title_h + 23 + nav_count * button_h + (nav_count - 1) * gap + (24 if short else 56)
	var y := maxf(8, (size.y - plate_h) * 0.5)
	home_plate.position = Vector2(x, y)
	home_plate.size = Vector2(width, plate_h)
	emblem.position = Vector2(x + (width - logo_h * 1.3) * 0.5, y + (8 if short else 18))
	emblem.size = Vector2(logo_h * 1.3, logo_h)
	brand.add_theme_font_size_override("font_size", 28 if short or width < 330 else 43)
	brand.position = Vector2(x + 6, emblem.position.y + logo_h)
	brand.size = Vector2(width - 12, title_h)
	rail_line.position = Vector2(x + 22, brand.position.y + title_h + 1)
	rail_line.size = Vector2(width - 44, 5)
	var nav_y := rail_line.position.y + (9 if short else 15)
	var nav_w := width - (24 if short else 60)
	for button: Button in [play_nav, resume, settings_button]:
		if not button.visible:
			continue
		button.position = Vector2(x + (width - nav_w) * 0.5, nav_y)
		button.size = Vector2(nav_w, button_h)
		button.add_theme_font_size_override("font_size", 14 if short else 18)
		nav_y += button_h + gap
	home_caption.visible = not short
	home_caption.position = Vector2(x + 6, nav_y + 4)
	home_caption.size = Vector2(width - 12, 18)
	footer.visible = not short and not skins_page
	footer.position = Vector2(0, size.y - 30)
	footer.size = Vector2(size.x, 20)

func _layout_gallery() -> void:
	var narrow := size.x < 600
	var short := size.y < 500
	var width := minf(1160, maxf(100, size.x - (24 if narrow else 64)))
	var x := (size.x - width) * 0.5
	var margin := 10.0 if short else 24.0
	var header_h := 47.0 if short else 76.0
	var footer_h := 48.0 if short else 70.0
	var back_w := 102.0 if narrow else 110.0
	skin_nav.position = Vector2(x, margin)
	skin_nav.size = Vector2(back_w, 34 if short else 42)
	skin_nav.add_theme_font_size_override("font_size", 13 if narrow else 16)
	eyebrow.visible = not short and not narrow
	eyebrow.position = Vector2(x + back_w + 14, margin - 2)
	eyebrow.size = Vector2(width - back_w - 20, 19)
	shelf_title.add_theme_font_size_override("font_size", 21 if narrow or short else 32)
	shelf_title.position = Vector2(x + back_w + 12, margin + (0 if short or narrow else 17))
	shelf_title.size = Vector2(maxf(50, width - back_w - (16 if narrow else 110)), 34 if short or narrow else 40)
	count.visible = not narrow and not short
	count.position = Vector2(x + width - 90, margin + 18)
	count.size = Vector2(90, 28)
	var footer_y := size.y - margin - footer_h
	var scroll_y := margin + header_h
	var scroll_h := maxf(35, footer_y - scroll_y - 8)
	scroller.position = Vector2(x, scroll_y)
	scroller.size = Vector2(width, scroll_h)
	var min_card := 120.0 if narrow else 170.0
	var columns := clampi(floori((width + 12) / (min_card + 12)), 1, 5)
	columns = mini(columns, maxi(1, choices.size()))
	cards.columns = columns
	var scrollbar_w := maxf(12.0, scroller.get_v_scroll_bar().get_combined_minimum_size().x)
	var card_w := (width - 12 * (columns - 1) - scrollbar_w - 4) / columns
	var card_h := clampf(card_w * 0.96, 104 if short else 128, 240)
	var rows := ceili(float(choices.size()) / columns)
	var grid_h := rows * card_h + maxi(0, rows - 1) * 12
	if grid_h + 8 < scroll_h:
		scroller.position.y += (scroll_h - grid_h - 8) * 0.5
		scroller.size.y = grid_h + 8
	for button: Button in buttons.values():
		button.custom_minimum_size = Vector2(card_w, card_h)
		var caption := button.get_node("Caption") as Label
		caption.add_theme_font_size_override("font_size", 12 if narrow else 15)
	scroller.scroll_horizontal = 0
	var action_w := minf(154 if narrow else 194, width * 0.52)
	action.position = Vector2(x + width - action_w, footer_y + (5 if short else 11))
	action.size = Vector2(action_w, 36 if short else 48)
	action.add_theme_font_size_override("font_size", 13 if narrow else 17)
	world_title.add_theme_font_size_override("font_size", 14 if narrow or short else 20)
	world_title.position = Vector2(x, footer_y + (7 if short else 8))
	world_title.size = Vector2(maxf(10, width - action_w - 12), 25 if short else 30)
	world_subtitle.visible = not short and not narrow
	world_subtitle.position = Vector2(x, footer_y + 37)
	world_subtitle.size = Vector2(maxf(10, width - action_w - 12), 22)

func _draw() -> void:
	if size.x < 1 or size.y < 1:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a171c"))
	draw_texture_rect(Rail, Rect2(Vector2.ZERO, size), true, Color(1, 1, 1, 0.83 if intense_lights else 0.60))
	var shade := Color("#071217")
	var edge := Color(shade, 0.46)
	var clear := Color(shade, 0.04)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([edge, clear, edge, clear]))
	var ink := Color("#ad875154")
	var inset := 12.0 if size.x < 600 else 22.0
	var length := 16.0 if size.x < 600 else 33.0
	for corner: Vector2 in [Vector2(inset, inset), Vector2(size.x - inset, inset),
		Vector2(inset, size.y - inset), size - Vector2(inset, inset)]:
		var d := Vector2(1 if corner.x < size.x * 0.5 else -1, 1 if corner.y < size.y * 0.5 else -1)
		draw_line(corner, corner + Vector2(d.x * length, 0), ink, 1, true)
		draw_line(corner, corner + Vector2(0, d.y * length), ink, 1, true)
