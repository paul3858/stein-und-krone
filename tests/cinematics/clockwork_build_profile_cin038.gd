extends SceneTree
## Measures the authored clockwork construction without drawing or transferring
## the viewport. The profiling subclass is never loaded by the game.

const ProfileWorld := preload("res://tests/cinematics/clockwork_profile_world_cin038.gd")
const Preparation := preload("res://cinematics/film_preparation.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var baseline: Array = []
	var candidate: Array = []
	for run in range(4):
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.size = Vector2i(1280, 800)
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(viewport)
		var cached := run % 2 == 1
		var world := ProfileWorld.new()
		world._hall_bake_enabled = cached
		viewport.add_child(world)
		var start := Time.get_ticks_usec()
		world.configure({"skin_id": "clockwork", "event": "capture_queen", "attacker": "N",
			"victim": "Q", "white": true, "intense_lights": true, "screen_shake": true,
			"_profile_build": true})
		var elapsed := Time.get_ticks_usec() - start
		if world.scene_steps.size() != 8:
			push_error("CIN-038 clockwork profile: missing scene steps " + str(world.scene_steps))
			viewport.free()
			quit(1)
			return
		print("CIN-038 clockwork build run=", run, " renderer=", RenderingServer.get_current_rendering_method(),
			" display=", DisplayServer.get_name(), " baked=", cached, " configure_us=", elapsed,
			" build_stages_us=", world.build_profile, " scene_steps_us=", world.scene_steps)
		if DisplayServer.get_name() != "headless":
			var counters_before := Preparation._pipeline_counters()
			var draw_started := Time.get_ticks_usec()
			var rid := viewport.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			print("CIN-038 clockwork draw run=", run, " wall_us=", Time.get_ticks_usec() - draw_started,
				" cpu_ms=", RenderingServer.viewport_get_measured_render_time_cpu(rid),
				" gpu_ms=", RenderingServer.viewport_get_measured_render_time_gpu(rid),
				" pipelines_before=", counters_before, " after=", Preparation._pipeline_counters())
		if cached and (world._hall_bake_failed or world._hall_bake_index != world.HALL_BAKE_LAYOUT.size()):
			push_error("CIN-038 clockwork bake: missing surfaces")
			viewport.free()
			quit(1)
			return
		if run == 2:
			baseline = _geometry(world)
		elif run == 3:
			candidate = _geometry(world)
		viewport.free()
		await process_frame
	var same := baseline == candidate
	print("CIN-038 clockwork geometry matches=", same, " meshes=", baseline.size(), "/", candidate.size())
	quit(0 if same else 1)

func _geometry(root_node: Node) -> Array:
	var result: Array = []
	for child: Node in root_node.get_children():
		if child is MeshInstance3D:
			var shape := (child as MeshInstance3D).mesh
			if shape != null:
				var surfaces: Array = []
				for i in range(shape.get_surface_count()):
					surfaces.append(hash(shape.surface_get_arrays(i)))
				result.append([shape.get_aabb(), surfaces, (child as MeshInstance3D).transform])
		result.append_array(_geometry(child))
	return result
