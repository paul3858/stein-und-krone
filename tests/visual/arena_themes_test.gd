extends SceneTree
## Prüft die fünf neuen Spielwelten mit getrenntem Spielstand.
## Optional mit Grafik und -- --capture=res://.godot/arena-captures
## sowie --benchmark für Bildzeiten und Zeichenaufrufe ausführen.

const PACKS := ["coral", "astral", "porcelain", "jade", "aurora"]
const CAMERA = preload("res://stone_camera.gd")
var failures := 0
var capture_dir := ""
var benchmark := false
var motion_frames := false
var full_quality := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.trim_prefix("--capture=")
		elif arg == "--benchmark":
			benchmark = true
		elif arg == "--motion-frames":
			motion_frames = true
		elif arg == "--full-quality":
			full_quality = true
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("ARENA TEST: " + label)

func _run() -> void:
	var graphical := DisplayServer.get_name() != "headless"
	_check_dressings()
	if not capture_dir.is_empty() and graphical:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(capture_dir))
	if benchmark and graphical:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var prefix := "user://qa-arenas-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		_check(not FileAccess.file_exists(path), "Isolierter Testpfad bereits vorhanden")
	if failures > 0:
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for id: String in PACKS:
		var pack = game._find_skin(id)
		_check(pack != null and pack.id == id, id + " vorhanden")
		if pack == null:
			continue
		var start := Time.get_ticks_msec()
		game._prepare_match_start(pack, true)
		var deadline := Time.get_ticks_msec() + 90000
		while game.starting_match or game.skin == null or game.skin.hall.rooms.size() < 4:
			if Time.get_ticks_msec() >= deadline:
				break
			await process_frame
		_check(not game.starting_match and game.current_skin.id == id, id + " Partie geladen")
		if game.skin == null or game.current_skin.id != id:
			continue
		_check(game.pieces.size() == 32, id + " Brett vollständig")
		_check(game.skin.hall.rooms.size() == 4, id + " alle Nahaufnahmen geladen")
		_check(game.skin.hall.base != null and game.skin.hall.base.is_inside_tree(), id + " Arena geladen")
		print("ARENA ", id, " Aufbau inklusive Räume ms=", Time.get_ticks_msec() - start)
		if graphical:
			if full_quality:
				game.skin.hall.set_background_quality_auto(false)
			if game.hud.wide_overview and game.hud.sidebar_open:
				game.hud._close_overview()
			await create_timer(0.7).timeout
			for i in 12:
				await RenderingServer.frame_post_draw
			if not capture_dir.is_empty():
				var image := root.get_texture().get_image()
				_check(image.save_png(capture_dir.path_join(id + ".png")) == OK, id + " Bild gespeichert")
				if motion_frames:
					await create_timer(1.2).timeout
					await RenderingServer.frame_post_draw
					var later := root.get_texture().get_image()
					_check(later.save_png(capture_dir.path_join(id + "-later.png")) == OK,
						id + " Bewegungsbild gespeichert")
			if benchmark:
				await _measure(id, game.skin.hall)
		await _check_world_life(game.skin.hall, id)
		_check_room_settings(game.skin.hall, id)
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Testdatei entfernt")
	print("ARENA THEMES TEST Fehler=", failures)
	quit(1 if failures > 0 else 0)

func _check_world_life(hall, id: String) -> void:
	var moving := hall.base.get_node_or_null("Weltbewegung") as Node3D
	_check(moving != null, id + " bewegte Themendetails vorhanden")
	if moving == null:
		return
	hall.set_motion(false)
	var before := _world_transforms(moving)
	var petals := _world_multimeshes(moving)
	await create_timer(0.35).timeout
	_check(_world_changed(before), id + " räumliche Animation läuft")
	if id == "coral" and DisplayServer.get_name() != "headless":
		_check(not petals.is_empty() and _world_changed(petals), id + " Polypen öffnen sich")
	hall.set_motion(true)
	await process_frame
	var still := _world_transforms(moving)
	var still_petals := _world_multimeshes(moving)
	await create_timer(0.35).timeout
	_check(not _world_changed(still), id + " reduzierte Bewegung hält Animation an")
	if DisplayServer.get_name() != "headless":
		_check(not _world_changed(still_petals), id + " reduzierte Bewegung hält Instanzen an")
	var bloom: StandardMaterial3D = hall.base.world_bloom
	_check(bloom != null, id + " Lichtmaterial vorhanden")
	if bloom != null:
		hall.set_bright(true)
		var bright := bloom.emission_energy_multiplier
		hall.set_bright(false)
		_check(bloom.emission_energy_multiplier < bright, id + " Licht lässt sich dämpfen")
	hall.set_motion(false)
	var dimmed := _world_transforms(moving)
	await create_timer(0.35).timeout
	_check(_world_changed(dimmed), id + " Bewegung bleibt bei gedämpftem Licht aktiv")
	hall.set_bright(true)
	hall.set_motion(false)

func _world_transforms(parent: Node3D) -> Dictionary:
	var transforms := {}
	for node: Node3D in parent.find_children("*", "Node3D", true, false):
		if not node is MultiMeshInstance3D:
			transforms[node] = node.transform
	return transforms

func _world_multimeshes(parent: Node3D) -> Dictionary:
	var transforms := {}
	for node: MultiMeshInstance3D in parent.find_children("*", "MultiMeshInstance3D", true, false):
		if node.multimesh != null and node.multimesh.instance_count > 0:
			transforms[node] = node.multimesh.get_instance_transform(0)
	return transforms

func _world_changed(before: Dictionary) -> bool:
	for node: Node3D in before:
		if not is_instance_valid(node):
			continue
		var current := node.transform
		if node is MultiMeshInstance3D:
			current = (node as MultiMeshInstance3D).multimesh.get_instance_transform(0)
		if not current.is_equal_approx(before[node]):
			return true
	return false

func _check_room_settings(hall, id: String) -> void:
	hall.set_motion(true)
	hall.set_bright(false)
	_check(not hall.base.motion_allowed, id + " reduzierte Bewegung")
	_check(not hall.base.atmosphere_on, id + " gedämpftes Licht")
	var background: Array[Node3D] = []
	for event: int in [CAMERA.Event.ROOK_CAPTURE, CAMERA.Event.PROMOTION,
			CAMERA.Event.QUEEN_CAPTURE, CAMERA.Event.MATE]:
		hall.begin(Vector3.ZERO, 0.0, background, event)
		hall.present(1.0, Vector3.ZERO, 0.5, false)
		_check(hall.shot_origin.visible and hall.rooms[event].visible,
			"%s Nahaufnahme %s sichtbar" % [id, event])
	hall.reset()
	hall.set_motion(false)
	hall.set_bright(true)

func _check_dressings() -> void:
	for id: String in PACKS:
		var path := "res://arena_models/%s.glb" % id
		var scene := load(path) as PackedScene
		_check(scene != null, id + " 3D-Modell geladen")
		if scene == null:
			continue
		var model := scene.instantiate() as Node3D
		_check(model != null, id + " 3D-Modell ist räumlich")
		if model == null:
			continue
		root.add_child(model)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var bounds := AABB()
		var surfaces := 0
		for node: MeshInstance3D in meshes:
			if node.mesh == null:
				continue
			var box: AABB = node.global_transform * node.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			surfaces += node.mesh.get_surface_count()
		_check(not meshes.is_empty() and bounds.size.y > 0.5, id + " 3D-Geometrie vorhanden")
		_check(surfaces > 0 and surfaces <= 4, id + " Materialgruppen gebündelt")
		_check(bounds.size.length() < 7.0, id + " Modell bleibt im vorgesehenen Bereich")
		print("ARENA MODELL ", id, " Größe=", bounds.size, " Materialgruppen=", surfaces)
		model.free()

func _measure(id: String, hall) -> void:
	var rid := root.get_viewport_rid()
	for i in 45:
		await RenderingServer.frame_post_draw
	var reduced_at_start: bool = hall.background_quality.reduced
	var times: Array[float] = []
	var draws: Array[int] = []
	var gpu: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in 90:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(float(now - previous) / 1000.0)
		previous = now
		draws.append(RenderingServer.viewport_get_render_info(rid,
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	times.sort()
	draws.sort()
	gpu.sort()
	print("ARENA BENCH ", id, " renderer=", RenderingServer.get_current_rendering_method(),
		" gpu=", RenderingServer.get_video_adapter_name(), " size=", root.size,
		" background_auto=", hall.background_quality.enabled,
		" background_reduced_start/end=", reduced_at_start, "/", hall.background_quality.reduced,
		" warmup=45 samples=90 vsync=off fps_limit=0 frame_p50_ms=", times[44],
		" frame_p95_ms=", times[85], " gpu_p50_ms=", gpu[44], " draws_p50=", draws[44])
