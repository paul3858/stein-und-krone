extends RefCounted
## Film-only attack direction. Order in each world is P, N, B, R, Q, K.
## Arc is lateral displacement, height and twist; size is width, height, length.

static func profiles() -> Array:
	return [
		# Jade seal toad — the throat compresses before its belly seal pulses.
		{"name": "Siegelquaken", "weapon": "Drucksiegel", "shape": "seal",
			"motion": "pulse", "impact": "ripple", "reach": 0.78,
			"arc": Vector3(0.03, 0.17, 0.35), "size": Vector3(0.72, 0.25, 0.65)},
		# Palace lion — a low bound leads into a broad raking forepaw.
		{"name": "Löwenpranke", "weapon": "Jadekralle", "shape": "claw",
			"motion": "dive", "impact": "stagger", "reach": 1.02,
			"arc": Vector3(-0.49, 0.44, 0.65), "size": Vector3(0.55, 0.30, 0.91)},
		# Jade serpent — the S-coil unrolls into a narrow, hooked thrust.
		{"name": "Schlangenhieb", "weapon": "Haubenlanze", "shape": "lance",
			"motion": "coil", "impact": "lock", "reach": 1.12,
			"arc": Vector3(0.58, 0.18, 1.55), "size": Vector3(0.35, 0.25, 1.25)},
		# Gatehouse — the arch tips forward and presses a heavy ram down.
		{"name": "Torbruch", "weapon": "Torstempel", "shape": "ram",
			"motion": "overhead", "impact": "crumble", "reach": 0.85,
			"arc": Vector3(0.00, 0.66, 0.12), "size": Vector3(0.75, 0.59, 0.69)},
		# Jade phoenix — spread wings draw a rising fan of feather blades.
		{"name": "Phönixfächer", "weapon": "Federfächer", "shape": "fan",
			"motion": "fan", "impact": "lift", "reach": 1.16,
			"arc": Vector3(-0.39, 0.72, 0.90), "size": Vector3(0.75, 0.25, 0.83)},
		# Palace dragon — tail and whiskers wind up a snapping jade chain.
		{"name": "Drachensiegel", "weapon": "Bartfadenkette", "shape": "chain",
			"motion": "snap", "impact": "spin", "reach": 1.20,
			"arc": Vector3(0.74, 0.28, 1.18), "size": Vector3(0.35, 0.25, 1.25)},

		# Crystal fox — a quick diagonal feint flicks three tail splinters.
		{"name": "Fuchssplitter", "weapon": "Schweifsplitter", "shape": "shard",
			"motion": "zigzag", "impact": "stagger", "reach": 1.04,
			"arc": Vector3(-0.68, 0.27, -0.75), "size": Vector3(0.35, 0.25, 0.94)},
		# Polar stag — the antler lowers before a long ascending thrust.
		{"name": "Polargeweih", "weapon": "Geweihlanze", "shape": "spear",
			"motion": "thrust", "impact": "lift", "reach": 1.18,
			"arc": Vector3(0.08, 0.32, 0.23), "size": Vector3(0.38, 0.30, 1.25)},
		# Light jelly — the bell contracts and releases a slow luminous sphere.
		{"name": "Schirmwelle", "weapon": "Lichtkugel", "shape": "orb",
			"motion": "pulse", "impact": "ripple", "reach": 1.08,
			"arc": Vector3(0.19, 0.39, 0.71), "size": Vector3(0.48, 0.48, 0.65)},
		# Ice monolith — a grounded glacial pillar drops with a delayed fracture.
		{"name": "Gletscherfall", "weapon": "Eisbrecher", "shape": "hammer",
			"motion": "overhead", "impact": "crumble", "reach": 0.89,
			"arc": Vector3(-0.02, 0.91, 0.08), "size": Vector3(0.67, 0.64, 0.84)},
		# Polar ray — the leading fin rolls into a wide lateral waterlike cut.
		{"name": "Lichtflosse", "weapon": "Polarlichtklinge", "shape": "wing",
			"motion": "sweep", "impact": "spin", "reach": 1.15,
			"arc": Vector3(0.81, 0.15, 1.25), "size": Vector3(0.75, 0.25, 1.10)},
		# Sky wyrm — the vertebrae wind around a ring before the head snaps.
		{"name": "Himmelsspirale", "weapon": "Wirbelring", "shape": "ring",
			"motion": "orbit", "impact": "lock", "reach": 1.20,
			"arc": Vector3(-0.77, 0.60, 2.20), "size": Vector3(0.67, 0.19, 0.67)},
	]
