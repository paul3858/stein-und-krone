extends SceneTree
## CIN-047 independent settings and authored Foley regression.
const Preferences := preload("res://visual_preferences.gd")
const Foley := preload("res://cinematics/film_foley.gd")
const Audio := preload("res://cinematics/film_audio.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 QA " + label)

func _settings() -> void:
	var path := "user://cin047_qa_%s_%s.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var prefs := Preferences.new()
	_check(is_equal_approx(prefs.film_speed, 1.0) and is_equal_approx(prefs.film_intensity, 1.0), "defaults")
	prefs.film_speed = 0.65
	prefs.film_intensity = 0.27
	prefs.screen_shake = false
	prefs.intense_lights = false
	_check(prefs.save(path) == OK, "save")
	var restored := Preferences.new()
	restored.restore(path)
	_check(is_equal_approx(restored.film_speed, 0.65) and is_equal_approx(restored.film_intensity, 0.27)
		and not restored.screen_shake and not restored.intense_lights, "round trip")
	var malformed := ConfigFile.new()
	malformed.set_value("film", "tempo", 500.0)
	malformed.set_value("film", "effektstaerke", -10.0)
	_check(malformed.save(path) == OK, "fixture")
	restored.restore(path)
	_check(is_equal_approx(restored.film_speed, 1.5) and is_zero_approx(restored.film_intensity), "clamp")
	malformed.set_value("film", "tempo", "invalid")
	malformed.set_value("film", "effektstaerke", "invalid")
	malformed.save(path)
	restored.restore(path)
	_check(is_equal_approx(restored.film_speed, 1.0) and is_equal_approx(restored.film_intensity, 1.0), "invalid fallback")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _contact_cues(cues: Array) -> Array:
	var result := []
	for cue: Array in cues:
		if int(cue[1]) in [3, 5]:
			result.append([cue[0], cue[1]])
	return result

func _foley() -> void:
	for skin: String in WORLDS:
		for event: String in EVENTS:
			var original: Array = []
			var contacts: Array = []
			var changed := 0
			for variant in range(3):
				var foley := Foley.new()
				root.add_child(foley)
				var ok := foley.configure(skin, event, 12.0, 0.8, [], "N", variant, 1.0)
				_check(ok, skin + "/" + event + " configure " + str(variant))
				if not ok:
					foley.free()
					continue
				var cues: Array = foley.get("_cues").duplicate(true)
				var anchors := _contact_cues(cues)
				_check(not anchors.is_empty(), skin + "/" + event + " contact")
				if variant == 0:
					original = cues
					contacts = anchors
				else:
					_check(anchors == contacts, skin + "/" + event + " anchored")
					if cues != original:
						changed += 1
				foley.set_speed(1.5)
				_check(is_equal_approx(float(foley.get("_seconds")), 8.0), skin + "/" + event + " speed")
				foley.sample(0.75, Vector2.ZERO, Vector2.ONE)
				foley.sample(0.2, Vector2.ZERO, Vector2.ONE)
				foley.stop()
				foley.free()
				cases += 1
			_check(changed == 2, skin + "/" + event + " distinct variants")

func _run() -> void:
	_settings()
	_foley()
	print("CIN-047 QA settings/foley cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
