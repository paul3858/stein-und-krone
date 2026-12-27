extends SceneTree
## Run with Godot --path . --script res://tools/bake_menu_examples.gd --fixed-fps 24

const Renderer = preload("res://menu_example_renderer.gd")
const Clip = preload("res://menu_example_clip.gd")
const Pack = preload("res://presentation_pack.gd")
const POLISH = preload("res://polish_profile.tres")
const Stage = preload("res://chess_stage.gd")
const Rules = preload("res://chess_rules.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]

var renderer: Renderer
var recording: Clip
var frame_index := 0
var record_audio := false


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Vorschauen benötigen einen Grafikrenderer.")
		quit(1)
		return
	AudioServer.set_bus_mute(0, true)
	renderer = Renderer.new()
	renderer.polish = POLISH
	root.add_child(renderer)
	renderer.cue.connect(_record_cue)
	var requested := OS.get_cmdline_user_args()
	var portraits_only := requested.has("--portraits-only")
	requested.erase("--portraits-only")
	for id in IDS:
		if not requested.is_empty() and not requested.has(id):
			continue
		var pack: Pack = load("res://%s_presentation.tres" % id)
		if not await _portrait(pack):
			quit(3)
			return
		if portraits_only:
			continue
		recording = Clip.new()
		record_audio = true
		recording.frames = await _variant(pack, true, Vector2(640, 368))
		record_audio = false
		recording.panorama = await _variant(pack, true, Vector2(640, 157))
		recording.gentle_frames = await _variant(pack, false, Vector2(640, 368))
		recording.gentle_panorama = await _variant(pack, false, Vector2(640, 157))
		if recording.frames.is_empty() or recording.panorama.is_empty() or recording.gentle_frames.is_empty() or recording.gentle_panorama.is_empty():
			push_error("Fehlende Aufnahme für " + id)
			quit(1)
			return
		var path := "res://menu_previews/%s_example.res" % id
		var status := ResourceSaver.save(recording, path, ResourceSaver.FLAG_COMPRESS)
		print(path, " ", recording.frames.size(), " Bilder / ", recording.cues.size(), " Tonereignisse")
		if status != OK:
			quit(2)
			return
	quit()


func _portrait(pack: Pack) -> bool:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(384, 384)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.26
	var focus := Vector3(0, 0.17, 0)
	camera.position = focus + Vector3(0, 12.75, 7.12)
	camera.look_at(focus)
	var stage: Stage = pack.stage_script.new()
	stage.palette = pack.palette
	viewport.add_child(stage)
	var position := Rules.from_fen()
	for square: Vector2i in position.board:
		var model := stage.make_piece(position.board[square])
		stage.add_child(model)
		model.position = Stage.square(square.x, square.y)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var result := image != null and not image.is_empty()
	if result:
		var texture := ImageTexture.create_from_image(image)
		result = ResourceSaver.save(texture, "res://menu_previews/%s.res" % pack.id,
			ResourceSaver.FLAG_COMPRESS) == OK
	viewport.queue_free()
	return result


func _variant(pack: Pack, bright: bool, extent: Vector2) -> Array[PackedByteArray]:
	var result: Array[PackedByteArray] = []
	renderer.fit_display(extent)
	frame_index = 0
	renderer.start_example(pack, bright)
	if renderer.active_id != pack.id:
		return result
	var frame_count := ceili((Clip.PREROLL + pack.menu_example.seconds + 0.34) * Clip.FPS)
	for index in range(frame_count):
		frame_index = index
		await RenderingServer.frame_post_draw
		var image := renderer.gallery.get_texture().get_image()
		result.append(image.save_webp_to_buffer(true, 0.81))
	renderer.stop()
	await process_frame
	return result


func _record_cue(name: String, strength: float, pitch: float) -> void:
	if record_audio:
		recording.cues.append({"name": name, "strength": strength, "pitch": pitch,
			"seconds": frame_index / Clip.FPS})
