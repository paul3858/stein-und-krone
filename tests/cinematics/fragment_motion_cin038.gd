extends SceneTree
## Analytic fragment trajectories remain bounded and seekable through landings.

const Motion := preload("res://cinematics/fragment_trajectory.gd")
const Impact := preload("res://cinematics/impact_presentation.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 fragment " + label)

func _initialize() -> void:
	for id: String in Impact.PROFILES:
		var profile: Dictionary = Impact.PROFILES[id]
		var lift := float(profile.lift)
		var gravity := float(profile.gravity)
		var bounce := float(profile.bounce)
		var drag: Vector2 = Impact.DRAG[id]
		var flight := 2.0 * lift / gravity
		var landing := Motion.height(flight, lift, gravity, bounce)
		check(landing < 0.0001, id + " first landing")
		check(absf(Motion.height(flight + 0.0001, lift, gravity, bounce) - landing) < 0.001,
			id + " continuous landing")
		var previous_distance := 0.0
		var previous_spin := 0.0
		for i in range(501):
			var t := float(i) * 0.01
			var y := Motion.height(t, lift, gravity, bounce)
			var d := Motion.distance(t, lift, gravity, float(profile.speed), drag.x, drag.y)
			var spin := Motion.spin_time(t, lift, gravity, drag.y)
			check(is_finite(y) and y >= 0.0, id + " height")
			check(is_finite(d) and d >= previous_distance - 0.00001, id + " distance")
			check(is_finite(spin) and spin >= previous_spin - 0.00001, id + " spin")
			check(is_equal_approx(y, Motion.height(t, lift, gravity, bounce)), id + " seek")
			previous_distance = d
			previous_spin = spin
		check(Motion.height(5.0, lift, gravity, bounce) < 0.0001, id + " settled")
	print("CIN-038 fragment cases=", Impact.PROFILES.size(), " failures=", failures)
	quit(1 if failures else 0)
