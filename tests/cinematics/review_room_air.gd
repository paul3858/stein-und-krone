extends SceneTree
const WorldBase := preload("res://cinematics/world_base.gd")
## Structural checks for world-space air, shafts and deterministic particle poses.
## The headless run does not establish visual quality or GPU cost.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
var failures := 0
var cases := 0
var particle_readback := true

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 60:
			push_error("CINEMATIC-028 room air " + label)

func _particles(air, label: String) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	if not particle_readback:
		return result
	var multi: MultiMesh = air.particles.multimesh
	for i in range(multi.instance_count):
		var pose := multi.get_instance_transform(i)
		_check(pose.is_finite(), label + " particle finite")
		var pos := pose.origin
		_check(absf(pos.x) < 14.0 and absf(pos.z) < 14.0 and pos.y >= -0.1 and pos.y < 8.0,
			label + " particle bounds " + str(pos))
		var size := pose.basis.get_scale().abs()
		_check(size.x > 0.0 and size.y > 0.0 and size.z > 0.0 and size.length() < 0.4,
			label + " particle size " + str(size))
		result.append(pose)
	return result

func _equal(a: Array[Transform3D], b: Array[Transform3D]) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if not a[i].is_equal_approx(b[i]):
			return false
	return true

func _case(id: String, event: String, lighting: bool) -> int:
	var label := "%s/%s/lights=%s" % [id, event, lighting]
	var script = load("res://cinematics/world_%s.gd" % id)
	_check(script != null and script.can_instantiate(), label + " world load")
	if script == null or not script.can_instantiate():
		return 0
	var world = script.new()
	root.add_child(world)
	world.configure({"skin_id": id, "event": event, "attacker": "N", "victim": "Q",
		"promotion": "B", "white": true, "intense_lights": lighting, "screen_shake": false})
	var air = world._air
	_check(is_instance_valid(air) and air.get_parent() == world, label + " owned air")
	if not is_instance_valid(air):
		world.free()
		return 0
	_check(air.beams.size() >= 2 if lighting else air.beams.is_empty(), label + " light shafts option")
	_check(world.world_environment.environment.glow_enabled == lighting, label + " environment glow option")
	_check(is_instance_valid(air.particles) and air.particles.multimesh != null, label + " particle batch")
	if not is_instance_valid(air.particles) or air.particles.multimesh == null:
		world.free()
		return 0
	var count: int = air.particles.multimesh.instance_count
	_check(count >= 20 and count <= 100 and count == air.seeds.size(), label + " particle count")
	_check(air.particles.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, label + " particle shadows")
	world.sample(0.37)
	var first := _particles(air, label)
	var shafts: Array[Transform3D] = []
	for beam: MeshInstance3D in air.beams:
		_check(beam.transform.is_finite() and beam.mesh != null, label + " finite shaft")
		_check(beam.position.length() < 15.0 and beam.position.y > 0.0, label + " shaft bounds")
		_check(beam.material_override is ShaderMaterial, label + " shaft material")
		if beam.material_override is ShaderMaterial:
			var strength: float = (beam.material_override as ShaderMaterial).get_shader_parameter("strength")
			var progress: float = (beam.material_override as ShaderMaterial).get_shader_parameter("progress")
			var pattern: int = (beam.material_override as ShaderMaterial).get_shader_parameter("pattern")
			var scene_time := WorldBase.tempo_progress(0.37, event, id)
			_check(strength > 0.0 and strength < 0.5 and is_equal_approx(progress, scene_time), label + " shaft shader")
			_check(pattern == IDS.find(id), label + " shaft world pattern")
		shafts.append(beam.transform)
	world.sample(0.83)
	var later := _particles(air, label)
	if particle_readback:
		_check(not _equal(first, later), label + " particle motion")
	world.sample(-1.0)
	var start := _particles(air, label)
	world.sample(0.0)
	_check(_equal(start, _particles(air, label)), label + " lower clamp")
	world.sample(2.0)
	var end := _particles(air, label)
	world.sample(1.0)
	_check(_equal(end, _particles(air, label)), label + " upper clamp")
	world.sample(0.37)
	_check(_equal(first, _particles(air, label)), label + " deterministic particles")
	for i in range(shafts.size()):
		_check(shafts[i].is_equal_approx(air.beams[i].transform), label + " deterministic shaft")
	var air_ref: WeakRef = weakref(air)
	var batch_ref: WeakRef = weakref(air.particles.multimesh)
	var world_ref: WeakRef = weakref(world)
	world.free()
	_check(air_ref.get_ref() == null and world_ref.get_ref() == null and batch_ref.get_ref() == null,
		label + " resources released")
	cases += 1
	return count

func _run() -> void:
	particle_readback = DisplayServer.get_name() != "headless"
	var quick := OS.get_cmdline_user_args().has("--quick")
	if not particle_readback:
		print("Headless renderer has no reliable MultiMesh transform readback; particle pose checks require a renderer.")
	for id: String in IDS:
		for event: String in EVENTS:
			var full := _case(id, event, true)
			var reduced := _case(id, event, false)
			_check(reduced > 0 and reduced < full, id + "/" + event + " reduced particle count")
			if quick:
				break
		if quick:
			break
	print("CINEMATIC-028 room air cases=", cases, " particle_readback=", particle_readback, " failures=", failures)
	quit(1 if failures or cases != (2 if quick else IDS.size() * EVENTS.size() * 2) else 0)
