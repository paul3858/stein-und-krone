extends SceneTree
## Verify every baked sculpture and both side materials without a renderer.
## Godot --headless --path . --script res://tests/cinematics/film_guardian_test_b.gd

const Sculptures := preload("res://cinematics/film_guardian_sculpture_b.gd")
var failures := 0
var models := 0

func _initialize() -> void:
	for skin: String in Sculptures.SKINS:
		for role: String in Sculptures.ROLES:
			_check(skin, role)
	print("Film guardian B models=", models, " failures=", failures)
	quit(0 if failures == 0 else 1)

func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _check(skin: String, role: String) -> void:
	var tag := skin + "/" + role
	_require(Sculptures.has_model(skin, role), tag + " missing baked resource")
	var bounds_by_side: Array[AABB] = []
	for light in [false, true]:
		var form := Node3D.new()
		var rig := Node3D.new()
		rig.name = "Rig"
		form.add_child(rig)
		for joint: String in Sculptures.JOINTS:
			if joint == "mechanism":
				continue
			var pivot := Node3D.new()
			pivot.name = joint
			pivot.position = Sculptures.JOINTS[joint]
			rig.add_child(pivot)
			var old := MeshInstance3D.new()
			old.name = "Old"
			old.mesh = BoxMesh.new()
			pivot.add_child(old)
		Sculptures.attach(form, skin, role, bool(light))
		var all_bounds := AABB()
		var has_bounds := false
		for joint: String in Sculptures.JOINTS:
			if joint == "mechanism":
				continue
			var pivot := rig.get_node(joint) as Node3D
			var carved := pivot.get_node_or_null("CarvedGuardian") as MeshInstance3D
			_require(not (pivot.get_node("Old") as MeshInstance3D).visible, tag + " old mesh visible: " + joint)
			_require(carved != null and carved.mesh != null, tag + " no mesh: " + joint)
			if carved == null or carved.mesh == null:
				continue
			_require(carved.mesh.get_surface_count() == 4, tag + " surface count: " + joint)
			for surface in range(carved.mesh.get_surface_count()):
				var arrays := carved.mesh.surface_get_arrays(surface)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				_require(vertices.size() > 0 and vertices.size() == normals.size(), tag + " missing normals: " + joint)
				if not light and vertices.size() == normals.size():
					_check_winding(arrays, tag + "/" + joint + "/" + str(surface))
				_require(carved.get_surface_override_material(surface) != null, tag + " missing material: " + joint)
			var box := carved.mesh.get_aabb()
			box.position += Vector3(Sculptures.JOINTS[joint])
			all_bounds = all_bounds.merge(box) if has_bounds else box
			has_bounds = true
		var mobile := form.get_node_or_null("Rig/head/SculptureMechanism") as Node3D
		_require(mobile != null, tag + " missing mechanism")
		if mobile != null:
			Sculptures.sample(form, skin, 1.0, 0.8, 0.4)
			var pose := mobile.transform
			Sculptures.sample(form, skin, 1.0, 0.8, 0.4)
			_require(mobile.transform.is_equal_approx(pose), tag + " non-deterministic mechanism")
			Sculptures.sample(form, skin, 0.0, 0.0, 0.0)
			_require(mobile.rotation.is_zero_approx(), tag + " reset did not close")
		_require(has_bounds and all_bounds.size.y > 1.45 and all_bounds.size.y < 2.2, tag + " invalid extent")
		bounds_by_side.append(all_bounds)
		form.free()
	if bounds_by_side.size() == 2:
		_require(bounds_by_side[0].is_equal_approx(bounds_by_side[1]), tag + " asymmetric geometry")
	models += 1

func _check_winding(arrays: Array, tag: String) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var count := indices.size() if not indices.is_empty() else vertices.size()
	var checked := 0
	var inverted := 0
	for i in range(0, count - 2, 15):
		var a := indices[i] if not indices.is_empty() else i
		var b := indices[i+1] if not indices.is_empty() else i+1
		var c := indices[i+2] if not indices.is_empty() else i+2
		var face := -(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
		if face.length_squared() < 0.000000000001:
			continue
		checked += 1
		var normal := normals[a]+normals[b]+normals[c]
		if face.dot(normal) < 0:
			inverted += 1
	if checked > 0:
		_require(float(inverted)/float(checked) < 0.04, tag + " inverted faces: " + str(inverted) + "/" + str(checked))
