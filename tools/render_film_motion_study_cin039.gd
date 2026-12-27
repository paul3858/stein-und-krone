extends SceneTree
## Samples one production film at equal playback intervals for motion review.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const CELL := Vector2i(400, 250)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Bewegungsansicht benötigt einen grafischen Renderer.")
		quit(1)
		return
	var skin := "clockwork"
	var event := "promotion"
	var output := "res://.godot/film-motion-039.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
		elif arg.begins_with("--event="):
			event = arg.trim_prefix("--event=")
		elif arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if skin not in Manifest.FIRST_WORLDS and skin not in Manifest.SECOND_WORLDS or event not in Manifest.EVENTS:
		push_error("Unbekannte Welt oder Szene.")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(960, 600)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var world := (load("res://cinematics/world_%s.gd" % skin) as GDScript).new() as Node3D
	viewport.add_child(world)
	world.call("configure", {"skin_id": skin, "event": event,
		"attacker": "K" if event == "castle" else ("P" if event == "promotion" else "N"),
		"victim": "Q" if event == "capture_queen" else "R", "promotion": "Q",
		"white": true, "intense_lights": true, "screen_shake": false})
	var sheet := Image.create_empty(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGBA8)
	for i in range(16):
		var progress := float(i) / 15.0
		world.call("sample", progress)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var frame := viewport.get_texture().get_image()
		frame.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
		frame.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4, i / 4) * CELL)
	var result := sheet.save_png(output)
	print("Bewegungsansicht ", skin, "/", event, " ", output)
	quit(0 if result == OK else 1)
