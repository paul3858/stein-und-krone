extends SceneTree
## CPU-only comparison of visible clockwork scenes with and without construction
## of the superseded, hidden guardian meshes. No graphical renderer is required.

const World := preload("res://cinematics/world_clockwork.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() != "headless":
		push_error("Run this CPU comparison with --headless.")
		quit(2)
		return
	var times: Dictionary = {"legacy": [], "sculpted": []}
	var failures := 0
	for event: String in EVENTS:
		var reference: Array = []
		for sculpted: bool in [false, true]:
			var viewport := SubViewport.new()
			viewport.own_world_3d = true
			viewport.size = Vector2i(1280, 800)
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			root.add_child(viewport)
			var world := World.new()
			world._sculpted_guardians_enabled = sculpted
			viewport.add_child(world)
			var started := Time.get_ticks_usec()
			world.configure({"skin_id": "clockwork", "event": event, "attacker": "N",
				"victim": "Q", "promotion": "B", "white": true, "intense_lights": true,
				"screen_shake": true, "_profile_build": true})
			var elapsed := Time.get_ticks_usec() - started
			var label := "sculpted" if sculpted else "legacy"
			times[label].append(elapsed)
			print("CIN-039 clockwork CPU ", event, " ", label, " configure_us=", elapsed,
				" stages=", world.build_profile)
			var poses: Array = []
			for progress: float in [0.0, 0.30, 0.50, 0.64, 0.80, 0.98]:
				world.sample(progress)
				poses.append(_visible_signature(world))
			if sculpted:
				if poses != reference:
					push_error("Visible clockwork scene differs: " + event)
					failures += 1
			else:
				reference = poses
			viewport.free()
			await process_frame
	for label: String in times:
		var values: Array = times[label]
		values.sort()
		print("CIN-039 clockwork CPU ", label, " median_us=", values[values.size() / 2],
			" range_us=", values.front(), "..", values.back())
	print("CIN-039 clockwork visible comparison failures=", failures)
	quit(0 if failures == 0 else 1)

## Hidden legacy nodes do not contribute. Compare visible geometry, transforms,
## shadow settings, and every visible MultiMesh instance at each sampled pose.
func _visible_signature(node: Node) -> Array:
	var result: Array = []
	if node is MeshInstance3D and (node as MeshInstance3D).is_visible_in_tree():
		var part := node as MeshInstance3D
		var shape := part.mesh
		if shape != null:
			var surfaces: Array = []
			for i in range(shape.get_surface_count()):
				surfaces.append(hash(shape.surface_get_arrays(i)))
			result.append([part.global_transform, part.cast_shadow, shape.get_aabb(), surfaces])
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).is_visible_in_tree():
		var part := node as MultiMeshInstance3D
		var batch := part.multimesh
		if batch != null:
			result.append([part.global_transform, part.cast_shadow, batch.instance_count,
				batch.visible_instance_count, hash(batch.buffer)])
	elif node is Camera3D or node is Light3D:
		result.append([(node as Node3D).global_transform, node.get_class()])
	for child: Node in node.get_children():
		result.append_array(_visible_signature(child))
	return result
