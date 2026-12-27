extends SceneTree
## Compare the same film with the main camera drawing and with its mask cleared.

const Rules = preload("res://chess_rules.gd")
var game

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Grafischer Renderer erforderlich")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.size = Vector2i(1280, 800)
	var prefix := "user://film-gpu-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-save.cfg", prefix + "-sound.cfg", prefix + "-visual.cfg"]
	game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.audio_settings_path = paths[1]
	game.visual_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game.preferences.reduced_motion = true
	await game._prepare_match_start(game._find_skin("stone"), true)
	game._change_visual_preferences(false, false, true)
	game.chess_position = Rules.from_fen("r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1")
	game._show_position(null, false)
	game._submit(game.chess_position.find_notation("e1g1"))
	if not is_instance_valid(game.film_director):
		push_error("Film fehlt")
		quit(1)
		return
	game.move_animation.pause()
	game.film_director.sample(0.55)
	var main_rid := root.get_viewport_rid()
	var film_rid: RID = game.film_director.viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(main_rid, true)
	RenderingServer.viewport_set_measure_render_time(film_rid, true)
	var results := {}
	for draw_board: bool in [true, false]:
		game._set_film_board_rendering(draw_board)
		for i in 30:
			await RenderingServer.frame_post_draw
		var main_ms := 0.0
		var film_ms := 0.0
		var draws := 0.0
		for i in 60:
			await RenderingServer.frame_post_draw
			main_ms += RenderingServer.viewport_get_measured_render_time_gpu(main_rid)
			film_ms += RenderingServer.viewport_get_measured_render_time_gpu(film_rid)
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		results["board_on" if draw_board else "board_off"] = {
			"main_gpu_ms": main_ms / 60.0, "film_gpu_ms": film_ms / 60.0, "draw_calls": draws / 60.0}
	print("FILM GPU renderer=", RenderingServer.get_current_rendering_method(), " size=", root.size,
		" vsync=off averages=", JSON.stringify(results))
	game._finish_animation_immediately()
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()
