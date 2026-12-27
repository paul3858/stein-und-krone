extends SceneTree
## Verify the actual film weapons' contact points and deterministic return.
const Combat := preload("res://cinematics/species_combat.gd")
var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var blades := 0
	var source := Vector3(-2.6, 0.08, 0)
	var target := Vector3(0.85, 0.08, 0)
	for world: String in Combat.WORLDS:
		for role: String in Combat.ROLES:
			var data := Combat.profile(world, role)
			if String(data.shape) not in ["blade", "spear", "lance", "shard"]:
				continue
			blades += 1
			var at := Combat.weapon_pose(data, 0.60, 0.60, source, target)
			var tip: Vector3 = (at.transform as Transform3D) * Vector3.BACK
			var expected := target + Vector3.UP * 0.88
			if tip.distance_to(expected) > 0.20:
				fails += 1
				push_error("Weapon contact %s/%s" % [world, role])
			var first: Transform3D = Combat.weapon_pose(data, 0.52, 0.60, source, target).transform
			Combat.weapon_pose(data, 0.74, 0.60, source, target)
			var repeat: Transform3D = Combat.weapon_pose(data, 0.52, 0.60, source, target).transform
			if not first.is_equal_approx(repeat):
				fails += 1
	print("SWORD film weapons=", blades, " failures=", fails)
	quit(1 if fails else 0)
