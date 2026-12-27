extends RefCounted

const SOURCE := "piece_batch_source"
const BATCH := "piece_batch"

## Batch only static siblings of a single animation pivot. Original nodes remain
## at their paths, hidden, so named pivots and externally referenced paths survive.
static func prepare(parent: Node3D) -> void:
	var groups: Dictionary = {}
	for child: Node in parent.get_children():
		if not child is MeshInstance3D:
			if child is Node3D:
				prepare(child)
			continue
		var part := child as MeshInstance3D
		if parent.name in ["CrownPetals", "Battlements"] or not _eligible(part):
			continue
		var material := part.material_override
		# Procedural shaders sample each source mesh in local space. Only
		# identity transforms preserve both VERTEX and MODEL_MATRIX on merging.
		if material is ShaderMaterial and part.transform != Transform3D.IDENTITY:
			continue
		var format := _format_key(part.mesh)
		if format.is_empty():
			continue
		var key := [material, part.cast_shadow, part.layers, part.gi_mode, format]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for key: Array in groups:
		var parts: Array = groups[key]
		if parts.size() < 2:
			continue
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in parts:
			for index in range(part.mesh.get_surface_count()):
				var indexed := SurfaceTool.new()
				indexed.create_from(part.mesh, index)
				indexed.index()
				surface.append_from(indexed.commit(), 0, part.transform)
		var mesh := surface.commit()
		if mesh == null:
			continue
		var batch := MeshInstance3D.new()
		batch.name = "StatischeDetails"
		batch.mesh = mesh
		batch.material_override = key[0]
		batch.cast_shadow = key[1]
		batch.layers = key[2]
		batch.gi_mode = key[3]
		batch.set_meta(BATCH, true)
		parent.add_child(batch, true)
		for part: MeshInstance3D in parts:
			part.set_meta(SOURCE, true)
			part.hide()

## Promotion animates each direct child independently. Temporarily use the
## original children for that animation, then return to the static batches.
static func begin_assembly(piece: Node3D) -> void:
	for part: Node in piece.get_children():
		if part.has_meta(BATCH):
			(part as Node3D).hide()
		elif part.has_meta(SOURCE):
			(part as Node3D).show()

static func finish_assembly(piece: Node3D) -> void:
	for part: Node in piece.get_children():
		if part.has_meta(BATCH):
			(part as Node3D).show()
		elif part.has_meta(SOURCE):
			(part as Node3D).hide()

static func _eligible(part: MeshInstance3D) -> bool:
	if not part.visible or part.mesh == null or part.material_override == null:
		return false
	if part.name == "Kern" or part.has_meta("crown") or not part.get_meta_list().is_empty():
		return false
	if part.get_child_count() != 0 or part.get_script() != null or part.material_overlay != null:
		return false
	if part.transparency != 0.0 or part.visibility_range_begin != 0.0 or part.visibility_range_end != 0.0:
		return false
	if part.extra_cull_margin != 0.0 or part.custom_aabb != AABB() or part.ignore_occlusion_culling:
		return false
	var material := part.material_override
	if material is StandardMaterial3D:
		var standard := material as StandardMaterial3D
		if standard.uv1_triplanar or standard.uv2_triplanar or standard.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			return false
	elif not material is ShaderMaterial:
		return false
	return true

static func _format_key(mesh: Mesh) -> Array:
	if mesh.get_surface_count() != 1:
		return []
	if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
		return []
	var arrays := mesh.surface_get_arrays(0)
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return []
	var key := []
	for index in range(Mesh.ARRAY_MAX):
		if index == Mesh.ARRAY_INDEX:
			continue
		# Skip skinned or custom vertex data.
		if index >= Mesh.ARRAY_CUSTOM0 and arrays[index] != null:
			return []
		key.append(arrays[index] != null)
	return key
