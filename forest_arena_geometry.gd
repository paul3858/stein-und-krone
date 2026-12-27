extends "res://stone_arena_geometry.gd"

const Forest = preload("res://forest_meshes.gd")
const EARTH = preload("res://forest_ground.gdshader")
const HAZE = preload("res://cinematic_mist.gdshader")
const END_GRAIN = preload("res://forest_end_grain.gdshader")
const CONTACT = preload("res://forest_contact.gdshader")
const TRUNK_POINTS := [Vector3(0, -0.035, 0), Vector3(0.04, 0.09, 0.0), Vector3(-0.16, 0.32, 0.09),
	Vector3(0.12, 0.68, 0.23), Vector3(0.65, 1.0, 0.28)]
const TRUNK_RADII := [1.32, 0.92, 0.72, 0.49, 0.06]

var woods: Array[ShaderMaterial] = []
var stems: Array[ShaderMaterial] = []
var bark: ShaderMaterial
var moss: ShaderMaterial
var ferns: ShaderMaterial
var gold: ShaderMaterial
var leaf_mesh: ArrayMesh
var detailed_leaf: ArrayMesh
var fern_mesh: ArrayMesh
var fog: ShaderMaterial
var daylight: Node3D
var daylight_material: ShaderMaterial
var random := RandomNumberGenerator.new()
var leaf_groups: Array[ShaderMaterial] = []
var contact_poses: Array[Transform3D] = []
var crown_mesh: ArrayMesh
var grass_mesh: ArrayMesh
var grass_material: ShaderMaterial
var sun_crowns: Array[Transform3D] = []
var last_view := Vector3.ZERO
var water_motion := true
var compatibility_vault := false
var vault_fill := -1.0


func prepare_playable(colors: Stage.Palette) -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	_prepare_forest(Camera.Event.ORDINARY, colors)
	if await _build_checkpoint():
		_glade_pedestal()
	pending_base_details = _can_build()
	staged_build = false


func finish_playable() -> void:
	staged_build = true
	build_slice_start = Time.get_ticks_usec()
	if await _build_checkpoint():
		await _glade()
	if await _build_checkpoint():
		await _forest_accents()
	if _can_build():
		_finish_contacts()
		pending_base_details = false
	staged_build = false


func build(kind: int, colors: Stage.Palette, scene: PackedScene) -> void:
	if scene != null:
		super.build(kind, colors, scene)
		return
	_prepare_forest(kind, colors)
	if not await _build_checkpoint():
		return
	match kind:
		Camera.Event.ORDINARY:
			_glade_pedestal()
			await _glade()
		Camera.Event.QUEEN_CAPTURE:
			_root_vault()
		Camera.Event.ROOK_CAPTURE:
			_old_stump()
		Camera.Event.PROMOTION:
			_spring_pool()
		Camera.Event.MATE:
			_old_oak()
	if not await _build_checkpoint():
		return
	await _forest_accents()
	if _can_build():
		_finish_contacts()


func _prepare_forest(kind: int, colors: Stage.Palette) -> void:
	room_kind = kind
	palette = colors
	random.seed = 1983 + kind * 127
	leaf_mesh = Forest.leaf()
	detailed_leaf = Forest.broadleaf()
	fern_mesh = Forest.frond(leaf_mesh)
	grass_mesh = Forest.grass_tuft()
	grass_material = _leaves(Color("#5d7338"))
	leaf_groups.append(grass_material)
	bark = _wood(Color("#503721"), 14.0, 0.76)
	bark.set_shader_parameter("moss_cover", 0.81)
	bark.set_shader_parameter("moss_floor", FLOOR_LEVEL if kind == Camera.Event.ORDINARY else SHOT_FLOOR)
	moss = Stage.stone(Color("#56694a"), 19.0, 0.82, 0.018)
	woods.append(moss)
	ferns = _leaves(Color("#547640"))
	gold = _leaves(Color("#b98b42"))
	floor_material = ShaderMaterial.new()
	floor_material.shader = EARTH
	floor_material.set_shader_parameter("room", kind)
	compatibility_vault = kind == Camera.Event.QUEEN_CAPTURE and RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var ground := PlaneMesh.new()
	ground.size = Vector2(68, 68) if kind == Camera.Event.ORDINARY else Vector2(76, 76)
	var elevation := FLOOR_LEVEL if kind == Camera.Event.ORDINARY else Stage.BOARD_TOP + 0.008
	_shape(self, ground, floor_material, Vector3(0, elevation, 0))


func _finish_contacts() -> void:
	if not contact_poses.is_empty():
		var shade := ShaderMaterial.new()
		shade.shader = CONTACT
		woods.append(shade)
		var patch := PlaneMesh.new()
		patch.size = Vector2(2.0, 2.0)
		_batch_plants(self, patch, shade, contact_poses)


func present(strength: float, bright: bool, polish: Polish) -> void:
	var strength_changed := not is_equal_approx(last_strength, strength)
	super.present(strength, bright, polish)
	if compatibility_vault and not is_equal_approx(vault_fill, polish.forest_compatibility_vault_fill):
		vault_fill = polish.forest_compatibility_vault_fill
		floor_material.set_shader_parameter("vault_floor_fill", vault_fill)
	if strength_changed:
		for material in woods + stems:
			material.set_shader_parameter("scene_visibility", strength)
	if fog != null:
		fog.set_shader_parameter("opacity", strength * polish.hall_mist * (0.22 if bright else 0.09))
	if daylight_material != null:
		daylight_material.set_shader_parameter("strength", strength * polish.arena_beam_strength * (0.10 if bright else 0.036))


func orient(view: Vector3) -> void:
	var horizontal_view := Vector3(view.x, 0.0, view.z).normalized()
	last_view = horizontal_view
	for index in range(wings.size()):
		var wing := wings[index]
		if index >= wing_materials.size():
			continue
		var facing := (wing.transform.basis * Vector3.FORWARD).dot(horizontal_view)
		var amount := last_strength * (1.0 - smoothstep(0.0, 0.10, facing))
		wing.visible = amount > 0.006
		if wing.visible:
			for material: ShaderMaterial in wing_materials[index]:
				material.set_shader_parameter("scene_visibility", amount)


func set_motion(reduced: bool, breeze: float) -> void:
	water_motion = not reduced
	if room_kind == Camera.Event.PROMOTION and not water_motion and floor_material != null:
		floor_material.set_shader_parameter("water_age", 0.0)
	for material in leaf_groups:
		material.set_shader_parameter("breeze", 0.0 if reduced else breeze)


func illuminate_beam(focus: Vector3, amount: float, age: float, bright: bool, polish: Polish) -> void:
	super.illuminate_beam(focus, amount, age, bright, polish)
	if room_kind == Camera.Event.PROMOTION and water_motion and floor_material != null:
		floor_material.set_shader_parameter("water_age", age * 2.4)


func _glade_pedestal() -> void:
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 5.29
	pedestal.bottom_radius = 5.57
	pedestal.height = 0.99
	pedestal.radial_segments = 24
	_shape(self, pedestal, bark, Vector3(0, -1.23, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _glade() -> void:
	var ground_group := _scenery_group(Vector3.UP * FLOOR_LEVEL)
	var ground_space := Node3D.new()
	ground_space.position = Vector3.DOWN * FLOOR_LEVEL
	ground_group.add_child(ground_space)
	_rocks(ground_space, 36, 5.61, 8.74, FLOOR_LEVEL, 0.33)
	var ground_ferns := _glade_ferns()
	var tree := _clearing_trunk(true)
	if not await _build_checkpoint():
		return
	var sapling := _clearing_trunk(false)
	var foliage := _clearing_foliage(28, detailed_leaf)
	var distance_leaves := _clearing_foliage(20)
	if not await _build_checkpoint():
		return
	var near_rows: Array[Array] = []
	var far_rows: Array[Array] = []
	var all_trunks: Array[Transform3D] = []
	var wing_groups: Array[Node3D] = []
	for quadrant in range(4):
		var group := _scenery_group(Vector3.UP * FLOOR_LEVEL)
		wing_groups.append(group)
		var wing := Node3D.new()
		wing.name = "Waldrand%d" % (quadrant + 1)
		wing.position = Vector3.DOWN * FLOOR_LEVEL
		wing.rotation_degrees.y = quadrant * 90.0
		group.add_child(wing)
		wings.append(wing)
		var nearby: Array[Transform3D] = []
		var distant: Array[Transform3D] = []
		for index in range(5):
			var radius := random.randf_range(0.53, 0.86)
			var x := -6.54 + index * 3.27 + random.randf_range(-0.61, 0.61)
			nearby.append(_plant_pose(x, random.randf_range(-9.68, -8.75), 0.0,
				Vector3(radius, random.randf_range(7.7, 11.5), radius)))
		for row in range(2):
			for index in range(10):
				var radius := random.randf_range(0.23, 0.47)
				var x := -8.70 + index * 1.96 + random.randf_range(-0.62, 0.62) + row * 0.70
				var z := -11.12 - row * 3.03 + random.randf_range(-1.23, 0.29)
				distant.append(_plant_pose(x, z, 0.0, Vector3(radius, random.randf_range(6.7, 12.0), radius)))
		for pose in nearby:
			all_trunks.append(_wing_space(wing) * pose)
		for pose in distant:
			all_trunks.append(_wing_space(wing) * pose)
		near_rows.append(nearby)
		far_rows.append(distant)
	# Keep shadow silhouettes with their quadrant as it appears.
	var shadow_material := StandardMaterial3D.new()
	shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for quadrant in range(wings.size()):
		if not await _build_checkpoint():
			return
		var crown_start := sun_crowns.size()
		_grow_clearing_edge(wings[quadrant], near_rows[quadrant], far_rows[quadrant], all_trunks,
			tree, sapling, foliage, distance_leaves)
		var trunks: Array[Transform3D] = []
		for pose: Transform3D in near_rows[quadrant]:
			trunks.append(_wing_space(wings[quadrant]) * pose)
		var crowns := sun_crowns.slice(crown_start)
		_batch_plants(wing_groups[quadrant], tree, shadow_material, _floor_relative(trunks)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_batch_plants(wing_groups[quadrant], distance_leaves, shadow_material, _floor_relative(crowns)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		# The camera may have stopped moving before this quadrant was loaded.
		if not last_view.is_zero_approx():
			orient(last_view)
		scenery_reveal.mark_ready(wing_groups[quadrant])
	if not await _build_checkpoint():
		return
	var clear_ferns: Array[Transform3D] = []
	for fern in ground_ferns:
		if _clear_of_trunks(fern, fern_mesh, all_trunks):
			clear_ferns.append(fern)
	_batch_plants(ground_space, fern_mesh, ferns, clear_ferns).name = "Farne am Podest"
	if not await _build_checkpoint():
		return
	var root_beds := _pedestal_roots(all_trunks, ground_space)
	if not await _build_checkpoint():
		return
	for quadrant in range(wings.size()):
		for index: int in [0, 3]:
			var tree_pose: Transform3D = near_rows[quadrant][index]
			var edge := -0.61 if index == 0 else 0.69
			var foot := tree_pose.origin + Vector3(edge, 0.0, 1.36 + tree_pose.basis.x.length() * 0.65)
			root_beds.append(_wing_space(wings[quadrant]) * foot)
	_floor_detail(root_beds, FLOOR_LEVEL, 1.0, all_trunks, ground_space)
	scenery_reveal.mark_ready(ground_group)
	var fog_plane := PlaneMesh.new()
	fog_plane.size = Vector2(29, 29)
	fog = ShaderMaterial.new()
	fog.shader = HAZE
	_shape(self, fog_plane, fog, Vector3(0, -1.36, 0))
	daylight = Node3D.new()
	add_child(daylight)
	daylight_material = ShaderMaterial.new()
	daylight_material.shader = SHAFT
	daylight_material.set_shader_parameter("tint", Color("#f0c482"))
	var sunward := Vector3(-0.379, 0.777, 0.502).normalized()
	var side := sunward.cross(Vector3.FORWARD).normalized()
	var shaft_basis := Basis(side, sunward, side.cross(sunward))
	for patch: Vector2 in [Vector2(-9.23, 2.93), Vector2(7.70, -7.62)]:
		var card := QuadMesh.new()
		card.size = Vector2(1.52, 8.6)
		var center := Vector3(patch.x, FLOOR_LEVEL, patch.y) + sunward * 4.65
		for crossing in range(2):
			var ray := _shape(daylight, card, daylight_material, center)
			ray.basis = shaft_basis.rotated(sunward, crossing * PI * 0.5)


func _wing_space(wing: Node3D) -> Transform3D:
	return Transform3D(wing.basis, Vector3.ZERO)


func _floor_relative(poses: Array[Transform3D]) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for pose in poses:
		var relative := pose
		relative.origin.y -= FLOOR_LEVEL
		result.append(relative)
	return result


func _pedestal_roots(trunks: Array[Transform3D], parent: Node3D) -> Array[Vector3]:
	var roots := SurfaceTool.new()
	roots.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meadow: Array[Transform3D] = []
	var beds: Array[Vector3] = []
	var ground := Vector3.UP * FLOOR_LEVEL
	for index in range(10):
		var angle := TAU * (index + random.randf_range(-0.28, 0.28)) / 10.0
		var reach := Vector3(sin(angle), 0.0, cos(angle))
		var side := reach.cross(Vector3.UP)
		var curve := side * random.randf_range(-0.70, 0.70)
		var size := random.randf_range(0.79, 1.22)
		var shoulder := ground + reach * 5.42 + curve * 0.52 + Vector3.UP * 0.39
		var knee := ground + reach * 6.06 + curve + Vector3.UP * 0.17
		var low := ground + reach * 6.68 + curve * 0.76 + Vector3.UP * 0.065
		var tip := ground + reach * random.randf_range(7.10, 7.68) + curve * 0.34 - Vector3.UP * 0.065
		var root := Forest.branch([ground + reach * 4.91 + Vector3.UP * 0.72, shoulder,
			shoulder.lerp(knee, 0.52) + curve * 0.13, knee, low,
			low.lerp(tip, 0.62) + side * 0.17, tip],
			[0.31 * size, 0.28 * size, 0.25 * size, 0.20 * size, 0.11 * size, 0.056, 0.008], 12, 0.3 + index * 0.57)
		roots.append_from(root, 0, Transform3D.IDENTITY)
		for fork in range(2 if index % 3 != 1 else 1):
			var sign_of_bend := -1.0 if (index + fork) % 2 == 0 else 1.0
			var join := knee.lerp(low, fork * 0.68)
			var wing := side * sign_of_bend
			var split := Forest.branch([join - reach * 0.16, join + reach * 0.26 + wing * 0.24 - Vector3.UP * 0.035,
				join + reach * 0.58 + wing * 0.46 - Vector3.UP * 0.11,
				Vector3(join.x, FLOOR_LEVEL - 0.036, join.z) + reach * (0.95 - fork * 0.27) + wing * 0.70],
				[0.119 - 0.04 * fork, 0.086 - 0.037 * fork, 0.038, 0.006], 8, 1.0 + index * 0.4)
			roots.append_from(split, 0, Transform3D.IDENTITY)
		var seat := knee.lerp(low, 0.44)
		_contact(Vector3(seat.x, FLOOR_LEVEL + 0.014, seat.z), 0.36 * size, 0.95, angle)
		beds.append(Vector3(low.x, FLOOR_LEVEL, low.z) + side * (0.28 if index % 2 == 0 else -0.28))
		for tuft in range(4):
			var point := ground + reach * random.randf_range(6.45, 8.04) + side * random.randf_range(-1.15, 1.15)
			var blade := _plant_pose(point.x, point.z, 0.020, Vector3.ONE * random.randf_range(0.52, 0.94),
				random.randf_range(-0.12, 0.17))
			if _clear_of_trunks(blade, grass_mesh, trunks):
				meadow.append(blade)
	_shape(parent, roots.commit(), bark, Vector3.ZERO).name = "Verzweigte Podestwurzeln"
	_batch_plants(parent, grass_mesh, grass_material, meadow).name = "Gräser am Podest"
	return beds


func _grow_clearing_edge(wing: Node3D, old_growth: Array[Transform3D], younger_growth: Array[Transform3D],
		all_trunks: Array[Transform3D], trunk_mesh: Mesh, sapling: Mesh, foliage: Mesh, distance_leaves: Mesh) -> void:
	var trunk := Forest.wood(Color("#58432d"), 19.0, 0.88)
	trunk.set_shader_parameter("bark_texture", 0.61)
	trunk.set_shader_parameter("moss_cover", 0.66)
	trunk.set_shader_parameter("moss_floor", FLOOR_LEVEL)
	var deep_trunk := Forest.wood(Color("#3a3827"), 12.0, 0.93)
	var shade := Forest.foliage(Color("#2b4534"))
	var sunlit := Forest.foliage(Color("#425a36"))
	leaf_groups.append(sunlit)
	var bracken := Forest.foliage(Color("#496443"))
	wing_materials.append([trunk, deep_trunk, shade, sunlit, bracken])
	var undergrowth: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var bright_leaves: Array[Transform3D] = []
	var fronds: Array[Transform3D] = []
	for tree in old_growth:
		for limb in range(5):
			var branch_tip := _clearing_limb_tip(limb) * Vector3(1.0, 0.11, 1.0)
			var tip := tree * branch_tip
			if tip.z > -7.28:
				continue
			var size := random.randf_range(0.72, 1.13)
			var canopy := _plant_pose(tip.x, tip.z, tip.y - FLOOR_LEVEL + 0.19, Vector3(0.83, 0.81, 0.77) * size)
			if _clear_of_trunks(_wing_space(wing) * canopy, foliage, all_trunks):
				crowns.append(canopy)
	for index in range(younger_growth.size() - 1):
		var here := younger_growth[index].origin
		var next := younger_growth[index + 1].origin
		if absf(here.x - next.x) > 3.0:
			continue
		var gap := here.lerp(next, 0.52)
		for tier in range(2):
			var size := random.randf_range(0.66, 1.08)
			var patch := _plant_pose(gap.x, gap.z - 0.43 * tier, 0.53 + 1.21 * tier, Vector3(0.96, 0.73, 1.04) * size)
			if _clear_of_trunks(_wing_space(wing) * patch, distance_leaves, all_trunks):
				undergrowth.append(patch)
	for index in range(old_growth.size() - 1):
		var gap := old_growth[index].origin.lerp(old_growth[index + 1].origin, 0.5)
		var offset := -0.15 if index % 2 == 0 else 0.58
		var patch := _plant_pose(gap.x, gap.z + offset, 0.60, Vector3(0.72, 0.79, 0.61))
		if _clear_of_trunks(_wing_space(wing) * patch, foliage, all_trunks):
			bright_leaves.append(patch)
		for frond in range(7 if index % 2 == 0 else 4):
			var size := Vector3.ONE * random.randf_range(0.64, 1.03)
			var fern := _plant_pose(gap.x + random.randf_range(-0.81, 0.81), gap.z + random.randf_range(0.45, 1.16),
				0.022, size, random.randf_range(0.21, 0.78))
			if _clear_of_trunks(_wing_space(wing) * fern, fern_mesh, all_trunks):
				fronds.append(fern)
	_batch_plants(wing, trunk_mesh, trunk, old_growth).name = "Alte Stämme"
	_batch_plants(wing, sapling, deep_trunk, younger_growth).name = "Hintere Stämme"
	_batch_plants(wing, distance_leaves, shade, undergrowth).name = "Tiefes Unterholz"
	_batch_plants(wing, foliage, shade, crowns).name = "Astlaub"
	_batch_plants(wing, foliage, sunlit, bright_leaves).name = "Bodennahes Laub"
	_batch_plants(wing, fern_mesh, bracken, fronds).name = "Farngruppen"
	for pose in crowns:
		sun_crowns.append(_wing_space(wing) * pose)


func _clear_of_trunks(plant: Transform3D, mesh: Mesh, trunks: Array[Transform3D]) -> bool:
	var bounds: AABB = plant * mesh.get_aabb()
	var center := bounds.get_center()
	var footprint := Vector2(bounds.size.x, bounds.size.z).length() * 0.5 + 0.045
	var horizontal := Vector2(center.x, center.z)
	for tree in trunks:
		var radius_scale := tree.basis.x.length()
		if horizontal.distance_to(Vector2(tree.origin.x, tree.origin.z)) > footprint + radius_scale * 1.90:
			continue
		var height := tree.basis.y.length()
		var bottom := (bounds.position.y - tree.origin.y) / height
		var top := (bounds.end.y - tree.origin.y) / height
		for segment in range(TRUNK_POINTS.size() - 1):
			var a: Vector3 = TRUNK_POINTS[segment]
			var b: Vector3 = TRUNK_POINTS[segment + 1]
			if bottom > b.y or top < a.y:
				continue
			var t0 := clampf(inverse_lerp(a.y, b.y, bottom), 0.0, 1.0)
			var t1 := clampf(inverse_lerp(a.y, b.y, top), 0.0, 1.0)
			var start := tree * a.lerp(b, t0)
			var end := tree * a.lerp(b, t1)
			var axis := Geometry2D.get_closest_point_to_segment(horizontal, Vector2(start.x, start.z), Vector2(end.x, end.z))
			var bark_radius := lerpf(TRUNK_RADII[segment], TRUNK_RADII[segment + 1], t0) * radius_scale * 1.23
			if horizontal.distance_to(axis) < footprint + bark_radius:
				return false
	return true


func _clearing_limb_tip(index: int) -> Vector3:
	var angle := TAU * index / 5.0
	return Vector3(sin(angle) * 2.82, 5.82 + index * 0.37, cos(angle) * 2.82)


func _clearing_trunk(rooted: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Upright rings keep the same cross-sections as the foliage clearance after height scaling.
	var stem := Forest.branch(PackedVector3Array(TRUNK_POINTS), PackedFloat32Array(TRUNK_RADII),
		14 if rooted else 7, 0.5 if rooted else -1.0, true)
	tool.append_from(stem, 0, Transform3D.IDENTITY)
	if rooted:
		var tree_space := Transform3D(Basis.from_scale(Vector3(1.0, 0.11, 1.0)), Vector3.ZERO)
		for index in range(5):
			var angle := TAU * index / 5.0
			var reach := Vector3(sin(angle), 0, cos(angle))
			var root_path := Forest.branch([reach * 0.67 + Vector3.UP * 0.88,
				reach * 1.49 + Vector3.UP * 0.18, reach * 2.18 + reach.cross(Vector3.UP) * 0.28 + Vector3.UP * 0.10,
				reach * random.randf_range(2.56, 3.12)], [0.40, 0.33, 0.16, 0.015])
			tool.append_from(root_path, 0, tree_space)
			var limb_start := 3.7 + index * 0.37
			var limb := Forest.branch([Vector3(0, limb_start, 0), reach * 1.24 + Vector3.UP * (limb_start + 0.86),
				_clearing_limb_tip(index)], [0.43, 0.28, 0.027])
			tool.append_from(limb, 0, tree_space)
	return tool.commit()


func _clearing_foliage(count: int, shape: ArrayMesh = null) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(count):
		var angle := random.randf_range(0.0, TAU)
		var radius := sqrt(random.randf())
		var position := Vector3(cos(angle) * radius, random.randf_range(-0.75, 0.19) * (1.0 - radius * 0.52), sin(angle) * radius)
		var size := random.randf_range(0.20, 0.58)
		var spread := Basis.from_euler(Vector3(random.randf_range(0.32, 1.76), angle, random.randf_range(-0.89, 0.89)))
		tool.append_from(leaf_mesh if shape == null else shape, 0, Transform3D(spread.scaled(Vector3.ONE * size), position))
	return tool.commit()


func _plant_pose(x: float, z: float, elevation: float, scale: Vector3, tilt := 0.0) -> Transform3D:
	var basis := Basis.from_euler(Vector3(tilt, random.randf_range(0.0, TAU), 0.0)).scaled_local(scale)
	return Transform3D(basis, Vector3(x, FLOOR_LEVEL + elevation, z))


func _batch_plants(parent: Node3D, mesh: Mesh, material: Material, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.mesh = mesh
	scatter.instance_count = poses.size()
	for index in range(poses.size()):
		scatter.set_instance_transform(index, poses[index])
	var group := MultiMeshInstance3D.new()
	group.multimesh = scatter
	group.material_override = material
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)
	return group


func _root_vault() -> void:
	var inner := _wood(Color("#3d301e"), 13.0, 0.94)
	for row in range(3):
		var z := -1.87 - row * 1.22
		for side: float in [-1.0, 1.0]:
			var reach := 1.94 + row * 0.37
			var anchor := Vector3(side * (reach + 0.3), 0.16, z + 0.36)
			var shoulder := Vector3(side * reach * 0.73, 1.42 + side * 0.10, z - 0.20)
			var arch := Forest.branch([anchor - Vector3.UP * 0.22, Vector3(side * reach, 0.69, z), shoulder,
				Vector3(side * reach * 0.41, 1.88, z - 0.12), Vector3(side * 0.18, 2.08 - row * 0.025, z + 0.21),
				Vector3(-side * 0.39, 2.13, z + 0.40)], [0.47, 0.36, 0.28, 0.22, 0.14, 0.014], 14, row + side + 1.0)
			var arch_mesh := _shape(self, arch, bark if row == 0 else inner, Vector3.ZERO)
			if row < 2:
				arch_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_ground_root(anchor, Vector3(side * (reach - 0.63), -0.035, z + 1.18), 0.27, bark)
			_ground_root(Vector3(side * reach, 0.58, z), Vector3(side * (reach + 0.52), -0.035, z + 0.93), 0.22, inner)
			var twig := Forest.branch([shoulder + Vector3(0, 0.11, 0.10), shoulder + Vector3(-side * 0.33, 0.32, 0.33),
				shoulder + Vector3(-side * 0.65, 0.24, 0.66)], [0.13, 0.087, 0.014], 9, 0.22 + row)
			_shape(self, twig, inner, Vector3.ZERO)
	_ground_patches([Vector3(-2.04, 0, -0.84), Vector3(2.28, 0, -1.01), Vector3(-1.6, 0, -2.72),
		Vector3(0.7, 0, -3.1), Vector3(1.7, 0, -2.57)], 0.65)
	var far_floor: Array[Vector3] = []
	var far_bark := _wood(Color("#302c20"), 11.0, 0.54)
	var sapling := _clearing_trunk(false)
	var stems_in_depth: Array[Transform3D] = []
	for i in range(8):
		var x := (i - 3.5) * 1.07 + sin(i * 2.55) * 0.24
		var z := -5.42 - float(i % 3) * 0.87
		var stem := _plant_pose(x, z, SHOT_FLOOR - 0.02,
			Vector3(0.29 + float(i % 3) * 0.056, 3.33 + float(i % 4) * 0.45, 0.32), 0.10)
		stems_in_depth.append(stem)
		far_floor.append(Vector3(x * 0.93, 0, z + 0.33))
	_batch_plants(self, sapling, far_bark, stems_in_depth).name = "Waldrand hinter dem Wurzelgewölbe"
	_ground_patches(far_floor, 0.68)


func _old_stump() -> void:
	var center := Vector3(-0.53, 0.0, -2.65)
	var stump := Forest.stump()
	var end_grain := ShaderMaterial.new()
	end_grain.shader = END_GRAIN
	woods.append(end_grain)
	_shape(self, stump[0], bark, center).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_shape(self, stump[1], end_grain, center)
	_contact(center + Vector3.UP * 0.036, 1.7, 1.6, 0.0)
	for index in range(7):
		var angle := TAU * (index + random.randf_range(-0.18, 0.18)) / 7.0
		var direction := Vector3(sin(angle), 0, cos(angle))
		_ground_root(center + direction * 0.94 + Vector3.UP * random.randf_range(0.38, 0.81),
			center + direction * random.randf_range(1.82, 2.55) - Vector3.UP * 0.045, random.randf_range(0.19, 0.35), bark)
	_ground_patches([Vector3(-1.77, 0, -1.15), Vector3(0.74, 0, -1.79), Vector3(-1.04, 0, -3.44),
		Vector3(1.45, 0, -0.63), Vector3(-1.68, 0, 0.60)], 0.74)
	_make_beam(Vector2(1.84, 3.92), Color("#e6bc7e"), -0.92, 1.88, -21.0)


func _spring_pool() -> void:
	var bank: Array[Vector3] = []
	var stones: Array[Transform3D] = []
	for index in range(37):
		var angle := TAU * (index + random.randf_range(-0.25, 0.25)) / 37.0
		var reach := 1.54 + 0.18 * sin(angle * 3.0 + 0.5) + 0.09 * cos(angle * 5.0 + 0.7) + 0.044 * sin(angle * 9.0)
		var point := Vector3(cos(angle) * reach / 0.91, 0.037, sin(angle) * reach / 1.14)
		if index % 4 == 0:
			bank.append(point * 1.20)
		elif index % 5 != 3:
			var size := random.randf_range(0.09, 0.24)
			stones.append(Transform3D(Basis.from_euler(Vector3(0.13, angle, -0.21)).scaled_local(Vector3(1.26, 0.47, 0.68) * size), point))
			_contact(point, size * 1.13, size * 0.69, angle)
	_batch_plants(self, _pebble_mesh(), moss, stones)
	_ground_patches(bank, 0.45)
	_hero_tree(Vector3(-2.77, 0, -2.79), 4.82, 0.52, -1.0)
	_hero_tree(Vector3(2.47, 0, -3.65), 5.25, 0.63, 1.0)
	_make_beam(Vector2(2.94, 4.64), Color("#e9e5a1"), -0.72, 2.08, -9.0)


func _old_oak() -> void:
	_hero_tree(Vector3(-2.55, 0, -3.62), 6.7, 1.47, 1.0)
	_hero_tree(Vector3(2.96, 0, -4.63), 4.9, 0.51, -1.0)
	_ground_patches([Vector3(-3.76, 0, -0.83), Vector3(-1.90, 0, -2.12), Vector3(0.0, 0, -2.86),
		Vector3(1.70, 0, -3.74), Vector3(2.35, 0, -1.42), Vector3(-1.68, 0, 0.93)], 0.87)
	_make_beam(Vector2(2.65, 5.23), Color("#f1c47c"), -0.52, 2.16, 9.0)


func _forest_accents() -> void:
	var group := Node3D.new()
	group.name = "Pilze, Totholz und kleine Uferpflanzen"
	add_child(group)
	var amber := _wood(Color("#a77448"), 11.0, 0.19)
	var chestnut := _wood(Color("#815338"), 14.0, 0.35)
	var ivory := _wood(Color("#b59371"), 17.0, 0.12)
	var decayed := _wood(Color("#6b4c37"), 18.0, 0.52)
	var fungus := _fungus_meshes()
	var clusters: Array[Vector3] = []
	match room_kind:
		Camera.Event.ORDINARY:
			for i in range(8):
				var angle := TAU * float(i) / 8.0 + 0.23
				var distance := 6.14 + 0.41 * (i % 3)
				clusters.append(Vector3(cos(angle) * distance, FLOOR_LEVEL, sin(angle) * distance))
			_fallen_limb(group, Vector3(-4.52, FLOOR_LEVEL + 0.14, 4.68), 0.3, decayed, bark)
			_fallen_limb(group, Vector3(3.83, FLOOR_LEVEL + 0.12, -5.70), -0.82, decayed, bark)
		Camera.Event.ROOK_CAPTURE:
			clusters.assign([Vector3(-1.73, SHOT_FLOOR, -1.61), Vector3(0.94, SHOT_FLOOR, -2.05),
				Vector3(-0.49, SHOT_FLOOR, -0.97)])
			_fallen_limb(group, Vector3(1.38, SHOT_FLOOR + 0.088, -1.56), -0.61, decayed, bark)
			_shelf_group(group, Vector3(-1.05, 0.57, -1.82), amber, ivory, fungus)
		Camera.Event.QUEEN_CAPTURE:
			clusters.assign([Vector3(-1.62, SHOT_FLOOR, -1.85), Vector3(1.79, SHOT_FLOOR, -1.20),
				Vector3(-1.07, SHOT_FLOOR, -2.78)])
			_shelf_group(group, Vector3(1.82, 0.64, -1.67), amber, ivory, fungus)
			_fallen_limb(group, Vector3(-1.81, SHOT_FLOOR + 0.09, -0.92), 0.44, decayed, bark)
		Camera.Event.PROMOTION:
			clusters.assign([Vector3(-1.88, SHOT_FLOOR, -0.75), Vector3(1.59, SHOT_FLOOR, -0.94)])
			_pond_leaves(group)
		Camera.Event.MATE:
			clusters.assign([Vector3(-1.42, SHOT_FLOOR, -2.29), Vector3(1.37, SHOT_FLOOR, -2.41),
				Vector3(2.12, SHOT_FLOOR, -1.65)])
			_shelf_group(group, Vector3(-2.51, 0.78, -2.20), amber, ivory, fungus)
			_fallen_limb(group, Vector3(1.80, SHOT_FLOOR + 0.10, -2.16), -0.66, decayed, bark)
	if room_kind != Camera.Event.ORDINARY:
		_wildflowers(group, clusters, ivory)
	for idx in range(clusters.size()):
		if not await _build_checkpoint():
			return
		var world_anchor := clusters[idx]
		var cluster := group
		var anchor := world_anchor
		if room_kind == Camera.Event.ORDINARY:
			cluster = _scenery_group(world_anchor)
			anchor = Vector3.ZERO
			_wildflowers(cluster, [Vector3.ZERO], ivory, idx)
		for i in range(3 + idx % 2):
			var angle := idx * 0.59 + i * 2.40
			var at := anchor + Vector3(cos(angle) * 0.25, 0, sin(angle) * 0.21) * (i * 0.22 + 0.45)
			var height := 0.56 + float(i % 3) * 0.28 + cos(angle) * 0.065
			var cap := _shape(cluster, fungus[0], amber if i % 2 == 0 else chestnut, at)
			cap.rotation = Vector3(sin(angle) * 0.07, angle, cos(angle) * 0.11)
			cap.scale = Vector3.ONE * height
			var gills := _shape(cluster, fungus[1], ivory, at)
			gills.transform = cap.transform
			var stem := _shape(cluster, fungus[2], ivory, at)
			stem.transform = cap.transform
			_contact(at + (world_anchor if room_kind == Camera.Event.ORDINARY else Vector3.ZERO) + Vector3.UP * 0.019, 0.14 * height, 0.13 * height, angle)
		if room_kind == Camera.Event.ORDINARY:
			await _finish_scenery_group(cluster)
			if not _can_build():
				return
	await _merge_static(group, true, staged_build)


func _wildflowers(parent: Node3D, anchors: Array[Vector3], pollen: Material, first_index := 0) -> void:
	# Small three-dimensional woodland flowers grow between the moss and fungi.
	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 0.065
	petal_mesh.height = 0.16
	petal_mesh.radial_segments = 8
	petal_mesh.rings = 4
	var stalk_mesh := Forest.branch([Vector3.ZERO, Vector3(0.015,0.25,0), Vector3(0.07,0.49,0.025)],
		[0.018,0.014,0.009], 6)
	var petal := _leaves(Color("#e8d4a0"))
	for index in range(anchors.size()):
		var anchor := anchors[index] + Vector3(0.39,0,-0.22)
		for flower in range(3):
			var angle := (index+first_index)*0.71 + flower*TAU/3.0
			var plant := Node3D.new()
			parent.add_child(plant)
			plant.position = anchor+Vector3(cos(angle)*0.18,0,sin(angle)*0.18)
			plant.rotation.y = angle
			plant.scale = Vector3.ONE*(0.78+0.12*float((index+flower)%3))
			_shape(plant,stalk_mesh,ferns,Vector3.ZERO)
			var leaf := _shape(plant,leaf_mesh,ferns,Vector3(0,0.12,0))
			leaf.scale = Vector3.ONE*0.32
			leaf.rotation = Vector3(0.55,0.6,0.15)
			var center := Vector3(0.07,0.49,0.025)
			for lobe in range(5):
				var a := TAU*float(lobe)/5.0
				var direction := Vector3(cos(a),0.56,sin(a)).normalized()
				var segment := _shape(plant,petal_mesh,petal,center+direction*0.065)
				segment.scale = Vector3(0.67,1.0,0.67)
				segment.quaternion = Quaternion(Vector3.UP,direction)
			var seed := _shape(plant,petal_mesh,pollen,center+Vector3.UP*0.028)
			seed.scale = Vector3(0.66,0.34,0.66)

func _fungus_meshes() -> Array[Mesh]:
	var top := SphereMesh.new()
	top.radius = 0.137
	top.height = 0.108
	top.radial_segments = 15
	top.rings = 7
	var gill := CylinderMesh.new()
	gill.top_radius = 0.130
	gill.bottom_radius = 0.082
	gill.height = 0.042
	gill.radial_segments = 19
	var stem := CylinderMesh.new()
	stem.top_radius = 0.031
	stem.bottom_radius = 0.038
	stem.height = 0.191
	stem.radial_segments = 8
	var assets: Array[Mesh] = []
	for surface in [top, gill, stem]:
		var mesh: Mesh = surface
		var offset := 0.229 if mesh == top else (0.193 if mesh == gill else 0.092)
		var sculpt := SurfaceTool.new()
		sculpt.begin(Mesh.PRIMITIVE_TRIANGLES)
		sculpt.append_from(mesh, 0, Transform3D(Basis.IDENTITY, Vector3.UP * offset))
		assets.append(sculpt.commit())
	return assets


func _shelf_group(parent: Node3D, anchor: Vector3, top: Material, base: Material, fungus: Array[Mesh]) -> void:
	for i in range(5):
		var at := anchor + Vector3(sin(i * 2.22) * 0.23, -float(i) * 0.12, float(i) * 0.043)
		var cap := _shape(parent, fungus[0], top, at)
		cap.scale = Vector3(1.49, 0.46, 1.0) * (0.71 + float(i % 3) * 0.15)
		var lip := _shape(parent, fungus[1], base, at)
		lip.transform = cap.transform


func _fallen_limb(parent: Node3D, origin: Vector3, yaw: float, sap: Material, skin: Material) -> void:
	var out := Vector3(cos(yaw), 0, sin(yaw))
	var side := out.cross(Vector3.UP)
	var broken := Forest.branch([origin, origin + out * 0.37 + side * 0.09 + Vector3.UP * 0.05,
		origin + out * 0.71, origin + out * 1.02 - Vector3.UP * 0.032], [0.105, 0.10, 0.074, 0.024], 11, yaw + 2.0)
	_shape(parent, broken, skin, Vector3.ZERO)
	var tip := Forest.branch([origin - out * 0.023, origin - out * 0.069 + Vector3.UP * 0.023],
		[0.081, 0.041], 11, yaw + 2.0)
	_shape(parent, tip, sap, Vector3.ZERO)
	for i in range(3):
		var fork := origin + out * (0.26 + 0.26 * i) + Vector3.UP * 0.026
		var twig := Forest.branch([fork, fork + side * 0.12 + Vector3.UP * 0.12,
			fork + side * 0.21 + Vector3.UP * 0.17], [0.049, 0.029, 0.005], 7)
		_shape(parent, twig, skin, Vector3.ZERO)


func _pond_leaves(parent: Node3D) -> void:
	var lily := _leaves(Color("#638340"))
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(14):
		var a := lerpf(0.23, TAU - 0.19, i / 14.0)
		var b := lerpf(0.23, TAU - 0.19, (i + 1.0) / 14.0)
		for point: Vector3 in [Vector3(-0.065, 0.014, 0), Vector3(cos(b), 0, sin(b)),
				Vector3(cos(a), 0.016 * cos(a * 2.0), sin(a))]:
			blade.set_uv(Vector2(point.z, point.x) * 0.5 + Vector2.ONE * 0.5)
			blade.add_vertex(point)
	blade.generate_normals()
	var disk := blade.commit()
	for i in range(7):
		var side := -1.0 if i < 4 else 1.0
		var at := Vector3(side * (0.87 + i * 0.074), SHOT_FLOOR + 0.017 + i * 0.0014, -0.40 + sin(i * 2.3) * 0.57)
		var pad := _shape(parent, disk, lily, at)
		pad.rotation.y = float(i) * 2.36
		pad.scale = Vector3.ONE * (0.11 + 0.033 * (i % 4))


func _hero_tree(at: Vector3, height: float, radius: float, lean: float) -> void:
	var sweep := Vector3(lean * 0.88, 0, lean * -0.27)
	var trunk := Forest.branch([Vector3.DOWN * 0.19, Vector3.UP * 0.34, sweep * -0.29 + Vector3.UP * 0.89,
		sweep * 0.12 + Vector3.UP * height * 0.34, sweep * 0.58 + Vector3.UP * height * 0.59,
		sweep + Vector3.UP * height * 0.81, sweep * 1.82 + Vector3.UP * height],
		[1.37 * radius, 1.23 * radius, 0.93 * radius, 0.77 * radius, 0.63 * radius, 0.42 * radius, 0.067 * radius], 24, 1.8 + lean)
	_shape(self, trunk, bark, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_contact(at + Vector3.UP * 0.036, radius * 1.66, radius * 1.50, 0.0)
	for index in range(7):
		var angle := TAU * (index + random.randf_range(-0.22, 0.22)) / 7.0
		var reach := Vector3(sin(angle), 0.0, cos(angle))
		_ground_root(at + reach * radius * 0.57 + Vector3.UP * radius * random.randf_range(0.64, 1.02),
			at + reach * radius * random.randf_range(1.89, 2.88) - Vector3.UP * 0.041, radius * random.randf_range(0.19, 0.33), bark)
	var canopy := _leaves(Color("#4e6530") if lean < 0.0 else Color("#617c39"))
	leaf_groups.append(canopy)
	if crown_mesh == null:
		crown_mesh = _clearing_foliage(43, detailed_leaf)
	var leaf_poses: Array[Transform3D] = []
	for branch in range(5):
		var level := 0.37 + branch * 0.105
		var angle := branch * 2.39 + lean * 1.05
		var out := Vector3(cos(angle), 0, sin(angle))
		var junction := at + sweep * level + Vector3.UP * height * level
		var elbow := junction + out * (radius * 1.11 + 0.55) + Vector3.UP * height * 0.16
		var end := elbow + out * (radius * 1.24 + 0.65) + Vector3.UP * height * 0.24
		var limb := Forest.branch([junction, junction.lerp(elbow, 0.52), elbow, end],
			[radius * 0.49, radius * 0.34, radius * 0.23, 0.024], 14, 0.74 + angle + TAU)
		_shape(self, limb, bark, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for sprig in range(3):
			var bud := elbow.lerp(end, (sprig + 1) * 0.24) + Vector3.UP * 0.22
			var width := 0.64 + radius * 0.33
			var basis := Basis.from_euler(Vector3(0.15, angle + sprig * 0.64, 0.05)).scaled_local(Vector3(width, width * 0.64, width))
			leaf_poses.append(Transform3D(basis, bud))
	_batch_plants(self, crown_mesh, canopy, leaf_poses)


func _ground_root(start: Vector3, end: Vector3, radius: float, material: ShaderMaterial) -> void:
	var direction := (end - start) * Vector3(1, 0, 1)
	var transverse := direction.cross(Vector3.UP).normalized() * radius * random.randf_range(-1.85, 1.85)
	var knee := start.lerp(end, 0.38) + transverse + Vector3.DOWN * (start.y * 0.18)
	var low := start.lerp(end, 0.75) + transverse * 0.62
	low.y = SHOT_FLOOR + radius * 0.19
	var root := Forest.branch([start, start.lerp(knee, 0.52), knee, low, end],
		[radius * 1.08, radius * 0.93, radius * 0.67, radius * 0.37, 0.006], 13, random.randf_range(0.0, TAU))
	_shape(self, root, material, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if radius >= 0.23:
		var fork := knee.lerp(low, 0.26)
		var peel := direction.normalized() * radius
		var side := peel.cross(Vector3.UP) * (1.0 if transverse.dot(peel.cross(Vector3.UP)) >= 0.0 else -1.0)
		var tip := fork + peel * 2.45 + side * 2.17
		tip.y = SHOT_FLOOR - 0.037
		var branchlet := Forest.branch([fork - peel * 0.21, fork + peel * 0.88 + side * 0.72 - Vector3.UP * 0.048,
			fork.lerp(tip, 0.71), tip], [radius * 0.39, radius * 0.29, radius * 0.11, 0.005], 8, 0.4)
		_shape(self, branchlet, material, Vector3.ZERO)
	var base := knee.lerp(low, 0.47)
	base.y = 0.038
	_contact(base, radius * 1.62, direction.length() * 0.55, atan2(direction.x, direction.z))


func _ground_patches(anchors: Array[Vector3], scale: float) -> void:
	var rocks: Array[Transform3D] = []
	var fronds: Array[Transform3D] = []
	var litter: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	for anchor in anchors:
		for i in range(6):
			var yaw := random.randf_range(0.0, TAU)
			var stride := Vector3(sin(yaw), 0.0, cos(yaw)) * random.randf_range(0.12, 0.62) * scale
			var at := Vector3(anchor.x, 0.038, anchor.z) + stride
			var size := random.randf_range(0.065, 0.27) * scale
			rocks.append(Transform3D(Basis.from_euler(Vector3(0.08, yaw, 0.16)).scaled_local(Vector3(1.38, 0.49, 0.9) * size), at))
			_contact(at, size * 1.22, size * 0.86, yaw)
			var fan := Basis.from_euler(Vector3(random.randf_range(0.28, 1.02), yaw + 1.14, 0.12))
			fronds.append(Transform3D(fan.scaled_local(Vector3.ONE * random.randf_range(0.24, 0.65) * scale), at + stride * 0.31))
			var flattened := Basis.from_euler(Vector3(PI * 0.5, yaw, 0.04))
			litter.append(Transform3D(flattened.scaled_local(Vector3.ONE * random.randf_range(0.07, 0.18)), at + stride * 0.73))
			var tilt := Basis.from_euler(Vector3(0.15, yaw + 2.4, -0.07))
			grass.append(Transform3D(tilt.scaled_local(Vector3.ONE * scale * (0.32 + size * 2.3)), at - stride * 0.51))
	_batch_plants(self, _pebble_mesh(), moss, rocks)
	_batch_plants(self, fern_mesh, ferns, fronds)
	_batch_plants(self, leaf_mesh, gold, litter)
	_batch_plants(self, grass_mesh, grass_material, grass)
	_floor_detail(anchors, SHOT_FLOOR, scale * 0.83)


func _floor_detail(anchors: Array[Vector3], floor_height: float, scale: float,
		trunks: Array[Transform3D] = [], parent: Node3D = self) -> void:
	var cushions := Forest.moss_cushion()
	var sprig := Forest.floor_sprig(detailed_leaf)
	var moss_skin := Stage.stone(Color("#5a6542"), 23.0, 0.92, 0.025)
	woods.append(moss_skin)
	var live_leaves := _leaves(Color("#586f39"))
	var dry_leaves := _leaves(Color("#896b49"))
	var moss_group: Array[Transform3D] = []
	var sprigs: Array[Transform3D] = []
	var fallen: Array[Transform3D] = []
	for anchor in anchors:
		var center := Vector3(anchor.x, floor_height + 0.023, anchor.z)
		var direction := random.randf_range(0.0, TAU)
		var along := Vector3(sin(direction), 0.0, cos(direction))
		var across := along.cross(Vector3.UP)
		for i in range(3):
			var origin := center + (along * (i - 1) * 0.34 + across * random.randf_range(-0.15, 0.17)) * scale
			var size := random.randf_range(0.26, 0.51) * scale
			var mound := Transform3D(Basis(Vector3.UP, direction + i * 0.64).scaled_local(Vector3(1.0, 0.61, 0.78) * size), origin)
			if _clear_of_trunks(mound, cushions, trunks):
				moss_group.append(mound)
				_contact(origin - Vector3.UP * 0.014, size * 0.8, size * 0.69, direction)
		for i in range(2):
			var origin := center + (across * (0.25 + 0.14 * i) - along * (0.16 + 0.21 * i)) * scale
			var size := random.randf_range(0.61, 0.97) * scale
			var plant := Transform3D(Basis(Vector3.UP, direction + i * 1.17).scaled_local(Vector3.ONE * size), origin)
			if _clear_of_trunks(plant, sprig, trunks):
				sprigs.append(plant)
		for i in range(5):
			var yaw := direction + i * 2.4
			var position := center + Vector3(sin(yaw), 0.0, cos(yaw)) * random.randf_range(0.19, 0.61) * scale
			var size := random.randf_range(0.086, 0.19) * scale
			var turn := Basis.from_euler(Vector3(1.41, yaw, random.randf_range(-0.14, 0.14)))
			var leaf := Transform3D(turn.scaled_local(Vector3.ONE * size), position)
			if _clear_of_trunks(leaf, detailed_leaf, trunks):
				fallen.append(leaf)
	_batch_plants(parent, cushions, moss_skin, moss_group).name = "Moospolster"
	_batch_plants(parent, sprig, live_leaves, sprigs).name = "Bodentriebe"
	_batch_plants(parent, detailed_leaf, dry_leaves, fallen).name = "Falllaub"


func _contact(at: Vector3, width: float, length: float, angle: float) -> void:
	var basis := Basis(Vector3.UP, angle).scaled_local(Vector3(width, 1.0, length))
	contact_poses.append(Transform3D(basis, at))


func _pebble_mesh() -> SphereMesh:
	var pebble := SphereMesh.new()
	pebble.radial_segments = 8
	pebble.rings = 4
	return pebble


func _glade_ferns() -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for index in range(48):
		var angle := random.randf_range(0, TAU)
		var r := random.randf_range(6.35, 8.20)
		var at := Vector3(sin(angle) * r, FLOOR_LEVEL, cos(angle) * r)
		var stalk := Basis.from_euler(Vector3(random.randf_range(0.13, 0.96), angle, random.randf_range(-0.5, 0.5)))
		poses.append(Transform3D(stalk.scaled(Vector3.ONE * random.randf_range(0.32, 1.0) * 0.53), at))
	return poses


func _rocks(parent: Node3D, count: int, inner: float, outer: float, y: float, scale_factor: float) -> void:
	var pebble := _pebble_mesh()
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.mesh = pebble
	scatter.instance_count = count
	for index in range(count):
		var angle := random.randf_range(0, TAU)
		var radius := random.randf_range(inner, outer)
		var at := Vector3(sin(angle) * radius, y + scale_factor * 0.18, cos(angle) * radius)
		var stone := Basis.from_euler(Vector3(0.17, angle, -0.07)).scaled(
			Vector3(1.0, 0.52, 0.71) * random.randf_range(0.55, 1.68) * scale_factor)
		scatter.set_instance_transform(index, Transform3D(stone, at))
	var group := MultiMeshInstance3D.new()
	group.multimesh = scatter
	group.material_override = moss
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(group)


func _wood(color: Color, grain := 15.0, bark_detail := 0.0) -> ShaderMaterial:
	var material := Forest.wood(color, grain, 0.85)
	material.set_shader_parameter("bark_texture", bark_detail)
	woods.append(material)
	return material


func _leaves(color: Color) -> ShaderMaterial:
	var material := Forest.foliage(color)
	stems.append(material)
	return material
