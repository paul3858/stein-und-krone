extends SceneTree
## Integration checks for the new-match intro. Run headless with --max-fps 120.

const Game = preload("res://game.gd")

class IntroGame extends Game:
	func _should_play_intro(resume: bool) -> bool:
		# Exercise the real transition on the dummy renderer as well.
		return not resume and not preferences.reduced_motion

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("INTRO FLOW: " + message)

func _wait_until(condition: Callable, frames := 6000) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await process_frame
	return false

func _start(game: IntroGame) -> bool:
	game._prepare_match_start(game._find_skin("stone"), true)
	if game.intro_portal != null:
		# The headless display has no framebuffer. The transition still runs.
		game.intro_portal.captured = true
	return await _wait_until(func() -> bool: return game.intro_active or not game.starting_match)

func _run() -> void:
	var prefix := "user://intro-dev-test-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-save.json", prefix + "-audio.cfg", prefix + "-visual.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(false, "Testpfad bereits vorhanden")
			quit(1)
			return
	var game := IntroGame.new()
	game.save_path = paths[0]
	game.audio_settings_path = paths[1]
	game.visual_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	Engine.time_scale = 12.0

	_check(await _start(game), "Start erreicht Intro")
	_check(game.intro_active and not game._board_enabled(), "Brett während Portal gesperrt")
	_check(game.hud.stage_area.size.y > root.get_visible_rect().size.y * 0.4,
		"HUD behält beim Ausblenden eine gültige Brettfläche")
	_check(game.camera.size < 35.0, "Kamera bleibt beim Intro auf das Brett gerahmt")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._input(click)
	_check(await _wait_until(func() -> bool: return not game.starting_match), "Portal-Skip endet")
	_check(not game.intro_active and game.intro_portal == null and game.intro_drops == null,
		"Portal-Skip räumt Übergang auf")
	_check(game.pieces.size() == 32 and game._board_enabled(), "Brett nach Portal-Skip bereit")
	_check(game.chess_position.board.size() == 32 and FileAccess.file_exists(paths[0]),
		"Spielstand nach Portal-Skip vollständig")

	_check(await _start(game), "Zweiter Start erreicht Intro")
	if game.intro_portal != null:
		game.intro_portal.close()
	_check(await _wait_until(func() -> bool: return game.intro_drops != null and game.intro_drops.running),
		"Szeneriephase beginnt")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	game._input(key)
	_check(await _wait_until(func() -> bool: return not game.starting_match), "Drop-Skip endet")
	_check(game.pieces.size() == 32 and game._board_enabled(), "Brett nach Drop-Skip bereit")
	for piece in game.pieces.values():
		_check(piece.visible and piece.scale.is_equal_approx(Vector3.ONE), "Figur nach Skip sichtbar")

	_check(await _start(game), "Dritter Start erreicht Intro")
	if game.intro_portal != null:
		game.intro_portal.close()
	_check(await _wait_until(func() -> bool: return not game.starting_match), "Vollständiger Aufbau endet")
	_check(game._board_enabled() and game.pieces.size() == 32, "Spiel nach vollständigem Aufbau bereit")

	game.preferences.reduced_motion = true
	await game._prepare_match_start(game._find_skin("stone"), true)
	_check(not game.intro_active and game.intro_portal == null and game._board_enabled(),
		"Reduzierte Bewegung überspringt Intro")
	game.preferences.reduced_motion = false
	await game._prepare_match_start(game._find_skin("stone"), true, true)
	_check(not game.intro_active and game.intro_portal == null and game._board_enabled(),
		"Fortsetzen ohne Intro")

	Engine.time_scale = 1.0
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Testdatei entfernt")
	print("INTRO DEVELOPER FLOW Fehler=", failures)
	quit(1 if failures > 0 else 0)
