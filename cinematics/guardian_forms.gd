extends Node3D
## Film-only guardians. +Z is the face, the origin is the sole of the figure.
## Geometry is batched per moving joint and material. The cache is shared by
## both colours and all simultaneous instances of a world/role combination.

const NAMES := {
	"stone": "Steingolem", "forest": "Wurzelhirsch", "forge": "Glutschmied",
	"winter": "Frostwächter", "clockwork": "Uhrwerk-Automat", "coral": "Riffhüter",
	"astral": "Sternenorakel", "porcelain": "Porzellankranich",
	"jade": "Jade-Wächter", "aurora": "Polarlichtgeist",
}
## Dark substrate, body, inlay and luminous core.
const COLORS := {
	"stone": ["#343b42", "#828485", "#b99b71", "#ffc465"],
	"forest": ["#263b30", "#68854c", "#c5a868", "#a4ef78"],
	"forge": ["#382d30", "#a95037", "#e7a35c", "#ff692e"],
	"winter": ["#36546b", "#80b9cd", "#e4e9e9", "#93edff"],
	"clockwork": ["#34464b", "#916c46", "#e2b974", "#5ee7df"],
	"coral": ["#3c475e", "#c77e83", "#edbc96", "#58e3cf"],
	"astral": ["#323052", "#655b99", "#c2a9eb", "#91baff"],
	"porcelain": ["#3e536a", "#e0d8c8", "#bd9058", "#74c7ff"],
	"jade": ["#233e39", "#48856d", "#b8c786", "#62e9ac"],
	"aurora": ["#344763", "#77a5b7", "#bdb9ec", "#81f5d3"],
}
const JOINTS := {
	"body": Vector3.ZERO, "head": Vector3(0, 1.40, 0),
	"left": Vector3(-0.33, 1.23, 0), "right": Vector3(0.33, 1.23, 0),
	"fin_l": Vector3(-0.20, 1.23, -0.17), "fin_r": Vector3(0.20, 1.23, -0.17),
}
const WIDTH := {"P": 0.88, "N": 0.96, "B": 0.82, "R": 1.24, "Q": 1.03, "K": 1.12}
const HEIGHT := {"P": 0.77, "N": 1.00, "B": 1.08, "R": 0.96, "Q": 1.06, "K": 1.10}
const HEAD_SCALE := {
	"P": Vector3(1.10, 0.90, 1.10), "N": Vector3(1.34, 1.38, 1.70),
	"B": Vector3(0.94, 1.48, 1.05), "R": Vector3(1.24, 1.02, 1.24),
	"Q": Vector3(1.36, 1.32, 1.27), "K": Vector3(1.25, 1.34, 1.23),
}
const FIN_SCALE := {"P": 0.62, "N": 1.00, "B": 0.88, "R": 1.00, "Q": 1.16, "K": 1.06}
const THEME_SCALE := {
	"stone": Vector3(1.17, 0.95, 1.18), "forest": Vector3(0.90, 1.10, 1.02),
	"forge": Vector3(1.13, 0.96, 1.17), "winter": Vector3(0.93, 1.05, 0.95),
	"clockwork": Vector3(1.02, 1.02, 0.96), "coral": Vector3(1.06, 0.98, 1.10),
	"astral": Vector3(0.94, 1.07, 0.92), "porcelain": Vector3(0.88, 1.06, 0.96),
	"jade": Vector3(1.07, 1.02, 1.03), "aurora": Vector3(0.93, 1.04, 0.96),
}
const HEAD_OFFSET := {
	"forest": Vector3(0, 0.09, 0.13), "porcelain": Vector3(0, 0.24, 0.13),
	"astral": Vector3(0, 0.08, -0.02), "aurora": Vector3(0, 0.06, 0),
}

static var _shapes: Dictionary = {}
static var _geometry: Dictionary = {}
static var _materials: Dictionary = {}

var _joints: Dictionary = {}
var _skin := "stone"

static func form_name(skin_id: String) -> String:
	return String(NAMES.get(skin_id, NAMES["stone"]))

static func create_form(skin_id: String, kind: String, light_side: bool, include_legacy_geometry := true) -> Node3D:
	var skin: String = skin_id if COLORS.has(skin_id) else "stone"
	var role: String = kind.to_upper() if WIDTH.has(kind.to_upper()) else "P"
	var key := skin + ":" + role
	if include_legacy_geometry and not _geometry.has(key):
		_geometry[key] = _make_geometry(skin, role)
	var ink: Array = _inks(skin, light_side) if include_legacy_geometry else []
	var form: Variant = (load("res://cinematics/guardian_forms.gd") as GDScript).new()
	form.name = form_name(skin).replace(" ", "_")
	form._skin = skin
	var rig := Node3D.new()
	rig.name = "Rig"
	rig.scale = Vector3(float(WIDTH[role]), float(HEIGHT[role]), float(WIDTH[role])) * Vector3(THEME_SCALE[skin])
	form.add_child(rig)
	var groups: Dictionary = _geometry[key] if include_legacy_geometry else {}
	for joint: String in JOINTS:
		var pivot := Node3D.new()
		pivot.name = joint
		pivot.position = JOINTS[joint]
		# Sculpted forms already have role-specific proportions and socket
		# positions. Legacy offsets would lift their heads off the neck.
		if joint == "head" and include_legacy_geometry:
			pivot.position += Vector3(HEAD_OFFSET.get(skin, Vector3.ZERO))
			pivot.scale = Vector3(HEAD_SCALE[role])
		elif joint in ["fin_l", "fin_r"] and include_legacy_geometry:
			pivot.scale = Vector3.ONE * float(FIN_SCALE[role])
		rig.add_child(pivot)
		form._joints[joint] = pivot
		var surfaces: Dictionary = groups.get(joint, {})
		for color_index: int in surfaces:
			var part := MeshInstance3D.new()
			part.mesh = surfaces[color_index]
			part.material_override = ink[color_index]
			pivot.add_child(part)
	form.sample_form(0.0, 0.0, 0.0)
	return form

## Local joint rotations are absolute, so seeking and skipping are reversible.
func sample_form(opened: float, action: float, progress: float) -> void:
	var reveal := clampf(opened, 0.0, 1.0)
	var force := clampf(action, 0.0, 1.0)
	var sway := sin(progress * TAU * (2.1 if _skin == "clockwork" else 1.2))
	var head: Node3D = _joints["head"]
	head.rotation = Vector3(0.06 * (1.0 - reveal), sway * 0.06 * reveal + force * 0.13, 0)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var arm: Node3D = _joints["left" if i == 0 else "right"]
		var fin: Node3D = _joints["fin_l" if i == 0 else "fin_r"]
		arm.rotation = Vector3(-force * (0.90 if i == 1 else 0.26),
			-side * force * 0.14, side * (0.76 * (1.0 - reveal) + 0.04 * force))
		fin.rotation = Vector3(-reveal * 0.06 * sway, side * reveal * 0.08,
			side * (1.05 * (1.0 - reveal) + force * 0.12))

static func _primitives() -> void:
	if not _shapes.is_empty():
		return
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var block := BoxMesh.new()
	block.size = Vector3.ONE
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 10
	cylinder.rings = 1
	var point := CylinderMesh.new()
	point.top_radius = 0.025
	point.bottom_radius = 0.5
	point.height = 1.0
	point.radial_segments = 5
	point.rings = 1
	var flare := CylinderMesh.new()
	flare.top_radius = 0.24
	flare.bottom_radius = 0.5
	flare.height = 1.0
	flare.radial_segments = 10
	flare.rings = 1
	var torus := TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.5
	torus.rings = 16
	torus.ring_segments = 6
	_shapes = {"ball": sphere, "box": block, "tube": cylinder, "point": point, "ring": torus, "flare": flare}
	# Each world has a distinct cut of stone, wood, glass or metal. These
	# meshes use flat facets and skewed profiles rather than scaled spheres.
	for skin: String in COLORS:
		_shapes[skin] = _world_loft(skin)

## Faceted solid with bevelled rings. Ring entries hold x/z radii and x/z
## offsets. The silhouette is authored per material, with a different cut
## for each world. Vertices are shared only within each facet.
static func _world_loft(skin: String) -> ArrayMesh:
	var profile: Array
	var sides := 8
	var twist := 0.0
	var irregular := 0.0
	var square := 1.0
	match skin:
		"stone":
			sides = 7
			irregular = 0.20
			profile = [Vector4(0.26, 0.25, -0.07, 0.02), Vector4(0.46, 0.42, -0.04, 0),
				Vector4(0.50, 0.47, 0, 0), Vector4(0.40, 0.39, 0.03, -0.02), Vector4(0.26, 0.28, 0.06, -0.04)]
		"forest":
			sides = 9
			twist = 0.42
			irregular = 0.22
			profile = [Vector4(0.45, 0.41, 0, 0), Vector4(0.36, 0.35, -0.03, 0.03),
				Vector4(0.28, 0.31, 0.02, 0.04), Vector4(0.31, 0.29, 0.08, 0.02), Vector4(0.24, 0.27, 0.10, 0)]
		"forge":
			sides = 8
			square = 0.74
			profile = [Vector4(0.38, 0.36, 0, 0), Vector4(0.49, 0.46, 0, 0),
				Vector4(0.50, 0.49, 0, 0), Vector4(0.48, 0.45, 0, 0), Vector4(0.34, 0.35, 0, 0)]
		"winter":
			sides = 5
			twist = 0.13
			profile = [Vector4(0.30, 0.29, 0, 0), Vector4(0.44, 0.39, 0, 0),
				Vector4(0.42, 0.36, 0, 0), Vector4(0.22, 0.23, -0.07, 0.04), Vector4(0.02, 0.02, -0.12, 0.08)]
		"clockwork":
			sides = 12
			profile = [Vector4(0.39, 0.39, 0, 0), Vector4(0.48, 0.48, 0, 0),
				Vector4(0.39, 0.39, 0, 0), Vector4(0.48, 0.48, 0, 0), Vector4(0.37, 0.37, 0, 0)]
		"coral":
			sides = 7
			twist = -0.38
			irregular = 0.25
			profile = [Vector4(0.27, 0.27, 0, 0), Vector4(0.36, 0.32, -0.05, 0),
				Vector4(0.43, 0.39, 0.03, 0), Vector4(0.49, 0.42, 0.06, 0.04), Vector4(0.31, 0.29, 0.08, 0.04)]
		"astral":
			sides = 6
			twist = 0.52
			profile = [Vector4(0.19, 0.19, 0, 0), Vector4(0.41, 0.37, 0, 0),
				Vector4(0.50, 0.48, 0, 0), Vector4(0.34, 0.35, 0, 0), Vector4(0.14, 0.14, 0, 0)]
		"porcelain":
			sides = 12
			profile = [Vector4(0.44, 0.38, 0, 0), Vector4(0.36, 0.33, 0, 0),
				Vector4(0.27, 0.29, 0, 0.03), Vector4(0.40, 0.34, 0, 0.02), Vector4(0.44, 0.39, 0, 0)]
		"jade":
			sides = 8
			square = 0.40
			profile = [Vector4(0.47, 0.44, 0, 0), Vector4(0.49, 0.46, 0, 0),
				Vector4(0.38, 0.36, 0, 0), Vector4(0.41, 0.39, 0, 0), Vector4(0.30, 0.30, 0, 0)]
		_:
			sides = 5
			twist = 0.65
			profile = [Vector4(0.15, 0.17, -0.06, 0), Vector4(0.32, 0.33, -0.05, 0),
				Vector4(0.42, 0.40, 0.02, 0), Vector4(0.29, 0.29, 0.10, 0), Vector4(0.015, 0.02, 0.18, 0)]
	var rings: Array = []
	for row in range(profile.size()):
		var q: Vector4 = profile[row]
		var y := -0.5 + float(row) / float(profile.size() - 1)
		var ring_points: Array[Vector3] = []
		for i in range(sides):
			var a := TAU * float(i) / float(sides) + twist * float(row) / float(profile.size() - 1)
			var cx := cos(a)
			var sz := sin(a)
			var rx := signf(cx) * pow(absf(cx), square)
			var rz := signf(sz) * pow(absf(sz), square)
			var rough := 1.0 + irregular * sin(float(i) * 2.71 + float(row) * 0.83)
			ring_points.append(Vector3(q.z + q.x * rx * rough, y, q.w + q.y * rz * rough))
		rings.append(ring_points)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for row in range(rings.size() - 1):
		for i in range(sides):
			var j := (i + 1) % sides
			var a: Vector3 = rings[row][i]
			var c: Vector3 = rings[row][j]
			var d: Vector3 = rings[row + 1][j]
			var e: Vector3 = rings[row + 1][i]
			for v: Vector3 in [a, c, e, c, d, e]:
				surface.add_vertex(v)
	for i in range(1, sides - 1):
		for v: Vector3 in [rings[0][0], rings[0][i + 1], rings[0][i],
				rings[-1][0], rings[-1][i], rings[-1][i + 1]]:
			surface.add_vertex(v)
	surface.generate_normals()
	# SurfaceTool.append_from must receive indexed geometry consistently.
	# PrimitiveMesh is indexed, while the generated facets are initially not.
	# Without indexing, later facets have vertices but no draw indices when
	# appended to the same material batch as a primitive.
	surface.index()
	return surface.commit()

static func _inks(skin: String, light_side: bool) -> Array:
	var key := skin + ("_light" if light_side else "_dark")
	if _materials.has(key):
		return _materials[key]
	var palette: Array = COLORS[skin]
	var inks: Array = []
	for i in range(4):
		var m := StandardMaterial3D.new()
		var c := Color(String(palette[i]))
		if i == 1:
			c = c.lerp(Color("#e4d8c4") if light_side else Color("#242d3b"), 0.12 if light_side else 0.26)
		m.albedo_color = c
		m.metallic = [0.35, 0.40, 0.72, 0.18][i]
		m.roughness = [0.66, 0.45, 0.29, 0.32][i]
		if skin == "stone" and i < 3:
			m.metallic = [0.03, 0.06, 0.18][i]
			m.roughness = [0.90, 0.78, 0.65][i]
		# Only the broad cast surfaces receive grain. The inlays, cores and
		# clockwork grooves are already modelled and remain clean at a distance.
		if skin != "clockwork" and i in [0, 1]:
			var path := "res://cinematics/surfaces/%s_normal.png" % skin
			if ResourceLoader.exists(path):
				m.normal_enabled = true
				m.normal_texture = load(path) as Texture2D
				m.normal_scale = (0.12 if skin in ["porcelain", "winter", "jade"] else 0.20) * (0.75 if i == 0 else 1.0)
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 2.8
		if i == 3:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 0.8
		inks.append(m)
	_materials[key] = inks
	return inks

## Positions below are expressed in the unposed rig. Subtracting the joint
## origin before batching preserves a usable pivot without extra draw calls.
static func _stamp(batches: Dictionary, joint: String, color_index: int, shape: String,
		at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var by_color: Dictionary = batches.get(joint, {})
	if not by_color.has(color_index):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		by_color[color_index] = tool
		batches[joint] = by_color
	var basis := Basis.from_euler(rot).scaled_local(size)
	var pose := Transform3D(basis, at - Vector3(JOINTS[joint]))
	(by_color[color_index] as SurfaceTool).append_from(_shapes[shape] as Mesh, 0, pose)

static func _link(batches: Dictionary, joint: String, ink: int, shape: String,
		a: Vector3, b: Vector3, diameter: float) -> void:
	var direction := b - a
	if direction.length_squared() < 0.00001:
		return
	var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
	_stamp(batches, joint, ink, shape, (a + b) * 0.5,
		Vector3(diameter, direction.length(), diameter), basis.get_euler())

static func _make_geometry(skin: String, role: String) -> Dictionary:
	_primitives()
	var b: Dictionary = {}
	# Stepped footing, articulated legs and a layered chest with a central core.
	_stamp(b, "body", 0, "tube", Vector3(0, 0.055, 0), Vector3(0.95, 0.11, 0.83))
	_stamp(b, "body", 2, "tube", Vector3(0, 0.11, 0), Vector3(0.90, 0.035, 0.79))
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(s * 0.16, 0.80, 0)
		var knee := Vector3(s * 0.22, 0.47, 0.05)
		var ankle := Vector3(s * 0.23, 0.23, -0.03)
		match role:
			"P":
				knee = Vector3(s * 0.20, 0.49, 0.08)
				ankle = Vector3(s * 0.20, 0.24, 0.01)
			"N":
				knee = Vector3(s * 0.24, 0.51, 0.18)
				ankle = Vector3(s * 0.24, 0.23, -0.13)
			"R":
				knee = Vector3(s * 0.30, 0.49, 0.04)
				ankle = Vector3(s * 0.33, 0.23, -0.03)
			"K":
				knee = Vector3(s * 0.24, 0.47, 0.02)
				ankle = Vector3(s * 0.25, 0.23, -0.03)
		if skin == "forest":
			# The grove guardian stands on bent, hoofed legs.
			knee = Vector3(s * 0.20, 0.51, 0.17)
			ankle = Vector3(s * 0.23, 0.24, -0.13)
		elif skin == "porcelain":
			knee = Vector3(s * 0.16, 0.47, -0.10)
			ankle = Vector3(s * 0.18, 0.21, 0.01)
		elif skin == "stone" or skin == "forge":
			knee = Vector3(s * 0.26, 0.49, 0.07)
			ankle = Vector3(s * 0.30, 0.23, -0.03)
		_link(b, "body", 0, skin, hip, knee, 0.21 if skin != "stone" else 0.27)
		_link(b, "body", 1, skin, knee, ankle, 0.24 if skin != "stone" else 0.34)
		_stamp(b, "body", 0, skin, knee, Vector3(0.23, 0.19, 0.25), Vector3(0.1, s * 0.15, 0))
		_stamp(b, "body", 2, "ball", knee + Vector3(0, 0, 0.095), Vector3(0.12, 0.12, 0.10))
		if skin in ["forest", "stone", "forge", "jade"]:
			_stamp(b, "body", 1, skin, ankle + Vector3(0, -0.045, 0.10), Vector3(0.29, 0.20, 0.41),
				Vector3(0, s * 0.13, 0))
		else:
			_stamp(b, "body", 1, skin, ankle + Vector3(0, -0.035, 0.105), Vector3(0.25, 0.16, 0.44))
		_stamp(b, "body", 2, "box", knee + Vector3(0, 0, 0.09), Vector3(0.13, 0.13, 0.035),
			Vector3(0, 0, PI / 4))
	_stamp(b, "body", 0, skin, Vector3(0, 0.81, 0), Vector3(0.55, 0.30, 0.38))
	_stamp(b, "body", 2, "tube", Vector3(0, 0.87, 0), Vector3(0.51, 0.075, 0.35))
	_stamp(b, "body", 0, skin, Vector3(0, 1.08, 0), Vector3(0.62, 0.52, 0.40))
	_stamp(b, "body", 1, skin, Vector3(0, 1.17, 0.04), Vector3(0.74, 0.39, 0.43))
	if skin == "stone":
		# A split mineral heart, set into the rock rather than a metal socket.
		_stamp(b, "body", 0, "stone", Vector3(0, 1.16, 0.205), Vector3(0.23, 0.30, 0.13))
		_stamp(b, "body", 3, "stone", Vector3(0, 1.16, 0.260), Vector3(0.095, 0.19, 0.055),
			Vector3(0, 0, 0.27))
	else:
		_stamp(b, "body", 2, "ring", Vector3(0, 1.15, 0.225), Vector3(0.24, 0.24, 0.24),
			Vector3(PI / 2.0, 0, 0))
		_stamp(b, "body", 3, "point", Vector3(0, 1.16, 0.23), Vector3(0.13, 0.21, 0.08),
			Vector3(PI, 0, 0))
	_stamp(b, "body", 2, "tube", Vector3(0, 1.39, 0), Vector3(0.22, 0.10, 0.22))
	_body_features(b, skin)
	_role_body(b, role)
	_world_body_detail(b, skin, role)
	_head(b, skin, role)
	for i in range(2):
		var s := -1.0 if i == 0 else 1.0
		var arm: String = "left" if i == 0 else "right"
		var shoulder := Vector3(s * 0.34, 1.23, 0)
		var elbow := Vector3(s * 0.45, 0.98, 0.02)
		var wrist := Vector3(s * 0.47, 0.76, 0.09)
		_link(b, arm, 0, skin, shoulder, elbow, 0.19 if skin != "stone" else 0.27)
		_link(b, arm, 1, skin, elbow, wrist, 0.23 if skin != "stone" else 0.34)
		_stamp(b, arm, 2, "ball", elbow, Vector3(0.17, 0.17, 0.18))
		_stamp(b, arm, 1, skin, shoulder, Vector3(0.28, 0.25, 0.31), Vector3(0.14, 0, s * 0.16))
		if role == "R":
			# Broad squared battlements, readable even in the side view.
			_stamp(b, arm, 1, "box", shoulder + Vector3(s * 0.045, 0.045, 0), Vector3(0.36, 0.20, 0.38))
			_stamp(b, arm, 2, "box", shoulder + Vector3(s * 0.045, 0.15, 0), Vector3(0.38, 0.045, 0.40))
			for k in range(3):
				_stamp(b, arm, 1, "box", shoulder + Vector3(s * 0.16, 0.205, (k - 1) * 0.135),
					Vector3(0.12, 0.11, 0.10))
		elif role == "K":
			_stamp(b, arm, 2, "ball", shoulder + Vector3(s * 0.035, 0.04, 0), Vector3(0.31, 0.25, 0.36))
			_stamp(b, arm, 1, "ball", shoulder + Vector3(s * 0.045, 0.06, 0), Vector3(0.30, 0.23, 0.34))
		elif role == "N":
			_stamp(b, arm, 1, "ball", shoulder + Vector3(s * 0.025, 0, -0.015), Vector3(0.25, 0.34, 0.35))
		_stamp(b, arm, 2, "tube", wrist, Vector3(0.24, 0.06, 0.24))
		_stamp(b, arm, 1, skin, wrist + Vector3(0, -0.105, 0.035),
			Vector3(0.24, 0.22, 0.26) * (1.35 if skin == "stone" else 1.0))
		for finger in range(3):
			_stamp(b, arm, 2, "ball", wrist + Vector3((float(finger) - 1.0) * 0.068, -0.17, 0.11),
				Vector3(0.06, 0.10, 0.08))
		_theme_fin(b, skin, s, arm, "fin_l" if i == 0 else "fin_r")
		_role_fin(b, role, s, "fin_l" if i == 0 else "fin_r")
		_world_limb_detail(b, skin, s, arm, "fin_l" if i == 0 else "fin_r")
	var result: Dictionary = {}
	for joint: String in batches_keys(b):
		var by_color: Dictionary = b[joint]
		var meshes: Dictionary = {}
		for color_index: int in by_color:
			meshes[color_index] = (by_color[color_index] as SurfaceTool).commit()
		result[joint] = meshes
	return result

static func batches_keys(batches: Dictionary) -> Array:
	return batches.keys()

## Large, role-specific shapes distinguish the six pieces at film distance.
## These are baked into the body batch, so they do not add draw calls.
static func _role_body(b: Dictionary, role: String) -> void:
	match role:
		"P":
			# A compact, round scout with short, heavy greaves.
			_stamp(b, "body", 1, "ball", Vector3(0, 1.12, 0), Vector3(0.73, 0.45, 0.44))
			for s: float in [-1.0, 1.0]:
				_stamp(b, "body", 2, "tube", Vector3(s * 0.21, 0.34, 0.03), Vector3(0.22, 0.11, 0.23))
		"N":
			# Sloping neck, prominent withers and a ridged mane.
			_link(b, "body", 1, "tube", Vector3(0, 1.22, -0.08), Vector3(0, 1.53, 0.07), 0.25)
			_stamp(b, "body", 1, "ball", Vector3(0, 1.24, -0.15), Vector3(0.52, 0.37, 0.43))
			for i in range(5):
				_stamp(b, "body", 2 if i % 2 == 0 else 0, "point",
					Vector3(0, 1.52 - i * 0.066, -0.12 - i * 0.055), Vector3(0.13, 0.25, 0.18),
					Vector3(-0.88, 0, 0))
		"B":
			# Tall tapering robe, narrow waist and an inlaid front panel.
			_stamp(b, "body", 1, "flare", Vector3(0, 0.67, 0), Vector3(0.86, 0.57, 0.63))
			_stamp(b, "body", 2, "tube", Vector3(0, 0.40, 0), Vector3(0.84, 0.055, 0.62))
			_stamp(b, "body", 0, "box", Vector3(0, 0.76, 0.27), Vector3(0.19, 0.64, 0.055))
			_stamp(b, "body", 2, "box", Vector3(0, 0.76, 0.304), Vector3(0.065, 0.60, 0.025))
		"R":
			# Squared tower torso with deep courses of stone or metal.
			_stamp(b, "body", 1, "box", Vector3(0, 1.12, 0), Vector3(0.70, 0.47, 0.40))
			for y: float in [0.91, 1.12, 1.34]:
				_stamp(b, "body", 2, "box", Vector3(0, y, 0), Vector3(0.77, 0.048, 0.43))
			for x: float in [-0.29, -0.10, 0.10, 0.29]:
				_stamp(b, "body", 0, "box", Vector3(x, 1.38, 0.17), Vector3(0.11, 0.13, 0.12))
		"Q":
			# A broad flared skirt and narrow jeweled waist under the mantle.
			_stamp(b, "body", 1, "flare", Vector3(0, 0.69, -0.01), Vector3(0.89, 0.51, 0.64))
			_stamp(b, "body", 2, "tube", Vector3(0, 0.445, -0.01), Vector3(0.87, 0.055, 0.63))
			for s: float in [-1.0, 1.0]:
				_link(b, "body", 2, "tube", Vector3(s * 0.12, 0.92, 0.16),
					Vector3(s * 0.32, 0.49, 0.22), 0.035)
		"K":
			# A raised collar, wide royal mantle and upright central crest.
			_stamp(b, "body", 2, "flare", Vector3(0, 1.34, -0.01), Vector3(0.75, 0.19, 0.45),
				Vector3(PI, 0, 0))
			_stamp(b, "body", 1, "box", Vector3(0, 1.14, 0.19), Vector3(0.38, 0.31, 0.10))
			_stamp(b, "body", 3, "ball", Vector3(0, 1.17, 0.26), Vector3(0.13, 0.19, 0.07))

static func _head(b: Dictionary, skin: String, role: String) -> void:
	# A visible face remains between the collar and the role's crest.
	_stamp(b, "head", 0, skin, Vector3(0, 1.57, 0), Vector3(0.35, 0.39, 0.32))
	_stamp(b, "head", 1, skin, Vector3(0, 1.59, 0.045), Vector3(0.32, 0.32, 0.29))
	if skin == "stone":
		# Chiselled brows, nose and jaw are independent slabs of basalt.
		for s: float in [-1.0, 1.0]:
			_stamp(b, "head", 1, "stone", Vector3(s * 0.089, 1.656, 0.163), Vector3(0.20, 0.12, 0.14),
				Vector3(0.06, s * 0.14, s * 0.18))
			_stamp(b, "head", 1, "stone", Vector3(s * 0.14, 1.53, 0.115), Vector3(0.12, 0.17, 0.15),
				Vector3(0.18, 0, -s * 0.25))
		_stamp(b, "head", 1, "stone", Vector3(0, 1.49, 0.12), Vector3(0.26, 0.13, 0.21))
		_stamp(b, "head", 0, "stone", Vector3(0, 1.575, 0.175), Vector3(0.09, 0.16, 0.12))
	else:
		_stamp(b, "head", 2, "box", Vector3(0, 1.64, 0.175), Vector3(0.30, 0.065, 0.065),
			Vector3(0.08, 0, 0))
	for s: float in [-1.0, 1.0]:
		_stamp(b, "head", 3, "ball", Vector3(s * 0.083, 1.595, 0.182), Vector3(0.104, 0.055, 0.035),
			Vector3(0, 0, s * 0.14))
		_stamp(b, "head", 2, "box", Vector3(s * 0.157, 1.56, 0.07), Vector3(0.055, 0.12, 0.13),
			Vector3(0.12, 0, s * 0.22))
	match role:
		"N":
			# An equine profile and a stepped mane.
			_stamp(b, "head", 1, "ball", Vector3(0, 1.55, 0.23), Vector3(0.26, 0.23, 0.48),
				Vector3(-0.25, 0, 0))
			_stamp(b, "head", 0, "ball", Vector3(0, 1.49, 0.45), Vector3(0.24, 0.15, 0.21))
			for s: float in [-1.0, 1.0]:
				_stamp(b, "head", 3, "ball", Vector3(s * 0.13, 1.59, 0.18), Vector3(0.045, 0.075, 0.095))
				_stamp(b, "head", 2, "ball", Vector3(s * 0.09, 1.52, 0.53), Vector3(0.07, 0.045, 0.035))
				_stamp(b, "head", 2, "point", Vector3(s * 0.105, 1.79, 0.01), Vector3(0.09, 0.23, 0.10),
					Vector3(-0.12, 0, -s * 0.18))
			for i in range(7):
				_stamp(b, "head", 2 if i % 2 == 0 else 0, "point",
					Vector3(0, 1.78 - i * 0.060, -0.07 - i * 0.046), Vector3(0.12, 0.26, 0.16),
					Vector3(-0.72, 0, 0))
		"R":
			_stamp(b, "head", 2, "tube", Vector3(0, 1.75, 0), Vector3(0.37, 0.08, 0.34))
			for i in range(6):
				var a := TAU * float(i) / 6.0
				_stamp(b, "head", 1, "box", Vector3(sin(a) * 0.15, 1.84, cos(a) * 0.14),
					Vector3(0.11, 0.15, 0.10), Vector3(0, a, 0))
		"B":
			_stamp(b, "head", 1, "point", Vector3(0, 1.88, 0), Vector3(0.33, 0.49, 0.30),
				Vector3(0.08, 0, -0.08))
			_stamp(b, "head", 2, "ring", Vector3(0, 1.74, 0), Vector3(0.32, 0.32, 0.32))
			# A diagonal inlay cuts across the high mitre.
			_stamp(b, "head", 0, "box", Vector3(0, 1.88, 0.105), Vector3(0.045, 0.27, 0.038),
				Vector3(0.10, 0, -0.43))
		"Q":
			_stamp(b, "head", 2, "flare", Vector3(0, 1.79, 0), Vector3(0.42, 0.18, 0.40),
				Vector3(PI, 0, 0))
			for i in range(5):
				var a := TAU * float(i) / 5.0
				var tip := Vector3(sin(a) * 0.23, 1.96 + 0.035 * cos(a), cos(a) * 0.21)
				_stamp(b, "head", 2, "point", tip, Vector3(0.13, 0.30, 0.13),
					Vector3(0.25 * cos(a), 0, -0.25 * sin(a)))
				_stamp(b, "head", 3, "ball", tip + Vector3.UP * 0.15, Vector3.ONE * 0.080)
		"K":
			_stamp(b, "head", 2, "tube", Vector3(0, 1.76, 0), Vector3(0.40, 0.11, 0.37))
			_stamp(b, "head", 2, "box", Vector3(0, 1.96, 0), Vector3(0.078, 0.40, 0.078))
			_stamp(b, "head", 3, "box", Vector3(0, 2.02, 0), Vector3(0.27, 0.082, 0.083))
		_:
			_stamp(b, "head", 2, "ball", Vector3(0, 1.77, 0), Vector3(0.16, 0.10, 0.16))
	# The world adds a second, independent silhouette to the role's crown.
	match skin:
		"stone":
			for s: float in [-1.0, 1.0]:
				_stamp(b, "head", 1, "point", Vector3(s * 0.19, 1.72, -0.07), Vector3(0.15, 0.28, 0.17),
					Vector3(0.18, 0, -s * 0.46))
		"forest":
			for s: float in [-1.0, 1.0]:
				var fork := Vector3(s * 0.26, 1.96, -0.12)
				_link(b, "head", 2, "tube", Vector3(s * 0.12, 1.67, -0.07), fork, 0.072)
				_link(b, "head", 1, "point", fork, fork + Vector3(s * 0.10, 0.15, -0.03), 0.085)
				_link(b, "head", 2, "tube", fork - Vector3.UP * 0.12, fork + Vector3(-s * 0.07, 0.10, 0.04), 0.045)
		"forge":
			for s: float in [-1.0, 1.0]:
				_stamp(b, "head", 0, "tube", Vector3(s * 0.19, 1.72, -0.08), Vector3(0.13, 0.31, 0.13))
				_stamp(b, "head", 2, "ring", Vector3(s * 0.19, 1.87, -0.08), Vector3.ONE * 0.14)
				_stamp(b, "head", 3, "ball", Vector3(s * 0.19, 1.87, -0.08), Vector3(0.09, 0.035, 0.09))
		"winter":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "head", 1 if i != 1 else 3, "point",
						Vector3(s * (0.13 + i * 0.064), 1.77 + (2 - i) * 0.037, -0.09),
						Vector3(0.085, 0.30 - i * 0.045, 0.11), Vector3(0.12, 0, -s * (0.14 + i * 0.24)))
		"clockwork":
			for s: float in [-1.0, 1.0]:
				_stamp(b, "head", 2, "ring", Vector3(s * 0.17, 1.59, -0.01), Vector3.ONE * 0.19,
					Vector3(0, 0, PI / 2))
				_stamp(b, "head", 0, "tube", Vector3(s * 0.18, 1.59, -0.01), Vector3(0.08, 0.10, 0.08),
					Vector3(0, 0, PI / 2))
		"coral":
			for s: float in [-1.0, 1.0]:
				var start := Vector3(s * 0.13, 1.66, -0.07)
				var tip := Vector3(s * 0.27, 1.96, -0.16)
				_link(b, "head", 1, "tube", start, tip, 0.085)
				_link(b, "head", 1, "tube", start.lerp(tip, 0.48), tip + Vector3(-s * 0.08, 0.03, 0.08), 0.055)
				_stamp(b, "head", 3, "ring", tip, Vector3.ONE * 0.11)
		"astral":
			_stamp(b, "head", 2, "ring", Vector3(0, 1.70, -0.13), Vector3.ONE * 0.57,
				Vector3(0.65, 0, 0.27))
			_stamp(b, "head", 3, "ball", Vector3(0, 1.94, -0.13), Vector3.ONE * 0.085)
		"porcelain":
			_stamp(b, "head", 1, "point", Vector3(0, 1.54, 0.25), Vector3(0.16, 0.32, 0.18),
				Vector3(PI / 2, 0, 0))
			for i in range(3):
				_stamp(b, "head", 2, "point", Vector3(0, 1.76 + i * 0.025, -0.06 - i * 0.065),
					Vector3(0.06, 0.22, 0.09), Vector3(-0.65, 0, 0))
		"jade":
			for i in range(3):
				_stamp(b, "head", 1 if i != 1 else 2, "box", Vector3(0, 1.73 + i * 0.055, -0.025),
					Vector3(0.37 - i * 0.075, 0.065, 0.30 - i * 0.06))
		"aurora":
			for s: float in [-1.0, 1.0]:
				for i in range(2):
					_stamp(b, "head", 3 if i == 0 else 1, "point", Vector3(s * (0.12 + i * 0.10), 1.81, -0.10),
						Vector3(0.10, 0.34 - i * 0.08, 0.12), Vector3(-0.32, 0, -s * 0.37))

## Large features give each world its own outline even against a dark background.
static func _body_features(b: Dictionary, skin: String) -> void:
	match skin:
		"stone":
			# The basalt slabs and mineral veins are authored in _world_body_detail.
			_stamp(b, "body", 0, "stone", Vector3(0, 0.79, 0), Vector3(0.60, 0.25, 0.41))
		"forest":
			# A long sloping neck, chest bark and luminous seed.
			_link(b, "body", 1, "tube", Vector3(0, 1.29, 0), Vector3(0, 1.55, 0.13), 0.16)
			for s: float in [-1.0, 1.0]:
				_link(b, "body", 2, "tube", Vector3(s * 0.05, 0.87, 0.15), Vector3(s * 0.28, 1.30, 0.13), 0.035)
				_stamp(b, "body", 1, "point", Vector3(s * 0.18, 1.11, 0.22), Vector3(0.10, 0.22, 0.10),
					Vector3(0.10, 0, -s * 0.50))
		"forge":
			# Rounded furnace casing with a lit grille and riveted hoops.
			_stamp(b, "body", 0, "tube", Vector3(0, 1.10, 0), Vector3(0.65, 0.43, 0.44))
			for y: float in [0.92, 1.28]:
				_stamp(b, "body", 2, "tube", Vector3(0, y, 0), Vector3(0.66, 0.048, 0.45))
			for i in range(5):
				_stamp(b, "body", 3, "box", Vector3((i - 2) * 0.073, 1.10, 0.222), Vector3(0.038, 0.21, 0.025))
		"winter":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "body", 3 if i == 1 else 1, "point", Vector3(s * (0.10 + i * 0.075), 1.16, 0.17),
						Vector3(0.105, 0.43 - i * 0.04, 0.085), Vector3(0, 0, -s * (0.17 + i * 0.14)))
		"clockwork":
			_stamp(b, "body", 2, "ring", Vector3(0, 1.16, 0.24), Vector3.ONE * 0.33, Vector3(PI / 2, 0, 0))
			for i in range(8):
				var a := TAU * float(i) / 8.0
				_stamp(b, "body", 2, "box", Vector3(sin(a) * 0.16, 1.16 + cos(a) * 0.16, 0.24),
					Vector3(0.065, 0.065, 0.035), Vector3(0, 0, -a))
		"coral":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					var root := Vector3(s * 0.05, 0.99, 0.17)
					var tip := Vector3(s * (0.14 + 0.08 * i), 1.31 + 0.05 * i, 0.17 - 0.02 * i)
					_link(b, "body", 1, "tube", root, tip, 0.044)
					_stamp(b, "body", 3, "ring", tip, Vector3.ONE * 0.09, Vector3(PI / 2, 0, 0))
		"astral":
			_stamp(b, "body", 2, "ring", Vector3(0, 1.12, 0), Vector3.ONE * 0.72, Vector3(0.52, 0, 0.35))
			_stamp(b, "body", 2, "ring", Vector3(0, 1.12, 0), Vector3.ONE * 0.66, Vector3(-0.50, 0, -0.35))
		"porcelain":
			# The extended, curved neck meets the crane's raised head.
			_link(b, "body", 1, "tube", Vector3(0, 1.32, 0), Vector3(0, 1.51, 0.02), 0.17)
			_link(b, "body", 1, "tube", Vector3(0, 1.51, 0.02), Vector3(0, 1.67, 0.13), 0.14)
			for i in range(3):
				_stamp(b, "body", 2, "tube", Vector3(0, 1.40 + i * 0.09, i * 0.05), Vector3(0.17, 0.023, 0.17))
		"jade":
			for i in range(3):
				_stamp(b, "body", 1 if i != 1 else 2, "box", Vector3(0, 0.99 + i * 0.13, 0.14),
					Vector3(0.47 - i * 0.055, 0.095, 0.18), Vector3(0, PI / 4, 0))
		"aurora":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "body", 3 if i == 1 else 1, "point", Vector3(s * (0.08 + i * 0.075), 1.16, 0.17),
						Vector3(0.095, 0.39, 0.08), Vector3(0, 0, -s * (0.10 + i * 0.20)))

static func _theme_fin(b: Dictionary, skin: String, s: float, arm: String, fin: String) -> void:
	# Shoulder and forearm details move with the actual arm.
	var forearm := Vector3(s * 0.47, 0.89, 0.055)
	match skin:
		"stone":
			_stamp(b, arm, 1, "stone", Vector3(s * 0.37, 1.25, 0), Vector3(0.34, 0.25, 0.39),
				Vector3(0.10, 0, -s * 0.17))
			_stamp(b, arm, 1, "stone", forearm, Vector3(0.28, 0.25, 0.29), Vector3(0.10, 0, 0))
			for i in range(3):
				_stamp(b, fin, 1, "stone", Vector3(s * (0.29 + i * 0.07), 1.23 + i * 0.04, -0.24),
					Vector3(0.17, 0.20, 0.20), Vector3(0.1, 0, s * 0.16))
		"forest":
			_stamp(b, arm, 2, "tube", forearm, Vector3(0.25, 0.045, 0.25))
			var root := Vector3(s * 0.23, 1.23, -0.17)
			var fork := Vector3(s * 0.58, 1.64, -0.40)
			_link(b, fin, 2, "tube", root, fork, 0.085)
			for i in range(3):
				var tip := Vector3(s * (0.50 + i * 0.13), 1.72 + (2 - i) * 0.10, -0.40 - i * 0.06)
				_link(b, fin, 1, "point", root.lerp(fork, 0.55), tip, 0.09)
				_stamp(b, fin, 3, "ball", tip, Vector3.ONE * 0.068)
		"forge":
			_stamp(b, arm, 0, "tube", forearm, Vector3(0.31, 0.25, 0.31))
			for i in range(3):
				_stamp(b, arm, 3, "box", forearm + Vector3(s * 0.13, (i - 1) * 0.065, 0.02),
					Vector3(0.025, 0.033, 0.17))
			_stamp(b, fin, 0, "tube", Vector3(s * 0.31, 1.38, -0.21), Vector3(0.21, 0.38, 0.21))
			_stamp(b, fin, 3, "ring", Vector3(s * 0.31, 1.56, -0.21), Vector3.ONE * 0.22)
		"winter":
			for i in range(3):
				_stamp(b, arm, 1, "point", forearm + Vector3(s * i * 0.045, 0.05, -0.055),
					Vector3(0.09, 0.25, 0.10), Vector3(0, 0, -s * 0.22))
			for i in range(4):
				_stamp(b, fin, 3 if i == 1 else 1, "point", Vector3(s * (0.30 + i * 0.075), 1.42, -0.26 - i * 0.055),
					Vector3(0.14, 0.40 - i * 0.045, 0.13), Vector3(-0.48, 0, -s * 0.24))
		"clockwork":
			_stamp(b, arm, 2, "ring", forearm + Vector3(s * 0.12, 0, 0), Vector3.ONE * 0.22, Vector3(0, 0, PI / 2))
			_stamp(b, fin, 2, "ring", Vector3(s * 0.39, 1.37, -0.28), Vector3.ONE * 0.46, Vector3(PI / 2, 0, 0))
			for i in range(8):
				var a := TAU * float(i) / 8.0
				_stamp(b, fin, 2, "box", Vector3(s * 0.39 + sin(a) * 0.22, 1.37 + cos(a) * 0.22, -0.28),
					Vector3(0.085, 0.085, 0.055), Vector3(0, 0, -a))
		"coral":
			for i in range(3):
				var base := Vector3(s * (0.27 + i * 0.04), 1.20, -0.17)
				var tip := Vector3(s * (0.43 + i * 0.14), 1.52 + i * 0.06, -0.34 - i * 0.05)
				_link(b, fin, 1, "tube", base, tip, 0.07)
				_stamp(b, fin, 3, "ring", tip, Vector3.ONE * 0.11, Vector3(PI / 2, 0, 0))
				_stamp(b, arm, 2, "ring", forearm + Vector3(0, i * 0.055 - 0.05, 0), Vector3.ONE * 0.20)
		"astral":
			_stamp(b, fin, 2, "ring", Vector3(s * 0.36, 1.40, -0.24), Vector3.ONE * 0.58, Vector3(0.30, s * 0.5, 0))
			_stamp(b, fin, 3, "ball", Vector3(s * 0.59, 1.54, -0.19), Vector3.ONE * 0.09)
			_stamp(b, arm, 3, "point", forearm + Vector3(s * 0.10, 0, 0), Vector3(0.08, 0.20, 0.08))
		"porcelain":
			# Broad, individually overlapping crane feathers form a raised wing.
			for i in range(5):
				var base := Vector3(s * (0.22 + i * 0.025), 1.20 + i * 0.018, -0.17)
				var tip := Vector3(s * (0.47 + i * 0.10), 1.33 + i * 0.095, -0.38 - i * 0.075)
				var d := tip - base
				var rot := Basis(Quaternion(Vector3.UP, d.normalized())).get_euler()
				_stamp(b, fin, 1, "ball", base.lerp(tip, 0.53), Vector3(0.15, d.length(), 0.10), rot)
				_link(b, fin, 2, "tube", base, tip, 0.022)
			_stamp(b, arm, 2, "ring", forearm, Vector3.ONE * 0.20)
		"jade":
			for i in range(3):
				_stamp(b, fin, 1 if i != 1 else 2, "box", Vector3(s * (0.30 + i * 0.10), 1.27 + i * 0.07, -0.23),
					Vector3(0.25, 0.09, 0.27), Vector3(0, PI / 4, -s * 0.12))
			_stamp(b, arm, 1, "box", forearm, Vector3(0.25, 0.22, 0.24), Vector3(0, PI / 4, 0))
		"aurora":
			for i in range(4):
				_stamp(b, fin, 3 if i == 1 else 1, "point", Vector3(s * (0.28 + i * 0.08), 1.42 + i * 0.03, -0.24 - i * 0.035),
					Vector3(0.12, 0.43 - i * 0.04, 0.12), Vector3(-0.42, 0, -s * (0.28 + i * 0.13)))
			_stamp(b, arm, 3, "point", forearm, Vector3(0.10, 0.26, 0.10), Vector3(0, 0, -s * 0.40))

## Broad mantle silhouettes distinguish the queen and king from the other roles.
static func _role_fin(b: Dictionary, role: String, s: float, fin: String) -> void:
	match role:
		"Q":
			# Five long overlapping folds open out from each shoulder.
			for i in range(5):
				var start := Vector3(s * (0.18 + i * 0.037), 1.28, -0.15 - i * 0.013)
				var tip := Vector3(s * (0.31 + i * 0.15), 0.39 + i * 0.10, -0.25 - i * 0.065)
				var direction := tip - start
				var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
				_stamp(b, fin, 1 if i % 2 == 0 else 0, "ball", start.lerp(tip, 0.54),
					Vector3(0.21, direction.length() * 1.08, 0.10), basis.get_euler())
				_link(b, fin, 2, "tube", start, tip, 0.031)
				_stamp(b, fin, 3, "ball", tip, Vector3.ONE * 0.063)
		"K":
			# A broad, short mantle and rigid raised collar.
			_stamp(b, fin, 2, "box", Vector3(s * 0.41, 1.34, -0.17), Vector3(0.39, 0.11, 0.31),
				Vector3(0, s * -0.12, -s * 0.16))
			_stamp(b, fin, 1, "box", Vector3(s * 0.44, 1.28, -0.19), Vector3(0.41, 0.16, 0.32),
				Vector3(0, s * -0.12, -s * 0.16))
			_stamp(b, fin, 1, "box", Vector3(s * 0.22, 1.44, -0.15), Vector3(0.13, 0.29, 0.12),
				Vector3(0, 0, -s * 0.26))
		"B":
			# Long stole tails frame the narrower clerical silhouette.
			var start := Vector3(s * 0.21, 1.30, -0.16)
			var tip := Vector3(s * 0.36, 0.34, -0.23)
			var direction := tip - start
			var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
			_stamp(b, fin, 1, "box", start.lerp(tip, 0.5), Vector3(0.12, direction.length(), 0.07), basis.get_euler())
			_link(b, fin, 2, "tube", start, tip, 0.033)
		"N":
			# The mane continues down the neck and between the shoulders.
			for i in range(3):
				_stamp(b, fin, 1 if i != 1 else 2, "point", Vector3(s * (0.11 + i * 0.025), 1.42 - i * 0.09, -0.24 - i * 0.06),
					Vector3(0.12, 0.26, 0.16), Vector3(-0.74, 0, 0))

## Broad forms and engraved layers identify the material before the small
## ornament becomes visible. All parts go into the existing joint batches.
static func _world_body_detail(b: Dictionary, skin: String, role: String) -> void:
	match skin:
		"stone":
			# Offset blocks make a craggy, broad golem chest. The dark seams are
			# recesses between the slabs, with sparse mineral veins on their faces.
			for s: float in [-1.0, 1.0]:
				_stamp(b, "body", 1, "stone", Vector3(s * 0.22, 1.24, 0.13),
					Vector3(0.34, 0.26, 0.25), Vector3(0.10, s * 0.15, -s * 0.22))
				_stamp(b, "body", 1, "stone", Vector3(s * 0.20, 1.03, 0.14),
					Vector3(0.29, 0.20, 0.21), Vector3(-0.13, s * 0.16, s * 0.27))
				_link(b, "body", 2, "stone", Vector3(s * 0.11, 1.32, 0.233),
					Vector3(s * 0.30, 1.20, 0.237), 0.024)
				_link(b, "body", 2, "stone", Vector3(s * 0.24, 1.23, 0.239),
					Vector3(s * 0.31, 1.26, 0.226), 0.015)
		"forest":
			# Twisting bark plates and paired leaf veins follow the neck and ribs.
			for s: float in [-1.0, 1.0]:
				_stamp(b, "body", 1, "forest", Vector3(s * 0.22, 1.20, 0.17),
					Vector3(0.22, 0.41, 0.14), Vector3(0.10, 0, -s * 0.50))
				_link(b, "body", 2, "forest", Vector3(s * 0.10, 0.91, 0.19),
					Vector3(s * 0.29, 1.36, 0.17), 0.044)
		"forge":
			# A stepped furnace shell, thick iron bands and recessed hot vents.
			_stamp(b, "body", 0, "forge", Vector3(0, 1.12, 0.025), Vector3(0.72, 0.53, 0.43))
			for y: float in [0.91, 1.31]:
				_stamp(b, "body", 2, "tube", Vector3(0, y, 0.025), Vector3(0.71, 0.047, 0.45))
			for i in range(5):
				_stamp(b, "body", 3, "forge", Vector3((i - 2) * 0.083, 1.11, 0.245),
					Vector3(0.046, 0.25, 0.036), Vector3(0, 0, -0.12))
		"winter":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "body", 1 if i != 1 else 3, "winter",
						Vector3(s * (0.10 + i * 0.095), 1.15 + i * 0.035, 0.16 - i * 0.015),
						Vector3(0.16, 0.48 - i * 0.06, 0.13), Vector3(0.07, 0, -s * (0.20 + i * 0.18)))
		"clockwork":
			# Concentric machined hubs, numbered index marks and radial struts.
			_stamp(b, "body", 0, "clockwork", Vector3(0, 1.15, 0.17), Vector3(0.38, 0.30, 0.12),
				Vector3(PI / 2, 0, 0))
			for i in range(12):
				var a := TAU * float(i) / 12.0
				_stamp(b, "body", 2, "box", Vector3(sin(a) * 0.18, 1.15 + cos(a) * 0.18, 0.235),
					Vector3(0.042, 0.075 if i % 3 == 0 else 0.045, 0.037), Vector3(0, 0, -a))
		"coral":
			for s: float in [-1.0, 1.0]:
				var root := Vector3(s * 0.06, 0.96, 0.19)
				for i in range(3):
					var tip := Vector3(s * (0.16 + i * 0.075), 1.26 + i * 0.046, 0.20 - i * 0.015)
					_link(b, "body", 1, "coral", root, tip, 0.072)
					_stamp(b, "body", 2, "ring", tip, Vector3.ONE * 0.10, Vector3(PI / 2, 0, 0))
		"astral":
			_stamp(b, "body", 2, "ring", Vector3(0, 1.16, 0.02), Vector3(0.76, 0.76, 0.76),
				Vector3(0.55, 0.25, 0.35))
			_stamp(b, "body", 2, "ring", Vector3(0, 1.16, 0.02), Vector3(0.68, 0.68, 0.68),
				Vector3(-0.55, -0.25, -0.35))
			_stamp(b, "body", 3, "astral", Vector3(0, 1.17, 0.22), Vector3(0.16, 0.24, 0.11))
		"porcelain":
			# Blue glaze strokes and a raised lotus on the breast.
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "body", 2 if i == 1 else 0, "porcelain",
						Vector3(s * (0.08 + i * 0.075), 1.13 + i * 0.032, 0.21 - i * 0.012),
						Vector3(0.095, 0.25 - i * 0.025, 0.065), Vector3(0.12, 0, -s * (0.16 + i * 0.31)))
		"jade":
			for i in range(3):
				_stamp(b, "body", 2 if i == 1 else 1, "jade", Vector3(0, 0.98 + i * 0.15, 0.17),
					Vector3(0.53 - i * 0.07, 0.12, 0.19), Vector3(0, PI / 4, 0))
			_stamp(b, "body", 3, "box", Vector3(0, 1.18, 0.277), Vector3(0.11, 0.11, 0.03),
				Vector3(0, 0, PI / 4))
		"aurora":
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					_stamp(b, "body", 3 if i == 1 else 1, "aurora",
						Vector3(s * (0.10 + i * 0.085), 1.15 + i * 0.025, 0.17),
						Vector3(0.14, 0.41 - i * 0.035, 0.11), Vector3(0.04, 0, -s * (0.13 + i * 0.20)))

static func _world_limb_detail(b: Dictionary, skin: String, s: float, arm: String, fin: String) -> void:
	match skin:
		"stone":
			# Individual knuckles and tilted slabs retain a heavy, rocky silhouette.
			_stamp(b, arm, 1, "stone", Vector3(s * 0.40, 1.25, 0), Vector3(0.42, 0.33, 0.43),
				Vector3(0.18, s * 0.14, -s * 0.18))
			_stamp(b, arm, 1, "stone", Vector3(s * 0.48, 0.91, 0.05), Vector3(0.34, 0.30, 0.32),
				Vector3(0.10, s * 0.12, 0))
			for i in range(3):
				_stamp(b, arm, 1, "stone", Vector3(s * 0.49, 0.65 + i * 0.07, 0.19),
					Vector3(0.23, 0.075, 0.15), Vector3(0.1, s * 0.1, -s * 0.15))
			_stamp(b, fin, 1, "stone", Vector3(s * 0.39, 1.31, -0.23), Vector3(0.35, 0.37, 0.30),
				Vector3(-0.2, s * 0.18, -s * 0.15))
		"forest":
			_link(b, arm, 2, "forest", Vector3(s * 0.50, 0.79, 0.16), Vector3(s * 0.40, 1.16, 0.09), 0.035)
			for i in range(3):
				_stamp(b, fin, 1, "forest", Vector3(s * (0.44 + i * 0.13), 1.42 + i * 0.07, -0.35 - i * 0.09),
					Vector3(0.19, 0.43, 0.13), Vector3(-0.32, 0, -s * (0.45 + i * 0.18)))
		"forge":
			for y: float in [0.83, 1.01]:
				_stamp(b, arm, 2, "tube", Vector3(s * 0.47, y, 0.04), Vector3(0.32, 0.045, 0.32))
		"winter":
			for i in range(3):
				_stamp(b, fin, 3 if i == 1 else 1, "winter", Vector3(s * (0.37 + i * 0.10), 1.48 + i * 0.035, -0.26 - i * 0.08),
					Vector3(0.16, 0.47 - i * 0.045, 0.15), Vector3(-0.37, 0, -s * (0.25 + i * 0.18)))
		"clockwork":
			for i in range(4):
				_stamp(b, arm, 2, "tube", Vector3(s * 0.47, 0.83 + i * 0.065, 0.05),
					Vector3(0.29, 0.022, 0.29))
		"coral":
			for i in range(3):
				var tip := Vector3(s * (0.48 + i * 0.13), 1.54 + i * 0.11, -0.37 - i * 0.06)
				_link(b, fin, 1, "coral", Vector3(s * 0.28, 1.21, -0.18), tip, 0.095)
				_stamp(b, fin, 3, "ring", tip, Vector3.ONE * 0.13, Vector3(PI / 2, 0, 0))
		"astral":
			_stamp(b, fin, 2, "ring", Vector3(s * 0.47, 1.44, -0.30), Vector3.ONE * 0.73,
				Vector3(0.40, s * 0.56, 0.16))
			_stamp(b, fin, 3, "astral", Vector3(s * 0.72, 1.53, -0.31), Vector3(0.11, 0.18, 0.11))
		"porcelain":
			for i in range(4):
				_stamp(b, fin, 1, "porcelain", Vector3(s * (0.47 + i * 0.11), 1.31 + i * 0.085, -0.37 - i * 0.073),
					Vector3(0.16, 0.46 - i * 0.025, 0.08), Vector3(-0.38, 0, -s * (0.55 + i * 0.14)))
		"jade":
			for i in range(3):
				_stamp(b, fin, 1 if i != 1 else 2, "jade", Vector3(s * (0.34 + i * 0.12), 1.28 + i * 0.082, -0.29),
					Vector3(0.32 - i * 0.035, 0.095, 0.31), Vector3(0, PI / 4, -s * 0.08))
		"aurora":
			for i in range(3):
				_stamp(b, fin, 3 if i == 1 else 1, "aurora",
					Vector3(s * (0.42 + i * 0.11), 1.43 + i * 0.065, -0.31 - i * 0.07),
					Vector3(0.20, 0.53 - i * 0.065, 0.12), Vector3(-0.35, 0, -s * (0.36 + i * 0.21)))
