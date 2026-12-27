extends SceneTree
## Graphical profiling of the production preparation and film viewport.
## Use -- --skin=clockwork --frames=90 to limit the run. Timings are local.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const BoardModels := preload("res://cinematics/film_board_models.gd")

func _initialize() -> void:
	_run.call_deferred()

func percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(float(sorted.size()) * fraction) - 1, 0, sorted.size() - 1)]

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Messung benötigt einen grafischen Renderer.")
		quit(1)
		return
	var skins: Array = Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS
	var count := 90
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skins = [arg.trim_prefix("--skin=")]
		elif arg.begins_with("--frames="):
			count = clampi(arg.trim_prefix("--frames=").to_int(), 20, 600)
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var surface := TextureRect.new()
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for skin: String in skins:
		if skin not in Manifest.FIRST_WORLDS and skin not in Manifest.SECOND_WORLDS:
			quit(1)
			return
		# A live match already has its stage and piece templates. Keep their
		# creation outside the measured film-preparation interval.
		var model_host := Node3D.new()
		model_host.hide()
		root.add_child(model_host)
		var stage := BoardModels.create_stage(skin, model_host)
		if stage == null:
			push_error("Board stage unavailable " + skin)
			quit(1)
			return
		for role: String in Manifest.ROLES:
			stage.call("prepare_piece", role)
			stage.call("prepare_piece", role.to_lower())
		var service := Preparation.new()
		service.profile_warmup = true
		root.add_child(service)
		var context := {"skin_id": skin, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "intense_lights": true, "screen_shake": false, "_profile_build": true,
			"piece_factory": Callable(stage, "make_piece"), "piece_factory_id": stage.get_instance_id()}
		var started := Time.get_ticks_usec()
		var key: String = service.request(context, Vector2i(1280, 800), int(Viewport.MSAA_4X), 0)
		var max_frame := 0
		var previous := started
		while not service.has_ready(key) and Time.get_ticks_usec() - started < 60000000:
			await process_frame
			var now := Time.get_ticks_usec()
			max_frame = maxi(max_frame, now - previous)
			previous = now
		if not service.has_ready(key):
			push_error("Vorbereitung fehlgeschlagen " + skin)
			quit(1)
			return
		var pack: Dictionary = service.take(key)
		var viewport := pack.viewport as SubViewport
		var world := pack.world as Node3D
		var rid := viewport.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(rid, true)
		surface.texture = viewport.get_texture()
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var frames: Array[float] = []
		var gpu: Array[float] = []
		previous = Time.get_ticks_usec()
		for i in range(count):
			world.call("sample", 0.20 + 0.73 * float(i) / float(count - 1))
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frames.append(float(now - previous) / 1000.0)
			previous = now
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		print("CIN-039 profile ", skin, " renderer=", RenderingServer.get_current_rendering_method(),
			" resource_ms=", float(service.last_resource_usec) / 1000.0,
			" configure_ms=", float(service.last_build_usec) / 1000.0,
			" warmup_ms=", float(service.last_warmup_usec) / 1000.0,
			" warmup_frames_us=", service.last_warmup_frame_usec,
			" max_prepare_frame_ms=", float(max_frame) / 1000.0,
			" frame_p50/p95_ms=", snappedf(percentile(frames, 0.5), 0.01), "/",
			snappedf(percentile(frames, 0.95), 0.01),
			" gpu_p50/p95_ms=", snappedf(percentile(gpu, 0.5), 0.01), "/",
			snappedf(percentile(gpu, 0.95), 0.01))
		RenderingServer.viewport_set_measure_render_time(rid, false)
		surface.texture = null
		viewport.queue_free()
		service.queue_free()
		model_host.queue_free()
		await process_frame
	quit()
