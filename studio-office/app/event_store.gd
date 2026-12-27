extends RefCounted
## Read-only, bounded local event projection. Demo data never enters the log.

const AGENTS := {
	"manager": ["Manager", "Game Director & Technical Lead"],
	"entwickler": ["Entwickler", "Godot & Gameplay Engineer"],
	"pruefer": ["Prüfer", "QA & Performance Engineer"],
	"technical_artist": ["Technical Artist", "Rendering, Shader & Licht"],
	"game_designer": ["Game Designer", "Spielmechaniken & Spielmodi"],
	"ui_designer": ["UI Designer", "UI/UX & Bedienung"],
	"asset_creator": ["Asset Creator", "3D-Modelle & Texturen"],
}
const STATUSES := ["working", "waiting", "meeting", "done", "problem", "unknown"]
const STALE_SECONDS := 120
const MAX_BYTES := 262144
const MAX_EVENTS := 300

var _override_path: String


func _init(log_path: String = "") -> void:
	_override_path = log_path


func snapshot(demo: bool, elapsed: float) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var events: Array = _demo_events(elapsed, now) if demo else _read_events(now)
	var agents := {}
	for id in AGENTS:
		agents[id] = {
			"agent": id, "name": AGENTS[id][0], "role": AGENTS[id][1],
			"status": "unknown", "task_id": "", "description": "",
			"timestamp": "", "files": [], "tests": [], "problems": [],
			"handoff_to": "", "screenshot": "", "stale": false,
		}
	var tasks_by_id := {}
	for event: Dictionary in events:
		var id: String = event.agent
		var data: Dictionary = agents[id]
		for key in ["status", "task_id", "description", "timestamp", "files", "tests", "problems", "handoff_to", "screenshot"]:
			data[key] = event.get(key, "" if key not in ["files", "tests", "problems"] else [])
		var seconds := _timestamp_seconds(event.timestamp)
		data.stale = now - seconds > STALE_SECONDS or seconds > now + 30
		tasks_by_id[event.task_id] = event
	var tasks := tasks_by_id.values()
	tasks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.timestamp > b.timestamp
	)
	return {"agents": agents, "events": events, "tasks": tasks, "demo": demo}


func _log_path() -> String:
	if not _override_path.is_empty():
		return _override_path
	var app_dir := ProjectSettings.globalize_path("res://").trim_suffix("/")
	return app_dir.get_base_dir().path_join("data/events.jsonl")


func _read_events(now: int) -> Array:
	var file := FileAccess.open(_log_path(), FileAccess.READ)
	if file == null:
		return []
	var size := file.get_length()
	var start := maxi(0, size - MAX_BYTES)
	file.seek(start)
	var bytes := file.get_buffer(mini(size, MAX_BYTES))
	# A concurrent writer may leave the last line unfinished. Only consume full lines.
	if start > 0:
		var first_newline := bytes.find(10)
		if first_newline < 0:
			return []
		bytes = bytes.slice(first_newline + 1)
	var last_newline := bytes.rfind(10)
	if last_newline < 0:
		return []
	var lines := bytes.slice(0, last_newline).get_string_from_utf8().split("\n", false)
	var events: Array = []
	var parser := JSON.new()
	for line in lines:
		if parser.parse(line.strip_edges()) != OK:
			continue
		var parsed: Variant = parser.data
		if parsed is Dictionary:
			var normalized := _normalize(parsed, now)
			if not normalized.is_empty():
				normalized["_order"] = events.size()
				events.append(normalized)
	# Events can arrive out of order from separate agents.
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a._order < b._order if a.timestamp == b.timestamp else a.timestamp < b.timestamp
	)
	if events.size() > MAX_EVENTS:
		events = events.slice(events.size() - MAX_EVENTS)
	for event: Dictionary in events:
		event.erase("_order")
	return events


func _normalize(raw: Dictionary, now: int) -> Dictionary:
	var agent: Variant = raw.get("agent")
	var status: Variant = raw.get("status")
	var task_id: Variant = raw.get("task_id")
	var stamp: Variant = raw.get("timestamp")
	var description: Variant = raw.get("description")
	if not agent is String or not AGENTS.has(agent) or not status is String or status not in STATUSES:
		return {}
	if not task_id is String or not _valid_id(task_id) or not stamp is String or _timestamp_seconds(stamp) <= 0:
		return {}
	if not description is String or description.strip_edges().is_empty():
		return {}
	var handoff: Variant = raw.get("handoff_to", "")
	if not handoff is String or (handoff != "" and (not AGENTS.has(handoff) or handoff == agent)):
		return {}
	if status == "meeting" and handoff == "":
		return {}
	var seconds := _timestamp_seconds(stamp)
	return {
		"agent": agent, "status": status, "task_id": task_id, "timestamp": stamp,
		"stale": now - seconds > STALE_SECONDS or seconds > now + 30,
		"description": description.strip_edges().left(240), "handoff_to": handoff,
		"files": _strings(raw.get("files", []), 160),
		"tests": _strings(raw.get("tests", []), 180),
		"problems": _strings(raw.get("problems", []), 180),
		"screenshot": _screenshot_path(raw.get("screenshot", "")),
	}


func _strings(value: Variant, max_length: int) -> Array:
	var result: Array = []
	if value is Array:
		for item in value:
			if item is String and not item.strip_edges().is_empty():
				result.append(item.strip_edges().left(max_length))
				if result.size() >= 12:
					break
	return result


func _valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	for character in value:
		if not "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-".contains(character):
			return false
	return true


func _timestamp_seconds(value: String) -> int:
	# The writer emits UTC to whole seconds. Reject other formats consistently.
	if value.length() != 20 or value[4] != "-" or value[7] != "-" or value[10] != "T" or value[13] != ":" or value[16] != ":" or value[19] != "Z":
		return 0
	for i in [0, 1, 2, 3, 5, 6, 8, 9, 11, 12, 14, 15, 17, 18]:
		if not "0123456789".contains(value[i]):
			return 0
	var year := value.substr(0, 4).to_int()
	var month := value.substr(5, 2).to_int()
	var day := value.substr(8, 2).to_int()
	var hour := value.substr(11, 2).to_int()
	var minute := value.substr(14, 2).to_int()
	var second := value.substr(17, 2).to_int()
	if year < 1970 or month < 1 or month > 12 or hour > 23 or minute > 59 or second > 59:
		return 0
	var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
	var days: Array = [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if day < 1 or day > days[month - 1]:
		return 0
	var seconds := int(Time.get_unix_time_from_datetime_string(value.left(19)))
	if seconds <= 0 or Time.get_datetime_string_from_unix_time(seconds) != value.left(19):
		return 0
	return seconds


func _screenshot_path(value: Variant) -> String:
	# Only project-owned relative screenshot paths are accepted by the UI.
	if not value is String or value.length() > 200:
		return ""
	var path: String = value.replace("\\", "/")
	if not path.begins_with("reports/evidence/") or ".." in path or ":" in path:
		return ""
	if not path.to_lower().ends_with(".png") and not path.to_lower().ends_with(".jpg"):
		return ""
	return path


func _demo_events(elapsed: float, now: int) -> Array:
	# Explicit demonstration only. It never writes to the live event log.
	var ids: Array = AGENTS.keys()
	var step := maxi(0, int(elapsed / 4.0))
	var result: Array = []
	for index in range(maxi(0, step - 13), step + 1):
		var id: String = ids[index % ids.size()]
		var phase := floori(float(index) / ids.size()) % 4
		var status: String = ["working", "meeting", "done", "waiting"][phase]
		var stamp := Time.get_datetime_string_from_unix_time(now - int(elapsed) + index * 4) + "Z"
		result.append({
			"agent": id, "status": status, "task_id": "DEMO-%02d" % (floori(float(index) / ids.size()) + 1),
			"stale": false,
			"description": "Beispielablauf für " + str(AGENTS[id][0]),
			"timestamp": stamp, "files": [], "tests": [], "problems": [],
			"handoff_to": ids[(index + 1) % ids.size()] if status == "meeting" else "",
			"screenshot": "",
		})
	return result
