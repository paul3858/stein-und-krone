extends SceneTree
## Render real board pieces at fixed points of a normal move and a capture.

const Rules := preload("res://chess_rules.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const CELL := Vector2i(440, 275)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(960, 600)
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/quality040/render-move-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var skins: Array = Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--skin=") and argument.trim_prefix("--skin=") in skins:
			skins = [argument.trim_prefix("--skin=")]
	for skin: String in skins:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game._change_visual_preferences(false, true, true)
		# Container minimum sizes settle after the match HUD has been shown.
		for _frame in range(4):
			await process_frame
		var ready_by := Time.get_ticks_msec() + 30000
		while game.skin.hall.preparing_rooms and Time.get_ticks_msec() < ready_by:
			await process_frame
		if game.skin.hall.preparing_rooms:
			push_error("Arena preparation timed out: " + skin)
			quit(1)
			return
		game.hud.layout(root.get_visible_rect().size)
		game._pose_camera()
		game.camera.make_current()
		print("QUALITY-040 camera ", skin, " ", game.camera.position, " area=", game.hud.stage_area,
			" screen=", game.screen, " stage_visible=", game.stage.is_visible_in_tree())
		game.hud.hide()
		var sheet := Image.create_empty(CELL.x * 5, CELL.y * 2, false, Image.FORMAT_RGBA8)
		for row in range(2):
			game.chess_position = Rules.from_fen("4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1") if row == 1 else Rules.from_fen(Rules.START)
			game.match_result = ""
			game._show_position(null, false)
			var move = game.chess_position.find_notation("e4d5" if row == 1 else "g1f3")
			var piece = game.pieces[move.source]
			var symbol: String = piece.symbol
			var origin: Vector3 = game._world(move.source)
			var target: Vector3 = game._world(move.target)
			var direction := (target - origin).normalized()
			for column in range(5):
				var p: float = [0.0, 0.22, 0.43, 0.63, 0.76][column]
				game.skin.move_piece(piece, symbol, origin, target, p, 0.63, row == 1, row == 0)
				if p >= 0.63:
					game.skin.contact_pose(piece, clampf((p - 0.63) / 0.37, 0.0, 1.0), false, direction)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				frame.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				frame.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(column, row) * CELL)
			game.skin.rest_piece(piece, symbol, origin)
		var result := sheet.save_png("res://.godot/quality040/move-%s.png" % skin)
		if result != OK:
			quit(1)
			return
		print("QUALITY-040 move render ", skin)
	game.hud.show()
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit()
