extends "res://tests/visual/visual_test_case.gd"
## Prüft das Aufziehen und Rücklaufen des Taktwerks bei Zug und Drag.

func run() -> void:
	var game = create_game("clockwork-move-pose")
	await process_frame
	if not await select_skin(game, game._find_skin("clockwork")):
		await finish_test(game, "Uhrwerk-Zugpose")
		return
	var samples := 0
	for symbol: String in ["P", "N", "B", "R", "Q", "K", "p", "n", "b", "r", "q", "k"]:
		var piece = game.stage.make_piece(symbol)
		game.piece_group.add_child(piece)
		var gear := piece.get_node_or_null("Taktwerk") as Node3D
		check((gear != null) == (symbol.to_lower() in ["p", "r", "k"]), symbol + " Taktwerk-Aufbau")
		if gear == null:
			piece.free()
			continue
		for drag: bool in [false, true]:
			for gentle: bool in [false, true]:
				for settled: float in [0.0, 0.25, 0.5, 0.75, 1.0, 0.5]:
					var progress := 0.4 + settled * 0.34
					if drag:
						game.skin.place_from_drag(piece, Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT,
							progress, 0.4, true, gentle, 0.2)
					else:
						game.skin.move_piece(piece, symbol, Vector3.ZERO, Vector3.RIGHT, progress, 0.4, true, false, gentle)
					game.skin.contact_pose(piece, settled, gentle, Vector3.RIGHT)
					var angle: float = gear.rotation.z - piece.gesture * 0.78
					var expected := 0.0 if gentle else (1.0 - smoothstep(0.0, 1.0, settled)) * 1.61
					check(is_equal_approx(angle, expected), "%s Drag %s reduziert %s Rücklauf %.2f" % [symbol, drag, gentle, settled])
					var first: Transform3D = gear.transform
					game.skin.contact_pose(piece, settled, gentle, Vector3.RIGHT)
					check(first.is_equal_approx(gear.transform), symbol + " wiederholter Kontakt")
					samples += 1
		game.skin.rest_piece(piece, symbol, Vector3.ZERO)
		check(is_zero_approx(gear.rotation.z), symbol + " Ruhepose")
		piece.free()
	print("Uhrwerk-Zugpose Stichproben=", samples)
	await finish_test(game, "Uhrwerk-Zugpose")

func _initialize() -> void:
	run.call_deferred()
