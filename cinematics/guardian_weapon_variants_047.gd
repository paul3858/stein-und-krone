extends RefCounted
## Distinct articulated weapon heads. The grip and striking axis are shared;
## every alternate head is built in the actor's local +Z frame.

static func motion(style: String, variant: int) -> Vector3:
	# Wind-up lift, follow-through and lateral sweep.
	match style:
		"winter": return Vector3(1.38, 0.39, -0.32) if variant == 1 else Vector3(0.82, 0.20, 0.18)
		"coral": return Vector3(0.62, 0.33, 0.72) if variant == 1 else Vector3(1.05, 0.16, -0.46)
		"astral": return Vector3(0.94, 0.22, -0.62) if variant == 1 else Vector3(0.70, 0.30, 0.52)
		"porcelain": return Vector3(0.58, 0.32, -0.92) if variant == 1 else Vector3(1.14, 0.22, 0.40)
		"jade": return Vector3(1.28, 0.42, 0.54) if variant == 1 else Vector3(0.76, 0.24, -0.36)
		"aurora": return Vector3(0.82, 0.26, 0.97) if variant == 1 else Vector3(1.10, 0.19, -0.68)
	return Vector3(0.84, 0.26, 0.0)

static func build(owner, fixed: Node3D, style: String, variant: int, body: Material, trim: Material, dark: Material) -> void:
	match style:
		"winter":
			if variant == 1:
				# Twin ice hooks open around a ridged central glaive.
				owner._blade(fixed, [Vector2(-0.12, 0.28), Vector2(-0.19, 0.72), Vector2(0, 1.48),
					Vector2(0.19, 0.72), Vector2(0.12, 0.28)], 0.11, body)
				owner._rod(fixed, Vector3(0, 0.12, 0.36), Vector3(0, 0.07, 1.35), 0.025, trim)
				for s: float in [-1.0, 1.0]:
					var hook: Node3D = owner._hinge(Vector3(s * 0.08, 0, 0.35), Vector3.UP, s * 0.75, -s * 0.18)
					owner._blade(hook, [Vector2(0, 0), Vector2(s * 0.43, 0.17), Vector2(s * 0.57, 0.57),
						Vector2(s * 0.29, 0.39), Vector2(s * 0.10, 0.16)], 0.07, body)
					owner._rod(hook, Vector3(0, 0.08, 0.04), Vector3(s * 0.46, 0.06, 0.38), 0.022, trim)
			else:
				# Three paired lamellae lock into a single spear.
				owner._rod(fixed, Vector3(0, 0, 0.27), Vector3(0, 0, 1.46), 0.052, trim)
				for s: float in [-1.0, 1.0]:
					for i in range(3):
						var joint: Node3D = owner._hinge(Vector3(s * 0.045, 0, 0.34 + i * 0.26),
							Vector3.UP, s * (0.66 - i * 0.10), -s * 0.22, i * 0.008)
						owner._blade(joint, [Vector2(0, 0), Vector2(s * 0.20, 0.07),
							Vector2(s * 0.08, 0.42), Vector2(0, 0.26)], 0.055, body)
						owner._rod(joint, Vector3(0, 0.06, 0.03), Vector3(s * 0.08, 0.05, 0.35), 0.014, trim)
		"coral":
			if variant == 1:
				# Unequal curved jaws close on the target.
				owner._rod(fixed, Vector3.ZERO, Vector3(0, 0, 0.48), 0.10, dark)
				for s: float in [-1.0, 1.0]:
					var jaw: Node3D = owner._hinge(Vector3(s * 0.06, 0, 0.32), Vector3.UP,
						s * (0.90 if s < 0 else 0.55), -s * 0.20, 0.008 if s > 0 else 0.0)
					owner._blade(jaw, [Vector2(0, 0), Vector2(s * 0.52, 0.27), Vector2(s * 0.42, 0.75),
						Vector2(s * 0.03, 1.12), Vector2(s * 0.22, 0.56)], 0.10, body)
					for j in range(3):
						owner._rod(jaw, Vector3(s * 0.33, 0.08, 0.28 + j * 0.17),
							Vector3(s * 0.19, 0.08, 0.33 + j * 0.17), 0.026, trim)
			else:
				# Four polyp petals close around the central barb.
				owner._blade(fixed, [Vector2(-0.11, 0.38), Vector2(0, 1.50), Vector2(0.11, 0.38)], 0.085, trim)
				for i in range(4):
					var a := TAU * float(i) / 4.0
					var petal: Node3D = owner._hinge(Vector3(cos(a) * 0.07, sin(a) * 0.07, 0.32),
						Vector3(cos(a), sin(a), 0).cross(Vector3.BACK), 0.72, -0.16, i * 0.004)
					var vane := Node3D.new()
					petal.add_child(vane)
					vane.rotation.z = a
					owner._blade(vane, [Vector2(0, 0), Vector2(0.18, 0.20), Vector2(0.12, 0.60),
						Vector2(0, 0.82)], 0.065, body)
		"astral":
			owner._blade(fixed, [Vector2(-0.15, 0.63), Vector2(0, 1.53), Vector2(0.15, 0.63),
				Vector2(0, 0.48)], 0.13 if variant == 1 else 0.16, body)
			for s: float in [-1.0, 1.0]:
				if variant == 1:
					var meridian: Node3D = owner._hinge(Vector3(s * 0.06, 0, 0.28), Vector3.UP, s * 0.65, -s * 0.12)
					owner._rod(meridian, Vector3.ZERO, Vector3(s * 0.42, 0, 0.33), 0.041, trim)
					owner._rod(meridian, Vector3(s * 0.42, 0, 0.33), Vector3(s * 0.12, 0, 0.85), 0.033, body)
				else:
					var ray: Node3D = owner._hinge(Vector3(0, 0, 0.43), Vector3.RIGHT, s * 0.72, -s * 0.14)
					owner._rod(ray, Vector3.ZERO, Vector3(s * 0.33, s * 0.18, 0.40), 0.045, trim)
					owner._blade(ray, [Vector2(s * 0.20, 0.30), Vector2(s * 0.46, 0.46),
						Vector2(s * 0.29, 0.81)], 0.075, body)
		"porcelain":
			if variant == 1:
				# A fan opens in staggered layers.
				for i in range(7):
					var leaf: Node3D = owner._hinge(Vector3(0, 0, 0.27), Vector3.UP,
						(float(i) - 3.0) * -0.25, 0.0, absf(float(i) - 3.0) * 0.002)
					leaf.set_meta("splay", (float(i) - 3.0) * 0.20)
					owner._blade(leaf, [Vector2(0, 0), Vector2(-0.09, 0.55), Vector2(-0.07, 0.90),
						Vector2(0.07, 0.90), Vector2(0.09, 0.55)], 0.034, body)
					owner._rod(leaf, Vector3(0, 0.04, 0.03), Vector3(0, 0.04, 0.80), 0.018, trim)
			else:
				for s: float in [-1.0, 1.0]:
					var crescent: Node3D = owner._hinge(Vector3(s * 0.06, 0, 0.28), Vector3.UP, s * 0.66, -s * 0.11)
					owner._blade(crescent, [Vector2(0, 0), Vector2(s * 0.39, 0.24), Vector2(s * 0.47, 0.61),
						Vector2(s * 0.14, 1.15), Vector2(s * 0.23, 0.60)], 0.055, body)
					owner._rod(crescent, Vector3(0, 0.06, 0.05), Vector3(s * 0.35, 0.06, 0.62), 0.020, trim)
		"jade":
			if variant == 1:
				# An asymmetric guandao pivots at its bronze socket.
				owner._rod(fixed, Vector3.ZERO, Vector3(0, 0, 0.68), 0.09, trim)
				var blade: Node3D = owner._hinge(Vector3(0, 0, 0.43), Vector3.UP, -0.58, 0.18)
				owner._blade(blade, [Vector2(-0.08, 0), Vector2(0.30, 0.12), Vector2(0.48, 0.48),
					Vector2(0.27, 0.82), Vector2(-0.03, 1.06), Vector2(0.11, 0.53)], 0.105, body)
				owner._rod(blade, Vector3(0, 0.11, 0.07), Vector3(0.26, 0.09, 0.77), 0.025, trim)
			else:
				owner._blade(fixed, [Vector2(-0.13, 0.35), Vector2(0, 1.50), Vector2(0.13, 0.35)], 0.11, body)
				for s: float in [-1.0, 1.0]:
					var hook: Node3D = owner._hinge(Vector3(s * 0.06, 0, 0.40), Vector3.UP, s * 0.83, -s * 0.24)
					owner._blade(hook, [Vector2(0, 0), Vector2(s * 0.40, 0.20), Vector2(s * 0.46, 0.57),
						Vector2(s * 0.21, 0.36)], 0.085, body)
					owner._rod(hook, Vector3(0, 0.08, 0.04), Vector3(s * 0.35, 0.08, 0.35), 0.020, trim)
		"aurora":
			if variant == 1:
				owner._blade(fixed, [Vector2(-0.10, 0.30), Vector2(0, 1.48), Vector2(0.10, 0.30)], 0.10, body)
				for s: float in [-1.0, 1.0]:
					var wing: Node3D = owner._hinge(Vector3(s * 0.06, 0, 0.29), Vector3.UP, s * 0.87, -s * 0.16)
					owner._blade(wing, [Vector2(0, 0), Vector2(s * 0.42, 0.18), Vector2(s * 0.52, 0.56),
						Vector2(s * 0.13, 0.99), Vector2(s * 0.26, 0.48)], 0.065, body)
					owner._rod(wing, Vector3(0, 0.065, 0.04), Vector3(s * 0.40, 0.055, 0.57), 0.018, trim)
			else:
				owner._blade(fixed, [Vector2(-0.08, 0.27), Vector2(0.12, 0.38), Vector2(0.19, 0.91),
					Vector2(0, 1.52), Vector2(0.03, 0.83)], 0.08, body)
				for s: float in [-1.0, 1.0]:
					var ribbon: Node3D = owner._hinge(Vector3(0, s * 0.06, 0.31), Vector3.RIGHT, s * 0.72, -s * 0.16)
					owner._blade(ribbon, [Vector2(0, 0), Vector2(-0.20, 0.20), Vector2(-0.25, 0.59),
						Vector2(0.01, 1.03), Vector2(-0.06, 0.54)], 0.043, trim)
