extends SceneTree
## Godot --path . --script res://tools/bake_menu_skin_cards.gd
## Renders themed chess pieces as transparent menu thumbnails.

const Stage = preload("res://chess_stage.gd")
const Pack = preload("res://presentation_pack.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Skin-Karten benötigen einen Grafikrenderer.")
		quit(1)
		return
	var requested := OS.get_cmdline_user_args()
	for id: String in requested:
		if id not in IDS:
			push_error("Unbekannter Skin " + id)
			quit(1)
			return
	var ids: Array = IDS if requested.is_empty() else Array(requested)
	var output := ProjectSettings.globalize_path("res://menu_previews/cards")
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	for id: String in ids:
		var pack: Pack = load("res://%s_presentation.tres" % id)
		var viewport := _make_viewport(pack)
		for frame: int in range(16):
			await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("Keine Aufnahme für " + id)
			quit(3)
			return
		var status := ResourceSaver.save(ImageTexture.create_from_image(image),
			"res://menu_previews/cards/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		viewport.queue_free()
		if status != OK:
			quit(4)
			return
		print("Skin-Karte ", id, " gespeichert.")
	quit()

func _make_viewport(pack: Pack) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(384, 216)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#cbdde1")
	environment.environment.ambient_light_energy = 0.8
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	viewport.add_child(environment)
	var stage: Stage = pack.stage_script.new()
	stage.palette = pack.palette
	stage.defer_board_setup = true
	viewport.add_child(stage)
	# The coral bishop has a clearer silhouette at thumbnail size.
	var second_piece := "B" if pack.id == "coral" else "N"
	for entry: Array in [["K", Vector3(-0.43, 0, 0.08)], [second_piece, Vector3(0.43, 0, -0.02)]]:
		var piece := stage.make_piece(entry[0])
		stage.add_child(piece)
		piece.position = entry[1]
	var base := CylinderMesh.new()
	base.top_radius = 1.05
	base.bottom_radius = 1.08
	base.height = 0.045
	base.radial_segments = 48
	var finish := StandardMaterial3D.new()
	finish.albedo_color = pack.ui_surface.lerp(pack.ui_accent, 0.13)
	finish.metallic = 0.48
	finish.roughness = 0.31
	Stage.shape(stage, base, finish, Vector3(0, -0.025, 0))
	var camera := Camera3D.new()
	viewport.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.64
	camera.position = Vector3(1.7, 1.75, 5.2)
	camera.look_at(Vector3(0, 0.51, 0))
	_light(viewport, Vector3(-2, 4, 3), Color("#ffe1b0"), 2.4)
	_light(viewport, Vector3(2, 3, -3), pack.ui_accent.lerp(Color.WHITE, 0.25), 1.7)
	return viewport

func _light(parent: Node, position: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	parent.add_child(light)
	light.position = position
	light.look_at(Vector3.ZERO, Vector3.UP)
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = true
