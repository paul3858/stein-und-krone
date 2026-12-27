extends RefCounted
## Film-only precision metalwork. +Z is the face, matching GuardianForms.
## The static pieces are batched by joint and material. Only the escapement
## wheels have individual transforms, driven by the absolute film pose.

const JOINTS := {
	"body": Vector3.ZERO, "head": Vector3(0, 1.40, 0),
	"left": Vector3(-0.33, 1.23, 0), "right": Vector3(0.33, 1.23, 0),
	"fin_l": Vector3(-0.20, 1.23, -0.17), "fin_r": Vector3(0.20, 1.23, -0.17),
}
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const META_ROTORS := &"clockwork_detail_rotors"
const IRON := 0
const BRASS := 1
const ENAMEL := 2

static var _shapes: Dictionary = {}
static var _parts: Dictionary = {}
static var _wheels: Dictionary = {}
static var _inks: Dictionary = {}

static func _init_assets() -> void:
	if not _shapes.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 12
	cylinder.rings = 1
	_shapes = {"box": box, "cylinder": cylinder, "plate": _bevel_plate()}

## An eight-sided plate with a narrow bevel on both faces. Its face lies in XY.
static func _bevel_plate() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(-0.40, -0.50), Vector2(0.40, -0.50),
		Vector2(0.50, -0.40), Vector2(0.50, 0.40), Vector2(0.40, 0.50),
		Vector2(-0.40, 0.50), Vector2(-0.50, 0.40), Vector2(-0.50, -0.40)]
	for i in range(outline.size()):
		var j := (i + 1) % outline.size()
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[j]
		var af := Vector3(a.x * 0.90, a.y * 0.90, 0.50)
		var bf := Vector3(b.x * 0.90, b.y * 0.90, 0.50)
		var ab := Vector3(a.x * 0.90, a.y * 0.90, -0.50)
		var bb := Vector3(b.x * 0.90, b.y * 0.90, -0.50)
		var amf := Vector3(a.x, a.y, 0.35)
		var bmf := Vector3(b.x, b.y, 0.35)
		var amb := Vector3(a.x, a.y, -0.35)
		var bmb := Vector3(b.x, b.y, -0.35)
		_tri(tool, Vector3(0, 0, 0.50), bf, af)
		_tri(tool, Vector3(0, 0, -0.50), ab, bb)
		_quad(tool, af, bf, bmf, amf)
		_quad(tool, amf, bmf, bmb, amb)
		_quad(tool, amb, bmb, bb, ab)
	return tool.commit()

## Godot uses clockwise front faces. The normal is stored explicitly so that
## the bevels catch light independently of the adjacent faces.
static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := -(b - a).cross(c - a).normalized()
	for vertex: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(vertex)

static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(tool, a, b, c)
	_tri(tool, a, c, d)

## Open, toothed wheel with a recessed bearing, five spokes and beveled rim.
## Wheel meshes are shared by all characters and both sides.
static func _wheel(teeth: int) -> ArrayMesh:
	if _wheels.has(teeth):
		return _wheels[teeth]
	_init_assets()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector2] = []
	var fractions := [0.0, 0.17, 0.31, 0.69, 0.83]
	var radii := [0.79, 0.79, 1.0, 1.0, 0.79]
	for tooth in range(teeth):
		for i in range(fractions.size()):
			var angle := TAU * (float(tooth) + float(fractions[i])) / float(teeth)
			points.append(Vector2(cos(angle), sin(angle)) * float(radii[i]))
	for i in range(points.size()):
		var j := (i + 1) % points.size()
		var a := points[i]
		var b := points[j]
		var inner_a := a.normalized() * 0.59
		var inner_b := b.normalized() * 0.59
		var af := Vector3(a.x * 0.97, a.y * 0.97, 0.13)
		var bf := Vector3(b.x * 0.97, b.y * 0.97, 0.13)
		var ab := Vector3(a.x * 0.97, a.y * 0.97, -0.13)
		var bb := Vector3(b.x * 0.97, b.y * 0.97, -0.13)
		var amf := Vector3(a.x, a.y, 0.09)
		var bmf := Vector3(b.x, b.y, 0.09)
		var amb := Vector3(a.x, a.y, -0.09)
		var bmb := Vector3(b.x, b.y, -0.09)
		var iaf := Vector3(inner_a.x, inner_a.y, 0.13)
		var ibf := Vector3(inner_b.x, inner_b.y, 0.13)
		var iab := Vector3(inner_a.x, inner_a.y, -0.13)
		var ibb := Vector3(inner_b.x, inner_b.y, -0.13)
		_quad(tool, af, iaf, ibf, bf)
		_quad(tool, ab, bb, ibb, iab)
		_quad(tool, af, bf, bmf, amf)
		_quad(tool, amf, bmf, bmb, amb)
		_quad(tool, amb, bmb, bb, ab)
		_quad(tool, iaf, iab, ibb, ibf)
	# Radial spokes and the central bushing are geometry, not painted marks.
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var basis := Basis(Vector3.BACK, angle).scaled_local(Vector3(0.13, 0.46, 0.17))
		var at := Vector3(-sin(angle) * 0.41, cos(angle) * 0.41, 0)
		tool.append_from(_shapes["plate"], 0, Transform3D(basis, at))
	var boss_basis := Basis(Vector3.RIGHT, PI / 2.0).scaled_local(Vector3(0.48, 0.30, 0.48))
	tool.append_from(_shapes["cylinder"], 0, Transform3D(boss_basis, Vector3.ZERO))
	var result := tool.commit()
	_wheels[teeth] = result
	return result

static func _materials(light_side: bool) -> Array:
	var key := "light" if light_side else "dark"
	if _inks.has(key):
		return _inks[key]
	var colors: Array[Color] = [Color("#34454b") if light_side else Color("#202d36"),
		Color("#e5b66b") if light_side else Color("#a17a4f"),
		Color("#48aaa7") if light_side else Color("#30777d")]
	var result: Array = []
	for i in range(colors.size()):
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[i]
		material.metallic = [0.72, 0.82, 0.42][i]
		material.roughness = [0.41, 0.28, 0.26][i]
		result.append(material)
	_inks[key] = result
	return result

## The authored coordinates use the unposed rig. Subtracting the joint origin
## keeps every batch attached to its original moving pivot.
static func _stamp(batches: Dictionary, joint: String, ink: int, shape: String,
		at: Vector3, size: Vector3, rotation := Vector3.ZERO) -> void:
	var by_ink: Dictionary = batches.get(joint, {})
	if not by_ink.has(ink):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		by_ink[ink] = tool
		batches[joint] = by_ink
	var basis := Basis.from_euler(rotation).scaled_local(size)
	(by_ink[ink] as SurfaceTool).append_from(_shapes[shape], 0,
		Transform3D(basis, at - Vector3(JOINTS[joint])))

static func _bar(batches: Dictionary, joint: String, ink: int, a: Vector3, b: Vector3,
		width: float, depth: float) -> void:
	var direction := b - a
	if direction.length_squared() < 0.000001:
		return
	var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
	_stamp(batches, joint, ink, "plate", (a + b) * 0.5,
		Vector3(width, direction.length(), depth), basis.get_euler())

static func _static_parts(kind: String) -> Dictionary:
	if _parts.has(kind):
		return _parts[kind]
	_init_assets()
	var b: Dictionary = {}
	# Raised index marks around the chest dial, with a ceramic inset below it.
	_stamp(b, "body", IRON, "plate", Vector3(0, 1.15, 0.251), Vector3(0.40, 0.38, 0.07))
	_stamp(b, "body", ENAMEL, "plate", Vector3(0, 1.15, 0.288), Vector3(0.30, 0.29, 0.045))
	for i in range(12):
		var a := TAU * float(i) / 12.0
		_stamp(b, "body", BRASS, "box", Vector3(sin(a) * 0.182, 1.15 + cos(a) * 0.182, 0.291),
			Vector3(0.018, 0.047 if i % 3 == 0 else 0.028, 0.020), Vector3(0, 0, -a))
	for s: float in [-1.0, 1.0]:
		var arm := "left" if s < 0 else "right"
		_stamp(b, arm, IRON, "plate", Vector3(s * 0.48, 0.94, 0.105), Vector3(0.21, 0.27, 0.10))
		_stamp(b, arm, BRASS, "plate", Vector3(s * 0.48, 0.94, 0.158), Vector3(0.15, 0.20, 0.04))
		for dy: float in [-0.065, 0.065]:
			_stamp(b, arm, IRON, "cylinder", Vector3(s * 0.48, 0.94 + dy, 0.182),
				Vector3(0.034, 0.025, 0.034), Vector3(PI / 2.0, 0, 0))
		# Small stacked back plates make the clockwork silhouette visible in profile.
		for i in range(3):
			_stamp(b, "body", BRASS if i == 1 else IRON, "plate",
				Vector3(s * (0.17 + i * 0.035), 1.25 - i * 0.13, -0.22 - i * 0.018),
				Vector3(0.14, 0.19, 0.08), Vector3(0.10, s * 0.18, s * 0.12))
	match kind:
		"P":
			# Compact winding keys and a low cap.
			for i in range(3):
				_stamp(b, "head", BRASS if i == 1 else IRON, "plate",
					Vector3((i - 1) * 0.075, 1.76, -0.07), Vector3(0.055, 0.14, 0.11))
		"N":
			# Stepped mane follows the rear of the equine neck.
			for i in range(5):
				_stamp(b, "head", BRASS if i % 2 == 0 else IRON, "plate",
					Vector3(0, 1.84 - i * 0.064, -0.075 - i * 0.046),
					Vector3(0.12, 0.15, 0.07), Vector3(-0.58, 0, 0))
		"B":
			# Two high, offset regulator fins frame the mitre.
			for s: float in [-1.0, 1.0]:
				_bar(b, "head", BRASS, Vector3(s * 0.13, 1.74, -0.08),
					Vector3(s * 0.24, 2.02, -0.15), 0.075, 0.06)
				_stamp(b, "head", ENAMEL, "plate", Vector3(s * 0.19, 1.90, -0.12),
					Vector3(0.06, 0.17, 0.065), Vector3(0.1, 0, -s * 0.35))
		"R":
			# Broad squared battlements and boxed shoulder housings.
			for s: float in [-1.0, 1.0]:
				var arm := "left" if s < 0 else "right"
				_stamp(b, arm, IRON, "plate", Vector3(s * 0.43, 1.29, 0.03), Vector3(0.31, 0.22, 0.39))
				for k in range(3):
					_stamp(b, arm, BRASS, "box", Vector3(s * 0.43, 1.41, (k - 1) * 0.12),
						Vector3(0.26, 0.06, 0.075))
		"Q":
			# Layered crown teeth and a fan of narrow, separate back vanes.
			for i in range(5):
				var x := float(i - 2) * 0.075
				_stamp(b, "head", BRASS if i % 2 == 0 else ENAMEL, "plate",
					Vector3(x, 1.87 + (1.0 - absf(float(i - 2)) / 2.0) * 0.11, -0.045),
					Vector3(0.07, 0.21, 0.065), Vector3(0.06, 0, -x * 1.7))
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "fin_l" if s < 0 else "fin_r", BRASS if i == 1 else IRON, "plate",
						Vector3(s * (0.26 + 0.075 * i), 1.27 + 0.10 * i, -0.30 - 0.055 * i),
						Vector3(0.12, 0.37, 0.065), Vector3(-0.35, 0, -s * (0.4 + i * 0.22)))
		"K":
			# A heavy regulator crown with twin braces and a central enamel seal.
			for s: float in [-1.0, 1.0]:
				_bar(b, "head", BRASS, Vector3(s * 0.18, 1.76, -0.10),
					Vector3(s * 0.13, 2.00, -0.10), 0.075, 0.08)
			_stamp(b, "head", IRON, "plate", Vector3(0, 2.00, -0.10), Vector3(0.35, 0.10, 0.13))
			_stamp(b, "head", ENAMEL, "plate", Vector3(0, 1.94, -0.015), Vector3(0.13, 0.16, 0.055))
	var result: Dictionary = {}
	for joint: String in b:
		var by_ink: Dictionary = b[joint]
		var meshes: Dictionary = {}
		for ink: int in by_ink:
			meshes[ink] = (by_ink[ink] as SurfaceTool).commit()
		result[joint] = meshes
	_parts[kind] = result
	return result

static func _add_wheel(rotors: Array, form: Node3D, joint: String, at: Vector3,
		radius: float, teeth: int, facing: Vector3, speed: float, phase: float,
		material: Material) -> void:
	var pivot := form.get_node_or_null("Rig/" + joint) as Node3D
	if pivot == null:
		return
	var mount := Node3D.new()
	mount.name = "WheelMount"
	mount.position = at - Vector3(JOINTS[joint])
	mount.rotation = facing
	pivot.add_child(mount)
	var rotor := Node3D.new()
	rotor.name = "Escapement"
	rotor.scale = Vector3.ONE * radius
	mount.add_child(rotor)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _wheel(teeth)
	mesh.material_override = material
	rotor.add_child(mesh)
	rotors.append({"node": rotor, "speed": speed, "phase": phase})

## Called once after GuardianForms creates a form, including promotion retargets.
static func attach(form: Node3D, kind: String, light_side: bool) -> void:
	var role := kind.to_upper() if kind.to_upper() in ROLES else "P"
	var materials := _materials(light_side)
	var parts := _static_parts(role)
	for joint: String in parts:
		var pivot := form.get_node_or_null("Rig/" + joint) as Node3D
		if pivot == null:
			continue
		var holder := Node3D.new()
		holder.name = "ClockworkMetalwork"
		pivot.add_child(holder)
		var meshes: Dictionary = parts[joint]
		for ink: int in meshes:
			var mesh := MeshInstance3D.new()
			mesh.mesh = meshes[ink]
			mesh.material_override = materials[ink]
			holder.add_child(mesh)
	var rotors: Array = []
	# Equal tooth pitch in the paired wheels, with opposite rotation.
	_add_wheel(rotors, form, "body", Vector3(-0.038, 1.15, 0.318), 0.125, 12,
		Vector3.ZERO, 1.0, 0.0, materials[BRASS])
	_add_wheel(rotors, form, "body", Vector3(0.142, 1.15, 0.318), 0.0833, 8,
		Vector3.ZERO, -1.5, PI / 8.0, materials[BRASS])
	if role in ["N", "R", "Q", "K"]:
		for s: float in [-1.0, 1.0]:
			_add_wheel(rotors, form, "head", Vector3(s * 0.198, 1.59, -0.015),
				0.098 if role in ["R", "K"] else 0.080, 10,
				Vector3(0, s * PI / 2.0, 0), s * 0.70, 0.0, materials[BRASS])
	form.set_meta(META_ROTORS, rotors)
	sample(form, 0.0, 0.0, 0.0)

## Pure pose sampling keeps the mechanism reversible when seeking or skipping.
static func sample(form: Node3D, opened: float, action: float, progress: float) -> void:
	if not form.has_meta(META_ROTORS):
		return
	var drive := clampf(opened, 0.0, 1.0) * (0.26 + 0.66 * clampf(action, 0.0, 1.0))
	drive += sin(clampf(progress, 0.0, 1.0) * TAU) * 0.035 * clampf(opened, 0.0, 1.0)
	for rotor: Dictionary in form.get_meta(META_ROTORS):
		var node: Node3D = rotor["node"]
		if is_instance_valid(node):
			node.rotation.z = float(rotor["phase"]) + drive * TAU * float(rotor["speed"])
