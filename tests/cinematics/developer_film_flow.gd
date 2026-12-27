extends SceneTree
## Isolated live-match regression for the film handoff and interruption paths.

const Rules = preload("res://chess_rules.gd")
const History = preload("res://match_history.gd")
const Director = preload("res://cinematics/director.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CINEMATIC FLOW: " + label)

func _position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _rest(game, reference, label: String) -> void:
	_check(not game.playing and game.film_director == null and not game.hud.can_skip(), label + " beendet")
	_check(not game.hud.film_mode and game.skin.audio.ambience_requested, label + " Darstellung/Ton restauriert")
	_check(game.chess_position.position_key() == reference.position_key(), label + " Stellung")
	_check(game.chess_position.move_log == reference.move_log, label + " Protokoll")
	_check(game.hud.overview.entries.size() == 1, label + " genau ein Eintrag")
	_check(game.pieces.size() == reference.board.size(), label + " Figurenanzahl")
	for square: Vector2i in reference.board:
		var piece = game.pieces.get(square)
		_check(is_instance_valid(piece), label + " Figur " + Rules.address(square))
		if is_instance_valid(piece):
			_check(piece.symbol == reference.board[square] and piece.visible
				and piece.position.is_equal_approx(game._world(square))
				and piece.scale.is_equal_approx(Vector3.ONE), label + " Ruhepose " + Rules.address(square))

func _run() -> void:
	var prefix := "user://film-flow-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-save.cfg", prefix + "-sound.cfg", prefix + "-visual.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.audio_settings_path = paths[1]
	game.visual_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game.preferences.reduced_motion = true
	await game._prepare_match_start(game._find_skin("stone"), true)
	game._change_visual_preferences(false, true, true)
	var cases := [
		["r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1", "castle"],
		["4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8q", "promotion"],
		["4k3/8/8/8/3r4/2B5/8/4K3 w - - 0 1", "c3d4", "capture_rook"],
		["4k3/8/8/8/3q4/2B5/8/4K3 w - - 0 1", "c3d4", "capture_queen"],
		["rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2", "d8h4", "mate"],
	]
	for test: Array in cases:
		_position(game, test[0])
		var reference = Rules.from_fen(test[0])
		_check(reference.play_notation(test[1]), "Referenzzug " + test[1])
		var move = game.chess_position.find_notation(test[1])
		_check(move != null, "Legal " + test[1])
		if move == null:
			continue
		var sidebar: bool = game.hud.sidebar_open
		var camera_mask: int = game.camera.cull_mask
		game._submit(move)
		_check(is_instance_valid(game.film_director), test[2] + " Film gestartet")
		if not is_instance_valid(game.film_director):
			game._finish_animation_immediately()
			continue
		_check(game.film_director.world.get_parent() == game.film_director.viewport
			and game.film_director.viewport.own_world_3d, test[2] + " getrennte Welt")
		_check(game.hud.film_mode and game.hud.can_skip() and not game.skin.audio.ambience_requested,
			test[2] + " HUD und Umgebung")
		# Room preparation may be asynchronous. Sample the actual variant's
		# duration only after the director has received its prepared room.
		for frame in range(600):
			if not is_instance_valid(game.film_director) or game.film_director.is_prepared:
				break
			await process_frame
		_check(is_instance_valid(game.film_director) and game.film_director.is_prepared, test[2] + " Film bereit")
		if not is_instance_valid(game.film_director):
			continue
		var film_seconds: float = game.film_director._duration
		var tween: Tween = game.move_animation
		tween.pause()
		tween.custom_step(0.55 * film_seconds)
		_check(game.film_director.reveal > 0.999 and game.hud.overview.entries.size() == 1,
			test[2] + " Filmmitte und Verlauf")
		_check(game.camera.cull_mask == 0 and game.film_camera_hidden, test[2] + " Brettkamera ausgeblendet")
		if test[2] == "castle":
			tween.custom_step(0.39 * film_seconds)
			_check(game.camera.cull_mask == camera_mask and not game.film_camera_hidden,
				"Rückblende stellt Kameramaske wieder her")
		if test[2] == "promotion":
			game._change_visual_preferences(true, true, true)
			game._change_visual_preferences(false, true, true)
		else:
			game._skip_animation()
		_rest(game, reference, test[2])
		_check(game.camera.cull_mask == camera_mask and not game.film_camera_hidden, test[2] + " Kameramaske restauriert")
		_check(game.hud.sidebar_open == sidebar, test[2] + " Seitenleiste bewahrt")
		game._finish_animation_immediately()
		_check(game.hud.overview.entries.size() == 1, test[2] + " Abschluss einmalig")
		await process_frame
	_position(game, "4k3/8/8/8/8/8/4P3/4K3 w - - 0 1")
	game._submit(game.chess_position.find_notation("e2e4"))
	_check(game.film_director == null, "Normalzug ohne Film")
	game._finish_animation_immediately()
	game._change_visual_preferences(true, false, false)
	_position(game, cases[0][0])
	game._submit(game.chess_position.find_notation("e1g1"))
	_check(game.film_director == null, "Reduzierte Bewegung ohne Film")
	game._finish_animation_immediately()
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CINEMATIC FLOW failures=", failures)
	quit(1 if failures else 0)
