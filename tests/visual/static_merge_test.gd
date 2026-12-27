extends SceneTree
## Checks CPU batching against transformed source triangles and lifecycle controls.

const Geometry = preload("res://stone_arena_geometry.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("STATIC MERGE: " + message)


func _surface(indexed: bool, offset: float) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(offset, 0, 0), Vector3(offset + 1, 0, 0), Vector3(offset, 1, 0),
		Vector3(offset + 1, 1, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1,0,0,1, 1,0,0,1, 1,0,0,1, 1,0,0,1])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE])
	arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ONE, Vector2.DOWN, Vector2.RIGHT, Vector2.ZERO])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.RED, Color.GREEN, Color.BLUE, Color.WHITE])
	if indexed:
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	else:
		# A non-indexed triangle has exactly three vertices in every stream.
		for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			var data = arrays[channel]
			data.resize(3)
			arrays[channel] = data
		arrays[Mesh.ARRAY_TANGENT].resize(12)
	return arrays


func _corners(mesh: Mesh, surface: int, transform: Transform3D) -> Array:
	var arrays := mesh.surface_get_arrays(surface)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var index_data: Variant = arrays[Mesh.ARRAY_INDEX]
	var indexed: bool = index_data is PackedInt32Array and not index_data.is_empty()
	var count: int = index_data.size() if indexed else positions.size()
	var normal_basis := transform.basis.inverse().transposed()
	var mirrored := transform.basis.determinant() < 0.0
	var result := []
	for i in range(0, count, 3):
		var triangle := []
		for corner: int in ([0, 2, 1] if mirrored else [0, 1, 2]):
			var n: int = index_data[i + corner] if indexed else i + corner
			var normal := (normal_basis * normals[n]).normalized()
			var tangent := (transform.basis * Vector3(tangents[n * 4], tangents[n * 4 + 1], tangents[n * 4 + 2])).normalized()
			tangent = (tangent - normal * normal.dot(tangent)).normalized()
			triangle.append([transform * positions[n], normal, uv[n], uv2[n], colors[n], tangent,
				tangents[n * 4 + 3] * (-1.0 if mirrored else 1.0)])
		result.append(triangle)
	return result


func _same_triangle(a: Array, b: Array) -> bool:
	for i in range(3):
		if a[i][0].distance_to(b[i][0]) > 0.0003 or a[i][1].distance_to(b[i][1]) > 0.003:
			return false
		if a[i][2].distance_to(b[i][2]) > 0.0003 or a[i][3].distance_to(b[i][3]) > 0.0003:
			return false
		if not a[i][4].is_equal_approx(b[i][4]) or a[i][5].distance_to(b[i][5]) > 0.003:
			return false
		if absf(a[i][6] - b[i][6]) > 0.003:
			return false
	return true


func _run() -> void:
	var geometry = Geometry.new()
	root.add_child(geometry)
	for size: Vector3 in [Vector3(1, 2, 3), Vector3(0.11, 0.13, 0.22), Vector3(4.2, 0.31, 0.19)]:
		var bevel := minf(0.055, minf(size.x, minf(size.y, size.z)) * 0.17)
		var reference: ArrayMesh = Geometry.Stage.beveled_box(size, bevel)
		var cpu: Array = geometry._beveled_box_arrays(size, bevel)
		var original := reference.surface_get_arrays(0)
		var vertices: PackedVector3Array = cpu[Mesh.ARRAY_VERTEX]
		var original_vertices: PackedVector3Array = original[Mesh.ARRAY_VERTEX]
		_check(vertices.size() == original_vertices.size(), "Bevel vertex count")
		if vertices.size() == original_vertices.size():
			for i in range(vertices.size()):
				_check(vertices[i].is_equal_approx(original_vertices[i]), "Bevel position")
				_check(cpu[Mesh.ARRAY_NORMAL][i].distance_to(original[Mesh.ARRAY_NORMAL][i]) < 0.003, "Bevel normal")
	var group := Node3D.new()
	geometry.add_child(group)
	group.position = Vector3(3, -1, 2)
	group.rotation = Vector3(0.1, 0.4, -0.2)
	group.scale = Vector3(1.2, 0.8, 1.3)
	var nested := Node3D.new()
	group.add_child(nested)
	nested.rotation.y = 0.71
	var red := StandardMaterial3D.new()
	var blue := StandardMaterial3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _surface(true, 0))
	mesh.surface_set_material(0, red)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _surface(false, 2))
	mesh.surface_set_material(1, blue)
	for i in range(3):
		var shape := MeshInstance3D.new()
		shape.mesh = mesh
		nested.add_child(shape)
		shape.position = Vector3(i * 4, 0.3, -i)
		shape.rotation.x = i * 0.17
		shape.scale = Vector3(-1.3 if i == 1 else 0.9, 1.7, 0.7)
		shape.layers = 2 if i == 2 else 1
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if i == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var expected: Dictionary = {}
	var inverse := group.global_transform.affine_inverse()
	for shape: MeshInstance3D in nested.get_children():
		for surface in range(shape.mesh.get_surface_count()):
			var key := [shape.get_active_material(surface), shape.cast_shadow, shape.layers]
			if not expected.has(key):
				expected[key] = []
			expected[key].append_array(_corners(shape.mesh, surface, inverse * shape.global_transform))
	await geometry._merge_static(group, false, true)
	for shape: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
		var key := [shape.get_active_material(0), shape.cast_shadow, shape.layers]
		_check(expected.has(key), "Unexpected material, shadow or layer")
		if not expected.has(key):
			continue
		for triangle: Array in _corners(shape.mesh, 0, inverse * shape.global_transform):
			var match_index := -1
			for i in range(expected[key].size()):
				if _same_triangle(triangle, expected[key][i]):
					match_index = i
					break
			_check(match_index >= 0, "Triangle attributes differ")
			if match_index >= 0:
				expected[key].remove_at(match_index)
	for key in expected:
		_check(expected[key].is_empty(), "Missing triangles")
	group.free()
	var hidden_group := Node3D.new()
	geometry.add_child(hidden_group)
	var hidden := MeshInstance3D.new()
	hidden.mesh = BoxMesh.new()
	hidden_group.add_child(hidden)
	hidden_group.hide()
	await geometry._merge_static(hidden_group.get_parent(), false, true)
	_check(is_instance_valid(hidden) and not hidden_group.visible, "Hidden instance changed")
	hidden_group.free()
	await _lifecycle(geometry, false)
	await _lifecycle(geometry, true)
	geometry.free()
	print("STATIC MERGE TEST Fehler=", failures)
	quit(1 if failures else 0)


func _lifecycle(geometry: Node3D, cancel: bool) -> void:
	var group := Node3D.new()
	geometry.add_child(group)
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	for i in range(1200):
		var shape := MeshInstance3D.new()
		shape.mesh = box
		shape.material_override = material
		shape.position.x = i * 1.1
		group.add_child(shape)
	var start := Engine.get_process_frames()
	if cancel:
		geometry.build_cancelled = func() -> bool: return Engine.get_process_frames() > start
	else:
		geometry.build_available = func() -> bool: return Engine.get_process_frames() >= start + 2
	await geometry._merge_static(group, true, true)
	if cancel:
		_check(group.find_children("*", "MeshInstance3D", true, false).size() > 0, "Cancellation removed everything")
	else:
		_check(Engine.get_process_frames() >= start + 2, "Build did not pause for availability")
		_check(group.find_children("*", "MeshInstance3D", true, false).size() < 1200, "Instances not batched")
	geometry.build_cancelled = Callable()
	geometry.build_available = Callable()
	group.free()
