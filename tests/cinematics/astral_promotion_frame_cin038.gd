extends SceneTree
## CIN-038. The Astral promotion never exposes a half-cropped second figure.
## Mesh bounds are tested in the headless renderer. Multimesh transforms also
## require the graphical renderer and are covered by the visual review.

const World := preload("res://cinematics/world_astral.gd")
const SIZES := [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]
var failures := 0
var frames := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 Astral promotion " + label)

func _outside(identity: Node3D, camera: Camera3D) -> float:
	var size := camera.get_viewport().get_visible_rect().size
	var outside := 0.0
	for child: Node in identity.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box := mesh.get_aabb()
		if not box.has_volume():
			continue
		for i in range(8):
			var point := mesh.global_transform * box.get_endpoint(i)
			if camera.is_position_behind(point):
				return INF
			var pixel := camera.unproject_position(point)
			if not pixel.is_finite():
				return INF
			outside = maxf(outside, maxf(maxf(-pixel.x, -pixel.y), maxf(pixel.x - size.x, pixel.y - size.y)))
	return outside

func _run() -> void:
	for size: Vector2i in SIZES:
		root.size = size
		await process_frame
		for target: String in ["Q", "R", "B", "N"]:
			for light: bool in [true, false]:
				var world = World.new()
				root.add_child(world)
				world.configure({"skin_id": "astral", "event": "promotion", "attacker": "P",
					"promotion": target, "white": light})
				for i in range(101):
					var p := float(i) / 100.0
					world.sample(p)
					var outside := 0.0
					for identity: Node3D in world._identities:
						if identity.is_visible_in_tree():
							outside = maxf(outside, _outside(identity, world.camera))
					check(outside <= 2.0, "%s/%s/%s p=%.2f outside=%.2f" % [size, target, light, p, outside])
					frames += 1
				world.sample(0.0)
				check(world._identities[0].get_parent().visible and not world._identities[1].get_parent().visible,
					"seek to start")
				world.sample(1.0)
				check(not world._identities[0].get_parent().visible and world._identities[1].get_parent().visible,
					"return to final identity")
				world.free()
	print("CIN-038 Astral promotion frames=", frames, " failures=", failures)
	quit(1 if failures else 0)
