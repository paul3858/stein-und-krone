extends SceneTree
## Film camera response is optional, bounded and independent of seek order.
const World := preload("res://cinematics/world_base.gd")
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 shake " + label)

func _initialize() -> void:
	var world := World.new()
	root.add_child(world)
	world.camera = Camera3D.new()
	world.add_child(world.camera)
	world.event = "capture_queen"
	world.data = {"screen_shake": true, "film_variant": 1}
	var origin := Vector3(0, 3, 5)
	world.camera.position = origin
	world._shake_camera(0.62, 0.61)
	var shake := world.camera.position
	_check(shake.distance_to(origin) > 0.0001 and shake.distance_to(origin) < 0.038, "bounded")
	world.camera.position = origin
	world._shake_camera(0.61, 0.61)
	_check(world.camera.position.is_equal_approx(origin), "contact boundary")
	world._shake_camera(0.72, 0.61)
	_check(world.camera.position.is_equal_approx(origin), "settled")
	world._shake_camera(0.62, 0.61)
	_check(world.camera.position.is_equal_approx(shake), "deterministic")
	world.data.screen_shake = false
	world.camera.position = origin
	world._shake_camera(0.62, 0.61)
	_check(world.camera.position.is_equal_approx(origin), "disabled")
	world.free()
	print("CIN-047 camera shake failures=", failures)
	quit(1 if failures else 0)
