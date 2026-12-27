extends SceneTree
## Prüft die projizierten Figurenhüllen der Filmkamera in drei Fensterformaten.

const Rules = preload("res://chess_rules.gd")
const History = preload("res://match_history.gd")
var failures := 0
var frames := 0
var points := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 15:
			push_error("CLOCK CAMERA REVIEW: " + label)

func _project_model(camera: Camera3D, model: Node3D, area: Rect2, label: String) -> void:
	if not is_instance_valid(model) or not model.visible:
		return
	for child: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var bounds := mesh.get_aabb()
		var needs_vertex_check := false
		for corner in range(8):
			var point: Vector3 = mesh.global_transform * bounds.get_endpoint(corner)
			# Die Szenen versenken Figuren und Teile bei der Auflösung absichtlich.
			if point.y < 0.12:
				continue
			var pixel := camera.unproject_position(point)
			points += 1
			if camera.is_position_behind(point) or not pixel.is_finite() or not area.has_point(pixel):
				needs_vertex_check = true
		# Eine gedrehte AABB kann über die tatsächliche Oberfläche hinausreichen.
		if not needs_vertex_check:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var arrays := mesh.mesh.surface_get_arrays(surface)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				var point: Vector3 = mesh.global_transform * vertex
				if point.y < 0.12:
					continue
				var pixel := camera.unproject_position(point)
				_check(not camera.is_position_behind(point) and pixel.is_finite() and area.has_point(pixel),
					"%s %s Bildschirm %s Bereich %s" % [label, mesh.name, pixel, area])

func _case(game, fen: String, notation: String, label: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()
	var move = game.chess_position.find_notation(notation)
	_check(move != null, label + " legal")
	if move == null:
		return
	var mask: int = game.camera.cull_mask
	game._submit(move)
	var director = game.film_director
	_check(is_instance_valid(director), label + " Film")
	if not is_instance_valid(director):
		game._finish_animation_immediately()
		return
	game.move_animation.pause()
	var camera: Camera3D = director.world.camera
	var area := Rect2(Vector2.ZERO, Vector2(director.viewport.size)).grow(2.0)
	for step in range(83):
		var progress := float(step) / 82.0
		director.sample(progress)
		frames += 1
		# Während der Ein- und Ausblendung ist ein Teil des Bildes verdeckt.
		if director.reveal < 0.999:
			continue
		for actor: Dictionary in director.world.actors:
			_project_model(camera, actor.root, area, "%s p=%.3f %s" % [label, progress, actor.kind])
	game._finish_animation_immediately()
	_check(game.film_director == null and not game.film_camera_hidden and game.camera.cull_mask == mask,
		label + " Brettkamera zurückgesetzt")

func _run() -> void:
	var directory := "res://.godot/" if OS.get_cmdline_user_args().has("--workspace-fixture") else "user://"
	var prefix := directory + "qa-clock-camera-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]:
		root.size = size
		await process_frame
		await process_frame
		await process_frame
		_case(game, "7k/8/8/8/3q4/8/2N5/K7 w - - 0 1", "c2d4", "Dame " + str(size))
		_case(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1", "Rochade " + str(size))
		_case(game, "8/5N2/8/R4pPk/5K2/8/2B5/4B3 w - f6 0 1", "g5f6", "En passant Matt " + str(size))
		_case(game, "1r5k/P7/6K1/8/8/8/8/8 w - - 0 1", "a7b8q", "Umwandlung Matt " + str(size))
		await process_frame
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CLOCK CAMERA frames=", frames, " points=", points, " failures=", failures)
	quit(1 if failures else 0)
