extends "res://stone_arena_geometry.gd"

const CraftPalette = preload("res://craft_palette.gd")
const Drives = preload("res://craft_drives.gd")
const CRAFT_FLOOR = preload("res://craft_floor.gdshader")

var craft: CraftPalette
var ground: float
var assembly: Node3D
var pending_details: Node3D
var motion_allowed := true
var fixtures: Array[Light3D] = []
var fixture_output: Array[float] = []
var shafts: Array[ShaderMaterial] = []
var motes: Array[GPUParticles3D] = []
var atmosphere_on := false
var steps: Dictionary[Vector4, CylinderMesh] = {}
var rings: Dictionary[Vector2, TorusMesh] = {}


func prepare_playable(colors: Stage.Palette) -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	_prepare(Camera.Event.ORDINARY, colors)
	await get_tree().process_frame
	build_slice_start = Time.get_ticks_usec()
	if not _can_build():
		return
	await _gameplay_core()
	if not await _build_checkpoint():
		return
	await _merge_static(assembly, true, true)
	if not is_inside_tree():
		return
	staged_build = false
	pending_details = Node3D.new()
	pending_details.name = "Arenadetails"
	pending_details.hide()
	add_child(pending_details)
	assembly = Node3D.new()
	assembly.name = "Architektur"
	pending_details.add_child(assembly)
	pending_base_details = true
	set_process(false)


func finish_playable() -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	await _gameplay()
	await _finish_assembly()
	if not _can_build():
		return
	staged_build = false
	pending_base_details = false
	pending_details.show()
	# Clockwork and forge activate their environmental animation after construction.
	_build_finished()


func build(kind: int, colors: Stage.Palette, scene: PackedScene) -> void:
	craft = colors as CraftPalette
	if scene != null:
		super.build(kind, colors, scene)
		_build_finished()
		return
	_prepare(kind, colors)
	if closed_interior:
		await _gameplay_core()
		if not is_inside_tree():
			return
		await _gameplay()
	else:
		await _closeup()
	await _finish_assembly()
	if is_inside_tree():
		_build_finished()


func _prepare(kind: int, colors: Stage.Palette) -> void:
	craft = colors as CraftPalette
	palette = colors
	room_kind = kind
	closed_interior = kind == Camera.Event.ORDINARY
	ground = HALL_FLOOR if closed_interior else SHOT_FLOOR
	_craft_floor()
	assembly = Node3D.new()
	assembly.name = "Architektur"
	add_child(assembly)


func _finish_assembly() -> void:
	if not await _build_checkpoint():
		return
	_batch_repeated_details()
	if not await _build_checkpoint():
		return
	await _merge_static(assembly, true, staged_build)


func _build_finished() -> void:
	set_process(false)


func _gameplay_core() -> void:
	pass


func _gameplay() -> void:
	pass


func _closeup() -> void:
	pass


func _batch_repeated_details() -> void:
	pass




func _craft_floor() -> void:
	floor_material = ShaderMaterial.new()
	floor_material.shader = CRAFT_FLOOR
	floor_material.set_shader_parameter("style", int(craft.theme))
	floor_material.set_shader_parameter("room_layout", room_kind)
	floor_material.set_shader_parameter("warm_tint", craft.effect)
	floor_material.set_shader_parameter("cool_tint", craft.fill_color)
	floor_material.set_shader_parameter("surface_tint", craft.floor_light)
	var area := PlaneMesh.new()
	area.size = Vector2.ONE * (HALL_RADIUS * 2.0 + 1.0 if closed_interior else 72.0)
	_shape(self, area, floor_material, Vector3.UP * ground)


func present(strength: float, bright: bool, polish: Polish) -> void:
	super.present(strength, bright, polish)
	for i in range(fixtures.size()):
		fixtures[i].light_energy = strength * fixture_output[i] * craft.practical_lighting * (1.0 if bright else 0.46)
	for shaft in shafts:
		shaft.set_shader_parameter("strength", strength * craft.atmosphere * polish.arena_beam_strength
			* (0.32 if bright else 0.07))
	atmosphere_on = strength > 0.58 and bright and craft.atmosphere > 0.0
	_refresh_motes()


func set_motion(reduced: bool, _breeze: float) -> void:
	motion_allowed = not reduced
	_refresh_motes()

func _background_effects_changed() -> void:
	_refresh_motes()


func _refresh_motes() -> void:
	var active := atmosphere_on and motion_allowed and not background_reduced
	for cloud in motes:
		cloud.visible = active
		if cloud.emitting != active:
			cloud.emitting = active


func _shell(wall: Material, ceiling: Material) -> void:
	# The directional key represents a source inside the room. The outer shell
	# stays visible while pillars, machinery and figures cast its shadows.
	var shell := _group(self, Vector3.ZERO)
	shell.name = "Raumhülle"
	_box(shell, Vector3(30.0, HALL_CEILING - ground + 0.16, 0.48), wall,
		Vector3(0, (ground + HALL_CEILING) * 0.5, -HALL_RADIUS - 0.21))
	_box(shell, Vector3(30.0, HALL_CEILING - ground + 0.16, 0.48), wall,
		Vector3(0, (ground + HALL_CEILING) * 0.5, HALL_RADIUS + 0.21))
	for side in [-1, 1]:
		_box(shell, Vector3(0.48, HALL_CEILING - ground + 0.16, 30.0), wall,
			Vector3(side * (HALL_RADIUS + 0.21), (ground + HALL_CEILING) * 0.5, 0))
	_box(shell, Vector3(30.0, 0.31, 30.0), ceiling, Vector3(0, HALL_CEILING + 0.14, 0))
	_merge_static(shell)


func _group(parent: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	group.rotation.y = yaw
	return group


func _wall_angle(side: int) -> Node3D:
	return _group(assembly, Vector3.ZERO, PI * side * 0.5)

func _scenery_on(wall: Node3D, at: Vector3) -> Node3D:
	return _scenery_group(wall.transform * at, wall.rotation.y)


func _detail_parent() -> Node3D:
	return pending_details if pending_details != null else self


func _step(parent: Node3D, first: float, top: float, height: float, at: Vector3,
		material: Material, sides := 20) -> void:
	var key := Vector4(first, top, height, sides)
	if not steps.has(key):
		var shape := CylinderMesh.new()
		shape.bottom_radius = first
		shape.top_radius = top
		shape.height = height
		shape.radial_segments = sides
		shape.rings = 0 # The straight sides need no intermediate rings.
		steps[key] = shape
	_shape(parent, steps[key], material, at + Vector3.UP * height * 0.5)


func _ring(parent: Node3D, at: Vector3, radius: float, width: float, material: Material,
		vertical := false) -> MeshInstance3D:
	var key := Vector2(radius, width)
	if not rings.has(key):
		var mesh := TorusMesh.new()
		mesh.inner_radius = maxf(0.01, radius - width)
		mesh.outer_radius = radius
		mesh.rings = 32
		mesh.ring_segments = 8
		rings[key] = mesh
	var ring := _shape(parent, rings[key], material, at)
	if vertical:
		ring.rotation.x = PI * 0.5
	return ring


func _bar(parent: Node3D, from: Vector3, to: Vector3, width: float, material: Material) -> void:
	var piece := _box(parent, Vector3(width, from.distance_to(to), width), material, from.lerp(to, 0.5))
	piece.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func _lamp(at: Vector3, tint: Color, strength: float, reach: float) -> void:
	var light := OmniLight3D.new()
	_detail_parent().add_child(light)
	light.position = at
	light.light_color = tint
	light.omni_range = reach
	light.omni_attenuation = 0.89
	light.light_energy = 0.0
	fixtures.append(light)
	fixture_output.append(strength)


func _spot(at: Vector3, focus: Vector3, tint: Color, strength: float, width: float, shadows := false) -> void:
	var source := SpotLight3D.new()
	_detail_parent().add_child(source)
	source.position = at
	source.look_at(to_global(focus), Vector3.FORWARD)
	source.light_color = tint
	source.spot_range = at.distance_to(focus) + 2.4
	source.spot_angle = width
	source.spot_angle_attenuation = 0.69
	source.light_size = 0.19
	source.shadow_enabled = shadows and RenderingServer.get_current_rendering_method() == "forward_plus"
	source.shadow_bias = 0.035
	source.shadow_normal_bias = 0.94
	source.light_energy = 0.0
	fixtures.append(source)
	fixture_output.append(strength)


func _shaft(from: Vector3, to: Vector3, width: float, tint: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHAFT
	material.set_shader_parameter("tint", tint)
	var card := QuadMesh.new()
	card.size = Vector2(width, from.distance_to(to))
	var axis := (from - to).normalized()
	var across := axis.cross(Vector3.RIGHT).normalized()
	var basis := Basis(across, axis, across.cross(axis))
	for crossing in range(2):
		var ray := _shape(_detail_parent(), card, material, from.lerp(to, 0.5))
		ray.basis = basis.rotated(axis, crossing * PI * 0.5)
	shafts.append(material)


func _air_particles(at: Vector3, extents: Vector3, direction: Vector3, tint: Color,
		density: int, size: float, speed: float) -> void:
	if craft.atmosphere <= 0.0:
		return
	var motion := ParticleProcessMaterial.new()
	motion.direction = direction
	motion.spread = 17.0
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = speed * 0.52
	motion.initial_velocity_max = speed
	motion.scale_min = 0.44
	motion.scale_max = 1.1
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = extents
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.22, 0.68, 1.0])
	glow.colors = PackedColorArray([Color(tint, 0.0), tint, tint, Color(tint, 0.0)])
	var color_ramp := GradientTexture1D.new()
	color_ramp.gradient = glow
	motion.color_ramp = color_ramp
	var halo := Gradient.new()
	halo.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	halo.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.50), Color.TRANSPARENT])
	var texture := GradientTexture2D.new()
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.05)
	texture.gradient = halo
	var appearance := StandardMaterial3D.new()
	appearance.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	appearance.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	appearance.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	appearance.billboard_keep_scale = true
	appearance.vertex_color_use_as_albedo = true
	appearance.albedo_texture = texture
	var card := QuadMesh.new()
	card.size = Vector2.ONE * size
	card.material = appearance
	var particles := GPUParticles3D.new()
	particles.emitting = false
	particles.visible = false
	particles.amount = maxi(1, roundi(float(density) * craft.atmosphere))
	particles.lifetime = 4.7
	particles.preprocess = 2.4
	particles.visibility_aabb = AABB(-extents - Vector3.ONE * 3.2, (extents + Vector3.ONE * 3.2) * 2.0)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.process_material = motion
	particles.draw_pass_1 = card
	particles.position = at
	_detail_parent().add_child(particles)
	motes.append(particles)
	_refresh_motes()

