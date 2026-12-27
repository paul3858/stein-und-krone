extends SceneTree
## Graphical integration check with controlled low and high frame rates.

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("BACKGROUND RENDER: " + message)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This test requires a graphical renderer")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 90
	var prefix := "user://qa-background-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		_check(not FileAccess.file_exists(path), "Test file already exists")
	if failures:
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for id: String in ["coral", "forest"]:
		await game._prepare_match_start(game._find_skin(id), true)
		var deadline := Time.get_ticks_msec() + 90000
		while game.starting_match or game.skin == null or game.skin.hall.rooms.size() < 4:
			if Time.get_ticks_msec() > deadline:
				_check(false, id + " timed out")
				break
			await process_frame
		if failures:
			break
		var hall = game.skin.hall
		var position: String = game.chess_position.position_key()
		var piece_ids := {}
		for square: Vector2i in game.pieces:
			piece_ids[square] = game.pieces[square].get_instance_id()
		Engine.max_fps = 20
		await create_timer(5.0).timeout
		_check(hall.background_quality.reduced, id + " did not reduce")
		if id == "coral":
			_check(not hall.base.floor_projection.visible, "Coral projection remained visible")
		_check(game.chess_position.position_key() == position, id + " changed rules state")
		_check(game.pieces.size() == piece_ids.size(), id + " changed piece count")
		for square: Vector2i in piece_ids:
			_check(game.pieces.has(square) and game.pieces[square].get_instance_id() == piece_ids[square]
				and game.pieces[square].visible, id + " changed a piece")
		Engine.max_fps = 90
		await create_timer(11.0).timeout
		_check(not hall.background_quality.reduced, id + " did not restore")
		if id == "coral":
			_check(hall.base.floor_projection.visible, "Coral projection did not restore")
		print("BACKGROUND RENDER ", id, " reduced/restored checked")
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("BACKGROUND RENDER TEST Fehler=", failures)
	quit(1 if failures else 0)
