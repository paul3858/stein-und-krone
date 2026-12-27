extends SceneTree
## Verify the three imperial, jade and aurora room designs and deterministic seeks.

const Room := preload("res://cinematics/world_pja_variants_047.gd")
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 PJA " + label)

func _pose(room: Node) -> Array:
	var result := []
	for child: Node in room.get_children():
		if child is Node3D:
			result.append([(child as Node3D).transform, (child as Node3D).visible])
	return result

func _run() -> void:
	for skin: String in ["porcelain", "jade", "aurora"]:
		for event: String in ["castle", "promotion", "capture_rook", "capture_queen", "mate"]:
			for variant in [1, 2]:
				var room := Room.new()
				root.add_child(room)
				room.configure(skin, event, variant)
				var label := "%s/%s/%s" % [skin, event, variant]
				_check(room.get_child_count() >= 4, label + " geometry")
				room.sample(0.43, 0.61)
				var before := _pose(room)
				room.sample(0.72, 0.61)
				_check(before != _pose(room), label + " motion")
				room.sample(0.43, 0.61)
				_check(before == _pose(room), label + " deterministic")
				room.sample(1.0, 0.61)
				for child: Node in room.get_children():
					_check(child is Node3D and not (child as Node3D).visible, label + " restored")
				room.free()
				cases += 1
	print("CIN-047 PJA cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
