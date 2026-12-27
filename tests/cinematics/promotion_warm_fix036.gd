extends SceneTree
## FIX-036: A prepared queen room can adopt every legal promotion while
## preserving the legacy world nodes and transferring the actual board pieces.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Director := preload("res://cinematics/director.gd")
const Stage := preload("res://chess_stage.gd")
const Caption := preload("res://cinematics/film_caption.gd")
const Rules := preload("res://chess_rules.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FIX-036 " + label)

func _wait_ready(service: Node, key: String) -> bool:
	var deadline := Time.get_ticks_msec() + 20000
	while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
		await process_frame
	return service.has_ready(key)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var stage := Stage.new()
	stage.defer_board_setup = true
	root.add_child(stage)
	var service := Preparation.new()
	root.add_child(service)
	var size := Vector2i(root.get_visible_rect().size)
	var msaa := int(root.msaa_3d)
	var aa := int(root.screen_space_aa)
	# A queen or rook can give mate where a minor promotion does not.
	# Such events must request a different room, including a capture.
	for fixture: Array in [
		["7k/5P2/6K1/8/8/8/8/8 w - - 0 1", "f7f8"],
		["1r5k/P7/6K1/8/8/8/8/8 w - - 0 1", "a7b8"]]:
		var queen_position = Rules.from_fen(fixture[0])
		var knight_position = Rules.from_fen(fixture[0])
		check(queen_position.play_notation(fixture[1] + "q"), "queen promotion legal")
		check(knight_position.play_notation(fixture[1] + "n"), "knight promotion legal")
		check(queen_position.automatic_outcome().reason == Rules.EndReason.MATE, "queen gives mate")
		check(knight_position.automatic_outcome().reason != Rules.EndReason.MATE, "knight does not give mate")
		var promotion_context := {"skin_id": "stone", "event": "promotion", "attacker": "P",
			"promotion": "N", "victim": "R" if fixture[1] == "a7b8" else ""}
		var mate_context := promotion_context.duplicate()
		mate_context.event = "mate"
		mate_context.promotion = "Q"
		mate_context.mate_promotion = true
		check(Preparation.context_key(promotion_context, size, msaa, aa) !=
			Preparation.context_key(mate_context, size, msaa, aa), "different events do not share a room")
	for skin: String in SKINS:
		for event: String in ["promotion", "mate"]:
			for target: String in ["R", "B", "N"]:
				var label := "%s/%s/%s" % [skin, event, target]
				var white := target != "B"
				var preview := {"skin_id": skin, "event": event, "attacker": "P",
					"victim": "K" if event == "mate" else "", "promotion": "Q",
					"mate_promotion": event == "mate", "mate_capture": false,
					"white": white, "piece_factory": Callable(stage, "make_piece"),
					"piece_factory_id": stage.get_instance_id()}
				var selected := preview.duplicate()
				selected.promotion = target
				var key: String = service.request(preview, size, msaa, aa)
				check(key == Preparation.context_key(selected, size, msaa, aa), label + " shared key")
				if not await _wait_ready(service, key):
					check(false, label + " ready")
					service.cancel()
					continue
				var warmed: SubViewport = service._cached.viewport
				var world: Node = service._cached.world
				var identities: Array = world.get("_identities")
				var target_index := 2 if event == "mate" else 1
				var legacy: Node = identities[target_index].legacy_guardian
				var old_children := legacy.get_children()
				var originals: Array[Node3D] = []
				var parents: Array[Node] = []
				var symbols: Array[String] = ["P"]
				if event == "mate":
					symbols.append("K")
				symbols.append(target)
				for i in symbols.size():
					var light := white if event != "mate" or i != 1 else not white
					var piece: Node3D = stage.make_piece(symbols[i] if light else symbols[i].to_lower())
					stage.add_child(piece)
					originals.append(piece)
					parents.append(stage)
				var director := Director.new()
				root.add_child(director)
				selected.preparation = service
				selected.originals = originals
				check(director.play(selected, 15.0, 0.0), label + " play")
				check(director.is_prepared and director.viewport == warmed and director.world == world,
					label + " same warmed room")
				if director.is_prepared:
					check(world.get("promotion") == target and identities[target_index].kind == target,
						label + " selected identity")
					check(identities[target_index].legacy_guardian == legacy and is_instance_valid(legacy),
						label + " legacy root retained")
					for child: Node in old_children:
						check(is_instance_valid(child) and child.get_parent() == legacy, label + " legacy child retained")
					for i in originals.size():
						check(identities[i].original_piece == originals[i], label + " original bound")
					for p: float in [0.0, 0.32, 0.60, 0.82, 0.3, 0.96]:
						director.sample(p)
					check(director.caption._piece.text == Caption.piece_name(target, white),
						label + " caption shows chosen piece on return")
					check(not world.call("retarget_promotion", "Q"), label + " bound target protected")
				director.close()
				for i in originals.size():
					check(is_instance_valid(originals[i]) and originals[i].get_parent() == parents[i],
						label + " original returned")
					if is_instance_valid(originals[i]):
						originals[i].queue_free()
				director.queue_free()
				await process_frame
				cases += 1
	service.cancel()
	service.queue_free()
	stage.queue_free()
	# Allow the audio server to release stopped playback resources.
	await create_timer(1.0).timeout
	print("FIX-036 promotion cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
