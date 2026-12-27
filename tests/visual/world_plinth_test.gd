extends SceneTree
## Prüft die fünf räumlichen Brettplattformen in Godot-Koordinaten.

const THEMES := ["coral", "astral", "porcelain", "jade", "aurora"]
const SUPPORTS := [Vector2.ZERO, Vector2(-4.55, -4.55), Vector2(4.55, -4.55),
	Vector2(-4.55, 4.55), Vector2(4.55, 4.55), Vector2(-4.55, 0),
	Vector2(4.55, 0), Vector2(0, -4.55), Vector2(0, 4.55)]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("PLATTFORM: " + label)

func _run() -> void:
	for theme: String in THEMES:
		var scene := load("res://arena_models/platform_%s.glb" % theme) as PackedScene
		_check(scene != null, theme + " geladen")
		if scene == null:
			continue
		var model := scene.instantiate() as Node3D
		_check(model != null, theme + " räumliches Modell")
		if model == null:
			continue
		root.add_child(model)
		var bounds := AABB()
		var surfaces := 0
		var triangles := 0
		var geometry: Array[Dictionary] = []
		for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if node.mesh == null:
				continue
			var box: AABB = node.global_transform * node.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			surfaces += node.mesh.get_surface_count()
			var faces := node.mesh.get_faces()
			triangles += floori(float(faces.size()) / 3.0)
			geometry.append({"faces": faces, "inverse": node.global_transform.affine_inverse()})
		_check(not geometry.is_empty() and surfaces <= 4, theme + " gebündelte Geometrie")
		_check(bounds.position.x >= -5.83 and bounds.end.x <= 5.83
			and bounds.position.z >= -5.83 and bounds.end.z <= 5.83, theme + " Außenmaß")
		_check(bounds.position.y >= -3.12 and bounds.position.y <= -2.95
			and bounds.end.y <= -0.58, theme + " Boden und Oberkante")
		for point: Vector2 in SUPPORTS:
			_check(_supports(geometry, point), "%s Auflager bei %s" % [theme, point])
		print("PLATTFORM ", theme, " Maße=", bounds.size, " Flächen=", surfaces,
			" Dreiecke=", triangles)
		model.free()
	print("WORLD PLINTH TEST Fehler=", failures)
	quit(1 if failures > 0 else 0)

func _supports(geometry: Array[Dictionary], point: Vector2) -> bool:
	var top := Vector3(point.x, -0.57, point.y)
	var bottom := Vector3(point.x, -0.70, point.y)
	for part: Dictionary in geometry:
		var inverse: Transform3D = part.inverse
		var a := inverse * top
		var b := inverse * bottom
		var faces: PackedVector3Array = part.faces
		for i in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i+1], faces[i+2]) != null:
				return true
	return false
