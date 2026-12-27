extends SceneTree
## Render the transition over a conspicuous background for visual inspection.

const Director = preload("res://cinematics/director.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var background := ColorRect.new()
	background.color = Color("#d000c0")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var film = Director.new()
	root.add_child(film)
	if not film.play({"skin_id": "stone", "event": "mate", "attacker": "Q", "victim": "K",
			"white": true, "intense_lights": true, "screen_shake": false}, 19.0, 0.0):
		push_error("Film konnte nicht gestartet werden")
		quit(1)
		return
	var path := "res://.godot/film-transition-check"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	for progress: float in [0.0, 0.065, 0.13, 0.52, 0.88, 0.94, 1.0]:
		film.sample(progress)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.save_png("%s/%02d.png" % [path, roundi(progress * 100)]) != OK:
			failures += 1
	film.close()
	film.queue_free()
	if "--all" in OS.get_cmdline_user_args():
		for id: String in IDS:
			var other = Director.new()
			root.add_child(other)
			if not other.play({"skin_id": id, "event": "mate", "attacker": "Q", "victim": "K",
					"white": true, "intense_lights": false, "screen_shake": false}, 19.0, 0.0):
				failures += 1
				other.queue_free()
				continue
			other.sample(0.065)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame == null or frame.save_png("%s/%s-mask.png" % [path, id]) != OK:
				failures += 1
			other.close()
			other.queue_free()
			await process_frame
	await create_timer(0.5).timeout
	print("CINEMATIC RENDER failures=", failures, " path=", path)
	quit(1 if failures else 0)
