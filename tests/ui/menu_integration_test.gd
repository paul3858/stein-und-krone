extends SceneTree
## Run with --headless --path . --script res://tests/ui/menu_integration_test.gd

const Game = preload("res://game.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MENU INTEGRATION: " + message)

func _wait_start(game) -> void:
	var deadline := Time.get_ticks_msec() + 45000
	while game.starting_match and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not game.starting_match, "match preparation finished")

func _run() -> void:
	var prefix := "user://menu-full-test-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-audio.cfg", prefix + "-visual.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Test path already exists: " + path)
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.audio_settings_path = paths[1]
	game.visual_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var front = game.hud.front
	front.studio.settings_button.pressed.emit()
	_check(game.hud.blocks_board(), "settings opens")
	game.hud._close_modal(true)
	_check(not game.hud.blocks_board() and front.studio.home_view.is_visible_in_tree(), "settings returns home")
	front.open_play()
	front.studio.buttons["forest"].pressed.emit()
	_check(front.selected_skin == "forest", "selected skin reaches game")
	front.studio.action.pressed.emit()
	await _wait_start(game)
	_check(game.screen == Game.Screen.MATCH and game.match_skin_id == "forest", "new match uses selected skin")
	_check(game.pieces.size() == 32, "new board has 32 pieces")
	game._show_menu()
	_check(not game.stage.visible and front.studio.home_view.is_visible_in_tree(), "return hides board and shows home")
	front.studio.resume.pressed.emit()
	await _wait_start(game)
	_check(game.screen == Game.Screen.MATCH and game.pieces.size() == 32, "resume returns to match")
	game.queue_free()
	await create_timer(0.3).timeout
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "remove test file")
	print("MENU INTEGRATION TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
