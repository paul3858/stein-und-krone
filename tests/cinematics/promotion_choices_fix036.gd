extends SceneTree
## FIX-036: Graphical integration of promotion choices, warm reuse and cleanup.
const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Preparation := preload("res://cinematics/film_preparation.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FIX-036 GPU " + label)

func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("FIX-036 GPU requires a graphical renderer")
		quit(2)
		return
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/fix036-gpu-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(true, false, false)
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	for fixture: Array in [
		["4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8n", "n", "ready"],
		["r6k/1P3K2/6B1/8/8/8/8/8 w - - 0 1", "b7a8r", "r", "ready"],
		["5K2/6P1/5k2/8/4Q3/8/8/6R1 w - - 0 1", "g7g8n", "n", "ready"],
		["5K2/6P1/5k2/8/4Q3/8/8/6R1 w - - 0 1", "g7g8n", "n", "fast"],
		["5K2/6P1/5k2/8/4Q3/8/8/6R1 w - - 0 1", "g7g8n", "n", "cancel"]]:
		game.chess_position = Rules.from_fen(fixture[0])
		game.match_result = ""
		game._show_position(null, false)
		var entries: Array[History.Entry] = []
		game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
		game._prepare_turn()
		var move = game.chess_position.find_notation(fixture[1])
		var position_before: String = game.chess_position.position_key()
		game._select_piece(move.source)
		game._choose_target(move.target)
		var deadline := Time.get_ticks_msec() + 20000
		if fixture[3] != "fast":
			while Time.get_ticks_msec() < deadline and (not is_instance_valid(game.film_preparation)
					or game.film_preparation._cached.is_empty()
					or (is_instance_valid(game.film_alternative_preparation) and game.film_alternative_preparation._cached.is_empty())):
				await RenderingServer.frame_post_draw
		var primary = game.film_preparation
		var alt = game.film_alternative_preparation
		var context: Dictionary = game._film_preview_context(move)
		var key := Preparation.context_key(context, Vector2i(root.get_visible_rect().size), int(root.msaa_3d), int(root.screen_space_aa))
		var matching = primary if primary._key == key else alt
		check(is_instance_valid(matching) and matching._key == key, fixture[1] + " matching service")
		check(is_instance_valid(alt) == (fixture[1] != "a7a8n"), fixture[1] + " alternative only if needed")
		var warm = matching._cached.get("viewport") if is_instance_valid(matching) else null
		if fixture[3] == "cancel":
			game._handle_action("cancel_promotion")
			await process_frame
			await process_frame
			check(primary._cached.is_empty() and not is_instance_valid(alt), "cancel releases both rooms")
			check(position_before == game.chess_position.position_key(), "cancel preserves position")
			print("FIX-036 GPU ", fixture[1], " cancel primary_empty=", primary._cached.is_empty(),
				" alt_freed=", not is_instance_valid(alt), " unchanged=", position_before == game.chess_position.position_key())
			continue
		var begin := Time.get_ticks_usec()
		game._promote(fixture[2])
		var director = game.film_director
		var ready_now: bool = is_instance_valid(director) and director.is_prepared
		while is_instance_valid(director) and not director.is_prepared and Time.get_ticks_msec() < deadline:
			await RenderingServer.frame_post_draw
		var elapsed := float(Time.get_ticks_usec() - begin) / 1000.0
		var same: bool = is_instance_valid(director) and warm != null and director.viewport == warm
		var actual: String = String(director.world.promotion) if is_instance_valid(director) and director.is_prepared else "?"
		check(is_instance_valid(director) and director.is_prepared, fixture[1] + " prepared")
		check(is_instance_valid(director) and director._request_key == key, fixture[1] + " correct event")
		check(actual == String(fixture[2]).to_upper(), fixture[1] + " chosen identity")
		if fixture[3] == "ready":
			check(ready_now and same, fixture[1] + " reuses warm viewport")
		print("FIX-036 GPU ", fixture[1], " ", fixture[3], " alternative=", alt != null, " ready_now=", ready_now,
			" same_viewport=", same, " same_key=", is_instance_valid(director) and director._request_key == key,
			" actual=", actual, " wait_ms=", elapsed)
		game._finish_animation_immediately()
		await process_frame
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.7).timeout
	print("FIX-036 GPU failures=", failures)
	quit(1 if failures else 0)


