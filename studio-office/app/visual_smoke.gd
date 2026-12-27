extends SceneTree
## Standalone visual scene smoke test. Optional -- --capture <absolute PNG path>.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var office := preload("res://office_scene.gd").new()
	root.add_child(office)
	var statuses := ["working", "waiting", "meeting", "done", "problem", "unknown", "working"]
	for i in office.IDS.size():
		office.set_agent_state(office.IDS[i], statuses[i], i == 5)
	for i in 12:
		await process_frame
	var valid: bool = office.agents.size() == 7 and is_instance_valid(office.camera)
	var args := OS.get_cmdline_user_args()
	var capture := args.find("--capture")
	if capture >= 0 and capture + 1 < args.size():
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(args[capture + 1])
		valid = valid and error == OK
	print("OFFICE_VISUAL_SMOKE ", "PASS" if valid else "FAIL", " agents=", office.agents.size())
	office.queue_free()
	await process_frame
	quit(0 if valid else 1)
