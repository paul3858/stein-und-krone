extends SceneTree
## Prüft die echte Partienpause während eines Uhrwerk-Damenschlags.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("QA-040 pause " + label)

func _run() -> void:
	Engine.max_fps = 120
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/qa040-pause-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(true, false, false)
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	for trial in range(10):
		game.chess_position = Rules.from_fen("4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1")
		game.match_result = ""
		game._show_position(null, false)
		var entries: Array[History.Entry] = []
		game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
		game._prepare_turn()
		var move = game.chess_position.find_notation("f4d5")
		game._submit(move)
		var deadline := Time.get_ticks_msec() + 20000
		while (not is_instance_valid(game.film_director) or not game.film_director.is_prepared) and Time.get_ticks_msec() < deadline:
			await process_frame
		var director = game.film_director
		check(is_instance_valid(director) and director.is_prepared, "prepared")
		if not is_instance_valid(director) or not director.is_prepared:
			break
		game.move_animation.pause()
		director.sample(0.615)
		# Alternate pausing within the play() frame and after the mixer starts.
		if trial % 2 == 1:
			await create_timer(0.08, true).timeout
		var voices: Array = director.foley.get("_voices")
		var cues: Array = director.foley.get("_cues")
		var voice: AudioStreamPlayer2D
		for i in range(cues.size()):
			if int(cues[i][1]) == 3:
				voice = voices[i]
		check(is_instance_valid(voice) and voice.playing, "contact started")
		if not is_instance_valid(voice):
			break
		var started := Time.get_ticks_msec()
		game._set_paused(true)
		await create_timer(0.12, true).timeout
		var cursor := voice.get_playback_position()
		await create_timer(0.08, true).timeout
		var delta := voice.get_playback_position() - cursor
		print("QA-040 pause trial=", trial, " tree=", paused, " can_process=", voice.can_process(),
			" playing=", voice.playing, " stream_paused=", voice.stream_paused,
			" cursor_delta=", delta, " elapsed_ms=", Time.get_ticks_msec() - started)
		check(paused and not voice.can_process() and absf(delta) < 0.035, "audio frozen")
		if trial % 2 == 1:
			check(voice.stream_paused or not voice.playing, "started stream paused or completed")
		game._set_paused(false)
		game._finish_animation_immediately()
	game.skin.audio.stop_playback()
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.6).timeout
	print("QA-040 match pause failures=", failures)
	quit(1 if failures else 0)
