extends SceneTree
## Prüft sichtbare Figurenhüllen in mehreren Seitenverhältnissen.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SIZES := [Vector2i(1280, 800), Vector2i(900, 600), Vector2i(640, 900)]
const POSES := [0.12, 0.19, 0.28, 0.39, 0.50, 0.61, 0.72, 0.85, 0.95]
const PIECES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var frames := 0

func _initialize() -> void:
	_run.call_deferred()

func _check_frame(world, label: String) -> void:
	var camera: Camera3D = world.camera
	var area := Rect2(Vector2.ZERO, camera.get_viewport().get_visible_rect().size).grow(2.0)
	for identity in world._identities:
		for node: Node in identity.find_children("*", "GeometryInstance3D", true, false):
			var part := node as GeometryInstance3D
			if not part.is_visible_in_tree():
				continue
			var bounds: AABB = part.get_aabb()
			if not bounds.has_volume():
				continue
			for corner in range(8):
				var point := part.global_transform * bounds.get_endpoint(corner)
				if point.y < 0.12:
					continue
				var pixel := camera.unproject_position(point)
				if camera.is_position_behind(point) or not pixel.is_finite() or not area.has_point(pixel):
					failures += 1
					if failures <= 12:
						push_error("FILM FRAME %s %s %s" % [label, part.name, pixel])
					break
	frames += 1

func _run() -> void:
	Engine.max_fps = 120
	var worlds := WORLDS.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--world="):
			var requested := argument.trim_prefix("--world=")
			if not WORLDS.has(requested):
				push_error("Unbekannte Filmwelt: " + requested)
				quit(1)
				return
			worlds = [requested]
	print("FILM FRAME scope worlds=", worlds, " events=", EVENTS.size(), " sizes=", SIZES.size(), " poses=", POSES.size())
	var prefix := "res://.godot/framing-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var paths := [prefix + "-match.cfg", prefix + "-visual.cfg", prefix + "-audio.cfg"]
	for path: String in paths:
		if FileAccess.file_exists(path):
			push_error("Prüfpfad bereits vorhanden")
			quit(1)
			return
	var game = load("res://main.tscn").instantiate()
	game.save_path = paths[0]
	game.visual_settings_path = paths[1]
	game.audio_settings_path = paths[2]
	root.add_child(game)
	await process_frame
	for id: String in worlds:
		await game._prepare_match_start(game._find_skin(id), true)
		for index in range(EVENTS.size()):
			var event: String = EVENTS[index]
			var world = (load("res://cinematics/world_%s.gd" % id) as GDScript).new()
			root.add_child(world)
			world.configure({"skin_id": id, "event": event, "attacker": PIECES[(index + WORLDS.find(id)) % 6],
				"victim": "Q" if event == "capture_queen" else ("R" if event == "capture_rook" else "K"),
				"promotion": "N", "white": index % 2 == 0, "piece_factory": Callable(game, "_make_film_piece")})
			for size: Vector2i in SIZES:
				root.size = size
				for pose: float in POSES:
					world.sample(pose)
					_check_frame(world, "%s/%s/%s/%.2f" % [id, event, size, pose])
			world.free()
	await game._close_game()
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("FILM FRAME frames=", frames, " failures=", failures)
	quit(1 if failures or frames != worlds.size() * EVENTS.size() * SIZES.size() * POSES.size() else 0)
