extends TextureRect

const Stage = preload("res://chess_stage.gd")
const Pack = preload("res://presentation_pack.gd")
const METAL = preload("res://menu_crown_metal.gdshader")
const STUDIO = preload("res://studio_reflection.gdshader")
const LENS = preload("res://menu_crown_lens.gdshader")
const MASONRY = preload("res://cinematic_stone.gdshader")
const WINDOW_RADIUS := 0.77

var viewport_3d := SubViewport.new()
var room := Node3D.new()
var camera := Camera3D.new()
var sculpture := Node3D.new()
var key_light := SpotLight3D.new()
var fill_light := DirectionalLight3D.new()
var rim_light := SpotLight3D.new()
var tips: Dictionary[String, Node3D] = {}
var gems: Dictionary[String, StandardMaterial3D] = {}
var active_rings: Dictionary[String, MeshInstance3D] = {}
var light_level := 1.0
var chosen := ""
var regarded := ""
var dust: GPUParticles3D
var light_ray: ShaderMaterial
var gentle := false
var windows: Dictionary[String, Node3D] = {}
var lenses: Dictionary[String, ShaderMaterial] = {}
var image_opening := 0.0
var wall_lights: Array[OmniLight3D] = []
var window_bases: Dictionary[String, Vector3] = {}
var window_poses: Dictionary[String, Vector3] = {}
var target_poses: Dictionary[String, Vector3] = {}
var pose_tweens: Dictionary[String, Tween] = {}
var pressed := ""
var pulse_id := ""
var pulse_tween: Tween
var hover_seconds := 0.16
var confirm_seconds := 0.36
var window_scale := 1.0


func set_frozen(frozen: bool) -> void:
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED if frozen else SubViewport.UPDATE_WHEN_VISIBLE


func build(packs: Array[Pack]) -> void:
	window_scale = 0.80 if packs.size() > 5 else 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	viewport_3d.own_world_3d = true
	viewport_3d.gui_disable_input = true
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport_3d.msaa_3d = Viewport.MSAA_2X
	add_child(viewport_3d)
	viewport_3d.add_child(room)
	texture = viewport_3d.get_texture()
	room.add_child(sculpture)
	sculpture.position.y = -0.162
	room.add_child(camera)
	camera.current = true
	camera.fov = 39.0
	camera.near = 0.15
	camera.far = 110.0
	_lighting()
	_build_hall()
	_build_crown(packs)
	_build_air()


func frame_camera(frame: Rect2, amount: float) -> void:
	if size.x < 2 or size.y < 2:
		return
	var render_scale := minf(1.0, 1440.0 / maxf(size.x, size.y))
	var resolution := Vector2i((size * render_scale).round()).max(Vector2i(16, 16))
	if viewport_3d.size != resolution:
		viewport_3d.size = resolution
	var angle := lerpf(0.091, 1.553, amount)
	var orbit := lerpf(0.14, 0.0, amount)
	var direction := Vector3(sin(orbit) * cos(angle), sin(angle), cos(orbit) * cos(angle))
	var focal_point := Vector3(0, lerpf(0.58, 0.27, amount), 0)
	var diameter := minf(frame.size.x * lerpf(0.86, 0.74, amount), frame.size.y * lerpf(0.99, 0.78, amount))
	diameter = maxf(65.0, diameter)
	var distance := 5.85 * size.y / (2.0 * diameter * tan(deg_to_rad(camera.fov) * 0.5))
	camera.position = focal_point + direction * distance
	camera.look_at(focal_point, Vector3.UP)
	var scale_world := 2.0 * distance * tan(deg_to_rad(camera.fov) * 0.5) / size.y
	camera.h_offset = (size.x * 0.5 - frame.get_center().x) * scale_world
	camera.v_offset = (frame.get_center().y - size.y * 0.5) * scale_world
	if light_ray != null:
		light_ray.set_shader_parameter("strength", (1.0 - smoothstep(0.25, 0.78, amount)) * light_level * 0.32)
	image_opening = smoothstep(0.49, 0.91, amount)
	for id in windows:
		windows[id].visible = image_opening > 0.002
		_apply_pose(window_poses[id], id)
		lenses[id].set_shader_parameter("opening", image_opening)


func tip_position(id: String) -> Vector2:
	var peg: Node3D = windows[id] if image_opening > 0.002 else tips[id]
	return camera.unproject_position(peg.global_position) * size / Vector2(viewport_3d.size)


func tip_radius(id: String) -> float:
	var window := windows[id]
	var edge := camera.unproject_position(window.to_global(Vector3.RIGHT * WINDOW_RADIUS))
	edge *= size / Vector2(viewport_3d.size)
	return edge.distance_to(tip_position(id))


func light_preference(enabled: bool) -> void:
	light_level = 1.0 if enabled else 0.40
	key_light.light_energy = lerpf(2.45, 4.2, light_level)
	fill_light.light_energy = lerpf(0.45, 0.68, light_level)
	rim_light.light_energy = lerpf(0.73, 1.96, light_level)
	for lamp in wall_lights:
		lamp.light_energy = 0.61 * light_level
	for lens in lenses.values():
		lens.set_shader_parameter("light_amount", light_level)
	_set_jewel_emission()
	_motion()


func motion_preference(reduced: bool) -> void:
	gentle = reduced
	_motion()
	if gentle:
		_clear_pulse()
	for id in windows:
		_aim_pose(id, false, true)


func install_preview(id: String, texture_map: Texture2D) -> void:
	lenses[id].set_shader_parameter("board", texture_map)
	lenses[id].set_shader_parameter("ready", true)


func _motion() -> void:
	if dust != null:
		dust.visible = not gentle and light_level > 0.7
		dust.emitting = dust.visible


func highlight(selected: String, previewed: String) -> void:
	if selected == chosen and previewed == regarded:
		return
	chosen = selected
	regarded = previewed
	_set_jewel_emission()
	for id in active_rings:
		var ring := active_rings[id]
		ring.visible = id == chosen
		_aim_pose(id)


func press_tip(id: String) -> void:
	var previous := pressed
	pressed = id
	if not previous.is_empty():
		_aim_pose(previous)
	if not id.is_empty():
		_aim_pose(id)


func confirm_tip(id: String) -> void:
	_clear_pulse()
	if gentle or not lenses.has(id):
		return
	pulse_id = id
	var lens := lenses[id]
	lens.set_shader_parameter("impact", 0.0)
	pulse_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pulse_tween.tween_method(func(amount: float) -> void: lens.set_shader_parameter("impact", amount), 0.0, 1.0, confirm_seconds)
	_apply_pose(Vector3(0.94, -0.035, 1.0), id)
	_aim_pose(id, true, true)


func _clear_pulse() -> void:
	if pulse_tween != null:
		pulse_tween.kill()
	if not pulse_id.is_empty():
		lenses[pulse_id].set_shader_parameter("impact", 1.0)
	pulse_id = ""


func _aim_pose(id: String, spring := false, force := false) -> void:
	var next := Vector3(1.0, 0.0, 0.0)
	if id == chosen:
		next = Vector3(1.018, 0.045, 1.0)
	elif id == regarded:
		next = Vector3(1.039, 0.098, 0.67)
	if id == pressed:
		next = Vector3(0.952, -0.057, 0.84)
	if gentle:
		next.x = 1.0
		next.y = 0.0
	if not force and next.is_equal_approx(target_poses[id]):
		return
	target_poses[id] = next
	if pose_tweens.has(id):
		pose_tweens[id].kill()
		pose_tweens.erase(id)
	if gentle or image_opening < 0.80:
		_apply_pose(next, id)
		return
	var duration := confirm_seconds if spring else (hover_seconds * 0.49 if id == pressed else hover_seconds)
	var move := create_tween().set_trans(Tween.TRANS_BACK if spring else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move.tween_method(_apply_pose.bind(id), window_poses[id], next, duration)
	pose_tweens[id] = move


func _apply_pose(pose: Vector3, id: String) -> void:
	window_poses[id] = pose
	var mount := windows[id]
	mount.position = window_bases[id] + Vector3.UP * pose.y
	mount.scale = Vector3.ONE * lerpf(0.68, 1.0, image_opening) * pose.x * window_scale
	var lens := lenses[id]
	lens.set_shader_parameter("reveal", lerpf(0.85, 1.0, clampf(pose.z, 0.0, 1.0)))
	lens.set_shader_parameter("attention", clampf(pose.z, 0.0, 1.0))


func _set_jewel_emission() -> void:
	for id in gems:
		var material := gems[id]
		var energy := 0.40 if id == chosen else (0.29 if id == regarded else 0.09)
		material.emission_energy_multiplier = energy * light_level


func _lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#10181c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c5b9ab")
	environment.ambient_light_energy = 0.46
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.09
	var sky := Sky.new()
	var studio := ShaderMaterial.new()
	studio.shader = STUDIO
	studio.set_shader_parameter("warm", Color("#ffd299"))
	studio.set_shader_parameter("cool", Color("#92bfd4"))
	sky.sky_material = studio
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.sky = sky
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.ssao_enabled = true
		environment.ssao_radius = 0.43
		environment.ssao_intensity = 0.83
	world.environment = environment
	room.add_child(world)
	room.add_child(key_light)
	key_light.position = Vector3(-4.3, 7.8, 4.7)
	key_light.look_at(Vector3(0.1, 0.03, -0.75))
	key_light.light_color = Color("#ffce9d")
	key_light.spot_range = 23.0
	key_light.spot_angle = 33.0
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.044
	key_light.shadow_normal_bias = 0.89
	key_light.light_size = 0.37
	room.add_child(fill_light)
	fill_light.rotation_degrees = Vector3(-31, 145, 0)
	fill_light.light_color = Color("#a7c7d7")
	var bounce := OmniLight3D.new()
	room.add_child(bounce)
	bounce.position = Vector3(3.9, 2.85, 1.65)
	bounce.light_color = Color("#ffb974")
	bounce.light_energy = 0.71
	bounce.omni_range = 9.5
	room.add_child(rim_light)
	rim_light.position = Vector3(3.42, 3.8, -4.55)
	rim_light.look_at(Vector3(0, 0.71, 0))
	rim_light.light_color = Color("#bedde1")
	rim_light.light_size = 0.43
	rim_light.spot_angle = 29.0
	rim_light.spot_range = 12.0
	light_preference(true)


func _build_hall() -> void:
	var stone := Stage.stone(Color("#25343a"), 5.0, 0.86, 0.029, true)
	var wall := _masonry(Color("#3a4848"))
	var shaded := Stage.stone(Color("#172629"), 11.0, 0.71, 0.022)
	var frame := Stage.stone(Color("#405154"), 11.0, 0.76, 0.021)
	var metal := _alloy(Color("#997545"), false, 0.53)
	var floor_material := ShaderMaterial.new()
	floor_material.shader = preload("res://arena_floor.gdshader")
	floor_material.set_shader_parameter("surface_tint", Color("#22313a"))
	floor_material.set_shader_parameter("warm_tint", Color("#f0af72"))
	floor_material.set_shader_parameter("cool_tint", Color("#8ab6bc"))
	floor_material.set_shader_parameter("glow", 0.25)
	var ground := PlaneMesh.new()
	ground.size = Vector2(68, 68)
	Stage.shape(room, ground, floor_material, Vector3(0, -2.04, 0))
	_drum(4.58, 4.40, 0.19, -1.94, stone)
	_drum(4.20, 4.11, 0.21, -1.77, shaded)
	_drum(3.55, 3.41, 0.34, -1.51, frame)
	_drum(2.93, 2.84, 0.42, -1.14, shaded)
	_drum(2.84, 3.13, 0.19, -0.85, stone)
	_drum(3.13, 3.15, 0.22, -0.65, frame)
	_drum(3.18, 3.18, 0.075, -0.51, metal)
	_drum(3.18, 3.27, 0.14, -0.42, stone)
	_drum(3.27, 3.11, 0.16, -0.27, shaded)
	_drum(3.12, 3.11, 0.066, -0.16, metal)
	var inlay := _alloy(Color("#788378"), false, 0.58)
	_drum(3.05, 3.05, 0.07, -0.115, shaded)
	var velvet := Stage.stone(Color("#182d35"), 23.0, 0.93, 0.011)
	_drum(1.48, 1.48, 0.047, -0.064, velvet)
	Stage.torus(room, 1.48, 0.024, metal, Vector3(0, -0.033, 0))
	Stage.torus(room, 1.37, 0.009, inlay, Vector3(0, -0.030, 0))
	_crest(inlay, metal)
	for radius: float in [2.67, 2.98, 3.76, 3.84]:
		Stage.torus(room, radius, 0.019, metal, Vector3(0, -0.075 if radius < 3.2 else -1.63, 0))
	for i in range(40):
		var a := i * TAU / 40.0
		var point := Vector3(sin(a) * 2.86, -0.066, cos(a) * 2.86)
		var pin := Stage.box(room, Vector3(0.024, 0.008, 0.127 if i % 4 == 0 else 0.052), inlay, point)
		pin.rotation.y = a
	_hall_wall(wall, frame, shaded)


func _crest(stone: Material, trim: Material) -> void:
	var lines := Node3D.new()
	room.add_child(lines)
	var center := Vector3(0, -0.034, 0)
	var base := Stage.shape(lines, _jewel_mesh(0.73, 0.017, 4), stone, center)
	base.rotation.y = PI * 0.25
	var ridge := Stage.shape(lines, _jewel_mesh(0.64, 0.021, 4), trim, center + Vector3.UP * 0.014)
	ridge.rotation.y = PI * 0.25
	var enamel := Stage.shape(lines, _jewel_mesh(0.58, 0.027, 4), stone, center + Vector3.UP * 0.021)
	enamel.rotation.y = PI * 0.25
	var crown_points := PackedVector2Array([Vector2(-0.31, -0.12), Vector2(-0.17, 0.01), Vector2(0, -0.20),
		Vector2(0.17, 0.01), Vector2(0.31, -0.12), Vector2(0.22, 0.15), Vector2(-0.22, 0.15), Vector2(-0.31, -0.12)])
	for i in range(crown_points.size() - 1):
		var a := crown_points[i]
		var b := crown_points[i + 1]
		_beam(lines, Vector3(a.x, 0.012, a.y), Vector3(b.x, 0.012, b.y), 0.026, 0.015, trim)
	_beam(lines, Vector3(-0.21, 0.010, 0.217), Vector3(0.21, 0.010, 0.217), 0.017, 0.022, trim)


func _build_board_window(parent: Node3D, pack: Pack, at: Vector3) -> void:
	var board_window := Node3D.new()
	board_window.name = "Rundes Brettfenster"
	parent.add_child(board_window)
	board_window.position = at
	board_window.rotation.y = -parent.rotation.y
	var recess := Stage.stone(Color("#212b27"), 22.0, 0.69, 0.018)
	var aged := _alloy(Color("#8d7048"), false, 0.48)
	var edge := _alloy(Color("#cfad75"), false, 0.31)
	var seat := _jewel_mesh(WINDOW_RADIUS + 0.06, 0.118, 40)
	seat.top_radius = WINDOW_RADIUS + 0.043
	Stage.shape(board_window, seat, recess, Vector3.DOWN * 0.065)
	Stage.torus(board_window, WINDOW_RADIUS + 0.079, 0.058, aged, Vector3.DOWN * 0.045)
	Stage.torus(board_window, WINDOW_RADIUS + 0.035, 0.025, edge, Vector3.DOWN * 0.015)
	var lens := ShaderMaterial.new()
	lens.shader = LENS
	lens.set_shader_parameter("light_amount", light_level)
	lens.set_shader_parameter("bezel_tint", pack.ui_accent)
	var port := PlaneMesh.new()
	port.size = Vector2.ONE * (WINDOW_RADIUS * 2.0)
	var surface := Stage.shape(board_window, port, lens, Vector3.ZERO)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	windows[pack.id] = board_window
	lenses[pack.id] = lens
	window_bases[pack.id] = at
	window_poses[pack.id] = Vector3.RIGHT
	target_poses[pack.id] = Vector3.RIGHT
	board_window.hide()


func _build_air() -> void:
	light_ray = ShaderMaterial.new()
	light_ray.shader = preload("res://arena_light_shaft.gdshader")
	light_ray.set_shader_parameter("tint", Color("#dcb080"))
	var card := QuadMesh.new()
	card.size = Vector2(2.94, 8.6)
	var axis := Vector3(-0.37, 0.91, -0.15).normalized()
	var across := axis.cross(Vector3.BACK).normalized()
	var ray_mesh := Stage.shape(room, card, light_ray, Vector3(-1.4, 5.18, -0.86))
	ray_mesh.basis = Basis(across, axis, across.cross(axis))
	ray_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(2.44, 1.31, 1.38)
	motion.direction = Vector3(0.8, 0.28, 0.28).normalized()
	motion.spread = 42.0
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = 0.075
	motion.initial_velocity_max = 0.20
	motion.scale_min = 0.25
	motion.scale_max = 1.0
	var tone := Gradient.new()
	tone.offsets = PackedFloat32Array([0.0, 0.26, 0.70, 1.0])
	tone.colors = PackedColorArray([Color(1.0, 0.84, 0.61, 0.0), Color(1.0, 0.84, 0.61, 0.43),
		Color(1.0, 0.84, 0.61, 0.30), Color(1.0, 0.84, 0.61, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = tone
	motion.color_ramp = ramp
	var grains := StandardMaterial3D.new()
	grains.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grains.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grains.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	grains.billboard_keep_scale = true
	grains.vertex_color_use_as_albedo = true
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.62), Color.TRANSPARENT])
	var mote_texture := GradientTexture2D.new()
	mote_texture.width = 16
	mote_texture.height = 16
	mote_texture.fill = GradientTexture2D.FILL_RADIAL
	mote_texture.fill_from = Vector2(0.5, 0.5)
	mote_texture.fill_to = Vector2(0.05, 0.5)
	mote_texture.gradient = falloff
	grains.albedo_texture = mote_texture
	var mote := QuadMesh.new()
	mote.size = Vector2.ONE * 0.036
	mote.material = grains
	dust = GPUParticles3D.new()
	dust.amount = 37
	dust.lifetime = 5.1
	dust.preprocess = 4.1
	dust.draw_pass_1 = mote
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.visibility_aabb = AABB(Vector3(-3.5, -2.0, -2.5), Vector3(7, 5, 5))
	dust.process_material = motion
	dust.position = Vector3(-0.59, 2.17, -0.51)
	room.add_child(dust)
	_motion()


func _hall_wall(wall: Material, trim: Material, inner: Material) -> void:
	Stage.box(room, Vector3(35, 18, 1.3), wall, Vector3(0, 5.6, -10.4))
	for bay in range(5):
		var x := (bay - 2.0) * 6.45
		Stage.box(room, Vector3(4.56, 7.90, 0.19), inner, Vector3(x, 2.23, -9.60))
		var low := Vector3(x, 2.92, -9.22)
		for index in range(18):
			var a := i_angle(index, 18)
			var b := i_angle(index + 1, 18)
			var from := low + Vector3(cos(a) * 2.42, sin(a) * 2.74, 0)
			var to := low + Vector3(cos(b) * 2.42, sin(b) * 2.74, 0)
			_beam(room, from, to, 0.37, 0.45, trim)
		for side: float in [-1, 1]:
			var position := Vector3(x + side * 2.47, 0.48, -9.21)
			Stage.box(room, Vector3(0.49, 4.91, 0.62), trim, position)
			for y: float in [-1.77, 2.67, 2.84]:
				Stage.box(room, Vector3(0.66, 0.16, 0.75), trim, Vector3(position.x, y, position.z))
		Stage.box(room, Vector3(5.96, 0.12, 0.43), trim, Vector3(x, -1.15, -9.19))
		if absf(x) > 5.0 and absf(x) < 8.0:
			_wall_lantern(Vector3(x * 0.65, 1.91, -8.97))


func _masonry(tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = MASONRY
	material.set_shader_parameter("stone_color", tint)
	material.set_shader_parameter("ashlar", true)
	material.set_shader_parameter("opacity", 1.0)
	material.set_shader_parameter("relief", 0.64)
	return material


func _wall_lantern(at: Vector3) -> void:
	var steel := Stage.metal(Color("#514432"))
	var glass := Stage.glowing(Color("#d7965f"), 0.21)
	Stage.box(room, Vector3(0.44, 0.63, 0.15), steel, at - Vector3.BACK * 0.21)
	Stage.box(room, Vector3(0.22, 0.47, 0.19), glass, at)
	for side: float in [-1, 1]:
		Stage.box(room, Vector3(0.032, 0.52, 0.24), steel, at + Vector3(side * 0.104, 0.0, 0.014))
	for rise: float in [-0.251, 0.251]:
		Stage.box(room, Vector3(0.285, 0.045, 0.28), steel, at + Vector3.UP * rise)
	var lamp := OmniLight3D.new()
	room.add_child(lamp)
	lamp.position = at + Vector3.BACK * 0.68
	lamp.light_color = Color("#d89062")
	lamp.light_energy = 0.61 * light_level
	lamp.omni_range = 4.12
	lamp.omni_attenuation = 1.34
	wall_lights.append(lamp)


func _build_crown(packs: Array[Pack]) -> void:
	var gold := _alloy(Color("#c19a60"), true, 0.36)
	var burnished := _alloy(Color("#a57943"), false, 0.48)
	var lip := _alloy(Color("#e0c596"), false, 0.31)
	var inset := _alloy(Color("#5d5839"), false, 0.59)
	Stage.shape(sculpture, _band(), gold, Vector3.ZERO)
	for course: Vector2 in [Vector2(2.09, 0.11), Vector2(2.12, 0.18), Vector2(2.25, 0.62), Vector2(2.32, 0.73)]:
		Stage.torus(sculpture, course.x, 0.057 if course.y > 0.2 else 0.068, lip, Vector3.UP * course.y)
	for index in range(packs.size()):
		var pack := packs[index]
		var a := TAU * float(index) / float(packs.size()) - PI * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var root := Node3D.new()
		root.rotation.y = PI * 0.5 - a
		sculpture.add_child(root)
		Stage.shape(root, _blade(), burnished, Vector3.ZERO)
		var outline := [Vector3(-0.49, 0.76, 2.27), Vector3(-0.34, 1.13, 2.36),
			Vector3(-0.14, 1.48, 2.60), Vector3(0.0, 1.69, 2.82),
			Vector3(0.14, 1.48, 2.60), Vector3(0.34, 1.13, 2.36), Vector3(0.49, 0.76, 2.27)]
		for segment in range(outline.size() - 1):
			_beam(root, outline[segment], outline[segment + 1], 0.040, 0.050, lip)
		for side_value: float in [-1, 1]:
			_beam(root, Vector3(side_value * 0.25, 0.81, 2.277), Vector3(side_value * 0.083, 1.14, 2.45), 0.025, 0.026, inset)
			_beam(root, Vector3(side_value * 0.083, 1.14, 2.45), Vector3(side_value * 0.037, 1.44, 2.61), 0.024, 0.019, lip)
		var cap := Vector3(0, 1.69, 2.77)
		var socket := Stage.shape(root, _jewel_mesh(0.237, 0.16, 6), lip, cap)
		socket.rotation.x = -0.18
		var material := StandardMaterial3D.new()
		material.albedo_color = pack.ui_accent.darkened(0.12)
		material.roughness = 0.24
		material.metallic = 0.32
		material.emission_enabled = true
		material.emission = pack.ui_accent
		var gem := Stage.shape(root, _cut_jewel(0.167), material, cap + Vector3.UP * 0.071)
		gem.rotation.y = PI / 6.0
		var ring := Stage.torus(root, 0.283, 0.028, lip, cap + Vector3.UP * 0.026)
		ring.hide()
		active_rings[pack.id] = ring
		gems[pack.id] = material
		var peg := Node3D.new()
		peg.position = cap + Vector3.UP * 0.103
		root.add_child(peg)
		tips[pack.id] = peg
		_build_board_window(root, pack, cap + Vector3(0.0, 0.197, 0.029))
		var medallion := Stage.shape(sculpture, _jewel_mesh(0.24, 0.085, 4),
			inset, out * 2.23 + Vector3.UP * 0.405)
		medallion.basis = Basis.looking_at(out, Vector3.UP).rotated(side, PI * 0.5)
		var center_gem := Stage.shape(sculpture, _cut_jewel(0.151), material,
			out * 2.244 + Vector3.UP * 0.405)
		center_gem.basis = medallion.basis
	for i in range(35):
		var a := i * TAU / 35.0
		var rivet := Stage.shape(sculpture, _jewel_mesh(0.033, 0.064, 5), lip,
			Vector3(cos(a) * 2.225, 0.267 + 0.011 * cos(i * 3.1), sin(a) * 2.225))
		rivet.rotation = Vector3(PI * 0.5, PI * 0.5 - a, 0)


func _band() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := PackedVector2Array([Vector2(1.86, 0.095), Vector2(2.04, 0.095), Vector2(2.14, 0.19),
		Vector2(2.20, 0.42), Vector2(2.31, 0.70), Vector2(2.28, 0.76), Vector2(2.04, 0.74), Vector2(1.88, 0.17)])
	for j in range(profile.size()):
		var bottom := profile[j]
		var top := profile[(j + 1) % profile.size()]
		for i in range(80):
			var a := TAU * i / 80.0
			var b := TAU * (i + 1.0) / 80.0
			var u := Vector3(cos(a), 0, sin(a))
			var v := Vector3(cos(b), 0, sin(b))
			var face := (u + v) * (top.y - bottom.y) + Vector3.UP * (bottom.x - top.x)
			var p := u * bottom.x + Vector3.UP * bottom.y
			var q := v * bottom.x + Vector3.UP * bottom.y
			var r := v * top.x + Vector3.UP * top.y
			var s := u * top.x + Vector3.UP * top.y
			Stage._triangle(mesh, p, q, r, face)
			Stage._triangle(mesh, p, r, s, face)
	mesh.generate_normals()
	return mesh.commit()


func _blade() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var widths := [0.61, 0.40, 0.26, 0.14, 0.066]
	var heights := [0.66, 0.87, 1.14, 1.42, 1.67]
	var depths := [2.25, 2.28, 2.40, 2.54, 2.76]
	for i in range(4):
		var now: float = widths[i]
		var later: float = widths[i + 1]
		var low := Vector3(0, heights[i], depths[i])
		var high := Vector3(0, heights[i + 1], depths[i + 1])
		for side: float in [-1, 1]:
			var a := low + Vector3(side * now, 0, -0.07)
			var b := high + Vector3(side * later, 0, -0.07)
			Stage._triangle(mesh, low, a, b, Vector3.BACK)
			Stage._triangle(mesh, low, b, high, Vector3.BACK)
			var depth := Vector3.FORWARD * 0.16
			Stage._triangle(mesh, low + depth, b + depth, a + depth, Vector3.FORWARD)
			Stage._triangle(mesh, low + depth, high + depth, b + depth, Vector3.FORWARD)
			Stage._triangle(mesh, a, a + depth, b + depth, Vector3.RIGHT * side)
			Stage._triangle(mesh, a, b + depth, b, Vector3.RIGHT * side)
	mesh.generate_normals()
	return mesh.commit()


func _jewel_mesh(radius: float, lift: float, facets: int) -> CylinderMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = radius * 0.61
	shape.bottom_radius = radius
	shape.height = lift
	shape.radial_segments = facets
	shape.rings = 1
	return shape


func _cut_jewel(radius: float) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var top := Vector3.UP * radius * 0.66
	var shoulder := Vector3.UP * radius * 0.12
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var b := TAU * float(i + 1) / 8.0
		var u := Vector3(sin(a), 0.0, cos(a))
		var v := Vector3(sin(b), 0.0, cos(b))
		var left := u * radius
		var right := v * radius
		var facet := top + (u + v) * (radius * 0.299)
		var next_phase := b + TAU / 8.0
		var next := top + (v + Vector3(sin(next_phase), 0, cos(next_phase))) * (radius * 0.299)
		Stage._triangle(mesh, shoulder + left, shoulder + right, facet, (u + v) * 0.48 + Vector3.UP)
		Stage._triangle(mesh, shoulder + right, next, facet, v * 0.61 + Vector3.UP)
		Stage._triangle(mesh, facet, next, top, Vector3.UP)
		Stage._triangle(mesh, shoulder + right, shoulder + left, Vector3.DOWN * radius * 0.51, u + v)
	mesh.generate_normals()
	return mesh.commit()


func _alloy(tint: Color, engraving: bool, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = METAL
	material.set_shader_parameter("alloy", tint)
	material.set_shader_parameter("engraved", engraving)
	material.set_shader_parameter("roughness", roughness)
	return material


func _drum(bottom: float, top: float, height: float, y: float, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 48
	Stage.shape(room, shape, material, Vector3(0, y, 0))


func _beam(parent: Node3D, from: Vector3, to: Vector3, width: float, thickness: float, material: Material) -> void:
	var rail := Stage.box(parent, Vector3(width, from.distance_to(to) + 0.011, thickness), material, from.lerp(to, 0.5))
	rail.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func i_angle(index: int, count: int) -> float:
	return PI * float(index) / float(count)

