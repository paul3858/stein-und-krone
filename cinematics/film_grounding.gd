extends RefCounted
## Keep the visible chess sole on the surface while its guardian follows the
## authored world trajectory. Both transforms are sampled absolutely for seeks.

static func plant_original(root: Node3D, guardian: Node3D, amount: float, ground_y: float) -> void:
	if not is_instance_valid(guardian):
		return
	# The original retracts between these values in FilmIdentity. Release the
	# sole only near the end, when its visible height has almost vanished.
	var planted := 1.0 - smoothstep(0.58, 0.70, amount)
	var authored_y := root.position.y
	# FilmIdentity lowers its normal anchor slightly during the fold.
	var sole_y := ground_y + root.scale.y * 0.018 * sin(amount * PI)
	root.position.y = lerpf(authored_y, sole_y, planted)
	# The guardian remains on its original world-space path as the sole moves.
	guardian.position.y = (authored_y - root.position.y) / maxf(0.001, root.scale.y)
