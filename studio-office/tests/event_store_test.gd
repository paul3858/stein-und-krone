extends SceneTree
## Run from the app project with --script ../tests/event_store_test.gd.
const Store := preload("res://event_store.gd")
var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)


func stamp(seconds: int) -> String:
	return Time.get_datetime_string_from_unix_time(seconds) + "Z"


func _initialize() -> void:
	var path := "user://studio-event-test-%s.jsonl" % OS.get_process_id()
	var store := Store.new(path)
	var now := int(Time.get_unix_time_from_system())
	var initial: Dictionary = store.snapshot(false, 0)
	check(initial.agents.size() == 7, "all seven roles exist")
	# Explicitly create an empty isolated log even if the same PID was reused.
	var file := FileAccess.open(path, FileAccess.WRITE)
	check(file != null, "isolated log writable")
	if file == null:
		quit(1)
		return
	file.store_string("")
	file.close()
	initial = store.snapshot(false, 0)
	check(initial.events.is_empty(), "empty log has no live events")
	check(initial.agents.manager.status == "unknown", "no data is unknown")
	var base := {
		"agent": "manager", "status": "working", "task_id": "TEST-1",
		"description": "Local test", "timestamp": stamp(now),
		"files": ["docs/test.md"], "tests": ["passed"], "problems": [],
		"handoff_to": "", "screenshot": "reports/evidence/test/image.png",
	}
	var old := base.duplicate()
	old.agent = "entwickler"
	old.timestamp = stamp(now - 121)
	var invalid := base.duplicate()
	invalid.status = "meeting"
	var bad_path := base.duplicate()
	bad_path.agent = "pruefer"
	bad_path.screenshot = "reports/evidence/../../private.png"
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_line(JSON.stringify(base))
	file.store_line("{broken")
	file.store_line(JSON.stringify(old))
	file.store_line(JSON.stringify(invalid))
	file.store_line(JSON.stringify(bad_path))
	file.store_string('{"agent":')
	file.close()
	var result: Dictionary = store.snapshot(false, 0)
	check(result.events.size() == 3, "invalid and incomplete lines ignored")
	check(result.agents.manager.status == "working", "valid event loaded")
	check(result.agents.entwickler.stale, "old event marked stale")
	var old_event_stale := false
	for event in result.events:
		if event.agent == "entwickler":
			old_event_stale = event.stale
	check(old_event_stale, "old event marked stale in timeline")
	check(not result.agents.manager.stale, "fresh event remains fresh")
	check(result.agents.pruefer.screenshot == "", "traversal rejected")
	check(result.agents.asset_creator.status == "unknown", "unreported role remains unknown")
	var demo: Dictionary = store.snapshot(true, 36)
	check(demo.demo and not demo.events.is_empty(), "explicit demo generates events")
	check(store.snapshot(false, 0).events.size() == 3, "demo does not write live log")
	print("STUDIO_EVENT_TEST failures=", failures)
	quit(0 if failures == 0 else 1)
