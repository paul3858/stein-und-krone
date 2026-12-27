extends SceneTree
## Standalone film preview. Launch with Godot --path . --script res://tools/cinematic_studio.gd.
## The studio owns its viewport and audio; it never creates or modifies a match.

const FilmAudio := preload("res://cinematics/film_audio.gd")
const FilmFoley := preload("res://cinematics/film_foley.gd")
const OUTPUT := "res://.godot/cinematic-studio"
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const WORLD_NAMES := ["Stein", "Verwunschener Wald", "Vulkanschmiede", "Wintergarten", "Uhrwerk",
	"Korallenriff", "Sternenobservatorium", "Kaiserporzellan", "Jadepalast", "Polarlicht"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const EVENT_NAMES := ["Rochade", "Umwandlung", "Turmschlag", "Damenschlag", "Matt"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const ROLE_NAMES := ["Bauer", "Springer", "Läufer", "Turm", "Dame", "König"]
const PROMOTIONS := ["Q", "R", "B", "N"]
const PROMOTION_NAMES := ["Dame", "Turm", "Läufer", "Springer"]
const SPEEDS := [0.25, 0.5, 1.0, 1.5, 2.0]

var _viewport: SubViewport
var _world: Node3D
var _ui: Control
var _preview: TextureRect
var _world_choice: OptionButton
var _event_choice: OptionButton
var _attacker_choice: OptionButton
var _side_choice: OptionButton
var _promotion_choice: OptionButton
var _victim_choice: OptionButton
var _speed_choice: OptionButton
var _mate_capture: CheckBox
var _mate_promotion: CheckBox
var _lights: CheckBox
var _shake: CheckBox
var _sound: CheckBox
var _seek_bar: HSlider
var _play_button: Button
var _time_label: Label
var _status: Label
var _resize_timer: Timer
var _audio_root: Node2D
var _score: AudioStreamPlayer
var _spatial: AudioStreamPlayer2D
var _foley: FilmFoley
var _context: Dictionary = {}
var _progress := 0.0
var _rate := 1.0
var _playing := false
var _dragging := false
var _capturing := false
var _generation := 0
var _last_tick := 0
var _last_audio := -1.0
var _ready_ui := false
var _manual_attacker := 1

## Validate all identifiers before constructing a resource path.
static func world_path(id: String) -> String:
	return "res://cinematics/world_%s.gd" % id if id in WORLDS else ""

static func make_context(id: String, event: String, attacker: String, white: bool,
		promotion: String, lights: bool, shake: bool, mate_capture := false, mate_promotion := false,
		victim := "Q") -> Dictionary:
	if id not in WORLDS or event not in EVENTS or attacker not in ROLES or promotion not in PROMOTIONS:
		return {}
	if victim not in ["P", "N", "B", "R", "Q"]:
		return {}
	var is_mate := event == "mate"
	var promotes := event == "promotion" or (is_mate and mate_promotion)
	var captures := is_mate and mate_capture
	var actor := "K" if event == "castle" else ("P" if promotes else attacker)
	var taken := "Q" if event == "capture_queen" else ("R" if event == "capture_rook" else (victim if captures else ""))
	return {"skin_id": id, "event": event, "attacker": actor, "white": white,
		"promotion": promotion if promotes else "", "victim": taken,
		"intense_lights": lights, "screen_shake": shake,
		"mate_capture": captures, "mate_promotion": is_mate and promotes}

## Keep the preview's aspect ratio and bound GPU allocation in large windows.
static func preview_size(area: Vector2) -> Vector2i:
	var w := maxf(area.x, 64.0)
	var h := maxf(area.y, 64.0)
	var scale_factor := minf(1.0, minf(1920.0 / w, 1080.0 / h))
	return Vector2i(maxi(64, roundi(w * scale_factor)), maxi(64, roundi(h * scale_factor)))

func _initialize() -> void:
	_setup.call_deferred()

func _setup() -> void:
	auto_accept_quit = false
	root.title = "Stein & Krone · Szenenlabor"
	root.size = Vector2i(1280, 800)
	root.min_size = Vector2i(720, 440)
	root.close_requested.connect(_shutdown)
	root.window_input.connect(_window_input)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.gui_disable_input = true
	_viewport.msaa_3d = root.msaa_3d
	_viewport.screen_space_aa = root.screen_space_aa
	_viewport.size = Vector2i(960, 640)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_viewport)
	_audio_root = Node2D.new()
	root.add_child(_audio_root)
	_resize_timer = Timer.new()
	_resize_timer.one_shot = true
	_resize_timer.wait_time = 0.18
	_resize_timer.timeout.connect(_resize_preview)
	root.add_child(_resize_timer)
	_build_ui()
	_ready_ui = true
	_rebuild()
	_last_tick = Time.get_ticks_usec()
	process_frame.connect(_tick)
	await process_frame
	_resize_preview()
	if "--smoke-test" in OS.get_cmdline_user_args():
		_smoke_test.call_deferred()

func _build_ui() -> void:
	_ui = Control.new()
	root.add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_ui.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(edge, 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 244
	row.add_child(sidebar)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(scroll)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation", 6)
	scroll.add_child(controls)
	var heading := Label.new()
	heading.text = "Szenenlabor"
	heading.add_theme_font_size_override("font_size", 24)
	controls.add_child(heading)
	_world_choice = _option(controls, "Welt", WORLD_NAMES, 4)
	_event_choice = _option(controls, "Ereignis", EVENT_NAMES, 3)
	_attacker_choice = _option(controls, "Angreifer", ROLE_NAMES, 1)
	_side_choice = _option(controls, "Seite", ["Weiß", "Schwarz"], 0)
	_promotion_choice = _option(controls, "Umwandlung", PROMOTION_NAMES, 0)
	_mate_capture = _check_box(controls, "Matt mit Schlag", false)
	_victim_choice = _option(controls, "Geschlagene Figur bei Matt", ROLE_NAMES.slice(0, 5), 4)
	_mate_promotion = _check_box(controls, "Matt mit Umwandlung", false)
	_lights = _check_box(controls, "Intensives Licht", true)
	_shake = _check_box(controls, "Kamerawackeln", false)
	_sound = _check_box(controls, "Ton", true)
	_speed_choice = _option(controls, "Tempo", ["0,25×", "0,5×", "1×", "1,5×", "2×"], 2)
	var snapshot := Button.new()
	snapshot.text = "Einzelbild speichern"
	snapshot.pressed.connect(_capture)
	controls.add_child(snapshot)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(_status)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	row.add_child(content)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(280, 220)
	content.add_child(frame)
	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.texture = _viewport.get_texture()
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_preview)
	_preview.resized.connect(_schedule_resize)
	var transport := HBoxContainer.new()
	content.add_child(transport)
	_play_button = Button.new()
	_play_button.text = "Abspielen"
	_play_button.pressed.connect(_toggle_play)
	transport.add_child(_play_button)
	_seek_bar = HSlider.new()
	_seek_bar.min_value = 0.0
	_seek_bar.max_value = 1.0
	_seek_bar.step = 0.001
	_seek_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seek_bar.value_changed.connect(_seek)
	_seek_bar.drag_started.connect(_drag_started)
	_seek_bar.drag_ended.connect(_drag_ended)
	transport.add_child(_seek_bar)
	_time_label = Label.new()
	_time_label.custom_minimum_size.x = 105
	transport.add_child(_time_label)
	for choice: OptionButton in [_world_choice, _event_choice, _side_choice,
			_promotion_choice, _victim_choice]:
		choice.item_selected.connect(_selection_changed)
	_attacker_choice.item_selected.connect(_attacker_changed)
	_mate_capture.toggled.connect(_selection_changed)
	_mate_promotion.toggled.connect(_selection_changed)
	_lights.toggled.connect(_selection_changed)
	_shake.toggled.connect(_selection_changed)
	_sound.toggled.connect(_sound_changed)
	_speed_choice.item_selected.connect(_speed_changed)

func _option(parent: Control, label: String, names: Array, index: int) -> OptionButton:
	var caption := Label.new()
	caption.text = label
	parent.add_child(caption)
	var choice := OptionButton.new()
	for item: String in names:
		choice.add_item(item)
	choice.select(index)
	parent.add_child(choice)
	return choice

func _check_box(parent: Control, label: String, checked: bool) -> CheckBox:
	var box := CheckBox.new()
	box.text = label
	box.button_pressed = checked
	parent.add_child(box)
	return box

func _selection_changed(_value: Variant) -> void:
	if _ready_ui:
		_rebuild()

func _attacker_changed(index: int) -> void:
	_manual_attacker = index
	_selection_changed(index)

func _rebuild() -> void:
	_generation += 1
	_stop_audio()
	if is_instance_valid(_world):
		_world.free()
	_world = null
	var event: String = EVENTS[_event_choice.selected]
	var mate := event == "mate"
	_mate_capture.disabled = not mate
	_mate_promotion.disabled = not mate
	_victim_choice.disabled = not (mate and _mate_capture.button_pressed)
	var promotes := event == "promotion" or (mate and _mate_promotion.button_pressed)
	_promotion_choice.disabled = not promotes
	_attacker_choice.disabled = event in ["castle", "promotion"] or (mate and _mate_promotion.button_pressed)
	# Show the actual role even when the event supplies it automatically.
	if _attacker_choice.disabled:
		_attacker_choice.select(ROLES.find("K") if event == "castle" else ROLES.find("P"))
	else:
		_attacker_choice.select(_manual_attacker)
	_context = make_context(WORLDS[_world_choice.selected], event, ROLES[_attacker_choice.selected],
		_side_choice.selected == 0, PROMOTIONS[_promotion_choice.selected], _lights.button_pressed,
		_shake.button_pressed, _mate_capture.button_pressed, _mate_promotion.button_pressed,
		ROLES[_victim_choice.selected])
	if _context.is_empty():
		_playing = false
		_status.text = "Ungültige Auswahl."
		return
	var script := load(world_path(String(_context.skin_id))) as GDScript
	if script == null or not script.can_instantiate():
		_playing = false
		_status.text = "Filmraum konnte nicht geladen werden."
		return
	_world = script.new() as Node3D
	if _world == null or not _world.has_method("configure") or not _world.has_method("sample"):
		if is_instance_valid(_world):
			_world.free()
		_world = null
		_playing = false
		_status.text = "Filmraum ist ungültig."
		return
	_viewport.add_child(_world)
	_world.call("configure", _context)
	_sample()
	_status.text = "Vorschau bereit."
	_last_tick = Time.get_ticks_usec()
	if _playing:
		_start_audio()
	_update_transport()

func _schedule_resize() -> void:
	if is_instance_valid(_resize_timer):
		_resize_timer.start()

func _resize_preview() -> void:
	if not is_instance_valid(_preview) or not is_instance_valid(_viewport):
		return
	var size := preview_size(_preview.size)
	if _viewport.size != size:
		_viewport.size = size
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _tick() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := float(now - _last_tick) / 1000000.0
	_last_tick = now
	if not _playing or _dragging or _capturing or not is_instance_valid(_world):
		return
	var duration := FilmAudio.duration_for(String(_context.event))
	_progress = minf(1.0, _progress + elapsed * _rate / duration)
	_sample()
	_update_transport()
	if _progress >= 1.0:
		_set_playing(false)

func _sample() -> void:
	if not is_instance_valid(_world):
		return
	_world.call("sample", _progress)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _playing else SubViewport.UPDATE_ONCE
	if _playing and is_instance_valid(_score):
		FilmAudio.sync(_score, _progress)
	if _playing and (is_instance_valid(_spatial) or is_instance_valid(_foley)):
		var camera := _world.get("camera") as Camera3D
		if is_instance_valid(camera):
			var point: Vector3 = _world.call("sound_focus")
			var screen_point := _audio_position(camera, point)
			if is_instance_valid(_spatial):
				FilmAudio.sample_spatial(_spatial, String(_context.event), _progress, _last_audio, screen_point)
			if is_instance_valid(_foley):
				var source: Vector3 = _world.call("sound_source")
				_foley.sample(_progress, _audio_position(camera, source), screen_point)
	_last_audio = _progress

func _audio_position(camera: Camera3D, point: Vector3) -> Vector2:
	var pixel := Vector2(_viewport.size) * 0.5
	if not camera.is_position_behind(point):
		pixel = camera.unproject_position(point)
	var fit := minf(_preview.size.x / _viewport.size.x, _preview.size.y / _viewport.size.y)
	var offset := (_preview.size - Vector2(_viewport.size) * fit) * 0.5
	return _preview.global_position + offset + pixel * fit

func _update_transport() -> void:
	if not is_instance_valid(_seek_bar):
		return
	_seek_bar.set_value_no_signal(_progress)
	_play_button.text = "Pause" if _playing else "Abspielen"
	var duration := FilmAudio.duration_for(String(_context.get("event", "castle")))
	_time_label.text = "%.1f / %.1f s" % [_progress * duration, duration]

func _toggle_play() -> void:
	_set_playing(not _playing)

func _set_playing(value: bool) -> void:
	_playing = value and is_instance_valid(_world)
	if _playing and _progress >= 1.0:
		_progress = 0.0
	_last_tick = Time.get_ticks_usec()
	_stop_audio()
	if _playing:
		_start_audio()
	_sample()
	_update_transport()

func _seek(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	_last_tick = Time.get_ticks_usec()
	_stop_audio()
	if _playing and not _dragging:
		_start_audio()
	_sample()
	_update_transport()

func _drag_started() -> void:
	_dragging = true
	_stop_audio()

func _drag_ended(_changed: bool) -> void:
	_dragging = false
	_last_tick = Time.get_ticks_usec()
	if _playing:
		_start_audio()

func _speed_changed(index: int) -> void:
	_rate = SPEEDS[index]
	_last_tick = Time.get_ticks_usec()
	_stop_audio()
	if _playing:
		_start_audio()

func _sound_changed(_enabled: bool) -> void:
	_stop_audio()
	if _playing:
		_start_audio()

func _start_audio() -> void:
	if not _sound.button_pressed or _context.is_empty():
		return
	var event: String = _context.event
	var id: String = _context.skin_id
	var duration := FilmAudio.duration_for(event)
	_score = FilmAudio.start(_audio_root, id, event, duration, 0.7)
	if is_instance_valid(_score):
		_score.pitch_scale = _rate
		_score.play(minf(_progress, 0.999) * _score.stream.get_length())
	_spatial = FilmAudio.create_spatial(_audio_root, id, event, duration, 0.7)
	if is_instance_valid(_spatial):
		_spatial.pitch_scale = _rate
	_foley = FilmFoley.new()
	_audio_root.add_child(_foley)
	if _foley.configure(id, event, duration, 0.7, [], String(_context.get("attacker", ""))):
		_foley.set_speed(_rate)
	else:
		_foley.free()
		_foley = null
	_last_audio = -1.0

func _stop_audio() -> void:
	if is_instance_valid(_score):
		_score.stop()
		_score.free()
	_score = null
	if is_instance_valid(_spatial):
		_spatial.stop()
		_spatial.free()
	_spatial = null
	if is_instance_valid(_foley):
		_foley.stop()
		_foley.free()
	_foley = null
	_last_audio = -1.0

func _capture() -> void:
	if _capturing or not is_instance_valid(_world) or DisplayServer.get_name() == "headless":
		return
	var resume := _playing
	_set_playing(false)
	_capturing = true
	var generation := _generation
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if generation == _generation and is_instance_valid(_viewport):
		var dir := ProjectSettings.globalize_path(OUTPUT)
		var result := DirAccess.make_dir_recursive_absolute(dir)
		var file := "%s/%s-%s-%s-%06d-%d.png" % [OUTPUT, _context.skin_id, _context.event,
			"white" if _context.white else "black", roundi(_progress * 1000000.0), Time.get_ticks_usec()]
		var image := _viewport.get_texture().get_image()
		if result == OK and image != null and not image.is_empty() and image.save_png(file) == OK:
			_status.text = "Gespeichert\n" + file
		else:
			_status.text = "Einzelbild konnte nicht gespeichert werden."
	_capturing = false
	if resume and generation == _generation:
		_set_playing(true)

func _window_input(event: InputEvent) -> void:
	if _ready_ui and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_toggle_play()
		root.set_input_as_handled()

func _shutdown() -> void:
	_playing = false
	_stop_audio()
	if is_instance_valid(_world):
		_world.free()
	_world = null
	# Audio playback resources are released by the mixer asynchronously.
	await create_timer(0.5).timeout
	quit()

## A short lifecycle check, also usable with --headless for parser checks.
func _smoke_test() -> void:
	var errors := 0
	for selection: Array in [[4, 3], [6, 1], [1, 0], [9, 4]]:
		_world_choice.select(selection[0])
		_event_choice.select(selection[1])
		_rebuild()
		if not is_instance_valid(_world) or _context.skin_id != WORLDS[selection[0]]:
			push_error("CIN-038 studio smoke: world selection " + str(selection))
			errors += 1
		_seek(0.61)
		var started := Time.get_ticks_usec()
		_set_playing(true)
		await process_frame
		_set_playing(false)
		# A cold graphics driver can take seconds for the first frame. Judge
		# progress against elapsed time, not an assumed frame duration.
		var elapsed := float(Time.get_ticks_usec() - started) / 1000000.0
		var maximum := minf(1.0, 0.61 + elapsed * _rate / FilmAudio.duration_for(String(_context.event)))
		if _progress < 0.61 or _progress > maximum + 0.01:
			push_error("CIN-038 studio smoke: playback progress " + str(selection))
			errors += 1
	_resize_preview()
	if _viewport.size.x < 64 or _viewport.size.y < 64:
		push_error("CIN-038 studio smoke: initial viewport size")
		errors += 1
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(960, 600)
		await create_timer(0.35).timeout
		_resize_preview()
		if _viewport.size != preview_size(_preview.size):
			push_error("CIN-038 studio smoke: resized viewport")
			errors += 1
		await _capture()
		if not _status.text.begins_with("Gespeichert\n"):
			push_error("CIN-038 studio smoke: screenshot")
			errors += 1
	print("CIN-038 studio smoke failures=", errors)
	_stop_audio()
	if is_instance_valid(_world):
		_world.free()
	_world = null
	await create_timer(0.6).timeout
	quit(1 if errors else 0)
