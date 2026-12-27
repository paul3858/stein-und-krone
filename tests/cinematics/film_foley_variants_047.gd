extends SceneTree
## Verify material cues vary without moving the impact anchor.
const Foley := preload("res://cinematics/film_foley.gd")
const FilmAudio := preload("res://cinematics/film_audio.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 FOLEY " + label)

func _run() -> void:
	var cases := 0
	for skin: String in Foley.SKINS:
		for event: String in Foley.EVENTS:
			var previous: Array = []
			for variant in range(3):
				var foley := Foley.new()
				root.add_child(foley)
				_check(foley.configure(skin, event, 16.0, 0.8, [], "N", variant, 1.0),
					skin + event + " configure")
				var cues: Array = foley._cues.duplicate(true)
				var contact := roundi(float(FilmAudio.CONTACT[event]) * 1000.0)
				var anchored := false
				var last := -1
				for cue: Array in cues:
					_check(int(cue[0]) >= last, skin + event + " cue order")
					last = int(cue[0])
					if int(cue[1]) in [3, 5] and int(cue[0]) == contact:
						anchored = true
				_check(anchored, skin + event + " contact")
				if variant > 0:
					_check(cues != previous, skin + event + " distinct")
				previous = cues
				foley.free()
				cases += 1
	print("CIN-047 FOLEY cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
