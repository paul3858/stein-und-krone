extends SceneTree
## Regression coverage for the stone world's optional third rig.

const Stone := preload("res://cinematics/world_stone.gd")
const BoardModels := preload("res://cinematics/film_board_models.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var host := Node3D.new()
	host.hide()
	root.add_child(host)
	var stage := BoardModels.create_stage("stone", host)
	if stage == null:
		push_error("Missing stone board stage")
		quit(1)
		return
	for role: String in Manifest.ROLES:
		stage.call("prepare_piece", role)
		stage.call("prepare_piece", role.to_lower())
	var cases := 0
	for event: String in Manifest.EVENTS:
		for role: String in Manifest.ROLES:
			for light_side: bool in [true, false]:
				var context := {"skin_id": "stone", "event": event, "attacker": role,
					"victim": "R" if event == "capture_rook" else "Q", "promotion": "Q",
					"white": light_side, "intense_lights": light_side, "screen_shake": false,
					"piece_factory": Callable(stage, "make_piece")}
				var world := Stone.new()
				root.add_child(world)
				world.configure(context)
				var expected := 3 if event == "promotion" else 2
				var label := "%s/%s/%s" % [event, role, light_side]
				check(world.forms.size() == expected and world.shadows.size() == expected, label + " rig arrays")
				check(world.relief_pivots.size() == expected, label + " relief arrays")
				check(world.actors.size() == 3, label + " indexed slots")
				if event != "promotion":
					check(world.actors[2].get_child_count() == 0, label + " unused slot must be empty")
				for pose: float in [0.0, 0.30, 0.60, 0.85, 1.0, 0.0]:
					world.sample(pose)
					for actor: Node3D in world.actors:
						check(actor.position.is_finite() and actor.basis.is_finite(), label + " finite pose")
					if event != "promotion":
						check(not world.actors[2].visible, label + " unused slot hidden")
				if event == "promotion":
					for target: String in ["R", "B", "N", "Q"]:
						check(world.retarget_promotion(target), label + " retarget " + target)
				world.free()
				cases += 1
			await process_frame
	for mate_promotion: bool in [false, true]:
		for mate_capture: bool in [false, true]:
			var world := Stone.new()
			root.add_child(world)
			# No factory exercises the standalone fallback identity as well.
			world.configure({"skin_id": "stone", "event": "mate", "attacker": "P", "victim": "R",
				"promotion": "N", "mate_promotion": mate_promotion, "mate_capture": mate_capture,
				"intense_lights": false, "screen_shake": false})
			check(world.forms.size() == 2, "Mate must not build the promotion monolith")
			check(world._identities.size() == (3 if mate_promotion else 2), "Mate identity count")
			for pose: float in [0.0, 0.5, 0.8, 1.0]:
				world.sample(pose)
			world.free()
			cases += 1
			await process_frame
	host.queue_free()
	await process_frame
	print("PERF040 stone geometry: ", "PASS" if failures == 0 else "FAIL", " cases=", cases, " failures=", failures)
	quit(0 if failures == 0 else 1)
