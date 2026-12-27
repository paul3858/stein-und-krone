extends SceneTree
## Measures CPU construction separately from shader compilation and GPU drawing.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for skin: String in ["stone", "clockwork", "coral"]:
		var times: Array[int] = []
		for i in range(3):
			var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
			var world := script.new() as Node3D
			root.add_child(world)
			var start := Time.get_ticks_usec()
			world.call("configure", {"skin_id": skin, "event": "capture_queen",
				"attacker": "N", "victim": "Q", "white": true})
			times.append(Time.get_ticks_usec() - start)
			world.free()
			await process_frame
		print("ACTION-033 CPU ", skin, " build_us=", times)
	quit()
