extends CanvasLayer

signal reset_requested
signal new_requested
signal continue_requested
signal menu_requested(show_play: bool)
signal promotion_selected(piece: String)
signal action_requested(action: String)
signal layout_requested
signal sound_levels_changed(effects: float, ambience: float)
signal visual_preferences_changed(reduced: bool, shake: bool, lights: bool)
signal film_preferences_changed(speed: float, intensity: float)
signal pause_changed(paused: bool)
signal skip_requested
signal rematch_requested(skin_id: String, first_player_white: bool)
signal intro_reveal_finished

const PolishProfile = preload("res://polish_profile.gd")
const Art = preload("res://art_ui.gd")
const Crown = preload("res://crown_emblem.gd")
const Front = preload("res://menu_front.gd")
const Pack = preload("res://presentation_pack.gd")
const Overview = preload("res://match_overview.gd")
const History = preload("res://match_history.gd")
const ChessIcons = preload("res://chess_ui_icons.gd")
const MENU_FEEDBACK = preload("res://audio/tritt.res")
const SHORT_SKIN_NAMES := {"forest": "Wald", "forge": "Vulkan", "winter": "Winter"}

enum Page { MENU, DEMO, MATCH }
enum Modal { NONE, PAUSE, SETTINGS, PROMOTION, CONFIRM, REMATCH, OVERVIEW, START }

var polish: PolishProfile
var skin_choices: Array[Pack] = []
var game_accent := Art.GOLD
var game_surface := Art.INK
var feedback_stream: AudioStream
var game_buttons: Dictionary[Button, bool] = {}

var page := Page.MENU
var active_modal := Modal.NONE
var settings_return := Modal.NONE
var confirm_return := Modal.NONE
var overlay_closing := false
var game_paused := false
var reduced_motion := false
var game_locked := false
var game_finished := false
var choosing_promotion := false
var skip_available := false
var film_mode := false
var stage_area := Rect2()

var root: Control
var front: Front
var game_ui: Control
var brand: HBoxContainer
var state_font: SystemFont
var board_cover: ColorRect
var room_cut: ColorRect
var brand_title: Label
var turn_medal: PanelContainer
var board_arrival: ColorRect
var arrival_tween: Tween
var bar: PanelContainer
var turn_badge: TextureRect
var state_title: Label
var state_detail: Label
var status_track: ProgressBar
var notice: Label
var start_label: Label
var start_progress: ProgressBar
var start_cancel: Button
var intro_hint_layer: CanvasLayer
var intro_reveal_tween: Tween
var pause_button: Button
var skip_button: Button
var overview_button: Button
var overview: Overview
var wide_overview := false
var sidebar_open := true
var overview_tween: Tween
var rematch_button: Button
var reset: Button
var result_card: PanelContainer
var result_text: Label
var result_tween: Tween
var state_tween: Tween
var feedback_player: AudioStreamPlayer
var feedback_stopped := false

var overlay: ColorRect
var panels: Dictionary[Modal, PanelContainer] = {}
var overlay_tween: Tween
var overlay_opener: Control
var pause_heading: Label
var pause_hint: Label
var resume_button: Button
var pause_settings: Button
var pause_exit: Button
var action_list: VBoxContainer
var claim_button: Button
var offer_button: Button
var resign_button: Button

var tabs: Array[Button] = []
var settings_tab := 0
var settings_accent := Art.GOLD
var settings_sections: Array[VBoxContainer] = []
var settings_done: Button
var settings_tween: Tween
var effects_slider: HSlider
var ambience_slider: HSlider
var film_speed_slider: HSlider
var film_intensity_slider: HSlider
var film_speed_value: Label
var film_intensity_value: Label
var sound_values: Array[Label] = []
var reduced_option: CheckButton
var shake_option: CheckButton
var lights_option: CheckButton

var promotion_buttons: Array[Button] = []
var promotion_cancel: Button
var confirm_message: Label
var confirm_heading: Label
var confirm_ok: Button
var confirm_cancel: Button
var confirm_action := ""
var rematch_colors: Array[Button] = []
var rematch_skins: Array[Button] = []
var rematch_skin_label: Label
var rematch_skin_index := 0
var rematch_first_white := true
var rematch_portrait: TextureRect
var rematch_cancel: Button
var rematch_start: Button
var rematch_intro: Tween
var rematch_swapped_white := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var theme := Theme.new()
	theme.default_font = Art.font(PackedStringArray(["Segoe UI", "Arial", "sans-serif"]))
	theme.default_font_size = 16
	root.theme = theme
	state_font = Art.font(PackedStringArray(["Georgia", "Cambria", "serif"]))
	feedback_player = AudioStreamPlayer.new()
	feedback_player.stream = feedback_stream
	feedback_player.max_polyphony = 2
	add_child(feedback_player)

	board_cover = _screen_color(root, Color("#101d22"))
	board_cover.set_anchors_preset(Control.PRESET_TOP_LEFT)
	board_cover.hide()
	room_cut = _screen_color(root, Color("#0a1419"))
	room_cut.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room_cut.hide()
	game_ui = Control.new()
	game_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(game_ui)
	game_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_game_ui()
	board_arrival = _screen_color(root, Color("#0c171c"))
	board_arrival.hide()
	front = Front.new()
	front.polish = polish
	front.skin_choices = skin_choices
	front.headline_font = state_font
	front.dress_button = _style_button
	root.add_child(front)
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front.play_new.connect(func() -> void: new_requested.emit())
	front.play_continue.connect(func() -> void: continue_requested.emit())
	front.open_settings.connect(_open_settings)
	front.feedback.connect(_ui_sound)
	front.preview_feedback.connect(_ui_preview_sound)
	front.skin_confirmed.connect(_ui_sound)
	front.hide()
	game_ui.hide()

	notice = _label("", 14, Art.GOLD)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_shadow_color", Color("#030608"))
	notice.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(notice)
	notice.hide()
	overlay = _screen_color(root, Color("#060e13b9"))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.hide()
	_build_pause()
	_build_settings()
	_build_promotion()
	_build_confirmation()
	_build_rematch()
	_build_start()
	panels[Modal.OVERVIEW] = overview


func set_game_skin(accent: Color, surface: Color, voice: AudioStream) -> void:
	game_accent = accent
	game_surface = surface
	feedback_stream = voice
	bar.add_theme_stylebox_override("panel", Art.panel(surface, accent.darkened(0.52), 10))
	result_card.add_theme_stylebox_override("panel", Art.surface(surface, accent.darkened(0.24), 6, 10.0))
	state_title.add_theme_color_override("font_color", accent)
	result_text.add_theme_color_override("font_color", accent)
	status_track.add_theme_stylebox_override("fill", Art.surface(accent, accent, 2, 0))
	for kind in panels:
		if kind != Modal.OVERVIEW:
			panels[kind].add_theme_stylebox_override("panel", Art.panel(surface, accent.darkened(0.40), 19))
	for button in game_buttons:
		Art.dress(button, game_buttons[button], accent)


func _build_game_ui() -> void:
	brand = HBoxContainer.new()
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_theme_constant_override("separation", 6)
	var emblem := Crown.new()
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.custom_minimum_size = Vector2(30, 30)
	brand.add_child(emblem)
	brand_title = _heading("Stein & Krone", 19)
	brand.add_child(brand_title)
	game_ui.add_child(brand)
	pause_button = _button("Pause", _open_pause)
	pause_button.icon = ChessIcons.pause()
	pause_button.add_theme_constant_override("icon_max_width", 18)
	pause_button.accessibility_description = "Pausenmenü öffnen"
	pause_button.tooltip_text = "Pausenmenü (Esc)"
	game_ui.add_child(pause_button)
	overview_button = _button("Übersicht", _toggle_overview)
	overview_button.toggle_mode = true
	overview_button.tooltip_text = "Zugverlauf und geschlagene Figuren"
	game_ui.add_child(overview_button)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Art.panel(game_surface, game_accent.darkened(0.52), 10))
	game_ui.add_child(bar)
	var content := _column(3)
	bar.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	content.add_child(row)
	turn_medal = PanelContainer.new()
	turn_medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(turn_medal)
	turn_badge = ChessIcons.rect(ChessIcons.piece("k"), Vector2(25, 23))
	turn_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turn_medal.add_child(turn_badge)
	var copy := _column(3)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(copy)
	state_title = _heading("", 19, game_accent)
	state_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(state_title)
	state_detail = _label("", 13, Art.MUTED)
	state_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(state_detail)
	var side_actions := HBoxContainer.new()
	side_actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(side_actions)
	skip_button = _button("Überspringen", func() -> void: skip_requested.emit(), true)
	reset = _button("Zurücksetzen", func() -> void: reset_requested.emit())
	rematch_button = _button("Revanche", _open_rematch, true)
	side_actions.add_child(skip_button)
	side_actions.add_child(reset)
	side_actions.add_child(rematch_button)
	status_track = ProgressBar.new()
	status_track.max_value = 1.0
	status_track.show_percentage = false
	status_track.custom_minimum_size.y = 3
	status_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_track.add_theme_stylebox_override("background", Art.surface(Color("#29363a"), Color("#29363a"), 2, 0))
	status_track.add_theme_stylebox_override("fill", Art.surface(game_accent, game_accent, 2, 0))
	content.add_child(status_track)
	content.minimum_size_changed.connect(func() -> void: layout_requested.emit())
	status_track.hide()
	skip_button.hide()
	reset.hide()
	rematch_button.hide()
	overview = Overview.new()
	overview.polish = polish
	overview.headline_font = state_font
	overview.style_button = _style_button
	overview.feedback.connect(_ui_sound)
	overview.close_requested.connect(_close_overview)
	overview.focus_targets_changed.connect(func() -> void:
		if active_modal == Modal.OVERVIEW:
			_update_modal_focus())
	game_ui.add_child(overview)
	overview.hide()
	result_card = PanelContainer.new()
	result_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_card.add_theme_stylebox_override("panel", Art.surface(game_surface, game_accent.darkened(0.24), 6, 10.0))
	result_text = _heading("", 24, game_accent)
	result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_card.add_child(result_text)
	game_ui.add_child(result_card)
	result_card.hide()


func _build_pause() -> void:
	var content := _modal_content(Modal.PAUSE)
	pause_heading = _heading("Pause", 32)
	content.add_child(pause_heading)
	pause_hint = _label("", 14, Art.MUTED)
	pause_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(pause_hint)
	resume_button = _button("Weiterspielen", _close_modal, true)
	content.add_child(resume_button)
	pause_settings = _button("Einstellungen", func() -> void: _open_settings(pause_settings))
	content.add_child(pause_settings)
	action_list = _column(7)
	content.add_child(action_list)
	action_list.add_child(HSeparator.new())
	action_list.add_child(_label("Partie", 13, Art.MUTED))
	claim_button = _button("Remis reklamieren", func() -> void:
		_close_modal(true, false)
		action_requested.emit("claim"))
	offer_button = _button("Remis anbieten", func() -> void: action_requested.emit("offer"))
	resign_button = _button("Aufgeben", func() -> void: action_requested.emit("resign"))
	action_list.add_child(claim_button)
	action_list.add_child(offer_button)
	action_list.add_child(resign_button)
	pause_exit = _button("Hauptmenü", func() -> void:
		_close_modal(true, false)
		menu_requested.emit(page == Page.DEMO))
	content.add_child(pause_exit)


func _build_settings() -> void:
	var content := _modal_content(Modal.SETTINGS)
	content.add_child(_heading("Einstellungen", 32))
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	content.add_child(tab_row)
	var group := ButtonGroup.new()
	for index in range(3):
		var tab := _button(["Ton", "Darstellung", "Film"][index], _select_settings_tab.bind(index))
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.append(tab)
		tab_row.add_child(tab)
	var audio := _column(15)
	content.add_child(audio)
	settings_sections.append(audio)
	effects_slider = _sound_slider(audio, "Zugeffekte")
	ambience_slider = _sound_slider(audio, "Atmosphäre")
	var view := _column(8)
	content.add_child(view)
	settings_sections.append(view)
	reduced_option = _visual_option(view, "Reduzierte Bewegung", "Ruhigere Übergänge. Kamerawackeln setzt vorübergehend aus.")
	var motion_hint := _label("Reduzierte Bewegung setzt Kamerawackeln vorübergehend aus.", 13, Art.MUTED)
	motion_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	view.add_child(motion_hint)
	shake_option = _visual_option(view, "Kamerawackeln", "Ein kurzer Impuls bei Schlägen und Matt.")
	lights_option = _visual_option(view, "Intensive Lichteffekte", "Stärkere Lichtakzente bei besonderen Zügen.")
	var film := _column(10)
	content.add_child(film)
	settings_sections.append(film)
	var film_hint := _label("Filmszenen individuell abstimmen. Kontakt und Klang bleiben synchron.", 14, Art.MUTED)
	film_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	film.add_child(film_hint)
	film_speed_slider = _film_slider(film, "Animationstempo", 50, 150, 100, true)
	film_intensity_slider = _film_slider(film, "Effektintensität", 0, 100, 100, false)
	settings_done = _button("Fertig", _leave_settings, true)
	content.add_child(settings_done)
	_style_settings(Art.GOLD)
	for index in range(1, settings_sections.size()):
		settings_sections[index].hide()
	tabs[0].set_pressed_no_signal(true)


func _build_promotion() -> void:
	var content := _modal_content(Modal.PROMOTION)
	content.add_child(_heading("Bauernumwandlung", 28))
	var options := GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override("h_separation", 8)
	options.add_theme_constant_override("v_separation", 8)
	content.add_child(options)
	for pair in [["Dame", "q"], ["Turm", "r"], ["Läufer", "b"], ["Springer", "n"]]:
		var symbol: String = pair[1]
		var button := _button(pair[0], func() -> void: promotion_selected.emit(symbol))
		button.add_theme_constant_override("icon_max_width", 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		promotion_buttons.append(button)
		options.add_child(button)
	promotion_cancel = _button("Abbrechen", func() -> void: action_requested.emit("cancel_promotion"))
	content.add_child(promotion_cancel)


func _build_confirmation() -> void:
	var content := _modal_content(Modal.CONFIRM)
	confirm_heading = _heading("", 27)
	content.add_child(confirm_heading)
	confirm_message = _label("", 16, Art.TEXT)
	confirm_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(confirm_message)
	confirm_cancel = _button("Abbrechen", _leave_confirmation)
	confirm_ok = _button("", _accept_confirmation, true)
	content.add_child(confirm_cancel)
	content.add_child(confirm_ok)


func _build_start() -> void:
	var content := _modal_content(Modal.START)
	content.add_child(_heading("Brett wird vorbereitet", 26))
	start_label = _label("", 16, Art.TEXT)
	start_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(start_label)
	start_progress = ProgressBar.new()
	start_progress.indeterminate = true
	start_progress.show_percentage = false
	start_progress.custom_minimum_size.y = 5.0
	content.add_child(start_progress)
	start_cancel = _button("Abbrechen", func() -> void: action_requested.emit("cancel_start"))
	content.add_child(start_cancel)


func show_starting(skin_name: String, opener: Control) -> void:
	overlay_opener = opener
	start_label.text = skin_name
	start_cancel.disabled = false
	start_progress.visible = not reduced_motion
	_show_modal(Modal.START, start_cancel)


func finish_starting() -> void:
	if active_modal == Modal.START:
		_close_modal(true)


func set_intro_active(active: bool) -> void:
	if intro_hint_layer == null:
		intro_hint_layer = CanvasLayer.new()
		intro_hint_layer.layer = 120
		add_child(intro_hint_layer)
		var blocker := Control.new()
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		intro_hint_layer.add_child(blocker)
		blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var hint := PanelContainer.new()
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.add_theme_stylebox_override("panel", Art.surface(game_surface, game_accent, 8, 11.0))
		intro_hint_layer.add_child(hint)
		hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		hint.offset_left = -282.0
		hint.offset_right = -16.0
		hint.offset_top = 16.0
		hint.offset_bottom = 60.0
		hint.add_child(_label("Klick / Leertaste · Überspringen", 15, Art.TEXT))
	# Preserve container layout and minimum sizes while the HUD is invisible.
	# Hiding the root makes wrapped labels report their unarranged minimum height.
	root.modulate.a = 0.0 if active else 1.0
	intro_hint_layer.visible = active

## The game keeps input blocked until the HUD has appeared.
func reveal_intro() -> void:
	if intro_reveal_tween != null:
		finish_intro_reveal()
	root.modulate.a = 0.0
	intro_reveal_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_reveal_tween.tween_property(root, "modulate:a", 1.0, 0.30)
	intro_reveal_tween.finished.connect(finish_intro_reveal)
	await intro_reveal_finished

## Also releases an awaiting caller when the player skips the intro.
func finish_intro_reveal() -> void:
	if intro_reveal_tween == null:
		return
	intro_reveal_tween.kill()
	intro_reveal_tween = null
	root.modulate.a = 1.0
	intro_reveal_finished.emit()


func show_start_cancelling() -> void:
	if active_modal == Modal.START:
		start_label.text = "Wird abgebrochen …"
		lock_start_confirmation()


func lock_start_confirmation() -> void:
	start_cancel.disabled = true


func _build_rematch() -> void:
	var content := _modal_content(Modal.REMATCH)
	content.add_theme_constant_override("separation", 6)
	content.add_child(_heading("Revanche", 27))
	rematch_portrait = TextureRect.new()
	rematch_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rematch_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rematch_portrait.custom_minimum_size.y = 96
	rematch_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rematch_portrait)
	rematch_skin_label = _label("Skin", 13, Art.MUTED)
	content.add_child(rematch_skin_label)
	var skins := HBoxContainer.new()
	skins.add_theme_constant_override("separation", 4)
	content.add_child(skins)
	for index in range(skin_choices.size()):
		var pack := skin_choices[index]
		var selector := _rematch_choice(SHORT_SKIN_NAMES.get(pack.id, pack.display_name), _rematch_preview.bind(index))
		selector.accessibility_name = pack.display_name
		selector.tooltip_text = pack.display_name
		skins.add_child(selector)
		rematch_skins.append(selector)
	content.add_child(_label("Wer spielt Weiß?", 13, Art.MUTED))
	var colors := HBoxContainer.new()
	colors.add_theme_constant_override("separation", 4)
	content.add_child(colors)
	for index in range(2):
		var label := "Person %d" % (index + 1)
		var selector := _rematch_choice(label, _choose_rematch_colors.bind(index == 0))
		selector.accessibility_name = "%s spielt Weiß" % label
		colors.add_child(selector)
		rematch_colors.append(selector)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	content.add_child(actions)
	rematch_cancel = _button("Abbrechen", _close_modal)
	rematch_start = _button("Partie starten", _start_rematch, true)
	for button in [rematch_cancel, rematch_start]:
		button.custom_minimum_size.y = 37
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)


func _rematch_choice(title: String, select: Callable) -> Button:
	var choice := _button(title, select)
	choice.toggle_mode = true
	choice.clip_text = true
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.custom_minimum_size.y = 32
	choice.add_theme_font_size_override("font_size", 13)
	return choice


func _open_rematch() -> void:
	if not rematch_button.is_visible_in_tree() or active_modal != Modal.NONE:
		return
	overlay_opener = rematch_button
	_choose_rematch_colors(rematch_swapped_white)
	_rematch_preview(rematch_skin_index, false)
	_show_modal(Modal.REMATCH, rematch_cancel)


func _rematch_preview(index: int, animate := true) -> void:
	if index < 0 or index >= skin_choices.size():
		return
	rematch_skin_index = index
	var pack := skin_choices[index]
	rematch_skin_label.text = "Skin · " + pack.display_name
	rematch_portrait.texture = pack.menu_portrait
	for choice in range(rematch_skins.size()):
		_style_rematch_choice(rematch_skins[choice], index == choice, skin_choices[choice].ui_accent)
	if rematch_intro != null:
		rematch_intro.kill()
	rematch_portrait.modulate.a = 1.0
	if animate and not reduced_motion:
		rematch_portrait.modulate.a = 0.60
		rematch_intro = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		rematch_intro.tween_property(rematch_portrait, "modulate:a", 1.0, _ui_seconds())


func _choose_rematch_colors(first_white: bool) -> void:
	rematch_first_white = first_white
	_style_rematch_choice(rematch_colors[0], first_white, game_accent)
	_style_rematch_choice(rematch_colors[1], not first_white, game_accent)


func _style_rematch_choice(button: Button, selected: bool, accent: Color) -> void:
	button.set_pressed_no_signal(selected)
	Art.dress(button, false, accent, true)
	if selected:
		var fill := Color("#25383b").lerp(accent, 0.20)
		button.add_theme_stylebox_override("pressed", Art.surface(fill, accent, 5, 5))
		button.add_theme_stylebox_override("hover_pressed", Art.surface(fill.lightened(0.06), accent, 5, 5))
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		var box := button.get_theme_stylebox(state) as StyleBoxFlat
		box.set_content_margin(SIDE_TOP, 4)
		box.set_content_margin(SIDE_BOTTOM, 4)
		box.set_content_margin(SIDE_LEFT, 4)
		box.set_content_margin(SIDE_RIGHT, 4)


func _start_rematch() -> void:
	if active_modal != Modal.REMATCH:
		return
	var chosen := skin_choices[rematch_skin_index]
	_close_modal(true, false)
	rematch_requested.emit(chosen.id, rematch_first_white)


func _modal_content(kind: Modal) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.panel(game_surface, game_accent.darkened(0.40), 19))
	overlay.add_child(panel)
	var content := _column(12)
	panel.add_child(content)
	panel.hide()
	panels[kind] = panel
	content.minimum_size_changed.connect(func() -> void:
		if active_modal == kind:
			_layout_modal.call_deferred())
	return content


func _open_pause() -> void:
	if page == Page.MENU or active_modal != Modal.NONE:
		return
	overlay_opener = pause_button
	_update_pause()
	_show_modal(Modal.PAUSE, resume_button)


func _update_pause() -> void:
	pause_heading.text = "Partie beendet" if game_finished else "Pause"
	pause_hint.text = "Demo-Stellung" if page == Page.DEMO else (
		"Die Zuganimation ist angehalten." if game_locked else "")
	pause_hint.visible = not pause_hint.text.is_empty()
	resume_button.text = "Zurück zum Brett" if game_finished else "Weiterspielen"
	pause_exit.text = "Zurück zu Spielen" if page == Page.DEMO else "Hauptmenü"
	pause_exit.disabled = game_locked
	action_list.visible = page == Page.MATCH and not game_locked and not game_finished
	_update_modal_focus()


func _open_settings(opener: Button) -> void:
	settings_return = active_modal
	if settings_return == Modal.NONE:
		overlay_opener = opener
	var accent := Art.GOLD if page == Page.MENU else game_accent
	var surface := Art.INK if page == Page.MENU else game_surface
	panels[Modal.SETTINGS].add_theme_stylebox_override("panel", Art.panel(surface, accent.darkened(0.40), 19))
	if accent != settings_accent:
		_style_settings(accent)
	_show_modal(Modal.SETTINGS, tabs[settings_tab])
	_select_settings_tab(settings_tab, false)


func _select_settings_tab(index: int, animate := true) -> void:
	settings_tab = index
	for tab_index in range(tabs.size()):
		tabs[tab_index].set_pressed_no_signal(tab_index == index)
	tabs[index].set_pressed_no_signal(true)
	for section in range(settings_sections.size()):
		settings_sections[section].visible = section == index
	if settings_tween != null:
		settings_tween.kill()
	var current := settings_sections[index]
	current.modulate.a = 1.0
	if animate and not reduced_motion:
		current.modulate.a = 0.48
		settings_tween = current.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		settings_tween.tween_property(current, "modulate:a", 1.0, _ui_seconds())
	_layout_modal()
	_update_modal_focus()


func _leave_settings() -> void:
	if settings_return == Modal.PAUSE:
		_show_modal(Modal.PAUSE, pause_settings)
	else:
		_close_modal()


func confirm(action: String, message: String, accept_label: String) -> void:
	confirm_action = action
	confirm_return = active_modal
	if active_modal == Modal.NONE:
		overlay_opener = get_viewport().gui_get_focus_owner()
	var accent := Art.GOLD if page == Page.MENU else game_accent
	var surface := Art.INK if page == Page.MENU else game_surface
	panels[Modal.CONFIRM].add_theme_stylebox_override("panel", Art.panel(surface, accent.darkened(0.40), 19))
	confirm_heading.text = {"replace": "Spielstand ersetzen", "accept_draw": "Remis vereinbaren",
		"confirm_resign": "Partie aufgeben"}.get(action, accept_label)
	Art.dress(confirm_ok, true, Art.OXIDE if action in ["replace", "confirm_resign"] else accent)
	confirm_message.text = message
	confirm_ok.text = accept_label
	_show_modal(Modal.CONFIRM, confirm_cancel)


func _accept_confirmation() -> void:
	var action := confirm_action
	_close_modal(true, false)
	action_requested.emit(action)


func _leave_confirmation() -> void:
	if confirm_return == Modal.PAUSE:
		var previous := offer_button if confirm_action == "accept_draw" else resign_button
		_show_modal(Modal.PAUSE, previous)
	else:
		_close_modal()


func _show_modal(kind: Modal, focus: Control) -> void:
	front.set_preview_suspended(true)
	if overlay_tween != null:
		overlay_tween.kill()
	var was_open := overlay.visible
	active_modal = kind
	overlay_closing = false
	for panel_kind in panels:
		if panels[panel_kind].get_parent() == overlay:
			panels[panel_kind].visible = panel_kind == active_modal
	overlay.show()
	var panel := panels[kind]
	_layout_modal()
	_update_modal_focus()
	(func() -> void:
		if active_modal == kind and is_instance_valid(focus) and focus.is_visible_in_tree():
			focus.grab_focus()).call_deferred()
	_sync_pause()
	overlay.modulate.a = 1.0 if was_open or kind == Modal.START else 0.0
	panel.modulate.a = 1.0
	panel.scale = Vector2.ONE
	if reduced_motion:
		overlay.modulate.a = 1.0
		return
	panel.modulate.a = 0.82 if kind == Modal.START else 0.42
	panel.scale = Vector2.ONE * 0.974
	overlay_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	overlay_tween.tween_property(overlay, "modulate:a", 1.0, _ui_seconds())
	overlay_tween.tween_property(panel, "modulate:a", 1.0, _ui_seconds())
	overlay_tween.tween_property(panel, "scale", Vector2.ONE, _ui_seconds()).set_trans(Tween.TRANS_BACK)


func _close_modal(immediate := false, restore_focus := true) -> void:
	if active_modal == Modal.NONE:
		return
	if overlay_tween != null:
		overlay_tween.kill()
	if reduced_motion or immediate:
		_finish_close_modal(restore_focus)
		return
	overlay_closing = true
	overlay_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	overlay_tween.tween_property(overlay, "modulate:a", 0.0, _ui_seconds() * 0.8)
	overlay_tween.tween_callback(_finish_close_modal.bind(restore_focus))


func _finish_close_modal(restore_focus: bool) -> void:
	if active_modal == Modal.OVERVIEW:
		overview.hide()
		overview_button.set_pressed_no_signal(false)
	active_modal = Modal.NONE
	overlay_closing = false
	overlay.hide()
	front.set_preview_suspended(false)
	_sync_pause()
	var previous := overlay_opener
	overlay_opener = null
	if restore_focus and is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus()


func _sync_pause() -> void:
	var should_pause := page != Page.MENU and (active_modal == Modal.PAUSE
		or (active_modal == Modal.SETTINGS and settings_return == Modal.PAUSE)
		or (active_modal == Modal.CONFIRM and confirm_return == Modal.PAUSE))
	if game_paused != should_pause:
		game_paused = should_pause
		pause_changed.emit(game_paused)


func _update_modal_focus() -> void:
	var candidates: Array[Control] = []
	match active_modal:
		Modal.PAUSE:
			candidates = [resume_button, pause_settings, claim_button, offer_button, resign_button, pause_exit]
		Modal.SETTINGS:
			candidates.assign(tabs)
			if settings_tab == 0:
				candidates.append_array([effects_slider, ambience_slider])
			elif settings_tab == 1:
				candidates.append_array([reduced_option, shake_option, lights_option])
			else:
				candidates.append_array([film_speed_slider, film_intensity_slider])
			candidates.append(settings_done)
		Modal.PROMOTION:
			candidates.assign(promotion_buttons)
			candidates.append(promotion_cancel)
		Modal.CONFIRM:
			candidates = [confirm_cancel, confirm_ok]
		Modal.REMATCH:
			candidates.assign(rematch_skins)
			candidates.append_array(rematch_colors)
			candidates.append_array([rematch_cancel, rematch_start])
		Modal.OVERVIEW:
			candidates = overview.focus_targets()
		Modal.START:
			candidates = [start_cancel]
	var controls: Array[Control] = []
	for control in candidates:
		var button := control as BaseButton
		if control.is_visible_in_tree() and (button == null or not button.disabled):
			controls.append(control)
	for index in range(controls.size()):
		var control := controls[index]
		var previous := control.get_path_to(controls[posmod(index - 1, controls.size())])
		var next := control.get_path_to(controls[(index + 1) % controls.size()])
		control.focus_previous = previous
		control.focus_next = next
		control.focus_neighbor_top = previous
		control.focus_neighbor_bottom = next
		control.focus_neighbor_left = previous
		control.focus_neighbor_right = next
	if active_modal == Modal.PROMOTION and promotion_buttons.size() == 4:
		for i in range(4):
			var button := promotion_buttons[i]
			var horizontal := button.get_path_to(promotion_buttons[i ^ 1])
			var vertical := button.get_path_to(promotion_buttons[i ^ 2])
			button.focus_neighbor_left = horizontal
			button.focus_neighbor_right = horizontal
			button.focus_neighbor_top = vertical if i >= 2 else button.get_path_to(button)
			button.focus_neighbor_bottom = vertical if i < 2 else button.get_path_to(promotion_cancel)
		promotion_cancel.focus_neighbor_top = promotion_cancel.get_path_to(promotion_buttons[2])


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not overlay_closing:
			match active_modal:
				Modal.PAUSE:
					_close_modal()
				Modal.SETTINGS:
					_leave_settings()
				Modal.PROMOTION:
					action_requested.emit("cancel_promotion")
				Modal.CONFIRM:
					_leave_confirmation()
				Modal.REMATCH:
					_close_modal()
				Modal.OVERVIEW:
					_close_overview()
				Modal.START:
					action_requested.emit("cancel_start")
				_:
					var focused := get_viewport().gui_get_focus_owner()
					if (wide_overview and sidebar_open and not game_locked and is_instance_valid(focused)
							and (focused == overview_button or overview.is_ancestor_of(focused))):
						_close_overview()
					elif page != Page.MENU:
						_open_pause()
					elif front.in_play_menu:
						front.open_home()
		get_viewport().set_input_as_handled()
	elif not blocks_board() and skip_button.is_visible_in_tree() and event.is_action_pressed("ui_select"):
		skip_requested.emit()
		get_viewport().set_input_as_handled()


func blocks_board() -> bool:
	return active_modal != Modal.NONE


func can_skip() -> bool:
	return skip_available and page != Page.MENU


func show_menu(can_continue: bool, show_play := false) -> void:
	_close_modal(true, false)
	page = Page.MENU
	_reset_overview()
	game_ui.hide()
	board_arrival.hide()
	front.show_front(can_continue, show_play)
	layout_requested.emit()


func show_demo() -> void:
	_show_game(Page.DEMO)


func show_match(restart := false, intro := false) -> void:
	_show_game(Page.MATCH, restart, intro)
	game_locked = false
	game_finished = false
	_update_game_actions()


func set_match_history(pack: Pack, entries: Array[History.Entry], first_white: bool) -> void:
	_reset_overview()
	overview.reset(entries, first_white)
	overview.apply_skin(pack)
	rematch_swapped_white = not first_white
	rematch_skin_index = maxi(0, skin_choices.find(pack))


func add_match_move(entry: History.Entry) -> void:
	overview.append_move(entry, not entry.captured.is_empty())


func _reset_overview() -> void:
	if overview_tween != null:
		overview_tween.kill()
	sidebar_open = true
	overview.modulate.a = 1.0
	overview_button.set_pressed_no_signal(false)


func _toggle_overview() -> void:
	if film_mode:
		return
	if active_modal == Modal.OVERVIEW or (wide_overview and sidebar_open):
		_close_overview()
		return
	if page != Page.MATCH or active_modal != Modal.NONE:
		return
	overview_button.set_pressed_no_signal(true)
	if wide_overview:
		sidebar_open = true
		overview.show()
		layout_requested.emit()
		if not reduced_motion:
			overview.modulate.a = 0.48
			overview_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			overview_tween.tween_property(overview, "modulate:a", 1.0, _ui_seconds())
		return
	overlay_opener = overview_button
	_show_modal(Modal.OVERVIEW, overview.close_button)


func _close_overview() -> void:
	if active_modal == Modal.OVERVIEW:
		_close_modal(true)
		return
	if not wide_overview or not sidebar_open:
		return
	sidebar_open = false
	if overview_tween != null:
		overview_tween.kill()
	overview.modulate.a = 1.0
	overview.hide()
	overview_button.set_pressed_no_signal(false)
	overview_button.grab_focus()
	layout_requested.emit()


func _show_game(next_page: Page, restart := false, intro := false) -> void:
	var arriving := restart or page != next_page
	_close_modal(true, false)
	page = next_page
	front.hide()
	game_ui.show()
	state_title.tooltip_text = ""
	_update_game_actions()
	if intro:
		if arrival_tween != null:
			arrival_tween.kill()
		board_arrival.hide()
	if arriving and not reduced_motion and not intro:
		if arrival_tween != null:
			arrival_tween.kill()
		board_arrival.show()
		board_arrival.modulate.a = 1.0
		arrival_tween = board_arrival.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		arrival_tween.tween_property(board_arrival, "modulate:a", 0.0, polish.ui_seconds * 1.7)
		arrival_tween.tween_callback(board_arrival.hide)
	layout_requested.emit()


func set_match(
	headline: String, detail: String, locked: bool, is_finished: bool,
	wants_promotion: bool, can_claim: bool, making_claim: bool, can_offer: bool, white: bool,
	white_highlight: bool
) -> void:
	game_locked = locked
	game_finished = is_finished
	turn_medal.visible = not is_finished and not result_card.visible
	turn_badge.show()
	turn_badge.texture = ChessIcons.piece("k" if white_highlight else "K")
	var badge_tint := Color("#e8d8b8") if white_highlight else Color("#243b45")
	turn_medal.add_theme_stylebox_override("panel", Art.surface(badge_tint, game_accent, 5, 0))
	_set_status(headline, detail, locked)
	claim_button.visible = can_claim or making_claim
	claim_button.text = "Remisantrag abbrechen" if making_claim else "Remis reklamieren"
	offer_button.visible = can_offer and not making_claim
	resign_button.visible = not making_claim
	if wants_promotion and not choosing_promotion:
		var symbols := "QRBN" if white else "qrbn"
		for index in range(promotion_buttons.size()):
			promotion_buttons[index].icon = ChessIcons.piece(symbols.substr(index, 1))
		_show_modal(Modal.PROMOTION, promotion_buttons[0])
	elif not wants_promotion and active_modal == Modal.PROMOTION:
		_close_modal()
	choosing_promotion = wants_promotion
	_update_game_actions()


func configure(move_text: String, explainer: String) -> void:
	game_finished = false
	turn_medal.hide()
	state_title.tooltip_text = explainer
	_set_status(move_text, explainer, false)
	game_locked = false
	_update_game_actions()


func set_state(value: String, animating: bool) -> void:
	game_locked = animating
	_set_status(value, "", animating)
	_update_game_actions()


func _set_status(headline: String, detail: String, locked: bool) -> void:
	if state_title.text != headline and not reduced_motion:
		if state_tween != null:
			state_tween.kill()
		state_title.modulate.a = 0.58
		state_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		state_tween.tween_property(state_title, "modulate:a", 1.0, _ui_seconds())
	state_title.text = headline
	state_detail.text = detail
	state_title.visible = not result_card.visible
	state_detail.visible = not detail.is_empty() and not result_card.visible
	if locked and not status_track.visible:
		status_track.value = 0.0
	status_track.visible = locked
	layout_requested.emit()


func set_animation_progress(amount: float) -> void:
	status_track.value = amount


func set_skip_available(enabled: bool) -> void:
	skip_available = enabled
	_update_game_actions()


## Temporarily hide the sidebar without changing the player's preferred state.
func set_film_mode(enabled: bool) -> void:
	if film_mode == enabled:
		return
	film_mode = enabled
	if enabled:
		overview.hide()
		overview_button.hide()
	layout_requested.emit()


func _update_game_actions() -> void:
	skip_button.visible = skip_available and page != Page.MENU
	reset.visible = page == Page.DEMO and not skip_available
	reset.disabled = game_locked
	rematch_button.visible = page == Page.MATCH and game_finished and not game_locked and not result_card.visible
	_update_pause()


func set_board_cover(opacity: float) -> void:
	board_cover.modulate.a = opacity
	board_cover.visible = opacity > 0.001


func set_room_cut(opacity: float) -> void:
	room_cut.modulate.a = opacity
	room_cut.visible = opacity > 0.001


func show_notice(message: String) -> void:
	notice.text = message
	notice.visible = not message.is_empty()
	layout_requested.emit()


func show_mate_result(value: String) -> void:
	if result_tween != null:
		result_tween.kill()
	result_card.visible = not value.is_empty()
	if not result_card.visible:
		state_title.show()
		state_detail.visible = not state_detail.text.is_empty()
		_update_game_actions()
		return
	state_title.hide()
	state_detail.hide()
	turn_medal.hide()
	state_title.text = value
	state_detail.text = ""
	result_text.text = value
	_position_result()
	result_card.modulate.a = 1.0 if reduced_motion else 0.0
	if not reduced_motion:
		result_tween = result_card.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		result_tween.tween_property(result_card, "modulate:a", 1.0, 0.19)


func retire_mate_result() -> void:
	if not result_card.visible or reduced_motion:
		show_mate_result("")
		return
	if result_tween != null:
		result_tween.kill()
	result_tween = result_card.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	result_tween.tween_property(result_card, "modulate:a", 0.0, 0.17)
	result_tween.tween_callback(show_mate_result.bind(""))


func _position_result() -> void:
	if not result_card.visible:
		return
	result_text.add_theme_font_size_override("font_size", 20 if stage_area.size.x < 520.0 else 29)
	result_card.reset_size()
	result_card.position = Vector2(stage_area.get_center().x - result_card.size.x * 0.5,
		stage_area.position.y + 7.0)


func _sound_slider(content: VBoxContainer, title: String) -> HSlider:
	var section := _column(4)
	content.add_child(section)
	var row := HBoxContainer.new()
	var label := _label(title, 16, Art.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := _label("0 %", 14, Art.GOLD)
	row.add_child(amount)
	sound_values.append(amount)
	section.add_child(row)
	var slider := HSlider.new()
	slider.accessibility_name = title
	slider.custom_minimum_size.y = 30
	slider.step = 1.0
	slider.tooltip_text = title
	var trough := Art.surface(Color("#283b3d"), Art.LINE, 4, 0)
	trough.content_margin_top = 3
	trough.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", trough)
	slider.value_changed.connect(func(value: float) -> void:
		amount.text = "%d %%" % int(value)
		sound_levels_changed.emit(effects_slider.value / 100.0, ambience_slider.value / 100.0))
	section.add_child(slider)
	return slider

func _film_slider(content: VBoxContainer, title: String, low: float, high: float,
		initial: float, is_speed: bool) -> HSlider:
	var section := _column(4)
	content.add_child(section)
	var row := HBoxContainer.new()
	section.add_child(row)
	var label := _label(title, 16, Art.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := _label("%d %%" % int(initial), 14, Art.GOLD)
	row.add_child(amount)
	if is_speed:
		film_speed_value = amount
	else:
		film_intensity_value = amount
	var slider := HSlider.new()
	slider.accessibility_name = title
	slider.tooltip_text = ("Tempo der Filmszenen" if is_speed else "Stärke der visuellen Filmreaktionen")
	slider.custom_minimum_size.y = 30
	slider.min_value = low
	slider.max_value = high
	slider.step = 5
	slider.value = initial
	var trough := Art.surface(Color("#283b3d"), Art.LINE, 4, 0)
	trough.content_margin_top = 3
	trough.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", trough)
	slider.value_changed.connect(func(value: float) -> void:
		amount.text = "%d %%" % roundi(value)
		if is_instance_valid(film_speed_slider) and is_instance_valid(film_intensity_slider):
			film_preferences_changed.emit(film_speed_slider.value / 100.0,
				film_intensity_slider.value / 100.0))
	section.add_child(slider)
	return slider


func _visual_option(content: VBoxContainer, label: String, hint: String) -> CheckButton:
	var option := CheckButton.new()
	option.text = label
	option.tooltip_text = hint
	option.accessibility_description = hint
	option.custom_minimum_size.y = 43
	_style_button(option, false, Art.GOLD)
	option.toggled.connect(func(_value: bool) -> void:
		_ui_sound()
		visual_preferences_changed.emit(reduced_option.button_pressed,
			shake_option.button_pressed, lights_option.button_pressed))
	content.add_child(option)
	return option


func _style_settings(accent: Color) -> void:
	settings_accent = accent
	Art.dress(settings_done, true, accent)
	for tab in tabs:
		Art.dress(tab, false, accent)
	var dimmed := accent.darkened(0.34)
	var track := Art.surface(dimmed, dimmed, 4, 0)
	var active_track := Art.surface(accent, accent, 4, 0)
	var knob := Art.slider_knob(accent)
	var active_knob := Art.slider_knob(accent.lightened(0.28))
	for slider in [effects_slider, ambience_slider, film_speed_slider, film_intensity_slider]:
		slider.add_theme_stylebox_override("grabber_area", track)
		slider.add_theme_stylebox_override("grabber_area_highlight", active_track)
		slider.add_theme_icon_override("grabber", knob)
		slider.add_theme_icon_override("grabber_highlight", active_knob)
	for amount in sound_values:
		amount.add_theme_color_override("font_color", accent)
	for amount in [film_speed_value, film_intensity_value]:
		amount.add_theme_color_override("font_color", accent)
	var switches := {
		"checked": Art.switch_texture(true, false, accent),
		"unchecked": Art.switch_texture(false, false, accent),
		"checked_disabled": Art.switch_texture(true, true, accent),
		"unchecked_disabled": Art.switch_texture(false, true, accent),
	}
	for option in [reduced_option, shake_option, lights_option]:
		Art.dress(option, false, accent)
		for icon in switches:
			option.add_theme_icon_override(icon, switches[icon])


func set_audio_levels(effects: float, ambience: float) -> void:
	effects_slider.set_value_no_signal(roundi(effects * 100.0))
	ambience_slider.set_value_no_signal(roundi(ambience * 100.0))
	sound_values[0].text = "%d %%" % int(effects_slider.value)
	sound_values[1].text = "%d %%" % int(ambience_slider.value)

func set_film_preferences(speed: float, intensity: float) -> void:
	film_speed_slider.set_value_no_signal(clampf(speed, 0.5, 1.5) * 100.0)
	film_intensity_slider.set_value_no_signal(clampf(intensity, 0.0, 1.0) * 100.0)
	film_speed_value.text = "%d %%" % roundi(film_speed_slider.value)
	film_intensity_value.text = "%d %%" % roundi(film_intensity_slider.value)


func set_visual_preferences(reduced: bool, shake: bool, lights: bool) -> void:
	reduced_motion = reduced
	overview.set_motion(reduced)
	front.set_preferences(reduced, lights)
	reduced_option.set_pressed_no_signal(reduced)
	shake_option.set_pressed_no_signal(shake)
	shake_option.disabled = reduced
	lights_option.set_pressed_no_signal(lights)
	if reduced:
		if overview_tween != null:
			overview_tween.kill()
		overview.modulate.a = 1.0
		if arrival_tween != null:
			arrival_tween.kill()
		board_arrival.hide()
	_update_modal_focus()


func stop_feedback() -> void:
	feedback_stopped = true
	feedback_player.stop()


var last_preview_sound_ms := -1000

func _ui_preview_sound() -> void:
	var now := Time.get_ticks_msec()
	if now - last_preview_sound_ms < 220:
		return
	last_preview_sound_ms = now
	_ui_sound(null, true)

func _ui_sound(selection: AudioStream = null, preview := false) -> void:
	if feedback_stopped:
		return
	var stream := selection
	if stream == null:
		stream = MENU_FEEDBACK if page == Page.MENU else feedback_stream
	if stream == null or effects_slider.value <= 0.0:
		return
	if feedback_player.stream != stream:
		feedback_player.stream = stream
	var gain := 0.24 if selection != null else 0.20
	if page == Page.MENU:
		# Preview stays quieter than a confirmed selection.
		gain = 0.075 if preview else (0.22 if selection != null else 0.17)
	feedback_player.volume_db = linear_to_db(effects_slider.value / 100.0 * gain)
	feedback_player.pitch_scale = (randf_range(1.16, 1.22) if preview else
		(randf_range(1.06, 1.13) if selection != null else randf_range(1.33, 1.43)))
	feedback_player.play()


func layout(viewport_size: Vector2) -> void:
	var portrait := viewport_size.x < 620.0
	var margin := 12.0 if viewport_size.x < 980.0 else 24.0
	var top := 11.0 if portrait else 15.0
	brand.position = Vector2(margin, top + 8.0)
	brand_title.visible = viewport_size.x >= 870.0
	pause_button.size = Vector2(91.0, 41.0)
	pause_button.position = Vector2(viewport_size.x - margin - pause_button.size.x, top)
	wide_overview = page == Page.MATCH and viewport_size.x >= 1060.0 and viewport_size.y >= 560.0
	var overview_parent := game_ui if wide_overview else overlay
	if overview.get_parent() != overview_parent:
		if active_modal == Modal.OVERVIEW:
			_close_modal(true)
		overview.reparent(overview_parent, false)
		overview.scale = Vector2.ONE
		overview.modulate.a = 1.0
		if wide_overview:
			for target in overview.focus_targets():
				target.focus_next = NodePath()
				target.focus_previous = NodePath()
				for direction in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
					target.set_focus_neighbor(direction, NodePath())
	var sidebar_visible := wide_overview and sidebar_open and not film_mode
	overview_button.visible = page == Page.MATCH and not film_mode
	overview_button.set_pressed_no_signal(sidebar_visible or active_modal == Modal.OVERVIEW)
	overview_button.size = Vector2(97.0, 41.0)
	overview_button.position = pause_button.position - Vector2(105.0, 0)
	var overview_width := clampf(viewport_size.x * 0.211, 233.0, 280.0)
	var bar_left := margin + (172.0 if brand_title.visible else 37.0)
	var bar_right := (overview_button.position.x if overview_button.visible else pause_button.position.x) - 8.0
	state_title.add_theme_font_size_override("font_size", 18 if viewport_size.x < 980.0 else 21)
	var preferred_width := 632.0 if page == Page.DEMO else 452.0
	var bar_width := viewport_size.x - margin * 2.0 if portrait else minf(preferred_width, bar_right - bar_left)
	bar.size.x = bar_width
	var bar_height := maxf(45.0, bar.get_combined_minimum_size().y)
	var bar_top := top
	if portrait:
		var reservation := 130.0 if page == Page.DEMO else maxf(75.0, bar_height + 12.0)
		var available := maxf(90.0, viewport_size.y - 78.0 - reservation - margin)
		var board_height := minf(available, viewport_size.x * 1.16)
		var offset := maxf(0.0, minf(38.0, (available - board_height) * 0.35))
		stage_area = Rect2(6.0, 65.0 + offset, viewport_size.x - 12.0, board_height)
		bar_top = stage_area.end.y + 8.0
	else:
		var stage_top := maxf(67.0, bar_height + top + 8.0)
		var sidebar_space := overview_width + 13.0 if sidebar_visible else 0.0
		stage_area = Rect2(margin, stage_top, viewport_size.x - margin * 2.0 - sidebar_space,
			maxf(60.0, viewport_size.y - stage_top - margin - 14.0))
	bar.size = Vector2(bar_width, bar_height)
	var bar_center := (viewport_size.x - bar_width) * 0.5
	if not portrait:
		bar_center = clampf(stage_area.get_center().x - bar_width * 0.5, bar_left, bar_right - bar_width)
	bar.position = Vector2(bar_center, bar_top)
	overview.visible = not film_mode and (sidebar_visible or active_modal == Modal.OVERVIEW)
	if sidebar_visible:
		overview.position = Vector2(viewport_size.x - overview_width - margin, stage_area.position.y)
		var room := viewport_size.y - stage_area.position.y - margin
		overview.arrange(Vector2(overview_width, minf(room, 570.0)), true, true)
	board_cover.position = stage_area.position
	board_cover.size = stage_area.size
	_position_result()
	var notice_width := minf(610.0, viewport_size.x - 28.0)
	notice.size = Vector2(notice_width, notice.get_combined_minimum_size().y)
	notice.position = Vector2((viewport_size.x - notice_width) * 0.5, viewport_size.y - notice.size.y - 8.0)
	_layout_modal()


func _layout_modal() -> void:
	if active_modal == Modal.NONE:
		return
	var panel := panels[active_modal]
	if active_modal == Modal.OVERVIEW:
		var rows := ceili(overview.entries.size() * 0.5)
		var preferred_height := clampf(262.0 + 30.0 * rows, 318.0, 426.0)
		overview.arrange(Vector2(minf(490.0, root.size.x - 26.0), minf(preferred_height, root.size.y - 26.0)), false, true)
		overview.position = (root.size - overview.size) * 0.5
		overview.pivot_offset = overview.size * 0.5
		return
	var ideal := 450.0 if active_modal == Modal.SETTINGS else (376.0 if active_modal == Modal.CONFIRM else 400.0)
	if active_modal == Modal.REMATCH:
		ideal = 378.0
		rematch_portrait.custom_minimum_size.y = clampf(root.size.y * 0.20, 72.0, 110.0)
	var width := minf(ideal, root.size.x - 26.0)
	panel.size.x = width
	panel.size = Vector2(width, panel.get_combined_minimum_size().y)
	panel.position = (root.size - panel.size) * 0.5
	panel.pivot_offset = panel.size * 0.5


func _button(text: String, run: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 43.0
	game_buttons[button] = primary
	_style_button(button, primary, game_accent)
	button.pressed.connect(func() -> void:
		_ui_sound()
		run.call())
	return button


func _style_button(button: Button, primary: bool, accent: Color, connect_motion := true) -> void:
	Art.dress(button, primary, accent)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not connect_motion:
		return
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.mouse_entered.connect(_button_motion.bind(button, 1.016))
	button.mouse_exited.connect(_button_motion.bind(button, 1.0))
	button.button_down.connect(_button_motion.bind(button, 0.968))
	button.button_up.connect(func() -> void: _button_motion(button, 1.016 if button.is_hovered() else 1.0))


func _button_motion(button: Button, stretch: float) -> void:
	if button.has_meta("motion"):
		var previous: Tween = button.get_meta("motion")
		previous.kill()
	if reduced_motion or button.disabled:
		button.scale = Vector2.ONE
		return
	var motion := button.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	button.set_meta("motion", motion)
	motion.tween_property(button, "scale", Vector2.ONE * stretch, _ui_seconds() * 0.75)


func _screen_color(parent: Control, color: Color) -> ColorRect:
	var region := ColorRect.new()
	region.color = color
	region.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(region)
	region.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return region


func _heading(text: String, size: int, color := Art.TEXT) -> Label:
	var label := _label(text, size, color)
	label.add_theme_font_override("font", state_font)
	return label


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _column(separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	return column


func _ui_seconds() -> float:
	return minf(0.09, polish.ui_seconds) if reduced_motion else polish.ui_seconds
