extends SceneTree
## Diagnoses visible sculpture bounds in the actual director. Mesh AABBs are
## conservative, so use --corners to check the full envelope as well as centers.

const Skins := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Roles := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var frames := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var skin := "stone"
	var event := "capture_rook"
	var role := "B"
	var corners := false
	var all := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
		elif arg.begins_with("--event="):
			event = arg.trim_prefix("--event=")
		elif arg.begins_with("--role="):
			role = arg.trim_prefix("--role=")
		elif arg == "--corners":
			corners = true
		elif arg == "--all":
			all = true
	root.size = Vector2i(1280, 800)
	if all:
		for s: String in Skins:
			for r: String in Roles:
				var e: String = Events[(Skins.find(s) + Roles.find(r)) % Events.size()]
				_inspect(s, e, r, corners, 24)
	else:
		_inspect(skin, event, role, corners, 100)
	print("CIN-039 bounds frames=", frames, " failures=", failures)
	quit(1 if failures else 0)

func _inspect(skin: String, event: String, role: String, corners: bool, steps: int) -> void:
	var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
	root.add_child(world)
	world.configure({"skin_id": skin, "event": event, "attacker": role, "victim": "R",
		"promotion": "N", "white": true, "intense_lights": true})
	if world._identities.is_empty():
		failures += 1
		push_error("CIN-039 bounds missing identities " + skin + "/" + event)
		world.free()
		return
	for identity in world._identities:
		if not is_instance_valid(identity.themed_form):
			failures += 1
			push_error("CIN-039 bounds missing sculpture " + skin + "/" + event)
			world.free()
			return
	var scene_bad := false
	for i in range(steps + 1):
		var p := float(i) / float(steps)
		world.sample(p)
		var camera: Camera3D = world.camera
		var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2.0)
		for identity in world._identities:
			for child: Node in identity.themed_form.find_children("*", "MeshInstance3D", true, false):
				var item := child as MeshInstance3D
				if not item.is_visible_in_tree() or item.mesh == null:
					continue
				var bounds: AABB = item.mesh.get_aabb()
				for k in range(8 if corners else 1):
					var local := bounds.get_endpoint(k) if corners else bounds.get_center()
					var point := item.global_transform * local
					# The floor hides the parts already sinking beneath it.
					if point.y < 0.12:
						continue
					var pixel := camera.unproject_position(point)
					if camera.is_position_behind(point) or not screen.has_point(pixel):
						failures += 1
						if not scene_bad:
							scene_bad = true
							print("CIN-039 bounds ", skin, "/", event, "/", role, " p=", p,
								" mesh=", item.name, " pixel=", pixel,
								" local=", identity.global_transform.affine_inverse() * point)
		frames += 1
	world.free()
