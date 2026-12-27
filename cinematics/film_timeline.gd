extends RefCounted
## Authored, continuous scene clocks for the clockwork films. The director and
## the soundtrack keep their original clock; only the sampled scene time moves.

# Each pair is a fraction of the audio interval and of the corresponding scene
# interval. Sections cover preparation, action, settling, return, and release.
# Uneven spacing gives the mechanisms distinct holds and acceleration.
const PROFILES := {
	"castle": [
		[Vector2(0.26, 0.12), Vector2(0.62, 0.48)],
		[Vector2(0.30, 0.10), Vector2(0.60, 0.48), Vector2(0.82, 0.86)],
		[Vector2(0.24, 0.46), Vector2(0.58, 0.80)],
		[Vector2(0.32, 0.18), Vector2(0.73, 0.72)],
		[Vector2(0.48, 0.62)]],
	"promotion": [
		[Vector2(0.35, 0.18), Vector2(0.76, 0.65)],
		[Vector2(0.35, 0.11), Vector2(0.68, 0.51), Vector2(0.89, 0.83)],
		[Vector2(0.20, 0.40), Vector2(0.62, 0.82)],
		[Vector2(0.37, 0.24), Vector2(0.78, 0.82)],
		[Vector2(0.55, 0.70)]],
	"capture_rook": [
		[Vector2(0.43, 0.12), Vector2(0.72, 0.53)],
		[Vector2(0.42, 0.05), Vector2(0.72, 0.32), Vector2(0.90, 0.77)],
		[Vector2(0.18, 0.40), Vector2(0.55, 0.74)],
		[Vector2(0.38, 0.12), Vector2(0.74, 0.66)],
		[Vector2(0.55, 0.76)]],
	"capture_queen": [
		[Vector2(0.30, 0.11), Vector2(0.66, 0.52)],
		[Vector2(0.48, 0.10), Vector2(0.75, 0.49), Vector2(0.90, 0.83)],
		[Vector2(0.20, 0.52), Vector2(0.59, 0.83)],
		[Vector2(0.37, 0.20), Vector2(0.72, 0.75)],
		[Vector2(0.45, 0.64)]],
	"mate": [
		[Vector2(0.37, 0.15), Vector2(0.73, 0.57)],
		[Vector2(0.38, 0.07), Vector2(0.70, 0.38), Vector2(0.90, 0.80)],
		[Vector2(0.16, 0.40), Vector2(0.52, 0.73)],
		[Vector2(0.45, 0.22), Vector2(0.78, 0.73)],
		[Vector2(0.55, 0.70)]],
}

static var _tracks: Dictionary = {}

## For each world, five event rows follow castle, promotion, rook capture,
## queen capture and mate. Each row gives the scene-time fraction at the
## midpoint of six intervals: awakening, preparation, approach, impact
## follow-through, settling and release. Small values delay a movement, large
## values spend more of the interval on its return or settling motion.
##
## The landmarks at 0, .24, .43, the audio contact, .74, .90 and 1 remain
## fixed. These authored intermediate poses give each material its own weight
## without moving the sound accent or making a seek stateful.
const WORLD_PROFILES := {
	"stone": [
		[0.30, 0.42, 0.31, 0.71, 0.30, 0.62], # Sliding beds
		[0.21, 0.28, 0.18, 0.81, 0.40, 0.65], # Rising monolith
		[0.24, 0.18, 0.10, 0.86, 0.27, 0.54], # Compressed strike
		[0.20, 0.15, 0.13, 0.77, 0.32, 0.57], # Cracking release
		[0.19, 0.30, 0.15, 0.84, 0.21, 0.46], # Settling vault
	],
	"forest": [
		[0.70, 0.62, 0.36, 0.69, 0.45, 0.74], # Paired growth
		[0.75, 0.40, 0.24, 0.79, 0.59, 0.68], # Bud and unfurl
		[0.59, 0.31, 0.14, 0.85, 0.36, 0.63], # Branch snap
		[0.68, 0.26, 0.19, 0.72, 0.67, 0.78], # Sweeping canopy
		[0.63, 0.51, 0.26, 0.75, 0.52, 0.71], # Roots settle
	],
	"forge": [
		[0.38, 0.23, 0.21, 0.82, 0.33, 0.47], # Paired presses
		[0.28, 0.17, 0.14, 0.88, 0.52, 0.60], # Pour and cast
		[0.33, 0.12, 0.08, 0.92, 0.20, 0.41], # Hammer recoil
		[0.27, 0.14, 0.11, 0.86, 0.39, 0.48], # Hot press
		[0.31, 0.20, 0.16, 0.90, 0.25, 0.40], # Furnace quench
	],
	"winter": [
		[0.46, 0.68, 0.32, 0.76, 0.30, 0.70], # Balanced facets
		[0.36, 0.53, 0.20, 0.83, 0.46, 0.76], # Crystallization
		[0.43, 0.28, 0.12, 0.89, 0.24, 0.65], # Brittle snap
		[0.39, 0.35, 0.16, 0.80, 0.57, 0.73], # Refracted sweep
		[0.34, 0.48, 0.23, 0.86, 0.35, 0.62], # Frost settles
	],
	"coral": [
		[0.77, 0.39, 0.62, 0.32, 0.66, 0.82], # Countercurrents
		[0.69, 0.57, 0.31, 0.71, 0.39, 0.75], # Rising colony
		[0.61, 0.36, 0.19, 0.76, 0.42, 0.68], # Short pressure front
		[0.74, 0.29, 0.24, 0.60, 0.71, 0.81], # Rolling surge
		[0.66, 0.48, 0.34, 0.68, 0.54, 0.73], # Polyp drift
	],
	"astral": [
		[0.28, 0.73, 0.39, 0.70, 0.57, 0.31], # Orbit alignment
		[0.41, 0.65, 0.27, 0.82, 0.62, 0.43], # Stellar ignition
		[0.32, 0.55, 0.12, 0.86, 0.43, 0.27], # Crossing
		[0.37, 0.61, 0.18, 0.69, 0.75, 0.38], # Eclipse sweep
		[0.24, 0.67, 0.23, 0.79, 0.52, 0.30], # Meridian lock
	],
	"porcelain": [
		[0.59, 0.31, 0.46, 0.74, 0.28, 0.72], # Bell response
		[0.51, 0.64, 0.23, 0.85, 0.46, 0.77], # Painted bloom
		[0.47, 0.25, 0.11, 0.90, 0.19, 0.68], # Sharp chime
		[0.57, 0.39, 0.17, 0.78, 0.61, 0.83], # Ribbon stroke
		[0.53, 0.44, 0.25, 0.81, 0.33, 0.73], # Pendulum rest
	],
	"jade": [
		[0.35, 0.66, 0.37, 0.73, 0.36, 0.59], # Seal alignment
		[0.42, 0.36, 0.22, 0.79, 0.57, 0.66], # Core revealed
		[0.29, 0.22, 0.10, 0.88, 0.27, 0.49], # Seal strike
		[0.33, 0.27, 0.15, 0.76, 0.63, 0.55], # Rotating lock
		[0.26, 0.52, 0.21, 0.84, 0.39, 0.47], # Stamp settles
	],
	"aurora": [
		[0.68, 0.53, 0.42, 0.66, 0.47, 0.78], # Flux alignment
		[0.60, 0.39, 0.25, 0.72, 0.64, 0.70], # Light curtain rise
		[0.52, 0.27, 0.13, 0.84, 0.31, 0.61], # Ice discharge
		[0.63, 0.32, 0.16, 0.63, 0.73, 0.80], # Aurora sweep
		[0.57, 0.46, 0.20, 0.75, 0.55, 0.69], # Magnetic settling
	],
}

const EVENT_INDEX := {"castle": 0, "promotion": 1, "capture_rook": 2, "capture_queen": 3, "mate": 4}
static var _world_tracks: Dictionary = {}

## Alternate performances retain the same sound/contact landmarks. The smooth
## offset has zero slope at each boundary, so forward and backward seeks agree.
const VARIANT_BEATS := [
	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[-0.06, 0.08, -0.10, 0.09, -0.07, 0.05],
	[0.07, -0.09, 0.08, -0.10, 0.08, -0.06],
]

static func variant_progress(value: float, skin: String, event: String, role: String,
		variant: int, contact: float) -> float:
	var p := clampf(value, 0.0, 1.0)
	if variant <= 0:
		return p
	var knots := [0.0, 0.24, 0.43, contact, 0.74, 0.90, 1.0]
	var beats: Array = VARIANT_BEATS[posmod(variant, 3)]
	# Rotate the emphasis between preparation, strike and settling by world.
	var polarity := -1.0 if (skin.length() + event.length() + role.length()) % 2 == 0 else 1.0
	for i in range(knots.size() - 1):
		var start := float(knots[i])
		var end := float(knots[i + 1])
		if p <= end:
			var t := clampf((p - start) / maxf(0.00001, end - start), 0.0, 1.0)
			return p + sin(PI * t) * sin(PI * t) * (end - start) * float(beats[i]) * polarity
	return p

## Deterministic, monotone Hermite interpolation for the nine other worlds.
## Audio time is the input and scene time is the output. Tracks are cached
## only by their authored inputs, so arbitrary forward/backward seeks agree.
static func world_progress(value: float, skin: String, event: String, audio_contact: float, contact: float) -> float:
	var key := skin + "/" + event
	var track: Dictionary = _world_tracks.get(key, {})
	if track.is_empty() or track.audio != audio_contact or track.contact != contact:
		track = _make_world_track(skin, event, audio_contact, contact)
		_world_tracks[key] = track
	var p := clampf(value, 0.0, 1.0)
	var source: PackedFloat64Array = track.source
	var scene: PackedFloat64Array = track.scene
	var slopes: PackedFloat64Array = track.slopes
	for i in range(source.size() - 1):
		if p > source[i + 1]:
			continue
		var span := source[i + 1] - source[i]
		var t := clampf((p - source[i]) / span, 0.0, 1.0)
		var t2 := t * t
		var t3 := t2 * t
		return ((2.0 * t3 - 3.0 * t2 + 1.0) * scene[i]
			+ (t3 - 2.0 * t2 + t) * span * slopes[i]
			+ (-2.0 * t3 + 3.0 * t2) * scene[i + 1]
			+ (t3 - t2) * span * slopes[i + 1])
	return 1.0

static func _make_world_track(skin: String, event: String, audio_contact: float, contact: float) -> Dictionary:
	var profiles: Array = WORLD_PROFILES.get(skin, WORLD_PROFILES["stone"])
	var profile: Array = profiles[int(EVENT_INDEX.get(event, 4))]
	var raw := [0.0, 0.24, 0.43, audio_contact, 0.74, 0.90, 1.0]
	var posed := [0.0, 0.24, 0.43, contact, 0.74, 0.90, 1.0]
	var source := PackedFloat64Array([0.0])
	var scene := PackedFloat64Array([0.0])
	for i in range(profile.size()):
		if i == 0:
			# Preserve the opening handoff at .12. The world still varies
			# within its first half, before the shared staging landmark.
			source.append(0.06)
			scene.append(0.06 * (0.72 + float(profile[i]) * 0.56))
			source.append(0.12)
			scene.append(0.12)
			source.append(0.18)
			scene.append(0.12 + 0.06 * (0.50 + float(profile[i])))
		else:
			source.append(lerpf(float(raw[i]), float(raw[i + 1]), 0.5))
			scene.append(lerpf(float(posed[i]), float(posed[i + 1]), float(profile[i])))
		source.append(float(raw[i + 1]))
		scene.append(float(posed[i + 1]))
	var slopes := PackedFloat64Array()
	for i in range(source.size()):
		var left := maxi(0, i - 1)
		var right := mini(source.size() - 1, i + 1)
		var before := (scene[i] - scene[left]) / (source[i] - source[left]) if i > 0 else 0.0
		var after := (scene[right] - scene[i]) / (source[right] - source[i]) if right > i else 0.0
		if i == 0:
			slopes.append(after)
		elif i == source.size() - 1:
			slopes.append(before)
		else:
			# Harmonic secant slopes preserve monotonicity at each knot.
			slopes.append(2.0 * before * after / (before + after))
	return {"source": source, "scene": scene, "slopes": slopes, "audio": audio_contact, "contact": contact}

## The audio accent and scene contact are supplied by WorldBase so both use
## the same authoritative anchors as the director and sound generator.
static func clockwork_progress(value: float, event: String, audio_contact: float, contact: float) -> float:
	var p := clampf(value, 0.0, 1.0)
	var track: Dictionary = _tracks.get(event, {})
	if track.is_empty() or track.audio != audio_contact or track.contact != contact:
		track = _make_track(event, audio_contact, contact)
		_tracks[event] = track
	var source: PackedFloat64Array = track.source
	var scene: PackedFloat64Array = track.scene
	var slopes: PackedFloat64Array = track.slopes
	for i in range(source.size() - 1):
		if p > source[i + 1]:
			continue
		var span := source[i + 1] - source[i]
		var t := clampf((p - source[i]) / span, 0.0, 1.0)
		var t2 := t * t
		var t3 := t2 * t
		return ((2.0 * t3 - 3.0 * t2 + 1.0) * scene[i]
			+ (t3 - 2.0 * t2 + t) * span * slopes[i]
			+ (-2.0 * t3 + 3.0 * t2) * scene[i + 1]
			+ (t3 - t2) * span * slopes[i + 1])
	return 1.0

static func _make_track(event: String, audio_contact: float, contact: float) -> Dictionary:
	var profile: Array = PROFILES.get(event, PROFILES.mate)
	var raw_knots := [0.24, 0.43, audio_contact, 0.74, 0.90, 1.0]
	var scene_knots := [0.24, 0.43, contact, 0.74, 0.90, 1.0]
	var source := PackedFloat64Array([0.0, 0.12, 0.24])
	var scene := PackedFloat64Array([0.0, 0.12, 0.24])
	for i in range(profile.size()):
		for point: Vector2 in profile[i]:
			source.append(lerpf(raw_knots[i], raw_knots[i + 1], point.x))
			scene.append(lerpf(scene_knots[i], scene_knots[i + 1], point.y))
		source.append(raw_knots[i + 1])
		scene.append(scene_knots[i + 1])
	# Harmonic means of adjacent positive secants keep the Hermite curve
	# monotone and its first derivative continuous at each authored beat.
	var slopes := PackedFloat64Array()
	for i in range(source.size()):
		var left := maxi(0, i - 1)
		var right := mini(source.size() - 1, i + 1)
		var before := (scene[i] - scene[left]) / (source[i] - source[left]) if i > 0 else 0.0
		var after := (scene[right] - scene[i]) / (source[right] - source[i]) if right > i else 0.0
		if i == 0:
			slopes.append(after)
		elif i == source.size() - 1:
			slopes.append(before)
		else:
			slopes.append(2.0 * before * after / (before + after))
	return {"source": source, "scene": scene, "slopes": slopes, "audio": audio_contact, "contact": contact}
