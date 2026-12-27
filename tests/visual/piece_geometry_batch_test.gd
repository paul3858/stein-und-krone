extends SceneTree
## Prüft, ob das Zusammenfassen der Figuren alle Dreiecke erhält.

const THEMES := ["coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _geometry(model: Node3D) -> Vector2:
	var triangles := 0
	var area := 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		var faces := part.mesh.get_faces()
		var transform := part.global_transform
		for i in range(0, faces.size(), 3):
			var a := transform * faces[i]
			var b := transform * faces[i + 1]
			var c := transform * faces[i + 2]
			area += (b - a).cross(c - a).length() * 0.5
			triangles += 1
	return Vector2(triangles, area)

func _run() -> void:
	for theme: String in THEMES:
		var pack = load("res://" + theme + "_presentation.tres")
		var stage = pack.stage_script.new()
		stage.palette = pack.palette
		stage.defer_board_setup = true
		root.add_child(stage)
		for symbol: String in ["P", "N", "B", "R", "Q", "K"]:
			var model = stage.piece_model()
			root.add_child(model)
			var body: Material = stage.stone_colors[0]
			var trim: Material = stage.trim_colors[0]
			stage.build_foot(model, symbol, body, trim)
			match symbol:
				"P": stage._pawn(model, body, trim)
				"N": stage._knight(model, body, trim)
				"B": stage._bishop(model, body, trim)
				"R": stage._rook(model, body, trim)
				"Q", "K": stage._crown(model, body, trim, symbol == "K")
			stage._sculpt_decoration(model, symbol.to_lower(), body, trim)
			var before := _geometry(model)
			stage._combine_static(model)
			var after := _geometry(model)
			if before.x != after.x or absf(before.y - after.y) > maxf(0.001, before.y * 0.0001):
				failures += 1
				push_error("%s %s Geometrie vor=%s nach=%s" % [theme, symbol, before, after])
			model.free()
		stage.free()
	print("PIECE GEOMETRY BATCH TEST Fehler=", failures)
	quit(1 if failures > 0 else 0)
