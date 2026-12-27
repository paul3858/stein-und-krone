extends "res://craft_arena.gd"

const CURRENT = preload("res://forge_current.gdshader")
const RockForms = preload("res://forest_meshes.gd")

var lava: ShaderMaterial
var flow_age := 0.0
var gameplay_materials: Array[ShaderMaterial] = []


func _build_finished() -> void:
	set_process(lava != null)


func _process(delta: float) -> void:
	if motion_allowed and is_visible_in_tree():
		flow_age += delta
		lava.set_shader_parameter("flow_time", flow_age)


func _surfaces(shared: bool) -> Array[ShaderMaterial]:
	var basalt := _stone(Color("#3a3537"), 0.10, shared)
	basalt.set_shader_parameter("ashlar", true)
	var iron := _stone(Color("#5a5550"), 0.68, shared)
	var fire := _stone(Color("#88402a"), 0.05, shared, Color("#ff682b"))
	lava = ShaderMaterial.new()
	lava.shader = CURRENT
	lava.set_shader_parameter("hot", craft.effect)
	var heat := 1.0
	match room_kind:
		Camera.Event.QUEEN_CAPTURE:
			heat = 0.25
		Camera.Event.ROOK_CAPTURE:
			heat = 0.33
		Camera.Event.MATE:
			heat = 0.56
	lava.set_shader_parameter("heat", heat)
	luminous_materials.append(lava)
	if shared:
		room_materials.append(lava)
	return [basalt, iron, fire]


func _gameplay_core() -> void:
	gameplay_materials = _surfaces(false)
	var rock := _stone(Color("#292427"), 0.04, false)
	gameplay_materials.append(rock)
	if not await _build_checkpoint():
		return
	_shell(rock, rock)
	if not await _build_checkpoint():
		return
	_box(assembly, Vector3(11.0, 0.51, 11.0), gameplay_materials[0], Vector3(0, ground + 0.235, 0))
	_box(assembly, Vector3(9.72, 0.32, 9.72), gameplay_materials[1], Vector3(0, ground + 0.62, 0))
	_box(assembly, Vector3(7.5, 1.59, 7.5), gameplay_materials[0], Vector3(0, ground + 1.49, 0))


func _gameplay() -> void:
	var basalt := gameplay_materials[0]
	var iron := gameplay_materials[1]
	var fire := gameplay_materials[2]
	var rock := gameplay_materials[3]
	var slag := _stone(Color("#5a4944"), 0.09, false)
	for side in range(4):
		if not await _build_checkpoint():
			return
		var wall := _wall_angle(side)
		for lane in [-1, 1]:
			_box(wall, Vector3(1.06, 0.08, 12.6), lava, Vector3(lane * 6.05, ground + 0.038, -7.9))
			_box(wall, Vector3(0.23, 0.24, 12.6), basalt, Vector3(lane * 6.77, ground + 0.14, -7.9))
			_box(wall, Vector3(2.82, 0.41, 5.2), basalt, Vector3(lane * 6.05, ground + 0.36, -9.1))
			for joint in range(6):
				_box(wall, Vector3(0.17, 0.81, 0.18), iron,
					Vector3(lane * 6.05 + 1.15, ground + 0.75, -11.2 + joint * 0.83))
		for span: int in [-1, 0, 1]:
			if not await _build_checkpoint():
				return
			var x := span * 9.0
			_arch(wall, Vector3(x, 3.25, -13.1), 2.55, 0.45, 0.78, 1.30, basalt)
			for offset in [-1, 1]:
				_pillar(wall, Vector3(x + offset * 2.62, ground, -13.05), 1.02, 6.36, rock, iron, basalt)
				_bar(wall, Vector3(x + offset * 1.9, ground, -13.68),
					Vector3(x + offset * 2.18, 1.75, -13.68), 0.072, fire)
				_bar(wall, Vector3(x + offset * 2.18, 1.75, -13.68),
					Vector3(x + offset * 1.79, 3.62, -13.68), 0.054, fire)
			_box(wall, Vector3(4.44, 0.22, 1.1), iron, Vector3(x, 6.94, -13.52))
			_foundry_back(wall, Vector3(x, ground, -13.84), basalt, rock, iron)
		var center := Vector3(0, ground, -9.5)
		var props := _scenery_on(wall, center)
		_forge_hardware(props, Vector3(-3.43, ground, -8.98) - center, 1.40, basalt, iron, fire)
		_forge_hardware(props, Vector3(3.43, ground, -8.98) - center, 1.26, basalt, iron, fire)
		for mould_x: float in [-1.57, 1.57]:
			_casting_mould(props, Vector3(mould_x, ground, -8.30) - center, basalt, iron, fire)
		_channel_irons(wall, Vector3(0, ground + 0.18, -6.86), 1.62, iron, fire)
		_lamp(wall.to_global(Vector3(0, 0.48, -9.0)), craft.effect, 0.80, 5.6)
		_smelting_bay(props, Vector3(0.65, ground, -10.52) - center, 1.20, basalt, iron, fire)
		_basalt_spurs(props, Vector3(-3.31, ground, -12.06) - center, 1.25, rock, slag, side * 0.66)
		_basalt_spurs(props, Vector3(4.44, ground, -11.42) - center, 1.0, rock, slag, side * 0.77 + 0.8)
		_rubble(props, Vector3(-4.68, ground, -7.33) - center, 0.92, rock, slag)
		_rubble(props, Vector3(3.84, ground, -6.16) - center, 0.69, rock, slag)
		await _finish_scenery_group(props)
		if not _can_build():
			return
		if side % 2 == 0:
			_air_particles(wall.to_global(Vector3(-5.95, ground + 0.34, -7.81)), Vector3(0.66, 0.28, 2.4),
				Vector3(0.12, 1, 0.09), Color(1.0, 0.48, 0.23, 0.82), 30, 0.084, 0.68)
			var high := wall.to_global(Vector3(-2.70, ground + 5.88, -11.92))
			var low := wall.to_global(Vector3(-0.88, ground + 0.30, -7.89))
			_spot(high, low, Color("#ffb37b"), 1.65, 27.0, side == 0)
			_shaft(high, low, 1.45, Color("#de7147"))


func _closeup() -> void:
	var material := _surfaces(true)
	var basalt := material[0]
	var iron := material[1]
	var fire := material[2]
	_box(assembly, Vector3(18, 8.0, 0.42), basalt, Vector3(0, 3.2, -7.9))
	for side in [-1, 1]:
		_pillar(assembly, Vector3(side * 4.65, ground, -5.5), 1.0, 6.3, basalt, iron, basalt)
		_box(assembly, Vector3(2.9, 0.06, 10.8), lava, Vector3(side * 4.08, ground + 0.036, -2.8))
	match room_kind:
		Camera.Event.ROOK_CAPTURE:
			for side in [-1, 1]:
				_pillar(assembly, Vector3(side * 1.6, ground, -3.64), 0.55, 2.95, iron, basalt, fire)
				_ring(assembly, Vector3(side * 1.61, 1.19, -3.17), 0.34, 0.052, fire, true)
				_bar(assembly, Vector3(side * 1.58, 2.65, -3.60), Vector3(side * 0.42, 2.10, -3.60), 0.18, iron)
			_box(assembly, Vector3(3.86, 0.44, 0.9), iron, Vector3(0, 2.85, -3.62))
			_box(assembly, Vector3(0.63, 1.2, 0.68), iron, Vector3(0, 2.20, -3.51))
			_box(assembly, Vector3(1.6, 0.27, 0.95), iron, Vector3(0, 1.59, -3.51))
			_box(assembly, Vector3(2.62, 0.61, 1.12), basalt, Vector3(0, 0.31, -3.51))
			_box(assembly, Vector3(2.4, 0.04, 0.91), fire, Vector3(0, 0.64, -3.50))
			for side: float in [-1, 1]:
				_forge_hardware(assembly, Vector3(side * 2.34, ground, -3.12), 0.76, basalt, iron, fire)
			_channel_irons(assembly, Vector3(0, ground + 0.033, -1.60), 1.34, iron, fire)
		Camera.Event.PROMOTION:
			_arch(assembly, Vector3(0, 1.59, -3.93), 1.45, 0.35, 0.66, 0.71, iron)
			_box(assembly, Vector3(3.38, 1.59, 0.62), basalt, Vector3(0, 0.8, -4.0))
			_box(assembly, Vector3(1.92, 0.98, 0.65), lava, Vector3(0, 0.99, -3.63))
			_box(assembly, Vector3(2.95, 0.14, 0.90), iron, Vector3(0, 1.60, -3.64))
			_ring(assembly, Vector3(0, 1.17, -3.24), 1.18, 0.13, iron, true)
			_ring(assembly, Vector3(0, 1.17, -3.20), 1.11, 0.027, fire, true)
			for side in [-1, 1]:
				_bar(assembly, Vector3(side * 0.93, 1.37, -3.31), Vector3(side * 0.38, 0.19, -1.78), 0.12, fire)
				_forge_hardware(assembly, Vector3(side * 2.0, ground, -3.36), 0.82, basalt, iron, fire)
			_make_beam(Vector2(2.6, 2.68), craft.effect, -3.06, 1.84)
		Camera.Event.QUEEN_CAPTURE:
			_step(assembly, 2.76, 2.78, 0.12, Vector3(0, ground, -3.83), lava, 20)
			_ring(assembly, Vector3(0, ground + 0.18, -3.83), 2.87, 0.21, basalt)
			_ring(assembly, Vector3(0, ground + 0.24, -3.83), 2.75, 0.036, fire)
			for side in [-1, 1]:
				_box(assembly, Vector3(1.1, 1.44, 1.45), basalt, Vector3(side * 2.92, 0.73, -4.35))
				_box(assembly, Vector3(0.69, 0.08, 0.87), lava, Vector3(side * 2.92, 1.47, -4.35))
				_forge_hardware(assembly, Vector3(side * 2.62, ground, -2.57), 0.86, basalt, iron, fire)
			for i in range(11):
				var angle := 0.14 + i * PI / 10.0
				var bearing := Vector3(cos(angle) * 2.87, ground + 0.22, sin(angle) * 2.87 - 3.83)
				_step(assembly, 0.077, 0.059, 0.081, bearing, iron, 6)
		Camera.Event.MATE:
			_arch(assembly, Vector3(0, 2.56, -4.8), 3.15, 0.37, 0.78, 0.70, basalt)
			for side in [-1, 1]:
				for i in range(5):
					_box(assembly, Vector3(0.40, 0.60, 0.55), basalt, Vector3(side * 2.42, 0.30, -0.75 - i * 0.85))
				_box(assembly, Vector3(0.48, 0.14, 5.03), iron, Vector3(side * 2.42, 0.58, -2.52))
				_box(assembly, Vector3(0.052, 0.04, 4.80), fire, Vector3(side * 2.42, 0.66, -2.52))
				_forge_hardware(assembly, Vector3(side * 2.45, ground, -3.28), 0.97, basalt, iron, fire)
			_make_beam(Vector2(4, 5), craft.effect, -5.3, 2.28)
	var slag := _stone(Color("#4b3b38"), 0.06, true)
	for side: float in [-1, 1]:
		_basalt_spurs(assembly, Vector3(side * 3.64, ground, -5.02), 0.72, basalt, slag, side)
		_rubble(assembly, Vector3(side * 2.44, ground, -1.82), 0.70, basalt, slag)
		_smelting_bay(assembly, Vector3(side * 3.08, ground, -5.50), 0.82, basalt, iron, fire)
	_air_particles(Vector3(-2.54, ground + 0.31, -2.73), Vector3(0.98, 0.14, 1.22),
		Vector3(0.2, 1, 0.08), Color(1.0, 0.48, 0.27, 0.58), 21, 0.061, 0.38)
	_spot(Vector3(-3.3, ground + 3.60, -3.25), Vector3(-0.74, ground, -1.27),
		Color("#ffc18e"), 1.22, 38.0)
	_lamp(Vector3(0, 0.56, -2.64), craft.effect, 1.15, 4.8)


func _foundry_back(parent: Node3D, at: Vector3, basalt: ShaderMaterial, soot: Material,
		iron: Material) -> void:
	_box(parent, Vector3(3.83, 3.14, 0.45), basalt, at + Vector3.UP * 1.57)
	_box(parent, Vector3(3.21, 2.35, 0.32), soot, at + Vector3(0, 1.56, 0.29))
	_arch(parent, at + Vector3(0, 2.38, 0.44), 1.60, 0.22, 0.40, 0.68, basalt, 15)
	for index in range(8):
		var x := (index - 3.5) * 0.40
		_box(parent, Vector3(0.073, 2.31, 0.083), iron, at + Vector3(x, 1.58, 0.53))
	for y in [0.46, 1.39, 2.72]:
		_box(parent, Vector3(3.56, 0.10, 0.14), iron, at + Vector3(0, y, 0.56))
	_lamp(parent.to_global(at + Vector3(0, 1.10, 0.72)), Color("#fa8a53"), 0.46, 3.8)


func _smelting_bay(parent: Node3D, at: Vector3, size: float,
		basalt: ShaderMaterial, steel: ShaderMaterial, ember: ShaderMaterial) -> void:
	var bay := _group(parent, at)
	bay.scale = Vector3.ONE * size
	_box(bay, Vector3(2.78, 0.30, 1.24), basalt, Vector3(0, 0.15, 0))
	_box(bay, Vector3(2.68, 0.22, 0.96), steel, Vector3(0, 1.47, 0))
	_arch(bay, Vector3(0, 0.43, 0.51), 0.79, 0.22, 0.31, 1.11, basalt, 15)
	_box(bay, Vector3(1.80, 1.58, 0.27), basalt, Vector3(0, 0.96, -0.37))
	_box(bay, Vector3(1.24, 0.08, 0.41), lava, Vector3(0, 0.31, 0.31))
	for edge: float in [-1, 1]:
		_box(bay, Vector3(0.48, 1.34, 0.76), basalt, Vector3(edge, 0.78, 0.01))
		_box(bay, Vector3(0.11, 0.81, 0.14), steel, Vector3(edge * 0.97, 0.83, 0.455))
		_bar(bay, Vector3(edge * 0.84, 1.58, -0.03), Vector3(edge * 0.57, 2.05, -0.16), 0.17, steel)
		_bar(bay, Vector3(edge * 0.57, 2.05, -0.16), Vector3(edge * 0.57, 2.65, -0.16), 0.17, steel)
		_ring(bay, Vector3(edge * 1.01, 0.96, 0.55), 0.127, 0.047, ember, true)
	for slot in range(7):
		var x := (slot - 3.0) * 0.16
		_bar(bay, Vector3(x, 0.29, 0.62), Vector3(x, 0.73, 0.62), 0.035, steel)
	_lamp(bay.to_global(Vector3(0, 0.63, 0.88)), Color("#ff843f"), 0.49, 3.1)


func _basalt_spurs(parent: Node3D, base: Vector3, scale_value: float, dark: Material,
		slag: Material, phase: float) -> void:
	for index in range(7):
		var angle := phase + index * 2.39
		var spread := 0.15 + float(index) * 0.19
		var direction := Vector3(cos(angle), 0, sin(angle))
		var foot := base + direction * spread * scale_value
		var height := (1.43 + 0.43 * float((index * 5 + 2) % 6)) * scale_value
		var width := (0.25 + float(index % 3) * 0.11) * scale_value
		var lean := direction * width * 0.46
		var column := RockForms.branch([foot - Vector3.UP * 0.16, foot + Vector3.UP * height * 0.32,
			foot + lean + Vector3.UP * height * 0.81, foot + lean * 1.1 + Vector3.UP * height],
			[width * 1.21, width * 0.95, width * 0.83, width * 0.48], 6, phase + index * 0.23)
		_shape(parent, column, slag if index % 4 == 2 else dark, Vector3.ZERO)


func _rubble(parent: Node3D, at: Vector3, size: float, basalt: Material, slag: Material) -> void:
	for i in range(9):
		var angle := i * 2.4
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * (0.09 + i * 0.11) * size
		var dim := (0.18 + (i % 3) * 0.12) * size
		var block := _box(parent, Vector3(1.47, 0.71, 0.81) * dim, basalt if i % 3 != 0 else slag,
			at + offset + Vector3.UP * dim * 0.27)
		block.rotation = Vector3(0.18 + 0.19 * cos(angle), angle, 0.27 * sin(angle))


func _channel_irons(parent: Node3D, at: Vector3, width: float, steel: Material, ember: Material) -> void:
	_box(parent, Vector3(width + 0.28, 0.055, 0.35), steel, at)
	for step in range(7):
		var x := width * (float(step) / 6.0 - 0.5)
		_box(parent, Vector3(0.022, 0.050, 0.28), ember, at + Vector3(x, 0.029, 0.0))
	for side: float in [-1.0, 1.0]:
		_box(parent, Vector3(width + 0.26, 0.080, 0.032), steel, at + Vector3(0, 0.018, side * 0.16))


func _casting_mould(parent: Node3D, at: Vector3, basalt: Material, steel: Material, ember: Material) -> void:
	var mould := _group(parent, at)
	_box(mould, Vector3(1.40,0.15,0.79), basalt, Vector3(0,0.075,0))
	_box(mould, Vector3(1.22,0.13,0.64), steel, Vector3(0,0.21,0))
	_box(mould, Vector3(1.05,0.025,0.50), ember, Vector3(0,0.282,0))
	for side: float in [-1,1]:
		_box(mould, Vector3(1.23,0.12,0.09), steel, Vector3(0,0.31,side*0.29))
		_box(mould, Vector3(0.10,0.12,0.64), steel, Vector3(side*0.57,0.31,0))
		_ring(mould, Vector3(side*0.74,0.24,0), 0.15, 0.035, steel, true)
	for i in range(3):
		# Solid cast billets rise from the warm mould, with raised stamped ends.
		var x := (i-1)*0.34
		_box(mould, Vector3(0.29,0.13,0.43), basalt, Vector3(x,0.34,0))
		_box(mould, Vector3(0.24,0.047,0.35), steel, Vector3(x,0.425,0))
		_box(mould, Vector3(0.10,0.012,0.07), ember, Vector3(x,0.452,0.09))

func _forge_hardware(parent: Node3D, foot: Vector3, size: float,
		basalt: Material, steel: Material, ember: Material) -> void:
	var bench := _group(parent, foot)
	bench.scale = Vector3.ONE * size
	_box(bench, Vector3(0.98, 0.19, 0.75), basalt, Vector3(0, 0.095, 0))
	_box(bench, Vector3(0.77, 0.61, 0.49), basalt, Vector3(0, 0.395, -0.024))
	_box(bench, Vector3(0.98, 0.13, 0.62), steel, Vector3(0, 0.74, 0))
	for side: float in [-1, 1]:
		_box(bench, Vector3(0.13, 0.55, 0.14), steel, Vector3(side * 0.36, 0.40, 0.239))
		_step(bench, 0.062, 0.052, 0.048, Vector3(side * 0.39, 0.79, 0.21), steel, 6)
	var cover := _box(bench, Vector3(0.51, 0.20, 0.10), steel, Vector3(0, 0.46, 0.286))
	cover.rotation.z = PI / 12.0
	for index in range(6):
		var angle := 2.39 * float(index)
		var ingot := _box(bench, Vector3(0.31, 0.083, 0.14), steel if index % 3 != 1 else ember,
			Vector3(cos(angle) * 0.28, 0.825 + index * 0.007, sin(angle) * 0.19))
		ingot.rotation.y = angle
	_box(bench, Vector3(0.53, 0.029, 0.053), ember, Vector3(0, 0.293, 0.294))

