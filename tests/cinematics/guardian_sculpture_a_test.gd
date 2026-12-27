extends SceneTree
## Standalone check for all local A guardian scenes and their reversible motion.

const Sculpt := preload("res://cinematics/film_guardian_sculpture_a.gd")
const Forms := preload("res://cinematics/guardian_forms.gd")

func _initialize() -> void:
	var failures := 0
	var instances := 0
	for world: String in Sculpt.WORLDS:
		for role: String in Sculpt.ROLES:
			for light: bool in [false, true]:
				if not Sculpt.has_model(world, role):
					push_error("Missing model: " + world + "/" + role)
					failures += 1
					continue
				var form := Forms.create_form(world, role, light, false)
				root.add_child(form)
				Sculpt.attach(form, world, role, light)
				var rig := form.get_node("Rig")
				for joint: String in Sculpt.JOINTS:
					var pivot := rig.get_node_or_null(joint)
					if pivot == null or pivot.get_child_count() == 0:
						push_error("Empty joint: " + world + "/" + role + "/" + joint)
						failures += 1
				var movers: Array = form.get_meta(&"sculpture_a_movers", [])
				if movers.size() != 1:
					push_error("Unexpected moving parts: " + world + "/" + role)
					failures += 1
				else:
					Sculpt.sample(form, world, 1.0, 0.72, 0.63)
					var first: Transform3D = (movers[0] as Node3D).transform
					Sculpt.sample(form, world, 0.0, 0.0, 0.0)
					Sculpt.sample(form, world, 1.0, 0.72, 0.63)
					if not first.is_equal_approx((movers[0] as Node3D).transform):
						push_error("Non-reversible motion: " + world + "/" + role)
						failures += 1
				form.free()
				instances += 1
	print("CIN-039 A instances=", instances, " failures=", failures)
	quit(0 if failures == 0 else 1)
