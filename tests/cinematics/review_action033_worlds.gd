extends SceneTree
## Graphical-renderer integration check. Actual scene meshes and camera paths
## are used, including MultiMesh transforms. Run with Compatibility or Forward+.

const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const POSES := [0.12, 0.21, 0.31, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90, 0.96]
var failures := 0
var frames := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("ACTION-033 world camera requires a rendering server")
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	for skin: String in SKINS:
		var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
		var world = script.new()
		root.add_child(world)
		var begin := Time.get_ticks_usec()
		world.configure({"skin_id": skin, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "white": true, "intense_lights": true})
		var build_ms := float(Time.get_ticks_usec() - begin) / 1000.0
		var max_ms := 0.0
		var sum_ms := 0.0
		var min_clear := 1.0
		for p: float in POSES:
			begin = Time.get_ticks_usec()
			world.sample(p)
			var elapsed := float(Time.get_ticks_usec() - begin) / 1000.0
			max_ms = maxf(max_ms, elapsed)
			sum_ms += elapsed
			var camera: Camera3D = world.camera
			var focus: Vector3 = world.to_global(world._camera_target)
			var clear: float = world._camera_safety.clearance(camera.global_position, focus,
				camera.global_basis.y.normalized(), camera.fov,
				float(root.size.x) / float(root.size.y), camera.near)
			min_clear = minf(min_clear, clear)
			if not camera.global_position.is_finite() or clear < 0.99:
				failures += 1
				push_error("ACTION-033 world %s %.2f clearance %.3f" % [skin, p, clear])
			frames += 1
		print("ACTION-033 world %s build_ms=%.2f sample_avg_ms=%.2f sample_max_ms=%.2f min_clear=%.3f" % [
			skin, build_ms, sum_ms / POSES.size(), max_ms, min_clear])
		world.free()
	print("ACTION-033 world frames=", frames, " failures=", failures)
	quit(1 if failures or frames != SKINS.size() * POSES.size() else 0)
