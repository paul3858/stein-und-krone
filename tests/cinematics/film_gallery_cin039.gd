extends SceneTree
## Graphical contact sheets from the actual runtime worlds, not scene mockups.
## Rows follow Events. Columns show identity, opening, anticipation, contact,
## and return. Save individual full-size shots for selected worlds if requested.

const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Roles := ["P", "N", "B", "R", "Q", "K"]
const Contact := {"castle": 0.55, "promotion": 0.58, "capture_rook": 0.54,
	"capture_queen": 0.61, "mate": 0.65}
const Tile := Vector2i(320, 200)
var output := "res://.godot/qa039/gallery"
var individual := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("CIN-039 gallery requires a graphical renderer")
		quit(1)
		return
	var worlds: Array = Worlds.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--world="):
			var requested := argument.trim_prefix("--world=")
			if not Worlds.has(requested):
				push_error("Unknown world " + requested)
				quit(1)
				return
			worlds = [requested]
		elif argument.begins_with("--out="):
			output = argument.trim_prefix("--out=")
		elif argument == "--individual":
			individual = true
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output)) != OK:
		push_error("Cannot create " + output)
		quit(1)
		return
	root.size = Vector2i(960, 600)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var failures := 0
	for skin: String in worlds:
		var sheet := Image.create_empty(Tile.x * 5, Tile.y * Events.size(), false, Image.FORMAT_RGB8)
		for e in range(Events.size()):
			var event: String = Events[e]
			var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
			root.add_child(world)
			world.configure({"skin_id": skin, "event": event,
				"attacker": Roles[(Worlds.find(skin) + e) % Roles.size()],
				"victim": "Q" if event == "capture_queen" else "R", "promotion": "N",
				"white": e % 2 == 0, "intense_lights": true})
			var phases: Array = [0.12, 0.32, 0.46, Contact[event], 0.96]
			for column in range(phases.size()):
				world.sample(float(phases[column]))
				# Wait for two draws so newly instanced geometry is present.
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				if frame == null or frame.is_empty():
					failures += 1
					continue
				frame.convert(Image.FORMAT_RGB8)
				if individual:
					if frame.save_jpg("%s/%s_%s_%d.jpg" % [output, skin, event, column], 0.90) != OK:
						failures += 1
				frame.resize(Tile.x, Tile.y, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, Tile), Vector2i(column * Tile.x, e * Tile.y))
			world.free()
		if sheet.save_jpg("%s/%s_sheet.jpg" % [output, skin], 0.92) != OK:
			failures += 1
		print("CIN-039 gallery ", skin, " saved to ", output)
	quit(1 if failures else 0)
