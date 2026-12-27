extends Node3D

const Stage = preload("res://chess_stage.gd")
const StoneSkin = preload("res://stone_skin.gd")
const Piece = preload("res://stone_piece.gd")
const Art = preload("res://art_ui.gd")
const Pack = preload("res://presentation_pack.gd")
const Polish = preload("res://polish_profile.gd")
const Visual = preload("res://visual_preferences.gd")
const Camera = preload("res://stone_camera.gd")
const Foot := Vector3(0, Stage.BOARD_TOP, 0)
const TYPES := ["P", "N", "B", "R", "Q", "K"]
const TYPE_LABELS := ["Bauer", "Springer", "Läufer", "Turm", "Dame", "König"]
const MODES := ["Materialien", "Auswahl", "Zug", "Schlag", "Auftritt", "Sieg",
	"Schach", "Rochade", "Umwandlung", "Matt", "Arena"]
enum Test { MATERIALS, SELECT, MOVE, STRIKE, SPAWN, WIN, CHECK, CASTLE, PROMOTION, MATE, ARENA }

@export var presentation: Pack = preload("res://stone_presentation.tres")
@export var polish: Polish = preload("res://polish_profile.tres")
@export_enum("Materialien", "Auswahl", "Zug", "Schlag", "Auftritt", "Sieg",
	"Schach", "Rochade", "Umwandlung", "Matt", "Arena") var preview: int = Test.MATERIALS
@export_enum("Normale Arena", "Turm-Schlag", "Umwandlung", "Damen-Schlag", "Matt") var arena_location: int = Camera.Event.ORDINARY
@export_enum("P", "N", "B", "R", "Q", "K") var figure: String = "N"
@export var dark_figure := false
@export_enum("P", "N", "B", "R", "Q") var captured_figure: String = "N"
@export_range(0.0, 1.0, 0.05) var effect_strength := 0.8
@export_range(0.35, 1.6, 0.05) var playback_speed := 1.0
@export_range(-65.0, 65.0, 1.0) var camera_angle := 19.0
@export var reduced_motion := false
@export var bright_effects := true
@export var autoplay := false

var stage: Stage
var skin: StoneSkin
var preferences := Visual.new()
var preview_polish: Polish
var models := Node3D.new()
var effects := Node3D.new()
var camera := Camera3D.new()
var overlay := CanvasLayer.new()
var panel: PanelContainer
var arena_field: HBoxContainer
var status: Label
var run: Tween
var playing := false
var hero: Piece
var other: Piece
var evolved: Piece
var focus := Vector3.ZERO
var camera_height := 9.0
var camera_distance := 11.0
var camera_size := 9.0


func _ready() -> void:
	stage = presentation.stage_script.new()
	stage.palette = presentation.palette
	add_child(stage)
	add_child(models)
	add_child(effects)
	skin = presentation.skin_script.new()
	skin.stage = stage
	skin.effects = effects
	preview_polish = polish.duplicate()
	skin.polish = preview_polish
	skin.preferences = preferences
	skin.motions = presentation.motions
	skin.hall_script = presentation.arena_script
	skin.arena_set = presentation.arenas
	skin.sound_set = presentation.sounds
	add_child(skin)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.current = true
	add_child(overlay)
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_close_lab)
	reset_preview()
	_layout()
	if autoplay:
		play_preview()


func reset_preview() -> void:
	if run != null:
		run.kill()
	skin.finish_entrances()
	skin.hall.reset()
	skin.audio.set_ambience_playing(false)
	skin.audio.stop_effects()
	_clear(models)
	_clear(effects)
	hero = null
	other = null
	evolved = null
	playing = false
	preferences.reduced_motion = reduced_motion
	preferences.intense_lights = bright_effects
	skin.hall.set_motion(reduced_motion)
	skin.hall.set_gameplay(preview == Test.ARENA, bright_effects)
	arena_field.visible = preview == Test.ARENA
	preview_polish.dust_particles = roundi(polish.dust_particles * effect_strength)
	preview_polish.light_energy = polish.light_energy * effect_strength
	focus = Vector3.ZERO
	camera_height = 9.0
	camera_distance = 11.0
	camera_size = 11.5
	if preview == Test.MATERIALS:
		_make_gallery()
	else:
		camera_height = 5.2
		camera_distance = 7.3
		camera_size = 4.65
		var symbol := figure.to_lower() if dark_figure else figure
		var opposite := "N" if dark_figure else "n"
		match preview:
			Test.MOVE:
				hero = _piece(symbol, Foot + Vector3.LEFT)
			Test.STRIKE, Test.CASTLE:
				hero = _piece(symbol, Foot + Vector3.LEFT)
				var opponent := captured_figure if dark_figure else captured_figure.to_lower()
				other = _piece(opponent if preview == Test.STRIKE else symbol, Foot + Vector3.RIGHT)
			Test.PROMOTION:
				hero = _piece("p" if dark_figure else "P", Foot)
				evolved = _piece(symbol if symbol.to_lower() != "p" else ("q" if dark_figure else "Q"), Foot)
				evolved.hide()
			Test.MATE:
				hero = _piece("k" if dark_figure else "K", Foot + Vector3.RIGHT * 0.66)
				other = _piece(opposite, Foot + Vector3.LEFT * 0.9)
			Test.ARENA:
				hero = _piece(symbol, Foot + Vector3.LEFT * 0.63)
				other = _piece(opposite, Foot + Vector3.RIGHT * 0.65)
				if arena_location == Camera.Event.ORDINARY:
					camera_height = 14.1
					camera_distance = 15.0
					camera_size = 11.6
				else:
					camera_height = 1.30
					camera_distance = 4.65
					camera_size = 3.65
					focus.y = 0.62
					skin.hall.begin(Foot, camera_angle, [], arena_location)
					skin.hall.present(effect_strength, focus, 0.35, bright_effects)
			_:
				hero = _piece(symbol, Foot)
	status.text = ""
	_pose_camera()


func play_preview() -> void:
	reset_preview()
	if preview == Test.MATERIALS:
		return
	var seconds := 1.25 / playback_speed
	playing = true
	status.text = "%s läuft" % MODES[preview]
	run = create_tween()
	match preview:
		Test.SELECT:
			skin.preview_piece(hero, playback_speed)
			run.tween_interval(polish.gesture_preview_seconds / playback_speed)
		Test.MOVE:
			skin.move_sound(hero.symbol, false)
			run.tween_method(_simple_move.bind(false), 0.0, 0.66, seconds * 0.66)
			run.tween_callback(func() -> void: skin.landing(Foot + Vector3.RIGHT, hero.symbol, 0.24, Vector3.RIGHT))
			run.tween_method(_simple_move.bind(false), 0.66, 1.0, seconds * 0.34)
		Test.STRIKE:
			skin.move_sound(hero.symbol, true)
			skin.attack_trace(hero.position, other.position, hero.symbol, seconds * 0.74)
			run.tween_method(_simple_move.bind(true), 0.0, 0.66, seconds * 0.66)
			run.tween_callback(func() -> void:
				var point := Foot + Vector3.RIGHT
				var duration := 0.85 / playback_speed
				skin.animate_capture(other, point, other.symbol, effect_strength, duration, Vector3.RIGHT)
				skin.capture_imprint(point, Vector3.RIGHT, effect_strength, duration, other.symbol))
			run.tween_method(_simple_move.bind(true), 0.66, 1.0, seconds * 0.34)
		Test.SPAWN:
			skin.spawn_piece(hero, Foot, 0.05, true, playback_speed)
			run.tween_interval(polish.spawn_seconds / playback_speed + 0.15)
		Test.WIN:
			skin.victory_effect(hero, seconds * 0.68)
			run.tween_method(_win_frame, 0.0, 1.0, seconds)
		Test.CHECK:
			skin.check(Foot, false, seconds)
			run.tween_interval(seconds)
		Test.CASTLE:
			skin.castle(Foot + Vector3.RIGHT * 0.8, Foot, seconds * 0.7)
			run.tween_method(_castle_frame, 0.0, 1.0, seconds)
		Test.PROMOTION:
			skin.renewal(Foot, hero.symbol, seconds)
			run.tween_method(_promotion_frame, 0.0, 1.0, seconds)
		Test.MATE:
			skin.check(hero.position, true, seconds)
			run.tween_method(_mate_frame, 0.0, 1.0, seconds)
		Test.ARENA:
			run.tween_method(_arena_frame, 0.0, 1.0, seconds * 2.0)
	run.tween_callback(func() -> void:
		playing = false
		status.text = "")


func _simple_move(progress: float, strike: bool) -> void:
	var distance := polish.capture_contact_gap if strike and not reduced_motion else 0.0
	skin.move_piece(hero, hero.symbol, Foot + Vector3.LEFT, Foot + Vector3.RIGHT * (1.0 - distance),
		progress, 0.66, strike, false, reduced_motion)
	var seconds := 1.25 / playback_speed
	hero.position.x += distance * skin.capture_follow_through((progress - 0.66) * seconds, seconds * 0.34)
	if progress >= 0.66:
		skin.contact_pose(hero, clampf(inverse_lerp(0.66, 1.0, progress), 0.0, 1.0), reduced_motion, Vector3.RIGHT)
	if strike and not reduced_motion and progress >= 0.54 and progress < 0.66:
		skin.react_to_capture(other, Foot + Vector3.RIGHT, Vector3.RIGHT, smoothstep(0.54, 0.66, progress))


func _win_frame(progress: float) -> void:
	skin.victory_pose(hero, progress, reduced_motion)


func _castle_frame(progress: float) -> void:
	skin.move_piece(hero, hero.symbol, Foot + Vector3.LEFT, Foot + Vector3.RIGHT * 0.8,
		progress, 0.65, false, false, reduced_motion)
	skin.move_piece(other, other.symbol, Foot + Vector3.RIGHT, Foot,
		progress, 0.65, false, true, reduced_motion)


func _promotion_frame(progress: float) -> void:
	skin.promotion_pose(hero, evolved, progress, reduced_motion)


func _mate_frame(progress: float) -> void:
	skin.bow_king(hero, Foot + Vector3.RIGHT * 0.66, other.position, progress, reduced_motion)
	if progress >= 0.99:
		skin.finish_bow(hero)


func _arena_frame(progress: float) -> void:
	if arena_location == Camera.Event.ORDINARY:
		return
	var weight := smoothstep(0.0, 0.35, progress)
	skin.hall.present(weight * effect_strength, focus, progress, bright_effects)
	camera_size = lerpf(5.4, 3.65, weight)
	_pose_camera()


func _make_gallery() -> void:
	for index in range(TYPES.size()):
		var x := float(index) * 1.16 - 2.9
		_piece(TYPES[index], Foot + Vector3(x, 0, 0.25))
		_piece(TYPES[index].to_lower(), Foot + Vector3(x, 0, -1.3))
	var samples: Array[Material] = stage.board_materials + stage.stone_colors + stage.trim_colors
	for index in range(samples.size()):
		var mesh := SphereMesh.new()
		mesh.radius = 0.31
		mesh.height = 0.62
		mesh.radial_segments = 24
		mesh.rings = 12
		Stage.shape(models, mesh, samples[index], Vector3(index * 0.79 - 2.77, 0.325, 2.28))


func _piece(symbol: String, point: Vector3) -> Piece:
	var item := stage.make_piece(symbol)
	item.position = point
	models.add_child(item)
	return item


func _build_ui() -> void:
	var host := Control.new()
	overlay.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = Art.font(PackedStringArray(["Segoe UI", "Arial", "sans-serif"]))
	theme.default_font_size = 15
	host.theme = theme
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Art.panel())
	host.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "Visual-Test"
	title.add_theme_font_override("font", Art.font(PackedStringArray(["Georgia", "Cambria"])))
	title.add_theme_font_size_override("font_size", 31)
	title.add_theme_color_override("font_color", Art.TEXT)
	stack.add_child(title)
	status = Label.new()
	status.add_theme_color_override("font_color", Art.GOLD)
	stack.add_child(status)
	_option(stack, "Probe", MODES, preview, func(value: int) -> void:
		preview = value
		reset_preview())
	arena_field = _option(stack, "Arena", skin.hall.location_names(), arena_location, func(value: int) -> void:
		arena_location = value
		reset_preview())
	arena_field.visibility_changed.connect(_layout, CONNECT_DEFERRED)
	var type_index := maxi(0, TYPES.find(figure))
	_option(stack, "Figur", TYPE_LABELS, type_index + (6 if dark_figure else 0), func(value: int) -> void:
		figure = TYPES[value % 6]
		dark_figure = value >= 6
		reset_preview(), true)
	_slider(stack, "Effektstärke", 0.0, 1.0, effect_strength, func(value: float) -> void: effect_strength = value)
	_slider(stack, "Kamerawinkel", -65.0, 65.0, camera_angle, func(value: float) -> void:
		camera_angle = value
		_pose_camera())
	var actions := HBoxContainer.new()
	for item in [["Abspielen", play_preview], ["Zurücksetzen", reset_preview]]:
		var button := Button.new()
		button.text = item[0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 40
		Art.dress(button, item[0] == "Abspielen")
		button.pressed.connect(item[1])
		actions.add_child(button)
	stack.add_child(actions)


func _option(stack: VBoxContainer, title: String, labels: Array, selected: int,
		changed: Callable, colors: bool = false) -> HBoxContainer:
	var row := _field(stack, title)
	var choice := OptionButton.new()
	choice.accessibility_name = title
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.custom_minimum_size.y = 36
	Art.dress(choice)
	for label: String in labels:
		choice.add_item(label + " · Weiß" if colors else label)
	if colors:
		for label: String in labels:
			choice.add_item(label + " · Schwarz")
	choice.select(selected)
	choice.item_selected.connect(changed)
	row.add_child(choice)
	return row


func _slider(stack: VBoxContainer, title: String, low: float, high: float, value: float, changed: Callable) -> void:
	var row := _field(stack, title)
	var slider := HSlider.new()
	slider.accessibility_name = title
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.02 if high < 2.0 else 1.0
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.add_theme_icon_override("grabber", Art.slider_knob(Art.GOLD))
	slider.add_theme_icon_override("grabber_highlight", Art.slider_knob(Color("#f4d6a8")))
	slider.add_theme_stylebox_override("slider", Art.surface(Color("#293136"), Art.LINE, 3, 3))
	slider.add_theme_stylebox_override("grabber_area", Art.surface(Art.GOLD.darkened(0.28), Art.LINE, 3, 3))
	slider.value_changed.connect(changed)
	row.add_child(slider)


func _field(stack: VBoxContainer, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 96
	label.add_theme_color_override("font_color", Art.MUTED)
	row.add_child(label)
	stack.add_child(row)
	return row


func _layout() -> void:
	if not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	panel.size = Vector2(minf(344, screen.x - 28), 0)
	panel.position = Vector2(screen.x - panel.size.x - 22,
		screen.y - panel.size.y - 20 if screen.x < 790 else 28)
	_pose_camera()


func _pose_camera() -> void:
	var screen := get_viewport().get_visible_rect().size
	var angle := deg_to_rad(camera_angle)
	camera.position = focus + Vector3(sin(angle) * camera_distance, camera_height, cos(angle) * camera_distance)
	camera.look_at(focus)
	var compact := screen.x < 790.0
	var visible_width := screen.x if compact else maxf(260.0, screen.x - panel.size.x - 44.0)
	var visible_height := maxf(170.0, panel.position.y - 18.0) if compact else screen.y
	camera.size = camera_size * maxf(1.0, maxf(screen.y / visible_height, screen.y * 0.88 / visible_width))
	camera.h_offset = (screen.x - visible_width) * 0.5 * camera.size / screen.y
	camera.v_offset = (visible_height - screen.y) * 0.5 * camera.size / screen.y
	skin.hall.confine_camera(camera, get_viewport().get_visible_rect().size)
	skin.hall.orient(camera.position)


func _clear(parent: Node3D) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _close_lab() -> void:
	skin.audio.stop_playback()
	await get_tree().create_timer(0.08).timeout
	get_tree().quit()
