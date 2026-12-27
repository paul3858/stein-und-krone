extends SceneTree
## Verify the integrated world clock, presentation and camera at the sound
## contact. Run graphically to include instanced scenery in the camera check.

const Base := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const PIECES := ["P", "N", "B", "R", "Q", "K"]

var failures := 0
var cases := 0
var worst_clearance := 1.0
var worst_case := ""

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		if failures <= 35:
			push_error("IMPACT-034 integration " + label)

func _lights_active(node: Node) -> bool:
	for child: Node in node.get_children():
		if child is Light3D:
			var light := child as Light3D
			if light.is_visible_in_tree() and light.light_energy > 0.001:
				return true
		if _lights_active(child):
			return true
	return false

func _camera_check(world, label: String) -> void:
	var camera: Camera3D = world.camera
	var focus: Vector3 = world.to_global(world.get("_camera_target"))
	_check(camera.global_transform.is_finite() and focus.is_finite(), label + " finite camera")
	_check(not camera.is_position_behind(focus), label + " focus in front")
	var viewport := camera.get_viewport().get_visible_rect()
	var pixel := camera.unproject_position(focus)
	_check(pixel.is_finite() and viewport.grow(2.0).has_point(pixel), label + " focus on screen")
	var safety = world.get("_camera_safety")
	if safety == null:
		_check(false, label + " camera safety present")
		return
	var aspect := maxf(viewport.size.x, 1.0) / maxf(viewport.size.y, 1.0)
	var fov := camera.fov
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) / aspect))
	var clearance: float = safety.clearance(camera.global_position, focus, camera.global_basis.y,
		fov, aspect, camera.near)
	if clearance < worst_clearance:
		worst_clearance = clearance
		worst_case = label
	_check(clearance >= 0.90, label + " unobstructed focus, clearance=" + str(clearance))

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
			root.add_child(world)
			var lit := cases % 2 == 0
			world.configure({"skin_id": skin, "event": event, "attacker": PIECES[cases % 6],
				"victim": "R" if event == "capture_rook" else "Q",
				"promotion": "N", "white": cases % 3 != 0, "intense_lights": lit})
			var impact := world.get("_impact_rig") as Node3D
			_check(is_instance_valid(impact), label + " integrated rig")
			if not is_instance_valid(impact):
				world.free()
				continue
			var audio: float = Base.audio_contact_beat(event)
			world.sample(audio)
			_check(impact.visible, label + " impact at audio contact")
			if not lit:
				_check(not _lights_active(impact), label + " reduced lighting")
			_camera_check(world, label)
			var camera_pose: Transform3D = world.camera.global_transform
			var impact_pose := impact.transform
			world.sample(0.20)
			_check(not impact.visible, label + " hidden before action")
			world.sample(0.99)
			_check(not impact.visible, label + " hidden after action")
			world.sample(audio)
			_check(camera_pose.is_equal_approx(world.camera.global_transform), label + " camera seek")
			_check(impact_pose.is_equal_approx(impact.transform), label + " impact seek")
			world.free()
			cases += 1
	print("IMPACT-034 integration cases=", cases, " worst_clearance=", worst_clearance,
		" at=", worst_case, " failures=", failures)
	quit(1 if failures or cases != SKINS.size() * EVENTS.size() else 0)
