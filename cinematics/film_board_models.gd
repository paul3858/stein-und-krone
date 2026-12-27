extends RefCounted
## Standalone film previews use the same stage and palette as the game.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]

static func create_stage(skin: String, host: Node3D) -> Node3D:
	if not WORLDS.has(skin) or not host.is_inside_tree():
		return null
	var pack := load("res://%s_presentation.tres" % skin) as Resource
	if pack == null:
		return null
	var script := pack.get("stage_script") as GDScript
	if script == null:
		return null
	var stage := script.new() as Node3D
	if stage == null:
		return null
	stage.name = "PreviewBoardModels"
	stage.set("palette", pack.get("palette"))
	stage.set("defer_board_setup", true)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	stage.hide()
	host.add_child(stage)
	return stage
