extends SceneTree
const IDS := ["winter", "coral", "astral"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0
var count := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func run() -> void:
	var start := Time.get_ticks_msec()
	for id: String in IDS:
		for variant in range(3):
			for event: String in EVENTS:
				var world = load("res://cinematics/world_%s.gd" % id).new()
				root.add_child(world)
				world.configure({"skin_id":id, "event":event, "attacker":"N", "victim":"Q",
					"promotion":"Q", "white":true, "intense_lights":true, "screen_shake":true,
					"film_variant":variant})
				world.sample(0.52)
				var rig = world.wca_architecture
				var first: Array = []
				for n: Node3D in rig.modules:
					first.append(n.transform)
					check(n.transform.is_finite(), id + " finite")
				check(rig.modules.size() >= 5, id + " modules")
				world.sample(0.97)
				world.sample(0.0)
				world.sample(0.52)
				for i in range(first.size()):
					check((rig.modules[i] as Node3D).transform.is_equal_approx(first[i]), id + " deterministic seek")
				world.sample(0.64)
				for n: Node3D in rig.modules:
					check(n.transform.is_finite(), id + " contact")
				world.free()
				count += 1
	print("WCA047 cases=", count, " failures=", failures, " elapsed_ms=", Time.get_ticks_msec()-start)
	quit(1 if failures else 0)
