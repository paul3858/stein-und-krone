extends SceneTree
## Prüft Normhöhe, Geometrie, Seiten und wiederverwendete Filmfiguren.

const Sculpture := preload("res://cinematics/film_piece_sculpture.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const KINDS := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var models := 0
var checked_meshes: Dictionary = {}

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("FILM SCULPTURE " + label)

func _inspect(node: Node3D, parent_pose: Transform3D, parts: Array, label: String) -> void:
	var pose := parent_pose * node.transform
	if node is MeshInstance3D:
		var visual := node as MeshInstance3D
		if visual.mesh != null:
			var box: AABB = pose * visual.mesh.get_aabb()
			parts.append({"box": box, "mesh": visual.mesh, "material": visual.get_active_material(0)})
			if checked_meshes.has(visual.mesh.get_instance_id()):
				return
			checked_meshes[visual.mesh.get_instance_id()] = true
			for surface in range(visual.mesh.get_surface_count()):
				var arrays := visual.mesh.surface_get_arrays(surface)
				_check(not arrays.is_empty() and arrays[Mesh.ARRAY_VERTEX] != null and arrays[Mesh.ARRAY_NORMAL] != null,
					label + " surface normals")
				if arrays.is_empty() or arrays[Mesh.ARRAY_NORMAL] == null:
					continue
				for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
					if not normal.is_finite() or normal.length_squared() < 0.5:
						_check(false, label + " invalid normal")
						break
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var indices := PackedInt32Array()
				if arrays[Mesh.ARRAY_INDEX] != null:
					indices = arrays[Mesh.ARRAY_INDEX]
				var count := indices.size() if not indices.is_empty() else vertices.size()
				for j in range(0, count - 2, 3):
					var a := indices[j] if not indices.is_empty() else j
					var b := indices[j + 1] if not indices.is_empty() else j + 1
					var c := indices[j + 2] if not indices.is_empty() else j + 2
					var face := -(vertices[b] - vertices[a]).cross(vertices[c] - vertices[a])
					var normal := normals[a] + normals[b] + normals[c]
					if face.length_squared() > 0.00000000000001 and normal.length_squared() > 0.1:
						if face.normalized().dot(normal.normalized()) < -0.3:
							_check(false, label + " reversed triangle")
							break
	for child: Node in node.get_children():
		if child is Node3D:
			_inspect(child, pose, parts, label)

func _initialize() -> void:
	for skin: String in SKINS:
		for kind: String in KINDS:
			var materials_by_side: Array = []
			for light: bool in [true, false]:
				var label := skin + "/" + kind + (" light" if light else " dark")
				var model: Node3D = Sculpture.create(kind, skin, light)
				_check(is_instance_valid(model), label + " model")
				if not is_instance_valid(model):
					continue
				var parts: Array = []
				_inspect(model, Transform3D.IDENTITY, parts, label)
				_check(not parts.is_empty(), label + " geometry")
				if not parts.is_empty():
					var bounds: AABB = parts[0].box
					for part: Dictionary in parts:
						bounds = bounds.merge(part.box)
					_check(absf(bounds.position.y) < 0.08 and absf(bounds.end.y - 1.0) < 0.08,
						label + " normalized height " + str(bounds))
					materials_by_side.append(parts[0].material)
				var again: Node3D = Sculpture.create(kind, skin, light)
				var repeated: Array = []
				_inspect(again, Transform3D.IDENTITY, repeated, label)
				_check(not repeated.is_empty() and not parts.is_empty() and repeated[0].mesh == parts[0].mesh,
					label + " cached mesh")
				again.free()
				model.free()
				models += 1
			_check(materials_by_side.size() == 2 and materials_by_side[0] != materials_by_side[1],
				skin + "/" + kind + " distinct sides")
	print("FILM SCULPTURE models=", models, " failures=", failures)
	quit(1 if failures or models != SKINS.size() * KINDS.size() * 2 else 0)
