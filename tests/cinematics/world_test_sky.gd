extends SceneTree
## Local visual smoke test for the three sky worlds.
## Run with --headless --script res://tests/cinematics/world_test_sky.gd.
## Add -- --render for a windowed capture into .godot/sky-captures/<renderer>.

const WORLDS := ["astral", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
const TYPES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var capture := "--render" in OS.get_cmdline_user_args()
	var detail_frames := "--detail-frames" in OS.get_cmdline_user_args()
	var profile := "--profile" in OS.get_cmdline_user_args()
	var export_obj := "--export-obj" in OS.get_cmdline_user_args()
	var renderer := RenderingServer.get_current_rendering_method()
	if export_obj:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/sky-captures/blender"))
	if capture or profile:
		root.size = Vector2i(960, 600)
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/sky-captures/" + renderer))
	for world_name: String in WORLDS:
		var script: Script = load("res://cinematics/world_" + world_name + ".gd")
		if script == null:
			failures += 1
			continue
		for i in range(EVENTS.size()):
			var start := Time.get_ticks_msec()
			var world: Node3D = script.new()
			root.add_child(world)
			world.configure({"event": EVENTS[i], "attacker": TYPES[(i + 1) % TYPES.size()],
				"victim": "Q", "promotion": "B", "white": i % 2 == 0, "intense_lights": i % 2 == 0})
			for p: float in [0.0, 0.18, 0.38, 0.55, 0.62, 0.73, 0.82, 0.9, 1.0]:
				world.sample(p)
				if not world.camera.position.is_finite() or not world.camera.transform.is_finite():
					failures += 1
					printerr("Invalid camera: ", world_name, " ", EVENTS[i], " ", p)
			world.sample(0.35)
			var first_pose := _snapshot(world)
			world.sample(0.75)
			world.sample(0.35)
			var replay_pose := _snapshot(world)
			if first_pose != replay_pose:
				failures += 1
				printerr("Non-deterministic pose: ", world_name, " ", EVENTS[i])
			if export_obj and EVENTS[i] == "castle":
				world.sample(0.65)
				_export_geometry(world, world_name)
			if capture:
				var frames: Array = [0.35, 0.60, 0.75] if detail_frames else [0.65]
				for frame: float in frames:
					world.sample(frame)
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var img := root.get_texture().get_image()
					if img != null:
						var suffix := "_p%03d" % roundi(frame * 100.0) if detail_frames else ""
						img.save_png("res://.godot/sky-captures/" + renderer + "/" + world_name + "_" + EVENTS[i] + suffix + ".png")
					else:
						failures += 1
			if profile and EVENTS[i] == "capture_queen":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				Engine.max_fps = 0
				var rid := root.get_viewport_rid()
				RenderingServer.viewport_set_measure_render_time(rid, true)
				var times: Array[float] = []
				var cpu: Array[float] = []
				var gpu: Array[float] = []
				var stamp := Time.get_ticks_usec()
				for frame in range(150):
					world.sample(0.20 + 0.60 * float(frame % 60) / 59.0)
					await RenderingServer.frame_post_draw
					var now := Time.get_ticks_usec()
					if frame >= 30:
						times.append(float(now - stamp) / 1000.0)
						cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
						gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
					stamp = now
				times.sort()
				cpu.sort()
				gpu.sort()
				print("SKY PROFILE ", world_name, " ", renderer, " 960x600 frame_ms median/p95=", times[60], "/", times[113],
					" render_cpu_ms=", cpu[60], " render_gpu_ms=", gpu[60], " p95=", gpu[113],
					" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				RenderingServer.viewport_set_measure_render_time(rid, false)
			print("SKY ", world_name, " ", EVENTS[i], " build+sample_ms=", Time.get_ticks_msec() - start,
				" nodes=", _count_nodes(world), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) if capture else 0)
			world.free()
			await process_frame
		if not capture:
			for i in range(TYPES.size()):
				var world: Node3D = script.new()
				root.add_child(world)
				world.configure({"event": "promotion" if i < 4 else "mate", "attacker": TYPES[i],
					"promotion": TYPES[i], "white": i % 2 == 0, "intense_lights": i % 2 == 1})
				world.sample(0.58)
				var first: Transform3D = world.camera.transform
				world.sample(0.2)
				world.sample(0.58)
				if not first.is_equal_approx(world.camera.transform):
					failures += 1
					printerr("Non-deterministic camera: ", world_name, " ", TYPES[i])
				world.free()
				await process_frame
	print("SKY failures=", failures)
	quit(1 if failures else 0)

func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total

func _snapshot(node: Node) -> Array:
	var result: Array = []
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is Node3D:
			var spatial := current as Node3D
			result.append([spatial.transform, spatial.visible])
		if current is MultiMeshInstance3D:
			var batch := (current as MultiMeshInstance3D).multimesh
			for i in range(batch.instance_count):
				var t := batch.get_instance_transform(i)
				if not t.is_finite():
					failures += 1
				result.append(t)
		pending.append_array(current.get_children())
	return result

func _export_geometry(world: Node3D, world_name: String) -> void:
	var file := FileAccess.open("res://.godot/sky-captures/blender/" + world_name + ".obj", FileAccess.WRITE)
	if file == null:
		failures += 1
		return
	var pending: Array[Node] = [world]
	var offset := 1
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		if not node is Node3D or not (node as Node3D).is_visible_in_tree():
			continue
		if node is MeshInstance3D:
			var instance := node as MeshInstance3D
			if instance.mesh != null:
				offset += _write_mesh(file, instance.mesh, instance.global_transform, offset)
		elif node is MultiMeshInstance3D:
			var instance := node as MultiMeshInstance3D
			var batch := instance.multimesh
			if batch != null and batch.mesh != null:
				for i in range(batch.instance_count):
					offset += _write_mesh(file, batch.mesh, instance.global_transform * batch.get_instance_transform(i), offset)
	file.close()

func _write_mesh(file: FileAccess, shape: Mesh, transform: Transform3D, offset: int) -> int:
	var faces := shape.get_faces()
	if faces.is_empty():
		return 0
	file.store_line("o part_" + str(offset))
	var lines := PackedStringArray()
	for v: Vector3 in faces:
		var q: Vector3 = transform * v
		lines.append("v %f %f %f" % [q.x, q.y, q.z])
	for j in range(0, faces.size(), 3):
		lines.append("f %d %d %d" % [offset + j + 2, offset + j + 1, offset + j])
	file.store_string("\n".join(lines) + "\n")
	return faces.size()
