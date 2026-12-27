extends SceneTree
## Filmaufnahme aus der tatsächlichen Spielszene einschließlich HUD.

const Rules := preload("res://chess_rules.gd")
const CELL := Vector2i(480, 300)
const POSES := [0.07, 0.38, 0.61, 0.84, 0.96, 1.0]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(960, 600)
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/play041/render-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for skin: String in ["stone", "clockwork", "forest", "coral"]:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game.skin.finish_entrances()
		game._change_visual_preferences(false, true, true)
		game.chess_position = Rules.from_fen("4k3/8/8/3q4/4P3/8/8/4K3 w - - 0 1")
		game.match_result = ""
		game._show_position(null, false)
		game._prepare_turn()
		game._submit(game.chess_position.find_notation("e4d5"))
		var deadline := Time.get_ticks_msec() + 60000
		while (not is_instance_valid(game.film_director) or not game.film_director.is_prepared) and Time.get_ticks_msec() < deadline:
			await process_frame
		if not is_instance_valid(game.film_director) or not game.film_director.is_prepared:
			push_error("PLAY-041 Film nicht bereit " + skin)
			quit(1)
			return
		game.move_animation.pause()
		var duration: float = game.film_director._duration
		var sheet := Image.create_empty(CELL.x * 3, CELL.y * 2, false, Image.FORMAT_RGBA8)
		for i in range(POSES.size()):
			var elapsed: float = game.move_animation.get_total_elapsed_time()
			game.move_animation.custom_step(maxf(0.0, duration * float(POSES[i]) - elapsed))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			frame.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 3, i / 3) * CELL)
		game._skip_animation()
		var error := sheet.save_png("res://.godot/play041/match-%s.png" % skin)
		if error != OK:
			quit(1)
			return
		print("PLAY-041 Spielansicht ", skin)
	game.skin.audio.stop_playback()
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()
