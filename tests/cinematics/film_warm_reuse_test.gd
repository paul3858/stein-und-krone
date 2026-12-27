extends SceneTree
## A deselected preview can be reused once without retaining old worlds.

const Preparation := preload("res://cinematics/film_preparation.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-033 warm reuse " + label)

func ready(service: Node, key: String) -> bool:
	var deadline := Time.get_ticks_msec() + 20000
	while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	return service.has_ready(key)

func _run() -> void:
	var service := Preparation.new()
	root.add_child(service)
	var context := {"skin_id": "stone", "event": "capture_queen", "attacker": "N", "victim": "Q"}
	var size := Vector2i(1280, 800)
	var key: String = service.request(context, size, 0, 0)
	check(await ready(service, key), "initial preparation")
	if service.has_ready(key):
		var original: WeakRef = weakref(service._cached.viewport)
		service.cancel(true)
		check(not service.has_ready(key), "parked preview is not claimed")
		check(service.request(context, size, 0, 0) == key and service.has_ready(key), "instant reuse")
		check(original.get_ref() == service._cached.viewport, "same viewport")
		service.cancel(true)
		var changed := context.duplicate()
		changed.skin_id = "forest"
		service.request(changed, size, 0, 0)
		await process_frame
		await process_frame
		check(original.get_ref() == null, "different request releases old preview")
	service.cancel()
	service.queue_free()
	await process_frame
	await process_frame
	print("ACTION-033 warm reuse failures=", failures)
	quit(1 if failures else 0)
