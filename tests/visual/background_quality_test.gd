extends SceneTree
## Deterministic frame-time and decorative-only quality checks.

const Quality = preload("res://background_quality.gd")
const Hall = preload("res://stone_hall.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("BACKGROUND QUALITY: " + message)


func _feed(quality, seconds: float, frames: int) -> void:
	for i in range(frames):
		quality.sample(seconds)


func _run() -> void:
	var quality = Quality.new()
	_feed(quality, 1.0 / 30.0, 30)
	_check(not quality.reduced, "Short slowdown reduced quality")
	quality.sample(2.0)
	_check(not quality.reduced, "Suspension reduced quality")
	_feed(quality, 0.75, 4)
	_check(quality.reduced, "Repeated very long frames did not reduce quality")
	_feed(quality, 1.0 / 60.0, 480)
	_check(not quality.reduced, "Quality did not recover after very long frames")
	_feed(quality, 1.0 / 30.0, 150)
	_check(quality.reduced, "Sustained low frame rate did not reduce quality")
	_feed(quality, 1.0 / 50.0, 500)
	_check(quality.reduced, "Hysteresis failed at intermediate frame rate")
	_feed(quality, 1.0 / 60.0, 480)
	_check(not quality.reduced, "Stable frame rate did not restore quality")
	_feed(quality, 1.0 / 30.0, 150)
	_check(quality.reduced, "Second reduction failed")
	_check(quality.set_enabled(false) and not quality.reduced, "Disabling automatic quality did not restore")
	_feed(quality, 1.0 / 20.0, 300)
	_check(not quality.reduced, "Disabled automation changed quality")

	var hall = Hall.new()
	hall.gameplay = true
	for i in range(300):
		hall._process(1.0 / 20.0)
	_check(not hall.background_quality.reduced, "Headless frame times affected quality")
	hall.set_background_quality_auto(false)
	_check(not hall.background_quality.enabled, "Internal override failed")
	hall.free()

	var pack = load("res://forge_presentation.tres")
	var builder = pack.arena_script.new()
	var arena = builder.create_geometry(pack.palette)
	builder.free()
	root.add_child(arena)
	await arena.prepare_playable(pack.palette)
	var protected := MeshInstance3D.new()
	protected.mesh = BoxMesh.new()
	protected.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	arena.add_child(protected)
	arena.set_background_reduced(true)
	await arena.finish_playable()
	var late_group: Node3D = arena._scenery_group(Vector3.ZERO)
	var proxy := MeshInstance3D.new()
	proxy.mesh = BoxMesh.new()
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	late_group.add_child(proxy)
	arena.scenery_reveal.mark_ready(late_group)
	_check(not proxy.visible and proxy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"Shadow-only proxy became visible")
	_check(protected.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "Protected geometry changed")
	var shadow_count := 0
	for group: Node3D in arena.scenery_reveal.ready_groups:
		for instance: GeometryInstance3D in group.find_children("*", "GeometryInstance3D", true, false):
			_check(instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				or (instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and not instance.visible),
				"Late scenery still casts shadows")
			if instance.has_meta("background_shadow_mode"):
				shadow_count += 1
	_check(shadow_count > 0, "No scenery shadows were registered")
	var polish = load("res://polish_profile.tres")
	arena.set_motion(false, 0.0)
	arena.present(1.0, true, polish)
	_check(not arena.motes.is_empty(), "Forge particles missing")
	for particles: GPUParticles3D in arena.motes:
		_check(not particles.visible and not particles.emitting, "Reduced particles active")
	arena.set_motion(true, 0.0)
	arena.set_background_reduced(false)
	_check(proxy.visible and proxy.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"Shadow-only proxy did not recover")
	for particles: GPUParticles3D in arena.motes:
		_check(not particles.visible and not particles.emitting, "Manual reduced motion was overridden")
	for group: Node3D in arena.scenery_reveal.ready_groups:
		for instance: GeometryInstance3D in group.find_children("*", "GeometryInstance3D", true, false):
			_check(not instance.has_meta("background_shadow_mode"), "Shadow mode was not restored")
	arena.set_motion(false, 0.0)
	for particles: GPUParticles3D in arena.motes:
		_check(particles.visible and particles.emitting, "Particles did not recover")
	arena.present(1.0, false, polish)
	for particles: GPUParticles3D in arena.motes:
		_check(not particles.visible and not particles.emitting, "Manual light setting was overridden")
	arena.free()

	for theme: String in ["coral", "astral", "porcelain", "jade", "aurora"]:
		pack = load("res://" + theme + "_presentation.tres")
		builder = pack.arena_script.new()
		arena = builder.create_geometry(pack.palette)
		builder.free()
		root.add_child(arena)
		arena.set_background_reduced(true)
		await arena.prepare_playable(pack.palette)
		_check(is_instance_valid(arena.floor_projection) and not arena.floor_projection.visible, theme + " late projection")
		arena.present(1.0, false, polish)
		arena.set_background_reduced(false)
		_check(arena.floor_projection.visible, theme + " projection did not recover")
		var material: ShaderMaterial = arena.floor_projection.material_override
		_check(is_equal_approx(float(material.get_shader_parameter("strength")), 0.18), theme + " light setting changed")
		arena.free()
	print("BACKGROUND QUALITY TEST Fehler=", failures)
	quit(1 if failures else 0)
