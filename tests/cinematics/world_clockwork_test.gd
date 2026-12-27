extends SceneTree
## Run with --headless --script res://tests/cinematics/world_clockwork_test.gd.
## Add -- --capture=res://.godot/clockwork-film to save rendered frames.

const WORLD = preload("res://cinematics/world_clockwork.gd")
var failures := 0
var capture := ""
var export_glb := ""
var benchmark := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		elif arg.begins_with("--export-glb="):
			export_glb = arg.trim_prefix("--export-glb=")
		elif arg == "--benchmark":
			benchmark = true
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _signature(node: Node) -> int:
	var value := 17
	if node is Node3D:
		var spatial := node as Node3D
		_check(spatial.transform.is_finite(), "Nonfinite transform at " + str(node.name))
		value = hash([spatial.transform, spatial.visible])
	if node is Light3D:
		value = hash([value, (node as Light3D).light_energy])
	if node is MultiMeshInstance3D:
		var mm := (node as MultiMeshInstance3D).multimesh
		value = hash([value, mm.visible_instance_count])
		for i in range(mm.visible_instance_count):
			value = hash([value, mm.get_instance_transform(i)])
	for child in node.get_children():
		value = hash([value, _signature(child)])
	return value

func _assign_owner(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_assign_owner(child, owner_node)

func _expand_multimeshes(node: Node) -> void:
	# glTF validation uses individual meshes for the instanced crown blades.
	for child in node.get_children():
		if child is MultiMeshInstance3D:
			var source := child as MultiMeshInstance3D
			var mm := source.multimesh
			var count := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			for i in range(count):
				var copy := MeshInstance3D.new()
				copy.mesh = mm.mesh
				copy.material_override = source.material_override
				node.add_child(copy)
				copy.transform = source.transform * mm.get_instance_transform(i)
			source.free()
		else:
			_expand_multimeshes(child)

func _export_models() -> void:
	var world = WORLD.new()
	root.add_child(world)
	world.configure({"event": "castle"})
	var stand := Node3D.new()
	root.add_child(stand)
	for i in range(6):
		var guardian: Dictionary = world._guardian(["P", "N", "B", "R", "Q", "K"][i], i % 2 == 0)
		var model: Node3D = guardian.root
		model.reparent(stand)
		model.position = Vector3(float(i % 3) * 3.0, 0, float(i / 3) * 3.0)
		world._pose_guardian(guardian, 1.0, 0.0, 0.5)
	_expand_multimeshes(stand)
	_assign_owner(stand, stand)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result := document.append_from_scene(stand, state)
	_check(result == OK, "glTF scene conversion failed")
	if result == OK:
		_check(document.write_to_filesystem(state, export_glb) == OK, "glTF export failed")
	stand.free()
	world.free()

func _benchmark() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var world = WORLD.new()
	root.add_child(world)
	var started := Time.get_ticks_usec()
	world.configure({"event": "capture_queen", "attacker": "N", "white": true, "intense_lights": true})
	var build_usec := Time.get_ticks_usec() - started
	var viewport_rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	var frame_ms: Array[float] = []
	var cpu_ms: Array[float] = []
	var gpu_ms: Array[float] = []
	var draw_calls: Array[int] = []
	var previous := Time.get_ticks_usec()
	for i in range(150):
		world.sample(0.20 + 0.60 * float(i % 60) / 59.0)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i >= 30:
			frame_ms.append(float(now - previous) / 1000.0)
			cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid))
			gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid))
			draw_calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		previous = now
	frame_ms.sort()
	cpu_ms.sort()
	gpu_ms.sort()
	draw_calls.sort()
	print("Clockwork benchmark, viewport ", root.size, ", build us ", build_usec,
		", frame ms median/p95 ", frame_ms[60], "/", frame_ms[114],
		", render CPU/GPU ms median ", cpu_ms[60], "/", gpu_ms[60],
		", draw calls median ", draw_calls[60])
	world.free()
	quit(0)

func _run() -> void:
	if benchmark:
		await _benchmark()
		return
	var count := 0
	var max_build_usec := 0
	if not capture.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(capture))
	for cue: String in ["castle", "promotion", "mate", "capture_rook", "capture_queen"]:
		for kind: String in ["P", "N", "B", "R", "Q", "K"]:
			for side in [true, false]:
				var world = WORLD.new()
				root.add_child(world)
				var started := Time.get_ticks_usec()
				world.configure({"event": cue, "attacker": kind, "victim": "Q",
					"promotion": kind, "white": side, "intense_lights": side, "screen_shake": side})
				max_build_usec = maxi(max_build_usec, Time.get_ticks_usec() - started)
				world.sample(0.61)
				var forward := _signature(world)
				world.sample(0.91)
				_signature(world)
				world.sample(0.13)
				_signature(world)
				world.sample(0.61)
				_check(forward == _signature(world), "Reverse sample mismatch " + cue + kind)
				_check(world.actors.size() == 2, "Missing actor " + cue)
				if not capture.is_empty() and kind == "Q" and side:
					for p: float in [0.20, 0.35, 0.60, 0.75, 0.89]:
						world.sample(p)
						await RenderingServer.frame_post_draw
						var image := root.get_texture().get_image()
						_check(image.save_png("%s/%s-%02d.png" % [capture, cue, roundi(p * 100)]) == OK,
							"Could not save frame")
				world.free()
				count += 1
	if not export_glb.is_empty():
		_export_models()
	for light_setting in [true, false]:
		for shake_setting in [true, false]:
			var world = WORLD.new()
			root.add_child(world)
			world.configure({"event": "mate", "attacker": "N", "intense_lights": light_setting,
				"screen_shake": shake_setting})
			world.sample(0.60)
			_check((world.sweep_light.light_energy > 0.0) == light_setting, "Sweep light setting ignored")
			_check((world.flash.light_energy > 0.0) == light_setting, "Flash setting ignored")
			_check(((world.actors[0].spark as MultiMeshInstance3D).multimesh.visible_instance_count > 0) == light_setting,
				"Spark setting ignored")
			world.free()
	print("Clockwork films: ", count, ", failures: ", failures, ", max build µs: ", max_build_usec)
	quit(0 if failures == 0 else 1)
