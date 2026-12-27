extends SceneTree
## Film selection and timing, followed by viewport lifecycle checks when worlds exist.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CINEMATIC-028: " + label)

func _run() -> void:
	var path := "res://cinematics/director.gd"
	_check(ResourceLoader.exists(path), "Director vorhanden")
	if not ResourceLoader.exists(path):
		quit(1)
		return
	var director = load(path)
	_check(director.classify("", "", false, false) == "", "Normalzug ohne Film")
	_check(director.classify("p", "", false, false) == "", "Normaler Schlag ohne Film")
	_check(director.classify("r", "", false, false) == "capture_rook", "Turmschlag")
	_check(director.classify("q", "", false, false) == "capture_queen", "Damenschlag")
	_check(director.classify("q", "n", false, false) == "promotion", "Umwandlung vor Schlag")
	_check(director.classify("r", "q", false, true) == "mate", "Matt vor Umwandlung")
	_check(director.classify("", "", true, false) == "castle", "Rochade")
	for id: String in IDS:
		for event: String in EVENTS:
			var seconds: float = director.duration_for(id, event)
			_check(seconds >= 10.0 and seconds <= 19.0, id + "/" + event + " Dauer")
	root.size = Vector2i(1280, 800)
	for id: String in IDS:
		var film = director.new()
		root.add_child(film)
		var event: String = EVENTS[IDS.find(id) % EVENTS.size()]
		var context := {"skin_id": id, "event": event, "attacker": "N", "victim": "Q",
			"promotion": "R", "white": false, "intense_lights": false, "screen_shake": false}
		var before := Time.get_ticks_usec()
		var started: bool = film.play(context, director.duration_for(id, event), 0.7)
		var setup_ms := (Time.get_ticks_usec() - before) / 1000.0
		print("FILM SETUP ", id, " ms=", snappedf(setup_ms, 0.01))
		_check(started, id + " Welt geladen")
		if started:
			_check(film.viewport.own_world_3d and film.viewport.get_world_3d() != root.get_world_3d(),
				id + " unabhängige 3D-Welt")
			for progress: float in [0.0, 0.065, 0.13, 0.5, 0.88, 0.94, 1.0, 0.5]:
				film.sample(progress)
				_check(is_equal_approx(film.reveal, 1.0) if progress >= 0.13 and progress <= 0.88
					else film.reveal >= 0.0 and film.reveal <= 1.0, id + " Übergang " + str(progress))
			var viewport_id: int = film.viewport.get_instance_id()
			film.close()
			_check(not film.active and film.viewport == null and film.world == null, id + " Freigabe")
			film.close()
			await process_frame
			_check(not is_instance_id_valid(viewport_id), id + " Viewport gelöscht")
		film.free()
	await create_timer(0.5).timeout
	print("CINEMATIC DIRECTOR failures=", failures)
	quit(1 if failures else 0)
