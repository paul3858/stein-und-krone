extends SceneTree
## Clockwork timing is continuous, monotone and locked to the soundtrack.

const Base := preload("res://cinematics/world_base.gd")
const Timeline := preload("res://cinematics/film_timeline.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SCENE_KNOTS := [0.0, 0.12, 0.24, 0.43, 0.74, 0.90, 1.0]
var failures := 0

func _initialize() -> void:
	for event: String in EVENTS:
		var audio := Base.audio_contact_beat(event)
		var contact := Base.contact_beat(event, "clockwork")
		var label := event + " "
		check(is_equal_approx(Base.tempo_progress(audio, event, "clockwork"), contact), label + "contact")
		for knot: float in SCENE_KNOTS:
			check(absf(Base.tempo_progress(knot, event, "clockwork") - knot) < 0.000001, label + "anchor")
		check(is_zero_approx(Base.tempo_progress(-1.0, event, "clockwork")), label + "clamp start")
		check(is_equal_approx(Base.tempo_progress(2.0, event, "clockwork"), 1.0), label + "clamp end")
		var last := 0.0
		for i in range(1, 20001):
			var p := float(i) / 20000.0
			var value := Base.tempo_progress(p, event, "clockwork")
			if not is_finite(value) or value < last - 0.000000001 or value > 1.000000001:
				check(false, label + "monotone " + str(i))
				break
			last = value
		for p: float in [0.831, 0.496, 0.02, 0.71, audio, 0.96, 0.496]:
			var first := Base.tempo_progress(p, event, "clockwork")
			Base.tempo_progress(1.0 - p, event, "clockwork")
			check(is_equal_approx(first, Base.tempo_progress(p, event, "clockwork")), label + "seek")
		# The action accelerates towards the contact instead of moving at a
		# constant rate. Check the first and last half of the approach.
		var mid := (0.43 + audio) * 0.5
		var at_start := Base.tempo_progress(0.43, event, "clockwork")
		var at_mid := Base.tempo_progress(mid, event, "clockwork")
		check(contact - at_mid > at_mid - at_start, label + "accelerating approach")
	# Event profiles differ even when evaluated with identical contact anchors.
	var rook := Timeline.clockwork_progress(0.52, "capture_rook", 0.61, 0.59)
	var queen := Timeline.clockwork_progress(0.52, "capture_queen", 0.61, 0.59)
	check(absf(rook - queen) > 0.0005, "distinct event profiles")
	print("CIN-038 timeline events=", EVENTS.size(), " failures=", failures)
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 " + label)
