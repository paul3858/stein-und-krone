extends SceneTree
## Verifies locally generated clockwork geometry and deterministic joint poses.

const Guardians = preload("res://clockwork_guardians.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	var palette := PackedColorArray([Color("#c29459"), Color("#a6d9d5")])
	for symbol: String in ["p", "n", "b", "r", "q", "k"]:
		var model := Guardians.create(symbol, palette)
		root.add_child(model)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		_check(meshes.size() >= 5 and meshes.size() <= 24, symbol + " batch budget")
		var bounds := AABB()
		var found := false
		for mesh: MeshInstance3D in meshes:
			_check(mesh.mesh != null and mesh.material_override != null, symbol + " mesh/material")
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(box) if found else box
			found = true
			var arrays := mesh.mesh.surface_get_arrays(0)
			_check(arrays[Mesh.ARRAY_NORMAL] != null, symbol + " normals")
			_check(arrays[Mesh.ARRAY_TEX_UV] != null, symbol + " UV")
		_check(absf(bounds.position.y) < 0.02 and bounds.size.y >= 1.3 and bounds.size.y <= 2.6,
			symbol + " bounds " + str(bounds))
		Guardians.pose(model, 0.15, 0.24, 0.4)
		var pose_before: Array[Transform3D] = []
		for joint: Node3D in model.get_children():
			pose_before.append(joint.transform)
		Guardians.pose(model, 1.0, 0.9, 0.9)
		Guardians.pose(model, 0.15, 0.24, 0.4)
		for i in range(model.get_child_count()):
			_check((model.get_child(i) as Node3D).transform.is_equal_approx(pose_before[i]), symbol + " repeatable")
		model.free()
		var opposite := Guardians.create(symbol.to_upper(), palette)
		_check(opposite.get_child_count() > 1, symbol + " articulated")
		opposite.free()
		var unlit := Guardians.create(symbol, palette, false)
		for mesh: MeshInstance3D in unlit.find_children("*", "MeshInstance3D", true, false):
			var material := mesh.material_override as StandardMaterial3D
			_check(material != null and not material.emission_enabled, symbol + " lights disabled")
		Guardians.pose(unlit, 1.0, 0.21, 0.35)
		var changed := false
		var first: Array[Transform3D] = []
		for joint: Node3D in unlit.get_children():
			first.append(joint.transform)
		Guardians.pose(unlit, 1.0, 0.47, 0.6)
		for i in range(unlit.get_child_count()):
			changed = changed or not (unlit.get_child(i) as Node3D).transform.is_equal_approx(first[i])
		_check(changed, symbol + " moving joints")
		unlit.free()
	print("GUARDIAN MODELS failures=", failures)
	quit(1 if failures else 0)
