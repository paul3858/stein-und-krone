extends SceneTree
## FIX-037. One promotion preview after turn preparation, with input and cleanup.

const Game := preload("res://game.gd")
const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const FEN := "5K2/6P1/5k2/8/4Q3/8/8/6R1 w - - 0 1"
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FIX-037 turn " + label)

func _run() -> void:
	var probe := Game.new()
	for fixture: Array in [
		[Rules.START, ""], [FEN, "g7g8q"],
		["4k3/8/8/8/8/8/p7/4K3 b - - 0 1", "a2a1q"],
		["4kbr1/6P1/8/8/8/8/8/4K3 w - - 0 1", "g7f8q"],
		["5brk/6P1/8/8/8/8/8/6K1 w - - 0 1", ""]]:
		probe.chess_position = Rules.from_fen(fixture[0])
		var move := probe._promotion_preview_move()
		check((move.notation() if move != null else "") == fixture[1], "legal selector " + fixture[0])
	probe.free()
	if DisplayServer.get_name() == "headless":
		print("FIX-037 turn headless failures=", failures)
		quit(1 if failures else 0)
		return
	root.size = Vector2i(1280, 800)
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/fix037-turn-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(true, false, false)
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	game.chess_position = Rules.from_fen(FEN)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()
	var service = game.film_preparation
	check(is_instance_valid(service) and not String(service._key).is_empty(), "turn requests one room")
	check(not is_instance_valid(game.film_alternative_preparation), "no alternative on turn")
	if not is_instance_valid(service):
		quit(1)
		return
	var serial: int = service._serial
	var key: String = service._key
	game._select_piece(Rules.parse_address("g7"))
	check(game.film_preparation == service and service._serial == serial and service._key == key,
		"matching click reuses request")
	game._choose_target(Rules.parse_address("g8"))
	check(game.film_preparation == service and service._serial == serial, "dialog reuses primary")
	game._handle_action("cancel_promotion")
	check(String(service._key).is_empty() and not is_instance_valid(game.film_alternative_preparation), "dialog cancel")
	game._prepare_turn()
	check(not String(service._key).is_empty(), "turn requests again after cancel")
	game._select_piece(Rules.parse_address("f8"))
	check(game._automatic_preview_source == Rules.NONE and service._serial > serial, "other selection cancels")
	game._clear_selection()
	game._prepare_turn()
	game._change_visual_preferences(true, false, false)
	check(String(service._key).is_empty(), "reduced motion cancels")
	game._change_visual_preferences(false, true, true)
	check(not String(service._key).is_empty(), "reenable prepares")
	game._select_piece(Rules.parse_address("g7"))
	game._choose_target(Rules.parse_address("g8"))
	game._promote("n")
	check(not game.chess_position.white_to_move and game.playing, "chosen move commits")
	game._finish_animation_immediately()
	check(game.finished and String(service._key).is_empty(), "finished turn has no preview")
	game._show_menu()
	check(String(service._key).is_empty(), "menu cancels")
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("FIX-037 turn graphics failures=", failures)
	quit(1 if failures else 0)
