extends SceneTree
## Compare room-local shared shaders against the former per-material allocation.
## Requires a renderer. The reference keeps all material parameters unchanged.

const Forest := preload("res://cinematics/world_forest.gd")
const Coral := preload("res://cinematics/world_coral.gd")

class ForestReference extends "res://cinematics/world_forest.gd":
	func woodland_surface(low: Color, high: Color, is_bark: bool) -> ShaderMaterial:
		var shader := Shader.new()
		shader.code = WOODLAND_SHADER_CODE
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("low", low)
		material.set_shader_parameter("high", high)
		material.set_shader_parameter("bark_mode", is_bark)
		return material

class CoralReference extends "res://cinematics/world_coral.gd":
	func porous_surface(base: Color, rim: Color, stone: bool) -> ShaderMaterial:
		var shader := Shader.new()
		shader.code = POROUS_SHADER_CODE
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("base_color", base)
		material.set_shader_parameter("rim_color", rim)
		material.set_shader_parameter("stone", stone)
		return material

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("PERF041 " + label)

func surfaces(world: Node, skin: String) -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	var method := "woodland_surface" if skin == "forest" else "porous_surface"
	for i in range(3):
		result.append(world.call(method, Color(0.1 + i * 0.1, 0.2, 0.3),
			Color(0.4, 0.5 + i * 0.1, 0.6), i == 0) as ShaderMaterial)
	return result

func measure_allocations(source, skin: String) -> int:
	var started := Time.get_ticks_usec()
	for _i in range(30):
		var world: Node = source.new()
		var materials := surfaces(world, skin)
		materials.clear()
		world.free()
	return Time.get_ticks_usec() - started

func measure_scene(source, skin: String) -> int:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(640, 400)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var started := Time.get_ticks_usec()
	for _i in range(3):
		var world: Node = source.new()
		viewport.add_child(world)
		world.call("configure", {"skin_id": skin, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "white": true, "intense_lights": true, "screen_shake": false})
		world.free()
	var elapsed := Time.get_ticks_usec() - started
	viewport.free()
	return elapsed

func capture(source, skin: String, pose: float) -> Image:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(640, 400)
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world: Node = source.new()
	viewport.add_child(world)
	world.call("configure", {"skin_id": skin, "event": "capture_queen", "attacker": "N",
		"victim": "Q", "white": true, "intense_lights": true, "screen_shake": false})
	world.call("sample", pose)
	for _i in range(3):
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	await process_frame
	return image

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("PERF041 requires a graphics renderer")
		quit(1)
		return
	for skin: String in ["forest", "coral"]:
		var shared = Forest if skin == "forest" else Coral
		var reference = ForestReference if skin == "forest" else CoralReference
		var instance: Node = shared.new()
		var mats := surfaces(instance, skin)
		check(mats[0].shader == mats[1].shader and mats[1].shader == mats[2].shader, skin + " shared shader")
		var parameter := "low" if skin == "forest" else "base_color"
		check(mats[0].get_shader_parameter(parameter) != mats[1].get_shader_parameter(parameter), skin + " separate parameters")
		mats.clear()
		instance.free()
		for round_index in range(4):
			var shared_us: int
			var reference_us: int
			if round_index % 2 == 0:
				reference_us = measure_allocations(reference, skin)
				shared_us = measure_allocations(shared, skin)
			else:
				shared_us = measure_allocations(shared, skin)
				reference_us = measure_allocations(reference, skin)
			print("PERF041 shader ", skin, " round=", round_index, " reference_us=", reference_us, " shared_us=", shared_us)
		if "--scene-only" in OS.get_cmdline_user_args():
			for round_index in range(4):
				var shared_us: int
				var reference_us: int
				if round_index % 2 == 0:
					reference_us = measure_scene(reference, skin)
					shared_us = measure_scene(shared, skin)
				else:
					shared_us = measure_scene(shared, skin)
					reference_us = measure_scene(reference, skin)
				print("PERF041 scene ", skin, " round=", round_index, " reference_us=", reference_us, " shared_us=", shared_us)
			continue
		for pose: float in [0.12, 0.36, 0.64, 0.82]:
			var before := await capture(reference, skin, pose)
			var after := await capture(shared, skin, pose)
			check(before != null and after != null and before.get_size() == after.get_size(), skin + " image size")
			if before == null or after == null:
				continue
			before.convert(Image.FORMAT_RGBA8)
			after.convert(Image.FORMAT_RGBA8)
			var a := before.get_data()
			var b := after.get_data()
			var changed := 0
			for i in range(0, mini(a.size(), b.size()), 4):
				if maxi(absi(int(a[i]) - int(b[i])), maxi(absi(int(a[i+1]) - int(b[i+1])), absi(int(a[i+2]) - int(b[i+2])))) > 2:
					changed += 1
			print("PERF041 image ", skin, " pose=", pose, " changed_pixels=", changed, "/", a.size() / 4)
			check(changed < maxi(1, int(a.size() / 4 * 0.001)), skin + " image difference")
	print("PERF041 shader failures=", failures)
	quit(1 if failures else 0)
