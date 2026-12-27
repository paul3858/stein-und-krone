extends SceneTree
## Geometry, joint ownership, shared resources and deterministic poses.

const Forms := preload("res://cinematics/guardian_forms.gd")
const Details := preload("res://cinematics/clockwork_film_detail.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 " + label)

func _run() -> void:
	var shared_meshes: Dictionary = {}
	var count := 0
	for kind: String in ["P", "N", "B", "R", "Q", "K"]:
		for light: bool in [true, false]:
			var form := Forms.create_form("clockwork", kind, light)
			Details.attach(form, kind, light)
			var rotors: Array = form.get_meta(Details.META_ROTORS)
			check(rotors.size() == (4 if kind in ["N", "R", "Q", "K"] else 2), kind + " wheel count")
			check(form.get_node_or_null("Rig/body/ClockworkMetalwork") != null, kind + " body detail")
			Details.sample(form, 0.87, 0.73, 0.52)
			var pose: Array[float] = []
			for rotor: Dictionary in rotors:
				var node: Node3D = rotor.node
				pose.append(node.rotation.z)
				var wheel := node.get_child(0) as MeshInstance3D
				check(wheel.mesh != null and wheel.mesh.get_surface_count() > 0, kind + " wheel geometry")
				check(wheel.get_aabb().size.length() > 0.5, kind + " wheel bounds")
				var key := str(wheel.mesh.get_instance_id())
				shared_meshes[key] = wheel.mesh
			Details.sample(form, 0.0, 0.0, 1.0)
			Details.sample(form, 0.87, 0.73, 0.52)
			for i in range(rotors.size()):
				check(is_equal_approx((rotors[i].node as Node3D).rotation.z, pose[i]), kind + " seek")
			form.free()
			count += 1
	check(shared_meshes.size() == 3, "shared 8/10/12 tooth meshes")
	print("CIN-038 clockwork details cases=", count, " meshes=", shared_meshes.size(), " failures=", failures)
	quit(1 if failures else 0)
