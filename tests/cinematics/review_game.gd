extends SceneTree
## Independent real-match integration checks. All user data uses unique paths.

const Rules = preload("res://chess_rules.gd")
const Saves = preload("res://local_save.gd")
const History = preload("res://match_history.gd")

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CINEMATIC-028 game " + label)

func _position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	# A replaced position also needs a fresh move history, as in a real new game.
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _ui_valid(game, label: String) -> void:
	for button in game.hud.overview.move_buttons:
		_check(is_instance_valid(button), label + " history control remains valid")
		if is_instance_valid(button):
			_check(button.is_inside_tree() and not button.is_queued_for_deletion(), label + " history control attached")
			var parent: Node = button.get_parent()
			_check(parent != null and not parent.is_queued_for_deletion(), label + " history row not queued")

func _rest(game, reference, label: String) -> void:
	_check(not game.playing and game.film_director == null and not game.hud.can_skip(), label + " released")
	_check(not game.hud.film_mode, label + " HUD restored")
	_check(game.chess_position.position_key() == reference.position_key(), label + " rule position")
	_check(game.chess_position.move_log == reference.move_log, label + " move log")
	_check(game.pieces.size() == reference.board.size(), label + " piece count")
	for square: Vector2i in reference.board:
		var model = game.pieces.get(square)
		_check(is_instance_valid(model), label + " piece at " + Rules.address(square))
		if is_instance_valid(model):
			_check(model.symbol == reference.board[square] and model.visible and
				model.position.is_equal_approx(game._world(square)), label + " piece state " + Rules.address(square))
	_check(game.camera_jolt.is_zero_approx(), label + " camera shake reset")

func _case(game, fen: String, notation: String, event: String, mode: String) -> void:
	var label := "%s/%s/%s" % [game.current_skin.id, notation, mode]
	_position(game, fen)
	var reference = Rules.from_fen(fen)
	var move = game.chess_position.find_notation(notation)
	_check(move != null and reference.play_notation(notation), label + " legal reference")
	if move == null:
		return
	game._submit(move)
	_check(game.playing, label + " starts")
	if mode == "reduced":
		_check(game.film_director == null, label + " no film")
	else:
		_check(is_instance_valid(game.film_director) and game.film_director.active, label + " film active")
		if is_instance_valid(game.film_director) and game.film_director.world != null:
			_check(game.film_director.world.event == event, label + " correct event")
		_check(game.hud.can_skip(), label + " skippable")
		_check(game.hud.film_mode and not game._board_enabled(), label + " board locked during film")
	if game.move_animation == null:
		_check(false, label + " tween missing")
		return
	game.move_animation.pause()
	if mode == "finish":
		game.move_animation.custom_step(30.0)
	elif mode == "options":
		game.move_animation.custom_step(2.0)
		game._change_visual_preferences(false, false, false)
	elif mode == "reduced":
		game.move_animation.custom_step(2.0)
	else:
		if mode == "late":
			game.move_animation.custom_step(7.0)
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		game._input(key)
	_rest(game, reference, label)
	game._finish_animation_immediately()
	_rest(game, reference, label + " repeat cleanup")
	_ui_valid(game, label)
	cases += 1

func _sidebar(game, fen: String) -> void:
	await process_frame
	_check(game.hud.wide_overview, "wide sidebar layout")
	for open: bool in [true, false]:
		_position(game, fen)
		if game.hud.sidebar_open != open:
			game.hud._toggle_overview()
		await process_frame
		_ui_valid(game, "sidebar before position")
		game._submit(game.chess_position.find_notation("e1g1"))
		await process_frame
		await process_frame
		_check(game.hud.film_mode and not game.hud.overview.visible, "sidebar hidden during film")
		game._skip_animation()
		await process_frame
		await process_frame
		_check(game.hud.sidebar_open == open and game.hud.overview.visible == open,
			"sidebar preference restored " + str(open))

func _run() -> void:
	root.size = Vector2i(1280, 800)
	Engine.max_fps = 120
	# Keep test saves in the writable project cache, separate from player data.
	var prefix := "res://.godot/qa-cinematic-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(false, "test path exists")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var castle := "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1"
	var promo := "4k3/P7/8/8/8/8/7p/4K3 w - - 0 1"
	var rook := "4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1"
	var queen := "4k3/8/8/3q4/4P3/8/8/4K3 w - - 0 1"
	var mate := "rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2"
	for id: String in ["stone", "clockwork"]:
		game._change_visual_preferences(false, true, true)
		await game._prepare_match_start(game._find_skin(id), true)
		_case(game, castle, "e1g1", "castle", "early")
		_case(game, promo, "a7a8n", "promotion", "late")
		_case(game, rook, "e4d5", "capture_rook", "finish")
		_case(game, queen, "e4d5", "capture_queen", "options")
		game._change_visual_preferences(false, true, true)
		_case(game, mate, "d8h4", "mate", "early")
		_case(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R b KQkq - 0 1", "e8c8", "castle", "late")
		_case(game, "4k3/8/8/8/8/8/p7/4K3 b - - 0 1", "a2a1r", "promotion", "early")
		_case(game, "4k3/8/8/4p3/3R4/8/8/4K3 b - - 0 1", "e5d4", "capture_rook", "late")
		_case(game, "1r2k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7b8q", "promotion", "early")
		game._change_visual_preferences(true, false, false)
		_case(game, castle, "e1c1", "castle", "reduced")
		await process_frame
	# Start from the real initial position to verify replay of the saved move log.
	game._change_visual_preferences(false, true, true)
	_ui_valid(game, "before first stone restart")
	await game._prepare_match_start(game._find_skin("stone"), true)
	# The start sequence may still be animating untouched pieces.
	game.skin.finish_entrances()
	await _sidebar(game, castle)
	_ui_valid(game, "before restart")
	await game._prepare_match_start(game._find_skin("stone"), true)
	game.skin.finish_entrances()
	var ref = Rules.from_fen()
	for notation: String in ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "e1g1"]:
		var move = game.chess_position.find_notation(notation)
		_check(move != null and ref.play_notation(notation), "legal game " + notation)
		if move == null:
			break
		game._submit(move)
		game._finish_animation_immediately()
	_check(game._last_move_label() == "e1 - g1", "last move uses a browser-safe separator")
	_rest(game, ref, "saved castle")
	var saved = Saves.restore(paths[0])
	_check(saved != null and saved.position_key() == ref.position_key() and saved.move_log == ref.move_log,
		"save replay after skipping")
	if saved != null:
		# Switch away, then load the saved game using the normal resume path.
		await game._prepare_match_start(game._find_skin("clockwork"), true)
		_check(Saves.write(paths[0], saved, true, "stone", true) == OK, "restore saved fixture")
		var loaded := Saves.read(paths[0])
		game.match_position = loaded.get("position")
		game.match_skin_id = loaded.get("skin", "stone")
		game.match_first_white = loaded.get("first_player_white", true)
		await game._prepare_match_start(game._find_skin(game.match_skin_id), game.match_first_white, true)
		game.skin.finish_entrances()
		_check(game.current_skin.id == "stone" and game.hud.overview.entries.size() == ref.move_log.size(),
			"resume restores skin and history")
		_rest(game, ref, "resumed game")
	_position(game, castle)
	game._submit(game.chess_position.find_notation("e1g1"))
	_check(is_instance_valid(game.film_director), "film active before shutdown")
	game.move_animation.pause()
	game.move_animation.custom_step(3.0)
	await game._close_game()
	_check(game.film_director == null and not game.playing and not game.hud.film_mode,
		"shutdown closes film and restores HUD")
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CINEMATIC-028 game cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
