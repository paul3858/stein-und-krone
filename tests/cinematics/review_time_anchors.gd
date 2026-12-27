extends SceneTree
## Prüft die Zuordnung der Tonakzente zur Szene in allen Filmräumen.

const Base := preload("res://cinematics/world_base.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
# Positionen der Kontaktakzente in tools/synthesize_cinematic_films.mjs.
const AUDIO_BEATS := {"castle": 0.55, "promotion": 0.58, "capture_rook": 0.54,
	"capture_queen": 0.61, "mate": 0.65}
const KNOTS := [0.0, 0.12, 0.24, 0.43, 0.74, 0.90, 1.0]
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 30:
			push_error("ACTION-029 timing " + label)

func _run() -> void:
	for id: String in IDS:
		for event: String in AUDIO_BEATS:
			var label := id + "/" + event
			var beat: float = AUDIO_BEATS[event]
			var contact := Base.contact_beat(event, id)
			_check(is_equal_approx(Base.audio_contact_beat(event), beat), label + " Tonanker")
			_check(absf(Base.tempo_progress(beat, event, id) - contact) < 0.00001,
				label + " Kontakt am Tonanker")
			for knot: float in KNOTS:
				_check(absf(Base.tempo_progress(knot, event, id) - knot) < 0.00001,
					label + " Zeitstützpunkt " + str(knot))
			# 10.000 Schritte erfassen auch kurze Rückläufe zwischen den Stützpunkten.
			var previous := 0.0
			for step in range(1, 10001):
				var time := Base.tempo_progress(float(step) / 10000.0, event, id)
				_check(is_finite(time) and time >= previous and time <= 1.00001,
					label + " Zeitverlauf bei " + str(step))
				previous = time
			_check(is_equal_approx(previous, 1.0), label + " Ende")
			var script := load("res://cinematics/world_%s.gd" % id) as GDScript
			if script == null or not script.can_instantiate():
				_check(false, label + " Welt lädt")
				continue
			var world = script.new()
			root.add_child(world)
			world.configure({"skin_id": id, "event": event, "attacker": "N", "victim": "Q",
				"promotion": "B", "white": true, "intense_lights": true})
			world.sample(beat)
			var identities: Array = world.get("_identities")
			_check(identities.size() == 2, label + " Figuren")
			for identity in identities:
				_check(is_equal_approx(identity.amount, 1.0) and identity.guardian.visible
					and not identity.normal_anchor.visible, label + " Vollform am Kontakt")
				_check(not identity.plates.visible and not identity.trim.visible and not identity.details.visible,
					label + " Übergangsplatten in Vollform ausgeblendet")
			world.sample(0.0)
			for identity in identities:
				_check(identity.normal_anchor.visible and not identity.guardian.visible
					and not identity.plates.visible and not identity.trim.visible and not identity.details.visible,
					label + " Ausgangsform ohne Übergangsplatten")
			world.sample(1.0)
			for identity in identities:
				_check(identity.normal_anchor.visible and not identity.guardian.visible
					and not identity.plates.visible and not identity.trim.visible and not identity.details.visible,
					label + " Rückkehr ohne Übergangsplatten")
			world.free()
			cases += 1
	print("ACTION-029 anchors cases=", cases, " failures=", failures)
	quit(1 if failures or cases != IDS.size() * AUDIO_BEATS.size() else 0)
