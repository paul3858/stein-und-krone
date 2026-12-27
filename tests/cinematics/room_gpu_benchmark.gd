extends SceneTree
## Graphical benchmark for the cinematic viewport. Run with VSync disabled.
## Add -- --no-ssao to compare without ambient occlusion.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var rid := viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var use_ssao := RenderingServer.get_current_rendering_method() == "forward_plus" and not "--no-ssao" in OS.get_cmdline_user_args()
	var selected := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			selected = arg.trim_prefix("--skin=")
	for id: String in WORLDS:
		if not selected.is_empty() and id != selected:
			continue
		var script := load("res://cinematics/world_%s.gd" % id) as GDScript
		if script == null or not script.can_instantiate():
			quit(1)
			return
		var world = script.new()
		viewport.add_child(world)
		world.configure({"skin_id": id, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "intense_lights": true})
		if not use_ssao:
			var env: Environment = world.world_environment.environment
			env.ssao_enabled = false
		for i in 20:
			world.sample(0.56 + float(i) * 0.002)
			await RenderingServer.frame_post_draw
		var gpu_ms := 0.0
		var cpu_ms := 0.0
		var calls := 0.0
		var last := Time.get_ticks_usec()
		for i in 40:
			world.sample(0.60 + float(i) * 0.002)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			cpu_ms += float(now - last) / 1000.0
			last = now
			gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("ROOM GPU ", id, " ssao=", use_ssao, " gpu_ms=", snappedf(gpu_ms / 40.0, 0.01),
			" frame_ms=", snappedf(cpu_ms / 40.0, 0.01), " draws=", roundi(calls / 40.0))
		world.free()
	viewport.free()
	quit()
