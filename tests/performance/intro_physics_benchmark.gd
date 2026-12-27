extends SceneTree
## Measures the rendered portal and drop phases of a new match separately.

func _initialize() -> void:
	_run.call_deferred()

func _percentile(values: Array, fraction: float) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[clampi(ceili(fraction * sorted.size()) - 1, 0, sorted.size() - 1)])

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Der Intro-Benchmark benötigt eine grafische Ausgabe.")
		quit(1)
		return
	var skin_id := "clockwork"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin_id = arg.trim_prefix("--skin=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var prefix := "user://qa-intro-bench-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Der temporäre Benchmark-Pfad ist bereits vorhanden.")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await create_timer(1.0).timeout
	var chosen = game._find_skin(skin_id)
	var failed: bool = chosen == null or chosen.id != skin_id
	if failed:
		push_error("Unbekannte Spielwelt: " + skin_id)
	else:
		var samples := {}
		var last := Time.get_ticks_usec()
		var deadline := Time.get_ticks_msec() + 120000
		game._prepare_match_start(chosen, true)
		while game.starting_match or game.intro_active:
			if Time.get_ticks_msec() > deadline:
				push_error("Intro-Benchmark hat das Zeitlimit erreicht.")
				failed = true
				break
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if game.intro_active:
				var phase := "portal" if game.intro_portal != null and game.intro_portal.opening else "drops"
				if not samples.has(phase):
					samples[phase] = {"frame_ms": [], "gpu_ms": [], "draw_calls": []}
				samples[phase].frame_ms.append((now - last) / 1000.0)
				samples[phase].gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
				samples[phase].draw_calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			last = now
		var summary := {}
		for phase: String in samples:
			summary[phase] = {"frames": samples[phase].frame_ms.size()}
			for key: String in ["frame_ms", "gpu_ms", "draw_calls"]:
				summary[phase][key] = [_percentile(samples[phase][key], 0.5), _percentile(samples[phase][key], 0.95)]
		if samples.is_empty():
			push_error("Es wurden keine Intro-Bilder gemessen.")
			failed = true
		print("INTRO BENCH skin=", skin_id, " renderer=", RenderingServer.get_current_rendering_method(),
			" size=", root.size, " vsync=off fps_limit=0 median/p95=", JSON.stringify(summary))
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failed else 0)
