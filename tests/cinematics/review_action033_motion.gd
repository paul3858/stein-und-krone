extends SceneTree
## Independently samples the action rig at fixed world-space landmarks. Checks
## determinism, finite transforms, unequal motion intervals and thematic variety.

const Actions := preload("res://cinematics/guardian_actions.gd")
const Base := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-033 motion " + label)

func _poses(rig: Node3D) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for node: Node in rig.get_children():
		if node is MultiMeshInstance3D:
			var batch: MultiMesh = (node as MultiMeshInstance3D).multimesh
			for i in range(batch.instance_count):
				poses.append(batch.get_instance_transform(i))
	return poses

func _same(a: Array[Transform3D], b: Array[Transform3D]) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if not a[i].is_equal_approx(b[i]):
			return false
	return true

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("ACTION-033 motion requires a graphical renderer for MultiMesh transforms")
		quit()
		return
	var source := Vector3(-2, 0, 0)
	var target := Vector3(2, 0, 0)
	var signatures := {}
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var rig := Actions.create_action(skin, event, "N")
			root.add_child(rig)
			var contact: float = Base.contact_beat(event, skin)
			rig.call("sample_action", 0.20, source, target, contact, true)
			_check(not rig.visible, label + " hidden at start")
			var last: Array[Transform3D] = []
			var distances: Array[float] = []
			for p: float in [0.31, 0.35, 0.39, 0.43, 0.47, 0.51, 0.55, 0.59, 0.63, 0.67, 0.71, 0.75, 0.79]:
				rig.call("sample_action", p, source, target, contact, true)
				var poses := _poses(rig)
				_check(not poses.is_empty(), label + " geometry")
				var distance := 0.0
				for i in range(poses.size()):
					_check(poses[i].is_finite(), label + " finite pose")
					if i < last.size():
						distance += poses[i].origin.distance_to(last[i].origin)
				if not last.is_empty():
					distances.append(distance)
				last = poses
			var peak := 0.0
			var low := INF
			for distance: float in distances:
				peak = maxf(peak, distance)
				if distance > 0.001:
					low = minf(low, distance)
			_check(peak > 0.05 and low < INF and peak > low * 1.15, label + " variable motion")
			rig.call("sample_action", 0.50, source, target, contact, true)
			var first := _poses(rig)
			rig.call("sample_action", 0.72, source, target, contact, false)
			rig.call("sample_action", 0.50, source, target, contact, true)
			_check(_same(first, _poses(rig)), label + " repeatable seek")
			if event == "capture_queen":
				var signature := ""
				for pose: Transform3D in first:
					signature += str(pose.origin.snapped(Vector3.ONE * 0.01)) + "|"
				signatures[signature] = true
			rig.call("sample_action", 1.0, source, target, contact, true)
			_check(not rig.visible, label + " hidden at end")
			rig.free()
			cases += 1
	_check(signatures.size() == SKINS.size(), "distinct world motion")
	print("ACTION-033 motion cases=", cases, " themes=", signatures.size(), " failures=", failures)
	quit(1 if failures or cases != SKINS.size() * EVENTS.size() else 0)
