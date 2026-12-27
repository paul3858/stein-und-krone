extends SceneTree
## CIN-047 checks deterministic variation and live move/skip integration.
const Policy := preload("res://cinematics/film_variant_policy.gd")
const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Director := preload("res://cinematics/director.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 QA " + label)

func _policy() -> void:
	var keys := {}
	for skin: String in WORLDS:
		for event: String in EVENTS:
			for role: String in ROLES:
				var key := Policy.sequence_key(skin, event, role)
				_check(not keys.has(key) and key == Policy.sequence_key(skin, event, role.to_lower()), key + " key")
				keys[key] = true
				var variants := {}
				for occurrence in range(3):
					var v := Policy.variant_for(skin, event, role, occurrence)
					_check(v >= 0 and v < 3 and v == Policy.variant_for(skin, event, role, occurrence),
						key + " stable")
					variants[v] = true
					var base := Policy.duration(12.0, v, 1.0)
					_check(is_equal_approx(Policy.duration(12.0, v, 0.5), base * 2.0)
						and is_equal_approx(Policy.duration(12.0, v, 1.5), base / 1.5), key + " duration")
				_check(variants.size() == 3, key + " cycle")
				cases += 1
	_check(is_equal_approx(Policy.duration(12.0, 0, NAN), 12.0), "invalid speed")

func _move(game, fen: String, notation: String, victim: String, ep := false) -> void:
	var label: String = game.current_skin.id + "/" + notation
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()
	var expected = Rules.from_fen(fen)
	var move = game.chess_position.find_notation(notation)
	_check(move != null and expected.play_notation(notation), label + " legal")
	if move == null:
		return
	var source: Node3D = game.pieces.get(move.source)
	var target: Node3D = game.pieces.get(move.capture)
	var parent: Node = source.get_parent()
	var preview: Dictionary = game._film_preview_context(move)
	if victim in ["P", "N", "B"]:
		_check(preview.is_empty(), label + " ordinary capture has no film preview")
		game._submit(move)
		_check(not is_instance_valid(game.film_director), label + " ordinary capture has no film")
		game._finish_animation_immediately()
		_check(not game.playing and source.get_parent() == parent and game.pieces.get(move.target) == source,
			label + " ordinary capture completes")
		_check(game.chess_position.position_key() == expected.position_key() and
			game.chess_position.move_log == expected.move_log, label + " ordinary capture state")
		if ep:
			_check(not game.pieces.values().has(target), label + " en passant victim removed")
		cases += 1
		return
	_check(preview.get("victim", "") == victim, label + " preview capture")
	var variant: int = preview.get("film_variant", -1)
	var key := Policy.sequence_key(game.current_skin.id, String(preview.get("event", "")), "P")
	var count_before := int(game.film_occurrences.get(key, 0))
	game._film_preview_context(move)
	_check(int(game.film_occurrences.get(key, 0)) == count_before, label + " preview does not advance")
	game._submit(move)
	var director = game.film_director
	_check(is_instance_valid(director), label + " director")
	if not is_instance_valid(director):
		game._finish_animation_immediately()
		return
	var context: Dictionary = director.get("_context")
	_check(context.get("film_variant", -1) == variant and context.get("victim", "") == victim,
		label + " preview matches live")
	_check(is_equal_approx(float(context.get("film_speed", 0.0)), 1.25) and
		is_equal_approx(float(context.get("film_intensity", -1.0)), 0.35), label + " settings")
	var deadline := Time.get_ticks_msec() + 15000
	while is_instance_valid(director) and not director.is_prepared and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(is_instance_valid(director) and director.is_prepared, label + " prepared")
	if is_instance_valid(director) and director.is_prepared:
		var identities: Array = director.world.get("_identities")
		_check(identities.size() == 2 and identities[0].original_piece == source and
			identities[1].original_piece == target, label + " same originals")
		director.sample(0.55)
		director.sample(0.22)
		director.sample(0.55)
	game._skip_animation()
	_check(not game.playing and game.film_director == null and source.get_parent() == parent,
		label + " skip restores")
	if game.playing:
		game._finish_animation_immediately()
	_check(game.chess_position.position_key() == expected.position_key() and
		game.chess_position.move_log == expected.move_log, label + " rule state")
	_check(game.pieces.get(move.target) == source, label + " lead destination")
	if ep:
		_check(not game.pieces.values().has(target), label + " en passant victim removed")
	cases += 1

func _run() -> void:
	_policy()
	Engine.max_fps = 120
	var prefix := "res://.godot/cin047-game-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for skin: String in WORLDS:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game._change_visual_preferences(false, true, true)
		game._change_film_preferences(1.25, 0.35)
		game.film_occurrences.clear()
		await _move(game, "4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1", "e4d5", "P")
		if skin == "clockwork":
			await _move(game, "4k3/8/8/3n4/4P3/8/8/4K3 w - - 0 1", "e4d5", "N")
			await _move(game, "4k3/8/8/3b4/4P3/8/8/4K3 w - - 0 1", "e4d5", "B")
			await _move(game, "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2", "e5d6", "P", true)
			await _move(game, "4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1", "e4d5", "R")
			await _move(game, "4k3/8/8/3q4/4P3/8/8/4K3 w - - 0 1", "e4d5", "Q")
	game.queue_free()
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CIN-047 QA policy/game cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
