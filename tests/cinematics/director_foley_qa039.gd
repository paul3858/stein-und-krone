extends SceneTree
## Real match integration. Every special event must keep the original board
## nodes alive, provide Foley, and settle the same legal position after skip.
const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Fixtures := [
	["r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1"],
	["4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8n"],
	["4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1", "e4d5"],
	["4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1", "f4d5"],
	["R5Nk/5K2/6B1/8/8/8/8/8 w - - 0 1", "g8f6"],
	["r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R b KQkq - 0 1", "e8g8"],
	["4k3/7P/8/8/8/8/p7/4K3 b - - 0 1", "a2a1n"],
	["4k3/8/8/4p3/3R4/8/8/4K3 b - - 0 1", "e5d4"],
	["4k3/8/8/5n2/3Q4/8/8/4K3 b - - 0 1", "f5d4"],
	["8/8/8/8/8/6b1/5k2/r5nK b - - 0 1", "g1f3"],
]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("CIN-039 match integration " + label)

func _run() -> void:
	Engine.max_fps = 120
	var prefix := "res://.godot/qa039-match-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var cases := 0
	for skin: String in Worlds:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game._change_visual_preferences(false, true, true)
		for i in range(Fixtures.size()):
			var event_index := i % Events.size()
			var label := skin + "/" + String(Events[event_index]) + (" white" if i < Events.size() else " black")
			var fen: String = Fixtures[i][0]
			var notation: String = Fixtures[i][1]
			game.chess_position = Rules.from_fen(fen)
			game.match_result = ""
			game._show_position(null, false)
			var entries: Array[History.Entry] = []
			game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
			game._prepare_turn()
			var expected = Rules.from_fen(fen)
			check(expected.play_notation(notation), label + " reference move")
			var move = game.chess_position.find_notation(notation)
			check(move != null, label + " legal")
			if move == null:
				continue
			# This mating fixture is a discovered check from the rook on a8.
			var lead_square: Vector2i = Rules.parse_address("a8" if i < Events.size() else "a1") if Events[event_index] == "mate" else move.source
			var lead: Node3D = game.pieces[lead_square]
			var parent := lead.get_parent()
			game._submit(move)
			var deadline := Time.get_ticks_msec() + 20000
			while Time.get_ticks_msec() < deadline and (not is_instance_valid(game.film_director) or not game.film_director.is_prepared):
				await process_frame
			var director = game.film_director
			check(is_instance_valid(director) and director.is_prepared, label + " prepared")
			if is_instance_valid(director) and director.is_prepared:
				check(director.get("_context").get("event") == Events[event_index], label + " event")
				check(is_instance_valid(director.foley), label + " Foley mounted")
				if is_instance_valid(director.foley):
					check((director.foley.get("_voices") as Array).size() >= 4, label + " Foley voices")
				var identities: Array = director.world.get("_identities")
				check(not identities.is_empty() and identities[0].original_piece == lead, label + " original bound")
				if game.move_animation != null:
					game.move_animation.pause()
				director.sample(0.615)
				if skin == "clockwork" and i == 3 and Events[event_index] == "capture_queen" and is_instance_valid(director.foley):
					# Pausing the match pauses its entire audio subtree, including Foley.
					await create_timer(0.08, true).timeout
					var voices: Array = director.foley.get("_voices")
					var cues: Array = director.foley.get("_cues")
					var contact_voice: AudioStreamPlayer2D
					for n in range(cues.size()):
						if int(cues[n][1]) == 3:
							contact_voice = voices[n] as AudioStreamPlayer2D
					check(is_instance_valid(contact_voice) and contact_voice.playing, label + " contact started")
					game._set_paused(true)
					await create_timer(0.12, true).timeout
					# The mixer can report stream_paused late after play() and pause()
					# in adjacent frames. Check the inherited pause and actual cursor.
					var cursor := contact_voice.get_playback_position() if is_instance_valid(contact_voice) else 0.0
					await create_timer(0.06, true).timeout
					check(paused and is_instance_valid(contact_voice) and not contact_voice.can_process()
						and absf(contact_voice.get_playback_position() - cursor) < 0.035,
						label + " match pause suspends Foley")
					game._set_paused(false)
				director.set_effects_level(0.0)
				if is_instance_valid(director.foley):
					for voice: AudioStreamPlayer2D in director.foley.get("_voices"):
						check(voice.volume_db <= -79.0, label + " mute")
			game._finish_animation_immediately()
			check(not game.playing and game.film_director == null, label + " skip closed")
			check(game.chess_position.position_key() == expected.position_key()
				and game.chess_position.move_log == expected.move_log, label + " resulting position")
			if Events[event_index] != "promotion":
				check(is_instance_valid(lead) and lead.get_parent() == parent, label + " original returned")
			cases += 1
			await process_frame
	# _close_game() quits the SceneTree before the test can report its result.
	game.skin.hall.retire()
	var cleanup_deadline := Time.get_ticks_msec() + 15000
	while (game.skin.hall.preparing_rooms or game.removing_retired_view) and Time.get_ticks_msec() < cleanup_deadline:
		await process_frame
	check(not game.skin.hall.preparing_rooms and not game.removing_retired_view, "hall cleanup finished")
	game.skin.audio.stop_playback()
	game._cancel_film_preparation()
	game.free()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.6).timeout
	print("CIN-039 match integration cases=", cases, " failures=", failures)
	quit(1 if failures or cases != 100 else 0)
