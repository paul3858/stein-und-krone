extends SceneTree
## CIN-038. Check all 54 world/role combinations, both sides and reversible poses.
const Forms := preload("res://cinematics/guardian_forms.gd")
const Details := preload("res://cinematics/world_film_details.gd")

var failures := 0
var meshes: Dictionary = {}
var max_batches := 0
var max_vertices := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 world details " + label)

func _run() -> void:
	var cases := 0
	for skin: String in Details.WORLDS:
		for role: String in Details.ROLES:
			for light: bool in [true, false]:
				var label := skin + "/" + role + (" light" if light else " dark")
				var form := Forms.create_form(skin, role, light)
				Details.attach(form, skin, role, light)
				check(form.has_meta(Details.META_LAYERS), label + " attached")
				var moving: Array = form.get_meta(Details.META_LAYERS)
				check(moving.size() == 2, label + " moving layers")
				var pose: Array[Transform3D] = []
				Details.sample(form, skin, 0.88, 0.71, 0.41)
				var moved := false
				for layer: Dictionary in moving:
					var node: Node3D = layer.node
					check(is_instance_valid(node) and node.get_parent() != null, label + " ownership")
					pose.append(node.transform)
					moved = moved or not node.rotation.is_zero_approx() or not node.position.is_equal_approx(layer.rest)
				check(moved, label + " animation")
				Details.sample(form, skin, 0.0, 0.0, 1.0)
				Details.sample(form, skin, 0.88, 0.71, 0.41)
				for i in range(moving.size()):
					check((moving[i].node as Node3D).transform.is_equal_approx(pose[i]), label + " seek")
				var detail_nodes := form.find_children("WorldDetail_*", "Node3D", true, false)
				var batches := 0
				var vertices := 0
				for node: Node in detail_nodes:
					for child: Node in node.get_children():
						var instance := child as MeshInstance3D
						check(instance != null and instance.mesh != null, label + " mesh")
						if instance == null or instance.mesh == null:
							continue
						batches += 1
						var mesh := instance.mesh
						var id := mesh.get_instance_id()
						if not meshes.has(id):
							var arrays := mesh.surface_get_arrays(0)
							var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
							var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
							check(verts.size() >= 3 and normals.size() == verts.size(), label + " normals")
							for n: Vector3 in normals:
								check(n.is_finite() and n.length_squared() > 0.5, label + " finite normal")
							meshes[id] = verts.size()
						vertices += int(meshes[id])
				check(batches >= 4 and batches <= 24, label + " batch budget")
				max_batches = maxi(max_batches, batches)
				max_vertices = maxi(max_vertices, vertices)
				var count_before := form.get_child_count()
				Details.attach(form, skin, role, light)
				check(form.get_child_count() == count_before, label + " idempotent attach")
				form.free()
				cases += 1
	var unsupported := Forms.create_form("clockwork", "P", true)
	Details.attach(unsupported, "clockwork", "P", true)
	Details.sample(unsupported, "clockwork", 1.0, 1.0, 1.0)
	check(not unsupported.has_meta(Details.META_LAYERS), "clockwork unchanged")
	unsupported.free()
	print("CIN-038 world details cases=", cases, " shared_meshes=", meshes.size(),
		" max_batches=", max_batches, " max_vertices=", max_vertices, " failures=", failures)
	quit(1 if failures else 0)
