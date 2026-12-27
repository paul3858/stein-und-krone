extends SceneTree
## Compares the coral floor projection with the same scene and camera.

var capture_dir := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.trim_prefix("--capture=")
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Background benchmark requires a graphical renderer")
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var prefix := "user://qa-effect-bench-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Benchmark path already exists")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var failed := false
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(capture_dir))
	for id: String in ["stone", "clockwork", "coral"]:
		await game._prepare_match_start(game._find_skin(id), true)
		var deadline := Time.get_ticks_msec() + 90000
		while game.starting_match or game.skin == null or game.skin.hall.rooms.size() < 4:
			if Time.get_ticks_msec() > deadline:
				push_error("Benchmark timed out: " + id)
				failed = true
				break
			await process_frame
		if failed:
			break
		game.skin.hall.set_background_quality_auto(false)
		if game.hud.wide_overview and game.hud.sidebar_open:
			game.hud._close_overview()
		var projection: MeshInstance3D = game.skin.hall.base.get_node_or_null("Wasserlicht")
		var states := [true, false, false, true] if projection != null else [true]
		for enabled: bool in states:
			if projection != null:
				projection.visible = enabled
				if not capture_dir.is_empty():
					game.skin.hall.set_motion(true)
					await RenderingServer.frame_post_draw
					var image := root.get_texture().get_image()
					var label := "on" if enabled else "off"
					if image.save_png(capture_dir.path_join("coral-light-" + label + ".png")) != OK:
						failed = true
			for i in 45:
				await RenderingServer.frame_post_draw
			var times: Array[float] = []
			var gpu: Array[float] = []
			var previous := Time.get_ticks_usec()
			for i in 90:
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				times.append(float(now - previous) / 1000.0)
				previous = now
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			times.sort()
			gpu.sort()
			print("EFFECT BENCH ", id, " projection=", enabled, " frame_p50_ms=", times[44],
				" frame_p95_ms=", times[85], " gpu_p50_ms=", gpu[44])
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failed else 0)
