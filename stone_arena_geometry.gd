extends Node3D

const Stage = preload("res://chess_stage.gd")
const Camera = preload("res://stone_camera.gd")
const Polish = preload("res://polish_profile.gd")
const STONE = preload("res://cinematic_stone.gdshader")
const FLOOR = preload("res://arena_floor.gdshader")
const SHAFT = preload("res://arena_light_shaft.gdshader")
const BANNER = preload("res://arena_banner.gdshader")
const SceneryReveal = preload("res://scenery_reveal.gd")
const FLOOR_LEVEL := -1.72
const BACKDROP := Color("#25383b")
const HALL_FLOOR := -3.08
const HALL_RADIUS := 14.70
const HALL_CEILING := 14.8
const HALL_CAMERA_RADIUS := 14.03
const SHOT_FLOOR := Stage.BOARD_TOP + 0.008

var room_kind: int = Camera.Event.ORDINARY
var floor_material: ShaderMaterial
var room_materials: Array[ShaderMaterial] = []
var luminous_materials: Array[ShaderMaterial] = []
var wings: Array[Node3D] = []
var wing_materials: Array[Array] = []
var custom_meshes: Array[GeometryInstance3D] = []
var beam: MeshInstance3D
var beam_material: ShaderMaterial
var last_strength := -1.0
var last_light := -1.0
var last_relief := -1.0
var palette: Stage.Palette
var blocks: Dictionary[Vector3, Mesh] = {}
var block_arrays: Dictionary[Vector3, Array] = {}
var closed_interior := false
var lanterns: Array[OmniLight3D] = []
var arena_stone: Array[ShaderMaterial] = []
var staged_build := false
var build_slice_start := 0
var build_cancelled: Callable
var build_available: Callable
var pending_base_details := false
var scenery_reveal: SceneryReveal
var scenery_reduced := false
var background_reduced := false


## CPU-side accumulation avoids a RenderingServer mesh read for each instance.
class StaticSurfaceBatch:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var has_normals := false
	var has_tangents := false
	var has_uv := false
	var has_uv2 := false
	var has_colors := false

	func append_surface(arrays: Array, transform: Transform3D) -> void:
		var source_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var offset := vertices.size()
		var count := source_vertices.size()
		var basis := transform.basis
		var determinant := basis.determinant()
		var normal_basis := basis.inverse().transposed() if absf(determinant) > 0.000001 else basis
		for vertex: Vector3 in source_vertices:
			vertices.append(transform * vertex)

		var source_normals: Variant = arrays[Mesh.ARRAY_NORMAL]
		if source_normals is PackedVector3Array and not source_normals.is_empty():
			if not has_normals:
				normals.resize(offset)
				has_normals = true
			for normal: Vector3 in source_normals:
				normals.append((normal_basis * normal).normalized())
		elif has_normals:
			normals.resize(offset + count)

		var source_tangents: Variant = arrays[Mesh.ARRAY_TANGENT]
		if source_tangents is PackedFloat32Array and not source_tangents.is_empty():
			if not has_tangents:
				_fill_tangents(offset)
				has_tangents = true
			var mirrored := -1.0 if determinant < 0.0 else 1.0
			for i in range(count):
				var tangent := (basis * Vector3(source_tangents[i * 4], source_tangents[i * 4 + 1], source_tangents[i * 4 + 2])).normalized()
				if source_normals is PackedVector3Array and not source_normals.is_empty():
					var normal: Vector3 = (normal_basis * source_normals[i]).normalized()
					tangent = (tangent - normal * normal.dot(tangent)).normalized()
				tangents.append(tangent.x)
				tangents.append(tangent.y)
				tangents.append(tangent.z)
				tangents.append(source_tangents[i * 4 + 3] * mirrored)
		elif has_tangents:
			_fill_tangents(count)

		var source_uv: Variant = arrays[Mesh.ARRAY_TEX_UV]
		if source_uv is PackedVector2Array and not source_uv.is_empty():
			if not has_uv:
				uv.resize(offset)
				has_uv = true
			uv.append_array(source_uv)
		elif has_uv:
			uv.resize(offset + count)
		var source_uv2: Variant = arrays[Mesh.ARRAY_TEX_UV2]
		if source_uv2 is PackedVector2Array and not source_uv2.is_empty():
			if not has_uv2:
				uv2.resize(offset)
				has_uv2 = true
			uv2.append_array(source_uv2)
		elif has_uv2:
			uv2.resize(offset + count)
		var source_colors: Variant = arrays[Mesh.ARRAY_COLOR]
		if source_colors is PackedColorArray and not source_colors.is_empty():
			if not has_colors:
				_fill_colors(offset)
				has_colors = true
			colors.append_array(source_colors)
		elif has_colors:
			_fill_colors(count)

		var source_indices: Variant = arrays[Mesh.ARRAY_INDEX]
		var indexed: bool = source_indices is PackedInt32Array and not source_indices.is_empty()
		var index_count: int = source_indices.size() if indexed else count
		for i in range(0, index_count, 3):
			var a: int = source_indices[i] if indexed else i
			var b: int = source_indices[i + 1] if indexed else i + 1
			var c: int = source_indices[i + 2] if indexed else i + 2
			indices.append(offset + a)
			indices.append(offset + (c if determinant < 0.0 else b))
			indices.append(offset + (b if determinant < 0.0 else c))

	func _fill_tangents(count: int) -> void:
		for i in range(count):
			tangents.append(1.0)
			tangents.append(0.0)
			tangents.append(0.0)
			tangents.append(1.0)

	func _fill_colors(count: int) -> void:
		for i in range(count):
			colors.append(Color.WHITE)

	func to_mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = indices
		if has_normals: arrays[Mesh.ARRAY_NORMAL] = normals
		if has_tangents: arrays[Mesh.ARRAY_TANGENT] = tangents
		if has_uv: arrays[Mesh.ARRAY_TEX_UV] = uv
		if has_uv2: arrays[Mesh.ARRAY_TEX_UV2] = uv2
		if has_colors: arrays[Mesh.ARRAY_COLOR] = colors
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return result

func set_scenery_motion(reduced: bool) -> void:
	scenery_reduced = reduced
	if scenery_reveal != null:
		scenery_reveal.set_reduced(reduced)


func set_background_reduced(reduced: bool) -> void:
	if background_reduced == reduced:
		return
	background_reduced = reduced
	if scenery_reveal != null:
		for group: Node3D in scenery_reveal.ready_groups:
			_background_shadows(group, reduced)
	_background_effects_changed()


func _background_effects_changed() -> void:
	pass


func _on_scenery_group_ready(group: Node3D) -> void:
	if background_reduced:
		_background_shadows(group, true)


func _background_shadows(group: Node3D, reduced: bool) -> void:
	if not is_instance_valid(group):
		return
	for instance: GeometryInstance3D in group.find_children("*", "GeometryInstance3D", true, false):
		if reduced:
			if instance.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				if not instance.has_meta("background_shadow_mode"):
					instance.set_meta("background_shadow_mode", instance.cast_shadow)
				if instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					if not instance.has_meta("background_shadow_visibility"):
						instance.set_meta("background_shadow_visibility", instance.visible)
					instance.hide()
				else:
					instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif instance.has_meta("background_shadow_mode"):
			instance.cast_shadow = instance.get_meta("background_shadow_mode")
			instance.remove_meta("background_shadow_mode")
			if instance.has_meta("background_shadow_visibility"):
				instance.visible = instance.get_meta("background_shadow_visibility")
				instance.remove_meta("background_shadow_visibility")

func _scenery_group(at: Vector3, yaw := 0.0) -> Node3D:
	if scenery_reveal == null:
		scenery_reveal = SceneryReveal.new()
		scenery_reveal.name = "SzenerieAufbau"
		scenery_reveal.reduced = scenery_reduced or not staged_build
		scenery_reveal.group_ready.connect(_on_scenery_group_ready)
		add_child(scenery_reveal)
	return scenery_reveal.make_group(at, yaw)

func _finish_scenery_group(group: Node3D) -> void:
	await _merge_static(group, true, staged_build)
	if _can_build() and is_instance_valid(group):
		scenery_reveal.mark_ready(group)


func build_in_steps(kind: int, colors: Stage.Palette, scene: PackedScene) -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	await build(kind, colors, scene)
	staged_build = false


func prepare_playable(colors: Stage.Palette) -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	room_kind = Camera.Event.ORDINARY
	palette = colors
	closed_interior = true
	_floor()
	_build_shell()
	if await _build_checkpoint():
		await _king_hall()
	pending_base_details = _can_build()
	staged_build = false


func finish_playable() -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	await _build_enclosure()
	if await _build_checkpoint():
		await _furnish_stone()
	if not _can_build():
		return
	pending_base_details = false
	staged_build = false


func _can_build() -> bool:
	return is_inside_tree() and (not build_cancelled.is_valid() or not build_cancelled.call())


func _build_checkpoint() -> bool:
	if not _can_build():
		return false
	if staged_build and Time.get_ticks_usec() - build_slice_start >= 6500:
		await get_tree().process_frame
		build_slice_start = Time.get_ticks_usec()
	return await _wait_until_build_available()


func _wait_until_build_available() -> bool:
	while _can_build() and build_available.is_valid() and not build_available.call():
		await get_tree().process_frame
		build_slice_start = Time.get_ticks_usec()
	return _can_build()


func build(kind: int, colors: Stage.Palette, scene: PackedScene) -> void:
	room_kind = kind
	palette = colors
	if scene != null:
		var custom := scene.instantiate()
		add_child(custom)
		if custom is GeometryInstance3D:
			custom_meshes.append(custom)
		for mesh: GeometryInstance3D in custom.find_children("*", "GeometryInstance3D", true, false):
			custom_meshes.append(mesh)
		return
	closed_interior = kind == Camera.Event.ORDINARY
	_floor()
	match room_kind:
		Camera.Event.ORDINARY:
			_build_shell()
			await _king_hall()
			if await _build_checkpoint():
				await _build_enclosure()
		Camera.Event.ROOK_CAPTURE:
			_watch_corridor()
		Camera.Event.PROMOTION:
			_chapel()
		Camera.Event.QUEEN_CAPTURE:
			_side_vault()
		Camera.Event.MATE:
			_throne_room()
	if await _build_checkpoint():
		await _furnish_stone()


func present(strength: float, bright: bool, polish: Polish) -> void:
	if absf(strength - last_strength) > 0.003 or strength <= 0.0 or strength >= 1.0:
		last_strength = strength
		if floor_material != null:
			floor_material.set_shader_parameter("visibility", 1.0 if closed_interior else strength)
		for material in room_materials:
			material.set_shader_parameter("opacity", strength)
		for mesh in custom_meshes:
			mesh.transparency = 1.0 - strength
	var light := polish.arena_floor_light * (1.0 if bright else 0.46)
	if not is_equal_approx(light, last_light):
		last_light = light
		if floor_material != null:
			floor_material.set_shader_parameter("glow", light)
		for material in luminous_materials:
			material.set_shader_parameter("glow", light * 0.72)
	var lantern_energy := polish.stone_lantern_energy * (1.0 if bright else 0.57)
	for lantern in lanterns:
		lantern.light_energy = lantern_energy * float(lantern.get_meta("output", 1.0)) * (1.0 if closed_interior else strength)
	if not is_equal_approx(last_relief, polish.arena_surface_relief):
		last_relief = polish.arena_surface_relief
		if floor_material != null:
			floor_material.set_shader_parameter("relief", last_relief)
		for material in arena_stone:
			material.set_shader_parameter("relief", last_relief)


func orient(_view: Vector3) -> void:
	pass


func set_motion(_reduced: bool, _breeze: float) -> void:
	pass


func illuminate_beam(focus: Vector3, amount: float, age: float, bright: bool, polish: Polish) -> void:
	if beam == null:
		return
	var strength := clampf(amount * polish.arena_beam_strength * (0.32 if bright else 0.10), 0.0, 0.48)
	beam.visible = strength > 0.003
	beam.position.x = focus.x * 0.42 - (0.30 if room_kind == Camera.Event.ROOK_CAPTURE else 0.0)
	beam_material.set_shader_parameter("strength", strength)
	beam_material.set_shader_parameter("age", age)


func _floor() -> void:
	floor_material = ShaderMaterial.new()
	floor_material.shader = FLOOR
	floor_material.set_shader_parameter("room_layout", room_kind)
	var surface := palette.floor_light.darkened(0.33)
	match room_kind:
		Camera.Event.ROOK_CAPTURE:
			surface = Color("#393730")
		Camera.Event.PROMOTION:
			surface = Color("#2d484a")
		Camera.Event.QUEEN_CAPTURE:
			surface = Color("#28373c")
		Camera.Event.MATE:
			surface = Color("#49423b")
	floor_material.set_shader_parameter("surface_tint", surface)
	floor_material.set_shader_parameter("warm_tint", palette.key_color)
	floor_material.set_shader_parameter("cool_tint", palette.fill_color)
	var floor_mesh := PlaneMesh.new()
	# The dressing for a close-up overlays the permanent hall floor and reaches every side of it.
	floor_mesh.size = Vector2.ONE * (HALL_RADIUS * 2.0 + 1.0 if closed_interior else 72.0)
	_shape(self, floor_mesh, floor_material,
		Vector3(0, HALL_FLOOR if closed_interior else SHOT_FLOOR, 0))


func _king_hall() -> void:
	var dais := Node3D.new()
	dais.name = "Schachpodest"
	add_child(dais)
	var foot := _stone(palette.plinth.darkened(0.17))
	var bevel := _stone(palette.plinth.lightened(0.045))
	var brass := _stone(palette.inlay.darkened(0.30), 0.56)
	for tier in range(3):
		var span := 11.84 - tier * 0.54
		var height := HALL_FLOOR + 0.235 + tier * 0.46
		_box(dais, Vector3(span, 0.47, span), foot, Vector3(0, height, 0))
		_box(dais, Vector3(span + 0.09, 0.10, span + 0.09), bevel, Vector3(0, height + 0.20, 0))
	_box(dais, Vector3(10.47, 0.18, 10.47), foot, Vector3(0, -1.60, 0))
	_box(dais, Vector3(10.17, 0.17, 10.17), bevel, Vector3(0, -1.43, 0))
	_box(dais, Vector3(9.92, 0.57, 9.92), foot, Vector3(0, -1.07, 0))
	_box(dais, Vector3(9.96, 0.035, 9.96), brass, Vector3(0, -0.78, 0))
	var rest := _stone(palette.floor_light.darkened(0.10))
	for row: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			var corner := Vector3(side * 6.14, HALL_FLOOR + 0.17, row * 6.14)
			var cap := _box(dais, Vector3(0.60, 0.28, 0.60), rest, corner)
			cap.rotation_degrees.y = 45.0
			_box(dais, Vector3(0.44, 0.06, 0.44), brass, corner + Vector3.UP * 0.17).rotation_degrees.y = 45.0
	_dais_details(dais, foot, rest, brass)
	await _merge_static(dais, true, staged_build)


func _dais_details(dais: Node3D, stone: Material, carved: Material, brass: Material) -> void:
	for direction in range(4):
		var face := Node3D.new()
		face.rotation.y = TAU * direction / 4.0
		dais.add_child(face)
		for side: float in [-1.0, 1.0]:
			var panel := Vector3(side * 2.76, -1.08, 4.971)
			_box(face, Vector3(2.90, 0.251, 0.057), stone, panel)
			_box(face, Vector3(2.79, 0.183, 0.031), carved, panel + Vector3.BACK * 0.031)
			_box(face, Vector3(2.62, 0.019, 0.022), brass, panel + Vector3(0, -0.084, 0.052))
			for pin: float in [-1.26, 1.26]:
				_box(face, Vector3(0.065, 0.065, 0.026), brass, panel + Vector3(pin, 0.012, 0.051)).rotation_degrees.z = 45.0
		var seal := Vector3(0, -1.08, 5.005)
		_box(face, Vector3(0.78, 0.42, 0.12), carved, seal)
		_box(face, Vector3(0.68, 0.34, 0.055), stone, seal + Vector3.BACK * 0.063)
		_box(face, Vector3(0.32, 0.035, 0.035), brass, seal + Vector3(0, -0.076, 0.109))
		for point: float in [-1.0, 0.0, 1.0]:
			var tooth := _box(face, Vector3(0.066, 0.117, 0.030), brass,
				seal + Vector3(point * 0.102, 0.037 - absf(point) * 0.029, 0.108))
			tooth.rotation_degrees.z = 45.0 if point == 0.0 else -point * 21.0


func _furnish_stone() -> void:
	var finish := Node3D.new()
	finish.name = "Steinmetz- und Metallarbeiten"
	finish.hide()
	add_child(finish)
	var shared := room_kind != Camera.Event.ORDINARY
	var basalt := _stone(Color("#313f42"), 0.07, shared)
	var carved := _stone(Color("#637376"), 0.08, shared)
	var brass := _stone(Color("#9a7951"), 0.60, shared)
	var glass := _stone(Color("#ac743d"), 0.10, shared, Color("#f8b96c"))
	var dial := _stone(Color("#465b60"), 0.24, shared)
	match room_kind:
		Camera.Event.ORDINARY:
			for i in range(4):
				if not await _build_checkpoint():
					return
				var yaw := PI * float(i) * 0.5
				var center := Vector3(0, HALL_FLOOR, -8.72)
				var props := _scenery_group(center.rotated(Vector3.UP, yaw), yaw)
				var rail := Node3D.new()
				finish.add_child(rail)
				rail.rotation.y = yaw
				for x: float in [-3.32, 0.0, 3.32]:
					_floor_crown(rail, Vector3(x, HALL_FLOOR + 0.018, -7.17), 0.65, carved, brass)
				for x: float in [-1.66, 1.66]:
					_heraldic_stone(props, Vector3(x, HALL_FLOOR, -8.72) - center, basalt, carved, brass)
				for side: float in [-1, 1]:
					var platform := Vector3(side * 4.77, HALL_FLOOR, -7.56)
					_brazier(props, platform - center, 1.22 if side < 0 else 0.96, basalt, brass, glass)
					_box(props, Vector3(1.48, 0.11, 0.13), brass, platform - center + Vector3(0, 0.035, -0.61))
				await _finish_scenery_group(props)
				if not _can_build():
					return
		Camera.Event.ROOK_CAPTURE:
			for side: float in [-1, 1]:
				_brazier(finish, Vector3(side * 2.45, SHOT_FLOOR, -2.54), 0.85, basalt, brass, glass)
				_box(finish, Vector3(0.10, 0.023, 5.52), brass, Vector3(side * 1.48, SHOT_FLOOR + 0.017, -2.71))
				for i in range(5):
					var panel := Vector3(side * 2.81, 0.62, -1.7 - 0.44 * i)
					_box(finish, Vector3(0.10, 0.07, 0.32), brass, panel)
			_floor_crown(finish, Vector3(0, SHOT_FLOOR + 0.018, -1.70), 0.77, carved, brass)
		Camera.Event.QUEEN_CAPTURE:
			for side: float in [-1, 1]:
				_box(finish, Vector3(0.68, 0.19, 3.36), basalt, Vector3(side * 2.00, 0.12, -2.46))
				for i in range(7):
					var boot := Vector3(side * 1.96, 0.215, -1.03 - 0.39 * i)
					_box(finish, Vector3(0.68, 0.043, 0.19), carved, boot)
				_brazier(finish, Vector3(side * 2.38, SHOT_FLOOR, -3.58), 0.76, basalt, brass, glass)
			for y: float in [0.29, 1.08]:
				_box(finish, Vector3(2.84, 0.074, 0.072), brass, Vector3(0, y, -4.74))
			_floor_crown(finish, Vector3(0.31, SHOT_FLOOR + 0.018, -1.47), 1.02, dial, brass)
		Camera.Event.PROMOTION:
			_floor_crown(finish, Vector3(0, SHOT_FLOOR + 0.018, -0.91), 1.19, dial, brass)
			for side: float in [-1, 1]:
				_brazier(finish, Vector3(side * 1.62, SHOT_FLOOR, -2.18), 0.76, basalt, brass, glass)
				for i in range(4):
					var x := side * (0.62 + i * 0.28)
					_box(finish, Vector3(0.17, 0.030, 0.17), brass,
						Vector3(x, SHOT_FLOOR + 0.020, -2.02)).rotation.y = PI * 0.25
		Camera.Event.MATE:
			for side: float in [-1, 1]:
				_brazier(finish, Vector3(side * 2.30, SHOT_FLOOR, -2.88), 1.07, basalt, brass, glass)
				_floor_crown(finish, Vector3(side * 1.72, SHOT_FLOOR + 0.018, -2.19), 0.71, dial, brass)
	await _merge_static(finish, true, staged_build)
	if _can_build():
		finish.show()


func _floor_crown(parent: Node3D, at: Vector3, size: float, stone: Material, brass: Material) -> void:
	var disk := CylinderMesh.new()
	disk.height = 0.025
	disk.top_radius = size * 0.48
	disk.bottom_radius = size * 0.48
	disk.radial_segments = 8
	_shape(parent, disk, stone, at)
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var along := Vector3(cos(angle), 0, sin(angle))
		var rim := _box(parent, Vector3(0.026, 0.013, size * 0.35), brass, at + along * size * 0.44 + Vector3.UP * 0.021)
		rim.rotation.y = -angle
		var mark := _box(parent, Vector3(size * 0.13, 0.015, size * 0.025), brass, at + along * size * 0.23 + Vector3.UP * 0.020)
		mark.rotation.y = -angle
	_box(parent, Vector3(size * 0.16, 0.022, size * 0.16), brass, at + Vector3.UP * 0.024).rotation.y = PI * 0.25

func _heraldic_stone(parent: Node3D, at: Vector3, stone: Material, carved: Material, brass: Material) -> void:
	var marker := Node3D.new()
	parent.add_child(marker)
	marker.position = at
	_box(marker, Vector3(0.94, 0.16, 0.72), stone, Vector3(0, 0.08, 0))
	_box(marker, Vector3(0.82, 0.095, 0.63), carved, Vector3(0, 0.20, 0))
	_box(marker, Vector3(0.64, 0.07, 0.52), brass, Vector3(0, 0.28, 0))
	_box(marker, Vector3(0.57, 0.60, 0.44), stone, Vector3(0, 0.60, 0))
	_box(marker, Vector3(0.47, 0.49, 0.045), carved, Vector3(0, 0.60, 0.225))
	for side: float in [-1, 1]:
		_box(marker, Vector3(0.035, 0.46, 0.46), carved, Vector3(side*0.285, 0.61, 0))
		_box(marker, Vector3(0.026, 0.33, 0.024), brass, Vector3(side*0.19, 0.61, 0.254))
	# A crown carved into the face of the boundary stone.
	_box(marker, Vector3(0.29, 0.046, 0.029), brass, Vector3(0, 0.48, 0.26))
	for point: float in [-1, 0, 1]:
		var tooth := _box(marker, Vector3(0.069, 0.13, 0.030), brass,
			Vector3(point*0.095, 0.575-absf(point)*0.024, 0.26))
		tooth.rotation.z = PI*0.25 if point == 0 else -point*0.32
	_box(marker, Vector3(0.71, 0.12, 0.56), carved, Vector3(0, 0.92, 0))
	_box(marker, Vector3(0.60, 0.07, 0.49), stone, Vector3(0, 1.01, 0))


func _brazier(parent: Node3D, foot: Vector3, size: float,
		stone: Material, brass: Material, ember: Material) -> void:
	_box(parent, Vector3(0.62, 0.22, 0.62) * size, stone, foot + Vector3.UP * size * 0.11)
	_box(parent, Vector3(0.27, 0.62, 0.27) * size, stone, foot + Vector3.UP * size * 0.44).rotation.y = PI * 0.25
	var cup := CylinderMesh.new()
	cup.top_radius = 0.33 * size
	cup.bottom_radius = 0.17 * size
	cup.height = 0.20 * size
	cup.radial_segments = 9
	_shape(parent, cup, brass, foot + Vector3.UP * 0.81 * size)
	_box(parent, Vector3(0.42, 0.062, 0.42) * size, ember, foot + Vector3.UP * 0.94 * size).rotation.y = PI * 0.25
	for i in range(4):
		var angle := TAU * float(i) / 4.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var pin := _box(parent, Vector3(0.075, 0.20, 0.075) * size, brass,
			foot + (radial * 0.29 + Vector3.UP * 0.95) * size)
		pin.rotation.z = 0.34 * sin(angle)
		var log := _box(parent, Vector3(0.091, 0.062, 0.27) * size, stone,
			foot + (radial * 0.085 + Vector3.UP * 0.962) * size)
		log.rotation.y = angle
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = foot + Vector3.UP * 1.17 * size
	light.light_color = Color("#ffc184")
	light.omni_range = 3.3 * size
	light.omni_attenuation = 1.32
	light.set_meta("output", 0.39 if closed_interior else 0.53)
	lanterns.append(light)


func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Königshalle – Raumhülle"
	add_child(shell)
	var wall := _stone(BACKDROP, 0.0, false)
	wall.set_shader_parameter("ashlar", true)
	var relief := _stone(BACKDROP.lightened(0.075), 0.0, false)
	var breadth := HALL_RADIUS * 2.0 + 1.22
	var rise := HALL_CEILING - HALL_FLOOR + 0.24
	_box(shell, Vector3(breadth, 0.45, breadth), relief, Vector3(0, HALL_CEILING + 0.18, 0))
	for index in range(4):
		var wing := Node3D.new()
		wing.rotation_degrees.y = 90.0 * index
		shell.add_child(wing)
		_box(wing, Vector3(breadth, rise, 0.72), wall, Vector3(0, HALL_FLOOR + rise * 0.5 - 0.10, -HALL_RADIUS - 0.36))
	_merge_static(shell)


func _build_enclosure() -> void:
	var shell := Node3D.new()
	shell.name = "Königshalle – Arkaden"
	shell.hide()
	add_child(shell)
	var arch := _stone(palette.floor_light.lightened(0.15), 0.0, false)
	var relief := _stone(BACKDROP.lightened(0.075), 0.0, false)
	var edge := _stone(palette.inlay.darkened(0.26), 0.46, false)
	var glass := _stone(Color("#8b6543"), 0.0, false, Color("#ffc681"))
	var textile := _woven_cloth(false)
	var breadth := HALL_RADIUS * 2.0 + 1.22
	var depth := -HALL_RADIUS
	for index in range(4):
		if not await _build_checkpoint():
			return
		var wing := Node3D.new()
		wing.rotation_degrees.y = 90.0 * index
		shell.add_child(wing)
		_box(wing, Vector3(breadth, 0.22, 0.47), relief, Vector3(0, HALL_FLOOR + 0.11, depth + 0.13))
		_box(wing, Vector3(breadth, 0.26, 0.68), arch, Vector3(0, HALL_FLOOR + 4.93, depth + 0.23))
		_box(wing, Vector3(breadth, 0.044, 0.72), edge, Vector3(0, HALL_FLOOR + 4.77, depth + 0.25))
		_box(wing, Vector3(breadth, 0.58, 0.48), relief, Vector3(0, HALL_FLOOR + 5.34, depth + 0.10))
		for bay in range(7):
			if not await _build_checkpoint():
				return
			var anchor := Vector3((bay - 3) * 4.02, HALL_FLOOR, depth)
			_build_apse(wing, anchor, arch, relief)
			_box(wing, Vector3(2.84, 0.11, 0.42), relief, anchor + Vector3(0, 0.53, 0.27))
			_box(wing, Vector3(2.63, 0.052, 0.14), edge, anchor + Vector3(0, 0.52, 0.43))
			if bay % 2 == 0:
				_mount_lantern(wing, anchor, edge, glass)
			else:
				_hang_banner(wing, anchor + Vector3(0, 1.77, 0.13), Vector2(1.10, 2.26), textile, edge)
		for pier in range(8):
			var x := (pier - 3.5) * 4.10
			_pillar(wing, Vector3(x, HALL_FLOOR, depth + 0.27), 0.55, 4.91, arch, relief, edge)
			_box(wing, Vector3(0.48, 9.45, 0.40), relief, Vector3(x, HALL_FLOOR + 10.11, depth + 0.12))
		if index < 2:
			for rib: float in [-9.9, 0.0, 9.9]:
				_arch(wing, Vector3(0, 8.95, rib), HALL_RADIUS - 0.18, 0.32, 0.56, 0.43, relief, 33)
	await _merge_static(shell, false, staged_build)
	if _can_build():
		shell.show()


func _build_apse(wing: Node3D, at: Vector3, arch: ShaderMaterial, relief: ShaderMaterial) -> void:
	_arch(wing, at + Vector3(0, 1.98, 0.28), 1.52, 0.32, 0.53, 0.88, arch, 16)
	_arch(wing, at + Vector3(0, 1.99, 0.04), 1.37, 0.15, 0.26, 0.88, relief, 16)
	for side: float in [-1.0, 1.0]:
		_box(wing, Vector3(0.35, 2.00, 0.56), arch, at + Vector3(side * 1.68, 1.00, 0.28))
	_box(wing, Vector3(0.46, 0.31, 0.50), arch, at + Vector3(0, 3.40, 0.32))


func _mount_lantern(wing: Node3D, at: Vector3, metal: ShaderMaterial, glass: ShaderMaterial) -> void:
	_box(wing, Vector3(0.36, 0.88, 0.13), metal, at + Vector3(0, 1.73, 0.13))
	_box(wing, Vector3(0.15, 0.12, 0.53), metal, at + Vector3(0, 1.40, 0.30))
	var housing := CylinderMesh.new()
	housing.top_radius = 0.20
	housing.bottom_radius = 0.15
	housing.height = 0.54
	housing.radial_segments = 8
	_shape(wing, housing, glass, at + Vector3(0, 1.69, 0.55))
	for bar in range(6):
		var angle := TAU * bar / 6.0
		var offset := Vector3(sin(angle), 0, cos(angle)) * 0.176
		_box(wing, Vector3(0.038, 0.54, 0.038), metal, at + Vector3(0, 1.69, 0.55) + offset)
	_box(wing, Vector3(0.42, 0.075, 0.42), metal, at + Vector3(0, 1.43, 0.55))
	_box(wing, Vector3(0.44, 0.11, 0.44), metal, at + Vector3(0, 1.98, 0.55))
	var lantern := OmniLight3D.new()
	lantern.light_color = Color("#ffb371")
	lantern.omni_range = 6.10
	lantern.omni_attenuation = 1.25
	wing.add_child(lantern)
	lantern.position = at + Vector3(0, 1.72, 0.85)
	lanterns.append(lantern)


func _woven_cloth(shared: bool) -> ShaderMaterial:
	var cloth := ShaderMaterial.new()
	cloth.shader = BANNER
	cloth.set_shader_parameter("fabric", Color("#25464a"))
	if shared:
		room_materials.append(cloth)
	return cloth


func _hang_banner(parent: Node3D, at: Vector3, size: Vector2, cloth: ShaderMaterial,
		trim: ShaderMaterial) -> void:
	var panel := QuadMesh.new()
	panel.size = size
	panel.subdivide_width = 16
	panel.subdivide_depth = 8
	_shape(parent, panel, cloth, at)
	_box(parent, Vector3(size.x + 0.18, 0.070, 0.10), trim, at + Vector3(0, size.y * 0.5, 0.0))


func _merge_static(root: Node3D, shadows := false, in_steps := false) -> void:
	const MAX_BATCH_VERTICES := 8000
	var batches: Dictionary = {}
	# Read each distinct source only once. Procedural arches carry their original CPU arrays.
	var source_arrays: Dictionary[Mesh, Array] = {}
	var root_inverse := root.global_transform.affine_inverse()
	var frame_start := Time.get_ticks_usec()
	for shape: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if in_steps and Time.get_ticks_usec() - frame_start >= 9000:
			await get_tree().process_frame
			if not await _wait_until_build_available():
				return
			frame_start = Time.get_ticks_usec()
		if not is_instance_valid(shape) or shape.mesh == null or shape.get_child_count() > 0:
			continue
		if not _visible_within(shape, root):
			continue
		if shape.material_overlay != null or shape.transparency != 0.0:
			continue
		var source := shape.mesh
		if not source_arrays.has(source):
			var surfaces: Array = []
			for surface_index in range(source.get_surface_count()):
				if source is ArrayMesh and source.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
					surfaces.clear()
					break
				var arrays: Array = shape.get_meta("static_cpu_arrays") if surface_index == 0 and shape.has_meta("static_cpu_arrays") else source.surface_get_arrays(surface_index)
				if not _static_surface_supported(arrays):
					surfaces.clear()
					break
				surfaces.append(arrays)
			source_arrays[source] = surfaces
		var source_surfaces: Array = source_arrays[source]
		if source_surfaces.is_empty():
			continue
		var transform := root_inverse * shape.global_transform
		var shadow_mode := shape.cast_shadow
		if shadows and shadow_mode == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow_mode = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for surface_index in range(source_surfaces.size()):
			var arrays: Array = source_surfaces[surface_index]
			var material := shape.get_active_material(surface_index)
			var key := [material, shadow_mode, shape.layers]
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			if in_steps and batches.has(key) and batches[key].vertices.size() + count > MAX_BATCH_VERTICES:
				_commit_batch(root, batches[key], key)
				batches.erase(key)
			if not batches.has(key):
				batches[key] = StaticSurfaceBatch.new()
			batches[key].append_surface(arrays, transform)
		shape.free()
	for key in batches:
		_commit_batch(root, batches[key], key)
		if in_steps and Time.get_ticks_usec() - frame_start >= 9000:
			await get_tree().process_frame
			if not await _wait_until_build_available():
				return
			frame_start = Time.get_ticks_usec()


func _visible_within(shape: Node3D, root: Node3D) -> bool:
	var current: Node = shape
	while current != null and current != root:
		if current is Node3D and not current.visible:
			return false
		current = current.get_parent()
	return true


func _static_surface_supported(arrays: Array) -> bool:
	if arrays.size() != Mesh.ARRAY_MAX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return false
	# Leave skinned and custom vertex formats intact as separate instances.
	for channel in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_INDEX):
		if arrays[channel] != null:
			return false
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: Variant = arrays[Mesh.ARRAY_INDEX]
	var count: int = indices.size() if indices is PackedInt32Array and not indices.is_empty() else vertices.size()
	return not vertices.is_empty() and count % 3 == 0


func _commit_batch(root: Node3D, batch: StaticSurfaceBatch, key: Array) -> void:
	var merged := _shape(root, batch.to_mesh(), key[0], Vector3.ZERO)
	merged.cast_shadow = key[1]
	merged.layers = key[2]


func _watch_corridor() -> void:
	var wall := _masonry(Color("#353630"), 0.35)
	var pillar := _carved_stone(Color("#6b6353"))
	var trim := _hall_brass()
	_box(self, Vector3(11.5, 6.2, 0.52), wall, Vector3(0, 3.03, -7.3))
	_box(self, Vector3(3.35, 3.2, 0.24), _stone(Color("#182327")), Vector3(0, 1.60, -7.0))
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(0.56, 5.9, 8.0), wall, Vector3(side * 3.55, 2.95, -4.6))
		for row in range(3):
			var z := -1.25 - row * 2.32
			_pillar(self, Vector3(side * (1.77 + row * 0.26), 0.01, z),
				0.82, 4.5, pillar, wall, trim)
	_box(self, Vector3(5.5, 0.43, 0.60), pillar, Vector3(0, 2.64, -3.76))
	_box(self, Vector3(6.6, 0.50, 0.56), pillar, Vector3(0, 2.85, -6.05))
	_make_beam(Vector2(1.45, 3.62), Color("#ffcf90"), -0.83, 2.10, -13.0)


func _side_vault() -> void:
	var wall := _masonry(Color("#202e35"), 0.53)
	var cut := _carved_stone(Color("#526468"))
	var iron := _stone(Color("#293236"), 0.56)
	var bronze := _hall_brass()
	_box(self, Vector3(12.0, 5.7, 0.47), wall, Vector3(0, 2.83, -5.60))
	for row in range(3):
		var z := -2.04 - row * 1.52
		var span := 1.56 + row * 0.27
		_arch(self, Vector3(0, 0.85, z), span, 0.27, 0.32, 0.66, cut, 15)
		for side: float in [-1.0, 1.0]:
			_pillar(self, Vector3(side * (span + 0.14), 0.0, z), 0.53, 0.96, cut, wall, bronze)
			_box(self, Vector3(0.31, 0.86, 1.52), wall, Vector3(side * (span + 0.46), 0.44, z - 0.78))
	for index in range(9):
		var x := (index - 4.0) * 0.32
		_box(self, Vector3(0.086, 1.54, 0.085), iron, Vector3(x, 0.81, -4.83))
	_box(self, Vector3(2.94, 0.12, 0.12), bronze, Vector3(0, 0.75, -4.80))
	var fill := _stone(Color("#284850"), 0.0, true, Color("#699b9e"))
	_box(self, Vector3(2.67, 1.10, 0.03), fill, Vector3(0, 0.78, -5.34))


func _chapel() -> void:
	var wall := _masonry(Color("#233b40"), 0.66)
	var cut := _carved_stone(Color("#68736d"))
	var trim := _hall_brass()
	var glass := _stone(Color("#386b67"), 0.32, true, Color("#a5c4a4"))
	var deep_glass := _stone(Color("#264f56"), 0.13, true, Color("#598592"))
	glass.set_shader_parameter("patterned_glass", true)
	deep_glass.set_shader_parameter("patterned_glass", true)
	var chapel := Node3D.new()
	chapel.position = Vector3(-0.49, 0, 1.86)
	add_child(chapel)
	_box(chapel, Vector3(12.4, 7.6, 0.48), wall, Vector3(0, 3.78, -5.92))
	_arch(chapel, Vector3(0, 1.23, -5.49), 1.30, 0.19, 0.30, 1.10, cut)
	for direction: float in [-1.0, 1.0]:
		_pillar(chapel, Vector3(direction * 1.38, 0.01, -5.48), 0.38, 1.30, cut, wall, trim)
		_pillar(self, Vector3(direction * 2.55, 0.01, -2.45), 0.52, 3.68, cut, wall, trim)
		_box(chapel, Vector3(0.60, 1.05, 0.045), deep_glass, Vector3(direction * 0.61, 0.97, -5.68))
		_box(chapel, Vector3(0.053, 1.07, 0.075), trim, Vector3(direction * 0.32, 0.97, -5.57))
	_box(chapel, Vector3(0.58, 1.37, 0.047), glass, Vector3(0, 1.06, -5.63))
	var halo := _box(chapel, Vector3(0.59, 0.59, 0.075), glass, Vector3(0, 1.89, -5.58))
	halo.rotation_degrees.z = 45.0
	_box(chapel, Vector3(2.05, 0.07, 0.075), trim, Vector3(0, 0.82, -5.52))
	_make_beam(Vector2(2.74, 4.0), Color("#e0deae"), -0.71, 2.08)


func _throne_room() -> void:
	var wall := _masonry(Color("#37362f"), 0.61)
	var ivory := _carved_stone(Color("#7d725b"))
	var bronze := _hall_brass()
	var throne := _stone(Color("#38322b"), 0.20)
	var fabric := _stone(Color("#294042"))
	var textile := _woven_cloth(true)
	var uplight := _stone(Color("#725536"), 0.18, true, Color("#d9a06b"))
	_box(self, Vector3(15.0, 7.3, 0.5), wall, Vector3(0, 3.63, -6.15))
	_arch(self, Vector3(0, 1.92, -5.64), 1.96, 0.27, 0.36, 1.0, ivory, 15)
	for side: float in [-1.0, 1.0]:
		_pillar(self, Vector3(side * 2.11, 0.02, -5.59), 0.56, 1.99, ivory, wall, bronze)
		_pillar(self, Vector3(side * 3.24, 0.02, -3.33), 0.71, 4.98, ivory, wall, bronze)
		var banner_x := side * 2.79
		_hang_banner(self, Vector3(banner_x, 1.97, -5.67), Vector2(0.68, 2.39), textile, bronze)
		_box(self, Vector3(0.30, 0.18, 0.29), wall, Vector3(banner_x, 0.09, -5.40))
		_box(self, Vector3(0.21, 0.10, 0.18), uplight, Vector3(banner_x, 0.21, -5.40))
	var dais := Node3D.new()
	dais.position = Vector3(-2.01, 0.0, 0.98)
	add_child(dais)
	for step in range(3):
		_box(dais, Vector3(3.34 - step * 0.42, 0.19, 1.86 - step * 0.21),
			ivory if step == 2 else wall, Vector3(0, 0.106 + step * 0.15, -4.73 - step * 0.07))
	_box(dais, Vector3(1.26, 0.42, 0.72), throne, Vector3(0, 0.73, -4.89))
	_box(dais, Vector3(1.21, 1.44, 0.29), throne, Vector3(0, 1.38, -5.12))
	_box(dais, Vector3(0.89, 0.93, 0.045), fabric, Vector3(0, 1.37, -4.95))
	_box(dais, Vector3(1.31, 0.115, 0.31), bronze, Vector3(0, 2.13, -5.09))
	_box(dais, Vector3(0.30, 0.30, 0.20), bronze, Vector3(0, 2.28, -5.10)).rotation_degrees.z = 45.0
	for side: float in [-1.0, 1.0]:
		_box(dais, Vector3(0.18, 1.48, 0.34), ivory, Vector3(side * 0.58, 1.42, -5.12))
		_box(dais, Vector3(0.22, 0.12, 0.66), bronze, Vector3(side * 0.55, 1.10, -4.78))
		_box(dais, Vector3(0.17, 0.34, 0.16), ivory, Vector3(side * 0.55, 0.91, -4.49))


func _masonry(tint: Color, variation: float) -> ShaderMaterial:
	var result := _stone(BACKDROP.lerp(tint, variation))
	result.set_shader_parameter("ashlar", true)
	return result


func _carved_stone(tint: Color) -> ShaderMaterial:
	return _stone(palette.floor_light.lightened(0.15).lerp(tint, 0.42))


func _hall_brass() -> ShaderMaterial:
	return _stone(palette.inlay.darkened(0.26), 0.46)


func _make_beam(size: Vector2, color: Color, z: float, y: float, angle := 0.0) -> void:
	beam_material = ShaderMaterial.new()
	beam_material.shader = SHAFT
	beam_material.set_shader_parameter("tint", color)
	var card := QuadMesh.new()
	card.size = size
	beam = _shape(self, card, beam_material, Vector3(0, y, z))
	beam.rotation_degrees.z = angle
	beam.hide()


func _pillar(parent: Node3D, at: Vector3, width: float, height: float,
		stone: Material, base: Material, trim: Material) -> void:
	_box(parent, Vector3(width * 1.37, 0.16, width * 1.37), base, at + Vector3.UP * 0.08)
	_box(parent, Vector3(width * 1.12, 0.115, width * 1.12), trim, at + Vector3.UP * 0.21)
	_box(parent, Vector3(width * 1.23, 0.040, width * 1.23), stone, at + Vector3.UP * 0.155)
	_box(parent, Vector3(width * 1.09, 0.082, width * 1.09), base, at + Vector3.UP * 0.288)
	var shaft := _box(parent, Vector3(width, height - 0.40, width), stone, at + Vector3.UP * (height * 0.5 + 0.06))
	if room_kind != Camera.Event.ORDINARY:
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_box(parent, Vector3(width * 1.22, 0.18, width * 1.22), stone, at + Vector3.UP * (height - 0.09))


func _arch(parent: Node3D, at: Vector3, radius: float, thickness: float, depth: float,
		rise: float, material: ShaderMaterial, pieces := 13) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for index in range(pieces):
		var low := PI * (float(index) + 0.035) / pieces
		var high := PI * (float(index) + 0.965) / pieces
		var inner_low := _arc_point(low, radius, rise)
		var inner_high := _arc_point(high, radius, rise)
		var outer_low := _arc_point(low, radius + thickness, rise)
		var outer_high := _arc_point(high, radius + thickness, rise)
		var face := PackedVector2Array([inner_low, outer_low, outer_high, inner_high])
		var f: Array[Vector3] = []
		var b: Array[Vector3] = []
		for vertex in face:
			f.append(Vector3(vertex.x, vertex.y, depth * 0.5))
			b.append(Vector3(vertex.x, vertex.y, -depth * 0.5))
		_quad(mesh, f[3], f[2], f[1], f[0])
		_quad(mesh, b[0], b[1], b[2], b[3])
		for corner in range(4):
			var next := (corner + 1) % 4
			_quad(mesh, f[corner], f[next], b[next], b[corner])
	mesh.generate_normals()
	var arrays := mesh.commit_to_arrays()
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var arch := _shape(parent, result, material, at)
	arch.set_meta("static_cpu_arrays", arrays)


func _arc_point(angle: float, radius: float, rise: float) -> Vector2:
	return Vector2(cos(angle) * radius, sin(angle) * rise * radius)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex in [a, b, c, a, c, d]:
		tool.add_vertex(vertex)


func _stone(color: Color, metallic := 0.0, shared := true, radiant := Color.TRANSPARENT) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter("stone_color", color)
	material.set_shader_parameter("metallic", metallic)
	material.set_shader_parameter("opacity", 1.0)
	material.set_shader_parameter("radiant", radiant)
	arena_stone.append(material)
	if shared:
		room_materials.append(material)
	if radiant.a > 0.0:
		luminous_materials.append(material)
	return material


func _box(parent: Node3D, size: Vector3, material: Material, point: Vector3) -> MeshInstance3D:
	if not blocks.has(size):
		var narrowest := minf(size.x, minf(size.y, size.z))
		if narrowest >= 0.105:
			var arrays := _beveled_box_arrays(size, minf(0.055, narrowest * 0.17))
			var box := ArrayMesh.new()
			box.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			blocks[size] = box
			block_arrays[size] = arrays
		else:
			var box := BoxMesh.new()
			box.size = size
			blocks[size] = box
	var shape := _shape(parent, blocks[size], material, point)
	if block_arrays.has(size):
		shape.set_meta("static_cpu_arrays", block_arrays[size])
	return shape


func _beveled_box_arrays(size: Vector3, requested_bevel: float) -> Array:
	# Same outlines and triangles as Stage.beveled_box, kept on the CPU for batching.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var bevel := minf(half.y * 0.91, requested_bevel)
	var rings: Array[PackedVector3Array] = [
		Stage._box_outline(half.x - bevel, -half.y, half.z - bevel, bevel * 0.8),
		Stage._box_outline(half.x, -half.y + bevel, half.z, requested_bevel * 1.35),
		Stage._box_outline(half.x, half.y - bevel, half.z, requested_bevel * 1.35),
		Stage._box_outline(half.x - bevel, half.y, half.z - bevel, bevel * 0.8),
	]
	for layer in range(rings.size() - 1):
		for index in range(8):
			var following := (index + 1) % 8
			var first := rings[layer][index]
			var next := rings[layer][following]
			var upper := rings[layer + 1][index]
			var upper_next := rings[layer + 1][following]
			var normal := Vector3(first.x + next.x, 0, first.z + next.z)
			Stage._triangle(mesh, first, next, upper, normal)
			Stage._triangle(mesh, next, upper_next, upper, normal)
	for layer: int in [0, 3]:
		var normal := Vector3.UP if layer == 3 else Vector3.DOWN
		var center := Vector3(0, rings[layer][0].y, 0)
		for index in range(8):
			Stage._triangle(mesh, center, rings[layer][index], rings[layer][(index + 1) % 8], normal)
	return mesh.commit_to_arrays()


func _shape(parent: Node3D, mesh: Mesh, material: Material, point: Vector3) -> MeshInstance3D:
	var shape := Stage.shape(parent, mesh, material, point)
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shape
