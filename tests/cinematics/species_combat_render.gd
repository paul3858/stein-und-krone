extends SceneTree
## Graphical review of film-only weapons in their actual rooms.
const Combat := preload("res://cinematics/species_combat.gd")
const Director := preload("res://cinematics/director.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required")
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	var output := "res://.godot/combat-review"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for i in range(Combat.WORLDS.size()):
		var skin: String = Combat.WORLDS[i]
		var role: String = Combat.ROLES[i % 6]
		var film := Director.new()
		root.add_child(film)
		if not film.play({"skin_id": skin, "event": "capture_queen", "attacker": role,
				"victim": "Q", "white": true, "intense_lights": true,
				"screen_shake": false}, 19.0, 0.0):
			failed = true
			film.queue_free()
			continue
		for p: float in [0.42, 0.58, 0.70]:
			film.sample(p)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image == null or image.save_png("%s/%s-%02d.png" % [output, skin, roundi(p * 100)]) != OK:
				failed = true
		film.close()
		film.queue_free()
		await process_frame
	await process_frame
	await process_frame
	print("SPECIES COMBAT RENDER failed=", failed, " output=", output)
	quit(1 if failed else 0)
