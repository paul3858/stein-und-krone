extends SceneTree
## Graphical review of the real match path. Run with -- --skin=clockwork
## [--event=castle|promotion|mate|capture_rook|capture_queen] [--preview]
## [--all] [--no-images]. Output stays in .godot/action-review/.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Director := preload("res://cinematics/director.gd")
const FilmAudio := preload("res://cinematics/film_audio.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const SAMPLES := [0.18, 0.35, 0.55, 0.81, 0.97]
const FIXTURES := {
	"castle": ["r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1"],
	"promotion": ["4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8n"],
	"mate": ["R5Nk/5K2/6B1/8/8/8/8/8 w - - 0 1", "g8f6"],
	"capture_rook": ["4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1", "e4d5"],
	"capture_queen": ["4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1", "f4d5"],
	"mate_capture": ["7k/6r1/5KQ1/8/8/8/8/8 w - - 0 1", "g6g7"],
	"mate_promotion": ["7k/P4K2/6B1/8/8/8/8/8 w - - 0 1", "a7a8q"],
	"mate_promotion_capture": ["r6k/1P3K2/6B1/8/8/8/8/8 w - - 0 1", "b7a8q"],
}

var failed := false
var preview := false
var images := true
var output := ""
var event := "capture_queen"
var evidence := false
var impact_samples := false
var sample_points: Array = SAMPLES

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical display is required for this review.")
		quit(1)
		return
	var ids: Array = ["clockwork"]
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--all":
			ids = IDS.duplicate()
		elif arg.begins_with("--skin="):
			ids = [arg.trim_prefix("--skin=")]
		elif arg.begins_with("--event="):
			event = arg.trim_prefix("--event=")
		elif arg == "--preview":
			preview = true
		elif arg == "--no-images":
			images = false
		elif arg == "--evidence":
			evidence = true
			sample_points = [0.12, 0.28, 0.50, 0.61, 0.86, 0.97]
		elif arg == "--contact-samples":
			# Queen capture contact falls at 0.61 on the soundtrack clock.
			sample_points = [0.12, 0.28, 0.39, 0.50, 0.61, 0.68, 0.86, 0.97]
		elif arg == "--impact-samples":
			impact_samples = true
			evidence = true
		elif arg == "--transition-samples":
			# Inspect the opening proxy and the return to the real board as well
			# as the middle of the action.
			sample_points = [0.0, 0.04, 0.08, 0.12, 0.13, 0.28, 0.50, 0.61,
				0.86, 0.88, 0.92, 0.97]
	if not FIXTURES.has(event):
		push_error("Unknown event: " + event)
		quit(1)
		return
	var actual_event := "mate" if event.begins_with("mate_") else event
	if impact_samples:
		var anchor: float = FilmAudio.CONTACT[actual_event]
		sample_points = [0.28, anchor - 0.025, anchor - 0.004, anchor,
			anchor + 0.003, anchor + 0.009, anchor + 0.02, anchor + 0.045, 0.86, 0.97]
	var expected_identities := 3 if event in ["mate_promotion", "mate_promotion_capture"] else 2
	for id: String in ids:
		if not id in IDS:
			push_error("Unknown skin: " + id)
			quit(1)
			return
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	output = "res://.godot/action-review/" + ("impact-034/" if impact_samples else
		("evidence/" if evidence else ("preview/" if preview else "cold/")))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var prefix := "res://.godot/action-render-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for id: String in ids:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(id), true)
		game._change_visual_preferences(false, true, true)
		game.chess_position = Rules.from_fen(FIXTURES[event][0])
		game.match_result = ""
		game._show_position(null, false)
		var entries: Array[History.Entry] = []
		game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
		game._prepare_turn()
		var move = game.chess_position.find_notation(FIXTURES[event][1])
		if move == null:
			push_error("Invalid review move.")
			failed = true
			continue
		var preview_us := 0
		if preview:
			var selected_at := Time.get_ticks_usec()
			game._select_piece(move.source)
			var deadline := Time.get_ticks_msec() + 30000
			while Time.get_ticks_msec() < deadline:
				if is_instance_valid(game.film_preparation) and not game.film_preparation.get("_cached").is_empty():
					break
				await RenderingServer.frame_post_draw
			preview_us = Time.get_ticks_usec() - selected_at
		# Measure the real submit call and every presented frame until the room is ready.
		var started := Time.get_ticks_usec()
		game._submit(move)
		var submit_us := Time.get_ticks_usec() - started
		var last := started
		var intervals: Array[float] = []
		var deadline := Time.get_ticks_msec() + 30000
		while Time.get_ticks_msec() < deadline:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			intervals.append(float(now - last) / 1000.0)
			last = now
			if is_instance_valid(game.film_director) and game.film_director.is_prepared:
				break
		if not is_instance_valid(game.film_director) or not game.film_director.is_prepared:
			push_error("Film did not prepare: " + id)
			failed = true
			game._finish_animation_immediately()
			continue
		var world: Node3D = game.film_director.world
		var identities: Array = world.get("_identities") if is_instance_valid(world) else []
		if identities.size() != expected_identities or game.film_director.get("_context").get("event") != actual_event:
			push_error("Missing live film identities: " + id)
			failed = true
			game._finish_animation_immediately()
			continue
		var ready_us := Time.get_ticks_usec() - started
		if game.move_animation != null:
			game.move_animation.pause()
		var build_us := int(game.film_preparation.get("last_build_usec"))
		for i in range(60):
			game.film_director.sample(lerpf(0.35, 0.70, float(i) / 59.0))
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			intervals.append(float(now - last) / 1000.0)
			last = now
		intervals.sort()
		var p95 := intervals[ceili(float(intervals.size() - 1) * 0.95)]
		print("ACTION-031 GPU ", id, " event=", event, " preview=", preview, " preview_ms=", float(preview_us) / 1000.0,
			" submit_ms=", float(submit_us) / 1000.0, " ready_ms=", float(ready_us) / 1000.0,
			" build_ms=", float(build_us) / 1000.0, " frame_p95_ms=", p95, " max_ms=", intervals.back())
		if images:
			var previous := 0.0
			var duration := Director.duration_for(id, actual_event)
			for i in range(sample_points.size()):
				# Advance the actual match tween so the board and film agree on return.
				var sample: float = sample_points[i]
				game.move_animation.custom_step((sample - previous) * duration)
				previous = sample
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				var file := output + "%s-%s-%02d.png" % [id, event, i]
				if frame == null or frame.save_png(file) != OK:
					push_error("Could not save " + file)
					failed = true
		game._finish_animation_immediately()
		await process_frame
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failed else 0)
