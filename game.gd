extends Node3D

const Stage = preload("res://chess_stage.gd")
const Hud = preload("res://demo_hud.gd")
const History = preload("res://match_history.gd")
const Rules = preload("res://chess_rules.gd")
const Saves = preload("res://local_save.gd")
const StoneSkin = preload("res://stone_skin.gd")
const StonePiece = preload("res://stone_piece.gd")
const StoneCamera = preload("res://stone_camera.gd")
const PolishProfile = preload("res://polish_profile.gd")
const VisualPreferences = preload("res://visual_preferences.gd")
const FilmVariantPolicy = preload("res://cinematics/film_variant_policy.gd")
const PresentationPack = preload("res://presentation_pack.gd")
const Hall = preload("res://stone_hall.gd")
const IntroPortal = preload("res://match_intro_portal.gd")
const IntroDrops = preload("res://match_intro_drops.gd")
const FilmDirector = preload("res://cinematics/director.gd")
const FilmPreparation = preload("res://cinematics/film_preparation.gd")
const INTRO_PORTAL_SECONDS := 2.8
const INTRO_CAMERA_SPREAD := 1.045
const INTRO_CAMERA_RETURN_SECONDS := 12.0
const OUTSIDE := Rules.NONE
const CAPTURE_SECONDS := {"p": 1.2, "n": 1.42, "b": 1.57, "r": 2.15, "q": 2.9}
const CAPTURE_LENSES := {"p": Vector2(0.80, 2.2), "n": Vector2(1.08, -5.3), "b": Vector2(1.16, 5.2)}

enum Screen { MENU, DEMO, MATCH }

class PreparedMatch:
	var position: Rules
	var history: Array[History.Entry] = []
	var models := Node3D.new()
	var pieces: Dictionary[Vector2i, StonePiece] = {}

@export var polish: PolishProfile = preload("res://polish_profile.tres")
@export var presentation: PresentationPack = preload("res://stone_presentation.tres")
@export var additional_skins: Array[PresentationPack] = [
	preload("res://forest_presentation.tres"),
	preload("res://forge_presentation.tres"),
	preload("res://winter_presentation.tres"),
	preload("res://clockwork_presentation.tres"),
	preload("res://coral_presentation.tres"),
	preload("res://astral_presentation.tres"),
	preload("res://porcelain_presentation.tres"),
	preload("res://jade_presentation.tres"),
	preload("res://aurora_presentation.tres"),
]

const SCENARIOS := [
	{
		"name": "Normaler Zug",
		"fen": "8/5pk1/3p2p1/2pP4/2P1P3/1P3N2/P4PPP/4R1K1",
		"from": Vector2i(5, 2), "to": Vector2i(4, 4),
		"move": "Springer von f3 nach e5",
		"hint": "Wähle den markierten Springer und dann e5, oder zieh ihn direkt auf das Feld.",
		"result": "Springer auf e5", "seconds": 0.9,
	},
	{
		"name": "Schlagzug",
		"fen": "4k3/2p2p2/3p4/3n4/2B1P3/5N2/5PPP/4K3",
		"from": Vector2i(2, 3), "to": Vector2i(3, 4),
		"move": "Läufer schlägt auf d5",
		"hint": "Zieh den weißen Läufer von c4 auf den schwarzen Springer.",
		"result": "Schwarzer Springer geschlagen", "seconds": 1.42,
	},
	{
		"name": "Schachmatt",
		"fen": "6k1/5ppp/8/8/8/8/5PPP/4R1K1",
		"from": Vector2i(4, 0), "to": Vector2i(4, 7),
		"move": "Turm nach e8 · Matt",
		"hint": "Zieh den Turm von e1 auf die letzte Reihe. Der schwarze König ist eingeschlossen.",
		"result": "Schachmatt · Weiß gewinnt",
	},
	{
		"name": "Dame fällt",
		"fen": "6k1/5pp1/3p4/3q4/4P3/2N5/5PPP/4K3",
		"from": Vector2i(2, 2), "to": Vector2i(3, 4),
		"move": "Springer schlägt die Dame",
		"hint": "Wähle den weißen Springer auf c3 und schlage die Dame auf d5.",
		"result": "Schwarze Dame geschlagen",
	},
	{
		"name": "Turm fällt",
		"fen": "6k1/5pp1/4p3/3r4/2P5/3R4/5PPP/4K3",
		"from": Vector2i(3, 2), "to": Vector2i(3, 4),
		"move": "Turm schlägt auf d5",
		"hint": "Zieh den weißen Turm von d3 auf den schwarzen Turm.",
		"result": "Schwarzer Turm geschlagen",
	},
	{
		"name": "Umwandlung",
		"fen": "8/6P1/1k6/8/8/8/5PP1/4K3",
		"from": Vector2i(6, 6), "to": Vector2i(6, 7),
		"move": "Bauer wird auf g8 zur Dame",
		"hint": "Zieh den Bauern von g7 auf die letzte Reihe. In dieser Demo entsteht eine Dame.",
		"result": "Bauer zur Dame umgewandelt",
	},
]

var stage: Stage
var skin: StoneSkin
var hud: Hud
var camera: Camera3D
var piece_group: Node3D
var effects_group: Node3D
var target_group: Node3D
var gold_marker: Material
var free_marker: Material
var capture_marker: Material
var hover_material: StandardMaterial3D
var check_marker: Node3D
var from_marker: Node3D
var hover_marker: Node3D
var press_marker: Node3D
var rejected_marker: Node3D
var last_from_marker: Node3D
var last_to_marker: Node3D
var rejected_material: StandardMaterial3D
var rejection_animation: Tween
var selection_animation: Tween
var hovered_square := OUTSIDE
var pieces: Dictionary[Vector2i, Node3D] = {}
var selected_square := OUTSIDE
var targets: Array[Rules.Move] = []
var press_square := OUTSIDE
var press_actor := OUTSIDE
var press_position := Vector2.ZERO
var dragging := false
var dragged_piece: StonePiece
var returning_piece: StonePiece
var drag_return: Tween
var return_square := OUTSIDE
var drag_goal := Vector3.ZERO
var invalid_drag_marker: Node3D
var contact_shadow: MeshInstance3D
var contact_material: ShaderMaterial

var screen := Screen.MENU
var scenario_index := 0
var chess_position: Rules
var match_position: Rules
var match_skin_id := "stone"
var match_first_white := true
var current_skin: PresentationPack
var skin_choices: Array[PresentationPack] = []
var match_result := ""
var invalid_save := false
var starting_match := false
var start_cancelled := false
var committing_match := false
var intro_active := false
var intro_skipped := false
var intro_portal: IntroPortal
var intro_drops: IntroDrops
var intro_sound_tween: Tween
var intro_camera_tween: Tween
var intro_camera_active := false
var intro_camera_scale := 1.0
var intro_camera_size := 0.0
var intro_camera_offset := Vector2.ZERO
var retired_view_nodes: Array[Node] = []
var removing_retired_view := false
var save_path := Saves.DEFAULT_PATH
var audio_settings_path := StoneSkin.Sounds.DEFAULT_PATH
var visual_settings_path := VisualPreferences.DEFAULT_PATH
var preferences := VisualPreferences.new()
var claim_choices: Array[Rules.Move] = []
var claim_mode := false
var pending_promotion: Array[Rules.Move] = []
var promotion_origin := Vector3.INF
var playing := false
var finished := false
var impact_shown := false
var victory_shown := false
var promotion_started := false
var promotion_landed := false
var move_animation: Tween
var film_director
var film_occurrences: Dictionary = {}
var film_preparation: Node
var film_alternative_preparation: Node
var _automatic_preview_source := OUTSIDE
var film_camera_hidden := false
var film_camera_mask := 0
var settle_move := Callable()
var finish_turn := Callable()
var closing := false

var camera_focus := Vector3.ZERO
var camera_amount := 0.0
var camera_yaw := 17.0
var camera_zoom := 0.0
var camera_jolt := Vector2.ZERO
var capture_subjects := PackedVector3Array()
var cinematic: StoneCamera


func _ready() -> void:
	set_process(false)
	preferences.restore(visual_settings_path)
	skin_choices.append(presentation)
	for pack in additional_skins:
		if pack != null and not skin_choices.any(func(known: PresentationPack) -> bool: return known.id == pack.id):
			skin_choices.append(pack)
	piece_group = Node3D.new()
	add_child(piece_group)
	effects_group = Node3D.new()
	add_child(effects_group)
	_install_skin(presentation)
	target_group = Node3D.new()
	add_child(target_group)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 75.0
	add_child(camera)
	camera.current = true
	gold_marker = Stage.glowing(Color("#f1bf65"), 0.31)
	free_marker = Stage.glowing(Color("#a9e3cf"), 0.27)
	capture_marker = Stage.glowing(Color("#ffbb77"), 0.3)
	from_marker = _square_marker(gold_marker, 0.86)
	check_marker = _square_marker(Stage.glowing(Color("#ff8969"), 0.4), 0.91)
	hover_material = Stage.glowing(Color("#82c3bb"), 0.08)
	hover_marker = _square_marker(hover_material, 0.93)
	press_marker = _square_marker(Stage.glowing(Color("#f7d29a"), 0.16), 0.74)
	rejected_material = Stage.glowing(Color("#eb8c71"), 0.12)
	rejected_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rejected_marker = Node3D.new()
	add_child(rejected_marker)
	for angle: float in [-45.0, 45.0]:
		var line := Stage.box(rejected_marker, Vector3(0.52, 0.009, 0.047), rejected_material, Vector3.ZERO)
		line.rotation_degrees.y = angle
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	invalid_drag_marker = rejected_marker.duplicate()
	add_child(invalid_drag_marker)
	var invalid_tint := Stage.glowing(Color("#eb8c71"), 0.16)
	for line: MeshInstance3D in invalid_drag_marker.get_children():
		line.material_override = invalid_tint
	invalid_drag_marker.hide()
	var shadow_plane := PlaneMesh.new()
	shadow_plane.size = Vector2(0.93, 0.93)
	contact_material = ShaderMaterial.new()
	contact_material.shader = preload("res://piece_contact.gdshader")
	contact_shadow = Stage.shape(self, shadow_plane, contact_material, Vector3.ZERO)
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact_shadow.hide()
	last_from_marker = _square_marker(Stage.glowing(Color("#78968a"), 0.06), 0.63)
	last_to_marker = _square_marker(Stage.glowing(Color("#b2ad79"), 0.10), 0.78)
	hover_marker.hide()
	press_marker.hide()
	rejected_marker.hide()
	last_from_marker.hide()
	last_to_marker.hide()
	hud = Hud.new()
	hud.polish = polish
	hud.skin_choices = skin_choices
	hud.game_accent = presentation.ui_accent
	hud.game_surface = presentation.ui_surface
	hud.feedback_stream = presentation.sounds.clips.get("tritt")
	add_child(hud)
	hud.set_audio_levels(skin.audio.effects_level, skin.audio.ambience_level)
	hud.set_visual_preferences(preferences.reduced_motion, preferences.screen_shake, preferences.intense_lights)
	hud.set_film_preferences(preferences.film_speed, preferences.film_intensity)
	hud.sound_levels_changed.connect(_change_sound_levels)
	hud.visual_preferences_changed.connect(_change_visual_preferences)
	hud.film_preferences_changed.connect(_change_film_preferences)
	hud.reset_requested.connect(func() -> void: _load_scenario(scenario_index))
	hud.new_requested.connect(_request_new)
	hud.continue_requested.connect(_request_continue)
	hud.rematch_requested.connect(_request_rematch)
	hud.menu_requested.connect(_show_menu)
	hud.pause_changed.connect(_set_paused)
	hud.promotion_selected.connect(_promote)
	hud.skip_requested.connect(_skip_animation)
	hud.action_requested.connect(_handle_action)
	hud.layout_requested.connect(_layout, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_layout)
	get_window().focus_exited.connect(_clear_drag)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_close_game)
	var saved := Saves.inspect(save_path)
	match_position = saved.get("position")
	invalid_save = saved.status == Saves.Status.INVALID
	match_skin_id = _find_skin(saved.get("skin", presentation.id)).id
	match_first_white = saved.get("first_player_white", true)
	hud.front.select_skin(match_skin_id)
	_show_menu()
	if invalid_save:
		hud.show_notice("Der vorhandene Spielstand kann nicht fortgesetzt werden.")
	_layout()
	_layout.call_deferred()


func _find_skin(id: String) -> PresentationPack:
	for pack in skin_choices:
		if pack.id == id:
			return pack
	return presentation


func _install_skin(pack: PresentationPack, prepared: Hall.Geometry = null, prepared_stage: Stage = null) -> void:
	if pack == current_skin and prepared_stage == null:
		return
	_cancel_film_preparation()
	var levels := Vector2(-1, -1)
	if current_skin != null:
		_clear_drag()
		skin.finish_entrances()
		levels = Vector2(skin.audio.effects_level, skin.audio.ambience_level)
		skin.audio.store_levels()
		skin.audio.stop_playback()
		_clear_children(effects_group)
		pieces.clear()
		if prepared_stage != null:
			skin.hall.retire()
			skin.process_mode = Node.PROCESS_MODE_DISABLED
			stage.retire()
			piece_group.hide()
			retired_view_nodes.append_array([skin, stage, piece_group])
			if not removing_retired_view:
				_remove_retired_view.call_deferred()
			piece_group = Node3D.new()
			add_child(piece_group)
		else:
			_clear_children(piece_group)
			remove_child(skin)
			skin.queue_free()
			remove_child(stage)
			stage.queue_free()
	current_skin = pack
	if prepared_stage == null:
		stage = pack.stage_script.new()
		stage.palette = pack.palette
		add_child(stage)
	else:
		stage = prepared_stage
		stage.install_at(self)
		# Let the render server finish transferring the board before the arena joins it.
		await get_tree().process_frame
	cinematic = pack.camera_script.new()
	cinematic.profile = pack.closeups
	skin = pack.skin_script.new()
	skin.effects = effects_group
	skin.stage = stage
	skin.settings_path = audio_settings_path
	skin.polish = polish
	skin.preferences = preferences
	skin.motions = pack.motions
	skin.sound_set = pack.sounds
	skin.hall_script = pack.arena_script
	skin.arena_set = pack.arenas
	skin.prepared_arena = prepared
	add_child(skin)
	skin.hall.match_room_cut = cinematic.profile.match_room_cut
	if levels.x >= 0.0:
		skin.audio.set_levels(levels.x, levels.y)
	if hud != null:
		hud.set_game_skin(pack.ui_accent, pack.ui_surface, pack.sounds.clips.get("tritt"))
	if prepared != null:
		skin.hall.queue_prepare_rooms(_may_prepare_rooms, func() -> bool: return preferences.reduced_motion)


func _may_prepare_rooms() -> bool:
	return screen == Screen.MATCH and not starting_match and not playing and not closing


func _remove_retired_view() -> void:
	if removing_retired_view:
		return
	removing_retired_view = true
	var pending: Array[Node] = []
	while not retired_view_nodes.is_empty() or not pending.is_empty():
		await get_tree().process_frame
		if starting_match:
			continue
		pending.append_array(retired_view_nodes)
		retired_view_nodes.clear()
		var slice_started := Time.get_ticks_usec()
		while not pending.is_empty() and Time.get_ticks_usec() - slice_started < 4500:
			var node: Node = pending.back()
			# The hall may be awaiting a frame inside a geometry build. Its
			# subtree must survive until that coroutine observes retirement.
			if node is Hall and node.preparing_rooms:
				break
			if node is StoneSkin.Sounds or node.get_child_count() == 0:
				pending.pop_back()
				node.free()
			else:
				pending.append_array(node.get_children())
	removing_retired_view = false


func _layout() -> void:
	if not is_inside_tree():
		return
	hud.layout(get_viewport().get_visible_rect().size)
	_pose_camera()


func _set_paused(paused: bool) -> void:
	if paused:
		_clear_drag()
		_hide_hover()
	get_tree().paused = paused


func _change_visual_preferences(reduced: bool, shake: bool, lights: bool) -> void:
	var film_options_changed := (preferences.reduced_motion != reduced or preferences.screen_shake != shake
		or preferences.intense_lights != lights)
	if film_options_changed:
		_cancel_film_preparation()
	preferences.reduced_motion = reduced
	preferences.screen_shake = shake
	preferences.intense_lights = lights
	hud.set_visual_preferences(reduced, shake, lights)
	skin.hall.set_bright(lights)
	skin.hall.set_motion(reduced)
	if not shake:
		camera_jolt = Vector2.ZERO
	if playing and (reduced or (film_options_changed and is_instance_valid(film_director))):
		_finish_animation_immediately()
	if reduced and pieces.has(selected_square):
		var piece := pieces[selected_square] as StonePiece
		skin.release_preview(piece)
	if film_options_changed:
		_prepare_promotion_preview()
	if preferences.save(visual_settings_path) != OK:
		hud.show_notice("Die Darstellungseinstellungen konnten nicht gespeichert werden.")


func _change_film_preferences(speed: float, intensity: float) -> void:
	var next_speed := clampf(speed, 0.5, 1.5) if is_finite(speed) else 1.0
	var next_intensity := clampf(intensity, 0.0, 1.0) if is_finite(intensity) else 1.0
	if is_equal_approx(preferences.film_speed, next_speed) and is_equal_approx(preferences.film_intensity, next_intensity):
		return
	_cancel_film_preparation()
	preferences.film_speed = next_speed
	preferences.film_intensity = next_intensity
	hud.set_film_preferences(next_speed, next_intensity)
	if playing and is_instance_valid(film_director):
		_finish_animation_immediately()
	_prepare_promotion_preview()
	if preferences.save(visual_settings_path) != OK:
		hud.show_notice("Die Filmeinstellungen konnten nicht gespeichert werden.")


func _change_sound_levels(effects: float, ambience: float) -> void:
	skin.audio.set_levels(effects, ambience)
	if is_instance_valid(film_director):
		film_director.set_effects_level(effects)


func _close_game() -> void:
	if closing:
		return
	closing = true
	_skip_intro()
	if is_instance_valid(film_director):
		_finish_animation_immediately()
	_cancel_film_preparation()
	_cancel_match_start()
	_clear_drag()
	hud.front.set_preview_suspended(true)
	hud.stop_feedback()
	var ambience_id := skin.audio.stop_playback()
	skin.audio.store_levels()
	while starting_match:
		await get_tree().process_frame
	var latest_ambience_id := skin.audio.stop_playback()
	skin.audio.store_levels()
	# Give short effects time to drain and let the mixer release the ambience.
	# Keep shutdown bounded if the audio device stops processing.
	var stopped_at := Time.get_ticks_msec()
	while Time.get_ticks_msec() - stopped_at < 500:
		await get_tree().process_frame
		if Time.get_ticks_msec() - stopped_at >= 80 and not is_instance_id_valid(ambience_id) \
				and not is_instance_id_valid(latest_ambience_id):
			break
	get_tree().quit()


func _show_menu(show_play := false) -> void:
	if playing or starting_match:
		return
	screen = Screen.MENU
	chess_position = Rules.from_fen()
	_show_position()
	hud.show_menu(_has_saved_match(), show_play)
	hud.front.set_resume_skin(_find_skin(match_skin_id).display_name)


func _request_new() -> void:
	if starting_match or closing:
		return
	if _has_saved_match():
		hud.confirm("replace", "Die laufende Partie wird durch eine neue Partie ersetzt.", "Neue Partie starten")
	elif invalid_save:
		hud.confirm("replace", "Der bisherige Spielstand kann nicht fortgesetzt werden. Möchtest du ihn ersetzen?",
			"Neue Partie starten")
	else:
		_start_match()


func _has_saved_match() -> bool:
	return match_position != null and match_result.is_empty()


func _start_match() -> void:
	_prepare_match_start(_find_skin(hud.front.selected_skin), true)


func _request_continue() -> void:
	if _has_saved_match():
		_prepare_match_start(_find_skin(match_skin_id), match_first_white, true)


func _request_rematch(skin_id: String, first_white: bool) -> void:
	if screen == Screen.MATCH and finished and not playing:
		_prepare_match_start(_find_skin(skin_id), first_white)


func _prepare_match_start(chosen: PresentationPack, first_white: bool, resume := false) -> void:
	if starting_match or closing:
		return
	starting_match = true
	start_cancelled = false
	var show_intro := _should_play_intro(resume)
	if show_intro:
		intro_portal = IntroPortal.new()
		add_child(intro_portal)
		intro_portal.capture()
	var opener: Control = hud.rematch_button if screen == Screen.MATCH else hud.front.start_control()
	if resume:
		opener = hud.front.start_control(true)
	hud.show_starting(chosen.display_name, opener)
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	var prepared: Hall.Geometry
	var prepared_stage: Stage
	var workbench: SubViewport
	var draft: PreparedMatch
	# A partly prepared arena can still be building in the background. Build a
	# separate one for the intro so its groups have a single owner.
	var rebuild := chosen != current_skin or (show_intro and skin.hall.base.pending_base_details)
	if not start_cancelled and rebuild:
		var builder: Hall = chosen.arena_script.new()
		prepared = builder.create_geometry(chosen.palette)
		builder.free()
		prepared.hide()
		prepared.build_cancelled = func() -> bool: return start_cancelled
		add_child(prepared)
		var arena_scene := chosen.arenas.scene_for(StoneCamera.Event.ORDINARY) if chosen.arenas != null else null
		if arena_scene == null:
			await prepared.prepare_playable(chosen.palette)
			if show_intro and not start_cancelled and prepared.pending_base_details:
				await prepared.finish_playable()
		else:
			await prepared.build_in_steps(StoneCamera.Event.ORDINARY, chosen.palette, arena_scene)
		prepared.build_cancelled = Callable()
		if not start_cancelled:
			workbench = SubViewport.new()
			workbench.own_world_3d = true
			workbench.render_target_update_mode = SubViewport.UPDATE_DISABLED
			add_child(workbench)
			prepared_stage = chosen.stage_script.new()
			prepared_stage.palette = chosen.palette
			prepared_stage.defer_board_setup = true
			prepared_stage.hide()
			workbench.add_child(prepared_stage)
			await get_tree().process_frame
			if not start_cancelled:
				await prepared_stage.prepare_board()
	if not start_cancelled:
		draft = PreparedMatch.new()
		draft.position = match_position if resume else Rules.from_fen()
		await _prepare_match_pieces(draft, prepared_stage if prepared_stage != null else stage)
	if not start_cancelled:
		draft.history = History.replay(draft.position.move_log)
		await get_tree().process_frame
	if not start_cancelled:
		committing_match = true
		hud.lock_start_confirmation()
		if resume or _save_new_match(chosen, first_white, draft.position):
			var restart := not resume and screen == Screen.MATCH
			await _install_skin(chosen, prepared, prepared_stage)
			stage.hide()
			await get_tree().process_frame
			screen = Screen.MATCH
			chess_position = match_position
			_show_position(draft, not show_intro)
			if not show_intro:
				await get_tree().process_frame
			if show_intro and not closing:
				intro_active = true
				hud.set_intro_active(true)
				_show_match_hud(restart, draft.history, true)
				await _play_match_intro(chosen)
			else:
				_show_match_hud(restart, draft.history)
	_finish_match_start(prepared, workbench, draft)


func _should_play_intro(resume: bool) -> bool:
	# A headless run has no visible transition. Resuming a game should also be immediate.
	return not resume and not preferences.reduced_motion and DisplayServer.get_name() != "headless"


func _play_match_intro(chosen: PresentationPack) -> void:
	intro_skipped = false
	intro_drops = IntroDrops.new()
	add_child(intro_drops)
	intro_drops.prepare(skin, pieces, chosen.id)
	_begin_intro_camera()
	intro_portal.set_intensity(preferences.intense_lights)
	_play_intro_portal_sound()
	await intro_portal.open(chosen.palette.inlay, chosen.palette.fill_color, INTRO_PORTAL_SECONDS, chosen.id)
	_stop_intro_sound_sequence()
	if not intro_skipped and not closing:
		await intro_drops.play()
	if is_instance_valid(intro_drops):
		intro_drops.finish()
		intro_drops.queue_free()
	intro_drops = null
	_dispose_intro_portal()
	_stop_intro_camera()
	if not intro_skipped and not closing:
		await hud.reveal_intro()
	intro_active = false
	hud.set_intro_active(false)


func _dispose_intro_portal() -> void:
	if is_instance_valid(intro_portal):
		intro_portal.close()
		intro_portal.queue_free()
	intro_portal = null


func _skip_intro() -> void:
	if not intro_active or intro_skipped:
		return
	# Set the flag before waking either awaited animation.
	intro_skipped = true
	_stop_intro_sound_sequence()
	_stop_intro_camera()
	hud.finish_intro_reveal()
	skin.audio.stop_effects()
	if is_instance_valid(intro_drops):
		intro_drops.finish()
	if is_instance_valid(intro_portal):
		intro_portal.close()


func _play_intro_portal_sound() -> void:
	_stop_intro_sound_sequence()
	skin.audio.play_effect("schaben", 0.25, 0.76)
	intro_sound_tween = create_tween()
	intro_sound_tween.tween_interval(INTRO_PORTAL_SECONDS * 0.20)
	intro_sound_tween.tween_callback(func() -> void: skin.audio.play_effect("umwandlung", 0.36, 0.90))
	intro_sound_tween.tween_interval(INTRO_PORTAL_SECONDS * 0.39)
	intro_sound_tween.tween_callback(func() -> void: skin.audio.play_effect("schaben", 0.22, 1.08))
	intro_sound_tween.tween_interval(INTRO_PORTAL_SECONDS * 0.22)
	intro_sound_tween.tween_callback(func() -> void: skin.audio.play_effect("auftritt", 0.28, 0.95))


func _stop_intro_sound_sequence() -> void:
	if intro_sound_tween != null:
		intro_sound_tween.kill()
		intro_sound_tween = null

## The orthographic framing only widens, keeping the complete board visible.
func _begin_intro_camera() -> void:
	if preferences.reduced_motion:
		return
	intro_camera_active = true
	intro_camera_scale = 1.0
	# Capture the current layout after showing the match HUD. Resizes refresh it in _pose_camera().
	_layout()
	intro_camera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_camera_tween.tween_method(_set_intro_camera_scale, 1.0, INTRO_CAMERA_SPREAD, INTRO_PORTAL_SECONDS)
	intro_camera_tween.tween_method(_set_intro_camera_scale, INTRO_CAMERA_SPREAD, 1.0, INTRO_CAMERA_RETURN_SECONDS)

func _set_intro_camera_scale(value: float) -> void:
	intro_camera_scale = value
	if not intro_camera_active or intro_camera_size <= 0.0:
		return
	camera.size = intro_camera_size * value
	camera.h_offset = intro_camera_offset.x * value
	camera.v_offset = intro_camera_offset.y * value

func _stop_intro_camera() -> void:
	if intro_camera_tween != null:
		intro_camera_tween.kill()
		intro_camera_tween = null
	if not intro_camera_active:
		return
	intro_camera_active = false
	intro_camera_scale = 1.0
	_pose_camera()


func _prepare_match_pieces(draft: PreparedMatch, model_stage: Stage) -> void:
	var slice_started := Time.get_ticks_usec()
	for square: Vector2i in draft.position.board:
		if start_cancelled:
			return
		var model := model_stage.make_piece(draft.position.board[square])
		model.position = _world(square)
		draft.models.add_child(model)
		draft.pieces[square] = model
		if Time.get_ticks_usec() - slice_started >= 6500:
			await get_tree().process_frame
			slice_started = Time.get_ticks_usec()


func _cancel_match_start() -> void:
	if starting_match and not start_cancelled and not committing_match:
		start_cancelled = true
		hud.show_start_cancelling()


func _finish_match_start(prepared: Hall.Geometry, workbench: SubViewport, draft: PreparedMatch) -> void:
	_dispose_intro_portal()
	if is_instance_valid(prepared) and prepared.get_parent() == self:
		prepared.free()
	if is_instance_valid(workbench):
		workbench.free()
	if draft != null and not draft.models.is_inside_tree():
		draft.models.free()
	committing_match = false
	starting_match = false
	hud.finish_starting()
	if not start_cancelled and not closing:
		_prepare_promotion_preview()


func _start_match_with(chosen: PresentationPack, first_white: bool, prepared: Hall.Geometry = null,
		prepared_stage: Stage = null, draft: PreparedMatch = null) -> void:
	var fresh: Rules = draft.position if draft != null else Rules.from_fen()
	if _save_new_match(chosen, first_white, fresh):
		_resume_match(screen == Screen.MATCH, prepared, prepared_stage, draft)


func _save_new_match(chosen: PresentationPack, first_white: bool, fresh: Rules) -> bool:
	var error := Saves.write(save_path, fresh, true, chosen.id, first_white)
	if error != OK and (_has_saved_match() or invalid_save):
		hud.show_notice("Der vorhandene Spielstand konnte nicht ersetzt werden.")
		return false
	invalid_save = false
	match_position = fresh
	match_skin_id = chosen.id
	match_first_white = first_white
	match_result = ""
	hud.front.select_skin(chosen.id)
	_show_save_status(error)
	return true


func _resume_match(restart := false, prepared: Hall.Geometry = null, prepared_stage: Stage = null,
		draft: PreparedMatch = null) -> void:
	if not _has_saved_match():
		return
	screen = Screen.MATCH
	await _install_skin(_find_skin(match_skin_id), prepared, prepared_stage)
	chess_position = match_position
	_show_position(draft)
	var history := draft.history if draft != null else History.replay(chess_position.move_log)
	_show_match_hud(restart, history)


func _show_match_hud(restart: bool, history: Array[History.Entry], intro := false) -> void:
	hud.set_match_history(current_skin, history, match_first_white)
	hud.show_match(restart, intro)
	_prepare_turn()


func _load_scenario(index: int) -> void:
	if playing or starting_match:
		return
	screen = Screen.DEMO
	_install_skin(_find_skin(hud.front.selected_skin))
	scenario_index = index
	var scenario: Dictionary = SCENARIOS[index]
	chess_position = Rules.from_fen(scenario.fen)
	_show_position()
	hud.show_demo()
	hud.configure(scenario.move, scenario.hint)


func _show_position(draft: PreparedMatch = null, spawn_entrances := true) -> void:
	_cancel_film_preparation()
	_clear_drag()
	_hide_hover()
	rejected_marker.hide()
	last_from_marker.hide()
	last_to_marker.hide()
	hud.set_board_cover(0.0)
	hud.set_skip_available(false)
	hud.show_mate_result("")
	_end_cinematic()
	stage.visible = screen != Screen.MENU
	skin.hall.set_gameplay(stage.visible, preferences.intense_lights)
	skin.audio.set_ambience_playing(screen != Screen.MENU)
	skin.finish_entrances()
	_clear_children(piece_group)
	_clear_children(effects_group)
	pieces.clear()
	finished = false
	claim_mode = false
	claim_choices.clear()
	pending_promotion.clear()
	promotion_origin = Vector3.INF
	_clear_selection()
	if screen != Screen.MENU:
		if draft != null:
			piece_group.add_child(draft.models)
			pieces.assign(draft.pieces)
		for square in chess_position.board:
			var piece := pieces[square] as StonePiece if draft != null else _add_piece(square, chess_position.board[square])
			var delay := float(square.x) * 0.019 + float(absi(square.y - 3)) * 0.012
			if spawn_entrances and not preferences.reduced_motion:
				skin.spawn_piece(piece, _world(square), delay, piece.symbol == "K")
			else:
				skin.rest_piece(piece, piece.symbol, _world(square))
	camera_yaw = _view_angle(chess_position.white_to_move)
	camera_amount = 0.0
	camera_zoom = 0.0
	camera_jolt = Vector2.ZERO
	check_marker.hide()
	_pose_camera()


func _add_piece(square: Vector2i, symbol: String) -> StonePiece:
	var piece := stage.make_piece(symbol)
	piece_group.add_child(piece)
	piece.position = _world(square)
	pieces[square] = piece
	return piece


func _clear_children(group: Node3D) -> void:
	for node in group.get_children():
		group.remove_child(node)
		node.queue_free()


func _prepare_turn() -> void:
	_cancel_film_preparation()
	claim_choices.clear()
	claim_mode = false
	var king := chess_position.king_square(chess_position.white_to_move)
	var in_check := chess_position.in_check(chess_position.white_to_move)
	check_marker.visible = in_check
	if in_check:
		check_marker.position = _world(king) + Vector3.UP * 0.012
	if not finished and chess_position.claim_reason().is_empty() and _can_reach_claim():
		for candidate in chess_position.all_legal_moves():
			if not chess_position.claim_after(candidate).is_empty():
				claim_choices.append(candidate)
	_show_last_move()
	_update_match_hud()
	_prepare_promotion_preview()


## Find the same first legal promotion that selecting its pawn would preview.
## Only pawns on the penultimate rank need a legal-move search.
func _promotion_preview_move() -> Rules.Move:
	var pawn := "P" if chess_position.white_to_move else "p"
	var rank := 6 if chess_position.white_to_move else 1
	for square: Vector2i in chess_position.board:
		if square.y != rank or chess_position.board[square] != pawn:
			continue
		for move: Rules.Move in chess_position.legal_moves_at(square):
			if not move.promotion.is_empty():
				return move
	return null


func _prepare_promotion_preview() -> void:
	if (screen != Screen.MATCH or starting_match or intro_active or closing or playing or finished
			or preferences.reduced_motion or claim_mode or not claim_choices.is_empty()
			or not pending_promotion.is_empty() or selected_square != OUTSIDE
			or DisplayServer.get_name() == "headless" or not chess_position.claim_reason().is_empty()):
		return
	var move := _promotion_preview_move()
	if move == null:
		return
	var context := _film_preview_context(move)
	if context.is_empty():
		return
	var size := Vector2i(get_viewport().get_visible_rect().size)
	_film_preparer().call("request", context, size, int(get_viewport().msaa_3d),
		int(get_viewport().screen_space_aa))
	_automatic_preview_source = move.source


func _show_last_move() -> void:
	if chess_position.move_log.is_empty():
		return
	var move: String = chess_position.move_log.back()
	last_from_marker.position = _world(Rules.parse_address(move.substr(0, 2))) + Vector3.UP * 0.010
	last_to_marker.position = _world(Rules.parse_address(move.substr(2, 2))) + Vector3.UP * 0.010
	last_from_marker.show()
	last_to_marker.show()


func _can_reach_claim() -> bool:
	if chess_position.halfmoves >= 99:
		return true
	for occurrences: int in chess_position.repetitions.values():
		if occurrences >= 2:
			return true
	return false


func _update_match_hud(switching_sides: bool = false) -> void:
	var side := _side_name(chess_position.white_to_move)
	var headline := "Zug %d · %s am Zug" % [chess_position.fullmoves, side]
	var white_highlight := chess_position.white_to_move if not playing or switching_sides else not chess_position.white_to_move
	var player := 1 if white_highlight == match_first_white else 2
	var detail := "Person %d" % player
	if not chess_position.move_log.is_empty():
		detail += " · " + _last_move_label()
	if not pending_promotion.is_empty():
		detail = "Wähle die neue Figur."
	elif claim_mode:
		detail = "Wähle den Zug, mit dem du Remis reklamieren möchtest."
	elif chess_position.in_check(chess_position.white_to_move):
		detail += " · Schach"
	if playing:
		var mover := _side_name(not chess_position.white_to_move)
		var number := chess_position.fullmoves - int(chess_position.white_to_move and not switching_sides)
		headline = "Zug %d · %s übernimmt" % [number, side] if switching_sides else "Zug %d · %s zieht" % [number, mover]
	elif finished:
		headline = match_result
		detail = ""
	var can_claim := not chess_position.claim_reason().is_empty() or not claim_choices.is_empty()
	hud.set_match(headline, detail, playing, finished, not pending_promotion.is_empty(),
		can_claim, claim_mode, chess_position.move_log.size() >= 2, chess_position.white_to_move,
		white_highlight)


func _last_move_label() -> String:
	var notation: String = chess_position.move_log.back()
	# The default Web font does not include the arrow glyph.
	var label := notation.substr(0, 2) + " - " + notation.substr(2, 2)
	if notation.length() > 4:
		label += " = " + str({"q": "D", "r": "T", "b": "L", "n": "S"}.get(notation[4], notation[4]))
	return label


func _handle_action(action: String) -> void:
	match action:
		"cancel_start":
			_cancel_match_start()
		"replace":
			_start_match()
		"claim":
			_toggle_claim()
		"offer":
			var opponent := _side_name(not chess_position.white_to_move)
			hud.confirm("accept_draw", "%s, nimmst du das Remisangebot an?" % opponent, "Remis annehmen")
		"resign":
			var side := _side_name(chess_position.white_to_move)
			hud.confirm("confirm_resign", "Möchtest du als %s aufgeben?" % side, "Aufgeben")
		"accept_draw":
			_finish_match(Rules.Result.new(Rules.EndReason.AGREEMENT))
		"confirm_resign":
			var outcome := chess_position.resignation_outcome()
			_finish_match(outcome)
			if outcome.winner != Rules.Winner.NONE:
				var winner_king: StonePiece = pieces.get(chess_position.king_square(outcome.winner == Rules.Winner.WHITE))
				skin.celebrate(winner_king)
		"cancel_promotion":
			if promotion_origin.is_finite() and not pending_promotion.is_empty():
				var source := pending_promotion[0].source
				_return_drag(pieces.get(source), source)
			pending_promotion.clear()
			promotion_origin = Vector3.INF
			_cancel_film_preparation()
			_clear_selection()
			_update_match_hud()


func _toggle_claim() -> void:
	_cancel_film_preparation()
	_clear_selection()
	if claim_mode:
		claim_mode = false
	else:
		var outcome := chess_position.claim_outcome()
		if outcome.reason != Rules.EndReason.NONE:
			_finish_match(outcome)
			return
		claim_mode = not claim_choices.is_empty()
	_update_match_hud()
	if not claim_mode:
		_prepare_promotion_preview()


func _finish_match(outcome: Rules.Result) -> void:
	_cancel_film_preparation()
	match_result = outcome.label()
	finished = true
	claim_mode = false
	pending_promotion.clear()
	_clear_selection()
	_show_save_status(Saves.write(save_path, chess_position, false, match_skin_id, match_first_white))
	_update_match_hud()


func _show_save_status(error: Error) -> void:
	hud.show_notice("" if error == OK else "Der Spielstand konnte nicht gespeichert werden.")


func _side_name(side: bool) -> String:
	return "Weiß" if side else "Schwarz"


func _world(square: Vector2i) -> Vector3:
	return Stage.square(square.x, square.y)


func _square_marker(material: Material, width: float) -> Node3D:
	var marker := Node3D.new()
	add_child(marker)
	for direction in [-1.0, 1.0]:
		var edge: float = width * 0.5 * direction
		var horizontal := Stage.box(marker, Vector3(width, 0.009, 0.031), material, Vector3(0, 0, edge))
		var vertical := Stage.box(marker, Vector3(0.031, 0.009, width), material, Vector3(edge, 0, 0))
		horizontal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vertical.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return marker


func _clear_selection(moving_piece: Node3D = null) -> void:
	if selection_animation != null:
		selection_animation.kill()
	var previous: StonePiece = pieces.get(selected_square)
	if is_instance_valid(previous) and previous != moving_piece:
		skin.release_preview(previous)
	selected_square = OUTSIDE
	targets.clear()
	_clear_children(target_group)
	from_marker.visible = screen == Screen.DEMO and not finished and not playing
	from_marker.scale = Vector3.ONE
	if from_marker.visible:
		from_marker.position = _world(SCENARIOS[scenario_index].from) + Vector3.UP * 0.013


func _moves_at(square: Vector2i) -> Array[Rules.Move]:
	if screen == Screen.DEMO and square != SCENARIOS[scenario_index].from:
		return []
	var available := chess_position.legal_moves_at(square)
	var filtered: Array[Rules.Move] = []
	for move in available:
		if screen == Screen.DEMO and move.target != SCENARIOS[scenario_index].to:
			continue
		if screen == Screen.DEMO and not move.promotion.is_empty() and move.promotion != "q":
			continue
		if claim_mode and not _is_claim_choice(move):
			continue
		filtered.append(move)
	return filtered


func _is_claim_choice(move: Rules.Move) -> bool:
	for choice in claim_choices:
		if choice.source == move.source and choice.target == move.target and choice.promotion == move.promotion:
			return true
	return false


func _select_piece(square: Vector2i) -> void:
	if _automatic_preview_source != OUTSIDE:
		if square != _automatic_preview_source:
			_cancel_film_preparation()
		_automatic_preview_source = OUTSIDE
	_clear_selection()
	targets = _moves_at(square)
	if targets.is_empty():
		_cancel_film_preparation(true)
		return
	selected_square = square
	skin.preview_piece(pieces[square])
	from_marker.position = _world(square) + Vector3.UP * 0.013
	from_marker.show()
	selection_animation = null
	if not preferences.reduced_motion:
		selection_animation = target_group.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		from_marker.scale = Vector3.ONE * 0.92
		selection_animation.tween_property(from_marker, "scale", Vector3.ONE, polish.selection_seconds)
	var marked: Array[Vector2i] = []
	var dot := CylinderMesh.new()
	dot.height = 0.012
	dot.top_radius = 0.107
	dot.bottom_radius = 0.107
	dot.radial_segments = 24
	for move in targets:
		if move.target in marked:
			continue
		marked.append(move.target)
		var point := _world(move.target) + Vector3.UP * 0.021
		var marker := (Stage.shape(target_group, dot, free_marker, point) if move.capture == OUTSIDE
			else Stage.torus(target_group, 0.437, 0.057, capture_marker, point))
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if selection_animation != null:
			marker.scale = Vector3.ONE * 0.7
			selection_animation.tween_property(marker, "scale", Vector3.ONE, polish.selection_seconds)
	_preview_film(square)


func _on_board(point: Vector2) -> Vector2i:
	var hit: Variant = _board_hit(point)
	if hit == null:
		return OUTSIDE
	var square := Vector2i(floori(hit.x + 4.0), floori(4.0 - hit.z))
	return square if Rules.inside(square) else OUTSIDE


func _board_hit(point: Vector2) -> Variant:
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	return Plane(Vector3.UP, Stage.BOARD_TOP).intersects_ray(origin, direction)


func _pick_square(point: Vector2, prioritize_target := true) -> Vector2i:
	var tile := _on_board(point)
	if prioritize_target:
		for move in targets:
			if move.target == tile:
				return tile
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var closest := INF
	var hit := tile
	for square in pieces:
		var pawn: bool = chess_position.board.get(square, "").to_lower() == "p"
		for height: float in [0.25, 0.57, 0.71 if pawn else 0.91]:
			var offset := _world(square) + Vector3.UP * height - origin
			var distance := offset.dot(direction)
			var nearest := offset - direction * distance
			if nearest.length_squared() <= 0.07 and distance < closest:
				closest = distance
				hit = square
	return hit


func _board_enabled() -> bool:
	return not (closing or starting_match or screen == Screen.MENU or playing or finished or hud.blocks_board()
		or not pending_promotion.is_empty())


func _unhandled_input(event: InputEvent) -> void:
	if not _board_enabled():
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
			and hud.stage_area.has_point(event.position)):
		_finish_drag_return()
		press_square = _pick_square(event.position)
		press_actor = _pick_square(event.position, false)
		press_position = event.position
		skin.finish_entrance(pieces.get(press_actor))
		if _active_piece(press_square) or _destination(press_square):
			press_marker.position = _world(press_square) + Vector3.UP * 0.023
			press_marker.show()


func _input(event: InputEvent) -> void:
	if intro_active:
		# The HUD remains laid out behind the transition, but must not accept input.
		get_viewport().set_input_as_handled()
		var skip: bool = ((event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
			or (event is InputEventScreenTouch and event.pressed)
			or (event is InputEventKey and event.pressed and not event.echo
				and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]))
		if skip:
			_skip_intro()
		return
	if is_instance_valid(film_director) and playing:
		if (event is InputEventKey and event.pressed and not event.echo
				and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]):
			get_viewport().set_input_as_handled()
			_finish_animation_immediately()
			return
	if event is InputEventMouseMotion:
		if press_square != OUTSIDE and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not dragging and _active_piece(press_actor) and event.position.distance_to(press_position) >= 8.0:
				_select_piece(press_actor)
				if not targets.is_empty():
					press_square = press_actor
					_begin_drag(pieces[press_square] as StonePiece)
			if dragging:
				_show_drag_preview(event.position)
		_update_hover(event.position)
	elif (press_square != OUTSIDE and event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed):
		if _board_enabled():
			_release_pointer(event.position)
		_clear_drag(false)
		get_viewport().set_input_as_handled()


func _active_piece(square: Vector2i) -> bool:
	if screen == Screen.DEMO:
		return square == SCENARIOS[scenario_index].from
	var piece: String = chess_position.board.get(square, "")
	return not piece.is_empty() and Rules.white(piece) == chess_position.white_to_move


func _destination(square: Vector2i) -> bool:
	return _target_at(square) != null


func _target_at(square: Vector2i) -> Rules.Move:
	for move in targets:
		if move.target == square:
			return move
	return null


func _update_hover(point: Vector2) -> void:
	if not _board_enabled() or not hud.stage_area.has_point(point):
		_hide_hover()
		return
	var square := _on_board(point) if dragging else _pick_square(point)
	if square == selected_square or not (_destination(square) or (not dragging and _active_piece(square))):
		_hide_hover()
	elif square != hovered_square:
		hovered_square = square
		var target := _target_at(square)
		hover_material.albedo_color = Color("#ffc18a") if target != null and target.capture != OUTSIDE else Color("#a9e3cf")
		hover_marker.position = _world(square) + Vector3.UP * 0.018
		hover_marker.show()


func _hide_hover() -> void:
	hovered_square = OUTSIDE
	hover_marker.hide()


func _reject_square(square: Vector2i) -> void:
	if square == OUTSIDE:
		return
	if rejection_animation != null:
		rejection_animation.kill()
	rejected_marker.position = _world(square) + Vector3.UP * 0.024
	rejected_marker.show()
	var color := Color("#eb8c71")
	rejected_material.albedo_color = color
	rejection_animation = rejected_marker.create_tween()
	rejection_animation.tween_property(rejected_material, "albedo_color", Color(color, 0.0), 0.24)
	rejection_animation.tween_callback(rejected_marker.hide)


func _release_pointer(point: Vector2) -> void:
	var square := OUTSIDE
	if hud.stage_area.has_point(point):
		square = _on_board(point) if dragging else _pick_square(point)
	if dragging:
		var model := dragged_piece
		dragged_piece = null
		if _destination(square):
			_choose_target(square, model.position)
		else:
			_reject_square(square)
			_return_drag(model, press_square)
		return
	if selected_square != OUTSIDE and (press_square == square or press_square == selected_square):
		for move in targets:
			if move.target == square:
				_choose_target(square)
				return
	if square == press_square:
		if selected_square == square:
			_clear_selection()
			_cancel_film_preparation(true)
		else:
			var attempted_target := selected_square != OUTSIDE and not _active_piece(square)
			_select_piece(square)
			if attempted_target or (_active_piece(square) and targets.is_empty()):
				_reject_square(square)
	elif not _moves_at(press_square).is_empty():
		_select_piece(press_square)
		_choose_target(_pick_square(point))


func _choose_target(square: Vector2i, drop_origin := Vector3.INF) -> void:
	var choices: Array[Rules.Move] = []
	for move in targets:
		if move.target == square:
			choices.append(move)
	if choices.size() > 1:
		pending_promotion = choices
		promotion_origin = drop_origin
		# The selected destination can be a later promotion square or a capture.
		# Prepare that move while the player chooses the new piece.
		_preview_film(choices[0].source, square)
		_preview_promotion_alternative(choices)
		_update_match_hud()
	elif choices.size() == 1:
		_submit(choices[0], drop_origin)


func _promote(symbol: String) -> void:
	for move in pending_promotion:
		if move.promotion == symbol:
			pending_promotion.clear()
			var drop_origin := promotion_origin
			promotion_origin = Vector3.INF
			_submit(move, drop_origin)
			return


func _begin_drag(piece: StonePiece) -> void:
	dragging = true
	dragged_piece = piece
	piece.stop_preview()
	piece.lifted = false
	press_marker.hide()
	drag_goal = piece.position
	set_process(true)


func _show_drag_preview(point: Vector2) -> void:
	var projected: Variant = _board_hit(point)
	if projected == null:
		return
	var target := _target_at(_on_board(point))
	var capture := target != null and target.capture != OUTSIDE
	var lift := polish.drag_lift * (1.72 if capture else 1.0)
	var ray := camera.project_ray_normal(point)
	var offset := ray * (-lift * 0.26 / maxf(0.1, absf(ray.y)))
	drag_goal = Vector3(clampf(projected.x + offset.x, -4.43, 4.43), Stage.BOARD_TOP + lift,
		clampf(projected.z + offset.z, -4.43, 4.43))
	var cell := _on_board(point)
	invalid_drag_marker.visible = target == null and cell != OUTSIDE and cell != press_square
	if invalid_drag_marker.visible:
		invalid_drag_marker.position = _world(cell) + Vector3.UP * 0.024
	if preferences.reduced_motion:
		dragged_piece.position = drag_goal
		_update_contact_shadow(dragged_piece.position)


func _process(delta: float) -> void:
	if is_instance_valid(dragged_piece):
		var weight := 1.0 - exp(-polish.drag_response * delta)
		dragged_piece.position = dragged_piece.position.lerp(drag_goal, weight)
		_update_contact_shadow(dragged_piece.position)


func _return_drag(piece: StonePiece, source: Vector2i) -> void:
	if not is_instance_valid(piece):
		return
	if preferences.reduced_motion:
		skin.rest_piece(piece, piece.symbol, _world(source))
		return
	returning_piece = piece
	return_square = source
	var origin := _world(source)
	var start := piece.position
	drag_return = piece.create_tween()
	drag_return.tween_method(func(t: float) -> void:
		var lift := sin(PI * t) * 0.065
		piece.position = start.lerp(origin, 1.0 - pow(1.0 - t, 3.0)) + Vector3.UP * lift
		_update_contact_shadow(piece.position), 0.0, 1.0, polish.invalid_drop_seconds)
	drag_return.tween_callback(_finish_drag_return)


func _finish_drag_return() -> void:
	if drag_return != null:
		drag_return.kill()
		drag_return = null
	if is_instance_valid(returning_piece):
		skin.rest_piece(returning_piece, returning_piece.symbol, _world(return_square))
	returning_piece = null
	contact_shadow.hide()


func _update_contact_shadow(point: Vector3, direction := Vector3.ZERO, pressure := 0.0) -> void:
	var lift := clampf((point.y - Stage.BOARD_TOP) / 0.78, 0.0, 1.0)
	contact_shadow.position = Vector3(point.x, Stage.BOARD_TOP + 0.003, point.z)
	contact_shadow.rotation.y = atan2(direction.x, direction.z)
	var width := lerpf(0.77, 1.14, lift)
	contact_shadow.scale = Vector3(width, 1.0, width + lift * 0.11)
	contact_material.set_shader_parameter("density", lerpf(0.38 + pressure * 0.16, 0.14, lift))
	contact_material.set_shader_parameter("contact", (1.0 - lift) * (0.66 + pressure * 0.34))
	contact_shadow.show()


func _clear_drag(cancel_return := true) -> void:
	if is_instance_valid(dragged_piece):
		skin.rest_piece(dragged_piece, dragged_piece.symbol, _world(press_square))
	dragged_piece = null
	if cancel_return:
		_finish_drag_return()
	press_square = OUTSIDE
	press_actor = OUTSIDE
	dragging = false
	set_process(false)
	press_marker.hide()
	invalid_drag_marker.hide()
	if not playing and returning_piece == null and not promotion_origin.is_finite():
		contact_shadow.hide()


func _submit(move: Rules.Move, drop_origin := Vector3.INF) -> void:
	if claim_mode:
		if drop_origin.is_finite():
			var model: StonePiece = pieces[move.source]
			skin.rest_piece(model, model.symbol, _world(move.source))
		_finish_match(chess_position.claim_outcome(move))
		return
	for square in [move.source, move.capture, move.rook_from]:
		skin.finish_entrance(pieces.get(square))
	var before := camera_yaw
	var piece := chess_position.board[move.source]
	var capture: String = chess_position.board.get(move.capture, "")
	chess_position.play(move)
	var demo := screen == Screen.DEMO
	var result := ""
	var mate := demo and scenario_index == 2
	if not demo:
		var outcome := chess_position.automatic_outcome()
		mate = outcome.reason == Rules.EndReason.MATE
		match_result = outcome.label()
		result = match_result
		_show_save_status(Saves.write(save_path, chess_position, outcome.reason == Rules.EndReason.NONE,
			match_skin_id, match_first_white))
	var checked := chess_position.in_check(chess_position.white_to_move)
	var checked_king := chess_position.king_square(chess_position.white_to_move) if checked else OUTSIDE
	var attack_square := move.target
	if mate:
		var attackers := chess_position.checking_pieces(chess_position.white_to_move)
		if not attackers.is_empty() and not attackers.has(attack_square):
			attack_square = attackers[0]
	var event := StoneCamera.classify(capture, move.promotion, mate)
	var film_kind := ""
	if screen == Screen.MATCH and not preferences.reduced_motion:
		film_kind = FilmDirector.classify(capture, move.promotion, move.rook_from != OUTSIDE, mate)
	# Live-match films use their own world. Legacy room cuts remain available to the demo.
	if not film_kind.is_empty():
		event = StoneCamera.Event.ORDINARY
	var waiting_for_room := (event != StoneCamera.Event.ORDINARY
		and not skin.hall.rooms.has(event))
	if waiting_for_room:
		event = StoneCamera.Event.ORDINARY
	var seconds := _move_seconds(move, capture, checked, event)
	if waiting_for_room:
		seconds = minf(seconds, 1.65)
	var after := before
	if demo:
		if event == StoneCamera.Event.ORDINARY:
			seconds = SCENARIOS[scenario_index].get("seconds", seconds)
		result = SCENARIOS[scenario_index].result
	elif result.is_empty():
		after = before + 180.0
	var clockwork_quiet := (screen == Screen.MATCH and current_skin != null and current_skin.id == "clockwork"
		and not preferences.reduced_motion and capture.is_empty() and move.rook_from == OUTSIDE
		and move.promotion.is_empty() and not checked and not mate)
	if clockwork_quiet:
		seconds = 1.22
	var gentle := preferences.reduced_motion
	var switch_seconds := 0.0
	if after != before:
		switch_seconds = polish.reduced_switch_seconds if gentle else polish.side_switch_seconds
	var action_seconds := seconds - switch_seconds
	if not film_kind.is_empty():
		var film_piece: String = piece
		if attack_square != move.target and capture.is_empty() and move.promotion.is_empty():
			film_piece = chess_position.board.get(attack_square, film_piece)
		var variant := _film_variant(film_kind, film_piece)
		action_seconds = FilmVariantPolicy.duration(FilmDirector.duration_for(current_skin.id, film_kind),
			variant, preferences.film_speed)
		seconds = action_seconds + switch_seconds
	if gentle:
		action_seconds = minf(action_seconds, 0.51 if mate else 0.32)
		event = StoneCamera.Event.ORDINARY
	var shot := {
		"before": before, "after": after, "seconds": seconds,
		"action_seconds": action_seconds, "switch_seconds": switch_seconds, "gentle": gentle,
		"piece": piece, "capture": capture,
		"king": checked_king, "mate": mate, "result": result, "event": event,
		"attack_square": attack_square,
		"film_kind": film_kind, "film_board_set": false, "clockwork_quiet": clockwork_quiet,
		"drop_origin": drop_origin,
		"history_published": false,
	}
	_start_animation(move, shot)

func _move_seconds(move: Rules.Move, capture: String, checked: bool, event: int) -> float:
	if event == StoneCamera.Event.MATE:
		return polish.mate_shot_seconds
	var seconds: float = CAPTURE_SECONDS.get(capture.to_lower(), 0.9)
	if move.rook_from != OUTSIDE:
		seconds = maxf(seconds, 2.3)
	match event:
		StoneCamera.Event.ROOK_CAPTURE:
			seconds = maxf(seconds, polish.rook_shot_seconds)
		StoneCamera.Event.PROMOTION:
			seconds = maxf(seconds, polish.promotion_shot_seconds)
		StoneCamera.Event.QUEEN_CAPTURE:
			seconds = maxf(seconds, polish.queen_shot_seconds)
	if checked:
		seconds += 0.22 if seconds > 1.0 else 0.42
	return minf(seconds, 5.0)


func _start_animation(move: Rules.Move, shot: Dictionary) -> void:
	var actor := pieces[move.source] as StonePiece
	var victim: Node3D = pieces.get(move.capture)
	var rook: Node3D = pieces.get(move.rook_from)
	var mated_king: Node3D = pieces.get(shot.king) if shot.mate else null
	var camera_subject: Node3D = actor
	if shot.attack_square != move.target:
		camera_subject = rook if shot.attack_square == move.rook_to else pieces[shot.attack_square]
	var promoted: Node3D
	if not move.promotion.is_empty():
		promoted = stage.make_piece(chess_position.board[move.target])
		promoted.position = _world(move.target)
		promoted.hide()
		piece_group.add_child(promoted)
	playing = true
	impact_shown = false
	victory_shown = false
	promotion_started = false
	promotion_landed = false
	check_marker.hide()
	last_from_marker.hide()
	last_to_marker.hide()
	_hide_hover()
	rejected_marker.hide()
	actor.stop_preview()
	shot["starting_gesture"] = actor.gesture
	shot["starting_lift"] = maxf(0.0, actor.position.y - Stage.BOARD_TOP)
	var target := _world(move.target)
	var advance := (_world(move.target) - _world(move.source)).normalized()
	var drop: Vector3 = shot.drop_origin
	var gap := 0.0
	if move.capture == move.target and not shot.gentle:
		gap = polish.capture_contact_gap
		if drop.is_finite():
			gap = clampf((target - drop).dot(advance), 0.0, gap)
	shot["contact_point"] = target - advance * gap
	_clear_selection(actor)
	if not String(shot.film_kind).is_empty():
		# A mating capture or promotion uses the actual mover. A discovered
		# check may be given by a different piece.
		var mate_capture: bool = shot.mate and not String(shot.capture).is_empty()
		var mate_promotion: bool = shot.mate and promoted != null
		var lead: Node3D = camera_subject if shot.mate and not mate_capture and not mate_promotion else actor
		var partner: Node3D = victim
		if shot.mate and not mate_capture:
			partner = mated_king
		elif not shot.mate and move.rook_from != OUTSIDE:
			partner = rook
		elif not shot.mate and promoted != null:
			partner = promoted
		var originals: Array = [lead, partner]
		if mate_promotion:
			originals.append(promoted)
		if not _begin_film(move, shot, originals):
			# A missing or invalid world must never prevent a legal move.
			shot.film_kind = ""
			var fallback_event := StoneCamera.classify(shot.capture, move.promotion, shot.mate)
			shot.action_seconds = _move_seconds(move, shot.capture, shot.king != OUTSIDE, fallback_event) - shot.switch_seconds
			shot.action_seconds = maxf(0.25, shot.action_seconds)
			shot.seconds = shot.action_seconds + shot.switch_seconds
		else:
			shot["film_originals"] = true
	elif shot.event != StoneCamera.Event.ORDINARY:
		skin.finish_entrances()
		var others: Array[Node3D] = []
		for piece in pieces.values():
			if piece != actor and piece != victim and piece != rook and piece != mated_king and piece != camera_subject:
				others.append(piece)
		var king_square := _world(shot.king) if shot.mate else _world(move.target)
		cinematic.begin(shot.event, camera_subject.position, _world(shot.attack_square), king_square, shot.before)
		skin.hall.begin(cinematic.anchor, cinematic.heading, others, shot.event)
	if screen == Screen.DEMO:
		hud.set_state("%s zieht" % _side_name(not chess_position.white_to_move), true)
	else:
		_update_match_hud()
	if String(shot.film_kind).is_empty() and not shot.gentle and not drop.is_finite():
		skin.move_sound(shot.piece, is_instance_valid(victim))
	if (String(shot.film_kind).is_empty() and is_instance_valid(victim)
			and shot.event != StoneCamera.Event.ORDINARY):
		skin.attack_trace(_world(move.source), _world(move.target), shot.piece, shot.action_seconds * 0.74)
	hud.set_skip_available(is_instance_valid(film_director) or shot.action_seconds >= polish.skippable_seconds)
	settle_move = func() -> void:
		_close_film()
		_publish_match_move(move, shot)
		if is_instance_valid(victim):
			victim.queue_free()
			pieces.erase(move.capture)
		pieces.erase(move.source)
		if promoted == null:
			actor.scale = Vector3.ONE
			skin.rest_piece(actor, shot.piece, _world(move.target))
			pieces[move.target] = actor
		else:
			actor.queue_free()
			promoted.scale = Vector3.ONE
			skin.rest_piece(promoted, chess_position.board[move.target], _world(move.target))
			promoted.show()
			pieces[move.target] = promoted
		if is_instance_valid(rook):
			skin.rest_piece(rook, _rook_symbol(shot.piece), _world(move.rook_to))
			pieces.erase(move.rook_from)
			pieces[move.rook_to] = rook
		if camera_subject != actor and camera_subject != rook:
			camera_subject.scale = Vector3.ONE
			(camera_subject as StonePiece).pose(0.0, 0.0)
		if not String(shot.film_kind).is_empty():
			if is_instance_valid(mated_king):
				skin.rest_piece(mated_king, (mated_king as StonePiece).symbol, _world(shot.king))
		else:
			if is_instance_valid(mated_king):
				skin.bow_king(mated_king, _world(shot.king), _world(shot.attack_square), 1.0, shot.gentle)
			skin.finish_bow(mated_king)
		_clear_children(effects_group)
		contact_shadow.hide()
		_end_cinematic()
		hud.set_skip_available(false)
		_show_last_move()
	finish_turn = func() -> void:
		playing = false
		finished = not shot.result.is_empty()
		move_animation = null
		finish_turn = Callable()
		camera_amount = 0.0
		camera_jolt = Vector2.ZERO
		hud.set_board_cover(0.0)
		camera_yaw = fposmod(shot.after, 360.0)
		_pose_camera()
		if shot.mate:
			hud.retire_mate_result()
		if screen == Screen.DEMO:
			hud.set_state(shot.result, false)
		else:
			_prepare_turn()
	move_animation = create_tween()
	move_animation.tween_method(_animate_move.bind(move, actor, victim, rook, promoted, mated_king, camera_subject, shot),
		0.0, 1.0, shot.action_seconds)
	move_animation.tween_callback(_settle_animation)
	if shot.switch_seconds > 0.0:
		move_animation.tween_callback(_update_match_hud.bind(true))
		var switch_start: float = shot.action_seconds / (shot.action_seconds + shot.switch_seconds)
		move_animation.tween_method(_animate_side_switch.bind(shot.before, shot.after, shot.gentle, switch_start),
			0.0, 1.0, shot.switch_seconds)
	move_animation.tween_callback(finish_turn)
	# The board move is already committed. Hold only the presentation until the
	# prepared room is available, so skip and settings remain usable.
	if is_instance_valid(film_director) and not film_director.is_prepared:
		move_animation.pause()
		film_director.film_prepared.connect(_resume_prepared_film, CONNECT_ONE_SHOT)
		film_director.preparation_failed.connect(_finish_animation_immediately, CONNECT_ONE_SHOT)

func _resume_prepared_film() -> void:
	if playing and move_animation != null:
		move_animation.play()

func _film_preparer() -> Node:
	if not is_instance_valid(film_preparation):
		film_preparation = FilmPreparation.new()
		add_child(film_preparation)
	return film_preparation

func _cancel_film_preparation(keep_warm := false) -> void:
	_automatic_preview_source = OUTSIDE
	_cancel_alternative_film_preparation()
	if is_instance_valid(film_preparation):
		film_preparation.call("cancel", keep_warm)

func _cancel_alternative_film_preparation() -> void:
	if is_instance_valid(film_alternative_preparation):
		film_alternative_preparation.call("cancel")
		film_alternative_preparation.queue_free()
	film_alternative_preparation = null

func _make_film_piece(symbol: String) -> StonePiece:
	if not is_instance_valid(stage):
		return null
	return stage.make_piece(symbol)

func _film_variant(kind: String, piece: String) -> int:
	var key := FilmVariantPolicy.sequence_key(current_skin.id, kind, piece)
	return FilmVariantPolicy.variant_for(current_skin.id, kind, piece, int(film_occurrences.get(key, 0)))


func _film_context(kind: String, piece: String, capture: String, promotion: String) -> Dictionary:
	return {
		"skin_id": current_skin.id, "event": kind,
		"attacker": piece.to_upper(), "victim": capture.to_upper(),
		"mate_capture": kind == "mate" and not capture.is_empty(),
		"mate_promotion": kind == "mate" and not promotion.is_empty(),
		"promotion": promotion.to_upper(), "white": Rules.white(piece),
		"intense_lights": preferences.intense_lights, "screen_shake": preferences.screen_shake,
		"film_variant": _film_variant(kind, piece),
		"film_speed": preferences.film_speed, "film_intensity": preferences.film_intensity,
		"piece_factory": Callable(self, "_make_film_piece"),
		"piece_factory_id": stage.get_instance_id() if is_instance_valid(stage) else 0,
	}

func _preview_film(square: Vector2i, destination := OUTSIDE) -> void:
	_cancel_alternative_film_preparation()
	if (screen != Screen.MATCH or preferences.reduced_motion or claim_mode
			or DisplayServer.get_name() == "headless"):
		_cancel_film_preparation()
		return
	for move: Rules.Move in targets:
		if destination != OUTSIDE and move.target != destination:
			continue
		var context := _film_preview_context(move)
		if context.is_empty():
			continue
		var size := Vector2i(get_viewport().get_visible_rect().size)
		_film_preparer().call("request", context, size, int(get_viewport().msaa_3d),
			int(get_viewport().screen_space_aa))
		return
	_cancel_film_preparation(true)

func _film_preview_context(move: Rules.Move) -> Dictionary:
	var piece: String = chess_position.board.get(move.source, "")
	var capture: String = chess_position.board.get(move.capture, "")
	var kind := FilmDirector.classify(capture, move.promotion, move.rook_from != OUTSIDE, false)
	# A quiet checking move may be mate as well.
	var next = chess_position._next_position(move)
	var film_piece := piece
	if next.in_check(next.white_to_move) and not next.has_legal_move():
		kind = "mate"
		var attackers: Array[Vector2i] = next.checking_pieces(next.white_to_move)
		if (capture.is_empty() and move.promotion.is_empty() and not attackers.is_empty()
				and not attackers.has(move.target)):
			film_piece = next.board.get(attackers[0], piece)
	return {} if kind.is_empty() else _film_context(kind, film_piece, capture, move.promotion)

func _preview_promotion_alternative(choices: Array[Rules.Move]) -> void:
	# Promotion and mate can differ by chosen piece. Keep at most one extra
	# room while the choice dialog is open. It builds after the primary room.
	if (screen != Screen.MATCH or preferences.reduced_motion or claim_mode
			or DisplayServer.get_name() == "headless" or not is_instance_valid(film_preparation)):
		return
	var size := Vector2i(get_viewport().get_visible_rect().size)
	var msaa := int(get_viewport().msaa_3d)
	var aa := int(get_viewport().screen_space_aa)
	var primary_key: String = film_preparation.get("_key")
	for move: Rules.Move in choices:
		var context := _film_preview_context(move)
		if context.is_empty():
			continue
		if FilmPreparation.context_key(context, size, msaa, aa) == primary_key:
			continue
		film_alternative_preparation = FilmPreparation.new()
		add_child(film_alternative_preparation)
		film_alternative_preparation.call("request", context, size, msaa, aa, film_preparation)
		return
	_cancel_alternative_film_preparation()

func _begin_film(move: Rules.Move, shot: Dictionary, originals: Array) -> bool:
	film_director = FilmDirector.new()
	add_child(film_director)
	# A discovered mate or castling can give check with a different piece.
	var film_piece: String = shot.piece
	if (shot.attack_square != move.target and String(shot.capture).is_empty()
			and move.promotion.is_empty()):
		film_piece = chess_position.board.get(shot.attack_square, film_piece)
	var context := _film_context(shot.film_kind, film_piece, shot.capture, move.promotion)
	context["originals"] = originals
	if DisplayServer.get_name() != "headless":
		var preparation := _film_preparer()
		var size := Vector2i(get_viewport().get_visible_rect().size)
		var key := FilmPreparation.context_key(context, size, int(get_viewport().msaa_3d),
			int(get_viewport().screen_space_aa))
		if is_instance_valid(film_alternative_preparation) and film_alternative_preparation.get("_key") == key:
			# The matching alternative may still be loading. Transfer its service
			# to the director and release the unchosen room immediately.
			preparation.call("cancel")
			preparation.queue_free()
			film_preparation = film_alternative_preparation
			film_alternative_preparation = null
			preparation = film_preparation
		else:
			_cancel_alternative_film_preparation()
		context["preparation"] = preparation
	if not film_director.play(context, shot.action_seconds, skin.audio.effects_level):
		film_director.close()
		film_director.queue_free()
		film_director = null
		return false
	var sequence := FilmVariantPolicy.sequence_key(current_skin.id, shot.film_kind, film_piece)
	film_occurrences[sequence] = int(film_occurrences.get(sequence, 0)) + 1
	skin.audio.stop_effects()
	skin.audio.set_ambience_playing(false)
	hud.set_film_mode(true)
	return true


func _close_film() -> void:
	_set_film_board_rendering(true)
	if not is_instance_valid(film_director):
		return
	film_director.close()
	film_director.queue_free()
	film_director = null
	skin.audio.set_ambience_playing(screen != Screen.MENU)
	hud.set_film_mode(false)


## The board is entirely covered during the middle of the film.
## Restore the exact previous mask before the dissolve reveals it again.
func _set_film_board_rendering(enabled: bool) -> void:
	if not is_instance_valid(camera):
		return
	if not enabled and not film_camera_hidden:
		film_camera_mask = camera.cull_mask
		camera.cull_mask = 0
		film_camera_hidden = true
	elif enabled and film_camera_hidden:
		camera.cull_mask = film_camera_mask
		film_camera_hidden = false


## The board reaches its final pose behind the film before the return dissolve.
func _sample_film_board(progress: float, move: Rules.Move, actor: Node3D, victim: Node3D,
		rook: Node3D, promoted: Node3D, shot: Dictionary) -> void:
	if shot.film_board_set:
		return
	var p := clampf(progress / 0.13, 0.0, 1.0)
	var source := _world(move.source)
	var target := _world(move.target)
	var direction := (target - source).normalized()
	var drop: Vector3 = shot.drop_origin
	if drop.is_finite():
		skin.place_from_drag(actor, drop, target, direction, p, 0.63, is_instance_valid(victim),
			false, shot.starting_gesture)
	else:
		skin.move_piece(actor, shot.piece, source, target, p, 0.63, is_instance_valid(victim),
			false, false, shot.starting_gesture)
		actor.position.y += shot.starting_lift * (1.0 - smoothstep(0.0, 0.45, p))
	if is_instance_valid(victim):
		var fade := smoothstep(0.54, 0.89, p)
		victim.visible = fade < 0.999
		victim.scale = Vector3.ONE * maxf(0.001, 1.0 - fade)
	if is_instance_valid(rook):
		skin.move_piece(rook, _rook_symbol(shot.piece), _world(move.rook_from), _world(move.rook_to),
			p, 0.63, false, true)
	if is_instance_valid(promoted):
		skin.promotion_pose(actor, promoted as StonePiece, smoothstep(0.68, 0.99, p), false)
	if p >= 1.0:
		shot.film_board_set = true
		if not is_instance_valid(promoted):
			skin.rest_piece(actor, shot.piece, target)
		else:
			actor.hide()
			skin.rest_piece(promoted, chess_position.board[move.target], target)
			promoted.show()
		if is_instance_valid(victim):
			victim.hide()
		if is_instance_valid(rook):
			skin.rest_piece(rook, _rook_symbol(shot.piece), _world(move.rook_to))


func _settle_animation() -> void:
	var commit := settle_move
	settle_move = Callable()
	commit.call()


func _skip_animation() -> void:
	if not hud.can_skip():
		return
	_finish_animation_immediately()

func _finish_animation_immediately() -> void:
	if not playing or not finish_turn.is_valid():
		return
	if move_animation != null:
		move_animation.kill()
	skin.audio.stop_effects()
	if settle_move.is_valid():
		_settle_animation()
	finish_turn.call()


func _animate_move(
	progress: float, move: Rules.Move, actor: Node3D, victim: Node3D, rook: Node3D,
	promoted: Node3D, mated_king: Node3D, camera_subject: Node3D, shot: Dictionary
) -> void:
	if is_instance_valid(film_director):
		film_director.sample(progress)
		_set_film_board_rendering(progress < 0.13 or progress > 0.88)
		if shot.get("film_originals", false):
			# Originals belong to the film until the closing dissolve. Return
			# them before restoring the board camera or freeing the viewport.
			if progress >= 0.88 and not shot.film_board_set:
				film_director.return_originals()
				_sample_film_board(1.0, move, actor, victim, rook, promoted, shot)
		else:
			_sample_film_board(progress, move, actor, victim, rook, promoted, shot)
		if not impact_shown and progress >= 0.52:
			impact_shown = true
			_publish_match_move(move, shot)
		if shot.mate and progress >= 0.79 and not victory_shown:
			victory_shown = true
			hud.show_mate_result(shot.result)
		hud.set_animation_progress(progress * shot.action_seconds / (shot.action_seconds + shot.switch_seconds))
		_pose_camera()
		return
	var start := _world(move.source)
	var goal := _world(move.target)
	var special: bool = shot.seconds > 1.0 and not shot.clockwork_quiet
	var mate: bool = shot.mate
	var gentle: bool = shot.gentle
	var capture := is_instance_valid(victim)
	var travel_end := 0.63 if not special else (0.39 if mate else 0.44)
	var drop: Vector3 = shot.drop_origin
	if drop.is_finite() and shot.event == StoneCamera.Event.ORDINARY:
		travel_end = 0.36 if capture else 0.40
	if shot.gentle and promoted != null:
		travel_end = 0.34
	var approach := (goal - start).normalized()
	var contact: Vector3 = shot.contact_point
	if drop.is_finite():
		skin.place_from_drag(actor, drop, contact, approach, progress, travel_end, capture, gentle, shot.starting_gesture)
	else:
		skin.move_piece(actor, shot.piece, start, contact, progress, travel_end, capture,
			false, gentle, shot.starting_gesture)
		actor.position.y += shot.starting_lift * (1.0 - smoothstep(0.0, travel_end * 0.72, progress))
	if capture:
		var elapsed: float = (progress - travel_end) * shot.action_seconds
		var available: float = (1.0 - travel_end) * shot.action_seconds
		var follow_through := skin.capture_follow_through(elapsed, available)
		actor.position += (goal - contact) * follow_through
	if progress >= travel_end and promoted == null:
		var settled := clampf(inverse_lerp(travel_end, minf(1.0, travel_end + 0.34), progress), 0.0, 1.0)
		skin.contact_pose(actor, settled, gentle, approach)
	if capture and not impact_shown and not gentle:
		var warning := maxf(0.1, travel_end - polish.capture_reaction_seconds / shot.action_seconds)
		if progress >= warning:
			skin.react_to_capture(victim as StonePiece, _world(move.capture), approach,
				smoothstep(warning, travel_end, progress))
	if is_instance_valid(rook):
		skin.move_piece(rook, _rook_symbol(shot.piece), _world(move.rook_from), _world(move.rook_to),
			progress, travel_end, false, true, gentle)
	if is_instance_valid(mated_king):
		skin.bow_king(mated_king, _world(shot.king), _world(shot.attack_square), progress, gentle)
	if mate and progress >= 0.67:
		var winner := (promoted if camera_subject == actor and is_instance_valid(promoted) and promoted.visible
			else camera_subject) as StonePiece
		var rejoicing := clampf((progress - 0.67) / 0.33, 0.0, 1.0)
		skin.victory_pose(winner, rejoicing, gentle)
		if not victory_shown and progress >= 0.73:
			victory_shown = true
			skin.victory_effect(winner, minf(0.54, shot.action_seconds * (1.0 - progress)))
	camera_focus = actor.position * Vector3(1, 0, 1)
	if shot.king != OUTSIDE:
		camera_focus = camera_focus.lerp(_world(shot.king), smoothstep(0.38, 0.65, progress) * 0.54)
	camera_amount = 0.0 if gentle else pow(sin(progress * PI), 2)
	var magnitude := clampf((shot.seconds - 0.9) / 3.8, 0.0, 1.0)
	camera_zoom = lerpf(0.11, 0.3, magnitude)
	var orbit := lerpf(5.5, 23.0, magnitude) * polish.move_camera_orbit
	if capture and not gentle and shot.event == StoneCamera.Event.ORDINARY:
		var struck := _world(move.capture)
		capture_subjects = PackedVector3Array([actor.position, struck])
		var release := cinematic.profile.follow(inverse_lerp(travel_end, minf(0.96, travel_end + 0.23), progress))
		var linger := smoothstep(0.07, travel_end, progress) * (1.0 - smoothstep(travel_end + 0.12, 0.98, progress))
		camera_focus = (actor.position.lerp(struck, 0.57) + approach * release * polish.capture_lens_follow * 2.4) * Vector3(1, 0, 1)
		var lens: Vector2 = CAPTURE_LENSES.get(shot.capture.to_lower(), Vector2(1.0, 4.0))
		camera_amount = linger
		camera_zoom = polish.capture_camera_zoom * lens.x + polish.capture_lens_follow * 0.24 * sin(PI * release)
		orbit = lens.y * polish.move_camera_orbit
	camera_yaw = shot.before - orbit * camera_amount
	camera_jolt = _impact_shake((progress - travel_end) * shot.action_seconds, magnitude, capture or mate, gentle)
	if shot.event != StoneCamera.Event.ORDINARY:
		var opponent := mated_king if mate else victim
		var opponent_position := opponent.position if is_instance_valid(opponent) and opponent.visible else Vector3.INF
		var composed := promoted if is_instance_valid(promoted) and promoted.visible else camera_subject
		cinematic.sample(progress, travel_end, composed.position, polish.capture_lens_follow, opponent_position, promoted != null)
		skin.hall.present(cinematic.room, cinematic.focus, progress, preferences.intense_lights)
		skin.hall.shade_subjects(composed, opponent)
		hud.set_room_cut(skin.hall.cut_cover)
		skin.audio.set_cinematic_depth(cinematic.room)
		if shot.event == StoneCamera.Event.QUEEN_CAPTURE:
			camera_jolt = Vector2.ZERO
	if not gentle and not skin.hall.shot_origin.visible and progress < 0.94:
		var pressure := smoothstep(travel_end - 0.065, travel_end, progress) * (1.0 - smoothstep(travel_end, travel_end + 0.20, progress))
		_update_contact_shadow(actor.position, approach, pressure)
	else:
		contact_shadow.hide()
	_pose_camera()
	var action_total: float = shot.action_seconds + shot.switch_seconds
	hud.set_animation_progress(progress * shot.action_seconds / action_total)
	if not impact_shown and progress >= travel_end:
		impact_shown = true
		var seconds_left: float = shot.action_seconds * (1.0 - progress)
		if seconds_left > 0.0:
			_impact(move, shot, goal, seconds_left, victim as StonePiece)
	if is_instance_valid(promoted):
		var pause := minf(0.17, (0.056 if gentle else 0.22) / shot.action_seconds) if capture else 0.018
		var reveal_start := travel_end + pause
		if progress >= reveal_start:
			var reveal := inverse_lerp(reveal_start, 0.90 if gentle else 0.83, progress)
			if not promotion_started:
				promotion_started = true
				skin.renewal(goal, shot.piece, minf(0.86, shot.action_seconds * (1.0 - progress)))
			skin.promotion_pose(actor, promoted, clampf(reveal, 0.0, 1.0), gentle)
			if not promotion_landed and reveal >= 0.90:
				promotion_landed = true
				skin.promotion_landing(goal, (promoted as StonePiece).symbol, minf(0.32, shot.action_seconds * (1.0 - progress)))


func _impact_shake(elapsed: float, magnitude: float, has_impact: bool, gentle: bool) -> Vector2:
	if (not has_impact or gentle or preferences.reduced_motion or not preferences.screen_shake
			or elapsed <= 0.0 or elapsed >= polish.shake_seconds):
		return Vector2.ZERO
	var age := elapsed / polish.shake_seconds
	var falloff := pow(1.0 - age, 2.0) * minf(age * 11.0, 1.0)
	var pulse := Vector2(sin(TAU * age * 2.25), sin(TAU * age * 1.65) * 0.57)
	return pulse * falloff * polish.shake_distance * lerpf(0.43, 1.0, magnitude)


func _animate_side_switch(progress: float, start: float, end: float, gentle: bool, switch_start: float) -> void:
	hud.set_animation_progress(lerpf(switch_start, 1.0, progress))
	camera_focus = Vector3.ZERO
	camera_jolt = Vector2.ZERO
	if gentle:
		camera_amount = 0.0
		camera_yaw = start if progress < 0.5 else end
		var covered := smoothstep(0.0, 0.46, progress) * (1.0 - smoothstep(0.54, 1.0, progress))
		hud.set_board_cover(covered)
		_pose_camera()
		return
	camera_amount = pow(sin(progress * PI), 2)
	camera_zoom = -0.08
	if skin.hall.base.closed_interior:
		var aspect := get_viewport().get_visible_rect().size.aspect()
		camera_zoom = -0.045 * smoothstep(0.68, 1.30, aspect)
	camera_yaw = lerpf(start, end, smoothstep(0.0, 1.0, progress))
	_pose_camera()


func _end_cinematic() -> void:
	capture_subjects.clear()
	cinematic.reset()
	skin.hall.reset()
	hud.set_room_cut(0.0)
	skin.audio.set_cinematic_depth(0.0)


func _impact(move: Rules.Move, shot: Dictionary, goal: Vector3, seconds_left: float, victim: StonePiece) -> void:
	if move.promotion.is_empty():
		_publish_match_move(move, shot)
	if move.capture != OUTSIDE:
		var weight: float = CAPTURE_SECONDS.get(shot.capture.to_lower(), 1.35)
		var strength := clampf(inverse_lerp(1.0, 3.1, weight), 0.0, 1.0)
		var direction := (_world(move.target) - _world(move.source)).normalized()
		var impact := _world(move.capture)
		skin.animate_capture(victim, impact, shot.capture, strength, minf(0.87, seconds_left), direction)
		skin.capture_imprint(impact, direction, strength, seconds_left, shot.capture)
	if shot.king != OUTSIDE:
		skin.check(_world(shot.king), shot.mate, minf(1.64 if shot.mate else 0.67, seconds_left))
	if shot.mate:
		hud.show_mate_result(shot.result)
	if move.rook_from != OUTSIDE:
		skin.castle(goal, _world(move.rook_to), minf(0.86, seconds_left))
	elif move.capture == OUTSIDE and not shot.mate:
		var incoming := (goal - _world(move.source)).normalized()
		skin.landing(goal, shot.piece, minf(0.28, seconds_left), incoming)


func _publish_match_move(move: Rules.Move, shot: Dictionary) -> void:
	if screen != Screen.MATCH or shot.history_published:
		return
	shot.history_published = true
	hud.add_match_move(History.Entry.new(move, shot.piece, shot.capture, chess_position))


func _rook_symbol(king: String) -> String:
	return "R" if Rules.white(king) else "r"


func _view_angle(side: bool) -> float:
	return 17.0 if side else 197.0


func _pose_camera() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var area := hud.stage_area
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var yaw := deg_to_rad(camera_yaw)
	var focus := camera_focus * camera_amount * (0.64 if camera_zoom > 0.2 else 0.23)
	var width_fit := 11.96 if area.size.x < 440.0 else 11.45
	var baseline := maxf(width_fit * viewport.y / area.size.x, 8.65 * viewport.y / area.size.y)
	var height := lerpf(11.62, 8.4, camera_amount * (0.84 if camera_zoom > 0.2 else 0.15))
	var enclosed := skin.hall.base.closed_interior
	if enclosed:
		# In portrait the taller image needs a steeper look angle to keep the near plane indoors.
		var pitch := lerpf(0.46, 1.20, smoothstep(11.0, 22.0, baseline))
		height = 17.3 * tan(pitch)
	var position := focus + Vector3(sin(yaw) * 17.3, height, cos(yaw) * 17.3)
	var frame_size := baseline * (1.0 - camera_amount * camera_zoom)
	if cinematic.weight > 0.0:
		var angle := deg_to_rad(cinematic.yaw)
		var close_offset := Vector3(sin(angle) * cinematic.distance, cinematic.height, cos(angle) * cinematic.distance)
		if enclosed:
			close_offset.y = maxf(close_offset.y, cinematic.distance * 0.36)
		position = position.lerp(cinematic.focus + close_offset, cinematic.weight)
		focus = focus.lerp(cinematic.focus, cinematic.weight)
		var horizontal_fit := maxf(area.size.y * 0.91, viewport.y * 0.72) / area.size.x
		var vertical_fit := viewport.y * 0.78 / area.size.y
		var fit := maxf(1.0, maxf(horizontal_fit, vertical_fit))
		var cinematic_size := cinematic.framing * polish.cinematic_framing * fit
		if cinematic.event == StoneCamera.Event.MATE:
			cinematic_size = cinematic.fit_mate(close_offset, area.size, viewport.y, cinematic_size)
		elif cinematic.event in [StoneCamera.Event.ROOK_CAPTURE, StoneCamera.Event.QUEEN_CAPTURE]:
			cinematic_size = cinematic.fit_capture(close_offset, area.size, viewport.y, cinematic_size)
		frame_size = lerpf(frame_size, cinematic_size, cinematic.weight)
	elif not capture_subjects.is_empty():
		var view := (position - focus).normalized()
		var across := Vector3.UP.cross(view).normalized()
		var up := view.cross(across)
		for subject in capture_subjects:
			var offset := subject + Vector3.UP * 0.55 - focus
			frame_size = maxf(frame_size, (absf(offset.dot(across)) + 1.12) * 2.0 * viewport.y / area.size.x)
			frame_size = maxf(frame_size, (absf(offset.dot(up)) + 1.00) * 2.0 * viewport.y / area.size.y)
	camera.position = position
	camera.look_at(focus)
	var center := area.get_center() + Vector2.DOWN * (area.size.y * 0.054 * (1.0 - cinematic.weight))
	var shows_board := cinematic.weight == 0.0 and capture_subjects.is_empty()
	if shows_board and (camera_amount == 0.0 or camera_zoom <= 0.0):
		var padding := minf(6.0, minf(area.size.x, area.size.y) * 0.1)
		frame_size = maxf(frame_size, _board_view_size(focus, area.grow(-padding), center, viewport.y))
	camera.size = frame_size
	camera.h_offset = (viewport.x * 0.5 - center.x) * camera.size / viewport.y + camera_jolt.x
	camera.v_offset = (center.y - viewport.y * 0.5) * camera.size / viewport.y + camera_jolt.y
	skin.hall.confine_camera(camera, viewport, area if shows_board else Rect2())
	# The offsets update the render camera before the hall has moved it back inside.
	camera.force_update_transform()
	skin.hall.orient(camera.position)
	if intro_camera_active:
		intro_camera_size = camera.size
		intro_camera_offset = Vector2(camera.h_offset, camera.v_offset)
		_set_intro_camera_scale(intro_camera_scale)




func _board_view_size(focus: Vector3, area: Rect2, center: Vector2, viewport_height: float) -> float:
	# Orthographic offsets place the focus at center. Fit the board's projected bounds
	# around that point, keeping the decorative arena and scripted close-ups independent.
	var across := camera.basis.x
	var down := -camera.basis.y
	var bounds := Stage.BOARD_BOUNDS
	var offset := bounds.get_center() - focus
	var half_size := bounds.size * 0.5
	var margin := Vector2(half_size.dot(across.abs()), half_size.dot(down.abs()))
	var mid := Vector2(offset.dot(across) - camera_jolt.x, offset.dot(down) + camera_jolt.y)
	var before := (margin - mid) / (center - area.position)
	var after := (margin + mid) / (area.end - center)
	return maxf(maxf(before.x, before.y), maxf(after.x, after.y)) * viewport_height


