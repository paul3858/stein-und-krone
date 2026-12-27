extends SceneTree
## Vollständige lokale Partien mit echten Spielobjekten und isolierten Saves.

const Rules := preload("res://chess_rules.gd")
const Saves := preload("res://local_save.gd")

const GAMES := [
	["stone", "f2f3 e7e5 g2g4 d8h4"],
	["forest", "e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7"],
	["forge", "e2e4 e7e5 g1f3 b8c6 f1c4 d7d6 b1c3 c8g4 h2h3 g4h5 f3e5 h5d1 c4f7 e8e7 c3d5"],
	["clockwork", "e2e4 e7e5 g1f3 d7d6 d2d4 c8g4 d4e5 g4f3 d1f3 d6e5 f1c4 g8f6 f3b3 d8e7 b1c3 c7c6 c1g5 b7b5 c3b5 c6b5 c4b5 b8d7 e1c1 a8d8 d1d7 d8d7 h1d1 e7e6 b5d7 f6d7 b3b8 d7b8 d1d8"],
	["coral", "f2f3 e7e5 g2g4 d8h4"],
	["aurora", "e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7"],
]

var failures := 0
var plies := 0
var completed := 0
var films := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error("PLAY-041 " + label)

func _run() -> void:
	Engine.max_fps = 120
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/play041-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for fixture: Array in GAMES:
		var skin_id := String(fixture[0])
		var moves := String(fixture[1]).split(" ")
		# Erst die Zugfolge auf einer getrennten Regelposition validieren.
		var validation = Rules.from_fen()
		var valid := true
		for notation: String in moves:
			if not validation.play_notation(notation):
				check(false, skin_id + " ungültiger Testzug " + notation)
				valid = false
				break
		if not valid:
			continue
		check(validation.automatic_outcome().reason == Rules.EndReason.MATE, skin_id + " Testfolge endet matt")
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin_id), true)
		game.skin.finish_entrances()
		var reference = Rules.from_fen()
		for index in range(moves.size()):
			var notation: String = moves[index]
			var move = game.chess_position.find_notation(notation)
			var label := "%s %d %s" % [skin_id, index + 1, notation]
			check(move != null and reference.play_notation(notation), label + " legal")
			if move == null:
				break
			# Die Schlusszüge zweier Partien durchlaufen einen echten Film.
			var film := index == moves.size() - 1 and skin_id in ["stone", "clockwork"]
			if film:
				game._change_visual_preferences(false, true, true)
			game._submit(move)
			check(game.playing, label + " gestartet")
			if film:
				var deadline := Time.get_ticks_msec() + 30000
				while (not is_instance_valid(game.film_director) or not game.film_director.is_prepared) and Time.get_ticks_msec() < deadline:
					await process_frame
				var director = game.film_director
				check(is_instance_valid(director) and director.is_prepared, label + " Film vorbereitet")
				if is_instance_valid(director) and director.is_prepared:
					director.sample(0.61)
					films += 1
				game._skip_animation()
			else:
				game._finish_animation_immediately()
			check(not game.playing and game.film_director == null, label + " freigegeben")
			check(game.chess_position.position_key() == reference.position_key()
				and game.chess_position.move_log == reference.move_log, label + " Regelstand")
			check(game.pieces.size() == reference.board.size(), label + " Figurenanzahl")
			for square: Vector2i in reference.board:
				var piece = game.pieces.get(square)
				var mated_king: bool = (index == moves.size() - 1
					and square == reference.king_square(reference.white_to_move))
				# Der mattgesetzte König bleibt in der absichtlich geneigten Endpose.
				var placed: bool = is_instance_valid(piece) and (
					piece.position.distance_to(game._world(square)) < 0.35 if mated_king
					else piece.position.is_equal_approx(game._world(square)))
				check(placed and piece.symbol == reference.board[square], label + " " + Rules.address(square))
			if index == moves.size() / 2:
				var restored = Saves.restore(paths[0])
				check(restored != null and restored.position_key() == reference.position_key(), label + " Spielstand")
			plies += 1
			if index % 8 == 0:
				await process_frame
		check(game.chess_position.automatic_outcome().reason == Rules.EndReason.MATE, skin_id + " Matt")
		completed += 1
	game.skin.audio.stop_playback()
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.6).timeout
	print("PLAY-041 games=", completed, " plies=", plies, " films=", films, " failures=", failures)
	quit(1 if failures or completed != GAMES.size() or films != 2 else 0)
