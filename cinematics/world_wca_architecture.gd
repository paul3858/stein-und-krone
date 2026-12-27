extends Node3D
## CIN-047. Articulated, deterministic background architecture for three rooms.
## Each moving module is baked locally. Sampling never creates geometry.

const BATCH := preload("res://cinematics/world_material_tools.gd")
var modules: Array[Node3D] = []
var homes: Array[Vector3] = []
var rotations: Array[Vector3] = []
var sizes: Array[Vector3] = []
var theme := ""
var variant := 0
var action := ""
var light_active := true
var stone: StandardMaterial3D
var edge: StandardMaterial3D
var glint: StandardMaterial3D
var dark: StandardMaterial3D
var rod_shape := CylinderMesh.new()
var taper_shape := CylinderMesh.new()
var branch_shape := CylinderMesh.new()
var box_shape := BoxMesh.new()
var bead_shape := SphereMesh.new()
var ice_shape: ArrayMesh
var slab_shape: ArrayMesh
var calyx_shape: ArrayMesh

func _material(color: Color, metal: float, rough: float, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func setup(room: String, choice: int, event_name: String, lit: bool) -> void:
	theme = room
	variant = clampi(choice, 0, 2)
	action = event_name
	light_active = lit
	rod_shape.top_radius = 1.0
	rod_shape.bottom_radius = 1.0
	rod_shape.height = 1.0
	rod_shape.radial_segments = 8
	rod_shape.rings = 0
	taper_shape.top_radius = 0.35
	taper_shape.bottom_radius = 1.0
	taper_shape.height = 1.0
	taper_shape.radial_segments = 7
	taper_shape.rings = 0
	branch_shape.top_radius = 0.73
	branch_shape.bottom_radius = 1.0
	branch_shape.height = 1.0
	branch_shape.radial_segments = 8
	branch_shape.rings = 0
	box_shape.size = Vector3.ONE
	bead_shape.radius = 1.0
	bead_shape.height = 2.0
	bead_shape.radial_segments = 8
	bead_shape.rings = 4
	if theme == "winter":
		ice_shape = _make_ice()
		slab_shape = _make_slab()
	elif theme == "coral":
		calyx_shape = _make_calyx()
	match theme:
		"winter":
			stone = _material(Color("#65a9c5"), 0.28, 0.23, 0.0)
			edge = _material(Color("#d1e6e8"), 0.38, 0.24, 0.0)
			glint = _material(Color("#8fe5ff"), 0.20, 0.22, 0.28 if lit else 0.0)
			dark = _material(Color("#355f78"), 0.52, 0.33, 0.0)
		"coral":
			stone = _material(Color("#d77d60"), 0.04, 0.57, 0.0)
			edge = _material(Color("#f4b77a"), 0.10, 0.46, 0.0)
			glint = _material(Color("#52d8c0"), 0.08, 0.34, 0.36 if lit else 0.0)
			dark = _material(Color("#70445a"), 0.04, 0.66, 0.0)
		_:
			stone = _material(Color("#b88648"), 0.73, 0.28, 0.0)
			edge = _material(Color("#eac282"), 0.68, 0.25, 0.0)
			glint = _material(Color("#8dc9ff"), 0.28, 0.25, 0.34 if lit else 0.0)
			dark = _material(Color("#42456c"), 0.60, 0.39, 0.0)
	match theme:
		"winter": _winter()
		"coral": _coral()
		"astral": _astral()
	for module in modules:
		BATCH.batch_static(module)
		homes.append(module.position)
		rotations.append(module.rotation)
		sizes.append(module.scale)

func _piece(parent: Node3D, shape: Mesh, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = shape
	obj.material_override = material
	obj.position = pos
	obj.scale = size
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var d := b - a
	if d.length_squared() < 0.00001:
		return
	var obj := _piece(parent, rod_shape, (a + b) * 0.5, Vector3(radius, d.length(), radius), material)
	obj.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(radius, d.length(), radius))

func _branch(parent: Node3D, points: Array[Vector3], radius: float, material: Material) -> void:
	for i in range(points.size() - 1):
		var delta := points[i + 1] - points[i]
		if delta.length_squared() < 0.00001:
			continue
		var r := radius * pow(0.73, i)
		var stem := _piece(parent, branch_shape, (points[i] + points[i + 1]) * 0.5,
			Vector3(r, delta.length() * 1.025, r), material)
		stem.basis = Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(r, delta.length() * 1.025, r))

func _module(pos: Vector3, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	node.position = pos
	node.rotation = rot
	modules.append(node)
	return node

func _arc(parent: Node3D, radius: float, start: float, end: float, count: int, thickness: float, material: Material, z: float = 0.0) -> void:
	for i in range(count):
		var a := lerpf(start, end, float(i) / count)
		var b := lerpf(start, end, float(i + 1) / count)
		_rod(parent, Vector3(cos(a) * radius, sin(a) * radius, z),
			Vector3(cos(b) * radius, sin(b) * radius, z), thickness, material)

func _make_ice() -> ArrayMesh:
	# Uneven fracture planes and an off-axis tip catch the moving key light.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	var shoulder: Array[Vector3] = []
	for i in range(6):
		var a := TAU * float(i) / 6.0
		rim.append(Vector3(cos(a), 0.0, sin(a)))
		shoulder.append(Vector3(cos(a) * 0.69 + 0.11, 0.64 + sin(a * 2.0) * 0.065, sin(a) * 0.69))
	for i in range(6):
		var j := (i + 1) % 6
		for v: Vector3 in [rim[i], shoulder[i], rim[j], rim[j], shoulder[i], shoulder[j],
				shoulder[i], Vector3(0.39, 1.0, -0.15), shoulder[j]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _make_calyx() -> ArrayMesh:
	# A fluted open cup, with a folded rim and a narrow inner wall.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var b := TAU * float(i + 1) / 12.0
		var lo_a := Vector3(cos(a) * 0.40, 0, sin(a) * 0.40)
		var lo_b := Vector3(cos(b) * 0.40, 0, sin(b) * 0.40)
		var top_a := Vector3(cos(a) * 1.0, 0.95 if i % 2 else 0.72, sin(a) * 1.0)
		var top_b := Vector3(cos(b) * 1.0, 0.72 if i % 2 else 0.95, sin(b) * 1.0)
		var in_a := Vector3(cos(a) * 0.75, top_a.y - 0.08, sin(a) * 0.75)
		var in_b := Vector3(cos(b) * 0.75, top_b.y - 0.08, sin(b) * 0.75)
		for v: Vector3 in [lo_a, top_a, lo_b, lo_b, top_a, top_b, top_a, in_a, top_b,
				top_b, in_a, in_b, in_a, Vector3(0, 0.18, 0), in_b]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _make_slab() -> ArrayMesh:
	# Bevelled, cleaved strata rather than rectangular masonry.
	var outline := [Vector2(-1, -0.55), Vector2(-0.55, -1), Vector2(0.75, -0.87),
		Vector2(1, -0.20), Vector2(0.77, 0.81), Vector2(-0.64, 1)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var a0 := Vector3(a.x * 0.78, -0.5, a.y * 0.78)
		var b0 := Vector3(b.x * 0.78, -0.5, b.y * 0.78)
		var a1 := Vector3(a.x, 0.08 + a.x * 0.12, a.y)
		var b1 := Vector3(b.x, 0.08 + b.x * 0.12, b.y)
		var a2 := Vector3(a.x * 0.88, 0.5 + a.x * 0.12, a.y * 0.88)
		var b2 := Vector3(b.x * 0.88, 0.5 + b.x * 0.12, b.y * 0.88)
		for v: Vector3 in [a0, a1, b0, b0, a1, b1, a1, a2, b1, b1, a2, b2,
				a2, Vector3(0, 0.53, 0), b2]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _winter() -> void:
	# Rear ice architecture: hinged ribs, stratified sliding shelves, or a vault.
	for i in range(7):
		var u := float(i - 3)
		var root := _module(Vector3(u * 1.85, 0.0, -7.5 + absf(u) * 0.30))
		if variant == 0:
			_piece(root, box_shape, Vector3(0, 0.18, 0), Vector3(1.42, 0.36, 1.15), dark)
			var height := 4.15 + absf(u) * 0.20 + sin(float(i) * 2.1) * 0.20
			_piece(root, ice_shape, Vector3(0, 0.32, 0), Vector3(0.55, height, 0.65), stone)
			_rod(root, Vector3(0, 0.40, 0.62), Vector3(0.15, height * 0.66, 0.43), 0.023, edge)
			_rod(root, Vector3(0.15, height * 0.66, 0.43), Vector3(0.21, height + 0.25, -0.08), 0.018, glint)
			for side: float in [-1.0, 1.0]:
				var spur := _piece(root, ice_shape, Vector3(side * 0.52, 0.30, 0.05),
					Vector3(0.23, 1.35 + absf(u) * 0.14, 0.32), stone)
				spur.rotation.z = -side * 0.30
				_rod(root, Vector3(side * 0.71, 0.34, 0.41), Vector3(side * 0.21, 1.8, 0.40), 0.040, edge)
		elif variant == 1:
			# Glacial strata separate sideways, exposing luminous seams.
			for j in range(4):
				var y := 0.55 + float(j) * 1.03
				var x := sin(float(i + j) * 1.7) * 0.16
				var shelf := _piece(root, slab_shape, Vector3(x, y, 0),
					Vector3(0.88 - j * 0.025, 0.82, 0.55 - j * 0.045), stone if j % 2 else dark)
				shelf.rotation.z = sin(float(i + j) * 1.3) * 0.065
				_rod(root, Vector3(-0.62, y + 0.30, 0.39), Vector3(0.62, y + 0.37, 0.34), 0.025, glint if j % 2 else edge)
			_piece(root, ice_shape, Vector3(0, 4.12, 0), Vector3(0.31, 1.0, 0.31), stone)
		else:
			# Interlocking voussoirs form a ribbed, pointed ice nave.
			_piece(root, box_shape, Vector3(0, 0.20, 0), Vector3(1.42, 0.4, 1.1), dark)
			for j in range(4):
				var y := 0.65 + float(j) * 1.03
				var x := -u * float(j) * 0.055
				var block := _piece(root, slab_shape, Vector3(x, y, 0), Vector3(0.44, 1.02, 0.49), stone)
				block.rotation.z = u * 0.055
				_rod(root, Vector3(x - 0.31, y + 0.34, 0.38), Vector3(x + 0.31, y + 0.38, 0.35), 0.025, edge)
			_piece(root, ice_shape, Vector3(-u * 0.18, 4.03, 0), Vector3(0.45, 1.15, 0.45), stone)

func _coral() -> void:
	for i in range(7):
		var u := float(i - 3)
		var root := _module(Vector3(u * 1.95, 0.0, -8.9 + absf(u) * 0.18), Vector3(0, sin(float(i) * 2.3) * 0.55, 0))
		root.scale = Vector3(0.90 + sin(float(i) * 1.7) * 0.12, 0.76 + cos(float(i) * 2.1) * 0.12, 0.9)
		_piece(root, bead_shape, Vector3(0, 0.10, 0), Vector3(0.86, 0.22, 0.66), dark)
		if variant == 0:
			# Ramified antler coral, each limb ending in a calyx.
			for j in range(3):
				var side := float(j - 1)
				var elbow := Vector3(side * 0.43, 1.55 + (1.0 - absf(side)) * 0.68, sin(float(i + j)) * 0.24)
				var tip := Vector3(side * 0.90 + sin(float(i)) * 0.23, 2.65 + (1.0 - absf(side)) * 1.0, -0.18)
				_branch(root, [Vector3(0, 0.18, 0), elbow * Vector3(0.65, 0.55, 0.65), elbow, tip], 0.20, stone)
				_calyx(root, tip, 0.21, Vector3(side * 0.35, 1, 0))
				if j != 1:
					var bud := elbow + Vector3(side * 0.48, 0.38, 0.16)
					_branch(root, [elbow, elbow.lerp(bud, 0.5) + Vector3(0, 0.06, 0), bud], 0.09, stone)
					_calyx(root, bud, 0.12, Vector3(side * 0.7, 0.8, 0.3))
		elif variant == 1:
			# Spiral colonies climb a braided current.
			var last := Vector3(0, 0.18, 0)
			for j in range(6):
				var a := float(j) * 1.12 + float(i) * 0.35
				var next := Vector3(cos(a) * 0.42, 0.72 + j * 0.62, sin(a) * 0.32)
				_rod(root, last, next, 0.12 - j * 0.009, stone)
				var bud := next + Vector3(cos(a) * 0.30, 0.22, sin(a) * 0.22)
				_rod(root, next, bud, 0.06, edge)
				_calyx(root, bud, 0.13, Vector3(cos(a) * 0.45, 1, sin(a) * 0.45))
				last = next
		else:
			# Plate coral opens as stacked, fluted shelves.
			_rod(root, Vector3.ZERO, Vector3(0, 3.65, 0), 0.15, stone)
			for j in range(3):
				var y := 0.90 + j * 1.12
				var radius := 0.72 - j * 0.12
				_piece(root, taper_shape, Vector3(0, y, 0), Vector3(radius, 0.27, radius * 0.72), stone).rotation.z = PI
				for k in range(6):
					var a := TAU * float(k) / 6.0
					_rod(root, Vector3(0, y - 0.12, 0), Vector3(cos(a) * radius, y + 0.11, sin(a) * radius * 0.72), 0.025, edge)
				_piece(root, bead_shape, Vector3(0, y + 0.16, 0), Vector3(0.14, 0.10, 0.14), glint)

func _calyx(parent: Node3D, tip: Vector3, radius: float, axis: Vector3) -> void:
	var cup := Node3D.new()
	parent.add_child(cup)
	cup.position = tip
	cup.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	_piece(cup, calyx_shape, Vector3.ZERO, Vector3(radius, radius, radius), edge)
	_piece(cup, bead_shape, Vector3(0, radius * 0.27, 0),
		Vector3(radius * 0.29, radius * 0.30, radius * 0.29), glint)

func _astral() -> void:
	# Instrument frames stay behind the actors even when tilted.
	for i in range(5):
		var u := float(i - 2)
		var root := _module(Vector3(u * 2.55, 2.55 + (1.0 - absf(u) / 2.0) * 0.8, -8.0 + absf(u) * 0.26))
		if variant == 0:
			# Armillary meridian with engraved radial ticks.
			_arc(root, 1.12, 0, TAU, 24, 0.057, edge)
			_arc(root, 0.82, 0, TAU, 20, 0.027, dark)
			for j in range(8):
				var a := TAU * float(j) / 8.0
				var d := Vector3(cos(a), sin(a), 0)
				_rod(root, d * 0.82, d * 1.11, 0.027, stone)
				_piece(root, bead_shape, d * 1.12, Vector3.ONE * 0.073, glint if j % 2 else edge)
			_rod(root, Vector3(-0.75, 0, 0), Vector3(0.75, 0, 0), 0.025, stone)
		elif variant == 1:
			# Suspended constellation triangulation with unequal star nodes.
			var points := [Vector3(-1, -0.5, 0), Vector3(-0.45, 0.84, 0.12),
				Vector3(0.33, 0.42, -0.14), Vector3(1.08, -0.36, 0), Vector3(0.05, -0.92, 0.08)]
			for j in range(points.size()):
				_rod(root, points[j], points[(j + 1) % points.size()], 0.025, stone)
				_piece(root, bead_shape, points[j], Vector3.ONE * (0.13 if j == 2 else 0.075), glint)
			_rod(root, points[1], points[4], 0.022, edge)
		else:
			# Eclipse shutters: overlapping, individually ribbed arc segments.
			for j in range(6):
				var a := TAU * float(j) / 6.0
				_arc(root, 1.08, a + 0.06, a + 0.85, 4, 0.076, stone)
				_rod(root, Vector3(cos(a) * 0.45, sin(a) * 0.45, 0.04),
					Vector3(cos(a + 0.30) * 1.08, sin(a + 0.30) * 1.08, 0), 0.044, edge)
				_piece(root, bead_shape, Vector3(cos(a) * 0.45, sin(a) * 0.45, 0.04), Vector3.ONE * 0.065, glint)

func sample(p: float, hit: float) -> void:
	# A different propagation field for each action. All values are functions
	# of absolute progress, so scrubbing or skipping restores the same pose.
	var settle := 1.0 - smoothstep(0.78, 0.99, p)
	for i in range(modules.size()):
		var u := float(i) / float(maxi(1, modules.size() - 1))
		var rank := u
		match action:
			"castle": rank = absf(u - 0.5) * 2.0
			"promotion": rank = 1.0 - absf(u - 0.5) * 2.0
			"mate": rank = absf(u - 0.5) * 2.0
			"capture_rook": rank = u
			_: rank = fposmod(u + 0.18, 1.0)
		var open := smoothstep(0.12 + rank * 0.09, 0.40 + rank * 0.09, p) * settle
		var shock := smoothstep(hit - 0.018 + rank * 0.026, hit + 0.035 + rank * 0.026, p) \
			* (1.0 - smoothstep(hit + 0.06 + rank * 0.015, 0.92, p))
		var node := modules[i]
		var side := signf(u - 0.5)
		node.position = homes[i]
		node.rotation = rotations[i]
		node.scale = sizes[i]
		match theme:
			"winter":
				if variant == 0:
					node.rotation.z += side * (open * 0.34 + shock * 0.13)
					node.position.y -= absf(u - 0.5) * open * 0.38
				elif variant == 1:
					node.position.x += side * open * (0.52 + shock * 0.22)
					node.position.y += open * 0.12
				else:
					node.rotation.z -= side * open * 0.21
					node.position.y += open * (0.38 + shock * 0.18)
			"coral":
				if variant == 0:
					node.rotation.z += sin(p * 7.0 - u * 3.0) * open * 0.16 + side * shock * 0.12
					node.scale = sizes[i] * Vector3(1.0, 1.0 + open * 0.12, 1.0)
				elif variant == 1:
					node.rotation.y += open * (0.46 + u * 0.55) + shock * 0.16
					node.position.y += open * 0.18
				else:
					node.rotation.x = open * 0.23 + shock * 0.19
					node.position.y -= shock * 0.08
			_:
				if variant == 0:
					node.rotation.y = side * open * 0.84
					node.rotation.z = open * u * 0.32 + shock * 0.13
				elif variant == 1:
					node.position.y += sin(open * PI * 0.5) * (0.35 + u * 0.28)
					node.rotation.z = open * (u - 0.5) * 1.0 + shock * 0.22
				else:
					node.rotation.z = open * (0.52 + u * 0.34) - shock * 0.25
					node.rotation.y = side * open * 0.32
		# The same room responds differently to the act itself. The hinge
		# displacement is damped after the beat; no accumulated simulation is
		# needed when the director seeks or skips.
		match action:
			"castle":
				# Two independent wings slide apart for the crossing pieces.
				node.position.x += side * open * 0.38
				node.rotation.y += side * open * 0.16
			"promotion":
				# The centre rises first and the lift spreads to the wings.
				node.position.y += open * (1.0 - absf(u - 0.5) * 2.0) * 0.48
				node.scale.y *= 1.0 + open * (1.0 - absf(u - 0.5) * 2.0) * 0.10
			"capture_rook":
				# A rigid compression travels across the rear structure.
				node.position.x += shock * (0.22 if theme == "winter" else 0.14)
				node.rotation.z -= shock * (0.08 + u * 0.06)
			"capture_queen":
				# The stronger strike twists the structure around its centre.
				node.rotation.y += shock * (0.22 + u * 0.24)
				node.position.y += shock * (0.08 + absf(u - 0.5) * 0.14)
			"mate":
				# Converging wings settle into a closed silhouette.
				node.position.x -= side * open * 0.36
				node.rotation.z += side * open * 0.17
	if light_active:
		var flash := smoothstep(hit - 0.035, hit + 0.015, p) * (1.0 - smoothstep(hit + 0.035, 0.90, p))
		glint.emission_energy_multiplier = 0.24 + flash * (0.38 if action in ["capture_queen", "mate"] else 0.22)
