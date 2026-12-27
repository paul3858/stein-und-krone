extends Node3D
## Film-only precision mechanism. All meshes and poses are generated locally.
## The origin is at the centre of the assembly and +Z faces the viewer.

const CONFIG := {
	# Teeth, module, direction of the centre line and position of the first axle.
	"P": [14, 10, 0.014, 0.00, Vector2(-0.070, 0.015)],
	"N": [15, 11, 0.015, 0.78, Vector2(-0.095, -0.070)],
	"B": [18, 12, 0.013, 1.35, Vector2(-0.025, -0.130)],
	"R": [18, 14, 0.014, 0.10, Vector2(-0.115, 0.035)],
	"Q": [18, 14, 0.014, 0.85, Vector2(-0.090, -0.100)],
	"K": [20, 14, 0.013, 1.57, Vector2(-0.020, -0.130)],
}

static var _mesh_cache: Dictionary = {}
static var _materials: Array[StandardMaterial3D] = []
static var _box_mesh: BoxMesh
static var _pin_mesh: CylinderMesh

var _first: Node3D
var _second: Node3D
var _balance: Node3D
var _direction := 0.0
var _ratio := 1.0

func setup(kind: String) -> void:
	if is_instance_valid(_first):
		return
	var key := kind.to_upper() if CONFIG.has(kind.to_upper()) else "P"
	var spec: Array = CONFIG[key]
	_direction = float(spec[3])
	_ratio = float(spec[0]) / float(spec[1])
	_ensure_resources()
	if not _mesh_cache.has(key):
		var first_teeth := int(spec[0])
		var second_teeth := int(spec[1])
		var unit := float(spec[2])
		var a: Vector2 = spec[4]
		var b := a + Vector2(cos(_direction), sin(_direction)) * unit * float(first_teeth + second_teeth) * 0.5
		_mesh_cache[key] = {
			"frame": _make_frame(a, b),
			"first": _make_gear(first_teeth, unit),
			"second": _make_gear(second_teeth, unit),
			"balance": _make_gear(10, 0.007),
			"a": a, "b": b,
		}
	var assets: Dictionary = _mesh_cache[key]
	_add_mesh(self, assets.frame.frame, _materials[0], "CastFrame")
	_add_mesh(self, assets.frame.trim, _materials[1], "FrameInlay")
	_first = _rotor(assets.first, assets.a, "DriveWheel")
	_second = _rotor(assets.second, assets.b, "DrivenWheel")
	_balance = _rotor(assets.balance, Vector2(0.0, -0.295), "BalanceWheel")
	sample(0.0, 0.0, 0.0)

## Every position is derived from the supplied progress, including when seeking.
func sample(amount: float, action: float, progress: float) -> void:
	if not is_instance_valid(_first):
		return
	var open := clampf(amount, 0.0, 1.0)
	var activity := clampf(action, 0.0, 1.0)
	visible = open > 0.015
	scale = Vector3.ONE * maxf(0.001, smoothstep(0.015, 0.82, open))
	# A short acceleration on action adds weight while preserving exact gear ratios.
	var turn := TAU * (progress * 1.35 + activity * 0.19) * open
	_first.rotation.z = _direction + turn
	_second.rotation.z = _direction + PI - PI / _second.get_meta("teeth") - turn * _ratio
	_balance.rotation.z = sin((progress * 5.0 + activity * 0.25) * TAU) * 0.65 * open

func _rotor(data: Dictionary, centre: Vector2, label: String) -> Node3D:
	var rotor := Node3D.new()
	rotor.name = label
	rotor.position = Vector3(centre.x, centre.y, 0.035)
	rotor.set_meta("teeth", float(data.teeth))
	add_child(rotor)
	_add_mesh(rotor, data.body, _materials[1], "ToothedRim")
	_add_mesh(rotor, data.detail, _materials[2], "HubAndSpokes")
	return rotor

static func _add_mesh(parent: Node3D, shape: Mesh, material: Material, label: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = shape
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

static func _ensure_resources() -> void:
	if not _materials.is_empty():
		return
	for spec: Array in [
		[Color("#344248"), 0.76, 0.35],
		[Color("#c89a56"), 0.79, 0.29],
		[Color("#8b9691"), 0.72, 0.32],
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = spec[0]
		material.metallic = spec[1]
		material.roughness = spec[2]
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials.append(material)
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	_pin_mesh = CylinderMesh.new()
	_pin_mesh.top_radius = 0.5
	_pin_mesh.bottom_radius = 0.5
	_pin_mesh.height = 1.0
	_pin_mesh.radial_segments = 8
	_pin_mesh.rings = 1

static func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface

static func _box(surface: SurfaceTool, pos: Vector3, size: Vector3, angle := 0.0) -> void:
	var basis := Basis(Vector3.BACK, angle).scaled_local(size)
	surface.append_from(_box_mesh, 0, Transform3D(basis, pos))

static func _pin(surface: SurfaceTool, pos: Vector3, diameter: float, depth: float) -> void:
	var basis := Basis(Vector3.RIGHT, PI * 0.5).scaled_local(Vector3(diameter, depth, diameter))
	surface.append_from(_pin_mesh, 0, Transform3D(basis, pos))

static func _bar(surface: SurfaceTool, a: Vector2, b: Vector2, z: float, width: float, depth: float) -> void:
	var line := b - a
	var mid := (a + b) * 0.5
	_box(surface, Vector3(mid.x, mid.y, z), Vector3(line.length(), width, depth), line.angle())

static func _make_frame(a: Vector2, b: Vector2) -> Dictionary:
	var body := _surface()
	var trim := _surface()
	# Open cast frame, paired guides and an adjustable bridge leave the wheels exposed.
	for side: float in [-1.0, 1.0]:
		var x := side * 0.251
		_bar(body, Vector2(x, -0.27), Vector2(x, 0.27), -0.020, 0.027, 0.065)
		_bar(trim, Vector2(x, -0.22), Vector2(x, 0.22), 0.014, 0.006, 0.012)
		for i in range(7):
			var y := -0.19 + float(i) * 0.063
			_box(trim, Vector3(x, y, 0.021), Vector3(0.032, 0.006, 0.009))
	for y: float in [-0.337, 0.337]:
		_bar(body, Vector2(-0.21, y), Vector2(0.21, y), -0.015, 0.052, 0.075)
		_bar(trim, Vector2(-0.17, y), Vector2(0.17, y), 0.025, 0.009, 0.012)
	for x: float in [-0.222, 0.222]:
		for y: float in [-0.317, 0.317]:
			_pin(body, Vector3(x, y, 0.002), 0.055, 0.075)
			_pin(trim, Vector3(x, y, 0.041), 0.039, 0.014)
			_box(body, Vector3(x, y, 0.050), Vector3(0.025, 0.005, 0.004), 0.42)
	# Axle bearings and shafts sit behind the teeth.
	for centre: Vector2 in [a, b]:
		_pin(body, Vector3(centre.x, centre.y, -0.016), 0.074, 0.070)
		_pin(trim, Vector3(centre.x, centre.y, 0.027), 0.051, 0.022)
		_pin(body, Vector3(centre.x, centre.y, 0.065), 0.018, 0.060)
	_pin(body, Vector3(0, -0.295, -0.015), 0.055, 0.06)
	return {"frame": body.commit(), "trim": trim.commit()}

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godot's front faces use clockwise winding.
	var normal := -(b - a).cross(c - a).normalized()
	for point: Vector3 in [a, b, c]:
		surface.set_normal(normal)
		surface.set_uv(Vector2(point.x, point.y))
		surface.add_vertex(point)

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_face(surface, a, b, c)
	_face(surface, a, c, d)

static func _point(radius: float, angle: float, z: float) -> Vector3:
	return Vector3(cos(angle) * radius, sin(angle) * radius, z)

static func _make_gear(teeth: int, unit: float) -> Dictionary:
	var rim := _surface()
	var detail := _surface()
	var pitch := unit * float(teeth) * 0.5
	var root := pitch - unit * 0.40
	var tip := pitch + unit * 0.40
	var inner := pitch * 0.59
	var step := TAU / float(teeth)
	var front := 0.038
	var back := 0.009
	# Tooth shoulders and tips form a single continuous extruded rim.
	var offsets := [-0.5, -0.29, -0.17, 0.17, 0.29, 0.5]
	var radii := [root, root, tip, tip, root, root]
	for tooth in range(teeth):
		for segment in range(5):
			var t0 := (float(tooth) + float(offsets[segment])) * step
			var t1 := (float(tooth) + float(offsets[segment + 1])) * step
			var r0 := float(radii[segment])
			var r1 := float(radii[segment + 1])
			var i0 := _point(inner, t0, front)
			var i1 := _point(inner, t1, front)
			var o0 := _point(r0, t0, front)
			var o1 := _point(r1, t1, front)
			var ib0 := _point(inner, t0, back)
			var ib1 := _point(inner, t1, back)
			var ob0 := _point(r0, t0, back)
			var ob1 := _point(r1, t1, back)
			_quad(rim, i0, i1, o1, o0)
			_quad(rim, ib0, ob0, ob1, ib1)
			_quad(rim, o0, o1, ob1, ob0)
			_quad(rim, i0, ib0, ib1, i1)
	# Open spokes, concentric bearing collars, a slotted central screw.
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var radial := Vector2(cos(angle), sin(angle))
		_bar(detail, radial * pitch * 0.22, radial * inner * 1.06, 0.025, pitch * 0.115, 0.022)
		var pin := radial * (inner * 0.93)
		_pin(detail, Vector3(pin.x, pin.y, 0.043), pitch * 0.15, 0.012)
	_pin(detail, Vector3(0, 0, 0.031), pitch * 0.54, 0.057)
	_pin(detail, Vector3(0, 0, 0.064), pitch * 0.34, 0.015)
	# A recessed dark slot is represented by a separate raised steel bar.
	_box(rim, Vector3(0, 0, 0.073), Vector3(pitch * 0.22, pitch * 0.035, 0.004), 0.25)
	return {"body": rim.commit(), "detail": detail.commit(), "teeth": teeth}
