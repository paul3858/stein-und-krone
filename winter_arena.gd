extends "res://craft_arena.gd"

const Plants = preload("res://forest_meshes.gd")
const WINTER_GLASS = preload("res://winter_glass.gdshader")
var fern: ArrayMesh
var snow_bank: ArrayMesh
var snow: ShaderMaterial
var leaf: ShaderMaterial
var dead_leaf: ShaderMaterial
var frame: ShaderMaterial
var glass: ShaderMaterial
var pane: ShaderMaterial
var lantern: ShaderMaterial
var rose_petal: ShaderMaterial
var porcelain: ShaderMaterial
var frost_brass: ShaderMaterial
var spilled_ice: ArrayMesh
var soil: ShaderMaterial
var winter_wood: ShaderMaterial


func _surfaces(shared: bool) -> void:
	snow = _stone(Color("#afbfca"), 0.02, shared)
	frame = _stone(Color("#42575a"), 0.54, shared)
	glass = _frost(Color("#779ba9"), false, shared)
	pane = _frost(Color("#81a2b1"), true, shared)
	lantern = _stone(Color("#d09856"), 0.09, shared, Color("#ffb358"))
	leaf = Plants.foliage(Color("#475e53"))
	dead_leaf = Plants.foliage(Color("#9fbfc1"))
	rose_petal = _stone(Color("#907078"), 0.06, shared)
	porcelain = _stone(Color("#ccbdb1"), 0.09, shared)
	frost_brass = _stone(Color("#876f56"), 0.53, shared)
	soil = _stone(Color("#4b5150"), 0.02, shared)
	winter_wood = _stone(Color("#6d5f55"), 0.06, shared)
	if not await _build_checkpoint():
		return
	fern = Plants.frond(Plants.broadleaf())
	if not await _build_checkpoint():
		return
	snow_bank = Plants.moss_cushion()
	spilled_ice = _ice_splinter()


func _batch_repeated_details() -> void:
	var groups: Dictionary[Material, Array] = {}
	var inverse := assembly.global_transform.affine_inverse()
	for shape: MeshInstance3D in assembly.find_children("*", "MeshInstance3D", true, false):
		if shape.mesh != fern and shape.mesh != snow_bank:
			continue
		var material := shape.material_override
		if not groups.has(material):
			groups[material] = []
		groups[material].append(inverse * shape.global_transform)
		shape.free()
	for material in groups:
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = snow_bank if material == snow else fern
		var transforms: Array = groups[material]
		mesh.instance_count = transforms.size()
		for index in transforms.size():
			mesh.set_instance_transform(index, transforms[index])
		var detail := MultiMeshInstance3D.new()
		detail.multimesh = mesh
		detail.material_override = material
		assembly.add_child(detail)


func _frost(tint: Color, window: bool, shared: bool) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = WINTER_GLASS
	finish.set_shader_parameter("window", window)
	finish.set_shader_parameter("tint", tint)
	luminous_materials.append(finish)
	if shared:
		room_materials.append(finish)
	return finish


func present(strength: float, bright: bool, polish: Polish) -> void:
	super.present(strength, bright, polish)
	if leaf != null:
		leaf.set_shader_parameter("scene_visibility", strength)
		dead_leaf.set_shader_parameter("scene_visibility", strength)


func set_motion(reduced: bool, breeze: float) -> void:
	super.set_motion(reduced, breeze)
	if leaf != null:
		leaf.set_shader_parameter("breeze", 0.0 if reduced else breeze * 0.45)
		dead_leaf.set_shader_parameter("breeze", 0.0 if reduced else breeze * 0.31)


func _gameplay_core() -> void:
	await _surfaces(false)
	if not await _build_checkpoint():
		return
	_shell(pane, pane)
	if not await _build_checkpoint():
		return
	_box(assembly, Vector3(11.9, 0.26, 11.9), snow, Vector3(0, ground + 0.12, 0))
	_box(assembly, Vector3(10.15, 0.22, 10.15), frame, Vector3(0, ground + 0.30, 0))
	_box(assembly, Vector3(8.7, 1.77, 8.7), snow, Vector3(0, ground + 1.27, 0))


func _gameplay() -> void:
	for side in range(4):
		if not await _build_checkpoint():
			return
		var wall := _wall_angle(side)
		for index in range(-4, 5):
			var x := index * 3.43
			_box(wall, Vector3(0.14, 17.78, 0.24), frame, Vector3(x, 5.79, -14.56))
			_arch(wall, Vector3(x + 1.71, 2.48, -14.47), 1.67, 0.10, 0.19, 1.24, frame, 17)
			_box(wall, Vector3(0.071, 4.7, 0.14), frame, Vector3(x + 1.71, -0.07, -14.43))
			_box(wall, Vector3(3.2, 0.42, 0.58), snow, Vector3(x + 1.71, ground + 0.23, -14.42))
		for y in [-1.85, 0.75, 4.58, 8.36, 11.84]:
			_box(wall, Vector3(29.3, 0.12, 0.28), frame, Vector3(0, y, -14.55))
		for i in range(-4, 5):
			var x := i * 3.43 + 1.71
			_arch(wall, Vector3(x, 0.71, -14.34), 1.35, 0.054, 0.12, 0.68, frame, 17)
			for rib in range(1, 6):
				var angle := rib * PI / 6.0
				_bar(wall, Vector3(x, 0.72, -14.29),
					Vector3(x + cos(angle) * 1.37, 0.71 + sin(angle) * 0.95, -14.29), 0.044, frame)
		var center := Vector3(0, ground, -9.0)
		var plants := _scenery_on(wall, center)
		for row: int in [-1, 1]:
			if not await _build_checkpoint():
				return
			for i in range(-2, 3):
				var z := -6.31 - (i + 2) * 0.91
				var x := row * (4.38 + cos(i * 3.2) * 0.69)
				_fern_bank(plants, Vector3(x, ground, z) - center, 0.61 + 0.12 * (i + 2), i * 0.48)
			var at := Vector3(row * 4.97, ground + 0.34, -5.30)
			_lantern(plants, at - center, 0.77)
			_lamp(wall.to_global(at + Vector3.UP * 0.76), Color("#ffc786"), 0.48, 3.82)
			_botanical_urn(plants, Vector3(row * 2.67, ground, -6.84) - center, 1.26)
			_frost_scatter(plants, Vector3(row * 2.91, ground + 0.015, -6.12) - center, 1.12)
		_iron_tracery(wall, Vector3(0, -0.07, -13.91), 2.97, 0.78)
		if not await _build_checkpoint():
			return
		_planting_bench(plants, Vector3(-2.51, ground, -8.33) - center, 1.21, 0.17 * side)
		_planting_bench(plants, Vector3(2.64, ground, -8.78) - center, 1.14, 0.47 * side + 0.4)
		_planting_bench(plants, Vector3(6.56, ground, -10.19) - center, 1.55, side * 0.45)
		_ice_flower(plants, Vector3(0, ground, -9.75) - center, 1.10)
		if not await _build_checkpoint():
			return
		for i in range(5):
			var drift := Vector3((i - 2.0) * 1.41, ground + 0.031, -10.49 + cos(i * 2.4) * 0.28)
			_snow_drift(plants, drift - center, 0.61 + (i % 3) * 0.17, side * 0.82 + i * 0.44)
		var rail := _group(wall, Vector3(0, ground, -11.11))
		_iron_tracery(rail, Vector3(0, 0.41, 0), 3.32, 0.49)
		for i in range(5):
			var x := (i - 2.0) * 2.83 + sin(i * 2.44 + side) * 0.22
			_overwintering_shrub(plants, Vector3(x, ground, -12.02 - 0.28 * (i % 3)) - center,
				1.13 + float((i + side) % 3) * 0.20, float(i) * 2.39 + side * 0.31)
		await _finish_scenery_group(plants)
		if not _can_build():
			return
		if side % 2 == 0:
			var above := wall.to_global(Vector3(1.02, ground + 6.05, -11.34))
			var toward := wall.to_global(Vector3(-0.74, ground, -6.31))
			_spot(above, toward, Color("#c1def7"), 1.42, 29.0, side == 0)
			_shaft(above, toward, 1.54, Color("#c0d8f3"))
			_air_particles(wall.to_global(Vector3(-0.71, ground + 2.42, -8.67)), Vector3(3.21, 1.14, 0.9),
				Vector3(0.13, -1.0, 0.19), Color(0.86, 0.95, 1.0, 0.67), 38, 0.080, 0.53)


func _closeup() -> void:
	await _surfaces(true)
	if not await _build_checkpoint():
		return
	_box(assembly, Vector3(14.8, 8.3, 0.24), pane, Vector3(0, 3.97, -6.0))
	for i in range(-4, 5):
		_box(assembly, Vector3(0.075, 7.59, 0.15), frame, Vector3(i * 1.38, 3.79, -5.85))
	for y in [0.85, 1.97, 3.18, 5.16]:
		_box(assembly, Vector3(14.4, 0.10, 0.12), frame, Vector3(0, y, -5.83))
	for side in [-1, 1]:
		_fern_bank(assembly, Vector3(side * 2.06, ground, -2.80), 0.84, 0.43 * side)
		_lantern(assembly, Vector3(side * 2.43, ground, -2.6), 0.88)
		_lamp(Vector3(side * 2.43, ground + 0.86, -2.49), Color("#ffc786"), 0.68, 3.35)
	match room_kind:
		Camera.Event.ROOK_CAPTURE:
			for i in range(7):
				var width := 3.05 - i * 0.07
				var at := Vector3(0, ground + i * 0.25, -2.63 - i * 0.36)
				_box(assembly, Vector3(width, 0.31, 0.60), snow, at)
				_box(assembly, Vector3(width - 0.065, 0.04, 0.16), glass, at + Vector3(0, 0.15, 0.21))
			for side in [-1, 1]:
				_bar(assembly, Vector3(side * 1.62, 0.56, -2.39), Vector3(side * 1.37, 2.24, -4.92), 0.09, frame)
				_iron_tracery(assembly, Vector3(side * 1.86, 0.40, -2.53), 0.61, 0.35)
				_frost_scatter(assembly, Vector3(side * 1.57, ground + 0.027, -1.65), 0.79)
		Camera.Event.PROMOTION:
			var center := Vector3(0, ground, -3.48)
			_step(assembly, 1.53, 1.48, 0.17, center, snow, 16)
			_step(assembly, 1.36, 1.46, 0.31, center + Vector3.UP * 0.17, snow, 20)
			_step(assembly, 1.20, 1.35, 0.08, center + Vector3.UP * 0.45, glass, 20)
			_ring(assembly, center + Vector3.UP * 0.55, 1.48, 0.15, snow)
			_step(assembly, 0.29, 0.15, 1.16, center + Vector3.UP * 0.46, snow, 10)
			_ring(assembly, center + Vector3.UP * 1.31, 0.62, 0.17, snow)
			_step(assembly, 0.31, 0.53, 0.11, center + Vector3.UP * 1.22, glass, 14)
			for i in range(12):
				var angle := TAU * float(i) / 12.0
				var edge := center + Vector3(cos(angle) * 1.39, 0.53, sin(angle) * 1.39)
				_icicle(assembly, edge, 0.16 + 0.09 * (i % 3), 0.050 + 0.008 * (i % 4))
			_frost_scatter(assembly, center + Vector3(-1.3, 0.02, 1.31), 0.82)
			_botanical_urn(assembly, center + Vector3(2.04, 0, 0.53), 0.75)
			_make_beam(Vector2(2.42, 4.12), craft.material_light, -3.1, 2.06)
		Camera.Event.QUEEN_CAPTURE:
			for i in range(3):
				var z := -3.27 - i * 0.91
				_arch(assembly, Vector3(0, 1.71, z), 1.7, 0.10, 0.15, 0.83, frame, 27)
				for side in [-1, 1]:
					_box(assembly, Vector3(0.12, 1.71, 0.14), frame, Vector3(side * 1.70, ground + 0.86, z))
					_rose(assembly, Vector3(side * (1.25 + 0.18 * i), 0.53 + 0.22 * i, z + 0.39))
					if i < 2:
						_iron_tracery(assembly, Vector3(side * 1.20, ground + 0.22, z - 0.11), 0.74, 0.31)
						_frost_scatter(assembly, Vector3(side * 1.52, ground + 0.019, z + 0.56), 0.60)
			_step(assembly, 1.78, 1.86, 0.12, Vector3(0, ground, -3.62), snow, 14)
		Camera.Event.MATE:
			for i in range(6):
				var angle := TAU * float(i) / 6.0
				var bow := _group(assembly, Vector3(0, 1.76, -4.32), angle)
				_arch(bow, Vector3.ZERO, 3.1, 0.075, 0.18, 0.76, frame, 29)
			for i in range(3):
				var height := 1.95 + i * 0.51
				_ring(assembly, Vector3(0, height, -4.32), 3.0 - i * 0.36, 0.08, snow)
			_ring(assembly, Vector3(0, 3.8, -4.30), 0.64, 0.096, lantern)
			for side: float in [-1, 1]:
				_iron_tracery(assembly, Vector3(side * 2.42, ground + 0.38, -3.07), 1.18, 0.58)
				_botanical_urn(assembly, Vector3(side * 2.65, ground, -2.63), 0.91)
			for i in range(7):
				var angle := lerpf(0.09, PI - 0.09, float(i) / 6.0)
				_icicle(assembly, Vector3(cos(angle) * 2.6, sin(angle) * 0.74 + 1.72, -3.71),
					0.19 + 0.07 * (i % 3), 0.043)
			_make_beam(Vector2(4.3, 4.7), craft.material_light, -4.71, 2.20)
	for side: float in [-1, 1]:
		_planting_bench(assembly, Vector3(side * 3.06, ground, -3.72 - 0.27 * side), 0.84, 0.31 * side)
		_snow_drift(assembly, Vector3(side * 2.06, ground + 0.029, -2.40), 0.73, 1.47 * side)
	_spot(Vector3(2.47, ground + 3.90, -4.13), Vector3(0.71, ground, -1.6), Color("#c0e0fc"), 1.26, 32.0)
	_shaft(Vector3(2.64, ground + 3.74, -3.94), Vector3(0.93, ground, -1.83), 1.26, Color("#b7d6ef"))
	_air_particles(Vector3(-2.07, ground + 1.52, -2.66), Vector3(0.8, 0.82, 0.77),
		Vector3(0.2, -1.0, 0.15), Color(0.86, 0.94, 1.0, 0.57), 25, 0.065, 0.39)


func _ice_flower(parent: Node3D, at: Vector3, size: float) -> void:
	var sculpture := _group(parent, at)
	sculpture.scale = Vector3.ONE*size
	_step(sculpture, 0.66, 0.60, 0.14, Vector3.ZERO, frame, 12)
	_step(sculpture, 0.58, 0.45, 0.18, Vector3.UP*0.14, snow, 12)
	_ring(sculpture, Vector3.UP*0.31, 0.45, 0.038, frost_brass)
	# Two whorls of faceted ice petals surround the taller central crystal.
	for tier in range(2):
		var count := 7 if tier == 0 else 5
		for i in range(count):
			var angle := TAU*float(i)/count + tier*0.47
			var radial := Vector3(cos(angle),0,sin(angle))
			var direction := (radial*(0.78 if tier == 0 else 0.43)+Vector3.UP).normalized()
			var length := 0.75 if tier == 0 else 0.92
			var petal := _shape(sculpture, spilled_ice, glass, Vector3.UP*0.30+radial*0.11+direction*length*0.43)
			petal.quaternion = Quaternion(Vector3.UP,direction)
			petal.scale = Vector3(0.60,length,0.60)
	var heart := _shape(sculpture, spilled_ice, lantern, Vector3.UP*0.84)
	heart.scale = Vector3(0.42,0.86,0.42)

func _snow_drift(parent: Node3D, at: Vector3, size: float, phase: float) -> void:
	for index in range(3):
		var angle := phase + index * 2.4
		var drift := _shape(parent, snow_bank, snow, at + Vector3(cos(angle) * 0.46, 0.02, sin(angle) * 0.42) * size)
		drift.scale = Vector3(0.81 + 0.20 * index, 0.28 + 0.044 * index, 0.82) * size
		drift.rotation.y = angle


func _overwintering_shrub(parent: Node3D, at: Vector3, size: float, phase: float) -> void:
	var plant := _group(parent, at)
	plant.scale = Vector3.ONE * size
	_step(plant, 0.34, 0.29, 0.095, Vector3.ZERO, frame, 12)
	_step(plant, 0.27, 0.43, 0.34, Vector3.UP * 0.09, porcelain, 14)
	_step(plant, 0.39, 0.41, 0.051, Vector3.UP * 0.429, soil, 14)
	_ring(plant, Vector3.UP * 0.469, 0.44, 0.055, frost_brass)
	for stalk in range(5):
		var angle := phase + stalk * 2.399
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var foot := Vector3.UP * 0.453 + out * 0.12
		var shoulder := foot + out * (0.17 + stalk * 0.022) + Vector3.UP * 0.45
		var tip := shoulder + out * 0.08 + Vector3.UP * (0.29 + float(stalk % 3) * 0.17)
		var stem := Plants.branch([foot, foot.lerp(shoulder, 0.53), shoulder, tip],
			[0.027, 0.022, 0.015, 0.004], 6)
		_shape(plant, stem, winter_wood, Vector3.ZERO)
		for shoot in range(3):
			var spread := 0.16 + shoot * 0.077
			var origin := shoulder.lerp(tip, float(shoot) * 0.25)
			var fan := _shape(plant, fern, leaf if shoot != 2 else dead_leaf, origin)
			fan.scale = Vector3(0.50, 0.98, 0.61) * (0.36 - shoot * 0.045)
			fan.rotation = Vector3(spread + 0.33, angle + PI * 0.5 + 0.89 * float(shoot % 2), 0.17)


func _planting_bench(parent: Node3D, at: Vector3, size: float, phase: float) -> void:
	var bench := _group(parent, at)
	bench.rotation.y = 0.09 * sin(phase)
	bench.scale = Vector3.ONE * size
	_box(bench, Vector3(2.40, 0.15, 0.72), winter_wood, Vector3(0, 0.48, 0))
	_box(bench, Vector3(2.32, 0.12, 0.65), soil, Vector3(0, 0.57, 0))
	for side: float in [-1, 1]:
		_box(bench, Vector3(2.47, 0.086, 0.075), frame, Vector3(0, 0.59, side * 0.35))
		_box(bench, Vector3(0.078, 0.09, 0.73), frame, Vector3(side * 1.19, 0.59, 0))
		for z: float in [-0.29, 0.29]:
			_bar(bench, Vector3(side * 0.91, 0, z * 1.13), Vector3(side * 1.07, 0.47, z), 0.095, frame)
		_bar(bench, Vector3(side * 0.79, 0.105, 0.31), Vector3(side * 1.05, 0.39, 0.31), 0.061, frame)
	_iron_tracery(bench, Vector3(0, 0.27, 0.33), 1.72, 0.22)
	for i in range(5):
		var x := (i - 2.0) * 0.42
		var root := Vector3(x, 0.628, sin(i * 2.39 + phase) * 0.123)
		var plant_size := 0.45 + float((i * 3) % 4) * 0.095
		for frond in range(3):
			var angle := phase + TAU * float(frond) / 3.0 + i * 1.07
			var blade := _shape(bench, fern, leaf if frond != 1 else dead_leaf,
				root + Vector3(cos(angle) * 0.08, 0, sin(angle) * 0.067))
			blade.scale = Vector3(0.48, 0.81, 0.63) * plant_size
			blade.rotation = Vector3(0.42 + i * 0.047, angle + PI * 0.5, 0.17 * sin(angle))
		if i % 2 == 0:
			_rose(bench, root + Vector3(0.10, 0.38 + 0.039 * (i % 3), 0.06))
		else:
			_snow_drift(bench, root, 0.25, phase + float(i))


func _botanical_urn(parent: Node3D, at: Vector3, size: float) -> void:
	_step(parent, 0.32 * size, 0.25 * size, 0.11 * size, at, frame, 12)
	_step(parent, 0.20 * size, 0.32 * size, 0.30 * size, at + Vector3.UP * 0.11 * size, porcelain, 14)
	_step(parent, 0.33 * size, 0.32 * size, 0.081 * size, at + Vector3.UP * 0.41 * size, porcelain, 14)
	_ring(parent, at + Vector3.UP * 0.49 * size, 0.341 * size, 0.022 * size, frost_brass)
	for i in range(5):
		var phase := TAU * float(i) / 5.0
		var spread := Vector3(cos(phase), 0.0, sin(phase))
		var sprig := _shape(parent, fern, dead_leaf if i % 2 == 0 else leaf,
			at + (Vector3.UP * 0.49 + spread * 0.13) * size)
		sprig.rotation = Vector3(0.48 + 0.11 * (i % 3), phase + PI * 0.5, 0.07)
		sprig.scale = Vector3(0.63, 0.90, 0.64) * size
		var seam := _box(parent, Vector3(0.075, 0.12, 0.018) * size, frost_brass, at + (spread * 0.316 + Vector3.UP * 0.38) * size)
		seam.rotation = Vector3(0.03, PI * 0.5 - phase, PI * 0.25)


func _iron_tracery(parent: Node3D, at: Vector3, width: float, lift: float) -> void:
	_box(parent, Vector3(width + 0.11, 0.052, 0.064), frame, at)
	_box(parent, Vector3(width + 0.11, 0.052, 0.064), frame, at + Vector3.UP * lift)
	for i in range(3):
		var x := at.x + (i - 1) * width / 3.0
		_arch(parent, Vector3(x, at.y + lift * 0.15, at.z), width * 0.153, 0.028, 0.045,
			lift / maxf(0.10, width) * 3.6, frame, 9)
		_ring(parent, Vector3(x, at.y + lift * 0.51, at.z + 0.023), lift * 0.122, 0.032, frost_brass, true)


func _ice_splinter() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var peak := Vector3(0.14, 0.69, -0.09)
	var lower := Vector3(-0.02, -0.44, 0.05)
	for i in range(5):
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		var left := Vector3(cos(a) * 0.22, sin(a * 2.0) * 0.11, sin(a) * 0.22)
		var right := Vector3(cos(b) * 0.22, sin(b * 2.0) * 0.11, sin(b) * 0.22)
		for p in [peak, right, left, lower, left, right]:
			mesh.add_vertex(p)
	mesh.generate_normals()
	return mesh.commit()


func _icicle(parent: Node3D, origin: Vector3, height: float, width: float) -> void:
	var piece := _shape(parent, spilled_ice, glass, origin - Vector3.UP * height * 0.44)
	piece.scale = Vector3(width * 3.6, height, width * 3.0)
	piece.rotation = Vector3(0.19, 0.58, PI)


func _frost_scatter(parent: Node3D, at: Vector3, scale: float) -> void:
	for i in range(7):
		var angle := 2.4 * float(i)
		var radius := 0.12 + i * 0.087
		var chip := _shape(parent, spilled_ice, glass if i % 3 != 0 else snow,
			at + Vector3(cos(angle) * radius, 0.049, sin(angle) * radius) * scale)
		chip.scale = Vector3(0.21, 0.12 + 0.031 * (i % 3), 0.34) * scale
		chip.rotation = Vector3(0.25, angle, 1.14 + 0.11 * (i % 3))


func _fern_bank(parent: Node3D, at: Vector3, size: float, phase: float) -> void:
	for i in range(4):
		var angle := i * TAU / 4.0 + phase
		var drift := _shape(parent, snow_bank, snow, at + Vector3(cos(angle) * 0.24, 0.014, sin(angle) * 0.26) * size)
		drift.scale = Vector3(0.57 + 0.08 * i, 0.21, 0.65) * size
		drift.rotation.y = angle
	for i in range(8):
		var angle := i * TAU / 8.0 + phase
		var sprig := _shape(parent, fern, dead_leaf if i % 3 == 0 else leaf,
			at + Vector3(cos(angle) * 0.15, 0.075, sin(angle) * 0.16))
		sprig.rotation.y = angle
		sprig.rotation.x = 0.21 + 0.16 * (i % 3)
		sprig.scale = Vector3(0.78, 1.0, 0.83) * size * (0.68 + 0.12 * (i % 3))


func _lantern(parent: Node3D, at: Vector3, size: float) -> void:
	_step(parent, 0.31 * size, 0.22 * size, 0.24 * size, at, frame, 8)
	_step(parent, 0.16 * size, 0.15 * size, 0.35 * size, at + Vector3.UP * size * 0.25, lantern, 8)
	_step(parent, 0.24 * size, 0.055 * size, 0.19 * size, at + Vector3.UP * size * 0.61, frame, 8)
	for i in range(4):
		var phase := i * PI * 0.5 + PI * 0.25
		var foot := at + Vector3(cos(phase) * 0.19, 0.24, sin(phase) * 0.19) * size
		_bar(parent, foot, foot + Vector3.UP * 0.37 * size, 0.036 * size, frame)


func _rose(parent: Node3D, at: Vector3) -> void:
	var bloom := SphereMesh.new()
	bloom.radial_segments = 12
	bloom.rings = 6
	bloom.radius = 0.13
	bloom.height = 0.17
	for ring in range(3):
		for index in range(5):
			var angle := index * TAU / 5.0 + ring * 0.54
			var depth := 1.0 - ring * 0.26
			var detail := _shape(parent, bloom, snow if ring == 0 and index % 2 == 0 else rose_petal,
				at + Vector3(cos(angle) * 0.096 * depth, sin(angle) * 0.096 * depth, ring * 0.054))
			detail.rotation.z = angle
			detail.scale = Vector3(1.0, 0.73, 0.53) * depth
	_bar(parent, at - Vector3.UP * 0.43, at, 0.027, leaf)

