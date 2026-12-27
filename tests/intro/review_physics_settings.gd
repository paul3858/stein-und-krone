extends SceneTree
## Exercises actual match integration with intense lights and camera shake disabled.

const ReviewGame = preload("res://tests/intro/review_game.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("INTRO SETTINGS " + label)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	Engine.time_scale = 4.0
	Engine.max_fps = 120
	var game = ReviewGame.new()
	var prefix := "user://qa-intro-physics-settings-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(false, false, false)
	var checked := 0
	for pack in game.skin_choices:
		game._prepare_match_start(pack, true)
		if is_instance_valid(game.intro_portal):
			game.intro_portal.captured = true
		var deadline := Time.get_ticks_msec() + 45000
		while not game.intro_active and game.starting_match and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(game.intro_active, pack.id + " starts")
		if not game.intro_active:
			break
		var portal = game.intro_portal
		_check(is_instance_valid(portal) and not portal.intense_lights, pack.id + " portal light setting")
		portal.close()
		var drops = game.intro_drops
		_check(is_instance_valid(drops) and drops.running, pack.id + " drops start")
		if not is_instance_valid(drops):
			break
		drops.set_process(false)
		var effects = drops.effects
		_check(not effects.lights and effects.finale_light == null, pack.id + " no intensive light")
		for i in range(1200):
			if not drops.running:
				break
			drops._process(1.0 / 60.0)
			if is_instance_valid(effects):
				_check(effects.rings.is_empty(), pack.id + " no light rings")
			if checked % 2 == 0 and drops.running and drops.elapsed >= drops.final_start + 0.1:
				game._skip_intro()
				break
		_check(not drops.running, pack.id + " completes or skips")
		while game.starting_match and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(not game.starting_match and not game.intro_active and game._board_enabled(), pack.id + " releases board")
		_check(game.pieces.size() == 32, pack.id + " pieces remain")
		checked += 1
		if game.starting_match:
			break
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PHYSICS SETTINGS worlds=", checked, " failures=", failures)
	quit(1 if failures or checked != 10 else 0)
