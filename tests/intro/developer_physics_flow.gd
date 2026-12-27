extends SceneTree
## Integration checks for the physical intro, including the final HUD handoff.

const Game = preload("res://game.gd")

class IntroGame extends Game:
	func _should_play_intro(resume: bool) -> bool:
		return not resume and not preferences.reduced_motion

var failures := 0
var sounds: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("PHYSICAL INTRO: " + label)

func _until(condition: Callable, frames := 10000) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await process_frame
	return false

func _on_sound(clip: String, _strength: float, _pitch: float) -> void:
	sounds.append(clip)

func _check_framing(game) -> void:
	# Widened framing must keep the board inside the playable screen area.
	game._set_intro_camera_scale(Game.INTRO_CAMERA_SPREAD)
	for i in range(8):
		var corner: Vector3 = Game.Stage.BOARD_BOUNDS.get_endpoint(i)
		_check(game.hud.stage_area.grow(2.0).has_point(game.camera.unproject_position(corner)),
			"Brettecke im Bild " + str(i))

func _run() -> void:
	root.size = Vector2i(1280, 800)
	Engine.max_fps = 120
	Engine.time_scale = 4.0
	var prefix := "user://physical-intro-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-audio.cfg", prefix + "-visual.cfg"]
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

	game._prepare_match_start(game._find_skin("clockwork"), true)
	if game.intro_portal != null:
		game.intro_portal.captured = true
	_check(await _until(func() -> bool: return game.intro_active), "Portal startet")
	_check(game.intro_camera_active and not game._board_enabled(), "Kamera aktiv, Brett gesperrt")
	_check(is_zero_approx(game.skin.hall.base.intro_drive_speed), "Uhrwerk steht beim Portal")
	_check_framing(game)
	for viewport_size: Vector2i in [Vector2i(500, 850), Vector2i(1600, 900), Vector2i(1280, 800)]:
		root.size = viewport_size
		await process_frame
		_check_framing(game)
	game.skin.audio.effect_started.connect(_on_sound)
	_check(await _until(func() -> bool: return game.hud.intro_reveal_tween != null), "HUD-Ausklang erreicht")
	_check(is_equal_approx(game.skin.hall.base.intro_drive_speed, 1.0), "Uhrwerk läuft mit Normaltempo")
	_check(sounds.has("sieg"), "Abschlussklang nach Königslandung")
	_check(not game._board_enabled(), "Brett während HUD-Ausklang gesperrt")
	_check(await _until(func() -> bool: return not game.starting_match), "Vollständiger Aufbau beendet")
	_check(game._board_enabled() and not game.intro_camera_active and game.intro_camera_tween == null,
		"Kamera und Eingabe nach Abschluss")
	var normal_size: float = game.camera.size
	var normal_offset := Vector2(game.camera.h_offset, game.camera.v_offset)
	game._pose_camera()
	_check(is_equal_approx(game.camera.size, normal_size) and
		Vector2(game.camera.h_offset, game.camera.v_offset).is_equal_approx(normal_offset), "Normales Framing wiederhergestellt")
	game.skin.audio.effect_started.disconnect(_on_sound)

	game._prepare_match_start(game._find_skin("clockwork"), true)
	if game.intro_portal != null:
		game.intro_portal.captured = true
	_check(await _until(func() -> bool: return game.hud.intro_reveal_tween != null), "Zweiter HUD-Ausklang erreicht")
	var skip := InputEventKey.new()
	skip.keycode = KEY_SPACE
	skip.pressed = true
	game._input(skip)
	_check(await _until(func() -> bool: return not game.starting_match), "Skip während HUD-Ausklang beendet")
	_check(game.hud.intro_reveal_tween == null and game.intro_camera_tween == null and game._board_enabled(),
		"Skip räumt Kamera und HUD auf")
	_check(game.pieces.size() == 32 and FileAccess.file_exists(paths[0]), "Spielstand vollständig")

	game._prepare_match_start(game._find_skin("clockwork"), true)
	if game.intro_portal != null:
		game.intro_portal.captured = true
	_check(await _until(func() -> bool:
		return game.intro_drops != null and game.intro_drops.running and game.intro_drops.elapsed > 0.4),
		"Uhrwerk läuft während des Aufbaus an")
	var drive = game.skin.hall.base
	_check(drive.intro_drive_speed > 0.0 and drive.intro_drive_speed < 1.0, "Uhrwerk beschleunigt")
	game._skip_intro()
	_check(await _until(func() -> bool: return not game.starting_match), "Skip beim Anlaufen")
	_check(is_equal_approx(drive.intro_drive_speed, 1.0), "Skip stellt Uhrwerk wieder her")

	game.preferences.reduced_motion = true
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	_check(not game.intro_active and not game.intro_camera_active and game._board_enabled(), "Reduzierter Modus")
	game.preferences.reduced_motion = false
	await game._prepare_match_start(game._find_skin("clockwork"), true, true)
	_check(not game.intro_active and game._board_enabled(), "Fortsetzen ohne Intro")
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
	print("PHYSICAL INTRO Fehler=", failures)
	quit(1 if failures > 0 else 0)
