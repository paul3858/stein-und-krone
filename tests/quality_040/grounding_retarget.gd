extends SceneTree
## Real board nodes, prepared rooms, promotion choices and early film return.

const Preparation := preload("res://cinematics/film_preparation.gd")
const Director := preload("res://cinematics/director.gd")
const Stage := preload("res://chess_stage.gd")

var failures := 0
var cases := 0
var retargets := 0
var soles := 0
var max_gap := 0.0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error("QA-040 retarget " + label)

func ice_surface(world, x: float, z: float) -> float:
	var step := 1.35
	var x0 := floorf(x / step) * step
	var z0 := floorf(z / step) * step
	var u := (x - x0) / step
	var v := (z - z0) / step
	var a: float = world._height(x0, z0)
	var b: float = world._height(x0 + step, z0)
	var c: float = world._height(x0, z0 + step)
	var d: float = world._height(x0 + step, z0 + step)
	return a * (1.0 - u - v) + b * u + c * v if u + v <= 1.0 else b * (1.0 - v) + d * (u + v - 1.0) + c * (1.0 - u)

func _run() -> void:
	var stage := Stage.new()
	stage.defer_board_setup = true
	root.add_child(stage)
	var service := Preparation.new()
	root.add_child(service)
	for skin: String in ["jade", "aurora"]:
		for mode: int in range(3):
			for white: bool in [true, false]:
				var event := "promotion" if mode == 0 else "mate"
				var capture := mode == 2
				var label := "%s/%s/capture=%s/white=%s" % [skin, event, capture, white]
				var preview := {"skin_id": skin, "event": event, "attacker": "P", "victim": "R" if capture else "K",
					"promotion": "Q", "mate_promotion": mode != 0, "mate_capture": capture, "white": white,
					"intense_lights": false, "piece_factory": Callable(stage, "make_piece"),
					"piece_factory_id": stage.get_instance_id()}
				var key := service.request(preview, Vector2i(root.get_visible_rect().size), int(root.msaa_3d), int(root.screen_space_aa))
				var deadline := Time.get_ticks_msec() + 30000
				while not service.has_ready(key) and Time.get_ticks_msec() < deadline:
					await process_frame
				check(service.has_ready(key), label + " ready")
				if not service.has_ready(key):
					service.cancel()
					continue
				var world = service._cached.world
				var index := 1 if mode == 0 else 2
				for choice: String in ["R", "B", "N", "Q"]:
					check(world.retarget_promotion(choice), label + " retarget " + choice)
					check(world._identities[index].kind == choice, label + " target identity " + choice)
					world.sample(0.52)
					retargets += 1
				var choices := ["R", "B", "N", "Q", "B", "N"]
				var selected := preview.duplicate()
				selected.promotion = choices[mode * 2 + int(not white)]
				var symbols: Array = ["P", selected.promotion] if mode == 0 else ["P", "R" if capture else "K", selected.promotion]
				var pieces: Array[Node3D] = []
				var transforms: Array[Transform3D] = []
				for i in range(symbols.size()):
					var symbol := String(symbols[i])
					if (i == 1 and mode != 0) != (not white):
						symbol = symbol.to_lower()
					var piece := stage.make_piece(symbol) as Node3D
					stage.add_child(piece)
					piece.position = Vector3(i * 0.7, 0.02, 0.0)
					pieces.append(piece)
					transforms.append(piece.transform)
				var director := Director.new()
				root.add_child(director)
				selected.preparation = service
				selected.originals = pieces
				check(director.play(selected, 15.0, 0.0) and director.is_prepared, label + " play")
				if director.is_prepared:
					check(director.world == world and world._identities[index].kind == selected.promotion, label + " prepared target")
					check(not world.retarget_promotion("Q"), label + " bound retarget rejected")
					for p: float in [0.0, 0.12, 0.22, 0.28, 0.34, 0.40, 0.46, 0.55, 0.65, 0.75, 0.82, 0.88, 0.94, 1.0, 0.53]:
						director.sample(p)
						for i in range(pieces.size()):
							var identity = world._identities[i]
							check(identity.original_piece == pieces[i], label + " original " + str(i))
							if not identity.is_visible_in_tree() or not identity.normal_anchor.visible or identity.amount > 0.58 or identity.scale.y < 0.99:
								continue
							var sole: Vector3 = world.to_local(identity.normal_anchor.global_position)
							var ground: float = -0.12 if skin == "jade" else ice_surface(world, sole.x, sole.z)
							var gap := absf(sole.y - ground - 0.015)
							max_gap = maxf(max_gap, gap)
							soles += 1
							check(gap < 0.025, label + " sole %.3f %.4f" % [p, gap])
					director.return_originals()
					var frozen: Transform3D = world._identities[0].get_parent().transform
					director.sample(0.91)
					check(frozen.is_equal_approx(world._identities[0].get_parent().transform), label + " skip freezes")
				director.close()
				for i in range(pieces.size()):
					check(is_instance_valid(pieces[i]) and pieces[i].get_parent() == stage and pieces[i].transform.is_equal_approx(transforms[i]), label + " return " + str(i))
					pieces[i].queue_free()
				director.queue_free()
				await process_frame
				cases += 1
	service.cancel()
	var drained_by := Time.get_ticks_msec() + 30000
	while not service._requests.is_empty() and Time.get_ticks_msec() < drained_by:
		await process_frame
	check(service._requests.is_empty(), "resource requests drained")
	service.queue_free()
	stage.queue_free()
	await process_frame
	await process_frame
	await process_frame
	print("QA-040 grounding retarget cases=", cases, " retargets=", retargets, " visible_soles=", soles,
		" max_gap=", max_gap, " failures=", failures)
	quit(1 if failures or cases != 12 or soles < 100 else 0)
