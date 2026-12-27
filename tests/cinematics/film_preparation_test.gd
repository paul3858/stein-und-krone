extends SceneTree
## Exercises preparation, transfer and cancellation. Run with a renderer to
## include the first rendered frame and GPU timings.

const Preparation = preload("res://cinematics/film_preparation.gd")
const Director = preload("res://cinematics/director.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-029 preparation " + label)

func _wait_ready(service: Node, key: String) -> bool:
	var deadline := Time.get_ticks_msec() + 20000
	while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	return service.has_ready(key)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var graphical := DisplayServer.get_name() != "headless"
	if OS.get_cmdline_user_args().has("--cold"):
		await _cold_start(graphical)
		return
	var service := Preparation.new()
	root.add_child(service)
	var size := Vector2i(root.get_visible_rect().size)
	var msaa := int(root.msaa_3d)
	var aa := int(root.screen_space_aa)
	for id: String in ["stone", "clockwork", "coral"]:
		var context := {"skin_id": id, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "promotion": "", "white": true, "intense_lights": true,
			"screen_shake": true, "piece_factory_id": 41}
		var begin := Time.get_ticks_usec()
		var key: String = service.request(context, size, msaa, aa)
		check(not service._requests.has("res://cinematics/world_%s.gd" % id),
			id + " script is staged outside the threaded loader")
		var request_us := Time.get_ticks_usec() - begin
		check(await _wait_ready(service, key), id + " ready")
		if not service.has_ready(key):
			service.cancel()
			continue
		var other := context.duplicate()
		other.piece_factory_id = 42
		var wrong_key := Preparation.context_key(other, size, msaa, aa)
		check(not service.has_ready(wrong_key) and service.take(wrong_key).is_empty(), id + " rejects other stage")
		var director := Director.new()
		root.add_child(director)
		context.preparation = service
		begin = Time.get_ticks_usec()
		check(director.play(context, 16.0, 0.0), id + " play")
		var mount_us := Time.get_ticks_usec() - begin
		check(director.is_prepared and director.world != null, id + " transferred")
		check(not service.has_ready(key), id + " consumed once")
		director.sample(0.55)
		var gpu_ms := -1.0
		var frame_us := -1
		if graphical and director.viewport != null:
			var rid: RID = director.viewport.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			begin = Time.get_ticks_usec()
			for i in range(8):
				await RenderingServer.frame_post_draw
			frame_us = Time.get_ticks_usec() - begin
			gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(rid)
		print("ACTION-029 ", id, " renderer=", RenderingServer.get_current_rendering_method(),
			" request_us=", request_us, " build_us=", service.last_build_usec,
			" prepare_us=", service.last_prepare_usec, " mount_us=", mount_us,
			" eight_frames_us=", frame_us, " viewport_gpu_ms=", gpu_ms)
		director.close()
		director.queue_free()
		await process_frame
		await process_frame
	# Cancel before the deferred build has started, then replace the request.
	var first := {"skin_id": "forest", "event": "mate", "attacker": "Q", "victim": "K"}
	var second := {"skin_id": "jade", "event": "castle", "attacker": "K", "victim": ""}
	var first_key: String = service.request(first, size, msaa, aa)
	service.cancel()
	var second_key: String = service.request(second, size, msaa, aa)
	check(await _wait_ready(service, second_key), "replacement ready")
	check(not service.has_ready(first_key), "cancelled request not reused")
	service.cancel()
	# A director can be skipped while its request is still in flight.
	var director := Director.new()
	root.add_child(director)
	first.preparation = service
	check(director.play(first, 19.0, 0.0), "pending play")
	director.close()
	check(not director.active and not director.is_prepared and director.world == null, "pending skip")
	director.queue_free()
	# Finish draining cancelled resource requests before destroying the service.
	var deadline := Time.get_ticks_msec() + 5000
	while not service._requests.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	service.queue_free()
	if not OS.has_feature("web"):
		var closing_service := Preparation.new()
		root.add_child(closing_service)
		var audio_path := "res://audio/films/aurora_mate.wav"
		closing_service.request({"skin_id": "aurora", "event": "mate"}, size, msaa, aa)
		var had_request := closing_service._requests.has(audio_path)
		closing_service.free()
		if had_request:
			check(ResourceLoader.load_threaded_get_status(audio_path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
				"shutdown collects pending audio")
	await create_timer(0.6).timeout
	print("ACTION-029 preparation failures=", failures)
	quit(1 if failures else 0)

func _cold_start(graphical: bool) -> void:
	var director := Director.new()
	root.add_child(director)
	var context := {"skin_id": "clockwork", "event": "capture_queen", "attacker": "N",
		"victim": "Q", "white": true, "intense_lights": true, "screen_shake": true}
	var begin := Time.get_ticks_usec()
	check(director.play(context, 16.0, 0.0), "cold play")
	var build_us := Time.get_ticks_usec() - begin
	director.sample(0.55)
	var first_frame_us := -1
	var gpu_ms := -1.0
	if graphical and director.viewport != null:
		var rid: RID = director.viewport.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		await RenderingServer.frame_post_draw
		first_frame_us = Time.get_ticks_usec() - begin
		for i in range(7):
			await RenderingServer.frame_post_draw
		gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(rid)
	print("ACTION-029 cold renderer=", RenderingServer.get_current_rendering_method(),
		" build_us=", build_us, " first_frame_from_start_us=", first_frame_us,
		" viewport_gpu_ms=", gpu_ms)
	director.close()
	director.queue_free()
	await create_timer(0.6).timeout
	quit(1 if failures else 0)
