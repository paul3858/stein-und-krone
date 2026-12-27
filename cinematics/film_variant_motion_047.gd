extends RefCounted
## Alternate poses in action space. The contact and the board boundaries stay
## fixed; all offsets are evaluated from the film clock, including on seeks.

## Each pair describes a high/low or lateral approach and a delayed return.
## Values are side travel, lift and roll. These are additions to the authored
## world shots, not replacements for their choreography.
const APPROACH := {
	"stone": [Vector3(-0.26, 0.18, -0.17), Vector3(0.20, -0.08, 0.13)],
	"forest": [Vector3(0.34, 0.13, 0.22), Vector3(-0.27, 0.24, -0.20)],
	"forge": [Vector3(-0.18, -0.08, -0.12), Vector3(0.23, 0.17, 0.16)],
	"winter": [Vector3(-0.32, 0.16, -0.25), Vector3(0.27, 0.25, 0.19)],
	"clockwork": [Vector3(0.10, 0.05, 0.10), Vector3(-0.17, 0.12, -0.14)],
	"coral": [Vector3(0.32, 0.19, 0.23), Vector3(-0.30, 0.25, -0.21)],
	"astral": [Vector3(-0.28, 0.35, -0.20), Vector3(0.32, 0.29, 0.24)],
	"porcelain": [Vector3(0.23, 0.22, 0.18), Vector3(-0.25, 0.12, -0.24)],
	"jade": [Vector3(-0.20, 0.06, -0.16), Vector3(0.22, 0.18, 0.21)],
	"aurora": [Vector3(0.31, 0.29, 0.24), Vector3(-0.34, 0.20, -0.23)],
}
const ROLE := {"P": 0.73, "N": 1.28, "B": 1.10, "R": 0.72, "Q": 1.15, "K": 0.83}

static func pose(skin: String, event: String, role: String, variant: int,
		p: float, contact: float) -> Dictionary:
	var result := {"body": Vector3.ZERO, "turn": Vector3.ZERO, "camera": Vector3.ZERO}
	if variant <= 0 or not APPROACH.has(skin):
		return result
	var index := clampi(variant - 1, 0, 1)
	var arc: Vector3 = APPROACH[skin][index]
	var size: float = ROLE.get(role, 1.0)
	# Separate lift and lateral peaks so the lead traces a curve.
	var wind := smoothstep(0.25, 0.39, p) * (1.0 - smoothstep(0.40, contact, p))
	var crossing := smoothstep(0.39, (0.39 + contact) * 0.5, p)
	crossing *= 1.0 - smoothstep((0.39 + contact) * 0.5, contact, p)
	var settle := smoothstep(contact, contact + 0.055, p) * (1.0 - smoothstep(contact + 0.06, 0.89, p))
	var envelope := wind * 0.58 + crossing * 0.42
	var side := arc.x * envelope * size
	var lift := arc.y * crossing * size
	var roll := arc.z * (wind - settle * 0.65) * size
	if event in ["castle", "promotion"]:
		# Board paths are fixed. Keep ceremonial variation in the upper body
		# and lens while the original base stays on its authored track.
		result.turn = Vector3(0, roll * 0.70, roll * 0.65)
	else:
		result.body = Vector3(0, side, lift)
		result.turn = Vector3(-lift * 0.30, side * 0.35, roll)
	result.camera = Vector3(-arc.x * (wind + settle) * 0.32,
		arc.y * crossing * 0.20, (0.10 if index == 0 else -0.10) * settle)
	return result
