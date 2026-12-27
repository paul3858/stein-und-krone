extends SceneTree
## Checks the authored mechanical motion independently of the render clock.

const World := preload("res://cinematics/world_clockwork.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CLOCKWORK ACTION " + label)

func _pose(world: Node) -> Array:
	var result: Array = []
	for actor: Dictionary in world.actors:
		var root: Node3D = actor.root
		result.append(root.transform)
		result.append(root.visible)
	for rotor: Node3D in world.drive_rotors:
		result.append(rotor.transform)
	for petal: Node3D in world.drive_petals:
		result.append(petal.transform)
	return result

func _run() -> void:
	for event: String in EVENTS:
		var world = World.new()
		root.add_child(world)
		world.configure({"skin_id": "clockwork", "event": event, "attacker": "N",
			"victim": "Q" if event == "capture_queen" else "R", "promotion": "B",
			"white": true, "intense_lights": true})
		world._sample_scene(0.0)
		_check(not world.drive_rig.visible, event + " rig initially hidden")
		world._sample_scene(0.52)
		_check(world.drive_rig.visible, event + " rig engaged")
		var first := _pose(world)
		world._sample_scene(0.73)
		var moved := _pose(world)
		_check(first != moved, event + " action moves")
		world._sample_scene(0.52)
		_check(first == _pose(world), event + " deterministic seek")
		world._sample_scene(1.0)
		_check(not world.drive_rig.visible, event + " rig released")
		for p: float in [0.19, 0.34, 0.43, 0.54, 0.61, 0.73, 0.88, 0.97]:
			world._sample_scene(p)
			for actor: Dictionary in world.actors:
				_check((actor.root as Node3D).transform.is_finite(), event + " finite pose")
		world.free()
	print("CLOCKWORK ACTION events=", EVENTS.size(), " failures=", failures)
	quit(1 if failures else 0)
