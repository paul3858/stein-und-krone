extends SceneTree
## Samples the live world director independently of its authored shot data.
## The graphical renderer is needed for complete MultiMesh wall visibility.

const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Roles := ["P", "N", "B", "R", "Q", "K"]
const Steps := 320
const Sizes := [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]
var failures := 0
var frames := 0
var minimum_clearance := 1.0
var largest_step := 0.0
var largest_at := ""

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 24:
			push_error("CIN-039 direction " + label)

func _run() -> void:
	var graphical := DisplayServer.get_name() != "headless"
	var worlds: Array = Worlds.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--world="):
			var requested := argument.trim_prefix("--world=")
			if not Worlds.has(requested):
				push_error("Unknown world " + requested)
				quit(1)
				return
			worlds = [requested]
	root.size = Sizes[0]
	for skin: String in worlds:
		for e in range(Events.size()):
			var event: String = Events[e]
			var label := skin + "/" + event
			var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
			root.add_child(world)
			world.configure({"skin_id": skin, "event": event,
				"attacker": Roles[(Worlds.find(skin) + e) % Roles.size()],
				"victim": "Q" if event == "capture_queen" else "R",
				"promotion": "N", "white": e % 2 == 0, "intense_lights": true})
			var camera: Camera3D = world.camera
			var saved := {}
			var previous := Vector3.ZERO
			var opening := Transform3D.IDENTITY
			var has_motion := false
			for i in range(Steps + 1):
				var p := float(i) / float(Steps)
				world.sample(p)
				var pose := camera.global_transform
				check(pose.origin.is_finite() and pose.basis.determinant() > 0.5,
					label + " finite camera at " + str(p))
				check(camera.fov >= 15.0 and camera.fov <= 85.0, label + " lens at " + str(p))
				if i == 0:
					opening = pose
				else:
					var step := pose.origin.distance_to(previous)
					if step > largest_step:
						largest_step = step
						largest_at = "%s %.4f" % [label, p]
					check(step < 1.1, "%s camera discontinuity at %.4f, step %.3f" % [label, p, step])
				previous = pose.origin
				has_motion = has_motion or pose.origin.distance_to(opening.origin) > 0.20
				if i in [32, 96, 160, 224, 288]:
					saved[i] = [pose, camera.fov]
				if graphical and i % 32 == 0:
					var aspect := float(root.size.x) / float(root.size.y)
					var fov := camera.fov
					if camera.keep_aspect == Camera3D.KEEP_WIDTH:
						fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
					var focus: Vector3 = world.to_global(world._camera_target)
					var clearance: float = world._camera_safety.clearance(pose.origin, focus,
						pose.basis.y, fov, aspect, camera.near)
					minimum_clearance = minf(minimum_clearance, clearance)
					check(clearance >= 0.9, "%s blocked at %.3f (%.2f)" % [label, p, clearance])
				frames += 1
			check(has_motion, label + " camera movement")
			for i: int in saved:
				world.sample(float(i) / float(Steps))
				var expected: Array = saved[i]
				check(camera.global_transform.is_equal_approx(expected[0]) and is_equal_approx(camera.fov, expected[1]),
					label + " seek at " + str(i))
			# Check framing in narrow layouts at the start, transformation, impact and return.
			for size: Vector2i in Sizes:
				root.size = size
				for p: float in [0.12, 0.28, 0.40, 0.48, 0.54, 0.61, 0.68, 0.78, 0.86, 0.97]:
					world.sample(p)
					var area := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(3.0)
					if graphical:
						var aspect := float(size.x) / float(size.y)
						var fov := camera.fov
						if camera.keep_aspect == Camera3D.KEEP_WIDTH:
							fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
						var focus: Vector3 = world.to_global(world._camera_target)
						var clearance: float = world._camera_safety.clearance(camera.global_position, focus,
							camera.global_basis.y, fov, aspect, camera.near)
						minimum_clearance = minf(minimum_clearance, clearance)
						check(clearance >= 0.9, "%s blocked at %s %.2f (%.2f)" % [label, size, p, clearance])
					for identity in world._identities:
						if not identity.is_visible_in_tree():
							continue
						for part: Node in identity.themed_form.find_children("*", "MeshInstance3D", true, false):
							var mesh := part as MeshInstance3D
							if not mesh.is_visible_in_tree() or mesh.mesh == null:
								continue
							var center := mesh.global_transform * mesh.mesh.get_aabb().get_center()
							if center.y < 0.12:
								continue
							var pixel := camera.unproject_position(center)
							check(not camera.is_position_behind(center) and pixel.is_finite() and area.has_point(pixel),
								"%s framing %s %.2f" % [label, size, p])
			root.size = Sizes[0]
			world.free()
		await process_frame
	print("CIN-039 direction frames=", frames, " max_step=", largest_step, " at=", largest_at,
		" min_clearance=", minimum_clearance, " graphical=", graphical, " failures=", failures)
	quit(1 if failures or frames != worlds.size() * Events.size() * (Steps + 1) else 0)
