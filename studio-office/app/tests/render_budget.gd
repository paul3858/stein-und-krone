extends SceneTree
## Graphical benchmark for the standalone dashboard, 90 frames after warm-up.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var app = load("res://main.tscn").instantiate()
	app.heartbeat_enabled = false
	root.add_child(app)
	for i in 30:
		await process_frame
	var start := Time.get_ticks_usec()
	var draws := 0.0
	for i in 90:
		await process_frame
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var milliseconds := float(Time.get_ticks_usec() - start) / 90000.0
	print("OFFICE_RENDER_BUDGET ms/frame=", milliseconds, " draw_calls/frame=", draws / 90.0)
	app.queue_free()
	await process_frame
	quit()
