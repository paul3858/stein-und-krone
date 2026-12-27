extends SceneTree
## Measures first playability and complete background setup in one graphical process.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Arena start benchmark requires a graphical renderer")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	var prefix := "user://qa-start-bench-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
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
	await RenderingServer.frame_post_draw
	var failed := false
	var iteration := 0
	for id: String in ["coral", "coral", "forest", "coral"]:
		var start := Time.get_ticks_usec()
		var previous := start
		var playable_ms := -1.0
		var frames: Array[float] = []
		game._prepare_match_start(game._find_skin(id), true)
		while true:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frames.append(float(now - previous) / 1000.0)
			previous = now
			var ready: bool = not game.starting_match and game.skin != null and game.current_skin.id == id and game.pieces.size() == 32
			if ready and playable_ms < 0.0:
				playable_ms = float(now - start) / 1000.0
			if ready and game.skin.hall.rooms.size() == 4:
				break
			if now - start > 90000000:
				push_error("Arena start timed out: " + id)
				failed = true
				break
		frames.sort()
		print("START BENCH run=", iteration, " skin=", id, " renderer=", RenderingServer.get_current_rendering_method(),
			" size=", root.size, " vsync=off fps_limit=60 playable_ms=", playable_ms,
			" complete_ms=", float(previous - start) / 1000.0, " frames=", frames.size(),
			" frame_p95_ms=", frames[mini(frames.size() - 1, ceili(frames.size() * 0.95) - 1)],
			" frame_max_ms=", frames.back())
		iteration += 1
		if failed:
			break
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failed else 0)
