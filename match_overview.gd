extends PanelContainer

signal close_requested
signal feedback
signal focus_targets_changed

const Art = preload("res://art_ui.gd")
const History = preload("res://match_history.gd")
const ChessIcons = preload("res://chess_ui_icons.gd")
const Rules = preload("res://chess_rules.gd")
const Pack = preload("res://presentation_pack.gd")
const Profile = preload("res://polish_profile.gd")
const CAPTURE_ORDER := "qrbnp"
const CHIP_SURFACE := Color("#23383d")

class PreviewBoard extends Control:
	var entry: History.Entry
	var initial: Dictionary[Vector2i, String]
	var palette: Pack.Palette
	var coordinates: Font
	var accent := Art.GOLD
	var arrival := 0.0:
		set(value):
			arrival = value
			queue_redraw()

	func _draw() -> void:
		if palette == null:
			return
		var side := floorf(minf(size.x - 16.0, size.y - 16.0) / 8.0) * 8.0
		if side < 56.0:
			return
		var edge := (size - Vector2.ONE * side) * 0.5 + Vector2(4, -4)
		var tile := side / 8.0
		draw_rect(Rect2(edge, Vector2.ONE * side).grow(9.0), Color("#101d23"))
		draw_rect(Rect2(edge, Vector2.ONE * side).grow(9.0), accent.darkened(0.55), false, 1.0)
		var position := entry.board if entry != null else initial
		for row in range(8):
			for file in range(8):
				var square := Vector2i(file, 7 - row)
				var rect := Rect2(edge + Vector2(file, row) * tile, Vector2.ONE * tile)
				var tint := palette.light_tile.lerp(Color("#ece3cb"), 0.15) if (row + file) % 2 == 0 else (
					palette.dark_tile.lerp(Art.INK, 0.24))
				if entry != null and square == entry.target:
					tint = tint.lerp(accent, 0.53 + arrival * 0.26)
				draw_rect(rect, tint)
				if entry != null and square == entry.source:
					draw_rect(rect.grow(-1), accent.lightened(0.24), false, 1.2)
				var symbol: String = position.get(square, "")
				if not symbol.is_empty():
					var texture := ChessIcons.piece(symbol)
					if texture != null:
						draw_texture_rect(texture, rect.grow(-tile * 0.04), false)
		for index in range(8):
			draw_string(coordinates, edge + Vector2(-7.3, (index + 0.65) * tile), str(8 - index),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Art.MUTED)
			draw_string(coordinates, edge + Vector2((index + 0.35) * tile, side + 8.0), "abcdefgh"[index],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Art.MUTED)


var polish: Profile
var headline_font: Font
var style_button: Callable
var reduced_motion := false
var accent := Art.GOLD
var body: VBoxContainer
var title: Label
var board: PreviewBoard
var close_button: Button
var latest_button: Button
var preview_caption: Label
var sections: GridContainer
var scroller: ScrollContainer
var history_rows: VBoxContainer
var move_row: HBoxContainer
var empty_history: Label
var losses: Array[Label] = []
var empty_losses: Array[Label] = []
var chips: Dictionary[String, PanelContainer] = {}
var counters: Dictionary[String, Label] = {}
var counts: Dictionary[String, int] = {}
var entries: Array[History.Entry] = []
var move_buttons: Array[Button] = []
var selected := -1
var inspected := -1
var selection_tween: Tween
var capture_tween: Tween
var flashed_chip: PanelContainer
var previous_extent := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	title = _label("Partieübersicht", 24, Art.TEXT)
	title.add_theme_font_override("font", headline_font)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	close_button = _button("×", func() -> void: close_requested.emit())
	close_button.custom_minimum_size = Vector2(34, 32)
	close_button.tooltip_text = "Übersicht schließen"
	close_button.accessibility_name = close_button.tooltip_text
	header.add_child(close_button)
	var captures := _label("Geschlagene Figuren", 12, Art.MUTED)
	body.add_child(captures)
	for sides in ["Weiß", "Schwarz"]:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 25.0
		row.add_theme_constant_override("separation", 4)
		body.add_child(row)
		var side := _label(sides, 12, Art.TEXT)
		side.custom_minimum_size.x = 50
		side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(side)
		losses.append(side)
		var none := _label("–", 12, Art.MUTED)
		row.add_child(none)
		empty_losses.append(none)
		for type: String in CAPTURE_ORDER:
			var symbol := type.to_upper() if sides == "Weiß" else type
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", _chip_style(CHIP_SURFACE))
			row.add_child(chip)
			var group := HBoxContainer.new()
			group.add_theme_constant_override("separation", 3)
			chip.add_child(group)
			group.add_child(ChessIcons.rect(ChessIcons.piece(symbol), Vector2(18, 18)))
			var count := _label("0", 12, Art.TEXT)
			group.add_child(count)
			chips[symbol] = chip
			counters[symbol] = count
			chip.hide()
	body.add_child(HSeparator.new())
	sections = GridContainer.new()
	sections.columns = 1
	sections.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sections.add_theme_constant_override("h_separation", 10)
	sections.add_theme_constant_override("v_separation", 12)
	body.add_child(sections)
	_build_moves()
	_build_preview()
	visibility_changed.connect(_scroll_latest)


func _build_moves() -> void:
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sections.add_child(list)
	var title := _label("Zugverlauf", 17, Art.TEXT)
	title.add_theme_font_override("font", headline_font)
	list.add_child(title)
	var columns := HBoxContainer.new()
	list.add_child(columns)
	columns.add_child(_move_number("Nr."))
	for side in ["Weiß", "Schwarz"]:
		var caption := _label(side, 11, Art.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(caption)
	scroller = ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus = true
	scroller.custom_minimum_size.y = 56
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(scroller)
	var slider := scroller.get_v_scroll_bar()
	slider.add_theme_stylebox_override("scroll", Art.surface(Color("#203038"), Color("#203038"), 3, 3))
	slider.add_theme_stylebox_override("grabber", Art.surface(Color("#597277"), Color("#597277"), 3, 3))
	history_rows = VBoxContainer.new()
	history_rows.add_theme_constant_override("separation", 4)
	history_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(history_rows)
	empty_history = _label("Noch keine Züge", 12, Art.MUTED)
	history_rows.add_child(empty_history)


func _build_preview() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	sections.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	var title := _label("Vorschau", 17, Art.TEXT)
	title.add_theme_font_override("font", headline_font)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	latest_button = _button("Aktuell", _show_latest)
	latest_button.add_theme_font_size_override("font_size", 12)
	latest_button.set_custom_minimum_size(Vector2(28.0, 26.0))
	latest_button.tooltip_text = "Zum neuesten Zug"
	latest_button.accessibility_name = latest_button.tooltip_text
	header.add_child(latest_button)
	latest_button.hide()
	board = PreviewBoard.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.coordinates = get_theme_default_font()
	board.custom_minimum_size = Vector2(126, 128)
	stack.add_child(board)
	preview_caption = _label("Stellung nach dem Zug", 12, Art.MUTED)
	preview_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(preview_caption)


func apply_skin(pack: Pack) -> void:
	accent = pack.ui_accent
	add_theme_stylebox_override("panel", Art.panel(Art.INK.lerp(pack.ui_surface, 0.36),
		accent.darkened(0.48), 10))
	for control in [close_button, latest_button]:
		style_button.call(control, false, accent, false)
		_slim_button(control, 4)
	for index in range(move_buttons.size()):
		_style_move(index)
	board.palette = pack.palette
	board.accent = accent
	board.queue_redraw()


func arrange(extent: Vector2, stacked: bool, closable: bool) -> void:
	var tight := extent.y < 440.0
	close_button.visible = closable
	title.add_theme_font_size_override("font_size", 20 if tight else 24)
	body.add_theme_constant_override("separation", 3 if tight else 8)
	sections.columns = 1 if stacked else 2
	sections.add_theme_constant_override("v_separation", 6 if tight else 12)
	scroller.custom_minimum_size.y = 42.0 if tight else 56.0
	var board_height := clampf(extent.y * 0.29, 100.0, 208.0)
	if tight:
		board_height = 92.0
	if not stacked:
		board_height = minf(clampf(extent.x * 0.37, 100, 177), clampf(extent.y - 179, 91, 177))
	board.custom_minimum_size = Vector2(104.0 if stacked else board_height, board_height)
	size = extent
	if extent != previous_extent and inspected == -1:
		_scroll_latest.call_deferred()
	previous_extent = extent


func focus_targets() -> Array[Control]:
	var targets: Array[Control] = [close_button]
	targets.append_array(move_buttons)
	targets.append(latest_button)
	return targets


func set_motion(reduced: bool) -> void:
	reduced_motion = reduced
	if reduced:
		if selection_tween != null:
			selection_tween.kill()
		board.arrival = 0.0
		board.modulate.a = 1.0
		_stop_capture_flash()


func reset(replayed: Array[History.Entry], first_white: bool) -> void:
	for index in range(losses.size()):
		losses[index].tooltip_text = "Person %d spielt %s" % [
			1 if first_white == (index == 0) else 2, losses[index].text]
	var empty_position: Rules = Rules.from_fen()
	board.initial = empty_position.board
	if selection_tween != null:
		selection_tween.kill()
	board.modulate.a = 1.0
	board.arrival = 0.0
	_stop_capture_flash()
	entries.clear()
	move_buttons.clear()
	counts.clear()
	for row in history_rows.get_children():
		if row != empty_history:
			history_rows.remove_child(row)
			row.queue_free()
	move_row = null
	selected = -1
	inspected = -1
	for mark in chips.values():
		mark.hide()
	for label in empty_losses:
		label.show()
	for entry in replayed:
		_append_row(entry)
		_show_capture(entry.captured, false)
	empty_history.visible = entries.is_empty()
	if entries.is_empty():
		preview_caption.text = "Startstellung"
		board.entry = null
		board.queue_redraw()
		latest_button.hide()
	else:
		_select(entries.size() - 1, false)
		_scroll_latest.call_deferred()


func append_move(entry: History.Entry, flash: bool) -> void:
	_append_row(entry)
	empty_history.hide()
	_show_capture(entry.captured, flash)
	if inspected == -1:
		_select(entries.size() - 1, is_visible_in_tree())
		_scroll_latest.call_deferred()
	else:
		focus_targets_changed.emit()


func _append_row(entry: History.Entry) -> void:
	var index := entries.size()
	entries.append(entry)
	if Rules.white(entry.piece) or move_row == null:
		move_row = HBoxContainer.new()
		move_row.add_theme_constant_override("separation", 4)
		history_rows.add_child(move_row)
		move_row.add_child(_move_number(str(entry.number)))
	var button := _button(entry.notation, _inspect.bind(index))
	button.accessibility_name = "%d. %s, %s %s" % [entry.number,
		"Weiß" if Rules.white(entry.piece) else "Schwarz", History.PIECE_NAMES[entry.piece.to_lower()], entry.notation]
	button.tooltip_text = button.accessibility_name
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 13)
	if Rules.white(entry.piece):
		var waiting := Control.new()
		waiting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
		move_row.add_child(waiting)
	elif move_row.get_child_count() == 3:
		var waiting := move_row.get_child(2)
		move_row.remove_child(waiting)
		waiting.queue_free()
	move_row.add_child(button)
	if Rules.white(entry.piece):
		move_row.move_child(button, 1)
	move_buttons.append(button)
	_style_move(index)


func _inspect(index: int) -> void:
	inspected = index if index < entries.size() - 1 else -1
	_select(index, true)


func _show_latest() -> void:
	inspected = -1
	_select(entries.size() - 1, true)
	move_buttons.back().grab_focus()
	_scroll_latest.call_deferred()


func _select(index: int, animate: bool) -> void:
	var previous := selected
	selected = index
	if previous >= 0 and previous != selected:
		_style_move(previous)
	_style_move(selected)
	var entry := entries[index]
	preview_caption.text = "%d. Zug · %s" % [entry.number, "Weiß" if Rules.white(entry.piece) else "Schwarz"]
	latest_button.visible = inspected != -1
	focus_targets_changed.emit()
	board.entry = entry
	if selection_tween != null:
		selection_tween.kill()
	board.arrival = 0.0
	board.modulate.a = 1.0
	if animate and not reduced_motion:
		board.arrival = 1.0
		board.modulate.a = 0.74
		selection_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		selection_tween.tween_property(board, "arrival", 0.0, polish.ui_seconds * 1.4)
		selection_tween.tween_property(board, "modulate:a", 1.0, polish.ui_seconds)


func _style_move(index: int) -> void:
	var button := move_buttons[index]
	Art.dress(button, selected == index, accent, true)
	_slim_button(button, 2)


func _slim_button(button: Button, horizontal: float) -> void:
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		var box := button.get_theme_stylebox(state) as StyleBoxFlat
		box.set_content_margin(SIDE_TOP, 3)
		box.set_content_margin(SIDE_BOTTOM, 3)
		box.set_content_margin(SIDE_LEFT, horizontal)
		box.set_content_margin(SIDE_RIGHT, horizontal)


func _scroll_latest() -> void:
	if not is_visible_in_tree() or move_buttons.is_empty():
		return
	await get_tree().process_frame
	if is_visible_in_tree() and inspected == -1 and not move_buttons.is_empty():
		scroller.ensure_control_visible(move_buttons.back())


func _show_capture(symbol: String, flash: bool) -> void:
	if not chips.has(symbol):
		return
	counts[symbol] = counts.get(symbol, 0) + 1
	var side := 0 if Rules.white(symbol) else 1
	empty_losses[side].hide()
	var chip := chips[symbol]
	var label := counters[symbol]
	label.text = str(counts[symbol])
	chip.tooltip_text = "%s · %s × %d" % [losses[side].text, History.PIECE_NAMES[symbol.to_lower()], counts[symbol]]
	chip.accessibility_name = chip.tooltip_text
	chip.show()
	if not flash:
		return
	_stop_capture_flash()
	flashed_chip = chip
	var flash_style := _chip_style(accent.darkened(0.40))
	chip.add_theme_stylebox_override("panel", flash_style)
	if reduced_motion:
		capture_tween = create_tween()
		capture_tween.tween_interval(polish.history_capture_seconds)
		capture_tween.tween_callback(_restore_capture_chip)
		return
	chip.pivot_offset = chip.size * 0.5
	chip.scale = Vector2.ONE * 1.10
	capture_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	capture_tween.tween_property(chip, "scale", Vector2.ONE, polish.ui_seconds * 1.75)
	capture_tween.tween_property(flash_style, "bg_color", CHIP_SURFACE, polish.history_capture_seconds)
	capture_tween.finished.connect(_restore_capture_chip)


func _stop_capture_flash() -> void:
	if capture_tween != null:
		capture_tween.kill()
	_restore_capture_chip()


func _restore_capture_chip() -> void:
	if is_instance_valid(flashed_chip):
		flashed_chip.scale = Vector2.ONE
		flashed_chip.add_theme_stylebox_override("panel", _chip_style(CHIP_SURFACE))
	flashed_chip = null


func _chip_style(tint: Color) -> StyleBoxFlat:
	var style := Art.surface(tint, Art.LINE, 4, 2)
	style.set_content_margin(SIDE_TOP, 0)
	style.set_content_margin(SIDE_BOTTOM, 0)
	return style


func _move_number(words: String) -> Label:
	var label := _label(words, 11, Art.MUTED)
	label.custom_minimum_size.x = 25
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _label(words: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


func _button(words: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size.y = 28
	style_button.call(button, false, accent, true)
	button.pressed.connect(func() -> void:
		feedback.emit()
		pressed.call())
	return button
