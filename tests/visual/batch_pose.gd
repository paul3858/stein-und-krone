extends "res://tests/visual/visual_test_case.gd"

const SYMBOLS := ["P", "N", "B", "R", "Q", "K", "p", "n", "b", "r", "q", "k"]
const POSES := [0.0, 0.4, 1.0, 0.0]
const SOURCE := "piece_batch_source"
const BATCH := "piece_batch"

var parts_checked := 0


func collect_sources(parent: Node3D, records: Array) -> void:
	var batches: Array[MeshInstance3D] = []
	for child: Node in parent.get_children():
		if child is MeshInstance3D and child.has_meta(BATCH):
			batches.append(child)
	for child: Node in parent.get_children():
		if child is MeshInstance3D and child.has_meta(SOURCE):
			var matching: MeshInstance3D
			for batch: MeshInstance3D in batches:
				if batch.material_override == child.material_override:
					matching = batch
					break
			check(matching != null, "Batch für %s fehlt" % child.name)
			if matching != null:
				records.append({
					"part": child, "batch": matching,
					"transform": child.transform, "material": child.material_override,
				})
		if child is Node3D and not child is MeshInstance3D:
			collect_sources(child, records)


func run() -> void:
	var game = create_game("batch-pose")
	await process_frame
	check(not game.skin_choices.is_empty(), "Keine Skins vorhanden")
	for pack in game.skin_choices:
		if not await select_skin(game, pack):
			break
		for symbol: String in SYMBOLS:
			var piece = game.stage.make_piece(symbol)
			var records := []
			collect_sources(piece, records)
			parts_checked += records.size()
			for amount: float in POSES:
				piece.pose(amount, 1.0)
				for record: Dictionary in records:
					var part: MeshInstance3D = record.part
					var batch: MeshInstance3D = record.batch
					var stable: bool = not part.visible and batch.visible \
						and part.transform.is_equal_approx(record.transform) \
						and part.material_override == record.material and batch.material_override == record.material
					check(stable, "%s %s %s Pose %.1f" % [pack.id, symbol, part.name, amount])
			piece.free()
	check(parts_checked > 0, "Keine gebatchten Originalteile geprüft")
	print("Batch-Pose geprüfte Teile=", parts_checked)
	await finish_test(game, "Batch-Pose")


func _initialize() -> void:
	run.call_deferred()
