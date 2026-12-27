extends SceneTree
## Prüft echte Figurentransforms und die Partieübergabe bei normalen Zügen.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const SYMBOLS := ["P", "N", "B", "R", "Q", "K", "p", "n", "b", "r", "q", "k"]

var failures := 0
var poses := 0
var moves := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("QA-040 moves " + label)

func position_for(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func parts(piece: Node3D) -> Dictionary:
	var state := {}
	for node: Node in piece.find_children("*", "Node3D", true, false):
		var part := node as Node3D
		state[part] = [part.transform, part.visible]
	return state

func check_parts(state: Dictionary, label: String) -> void:
	for part: Node3D in state:
		if not is_instance_valid(part):
			check(false, label + " missing part")
			continue
		var saved: Array = state[part]
		check(part.transform.is_equal_approx(saved[0]) and part.visible == saved[1], label + " " + str(part.name))

func _run() -> void:
	Engine.max_fps = 120
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/qa040-moves-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game._change_visual_preferences(false, true, true)
		var origin := Vector3(-1.0, 0.015, 1.0)
		var goal := Vector3(1.0, 0.015, 1.0)
		for symbol: String in SYMBOLS:
			var piece = game.stage.make_piece(symbol)
			game.piece_group.add_child(piece)
			for striking: bool in [false, true]:
				for gentle: bool in [false, true]:
					var label := "%s/%s/strike=%s/gentle=%s" % [skin, symbol, striking, gentle]
					piece.scale = Vector3.ONE
					game.skin.rest_piece(piece, symbol, origin)
					game.skin.move_piece(piece, symbol, origin, goal, 0.29, 0.63, striking, symbol.to_upper() == "N", gentle)
					var first: Transform3D = piece.transform
					var gesture: float = piece.gesture
					var first_parts := parts(piece)
					game.skin.move_piece(piece, symbol, origin, goal, 0.51, 0.63, striking, symbol.to_upper() == "N", gentle)
					game.skin.move_piece(piece, symbol, origin, goal, 0.29, 0.63, striking, symbol.to_upper() == "N", gentle)
					check(first.is_equal_approx(piece.transform) and is_equal_approx(gesture, piece.gesture), label + " repeat")
					check_parts(first_parts, label + " reverse seek")
					check(piece.position.is_finite() and piece.basis.is_finite(), label + " finite")
					if gentle:
						check(is_zero_approx(piece.position.y - origin.y), label + " reduced lift")
					game.skin.move_piece(piece, symbol, origin, goal, 0.63, 0.63, striking, symbol.to_upper() == "N", gentle)
					check(piece.position.distance_to(goal) < 0.07, label + " contact")
					game.skin.contact_pose(piece, 0.3, gentle, Vector3.RIGHT)
					var contact_pose: Transform3D = piece.transform
					game.skin.move_piece(piece, symbol, origin, goal, 0.63, 0.63, striking, symbol.to_upper() == "N", gentle)
					game.skin.contact_pose(piece, 0.3, gentle, Vector3.RIGHT)
					check(contact_pose.is_equal_approx(piece.transform), label + " repeat contact")
					piece.scale = Vector3(1.11, 0.89, 1.11)
					game.skin.rest_piece(piece, symbol, goal)
					check(piece.position.is_equal_approx(goal) and piece.scale.is_equal_approx(Vector3.ONE)
						and is_zero_approx(float(piece.gesture)), label + " reset")
					var drop := origin.lerp(goal, 0.35) + Vector3.UP * 0.30
					game.skin.place_from_drag(piece, drop, goal, Vector3.RIGHT, 0.0, 0.40, striking, gentle, 0.2)
					check(piece.position.is_equal_approx(drop), label + " drag start")
					game.skin.place_from_drag(piece, drop, goal, Vector3.RIGHT, 0.40, 0.40, striking, gentle, 0.2)
					check(piece.position.is_equal_approx(goal), label + " drag contact")
					poses += 1
			piece.free()
		# Exercise the actual game coordinator with a quiet move, a knight, a
		# normal pawn capture, a valid drop and reduced-motion input.
		for fixture: Array in [
			["start", "e2e4", false, false], ["start", "g1f3", false, false],
			["4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1", "e4d5", false, false],
			["start", "e2e4", true, false], ["start", "e2e4", true, true]]:
			var label := "%s/%s/drop=%s/reduced=%s" % [skin, fixture[1], fixture[2], fixture[3]]
			game._change_visual_preferences(bool(fixture[3]), false, false)
			if fixture[0] == "start":
				position_for(game, Rules.START)
			else:
				position_for(game, fixture[0])
			var move = game.chess_position.find_notation(fixture[1])
			check(move != null, label + " legal")
			if move == null:
				continue
			var original: Node3D = game.pieces[move.source]
			var drop := Vector3.INF
			if fixture[2]:
				drop = original.position.lerp(game._world(move.target), 0.45) + Vector3.UP * 0.25
				original.position = drop
			game._submit(move, drop)
			check(game.playing and game.move_animation != null, label + " animation")
			if game.move_animation != null:
				game.move_animation.pause()
				game.move_animation.custom_step(0.10)
			game._finish_animation_immediately()
			check(not game.playing and game.pieces.get(move.target) == original and not game.pieces.has(move.source),
				label + " settled original")
			check(original.position.is_equal_approx(game._world(move.target)) and is_zero_approx(float(original.gesture)),
				label + " settled transform")
			check(game.chess_position.move_log.size() == 1, label + " single move")
			moves += 1
		# An invalid drop returns the same piece without committing a move.
		position_for(game, Rules.START)
		var source := Rules.parse_address("e2")
		var pawn: Node3D = game.pieces[source]
		var home: Vector3 = game._world(source)
		pawn.position = home + Vector3(0.3, 0.3, 0.2)
		game._return_drag(pawn, source)
		if game.drag_return != null:
			game.drag_return.pause()
			game.drag_return.custom_step(0.06)
		game._finish_drag_return()
		check(pawn.position.is_equal_approx(home) and game.chess_position.move_log.is_empty(), skin + " invalid drop")
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.6).timeout
	print("QA-040 move poses=", poses, " match_cases=", moves, " failures=", failures)
	quit(1 if failures or poses != 480 or moves != 50 else 0)
