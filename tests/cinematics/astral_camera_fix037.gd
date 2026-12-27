extends SceneTree
## FIX-037: bound board pieces, camera continuity and graphical frame bounds.

const Rules := preload("res://chess_rules.gd")
const World := preload("res://cinematics/world_astral.gd")
const SIZES := [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900), Vector2i(1920, 1080)]
const STEPS := 400
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FIX-037 " + message)

## The graphical renderer supplies the instance transforms of moving batches.
func outside_frame(identity: Node3D, cam: Camera3D) -> float:
	var viewport := cam.get_viewport().get_visible_rect().size
	var outside := 0.0
	for child: Node in identity.find_children("*", "GeometryInstance3D", true, false):
		var node := child as GeometryInstance3D
		if not node.is_visible_in_tree():
			continue
		var bounds: Array = []
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			bounds.append([node.global_transform, node.get_aabb()])
		elif node is MultiMeshInstance3D:
			var batch := (node as MultiMeshInstance3D).multimesh
			if batch == null or batch.mesh == null or batch.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			var count := batch.instance_count if batch.visible_instance_count < 0 else batch.visible_instance_count
			for i in range(count):
				bounds.append([node.global_transform * batch.get_instance_transform(i), batch.mesh.get_aabb()])
		for bound: Array in bounds:
			var box: AABB = bound[1]
			if not box.has_volume():
				continue
			for corner in range(8):
				var point: Vector3 = bound[0] * box.get_endpoint(corner)
				if cam.is_position_behind(point):
					return INF
				var pixel := cam.unproject_position(point)
				if not pixel.is_finite():
					return INF
				outside = maxf(outside, maxf(maxf(-pixel.x, -pixel.y), maxf(pixel.x - viewport.x, pixel.y - viewport.y)))
	return outside

func _run() -> void:
	var graphical := DisplayServer.get_name() != "headless"
	var prefix := "res://.godot/fix037-camera-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	game._change_visual_preferences(true, false, false)
	await game._prepare_match_start(game._find_skin("astral"), true)
	game.chess_position = Rules.from_fen("4k3/8/8/3q4/5N2/8/8/4K3 w - - 0 1")
	game.match_result = ""
	game._show_position(null, false)
	var move = game.chess_position.find_notation("f4d5")
	check(move != null, "legal fixture")
	if move == null:
		quit(1)
		return
	var lead: Node3D = game.pieces.get(move.source)
	var victim: Node3D = game.pieces.get(move.capture)
	var world = World.new()
	root.add_child(world)
	world.configure(game._film_context("capture_queen", "N", "Q", ""))
	var bound: bool = world.bind_originals([lead, victim])
	check(bound, "bind actual board pieces")
	if bound:
		var cam: Camera3D = world.camera
		for size: Vector2i in SIZES:
			root.size = size
			await process_frame
			var last := Transform3D.IDENTITY
			var max_position := 0.0
			var max_angle := 0.0
			var max_outside := 0.0
			var position_at := 0.0
			var angle_at := 0.0
			var seek := Transform3D.IDENTITY
			for i in range(STEPS + 1):
				var p := float(i) / float(STEPS)
				world.sample(p)
				var pose := cam.global_transform
				if i:
					var step := pose.origin.distance_to(last.origin)
					var angle := rad_to_deg(pose.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion()))
					if step > max_position:
						max_position = step
						position_at = p
					if angle > max_angle:
						max_angle = angle
						angle_at = p
				last = pose
				if i == 332:
					seek = pose
				if graphical and p >= 0.75 and p <= 0.89 and i % 4 == 0:
					for identity: Node3D in world._identities:
						max_outside = maxf(max_outside, outside_frame(identity, cam))
				if i % 100 == 0:
					await process_frame
			world.sample(0.83)
			check(cam.global_transform.is_equal_approx(seek), "deterministic seek " + str(size))
			check(max_position < 0.70, "position continuity " + str(size))
			check(max_angle < 12.0, "angle continuity " + str(size))
			if graphical:
				check(max_outside <= 2.0, "frame bounds " + str(size))
			print("FIX-037 camera ", size, " max_position=", max_position, " at=", position_at,
				" max_degrees=", max_angle, " at=", angle_at, " outside_px=", max_outside,
				" graphical=", graphical)
	world.release_originals()
	world.free()
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("FIX-037 camera failures=", failures)
	quit(1 if failures else 0)
