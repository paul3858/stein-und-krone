extends Control
## Studio Office UI. The viewport is owned here, the 3D scene is supplied by the app.

signal agent_selected(id: String)
signal demo_toggled(enabled: bool)

const INK := Color("#0c1519")
const PANEL := Color("#142329")
const PANEL_HIGH := Color("#1b3036")
const LINE := Color("#30474d")
const TEXT := Color("#eee8dc")
const MUTED := Color("#a0b2b4")
const GOLD := Color("#e8bf79")
const TEAL := Color("#6ed4c1")
const RED := Color("#ff8b79")
const IDS := ["manager", "entwickler", "pruefer", "technical_artist", "game_designer", "ui_designer", "asset_creator"]
const NAMES := ["Manager", "Entwickler", "Prüfer", "Technical Artist", "Game Designer", "UI Designer", "Asset Creator"]
const STATUS_NAMES := {"working":"Arbeitend", "waiting":"Wartend", "meeting":"Besprechung", "done":"Fertig", "problem":"Problem", "unknown":"Unbekannt"}

var _viewport: SubViewport
var _body: BoxContainer
var _office_panel: PanelContainer
var _detail_panel: PanelContainer
var _agent_picker: OptionButton
var _detail_name: Label
var _detail_role: Label
var _detail_status: Label
var _detail_text: RichTextLabel
var _shot: TextureRect
var _demo: Button
var _mode: Label
var _tasks: RichTextLabel
var _events: RichTextLabel
var _selected := "manager"
var _snapshot: Dictionary = {}
var _snapshot_hash := -1
var _detail_hash := -1
var _events_hash := -1
var _tasks_hash := -1
var _shot_path := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Arial", "sans-serif"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 15
	theme.set_stylebox("normal", "Button", _style(PANEL_HIGH, LINE, 8))
	theme.set_stylebox("hover", "Button", _style(Color("#294147"), TEAL, 8))
	theme.set_stylebox("pressed", "Button", _style(Color("#3a3021"), GOLD, 8))
	theme.set_stylebox("focus", "Button", _focus_style())
	theme.set_stylebox("normal", "OptionButton", _style(PANEL_HIGH, LINE, 7))
	theme.set_stylebox("hover", "OptionButton", _style(Color("#294147"), TEAL, 7))
	theme.set_stylebox("focus", "OptionButton", _focus_style())
	var bg := ColorRect.new()
	bg.color = INK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer := MarginContainer.new()
	add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		outer.add_theme_constant_override(side, 18)
	for side in ["margin_top", "margin_bottom"]:
		outer.add_theme_constant_override(side, 12)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	outer.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	brand.add_child(_label("STEIN & KRONE   /   ENTWICKLUNGSSTUDIO", 11, GOLD))
	var title := _label("Studio Office", 29, TEXT)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Cambria", "serif"])
	title.add_theme_font_override("font", serif)
	brand.add_child(title)
	_mode = _label("LIVE · lokale Meldungen", 13, TEAL)
	header.add_child(_mode)
	_demo = Button.new()
	_demo.text = "Demo-Modus"
	_demo.toggle_mode = true
	_demo.custom_minimum_size = Vector2(115, 36)
	_demo.toggled.connect(func(enabled: bool) -> void: demo_toggled.emit(enabled))
	header.add_child(_demo)
	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	column.add_child(_body)
	_office_panel = PanelContainer.new()
	_office_panel.add_theme_stylebox_override("panel", _style(PANEL, LINE, 12, 7))
	_office_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_office_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(_office_panel)
	var office_col := VBoxContainer.new()
	office_col.add_theme_constant_override("separation", 5)
	_office_panel.add_child(office_col)
	var office_head := HBoxContainer.new()
	office_col.add_child(office_head)
	var office_title := _label("BÜROANSICHT", 12, GOLD)
	office_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	office_head.add_child(office_title)
	office_head.add_child(_label("Symbolische Statusanimation", 11, MUTED))
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_container.custom_minimum_size = Vector2(300, 210)
	office_col.add_child(viewport_container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(_viewport)
	office_col.add_child(_label("Mausrad  Zoom     ·     Rechte Maustaste  Drehen     ·     Klick  Arbeitsplatz", 11, MUTED))
	_detail_panel = PanelContainer.new()
	_detail_panel.add_theme_stylebox_override("panel", _style(PANEL, LINE, 12, 12))
	_detail_panel.custom_minimum_size = Vector2(292, 0)
	_body.add_child(_detail_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_panel.add_child(scroll)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 7)
	scroll.add_child(detail)
	detail.add_child(_label("ARBEITSPLATZ", 11, GOLD))
	_agent_picker = OptionButton.new()
	_agent_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_agent_picker.custom_minimum_size.y = 34
	for i in range(IDS.size()):
		_agent_picker.add_item(NAMES[i], i)
	_agent_picker.item_selected.connect(_on_picker)
	detail.add_child(_agent_picker)
	_detail_name = _label("Manager", 22, TEXT)
	detail.add_child(_detail_name)
	_detail_role = _label("", 13, MUTED)
	_detail_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_role)
	_detail_status = _label("Unbekannt", 14, TEAL)
	detail.add_child(_detail_status)
	detail.add_child(HSeparator.new())
	_detail_text = RichTextLabel.new()
	_detail_text.fit_content = true
	_detail_text.scroll_active = false
	_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_text.add_theme_color_override("default_color", TEXT)
	detail.add_child(_detail_text)
	_shot = TextureRect.new()
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shot.custom_minimum_size.y = 120
	_shot.hide()
	detail.add_child(_shot)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.y = 155
	tabs.add_theme_stylebox_override("panel", _style(PANEL, LINE, 9, 8))
	column.add_child(tabs)
	_tasks = _log_view()
	_tasks.name = "Aufgaben"
	tabs.add_child(_tasks)
	_events = _log_view()
	_events.name = "Ereignisprotokoll"
	tabs.add_child(_events)
	resized.connect(_layout)
	call_deferred("_layout")
	_refresh_detail()

func _style(bg: Color, border: Color, radius: int, margin: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s

func _focus_style() -> StyleBoxFlat:
	var s := _style(Color(0, 0, 0, 0), GOLD, 8, 0)
	s.set_border_width_all(2)
	return s

func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _log_view() -> RichTextLabel:
	var l := RichTextLabel.new()
	l.scroll_active = true
	l.selection_enabled = true
	l.add_theme_color_override("default_color", TEXT)
	return l

func _layout() -> void:
	if not is_instance_valid(_body):
		return
	var narrow := size.x < 850
	_body.vertical = narrow
	_detail_panel.custom_minimum_size = Vector2(0, 135) if narrow else Vector2(292, 0)
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
	_detail_panel.size_flags_stretch_ratio = 0.65 if narrow else 1.0
	_office_panel.size_flags_stretch_ratio = 1.3 if narrow else 1.0

func get_office_viewport() -> SubViewport:
	return _viewport

func select_agent(id: String) -> void:
	if not id in IDS:
		return
	_selected = id
	_agent_picker.select(IDS.find(id))
	_detail_hash = -1
	_refresh_detail()

func _on_picker(index: int) -> void:
	if index < 0 or index >= IDS.size():
		return
	select_agent(IDS[index])
	agent_selected.emit(_selected)

func render_state(snapshot: Dictionary) -> void:
	var new_hash := hash(snapshot)
	if new_hash == _snapshot_hash:
		return
	_snapshot_hash = new_hash
	_snapshot = snapshot
	var demo := bool(snapshot.get("demo", false))
	_demo.set_pressed_no_signal(demo)
	_mode.text = "DEMO · Beispieldaten" if demo else "LIVE · lokale Meldungen"
	_mode.add_theme_color_override("font_color", GOLD if demo else TEAL)
	_refresh_detail()
	var tasks: Array = snapshot.get("tasks", [])
	if hash(tasks) != _tasks_hash:
		_tasks_hash = hash(tasks)
		_fill_log(_tasks, tasks, true)
	var events: Array = snapshot.get("events", [])
	if hash(events) != _events_hash:
		_events_hash = hash(events)
		_fill_log(_events, events, false)

func _status_color(status: String) -> Color:
	match status:
		"working": return TEAL
		"meeting", "done": return GOLD
		"problem": return RED
		_: return MUTED

func _status_label(data: Dictionary) -> String:
	var status := str(data.get("status", "unknown"))
	var label := str(STATUS_NAMES.get(status, "Unbekannt"))
	return label + " · veraltet" if bool(data.get("stale", false)) else label

func _agent_name(id: String) -> String:
	var index := IDS.find(id)
	return NAMES[index] if index >= 0 else id

func _refresh_detail() -> void:
	if not is_instance_valid(_detail_text):
		return
	var agents: Dictionary = _snapshot.get("agents", {})
	var data: Dictionary = agents.get(_selected, {})
	var events: Array = _snapshot.get("events", [])
	var recent: Array = []
	for i in range(events.size() - 1, -1, -1):
		var event: Dictionary = events[i]
		if str(event.get("agent", "")) == _selected:
			recent.append(event)
			if recent.size() == 5:
				break
	var h := hash([_selected, data, recent])
	if h == _detail_hash:
		return
	_detail_hash = h
	_detail_name.text = str(data.get("name", NAMES[IDS.find(_selected)]))
	_detail_role.text = str(data.get("role", "Rolle noch nicht gemeldet"))
	_detail_status.text = _status_label(data)
	_detail_status.add_theme_color_override("font_color", MUTED if bool(data.get("stale", false)) else _status_color(str(data.get("status", "unknown"))))
	_detail_text.clear()
	var task_id := str(data.get("task_id", ""))
	var description := str(data.get("description", ""))
	var timestamp := str(data.get("timestamp", ""))
	_detail_section("Aktuelle Aufgabe", task_id + "\n" + description if not task_id.is_empty() else "Keine aktuelle Meldung.")
	_detail_section("Zeitstempel", timestamp if not timestamp.is_empty() else "—")
	if not str(data.get("handoff_to", "")).is_empty():
		_detail_section("Übergabe an", _agent_name(str(data.get("handoff_to", ""))))
	for field in [["files", "Geänderte Dateien"], ["tests", "Testergebnisse"], ["problems", "Offene Probleme"]]:
		var values: Array = data.get(field[0], [])
		var lines := PackedStringArray()
		for value in values:
			lines.append(str(value))
		_detail_section(field[1], "\n".join(lines) if not lines.is_empty() else "Keine gemeldet")
	_detail_text.push_color(GOLD)
	_detail_text.add_text("\nLetzte Arbeitsschritte\n")
	_detail_text.pop()
	if recent.is_empty():
		_detail_text.add_text("Keine gemeldet.\n")
	for event in recent:
		_detail_text.add_text(str(event.get("timestamp", "")) + "  " + str(event.get("description", "")) + "\n")
	_update_shot(str(data.get("screenshot", "")))

func _detail_section(title: String, value: String) -> void:
	_detail_text.push_color(GOLD)
	_detail_text.add_text(title + "\n")
	_detail_text.pop()
	_detail_text.add_text(value + "\n\n")

func _update_shot(path: String) -> void:
	if path == _shot_path:
		return
	_shot_path = path
	_shot.hide()
	_shot.texture = null
	if not path.begins_with("reports/evidence/") or path.contains("..") or path.contains("\\"):
		return
	if not path.get_extension().to_lower() in ["png", "jpg", "jpeg"]:
		return
	var full := ProjectSettings.globalize_path("res://../../").path_join(path).simplify_path()
	var file := FileAccess.open(full, FileAccess.READ)
	if file == null or file.get_length() > 20 * 1024 * 1024:
		return
	file.close()
	var image := Image.new()
	if image.load(full) == OK:
		_shot.texture = ImageTexture.create_from_image(image)
		_shot.show()

func _fill_log(view: RichTextLabel, entries: Array, is_tasks: bool) -> void:
	var bar := view.get_v_scroll_bar()
	var previous := bar.value
	var at_bottom := previous >= bar.max_value - bar.page - 4.0
	view.clear()
	if entries.is_empty():
		view.push_color(MUTED)
		view.add_text("Noch keine Aufgaben gemeldet." if is_tasks else "Noch keine Ereignisse gemeldet.")
		view.pop()
		return
	for entry in entries:
		var row: Dictionary = entry
		view.push_color(GOLD if is_tasks else TEAL)
		view.add_text(str(row.get("task_id", "—")) + "  " + _agent_name(str(row.get("agent", ""))) + "  ·  " + _status_label(row) + "\n")
		view.pop()
		view.add_text(str(row.get("timestamp", "")) + "  " + str(row.get("description", "")) + "\n\n")
	if at_bottom:
		view.scroll_to_line(maxi(0, view.get_line_count() - 1))
	else:
		bar.set_deferred("value", previous)
