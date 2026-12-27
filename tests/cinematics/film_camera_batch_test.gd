extends SceneTree
## Compare batched camera transforms with Godot's per-instance accessor.

const Safety := preload("res://cinematics/film_camera_safety.gd")

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("ACTION-033 camera batch: graphical renderer required")
		quit()
		return
	var failures := 0
	for colors: bool in [false, true]:
		for custom: bool in [false, true]:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.use_colors = colors
			batch.use_custom_data = custom
			batch.mesh = BoxMesh.new()
			batch.instance_count = 3
			for i in range(3):
				var basis := Basis.from_euler(Vector3(0.2 * i, 0.4 + i, -0.3))
				batch.set_instance_transform(i, Transform3D(basis.scaled_local(Vector3(1, 2, 0.7)),
					Vector3(i + 1, 0.5 * i, -2 * i)))
			batch.visible_instance_count = 2
			var poses := Safety._batch_transforms(batch)
			if poses.size() != 2:
				failures += 1
				continue
			for i in range(2):
				if not poses[i].is_equal_approx(batch.get_instance_transform(i)):
					failures += 1
					push_error("ACTION-033 camera batch transform mismatch")
	print("ACTION-033 camera batch failures=", failures)
	quit(1 if failures else 0)
