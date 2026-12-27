extends Control
## Routes the front-end screens. The game owns the selected match state.

signal play_new
signal play_continue
signal open_settings(opener: Button)
signal feedback
signal preview_feedback
signal skin_confirmed(sample: AudioStream)

const Pack = preload("res://presentation_pack.gd")
const Studio = preload("res://menu_studio_panel.gd")

var polish
var skin_choices: Array[Pack] = []
var selected_skin := "stone"
var headline_font: Font
var dress_button: Callable
var studio: Studio
var in_play_menu := false
var can_resume := false
var preview_suspended := false
var reduced_motion := false
var intense_lights := true
var resume_skin_title := ""
var packs: Dictionary[String, Pack] = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pack: Pack in skin_choices:
		packs[pack.id] = pack
	studio = Studio.new()
	studio.configure(skin_choices, headline_font)
	studio.page_requested.connect(_on_page_requested)
	studio.skin_chosen.connect(_on_skin_chosen)
	studio.new_requested.connect(_on_new_requested)
	studio.resume_requested.connect(_on_resume_requested)
	studio.settings_requested.connect(_on_settings_requested)
	studio.preview_feedback.connect(func() -> void: preview_feedback.emit())
	add_child(studio)
	studio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	studio.set_motion_preference(reduced_motion)
	studio.set_light_preference(intense_lights)
	studio.set_suspended(preview_suspended)
	_sync_screen()
	_update_resume_label()

func show_front(can_continue: bool, play_menu: bool) -> void:
	can_resume = can_continue
	preview_suspended = false
	show()
	if is_instance_valid(studio):
		studio.set_suspended(false)
	_show_screen(play_menu)

func select_skin(id: String) -> void:
	if not packs.has(id):
		return
	selected_skin = id
	_sync_screen()

func set_resume_skin(skin_title: String) -> void:
	resume_skin_title = skin_title
	_update_resume_label()

func _update_resume_label() -> void:
	if is_instance_valid(studio) and is_instance_valid(studio.resume):
		studio.resume.tooltip_text = "Partie fortsetzen" + (" · " + resume_skin_title if not resume_skin_title.is_empty() else "")

func open_home() -> void:
	_show_screen(false)

func open_play() -> void:
	_show_screen(true)

func _show_screen(play_menu: bool) -> void:
	in_play_menu = play_menu
	_sync_screen()
	_focus_screen.call_deferred()

func _sync_screen() -> void:
	if is_instance_valid(studio):
		studio.set_state(selected_skin, in_play_menu, can_resume)

func _focus_screen() -> void:
	if is_visible_in_tree() and is_instance_valid(studio):
		studio.focus_default()

func _on_page_requested(skins: bool) -> void:
	feedback.emit()
	_show_screen(skins)

func _on_skin_chosen(id: String) -> void:
	if not in_play_menu or not packs.has(id):
		return
	select_skin(id)
	skin_confirmed.emit(packs[id].sounds.clips.get("tritt"))

func _on_new_requested() -> void:
	if in_play_menu:
		feedback.emit()
		play_new.emit()

func _on_resume_requested() -> void:
	if can_resume and not in_play_menu:
		feedback.emit()
		play_continue.emit()

func _on_settings_requested(opener: Button) -> void:
	feedback.emit()
	open_settings.emit(opener)

func set_preview_suspended(suspended: bool) -> void:
	preview_suspended = suspended
	if is_instance_valid(studio):
		studio.set_suspended(suspended)

func set_preferences(reduced: bool, lights: bool) -> void:
	reduced_motion = reduced
	intense_lights = lights
	if is_instance_valid(studio):
		studio.set_motion_preference(reduced)
		studio.set_light_preference(lights)

func start_control(for_resume := false) -> Control:
	if for_resume:
		return studio.resume
	return studio.action if in_play_menu else studio.play_nav
