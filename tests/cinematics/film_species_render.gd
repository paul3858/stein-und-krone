extends SceneTree
## Graphical review of the integrated Blender species in actual film rooms.

const Director := preload("res://cinematics/director.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Graphical renderer required")
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	var output := "res://.godot/species-review"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for skin: String in ["stone", "forest", "forge", "winter", "clockwork",
			"coral", "astral", "porcelain", "jade", "aurora"]:
		var film := Director.new()
		root.add_child(film)
		if not film.play({"skin_id": skin, "event": "capture_queen", "attacker": "Q",
				"victim": "R", "white": true, "intense_lights": true,
				"screen_shake": false}, 19.0, 0.0):
			failed = true
			film.queue_free()
			continue
		for p: float in [0.61]:
			film.sample(p)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image == null or image.save_png("%s/%s-%02d.png" % [output, skin, roundi(p * 100)]) != OK:
				failed = true
		film.close()
		film.queue_free()
		await process_frame
	print("SPECIES_RENDER_REVIEW failed=", failed, " output=", output)
	quit(1 if failed else 0)
