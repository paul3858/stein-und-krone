extends SceneTree
## Standalone studio context, resource and seek checks. No match or display required.

const Studio := preload("res://tools/cinematic_studio.gd")
const Audio := preload("res://cinematics/film_audio.gd")
const Base := preload("res://cinematics/world_base.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(Studio.WORLDS == Audio.SKINS, "world list follows audio")
	check(Studio.world_path("../game") == "", "invalid world rejected")
	check(Studio.make_context("missing", "mate", "N", true, "Q", true, false).is_empty(), "invalid world")
	check(Studio.make_context("stone", "missing", "N", true, "Q", true, false).is_empty(), "invalid event")
	check(Studio.preview_size(Vector2(4000, 2000)) == Vector2i(1920, 960), "bounded aspect")
	check(Studio.preview_size(Vector2(800, 600)) == Vector2i(800, 600), "native size")
	var cases := 0
	for i in range(Studio.WORLDS.size()):
		var id: String = Studio.WORLDS[i]
		for event: String in Studio.EVENTS:
			var label := id + "/" + event
			var mate := event == "mate"
			var context := Studio.make_context(id, event, "N", i % 2 == 0, "B", true, false,
				mate, mate, "R")
			check(not context.is_empty(), label + " context")
			check(context.attacker == ("K" if event == "castle" else ("P" if event == "promotion" or mate else "N")), label + " actor")
			check(ResourceLoader.exists("res://audio/films/%s_%s.wav" % [id, event]), label + " score")
			var script := load(Studio.world_path(id)) as GDScript
			if script == null or not script.can_instantiate():
				check(false, label + " script")
				continue
			var world := script.new() as Node3D
			root.add_child(world)
			world.call("configure", context)
			var camera := world.get("camera") as Camera3D
			check(is_instance_valid(camera), label + " camera")
			world.call("sample", 0.37)
			var first := camera.transform
			world.call("sample", 0.82)
			world.call("sample", 0.37)
			check(camera.transform.is_finite() and first.is_equal_approx(camera.transform), label + " seek")
			world.call("sample", 1.0)
			world.free()
			cases += 1
	print("CIN-038 studio cases=", cases, " failures=", failures)
	quit(1 if failures or cases != Studio.WORLDS.size() * Studio.EVENTS.size() else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 studio " + label)
