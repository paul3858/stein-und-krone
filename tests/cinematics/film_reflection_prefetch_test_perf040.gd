extends SceneTree
## Headless coverage of optional reflection loading and preparation ownership.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")

class WebPreparation extends "res://cinematics/film_preparation.gd":
	func _can_load_in_background() -> bool:
		return false

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func asset_for(viewport: SubViewport, path: String) -> Resource:
	for asset: Variant in viewport.get_meta(&"film_prepared_assets", []):
		if asset is Resource and asset.resource_path == path:
			return asset
	return null

func wait_ready(service: Node, key: String) -> bool:
	var until := Time.get_ticks_msec() + 30000
	while not service.call("has_ready", key) and Time.get_ticks_msec() < until:
		await process_frame
	return bool(service.call("has_ready", key))

func _run() -> void:
	check(Manifest.reflection_path("missing").is_empty(), "Unknown skin must not have a reflection path")
	var web := WebPreparation.new()
	root.add_child(web)
	var context := {"skin_id": "aurora", "event": "capture_queen", "attacker": "N",
		"victim": "Q", "intense_lights": true, "screen_shake": false}
	var path := Manifest.reflection_path("aurora")
	check(ResourceLoader.exists(path), "Aurora reflection must exist")
	var was_cached := ResourceLoader.has_cached(path)
	var key: String = web.request(context, Vector2i(640, 480), 0, 0)
	check(path in web._wanted, "Web must request the reflection")
	if not was_cached:
		check(web._deferred_loads.has(path), "Web must stage the synchronous reflection load")
	var ready := await wait_ready(web, key)
	check(ready, "Web preparation must finish")
	if ready:
		var pack: Dictionary = web.take(key)
		var viewport := pack.viewport as SubViewport
		var reflection := asset_for(viewport, path)
		check(reflection is Texture2D, "Prepared viewport must retain the reflection texture")
		var viewport_ref: WeakRef = weakref(viewport)
		web.cancel()
		await process_frame
		check(is_instance_valid(viewport_ref.get_ref()), "Taking transfers viewport ownership")
		check(asset_for(viewport, path) == reflection, "Reflection must live with the transferred viewport")
		viewport.queue_free()
	web.queue_free()
	await process_frame

	var service := Preparation.new()
	root.add_child(service)
	context["skin_id"] = "forest"
	context["intense_lights"] = false
	path = Manifest.reflection_path("forest")
	key = service.request(context, Vector2i(640, 480), 0, 0)
	check(not path in service._wanted, "Reduced lighting must not request the reflection")
	ready = await wait_ready(service, key)
	check(ready, "Reduced-light preparation must finish")
	if ready:
		var viewport := service._cached.viewport as SubViewport
		var viewport_ref: WeakRef = weakref(viewport)
		check(asset_for(viewport, path) == null, "Reduced lighting must not retain an unused reflection")
		service.cancel()
		await process_frame
		await process_frame
		check(viewport_ref.get_ref() == null, "Cancelling must release an unclaimed viewport")

	context["skin_id"] = "stone"
	context["intense_lights"] = true
	key = service.request(context, Vector2i(640, 480), 0, 0)
	service.cancel()
	check(not service.has_ready(key), "Cancelled request must not become ready")
	var until := Time.get_ticks_msec() + 30000
	while not service._requests.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	check(service._requests.is_empty(), "Cancelled threaded requests must be drained")
	check(service._resources.is_empty() and service._deferred_loads.is_empty(), "Cancellation must release pending assets")
	service.queue_free()
	await process_frame
	print("PERF040 reflection tests: ", "PASS" if failures == 0 else "FAIL", " failures=", failures)
	quit(0 if failures == 0 else 1)
