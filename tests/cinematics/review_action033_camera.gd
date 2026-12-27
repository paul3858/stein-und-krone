extends SceneTree
## Independent analytic fixtures for cinematic camera occlusion. The expected
## intersections use the known box bounds, without the safety helper's tests.

const SAFETY_PATH := "res://cinematics/film_camera_safety.gd"
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-033 camera " + label)

func _box(parent: Node3D, at: Vector3, size: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.position = at
	parent.add_child(instance)
	return instance

func _run() -> void:
	if not ResourceLoader.exists(SAFETY_PATH):
		push_error("ACTION-033 missing camera safety")
		quit(1)
		return
	var safety_script := load(SAFETY_PATH) as GDScript
	var world := Node3D.new()
	root.add_child(world)
	var wall := _box(world, Vector3(0, 1.4, 2), Vector3(2, 3, 0.2))
	var safety = safety_script.new()
	safety.configure(world, [] as Array[Node3D])
	var eye := Vector3(0, 1.3, 4)
	var focus := Vector3(0, 1, 0)
	var clearance: float = safety.clearance(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)
	_check(clearance < 0.99, "wall blocks original view")
	var resolved: Vector3 = safety.resolve(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)
	var wall_bounds := AABB(Vector3(-1, -0.1, 1.9), Vector3(2, 3, 0.2))
	_check(resolved.is_finite() and resolved.distance_to(focus) > 0.15, "usable resolved eye")
	_check(wall_bounds.intersects_segment(focus, resolved) == null, "resolved sight line clear")
	_check(resolved.is_equal_approx(safety.resolve(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)), "repeatable seek")
	cases += 1
	# An offset view is unobstructed even when it passes through the wall's AABB
	# height and depth. This catches false positives for distant geometry.
	var side_eye := Vector3(4, 1.3, 4)
	var side_focus := Vector3(4, 1, 0)
	_check(wall_bounds.intersects_segment(side_focus, side_eye) == null, "fixture side clear")
	_check(float(safety.clearance(side_eye, side_focus, Vector3.UP, 43.0, 1.6, 0.08)) > 0.99, "side view clear")
	_check(side_eye.is_equal_approx(safety.resolve(side_eye, side_focus, Vector3.UP, 43.0, 1.6, 0.08)), "clear view preserved")
	cases += 1
	# The same wall in a translated MultiMesh exercises batched architecture.
	wall.free()
	var graphics := DisplayServer.get_name() != "headless"
	var multi := MultiMesh.new()
	var doorway: Node3D
	if graphics:
		var box := BoxMesh.new()
		box.size = Vector3(2, 3, 0.2)
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = box
		multi.instance_count = 2
		multi.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 2)))
		multi.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(8, 1.4, 2)))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multi
		world.add_child(batch)
		safety.configure(world, [] as Array[Node3D])
		_check(float(safety.clearance(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)) < 0.99, "batched wall blocks")
		resolved = safety.resolve(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)
		_check(wall_bounds.intersects_segment(focus, resolved) == null, "batched wall resolved")
		batch.free()
		cases += 1
	# A visible doorway must remain usable; an AABB-only solution would block
	# a combined mesh covering both sides. A moving panel must be refreshed.
	if graphics:
		multi.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(-2, 1.4, 2)))
		multi.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(2, 1.4, 2)))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multi
		doorway = batch
		world.add_child(doorway)
	else:
		# The headless dummy renderer cannot read MultiMesh instance transforms.
		_box(world, Vector3(-2, 1.4, 2), Vector3(2, 3, 0.2))
		_box(world, Vector3(2, 1.4, 2), Vector3(2, 3, 0.2))
	var panel := _box(world, Vector3(0, 1.4, 2), Vector3(1.0, 3, 0.2))
	safety.configure(world, [] as Array[Node3D])
	_check(float(safety.clearance(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)) < 0.99, "closed door")
	panel.position.x = 5.0
	_check(float(safety.clearance(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)) > 0.99, "moving door opens")
	_check(eye.is_equal_approx(safety.resolve(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)), "doorway preserved")
	panel.position.x = 0.0
	_check(float(safety.clearance(eye, focus, Vector3.UP, 43.0, 1.6, 0.08)) < 0.99, "moving door closes")
	cases += 1
	world.free()
	print("ACTION-033 camera cases=", cases, " failures=", failures)
	quit(1 if failures or cases != (4 if graphics else 3) else 0)
