extends SceneTree
## Check the six articulated weapons in the same sampling path as the film.
const Actions := preload("res://cinematics/guardian_actions.gd")
const SKINS := ["winter", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("GUARDIAN STRIKE " + label)

func _run() -> void:
	for skin: String in SKINS:
		for event: String in ["capture_rook", "capture_queen", "mate"]:
			var action = Actions.create_action(skin, event, "N")
			root.add_child(action)
			if event == "mate":
				action.mate_capture = true
			var assembly: Node3D = action.strike_assembly
			_check(assembly != null, skin + event + " assembly")
			if assembly == null:
				action.free()
				continue
			var source := Vector3(-1.0, 0.13, 0)
			var target := Vector3(1.0, 0.13, 0)
			action.sample_action(0.39, source, target, 0.61, true)
			var wind: Transform3D = assembly.weapon.transform
			action.sample_action(0.61, source, target, 0.61, true)
			var contact: Transform3D = assembly.weapon.transform
			_check(action.visible and contact.is_finite() and not wind.is_equal_approx(contact),
				skin + event + " contact motion")
			action.sample_action(0.95, source, target, 0.61, false)
			_check(not action.visible, skin + event + " retracts")
			action.sample_action(0.61, source, target, 0.61, true)
			_check(assembly.weapon.transform.is_equal_approx(contact), skin + event + " deterministic seek")
			action.free()
	print("GUARDIAN STRIKE cases=18 failures=", failures)
	quit(1 if failures else 0)
