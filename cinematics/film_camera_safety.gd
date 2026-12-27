extends RefCounted
## Deterministic visibility checks for film cameras. The scene uses render meshes
## without physics bodies, including combined and instanced architecture.

const CAMERA_PADDING := 0.13
const SEARCH_ANGLES := [12.0, 24.0, 40.0, 60.0, 85.0, 115.0, 150.0, 180.0]
const SCENE_REGION := AABB(Vector3(-16.0, 0.12, -16.0), Vector3(32.0, 14.0, 32.0))

var _entries: Array[Dictionary] = []
var _triangles: Dictionary = {}

## Exclude the chess actors before collecting scenery. Each entry retains the
## mesh's local bounds so moving architecture can be refreshed without rebuilding.
func configure(world: Node3D, excluded: Array[Node3D]) -> void:
	_entries.clear()
	_triangles.clear()
	var skip := {}
	for node: Node3D in excluded:
		if is_instance_valid(node):
			skip[node.get_instance_id()] = true
	_collect(world, skip)
	_refresh()

func _collect(parent: Node3D, skip: Dictionary) -> void:
	for child: Node in parent.get_children():
		if not child is Node3D or skip.has(child.get_instance_id()):
			continue
		var spatial := child as Node3D
		if child is MeshInstance3D:
			var instance := child as MeshInstance3D
			_add(instance, instance.mesh, Transform3D.IDENTITY, instance.material_override)
		elif child is MultiMeshInstance3D:
			var instance := child as MultiMeshInstance3D
			# The dummy renderer does not retain per-instance transforms. There
			# is no visible geometry to occlude the camera in headless mode.
			var batch := instance.multimesh
			if (DisplayServer.get_name() != "headless" and batch != null and batch.mesh != null
					and batch.transform_format == MultiMesh.TRANSFORM_3D
					and (instance.global_transform * batch.get_aabb()).intersects(SCENE_REGION)):
				# Fetch the buffer once instead of a rendering-server call per instance.
				for local: Transform3D in _batch_transforms(batch):
					_add(instance, batch.mesh, local, instance.material_override)
		_collect(spatial, skip)

## The 3D MultiMesh buffer stores three rows of four floats per transform.
static func _batch_transforms(batch: MultiMesh) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var buffer := batch.buffer
	var stride := 12 + (4 if batch.use_colors else 0) + (4 if batch.use_custom_data else 0)
	var count := batch.instance_count if batch.visible_instance_count < 0 else batch.visible_instance_count
	if buffer.size() < count * stride:
		return result
	for i in range(count):
		var k := i * stride
		var basis := Basis(Vector3(buffer[k], buffer[k + 4], buffer[k + 8]),
			Vector3(buffer[k + 1], buffer[k + 5], buffer[k + 9]),
			Vector3(buffer[k + 2], buffer[k + 6], buffer[k + 10]))
		result.append(Transform3D(basis, Vector3(buffer[k + 3], buffer[k + 7], buffer[k + 11])))
	return result

func _add(node: Node3D, mesh: Mesh, local: Transform3D, material: Material) -> void:
	if mesh == null:
		return
	# Transparent effects and light shafts should never block the camera.
	if material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	if material is ShaderMaterial:
		var shader := (material as ShaderMaterial).shader
		if shader != null and (shader.code.contains("ALPHA") or shader.code.contains("depth_draw_never")):
			return
	var bounds := mesh.get_aabb()
	var world_bounds := (node.global_transform * local) * bounds
	# Discard flat floor details and tiny decorations. Floors below the camera
	# do not occlude subjects; elevated ceilings remain eligible.
	if world_bounds.end.y < 0.15 or world_bounds.size.length() < 0.75 or not world_bounds.intersects(SCENE_REGION):
		return
	_entries.append({"node": node, "mesh": mesh, "local": local, "bounds": bounds,
		"transform": Transform3D.IDENTITY, "inverse": Transform3D.IDENTITY,
		"world_bounds": world_bounds, "initialized": false, "visible": true})

## Refresh moving objects once per camera sample, not once per candidate ray.
func _refresh() -> void:
	for entry: Dictionary in _entries:
		var node := entry.node as Node3D
		if not is_instance_valid(node):
			entry.visible = false
			continue
		entry.visible = node.is_visible_in_tree()
		if not entry.visible:
			continue
		var transform: Transform3D = node.global_transform * (entry.local as Transform3D)
		if not entry.initialized or transform != entry.transform:
			if absf(transform.basis.determinant()) < 0.000001:
				entry.visible = false
				entry.initialized = false
				continue
			entry.transform = transform
			entry.inverse = transform.affine_inverse()
			entry.world_bounds = transform * (entry.bounds as AABB)
			entry.initialized = true

func _hit(from: Vector3, to: Vector3, nearby: Array[Dictionary]) -> bool:
	for entry: Dictionary in nearby:
		var bounds: AABB = entry.world_bounds
		if bounds.intersects_segment(from, to) == null:
			continue
		var mesh: Mesh = entry.mesh
		var inverse: Transform3D = entry.inverse
		# A box has an exact local bounding volume. Avoid building a triangle
		# hierarchy for the many simple architectural blocks.
		if mesh is BoxMesh:
			if (entry.bounds as AABB).intersects_segment(inverse * from, inverse * to) != null:
				return true
			continue
		var key := mesh.get_instance_id()
		if not _triangles.has(key):
			var triangles := TriangleMesh.new()
			if not triangles.create_from_faces(mesh.get_faces()):
				continue
			_triangles[key] = triangles
		var hit: Dictionary = (_triangles[key] as TriangleMesh).intersect_segment(inverse * from, inverse * to)
		if not hit.is_empty():
			return true
	return false

## Score both the subject sight lines and the padded near plane. The padding
## also protects the camera body as it approaches a wall edge.
func _clearance(eye: Vector3, focus: Vector3, up: Vector3, fov: float, aspect: float, near: float, early_out: bool) -> float:
	var forward := (focus - eye).normalized()
	if forward.length_squared() < 0.5:
		return 0.0
	var right := forward.cross(up).normalized()
	if right.length_squared() < 0.5:
		right = forward.cross(Vector3.RIGHT).normalized()
	var vertical := right.cross(forward).normalized()
	var distance := maxf(near, 0.01) + CAMERA_PADDING
	var half_y := tan(deg_to_rad(clampf(fov, 1.0, 175.0) * 0.5)) * distance + CAMERA_PADDING
	var half_x := half_y * maxf(0.25, aspect)
	var plane := eye + forward * distance
	# Most poses have no nearby geometry. Cull once for the complete sight
	# corridor, before testing individual rays or entering triangle BVHs.
	var corridor := AABB(focus, Vector3.ZERO).expand(eye).expand(plane)
	corridor = corridor.grow(maxf(0.40, half_x + half_y))
	var nearby: Array[Dictionary] = []
	for entry: Dictionary in _entries:
		if entry.visible and (entry.world_bounds as AABB).intersects(corridor):
			nearby.append(entry)
	if nearby.is_empty():
		return 1.0
	var blocked := 0
	var total := 0
	for offset: Vector3 in [Vector3.ZERO, vertical * 0.36, -vertical * 0.28, right * 0.30, -right * 0.30]:
		total += 1
		if _hit(focus + offset, eye, nearby):
			blocked += 1
			if early_out:
				return 0.0
	for y in [-1.0, 0.0, 1.0]:
		for x in [-1.0, 0.0, 1.0]:
			total += 1
			if _hit(eye, plane + right * half_x * x + vertical * half_y * y, nearby):
				blocked += 1
				if early_out:
					return 0.0
	return 1.0 - float(blocked) / float(total)

func clearance(eye: Vector3, focus: Vector3, up: Vector3, fov: float, aspect: float, near: float) -> float:
	_refresh()
	return _clearance(eye, focus, up, fov, aspect, near, false)

## Return the smallest clear orbit correction, with fixed search order so
## seeking to the same pose always produces the same result.
func resolve(eye: Vector3, focus: Vector3, up: Vector3, fov: float, aspect: float, near: float) -> Vector3:
	_refresh()
	if _entries.is_empty() or _clearance(eye, focus, up, fov, aspect, near, true) >= 1.0:
		return eye
	var offset := eye - focus
	var best := eye
	var best_score := -1.0
	for scale: float in [1.0, 0.82, 0.65, 0.48]:
		for degrees: float in SEARCH_ANGLES:
			for side: float in [1.0, -1.0]:
				var angle := deg_to_rad(degrees * side)
				var candidate := focus + (offset * scale).rotated(Vector3.UP, angle)
				if candidate.y < 0.45:
					continue
				if _clearance(candidate, focus, up, fov, aspect, near, true) >= 1.0:
					# Refine the smallest angle at the chosen distance. The final
					# pose remains checked even when an opening is narrow.
					var low := 0.0
					var high := angle
					for _step in range(5):
						var mid := (low + high) * 0.5
						var probe := focus + (offset * scale).rotated(Vector3.UP, mid)
						if _clearance(probe, focus, up, fov, aspect, near, true) >= 1.0:
							high = mid
						else:
							low = mid
					return focus + (offset * scale).rotated(Vector3.UP, high)
				var score := _clearance(candidate, focus, up, fov, aspect, near, false)
				if score > best_score:
					best_score = score
					best = candidate
	return best
