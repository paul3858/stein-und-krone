extends RefCounted
## Film-only combat direction. Coordinates are in the strike's right/up/forward
## frame. The board and the rule state never read these poses.

const STONE_FOREST := preload("res://cinematics/species_attacks_stone_forest.gd")
const FORGE_WINTER := preload("res://cinematics/species_attacks_forge_winter.gd")
const CLOCK_CORAL := preload("res://cinematics/species_attacks_clock_coral.gd")
const ASTRAL_PORCELAIN := preload("res://cinematics/species_attacks_astral_porcelain.gd")
const JADE_AURORA := preload("res://cinematics/species_attacks_jade_aurora.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const SHAPES := ["blade", "hammer", "spear", "axe", "claw", "ring", "fan",
	"orb", "chain", "ram", "wave", "shard", "wing", "root", "gear", "lance", "seal", "tendril"]
const MOTIONS := ["thrust", "sweep", "overhead", "orbit", "coil", "pulse",
	"dive", "zigzag", "fan", "snap"]
const IMPACTS := ["stagger", "spin", "lift", "crumble", "ripple", "lock"]
static var _profiles: Array = []
# Anticipation, strike flourish and recovery, authored in P/N/B/R/Q/K order.
# Each combination is assigned to one creature.
const PHRASES := [
	["LDR", "CDW", "HPR", "RVB", "TAF", "RVH"], # stone
	["CZB", "TAR", "HPS", "LDF", "HFS", "CVH"], # forest
	["LDH", "CCS", "RAB", "LVH", "TAW", "HPB"], # forge
	["SZR", "LDW", "RVS", "LDB", "HFR", "HAS"], # winter
	["CDR", "RDF", "HCS", "LDS", "TFR", "CCW"], # clockwork
	["TAS", "CCF", "HPW", "RVR", "SZS", "CZH"], # coral
	["HPF", "CCB", "RVF", "HCR", "TAH", "RVW"], # astral
	["LPW", "SZF", "CCR", "CDH", "TAB", "CDB"], # porcelain
	["LPR", "RAR", "CCH", "TVH", "HFF", "CZW"], # jade
	["SZB", "CDF", "HPH", "LVR", "LAH", "HCF"], # aurora
]
const PREP := {
	"L": Vector3(0, -0.22, -0.30), "R": Vector3(0, 0.40, -0.12),
	"T": Vector3(-0.38, 0.05, -0.12), "C": Vector3(0.26, 0.19, -0.32),
	"S": Vector3(0.43, -0.04, -0.19), "H": Vector3(0.02, 0.25, -0.26),
}
const STROKE := {
	"D": Vector3(0.0, 0.0, 0.0), "A": Vector3(-0.29, 0.13, 0.65),
	"C": Vector3(0.22, 0.25, 1.15), "V": Vector3(0.03, 0.37, -0.30),
	"Z": Vector3(-0.34, 0.05, -0.65), "F": Vector3(0.40, 0.10, 0.90),
	"P": Vector3(0.0, 0.18, 0.20),
}
const RECOVER := {
	"R": Vector3(0, 0, -0.27), "F": Vector3(-0.24, 0.02, -0.12),
	"S": Vector3(0.22, 0.16, -0.15), "H": Vector3(0, 0.08, 0.04),
	"B": Vector3(0.04, 0.25, -0.20), "W": Vector3(-0.08, -0.08, -0.38),
}

static func _load_profiles() -> void:
	if not _profiles.is_empty():
		return
	for group in [STONE_FOREST, FORGE_WINTER, CLOCK_CORAL, ASTRAL_PORCELAIN, JADE_AURORA]:
		_profiles.append_array(group.profiles())
	for i in range(_profiles.size()):
		_profiles[i] = (_profiles[i] as Dictionary).duplicate()
		_profiles[i]["phrase"] = PHRASES[i / 6][i % 6]
		_profiles[i]["world"] = WORLDS[i / 6]
		_profiles[i]["role"] = ROLES[i % 6]

static func profile_index(world: String, role: String) -> int:
	var w := WORLDS.find(world)
	var r := ROLES.find(role.to_upper())
	return w * 6 + r if w >= 0 and r >= 0 else -1

static func profile(world: String, role: String) -> Dictionary:
	_load_profiles()
	var index := profile_index(world, role)
	return _profiles[index] if index >= 0 and index < _profiles.size() else {}

static func frame(direction: Vector3) -> Basis:
	var forward := direction.normalized() if direction.length_squared() > 0.00001 else Vector3.FORWARD
	var right := Vector3.UP.cross(forward).normalized()
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	return Basis(right, forward.cross(right).normalized(), forward)

## A separate anticipation, attack flourish and recovery for each creature.
## Envelopes vanish at contact and at the ends of the film.
static func flourish(data: Dictionary, p: float, contact: float) -> Dictionary:
	var phrase := String(data.get("phrase", "LDR"))
	var prep := smoothstep(contact - 0.28, contact - 0.16, p) * (1.0 - smoothstep(contact - 0.16, contact - 0.04, p))
	var stroke := sin(PI * clampf((p - (contact - 0.16)) / 0.16, 0.0, 1.0))
	var recover := smoothstep(contact + 0.015, contact + 0.075, p) * (1.0 - smoothstep(contact + 0.075, contact + 0.20, p))
	var a: Vector3 = PREP.get(phrase.substr(0, 1), Vector3.ZERO)
	var b: Vector3 = STROKE.get(phrase.substr(1, 1), Vector3.ZERO)
	var c: Vector3 = RECOVER.get(phrase.substr(2, 1), Vector3.ZERO)
	var shift := a * prep + Vector3(b.x, b.y, 0) * stroke + c * recover
	var roll := a.x * prep * 1.2 + b.z * stroke + c.x * recover * 2.0
	return {"shift": shift, "roll": roll}

## Returns a local pose for the attacking creature. The offsets settle to zero
## at both ends, so the real board node can be returned without a snap.
static func body_pose(data: Dictionary, p: float, contact: float) -> Dictionary:
	var start := contact - 0.27
	var wind := smoothstep(start, contact - 0.15, p) * (1.0 - smoothstep(contact - 0.15, contact - 0.035, p))
	var drive := smoothstep(contact - 0.15, contact, p) * (1.0 - smoothstep(contact + 0.025, contact + 0.20, p))
	var settle := smoothstep(contact + 0.035, contact + 0.075, p) * (1.0 - smoothstep(contact + 0.075, contact + 0.20, p))
	var arc: Vector3 = data.get("arc", Vector3.ZERO)
	var reach := float(data.get("reach", 1.0))
	var side := arc.x
	var shift := Vector3(-side * 0.12 * wind, 0.0, -0.15 * wind)
	var turn := Vector3(-0.15 * wind, -side * 0.20 * wind, 0.0)
	match String(data.get("motion", "thrust")):
		"thrust":
			shift += Vector3(0, 0.015 * drive, 0.27 * drive)
			turn.x += 0.30 * drive - 0.07 * wind
		"snap":
			shift += Vector3(0, -0.035 * drive, 0.34 * drive - 0.07 * wind)
			turn.x += 0.42 * drive - 0.25 * wind
		"sweep":
			shift += Vector3(side * 0.25 * drive, 0.03 * drive, 0.16 * drive)
			turn += Vector3(0.08, side * 0.70, -arc.z * 0.24) * drive
		"fan":
			shift += Vector3(side * 0.35 * drive, 0.09 * drive, 0.11 * drive)
			turn += Vector3(-0.10, side * 0.50, -arc.z * 0.42) * drive
		"overhead":
			shift += Vector3(0, maxf(0.0, arc.y) * 0.24 * wind, 0.22 * drive)
			turn.x += 0.60 * drive - 0.26 * wind
		"dive":
			shift += Vector3(side * 0.14 * drive, arc.y * 0.31 * wind, 0.31 * drive)
			turn.x += 0.75 * drive - 0.10 * wind
			turn.z += side * 0.22 * drive
		"orbit":
			shift += Vector3(side * 0.22 * drive, arc.y * 0.10 * wind, 0.18 * drive)
			turn += Vector3(0.13, arc.z * 0.58, side * 0.24) * drive
		"coil":
			shift += Vector3(-side * 0.18 * wind, 0.02 * drive, 0.25 * drive)
			turn += Vector3(0.12, arc.z * 0.18, -side * 0.35) * wind
			turn += Vector3(0.20, -arc.z * 0.24, side * 0.28) * drive
		"zigzag":
			shift += Vector3(side * 0.34 * drive, 0, 0.21 * drive)
			turn += Vector3(0.16, -side * 0.42, side * 0.25) * drive
		"pulse":
			shift.z += 0.10 * drive - 0.07 * settle
			turn.x += 0.12 * drive
	shift *= reach
	shift.z -= 0.07 * settle
	var cue := flourish(data, p, contact)
	shift += Vector3(cue.shift) * 0.24
	turn.z += float(cue.roll) * 0.26
	return {"shift": shift, "turn": turn}

## Contact response is chosen by the receiving creature's anatomy.
static func reaction(data: Dictionary, p: float, contact: float) -> Dictionary:
	var hit := smoothstep(contact - 0.008, contact + 0.025, p) * (1.0 - smoothstep(contact + 0.055, contact + 0.17, p))
	var echo := smoothstep(contact + 0.045, contact + 0.085, p) * (1.0 - smoothstep(contact + 0.085, contact + 0.19, p))
	var arc: Vector3 = data.get("arc", Vector3.ZERO)
	var shift := Vector3.ZERO
	var turn := Vector3.ZERO
	match String(data.get("impact", "stagger")):
		"stagger":
			shift = Vector3(arc.x * 0.08, 0, 0.16) * hit
			turn = Vector3(0.28, 0, arc.x * 0.18) * hit - Vector3(0.10, 0, 0) * echo
		"spin":
			shift = Vector3(arc.x * 0.13, 0.02, 0.09) * hit
			turn = Vector3(0.10, 0.55 if arc.z >= 0 else -0.55, 0.14) * hit
		"lift":
			shift = Vector3(0, 0.19, 0.08) * hit
			turn = Vector3(-0.29, 0, 0) * hit
		"crumble":
			shift = Vector3(0, -0.07, 0.12) * hit
			turn = Vector3(0.20, 0, -0.12) * hit + Vector3(0, 0, 0.06) * echo
		"ripple":
			shift = Vector3(0, 0.045 * sin(hit * PI), 0.07) * hit
			turn = Vector3(0.12, 0.08 * arc.x, 0.10) * sin(hit * PI)
		"lock":
			shift = Vector3(0, 0, 0.10) * hit
			turn = Vector3(0.18, 0.08 * arc.z, 0) * hit
	# Each material settles differently after contact. The creature's own
	# recovery gesture adds a further, individually authored follow-through.
	var follow := Vector3.ZERO
	match String(data.get("world", "stone")):
		"stone": follow = Vector3(0, -0.07, 0.05)
		"forest": follow = Vector3(0.05, 0.13, -0.09)
		"forge": follow = Vector3(0, -0.03, -0.14)
		"winter": follow = Vector3(0, 0.015, 0.02)
		"clockwork": follow = Vector3(-0.08, 0.04, -0.06)
		"coral": follow = Vector3(0.12, 0.07, -0.04)
		"astral": follow = Vector3(-0.07, 0.12, 0.06)
		"porcelain": follow = Vector3(0.04, 0.02, -0.02)
		"jade": follow = Vector3(-0.10, -0.04, -0.06)
		"aurora": follow = Vector3(0.08, 0.10, 0.03)
	var phrase := String(data.get("phrase", "LDR"))
	var settle: Vector3 = RECOVER.get(phrase.substr(2, 1), Vector3.ZERO)
	shift += (follow + settle * 0.25) * echo
	turn += Vector3(follow.y, settle.x, follow.x - settle.y) * echo * 2.0
	return {"shift": shift, "turn": turn}

## Weapon trajectory, including a distinct wind-up, contact and recovery.
static func weapon_pose(data: Dictionary, p: float, contact: float, source: Vector3,
		target: Vector3, aim: Vector3 = Vector3.ZERO, variant: int = 0) -> Dictionary:
	var direction := aim if aim.length_squared() > 0.00001 else target - source
	direction.y = 0.0
	var basis := frame(direction)
	var arc: Vector3 = data.get("arc", Vector3.ZERO)
	var size: Vector3 = data.get("size", Vector3.ONE)
	var reach := float(data.get("reach", 1.0))
	var t := clampf((p - (contact - 0.16)) / 0.16, 0.0, 1.0)
	var wind := smoothstep(contact - 0.28, contact - 0.16, p) * (1.0 - smoothstep(contact - 0.16, contact - 0.07, p))
	var release := 1.0 - smoothstep(contact + 0.035, contact + 0.19, p)
	var growth := smoothstep(contact - 0.27, contact - 0.18, p) * release
	var u := pow(t, 1.7)
	var lateral := 0.0
	var height := 0.0
	var roll := arc.z * wind
	var pitch := 0.0
	var yaw := 0.0
	var bell := sin(t * PI)
	match String(data.get("motion", "thrust")):
		"thrust":
			u = pow(t, 2.0)
			pitch = -0.10 * wind
		"snap":
			u = smoothstep(0.35, 1.0, t)
			yaw = arc.x * 0.35 * wind
		"sweep":
			u = smoothstep(0.0, 1.0, t)
			lateral = arc.x * bell
			yaw = -arc.x * bell * 1.3
			roll += arc.z * bell * 0.6
		"overhead", "dive":
			u = pow(t, 1.8 if data.motion == "overhead" else 1.25)
			height = arc.y * bell
			pitch = -1.15 * wind - 0.75 * bell
		"orbit", "coil":
			var angle := t * TAU * (1.0 if data.motion == "orbit" else 1.5)
			lateral = arc.x * sin(angle) * bell
			height = arc.y * cos(angle) * bell
			roll += arc.z * sin(t * PI)
			yaw = -arc.x * bell * 0.55
		"pulse":
			u = pow(t, 2.5)
			height = arc.y * bell * 0.35
		"zigzag":
			lateral = arc.x * sin(t * TAU * 1.5) * bell
			height = arc.y * bell * 0.45
			yaw = arc.x * cos(t * TAU * 1.5) * bell
		"fan":
			lateral = arc.x * bell
			height = arc.y * bell * 0.6
			roll += arc.z * bell
			yaw = -arc.x * bell
	var origin := source + Vector3.UP * 0.92 - basis.z * (0.18 + 0.22 * wind * reach)
	origin += basis.x * (-arc.x * 0.35 * wind) + Vector3.UP * (arc.y * 0.22 * wind)
	# Rings and seals strike with their face; pointed weapons with their tip.
	var contact_depth := 0.13 if String(data.get("shape", "")) in ["ring", "gear", "seal"] else 0.92
	var end := target + Vector3.UP * 0.88 - basis.z * size.z * contact_depth
	var at := origin.lerp(end, u) + basis.x * lateral + Vector3.UP * height
	var cue := flourish(data, p, contact)
	var accent := Vector3(cue.shift)
	at += basis * accent * 0.55
	roll += float(cue.roll)
	# Alternate the approach on repeated scenes while keeping the same contact.
	var variation := [0.0, -0.24, 0.24][posmod(variant, 3)] as float
	at += basis.x * variation * bell
	roll += variation * bell * 1.6
	var follow := smoothstep(contact, contact + 0.035, p) * (1.0 - smoothstep(contact + 0.04, contact + 0.13, p))
	at += basis.z * follow * 0.10 * reach
	var rotation := basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	return {"transform": Transform3D(rotation.scaled_local(size * maxf(0.0001, growth)), at),
		"position": at, "basis": rotation, "growth": growth, "travel": u}
