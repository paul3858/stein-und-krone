extends SceneTree
## Real match nodes must survive the film viewport and return to the board.

const Rules := preload("res://chess_rules.gd")
const History := preload("res://match_history.gd")
const Preparation := preload("res://cinematics/film_preparation.gd")
const Director := preload("res://cinematics/director.gd")
const WorldBase := preload("res://cinematics/world_base.gd")

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-031 originals " + label)

func _position(game, fen: String) -> void:
	game.chess_position = Rules.from_fen(fen)
	game.match_result = ""
	game._show_position(null, false)
	var entries: Array[History.Entry] = []
	game.hud.set_match_history(game.current_skin, entries, game.match_first_white)
	game._prepare_turn()

func _case(game, fen: String, move_text: String, lead_square: String, partner_square: String,
		promotion: String, late: bool) -> void:
	var label := "%s/%s/%s" % [game.current_skin.id, move_text, str(late)]
	_position(game, fen)
	var move = game.chess_position.find_notation(move_text)
	var expected = Rules.from_fen(fen)
	_check(move != null and expected.play_notation(move_text), label + " legal")
	if move == null:
		return
	var lead: Node3D = game.pieces.get(Rules.parse_address(lead_square))
	var partner: Node3D = game.pieces.get(Rules.parse_address(partner_square)) if not partner_square.is_empty() else null
	var board_parent: Node = lead.get_parent()
	var partner_parent: Node = partner.get_parent() if partner != null else null
	game._submit(move)
	var director = game.film_director
	_check(is_instance_valid(director) and director.is_prepared, label + " prepared")
	if not is_instance_valid(director) or not director.is_prepared:
		game._finish_animation_immediately()
		return
	var identities: Array = director.world.get("_identities")
	_check(identities.size() == 2, label + " identities")
	if identities.size() != 2:
		game._finish_animation_immediately()
		return
	_check(identities[0].original_piece == lead, label + " same lead instance")
	if move_text == "g6g7":
		_check(director.get("_context").get("mate_capture", false), label + " mating capture context")
		_check(identities[1].kind == "R", label + " actual captured rook")
	_check(lead.get_parent() == identities[0].normal_anchor, label + " lead mounted")
	var lead_proxy: Node3D = identities[0]._opening_proxy
	_check(is_instance_valid(lead_proxy) and lead_proxy.get_parent() == board_parent
		and lead_proxy.get_script() == null and lead_proxy.visible,
		label + " opening board visual")
	var promoted: Node3D = identities[1].original_piece
	if promotion.is_empty():
		_check(promoted == partner and partner.get_parent() == identities[1].normal_anchor, label + " same partner")
	else:
		_check(promoted != lead and String(promoted.get("symbol")).to_upper() == promotion, label + " promotion")
		_check(identities[1]._opening_proxy == null, label + " hidden promotion has no board visual")
	var partner_proxy: Node3D = identities[1]._opening_proxy
	var promoted_parent: Node = game.piece_group if not promotion.is_empty() else null
	director.sample(0.55)
	_check(not is_instance_valid(lead_proxy) or (not lead_proxy.visible and lead_proxy.is_queued_for_deletion()),
		label + " opening visual removed")
	_check(not is_instance_valid(partner_proxy) or (not partner_proxy.visible and partner_proxy.is_queued_for_deletion()),
		label + " partner visual removed")
	_check(is_instance_valid(lead) and is_instance_valid(promoted), label + " alive during action")
	game.move_animation.pause()
	if late:
		game.move_animation.custom_step(director.get("_duration") * 0.92)
		_check(director.originals_returned and lead.get_parent() == board_parent, label + " closing handoff")
		if partner != null:
			_check(partner.get_parent() == partner_parent, label + " closing partner")
	game._finish_animation_immediately()
	_check(not game.playing and game.film_director == null, label + " settled")
	_check(game.chess_position.position_key() == expected.position_key()
		and game.chess_position.move_log == expected.move_log, label + " rules")
	if promotion.is_empty():
		_check(is_instance_valid(lead) and lead.get_parent() == board_parent, label + " lead returned")
	else:
		_check(game.pieces.get(move.target) == promoted and promoted.get_parent() == promoted_parent,
			label + " promoted original returned")
	if partner != null and not move.capture == Rules.parse_address(partner_square):
		_check(is_instance_valid(partner) and partner.get_parent() == partner_parent, label + " partner returned")
	cases += 1

func _preview(game) -> void:
	_position(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1")
	var king: Node3D = game.pieces[Rules.parse_address("e1")]
	var rook: Node3D = game.pieces[Rules.parse_address("h1")]
	var parent := king.get_parent()
	var king_pose := king.transform
	var rook_pose := rook.transform
	var preparation := Preparation.new()
	root.add_child(preparation)
	var context: Dictionary = game._film_context("castle", "K", "", "")
	var key := preparation.request(context, Vector2i(640, 480), 0, 0)
	var deadline := Time.get_ticks_msec() + 15000
	while not preparation.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(preparation.has_ready(key), "preview ready")
	_check(king.get_parent() == parent and rook.get_parent() == parent and
		king.transform.is_equal_approx(king_pose) and rook.transform.is_equal_approx(rook_pose),
		"preview does not move board originals")
	preparation.cancel()
	_check(king.get_parent() == parent and rook.get_parent() == parent, "cancel leaves originals")
	preparation.queue_free()

func _clock_finish(game) -> void:
	_position(game, "4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1")
	var knight: Node3D = game.pieces[Rules.parse_address("f4")]
	var pending: Array[Node] = [knight]
	var surfaces: Array[Dictionary] = []
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is MeshInstance3D and (node as MeshInstance3D).visible:
			var part := node as MeshInstance3D
			var material := part.material_override as ShaderMaterial
			if material != null and material.shader != null and material.shader.resource_path == "res://crafted_surface.gdshader":
				surfaces.append({"part": part, "material": material})
		for child: Node in node.get_children():
			pending.append(child)
	_check(not surfaces.is_empty(), "clockwork finish source")
	game._submit(game.chess_position.find_notation("f4d5"))
	for surface: Dictionary in surfaces:
		# DEC-034 preserves the actual board finish at the film boundary.
		_check(surface.part.material_override == surface.material, "clockwork original finish during transfer")
	game._finish_animation_immediately()
	for surface: Dictionary in surfaces:
		_check(surface.part.material_override == surface.material, "clockwork board finish restored")

func _lifetime(game) -> void:
	_position(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1")
	var king: Node3D = game.pieces[Rules.parse_address("e1")]
	var rook: Node3D = game.pieces[Rules.parse_address("h1")]
	var parent := king.get_parent()
	var preparation := Preparation.new()
	root.add_child(preparation)
	var director := Director.new()
	root.add_child(director)
	var context: Dictionary = game._film_context("castle", "K", "", "")
	context["originals"] = [king, rook]
	context["preparation"] = preparation
	_check(director.play(context, 12.0, 0.0), "lifetime play")
	var deadline := Time.get_ticks_msec() + 15000
	while not director.is_prepared and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(director.is_prepared, "lifetime prepared")
	if director.is_prepared:
		var viewport: SubViewport = director.viewport
		_check(viewport.get_parent() != preparation, "viewport has independent owner")
		preparation.free()
		await process_frame
		_check(is_instance_valid(viewport) and director.is_prepared and
			is_instance_valid(king) and is_instance_valid(rook), "freeing preparation preserves originals")
	else:
		preparation.free()
	director.close()
	_check(is_instance_valid(king) and king.get_parent() == parent and
		is_instance_valid(rook) and rook.get_parent() == parent, "lifetime close returns originals")
	director.free()

func _mate_promotion(game, capture: bool, late: bool) -> void:
	var fen := "r6k/1P3K2/6B1/8/8/8/8/8 w - - 0 1" if capture else "7k/P4K2/6B1/8/8/8/8/8 w - - 0 1"
	var notation := "b7a8q" if capture else "a7a8q"
	var label := "%s/%s/%s" % [game.current_skin.id, notation, str(late)]
	_position(game, fen)
	var expected = Rules.from_fen(fen)
	var move = game.chess_position.find_notation(notation)
	_check(move != null and expected.play_notation(notation), label + " legal")
	if move == null:
		return
	_check(expected.automatic_outcome().reason == Rules.EndReason.MATE, label + " mate")
	var pawn: Node3D = game.pieces.get(Rules.parse_address("b7" if capture else "a7"))
	var partner: Node3D = game.pieces.get(Rules.parse_address("a8" if capture else "h8"))
	var board_parent: Node = pawn.get_parent()
	game._submit(move)
	var director = game.film_director
	_check(is_instance_valid(director) and director.is_prepared, label + " prepared")
	if not is_instance_valid(director) or not director.is_prepared:
		game._finish_animation_immediately()
		return
	var identities: Array = director.world.get("_identities")
	_check(identities.size() == 3, label + " three participants")
	if identities.size() != 3:
		game._finish_animation_immediately()
		return
	_check(identities[0].original_piece == pawn and identities[1].original_piece == partner,
		label + " original participants")
	var promoted: Node3D = identities[2].original_piece
	_check(is_instance_valid(promoted) and String(promoted.get("symbol")).to_upper() == "Q",
		label + " chosen piece")
	director.sample(0.55)
	_check(identities[0].visible and not identities[2].visible, label + " pawn shown")
	director.sample(0.86)
	# Raw audio time and scene time differ across world-specific clocks. Check
	# the actual overlap at 0.86 before checking the fixed 0.90 scene landmark.
	var scene_time: float = WorldBase.tempo_progress(0.86, "mate", game.current_skin.id)
	var pawn_scale := 1.0 - smoothstep(0.72, 0.84, scene_time)
	var promoted_scale := smoothstep(0.76, 0.91, scene_time)
	_check(identities[0].visible == (pawn_scale > 0.001)
		and identities[2].visible == (promoted_scale > 0.001)
		and is_equal_approx(identities[0].scale.x, maxf(0.001, pawn_scale))
		and is_equal_approx(identities[2].scale.x, maxf(0.001, promoted_scale)),
		label + " raw-time promotion blend")
	director.sample(0.90)
	_check(not identities[0].visible and identities[2].visible, label + " promoted shown at landmark")
	if late:
		game.move_animation.pause()
		game.move_animation.custom_step(director.get("_duration") * 0.92)
	game._finish_animation_immediately()
	_check(not is_instance_valid(pawn) or pawn.is_queued_for_deletion(), label + " pawn removed")
	_check(game.pieces.get(move.target) == promoted and promoted.get_parent() == board_parent,
		label + " promoted returned")
	_check(game.chess_position.position_key() == expected.position_key(), label + " position")

func _run() -> void:
	Engine.max_fps = 120
	var prefix := "res://.godot/original-transfer-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for skin: String in ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]:
		game._change_visual_preferences(true, false, false)
		await game._prepare_match_start(game._find_skin(skin), true)
		game._change_visual_preferences(false, true, true)
		if skin == "clockwork":
			await _preview(game)
			await _lifetime(game)
			_clock_finish(game)
		for late: bool in [false, true]:
			_case(game, "r3k2r/ppp2ppp/8/8/8/8/PPP2PPP/R3K2R w KQkq - 0 1", "e1g1", "e1", "h1", "", late)
			_case(game, "4k3/P7/8/8/8/8/7p/4K3 w - - 0 1", "a7a8n", "a7", "", "N", late)
			_case(game, "4k3/8/8/3r4/4P3/8/8/4K3 w - - 0 1", "e4d5", "e4", "d5", "", late)
			_case(game, "4k3/8/8/3q4/4P3/8/8/4K3 w - - 0 1", "e4d5", "e4", "d5", "", late)
			_case(game, "7k/6r1/5KQ1/8/8/8/8/8 w - - 0 1", "g6g7", "g6", "g7", "", late)
			_case(game, "R5Nk/5K2/6B1/8/8/8/8/8 w - - 0 1", "g8f6", "a8", "h8", "", late)
			_mate_promotion(game, false, late)
			_mate_promotion(game, true, late)
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("ACTION-031 original transfer cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
