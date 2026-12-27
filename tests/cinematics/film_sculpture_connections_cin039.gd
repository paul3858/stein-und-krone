extends SceneTree
## Detects disconnected head sockets in the actual film rig. This checks
## nearby mesh vertices in the neutral pose, including the rig's transforms.

const Forms := preload("res://cinematics/guardian_forms.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const A := preload("res://cinematics/film_guardian_sculpture_a.gd")
const B := preload("res://cinematics/film_guardian_sculpture_b.gd")
const CELL := 0.10
const MAX_GAP := 0.14

func _initialize() -> void:
	_run.call_deferred()

func _vertices(node: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for child: Node in node.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.visible or mesh.name == "SculptureMechanism":
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point: Vector3 in vertices:
				points.append(mesh.global_transform * point)
	return points

func _cell(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x / CELL), floori(point.y / CELL), floori(point.z / CELL))

func _connected(body: PackedVector3Array, head: PackedVector3Array) -> bool:
	if body.is_empty() or head.is_empty():
		return false
	var grid := {}
	var top := -INF
	for point: Vector3 in body:
		top = maxf(top, point.y)
	for point: Vector3 in body:
		if point.y < top - 0.55:
			continue
		var cell := _cell(point)
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append(point)
	for point: Vector3 in head:
		if point.y > top + MAX_GAP:
			continue
		var cell := _cell(point)
		for x in range(-2, 3):
			for y in range(-2, 3):
				for z in range(-2, 3):
					var key := cell + Vector3i(x, y, z)
					if not grid.has(key):
						continue
					for other: Vector3 in grid[key]:
						if point.distance_squared_to(other) <= MAX_GAP * MAX_GAP:
							return true
	return false

func _run() -> void:
	var failures := 0
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for role: String in Manifest.ROLES:
			var form := Forms.create_form(skin, role, true, false)
			if Manifest.FIRST_WORLDS.has(skin):
				A.attach(form, skin, role, true)
			else:
				B.attach(form, skin, role, true)
			root.add_child(form)
			for pose: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.5), Vector2(1.0, 1.0)]:
				form.call("sample_form", 1.0, pose.x, pose.y)
				var body := _vertices(form.get_node("Rig/body") as Node3D)
				var head := _vertices(form.get_node("Rig/head") as Node3D)
				if not _connected(body, head):
					failures += 1
					push_error("CIN-039 head socket %s/%s/%s" % [skin, role, pose])
			form.free()
	print("CIN-039 head sockets 60 failures=", failures)
	quit(1 if failures else 0)
