extends SceneTree

var failures := 0
var cases := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("QA-041 shaders " + label)

func _initialize() -> void:
	_run.call_deferred()

func exercise(skin: String) -> WeakRef:
	var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
	var first = script.new()
	var second = script.new()
	root.add_child(first)
	root.add_child(second)
	for world in [first, second]:
		world.configure({"skin_id": skin, "event": "capture_queen", "attacker": "N",
			"victim": "Q", "intense_lights": false})
	var a: ShaderMaterial = first.bark if skin == "forest" else first.limestone
	var b: ShaderMaterial = first.heart if skin == "forest" else first.red
	var c: ShaderMaterial = first.moss if skin == "forest" else first.orange
	var d: ShaderMaterial = second.bark if skin == "forest" else second.limestone
	var low := "low" if skin == "forest" else "base_color"
	var mode := "bark_mode" if skin == "forest" else "stone"
	check(a != b and b != c and a != c and a.shader == b.shader and b.shader == c.shader, skin + " shared shader distinct materials")
	check(a.shader != d.shader, skin + " room ownership")
	var original_b = b.get_shader_parameter(low)
	var original_c = c.get_shader_parameter(mode)
	var original_d = d.get_shader_parameter(low)
	a.set_shader_parameter(low, Color.MAGENTA)
	a.set_shader_parameter(mode, false)
	check(b.get_shader_parameter(low) == original_b and c.get_shader_parameter(mode) == original_c and
		d.get_shader_parameter(low) == original_d, skin + " parameter isolation")
	for p: float in [0.0, 0.3, 0.6, 0.9, 0.2, 1.0]:
		first.sample(p)
		check(a.shader == b.shader and b.get_shader_parameter(low) == original_b, skin + " seek isolation")
		cases += 1
	var shader_weak: WeakRef = weakref(a.shader)
	var world_weak: WeakRef = weakref(first)
	first.free()
	second.free()
	check(world_weak.get_ref() == null, skin + " world freed")
	check(shader_weak.get_ref() != null and a.shader != null, skin + " material retains shader")
	return shader_weak

func _run() -> void:
	for skin: String in ["forest", "coral"]:
		var shader_weak := exercise(skin)
		await process_frame
		check(shader_weak.get_ref() == null, skin + " shader released")
	print("QA-041 shaders cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
