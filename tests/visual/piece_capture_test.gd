extends SceneTree
## Prüft Schlagbewegung und passende Kontakt- und Bruchklänge aller Welten.
## Mit -- --reduced zusätzlich bei reduzierter Bewegung ausführen.

var failures := 0
var played: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _on_sound(clip: String, _strength: float, _pitch: float) -> void:
	played.append(clip)

func _run() -> void:
	var reduced := OS.get_cmdline_user_args().has("--reduced")
	var prefix := "user://qa-animation-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		_check(not FileAccess.file_exists(path), "Isolierter Pfad")
	if failures > 0:
		quit(1)
		return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for pack in game.skin_choices:
		await game._prepare_match_start(pack, true)
		game.preferences.reduced_motion = reduced
		game.preferences.intense_lights = not reduced
		_check(game.current_skin.id == pack.id, pack.id + " geladen")
		game.skin.audio.effect_started.connect(_on_sound)
		for symbol: String in ["P", "N", "B", "R", "Q", "p", "n", "b", "r", "q"]:
			var victim = game.stage.make_piece(symbol)
			game.piece_group.add_child(victim)
			game.skin.rest_piece(victim, symbol, Vector3.ZERO)
			game.skin.move_piece(victim, symbol, Vector3.ZERO, Vector3.RIGHT, 1.0, 0.65, true, false, reduced)
			_check(victim.position.is_equal_approx(Vector3.RIGHT), pack.id + " Zugende " + symbol)
			game.skin.rest_piece(victim, symbol, Vector3.ZERO)
			played.clear()
			game.skin.animate_capture(victim, Vector3.ZERO, symbol, 0.75, 0.25, Vector3.RIGHT)
			await create_timer(0.31).timeout
			_check(not victim.visible, pack.id + " Opfer ausgeblendet " + symbol)
			_check(played.has("kontakt_" + symbol.to_lower()), pack.id + " Kontakt " + symbol)
			_check(played.has("splitter_" + symbol.to_lower()), pack.id + " Bruch " + symbol)
			victim.queue_free()
		game.skin.audio.effect_started.disconnect(_on_sound)
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("ANIMATION 012 reduziert=", reduced, " Fehler=", failures)
	quit(1 if failures > 0 else 0)
