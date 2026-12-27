extends SceneTree
## Prüft Speicherung in einem einmaligen Testpfad. Mit --workspace-fixture
## liegt dieser bei eingeschränkten Schreibrechten im Projektcache.

const Rules = preload("res://chess_rules.gd")
const Save = preload("res://local_save.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("SPIELSTANDREGRESSION: " + message)


func _write_text(path: String, contents: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "Testdatei schreibbar")
	if file != null:
		file.store_string(contents)
		file.close()


func _run() -> void:
	var directory := "res://.godot/" if OS.get_cmdline_user_args().has("--workspace-fixture") else "user://"
	var path := "%ssave-regression-%s-%s.json" % [directory, OS.get_process_id(), Time.get_ticks_usec()]
	var temporary := "%s.%s.tmp" % [path, OS.get_process_id()]
	# Bestehende Dateien werden auch bei einer Namenskollision niemals überschrieben.
	if FileAccess.file_exists(path) or FileAccess.file_exists(temporary):
		_check(false, "Testpfad bereits vorhanden")
		quit(1)
		return
	_check(Save.inspect(path).status == Save.Status.MISSING, "Fehlender Spielstand")
	var position = Rules.from_fen()
	for move: String in ["e2e4", "e7e5", "g1f3"]:
		_check(position.play_notation(move), "Vorbereitungszug " + move)
	_check(Save.write(path, position, true, "coral", false) == OK, "Aktive Partie speichern")
	var loaded := Save.read(path)
	_check(loaded.get("status") == Save.Status.ACTIVE, "Aktive Partie geladen")
	if loaded.has("position"):
		_check(loaded.position.position_key() == position.position_key() and
			loaded.position.move_log == position.move_log, "Stellung und Zugfolge stimmen überein")
	_check(loaded.get("skin") == "coral" and loaded.get("first_player_white") == false,
		"Auswahl und Farbzuordnung erhalten")

	_write_text(path, "{defektes JSON")
	_check(Save.inspect(path).status == Save.Status.INVALID and Save.read(path).is_empty(),
		"Beschädigtes JSON abgelehnt")
	_write_text(path, '{"version":2,"active":true,"moves":[]}')
	_check(Save.inspect(path).status == Save.Status.INVALID, "Unbekannte Version abgelehnt")
	_write_text(path, '{"version":1,"active":true,"moves":["e2e5"]}')
	var invalid := Save.inspect(path)
	_check(invalid.status == Save.Status.INVALID and invalid.get("invalid_ply") == 1,
		"Illegaler Zug mit Zugnummer abgelehnt")
	_write_text(path, '{"version":1,"active":true,"moves":[42]}')
	_check(Save.inspect(path).status == Save.Status.INVALID, "Ungültiger Zugtyp abgelehnt")

	var mate = Rules.from_fen()
	for move: String in ["f2f3", "e7e5", "g2g4", "d8h4"]:
		_check(mate.play_notation(move), "Mattfolge " + move)
	_check(mate.automatic_outcome().reason == Rules.EndReason.MATE, "Partie endet mit Matt")
	_check(Save.write(path, mate, false) == OK, "Beendete Partie speichern")
	_check(Save.inspect(path).status == Save.Status.INACTIVE and Save.restore(path) == null,
		"Beendete Partie ist nicht fortsetzbar")
	_check(Save.write(path, mate, true) == OK, "Aktiv markierte Mattfolge schreiben")
	var invalid_mate := Save.inspect(path)
	_check(invalid_mate.status == Save.Status.INVALID and invalid_mate.get("invalid_ply") == 4,
		"Aktiv markierte Partie nach Matt abgelehnt")
	if FileAccess.file_exists(path):
		_check(DirAccess.remove_absolute(path) == OK, "Eigene Testdatei entfernt")
	_check(not FileAccess.file_exists(temporary), "Keine temporäre Datei zurückgeblieben")
	print("SPIELSTANDREGRESSION Fehler=", failures)
	quit(1 if failures else 0)
