extends SceneTree
## CPU-only construction and absolute-sampling benchmark. GPU costs require a renderer.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _percentile(values: Array[float], fraction: float) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, ceili(float(sorted.size()) * fraction) - 1)]

func _run() -> void:
	var skip_id := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skip="):
			skip_id = arg.trim_prefix("--skip=")
	print("CINEMATIC-028 CPU PROFILE Godot=", Engine.get_version_info().string,
		" OS=", OS.get_name(), " headless=", DisplayServer.get_name(), " samples=120 builds=3")
	for id: String in IDS:
		if id == skip_id:
			continue
		var path := "res://cinematics/world_%s.gd" % id
		var script = load(path)
		if script == null:
			failures += 1
			push_error("Missing world " + id)
			continue
		var build_times: Array[float] = []
		var sample_times: Array[float] = []
		var node_count := 0
		var before_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		for repeat in range(3):
			var start := Time.get_ticks_usec()
			var world = script.new()
			root.add_child(world)
			world.configure({"skin_id": id, "event": "capture_queen", "attacker": "N", "victim": "Q",
				"promotion": "", "white": true, "intense_lights": true, "screen_shake": true})
			build_times.append(float(Time.get_ticks_usec() - start) / 1000.0)
			node_count = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - before_nodes
			for i in range(10):
				world.sample(float(i) / 9.0)
			for i in range(120):
				start = Time.get_ticks_usec()
				world.sample(float(i) / 119.0)
				sample_times.append(float(Time.get_ticks_usec() - start) / 1000.0)
			world.free()
			await process_frame
		var after_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if after_nodes > before_nodes + 2:
			failures += 1
			push_error("Node count did not recover for " + id)
		print("CPU ", id, " build_ms median/p95=", snappedf(_percentile(build_times, 0.5), 0.001), "/",
			snappedf(_percentile(build_times, 0.95), 0.001), " sample_ms median/p95=",
			snappedf(_percentile(sample_times, 0.5), 0.001), "/", snappedf(_percentile(sample_times, 0.95), 0.001),
			" nodes=", node_count, " residual=", after_nodes - before_nodes)
	print("CINEMATIC-028 CPU PROFILE failures=", failures)
	quit(1 if failures else 0)
