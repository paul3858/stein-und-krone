extends SceneTree
## Uses actual stage models and match input. All saves stay in the project cache.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Identity := preload("res://cinematics/film_identity.gd")
const Director := preload("res://cinematics/director.gd")
const FilmAssets := preload("res://cinematics/film_asset_manifest.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const KINDS := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var models := 0
var matches := 0
var requested_symbol := ""
var actual_model: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-029 factory " + label)

func _factory(symbol: String, stage: Node3D) -> Node3D:
	requested_symbol = symbol
	actual_model = stage.make_piece(symbol)
	return actual_model

func _position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _world_case(game, id: String, event: String, attacker: String, promotion: String, white: bool) -> void:
	var label := id + "/" + event
	var script := load("res://cinematics/world_%s.gd" % id) as GDScript
	_check(script != null and script.can_instantiate(), label + " world script")
	if script == null or not script.can_instantiate():
		return
	var world: Node3D = script.new()
	root.add_child(world)
	world.call("configure", {
		"skin_id": id, "event": event, "attacker": attacker,
		"victim": "R" if event == "capture_rook" else ("K" if event == "mate" else "Q"),
		"promotion": promotion, "white": white, "piece_factory": _factory.bind(game.stage),
	})
	var identities: Array = world.get("_identities")
	_check(identities.size() == 2, label + " registered identities")
	for i in range(identities.size()):
		var identity = identities[i]
		var symbol := attacker
		var light_side := white
		if i == 1:
			if event == "castle":
				symbol = "R"
			elif event == "promotion":
				symbol = promotion
			else:
				symbol = "R" if event == "capture_rook" else ("Q" if event == "capture_queen" else "K")
				light_side = not white
		if not light_side:
			symbol = symbol.to_lower()
		var anchor: Node3D = identity.normal_anchor
		_check(anchor.get_child_count() == 1 and anchor.get_child(0).get("symbol") == symbol,
			label + " actual identity " + symbol)
		# The board model stays in the anchor. The film creature is a
		# separate Blender GLB with articulated child meshes.
		var body := identity.themed_form.get_node_or_null("SpeciesModel") as Node3D
		var carved := body != null and not body.find_children("*", "MeshInstance3D", true, false).is_empty()
		_check(carved and ResourceLoader.exists(FilmAssets.species_path(id, symbol.to_upper())),
			label + " detailed film sculpture " + symbol)
		world.call("sample", 0.0)
		_check(anchor.visible and not identity.guardian.visible, label + " opening silhouette")
		world.call("sample", 0.55)
		_check(not anchor.visible and identity.guardian.visible and is_equal_approx(identity.amount, 1.0),
			label + " transformed")
		world.call("sample", 1.0)
		_check(anchor.visible and not identity.guardian.visible and is_zero_approx(identity.amount),
			label + " restored silhouette")
	world.free()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	Engine.max_fps = 120
	var prefix := "res://.godot/action-qa-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			_check(false, "temporary path already exists")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for id: String in IDS:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(id), true)
		_check(game.current_skin.id == id, id + " stage installed")
		for kind: String in KINDS:
			for white: bool in [true, false]:
				var symbol := kind if white else kind.to_lower()
				var label := id + "/" + symbol
				var actor := Node3D.new()
				root.add_child(actor)
				var guardian_part := MeshInstance3D.new()
				guardian_part.mesh = BoxMesh.new()
				actor.add_child(guardian_part)
				actual_model = null
				requested_symbol = ""
				var identity := Identity.new()
				identity.setup(actor, kind, white, _factory.bind(game.stage), id)
				_check(requested_symbol == symbol, label + " correct factory symbol")
				_check(is_instance_valid(actual_model) and actual_model.get("symbol") == symbol,
					label + " actual stage piece")
				_check(identity.normal_anchor.get_child(0) == actual_model, label + " actual model attached")
				identity.sample(0.0)
				_check(identity.normal_anchor.visible and not identity.guardian.visible, label + " normal")
				_check(is_finite(identity.normal_scale) and identity.normal_scale > 0.1 and identity.normal_scale < 10.0,
					label + " scale")
				identity.sample(0.5)
				_check(identity.normal_anchor.visible and identity.guardian.visible, label + " unfolding")
				var pose: Transform3D = identity.plates.multimesh.get_instance_transform(0)
				identity.sample(1.0)
				_check(not identity.normal_anchor.visible and identity.guardian.visible, label + " guardian")
				identity.sample(0.5)
				_check(identity.plates.multimesh.get_instance_transform(0).is_equal_approx(pose),
					label + " deterministic seek")
				identity.sample(0.0)
				_check(identity.normal_anchor.visible and not identity.guardian.visible, label + " restored")
				actor.free()
				models += 1
		# Verify the actual world registers the right live board model for each event.
		_world_case(game, id, "castle", "K", "", true)
		_world_case(game, id, "promotion", "P", "N", false)
		_world_case(game, id, "capture_rook", "R", "", true)
		_world_case(game, id, "capture_queen", "N", "", false)
		_world_case(game, id, "mate", "B", "", true)
		# Exercise the real move path for a capture, including skip and board restoration.
		game._change_visual_preferences(false, true, true)
		var fen := "4k3/8/8/3q4/4P3/8/8/4K3 w - - 0 1"
		_position(game, fen)
		var reference = Rules.from_fen(fen)
		_check(reference.play_notation("e4d5"), id + " reference")
		game._submit(game.chess_position.find_notation("e4d5"))
		# Preparation may be asynchronous. Keep the game responsive while waiting.
		var deadline := Time.get_ticks_msec() + 20000
		while game.playing and (game.film_director == null or not game.film_director.is_prepared) and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(is_instance_valid(game.film_director) and game.film_director.is_prepared, id + " real film prepared")
		if is_instance_valid(game.film_director) and game.film_director.is_prepared:
			game.film_director.sample(0.0)
			game.film_director.sample(0.5)
			game.film_director.sample(0.9)
		game._finish_animation_immediately()
		_check(not game.playing and game.film_director == null and not game.hud.film_mode, id + " skip cleanup")
		_check(game.chess_position.position_key() == reference.position_key()
			and game.chess_position.move_log == reference.move_log, id + " position after skip")
		for square: Vector2i in reference.board:
			var piece = game.pieces.get(square)
			_check(is_instance_valid(piece) and piece.visible and piece.symbol == reference.board[square]
				and piece.position.is_equal_approx(game._world(square)), id + " piece restored")
		# Skipping before the asynchronous room is ready must cancel it too.
		_position(game, fen)
		game._submit(game.chess_position.find_notation("e4d5"))
		game._finish_animation_immediately()
		for frame in range(3):
			await process_frame
		_check(not game.playing and game.film_director == null and not game.hud.film_mode,
			id + " pending skip cleanup")
		_check(game.chess_position.position_key() == reference.position_key(),
			id + " pending skip position")
		if is_instance_valid(game.film_preparation):
			_check(game.film_preparation.get("_cached").is_empty(), id + " pending build cancelled")
		# Reduced motion must still finish without a film.
		game._change_visual_preferences(true, false, false)
		_position(game, fen)
		game._submit(game.chess_position.find_notation("e4d5"))
		_check(game.film_director == null, id + " reduced motion")
		game._finish_animation_immediately()
		matches += 1
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("ACTION-029 actual stage models=", models, " matches=", matches, " failures=", failures)
	quit(1 if failures or models != IDS.size() * KINDS.size() * 2 or matches != IDS.size() else 0)
