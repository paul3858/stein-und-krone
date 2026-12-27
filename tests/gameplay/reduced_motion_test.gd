extends SceneTree
## Prüft das Umschalten auf reduzierte Bewegung während eines kurzen Zuges.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("REDUCED MOTION: " + message)

func _run() -> void:
	var prefix := "user://reduced-motion-test-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-audio.cfg", prefix + "-visual.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(false, "Testpfad bereits vorhanden")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.audio_settings_path = paths[1]
	game.visual_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	await game._prepare_match_start(game._find_skin("stone"), true)
	var move = game.chess_position.find_notation("e2e4")
	_check(move != null, "Startzug verfügbar")
	if move != null:
		game._submit(move)
		_check(game.playing and not game.hud.can_skip(), "Kurzer Zug läuft ohne Überspringen-Schaltfläche")
		game._skip_animation()
		_check(game.playing, "Kurze Animation lässt sich nicht über die normale Schaltfläche überspringen")
		game.hud._open_pause()
		game.hud._open_settings(game.hud.pause_settings)
		game.hud._select_settings_tab(1, false)
		game.hud.reduced_option.button_pressed = true
		_check(game.preferences.reduced_motion, "Einstellung übernommen")
		_check(not game.playing, "Laufende Animation endet beim Umschalten")
		_check(game.pieces.has(Vector2i(4, 3)) and not game.pieces.has(Vector2i(4, 1)),
			"Figur steht auf e4")
		_check(game.chess_position.board.get(Vector2i(4, 3)) == "P", "Spielzustand bleibt korrekt")
		_check(not game.hud.game_locked, "Partie ist nach Abschluss wieder freigegeben")
		game.hud._leave_settings()
		game.hud._close_modal(true)
		await create_timer(1.5).timeout
		_check(not game.playing and game.chess_position.move_log.size() == 1
			and game.pieces.has(Vector2i(4, 3)), "Kein zweiter Abschluss nach dem Fortsetzen")
		_check(game.hud.overview.entries.size() == 1, "Zug erscheint einmal im Verlauf")
		game._change_visual_preferences(false, true, true)
		var reply = game.chess_position.find_notation("e7e5")
		_check(reply != null, "Antwortzug verfügbar")
		if reply != null:
			game._submit(reply)
			game.move_animation.pause()
			game.move_animation.custom_step(0.7)
			_check(game.playing and not game.settle_move.is_valid() and game.finish_turn.is_valid(),
				"Seitenwechsel läuft nach dem Figurenzug")
			game.hud._open_pause()
			game.hud._open_settings(game.hud.pause_settings)
			game.hud._select_settings_tab(1, false)
			game.hud.reduced_option.button_pressed = true
			_check(not game.playing and not game.hud.game_locked, "Seitenwechsel endet beim Umschalten")
			_check(game.hud.overview.entries.size() == 2, "Antwortzug erscheint einmal im Verlauf")
			if game.playing:
				game.move_animation.kill()
				game.finish_turn.call()
			game.hud._leave_settings()
			game.hud._close_modal(true)
			game._change_visual_preferences(false, true, true)
		for notation: String in ["f1c4", "b8c6", "d1h5", "g8f6"]:
			var next = game.chess_position.find_notation(notation)
			_check(next != null, "Vorbereitungszug " + notation)
			if next == null:
				break
			game._submit(next)
			game._finish_animation_immediately()
		var mate = game.chess_position.find_notation("h5f7")
		_check(mate != null, "Mattzug verfügbar")
		if mate != null:
			game._submit(mate)
			_check(game.hud.can_skip(), "Lange Animation lässt sich überspringen")
			game._skip_animation()
			_check(not game.playing and game.finished, "Mattanimation endet einmalig")
			_check(game.hud.overview.entries.size() == 7, "Mattzug erscheint einmal im Verlauf")
	paused = false
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Testdatei entfernt")
	print("REDUCED MOTION TEST Fehler=", failures)
	quit(1 if failures > 0 else 0)
