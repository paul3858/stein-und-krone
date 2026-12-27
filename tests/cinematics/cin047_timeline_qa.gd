extends SceneTree
## Contact anchors, monotonic speed and variant separation across all films.
const Timeline := preload("res://cinematics/film_timeline.gd")
const World := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error("CIN-047 TIMELINE " + label)

func _run() -> void:
	var cases := 0
	for skin: String in SKINS:
		for event: String in EVENTS:
			var contact := World.contact_beat(event, skin)
			var audio := World.audio_contact_beat(event)
			_check(absf(World.tempo_progress(audio, event, skin) - contact) < 0.00001,
				skin + "/" + event + " audio")
			for role: String in ROLES:
				var midpoints: Array[float] = []
				for variant in range(3):
					var label := "%s/%s/%s/%d" % [skin, event, role, variant]
					for knot: float in [0.0, 0.24, 0.43, contact, 0.74, 0.90, 1.0]:
						_check(absf(Timeline.variant_progress(knot, skin, event, role, variant, contact)
							- knot) < 0.00001, label + " anchor")
					var previous := 0.0
					for step in range(1, 1001):
						var value := Timeline.variant_progress(float(step) / 1000.0,
							skin, event, role, variant, contact)
						_check(is_finite(value) and value >= previous and value <= 1.00001,
							label + " monotone")
						previous = value
					midpoints.append(Timeline.variant_progress(0.335, skin, event, role, variant, contact))
					cases += 1
				_check(absf(midpoints[0] - midpoints[1]) > 0.0001 and
					absf(midpoints[1] - midpoints[2]) > 0.0001, skin + "/" + event + "/" + role + " tempo")
	print("CIN-047 QA timeline cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
