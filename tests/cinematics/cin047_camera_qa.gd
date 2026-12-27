extends SceneTree
## Camera corridor regression for every authored film variant.
## Run with a renderer to include MultiMesh scenery in the safety query.
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0
var samples := 0
var worst := 1.0
var worst_at := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var smoke := OS.get_cmdline_user_args().has("--smoke")
	for skin: String in SKINS:
		for event: String in EVENTS:
			if smoke and event not in ["capture_queen", "mate"]:
				continue
			for variant in range(3):
				var world = load("res://cinematics/world_%s.gd" % skin).new()
				root.add_child(world)
				world.configure({"skin_id": skin, "event": event, "attacker": "N",
					"victim": "Q", "promotion": "B", "white": true, "film_variant": variant})
				var steps := 5 if smoke else 20
				for step in range(steps + 1):
					var p := float(step) / float(steps)
					world.sample(p)
					var camera: Camera3D = world.camera
					var focus: Vector3 = world.to_global(world._camera_target)
					var aspect := float(root.size.x) / float(root.size.y)
					var fov := camera.fov
					if camera.keep_aspect == Camera3D.KEEP_WIDTH:
						fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
					var clear: float = world._camera_safety.clearance(camera.global_position,
						focus, camera.global_basis.y, fov, aspect, camera.near)
					var label := "%s/%s/%d/%.2f" % [skin, event, variant, p]
					if clear < worst:
						worst = clear
						worst_at = label
					if clear < 0.90:
						failures += 1
						if failures <= 12:
							push_error("CIN-047 CAMERA " + label + " clearance=" + str(clear))
					samples += 1
				world.free()
	print("CIN-047 QA camera samples=", samples, " failures=", failures, " min=", worst,
		" at=", worst_at, " graphical=", DisplayServer.get_name() != "headless")
	quit(1 if failures else 0)
