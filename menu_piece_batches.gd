extends RefCounted
## Batch only static menu pieces. The game stage and the focal king are untouched.

static func build(parent: Node3D, pieces: Array[Node3D]) -> void:
	var groups: Dictionary = {}
	var inverse := parent.global_transform.affine_inverse()
	for piece: Node3D in pieces:
		for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
			var part := node as MeshInstance3D
			if not _eligible(part):
				continue
			var key := [part.mesh, part.material_override, part.cast_shadow, part.layers, part.gi_mode, part.lod_bias]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([part, inverse * part.global_transform])
	for key: Array in groups:
		var entries: Array = groups[key]
		if entries.size() < 2:
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = key[0]
		multimesh.instance_count = entries.size()
		for i in entries.size():
			multimesh.set_instance_transform(i, entries[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.name = "Statische Menüfiguren"
		batch.multimesh = multimesh
		batch.material_override = key[1]
		batch.cast_shadow = key[2]
		batch.layers = key[3]
		batch.gi_mode = key[4]
		batch.lod_bias = key[5]
		parent.add_child(batch, true)
		# Keep original nodes and pivots intact. Hide only after a batch exists.
		for entry: Array in entries:
			(entry[0] as MeshInstance3D).hide()


static func _eligible(part: MeshInstance3D) -> bool:
	if not part.is_visible_in_tree() or part.mesh == null or part.material_override == null:
		return false
	if part.get_child_count() != 0 or part.get_script() != null or part.skin != null:
		return false
	if part.material_overlay != null or part.material_override.next_pass != null:
		return false
	if part.transparency != 0.0 or part.visibility_range_begin != 0.0 or part.visibility_range_end != 0.0:
		return false
	if part.extra_cull_margin != 0.0 or part.custom_aabb != AABB() or part.ignore_occlusion_culling:
		return false
	if part.sorting_offset != 0.0 or not part.sorting_use_aabb_center:
		return false
	for index in part.mesh.get_surface_count():
		if part.get_surface_override_material(index) != null:
			return false
	var material := part.material_override
	if material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		return base.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and base.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
			and not base.uv1_triplanar and not base.uv2_triplanar
	if material is ShaderMaterial:
		var shader := (material as ShaderMaterial).shader
		if shader == null:
			return false
		# Per-instance attributes and transparent sorting cannot be preserved here.
		var code := shader.code
		return not (code.contains("INSTANCE_") or code.contains("VERTEX_ID") or code.contains("ALPHA"))
	return false
