extends RefCounted
## Stable, seek-independent variation. Previewing a move never advances a sequence.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const VARIANTS := 3

static func sequence_key(skin: String, event: String, attacker: String) -> String:
	return "%s/%s/%s" % [skin, event, attacker.to_upper()]

static func variant_for(skin: String, event: String, attacker: String, occurrence: int) -> int:
	var world := maxi(0, WORLDS.find(skin))
	var action := maxi(0, EVENTS.find(event))
	var role := maxi(0, ROLES.find(attacker.to_upper()))
	return posmod(world * 2 + action + role * 2 + maxi(0, occurrence), VARIANTS)

static func duration(base: float, variant: int, speed: float) -> float:
	var variation: float = [1.0, 1.06, 0.96][posmod(variant, VARIANTS)]
	var safe_speed := clampf(speed, 0.5, 1.5) if is_finite(speed) else 1.0
	return maxf(0.0, base) * variation / safe_speed
