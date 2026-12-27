extends SceneTree
## Standalone graphical experiment. Each invocation must start a fresh process.
## -- --skin=stone --mode=baseline|contact|pair|combined|wide|none --seconds=16
## The actual film viewport is warmed and then presented through a TextureRect.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const WorldBase := preload("res://cinematics/world_base.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical Compatibility renderer is required.")
		quit(2)
		return
	var skin := "stone"
	var mode := "baseline"
	var count := 72
	var seconds := 0.0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
		elif arg.begins_with("--mode="):
			mode = arg.trim_prefix("--mode=")
		elif arg.begins_with("--frames="):
			count = clampi(arg.trim_prefix("--frames=").to_int(), 20, 2000)
		elif arg.begins_with("--seconds="):
			seconds = clampf(arg.trim_prefix("--seconds=").to_float(), 1.0, 60.0)
	if skin not in Manifest.FIRST_WORLDS and skin not in Manifest.SECOND_WORLDS:
		quit(2)
		return
	if mode not in ["baseline", "contact", "pair", "combined", "wide", "none"]:
		quit(2)
		return
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var surface := TextureRect.new()
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for _i in range(3):
		await RenderingServer.frame_post_draw
	var context := {"skin_id": skin, "event": "capture_queen", "attacker": "N",
		"victim": "Q", "intense_lights": true, "screen_shake": false}
	var resources: Array[Resource] = []
	var paths := ["res://cinematics/world_%s.gd" % skin,
		Manifest.albedo_path(skin), Manifest.normal_path(skin),
		Manifest.physical_path(skin, "capture_queen")]
	for role: String in Manifest.sculpture_roles(context):
		paths.append(Manifest.sculpture_path(skin, role))
	paths.append_array(Manifest.room_paths(skin))
	for path: String in paths:
		if not path.is_empty() and ResourceLoader.exists(path):
			resources.append(ResourceLoader.load(path))
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world := (resources[0] as GDScript).new() as Node3D
	viewport.add_child(world)
	var configure_started := Time.get_ticks_usec()
	world.call("configure", context)
	var configure_ms := float(Time.get_ticks_usec() - configure_started) / 1000.0
	var contact := WorldBase.audio_contact_beat("capture_queen") + 0.025
	var poses: Array = []
	match mode:
		"baseline": poses = [0.12, 0.36, contact, 0.82]
		"contact": poses = [contact]
		"pair": poses = [0.12, contact]
		"combined", "wide": poses = [0.12, 0.36, contact, 0.82]
	var warm_ms: Array[float] = []
	var warm_start := Time.get_ticks_usec()
	if mode in ["combined", "wide"]:
		# This experimental union makes all observed visual instances visible
		# for one draw. Restore all flags before real playback.
		var seen := {}
		for pose: float in poses:
			world.call("sample", pose)
			_collect_visuals(world, seen)
		world.call("sample", contact)
		var flags := {}
		var counts := {}
		for visual: Node3D in seen:
			var cursor: Node3D = visual
			while is_instance_valid(cursor) and cursor != viewport:
				if not flags.has(cursor):
					flags[cursor] = cursor.visible
					cursor.visible = true
				cursor = cursor.get_parent() as Node3D
			if visual is MultiMeshInstance3D:
				var batch := (visual as MultiMeshInstance3D).multimesh
				if batch != null:
					counts[batch] = batch.visible_instance_count
					batch.visible_instance_count = -1
		var camera := viewport.get_camera_3d()
		if mode == "wide" and camera != null:
			camera.position = Vector3(0, 4.0, 7.5)
			camera.fov = 90.0
			camera.look_at(Vector3(0, 1.0, 0))
		var before := Time.get_ticks_usec()
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		warm_ms.append(float(Time.get_ticks_usec() - before) / 1000.0)
		for item: Node3D in flags:
			item.visible = flags[item]
		for batch: MultiMesh in counts:
			batch.visible_instance_count = counts[batch]
	else:
		for pose: float in poses:
			var before := Time.get_ticks_usec()
			world.call("sample", pose)
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			warm_ms.append(float(Time.get_ticks_usec() - before) / 1000.0)
	var warm_total_ms := float(Time.get_ticks_usec() - warm_start) / 1000.0
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world.call("sample", 0.0)
	# Match a transfer to the live film after the disabled prepared viewport.
	await RenderingServer.frame_post_draw
	surface.texture = viewport.get_texture()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var frame_ms: Array[float] = []
	var first := Time.get_ticks_usec()
	var previous := first
	if seconds > 0.0:
		Engine.max_fps = 60
	while true:
		var progress := float(frame_ms.size()) / float(count - 1)
		if seconds > 0.0:
			progress = float(Time.get_ticks_usec() - first) / (seconds * 1000000.0)
		world.call("sample", clampf(progress, 0.0, 1.0))
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_ms.append(float(now - previous) / 1000.0)
		previous = now
		if (seconds > 0.0 and progress >= 1.0) or (seconds <= 0.0 and frame_ms.size() >= count):
			break
	count = frame_ms.size()
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var peak := 0.0
	var peak_index := -1
	var first_peak := 0.0
	var opening_peak := 0.0
	var slow := 0
	for i in range(count):
		if frame_ms[i] > peak:
			peak = frame_ms[i]
			peak_index = i
		if i < 16:
			first_peak = maxf(first_peak, frame_ms[i])
		if i < 120:
			opening_peak = maxf(opening_peak, frame_ms[i])
		if frame_ms[i] > 33.3:
			slow += 1
	print("CIN-039 warmup skin=", skin, " mode=", mode, " renderer=",
		RenderingServer.get_current_rendering_method(), " configure_ms=", snappedf(configure_ms, 0.1),
		" warm_ms=", warm_ms, " warm_total_ms=", snappedf(warm_total_ms, 0.1),
		" first_ms=", snappedf(frame_ms[0], 0.1), " first16max_ms=", snappedf(first_peak, 0.1),
		" first120max_ms=", snappedf(opening_peak, 0.1), " over33ms=", slow,
		" p95_ms=", snappedf(sorted[clampi(ceili(count * 0.95) - 1, 0, count - 1)], 0.1),
		" peak_ms=", snappedf(peak, 0.1), " peak_frame=", peak_index)
	surface.texture = null
	viewport.free()
	quit()

func _collect_visuals(node: Node, result: Dictionary) -> void:
	if node is VisualInstance3D and (node as VisualInstance3D).is_visible_in_tree():
		result[node] = true
	for child: Node in node.get_children():
		_collect_visuals(child, result)
