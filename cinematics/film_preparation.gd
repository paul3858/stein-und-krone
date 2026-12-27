extends Node
const AssetManifest := preload("res://cinematics/film_asset_manifest.gd")
## Prepares one film for the selected piece. Only resource loading runs off the
## main thread. Scene-tree and rendering work stays on the main thread.

signal prepared(key: String)
signal failed(key: String)

const RESOURCE_WAIT_LIMIT_MSEC := 15000
const WorldBase := preload("res://cinematics/world_base.gd")

var last_build_usec := 0
var last_prepare_usec := 0
## Wall-clock stages from the last completed preparation. Draw waits include
## renderer synchronization and frame pacing, not just GPU execution time.
var last_resource_usec := 0
var last_instantiate_usec := 0
var last_warmup_usec := 0
var last_warmup_frame_usec: Array[int] = []
## Opt in only for diagnostics. Renderer query results may arrive a few frames
## later and depend on driver support. Normal gameplay does not query them.
var profile_warmup := false
var last_warmup_cpu_ms: Array[float] = []
var last_warmup_gpu_ms: Array[float] = []
var last_warmup_pipelines: Array[Dictionary] = []

## Global renderer counters, available only on supported Godot renderers.
## Used for diagnostics because viewport GPU timings omit CPU compilation.
static func _pipeline_counters() -> Dictionary:
	var counters := {}
	for name: String in ClassDB.class_get_integer_constant_list("RenderingServer", true):
		if name.begins_with("RENDERING_INFO_PIPELINE_COMPILATIONS_"):
			var id := ClassDB.class_get_integer_constant("RenderingServer", name)
			counters[name.trim_prefix("RENDERING_INFO_PIPELINE_COMPILATIONS_")] = RenderingServer.call("get_rendering_info", id)
	return counters
var _serial := 0
var _key := ""
var _wanted: Array[String] = []
var _requests: Dictionary = {}
var _resources: Dictionary = {}
var _deferred_loads: Dictionary = {}
var _cached: Dictionary = {}
var _building: SubViewport
# At most one completed, disabled preview can be parked while the player
# changes selection. It is released on a different request or a full cancel.
var _parked: Dictionary = {}
var _parked_key := ""

static func context_key(context: Dictionary, size: Vector2i, msaa: int, aa: int) -> String:
	# Promotion targets share the room and score. Only their visible identity
	# is changed at transfer, after the player has made the choice.
	var promotion_key := String(context.get("promotion", "")).to_upper()
	var event := String(context.get("event", ""))
	if (promotion_key in ["Q", "R", "B", "N"]
			and (event == "promotion" or (event == "mate" and bool(context.get("mate_promotion", false))))):
		promotion_key = "*"
	return str(context.get("skin_id", ""), "|", context.get("event", ""), "|",
		context.get("attacker", ""), "|", context.get("victim", ""), "|",
		promotion_key, "|", context.get("white", true), "|",
		context.get("intense_lights", true), "|", context.get("screen_shake", true),
		"|", context.get("film_variant", 0), "|", context.get("film_intensity", 1.0),
		"|", context.get("film_speed", 1.0),
		"|", context.get("piece_factory_id", 0), "|", context.get("piece_factory", Callable()),
		"|", size, "|", msaa, "|", aa)

func _can_load_in_background() -> bool:
	return not OS.has_feature("web")

func request(context: Dictionary, size: Vector2i, msaa: int, aa: int, after: Node = null) -> String:
	var key := context_key(context, size, msaa, aa)
	if key == _key:
		return key
	if key == _parked_key and not _parked.is_empty():
		cancel(true)
		_key = key
		_cached = _parked
		_parked = {}
		_parked_key = ""
		return key
	cancel()
	_key = key
	var paths := [
		"res://cinematics/world_%s.gd" % String(context.get("skin_id", "")),
		"res://audio/films/%s_%s.wav" % [context.get("skin_id", ""), context.get("event", "")],
		"res://audio/film_hits/%s_%s.wav" % [context.get("skin_id", ""), context.get("event", "")]
	]
	var skin := String(context.get("skin_id", ""))
	for role: String in AssetManifest.sculpture_roles(context):
		paths.append(AssetManifest.film_model_path(skin, role))
	paths.append(AssetManifest.albedo_path(skin))
	paths.append(AssetManifest.normal_path(skin))
	if bool(context.get("intense_lights", true)):
		paths.append(AssetManifest.reflection_path(skin))
	paths.append_array(AssetManifest.room_paths(skin))
	paths.append(AssetManifest.physical_path(skin, String(context.get("event", ""))))
	for voice in range(5):
		paths.append(AssetManifest.foley_path(skin, voice))
	paths.append(AssetManifest.foley_accent_path(skin, String(context.get("event", ""))))
	for path: String in paths:
		# Optional presentation resources may be absent in an incomplete build.
		# Do not request an empty path or start a failed threaded load.
		if path != paths[0] and (path.is_empty() or not ResourceLoader.exists(path)):
			continue
		_wanted.append(path)
		if ResourceLoader.has_cached(path):
			_resources[path] = ResourceLoader.load(path)
		elif _requests.has(path):
			# An earlier, cancelled request may still be running for this path.
			continue
		elif path.ends_with(".gd") or not _can_load_in_background():
			# Godot 4.7.1 leaked RefCounted instances when loading these GDScripts
			# on a worker. Load scripts on a separate frame and keep audio threaded.
			# Single-threaded Web exports use the same staged fallback for audio.
			_deferred_loads[path] = true
		else:
			var error := ResourceLoader.load_threaded_request(path)
			if error == OK:
				_requests[path] = true
			else:
				_deferred_loads[path] = true
	var after_key := String(after.get("_key")) if is_instance_valid(after) else ""
	var dependency: WeakRef = weakref(after) if is_instance_valid(after) else null
	_build.call_deferred(_serial, context.duplicate(), size, msaa, aa, paths, dependency, after_key)
	return key

func _process(_delta: float) -> void:
	# Drain even cancelled requests, so the loader does not retain resources.
	for path: String in _requests.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(path)
			if path in _wanted:
				_resources[path] = resource
		else:
			if status == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_get(path)
			if path in _wanted:
				_deferred_loads[path] = true
		_requests.erase(path)

func _build(serial: int, context: Dictionary, size: Vector2i, msaa: int, aa: int, paths: Array,
		dependency: WeakRef, after_key: String) -> void:
	var started := Time.get_ticks_usec()
	var resource_started := Time.get_ticks_usec()
	# Always allow the input frame to reach the screen before constructing a room.
	await get_tree().process_frame
	# A second possible outcome is prepared after the first room. Do not
	# construct two heavy worlds in the same frame. Cancelling the first room
	# releases the second immediately when the player chooses it.
	while serial == _serial and dependency != null and not after_key.is_empty():
		var prior: Node = dependency.get_ref() as Node
		if (not is_instance_valid(prior) or String(prior.get("_key")) != after_key
				or prior.call("has_ready", after_key)):
			break
		await get_tree().process_frame
	while serial == _serial:
		var waiting := false
		for path: String in paths:
			waiting = waiting or _requests.has(path)
		if not waiting:
			break
		if Time.get_ticks_usec() - started > RESOURCE_WAIT_LIMIT_MSEC * 1000:
			_fail()
			return
		await get_tree().process_frame
	if serial != _serial:
		return
	# Give the browser a frame between synchronous fallback loads. Scene-tree
	# construction still runs on the main thread on every platform.
	for path: String in paths:
		if not _deferred_loads.has(path):
			continue
		await get_tree().process_frame
		if serial != _serial:
			return
		if ResourceLoader.exists(path):
			_resources[path] = ResourceLoader.load(path)
		_deferred_loads.erase(path)
	var script := _resources.get(paths[0]) as GDScript
	if script == null or not script.can_instantiate():
		_fail()
		return
	var resource_usec := Time.get_ticks_usec() - resource_started
	var instantiate_started := Time.get_ticks_usec()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.msaa_3d = msaa
	viewport.screen_space_aa = aa
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Keep alternate promotion sculptures alive through a retarget. The cache
	# is scoped to this viewport and is released with the prepared film.
	viewport.set_meta(&"film_prepared_assets", _resources.values())
	# The viewport is a sibling from the start. Taking a warm world must not
	# re-enter its scene tree, and freeing this service must not free a world
	# already handed to a director. Until take(), cancel() owns its lifetime.
	var host := get_parent()
	if host == null:
		viewport.free()
		_fail()
		return
	host.add_child(viewport)
	_building = viewport
	var world := script.new() as Node3D
	if world == null or not world.has_method("configure") or not world.has_method("sample"):
		if is_instance_valid(world):
			world.free()
		viewport.queue_free()
		_building = null
		_fail()
		return
	viewport.add_child(world)
	var instantiate_usec := Time.get_ticks_usec() - instantiate_started
	var build_started := Time.get_ticks_usec()
	world.call("configure", context)
	last_build_usec = Time.get_ticks_usec() - build_started
	var warmup_started := Time.get_ticks_usec()
	var warmup_frames: Array[int] = []
	var warmup_cpu: Array[float] = []
	var warmup_gpu: Array[float] = []
	var warmup_pipelines: Array[Dictionary] = []
	if DisplayServer.get_name() != "headless":
		# Sample the actual contact accent so the world's impact materials are
		# drawn during preparation. Compatibility compiles on first draw.
		var contact := WorldBase.audio_contact_beat(String(context.get("event", "mate")))
		var rid := viewport.get_viewport_rid()
		if profile_warmup:
			RenderingServer.viewport_set_measure_render_time(rid, true)
			warmup_pipelines.append(_pipeline_counters())
		for pose: float in [0.12, 0.36, contact + 0.025, 0.82]:
			var frame_started := Time.get_ticks_usec()
			world.call("sample", pose)
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if serial != _serial:
				return
			warmup_frames.append(Time.get_ticks_usec() - frame_started)
			if profile_warmup:
				warmup_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				warmup_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				warmup_pipelines.append(_pipeline_counters())
		if profile_warmup:
			RenderingServer.viewport_set_measure_render_time(rid, false)
	var warmup_usec := Time.get_ticks_usec() - warmup_started
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.call("sample", 0.0)
	var foley: Array[AudioStream] = []
	for voice in range(5):
		foley.append(_resources.get(AssetManifest.foley_path(String(context.get("skin_id", "")), voice)) as AudioStream)
	foley.append(_resources.get(AssetManifest.foley_accent_path(
		String(context.get("skin_id", "")), String(context.get("event", "")))) as AudioStream)
	_cached = {"viewport": viewport, "world": world, "audio": _resources.get(paths[1]),
		"hit_audio": _resources.get(paths[2]), "foley": foley}
	_building = null
	_resources.clear()
	last_resource_usec = resource_usec
	last_instantiate_usec = instantiate_usec
	last_warmup_usec = warmup_usec
	last_warmup_frame_usec = warmup_frames
	last_warmup_cpu_ms = warmup_cpu
	last_warmup_gpu_ms = warmup_gpu
	last_warmup_pipelines = warmup_pipelines
	last_prepare_usec = Time.get_ticks_usec() - started
	prepared.emit(_key)

func has_ready(key: String) -> bool:
	return key == _key and not _cached.is_empty()

func _fail() -> void:
	var key := _key
	_key = ""
	_wanted.clear()
	_resources.clear()
	_deferred_loads.clear()
	failed.emit(key)

func take(key: String, context: Dictionary = {}) -> Dictionary:
	if not has_ready(key):
		return {}
	if not context.is_empty():
		var target := String(context.get("promotion", "")).to_upper()
		var world: Node = _cached.world
		if target != String(world.get("promotion")):
			# Retarget only after the actual choice is known. A failed transfer
			# must never bind a queen preview to a different board piece.
			if not world.has_method("retarget_promotion") or not world.call("retarget_promotion", target):
				cancel()
				failed.emit(key)
				return {}
	var result := _cached
	_cached = {}
	# The director owns this sibling viewport after take(). No reparenting is
	# needed, so the warmed rendering world stays in the scene tree.
	_key = ""
	_wanted.clear()
	return result

func cancel(keep_warm := false) -> void:
	_serial += 1
	if keep_warm and not _cached.is_empty():
		if _parked.has("viewport") and is_instance_valid(_parked.viewport):
			_parked.viewport.queue_free()
		_parked = _cached
		_parked_key = _key
	elif not keep_warm:
		if _parked.has("viewport") and is_instance_valid(_parked.viewport):
			_parked.viewport.queue_free()
		_parked = {}
		_parked_key = ""
	_key = ""
	_wanted.clear()
	_resources.clear()
	_deferred_loads.clear()
	if is_instance_valid(_building):
		_building.queue_free()
	_building = null
	if not keep_warm and _cached.has("viewport") and is_instance_valid(_cached.viewport):
		_cached.viewport.queue_free()
	_cached = {}

func _exit_tree() -> void:
	# Only unfinished or unclaimed worlds belong to the preparation service.
	cancel()
	# No further process frames will drain cancelled audio requests. Collect
	# their tokens on shutdown, even if a read is still finishing.
	for path: String in _requests.keys():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_requests.clear()
