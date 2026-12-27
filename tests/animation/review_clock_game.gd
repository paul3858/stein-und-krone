extends SceneTree
## Integration prüft echte Züge. FEN-Stellungen und Speicherpfade sind isoliert.

const Rules = preload("res://chess_rules.gd")
const History = preload("res://match_history.gd")
const Director = preload("res://cinematics/director.gd")
const Game = preload("res://game.gd")

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CLOCK REVIEW: " + label)

func _fen(placements: Dictionary, white: bool, rights := "-") -> String:
	var ranks: Array[String] = []
	for rank in range(7, -1, -1):
		var row := ""
		var empty := 0
		for file in range(8):
			var square: String = "abcdefgh"[file] + str(rank + 1)
			if placements.has(square):
				if empty > 0:
					row += str(empty)
					empty = 0
				row += str(placements[square])
			else:
				empty += 1
		if empty > 0:
			row += str(empty)
		ranks.append(row)
	return "%s %s %s - 0 1" % ["/".join(ranks), "w" if white else "b", rights]

func _mirror(placements: Dictionary) -> Dictionary:
	var result := {}
	for square: String in placements:
		var rank := 9 - int(square[1])
		var piece: String = placements[square]
		result[square[0] + str(rank)] = piece.to_lower() if piece == piece.to_upper() else piece.to_upper()
	return result

func _mirror_move(move: String) -> String:
	return move[0] + str(9 - int(move[1])) + move[2] + str(9 - int(move[3])) + move.substr(4)

func _set_position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _check_rest(game, label: String) -> void:
	_check(not game.playing and not game.hud.can_skip(), label + " Eingabe freigegeben")
	_check(game.pieces.size() == game.chess_position.board.size(), label + " Figurenanzahl")
	for square: Vector2i in game.chess_position.board:
		var model = game.pieces.get(square)
		_check(is_instance_valid(model), label + " Figur auf " + Rules.address(square))
		if not is_instance_valid(model):
			continue
		_check(model.symbol == game.chess_position.board[square], label + " Figurentyp " + Rules.address(square))
		_check(model.visible and model.position.is_equal_approx(game._world(square)) and
			model.scale.is_equal_approx(Vector3.ONE), label + " Ruhepose " + Rules.address(square))
	_check(game.camera_jolt.is_zero_approx() and is_zero_approx(game.camera_amount), label + " Kamera")
	_check(game.film_director == null and not game.film_camera_hidden and not game.hud.film_mode,
		label + " Film und Brettkamera restauriert")
	_check(game.skin.hall.active_room == null, label + " Kulisse zurückgesetzt")
	_check(game.hud.overview.entries.size() == 1, label + " genau ein Verlaufseintrag")

func _case(game, fen: String, notation: String, expected: bool, elapsed: float, label: String) -> void:
	cases += 1
	_set_position(game, fen)
	var move = game.chess_position.find_notation(notation)
	_check(move != null, label + " legal: " + notation)
	if move == null:
		return
	var reference = Rules.from_fen(fen)
	var attacker: String = reference.board[move.source]
	var victim: String = reference.board.get(move.capture, "")
	reference.play_notation(notation)
	# Bei einem Abzugsmatt kann eine andere Figur Schach geben.
	if reference.automatic_outcome().reason == Rules.EndReason.MATE:
		var checkers: Array[Vector2i] = reference.checking_pieces(reference.white_to_move)
		if not checkers.is_empty() and not checkers.has(move.target):
			attacker = reference.board.get(checkers[0], attacker)
	var kind := Director.classify(victim, move.promotion, move.rook_from != game.OUTSIDE,
		reference.automatic_outcome().reason == Rules.EndReason.MATE)
	game._submit(move)
	_check(game.playing, label + " Zug gestartet")
	_check((game.film_director != null) == expected, label + " Filmauswahl")
	var player: AudioStreamPlayer
	if expected:
		_check(game.hud.can_skip(), label + " sofort überspringbar")
		if is_instance_valid(game.film_director):
			var world = game.film_director.world
			_check(world.event == kind, label + " Szenentyp " + kind)
			_check(world.attacker == attacker.to_upper() and world.white == Rules.white(attacker),
				label + " Angreifer")
			_check(world.victim == victim.to_upper() and world.promotion == String(move.promotion).to_upper(),
				label + " Opfer und Umwandlung")
			_check(game.hud.film_mode, label + " Film-HUD")
			player = game.film_director.player
	if not game.playing or game.move_animation == null:
		return
	var tween: Tween = game.move_animation
	tween.pause()
	if elapsed >= 0.0:
		if elapsed > 0.0:
			tween.custom_step(elapsed)
		_check(game.playing, label + " vor Überspringen aktiv")
		if game.playing:
			game._skip_animation() if expected else game._finish_animation_immediately()
		if expected and is_instance_valid(player):
			_check(not player.playing, label + " Klang nach Skip beendet")
	else:
		tween.custom_step(30.0)
	_check(game.chess_position.position_key() == reference.position_key(), label + " Regelstellung")
	_check(game.chess_position.move_log == reference.move_log, label + " Zugprotokoll")
	_check(game.film_director == null, label + " Film freigegeben")
	_check_rest(game, label)
	# Ein zweiter Abbruch darf weder den Verlauf noch die Stellung verändern.
	game._finish_animation_immediately()
	_check(game.hud.overview.entries.size() == 1, label + " kein doppelter Abschluss")

func _run() -> void:
	root.size = Vector2i(1280, 800)
	Engine.max_fps = 120
	var directory := "res://.godot/" if OS.get_cmdline_user_args().has("--workspace-fixture") else "user://"
	var prefix := directory + "qa-clock-review-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Testpfad bereits vorhanden")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	var attackers := {"P": "e4d5", "N": "c3d5", "B": "c3f6", "R": "a3d3", "Q": "c3f6", "K": "c3d4"}
	for attacker: String in attackers:
		for victim: String in ["q", "r"]:
			var move: String = attackers[attacker]
			var placements := {"h8": "k", "a7": "p", "h2": "P"}
			if attacker != "K":
				placements["a1"] = "K"
			placements[move.substr(0, 2)] = attacker
			placements[move.substr(2, 2)] = victim
			for white: bool in [true, false]:
				var board: Dictionary = placements if white else _mirror(placements)
				var notation := move if white else _mirror_move(move)
				_case(game, _fen(board, white), notation, true, 1.5 if white else 4.0,
					"Schlag %s/%s/%s" % [attacker, victim, white])
				await process_frame
	var castles := "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R %s KQkq - 0 1"
	for move: String in ["e1g1", "e1c1", "e8g8", "e8c8"]:
		_case(game, castles % ("w" if move[1] == "1" else "b"), move, true, -1.0, "Rochade " + move)
		await process_frame
	for promotion: String in ["q", "r", "b", "n"]:
		_case(game, "4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8" + promotion, true, -1.0, "Umwandlung " + promotion)
		await process_frame
	_case(game, "1r2k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7b8q", true, 2.0, "Umwandlung mit Turmschlag")
	await process_frame
	_case(game, "7k/5P2/6K1/8/8/8/8/8 w - - 0 1", "f7f8q", true, -1.0, "Umwandlung mit Matt")
	await process_frame
	_case(game, "1r5k/P7/6K1/8/8/8/8/8 w - - 0 1", "a7b8q", true, 2.0, "Umwandlung mit Turmschlag und Matt")
	await process_frame
	# Der geschlagene Bauer steht bei en passant auf f5, das Zielfeld auf f6.
	_case(game, "8/5N2/8/R4pPk/5K2/8/2B5/4B3 w - f6 0 1", "g5f6", true, 3.0, "En passant mit Matt")
	await process_frame
	_case(game, "rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2", "d8h4", true, -1.0, "Matt")
	await process_frame
	for victim: String in ["r", "q"]:
		_case(game, "7k/6%s1/5KQ1/8/8/8/8/8 w - - 0 1" % victim, "g6g7", true, 3.0, "Matt mit Schlag " + victim)
		await process_frame
	_case(game, "4k3/8/8/8/8/8/4P3/4K3 w - - 0 1", "e2e4", false, -1.0, "Normalzug")
	await process_frame
	_case(game, "7k/p7/8/1p6/2P5/8/8/7K w - - 0 1", "c4b5", false, -1.0, "Normaler Schlag")
	await process_frame
	# Die echte Eingabe unterbricht sowohl sofort als auch während der Szene.
	var castle_fen := "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1"
	for elapsed: float in [0.0, 3.0]:
		_set_position(game, castle_fen)
		var reference = Rules.from_fen(castle_fen)
		reference.play_notation("e1g1")
		game._submit(game.chess_position.find_notation("e1g1"))
		game.move_animation.pause()
		if elapsed > 0.0:
			game.move_animation.custom_step(elapsed)
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = true
		game._input(key)
		_check(game.film_director == null and not game.playing, "Tastatur-Skip beendet Film")
		_check(game.chess_position.position_key() == reference.position_key() and game.chess_position.move_log == reference.move_log, "Tastatur-Skip Regelzustand")
		_check_rest(game, "Tastatur-Skip %s" % elapsed)
		await process_frame
	# Lichtoptionen gelten auch bei einer laufenden Sequenz.
	_set_position(game, castle_fen)
	game._submit(game.chess_position.find_notation("e1g1"))
	game.move_animation.pause()
	game.move_animation.custom_step(2.0)
	game._change_visual_preferences(false, true, false)
	_check(game.film_director == null and not game.playing, "Lichtwechsel beendet laufende Szene")
	_check_rest(game, "Lichtwechsel")
	_set_position(game, castle_fen)
	game._submit(game.chess_position.find_notation("e1g1"))
	_check(game.film_director != null, "Szene ohne intensive Lichter")
	if game.film_director != null:
		_check(not game.film_director.world.lights_enabled, "Leuchteffekte deaktiviert")
	game._finish_animation_immediately()
	_check_rest(game, "Licht aus")
	game._change_visual_preferences(false, true, true)
	# Zwei echte Rochaden ohne Neuladen prüfen die Freigabe und den Verlauf.
	_set_position(game, castle_fen)
	var castle_reference = Rules.from_fen(castle_fen)
	for notation: String in ["e1g1", "e8c8"]:
		castle_reference.play_notation(notation)
		game._submit(game.chess_position.find_notation(notation))
		_check(game.film_director != null, "Wiederholte Szene " + notation)
		game._finish_animation_immediately()
		await process_frame
	_check(game.chess_position.position_key() == castle_reference.position_key() and game.chess_position.move_log == castle_reference.move_log, "Wiederholte Szenen Regelzustand")
	_check(game.hud.overview.entries.size() == 2 and game.film_director == null and not game.playing, "Wiederholte Szenen Verlauf und Freigabe")
	game._change_visual_preferences(true, false, false)
	# Bei reduzierter Bewegung wird der kurze Standardpfad benutzt.
	_set_position(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1")
	var reduced_move = game.chess_position.find_notation("e1g1")
	game._submit(reduced_move)
	_check(game.film_director == null, "Reduzierte Bewegung ohne Film")
	game._finish_animation_immediately()
	_check_rest(game, "Reduzierte Bewegung")
	game._change_visual_preferences(false, true, true)
	await game._prepare_match_start(game._find_skin("stone"), true)
	_case(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1", true, -1.0, "Andere Welt")
	# Die geführten Szenarien bleiben auch mit Uhrwerk ohne Live-Match-Film.
	game.hud.front.selected_skin = "clockwork"
	for scenario: Array in [[2, "e1e8"], [3, "c3d5"], [4, "d3d5"], [5, "g7g8q"]]:
		game._load_scenario(scenario[0])
		var reference = Rules.from_fen(Game.SCENARIOS[scenario[0]].fen)
		_check(reference.play_notation(scenario[1]), "Demo-Referenz " + str(scenario[1]))
		var move = game.chess_position.find_notation(scenario[1])
		_check(move != null, "Demo-Zug " + str(scenario[1]))
		if move == null:
			continue
		game._submit(move)
		_check(game.film_director == null and not game.hud.film_mode, "Demo ohne Film " + str(scenario[1]))
		game._finish_animation_immediately()
		_check(game.chess_position.position_key() == reference.position_key() and not game.playing,
			"Demo-Regelstellung " + str(scenario[1]))
		await process_frame
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CLOCK GAME cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
