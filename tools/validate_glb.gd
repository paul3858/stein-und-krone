extends SceneTree
## Local import smoke test. Run with -- --file <absolute path to GLB>.

func _initialize() -> void:
	call_deferred("_validate")


func _validate() -> void:
	var args := OS.get_cmdline_user_args()
	var file_index := args.find("--file")
	if file_index < 0 or file_index + 1 >= args.size():
		printerr("Usage: -- --file <path.glb>")
		quit(2)
		return
	var path := args[file_index + 1]
	if not FileAccess.file_exists(path):
		printerr("GLB not found: ", path)
		quit(2)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		printerr("GLB import failed: ", error_string(error))
		quit(1)
		return
	var model := document.generate_scene(state)
	if model == null:
		printerr("GLB scene generation failed")
		quit(1)
		return
	root.add_child(model)
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	var surfaces := 0
	var vertices := 0
	var missing_normals := 0
	var missing_uvs := 0
	var missing_materials := 0
	var bounds := AABB()
	var has_bounds := false
	for node in meshes:
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		var box := instance.global_transform * instance.mesh.get_aabb()
		bounds = bounds.merge(box) if has_bounds else box
		has_bounds = true
		for surface in range(instance.mesh.get_surface_count()):
			var arrays := instance.mesh.surface_get_arrays(surface)
			surfaces += 1
			var positions = arrays[Mesh.ARRAY_VERTEX]
			var normals = arrays[Mesh.ARRAY_NORMAL]
			var uvs = arrays[Mesh.ARRAY_TEX_UV]
			if positions != null:
				vertices += positions.size()
			if normals == null or normals.size() == 0:
				missing_normals += 1
			if uvs == null or uvs.size() == 0:
				missing_uvs += 1
			if instance.get_active_material(surface) == null:
				missing_materials += 1
	var result := {
		"meshes": meshes.size(), "surfaces": surfaces, "vertices": vertices,
		"missing_normals": missing_normals, "missing_uvs": missing_uvs,
		"missing_materials": missing_materials,
		"bounds_position": str(bounds.position), "bounds_size": str(bounds.size)
	}
	print("GLB_VALIDATION ", JSON.stringify(result))
	var valid := surfaces > 0 and vertices > 0 and missing_normals == 0 and missing_uvs == 0 and missing_materials == 0
	model.queue_free()
	quit(0 if valid else 1)
