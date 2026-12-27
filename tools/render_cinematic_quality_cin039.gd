extends SceneTree
## Graphical review of all film worlds on the production scene path.
## The rows are castle, promotion, rook capture, queen capture and mate.
## Columns show the original, transformation, contact, recovery and return.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const FilmAudio := preload("res://cinematics/film_audio.gd")
const ROLES := ["N", "P", "R", "Q", "K"]
const CELL := Vector2i(500, 312)
const RENDER := Vector2i(960, 600)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Szenenprüfung benötigt einen grafischen Renderer.")
		quit(1)
		return
	var skins: Array = Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS
	var output := "res://.godot/cinematic-quality-039"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skins = [arg.trim_prefix("--skin=")]
		elif arg.begins_with("--skins="):
			skins = Array(arg.trim_prefix("--skins=").split(",", false))
		elif arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(960, 600)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = RENDER
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for skin: String in skins:
		if skin not in Manifest.FIRST_WORLDS and skin not in Manifest.SECOND_WORLDS:
			push_error("Unbekannte Spielwelt: " + skin)
			quit(1)
			return
		var sheet := Image.create_empty(CELL.x * 5, CELL.y * 5, false, Image.FORMAT_RGBA8)
		for row in range(Manifest.EVENTS.size()):
			var event: String = Manifest.EVENTS[row]
			var world_script := load("res://cinematics/world_%s.gd" % skin) as GDScript
			var world := world_script.new() as Node3D
			viewport.add_child(world)
			world.call("configure", {"skin_id": skin, "event": event,
				"attacker": "K" if event == "castle" else ROLES[row], "victim": "Q" if event == "capture_queen" else "R",
				"promotion": "Q", "white": true, "intense_lights": true, "screen_shake": false})
			var contact: float = FilmAudio.CONTACT[event]
			var poses := [0.16, 0.38, contact + 0.006, 0.80, 0.96]
			for column in range(poses.size()):
				world.call("sample", poses[column])
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var frame := viewport.get_texture().get_image()
				frame.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
				frame.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, row * CELL.y))
			world.queue_free()
			await process_frame
		var result := sheet.save_png("%s/%s.png" % [output, skin])
		if result != OK:
			push_error("Bild konnte nicht gespeichert werden.")
			quit(1)
			return
		print("Szenenansicht gespeichert: ", skin)
	quit()
