extends SceneTree
## Compare cold film preparation in fresh processes using the live board factory.
## Run with -- --skin=stone (or clockwork/forest). Graphical runs include all warmups.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const BoardModels := preload("res://cinematics/film_board_models.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var skin := "stone"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
	var model_host := Node3D.new()
	model_host.hide()
	root.add_child(model_host)
	var stage := BoardModels.create_stage(skin, model_host)
	if stage == null:
		push_error("No board stage for " + skin)
		quit(1)
		return
	for role: String in Manifest.ROLES:
		stage.call("prepare_piece", role)
		stage.call("prepare_piece", role.to_lower())
	var service := Preparation.new()
	root.add_child(service)
	var context := {"skin_id": skin, "event": "capture_queen", "attacker": "N",
		"victim": "Q", "intense_lights": true, "screen_shake": false, "_profile_build": true,
		"piece_factory": Callable(stage, "make_piece"), "piece_factory_id": stage.get_instance_id()}
	for attempt in range(2):
		var started := Time.get_ticks_usec()
		var key: String = service.request(context, Vector2i(1280, 800), int(Viewport.MSAA_4X), 0)
		var previous := started
		var max_frame := 0
		while not service.has_ready(key) and Time.get_ticks_usec() - started < 60000000:
			await process_frame
			var now := Time.get_ticks_usec()
			max_frame = maxi(max_frame, now - previous)
			previous = now
		if not service.has_ready(key):
			push_error("Film preparation timed out for " + skin)
			quit(1)
			return
		print("PERF040 skin=", skin, " attempt=", attempt,
			" renderer=", RenderingServer.get_current_rendering_method(),
			" total_ms=", float(Time.get_ticks_usec() - started) / 1000.0,
			" resource_ms=", float(service.last_resource_usec) / 1000.0,
			" instantiate_ms=", float(service.last_instantiate_usec) / 1000.0,
			" configure_ms=", float(service.last_build_usec) / 1000.0,
			" warmup_ms=", float(service.last_warmup_usec) / 1000.0,
			" warmup_frames_us=", service.last_warmup_frame_usec,
			" max_frame_ms=", float(max_frame) / 1000.0)
		service.cancel()
		await process_frame
	service.queue_free()
	model_host.queue_free()
	await process_frame
	quit()
