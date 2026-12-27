extends SceneTree
## Prüft vorbereitete Räume, Wahlwechsel und Figurenbesitz ohne Grafikrenderer.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const Director := preload("res://cinematics/director.gd")
const Stage := preload("res://chess_stage.gd")
const Foley := preload("res://cinematics/film_foley.gd")

class WebFallback extends "res://cinematics/film_preparation.gd":
	func _can_load_in_background() -> bool:
		return false

var failures := 0
var cases := 0
var maximum_prepare_us := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("QA-040 preparation " + label)

func wait_ready(service: Node, key: String) -> bool:
	var deadline := Time.get_ticks_msec() + 30000
	while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	return service.has_ready(key)

func run_case(service: Node, stage: Node3D, skin: String, event: String, choice: String,
		lights: bool, mate_promotion: bool = false) -> void:
	var label := "%s/%s/%s/lights=%s" % [skin, event, choice, lights]
	var preview := {"skin_id": skin, "event": event, "attacker": "P" if event == "promotion" or mate_promotion else "N",
		"victim": "Q" if event == "capture_queen" else ("R" if event == "capture_rook" else "K"),
		"promotion": "Q" if event == "promotion" or mate_promotion else "",
		"mate_promotion": mate_promotion, "white": true, "intense_lights": lights,
		"piece_factory": Callable(stage, "make_piece"), "piece_factory_id": stage.get_instance_id()}
	if event == "castle":
		preview.attacker = "K"
	var selected := preview.duplicate()
	if event == "promotion" or mate_promotion:
		selected.promotion = choice
	var size := Vector2i(root.get_visible_rect().size)
	var msaa := int(root.msaa_3d)
	var aa := int(root.screen_space_aa)
	var key: String = service.request(preview, size, msaa, aa)
	check(key == Preparation.context_key(selected, size, msaa, aa), label + " key")
	check(await wait_ready(service, key), label + " ready")
	if not service.has_ready(key):
		service.cancel()
		return
	maximum_prepare_us = maxi(maximum_prepare_us, int(service.last_prepare_usec))
	var viewport: SubViewport = service._cached.viewport
	var world: Node = service._cached.world
	check(viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, label + " parked viewport")
	var assets: Array = viewport.get_meta(&"film_prepared_assets", [])
	var reflection_path := Manifest.reflection_path(skin)
	var accent_path := Manifest.foley_accent_path(skin, event)
	check(assets.any(func(asset: Resource) -> bool: return asset != null and asset.resource_path == accent_path),
		label + " retained action accent")
	check(service._cached.foley.size() == 6 and service._cached.foley[5] is AudioStream,
		label + " prepared action accent")
	check(not reflection_path.is_empty(), label + " reflection path")
	if lights:
		check(assets.any(func(asset: Resource) -> bool: return asset != null and asset.resource_path == reflection_path),
			label + " retained reflection")
	else:
		check(not assets.any(func(asset: Resource) -> bool: return asset != null and asset.resource_path == reflection_path),
			label + " no reflection requested")
	if skin == "stone":
		var actors: Array = world.get("actors")
		check(actors.size() == 3, label + " stone slots")
		if actors.size() == 3 and event != "promotion":
			check(actors[2].get_child_count() == 0 and not actors[2].visible, label + " no unused stone rig")
	var identities: Array = world.get("_identities")
	var expected := [String(preview.attacker)]
	if event == "castle":
		expected.append("R")
	elif event == "promotion":
		expected.append(choice)
	else:
		expected.append(String(preview.victim))
		if mate_promotion:
			expected.append(choice)
	check(identities.size() == expected.size(), label + " identity count")
	var originals: Array[Node3D] = []
	var transforms: Array[Transform3D] = []
	for i in range(expected.size()):
		var symbol := String(expected[i])
		if i == 1 and event not in ["castle", "promotion"]:
			symbol = symbol.to_lower()
		var piece := stage.call("make_piece", symbol) as Node3D
		stage.add_child(piece)
		piece.position = Vector3(float(i) * 0.7, 0.02, 0.0)
		originals.append(piece)
		transforms.append(piece.transform)
	var director := Director.new()
	root.add_child(director)
	selected.preparation = service
	selected.originals = originals
	check(director.play(selected, 15.0, 0.0), label + " play")
	check(director.is_prepared and director.viewport == viewport and director.world == world, label + " reuse")
	if director.is_prepared:
		check(String(world.get("promotion")) == String(selected.promotion), label + " promotion")
		check(is_instance_valid(director.foley), label + " foley mounted")
		if is_instance_valid(director.foley):
			var cues: Array = director.foley.get("_cues")
			var voices: Array = director.foley.get("_voices")
			var accents := 0
			for i in range(cues.size()):
				if int(cues[i][1]) == 5:
					accents += 1
					var voice := voices[i] as AudioStreamPlayer2D
					check(voice != null and voice.stream != null and voice.stream.resource_path == accent_path,
						label + " accent stream")
					check(absf(float(cues[i][0]) * 0.001 - float(preload("res://cinematics/film_audio.gd").CONTACT[event])) < 0.002,
						label + " accent contact")
					var role_gain: float = Foley.ROLE_AUDIO[String(preview.attacker)].w
					var accent_gain: float = Foley.ACCENTS[event].x * role_gain
					check(is_equal_approx(float(cues[i][3]), accent_gain), label + " role accent gain")
					check(voice != null and voice.volume_db <= 0.0, label + " accent headroom")
			check(accents == 1, label + " one action accent")
		for i in range(mini(identities.size(), originals.size())):
			check(identities[i].original_piece == originals[i], label + " original " + str(i))
		for p: float in [0.0, 0.31, 0.60, 0.84, 0.40, 0.99]:
			director.sample(p)
	director.close()
	for i in range(originals.size()):
		var piece := originals[i]
		check(is_instance_valid(piece) and piece.get_parent() == stage and piece.transform.is_equal_approx(transforms[i]),
			label + " return " + str(i))
		if is_instance_valid(piece):
			piece.queue_free()
	director.queue_free()
	await process_frame
	await process_frame
	cases += 1

func _run() -> void:
	var stage := Stage.new()
	stage.defer_board_setup = true
	root.add_child(stage)
	var regular := Preparation.new()
	var web := WebFallback.new()
	root.add_child(regular)
	root.add_child(web)
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for event: String in Manifest.EVENTS:
			await run_case(regular, stage, skin, event, "N", true)
	# Exercise the browser's synchronous fallback and all promotion choices.
	for choice: String in ["Q", "R", "B", "N"]:
		await run_case(web, stage, "stone", "promotion", choice, false)
		await run_case(web, stage, "stone", "mate", choice, false, true)
	regular.cancel()
	web.cancel()
	regular.queue_free()
	web.queue_free()
	stage.queue_free()
	await process_frame
	await create_timer(0.6).timeout
	print("QA-040 preparation cases=", cases, " max_headless_prepare_us=", maximum_prepare_us, " failures=", failures)
	quit(1 if failures or cases != 58 else 0)
