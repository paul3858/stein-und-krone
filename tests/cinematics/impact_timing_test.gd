extends SceneTree
## Independent checks for the soundtrack-to-scene clock mapping.

const Base := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const STEPS := 1000

var failures := 0

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		if failures <= 30:
			push_error("IMPACT-034 timing " + label)

func _initialize() -> void:
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var audio: float = Base.audio_contact_beat(event)
			var visual: float = Base.contact_beat(event, skin)
			_check(absf(Base.tempo_progress(audio, event, skin) - visual) < 0.00001,
				label + " contact aligned")
			_check(absf(Base.tempo_progress(0.0, event, skin)) < 0.00001, label + " start")
			_check(absf(Base.tempo_progress(1.0, event, skin) - 1.0) < 0.00001, label + " end")
			var previous := 0.0
			var smallest := INF
			var largest := 0.0
			for i in range(1, STEPS + 1):
				var current: float = Base.tempo_progress(float(i) / STEPS, event, skin)
				var advance := current - previous
				_check(is_finite(current) and advance > 0.0, label + " forward clock")
				smallest = minf(smallest, advance)
				largest = maxf(largest, advance)
				previous = current
			_check(largest > smallest * 1.15, label + " varied pacing")
	print("IMPACT-034 timing cases=", SKINS.size() * EVENTS.size(), " failures=", failures)
	quit(1 if failures else 0)
