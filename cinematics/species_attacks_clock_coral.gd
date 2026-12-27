extends RefCounted
## Film-only attack direction. Order in each world is P, N, B, R, Q, K.
## Arc components describe lateral bow, height and twist in the strike frame.
## Size is width, height and length in film-room units.

static func profiles() -> Array:
	return [
		# Aufziehspinne — low alternating legs drive a descending pincer.
		{"name": "Klinkenbiss", "weapon": "Doppelklinke", "shape": "claw", "motion": "snap",
			"impact": "lock", "reach": 0.79, "arc": Vector3(-0.25, 0.20, 0.48), "size": Vector3(0.52, 0.40, 0.69)},
		# Chronohengst — rear up, then send the counterweight through a forward kick.
		{"name": "Gegengewicht", "weapon": "Federhuf", "shape": "ram", "motion": "dive",
			"impact": "lift", "reach": 1.06, "arc": Vector3(0.15, 0.83, -0.55), "size": Vector3(0.48, 0.45, 0.83)},
		# Armillarsphäre — crossing rings orbit before their poles converge.
		{"name": "Polkreuz", "weapon": "Armillarkreuz", "shape": "ring", "motion": "orbit",
			"impact": "spin", "reach": 1.14, "arc": Vector3(-0.66, 0.47, 1.35), "size": Vector3(0.78, 0.78, 0.30)},
		# Belagerungsautomat — tracks brace as the barrel drives a geared ram.
		{"name": "Belagerungsstoß", "weapon": "Kettenramme", "shape": "hammer", "motion": "thrust",
			"impact": "crumble", "reach": 1.19, "arc": Vector3(0.02, 0.03, 0.08), "size": Vector3(0.63, 0.58, 0.98)},
		# Zahnradlibelle — wing blades scissor across one another in flight.
		{"name": "Flügelschere", "weapon": "Zahnradflügel", "shape": "wing", "motion": "fan",
			"impact": "spin", "reach": 1.10, "arc": Vector3(0.60, 0.29, -1.12), "size": Vector3(0.92, 0.28, 0.72)},
		# Chronoschleife — unwind the helix, then snap it back through its axis.
		{"name": "Federentladung", "weapon": "Spiralzeiger", "shape": "chain", "motion": "coil",
			"impact": "lock", "reach": 1.17, "arc": Vector3(0.37, 0.36, 1.82), "size": Vector3(0.41, 0.41, 1.16)},
		# Riffkrabbe — uneven claws close sideways around the target.
		{"name": "Riffzange", "weapon": "Korallenschere", "shape": "claw", "motion": "sweep",
			"impact": "stagger", "reach": 0.83, "arc": Vector3(0.71, 0.08, 0.35), "size": Vector3(0.70, 0.37, 0.76)},
		# Korallenseepferd — curled tail springs open, driving the tubular snout.
		{"name": "Spiralstoß", "weapon": "Rifftrichter", "shape": "spear", "motion": "coil",
			"impact": "lift", "reach": 0.99, "arc": Vector3(-0.28, 0.62, -1.05), "size": Vector3(0.35, 0.29, 1.02)},
		# Leuchtqualle — a compressing bell sends a rolling pressure ring.
		{"name": "Schirmwelle", "weapon": "Leuchtring", "shape": "wave", "motion": "pulse",
			"impact": "ripple", "reach": 1.11, "arc": Vector3(0.05, 0.42, 0.12), "size": Vector3(0.75, 0.65, 0.65)},
		# Muschelrücken — shell plates unfold above the feet and crash down.
		{"name": "Muschelsturz", "weapon": "Muschelschale", "shape": "fan", "motion": "overhead",
			"impact": "crumble", "reach": 0.95, "arc": Vector3(-0.13, 0.91, 0.37), "size": Vector3(0.75, 0.50, 0.65)},
		# Riffrochen — bank wide and cut across the target with a fin edge.
		{"name": "Flossenschnitt", "weapon": "Riffkante", "shape": "blade", "motion": "zigzag",
			"impact": "spin", "reach": 1.15, "arc": Vector3(-0.86, 0.32, 1.04), "size": Vector3(0.47, 0.25, 1.09)},
		# Nautilusfürst — shell spiral draws in eight arms before a clasping release.
		{"name": "Kammergriff", "weapon": "Nautilusranken", "shape": "tendril", "motion": "snap",
			"impact": "lock", "reach": 1.04, "arc": Vector3(0.19, 0.54, -1.46), "size": Vector3(0.73, 0.61, 0.82)},
	]
