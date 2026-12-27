extends RefCounted
## Authored, film-only world ornaments. Coordinates match GuardianForms, +Z front.
## Geometry is cached by world/role and batched by joint, material and moving layer.

const JOINTS := {
	"body": Vector3.ZERO, "head": Vector3(0, 1.40, 0),
	"left": Vector3(-0.33, 1.23, 0), "right": Vector3(0.33, 1.23, 0),
	"fin_l": Vector3(-0.20, 1.23, -0.17), "fin_r": Vector3(0.20, 1.23, -0.17),
}
const WORLDS := ["stone", "forest", "forge", "winter", "coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const META_LAYERS := &"world_film_detail_layers"
const META_SKIN := &"world_film_detail_skin"
const BASE := 0
const EDGE := 1
const INLAY := 2
## Body width, crest height and fin reach. The crest construction below also
## changes with the role; these values only control the proportions.
const PROFILE := {
	"P": Vector3(0.75, 0.62, 0.57), "N": Vector3(0.88, 0.93, 1.08),
	"B": Vector3(0.70, 1.28, 0.90), "R": Vector3(1.22, 0.68, 0.89),
	"Q": Vector3(1.04, 1.12, 1.35), "K": Vector3(1.12, 1.20, 1.08),
}
## Dark substrate, material edge, inset. Two sides remain visually distinct.
const COLORS := {
	"stone": ["#414951", "#a4a8a4", "#d2a55b"],
	"forest": ["#37462a", "#91a64f", "#d1ba70"],
	"forge": ["#423435", "#a9613d", "#ffab49"],
	"winter": ["#35566e", "#9ac9de", "#e4f5ff"],
	"coral": ["#84515c", "#e39592", "#8de1c6"],
	"astral": ["#343259", "#ae96e7", "#8bcdfc"],
	"porcelain": ["#395b80", "#e6dcca", "#ae8047"],
	"jade": ["#315b4c", "#7dad87", "#d0cb83"],
	"aurora": ["#3d5974", "#8fbdce", "#8ce9c7"],
}
static var _shapes: Dictionary = {}
static var _parts: Dictionary = {}
static var _materials: Dictionary = {}

static func _tri(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := -(b - a).cross(c - a).normalized()
	for v: Vector3 in [a, b, c]:
		t.set_normal(n)
		t.add_vertex(v)

static func _quad(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(t, a, b, c)
	_tri(t, a, c, d)

## A faceted closed loft along Y. Each section is y, x radius, z radius,
## x offset, z offset. Distinct profiles form stones, leaves and prisms.
static func _loft(rows: Array, sides: int, turn := 0.0) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for row: Array in rows:
		var ring: Array[Vector3] = []
		for i in range(sides):
			var a := TAU * float(i) / float(sides) + float(row[0]) * turn
			ring.append(Vector3(float(row[3]) + cos(a) * float(row[1]), float(row[0]),
				float(row[4]) + sin(a) * float(row[2])))
		rings.append(ring)
	for r in range(rings.size() - 1):
		for i in range(sides):
			var j := (i + 1) % sides
			_quad(t, rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i])
	for i in range(1, sides - 1):
		_tri(t, rings[0][0], rings[0][i + 1], rings[0][i])
		_tri(t, rings[-1][0], rings[-1][i], rings[-1][i + 1])
	return t.commit()

## An actual open ring, with inner and outer walls and bevelled face.
static func _ring(square: bool) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector2] = []
	if square:
		for p: Vector2 in [Vector2(-0.38, -0.50), Vector2(0.38, -0.50), Vector2(0.50, -0.38),
				Vector2(0.50, 0.38), Vector2(0.38, 0.50), Vector2(-0.38, 0.50),
				Vector2(-0.50, 0.38), Vector2(-0.50, -0.38)]:
			outline.append(p)
	else:
		for i in range(24):
			var a := TAU * float(i) / 24.0
			outline.append(Vector2(cos(a), sin(a)) * 0.5)
	for i in range(outline.size()):
		var j := (i + 1) % outline.size()
		var a := outline[i]
		var b := outline[j]
		var af := Vector3(a.x, a.y, 0.05)
		var bf := Vector3(b.x, b.y, 0.05)
		var ab := Vector3(a.x, a.y, -0.05)
		var bb := Vector3(b.x, b.y, -0.05)
		var iaf := Vector3(a.x * 0.76, a.y * 0.76, 0.05)
		var ibf := Vector3(b.x * 0.76, b.y * 0.76, 0.05)
		var iab := Vector3(a.x * 0.76, a.y * 0.76, -0.05)
		var ibb := Vector3(b.x * 0.76, b.y * 0.76, -0.05)
		_quad(t, af, iaf, ibf, bf)
		_quad(t, ab, bb, ibb, iab)
		_quad(t, ab, af, bf, bb)
		_quad(t, iaf, iab, ibb, ibf)
	return t.commit()

## Hollow coral/vent tube. The flared lip has a contrasting inset rim.
static func _tube() -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		var a := TAU * float(i) / 10.0
		var b := TAU * float(i + 1) / 10.0
		var u := Vector2(cos(a), sin(a))
		var v := Vector2(cos(b), sin(b))
		var lo_a := Vector3(u.x * 0.20, -0.50, u.y * 0.20)
		var lo_b := Vector3(v.x * 0.20, -0.50, v.y * 0.20)
		var hi_a := Vector3(u.x * 0.50 + 0.08, 0.50, u.y * 0.50)
		var hi_b := Vector3(v.x * 0.50 + 0.08, 0.50, v.y * 0.50)
		var in_a := Vector3(u.x * 0.34 + 0.08, 0.50, u.y * 0.34)
		var in_b := Vector3(v.x * 0.34 + 0.08, 0.50, v.y * 0.34)
		var end_a := Vector3(u.x * 0.13, -0.38, u.y * 0.13)
		var end_b := Vector3(v.x * 0.13, -0.38, v.y * 0.13)
		_quad(t, lo_a, lo_b, hi_b, hi_a)
		_quad(t, hi_a, hi_b, in_b, in_a)
		_quad(t, in_a, in_b, end_b, end_a)
	return t.commit()

static func _init_shapes() -> void:
	if not _shapes.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	_shapes = {
		"box": box, "ball": ball, "ring": _ring(false), "seal": _ring(true), "tube": _tube(),
		"slab": _loft([[-0.50, 0.34, 0.40, -0.05, 0], [-0.38, 0.49, 0.48, 0, 0],
			[0.21, 0.46, 0.44, 0.04, 0], [0.50, 0.32, 0.33, -0.04, 0]], 5, 0.17),
		"leaf": _loft([[-0.50, 0.015, 0.03, 0, 0], [-0.23, 0.35, 0.19, -0.04, 0],
			[0.08, 0.50, 0.27, 0, 0.04], [0.34, 0.25, 0.15, 0.08, 0.02], [0.50, 0.01, 0.01, 0.14, 0]], 4, 0),
		"crystal": _loft([[-0.50, 0.30, 0.30, 0, 0], [-0.32, 0.49, 0.46, 0, 0],
			[0.24, 0.37, 0.35, 0.02, 0], [0.50, 0.015, 0.015, 0.10, 0]], 5, 0.12),
		"ribbon": _ribbon(),
	}

static func _ribbon() -> ArrayMesh:
	var rows: Array = []
	for i in range(11):
		var t := float(i) / 10.0
		var width := 0.045 + sin(PI * t) * 0.45
		rows.append([t - 0.5, width, 0.045 + 0.045 * sin(PI * t),
			0.23 * sin(t * TAU - 0.55), 0.16 * sin(t * TAU + 0.7)])
	return _loft(rows, 4, 0)

static func _inks(skin: String, light: bool) -> Array:
	var key := skin + ("_light" if light else "_dark")
	if _materials.has(key):
		return _materials[key]
	var out: Array = []
	for i in range(3):
		var m := StandardMaterial3D.new()
		var c := Color(String(COLORS[skin][i]))
		if not light:
			c = c.darkened(0.25)
		m.albedo_color = c
		m.metallic = 0.56 if skin in ["forge", "jade", "porcelain", "astral"] and i == EDGE else 0.12
		m.roughness = 0.28 if i == INLAY else (0.38 if skin in ["winter", "porcelain", "jade"] else 0.67)
		# Fine grain belongs on the broad substrate. Narrow moving edges and
		# inlays keep their clean surfaces to prevent shimmer in close-ups.
		if i == BASE:
			var path := "res://cinematics/surfaces/%s_normal.png" % skin
			if ResourceLoader.exists(path):
				m.normal_enabled = true
				m.normal_texture = load(path) as Texture2D
				m.normal_scale = 0.09 if skin in ["porcelain", "winter", "jade"] else 0.15
				m.uv1_triplanar = true
				m.uv1_scale = Vector3.ONE * 2.8
		out.append(m)
	_materials[key] = out
	return out

## A moving layer has its own hinge in the unposed rig. Batches retain the
## hinge as their origin, so the existing joint hierarchy still controls them.
static func _layer(b: Dictionary, joint: String, layer: String, hinge: Vector3, signum: float, phase: float) -> void:
	var key := joint + "|" + layer
	if not b.layers.has(key):
		b.layers[key] = {"joint": joint, "layer": layer, "hinge": hinge, "sign": signum, "phase": phase, "inks": {}}

static func _stamp(b: Dictionary, joint: String, ink: int, shape: String, at: Vector3, size: Vector3,
		rot := Vector3.ZERO, layer := "fixed") -> void:
	var key := joint + "|" + layer
	if not b.layers.has(key):
		_layer(b, joint, layer, Vector3(JOINTS[joint]), 0.0, 0.0)
	var group: Dictionary = b.layers[key]
	var inks: Dictionary = group.inks
	if not inks.has(ink):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		inks[ink] = t
	var basis := Basis.from_euler(rot).scaled_local(size)
	(inks[ink] as SurfaceTool).append_from(_shapes[shape], 0,
		Transform3D(basis, at - Vector3(group.hinge)))

static func _link(b: Dictionary, joint: String, ink: int, shape: String, a: Vector3, tip: Vector3,
		width: float, depth: float, layer := "fixed") -> void:
	var d := tip - a
	if d.length_squared() < 0.000001:
		return
	var basis := Basis(Quaternion(Vector3.UP, d.normalized()))
	_stamp(b, joint, ink, shape, a.lerp(tip, 0.5), Vector3(width, d.length(), depth), basis.get_euler(), layer)

static func _crest(b: Dictionary, role: String, shape: String, color: int) -> void:
	var p: Vector3 = PROFILE[role]
	match role:
		"P":
			_stamp(b, "head", color, shape, Vector3(0, 1.78, -0.08), Vector3(0.15, 0.20 * p.y, 0.13))
		"N":
			for i in range(4):
				_stamp(b, "head", color if i % 2 == 0 else EDGE, shape,
					Vector3(0, 1.78 - i * 0.047, -0.10 - i * 0.063), Vector3(0.11, 0.20, 0.12), Vector3(-0.70, 0, 0))
		"B":
			_stamp(b, "head", color, shape, Vector3(0, 1.90, -0.08), Vector3(0.14, 0.38 * p.y, 0.14), Vector3(0.10, 0, 0))
		"R":
			for i in range(3):
				_stamp(b, "head", color, shape, Vector3((i - 1) * 0.13, 1.81, -0.08), Vector3(0.12, 0.17, 0.16))
		"Q":
			for i in range(-2, 3):
				_stamp(b, "head", color if i % 2 == 0 else INLAY, shape,
					Vector3(i * 0.067, 1.88 - absf(i) * 0.024, -0.10), Vector3(0.095, 0.29, 0.11),
					Vector3(0, 0, -i * 0.19))
		"K":
			_stamp(b, "head", color, shape, Vector3(0, 1.96, -0.08), Vector3(0.22, 0.26 * p.y, 0.18))
			for s: float in [-1.0, 1.0]:
				_link(b, "head", EDGE, "slab", Vector3(s * 0.12, 1.76, -0.10),
					Vector3(s * 0.20, 1.99, -0.10), 0.07, 0.08)

## The nine builders intentionally use different shapes and structures. All
## values are local to the original unposed form and retain +Z as the face.
static func _stone(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		for i in range(3):
			var at := Vector3(s * (0.12 + i * 0.041) * p.x, 1.29 - i * 0.15, 0.23 + i * 0.004)
			_stamp(b, "body", BASE if i % 2 else EDGE, "slab", at,
				Vector3(0.22 * p.x, 0.19, 0.10), Vector3(0.04, s * 0.11, -s * 0.30))
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.24, 1.22, -0.20)
		_layer(b, joint, "strata", hinge, s, 0.0)
		for i in range(3):
			_stamp(b, joint, EDGE if i == 1 else BASE, "slab", Vector3(s * (0.35 + i * 0.10 * p.z),
				1.35 + i * 0.08, -0.26 - i * 0.05), Vector3(0.24, 0.26, 0.16),
				Vector3(0.1, s * 0.25, -s * 0.30), "strata")
		_link(b, "body", INLAY, "crystal", Vector3(s * 0.05, 1.02, 0.29), Vector3(s * 0.24, 1.29, 0.28), 0.035, 0.032)
	_crest(b, role, "slab", EDGE)

static func _forest(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		var root := Vector3(s * 0.05, 0.94, 0.25)
		var tip := Vector3(s * 0.30 * p.x, 1.36, 0.22)
		_link(b, "body", BASE, "slab", root, tip, 0.055, 0.07)
		for i in range(3):
			var a := root.lerp(tip, 0.26 + 0.21 * i)
			_link(b, "body", EDGE if i != 1 else INLAY, "leaf", a, a + Vector3(s * 0.14, 0.13, 0.03), 0.11, 0.08)
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.23, 1.22, -0.19)
		_layer(b, joint, "bough", hinge, s, 0.20)
		var fork := Vector3(s * 0.48 * p.z, 1.55, -0.32)
		_link(b, joint, BASE, "slab", hinge, fork, 0.075, 0.065, "bough")
		for i in range(3):
			var a := hinge.lerp(fork, 0.40 + i * 0.22)
			var leaf_tip := a + Vector3(s * (0.16 + i * 0.045) * p.z, 0.20 + i * 0.045, -0.08)
			_link(b, joint, EDGE if i != 1 else INLAY, "leaf", a, leaf_tip, 0.16, 0.10, "bough")
	_crest(b, role, "leaf", EDGE)

static func _forge(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	_stamp(b, "body", BASE, "slab", Vector3(0, 1.14, 0.25), Vector3(0.45 * p.x, 0.39, 0.11))
	for i in range(5):
		_stamp(b, "body", INLAY, "box", Vector3((i - 2) * 0.071 * p.x, 1.15, 0.312),
			Vector3(0.035 * p.x, 0.24 - absf(i - 2) * 0.018, 0.035), Vector3(0, 0, -0.16))
	for s: float in [-1.0, 1.0]:
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.23, 1.24, -0.18)
		_layer(b, joint, "furnace", hinge, s, 0.13)
		_link(b, joint, BASE, "tube", hinge, Vector3(s * 0.46 * p.z, 1.65, -0.33), 0.21, 0.21, "furnace")
		for i in range(3):
			_stamp(b, joint, EDGE, "ring", Vector3(s * (0.34 + i * 0.05) * p.z, 1.42 + i * 0.10, -0.26),
				Vector3(0.19, 0.19, 0.6), Vector3(PI / 2, 0, 0), "furnace")
	_crest(b, role, "slab", EDGE)

static func _winter(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		for i in range(3):
			var root := Vector3(s * 0.045, 1.02 + i * 0.025, 0.26)
			var tip := Vector3(s * (0.11 + i * 0.075) * p.x, 1.34 + (2 - i) * 0.07, 0.27)
			_link(b, "body", INLAY if i == 1 else EDGE, "crystal", root, tip, 0.095, 0.095)
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.23, 1.23, -0.18)
		_layer(b, joint, "frost", hinge, s, 0.16)
		for i in range(4):
			var tip := Vector3(s * (0.36 + i * 0.115) * p.z, 1.77 + (3 - i) * 0.09, -0.28 - i * 0.038)
			_link(b, joint, INLAY if i == 1 else EDGE, "crystal", hinge, tip, 0.16 - i * 0.018, 0.13, "frost")
	_crest(b, role, "crystal", EDGE)

static func _coral(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		for i in range(3):
			var a := Vector3(s * 0.045, 1.00, 0.25)
			var tip := Vector3(s * (0.12 + i * 0.075) * p.x, 1.37 + i * 0.038, 0.24 - i * 0.018)
			_link(b, "body", EDGE, "tube", a, tip, 0.084, 0.084)
			_stamp(b, "body", INLAY, "ball", tip, Vector3.ONE * 0.045)
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.24, 1.23, -0.20)
		_layer(b, joint, "polyp", hinge, s, 0.28)
		var fork := Vector3(s * 0.43 * p.z, 1.50, -0.30)
		_link(b, joint, BASE, "tube", hinge, fork, 0.15, 0.15, "polyp")
		for i in range(3):
			var tip := fork + Vector3(s * (i - 0.7) * 0.13, 0.20 + (2 - i) * 0.07, -0.06 - i * 0.055)
			_link(b, joint, EDGE, "tube", hinge.lerp(fork, 0.64), tip, 0.11, 0.11, "polyp")
			_stamp(b, joint, INLAY, "ball", tip, Vector3.ONE * 0.055, Vector3.ZERO, "polyp")
	_crest(b, role, "tube", EDGE)

static func _astral(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for i in range(2):
		_stamp(b, "body", EDGE if i == 0 else INLAY, "ring", Vector3(0, 1.17, 0.27 + i * 0.018),
			Vector3(0.48 * p.x, 0.35, 0.5), Vector3(0.20 * (1 if i == 0 else -1), 0.28, 0.40 * i))
	_stamp(b, "body", INLAY, "crystal", Vector3(0, 1.17, 0.31), Vector3(0.13, 0.23, 0.10))
	for s: float in [-1.0, 1.0]:
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.23, 1.28, -0.22)
		_layer(b, joint, "orbit", hinge, s, 0.18)
		var center := Vector3(s * 0.49 * p.z, 1.51, -0.33)
		_stamp(b, joint, EDGE, "ring", center, Vector3(0.53, 0.68, 0.50) * p.z,
			Vector3(0.22, s * 0.54, s * 0.35), "orbit")
		_stamp(b, joint, INLAY, "crystal", center + Vector3(0, 0.23, 0.06),
			Vector3(0.11, 0.17, 0.11), Vector3(0, 0, -s * 0.30), "orbit")
	_crest(b, role, "crystal", INLAY)

static func _porcelain(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		for i in range(3):
			var a := Vector3(s * 0.025, 1.06, 0.28)
			var tip := Vector3(s * (0.11 + i * 0.08) * p.x, 1.32 + (2 - i) * 0.034, 0.27)
			_link(b, "body", EDGE if i != 1 else BASE, "leaf", a, tip, 0.10, 0.085)
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.22, 1.25, -0.19)
		_layer(b, joint, "wing", hinge, s, 0.16)
		for i in range(4):
			var tip := Vector3(s * (0.40 + i * 0.11) * p.z, 1.36 + i * 0.11, -0.31 - i * 0.06)
			_link(b, joint, EDGE, "leaf", hinge + Vector3(s * i * 0.025, 0, 0), tip, 0.16, 0.095, "wing")
			_link(b, joint, BASE, "slab", hinge.lerp(tip, 0.25), hinge.lerp(tip, 0.86), 0.024, 0.04, "wing")
	_crest(b, role, "leaf", EDGE)

static func _jade(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for i in range(3):
		_stamp(b, "body", EDGE if i == 1 else BASE, "seal", Vector3(0, 1.14, 0.27 + i * 0.024),
			Vector3((0.43 - i * 0.085) * p.x, 0.40 - i * 0.08, 0.8), Vector3(0, 0, PI / 4))
	_stamp(b, "body", INLAY, "slab", Vector3(0, 1.14, 0.35), Vector3(0.12, 0.12, 0.08), Vector3(0, 0, PI / 4))
	for s: float in [-1.0, 1.0]:
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.23, 1.24, -0.18)
		_layer(b, joint, "terrace", hinge, s, 0.22)
		for i in range(3):
			_stamp(b, joint, EDGE if i == 1 else BASE, "slab", Vector3(s * (0.36 + i * 0.105) * p.z,
				1.32 + i * 0.095, -0.28 - i * 0.055), Vector3(0.27, 0.12, 0.27),
				Vector3(0.04, PI / 4, s * 0.12), "terrace")
	_crest(b, role, "slab", EDGE)

static func _aurora(b: Dictionary, role: String) -> void:
	var p: Vector3 = PROFILE[role]
	for s: float in [-1.0, 1.0]:
		_link(b, "body", EDGE, "ribbon", Vector3(s * 0.05, 0.96, 0.25),
			Vector3(s * 0.26 * p.x, 1.39, 0.23), 0.20, 0.10)
		var joint := "fin_l" if s < 0 else "fin_r"
		var hinge := Vector3(s * 0.22, 1.24, -0.20)
		_layer(b, joint, "curtain", hinge, s, 0.23)
		for i in range(3):
			var a := hinge + Vector3(s * i * 0.045, 0, -i * 0.03)
			var tip := Vector3(s * (0.48 + i * 0.13) * p.z, 1.88 + i * 0.06, -0.32 - i * 0.05)
			_link(b, joint, INLAY if i == 1 else EDGE, "ribbon", a, tip, 0.23 - i * 0.025, 0.11, "curtain")
	_crest(b, role, "ribbon", INLAY)

static func _geometry(skin: String, role: String) -> Dictionary:
	var key := skin + "|" + role
	if _parts.has(key):
		return _parts[key]
	_init_shapes()
	var b := {"layers": {}}
	match skin:
		"stone": _stone(b, role)
		"forest": _forest(b, role)
		"forge": _forge(b, role)
		"winter": _winter(b, role)
		"coral": _coral(b, role)
		"astral": _astral(b, role)
		"porcelain": _porcelain(b, role)
		"jade": _jade(b, role)
		"aurora": _aurora(b, role)
	var layers: Dictionary = b.layers
	for key_layer: String in layers:
		var group: Dictionary = layers[key_layer]
		var surfaces: Dictionary = group.inks
		for ink: int in surfaces:
			surfaces[ink] = (surfaces[ink] as SurfaceTool).commit()
	_parts[key] = layers
	return layers

## Attach only to a newly created GuardianForms form. Unsupported skins are a no-op.
static func attach(form: Node3D, skin_id: String, kind: String, light_side: bool) -> void:
	if not is_instance_valid(form) or skin_id not in WORLDS or form.has_meta(META_LAYERS):
		return
	var role := kind.to_upper() if kind.to_upper() in ROLES else "P"
	var mats := _inks(skin_id, light_side)
	var layers := _geometry(skin_id, role)
	var moving: Array = []
	for key: String in layers:
		var data: Dictionary = layers[key]
		var joint: String = data.joint
		var pivot := form.get_node_or_null("Rig/" + joint) as Node3D
		if pivot == null:
			continue
		var node := Node3D.new()
		node.name = "WorldDetail_" + String(data.layer)
		node.position = Vector3(data.hinge) - Vector3(JOINTS[joint])
		pivot.add_child(node)
		for ink: int in data.inks:
			var mesh := MeshInstance3D.new()
			mesh.mesh = data.inks[ink]
			mesh.material_override = mats[ink]
			node.add_child(mesh)
		if data.layer != "fixed":
			moving.append({"node": node, "rest": node.position, "sign": data.sign, "phase": data.phase})
	form.set_meta(META_LAYERS, moving)
	form.set_meta(META_SKIN, skin_id)
	sample(form, skin_id, 0.0, 0.0, 0.0)

## Absolute, reversible motion. Each material family has its own gesture.
static func sample(form: Node3D, skin_id: String, opened: float, action: float, progress: float) -> void:
	if not is_instance_valid(form) or not form.has_meta(META_LAYERS) or form.get_meta(META_SKIN) != skin_id:
		return
	var o := clampf(opened, 0.0, 1.0)
	var a := clampf(action, 0.0, 1.0)
	var p := clampf(progress, 0.0, 1.0)
	for layer: Dictionary in form.get_meta(META_LAYERS):
		var node: Node3D = layer.node
		if not is_instance_valid(node):
			continue
		var s := float(layer.sign)
		var wave := sin((p * 1.5 + float(layer.phase)) * TAU)
		var lift := Vector3.ZERO
		var turn := Vector3.ZERO
		match skin_id:
			"stone": # Heavy plates yield and settle.
				turn = Vector3(-0.08 * o * a, s * 0.10 * o, -s * 0.23 * o * a)
				lift.y = 0.035 * o * a
			"forest": # The bough curls outward, then relaxes.
				turn = Vector3(-0.18 * o, s * 0.12 * o * wave, -s * 0.38 * o * (0.4 + a * 0.6))
			"forge": # Furnace pipes slide along their mounts with a short recoil.
				lift = Vector3(s * 0.045 * o * a, 0.085 * o * a, -0.025 * o * a)
				turn = Vector3(0.12 * o * a, 0, 0)
			"winter": # The fan opens sharply about the shoulder.
				turn = Vector3(0.10 * o, 0, -s * 0.46 * o * (0.5 + a * 0.5))
			"coral": # A slow traveling sway follows the current.
				turn = Vector3(0.16 * o * wave, s * 0.24 * o * wave, -s * 0.16 * o)
			"astral": # Armillary rings precess around the hinge.
				turn = Vector3(0.22 * o * a, s * 0.75 * o * a, s * 0.13 * o)
			"porcelain": # Wing feathers lift and trail the body.
				turn = Vector3(-0.27 * o * (0.5 + 0.5 * a), s * 0.10 * o, -s * 0.32 * o)
			"jade": # Terrace blocks move in a restrained stepped rise.
				lift = Vector3(s * 0.045 * o * a, 0.08 * o * a, 0)
				turn = Vector3(0, s * 0.16 * o, 0)
			"aurora": # The curtain ripples in a lateral wave.
				turn = Vector3(0.15 * o * wave, s * 0.23 * o, -s * o * (0.22 + 0.12 * wave))
		node.position = Vector3(layer.rest) + lift
		node.rotation = turn
