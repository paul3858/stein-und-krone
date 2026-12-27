extends SceneTree
## Graphical visibility check for the authored, continuous camera paths.
## Use a rendering server so instanced architecture is included in the test.

const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const PIECES := ["P", "N", "B", "R", "Q", "K"]
const SIZES := [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]
const STEPS := 40

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("FIX-036 camera visibility needs a graphical renderer")
		quit(1)
		return
	var worst := 1.0
	var worst_label := ""
	var bad := 0
	var samples := 0
	var skins: Array = SKINS.duplicate()
	var events: Array = EVENTS.duplicate()
	var pieces: Array = PIECES.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--skin="):
			skins = [argument.trim_prefix("--skin=")]
		elif argument.begins_with("--event="):
			events = [argument.trim_prefix("--event=")]
		elif argument.begins_with("--piece="):
			pieces = [argument.trim_prefix("--piece=")]
	for skin: String in skins:
		for event: String in events:
			for piece: String in pieces:
				var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
				root.add_child(world)
				world.configure({"skin_id": skin, "event": event, "attacker": piece,
					"victim": "Q" if event == "capture_queen" else "R", "promotion": piece if piece != "P" else "Q"})
				var safety = world._camera_safety
				var scene_bad := 0
				var scene_worst := 1.0
				var scene_at := ""
				for size: Vector2i in SIZES:
					root.size = size
					for i in range(STEPS + 1):
						var p := float(i) / float(STEPS)
						world.sample(p)
						var camera: Camera3D = world.camera
						var focus: Vector3 = world.to_global(world._camera_target)
						var aspect := float(size.x) / float(size.y)
						var fov := camera.fov
						if camera.keep_aspect == Camera3D.KEEP_WIDTH:
							fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
						var clear: float = safety.clearance(camera.global_position, focus, camera.global_basis.y, fov, aspect, camera.near)
						if clear < worst:
							worst = clear
							worst_label = "%s/%s/%s/%s/%.3f" % [skin, event, piece, size, p]
						if clear < 0.90:
							bad += 1
							scene_bad += 1
						if clear < scene_worst:
							scene_worst = clear
							scene_at = "%s/%.3f" % [size, p]
						samples += 1
				if scene_bad:
					print("FIX-036 visibility issue ", skin, "/", event, "/", piece,
						" worst=", scene_worst, " at=", scene_at, " count=", scene_bad)
				world.free()
			await process_frame
		print("FIX-036 visibility skin=", skin, " samples=", samples, " worst=", worst, " at=", worst_label, " below_0_90=", bad)
	quit(1 if bad else 0)
