extends Node3D

const STONE = preload("res://stone.gdshader")
const FLOOR = preload("res://floor.gdshader")
const STUDIO = preload("res://studio_reflection.gdshader")
const OriginalRelief = preload("res://original_piece_relief.gd")
const PieceBatches = preload("res://piece_mesh_batches.gd")
const StonePiece = preload("res://stone_piece.gd")
const Palette = preload("res://stone_palette.gd")
const BOARD_TOP := 0.015
const FRAME_SIZE := Vector3(9.62, 0.19, 9.62)
const FRAME_BASE_Y := -0.613
const BOARD_BOUNDS := AABB(
	Vector3(-FRAME_SIZE.x * 0.5, FRAME_BASE_Y - FRAME_SIZE.y * 0.5, -FRAME_SIZE.z * 0.5),
	Vector3(FRAME_SIZE.x, BOARD_TOP - FRAME_BASE_Y + FRAME_SIZE.y * 0.5, FRAME_SIZE.z))

var palette := Palette.new()
var stone_colors: Array[Material] = []
var trim_colors: Array[Material] = []
var board_materials: Array[Material] = []
var piece_shapes: Dictionary = {}
var hall_environment: Environment
var world_settings: WorldEnvironment
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var ground_plane: MeshInstance3D
var board_meshes: Node3D
var defer_board_setup := false
var transferring := false


func _ready() -> void:
	stone_colors = [
		surface_material(palette.light_stone, 17.0, palette.piece_roughness, palette.stone_relief),
		surface_material(palette.dark_stone, 15.0, palette.piece_roughness + 0.06, palette.stone_relief),
	]
	trim_colors = [trim_material(palette.light_metal), trim_material(palette.dark_metal)]
	if not defer_board_setup:
		_build_lighting()
		_build_board()


func prepare_board() -> void:
	_build_lighting()
	await get_tree().process_frame
	_build_board()


func install_at(parent: Node) -> void:
	transferring = true
	reparent(parent, false)
	transferring = false


func retire() -> void:
	hide()
	world_settings.environment = null


func surface_material(color: Color, grain: float, roughness: float, relief: float, planar := false) -> Material:
	return stone(color, grain, roughness, relief, planar)


func trim_material(color: Color) -> Material:
	return metal(color)


static func square(file: int, rank: int) -> Vector3:
	return Vector3(file - 3.5, BOARD_TOP, 3.5 - rank)


static func stone(color: Color, scale: float, roughness: float = 0.55,
		bump: float = 0.013, world_pattern: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter("stone_color", color)
	material.set_shader_parameter("texture_scale", scale)
	material.set_shader_parameter("stone_roughness", roughness)
	material.set_shader_parameter("relief", bump)
	material.set_shader_parameter("world_pattern", world_pattern)
	return material


static func metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.82
	material.roughness = 0.36
	return material


static func glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func shape(parent: Node3D, mesh: Mesh, material: Material, point: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = point
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, size: Vector3, material: Material, point: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return shape(parent, mesh, material, point)


static func torus(parent: Node3D, radius: float, thickness: float, material: Material, point: Vector3) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius
	mesh.rings = 32
	mesh.ring_segments = 8
	return shape(parent, mesh, material, point)


func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	world_settings = world
	world.environment = Environment.new()
	hall_environment = world.environment
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = palette.floor_dark
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = palette.ambient_color
	world.environment.ambient_light_energy = palette.ambient_energy
	world.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.environment.tonemap_exposure = palette.exposure
	world.environment.adjustment_enabled = true
	world.environment.adjustment_contrast = palette.contrast
	world.environment.adjustment_saturation = palette.saturation
	var studio := ShaderMaterial.new()
	studio.shader = STUDIO
	studio.set_shader_parameter("warm", palette.key_color)
	studio.set_shader_parameter("cool", palette.fill_color)
	var sky := Sky.new()
	sky.sky_material = studio
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	world.environment.sky = sky
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		world.environment.ssao_enabled = true
		world.environment.ssao_radius = 0.49
		world.environment.ssao_intensity = 1.0
		world.environment.ssr_enabled = palette.screen_reflections
		world.environment.ssr_max_steps = 32
		world.environment.ssr_depth_tolerance = 0.14
	add_child(world)

	var light := DirectionalLight3D.new()
	key_light = light
	light.rotation_degrees = Vector3(-51.0, -37.0, 0.0)
	light.light_color = palette.key_color
	light.light_energy = palette.key_energy
	light.light_angular_distance = palette.shadow_softness
	light.shadow_enabled = true
	light.shadow_normal_bias = 1.28
	light.directional_shadow_max_distance = 28.0
	add_child(light)

	var fill := DirectionalLight3D.new()
	fill_light = fill
	fill.rotation_degrees = Vector3(-28.0, 139.0, 0.0)
	fill.light_color = palette.fill_color
	fill.light_energy = palette.fill_energy
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-19, 151, 0)
	rim.light_color = palette.fill_color.lerp(palette.key_color, 0.27)
	rim.light_energy = 0.29
	add_child(rim)


func cinematic_lighting(amount: float) -> void:
	key_light.light_energy = lerpf(palette.key_energy, 0.28, amount)
	fill_light.light_energy = lerpf(palette.fill_energy, 0.23, amount)
	hall_environment.ambient_light_energy = lerpf(palette.ambient_energy, 0.38, amount)


func show_floor(enabled: bool) -> void:
	ground_plane.visible = enabled


func show_board(enabled: bool) -> void:
	board_meshes.visible = enabled


func _build_board() -> void:
	var floor_material := ShaderMaterial.new()
	floor_material.shader = FLOOR
	floor_material.set_shader_parameter("outer_color", palette.floor_dark)
	floor_material.set_shader_parameter("inner_color", palette.floor_light)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(70.0, 70.0)
	ground_plane = shape(self, floor_mesh, floor_material, Vector3(0, -0.75, 0))
	ground_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board_meshes = Node3D.new()
	board_meshes.name = "Brett"
	add_child(board_meshes)

	var pale := surface_material(palette.light_tile, 16.0, palette.tile_roughness, 0.012, true)
	var green := surface_material(palette.dark_tile, 18.0, palette.tile_roughness + 0.07, 0.016, true)
	var frame := surface_material(palette.plinth, 10.0, 0.6, 0.013)
	var lower_frame := surface_material(palette.plinth.darkened(0.27), 8.0, 0.64, 0.013)
	var edge := trim_material(palette.inlay)
	board_materials = [pale, green, frame, edge]
	_slab(FRAME_SIZE, 0.087, lower_frame, FRAME_BASE_Y)
	_slab(Vector3(9.50, 0.037, 9.50), 0.013, edge, -0.514)
	_slab(Vector3(9.35, 0.315, 9.35), 0.087, frame, -0.344)
	_slab(Vector3(9.49, 0.038, 9.49), 0.014, edge, -0.179)
	_slab(Vector3(9.39, 0.146, 9.39), 0.049, frame, -0.094)
	_slab(Vector3(8.16, 0.06, 8.16), 0.02, edge, -0.031)
	_slab(Vector3(8.04, 0.033, 8.04), 0.007, lower_frame, -0.020)

	var tile := beveled_box(Vector3(0.993, 0.045, 0.993), 0.012)
	_tile_batch(tile, green, 0)
	_tile_batch(tile, pale, 1)
	for index in range(8):
		_board_letter("abcdefgh"[index], Vector3(index - 3.5, 0.007, 4.27))
		_board_letter(str(index + 1), Vector3(-4.27, 0.007, 3.5 - index))
		_board_letter("abcdefgh"[index], Vector3(index - 3.5, 0.007, -4.27), true)
		_board_letter(str(index + 1), Vector3(4.27, 0.007, 3.5 - index), true)
	for x in [-4.26, 4.26]:
		for z in [-4.26, 4.26]:
			var stud := shape(board_meshes, beveled_box(Vector3(0.21, 0.026, 0.21), 0.014), edge, Vector3(x, -0.009, z))
			stud.rotation_degrees.y = 45.0
	for file in range(9):
		var coordinate := file - 4.0
		for side in [-1, 1]:
			box(board_meshes, Vector3(0.021, 0.007, 0.095), edge, Vector3(coordinate, -0.014, side * 4.12))
			box(board_meshes, Vector3(0.095, 0.007, 0.021), edge, Vector3(side * 4.12, -0.014, coordinate))
	decorate_board(edge)


func decorate_board(inlay: Material) -> void:
	var rail := beveled_box(Vector3(7.74, 0.014, 0.024), 0.004)
	var stud := beveled_box(Vector3(0.116, 0.018, 0.116), 0.019)
	var etched := inlay.duplicate() as StandardMaterial3D
	etched.roughness = 0.57
	etched.metallic = 0.66
	etched.albedo_color = etched.albedo_color.darkened(0.12)
	for direction: float in [-1, 1]:
		for offset: float in [4.57, 4.62]:
			shape(board_meshes, rail, etched, Vector3(0, -0.011, direction * offset))
			shape(board_meshes, rail, etched, Vector3(direction * offset, -0.011, 0)).rotation_degrees.y = 90
		for side: float in [-1, 1]:
			var corner := Vector3(direction * 4.51, -0.009, side * 4.51)
			shape(board_meshes, stud, inlay, corner).rotation_degrees.y = 45
			shape(board_meshes, stud, inlay, corner - Vector3(direction, 0, side) * 0.15).scale = Vector3(0.49, 1, 0.49)
			for span: float in [0.18, 0.25, 0.32]:
				var satellite := corner + Vector3(-direction * span, 0.002, side * 0.050)
				var leaf := shape(board_meshes, stud, etched, satellite)
				leaf.scale = Vector3(0.45, 0.58, 0.20)
				leaf.rotation.y = side * direction * 0.44


func _slab(size: Vector3, bevel: float, material: Material, y: float) -> void:
	shape(board_meshes, beveled_box(size, bevel), material, Vector3(0, y, 0))


func _tile_batch(tile: Mesh, material: Material, parity: int) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tile
	batch.instance_count = 32
	var slot := 0
	for rank in range(8):
		for file in range(8):
			if (rank + file) % 2 == parity:
				var center := square(file, rank) - Vector3.UP * 0.0225
				batch.set_instance_transform(slot, Transform3D(Basis.IDENTITY, center))
				slot += 1
	var tiles := MultiMeshInstance3D.new()
	tiles.multimesh = batch
	tiles.material_override = material
	board_meshes.add_child(tiles)


static func beveled_box(size: Vector3, requested_bevel: float) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var bevel := minf(half.y * 0.91, requested_bevel)
	var rings: Array[PackedVector3Array] = [
		_box_outline(half.x - bevel, -half.y, half.z - bevel, bevel * 0.8),
		_box_outline(half.x, -half.y + bevel, half.z, requested_bevel * 1.35),
		_box_outline(half.x, half.y - bevel, half.z, requested_bevel * 1.35),
		_box_outline(half.x - bevel, half.y, half.z - bevel, bevel * 0.8),
	]
	for layer in range(rings.size() - 1):
		for index in range(8):
			var following := (index + 1) % 8
			var first := rings[layer][index]
			var next := rings[layer][following]
			var upper := rings[layer + 1][index]
			var upper_next := rings[layer + 1][following]
			var normal := Vector3(first.x + next.x, 0, first.z + next.z)
			_triangle(mesh, first, next, upper, normal)
			_triangle(mesh, next, upper_next, upper, normal)
	for layer in [0, 3]:
		var normal := Vector3.UP if layer == 3 else Vector3.DOWN
		var center := Vector3(0, rings[layer][0].y, 0)
		for index in range(8):
			_triangle(mesh, center, rings[layer][index], rings[layer][(index + 1) % 8], normal)
	return mesh.commit()


static func _box_outline(x: float, y: float, z: float, corner: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-x + corner, y, -z), Vector3(x - corner, y, -z),
		Vector3(x, y, -z + corner), Vector3(x, y, z - corner),
		Vector3(x - corner, y, z), Vector3(-x + corner, y, z),
		Vector3(-x, y, z - corner), Vector3(-x, y, -z + corner),
	])


func _board_letter(value: String, point: Vector3, reverse: bool = false) -> void:
	var glyph := Label3D.new()
	glyph.text = value
	glyph.font_size = 50
	glyph.outline_size = 0
	glyph.pixel_size = 0.0045
	glyph.modulate = Color("#d0b782")
	glyph.rotation_degrees = Vector3(-90.0, 180.0 if reverse else 0.0, 0.0)
	glyph.position = point
	board_meshes.add_child(glyph)


func make_piece(symbol: String) -> StonePiece:
	prepare_piece(symbol)
	var piece: StonePiece = piece_shapes[symbol].duplicate()
	piece.symbol = symbol
	return piece


func prepare_piece(symbol: String) -> void:
	if not piece_shapes.has(symbol):
		var model := piece_model()
		var side := 0 if symbol == symbol.to_upper() else 1
		var body := stone_colors[side]
		var trim := trim_colors[side]
		build_foot(model, symbol, body, trim)
		match symbol.to_lower():
			"p": _pawn(model, body, trim)
			"r": _rook(model, body, trim)
			"n": _knight(model, body, trim)
			"b": _bishop(model, body, trim)
			"q": _crown(model, body, trim, false)
			"k": _crown(model, body, trim, true)
		if side == 1:
			model.rotation.y = PI
		finish_model(model, symbol, body, trim)
		PieceBatches.prepare(model)
		piece_shapes[symbol] = model


func piece_model() -> StonePiece:
	return StonePiece.new()


func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var width := 0.95 if symbol.to_lower() == "p" else (1.025 if symbol.to_lower() in ["r", "k"] else 1.0)
	_lathe(model, [[0.0, 0.0], [0.284 * width, 0.0], [0.318 * width, 0.019],
		[0.329 * width, 0.037], [0.329 * width, 0.067], [0.310 * width, 0.083],
		[0.304 * width, 0.109], [0.276 * width, 0.120], [0.265 * width, 0.142],
		[0.229, 0.154], [0.226, 0.176], [0.204, 0.186]], body)
	torus(model, 0.327 * width, 0.013, trim, Vector3(0, 0.060, 0))
	torus(model, 0.279 * width, 0.016, trim, Vector3(0, 0.123, 0))
	var engraving := beveled_box(Vector3(0.023, 0.024, 0.008), 0.003)
	for index in range(6):
		var angle := TAU * index / 6.0
		var clasp := shape(model, engraving, trim, Vector3(sin(angle) * 0.311 * width, 0.095, cos(angle) * 0.311 * width))
		clasp.rotation = Vector3(0, angle, PI * 0.25)


func finish_model(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	OriginalRelief.decorate(model, symbol, trim, "stone")
	var kind := symbol.to_lower()
	var width := 0.95 if kind == "p" else (1.025 if kind in ["r", "k"] else 1.0)
	var ring := beveled_box(Vector3(0.049, 0.050, 0.010), 0.009)
	var seal := beveled_box(Vector3(0.023, 0.025, 0.013), 0.005)
	for direction: float in [-1, 1]:
		var at := Vector3(0, 0.090, direction * 0.316 * width)
		var frame := shape(model, ring, trim, at)
		frame.rotation.z = PI * 0.25
		shape(model, seal, body, at + Vector3.BACK * direction * 0.008).rotation.z = PI * 0.25
	if kind == "q" or kind == "k":
		var height := 0.687 if kind == "k" else 0.745
		var radius := 0.235 if kind == "k" else 0.221
		var bead := beveled_box(Vector3(0.031, 0.039, 0.018), 0.007)
		for i in range(8):
			var phase := i * TAU / 8.0
			var jewel := shape(model, bead, trim, Vector3(sin(phase) * radius, height, cos(phase) * radius))
			jewel.rotation = Vector3(0, phase, PI * 0.25)


func _exit_tree() -> void:
	if transferring:
		return
	for template: Node3D in piece_shapes.values():
		template.free()


func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.209, 0.18], [0.183, 0.218], [0.137, 0.249], [0.112, 0.33],
		[0.107, 0.403], [0.146, 0.429], [0.159, 0.454], [0.137, 0.481], [0.106, 0.51]], body)
	torus(model, 0.155, 0.014, trim, Vector3(0, 0.448, 0))
	var head := _pivot(model, "Head", Vector3(0, 0.51, 0))
	_lathe(head, [[0.070, 0.0], [0.118, 0.018], [0.148, 0.062], [0.155, 0.102],
		[0.138, 0.149], [0.104, 0.19], [0.050, 0.22], [0.0, 0.229]], body, 24)
	torus(head, 0.116, 0.010, trim, Vector3(0, 0.022, 0))


func _rook(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.23, 0.18], [0.247, 0.22], [0.236, 0.264], [0.193, 0.289], [0.181, 0.51],
		[0.223, 0.565], [0.227, 0.599], [0.264, 0.637], [0.264, 0.713],
		[0.154, 0.713], [0.131, 0.670], [0.0, 0.670]], body, 24)
	torus(model, 0.249, 0.016, trim, Vector3(0, 0.230, 0))
	torus(model, 0.258, 0.018, trim, Vector3(0, 0.648, 0))
	var slit_mesh := beveled_box(Vector3(0.037, 0.185, 0.036), 0.013)
	for index in range(4):
		var a := TAU * index / 4.0
		shape(model, slit_mesh, trim, Vector3(sin(a) * 0.186, 0.426, cos(a) * 0.186)).rotation.y = a
	var battlements := _pivot(model, "Battlements", Vector3.ZERO)
	var stone_top := beveled_box(Vector3(0.140, 0.113, 0.111), 0.021)
	var metal_top := beveled_box(Vector3(0.126, 0.019, 0.099), 0.007)
	for index in range(6):
		var angle := TAU * index / 6.0
		var hinge := _pivot(battlements, "Hinge%d" % index,
			Vector3(sin(angle) * 0.210, 0.705, cos(angle) * 0.210))
		hinge.rotation.y = angle
		shape(hinge, stone_top, body, Vector3(0, 0.044, 0))
		shape(hinge, metal_top, trim, Vector3(0, 0.096, 0.007))


func _knight(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.215, 0.18], [0.236, 0.224], [0.201, 0.265], [0.214, 0.303], [0.179, 0.352], [0.0, 0.369]], body)
	var outline := PackedVector2Array([
		Vector2(-0.245, 0.31), Vector2(-0.239, 0.50), Vector2(-0.214, 0.66), Vector2(-0.115, 0.79),
		Vector2(-0.037, 0.865), Vector2(-0.012, 1.025), Vector2(0.101, 0.889),
		Vector2(0.211, 0.861), Vector2(0.240, 0.767), Vector2(0.347, 0.666),
		Vector2(0.327, 0.608), Vector2(0.249, 0.582), Vector2(0.131, 0.632),
		Vector2(0.075, 0.529), Vector2(0.163, 0.31),
	])
	var head := _pivot(model, "Head", Vector3(0, 0.35, 0))
	shape(head, _relief(outline, 0.139), body, Vector3(0, -0.35, 0))
	torus(model, 0.22, 0.020, trim, Vector3(0, 0.307, 0))
	for side: float in [-1, 1]:
		_ball(head, 0.020, 0.038, trim, Vector3(0.149, 0.435, side * 0.136))
		var cheek := shape(head, beveled_box(Vector3(0.029, 0.248, 0.016), 0.006), trim, Vector3(0.073, 0.242, side * 0.139))
		cheek.rotation.z = -0.37
		var bridle := shape(head, beveled_box(Vector3(0.125, 0.024, 0.016), 0.006), trim, Vector3(0.217, 0.288, side * 0.137))
		bridle.rotation.z = -0.22


func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.218, 0.18], [0.166, 0.220], [0.127, 0.282], [0.088, 0.447],
		[0.136, 0.529], [0.185, 0.554], [0.170, 0.589], [0.118, 0.612],
		[0.141, 0.647], [0.161, 0.719], [0.137, 0.803], [0.069, 0.889], [0, 0.971]], body, 16)
	var lower := _pivot(model, "LowerRing", Vector3(0, 0.548, 0))
	var upper := _pivot(model, "UpperRing", Vector3(0, 0.613, 0))
	torus(lower, 0.190, 0.021, trim, Vector3.ZERO)
	torus(upper, 0.127, 0.015, trim, Vector3.ZERO)
	_ball(model, 0.032, 0.064, trim, Vector3(0, 0.952, 0))
	for side: float in [-1.0, 1.0]:
		var slash := shape(model, beveled_box(Vector3(0.039, 0.211, 0.018), 0.007), trim, Vector3(0.027 * side, 0.775, 0.141 * side))
		slash.rotation_degrees.z = -43.0 * side


func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	if king:
		_lathe(model, [[0.237, 0.18], [0.201, 0.238], [0.146, 0.336], [0.124, 0.506],
			[0.176, 0.593], [0.230, 0.619], [0.247, 0.662], [0.223, 0.709],
			[0.187, 0.747], [0.203, 0.807], [0.244, 0.851], [0.225, 0.903],
			[0.196, 0.943], [0.092, 0.977], [0, 0.982]], body, 28)
		torus(model, 0.241, 0.021, trim, Vector3(0, 0.653, 0))
		torus(model, 0.248, 0.022, trim, Vector3(0, 0.861, 0))
		var rim := beveled_box(Vector3(0.067, 0.087, 0.047), 0.012)
		for index in range(8):
			var angle := index * TAU / 8.0
			var arm := shape(model, rim, trim, Vector3(sin(angle) * 0.218, 0.900, cos(angle) * 0.218))
			arm.rotation = Vector3(-0.18, angle, 0.0)
			arm.set_meta("crown", true)
		shape(model, beveled_box(Vector3(0.098, 0.248, 0.087), 0.017), trim, Vector3(0, 1.075, 0)).set_meta("crown", true)
		shape(model, beveled_box(Vector3(0.294, 0.082, 0.082), 0.014), trim, Vector3(0, 1.122, 0)).set_meta("crown", true)
		for side: float in [-1, 1]:
			shape(model, beveled_box(Vector3(0.057, 0.057, 0.018), 0.010), body,
				Vector3(0, 1.122, side * 0.044)).rotation_degrees.z = 45
	else:
		_lathe(model, [[0.219, 0.18], [0.192, 0.225], [0.151, 0.278], [0.109, 0.449],
			[0.126, 0.575], [0.162, 0.636], [0.214, 0.695], [0.229, 0.737],
			[0.217, 0.774], [0.187, 0.791], [0.155, 0.749], [0.0, 0.740]], body)
		torus(model, 0.225, 0.018, trim, Vector3(0, 0.715, 0))
		torus(model, 0.225, 0.018, trim, Vector3(0, 0.758, 0))
		var petals := _pivot(model, "CrownPetals", Vector3.ZERO)
		var pin := beveled_box(Vector3(0.086, 0.114, 0.042), 0.014)
		for index in range(7):
			var angle := TAU * index / 7.0
			var petal := _pivot(petals, "Petal%d" % index,
				Vector3(sin(angle) * 0.199, 0.765, cos(angle) * 0.199))
			petal.rotation.y = angle
			shape(petal, pin, trim, Vector3(0, 0.080, 0.048)).rotation = Vector3(0.32, 0, PI * 0.20)
			_ball(petal, 0.026, 0.058, trim, Vector3(0, 0.162, 0.069))
		_ball(model, 0.082, 0.122, body, Vector3(0, 0.831, 0))


func _pivot(parent: Node3D, label: String, point: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = point
	parent.add_child(pivot)
	return pivot


func _ball(parent: Node3D, radius: float, height: float, material: Material, point: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 12
	shape(parent, mesh, material, point)


func _lathe(parent: Node3D, profile: Array, material: Material, sides := 32) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(profile.size() - 1):
		var start := Vector2(profile[row][0], profile[row][1])
		var end := Vector2(profile[row + 1][0], profile[row + 1][1])
		for side in range(sides):
			var first := TAU * side / sides
			var next := TAU * (side + 1) / sides
			for corner in [Vector2(0, first), Vector2(0, next), Vector2(1, first),
					Vector2(0, next), Vector2(1, next), Vector2(1, first)]:
				var ring := start.lerp(end, corner.x)
				var direction := Vector3(cos(corner.y), 0, sin(corner.y))
				mesh.set_normal((direction * (end.y - start.y) - Vector3.UP * (end.x - start.x)).normalized())
				mesh.add_vertex(direction * ring.x + Vector3.UP * ring.y)
	shape(parent, mesh.commit(), material, Vector3.ZERO)


func _relief(points: PackedVector2Array, depth: float, center := Vector2(0.045, 0.64), bevel := 0.036) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [Vector2(-depth, 0.86), Vector2(-depth + bevel, 1.0),
		Vector2(depth - bevel, 1.0), Vector2(depth, 0.86)]
	var triangles := Geometry2D.triangulate_polygon(points)
	for side in [0, 3]:
		var ring: Vector2 = rings[side]
		var normal := Vector3.BACK if side == 3 else Vector3.FORWARD
		for index in range(0, triangles.size(), 3):
			_triangle(mesh, _relief_vertex(points[triangles[index]], ring, center),
				_relief_vertex(points[triangles[index + 1]], ring, center),
				_relief_vertex(points[triangles[index + 2]], ring, center), normal)
	var signed_area := 0.0
	for index in range(points.size()):
		signed_area += points[index].cross(points[(index + 1) % points.size()])
	for index in range(points.size()):
		var a := points[index]
		var b := points[(index + 1) % points.size()]
		var edge := b - a
		var outward := Vector3(edge.y, -edge.x, 0.0) * signf(signed_area)
		for layer in range(rings.size() - 1):
			var first := _relief_vertex(a, rings[layer], center)
			var next := _relief_vertex(b, rings[layer], center)
			var first_outer := _relief_vertex(a, rings[layer + 1], center)
			var next_outer := _relief_vertex(b, rings[layer + 1], center)
			_triangle(mesh, first, next, first_outer, outward)
			_triangle(mesh, next, next_outer, first_outer, outward)
	return mesh.commit()


func _relief_vertex(point: Vector2, ring: Vector2, center: Vector2) -> Vector3:
	var inset := center.lerp(point, ring.y)
	return Vector3(inset.x, inset.y, ring.x)


static func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0.0:
		var second := b
		b = c
		c = second
		normal = -normal
	mesh.set_normal(normal)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)
