extends RefCounted
## Film-only attack direction. Order in each world is P, N, B, R, Q, K.
## Arc is lateral displacement, height and twist in the strike's local frame.
## Size describes the weapon's local half extents (X width, Y height, Z length).

static func _p(title: String, tool: String, shape: String, motion: String,
		impact: String, reach: float, arc: Vector3, size: Vector3) -> Dictionary:
	return {"name": title, "weapon": tool, "shape": shape, "motion": motion,
		"impact": impact, "reach": reach, "arc": arc, "size": size}

static func profiles() -> Array:
	return [
		# Schmiede · the beetle folds its furnace shell into a battering wedge.
		_p("Glutkeil", "Klinkerpanzer", "ram", "snap", "crumble", 0.79,
			Vector3(0.10, 0.13, 0.12), Vector3(0.63, 0.42, 0.86)),
		# Salamander winds its split molten tail around the attack line.
		_p("Schmelzpeitsche", "Schlackenkette", "chain", "coil", "spin", 1.14,
			Vector3(-0.74, 0.24, 1.32), Vector3(0.35, 0.28, 1.25)),
		# Phoenix dives with one wing held forward like a blade.
		_p("Ofensturz", "Glutschwinge", "wing", "dive", "lift", 1.10,
			Vector3(0.34, 0.88, -0.66), Vector3(0.72, 0.27, 1.08)),
		# Press on eight feet drives a stepped die down with a brief hold.
		_p("Pressschlag", "Kolbenstempel", "hammer", "overhead", "lock", 0.89,
			Vector3(-0.08, 0.63, 0.08), Vector3(0.60, 0.54, 0.87)),
		# Dragon draws a wide crescent with its slag-coated foreclaw.
		_p("Schlackensichel", "Schlackenklaue", "claw", "sweep", "stagger", 1.07,
			Vector3(-0.84, 0.35, 0.72), Vector3(0.44, 0.27, 1.22)),
		# Crucible colossus releases a compressed furnace charge in two beats.
		_p("Tiegelstoß", "Schmelzkern", "orb", "pulse", "ripple", 1.02,
			Vector3(0.03, 0.17, 0.42), Vector3(0.57, 0.57, 0.75)),
		# Winter · fox cuts an angular path with its tail's loose ice splinters.
		_p("Fuchsfährte", "Schweifsplitter", "shard", "zigzag", "spin", 0.92,
			Vector3(0.54, 0.20, -0.77), Vector3(0.35, 0.25, 0.94)),
		# Elk braces, then drives its branching antler along a low line.
		_p("Geweihstoß", "Eisgeweih", "lance", "thrust", "lift", 1.16,
			Vector3(0.08, 0.10, 0.22), Vector3(0.44, 0.34, 1.25)),
		# Crane folds high above the target and strikes with its beak.
		_p("Kranichsturz", "Frostschnabel", "spear", "dive", "lock", 1.08,
			Vector3(-0.12, 0.94, 0.13), Vector3(0.35, 0.25, 1.22)),
		# The glacier tortoise slides its cliff shell forward, then stops hard.
		_p("Gletscherstoß", "Schollenpanzer", "ram", "snap", "crumble", 0.83,
			Vector3(-0.05, 0.08, 0.06), Vector3(0.71, 0.48, 0.82)),
		# Moth unfolds two vertical fans around the victim's flank.
		_p("Schneesternfächer", "Kristallfächer", "fan", "fan", "ripple", 1.02,
			Vector3(0.69, 0.41, 1.06), Vector3(0.65, 0.25, 0.88)),
		# Queen's floating halo circles before its ring closes on the target.
		_p("Krone des Frosts", "Eisreif", "ring", "orbit", "lock", 1.12,
			Vector3(0.63, 0.70, -1.14), Vector3(0.68, 0.65, 0.65)),
	]
