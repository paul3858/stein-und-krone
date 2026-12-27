extends SceneTree
## CIN-038. Deterministic clockwork gallery, linkage and lighting checks.
const World := preload("res://cinematics/world_clockwork.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 " + label)

func _state(world) -> Array:
	var state: Array = []
	for dial: Dictionary in world.dial_windows:
		state.append((dial.hand as Node3D).transform)
	for link: Dictionary in world.drive_links:
		state.append((link.slider as Node3D).transform)
		state.append((link.pinion as Node3D).transform)
	state.append(world.camera.transform)
	return state

func _run() -> void:
	for event: String in EVENTS:
		for lights: bool in [true, false]:
			var world = World.new()
			root.add_child(world)
			world.configure({"skin_id": "clockwork", "event": event, "attacker": "N",
				"victim": "Q", "promotion": "N", "white": lights, "intense_lights": lights,
				"screen_shake": lights})
			check(world.dial_windows.size() == 6 and world.drive_links.size() == 4, event + " assemblies")
			world.sample(0.57)
			var first := _state(world)
			world.sample(0.12)
			world.sample(0.57)
			var second := _state(world)
			check(first.size() == second.size(), event + " state count")
			for i in range(mini(first.size(), second.size())):
				var a: Transform3D = first[i]
				var b: Transform3D = second[i]
				check(a.is_finite() and a.is_equal_approx(b), event + " seek " + str(i))
			world.sample(1.0)
			for dial: Dictionary in world.dial_windows:
				check(absf((dial.hand as Node3D).rotation.z) < 0.0001, event + " dial reset")
			for link: Dictionary in world.drive_links:
				check(absf((link.slider as Node3D).position.z - 1.58) < 0.0001, event + " link reset")
			if not lights:
				check(is_zero_approx(world.flash.light_energy) and is_zero_approx(world.sweep_light.light_energy),
				event + " reduced lights")
			world.free()
	print("CIN-038 clockwork gallery failures=", failures)
	quit(1 if failures else 0)