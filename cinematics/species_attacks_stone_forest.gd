extends RefCounted
## Film-only strike designs. Order within each world is P, N, B, R, Q, K.
## Arc components describe lateral travel, height and twist in the strike frame.

static func _profile(title: String, weapon: String, shape: String, motion: String,
		impact: String, reach: float, arc: Vector3, size: Vector3) -> Dictionary:
	return {
		"name": title, "weapon": weapon, "shape": shape, "motion": motion,
		"impact": impact, "reach": reach, "arc": arc, "size": size,
	}

static func profiles() -> Array:
	return [
		# Stein · Dreibein, Hornramme, Geode, Bastion, Sphinx, Monolith
		_profile("Spaltwurf", "Dreikantsplitter", "shard", "snap", "crumble",
			0.82, Vector3(0.10, 0.22, 0.65), Vector3(0.35, 0.25, 0.84)),
		_profile("Hornstoß", "Spiralhörner", "ram", "thrust", "stagger",
			1.12, Vector3(0.02, 0.06, 0.15), Vector3(0.62, 0.34, 0.72)),
		_profile("Geodenschwingung", "Resonanzring", "ring", "pulse", "ripple",
			1.02, Vector3(0.00, 0.34, 0.50), Vector3(0.72, 0.65, 0.65)),
		_profile("Bastionsramme", "Schichtblock", "hammer", "overhead", "lift",
			1.18, Vector3(-0.15, 0.83, -0.22), Vector3(0.56, 0.49, 0.70)),
		_profile("Quarzschnitt", "Quarzflügel", "fan", "sweep", "spin",
			1.09, Vector3(-0.75, 0.37, 1.10), Vector3(0.72, 0.25, 0.93)),
		_profile("Kronenfall", "Monolithklinge", "blade", "overhead", "lock",
			1.20, Vector3(0.12, 1.05, -0.48), Vector3(0.38, 0.25, 1.25)),
		# Wald · Samenkapsel, Hirsch, Glockenwesen, Wanderstamm, Falter, Eichenkönig
		_profile("Keimpeitsche", "Keimranke", "tendril", "snap", "stagger",
			0.90, Vector3(0.35, 0.24, 1.15), Vector3(0.35, 0.25, 1.06)),
		_profile("Geweihhaken", "Geweihgabel", "claw", "sweep", "lift",
			1.13, Vector3(0.56, 0.43, -0.70), Vector3(0.56, 0.32, 0.94)),
		_profile("Glockenschlag", "Blattglocke", "wave", "pulse", "ripple",
			1.06, Vector3(-0.12, 0.46, 0.28), Vector3(0.82, 0.57, 0.21)),
		_profile("Stammvorstoß", "Wanderstamm", "ram", "zigzag", "stagger",
			1.17, Vector3(0.28, 0.12, 0.24), Vector3(0.52, 0.48, 1.04)),
		_profile("Blütenwirbel", "Blütenfächer", "wing", "orbit", "spin",
			1.04, Vector3(0.78, 0.56, 1.35), Vector3(0.75, 0.29, 0.73)),
		_profile("Eichenbruch", "Wurzelfäuste", "root", "dive", "lock",
			1.20, Vector3(-0.24, 0.92, -0.38), Vector3(0.57, 0.44, 1.10)),
	]
