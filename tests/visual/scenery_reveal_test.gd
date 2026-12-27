extends SceneTree
## Prüft die gestaffelte Szenerie ohne Änderungen an Spielständen.

const THEMES := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("SCENERY REVEAL: " + label)

func _run() -> void:
	for theme: String in THEMES:
		var pack = load("res://" + theme + "_presentation.tres")
		var hall = pack.arena_script.new()
		var arena = hall.create_geometry(pack.palette)
		hall.free()
		arena.hide()
		root.add_child(arena)
		await arena.prepare_playable(pack.palette)
		if theme == "forest":
			_check(arena.pending_base_details, "Wald-Details wurden vor Spielbarkeit geladen")
			_check(arena.get_node_or_null("SzenerieAufbau") == null, "Waldobjekte sind vor Spielbarkeit vorhanden")
		arena.set_scenery_motion(false)
		arena.show()
		if theme == "forest":
			# The view is set before deferred scenery exists, as in the game.
			arena.last_strength = 1.0
			arena.orient(Vector3.BACK)
		if arena.pending_base_details:
			await arena.finish_playable()
		if theme == "forest":
			_check(arena.wings.size() == 4, "Waldquadranten fehlen")
			if arena.wings.size() == 4:
				_check(not arena.wings[2].visible, "Wald am Kamerarand verdeckt das Brett")
				arena.orient(Vector3.FORWARD)
				_check(not arena.wings[0].visible and arena.wings[2].visible, "Waldsicht folgt der Kamera nicht")
		var reveal = arena.get_node_or_null("SzenerieAufbau")
		_check(reveal != null, theme + " Szenerie fehlt")
		if reveal == null:
			arena.free()
			continue
		_check(reveal.groups.size() >= 2, theme + " mehrere Gruppen fehlen")
		_check(reveal.ready_groups.size() == reveal.groups.size(), theme + " Gruppen unvollständig")
		_check(not reveal.animations.is_empty(), theme + " Aufbau startet nicht")
		arena.set_scenery_motion(true)
		_check(reveal.animations.is_empty(), theme + " Animation läuft reduziert weiter")
		for group: Node3D in reveal.groups:
			_check(group.visible and group.scale.is_equal_approx(Vector3.ONE), theme + " Gruppe nicht vollständig")
			var meshes := group.find_children("*", "MeshInstance3D", true, false)
			var instances := group.find_children("*", "MultiMeshInstance3D", true, false)
			_check(not meshes.is_empty() or not instances.is_empty(), theme + " Gruppe ohne Geometrie")
		arena.free()
	await _check_forest_settings()
	print("SCENERY REVEAL TEST Fehler=", failures)
	quit(1 if failures else 0)


func _check_forest_settings() -> void:
	var pack = load("res://forest_presentation.tres")
	var hall = pack.arena_script.new()
	var arena = hall.create_geometry(pack.palette)
	hall.free()
	root.add_child(arena)
	await arena.prepare_playable(pack.palette)
	arena.set_scenery_motion(true)
	await arena.finish_playable()
	var reveal = arena.get_node_or_null("SzenerieAufbau")
	_check(reveal != null, "Wald bei reduzierter Bewegung fehlt")
	if reveal != null:
		_check(reveal.animations.is_empty(), "Wald animiert bei reduzierter Bewegung")
		for group: Node3D in reveal.groups:
			_check(group.visible and group.scale.is_equal_approx(Vector3.ONE), "Reduzierter Wald unvollständig")
	arena.free()

	hall = pack.arena_script.new()
	arena = hall.create_geometry(pack.palette)
	hall.free()
	root.add_child(arena)
	await arena.prepare_playable(pack.palette)
	var checks := [0]
	arena.build_cancelled = func() -> bool:
		checks[0] += 1
		return checks[0] >= 12
	await arena.finish_playable()
	_check(arena.pending_base_details, "Abgebrochener Wald meldet Fertigstellung")
	reveal = arena.get_node_or_null("SzenerieAufbau")
	_check(reveal == null or reveal.ready_groups.size() < reveal.groups.size(), "Abgebrochener Wald baut vollständig weiter")
	arena.free()
