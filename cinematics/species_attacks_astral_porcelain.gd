extends RefCounted
## Film-only combat designs. Role order is pawn, knight, bishop, rook, queen, king.
## Arc coordinates describe lateral travel, height and weapon roll.

static func profiles() -> Array:
	return [
		# Astral mite: the suspended core discharges between six landing struts.
		{
			"name": "Sternentladung", "weapon": "Sternkern",
			"shape": "orb", "motion": "pulse", "impact": "ripple",
			"reach": 0.78, "arc": Vector3(0.06, 0.16, 0.35),
			"size": Vector3(0.40, 0.40, 0.65),
		},
		# The comet's curled body winds up and lashes out along its tail axis.
		{
			"name": "Kometenhieb", "weapon": "Kometenpeitsche",
			"shape": "chain", "motion": "coil", "impact": "spin",
			"reach": 1.18, "arc": Vector3(-0.74, 0.25, 1.8),
			"size": Vector3(0.35, 0.28, 1.25),
		},
		# The crane sights down its long telescope neck before a plunging beak.
		{
			"name": "Zenitsturz", "weapon": "Zenitlanze",
			"shape": "lance", "motion": "dive", "impact": "lock",
			"reach": 1.10, "arc": Vector3(0.12, 0.91, -0.28),
			"size": Vector3(0.35, 0.27, 1.25),
		},
		# The tripod projects its armillary rings into a tightening orbital cut.
		{
			"name": "Polumlauf", "weapon": "Armillarring",
			"shape": "ring", "motion": "orbit", "impact": "stagger",
			"reach": 0.94, "arc": Vector3(0.83, 0.30, 2.45),
			"size": Vector3(0.75, 0.65, 0.65),
		},
		# The moth spreads two folded wings into a broad descending star fan.
		{
			"name": "Sternenfächerschnitt", "weapon": "Sternenfächer",
			"shape": "fan", "motion": "fan", "impact": "lift",
			"reach": 1.02, "arc": Vector3(-0.52, 0.58, 1.20),
			"size": Vector3(0.75, 0.56, 0.86),
		},
		# The dragon coils through a high arc and drives its crown horn down.
		{
			"name": "Himmelsstoß", "weapon": "Kronenspeer",
			"shape": "spear", "motion": "overhead", "impact": "crumble",
			"reach": 1.17, "arc": Vector3(0.37, 1.06, -0.80),
			"size": Vector3(0.35, 0.33, 1.25),
		},
		# The vessel tilts its open spout and sends a low, widening glaze wave.
		{
			"name": "Glasurguss", "weapon": "Glasurwelle",
			"shape": "wave", "motion": "pulse", "impact": "ripple",
			"reach": 0.82, "arc": Vector3(-0.12, 0.08, 0.18),
			"size": Vector3(0.75, 0.35, 0.68),
		},
		# The origami crane folds its neck into an angular two-turn cut.
		{
			"name": "Falzschnitt", "weapon": "Falzschnabel",
			"shape": "blade", "motion": "zigzag", "impact": "spin",
			"reach": 1.12, "arc": Vector3(0.69, 0.44, -1.65),
			"size": Vector3(0.35, 0.25, 1.20),
		},
		# The koi twists its flank, releasing a stream of curved glaze scales.
		{
			"name": "Schuppenwirbel", "weapon": "Schuppenscherbe",
			"shape": "shard", "motion": "coil", "impact": "stagger",
			"reach": 0.97, "arc": Vector3(-0.67, 0.22, 1.34),
			"size": Vector3(0.45, 0.25, 1.06),
		},
		# The pagoda's armored shell braces and rolls its stepped roof forward.
		{
			"name": "Dachsturz", "weapon": "Dachramme",
			"shape": "ram", "motion": "snap", "impact": "lock",
			"reach": 0.86, "arc": Vector3(0.05, -0.12, 0.22),
			"size": Vector3(0.75, 0.65, 0.90),
		},
		# The fan moth opens its pleats in a lateral slicing flourish.
		{
			"name": "Fächerschnitt", "weapon": "Porzellanfächer",
			"shape": "fan", "motion": "sweep", "impact": "lift",
			"reach": 1.06, "arc": Vector3(0.94, 0.34, 1.35),
			"size": Vector3(0.75, 0.42, 0.79),
		},
		# Kirin lowers its antlers and springs forward with a rising thrust.
		{
			"name": "Kirintritt", "weapon": "Geweihlanze",
			"shape": "spear", "motion": "thrust", "impact": "crumble",
			"reach": 1.19, "arc": Vector3(-0.19, 0.56, -0.40),
			"size": Vector3(0.39, 0.38, 1.25),
		},
	]
