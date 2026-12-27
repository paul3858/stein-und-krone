extends SceneTree
## The clockwork reference has distinct seekable mechanisms for each role/style.
const World := preload("res://cinematics/world_clockwork.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 CLOCKWORK " + label)

func _run() -> void:
	var cases := 0
	for variant in range(3):
		for role: String in ["P", "N", "B", "R", "Q", "K"]:
			var world = World.new()
			root.add_child(world)
			world.configure({"skin_id": "clockwork", "event": "capture_queen",
				"attacker": role, "victim": "Q", "white": true, "film_variant": variant})
			var label := "%s/%d" % [role, variant]
			_check(world.role_mechanisms.size() == 2, label + " roles")
			world._sample_scene(0.37)
			var left: Node3D = world.hall_shutters[0].left
			var arm: Node3D = world.role_mechanisms[0]
			var first := [left.transform, arm.transform]
			world._sample_scene(0.61)
			_check(left.rotation.y > 0.3 and arm.visible, label + " active hall and armour")
			world._sample_scene(1.0)
			_check(not arm.visible and absf(left.rotation.y) < 0.001, label + " restored")
			world._sample_scene(0.37)
			_check(first[0].is_equal_approx(left.transform) and first[1].is_equal_approx(arm.transform),
				label + " deterministic seek")
			world.free()
			cases += 1
		for event: String in ["castle", "promotion", "mate"]:
			var world = World.new()
			root.add_child(world)
			world.configure({"skin_id": "clockwork", "event": event, "attacker": "R",
				"promotion": "B", "white": false, "film_variant": variant})
			for p: float in [0.0, 0.35, 0.62, 0.88, 1.0]:
				world._sample_scene(p)
				for actor: Dictionary in world.actors:
					_check((actor.root as Node3D).transform.is_finite(), event + " finite")
			world.free()
			cases += 1
	print("CIN-047 CLOCKWORK cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
