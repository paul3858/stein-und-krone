extends SceneTree
## Ensures every authored room keeps the same final environment when the
## redundant default environment is omitted. Timings include construction.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const Base := preload("res://cinematics/world_base.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _environment(env: Environment) -> Array:
	return [env.background_mode, env.background_color, env.ambient_light_source, env.ambient_light_color,
		env.ambient_light_energy, env.tonemap_mode, env.sky, env.reflected_light_source,
		env.glow_enabled, env.glow_intensity, env.ssao_enabled, env.fog_enabled, env.fog_density]

func _build(script: GDScript, context: Dictionary, old_default: bool) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world = script.new()
	viewport.add_child(world)
	var start := Time.get_ticks_usec()
	if old_default:
		world.data = context.duplicate()
		world.set_atmosphere(Color("#152026"), Color("#e6d3ae"), 0.5)
	world.configure(context)
	var elapsed := Time.get_ticks_usec() - start
	var result := {"environment": _environment(world.world_environment.environment), "elapsed": elapsed}
	viewport.free()
	return result

func _run() -> void:
	var old_total := 0
	var new_total := 0
	# First pass warms shared resources. Alternate order on measured passes.
	for pass_index in range(3):
		for i in range(IDS.size()):
			var id: String = IDS[i]
			var script := load("res://cinematics/world_%s.gd" % id) as GDScript
			var context := {"skin_id": id, "event": "capture_queen", "attacker": "N", "victim": "Q",
				"intense_lights": true, "screen_shake": true}
			var before: Dictionary
			var after: Dictionary
			if (pass_index + i) % 2 == 0:
				before = _build(script, context, true)
				after = _build(script, context, false)
			else:
				after = _build(script, context, false)
				before = _build(script, context, true)
			if before.environment != after.environment:
				push_error("CIN-038 environment differs for " + id)
				failures += 1
			if pass_index > 0:
				old_total += int(before.elapsed)
				new_total += int(after.elapsed)
			await process_frame
	var fallback := _build(Base, {"skin_id": "", "event": "mate"}, false)
	if fallback.environment.is_empty():
		push_error("CIN-038 missing default environment")
		failures += 1
	print("CIN-038 atmosphere worlds=", IDS.size(), " failures=", failures,
		" old_total_us=", old_total, " new_total_us=", new_total, " renderer=", DisplayServer.get_name())
	quit(1 if failures else 0)
