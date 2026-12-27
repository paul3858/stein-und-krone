extends RefCounted
## Locally authored, articulated clockwork sculptures. The meshes are shared;
## each instance only owns its small collection of material batches and joints.

const SYMBOLS := ["p", "n", "b", "r", "q", "k"]
static var _templates: Dictionary = {}
static var _material_cache: Dictionary = {}
static var _primitives: Dictionary = {}

class Batch extends RefCounted:
	var surfaces: Dictionary = {}

	func add(mesh: Mesh, material: String, point: Vector3, size: Vector3,
			rotation := Vector3.ZERO) -> void:
		if not surfaces.has(material):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surfaces[material] = surface
		var basis := Basis.from_euler(rotation).scaled_local(size)
		(surfaces[material] as SurfaceTool).append_from(mesh, 0, Transform3D(basis, point))

	func finish() -> Dictionary:
		var meshes := {}
		for material: String in surfaces:
			meshes[material] = (surfaces[material] as SurfaceTool).commit()
		return meshes

static func _init_primitives() -> void:
	if not _primitives.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_primitives["box"] = box
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 16
	cylinder.rings = 1
	_primitives["cylinder"] = cylinder
	var taper := CylinderMesh.new()
	taper.top_radius = 0.25
	taper.bottom_radius = 0.5
	taper.height = 1.0
	taper.radial_segments = 12
	taper.rings = 1
	_primitives["taper"] = taper
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	_primitives["sphere"] = sphere
	var ring := TorusMesh.new()
	ring.inner_radius = 0.78
	ring.outer_radius = 1.0
	ring.rings = 24
	ring.ring_segments = 6
	_primitives["ring"] = ring
	_primitives["gear"] = _gear_mesh()

## A real toothed annulus, including both faces and the inner/outer walls.
static func _gear_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var count := 12 * 4
	for i in range(count):
		var a := TAU * float(i) / count
		var b := TAU * float(i + 1) / count
		var ra := 1.0 if i % 4 in [1, 2] else 0.81
		var rb := 1.0 if (i + 1) % 4 in [1, 2] else 0.81
		var oa := Vector3(cos(a) * ra, sin(a) * ra, 0)
		var ob := Vector3(cos(b) * rb, sin(b) * rb, 0)
		var ia := Vector3(cos(a) * 0.48, sin(a) * 0.48, 0)
		var ib := Vector3(cos(b) * 0.48, sin(b) * 0.48, 0)
		var front := Vector3(0, 0, 0.095)
		_quad(surface, ia + front, oa + front, ob + front, ib + front)
		_quad(surface, ib - front, ob - front, oa - front, ia - front)
		_quad(surface, oa - front, ob - front, ob + front, oa + front)
		_quad(surface, ib - front, ia - front, ia + front, ib + front)
	surface.generate_normals()
	return surface.commit()

static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Godot's front faces use clockwise winding.
	for item: Array in [[a, Vector2(0, 0)], [d, Vector2(0, 1)], [c, Vector2(1, 1)],
			[a, Vector2(0, 0)], [c, Vector2(1, 1)], [b, Vector2(1, 0)]]:
		surface.set_uv(item[1])
		surface.add_vertex(item[0])

static func _shape(batch: Batch, shape: String, material: String, point: Vector3,
		size: Vector3, rotation := Vector3.ZERO) -> void:
	batch.add(_primitives[shape], material, point, size, rotation)

static func _box(batch: Batch, material: String, p: Vector3, size: Vector3,
		r := Vector3.ZERO) -> void:
	_shape(batch, "box", material, p, size, r)

static func _cyl(batch: Batch, material: String, p: Vector3, width: float, height: float,
		r := Vector3.ZERO) -> void:
	_shape(batch, "cylinder", material, p, Vector3(width, height, width), r)

static func _ball(batch: Batch, material: String, p: Vector3, size: Vector3) -> void:
	_shape(batch, "sphere", material, p, size)

static func _strut(batch: Batch, material: String, a: Vector3, b: Vector3, width: float) -> void:
	var direction := b - a
	var rotation := Basis(Quaternion(Vector3.UP, direction.normalized())).get_euler()
	_cyl(batch, material, (a + b) * 0.5, width, direction.length(), rotation)

static func _ring(batch: Batch, material: String, p: Vector3, radius: float,
		r := Vector3.ZERO) -> void:
	_shape(batch, "ring", material, p, Vector3(radius, radius, radius), r)

static func _gear(batch: Batch, p: Vector3, radius: float) -> void:
	_shape(batch, "gear", "brass", p, Vector3(radius, radius, radius))
	_cyl(batch, "dark", p, radius * 0.42, radius * 0.28, Vector3(PI / 2.0, 0, 0))
	_ball(batch, "glass", p + Vector3(0, 0, radius * 0.13), Vector3.ONE * radius * 0.25)
	for i in range(4):
		var angle := TAU * i / 4.0
		_box(batch, "brass", p + Vector3(cos(angle), sin(angle), 0) * radius * 0.30,
			Vector3(radius * 0.30, radius * 0.08, radius * 0.12), Vector3(0, 0, angle))

static func _part(parts: Array, name: String, pivot: Vector3, shift: Vector3,
		fold: Vector3, sweep: Vector3, rotor: bool, batch: Batch) -> void:
	parts.append({"name": name, "pivot": pivot, "shift": shift, "fold": fold,
		"sweep": sweep, "rotor": rotor, "meshes": batch.finish()})

static func _frame(parts: Array, symbol: String) -> void:
	var b := Batch.new()
	var wide := symbol in ["r", "k", "q"]
	var diameter := 1.32 if wide else 1.12
	_cyl(b, "dark", Vector3(0, 0.09, 0), diameter, 0.18)
	_cyl(b, "brass", Vector3(0, 0.19, 0), diameter * 0.94, 0.07)
	_shape(b, "taper", "body", Vector3(0, 0.29, 0), Vector3(diameter * 0.86, 0.19, diameter * 0.86))
	_ring(b, "brass", Vector3(0, 0.33, 0), diameter * 0.41)
	for i in range(12):
		var a := TAU * i / 12.0
		var p := Vector3(sin(a), 0, cos(a)) * diameter * 0.445 + Vector3.UP * 0.22
		_box(b, "brass" if i % 3 != 0 else "glass", p, Vector3(0.055, 0.065, 0.035), Vector3(0, a, 0))
	var height := {"p": 0.51, "n": 0.75, "b": 0.85, "r": 0.68, "q": 0.92, "k": 1.01}[symbol] as float
	var body_width := {"p": 0.43, "n": 0.48, "b": 0.29, "r": 0.75, "q": 0.40, "k": 0.51}[symbol] as float
	_cyl(b, "dark", Vector3(0, 0.34 + height * 0.5, 0), body_width, height)
	_shape(b, "taper", "body", Vector3(0, 0.39 + height * 0.43, 0),
		Vector3(body_width * 1.08, height * 0.69, body_width * 1.08))
	for i in range(6):
		var a := TAU * i / 6.0
		var p := Vector3(sin(a) * body_width * 0.51, 0.36 + height * 0.45, cos(a) * body_width * 0.51)
		_box(b, "brass", p, Vector3(0.045, height * 0.58, 0.038), Vector3(0, a, 0))
	_cyl(b, "brass", Vector3(0, 0.34 + height, 0), 0.56 if wide else 0.46, 0.09)
	match symbol:
		"p":
			# Compact winding housing with two little hinged arms.
			_box(b, "dark", Vector3(0, 0.66, 0.225), Vector3(0.20, 0.18, 0.075))
			_box(b, "glass", Vector3(0, 0.68, 0.267), Vector3(0.12, 0.065, 0.026))
			for side: float in [-1, 1]:
				_strut(b, "brass", Vector3(side * 0.20, 0.81, 0), Vector3(side * 0.42, 0.65, 0.10), 0.09)
				_ball(b, "glass", Vector3(side * 0.42, 0.65, 0.10), Vector3(0.13, 0.16, 0.13))
		"n":
			# Slanted neck and a swept, segmented mane.
			_strut(b, "body", Vector3(0, 0.86, -0.07), Vector3(0, 1.19, 0.15), 0.27)
			for i in range(4):
				_box(b, "brass", Vector3(0, 0.64 + i * 0.12, -0.26 + i * 0.03),
					Vector3(0.14, 0.14, 0.18), Vector3(-0.4, 0, 0))
		"b":
			# Two supports hold the open pendulum arch above the narrow spindle.
			for side: float in [-1, 1]:
				_strut(b, "brass", Vector3(side * 0.17, 0.80, 0), Vector3(side * 0.34, 1.53, 0), 0.075)
				_ball(b, "glass", Vector3(side * 0.34, 1.51, 0), Vector3.ONE * 0.10)
		"r":
			# Wide drum, inset panels and a raised collar make a squat silhouette.
			for y: float in [0.45, 0.76, 1.01]:
				_ring(b, "brass", Vector3(0, y, 0), 0.39)
			for i in range(8):
				var a := TAU * i / 8.0
				_box(b, "body", Vector3(sin(a) * 0.37, 0.64, cos(a) * 0.37),
					Vector3(0.22, 0.32, 0.07), Vector3(0, a, 0))
		"q":
			# Curved-looking brass stays and a collar support the orbiting crown.
			_ring(b, "brass", Vector3(0, 1.18, 0), 0.29)
			for i in range(5):
				var a := TAU * i / 5.0
				var axis := Vector3(sin(a), 0, cos(a))
				_strut(b, "brass", axis * 0.19 + Vector3.UP * 1.10, axis * 0.34 + Vector3.UP * 1.56, 0.060)
		"k":
			# The crown rests on a distinct, stepped clock housing.
			_cyl(b, "body", Vector3(0, 1.56, 0), 0.48, 0.38)
			_cyl(b, "brass", Vector3(0, 1.83, 0), 0.56, 0.17)
			_ring(b, "brass", Vector3(0, 1.69, 0), 0.30)
	_part(parts, "Sockel", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, false, b)

static func _build(symbol: String) -> Array:
	var parts: Array = []
	_frame(parts, symbol)
	match symbol:
		"p":
			var head := Batch.new()
			_ball(head, "body", Vector3(0, 0.16, 0), Vector3(0.42, 0.44, 0.42))
			_cyl(head, "brass", Vector3(0, 0.32, 0), 0.34, 0.08)
			_ball(head, "glass", Vector3(0, 0.39, 0), Vector3(0.19, 0.18, 0.19))
			_part(parts, "Kappe", Vector3(0, 0.91, 0), Vector3(0, -0.15, 0), Vector3(0.75, 0, 0), Vector3(0.08, 0, 0), false, head)
			var key := Batch.new()
			_gear(key, Vector3.ZERO, 0.20)
			_part(parts, "Aufzug", Vector3(0, 0.72, 0.23), Vector3(0, -0.07, -0.07), Vector3(0, 0.8, 0), Vector3(0, 0, TAU * 1.5), true, key)
		"n":
			var head := Batch.new()
			_shape(head, "taper", "body", Vector3(0, 0.18, 0), Vector3(0.46, 0.55, 0.49), Vector3(0.26, 0, 0))
			_ball(head, "body", Vector3(0, 0.43, 0.16), Vector3(0.42, 0.43, 0.59))
			_box(head, "dark", Vector3(0, 0.35, 0.48), Vector3(0.32, 0.22, 0.39), Vector3(0.20, 0, 0))
			_box(head, "brass", Vector3(0, 0.31, 0.66), Vector3(0.29, 0.10, 0.10), Vector3(0.20, 0, 0))
			for side: float in [-1, 1]:
				_shape(head, "taper", "brass", Vector3(side * 0.15, 0.70, 0.12), Vector3(0.13, 0.30, 0.14), Vector3(0.12, 0, side * -0.22))
				_ball(head, "glass", Vector3(side * 0.20, 0.46, 0.32), Vector3(0.08, 0.09, 0.11))
			for i in range(5):
				_box(head, "brass", Vector3(0, 0.10 + i * 0.12, -0.25 + i * 0.025), Vector3(0.11, 0.13, 0.19), Vector3(-0.4, 0, 0))
			_part(parts, "Hals", Vector3(0, 1.05, 0), Vector3(0, -0.18, 0), Vector3(0.85, 0, 0), Vector3(0.24, 0, 0), false, head)
			_knight_legs(parts)
		"b":
			var pendulum := Batch.new()
			_box(pendulum, "brass", Vector3(0, -0.26, 0), Vector3(0.07, 0.56, 0.07))
			_ball(pendulum, "glass", Vector3(0, -0.53, 0), Vector3(0.27, 0.34, 0.20))
			_ring(pendulum, "brass", Vector3(0, -0.53, 0), 0.18, Vector3(PI / 2.0, 0, 0))
			_part(parts, "Pendel", Vector3(0, 1.67, 0.18), Vector3(0, -0.10, -0.05), Vector3(0, 0, 1.20), Vector3(0, 0, 0.82), false, pendulum)
			var arch := Batch.new()
			_ring(arch, "brass", Vector3.ZERO, 0.44, Vector3(PI / 2.0, 0, 0))
			_ring(arch, "dark", Vector3.ZERO, 0.34, Vector3(PI / 2.0, 0.58, 0))
			_ball(arch, "glass", Vector3(0, 0.38, 0), Vector3(0.14, 0.22, 0.14))
			_part(parts, "Bogen", Vector3(0, 1.53, 0), Vector3(0, -0.16, 0), Vector3(0.45, 0, 0), Vector3(0, 0.46, 0), false, arch)
		"r":
			var drum := Batch.new()
			_cyl(drum, "body", Vector3(0, 0.16, 0), 0.78, 0.34)
			_cyl(drum, "brass", Vector3(0, 0.34, 0), 0.82, 0.07)
			for i in range(8):
				var a := TAU * i / 8.0
				_box(drum, "dark", Vector3(sin(a) * 0.38, 0.16, cos(a) * 0.38), Vector3(0.16, 0.20, 0.07), Vector3(0, a, 0))
			_part(parts, "Trommel", Vector3(0, 1.10, 0), Vector3(0, -0.13, 0), Vector3.ZERO, Vector3(0, 0.10, 0), false, drum)
			_side_plates(parts, 1.35, 0.40)
			var top := Batch.new()
			for i in range(6):
				var a := TAU * i / 6.0
				_box(top, "body", Vector3(sin(a) * 0.29, 0.12, cos(a) * 0.29), Vector3(0.23, 0.28, 0.17), Vector3(0, a, 0))
			_part(parts, "Zinnen", Vector3(0, 1.47, 0), Vector3(0, -0.12, 0), Vector3(0.24, 0, 0), Vector3(0, 0.10, 0), false, top)
		"q":
			var crown := Batch.new()
			_ring(crown, "brass", Vector3.ZERO, 0.45, Vector3(PI / 2.0, 0, 0))
			_ring(crown, "brass", Vector3(0, 0.23, 0), 0.42, Vector3(PI / 2.0 + 0.20, 0, 0))
			for i in range(8):
				var a := TAU * i / 8.0
				var axis := Vector3(sin(a), 0, cos(a))
				_shape(crown, "taper", "brass", axis * 0.36 + Vector3.UP * 0.18, Vector3(0.095, 0.38, 0.095), Vector3(cos(a) * 0.25, 0, -sin(a) * 0.25))
				_ball(crown, "glass", axis * 0.40 + Vector3.UP * 0.38, Vector3.ONE * 0.115)
			_part(parts, "Krone", Vector3(0, 1.55, 0), Vector3(0, -0.24, 0), Vector3(0.55, 0, 0), Vector3(0, 1.6, 0), false, crown)
			var dial := Batch.new()
			_gear(dial, Vector3.ZERO, 0.31)
			_part(parts, "Zifferblatt", Vector3(0, 1.31, 0.27), Vector3(0, -0.10, -0.10), Vector3(0, 0.60, 0), Vector3(0, 0, TAU * 1.25), true, dial)
		"k":
			var clock := Batch.new()
			_cyl(clock, "dark", Vector3.ZERO, 0.74, 0.16, Vector3(PI / 2.0, 0, 0))
			_ring(clock, "brass", Vector3(0, 0, 0.10), 0.40, Vector3(PI / 2.0, 0, 0))
			for i in range(12):
				var a := TAU * i / 12.0
				_box(clock, "brass", Vector3(sin(a) * 0.31, cos(a) * 0.31, 0.12), Vector3(0.035, 0.085, 0.025), Vector3(0, 0, -a))
			_part(parts, "Uhrkern", Vector3(0, 1.40, 0.23), Vector3(0, -0.20, -0.08), Vector3(0.30, 0, 0), Vector3(0, 0.08, 0), false, clock)
			var hands := Batch.new()
			_box(hands, "glass", Vector3(0, 0.12, 0), Vector3(0.052, 0.30, 0.025))
			_box(hands, "brass", Vector3(0.07, 0, 0.006), Vector3(0.17, 0.042, 0.025))
			_ball(hands, "glass", Vector3(0, 0, 0.02), Vector3.ONE * 0.12)
			_part(parts, "Zeiger", Vector3(0, 1.40, 0.38), Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, TAU * 1.5), true, hands)
			var crown := Batch.new()
			_cyl(crown, "brass", Vector3.ZERO, 0.57, 0.10)
			for i in range(5):
				var a := TAU * i / 5.0
				_shape(crown, "taper", "brass", Vector3(sin(a) * 0.22, 0.19, cos(a) * 0.22), Vector3(0.12, 0.35, 0.12))
				_ball(crown, "glass", Vector3(sin(a) * 0.22, 0.36, cos(a) * 0.22), Vector3.ONE * 0.09)
			_part(parts, "Krone", Vector3(0, 1.92, 0), Vector3(0, -0.29, 0), Vector3(0.50, 0, 0), Vector3(0, 0.31, 0), false, crown)
	return parts

static func _side_plates(parts: Array, height: float, spread: float) -> void:
	for side: float in [-1, 1]:
		var plate := Batch.new()
		_box(plate, "body", Vector3(side * 0.09, 0, 0), Vector3(0.15, 0.48, 0.46))
		_box(plate, "brass", Vector3(side * 0.17, 0.04, 0), Vector3(0.042, 0.33, 0.37))
		_ball(plate, "glass", Vector3(side * 0.20, 0.09, 0.08), Vector3(0.055, 0.12, 0.12))
		_part(parts, "Platte%s" % int(side), Vector3(side * spread, height, 0),
			Vector3(-side * spread * 0.53, -0.10, 0), Vector3(0, 0, side * 0.90),
			Vector3(0, 0, side * 0.25), false, plate)

static func _knight_legs(parts: Array) -> void:
	for side: float in [-1, 1]:
		var leg := Batch.new()
		var hip := Vector3.ZERO
		var knee := Vector3(side * 0.10, -0.29, -0.17)
		var foot := Vector3(side * 0.13, -0.53, 0.11)
		_strut(leg, "body", hip, knee, 0.15)
		_strut(leg, "brass", knee, foot, 0.11)
		_ball(leg, "glass", knee + Vector3(side * 0.06, 0, 0), Vector3.ONE * 0.12)
		_box(leg, "dark", foot + Vector3(0, 0, 0.07), Vector3(0.19, 0.12, 0.30))
		_box(leg, "brass", foot + Vector3(0, 0.055, 0.07), Vector3(0.18, 0.045, 0.25))
		_part(parts, "Laufbein%s" % int(side), Vector3(side * 0.28, 1.00, 0),
			Vector3(-side * 0.05, 0.09, -0.04), Vector3(0.54, 0, side * 0.34),
			Vector3(0.52, 0, 0), false, leg)

static func _materials(colors: PackedColorArray, light_side: bool, lights: bool) -> Dictionary:
	var key := str(colors) + str(light_side) + str(lights)
	if _material_cache.has(key):
		return _material_cache[key]
	var brass := colors[0] if colors.size() > 0 else Color("#d5a666")
	var accent := colors[1] if colors.size() > 1 else Color("#a6d9d5")
	var shades := {"brass": brass.lerp(Color("#d3a65c"), 0.35), "dark": Color("#303b42"),
		"body": Color("#c5a374") if light_side else Color("#45565d"),
		"glass": Color("#72bfc7") if light_side else Color("#8caecb")}
	var result := {}
	for name: String in shades:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = shades[name]
		mat.metallic = 0.72 if name in ["brass", "dark", "body"] else 0.25
		mat.roughness = 0.28 if name in ["brass", "glass"] else 0.41
		if name == "glass" and lights:
			mat.emission_enabled = true
			mat.emission = accent
			mat.emission_energy_multiplier = 0.22
		result[name] = mat
	_material_cache[key] = result
	return result

static func create(symbol: String, colors: PackedColorArray, lights: bool = true) -> Node3D:
	_init_primitives()
	var kind := symbol.to_lower()
	if not kind in SYMBOLS:
		kind = "p"
	if not _templates.has(kind):
		_templates[kind] = _build(kind)
	var mats := _materials(colors, symbol == symbol.to_upper(), lights)
	var root := Node3D.new()
	root.name = "UhrwerkWaechter"
	root.set_meta("clock_symbol", kind)
	for part: Dictionary in _templates[kind]:
		var joint := Node3D.new()
		joint.name = part.name
		joint.position = part.pivot
		joint.set_meta("clock_part", part)
		root.add_child(joint)
		for material: String in part.meshes:
			var instance := MeshInstance3D.new()
			instance.mesh = part.meshes[material]
			instance.material_override = mats[material]
			instance.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part.name == "Sockel"
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			joint.add_child(instance)
	pose(root, 1.0, 0.0, 0.0)
	return root

## Pose is absolute and therefore safe to sample in either direction or on skip.
static func pose(model: Node3D, unfold: float, action: float, time: float) -> void:
	var u := clampf(unfold, 0.0, 1.0)
	var a := clampf(action, 0.0, 1.0)
	var t := clampf(time, 0.0, 1.0)
	var symbol := String(model.get_meta("clock_symbol", "p"))
	var envelope := sin(PI * a) * u
	var pulse := sin(TAU * a * 1.6) * pow(1.0 - a, 0.5) * u
	for joint: Node3D in model.get_children():
		if not joint.has_meta("clock_part"):
			continue
		var part: Dictionary = joint.get_meta("clock_part")
		var offset := Vector3.ZERO
		var turn := Vector3.ZERO
		var stretch := Vector3.ONE
		var name := String(part.name)
		# Each mechanism moves about its own joints; all terms are absolute so
		# scrubbing or skipping never accumulates rotation or translation.
		match symbol:
			"p":
				if name == "Kappe":
					turn.x = 0.36 * envelope
					offset.y = 0.035 * envelope
				elif name == "Aufzug":
					turn.z = TAU * 1.1 * (1.0 - pow(1.0 - a, 2.0)) * u
			"n":
				if name == "Hals":
					turn.x = -0.55 * envelope + 0.19 * pulse
				elif name.begins_with("Laufbein"):
					var side := -1.0 if name.ends_with("-1") else 1.0
					var step := sin(TAU * a * 1.35 + (PI if side < 0.0 else 0.0)) * envelope
					turn.x = 0.98 * step
					turn.z = side * 0.16 * envelope
					offset.y = absf(step) * 0.045
			"b":
				if name == "Pendel":
					turn.z = sin(TAU * (a * 2.2 + t * 0.08)) * envelope * 1.18
				elif name == "Bogen":
					turn.y = -0.72 * envelope
			"r":
				if name.begins_with("Platte"):
					var side := -1.0 if name.ends_with("-1") else 1.0
					var press := sin(PI * smoothstep(0.20, 0.76, a)) * u
					offset = Vector3(side * 0.18 * press, 0.045 * press, 0)
					turn.z = side * 0.46 * press
				elif name == "Zinnen":
					offset.y = 0.12 * envelope
					turn.y = 0.17 * pulse
				elif name == "Trommel":
					stretch.y = 1.0 - 0.045 * envelope
			"q":
				if name == "Krone":
					turn.y = TAU * (a * 1.35 + t * 0.12) * u
					offset.y = 0.13 * envelope
				elif name == "Zifferblatt":
					turn.z = -TAU * (a * 1.6 + t * 0.18) * u
			"k":
				if name == "Krone":
					offset.y = 0.19 * envelope
					turn.x = 0.23 * envelope
					stretch = Vector3(1.0 + 0.13 * envelope, 1.0, 1.0 + 0.13 * envelope)
				elif name == "Uhrkern":
					turn.y = 0.31 * envelope
				elif name == "Zeiger":
					turn.z = TAU * (a * 2.0 + t * 0.18) * u
		joint.position = Vector3(part.pivot) + Vector3(part.shift) * (1.0 - u) + offset
		var motion := (a + t * 0.18) if bool(part.rotor) else sin(PI * a)
		joint.rotation = Vector3(part.fold) * (1.0 - u) + Vector3(part.sweep) * motion * u + turn
		joint.scale = stretch * lerpf(0.65, 1.0, u) if name != "Sockel" else Vector3.ONE
