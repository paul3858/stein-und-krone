extends SceneTree
## Measures preparation stages in one process. Run once per renderer for a
## process-cold sample. The second run reuses engine/driver caches.

const Preparation := preload("res://cinematics/film_preparation.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var skin := "clockwork"
	var runs := 2
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
		elif arg.begins_with("--runs="):
			runs = clampi(arg.trim_prefix("--runs=").to_int(), 1, 5)
	var context := {"skin_id": skin, "event": "capture_queen", "attacker": "N",
		"victim": "Q", "white": true, "intense_lights": true, "screen_shake": true,
		"_profile_build": true}
	print("CIN-038 pipeline baseline=", Preparation._pipeline_counters())
	for run in range(runs):
		var service := Preparation.new()
		service.profile_warmup = true
		root.add_child(service)
		var begin := Time.get_ticks_usec()
		var key: String = service.request(context, Vector2i(root.get_visible_rect().size),
			int(root.msaa_3d), int(root.screen_space_aa))
		var request_us := Time.get_ticks_usec() - begin
		var deadline := Time.get_ticks_msec() + 60000
		var previous := begin
		var max_frame := 0
		while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
			await process_frame
			var now := Time.get_ticks_usec()
			max_frame = maxi(max_frame, now - previous)
			previous = now
		if not service.has_ready(key):
			push_error("CIN-038 cold stages: preparation failed for " + skin)
			failures += 1
		else:
			var profile: Dictionary = service._cached.world.get("build_profile")
			if profile.size() != 6:
				push_error("CIN-038 cold stages: incomplete build profile")
				failures += 1
			print("CIN-038 stages skin=", skin, " run=", run, " renderer=",
				RenderingServer.get_current_rendering_method(), " display=", DisplayServer.get_name(),
				" request_us=", request_us, " resources_wall_us=", service.last_resource_usec,
				" instantiate_us=", service.last_instantiate_usec, " configure_us=", service.last_build_usec,
				" warmup_wall_us=", service.last_warmup_usec, " warmup_frames_us=", service.last_warmup_frame_usec,
				" viewport_cpu_ms=", service.last_warmup_cpu_ms, " viewport_gpu_ms=", service.last_warmup_gpu_ms,
				" global_pipeline_counters=", service.last_warmup_pipelines,
				" build_stages_us=", profile,
				" total_us=", Time.get_ticks_usec() - begin, " max_process_frame_us=", max_frame)
		service.cancel()
		service.queue_free()
		await process_frame
		await process_frame
	await create_timer(0.6).timeout
	quit(1 if failures else 0)
