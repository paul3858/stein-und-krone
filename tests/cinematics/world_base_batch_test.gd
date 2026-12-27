extends SceneTree
## Checks static batching across nested transforms without touching moving nodes.

const World = preload("res://cinematics/world_base.gd")
var failures := 0

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _initialize() -> void:
	var world := World.new()
	root.add_child(world)
	world.configure({})
	var static_root: Node3D = world.group(world, Vector3(3, 0, 0))
	var nested: Node3D = world.group(static_root, Vector3(0, 1, 0))
	nested.rotation.y = 0.3
	var material: Material = world.mat(Color.CORAL)
	var a: MeshInstance3D = world.box(static_root, Vector3.ONE, Vector3(1, 0, 0), material)
	var b: MeshInstance3D = world.box(nested, Vector3.ONE, Vector3(0, 0, 2), material)
	var expected := [a.transform, nested.transform * b.transform]
	var moving: Node3D = world.group(world)
	var untouched: MeshInstance3D = world.box(moving, Vector3.ONE, Vector3.ZERO, material)
	var combined := world.batch_static(static_root)
	_check(combined == 1, "Zwei gleiche Meshes müssen eine Instanzgruppe bilden")
	_check(not is_instance_valid(a) and not is_instance_valid(b), "Quell-Meshes freigegeben")
	_check(is_instance_valid(untouched), "Beweglicher Teilbaum bleibt erhalten")
	var found := false
	for node: Node in static_root.get_children():
		if node is MultiMeshInstance3D:
			found = true
			var multi: MultiMesh = node.multimesh
			_check(multi.instance_count == 2, "Instanzzahl")
			# The dummy renderer does not retain MultiMesh instance transforms.
			if DisplayServer.get_name() != "headless":
				var matched := 0
				for i in range(2):
					var actual := multi.get_instance_transform(i)
					for j in range(2):
						if actual.is_equal_approx(expected[j]):
							matched |= 1 << j
				_check(matched == 3, "Beide relativen Transformationen")
	_check(found, "Instanzgruppe vorhanden")
	world.free()
	print("CINEMATIC BATCH failures=", failures)
	quit(1 if failures else 0)
