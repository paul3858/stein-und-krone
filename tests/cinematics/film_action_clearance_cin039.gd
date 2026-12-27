extends SceneTree
## Checks the sight corridor in the actual contact shots. Headless covers
## ordinary meshes. Run with a renderer to include instanced scenery.

const Skins := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const Events := ["capture_rook", "capture_queen", "mate"]
var failures := 0
var samples := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var worst := 1.0
	var worst_label := ""
	for skin: String in Skins:
		for event: String in Events:
			var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
			root.add_child(world)
			world.configure({"skin_id": skin, "event": event, "attacker": "N",
				"victim": "Q" if event == "capture_queen" else "R", "white": true})
			if world._identities.is_empty():
				failures += 1
				world.free()
				continue
			var contact: float = world.contact_beat(event, skin)
			for i in range(17):
				var p := lerpf(0.27, 0.94, float(i) / 16.0)
				world.sample(p)
				var camera: Camera3D = world.camera
				var lead: Vector3 = world.to_global(world._actor_position(0) + Vector3.UP * 1.0)
				var focus: Vector3 = world.to_global(world._camera_target)
				var aspect := float(root.size.x) / float(root.size.y)
				var fov := camera.fov
				if camera.keep_aspect == Camera3D.KEEP_WIDTH:
					fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
				for point: Vector3 in [focus, lead]:
					var clearance: float = world._camera_safety.clearance(camera.global_position,
						point, camera.global_basis.y, fov, aspect, camera.near)
					var label := "%s/%s/%.3f" % [skin, event, p]
					if clearance < worst:
						worst = clearance
						worst_label = label
					if clearance < 0.90:
						failures += 1
						if failures <= 12:
							push_error("CIN-039 obstruction %s %.3f" % [label, clearance])
					samples += 1
			world.free()
	print("CIN-039 action clearance samples=", samples, " min=", worst, " at=", worst_label,
		" failures=", failures, " graphical=", DisplayServer.get_name() != "headless")
	quit(1 if failures else 0)
