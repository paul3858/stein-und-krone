extends Control

const Dashboard = preload("res://dashboard.gd")
const Office = preload("res://office_scene.gd")
const EventStore = preload("res://event_store.gd")

var dashboard
var office
var store = EventStore.new()
var demo := false
var demo_started := 0
var refresh_elapsed := 0.0
var heartbeat_elapsed := 0.0
var heartbeat_enabled := true

func _heartbeat_path() -> String:
	var app_dir := ProjectSettings.globalize_path("res://").trim_suffix("/")
	return app_dir.get_base_dir().path_join("data/office-heartbeat.json")

func _write_heartbeat() -> void:
	var file := FileAccess.open(_heartbeat_path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"pid": OS.get_process_id()}))
		file.close()

func _exit_tree() -> void:
	if not heartbeat_enabled:
		return
	var path := _heartbeat_path()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var record: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if record is Dictionary and int(record.get("pid", -1)) == OS.get_process_id():
		DirAccess.remove_absolute(path)

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		heartbeat_enabled = false
	else:
		get_window().always_on_top = true
	if heartbeat_enabled:
		_write_heartbeat()
	dashboard = Dashboard.new()
	add_child(dashboard)
	dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	office = Office.new()
	dashboard.get_office_viewport().add_child(office)
	office.agent_selected.connect(_select_from_office)
	dashboard.agent_selected.connect(office.set_selected_agent)
	office.set_selected_agent("manager")
	dashboard.demo_toggled.connect(_set_demo)
	_refresh()

func _select_from_office(id: String) -> void:
	dashboard.select_agent(id)
	office.set_selected_agent(id)

func _process(delta: float) -> void:
	heartbeat_elapsed += delta
	if heartbeat_enabled and heartbeat_elapsed >= 2.0:
		heartbeat_elapsed = 0.0
		_write_heartbeat()
	refresh_elapsed += delta
	if refresh_elapsed >= 0.5:
		refresh_elapsed = 0.0
		_refresh()

func _set_demo(enabled: bool) -> void:
	demo = enabled
	demo_started = Time.get_ticks_msec()
	_refresh()

func _refresh() -> void:
	var elapsed := float(Time.get_ticks_msec() - demo_started) / 1000.0 if demo else 0.0
	var snapshot: Dictionary = store.snapshot(demo, elapsed)
	dashboard.render_state(snapshot)
	for id in snapshot.get("agents", {}):
		var agent: Dictionary = snapshot.agents[id]
		var revision := str(agent.get("task_id", "")) + "|" + str(agent.get("timestamp", ""))
		office.set_agent_state(id, str(agent.get("status", "unknown")), bool(agent.get("stale", false)), revision, str(agent.get("handoff_to", "")))
