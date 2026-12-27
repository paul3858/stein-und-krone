extends "res://stone_piece.gd"


func pose(amount: float, light_scale: float) -> void:
	super.pose(amount, light_scale)
	var leaves := get_node_or_null("Leaves") as Node3D
	if leaves != null:
		leaves.rotation = Vector3(amount * -0.14, amount * 0.17, amount * 0.12)


func glow_crown(strength: float) -> void:
	var leaves := get_node_or_null("Leaves") as Node3D
	if leaves != null:
		leaves.scale = Vector3.ONE * (1.0 + 0.075 * strength)


func wilt(amount: float) -> void:
	var leaves := get_node("Leaves") as Node3D
	leaves.rotation.x = amount * 0.62
	leaves.scale = Vector3(1.0 - 0.21 * amount, 1.0 - 0.46 * amount, 1.0 - 0.21 * amount)
	var roots := get_node("Roots") as Node3D
	roots.scale = Vector3(1.0 - amount * 0.32, 1.0 - amount * 0.30, 1.0 - amount * 0.32)
