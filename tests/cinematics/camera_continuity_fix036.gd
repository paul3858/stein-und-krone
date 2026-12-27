extends SceneTree
## FIX-036 regression against the real, bound film actors. Graphics are required
## because diagnostic camera safety reads the rendered MultiMesh transforms.

const Rules := preload("res://chess_rules.gd")
const CASES := [
	["clockwork", "4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1", "e4d5"],
	["forest", "4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1", "f4d5"],
	["clockwork", "4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8n"],
]
const SAMPLES := 400
const MAX_STEP := 0.70

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("FIX-036 camera continuity needs a graphical renderer")
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	var game = load("res://main.tscn").instantiate()
	var prefix := "res://.godot/fix-036-camera-%s" % OS.get_process_id()
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var failures := 0
	for fixture: Array in CASES:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(fixture[0]), true)
		game._change_visual_preferences(false, true, true)
		game.chess_position = Rules.from_fen(fixture[1])
		game.match_result = ""
		game._show_position(null, false)
		game._prepare_turn()
		var move = game.chess_position.find_notation(fixture[2])
		if move == null:
			push_error("FIX-036 invalid fixture")
			failures += 1
			continue
		game._submit(move)
		var deadline := Time.get_ticks_msec() + 30000
		while Time.get_ticks_msec() < deadline and (not is_instance_valid(game.film_director) or not game.film_director.is_prepared):
			await RenderingServer.frame_post_draw
		if not is_instance_valid(game.film_director) or not game.film_director.is_prepared:
			push_error("FIX-036 film unavailable")
			failures += 1
			game._finish_animation_immediately()
			continue
		game.move_animation.pause()
		var world = game.film_director.world
		var camera: Camera3D = world.camera
		var last := Vector3.ZERO
		var maximum := 0.0
		var at := 0.0
		var seek_poses: Dictionary = {}
		for i in range(SAMPLES + 1):
			world.sample(float(i) / float(SAMPLES))
			var step := camera.global_position.distance_to(last) if i else 0.0
			if step > maximum:
				maximum = step
				at = float(i) / float(SAMPLES)
			last = camera.global_position
			if i in [75, 180, 260, 310, 350]:
				seek_poses[i] = camera.global_transform
			if i % 40 == 0:
				await process_frame
		for i: int in seek_poses:
			world.sample(float(i) / float(SAMPLES))
			if not camera.global_transform.is_equal_approx(seek_poses[i]):
				push_error("FIX-036 non-deterministic seek %s/%s/%s" % [fixture[0], fixture[2], i])
				failures += 1
		print("FIX-036 camera ", fixture[0], "/", fixture[2], " max_step=", maximum, " at=", at)
		if maximum > MAX_STEP:
			push_error("FIX-036 camera discontinuity %s/%s %.3f at %.4f" % [fixture[0], fixture[2], maximum, at])
			failures += 1
		game._finish_animation_immediately()
		await process_frame
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("FIX-036 camera failures=", failures)
	quit(1 if failures else 0)
