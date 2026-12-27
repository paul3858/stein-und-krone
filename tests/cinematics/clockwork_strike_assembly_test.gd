extends SceneTree
## Film-only strike attachment follows the real attacker and returns deterministically.

const World := preload("res://cinematics/world_clockwork.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CLOCKWORK ASSEMBLY " + label)

func _run() -> void:
	for event: String in ["capture_rook", "capture_queen", "mate"]:
		for symbol: String in ["P", "N", "B", "R", "Q", "K"]:
			var world = World.new()
			root.add_child(world)
			world.configure({"skin_id": "clockwork", "event": event, "attacker": symbol,
				"white": true, "intense_lights": false, "mate_capture": event == "mate"})
			var rig = world.strike_assembly
			_check(rig != null, event + symbol + " built")
			if rig == null:
				world.free()
				continue
			var hit: float = world.contact_beat(event, "clockwork")
			world._sample_scene(0.0)
			_check(not rig.visible, event + symbol + " initially hidden")
			world._sample_scene(0.39)
			var wound: Vector3 = rig._ram.position
			world._sample_scene(hit)
			var extended: Vector3 = rig._ram.position
			var rotor: float = rig._rotor.rotation.z
			_check(rig.visible, event + symbol + " visible at contact")
			_check(rig.get_parent() == world.actors[0].root and
				rig.global_position.is_equal_approx(world.actors[0].root.global_position),
				event + symbol + " follows attacker")
			_check(extended.z > wound.z + 0.4, event + symbol + " extends")
			world._sample_scene(0.82)
			_check(rig._ram.position.z < wound.z + 0.12, event + symbol + " retracted")
			world._sample_scene(1.0)
			_check(not rig.visible, event + symbol + " hidden after return")
			world._sample_scene(hit)
			_check(extended.is_equal_approx(rig._ram.position) and is_equal_approx(rotor, rig._rotor.rotation.z),
				event + symbol + " deterministic seek")
			world.free()
	print("CLOCKWORK ASSEMBLY cases=18 failures=", failures)
	quit(1 if failures else 0)
