extends SceneTree
## Integration test using an isolated event log. Optional -- --log PATH --capture PNG.

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("OFFICE_TEST_FAIL ", message)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var log_index := args.find("--log")
	if log_index < 0 or log_index + 1 >= args.size():
		printerr("Use -- --log <isolated log path> [--capture <png path>]")
		quit(2)
		return
	var store_script = load("res://event_store.gd")
	var app = load("res://main.tscn").instantiate()
	app.heartbeat_enabled = false
	app.store = store_script.new(args[log_index + 1])
	root.add_child(app)
	for i in 12:
		await process_frame
	var live: Dictionary = app.store.snapshot(false, 0)
	_check(live.agents.manager.status == "working", "real manager event read")
	_check(live.agents.asset_creator.status == "unknown", "unreported agent unknown")
	_check(app.office.agents.size() == 7, "seven office stations")
	if "--expect-shot" in args:
		_check(app.dashboard._shot.texture != null, "local task screenshot loaded")
	app.dashboard.select_agent("technical_artist")
	_check(app.dashboard._selected == "technical_artist", "agent selection")
	var viewport: SubViewport = app.dashboard.get_office_viewport()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = viewport.size / 2
	var old_zoom: float = app.office.zoom
	viewport.push_input(wheel)
	_check(app.office.zoom < old_zoom, "viewport wheel zoom")
	var old_yaw: float = app.office.orbit_yaw
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	right.position = viewport.size / 2
	viewport.push_input(right)
	var motion := InputEventMouseMotion.new()
	motion.position = right.position + Vector2(30, 0)
	motion.relative = Vector2(30, 0)
	viewport.push_input(motion)
	right.pressed = false
	right.position = motion.position
	viewport.push_input(right)
	_check(not is_equal_approx(app.office.orbit_yaw, old_yaw), "viewport orbit")
	var person: Node3D = app.office.agents.manager.node
	var point: Vector2 = app.office.camera.unproject_position(person.global_position + Vector3.UP * 1.05)
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = point
		viewport.push_input(click)
	_check(app.dashboard._selected == "manager", "viewport agent click")
	app.office.set_agent_state("manager", "meeting", false, "test-handoff", "entwickler")
	app.office.set_agent_state("entwickler", "working", false, "test-recipient")
	var recipient: Node3D = app.office.agents.entwickler.node
	var old_position := recipient.position
	app.office._process(0.1)
	_check(recipient.position.distance_to(old_position) > 0.01, "handoff recipient moves")
	_check(app.office.agents.entwickler.status == "working", "recipient status unchanged")
	app._set_demo(true)
	_check(app.store.snapshot(true, 5).demo, "demo enabled")
	_check(not app.store.snapshot(false, 0).demo, "live data isolated")
	var capture := args.find("--capture")
	if capture >= 0 and capture + 1 < args.size():
		# Populate all stations with clearly labelled demonstration events.
		app.demo_started = Time.get_ticks_msec() - 40000
		app._refresh()
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(args[capture + 1])
		_check(error == OK, "screenshot saved")
	app.queue_free()
	await process_frame
	print("OFFICE_DASHBOARD_TEST failures=", failures)
	quit(0 if failures == 0 else 1)
