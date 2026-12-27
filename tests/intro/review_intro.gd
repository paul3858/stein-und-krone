extends SceneTree
## Independent integration checks. Run with --headless --max-fps 120.

const ReviewGame = preload("res://tests/intro/review_game.gd")
const Saves = preload("res://local_save.gd")
const Stage = preload("res://chess_stage.gd")
var failures := 0
var frames := 0
var sounds: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("REVIEW " + label)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)

func _click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = Vector2(400, 300)
	event.pressed = true
	root.push_input(event)

func _touch() -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = Vector2(400, 300)
	event.pressed = true
	root.push_input(event)

func _sound(clip: String, _strength: float, _pitch: float) -> void:
	sounds.append(clip)

func _run() -> void:
	# Headless windows default to 64x64. Use a real game-sized viewport for
	# layout and camera projection checks.
	root.size = Vector2i(1280, 800)
	Engine.time_scale = 4.0
	Engine.max_fps = 120
	var prefix := "user://qa-intro-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		_check(not FileAccess.file_exists(path), "isolated path")
	var game = ReviewGame.new()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	var frame_only := OS.get_cmdline_user_args().has("--frame-only")
	for index in range(1 if frame_only else game.skin_choices.size()):
		var pack = game.skin_choices[index]
		var seen := {}
		var skip_phase := 3 if frame_only or OS.get_cmdline_user_args().has("--all-full") else index % 4
		var skipped := false
		var saw_portal := false
		var saw_drops := false
		var saw_scenery := false
		var had_groups := false
		var intro_frames := 0
		var connected := false
		var scene_fell := false
		var figure_fell := false
		sounds.clear()
		game._prepare_match_start(pack, index % 2 == 0)
		# The real viewport capture is intentionally unavailable headless. Supply
		# the capture flag so the actual portal tween and skip path are exercised.
		if is_instance_valid(game.intro_portal):
			game.intro_portal.captured = true
		var deadline := Time.get_ticks_msec() + 45000
		while game.starting_match and Time.get_ticks_msec() < deadline:
			await process_frame
			frames += 1
			if not game.intro_active:
				continue
			intro_frames += 1
			if not connected:
				game.skin.audio.effect_started.connect(_sound)
				connected = true
			_check(not game._board_enabled(), pack.id + " blocks board input")
			if intro_frames == 3:
				_check_frame(game, pack.id + " intro")
			if OS.get_cmdline_user_args().has("--resize"):
				match intro_frames:
					8: root.size = Vector2i(800, 600)
					13: _check_frame(game, pack.id + " small landscape")
					20: root.size = Vector2i(500, 850)
					25: _check_frame(game, pack.id + " portrait")
					32: root.size = Vector2i(1600, 900)
					37: _check_frame(game, pack.id + " wide")
			if is_instance_valid(game.intro_portal) and game.intro_portal.opening:
				if not saw_portal:
					_key(KEY_A)
					_check(game.intro_active and not game.intro_skipped, pack.id + " unrelated key ignored")
					for square: Vector2i in game.pieces:
						_check(not game.pieces[square].is_visible_in_tree(), pack.id + " portal has empty board")
				saw_portal = true
				if skip_phase == 0 and not skipped:
					_click()
					skipped = true
			if is_instance_valid(game.intro_drops) and game.intro_drops.running:
				var drops = game.intro_drops
				if not saw_drops:
					var total: float = drops.end_time + game.INTRO_PORTAL_SECONDS
					_check(total >= 12.0 and total <= 15.0, pack.id + " intro duration " + str(total))
				saw_drops = true
				had_groups = not drops.scenery.is_empty()
				for group in drops.scenery:
					if is_instance_valid(group.node) and group.node.visible:
						saw_scenery = true
						if not group.node.transform.is_equal_approx(group.rest):
							scene_fell = true
				for square: Vector2i in game.pieces:
					var piece = game.pieces[square]
					if piece.is_visible_in_tree():
						_check(drops.elapsed >= drops.SCENE_SECONDS, pack.id + " figures follow scenery")
					if piece.is_visible_in_tree() and not seen.has(square):
						seen[square] = drops.elapsed
				for entry in drops.figures:
					if entry.node.visible and not entry.node.transform.is_equal_approx(entry.rest):
						figure_fell = true
				if not skipped and ((skip_phase == 1 and drops.elapsed > 0.6)
						or (skip_phase == 2 and drops.elapsed > 4.0)):
					if skip_phase == 1:
						_touch()
					else:
						_key(KEY_ENTER)
					skipped = true
		_check(not game.starting_match, pack.id + " completes before timeout")
		_check(saw_portal, pack.id + " portal runs")
		if skip_phase != 0:
			_check(saw_drops, pack.id + " drops run")
		if skip_phase == 3:
			_check(seen.size() == 32, pack.id + " all figures observed")
			_check_order(game, seen, pack.id)
			_check(scene_fell and figure_fell, pack.id + " spatial falls observed")
			_check(sounds.count("kontakt_p") == 8, pack.id + " pawn impacts")
			for symbol: String in ["b", "n", "r", "q", "k"]:
				var specific := "kontakt_" + symbol
				var clip := specific if game.skin.audio.effects.has(specific) else "kontakt"
				_check(sounds.count(clip) == 1, pack.id + " impact " + symbol)
		if connected:
			game.skin.audio.effect_started.disconnect(_sound)
		if had_groups and skip_phase != 0:
			_check(saw_scenery, pack.id + " scenery revealed")
		_check(not game.intro_active and game.intro_drops == null and game.intro_portal == null,
			pack.id + " no intro remains")
		_check(game.current_skin.id == pack.id and game.pieces.size() == 32, pack.id + " board")
		for square: Vector2i in game.pieces:
			var piece = game.pieces[square]
			_check(piece.is_visible_in_tree() and piece.position.is_equal_approx(game._world(square)),
				pack.id + " final figure " + str(square))
		var saved := Saves.read(paths[0])
		_check(saved.get("skin", "") == pack.id and saved.get("first_player_white") == (index % 2 == 0),
			pack.id + " saved skin and colors")
		_check(game._board_enabled(), pack.id + " input released")
		if game.starting_match:
			break
	# Resuming and reduced-motion starts must be immediate and playable.
	var last = game.current_skin
	_check(game.match_position.play_notation("e2e4"), "prepare saved move")
	_check(Saves.write(paths[0], game.match_position, true, last.id, game.match_first_white) == OK, "save move")
	var restored := Saves.read(paths[0])
	game.match_position = restored.get("position")
	game._prepare_match_start(last, true, true)
	_check(game.intro_portal == null, "resume has no portal")
	await _wait_start(game)
	_check(not game.starting_match and game.pieces.size() == 32, "resume completes")
	_check(game.chess_position.move_log == ["e2e4"] and game.chess_position.board.get(Vector2i(4, 3)) == "P",
		"resume restores saved move")
	game._change_visual_preferences(true, false, false)
	game._prepare_match_start(last, true)
	_check(game.intro_portal == null, "reduced motion has no portal")
	await _wait_start(game)
	_check(not game.starting_match and game._board_enabled(), "reduced start completes")
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("INTRO QA frames=", frames, " failures=", failures)
	quit(1 if failures else 0)

func _wait_start(game) -> void:
	var deadline := Time.get_ticks_msec() + 45000
	while game.starting_match and Time.get_ticks_msec() < deadline:
		await process_frame

func _check_frame(game, label: String) -> void:
	var viewport: Rect2 = root.get_visible_rect()
	var area: Rect2 = game.hud.stage_area
	_check(area.size.x > viewport.size.x * 0.35 and area.size.y > viewport.size.y * 0.35,
		label + " stage area " + str(area))
	_check(viewport.encloses(area), label + " stage within viewport: " + str(area) + " / " + str(viewport))
	var projected := Rect2()
	for i in range(8):
		var point: Vector2 = game.camera.unproject_position(Stage.BOARD_BOUNDS.get_endpoint(i))
		_check(area.grow(8.0).has_point(point), label + " projected corner " + str(i) + " " + str(point))
		if i == 0:
			projected = Rect2(point, Vector2.ZERO)
		else:
			projected = projected.expand(point)
	_check(projected.size.x >= area.size.x * 0.40 and projected.size.y >= area.size.y * 0.30,
		label + " board fills area " + str(projected))

func _check_order(game, seen: Dictionary, label: String) -> void:
	var times := {}
	for square: Vector2i in seen:
		var symbol := String(game.pieces[square].symbol).to_lower()
		if not times.has(symbol):
			times[symbol] = []
		times[symbol].append(float(seen[square]))
	var previous := -1.0
	for symbol: String in ["p", "b", "n", "r", "q", "k"]:
		var values: Array = times.get(symbol, [])
		_check(not values.is_empty(), label + " observed " + symbol)
		if values.is_empty():
			continue
		values.sort()
		_check(float(values.front()) > previous, label + " order " + symbol)
		previous = float(values.back())
	for file in range(8):
		var white := Vector2i(file, 1)
		var black := Vector2i(file, 6)
		_check(seen.has(white) and seen.has(black) and is_equal_approx(float(seen[white]), float(seen[black])),
			label + " pawn pair " + str(file))
		if file > 0 and seen.has(white) and seen.has(Vector2i(file - 1, 1)):
			_check(float(seen[white]) > float(seen[Vector2i(file - 1, 1)]), label + " pawn spacing " + str(file))
	for file in range(8):
		var white := Vector2i(file, 0)
		var black := Vector2i(file, 7)
		if seen.has(white) and seen.has(black):
			_check(is_equal_approx(float(seen[white]), float(seen[black])), label + " back-rank pair " + str(file))
