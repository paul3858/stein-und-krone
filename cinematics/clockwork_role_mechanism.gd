extends Node3D
## Film-only clockwork armour and articulated tools. Local +Z is the face.
## All joints are sampled from film time; the actual board piece stays in its rig.

var _role := "P"
var _variant := 0
var _arms: Array[Node3D] = []
var _crown: Node3D
var _tool: Node3D
var _orbit: Node3D
var _plates: Node3D
var _jaws: Array[Node3D] = []
var _brass: Material
var _iron: Material
var _copper: Material
var _glass: Material
var _box := BoxMesh.new()
var _pin := CylinderMesh.new()
var _ring := TorusMesh.new()

func build(role: String, variant: int, brass: Material, iron: Material, copper: Material, glass: Material) -> void:
	_role = role
	_variant = posmod(variant, 3)
	_brass = brass
	_iron = iron
	_copper = copper
	_glass = glass
	_box.size = Vector3.ONE
	_pin.top_radius = 0.5
	_pin.bottom_radius = 0.5
	_pin.height = 1.0
	_pin.radial_segments = 10
	_ring.inner_radius = 0.72
	_ring.outer_radius = 1.0
	_ring.rings = 12
	_ring.ring_segments = 5
	# Staggered laminated pauldrons preserve the original piece's silhouette.
	for side: float in [-1.0, 1.0]:
		var shoulder := _joint(self, Vector3(side * 0.27, 1.15, 0))
		_arms.append(shoulder)
		var batch := {}
		_box_at(batch, _iron, Vector3(side * 0.10, 0, 0), Vector3(0.26, 0.25, 0.36))
		for i in range(3):
			_box_at(batch, _brass, Vector3(side * 0.11, 0.11 - i * 0.10, 0.015),
				Vector3(0.27 - i * 0.025, 0.025, 0.37 - i * 0.025))
		_pin_at(batch, _copper, Vector3(side * 0.23, 0, 0), Vector3(0.11, 0.08, 0.11),
			Basis(Vector3.FORWARD, PI * 0.5))
		_emit(shoulder, batch)
	_crown = _joint(self, Vector3(0, 1.45, 0))
	_plates = _joint(self, Vector3(0, 0.75, -0.22))
	_orbit = _joint(self, Vector3(0, 1.02, -0.27))
	_tool = _joint(self, Vector3(0.37, 0.91, 0.18))
	_role_details()
	if _variant == 2:
		# An articulated escapement clamps around the tool tip. Its two jaws
		# have separate pivots and close only at the contact beat.
		_gear(_joint(_orbit, Vector3(0, 0, -0.10)), 0.39, _brass, _copper)
		for side: float in [-1.0, 1.0]:
			var jaw := _joint(_tool, Vector3(side * 0.13, 0, 0.57))
			_jaws.append(jaw)
			var metal := {}
			_pin_at(metal, _copper, Vector3.ZERO, Vector3(0.13, 0.10, 0.13),
				Basis(Vector3.RIGHT, PI * 0.5))
			_rod(metal, _brass, Vector3.ZERO, Vector3(side * 0.22, 0, 0.26), 0.055)
			_rod(metal, _iron, Vector3(side * 0.22, 0, 0.26), Vector3(side * 0.07, 0, 0.51), 0.065)
			_blade(metal, Vector3(side * 0.07, 0, 0.45), 0.20, 0.085)
			_emit(jaw, metal)
	visible = false

func _role_details() -> void:
	var head := {}
	var back := {}
	var tool := {}
	match _role:
		"P":
			# Compact escapement infantry or a spring-driven acrobat.
			_box_at(head, _iron, Vector3(0, 0.07, 0.02), Vector3(0.34, 0.16, 0.29))
			_pin_at(head, _glass, Vector3(0, 0.08, 0.18), Vector3(0.12, 0.04, 0.12),
				Basis(Vector3.RIGHT, PI * 0.5))
			_rod(tool, _iron, Vector3(0, 0, -0.23), Vector3(0, 0, 0.37), 0.075)
			if _variant == 0:
				_blade(tool, Vector3(0, 0, 0.30), 0.67, 0.20)
			else:
				for s: float in [-1.0, 1.0]:
					_rod(back, _copper, Vector3(s * 0.10, 0, 0), Vector3(s * 0.42, 0.20, -0.18), 0.09)
					_box_at(back, _brass, Vector3(s * 0.43, 0.21, -0.18), Vector3(0.18, 0.12, 0.24))
				_blade(tool, Vector3(0, 0, 0.30), 0.48, 0.14)
		"N":
			# A visor and swept fins preserve the horse-head profile.
			_box_at(head, _iron, Vector3(0, 0.08, 0.12), Vector3(0.28, 0.20, 0.42))
			_box_at(head, _brass, Vector3(0, 0.18, 0.12), Vector3(0.30, 0.045, 0.43))
			_box_at(head, _glass, Vector3(0, 0.08, 0.34), Vector3(0.16, 0.07, 0.025))
			for i in range(4):
				_box_at(head, _copper, Vector3(0, 0.13 + i * 0.045, -0.13 - i * 0.06),
					Vector3(0.085, 0.20, 0.07), Basis(Vector3.RIGHT, -0.45))
			if _variant == 0:
				_blade(tool, Vector3(0, 0, 0.05), 1.05, 0.20)
			else:
				for s: float in [-1.0, 1.0]:
					_rod(back, _iron, Vector3(s * 0.20, 0.14, 0), Vector3(s * 0.41, -0.37, -0.26), 0.13)
					_box_at(back, _brass, Vector3(s * 0.42, -0.39, -0.23), Vector3(0.19, 0.13, 0.34))
				_rod(tool, _copper, Vector3(0, 0, -0.20), Vector3(0, 0, 0.40), 0.08)
				_blade(tool, Vector3(0, 0, 0.35), 0.65, 0.30)
		"B":
			# Tall mitre and an angled brass vane.
			_box_at(head, _iron, Vector3(0, 0.17, 0), Vector3(0.24, 0.32, 0.24))
			_box_at(head, _brass, Vector3(0, 0.32, 0), Vector3(0.18, 0.09, 0.19),
				Basis(Vector3.BACK, PI * 0.25))
			_rod(tool, _copper, Vector3(0, 0, -0.36), Vector3(0, 0, 0.31), 0.065)
			if _variant == 0:
				_blade(tool, Vector3(0, 0, 0.26), 1.23, 0.16)
			else:
				_pin_at(tool, _glass, Vector3(0, 0, 0.47), Vector3(0.21, 0.11, 0.21),
					Basis(Vector3.RIGHT, PI * 0.5))
				_blade(tool, Vector3(0, 0, 0.47), 0.72, 0.28)
				_gear(_orbit, 0.45, _brass, _copper)
		"R":
			# Battlements, piston columns and an optional mobile fortress.
			for i in range(5):
				var x := (float(i) - 2.0) * 0.12
				_box_at(head, _iron, Vector3(x, 0.20, 0), Vector3(0.09, 0.21, 0.28))
				_box_at(head, _brass, Vector3(x, 0.30, 0), Vector3(0.10, 0.035, 0.29))
			for s: float in [-1.0, 1.0]:
				_rod(back, _copper, Vector3(s * 0.18, 0.20, 0), Vector3(s * 0.39, -0.41, -0.19), 0.13)
				if _variant == 1:
					_box_at(back, _iron, Vector3(s * 0.40, 0, -0.12), Vector3(0.28, 0.64, 0.40))
					for j in range(3):
						_box_at(back, _brass, Vector3(s * 0.40, 0.22 - j * 0.20, -0.12), Vector3(0.30, 0.045, 0.43))
			_rod(tool, _iron, Vector3(0, 0, -0.38), Vector3(0, 0, 0.67), 0.13)
			_box_at(tool, _iron, Vector3(0, 0, 0.67), Vector3(0.57, 0.45, 0.29))
			for i in range(3):
				_box_at(tool, _brass, Vector3((i - 1) * 0.18, 0, 0.83), Vector3(0.13, 0.35, 0.07))
		"Q":
			_gear(_crown, 0.32, _brass, _copper)
			for i in range(5):
				var x := (float(i) - 2.0) * 0.12
				_box_at(head, _brass, Vector3(x, 0.23 + (0.13 if i == 2 else 0.0), 0.02),
					Vector3(0.07, 0.22, 0.13), Basis(Vector3.BACK, -x * 0.6))
			if _variant == 0:
				_blade(tool, Vector3(0, 0, 0.05), 1.08, 0.30)
				_gear(_tool, 0.22, _brass, _copper)
			else:
				_gear(_orbit, 0.62, _brass, _copper)
				_rod(tool, _copper, Vector3(0, 0, -0.25), Vector3(0, 0, 0.44), 0.08)
				_blade(tool, Vector3(0, 0, 0.40), 0.94, 0.39)
		_:
			# Royal governor: a crown and an axial machine-control sceptre.
			_gear(_crown, 0.38, _brass, _copper)
			for i in range(5):
				var x := (float(i) - 2.0) * 0.11
				_box_at(head, _brass, Vector3(x, 0.26 + (0.10 if i == 2 else 0.0), 0),
					Vector3(0.075, 0.23, 0.20))
			_rod(tool, _iron, Vector3(0, 0, -0.40), Vector3(0, 0, 0.77), 0.10)
			_pin_at(tool, _glass, Vector3(0, 0, 0.75), Vector3(0.25, 0.22, 0.25),
				Basis(Vector3.RIGHT, PI * 0.5))
			if _variant == 0:
				_gear(_tool, 0.28, _brass, _copper)
			else:
				_gear(_orbit, 0.68, _brass, _copper)
				for s: float in [-1.0, 1.0]:
					_rod(back, _brass, Vector3(s * 0.12, 0.10, 0), Vector3(s * 0.49, -0.27, -0.20), 0.10)
	_emit(_crown, head)
	_emit(_plates, back)
	_emit(_tool, tool)

func sample(p: float, unfold: float, hit: float, active: bool, show_tool: bool) -> void:
	var open := smoothstep(0.02, 0.80, unfold)
	visible = open > 0.001
	scale = Vector3.ONE * maxf(0.001, open)
	var wind := smoothstep(0.27, 0.40, p) * (1.0 - smoothstep(0.40, hit, p))
	var drive := pow(clampf((p - 0.40) / maxf(hit - 0.40, 0.01), 0.0, 1.0), 2.0)
	var rebound := sin(smoothstep(hit, 0.86, p) * PI) * (1.0 - smoothstep(0.78, 0.91, p))
	var force := drive * (1.0 - smoothstep(hit + 0.02, 0.90, p)) if active else 0.0
	var sweep := -wind * (0.85 if _variant == 0 else 1.35) + force * 0.43 - rebound * 0.28
	_tool.rotation = Vector3(sweep, (-0.55 if _variant else 0.12) * wind + force * 0.12, 0)
	_tool.visible = show_tool
	for i in range(_jaws.size()):
		var side := -1.0 if i == 0 else 1.0
		_jaws[i].rotation.y = side * (wind * 0.48 - force * 0.24 + rebound * 0.12)
	_crown.rotation.y = sin(p * TAU * 2.0) * open * (0.07 if _role in ["R", "K"] else 0.16)
	_plates.rotation.x = open * (0.16 + wind * 0.38 - force * 0.21)
	_orbit.rotation.z = open * (p * TAU * (1.4 if _variant else 0.65) + force * 0.24)
	for i in range(_arms.size()):
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation = Vector3(-wind * 0.22 + force * 0.32, 0, side * open * (0.10 + rebound * 0.18))

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

func _box_at(batch: Dictionary, material: Material, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	_stamp(batch, material, _box, at, size, basis)

func _pin_at(batch: Dictionary, material: Material, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	_stamp(batch, material, _pin, at, size, basis)

func _rod(batch: Dictionary, material: Material, a: Vector3, b: Vector3, radius: float) -> void:
	var d := b - a
	if d.length_squared() < 0.00001:
		return
	_pin_at(batch, material, (a + b) * 0.5, Vector3(radius * 2, d.length(), radius * 2),
		Basis(Quaternion(Vector3.UP, d.normalized())))

func _blade(batch: Dictionary, at: Vector3, length: float, width: float) -> void:
	# Layered tapered teeth give the blade a sharpened, faceted edge.
	for i in range(5):
		var f := float(i) / 5.0
		_box_at(batch, _brass if i == 0 else _iron, at + Vector3(0, 0, (f + 0.1) * length),
			Vector3(width * (1.0 - f * 0.85), 0.085 * (1.0 - f * 0.65), length * 0.21))
	_box_at(batch, _glass, at + Vector3(0, 0.045, length * 0.42), Vector3(width * 0.20, 0.022, length * 0.65))

func _gear(parent: Node3D, radius: float, rim: Material, hub: Material) -> void:
	var batch := {}
	_stamp(batch, rim, _ring, Vector3.ZERO, Vector3(radius, 0.08, radius), Basis(Vector3.RIGHT, PI * 0.5))
	_pin_at(batch, hub, Vector3.ZERO, Vector3(radius * 0.38, 0.12, radius * 0.38),
		Basis(Vector3.RIGHT, PI * 0.5))
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var r := Vector3(cos(a), sin(a), 0)
		_box_at(batch, rim, r * radius, Vector3(radius * 0.24, radius * 0.23, 0.07), Basis(Vector3.BACK, a))
		if i % 2 == 0:
			_box_at(batch, hub, r * radius * 0.48, Vector3(radius * 0.55, radius * 0.10, 0.055), Basis(Vector3.BACK, a))
	_emit(parent, batch)

func _stamp(batch: Dictionary, material: Material, shape: Mesh, at: Vector3, size: Vector3, basis: Basis) -> void:
	if not batch.has(material):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[material] = surface
	(batch[material] as SurfaceTool).append_from(shape, 0, Transform3D(basis.scaled_local(size), at))

func _emit(parent: Node3D, batch: Dictionary) -> void:
	for material: Material in batch:
		var item := MeshInstance3D.new()
		item.mesh = (batch[material] as SurfaceTool).commit()
		item.material_override = material
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(item)
