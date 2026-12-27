extends SceneTree
## GPU benchmark for the menu hero. Run with a graphical Godot process.
## Example
## godot --path . --audio-driver Dummy --script res://tests/performance/menu_render_benchmark.gd
## Optional user arguments after --
## --hero=res://path.gd --pack=stone --width=992 --height=800 --warmup=90 --samples=180
## --hero=res://reports/archive/MENU-LIGHT-002/menu_hero_baseline.gd.txt

var options := {
	"hero": "res://menu_hero_scene.gd", "pack": "stone", "width": "992",
	"height": "800", "warmup": "90", "samples": "180",
}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = parts[1]
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Der Menü-Benchmark benötigt einen Grafikrenderer.")
		quit(1)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var width := clampi(int(options.width), 320, 1920)
	var height := clampi(int(options.height), 240, 1080)
	var warmup := clampi(int(options.warmup), 10, 600)
	var samples := clampi(int(options.samples), 30, 1800)
	root.size = Vector2i(width + 288, height)
	var hero_script: Script
	var hero_path := str(options.hero)
	if hero_path.ends_with(".txt"):
		var source := GDScript.new()
		source.source_code = FileAccess.get_file_as_string(hero_path)
		if source.reload() == OK:
			hero_script = source
	else:
		hero_script = load(hero_path)
	var pack = load("res://%s_presentation.tres" % options.pack)
	if hero_script == null or pack == null:
		push_error("Hero oder Spielwelt nicht gefunden.")
		quit(2)
		return
	var setup_start := Time.get_ticks_usec()
	var hero = hero_script.new()
	root.add_child(hero)
	hero.size = Vector2(width, height)
	hero.show_pack(pack)
	var viewport: SubViewport = hero.viewport_3d
	var rid := viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	while hero.rendered_pack == null:
		await process_frame
	await RenderingServer.frame_post_draw
	var first_frame_ms := float(Time.get_ticks_usec() - setup_start) / 1000.0
	for i in warmup:
		await RenderingServer.frame_post_draw
	print("MENU BENCHMARK Godot ", Engine.get_version_info().string,
		" | renderer=", RenderingServer.get_current_rendering_method(),
		" | gpu=", RenderingServer.get_video_adapter_name(),
		" | hero=", options.hero, " | pack=", options.pack,
		" | viewport=", viewport.size, " | window=", root.size,
		" | vsync=off | fps_limit=0 | warmup=", warmup, " | samples=", samples,
		" | first_frame_ms=", first_frame_ms)
	# Measure the real static menu behavior, then force redraws to measure scene cost.
	for mode in ["static", "continuous"]:
		if mode == "continuous":
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			for i in warmup:
				await RenderingServer.frame_post_draw
		var frame_ms := PackedFloat64Array()
		var gpu_ms := PackedFloat64Array()
		var cpu_ms := PackedFloat64Array()
		var draws := PackedFloat64Array()
		var previous := Time.get_ticks_usec()
		for i in samples:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frame_ms.append(float(now - previous) / 1000.0)
			previous = now
			if mode == "continuous":
				gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				draws.append(RenderingServer.viewport_get_render_info(rid,
					RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
					RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		print(mode, " frame_ms ", _stats(frame_ms))
		if mode == "continuous":
			print(mode, " viewport_gpu_ms ", _stats(gpu_ms), " viewport_cpu_ms ", _stats(cpu_ms),
				" viewport_drawcalls ", _stats(draws))
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	RenderingServer.viewport_set_measure_render_time(rid, false)
	quit()

func _stats(values: PackedFloat64Array) -> String:
	if values.is_empty():
		return "n/a"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for value in sorted:
		total += value
	var last := sorted.size() - 1
	return "mean=%.3f p50=%.3f p95=%.3f max=%.3f" % [
		total / sorted.size(), sorted[roundi(last * 0.50)],
		sorted[roundi(last * 0.95)], sorted[last]]
