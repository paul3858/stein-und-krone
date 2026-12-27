extends SceneTree
## Experimental Compatibility warmup, with identical scene and final poses.
## Run with -- --skin=stone --mode=full|groups. Use a fresh APPDATA per run.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const BoardModels := preload("res://cinematics/film_board_models.gd")
const Base := preload("res://cinematics/world_base.gd")
const GROUPS := 4

func _initialize() -> void:
	_run.call_deferred()

func material_key(material: Material) -> String:
	if material is ShaderMaterial and material.shader != null:
		return "shader:" + str(material.shader.get_instance_id())
	if material is BaseMaterial3D:
		var m := material as BaseMaterial3D
		# StandardMaterial generates shader variants from feature flags.
		return str("standard:", m.shading_mode, ":", m.transparency, ":", m.cull_mode,
			":", m.normal_enabled, ":", m.emission_enabled, ":", m.ao_enabled,
			":", m.albedo_texture != null, ":", m.metallic_texture != null,
			":", m.roughness_texture != null, ":", m.vertex_color_use_as_albedo)
	return "default:" + (material.get_class() if material != null else "none")

func geometry_key(node: GeometryInstance3D) -> String:
	var material := node.material_override
	if material == null and node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			material = mesh_node.get_active_material(0)
	elif material == null and node is MultiMeshInstance3D:
		var multi := (node as MultiMeshInstance3D).multimesh
		if multi != null and multi.mesh != null and multi.mesh.get_surface_count() > 0:
			material = multi.mesh.surface_get_material(0)
	return material_key(material)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Graphics renderer required")
		quit(1)
		return
	var skin := "stone"
	var mode := "full"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="): skin = arg.trim_prefix("--skin=")
		if arg.begins_with("--mode="): mode = arg.trim_prefix("--mode=")
	if skin not in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS or mode not in ["full", "groups"]:
		push_error("Invalid arguments")
		quit(1)
		return
	var host := Node3D.new()
	host.hide()
	root.add_child(host)
	var stage := BoardModels.create_stage(skin, host)
	for role: String in Manifest.ROLES:
		stage.call("prepare_piece", role)
		stage.call("prepare_piece", role.to_lower())
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(1280, 800)
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world := (load("res://cinematics/world_%s.gd" % skin) as GDScript).new() as Node3D
	viewport.add_child(world)
	world.call("configure", {"skin_id": skin, "event": "capture_queen", "attacker": "N",
		"victim": "Q", "intense_lights": true, "screen_shake": false, "_profile_build": true,
		"piece_factory": Callable(stage, "make_piece"), "piece_factory_id": stage.get_instance_id()})
	var entries := []
	if mode == "groups":
		for obj in world.find_children("*", "GeometryInstance3D", true, false):
			var node := obj as GeometryInstance3D
			var key := geometry_key(node)
			# The same shader family is drawn together, avoiding duplicate compiles.
			entries.append([node, node.get_layer_mask(), absi(key.hash()) % GROUPS])
	var times: Array[int] = []
	var started := Time.get_ticks_usec()
	for pose: float in [0.12, 0.36, Base.audio_contact_beat("capture_queen") + 0.025, 0.82]:
		world.call("sample", pose)
		for lane in range(GROUPS if mode == "groups" else 1):
			for entry: Array in entries:
				entry[0].set_layer_mask(entry[1] if entry[2] == lane else 0)
			var frame_started := Time.get_ticks_usec()
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			times.append(Time.get_ticks_usec() - frame_started)
	for entry: Array in entries:
		entry[0].set_layer_mask(entry[1])
	var peak := 0
	for t: int in times: peak = maxi(peak, t)
	print("PERF041 skin=", skin, " mode=", mode, " total_ms=", float(Time.get_ticks_usec() - started) / 1000.0,
		" max_frame_ms=", float(peak) / 1000.0, " frames_us=", times, " nodes=", entries.size())
	viewport.queue_free()
	host.queue_free()
	await process_frame
	quit()
