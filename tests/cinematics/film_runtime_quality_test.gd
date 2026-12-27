extends SceneTree
## Exercises the no-threads path, cancellation, retry and prepared audio reuse.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Director := preload("res://cinematics/director.gd")
const Audio := preload("res://cinematics/film_audio.gd")

class DeferredPreparation extends "res://cinematics/film_preparation.gd":
	func _can_load_in_background() -> bool:
		return false

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-030 runtime " + label)

func wait_ready(service: Node, key: String) -> bool:
	var deadline := Time.get_ticks_msec() + 20000
	while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	return service.has_ready(key)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var service := DeferredPreparation.new()
	root.add_child(service)
	var size := Vector2i(1280, 800)
	var msaa := int(root.msaa_3d)
	var aa := int(root.screen_space_aa)
	var context := {"skin_id": "clockwork", "event": "capture_queen", "attacker": "N",
		"victim": "Q", "white": true, "intense_lights": false, "screen_shake": false}
	var first: String = service.request(context, size, msaa, aa)
	var script_path := "res://cinematics/world_clockwork.gd"
	var score_path := "res://audio/films/clockwork_capture_queen.wav"
	var hit_path := "res://audio/film_hits/clockwork_capture_queen.wav"
	check(service._requests.is_empty() and service._deferred_loads.has(script_path)
		and (service._deferred_loads.has(score_path) or service._resources.has(score_path))
		and (service._deferred_loads.has(hit_path) or service._resources.has(hit_path)),
		"single-threaded path does not start workers")
	await process_frame
	service.cancel()
	var second: String = service.request(context, size, msaa, aa)
	check(first == second, "same key can be retried after cancellation")
	check(await wait_ready(service, second), "deferred preparation completes")
	if service.has_ready(second):
		var prepared_audio: AudioStream = service._cached.get("audio") as AudioStream
		var prepared_hit: AudioStream = service._cached.get("hit_audio") as AudioStream
		check(prepared_audio != null, "audio prepared")
		check(prepared_hit != null, "spatial audio prepared")
		var director := Director.new()
		root.add_child(director)
		context.preparation = service
		check(director.play(context, 16.0, 0.0), "prepared director starts")
		check(director.is_prepared and director.player != null, "director mounted")
		var transferred: SubViewport = director.viewport
		check(transferred != null and transferred.get_parent() == root,
			"warmed viewport remains in the host tree")
		service.cancel()
		check(is_instance_valid(transferred) and not transferred.is_queued_for_deletion(),
			"cancel does not release transferred viewport")
		if director.player != null:
			check(director.player.stream == prepared_audio, "prepared audio reused")
			check(is_equal_approx(director.player.pitch_scale, 1.0), "normal score speed")
		check(director.spatial_hit != null and director.spatial_hit.stream == prepared_hit,
			"prepared spatial audio reused")
		for p: float in [0.0, 0.25, 0.61, 0.9, 1.0]:
			director.sample(p)
		director.close()
		director.close()
		check(not director.active and director.player == null, "idempotent close")
		director.queue_free()
		await process_frame
		await process_frame
		check(not is_instance_valid(transferred), "close releases transferred viewport")
	# Missing resources fail once and do not leave the same key permanently pending.
	var failed_keys: Array[String] = []
	service.failed.connect(func(key: String) -> void: failed_keys.append(key))
	var invalid := {"skin_id": "missing", "event": "mate"}
	var bad_key: String = service.request(invalid, size, 0, 0)
	var deadline := Time.get_ticks_msec() + 5000
	while failed_keys.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	check(failed_keys == [bad_key], "missing world reported once")
	service.request(invalid, size, 0, 0)
	deadline = Time.get_ticks_msec() + 5000
	while failed_keys.size() < 2 and Time.get_ticks_msec() < deadline:
		await process_frame
	check(failed_keys.size() == 2, "failed key can be retried")
	# Direct director destruction also releases its transferred viewport.
	context.erase("preparation")
	var key: String = service.request(context, size, msaa, aa)
	check(await wait_ready(service, key), "director lifetime setup")
	if service.has_ready(key):
		var owner := Director.new()
		root.add_child(owner)
		context.preparation = service
		owner.play(context, 16.0, 0.0)
		var viewport_ref: WeakRef = weakref(owner.viewport)
		owner.free()
		await process_frame
		await process_frame
		check(viewport_ref.get_ref() == null, "direct director free releases viewport")
	# The service may disappear after transfer without destroying a live film.
	context.erase("preparation")
	key = service.request(context, size, msaa, aa)
	check(await wait_ready(service, key), "service lifetime setup")
	if service.has_ready(key):
		var owner := Director.new()
		root.add_child(owner)
		context.preparation = service
		owner.play(context, 16.0, 0.0)
		var viewport_ref: WeakRef = weakref(owner.viewport)
		service.free()
		check(owner.active and owner.is_prepared and viewport_ref.get_ref() != null,
			"service destruction preserves transferred film")
		owner.close()
		await process_frame
		await process_frame
		check(viewport_ref.get_ref() == null, "director releases film after service destruction")
		owner.free()
	else:
		service.queue_free()
	if is_instance_valid(service):
		service.cancel()
		service.queue_free()
	await create_timer(0.6).timeout
	print("ACTION-030 runtime failures=", failures)
	quit(1 if failures else 0)
