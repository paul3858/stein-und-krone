extends SceneTree
## Standalone resource, deterministic seeking and accessibility check.
const Response := preload("res://cinematics/film_physical_events.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

func _initialize() -> void:
	var errors := 0
	var checked := 0
	for world: String in WORLDS:
		for event: String in EVENTS:
			var rig := Response.new()
			root.add_child(rig)
			rig.configure(world, event, true)
			var mesh_node := rig.get_node_or_null("MaterialResponse") as MeshInstance3D
			if mesh_node == null or mesh_node.mesh == null or mesh_node.mesh.get_surface_count() != 1:
				push_error("Missing mesh " + world + "/" + event)
				errors += 1
				rig.free()
				continue
			var arrays := mesh_node.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			if vertices.is_empty() or uv.size() != vertices.size():
				push_error("Invalid vertices/UV " + world + "/" + event)
				errors += 1
			for coord: Vector2 in uv:
				if not coord.is_finite() or coord.x < 0.0 or coord.x > 1.0 or coord.y < 0.0 or coord.y > 1.0:
					errors += 1
					break
			var a := Vector3(-2, 0.08, 0.2)
			var b := Vector3(1, 0.1, -0.3)
			rig.sample(0.0, a, b, 0.60)
			if rig.visible:
				errors += 1
			rig.sample(0.64, a, b, 0.60)
			var material := mesh_node.material_override as ShaderMaterial
			var first_front: float = material.get_shader_parameter("front")
			var first_back: float = material.get_shader_parameter("back")
			var first_transform := rig.transform
			if not rig.visible or first_front <= first_back or first_front >= 1.0:
				errors += 1
			rig.sample(0.85, a, b, 0.60)
			rig.sample(0.64, a, b, 0.60)
			if not rig.transform.is_equal_approx(first_transform) or not is_equal_approx(
					float(material.get_shader_parameter("front")), first_front) or not is_equal_approx(
					float(material.get_shader_parameter("back")), first_back):
				push_error("Non-deterministic seek " + world + "/" + event)
				errors += 1
			rig.sample(1.0, a, b, 0.60)
			if rig.visible:
				errors += 1
			rig.configure(world, event, false)
			rig.sample(0.64, a, b, 0.60)
			material = (rig.get_node("MaterialResponse") as MeshInstance3D).material_override as ShaderMaterial
			if not is_zero_approx(float(material.get_shader_parameter("light_gain"))):
				push_error("Reduced light still emissive " + world + "/" + event)
				errors += 1
			if world == "clockwork":
				var train := rig.get_node_or_null("Escapement") as Node3D
				if train == null or train.get_child_count() != 3:
					errors += 1
				else:
					var first_angles := Vector3.ZERO
					for i in range(3):
						first_angles[i] = (train.get_child(i) as Node3D).rotation.y
					rig.sample(0.641, a, b, 0.60)
					var delta := Vector3.ZERO
					for i in range(3):
						delta[i] = angle_difference(first_angles[i], (train.get_child(i) as Node3D).rotation.y)
					if delta.x <= 0.0 or delta.y >= 0.0 or delta.z <= 0.0 or not is_equal_approx(
							delta.x * 20.0, -delta.y * 14.0) or not is_equal_approx(
							delta.x * 20.0, delta.z * 10.0):
						push_error("Incorrect gear ratio " + event)
						errors += 1
			rig.free()
			checked += 1
	print("CIN039 physical responses checked=", checked, " errors=", errors)
	quit(0 if errors == 0 else 1)
