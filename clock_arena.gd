extends "res://craft_arena.gd"

@export var wheel_speed := 0.20
@export var pendulum_speed := 1.34

var brass: ShaderMaterial
var bronze: ShaderMaterial
var timber: ShaderMaterial
var glass: ShaderMaterial
var wheels: Array[Node3D] = []
var speeds: Array[float] = []
var pendulum: Node3D
var phase := 0.0
var regulators: Array[Node3D] = []
var intro_drive_speed := 1.0

## The match entrance may wind up the mechanism without changing its normal speed.
func set_intro_drive_speed(value: float) -> void:
	intro_drive_speed = clampf(value, 0.0, 1.0)


func _build_finished() -> void:
	if craft != null:
		wheel_speed = craft.mechanism_speed
	set_process(not wheels.is_empty() or pendulum != null or not regulators.is_empty())


func _process(delta: float) -> void:
	if not motion_allowed or not is_visible_in_tree():
		return
	delta *= (1.0 if closed_interior else 0.53) * intro_drive_speed
	phase += delta
	for i in range(wheels.size()):
		wheels[i].rotation.z += speeds[i] * wheel_speed * delta
	if pendulum != null:
		pendulum.rotation.z = sin(phase * pendulum_speed) * 0.23
	for i in range(regulators.size()):
		regulators[i].rotation.z = sin(phase * pendulum_speed + i * 0.73) * 0.19


func _surfaces(shared: bool) -> void:
	brass = _stone(Color("#83643e") if shared else Color("#a37c46"), 0.53 if shared else 0.70, shared)
	bronze = _stone(Color("#624938"), 0.57, shared)
	timber = _stone(Color("#3d2c26"), 0.13, shared)
	timber.set_shader_parameter("ashlar", true)
	glass = _stone(Color("#947b58"), 0.23, shared, Color("#ffca79"))


func _gameplay_core() -> void:
	_surfaces(false)
	_shell(timber, timber)
	if not await _build_checkpoint():
		return
	_step(assembly, 6.68, 6.68, 0.26, Vector3(0, ground, 0), bronze, 32)
	_ring(assembly, Vector3(0, ground + 0.27, 0), 6.48, 0.11, brass)
	_step(assembly, 5.87, 5.69, 0.37, Vector3(0, ground + 0.26, 0), brass, 32)
	_box(assembly, Vector3(7.74, 1.60, 7.74), timber, Vector3(0, ground + 1.42, 0))
	for i in range(40):
		if not await _build_checkpoint():
			return
		var a := i * TAU / 40.0
		var rivet := Vector3(cos(a) * 6.03, ground + 0.28, sin(a) * 6.03)
		_step(assembly, 0.053, 0.044, 0.029, rivet, brass, 6)


func _gameplay() -> void:
	for side in range(4):
		if not await _build_checkpoint():
			return
		var wall := _wall_angle(side)
		for x in [-10.2, -4.2, 3.9, 10.3]:
			_pillar(wall, Vector3(x, ground, -13.6), 0.63, 13.4, bronze, timber, brass)
		_box(wall, Vector3(29.2, 0.21, 0.57), bronze, Vector3(0, 3.28, -13.56))
		_box(wall, Vector3(29.2, 0.12, 0.53), brass, Vector3(0, 3.44, -13.53))
		var axle := _group(_detail_parent(), Vector3.ZERO, PI * side * 0.5)
		_wheel(axle, Vector3(-3.13, -0.34, -12.22), 2.67, 34, 1.0, brass)
		if not await _build_checkpoint():
			return
		_wheel(axle, Vector3(1.23, -0.07, -12.22), 1.70, 20, -1.57, bronze)
		_wheel(axle, Vector3(3.96, 0.84, -12.22), 1.18, 14, 2.29, brass)
		_wheel(axle, Vector3(-7.52, -1.38, -11.93), 1.83, 23, -1.48, bronze)
		if not await _build_checkpoint():
			return
		_box(wall, Vector3(8.7, 0.38, 0.24), bronze, Vector3(0, -0.38, -12.51))
		var center := Vector3(0, ground, -8.4)
		var props := _scenery_on(wall, center)
		for sign_value in [-1, 1]:
			_box(wall, Vector3(1.25, 0.075, 0.34), glass, Vector3(sign_value * 6.65, 0.26, -6.70))
			_box(wall, Vector3(1.43, 0.42, 0.47), bronze, Vector3(sign_value * 6.65, 0.05, -6.70))
			_bearing_pedestal(props, Vector3(sign_value * 4.82, ground, -6.27) - center, 1.18)
		_gauge_panel(props, Vector3(0, ground + 0.20, -7.18) - center, 1.24)
		_hourglass(props, Vector3(0, ground, -9.48) - center)
		_lamp(wall.to_global(Vector3(0, 0.36, -7.52)), craft.material_light, 0.78, 6.1)
		_drive_frame(props, Vector3(-2.41, ground, -8.84) - center, 1.28)
		_drive_frame(props, Vector3(3.49, ground, -9.60) - center, 1.39)
		await _finish_scenery_group(props)
		if not _can_build():
			return
		if not await _build_checkpoint():
			return
		for i in range(3):
			_service_grate(wall, Vector3(-2.61 + i * 2.61, ground + 0.035, -6.31 - 0.24 * (i % 2)), 1.0)
		_regulator(axle, Vector3(1.94, ground + 1.49, -8.28), 0.85)
		if side % 2 == 0:
			var source := wall.to_global(Vector3(-3.43, ground + 5.18, -10.21))
			var pool := wall.to_global(Vector3(0.69, ground, -7.22))
			_spot(source, pool, Color("#ffcd8e"), 1.58, 25.0, side == 0)
			_shaft(source, pool, 1.27, Color("#d0a272"))
			_air_particles(wall.to_global(Vector3(-2.19, ground + 2.12, -9.02)), Vector3(1.68, 0.80, 1.05),
				Vector3(0.7, 0.21, 0.38).normalized(), Color(0.96, 0.78, 0.52, 0.52), 22, 0.068, 0.27)


func _closeup() -> void:
	_surfaces(true)
	_box(assembly, Vector3(16, 8, 0.39), timber, Vector3(0, 3.8, -6.25))
	for x in [-4.3, -2.5, 2.5, 4.3]:
		_pillar(assembly, Vector3(x, ground, -5.74), 0.32, 5.55, brass, timber, bronze)
		_box(assembly, Vector3(0.43, 0.17, 0.23), glass, Vector3(x, 1.85, -5.51))
	for y in [0.26, 3.53, 5.62]:
		_box(assembly, Vector3(13.6, 0.12, 0.59), bronze, Vector3(0, y, -5.52))
	match room_kind:
		Camera.Event.ROOK_CAPTURE:
			_wheel(self, Vector3(-1.62, 1.38, -3.51), 1.41, 24, 1.0, brass)
			_wheel(self, Vector3(0.76, 1.49, -3.51), 1.02, 17, -1.41, bronze)
			_wheel(self, Vector3(2.25, 0.72, -3.51), 0.70, 12, 2.0, brass)
			_wheel(self, Vector3(1.72, 2.55, -3.61), 0.48, 12, 2.0, brass)
			_bearing_pedestal(assembly, Vector3(-2.39, ground, -2.37), 0.96)
			_bearing_pedestal(assembly, Vector3(2.27, ground, -2.81), 0.71)
			_gauge_panel(assembly, Vector3(0.27, ground + 0.16, -2.25), 1.04)
		Camera.Event.PROMOTION:
			for side in [-1, 1]:
				_pillar(assembly, Vector3(side * 1.31, ground, -3.20), 0.26, 3.30, brass, bronze, glass)
				_bar(assembly, Vector3(side * 0.62, 2.32, -3.07), Vector3(side * 0.62, 0.37, -3.07), 0.044, bronze)
			_box(assembly, Vector3(2.96, 0.20, 0.82), bronze, Vector3(0, 3.31, -3.12))
			_box(assembly, Vector3(2.76, 0.17, 0.81), bronze, Vector3(0, 0.31, -3.12))
			_wheel(self, Vector3(0, 2.97, -3.02), 0.59, 18, 1.52, brass)
			_wheel(self, Vector3(-0.88, 2.86, -3.02), 0.34, 11, -2.35, bronze)
			for side: float in [-1.0, 1.0]:
				_spring_box(assembly, Vector3(side * 1.57, ground, -2.58), 0.82)
			_gauge_panel(assembly, Vector3(0, ground + 0.19, -2.78), 1.18)
			_make_beam(Vector2(1.88, 3.51), craft.material_light, -3.13, 1.92)
		Camera.Event.QUEEN_CAPTURE:
			_arch(assembly, Vector3(0, 2.0, -4.8), 2.65, 0.23, 0.42, 0.79, brass, 24)
			pendulum = _group(self, Vector3(0, 3.68, -3.31))
			_bar(pendulum, Vector3.ZERO, Vector3(0, -3.15, 0), 0.095, brass)
			_ring(pendulum, Vector3(0, -2.83, 0), 0.86, 0.15, brass, true)
			_ring(pendulum, Vector3(0, -2.83, -0.074), 0.68, 0.093, bronze, true)
			_ring(pendulum, Vector3(0, -2.83, 0.020), 0.50, 0.024, glass, true)
			for i in range(12):
				var phase_tick := TAU * float(i) / 12.0
				var ray := Vector3(cos(phase_tick), sin(phase_tick), 0)
				var bob := Vector3(0, -2.83, 0.034)
				_bar(pendulum, bob + ray * 0.53, bob + ray * 0.61, 0.021, bronze)
			_bearing_pedestal(assembly, Vector3(-2.13, ground, -2.57), 0.78)
			_bearing_pedestal(assembly, Vector3(2.36, ground, -2.83), 0.73)
			_wheel(self, Vector3(-2.28, 1.14, -4.27), 0.65, 16, -1.19, bronze)
			_wheel(self, Vector3(2.27, 1.14, -4.28), 0.65, 16, 1.19, bronze)
			_merge_static(pendulum, true)
		Camera.Event.MATE:
			var center := Vector3(0, 1.64, -4.34)
			for i in range(60):
				var angle := i * TAU / 60.0
				var axis := Vector3(cos(angle), sin(angle), 0.0)
				var long_mark := i % 5 == 0
				_bar(assembly, center + axis * (1.83 if long_mark else 1.94),
					center + axis * 2.03, 0.055 if long_mark else 0.022, glass)
			_ring(assembly, center, 2.18, 0.076, brass, true)
			_ring(assembly, center + Vector3.FORWARD * 0.18, 1.63, 0.084, bronze, true)
			_wheel(self, center + Vector3.BACK * 0.07, 0.57, 22, -1.1, brass)
			_bar(assembly, center + Vector3.BACK * 0.19, center + Vector3(0.28, 1.70, 0.19), 0.074, glass)
			_bar(assembly, center + Vector3.BACK * 0.24, center + Vector3(-1.13, 0.62, 0.24), 0.117, brass)
			for side: float in [-1, 1]:
				_spring_box(assembly, Vector3(side * 2.43, ground, -2.73), 1.04)
				_gauge_panel(assembly, Vector3(side * 1.85, ground + 0.17, -3.48), 0.91)
			_make_beam(Vector2(3.83, 4.11), craft.material_light, -4.60, 2.28)
	for side: float in [-1, 1]:
		_drive_frame(assembly, Vector3(side * 3.03, ground, -4.43 - side * 0.17), 0.85)
		_service_grate(assembly, Vector3(side * 1.69, ground + 0.026, -1.74), 0.79)
		_regulator(self, Vector3(side * 2.74, ground + 1.36, -3.65), 0.76)
	_spot(Vector3(-1.91, ground + 3.83, -4.0), Vector3(0.69, ground, -1.73), Color("#ffcc8d"), 1.42, 33.0)
	_shaft(Vector3(-1.96, ground + 3.63, -4.0), Vector3(0.84, ground, -1.4), 1.54, Color("#dbb467"))
	_air_particles(Vector3(-2.34, ground + 1.35, -2.96), Vector3(0.91, 0.75, 0.79),
		Vector3(0.71, 0.15, 0.17).normalized(), Color(0.96, 0.82, 0.63, 0.47), 21, 0.064, 0.21)
	_lamp(Vector3(0, 1.63, -3.78), craft.material_light, 1.04, 4.2)


func _drive_frame(parent: Node3D, at: Vector3, size: float) -> void:
	var rack := _group(parent, at)
	rack.scale = Vector3.ONE * size
	_box(rack, Vector3(2.82, 0.144, 0.99), timber, Vector3(0, 0.069, 0))
	_box(rack, Vector3(2.78, 0.096, 0.90), bronze, Vector3(0, 0.14, 0))
	_box(rack, Vector3(2.61, 0.105, 0.16), brass, Vector3(0, 1.59, 0.14))
	for side: float in [-1, 1]:
		_box(rack, Vector3(0.23, 1.47, 0.27), bronze, Vector3(side * 1.20, 0.88, 0.13))
		_box(rack, Vector3(0.14, 1.32, 0.11), brass, Vector3(side * 1.22, 0.87, 0.283))
		_bar(rack, Vector3(side * 1.10, 0.23, 0.09), Vector3(side * 0.66, 0.77, 0.11), 0.082, bronze)
		_ring(rack, Vector3(side * 1.20, 0.62, 0.37), 0.148, 0.036, brass, true)
		_ring(rack, Vector3(side * 0.71, 1.20, 0.32), 0.215, 0.048, bronze, true)
		_box(rack, Vector3(0.24, 0.072, 0.21), glass, Vector3(side * 0.78, 0.24, 0.28))
	for i in range(5):
		var x := (i - 2.0) * 0.46
		_bar(rack, Vector3(x, 0.21, 0.12), Vector3(x + 0.19, 0.66, 0.04), 0.055, bronze)
		_box(rack, Vector3(0.22, 0.10, 0.31), brass, Vector3(x, 0.33, 0.016))
	for y in [0.61, 1.19]:
		_bar(rack, Vector3(-1.22, y, 0.055), Vector3(1.22, y, 0.055), 0.11, bronze)


func _service_grate(parent: Node3D, at: Vector3, size: float) -> void:
	var inset := _group(parent, at)
	inset.scale = Vector3.ONE * size
	_box(inset, Vector3(1.49, 0.028, 0.76), timber, Vector3.ZERO)
	for side: float in [-1, 1]:
		_box(inset, Vector3(1.51, 0.028, 0.042), brass, Vector3(0, 0.024, side * 0.37))
		_box(inset, Vector3(0.046, 0.027, 0.76), brass, Vector3(side * 0.74, 0.024, 0))
	for i in range(11):
		var x := (i - 5.0) * 0.128
		_box(inset, Vector3(0.042, 0.040, 0.71), bronze, Vector3(x, 0.035, 0))
		if i % 3 == 2:
			_box(inset, Vector3(0.069, 0.026, 0.37), glass, Vector3(x + 0.06, 0.018, 0))


func _regulator(parent: Node3D, at: Vector3, size: float) -> void:
	var lever := _group(parent, at)
	lever.scale = Vector3.ONE * size
	_bar(lever, Vector3(0, 0.02, 0.16), Vector3(0.31, -0.61, 0.17), 0.068, brass)
	_bar(lever, Vector3(0, 0.02, 0.16), Vector3(-0.31, -0.61, 0.17), 0.068, brass)
	_ring(lever, Vector3(0, -0.59, 0.17), 0.35, 0.065, bronze, true)
	_ring(lever, Vector3(0, -0.59, 0.22), 0.16, 0.04, brass, true)
	_box(lever, Vector3(0.19, 0.14, 0.12), glass, Vector3(0, -0.56, 0.17))
	_merge_static(lever, true)
	regulators.append(lever)


func _wheel(parent: Node3D, at: Vector3, radius: float, teeth: int, speed: float, material: Material) -> void:
	var wheel := _group(parent, at)
	_shape(wheel, Drives.gear(radius, teeth, radius * 0.15), material, Vector3.ZERO)
	for i in range(4):
		var axis := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0.0)
		_bar(wheel, axis * radius * 0.59, -axis * radius * 0.59, radius * 0.095, material)
	_ring(wheel, Vector3.BACK * radius * 0.11, radius * 0.63, radius * 0.025, bronze, true)
	_ring(wheel, Vector3.BACK * radius * 0.09, radius * 0.24, radius * 0.07, brass, true)
	_merge_static(wheel, true)
	wheels.append(wheel)
	speeds.append(speed)


func _hourglass(parent: Node3D, at: Vector3) -> void:
	var instrument := _group(parent, at)
	_step(instrument, 0.52, 0.52, 0.12, Vector3.ZERO, timber, 12)
	_step(instrument, 0.47, 0.42, 0.11, Vector3.UP*0.12, bronze, 12)
	_ring(instrument, Vector3.UP*0.22, 0.42, 0.045, brass)
	# Two turned glass bulbs are held in a four-post brass frame.
	_step(instrument, 0.27, 0.055, 0.36, Vector3.UP*0.24, glass, 12)
	_step(instrument, 0.055, 0.27, 0.36, Vector3.UP*0.60, glass, 12)
	_ring(instrument, Vector3.UP*0.60, 0.088, 0.026, brass)
	for i in range(4):
		var angle := TAU*float(i)/4.0 + PI*0.25
		var post := Vector3(cos(angle)*0.36,0,sin(angle)*0.36)
		_bar(instrument, post+Vector3.UP*0.21, post+Vector3.UP*1.01, 0.050, brass)
		_step(instrument, 0.063, 0.063, 0.05, post+Vector3.UP*0.25, bronze, 8)
	_step(instrument, 0.41, 0.44, 0.10, Vector3.UP*0.96, bronze, 12)
	_step(instrument, 0.44, 0.33, 0.07, Vector3.UP*1.06, brass, 12)
	_step(instrument, 0.14, 0.07, 0.11, Vector3.UP*1.13, glass, 8)

func _bearing_pedestal(parent: Node3D, at: Vector3, size: float) -> void:
	var bearing := _group(parent, at)
	bearing.scale = Vector3.ONE * size
	_box(bearing, Vector3(0.87, 0.13, 0.48), bronze, Vector3(0, 0.065, 0))
	_box(bearing, Vector3(0.61, 0.48, 0.33), timber, Vector3(0, 0.26, 0))
	_arch(bearing, Vector3(0, 0.36, 0.19), 0.27, 0.068, 0.11, 0.67, brass, 13)
	_ring(bearing, Vector3(0, 0.34, 0.244), 0.19, 0.046, bronze, true)
	_ring(bearing, Vector3(0, 0.34, 0.26), 0.11, 0.022, glass, true)
	for side: float in [-1, 1]:
		_box(bearing, Vector3(0.105, 0.29, 0.12), brass, Vector3(side * 0.22, 0.265, 0.188))
		_step(bearing, 0.057, 0.047, 0.042, Vector3(side * 0.36, 0.129, 0.13), brass, 6)


func _gauge_panel(parent: Node3D, at: Vector3, size: float) -> void:
	var panel := _group(parent, at)
	panel.scale = Vector3.ONE * size
	_box(panel, Vector3(0.87, 0.31, 0.21), bronze, Vector3.ZERO)
	_box(panel, Vector3(0.76, 0.248, 0.019), timber, Vector3(0, 0, 0.115))
	for side: float in [-1, 1]:
		var center := Vector3(side * 0.20, 0, 0.129)
		_ring(panel, center, 0.106, 0.016, brass, true)
		for i in range(5):
			var angle := PI * (0.12 + i * 0.19)
			var ray := Vector3(cos(angle), sin(angle), 0)
			_bar(panel, center + ray * 0.066, center + ray * 0.082, 0.012, glass)
		_bar(panel, center, center + Vector3(side * 0.060, 0.052, 0.005), 0.014, brass)
		_box(panel, Vector3(0.034, 0.065, 0.021), brass, Vector3(side * 0.36, 0, 0.127)).rotation.z = 0.44 * side


func _spring_box(parent: Node3D, at: Vector3, size: float) -> void:
	var cage := _group(parent, at)
	cage.scale = Vector3.ONE * size
	_box(cage, Vector3(0.72, 0.14, 0.48), bronze, Vector3(0, 0.07, 0))
	_box(cage, Vector3(0.68, 0.076, 0.43), brass, Vector3(0, 0.63, 0))
	var coil := _shape(cage, Drives.spring(), brass, Vector3(0, 0.39, 0))
	coil.scale = Vector3(0.25, 0.31, 0.27)
	for side: float in [-1, 1]:
		_bar(cage, Vector3(side * 0.25, 0.14, 0.16), Vector3(side * 0.25, 0.62, 0.16), 0.059, bronze)
		_bar(cage, Vector3(side * 0.22, 0.14, -0.15), Vector3(side * 0.22, 0.62, -0.15), 0.052, bronze)
	_ring(cage, Vector3(0, 0.67, 0), 0.26, 0.043, glass)

