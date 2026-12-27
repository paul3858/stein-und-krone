extends TextureRect
## Static, theme-specific menu composition. The viewport draws only when its
## contents or size change, and never participates in gameplay input.

const Pack = preload("res://presentation_pack.gd")
const Stage = preload("res://chess_stage.gd")
const Hall = preload("res://stone_hall.gd")
const Polish = preload("res://polish_profile.gd")
const PieceBatches = preload("res://piece_mesh_batches.gd")
const MENU_SKY = preload("res://menu_studio_sky.gdshader")
const CONTACT = preload("res://menu_hero_contact.gdshader")
const LIGHT_HAZE = preload("res://menu_light_haze.gdshader")
const RoyalDetails = preload("res://menu_royal_details.gd")
const MENU_MARBLE = preload("res://menu_king_marble.gdshader")
const MenuPieceBatches = preload("res://menu_piece_batches.gd")

var viewport_3d := SubViewport.new()
var camera := Camera3D.new()
var scene: Node3D
var requested_pack: Pack
var rendered_pack: Pack
var active := true
var refresh_queued := false
var intense_lights := true
var redraw_requested := false
var hero_hall: Hall
var hero_key: SpotLight3D
var hero_rim: SpotLight3D
var haze_materials: Array[ShaderMaterial] = []
var render_revision := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	viewport_3d.own_world_3d = true
	viewport_3d.gui_disable_input = true
	viewport_3d.msaa_3d = Viewport.MSAA_2X
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport_3d)
	viewport_3d.add_child(camera)
	camera.current = true
	camera.fov = 39.0
	camera.near = 0.10
	camera.far = 95.0
	texture = viewport_3d.get_texture()
	resized.connect(_queue_refresh)
	visibility_changed.connect(_visibility_changed)
	_queue_refresh()


func show_pack(pack: Pack) -> void:
	if requested_pack == pack:
		return
	requested_pack = pack
	_queue_refresh()


func set_preview_active(value: bool) -> void:
	if active == value:
		return
	active = value
	if not active:
		render_revision += 1
		viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		redraw_requested = true
		_queue_refresh()


func set_light_preference(enabled: bool) -> void:
	if intense_lights == enabled:
		return
	intense_lights = enabled
	_apply_light_preference()
	redraw_requested = true
	_queue_refresh()


func _apply_light_preference() -> void:
	var exposure_scale := 0.55 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
	if is_instance_valid(hero_hall):
		hero_hall.set_gameplay(true, intense_lights)
	if is_instance_valid(hero_key):
		hero_key.light_energy = (3.4 if intense_lights else 0.9) * exposure_scale
	if is_instance_valid(hero_rim):
		hero_rim.light_energy = (2.4 if intense_lights else 0.5) * exposure_scale
	for material in haze_materials:
		material.set_shader_parameter("strength", 0.105 if intense_lights else 0.025)


func _visibility_changed() -> void:
	if not is_visible_in_tree():
		render_revision += 1
		viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		redraw_requested = true
		_queue_refresh()


func _queue_refresh() -> void:
	if refresh_queued or not is_inside_tree():
		return
	refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	refresh_queued = false
	if not is_inside_tree() or not active or not is_visible_in_tree() or requested_pack == null:
		viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if size.x < 16.0 or size.y < 16.0:
		return
	var scale_factor := minf(1.0, minf(1600.0 / size.x, 1000.0 / size.y))
	var resolution := Vector2i((size * scale_factor).round()).max(Vector2i(16, 16))
	var changed := viewport_3d.size != resolution or redraw_requested
	if viewport_3d.size != resolution:
		viewport_3d.size = resolution
	if rendered_pack != requested_pack:
		_build_scene(requested_pack)
		changed = true
	if not changed:
		return
	redraw_requested = false
	# Camera framing is in world coordinates, independent of the UI scale.
	var aspect := float(resolution.x) / float(resolution.y)
	# Short windows reserve more of the bottom edge for the selection strip.
	# Lift the scene slightly and widen the view to keep the king's base clear.
	var short_frame := 1.0 - smoothstep(580.0, 760.0, size.y)
	camera.fov = (39.0 if aspect >= 1.35 else 46.0) + 2.0 * short_frame
	camera.position = Vector3(1.0, 2.72, 8.45)
	camera.look_at(Vector3(-0.4, 0.12, 1.15), Vector3.UP)
	camera.v_offset = -0.32 * short_frame
	_settle_render()

func _settle_render() -> void:
	if DisplayServer.get_name() == "headless":
		viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	# A single frame can freeze incomplete shader pipelines after changing skins.
	# Draw a short, bounded burst, then retain the finished texture without GPU work.
	render_revision += 1
	var revision := render_revision
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for frame in range(8):
		await RenderingServer.frame_post_draw
		if revision != render_revision or not active or not is_visible_in_tree():
			return
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _build_scene(pack: Pack) -> void:
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(scene):
		viewport_3d.remove_child(scene)
		scene.queue_free()
	haze_materials.clear()
	scene = Node3D.new()
	viewport_3d.add_child(scene)
	var stage: Stage = pack.stage_script.new()
	stage.palette = pack.palette
	scene.add_child(stage)
	_style_stage(stage)

	var hall: Hall = pack.arena_script.new()
	hero_hall = hall
	hall.stage = stage
	hall.polish = Polish.new()
	hall.arenas = pack.arenas
	hall.include_closeups = false
	scene.add_child(hall)
	hall.set_gameplay(true, intense_lights)
	hall.set_motion(true)
	hall.orient(Vector3(1.0, 2.72, 8.45))
	_add_haze(scene, Vector3(-4.4, 1.6, -8.3), pack.palette.fill_color, -0.24)
	_add_haze(scene, Vector3(3.2, 1.8, -9.0), pack.palette.key_color, 0.19)

	# The elevated king is the focal point; the rear rank and pawns frame it.
	# All pieces use the selected world's actual meshes and materials.
	var dark_back := ["r", "n", "b", "q", "k", "b", "n", "r"]
	var background_pieces: Array[Node3D] = []
	for file in range(8):
		background_pieces.append(_add_piece(stage, dark_back[file], Stage.square(file, 7)))
		if file != 2 and file != 5:
			background_pieces.append(_add_piece(stage, "p", Stage.square(file, 6)))
	for file in [0, 1, 6, 7]:
		background_pieces.append(_add_piece(stage, "p", Stage.square(file, 1)))
	background_pieces.append(_add_piece(stage, "N", Stage.square(1, 0)))
	background_pieces.append(_add_piece(stage, "R", Stage.square(7, 0)))
	MenuPieceBatches.build(stage, background_pieces)
	var king := _add_piece(stage, "K", Stage.square(4, 0))
	king.scale = Vector3.ONE * 2.05
	if pack.id == "stone":
		_seat_king_relief(king)
		_polish_stone_king(king)
		RoyalDetails.add_details(scene, king)
	_add_contact(stage, Stage.square(4, 0), 0.85)

	var key := SpotLight3D.new()
	hero_key = key
	scene.add_child(key)
	key.position = Vector3(-1.7, 4.7, 5.8)
	key.look_at(Vector3(0.5, 0.9, 3.25), Vector3.UP)
	key.light_color = Color("#ffdbab")
	key.light_energy = 3.4
	key.spot_range = 10.0
	key.spot_angle = 44.0
	key.spot_angle_attenuation = 0.65
	# The stage sun supplies the shadow map. Avoid a second shadow atlas pass.
	key.shadow_enabled = false
	var rim := SpotLight3D.new()
	hero_rim = rim
	scene.add_child(rim)
	rim.position = Vector3(2.6, 3.3, 1.1)
	rim.look_at(Vector3(0.5, 1.2, 3.5), Vector3.UP)
	rim.light_color = pack.palette.fill_color.lerp(Color("#9be9ef"), 0.52)
	rim.light_energy = 2.4
	rim.spot_range = 9.0
	rim.spot_angle = 43.0
	_apply_light_preference()
	rendered_pack = pack


func _style_stage(stage: Stage) -> void:
	# Menu-only treatment, so the shared gameplay stage keeps its original lighting.
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var exposure_scale := 0.65 if compatibility else 1.0
	for child: Node in stage.get_children():
		if child is DirectionalLight3D:
			child.light_energy *= 0.55 * exposure_scale
	if stage.hall_environment == null:
		return
	var env := stage.hall_environment
	env.ambient_light_energy *= 0.72 * exposure_scale
	env.ssr_enabled = false
	if not compatibility:
		env.ssao_radius = 0.27
		env.ssao_intensity = 1.1
		env.glow_enabled = true
		env.glow_intensity = 0.27
		env.glow_bloom = 0.035
	# Broad studio reflections give brass readable highlights without screen-space
	# reflections. The sky is used for lighting; the hall supplies the backdrop.
	if env.sky != null:
		var studio := ShaderMaterial.new()
		studio.shader = MENU_SKY
		studio.set_shader_parameter("warm", stage.palette.key_color)
		studio.set_shader_parameter("cool", stage.palette.fill_color)
		env.sky.sky_material = studio


func _add_contact(parent: Node3D, at: Vector3, radius: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = CONTACT
	var shade := Stage.shape(parent, plane, material, at + Vector3.UP * 0.007)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_haze(parent: Node3D, at: Vector3, tint: Color, tilt: float) -> void:
	# Two soft, depth-tested accents in the distant hall suggest light in the air.
	var quad := QuadMesh.new()
	quad.size = Vector2(3.8, 8.2)
	var material := ShaderMaterial.new()
	material.shader = LIGHT_HAZE
	material.set_shader_parameter("tint", tint)
	haze_materials.append(material)
	var shaft := Stage.shape(parent, quad, material, at)
	shaft.rotation.z = tilt
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_piece(stage: Stage, symbol: String, point: Vector3) -> Node3D:
	var piece := stage.make_piece(symbol)
	stage.add_child(piece)
	piece.position = point
	if symbol == symbol.to_lower():
		piece.rotation.y = PI
	return piece


func _seat_king_relief(king: Node3D) -> void:
	# The enlarged hero makes the small clearance of the shared relief visible.
	# Refit only this copy to the actual king profile; game meshes stay intact.
	var relief := king.find_child("Figurenrelief", true, false) as MeshInstance3D
	if relief == null or relief.mesh == null:
		return
	PieceBatches.begin_assembly(king)
	var arrays := relief.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var profile := [Vector2(0.146, 0.336), Vector2(0.124, 0.506),
		Vector2(0.176, 0.593), Vector2(0.230, 0.619)]
	for i in vertices.size():
		var point := vertices[i]
		var radial := Vector2(point.x, point.z)
		if radial.length_squared() < 0.000001:
			continue
		var body_radius: float = profile[0].x
		for segment in range(1, profile.size()):
			var a: Vector2 = profile[segment - 1]
			var b: Vector2 = profile[segment]
			if point.y <= b.y:
				body_radius = lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, point.y), 0.0, 1.0))
				break
			body_radius = b.x
		var old_base := maxf(0.09, 0.153 - 0.20 * (point.y - 0.476)) + 0.012
		var relief_depth := maxf(0.0, radial.length() - old_base)
		radial = radial.normalized() * (body_radius - 0.002 + relief_depth)
		vertices[i] = Vector3(radial.x, point.y, radial.y)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	relief.mesh = fitted


func _polish_stone_king(king: Node3D) -> void:
	# A close-up needs a finer turned surface than the distant game pieces.
	# Replace only this instance's two lathed meshes and material overrides.
	var foot := [[0.0, 0.0], [0.284 * 1.025, 0.0], [0.318 * 1.025, 0.019],
		[0.329 * 1.025, 0.037], [0.329 * 1.025, 0.067], [0.310 * 1.025, 0.083],
		[0.304 * 1.025, 0.109], [0.276 * 1.025, 0.120], [0.265 * 1.025, 0.142],
		[0.229, 0.154], [0.226, 0.176], [0.204, 0.186]]
	var body := [[0.237, 0.18], [0.201, 0.238], [0.146, 0.336], [0.124, 0.506],
		[0.176, 0.593], [0.230, 0.619], [0.247, 0.662], [0.223, 0.709],
		[0.187, 0.747], [0.203, 0.807], [0.244, 0.851], [0.225, 0.903],
		[0.196, 0.943], [0.092, 0.977], [0.0, 0.982]]
	var materials: Dictionary = {}
	for child: Node in king.get_children():
		if not child is MeshInstance3D or not child.visible:
			continue
		var part := child as MeshInstance3D
		var original := part.material_override
		if original == null:
			continue
		if not materials.has(original):
			var polished := original.duplicate() as Material
			if polished is ShaderMaterial:
				var marble := ShaderMaterial.new()
				marble.shader = MENU_MARBLE
				marble.set_shader_parameter("ivory", (original as ShaderMaterial).get_shader_parameter("stone_color"))
				polished = marble
			elif polished is StandardMaterial3D:
				(polished as StandardMaterial3D).roughness = 0.24
				(polished as StandardMaterial3D).metallic = 0.88
			materials[original] = polished
		part.material_override = materials[original]
		if part.transform != Transform3D.IDENTITY or not original is ShaderMaterial or part.mesh == null:
			continue
		var bounds := part.mesh.get_aabb()
		if bounds.position.y < 0.01 and is_equal_approx(bounds.end.y, 0.186):
			part.mesh = _turned_mesh(foot)
		elif is_equal_approx(bounds.position.y, 0.18) and bounds.end.y > 0.97:
			part.mesh = _turned_mesh(body)


func _turned_mesh(profile: Array) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slopes: Array[Vector2] = []
	for i in range(profile.size() - 1):
		var delta := Vector2(profile[i + 1][0] - profile[i][0], profile[i + 1][1] - profile[i][1])
		slopes.append(Vector2(delta.y, -delta.x).normalized())
	for row in slopes.size():
		var first_normal: Vector2 = slopes[row]
		var last_normal: Vector2 = slopes[row]
		if row > 0 and slopes[row - 1].dot(slopes[row]) > 0.45:
			first_normal = (slopes[row - 1] + slopes[row]).normalized()
		if row + 1 < slopes.size() and slopes[row + 1].dot(slopes[row]) > 0.45:
			last_normal = (slopes[row + 1] + slopes[row]).normalized()
		for side in range(48):
			var a := TAU * float(side) / 48.0
			var b := TAU * float(side + 1) / 48.0
			for corner: Vector2 in [Vector2(0, a), Vector2(0, b), Vector2(1, a),
					Vector2(0, b), Vector2(1, b), Vector2(1, a)]:
				var p := Vector2(profile[row][0], profile[row][1]).lerp(
					Vector2(profile[row + 1][0], profile[row + 1][1]), corner.x)
				var n := first_normal.lerp(last_normal, corner.x).normalized()
				var radial := Vector3(cos(corner.y), 0.0, sin(corner.y))
				surface.set_normal(radial * n.x + Vector3.UP * n.y)
				surface.add_vertex(radial * p.x + Vector3.UP * p.y)
	return surface.commit()
