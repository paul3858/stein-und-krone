extends SceneTree
## Read-only check of the actual local log. Pass -- --task TASK-ID.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--task")
	if index < 0 or index + 1 >= args.size():
		printerr("Use -- --task <task-id>")
		quit(2)
		return
	var store = load("res://event_store.gd").new()
	var snapshot: Dictionary = store.snapshot(false, 0)
	var manager: Dictionary = snapshot.agents.manager
	var valid: bool = not snapshot.demo and manager.task_id == args[index + 1] and manager.status != "unknown"
	print("OFFICE_LIVE_MANAGER ", "PASS" if valid else "FAIL", " task=", manager.task_id)
	quit(0 if valid else 1)
