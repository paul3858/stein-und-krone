extends SceneTree
## Measures the rendered Clockwork sequence and the same board at rest.

const Game = preload("res://game.gd")
const Rules = preload("res://chess_rules.gd")

class BenchGame extends Game:
	func _should_play_intro(_resume: bool) -> bool:
		return false

func _initialize() -> void:
	_run.call_deferred()

func _percentile(values: Array, fraction: float) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[clampi(ceili(fraction * sorted.size()) - 1, 0, sorted.size() - 1)])

func _sample(last: int, viewport: RID) -> Dictionary:
	return {
		"frame_ms": (Time.get_ticks_usec() - last) / 1000.0,
		"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(viewport),
		"cpu_render_ms": RenderingServer.viewport_get_measured_render_time_cpu(viewport),
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
	}

func _record(groups: Dictionary, group: String, sample: Dictionary) -> void:
	if not groups.has(group):
		groups[group] = {"frame_ms": [], "gpu_ms": [], "cpu_render_ms": [], "draw_calls": []}
	for key: String in sample:
		groups[group][key].append(sample[key])

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Messung benötigt eine grafische Ausgabe.")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var prefix := "user://clockwork-bench-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game := BenchGame.new()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game.chess_position = Rules.from_fen("7k/8/5q2/8/8/2B5/8/K7 w - - 0 1")
	game._show_position(null, false)
	game._prepare_turn()
	var groups := {}
	var warm_until := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < warm_until:
		await RenderingServer.frame_post_draw
	var last := Time.get_ticks_usec()
	var rest_until := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < rest_until:
		await RenderingServer.frame_post_draw
		_record(groups, "rest", _sample(last, viewport))
		last = Time.get_ticks_usec()
	var move = game.chess_position.find_notation("c3f6")
	var before := Time.get_ticks_usec()
	game._submit(move)
	var setup_ms := (Time.get_ticks_usec() - before) / 1000.0
	var deadline := Time.get_ticks_msec() + 30000
	while game.playing and Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		var progress := 0.0
		if game.move_animation != null:
			progress = game.move_animation.get_total_elapsed_time() / 7.7
		var phase := "unfold" if progress < 0.25 else ("contact" if progress < 0.79 else "fold")
		_record(groups, phase, _sample(last, viewport))
		last = Time.get_ticks_usec()
	var failed := game.playing or not groups.has("contact")
	var summary := {}
	for phase: String in groups:
		summary[phase] = {"frames": groups[phase].frame_ms.size()}
		for key: String in ["frame_ms", "gpu_ms", "cpu_render_ms", "draw_calls"]:
			summary[phase][key] = [_percentile(groups[phase][key], 0.5), _percentile(groups[phase][key], 0.95)]
	print("CLOCKWORK BENCH renderer=", RenderingServer.get_current_rendering_method(), " size=", root.size,
		" vsync=off setup_ms=", setup_ms, " median/p95=", JSON.stringify(summary))
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failed else 0)
