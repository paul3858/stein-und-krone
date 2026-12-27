extends SceneTree
## Local visual smoke test. Set WORLD_CAPTURE=1 with a graphical renderer for PNGs.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var paths := ["world_stone", "world_forge", "world_porcelain"]
	var events := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
	var symbols := ["K", "P", "Q", "N", "B"]
	var capture := OS.get_environment("WORLD_CAPTURE") == "1"
	for path in paths:
		for i in events.size():
			var world: Node3D = load("res://cinematics/" + path + ".gd").new()
			root.add_child(world)
			var started := Time.get_ticks_msec()
			world.call("configure", {
				"event": events[i], "attacker": symbols[i], "victim": "R" if i == 3 else "Q",
				"promotion": "Q", "white": i % 2 == 0,
				"intense_lights": i % 2 == 0
			})
			for progress in [0.0, 0.3, 0.63, 0.77, 1.0, 0.63]:
				world.call("sample", progress)
			print(path, " ", events[i], " nodes=", world.get_child_count(), " build_ms=", Time.get_ticks_msec() - started)
			if OS.get_environment("WORLD_BLENDER_EXPORT") == "1" and i == 3:
				_export_obj(world, path)
			if capture:
				var phases := [0.35, 0.60, 0.75] if OS.get_environment("WORLD_CAPTURE_PHASES") == "1" else [[0.55, 0.70, 0.63, 0.73, 0.69][i]]
				for sample_phase in phases:
					world.call("sample", sample_phase)
					await process_frame
					await RenderingServer.frame_post_draw
					var image := root.get_texture().get_image()
					image.save_png("res://.godot/" + path + "_" + events[i] + "_" + str(roundi(sample_phase * 100)) + ".png")
			world.free()
			await process_frame
	quit()

func _export_obj(world: Node3D, path: String) -> void:
	# Export a representative set of generated triangles for a local Blender check.
	var output := FileAccess.open("res://.godot/" + path + "_check.obj", FileAccess.WRITE)
	if output == null:
		return
	var index := 1
	for node in world.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if not instance.is_visible_in_tree() or instance.mesh == null:
			continue
		var faces := instance.mesh.get_faces()
		if faces.is_empty() or faces.size() > 9000 or index + faces.size() > 25000:
			continue
		for vertex in faces:
			var point: Vector3 = instance.global_transform * vertex
			output.store_line("v %f %f %f" % [point.x, -point.z, point.y])
		for face in range(0, faces.size(), 3):
			output.store_line("f %d %d %d" % [index + face, index + face * 3 + 1, index + face * 3 + 2])
		index += faces.size()
	output.close()
