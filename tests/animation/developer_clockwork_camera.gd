extends SceneTree
## Prüft die Filmkamera und die Rückkehr zum Brett in drei Fensterformaten.

const Rules = preload("res://chess_rules.gd")
const History = preload("res://match_history.gd")
var failures := 0
var frames_checked := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CLOCKWORK CAMERA " + label)

func _position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var prefix := "user://qa-clock-cam-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	await game._prepare_match_start(game._find_skin("clockwork"), true)
	game._change_visual_preferences(false, true, true)
	var cases := [
		["4k3/8/8/8/3r4/2B5/8/4K3 w - - 0 1", "c3d4", "capture_rook"],
		["4k3/8/8/8/3q4/2B5/8/4K3 w - - 0 1", "c3d4", "capture_queen"],
		["r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1", "castle"],
		["4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8q", "promotion"],
		["rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2", "d8h4", "mate"],
	]
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(1600, 900), Vector2i(500, 850)]:
		root.size = size
		await process_frame
		await process_frame
		await process_frame
		game._pose_camera()
		for test: Array in cases:
			_position(game, test[0])
			var move = game.chess_position.find_notation(test[1])
			_check(move != null, "Legal " + str(test[1]))
			if move == null:
				continue
			var original_mask: int = game.camera.cull_mask
			game._submit(move)
			var director = game.film_director
			_check(is_instance_valid(director), "Film " + str(test[2]))
			if not is_instance_valid(director):
				game._finish_animation_immediately()
				continue
			game.move_animation.pause()
			var world = director.world
			var camera: Camera3D = world.camera
			_check(world.event == test[2], "Ereignis " + str(test[2]))
			_check(director.viewport.size == Vector2i(root.get_visible_rect().size), "Viewport-Größe " + str(size))
			for progress: float in [0.0, 0.23, 0.42, 0.52, 0.65, 0.72, 0.76, 0.85, 1.0]:
				director.sample(progress)
				frames_checked += 1
				var label := str([size, test[2], progress])
				_check(camera.global_transform.is_finite() and is_finite(camera.fov), label + " Kamera endlich")
				if progress <= 0.0 or progress >= 1.0:
					continue
				var bounds := Rect2(Vector2.ZERO, Vector2(director.viewport.size)).grow(2.0)
				for actor: Dictionary in world.actors:
					var actor_root: Node3D = actor.root
					# Retraction and disassembly intentionally lower a figure below the floor.
					if not actor_root.visible or actor_root.position.y < 0.12:
						continue
					for height: float in [0.12, 0.75]:
						var point := actor_root.to_global(Vector3.UP * height)
						var pixel := camera.unproject_position(point)
						_check(not camera.is_position_behind(point) and pixel.is_finite() and bounds.has_point(pixel),
							label + " Figur im Bild " + str([height, pixel]))
			game._skip_animation()
			_check(game.film_director == null and not game.film_camera_hidden
				and game.camera.cull_mask == original_mask and not game.hud.film_mode,
				str([size, test[2]]) + " Brettkamera restauriert")
			game._pose_camera()
			_check(game.camera.global_transform.is_finite(), "Brettkamera endlich " + str(size))
			await process_frame
	game.hud.stop_feedback()
	game.skin.audio.stop_playback()
	await create_timer(0.5).timeout
	game.queue_free()
	await process_frame
	await process_frame
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CLOCKWORK CAMERA frames=", frames_checked, " failures=", failures)
	quit(1 if failures else 0)
