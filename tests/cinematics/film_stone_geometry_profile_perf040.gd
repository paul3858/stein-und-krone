extends SceneTree
## Measures the cost of the stone world's third, hidden actor without altering it.

const BoardModels := preload("res://cinematics/film_board_models.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")

class ProfileStone extends "res://cinematics/world_stone.gd":
	var monolith_us: Array[int] = []
	var ribs_us: Array[int] = []
	func _make_monolith(actor: Node3D, symbol: String, plates: Array[Node3D]) -> void:
		var started := Time.get_ticks_usec()
		super._make_monolith(actor, symbol, plates)
		monolith_us.append(Time.get_ticks_usec() - started)
	func _carved_ribs(actor: Node3D) -> void:
		var started := Time.get_ticks_usec()
		super._carved_ribs(actor)
		ribs_us.append(Time.get_ticks_usec() - started)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := Node3D.new()
	host.hide()
	root.add_child(host)
	var stage := BoardModels.create_stage("stone", host)
	if stage == null:
		quit(1)
		return
	for role: String in Manifest.ROLES:
		stage.call("prepare_piece", role)
		stage.call("prepare_piece", role.to_lower())
	for event: String in ["capture_queen", "capture_rook", "castle", "mate", "promotion"]:
		var world := ProfileStone.new()
		root.add_child(world)
		var context := {"skin_id": "stone", "event": event, "attacker": "N", "victim": "Q",
			"promotion": "Q", "intense_lights": true, "screen_shake": false,
			"piece_factory": Callable(stage, "make_piece"), "piece_factory_id": stage.get_instance_id()}
		var started := Time.get_ticks_usec()
		world.configure(context)
		print("PERF040 stone event=", event, " configure_us=", Time.get_ticks_usec() - started,
			" monolith_us=", world.monolith_us, " ribs_us=", world.ribs_us)
		world.queue_free()
		await process_frame
	host.queue_free()
	await process_frame
	quit()
