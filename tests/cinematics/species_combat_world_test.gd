extends SceneTree
## Check real room staging, including reverse seeks and all attackers.
const Combat := preload("res://cinematics/species_combat.gd")
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 25:
			push_error("COMBAT ROOM " + label)

func check_weapon_frame(world, label: String) -> void:
	var action = world._action_rig.get("_species_action")
	if not is_instance_valid(action) or not is_instance_valid(action._weapon):
		return
	var weapon: MeshInstance3D = action._weapon
	if not weapon.is_visible_in_tree():
		return
	var camera: Camera3D = world.camera
	var area := Rect2(Vector2.ZERO, camera.get_viewport().get_visible_rect().size).grow(2.0)
	var box := weapon.get_aabb()
	for corner in range(8):
		var point := weapon.global_transform * box.get_endpoint(corner)
		check(not camera.is_position_behind(point) and area.has_point(camera.unproject_position(point)),
			label + " weapon in frame")

func _run() -> void:
	for skin: String in Combat.WORLDS:
		var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
		for i in range(6):
			var role: String = Combat.ROLES[i]
			var event: String = ["capture_rook", "capture_queen", "mate"][i % 3]
			var world = script.new()
			root.add_child(world)
			world.configure({"skin_id": skin, "event": event, "attacker": role,
				"victim": "Q" if event == "capture_queen" else "R",
				"white": i % 2 == 0, "mate_capture": event == "mate"})
			world.sample(0.54)
			var actors: Array = world._identities
			check(actors.size() >= 2, skin + "/" + role + " identities")
			if actors.size() >= 2:
				var lead: Node3D = actors[0].get_parent()
				var receiver: Node3D = actors[1].get_parent()
				var first := [lead.transform, receiver.transform]
				world.sample(0.77)
				world.sample(0.32)
				world.sample(0.54)
				check(lead.transform.is_equal_approx(first[0]), skin + "/" + role + " lead seek")
				check(receiver.transform.is_equal_approx(first[1]), skin + "/" + role + " receiver seek")
				var action = world._action_rig.get("_species_action")
				check(is_instance_valid(action) and String(action.profile.get("role", "")) == role,
					skin + "/" + role + " action")
				for size: Vector2i in [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]:
					root.size = size
					for pose: float in [0.33, 0.39, 0.45, 0.51, 0.57, 0.63, 0.69, 0.75]:
						world.sample(pose)
						check_weapon_frame(world, "%s/%s/%s/%.2f" % [skin, role, size, pose])
			world.free()
			cases += 1
	print("COMBAT ROOMS cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
