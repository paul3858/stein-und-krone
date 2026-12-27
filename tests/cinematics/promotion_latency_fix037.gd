extends SceneTree
## FIX-037. Compare the same real promotion at different input speeds.
## Use a graphical renderer. Arguments: --select-ms=500 --dialog-ms=0 --play-ms=17000.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const FEN := "5K2/6P1/5k2/8/4Q3/8/8/6R1 w - - 0 1"

var last_frame := 0
var max_frame_ms := 0.0

func _initialize() -> void:
	_run.call_deferred()

func _frame() -> void:
	await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	if last_frame != 0:
		max_frame_ms = maxf(max_frame_ms, float(now - last_frame) / 1000.0)
	last_frame = now

func _dwell(milliseconds: int) -> void:
	var until := Time.get_ticks_msec() + milliseconds
	while Time.get_ticks_msec() < until:
		await _frame()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("FIX-037 latency requires graphics")
		quit(2)
		return
	var select_ms := 0
	var dialog_ms := 0
	var play_ms := 0
	var choice := "n"
	var check_images := true
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--select-ms="):
			select_ms = maxi(0, arg.trim_prefix("--select-ms=").to_int())
		elif arg.begins_with("--dialog-ms="):
			dialog_ms = maxi(0, arg.trim_prefix("--dialog-ms=").to_int())
		elif arg.begins_with("--play-ms="):
			play_ms = maxi(0, arg.trim_prefix("--play-ms=").to_int())
		elif arg.begins_with("--choice="):
			choice = arg.trim_prefix("--choice=")
		elif arg == "--no-images":
			check_images = false
	if choice not in ["q", "n"]:
		push_error("FIX-037 choice must be q or n")
		quit(2)
		return
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/fix037-latency-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(true, false, false)
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	game.chess_position = Rules.from_fen(FEN)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()
	var move = game.chess_position.find_notation("g7g8n")
	if move == null:
		push_error("FIX-037 invalid fixture")
		quit(1)
		return
	await _frame()
	var start := Time.get_ticks_usec()
	var selected_at := start
	game._select_piece(move.source)
	var select_cpu := float(Time.get_ticks_usec() - start) / 1000.0
	var early_primary = game.film_preparation
	var early_key := String(early_primary.get("_key"))
	var no_extra_world: bool = not is_instance_valid(game.film_alternative_preparation)
	await _dwell(select_ms)
	start = Time.get_ticks_usec()
	game._choose_target(move.target)
	var target_cpu := float(Time.get_ticks_usec() - start) / 1000.0
	await _dwell(dialog_ms)
	var preview_max_ms := max_frame_ms
	var primary = game.film_preparation
	var alternate = game.film_alternative_preparation
	var reused_early: bool = is_instance_valid(early_primary) and primary == early_primary and primary.get("_key") == early_key
	var primary_ready: bool = is_instance_valid(primary) and not primary._cached.is_empty()
	var alternate_ready: bool = is_instance_valid(alternate) and not alternate._cached.is_empty()
	start = Time.get_ticks_usec()
	game._promote(choice)
	var commit_cpu := float(Time.get_ticks_usec() - start) / 1000.0
	var director = game.film_director
	var ready_now: bool = is_instance_valid(director) and director.is_prepared
	var deadline := Time.get_ticks_msec() + 20000
	while is_instance_valid(director) and not director.is_prepared and Time.get_ticks_msec() < deadline:
		await _frame()
	var wait_ms := float(Time.get_ticks_usec() - start) / 1000.0
	var total_ms := float(Time.get_ticks_usec() - selected_at) / 1000.0
	var preparation_max_ms := max_frame_ms
	var expected_event := "mate" if choice == "n" else "promotion"
	var correct: bool = (is_instance_valid(director) and director.is_prepared
		and director.world.event == expected_event and director.world.promotion == choice.to_upper())
	var service = game.film_preparation
	var play_max_ms := 0.0
	var opening_max_ms := 0.0
	var visible_max_ms := 0.0
	var visible_frames := 0
	var images_ok := true
	var image_checks := 0
	if correct and play_ms > 0:
		max_frame_ms = 0.0
		last_frame = Time.get_ticks_usec()
		var play_start := Time.get_ticks_msec()
		var checked: Array[int] = []
		while Time.get_ticks_msec() - play_start < play_ms and is_instance_valid(director) and director.is_prepared:
			var previous_frame := last_frame
			await _frame()
			var elapsed := Time.get_ticks_msec() - play_start
			if director.progress >= 0.13 and director.progress <= 0.24:
				visible_max_ms = maxf(visible_max_ms, float(last_frame - previous_frame) / 1000.0)
				visible_frames += 1
			if elapsed < 2000:
				opening_max_ms = maxf(opening_max_ms, max_frame_ms)
			for pose: int in [12, 65, 82]:
				if check_images and director.progress >= float(pose) / 100.0 and pose not in checked and is_instance_valid(director.viewport):
					checked.append(pose)
					var image: Image = director.viewport.get_texture().get_image()
					var varied := false
					if image != null and not image.is_empty():
						var first := image.get_pixel(0, 0)
						for y in range(0, image.get_height(), 64):
							for x in range(0, image.get_width(), 64):
								if not first.is_equal_approx(image.get_pixel(x, y)):
									varied = true
					images_ok = images_ok and varied
					image_checks += 1
		play_max_ms = max_frame_ms
	print("FIX-037 LATENCY choice=", choice, " select_ms=", select_ms, " dialog_ms=", dialog_ms,
		" select_cpu_ms=", select_cpu, " target_cpu_ms=", target_cpu,
		" commit_cpu_ms=", commit_cpu, " primary_ready=", primary_ready,
		" alternate_ready=", alternate_ready, " ready_now=", ready_now,
		" wait_ms=", wait_ms, " total_ms=", total_ms, " preview_max_ms=", preview_max_ms,
		" preparation_max_ms=", preparation_max_ms,
		" build_ms=", float(service.last_build_usec) / 1000.0,
		" prepare_ms=", float(service.last_prepare_usec) / 1000.0, " correct=", correct,
		" primary_reused=", reused_early, " no_extra_world=", no_extra_world, " play_max_ms=", play_max_ms,
		" opening_max_ms=", opening_max_ms, " visible_max_ms=", visible_max_ms, " visible_frames=", visible_frames,
		" image_checks=", image_checks, " images_ok=", images_ok)
	if game.playing:
		game._finish_animation_immediately()
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.7).timeout
	quit(0 if correct else 1)
