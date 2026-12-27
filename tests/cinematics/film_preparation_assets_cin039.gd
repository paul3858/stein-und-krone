extends SceneTree
## Resource coverage, scoped preloading and promotion retargeting on Godot's
## actual preparation path. Run headless after importing the project.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const Preparation := preload("res://cinematics/film_preparation.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CIN-039 preparation " + message)

func _run() -> void:
	var skins: Array = Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS
	for skin: String in skins:
		for role: String in Manifest.ROLES:
			var path := Manifest.sculpture_path(skin, role)
			check(ResourceLoader.exists(path), "missing sculpture " + path)
		for event: String in Manifest.EVENTS:
			var path := Manifest.physical_path(skin, event)
			check(ResourceLoader.exists(path), "missing physical mesh " + path)
		for voice in range(5):
			var path := Manifest.foley_path(skin, voice)
			check(ResourceLoader.exists(path), "missing Foley " + path)
		check(ResourceLoader.exists(Manifest.normal_path(skin)), "missing normal " + skin)
		check(ResourceLoader.exists(Manifest.albedo_path(skin)), "missing albedo " + skin)
		for path: String in Manifest.room_paths(skin):
			check(ResourceLoader.exists(path), "missing room resource " + path)
	var prep := Preparation.new()
	root.add_child(prep)
	for skin: String in skins:
		var context := {"skin_id": skin, "event": "promotion", "attacker": "P", "victim": "",
			"promotion": "Q", "white": true, "intense_lights": false, "screen_shake": false}
		var key: String = prep.request(context, Vector2i(640, 400), 0, 0)
		var deadline := Time.get_ticks_msec() + 20000
		while not prep.has_ready(key) and Time.get_ticks_msec() < deadline:
			await process_frame
		check(prep.has_ready(key), "timed out " + skin)
		if not prep.has_ready(key):
			prep.cancel()
			continue
		var choice := context.duplicate()
		choice["promotion"] = "N"
		var pack: Dictionary = prep.take(key, choice)
		check(not pack.is_empty(), "retarget failed " + skin)
		if pack.is_empty():
			continue
		check(String(pack.world.get("promotion")) == "N", "wrong promotion " + skin)
		check(pack.foley.size() == 5, "Foley voices " + skin)
		for stream: Variant in pack.foley:
			check(stream is AudioStream, "missing prepared voice " + skin)
		var viewport := pack.viewport as SubViewport
		check(viewport.has_meta(&"film_prepared_assets"), "scoped assets " + skin)
		viewport.queue_free()
		await process_frame
	# Cancellation must also release a request made before construction finishes.
	var cancelled := {"skin_id": "stone", "event": "capture_queen", "attacker": "N", "victim": "Q"}
	var cancelled_key: String = prep.request(cancelled, Vector2i(640, 400), 0, 0)
	prep.cancel()
	await process_frame
	check(not prep.has_ready(cancelled_key), "cancelled request became ready")
	prep.queue_free()
	await process_frame
	print("CIN-039 preparation assets failures=", failures)
	quit(1 if failures else 0)
