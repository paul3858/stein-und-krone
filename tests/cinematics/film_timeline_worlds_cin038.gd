extends SceneTree
## All ten worlds retain the soundtrack contact, forward time and seekable poses.

const Base := preload("res://cinematics/world_base.gd")
const Timeline := preload("res://cinematics/film_timeline.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _initialize() -> void:
	var signatures := {}
	var cases := 0
	for skin: String in WORLDS:
		for event: String in EVENTS:
			cases += 1
			var label := skin + "/" + event
			var audio := Base.audio_contact_beat(event)
			var contact := Base.contact_beat(event, skin)
			var map := func(p: float) -> float: return Base.tempo_progress(p, event, skin)
			check(absf(map.call(audio) - contact) < 0.000001, label + " audio/contact")
			for knot: float in [0.0, 0.24, 0.43, 0.74, 0.90, 1.0]:
				check(absf(map.call(knot) - knot) < 0.000001, label + " landmark")
			check(is_zero_approx(map.call(-1.0)) and is_equal_approx(map.call(2.0), 1.0), label + " clamp")
			var previous := 0.0
			for i in range(1, 20001):
				var current: float = map.call(float(i) / 20000.0)
				if not is_finite(current) or current < previous - 0.000000001 or current > 1.000000001:
					check(false, label + " monotonicity at " + str(i))
					break
				previous = current
			for knot: float in [0.24, 0.43, audio, 0.74, 0.90]:
				var epsilon := 0.000001
				var left: float = (map.call(knot) - map.call(knot - epsilon)) / epsilon
				var right: float = (map.call(knot + epsilon) - map.call(knot)) / epsilon
				check(absf(left - right) < 0.005, label + " continuous speed")
			for p: float in [0.83, 0.335, audio, 0.06, 0.95, 0.335]:
				var first: float = map.call(p)
				map.call(1.0 - p)
				check(absf(first - map.call(p)) < 0.000000001, label + " seek")
			if event in ["capture_rook", "capture_queen"]:
				var halfway := lerpf(0.43, audio, 0.5)
				check(contact - map.call(halfway) > map.call(halfway) - 0.43,
					label + " accelerating approach")
			var signature := PackedFloat64Array()
			for p: float in [0.12, 0.335, (0.43 + audio) * 0.5, (audio + 0.74) * 0.5, 0.82, 0.95]:
				signature.append(map.call(p))
			signatures[label] = signature
	# All worlds have measurably distinct movement for each event. Each
	# world's event profiles also differ, including where contacts coincide.
	for event: String in EVENTS:
		for i in range(WORLDS.size()):
			for j in range(i + 1, WORLDS.size()):
				var a: PackedFloat64Array = signatures[WORLDS[i] + "/" + event]
				var b: PackedFloat64Array = signatures[WORLDS[j] + "/" + event]
				check(distance(a, b) > 0.003, event + " distinct worlds")
	for skin: String in WORLDS:
		for i in range(EVENTS.size()):
			for j in range(i + 1, EVENTS.size()):
				var a: PackedFloat64Array = signatures[skin + "/" + EVENTS[i]]
				var b: PackedFloat64Array = signatures[skin + "/" + EVENTS[j]]
				check(distance(a, b) > 0.003, skin + " distinct events")
	print("CIN-038 world timelines cases=", cases, " failures=", failures)
	quit(1 if failures else 0)

func distance(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var result := 0.0
	for i in range(a.size()):
		result = maxf(result, absf(a[i] - b[i]))
	return result

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 timeline " + label)
