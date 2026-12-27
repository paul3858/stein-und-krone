extends RefCounted

const Rules = preload("res://chess_rules.gd")
const DEFAULT_PATH := "user://lokale-partie.json"
enum Status { MISSING, INACTIVE, INVALID, ACTIVE }


static func restore(path: String) -> Rules:
	return read(path).get("position")


static func read(path: String) -> Dictionary:
	var save := inspect(path)
	return save if save.status == Status.ACTIVE else {}


static func inspect(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": Status.MISSING}
	var parsed := JSON.new()
	if parsed.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"status": Status.INVALID}
	var data: Variant = parsed.data
	if data is not Dictionary or data.get("version") != 1 or data.get("moves") is not Array or data.get("active") is not bool:
		return {"status": Status.INVALID}
	if data.get("active") != true:
		return {"status": Status.INACTIVE}
	var replay := replay_active(Rules.from_fen(), data.moves)
	if replay.status != Status.ACTIVE:
		return replay
	var skin: Variant = data.get("skin", "stone")
	var first_white: Variant = data.get("first_player_white", true)
	replay.skin = skin if skin is String else "stone"
	replay.first_player_white = first_white if first_white is bool else true
	return replay


static func replay_active(position: Rules, moves: Array) -> Dictionary:
	if position.automatic_outcome().reason != Rules.EndReason.NONE:
		return {"status": Status.INVALID, "invalid_ply": 0}
	for index in moves.size():
		var notation: Variant = moves[index]
		if notation is not String or not position.play_notation(notation):
			return {"status": Status.INVALID, "invalid_ply": index + 1}
		if position.automatic_outcome().reason != Rules.EndReason.NONE:
			return {"status": Status.INVALID, "invalid_ply": index + 1}
	return {"status": Status.ACTIVE, "position": position}


static func write(path: String, position: Rules, active: bool, skin := "stone", first_white := true) -> Error:
	var temporary := "%s.%s.tmp" % [path, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": 1, "active": active, "moves": position.move_log,
		"skin": skin, "first_player_white": first_white}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary, path)
	if error != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return error
