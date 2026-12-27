extends "res://tests/visual/visual_test_case.gd"

const SYMBOLS := ["Q", "R", "B", "N", "q", "r", "b", "n"]
const STEPS := [0.28, 0.40, 0.53, 0.67, 0.82, 0.93, 1.0]
const ENDPOINTS := [0.33, 0.55, 0.8, 1.0, 0.55, 1.0]

var cycles := 0


func check_rest(piece: Node3D, before: Dictionary, label: String) -> void:
	for part: Node3D in piece.get_children():
		var state: Dictionary = before[part]
		check(part.visible == state.visible and part.transform.is_equal_approx(state.transform),
			"%s %s Ruheposition" % [label, part.name])
	check(not piece.has_meta("assembly"), "%s Umwandlungszustand" % label)


func run() -> void:
	var game = create_game("promotion-reset")
	await process_frame
	check(not game.skin_choices.is_empty(), "Keine Skins vorhanden")
	for pack in game.skin_choices:
		if not await select_skin(game, pack):
			break
		for symbol: String in SYMBOLS:
			var piece = game.stage.make_piece(symbol)
			game.piece_group.add_child(piece)
			game.skin.rest_piece(piece, symbol, Vector3.ZERO)
			var before := {}
			for part: Node3D in piece.get_children():
				before[part] = {"visible": part.visible, "transform": part.transform}
			for endpoint: float in ENDPOINTS:
				var pawn = game.stage.make_piece("P" if symbol == symbol.to_upper() else "p")
				game.piece_group.add_child(pawn)
				for step: float in STEPS:
					if step > endpoint:
						break
					game.skin.promotion_pose(pawn, piece, step, false)
				game.skin.rest_piece(piece, symbol, Vector3.ZERO)
				check_rest(piece, before, "%s %s %.2f" % [pack.id, symbol, endpoint])
				pawn.free()
				cycles += 1
			piece.free()
	check(cycles > 0, "Keine Umwandlung geprüft")
	print("Umwandlungszyklen=", cycles)
	await finish_test(game, "Umwandlungsreset")


func _initialize() -> void:
	run.call_deferred()
