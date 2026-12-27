extends RefCounted
## Sculpted film guardians for the first five worlds. +Z faces the viewer, Y is up.
## The editable source below is baked by tools/bake_guardians_a.gd. Joint-local
## meshes share their resources between both sides and never alter board pieces.

const JOINTS := {
	"body": Vector3.ZERO, "head": Vector3(0, 1.40, 0),
	"left": Vector3(-0.33, 1.23, 0), "right": Vector3(0.33, 1.23, 0),
	"fin_l": Vector3(-0.20, 1.23, -0.17), "fin_r": Vector3(0.20, 1.23, -0.17),
}
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
# A moving inset is built around this point, so it rotates without sliding.
const INSET := Vector3(0, 1.105, 0.235)
const COLORS := {
	"stone": ["#494e53", "#858783", "#b5a080", "#f8c575"],
	"forest": ["#384132", "#73804b", "#baa36a", "#b1e778"],
	"forge": ["#423136", "#a84e33", "#d79552", "#ff7834"],
	"winter": ["#39536a", "#77aec3", "#c2dfe5", "#86eaff"],
	"clockwork": ["#38494c", "#99734d", "#dcb471", "#70e1d3"],
}
static var _inks: Dictionary = {}

static func has_model(skin: String, role: String) -> bool:
	return WORLDS.has(skin) and ROLES.has(role.to_upper()) and ResourceLoader.exists(
		"res://cinematics/sculpted_a/%s_%s.scn" % [skin, role.to_lower()])

## The caller retains the original rig and all its pivots. This replaces only
## direct visual children, preserving animation and the board identity.
static func attach(form: Node3D, skin: String, role: String, light_side: bool) -> void:
	var key := role.to_upper()
	if not WORLDS.has(skin) or not ROLES.has(key):
		return
	var rig := form.get_node_or_null("Rig") as Node3D
	if rig == null:
		return
	var path := "res://cinematics/sculpted_a/%s_%s.scn" % [skin, key.to_lower()]
	if not ResourceLoader.exists(path):
		push_error("Missing sculpted guardian: " + path)
		return
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		return
	for joint: String in JOINTS:
		var pivot := rig.get_node_or_null(joint) as Node3D
		if pivot != null:
			for child: Node in pivot.get_children():
				if child is MeshInstance3D:
					child.visible = false
	var template := packed.instantiate() as Node3D
	var movers: Array[Node3D] = []
	var inks := _materials(skin, light_side)
	for child: Node in template.get_children():
		var part := child as MeshInstance3D
		if part == null:
			continue
		var group := String(part.name)
		var joint := group.get_slice("__", 0)
		var pivot := rig.get_node_or_null(joint) as Node3D
		if pivot == null:
			continue
		# The packed scene owns its children. Clear that ownership before moving
		# them into the guardian rig, which belongs to a different scene.
		part.owner = null
		template.remove_child(part)
		pivot.add_child(part)
		for i in range(part.mesh.get_surface_count()):
			var ink := int((part.mesh as ArrayMesh).surface_get_name(i))
			part.set_surface_override_material(i, inks[ink] as Material)
		if group.contains("__"):
			movers.append(part)
	template.free()
	form.set_meta(&"sculpture_a_movers", movers)
	sample(form, skin, 0.0, 0.0, 0.0)

## Absolute, reversible motion for inset mechanisms. Seeking does not accumulate
## rotation. The face remains fixed on the stone and ice forms.
static func sample(form: Node3D, skin: String, opened: float, action: float, progress: float) -> void:
	if not form.has_meta(&"sculpture_a_movers"):
		return
	var aperture := clampf(opened, 0.0, 1.0)
	var thrust := clampf(action, 0.0, 1.0)
	var angle := 0.0
	match skin:
		"stone": angle = aperture * (0.12 + 0.18 * thrust)
		"forest": angle = aperture * (0.10 * sin(progress * TAU * 1.4) + 0.25 * thrust)
		"forge": angle = aperture * (0.30 * progress + 0.70 * thrust)
		"winter": angle = aperture * (0.08 * sin(progress * TAU) + 0.18 * thrust)
		"clockwork": angle = aperture * (progress * TAU * 1.5 + 0.34 * thrust)
	for mover: Node3D in form.get_meta(&"sculpture_a_movers"):
		mover.rotation.z = angle

static func _materials(skin: String, light_side: bool) -> Array:
	var key := skin + ("_light" if light_side else "_dark")
	if _inks.has(key):
		return _inks[key]
	var colors: Array = COLORS[skin]
	var result: Array[StandardMaterial3D] = []
	for i in range(4):
		var mat := StandardMaterial3D.new()
		var tint := Color(String(colors[i]))
		if i in [0, 1]:
			tint = tint.lerp(Color("#e8d7ba") if light_side else Color("#202636"),
				0.11 if light_side else (0.56 if i == 0 else 0.46))
		mat.albedo_color = tint
		mat.roughness = [0.77, 0.51, 0.34, 0.29][i]
		mat.metallic = [0.10, 0.24, 0.67, 0.18][i]
		if skin == "clockwork" or skin == "forge":
			mat.metallic = [0.48, 0.62, 0.76, 0.18][i]
		elif skin == "stone":
			mat.roughness = [0.91, 0.81, 0.68, 0.34][i]
			mat.metallic = [0.02, 0.04, 0.16, 0.10][i]
		elif skin == "winter":
			mat.roughness = [0.49, 0.25, 0.28, 0.20][i]
		if i < 2:
			var albedo_path := "res://cinematics/surfaces/%s.png" % skin
			if ResourceLoader.exists(albedo_path):
				mat.albedo_texture = load(albedo_path) as Texture2D
				mat.uv1_triplanar = true
				mat.uv1_scale = Vector3.ONE * 2.8
			var normal_path := "res://cinematics/surfaces/%s_normal.png" % skin
			if ResourceLoader.exists(normal_path):
				mat.normal_enabled = true
				mat.normal_texture = load(normal_path) as Texture2D
				mat.normal_scale = 0.08 if skin == "clockwork" else (0.13 if skin == "winter" else 0.22)
				mat.uv1_triplanar = true
				mat.uv1_scale = Vector3.ONE * 2.8
		if i == 3:
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 0.72 if skin != "forge" else 1.0
		result.append(mat)
	_inks[key] = result
	return result

static func _origin(group: String) -> Vector3:
	return INSET if group == "body__inset" else Vector3(JOINTS[group])

## The six ranks have different weight distributions. This is applied before
## computing face normals, preserving the bevels and the articulated pivots.
static func _rank_shape(p: Vector3, group: String, role: String) -> Vector3:
	if group == "body__inset":
		return p
	var w := smoothstep(0.58, 1.31, p.y)
	match role:
		"P":
			if group == "body":
				p.x *= 1.0 - 0.12 * w
				p.z *= 1.0 + 0.07 * w
		"N":
			if group == "body":
				# Offset the hoof stance while keeping the chest dial seated.
				p.z += signf(p.x) * 0.13 * (1.0 - smoothstep(0.25, 0.78, p.y))
			elif group in ["head", "fin_l", "fin_r"]:
				p.z += 0.12 * smoothstep(1.40, 1.73, p.y)
		"B":
			if group == "body":
				p.x *= 1.0 - 0.24 * w
				p.z *= 1.0 - 0.06 * w
			elif group in ["left", "right"]:
				var origin := Vector3(JOINTS[group])
				p.x = origin.x + (p.x - origin.x) * 0.84
				p.y = origin.y + (p.y - origin.y) * 1.13
				p.z *= 0.86
			elif group in ["head", "fin_l", "fin_r"]:
				p.y += maxf(0.0, p.y - 1.60) * 0.24
		"R":
			if group == "body":
				p.x *= 1.0 + 0.12 * w
				p.z *= 1.0 + 0.12 * w
			elif group in ["left", "right"]:
				var origin := Vector3(JOINTS[group])
				p.x = origin.x + (p.x - origin.x) * 1.32
				p.z *= 1.20
		"Q":
			if group in ["fin_l", "fin_r"]:
				var sign_x := -1.0 if group == "fin_l" else 1.0
				p.x += sign_x * 0.22 * smoothstep(1.12, 1.75, p.y)
			elif group == "body":
				p.x *= 1.0 + 0.16 * (1.0 - smoothstep(0.55, 0.88, p.y))
		"K":
			if group == "body":
				p.x *= 1.0 + 0.06 * w
			elif group in ["fin_l", "fin_r"]:
				p.y += maxf(0.0, p.y - 1.30) * 0.18
	return p

## Every face has a specified outward direction. Godot uses clockwise winding.
static func _tri(b: Dictionary, group: String, ink: int, a: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
	var role := String(b.get("_role", ""))
	a = _rank_shape(a, group, role)
	c = _rank_shape(c, group, role)
	d = _rank_shape(d, group, role)
	var n := -(c - a).cross(d - a)
	if n.length_squared() < 0.000000001:
		return
	if n.dot(outward) < 0:
		var tmp := c
		c = d
		d = tmp
		n = -n
	n = n.normalized()
	if not b.has(group):
		b[group] = {}
	var batch: Dictionary = b[group]
	if not batch.has(ink):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[ink] = tool
	var surface: SurfaceTool = batch[ink]
	var origin := _origin(group)
	for v: Vector3 in [a, c, d]:
		var p := v - origin
		surface.set_normal(n)
		if absf(n.y) > 0.70:
			surface.set_uv(Vector2(p.x, p.z) * 2.0)
		elif absf(n.x) > 0.70:
			surface.set_uv(Vector2(p.z, p.y) * 2.0)
		else:
			surface.set_uv(Vector2(p.x, p.y) * 2.0)
		surface.add_vertex(p)

static func _quad(b: Dictionary, g: String, m: int, a: Vector3, c: Vector3, d: Vector3, e: Vector3, n: Vector3) -> void:
	_tri(b, g, m, a, c, d, n)
	_tri(b, g, m, a, d, e, n)

## Faceted, bevelled sections. A row is height, X radius, Z radius. The varying
## section turn and deterministic grain make basalt fracture planes irregular.
static func _loft(b: Dictionary, g: String, m: int, center: Vector3, rows: Array, sides: int, grain := 0.0, turn := 0.0, lean := Vector2.ZERO) -> void:
	var rings: Array = []
	for row: Vector3 in rows:
		var ring: Array[Vector3] = []
		for i in range(sides):
			var a := TAU * float(i) / float(sides) + row.x * turn
			var rough := 1.0 + grain * sin(float(i) * 4.31 + row.x * 17.0)
			ring.append(center + Vector3(cos(a) * row.y * rough + lean.x * row.x, row.x,
				sin(a) * row.z * rough + lean.y * row.x))
		rings.append(ring)
	for r in range(rings.size() - 1):
		for i in range(sides):
			var j := (i + 1) % sides
			var outward: Vector3 = (Vector3(rings[r][i]) + Vector3(rings[r][j])) * 0.5 - center
			outward.y = 0.0
			outward.x -= lean.x * float(rows[r].x)
			outward.z -= lean.y * float(rows[r].x)
			_quad(b, g, m, rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i], outward)
	for end: int in [0, rings.size() - 1]:
		var normal := Vector3.DOWN if end == 0 else Vector3.UP
		for i in range(1, sides - 1):
			_tri(b, g, m, rings[end][0], rings[end][i], rings[end][i + 1], normal)

## Swept, tapered polygonal branches, pistons and roots.
static func _pipe(b: Dictionary, g: String, m: int, points: Array, radii: Array, sides := 7) -> void:
	var rings: Array = []
	for i in range(points.size()):
		var tangent: Vector3 = (Vector3(points[mini(i + 1, points.size() - 1)]) - Vector3(points[maxi(i - 1, 0)])).normalized()
		var reference := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.85 else Vector3.UP
		var u := tangent.cross(reference).normalized()
		var v := tangent.cross(u).normalized()
		var ring: Array[Vector3] = []
		for k in range(sides):
			var a := TAU * float(k) / float(sides)
			ring.append(Vector3(points[i]) + (u * cos(a) + v * sin(a)) * float(radii[i]))
		rings.append(ring)
	for r in range(rings.size() - 1):
		for k in range(sides):
			var j := (k + 1) % sides
			var n: Vector3 = (Vector3(rings[r][k]) + Vector3(rings[r][j])) * 0.5 - Vector3(points[r])
			_quad(b, g, m, rings[r][k], rings[r][j], rings[r + 1][j], rings[r + 1][k], n)
	for end: int in [0, rings.size() - 1]:
		var n: Vector3 = Vector3(points[0]) - Vector3(points[1]) if end == 0 else Vector3(points[-1]) - Vector3(points[-2])
		for k in range(1, sides - 1):
			_tri(b, g, m, rings[end][0], rings[end][k], rings[end][k + 1], n)

## Open, bevelled ring in the plane normal to `axis`.
static func _ring(b: Dictionary, g: String, m: int, center: Vector3, axis: Vector3, radius: float, inner: float, depth: float, count := 20) -> void:
	var basis := Basis(Quaternion(Vector3.BACK, axis.normalized()))
	var layers: Array = []
	for pair: Vector2 in [Vector2(inner, -depth * 0.35), Vector2(radius * 0.94, -depth * 0.5),
			Vector2(radius, -depth * 0.25), Vector2(radius, depth * 0.25),
			Vector2(radius * 0.94, depth * 0.5), Vector2(inner, depth * 0.5)]:
		var ring: Array[Vector3] = []
		for k in range(count):
			var a := TAU * float(k) / float(count)
			ring.append(center + basis * Vector3(cos(a) * pair.x, sin(a) * pair.x, pair.y))
		layers.append(ring)
	for r in range(layers.size()):
		var next := (r + 1) % layers.size()
		for k in range(count):
			var j := (k + 1) % count
			var a := TAU * (float(k) + 0.5) / float(count)
			var radial := basis * Vector3(cos(a), sin(a), 0)
			var n := -axis if r == 0 else (axis if r == 4 else (axis if r == 5 else radial))
			if r == 5:
				n = -radial
			_quad(b, g, m, layers[r][k], layers[r][j], layers[next][j], layers[next][k], n)

## A raised polygon with a chamfer, used for slab armour, enamel and leaf faces.
static func _plate(b: Dictionary, g: String, m: int, at: Vector3, outline: Array, width: float, height: float, depth: float, tilt := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(tilt)
	var front: Array[Vector3] = []
	var edge: Array[Vector3] = []
	var back: Array[Vector3] = []
	for p: Vector2 in outline:
		front.append(at + basis * Vector3(p.x * width * 0.86, p.y * height * 0.86, depth * 0.5))
		edge.append(at + basis * Vector3(p.x * width, p.y * height, depth * 0.20))
		back.append(at + basis * Vector3(p.x * width, p.y * height, -depth * 0.5))
	var f := at + basis * Vector3(0, 0, depth * 0.56)
	var z := basis * Vector3.BACK
	for i in range(outline.size()):
		var j := (i + 1) % outline.size()
		var radial: Vector3 = (edge[i] + edge[j]) * 0.5 - at
		_quad(b, g, m, back[i], back[j], edge[j], edge[i], radial)
		_quad(b, g, m, edge[i], edge[j], front[j], front[i], radial + z * depth)
		_tri(b, g, m, f, front[i], front[j], z)
		_tri(b, g, m, at - z * depth * 0.5, back[j], back[i], -z)

const SHIELD := [Vector2(-0.50, 0.28), Vector2(-0.33, 0.50), Vector2(0.31, 0.50),
	Vector2(0.50, 0.25), Vector2(0.43, -0.20), Vector2(0, -0.50), Vector2(-0.40, -0.22)]
const LEAF := [Vector2(0, 0.56), Vector2(0.32, 0.24), Vector2(0.43, -0.08),
	Vector2(0.22, -0.38), Vector2(0, -0.52), Vector2(-0.27, -0.34), Vector2(-0.40, 0.02), Vector2(-0.25, 0.29)]
const GEM := [Vector2(0, 0.57), Vector2(0.42, 0.12), Vector2(0.30, -0.30),
	Vector2(0, -0.54), Vector2(-0.38, -0.18), Vector2(-0.35, 0.18)]

## Toothed wheel with open spaces between the spokes.
static func _gear(b: Dictionary, g: String, center: Vector3, radius: float, teeth: int, ink: int, axis := Vector3.BACK) -> void:
	var basis := Basis(Quaternion(Vector3.BACK, axis.normalized()))
	_ring(b, g, ink, center, axis, radius * 0.83, radius * 0.61, radius * 0.21, teeth * 2)
	_ring(b, g, 0, center, axis, radius * 0.27, radius * 0.13, radius * 0.25, 12)
	for k in range(teeth):
		var a := TAU * float(k) / float(teeth)
		var radial := basis * Vector3(cos(a), sin(a), 0)
		var tangent := basis * Vector3(-sin(a), cos(a), 0)
		var root := center + radial * radius * 0.78
		var tip := center + radial * radius
		var half := radius * 0.105
		var z := axis * radius * 0.10
		_quad(b, g, ink, root - tangent * half + z, root + tangent * half + z,
			tip + tangent * half * 0.7 + z, tip - tangent * half * 0.7 + z, axis)
		_quad(b, g, ink, root - tangent * half - z, tip - tangent * half * 0.7 - z,
			tip + tangent * half * 0.7 - z, root + tangent * half - z, -axis)
		_quad(b, g, ink, tip - tangent * half * 0.7 - z, tip + tangent * half * 0.7 - z,
			tip + tangent * half * 0.7 + z, tip - tangent * half * 0.7 + z, radial)
		for side: float in [-1.0, 1.0]:
			_quad(b, g, ink, root + tangent * half * side - z, tip + tangent * half * 0.7 * side - z,
				tip + tangent * half * 0.7 * side + z, root + tangent * half * side + z, tangent * side)
		if k % 3 == 0:
			_pipe(b, g, ink, [center + radial * radius * 0.20, center + radial * radius * 0.69], [radius * 0.065, radius * 0.09], 5)

## The six-role head constructions retain each chess piece's silhouette. The
## ornament vocabulary is rebuilt for each world in its corresponding function.
static func _eyes(b: Dictionary, skin: String, y: float, z: float, spread: float) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * spread, y, z)
		_ring(b, "head", 0, at, Vector3.BACK, 0.073, 0.046, 0.045, 10)
		_plate(b, "head", 3, at + Vector3(0, 0, 0.021), GEM, 0.08, 0.095, 0.031,
			Vector3(0, s * 0.13, 0))
		if skin in ["stone", "forge", "clockwork"]:
			_plate(b, "head", 1, at + Vector3(0, 0.060, 0.006), SHIELD,
				0.17, 0.082, 0.072, Vector3(0, 0, s * -0.22))

static func _feet(b: Dictionary, skin: String) -> void:
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * 0.235, 0, 0)
		match skin:
			"stone":
				_loft(b, "body", 1, foot, [Vector3(0.055, 0.15, 0.25), Vector3(0.10, 0.17, 0.26),
					Vector3(0.22, 0.13, 0.16), Vector3(0.26, 0.10, 0.11)], 7, 0.10, 0.25)
				for k in range(3):
					var x := (float(k) - 1.0) * 0.083
					_plate(b, "body", 0, foot + Vector3(x, 0.12, 0.218), SHIELD, 0.094, 0.12, 0.05,
						Vector3(0.20, 0, 0))
			"forest":
				_loft(b, "body", 0, foot + Vector3(0, 0, 0.03), [Vector3(0.05, 0.12, 0.21),
					Vector3(0.095, 0.14, 0.21), Vector3(0.23, 0.085, 0.10)], 8, 0.05, 0.32)
				for k in [-1, 1]:
					_pipe(b, "body", 2, [foot + Vector3(float(k) * 0.04, 0.18, 0.02),
						foot + Vector3(float(k) * 0.09, 0.09, 0.17), foot + Vector3(float(k) * 0.10, 0.06, 0.24)],
						[0.025, 0.025, 0.009], 6)
			"forge":
				_loft(b, "body", 0, foot, [Vector3(0.05, 0.16, 0.23), Vector3(0.085, 0.17, 0.24),
					Vector3(0.15, 0.16, 0.22), Vector3(0.24, 0.11, 0.13)], 8)
				_loft(b, "body", 2, foot, [Vector3(0.075, 0.17, 0.24), Vector3(0.092, 0.17, 0.24)], 8)
			"winter":
				_loft(b, "body", 1, foot + Vector3(0, 0, 0.045), [Vector3(0.055, 0.12, 0.23),
					Vector3(0.115, 0.145, 0.24), Vector3(0.235, 0.08, 0.10)], 6, 0, 0.55)
			"clockwork":
				_loft(b, "body", 0, foot, [Vector3(0.055, 0.16, 0.23), Vector3(0.085, 0.17, 0.24),
					Vector3(0.11, 0.16, 0.22), Vector3(0.22, 0.095, 0.13)], 12)
				_loft(b, "body", 2, foot, [Vector3(0.088, 0.17, 0.24), Vector3(0.105, 0.17, 0.24)], 12)
		var knee := Vector3(s * 0.225, 0.47, 0.07 if skin in ["stone", "forge"] else -0.065)
		var ankle := foot + Vector3(0, 0.20, -0.03)
		var hip := Vector3(s * 0.15, 0.81, -0.015)
		if skin in ["stone", "winter"]:
			_loft(b, "body", 1, Vector3(s * 0.21, 0, 0), [Vector3(0.20, 0.085, 0.10),
				Vector3(0.38, 0.12, 0.15), Vector3(0.51, 0.11, 0.13), Vector3(0.55, 0.08, 0.10)],
				6, 0.10 if skin == "stone" else 0, 0.37)
		else:
			_pipe(b, "body", 1, [ankle, knee, hip], [0.085, 0.10, 0.095], 8)
		_pipe(b, "body", 0, [knee, hip], [0.108, 0.12], 8)
		_ring(b, "body", 2, knee + Vector3(0, 0, 0.064), Vector3.BACK, 0.092, 0.053, 0.037, 10)
		_plate(b, "body", 3 if skin in ["forge", "clockwork"] else 1, knee + Vector3(0, 0, 0.080),
			GEM, 0.098, 0.113, 0.032)

static func _stone_body(b: Dictionary) -> void:
	_feet(b, "stone")
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.69, 0.21, 0.13), Vector3(0.77, 0.29, 0.18),
		Vector3(0.90, 0.27, 0.17), Vector3(0.96, 0.21, 0.14)], 7, 0.12, 0.18)
	_loft(b, "body", 1, Vector3.ZERO, [Vector3(0.89, 0.21, 0.15), Vector3(0.95, 0.28, 0.19),
		Vector3(1.17, 0.39, 0.20), Vector3(1.30, 0.31, 0.17), Vector3(1.37, 0.16, 0.13)], 7, 0.16, 0.31)
	for s: float in [-1.0, 1.0]:
		_plate(b, "body", 0, Vector3(s * 0.235, 1.16, 0.159), SHIELD, 0.25, 0.34, 0.11,
			Vector3(0, s * 0.31, s * -0.22))
		for i in range(3):
			_plate(b, "body", 1, Vector3(s * (0.105 + float(i) * 0.025), 0.88 - float(i) * 0.057, 0.16),
				SHIELD, 0.18, 0.095, 0.055, Vector3(0, s * 0.21, s * 0.20))
	_ring(b, "body", 0, INSET - Vector3(0, 0, 0.018), Vector3.BACK, 0.155, 0.095, 0.080, 9)
	_ring(b, "body", 2, INSET + Vector3(0, 0, 0.010), Vector3.BACK, 0.110, 0.088, 0.028, 9)
	_plate(b, "body", 3, INSET + Vector3(0, 0, 0.021), GEM, 0.11, 0.16, 0.066)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		_plate(b, "body__inset", 2, INSET + Vector3(cos(a) * 0.128, sin(a) * 0.128, 0.020),
			GEM, 0.034, 0.063, 0.026, Vector3(0, 0, a - PI * 0.5))

static func _stone_head(b: Dictionary, role: String) -> void:
	var c := Vector3(0, 1.39, 0)
	_loft(b, "head", 1, c, [Vector3(0, 0.12, 0.12), Vector3(0.07, 0.19, 0.16),
		Vector3(0.23, 0.18, 0.15), Vector3(0.28, 0.11, 0.11)], 7, 0.10, 0.4)
	_eyes(b, "stone", 1.55, 0.144, 0.078)
	_plate(b, "head", 0, Vector3(0, 1.455, 0.143), SHIELD, 0.16, 0.12, 0.064)
	match role:
		"P":
			_plate(b, "head", 2, Vector3(0, 1.66, 0.084), GEM, 0.13, 0.14, 0.042)
		"N":
			# Long fractured muzzle and a stepped stone mane.
			_pipe(b, "head", 1, [Vector3(0, 1.54, 0.10), Vector3(0, 1.52, 0.24), Vector3(0, 1.48, 0.36)],
				[0.13, 0.12, 0.084], 6)
			for i in range(4):
				_loft(b, "head", 0, Vector3(0, 1.51 + float(i) * 0.043, -0.13 - float(i) * 0.025),
					[Vector3(0, 0.075, 0.08), Vector3(0.09, 0.062, 0.07)], 5, 0.08)
		"B":
			_loft(b, "head", 1, Vector3(0, 1.61, 0), [Vector3(0, 0.10, 0.10), Vector3(0.14, 0.066, 0.07),
				Vector3(0.25, 0.008, 0.012)], 5, 0.06, 0.5, Vector2(0, -0.3))
			_plate(b, "head", 2, Vector3(0, 1.71, 0.046), GEM, 0.055, 0.19, 0.034)
		"R":
			_loft(b, "head", 0, c, [Vector3(0.23, 0.17, 0.16), Vector3(0.29, 0.21, 0.19),
				Vector3(0.32, 0.21, 0.19)], 8)
			for k in range(6):
				var a := TAU * float(k) / 6.0
				_loft(b, "head", 1, c + Vector3(cos(a) * 0.155, 0.30, sin(a) * 0.14),
					[Vector3(0, 0.061, 0.059), Vector3(0.11, 0.057, 0.055)], 6, 0.06)
		"Q":
			for k in range(7):
				var a := TAU * float(k) / 7.0
				_loft(b, "head", 1, Vector3(cos(a) * 0.145, 1.64, sin(a) * 0.12),
					[Vector3(0, 0.044, 0.047), Vector3(0.10, 0.050, 0.051), Vector3(0.19, 0.008, 0.012)], 5)
		"K":
			for s: float in [-1.0, 1.0]:
				_pipe(b, "head", 1, [Vector3(s * 0.15, 1.62, -0.035), Vector3(s * 0.16, 1.81, -0.035),
					Vector3(s * 0.06, 1.89, -0.035)], [0.070, 0.061, 0.046], 6)
			_plate(b, "head", 2, Vector3(0, 1.82, 0.006), GEM, 0.12, 0.14, 0.048)

static func _stone_limbs(b: Dictionary) -> void:
	for side: int in [-1, 1]:
		var g := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		var s := float(side)
		_loft(b, g, 1, Vector3(s * 0.43, 0, 0), [Vector3(1.11, 0.16, 0.17), Vector3(1.20, 0.20, 0.20),
			Vector3(1.32, 0.15, 0.15)], 6, 0.13, 0.26)
		_pipe(b, g, 0, [Vector3(s * 0.43, 1.17, 0), Vector3(s * 0.49, 0.94, 0.02), Vector3(s * 0.47, 0.77, 0.04)],
			[0.115, 0.12, 0.095], 6)
		_plate(b, g, 1, Vector3(s * 0.49, 0.97, 0.11), SHIELD, 0.24, 0.30, 0.12, Vector3(0, s * 0.24, s * -0.13))
		_loft(b, g, 1, Vector3(s * 0.47, 0, 0.045), [Vector3(0.62, 0.11, 0.13), Vector3(0.67, 0.15, 0.15),
			Vector3(0.80, 0.14, 0.15), Vector3(0.85, 0.09, 0.10)], 6, 0.09, 0.24)
		for i in range(3):
			_plate(b, g, 0, Vector3(s * 0.47 + (float(i) - 1.0) * 0.081, 0.71, 0.166),
				SHIELD, 0.083, 0.14, 0.054)
		# Fractured dorsal slabs lean away from the torso.
		_loft(b, fin, 0, Vector3(s * 0.25, 0, -0.18), [Vector3(1.10, 0.10, 0.09), Vector3(1.27, 0.16, 0.13),
			Vector3(1.49, 0.12, 0.09), Vector3(1.58, 0.06, 0.06)], 5, 0.17, 0.23, Vector2(s * 0.12, -0.05))

## The grove is carved as branching wood. Veins sit proud of the leaf surface.
static func _leaf(b: Dictionary, g: String, at: Vector3, width: float, height: float, tilt: Vector3) -> void:
	_plate(b, g, 1, at, LEAF, width, height, 0.048, tilt)
	var basis := Basis.from_euler(tilt)
	var root := at + basis * Vector3(0, -height * 0.40, 0.029)
	var tip := at + basis * Vector3(0, height * 0.44, 0.029)
	_pipe(b, g, 2, [root, at + basis * Vector3(0, 0, 0.038), tip], [0.009, 0.008, 0.0025], 5)
	for s: float in [-1.0, 1.0]:
		for i in range(2):
			var y := -height * 0.19 + float(i) * height * 0.19
			_pipe(b, g, 2, [at + basis * Vector3(0, y, 0.036),
				at + basis * Vector3(s * width * 0.28, y + height * 0.15, 0.029)], [0.0065, 0.002], 5)

static func _antler(b: Dictionary, g: String, base: Vector3, s: float, reach: float) -> void:
	var elbow := base + Vector3(s * reach * 0.45, reach * 0.40, -reach * 0.19)
	var tip := base + Vector3(s * reach * 0.67, reach * 0.95, -reach * 0.31)
	_pipe(b, g, 1, [base, elbow, tip], [reach * 0.13, reach * 0.085, reach * 0.017], 7)
	var fork := elbow + Vector3(-s * reach * 0.21, reach * 0.42, reach * 0.10)
	_pipe(b, g, 1, [elbow, fork], [reach * 0.065, reach * 0.012], 6)
	_pipe(b, g, 2, [base + Vector3(0, 0, reach * 0.09), elbow + Vector3(0, 0, reach * 0.065),
		tip], [reach * 0.027, reach * 0.023, reach * 0.004], 5)

static func _forest_body(b: Dictionary) -> void:
	_feet(b, "forest")
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.69, 0.15, 0.14), Vector3(0.81, 0.24, 0.17),
		Vector3(1.04, 0.21, 0.16), Vector3(1.25, 0.32, 0.18), Vector3(1.37, 0.14, 0.12)], 9, 0.07, 0.85)
	# Intertwined roots form a tapered trunk and branching ribs.
	for s: float in [-1.0, 1.0]:
		_pipe(b, "body", 1, [Vector3(s * 0.18, 0.72, 0.10), Vector3(s * 0.08, 0.91, 0.16),
			Vector3(s * 0.13, 1.14, 0.17), Vector3(s * 0.29, 1.29, 0.09)], [0.07, 0.062, 0.055, 0.025], 8)
		for i in range(3):
			var y := 0.88 + float(i) * 0.105
			_pipe(b, "body", 2, [Vector3(s * 0.07, y, 0.18), Vector3(s * 0.19, y + 0.08, 0.16),
				Vector3(s * 0.27, y + 0.13, 0.10)], [0.011, 0.015, 0.005], 5)
		_leaf(b, "body", Vector3(s * 0.22, 1.20, 0.15), 0.16, 0.25, Vector3(0, s * 0.25, -s * 0.46))
	_ring(b, "body", 2, INSET - Vector3(0, 0, 0.038), Vector3.BACK, 0.102, 0.078, 0.045, 16)
	_plate(b, "body", 3, INSET - Vector3(0, 0, 0.015), LEAF, 0.115, 0.19, 0.052)
	for i in range(3):
		var a := TAU * float(i) / 3.0
		_plate(b, "body__inset", 1, INSET + Vector3(cos(a) * 0.105, sin(a) * 0.105, 0.010),
			LEAF, 0.054, 0.095, 0.030, Vector3(0, 0, a - PI * 0.5))

static func _forest_head(b: Dictionary, role: String) -> void:
	_loft(b, "head", 1, Vector3(0, 1.39, 0), [Vector3(0, 0.11, 0.10), Vector3(0.08, 0.17, 0.15),
		Vector3(0.20, 0.15, 0.14), Vector3(0.25, 0.07, 0.10)], 8, 0.04, 0.62)
	_eyes(b, "forest", 1.54, 0.135, 0.075)
	_plate(b, "head", 0, Vector3(0, 1.465, 0.146), LEAF, 0.10, 0.13, 0.055)
	match role:
		"P":
			_leaf(b, "head", Vector3(0, 1.67, 0.015), 0.15, 0.22, Vector3(-0.2, 0, 0.2))
		"N":
			_pipe(b, "head", 1, [Vector3(0, 1.55, 0.10), Vector3(0, 1.49, 0.24), Vector3(0, 1.46, 0.32)],
				[0.115, 0.10, 0.065], 8)
			for s: float in [-1.0, 1.0]:
				_antler(b, "head", Vector3(s * 0.10, 1.60, -0.025), s, 0.29)
		"B":
			for s: float in [-1.0, 1.0]:
				_leaf(b, "head", Vector3(s * 0.065, 1.73, 0.0), 0.14, 0.33, Vector3(0, 0, -s * 0.23))
		"R":
			_loft(b, "head", 0, Vector3(0, 1.63, -0.005), [Vector3(0, 0.18, 0.16), Vector3(0.07, 0.20, 0.17)], 9, 0.05)
			for k in range(6):
				var a := TAU * float(k) / 6.0
				_pipe(b, "head", 1, [Vector3(cos(a) * 0.15, 1.68, sin(a) * 0.13),
					Vector3(cos(a) * 0.16, 1.82, sin(a) * 0.14)], [0.047, 0.036], 6)
		"Q":
			for k in range(7):
				var a := TAU * float(k) / 7.0
				_leaf(b, "head", Vector3(cos(a) * 0.15, 1.70 + sin(a) * 0.035, sin(a) * 0.11),
					0.085, 0.22, Vector3(-0.25, 0, -cos(a) * 0.48))
		"K":
			for s: float in [-1.0, 1.0]:
				_antler(b, "head", Vector3(s * 0.10, 1.60, -0.04), s, 0.43)
				_leaf(b, "head", Vector3(s * 0.25, 1.91, -0.13), 0.10, 0.17, Vector3(0, 0, -s * 0.47))

static func _forest_limbs(b: Dictionary) -> void:
	for side: int in [-1, 1]:
		var s := float(side)
		var g := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_pipe(b, g, 1, [Vector3(s * 0.30, 1.25, 0), Vector3(s * 0.43, 1.14, 0.015),
			Vector3(s * 0.49, 0.95, 0.08), Vector3(s * 0.43, 0.76, 0.13)], [0.13, 0.13, 0.095, 0.085], 9)
		_pipe(b, g, 2, [Vector3(s * 0.36, 1.24, 0.105), Vector3(s * 0.45, 1.11, 0.12),
			Vector3(s * 0.54, 0.96, 0.14), Vector3(s * 0.46, 0.80, 0.19)], [0.014, 0.017, 0.012, 0.006], 5)
		for k in range(3):
			var x := s * 0.43 + (float(k) - 1.0) * 0.052
			_pipe(b, g, 1, [Vector3(x, 0.82, 0.12), Vector3(x + s * 0.025, 0.72, 0.18),
				Vector3(x + s * 0.018, 0.68, 0.22)], [0.037, 0.026, 0.012], 6)
		_leaf(b, g, Vector3(s * 0.43, 1.20, 0.13), 0.17, 0.25, Vector3(0, s * 0.36, -s * 0.68))
		_antler(b, fin, Vector3(s * 0.20, 1.15, -0.13), s, 0.40)
		for k in range(3):
			_leaf(b, fin, Vector3(s * (0.25 + float(k) * 0.045), 1.32 + float(k) * 0.095, -0.21),
				0.12, 0.22, Vector3(0.15, s * 0.25, -s * (0.55 + float(k) * 0.16)))

## Forge guardians are built around a crucible. Vents, layered cast armour,
## hydraulic linkages and the hot interior remain visible from oblique views.
static func _vent(b: Dictionary, g: String, at: Vector3, radius: float, slats: int) -> void:
	_ring(b, g, 0, at, Vector3.BACK, radius, radius * 0.67, radius * 0.36, 16)
	_ring(b, g, 2, at + Vector3(0, 0, radius * 0.13), Vector3.BACK,
		radius * 0.91, radius * 0.83, radius * 0.13, 16)
	for i in range(slats):
		var y := (float(i) - (float(slats) - 1.0) * 0.5) * radius * 0.29
		var length := sqrt(maxf(radius * radius * 0.44 - y * y, 0.001))
		_pipe(b, g, 3, [at + Vector3(-length, y, -radius * 0.08), at + Vector3(length, y, -radius * 0.08)],
			[radius * 0.07, radius * 0.07], 5)

static func _forge_body(b: Dictionary) -> void:
	_feet(b, "forge")
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.69, 0.19, 0.13), Vector3(0.77, 0.27, 0.17),
		Vector3(0.89, 0.25, 0.17), Vector3(0.95, 0.20, 0.15)], 12)
	_loft(b, "body", 1, Vector3.ZERO, [Vector3(0.90, 0.19, 0.15), Vector3(0.96, 0.28, 0.19),
		Vector3(1.23, 0.35, 0.20), Vector3(1.31, 0.32, 0.19), Vector3(1.37, 0.18, 0.14)], 12)
	for y: float in [0.94, 1.29]:
		_loft(b, "body", 2, Vector3.ZERO, [Vector3(y, 0.28 if y < 1.0 else 0.33, 0.20),
			Vector3(y + 0.026, 0.28 if y < 1.0 else 0.33, 0.20)], 12)
	for s: float in [-1.0, 1.0]:
		_plate(b, "body", 0, Vector3(s * 0.225, 1.13, 0.155), SHIELD, 0.19, 0.32, 0.10,
			Vector3(0, s * 0.37, -s * 0.12))
		for i in range(3):
			_ring(b, "body", 2, Vector3(s * 0.235, 1.02 + float(i) * 0.09, 0.204), Vector3.BACK,
				0.022, 0.010, 0.018, 8)
	_vent(b, "body", INSET - Vector3(0, 0, 0.022), 0.148, 4)
	_gear(b, "body__inset", INSET + Vector3(0, 0, 0.021), 0.093, 9, 2)

static func _forge_head(b: Dictionary, role: String) -> void:
	var c := Vector3(0, 1.39, 0)
	_loft(b, "head", 0, c, [Vector3(0, 0.105, 0.11), Vector3(0.045, 0.17, 0.16),
		Vector3(0.21, 0.18, 0.16), Vector3(0.245, 0.15, 0.13)], 12)
	_eyes(b, "forge", 1.55, 0.15, 0.078)
	_vent(b, "head", Vector3(0, 1.455, 0.145), 0.064, 3)
	match role:
		"P":
			_loft(b, "head", 2, c, [Vector3(0.24, 0.16, 0.15), Vector3(0.265, 0.14, 0.13)], 12)
		"N":
			_plate(b, "head", 1, Vector3(0, 1.49, 0.235), SHIELD, 0.25, 0.20, 0.19,
				Vector3(0.16, 0, 0))
			for s: float in [-1.0, 1.0]:
				_pipe(b, "head", 2, [Vector3(s * 0.13, 1.56, -0.03), Vector3(s * 0.19, 1.72, -0.06),
					Vector3(s * 0.19, 1.76, 0.0)], [0.045, 0.04, 0.036], 8)
		"B":
			_loft(b, "head", 1, c, [Vector3(0.24, 0.13, 0.12), Vector3(0.32, 0.085, 0.09),
				Vector3(0.45, 0.078, 0.08)], 10)
			_loft(b, "head", 2, c, [Vector3(0.41, 0.093, 0.095), Vector3(0.44, 0.093, 0.095)], 10)
		"R":
			_loft(b, "head", 1, c, [Vector3(0.24, 0.19, 0.17), Vector3(0.28, 0.21, 0.19),
				Vector3(0.35, 0.21, 0.19)], 12)
			for k in range(6):
				var a := TAU * float(k) / 6.0
				_loft(b, "head", 2, c + Vector3(cos(a) * 0.16, 0, sin(a) * 0.14),
					[Vector3(0.34, 0.045, 0.045), Vector3(0.44, 0.045, 0.045)], 6)
		"Q":
			for k in range(8):
				var a := TAU * float(k) / 8.0
				_loft(b, "head", 1 if k % 2 == 0 else 2, c + Vector3(cos(a) * 0.145, 0, sin(a) * 0.13),
					[Vector3(0.23, 0.049, 0.05), Vector3(0.30, 0.038, 0.04), Vector3(0.42, 0.008, 0.01)], 6)
		"K":
			for s: float in [-1.0, 1.0]:
				_pipe(b, "head", 2, [Vector3(s * 0.14, 1.61, -0.025), Vector3(s * 0.16, 1.81, -0.02),
					Vector3(s * 0.075, 1.89, -0.02)], [0.056, 0.049, 0.036], 8)
			_vent(b, "head", Vector3(0, 1.78, 0.005), 0.079, 3)

static func _forge_limbs(b: Dictionary) -> void:
	for side: int in [-1, 1]:
		var s := float(side)
		var g := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_loft(b, g, 1, Vector3(s * 0.43, 0, 0), [Vector3(1.13, 0.17, 0.18), Vector3(1.17, 0.20, 0.21),
			Vector3(1.30, 0.18, 0.20), Vector3(1.34, 0.12, 0.13)], 12)
		_loft(b, g, 2, Vector3(s * 0.43, 0, 0), [Vector3(1.15, 0.20, 0.21), Vector3(1.17, 0.20, 0.21)], 12)
		_pipe(b, g, 0, [Vector3(s * 0.43, 1.15, 0), Vector3(s * 0.49, 0.94, 0.025), Vector3(s * 0.47, 0.76, 0.04)],
			[0.11, 0.087, 0.12], 10)
		_pipe(b, g, 2, [Vector3(s * 0.52, 1.13, 0.06), Vector3(s * 0.58, 0.95, 0.085), Vector3(s * 0.53, 0.79, 0.08)],
			[0.030, 0.023, 0.029], 8)
		_ring(b, g, 2, Vector3(s * 0.49, 0.94, 0.095), Vector3.BACK, 0.095, 0.052, 0.052, 12)
		_loft(b, g, 1, Vector3(s * 0.47, 0, 0.045), [Vector3(0.64, 0.12, 0.14), Vector3(0.68, 0.15, 0.16),
			Vector3(0.82, 0.14, 0.15), Vector3(0.85, 0.09, 0.11)], 10)
		_vent(b, g, Vector3(s * 0.47, 0.76, 0.186), 0.089, 3)
		# Open, curved exhaust stacks sit behind the shoulders.
		_pipe(b, fin, 0, [Vector3(s * 0.20, 1.12, -0.15), Vector3(s * 0.28, 1.28, -0.23),
			Vector3(s * 0.30, 1.51, -0.24)], [0.09, 0.085, 0.068], 10)
		_ring(b, fin, 2, Vector3(s * 0.30, 1.51, -0.24), Vector3.UP, 0.084, 0.047, 0.063, 12)
		for k in range(3):
			_ring(b, fin, 2, Vector3(s * 0.28, 1.29 + float(k) * 0.063, -0.23), Vector3.UP,
				0.083 - float(k) * 0.004, 0.066 - float(k) * 0.004, 0.018, 10)

## Winter's faceted ice is opaque and reflective, with narrow bright fracture
## lines. Shards point away from the core and have stepped, asymmetrical cuts.
static func _shard(b: Dictionary, g: String, at: Vector3, h: float, r: float, lean: Vector2) -> void:
	_loft(b, g, 1, at, [Vector3(0, r * 0.69, r * 0.65), Vector3(h * 0.12, r, r * 0.89),
		Vector3(h * 0.70, r * 0.73, r * 0.66), Vector3(h, r * 0.035, r * 0.035)], 5, 0, 0.45, lean)
	_loft(b, g, 2, at, [Vector3(h * 0.12, r * 1.01, r * 0.90), Vector3(h * 0.15, r * 0.99, r * 0.88)],
		5, 0, 0.45, lean)

static func _winter_body(b: Dictionary) -> void:
	_feet(b, "winter")
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.69, 0.16, 0.13), Vector3(0.80, 0.26, 0.18),
		Vector3(0.91, 0.20, 0.15)], 6, 0, 0.32)
	_loft(b, "body", 1, Vector3.ZERO, [Vector3(0.88, 0.18, 0.14), Vector3(0.98, 0.25, 0.17),
		Vector3(1.25, 0.35, 0.20), Vector3(1.36, 0.15, 0.13)], 6, 0, 0.45)
	for s: float in [-1.0, 1.0]:
		for k in range(3):
			_plate(b, "body", 2 if k == 0 else 1, Vector3(s * (0.13 + float(k) * 0.055),
				1.05 + float(k) * 0.075, 0.16 - float(k) * 0.015), GEM, 0.11, 0.26, 0.058,
				Vector3(0, s * 0.35, -s * 0.29))
	_ring(b, "body", 2, INSET - Vector3(0, 0, 0.025), Vector3.BACK, 0.104, 0.081, 0.047, 6)
	_plate(b, "body", 3, INSET + Vector3(0, 0, 0.005), GEM, 0.13, 0.21, 0.08)
	for k in range(3):
		var a := TAU * float(k) / 3.0
		_plate(b, "body__inset", 2, INSET + Vector3(cos(a) * 0.12, sin(a) * 0.12, -0.01),
			GEM, 0.034, 0.10, 0.030, Vector3(0, 0, a - PI * 0.5))

static func _winter_head(b: Dictionary, role: String) -> void:
	_loft(b, "head", 1, Vector3(0, 1.39, 0), [Vector3(0, 0.10, 0.10), Vector3(0.08, 0.17, 0.15),
		Vector3(0.19, 0.17, 0.14), Vector3(0.26, 0.10, 0.11)], 6, 0, 0.5)
	_eyes(b, "winter", 1.55, 0.14, 0.073)
	_plate(b, "head", 2, Vector3(0, 1.475, 0.146), GEM, 0.085, 0.17, 0.060)
	match role:
		"P":
			_shard(b, "head", Vector3(0, 1.61, -0.02), 0.18, 0.080, Vector2(0, -0.2))
		"N":
			_pipe(b, "head", 1, [Vector3(0, 1.55, 0.08), Vector3(0, 1.51, 0.23), Vector3(0, 1.46, 0.35)],
				[0.13, 0.11, 0.063], 5)
			_shard(b, "head", Vector3(0, 1.62, -0.10), 0.28, 0.070, Vector2(0, -0.4))
		"B":
			_shard(b, "head", Vector3(0, 1.62, 0), 0.36, 0.082, Vector2(0, -0.1))
			for s: float in [-1.0, 1.0]:
				_shard(b, "head", Vector3(s * 0.10, 1.61, -0.03), 0.17, 0.049, Vector2(s * 0.3, 0))
		"R":
			_loft(b, "head", 2, Vector3(0, 1.62, 0), [Vector3(0, 0.18, 0.16), Vector3(0.045, 0.20, 0.18)], 6)
			for k in range(5):
				var a := TAU * float(k) / 5.0
				_shard(b, "head", Vector3(cos(a) * 0.13, 1.66, sin(a) * 0.12), 0.14, 0.051, Vector2.ZERO)
		"Q":
			for k in range(5):
				var x := (float(k) - 2.0) * 0.067
				_shard(b, "head", Vector3(x, 1.63, -0.03), 0.26 - absf(x) * 0.56, 0.052, Vector2(x, -0.1))
		"K":
			for s: float in [-1.0, 1.0]:
				_shard(b, "head", Vector3(s * 0.12, 1.62, -0.025), 0.28, 0.069, Vector2(-s * 0.23, -0.1))
			_plate(b, "head", 3, Vector3(0, 1.78, 0.0), GEM, 0.095, 0.15, 0.040)

static func _winter_limbs(b: Dictionary) -> void:
	for side: int in [-1, 1]:
		var s := float(side)
		var g := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_loft(b, g, 1, Vector3(s * 0.43, 0, 0), [Vector3(1.13, 0.12, 0.14), Vector3(1.20, 0.18, 0.19),
			Vector3(1.33, 0.12, 0.12)], 5, 0, 0.5)
		_shard(b, g, Vector3(s * 0.47, 1.25, -0.035), 0.25, 0.073, Vector2(s * 0.46, -0.30))
		_pipe(b, g, 0, [Vector3(s * 0.43, 1.16, 0), Vector3(s * 0.49, 0.95, 0.025), Vector3(s * 0.46, 0.77, 0.06)],
			[0.090, 0.070, 0.085], 6)
		_loft(b, g, 1, Vector3(s * 0.47, 0, 0.05), [Vector3(0.70, 0.09, 0.10), Vector3(0.77, 0.13, 0.15),
			Vector3(0.93, 0.11, 0.13), Vector3(0.99, 0.065, 0.08)], 5, 0, 0.55)
		_plate(b, g, 2, Vector3(s * 0.47, 0.85, 0.17), GEM, 0.15, 0.28, 0.06)
		_shard(b, fin, Vector3(s * 0.19, 1.13, -0.16), 0.45, 0.085, Vector2(s * 0.55, -0.30))
		_shard(b, fin, Vector3(s * 0.24, 1.14, -0.20), 0.29, 0.066, Vector2(s * 0.56, -0.4))

## The clockwork body has a real open flywheel, pillars, riveted plates and
## linked pistons. Its chest wheel is the moving inset rather than painted teeth.
static func _clockwork_body(b: Dictionary) -> void:
	_feet(b, "clockwork")
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.69, 0.17, 0.13), Vector3(0.75, 0.24, 0.16),
		Vector3(0.87, 0.22, 0.16), Vector3(0.93, 0.16, 0.12)], 12)
	_loft(b, "body", 2, Vector3.ZERO, [Vector3(0.78, 0.245, 0.165), Vector3(0.805, 0.245, 0.165)], 12)
	_loft(b, "body", 0, Vector3.ZERO, [Vector3(0.92, 0.18, 0.14), Vector3(0.99, 0.24, 0.17),
		Vector3(1.25, 0.29, 0.18), Vector3(1.35, 0.17, 0.13)], 12)
	for s: float in [-1.0, 1.0]:
		_pipe(b, "body", 2, [Vector3(s * 0.18, 0.92, 0.14), Vector3(s * 0.25, 1.14, 0.16),
			Vector3(s * 0.22, 1.32, 0.11)], [0.026, 0.031, 0.027], 8)
		for i in range(3):
			var y := 0.99 + float(i) * 0.12
			_ring(b, "body", 0, Vector3(s * (0.20 + float(i) * 0.014), y, 0.183), Vector3.BACK,
				0.027, 0.012, 0.020, 8)
			_plate(b, "body", 2, Vector3(s * (0.20 + float(i) * 0.014), y, 0.19), GEM, 0.022, 0.025, 0.014)
	_ring(b, "body", 2, INSET - Vector3(0, 0, 0.012), Vector3.BACK, 0.165, 0.115, 0.055, 24)
	_ring(b, "body", 0, INSET + Vector3(0, 0, 0.005), Vector3.BACK, 0.124, 0.096, 0.035, 20)
	_gear(b, "body__inset", INSET + Vector3(0, 0, 0.027), 0.112, 12, 2)
	_plate(b, "body", 3, INSET + Vector3(0, 0, 0.045), GEM, 0.041, 0.065, 0.027)

static func _clockwork_head(b: Dictionary, role: String) -> void:
	var c := Vector3(0, 1.39, 0)
	_loft(b, "head", 0, c, [Vector3(0, 0.10, 0.11), Vector3(0.06, 0.16, 0.15),
		Vector3(0.20, 0.17, 0.15), Vector3(0.25, 0.12, 0.12)], 12)
	_loft(b, "head", 2, c, [Vector3(0.22, 0.16, 0.15), Vector3(0.245, 0.16, 0.15)], 12)
	_eyes(b, "clockwork", 1.55, 0.145, 0.078)
	for s: float in [-1.0, 1.0]:
		_ring(b, "head", 2, Vector3(s * 0.165, 1.55, 0), Vector3(s, 0, 0), 0.064, 0.039, 0.044, 12)
	_plate(b, "head", 0, Vector3(0, 1.45, 0.147), SHIELD, 0.12, 0.10, 0.04)
	match role:
		"P":
			_ring(b, "head", 2, Vector3(0, 1.65, 0), Vector3.UP, 0.098, 0.064, 0.034, 16)
			_plate(b, "head", 3, Vector3(0, 1.65, 0.035), GEM, 0.054, 0.090, 0.032)
		"N":
			_pipe(b, "head", 1, [Vector3(0, 1.55, 0.10), Vector3(0, 1.50, 0.25), Vector3(0, 1.47, 0.34)],
				[0.115, 0.10, 0.068], 8)
			_ring(b, "head", 2, Vector3(0, 1.48, 0.32), Vector3.BACK, 0.075, 0.045, 0.038, 10)
			for k in range(4):
				_gear(b, "head", Vector3(0, 1.62 + float(k) * 0.024, -0.10 - float(k) * 0.025), 0.051, 8, 2)
		"B":
			_loft(b, "head", 1, c, [Vector3(0.23, 0.11, 0.10), Vector3(0.32, 0.060, 0.06),
				Vector3(0.45, 0.01, 0.012)], 8, 0, 0.25)
			_pipe(b, "head", 2, [Vector3(0, 1.66, 0.10), Vector3(0, 1.79, 0.050)], [0.018, 0.009], 6)
		"R":
			_loft(b, "head", 1, c, [Vector3(0.235, 0.18, 0.16), Vector3(0.28, 0.19, 0.17)], 12)
			for k in range(8):
				var a := TAU * float(k) / 8.0
				_loft(b, "head", 2, c + Vector3(cos(a) * 0.15, 0, sin(a) * 0.13),
					[Vector3(0.27, 0.041, 0.04), Vector3(0.38, 0.041, 0.04)], 6)
		"Q":
			_gear(b, "head", Vector3(0, 1.69, 0.03), 0.156, 16, 2)
			for k in range(5):
				var a := PI * float(k) / 4.0
				_pipe(b, "head", 1, [Vector3(cos(a) * 0.14, 1.68 + sin(a) * 0.14, 0),
					Vector3(cos(a) * 0.20, 1.68 + sin(a) * 0.20, 0)], [0.025, 0.014], 6)
		"K":
			for s: float in [-1.0, 1.0]:
				_pipe(b, "head", 2, [Vector3(s * 0.14, 1.62, -0.04), Vector3(s * 0.14, 1.79, -0.03),
					Vector3(s * 0.055, 1.87, -0.025)], [0.039, 0.034, 0.026], 8)
			_gear(b, "head", Vector3(0, 1.80, 0.015), 0.086, 10, 2)

static func _clockwork_limbs(b: Dictionary) -> void:
	for side: int in [-1, 1]:
		var s := float(side)
		var g := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_loft(b, g, 1, Vector3(s * 0.43, 0, 0), [Vector3(1.13, 0.13, 0.15), Vector3(1.18, 0.18, 0.19),
			Vector3(1.30, 0.16, 0.16), Vector3(1.34, 0.11, 0.12)], 12)
		_loft(b, g, 2, Vector3(s * 0.43, 0, 0), [Vector3(1.19, 0.18, 0.19), Vector3(1.21, 0.18, 0.19)], 12)
		_pipe(b, g, 0, [Vector3(s * 0.43, 1.15, 0), Vector3(s * 0.49, 0.96, 0.02), Vector3(s * 0.47, 0.77, 0.03)],
			[0.085, 0.072, 0.075], 8)
		_pipe(b, g, 2, [Vector3(s * 0.50, 1.15, 0.065), Vector3(s * 0.56, 0.97, 0.08), Vector3(s * 0.52, 0.80, 0.075)],
			[0.026, 0.022, 0.026], 8)
		_gear(b, g, Vector3(s * 0.49, 0.96, 0.083), 0.081, 9, 2)
		_loft(b, g, 1, Vector3(s * 0.47, 0, 0.04), [Vector3(0.72, 0.085, 0.10), Vector3(0.79, 0.13, 0.14),
			Vector3(0.88, 0.105, 0.11)], 10)
		for k in range(3):
			var x := s * 0.47 + (float(k) - 1.0) * 0.062
			_pipe(b, g, 2, [Vector3(x, 0.77, 0.10), Vector3(x, 0.69, 0.14), Vector3(x, 0.65, 0.18)],
				[0.032, 0.027, 0.020], 7)
		# Paired flywheels and their braced bearing frames.
		_pipe(b, fin, 0, [Vector3(s * 0.18, 1.10, -0.14), Vector3(s * 0.30, 1.37, -0.24),
			Vector3(s * 0.34, 1.53, -0.27)], [0.058, 0.047, 0.039], 8)
		_gear(b, fin, Vector3(s * 0.34, 1.47, -0.205), 0.127, 12, 2)
		_ring(b, fin, 0, Vector3(s * 0.34, 1.47, -0.235), Vector3.BACK, 0.061, 0.035, 0.067, 12)
		_plate(b, fin, 1, Vector3(s * 0.27, 1.30, -0.18), SHIELD, 0.13, 0.33, 0.075,
			Vector3(0, 0, -s * 0.40))
		_pipe(b, fin, 2, [Vector3(s * 0.21, 1.14, -0.135), Vector3(s * 0.30, 1.34, -0.153),
			Vector3(s * 0.34, 1.47, -0.177)], [0.023, 0.026, 0.031], 8)
		_pipe(b, fin, 2, [Vector3(s * 0.34, 1.47, -0.285), Vector3(s * 0.34, 1.47, -0.186)], [0.037, 0.037], 10)

## The rank ornaments are built into the surrounding structure. Each material
## uses its own carving, branch, cast vent, ice facet or mechanical wheel.
static func _motif(b: Dictionary, group: String, skin: String, at: Vector3, width: float, height: float, tilt: Vector3) -> void:
	var basis := Basis.from_euler(tilt)
	var face := basis * Vector3.BACK
	match skin:
		"stone":
			_plate(b, group, 0, at, SHIELD, width, height, 0.072, tilt)
			_plate(b, group, 1, at + face * 0.042, GEM, width * 0.68, height * 0.76, 0.036, tilt)
			_pipe(b, group, 2, [at + basis * Vector3(-width * 0.10, -height * 0.28, 0.067),
				at + basis * Vector3(width * 0.06, 0, 0.067), at + basis * Vector3(-width * 0.09, height * 0.22, 0.067)],
				[0.007, 0.009, 0.003], 5)
		"forest":
			_leaf(b, group, at, width, height, tilt)
		"forge":
			_plate(b, group, 1, at, SHIELD, width, height, 0.075, tilt)
			for k in range(3):
				var y := (float(k) - 1.0) * height * 0.20
				_pipe(b, group, 3, [at + basis * Vector3(-width * 0.26, y, 0.043),
					at + basis * Vector3(width * 0.26, y, 0.043)], [0.010, 0.010], 6)
		"winter":
			_plate(b, group, 1, at, GEM, width, height, 0.075, tilt)
			_plate(b, group, 2, at + face * 0.040, GEM, width * 0.30, height * 0.75, 0.037, tilt)
		"clockwork":
			var r := minf(width, height) * 0.46
			_ring(b, group, 0, at - face * 0.015, face, r * 1.16, r * 0.85, 0.053, 16)
			_gear(b, group, at + face * 0.020, r, 10, 2, face)

static func _rank_details(b: Dictionary, skin: String, role: String) -> void:
	match role:
		"P":
			# Compact apprentice, with small overlapping collar pieces.
			for s: float in [-1.0, 1.0]:
				var group := "left" if s < 0 else "right"
				_motif(b, group, skin, Vector3(s * 0.43, 1.23, 0.155), 0.16, 0.20,
					Vector3(0, s * 0.18, -s * 0.18))
		"N":
			# An extended neck and swept-back mane distinguish the rider silhouette.
			for s: float in [-1.0, 1.0]:
				var fin := "fin_l" if s < 0 else "fin_r"
				_pipe(b, fin, 0, [Vector3(s * 0.15, 1.19, -0.16), Vector3(s * 0.15, 1.42, -0.30),
					Vector3(s * 0.11, 1.59, -0.37)], [0.065, 0.060, 0.032], 7)
				for k in range(3):
					_motif(b, fin, skin, Vector3(s * 0.18, 1.27 + float(k) * 0.13, -0.21 - float(k) * 0.060),
						0.12, 0.24, Vector3(-0.2, s * 0.70, -s * 0.54))
				_plate(b, "head", 2, Vector3(s * 0.095, 1.46, 0.24), GEM, 0.075, 0.16, 0.045,
					Vector3(0, s * 0.85, 0))
		"B":
			# A narrow raised torso and long, bifurcated front panels.
			for s: float in [-1.0, 1.0]:
				_plate(b, "body", 1, Vector3(s * 0.235, 0.88, 0.135), LEAF, 0.16, 0.59, 0.078,
					Vector3(0, s * 0.38, -s * 0.10))
				_pipe(b, "body", 2, [Vector3(s * 0.22, 1.13, 0.177), Vector3(s * 0.25, 0.88, 0.18),
					Vector3(s * 0.26, 0.62, 0.15)], [0.012, 0.011, 0.004], 5)
				_motif(b, "fin_l" if s < 0 else "fin_r", skin, Vector3(s * 0.26, 1.47, -0.18),
					0.13, 0.38, Vector3(0, s * 0.34, -s * 0.13))
		"R":
			# Broad load-bearing shoulder platforms with raised merlons.
			for s: float in [-1.0, 1.0]:
				var group := "left" if s < 0 else "right"
				var center := Vector3(s * 0.53, 0, 0)
				_loft(b, group, 0, center, [Vector3(1.25, 0.21, 0.19), Vector3(1.29, 0.25, 0.22),
					Vector3(1.36, 0.25, 0.22)], 8, 0.02 if skin == "stone" else 0)
				_loft(b, group, 2, center, [Vector3(1.30, 0.252, 0.222), Vector3(1.32, 0.252, 0.222)], 8)
				for k in range(6):
					var a := TAU * float(k) / 6.0
					_loft(b, group, 1, center + Vector3(cos(a) * 0.18, 1.35, sin(a) * 0.16),
						[Vector3(0, 0.064, 0.055), Vector3(0.10, 0.062, 0.054)], 6)
				_motif(b, group, skin, Vector3(s * 0.53, 1.22, 0.195), 0.21, 0.16, Vector3.ZERO)
		"Q":
			# A layered fan grows out from the back and spreads past the shoulders.
			for s: float in [-1.0, 1.0]:
				var fin := "fin_l" if s < 0 else "fin_r"
				for k in range(4):
					var t := float(k) / 3.0
					var end := Vector3(s * (0.32 + t * 0.44), 1.72 - t * 0.30, -0.22 - t * 0.11)
					_pipe(b, fin, 0, [Vector3(s * 0.18, 1.16, -0.15), end], [0.032, 0.014], 6)
					_motif(b, fin, skin, end, 0.16, 0.30, Vector3(0.1, s * 0.12, -s * (0.13 + t * 0.87)))
				_plate(b, "body", 1, Vector3(s * 0.26, 0.72, 0.11), LEAF, 0.23, 0.39, 0.06,
					Vector3(0, s * 0.24, -s * 0.38))
		"K":
			# The regent carries a rigid architectural collar, with a central arch.
			_ring(b, "head", 2, Vector3(0, 1.635, 0), Vector3.UP, 0.17, 0.11, 0.055, 12)
			_pipe(b, "head", 1, [Vector3(0, 1.62, 0), Vector3(0, 1.77, -0.01)], [0.062, 0.035], 7)
			for s: float in [-1.0, 1.0]:
				var fin := "fin_l" if s < 0 else "fin_r"
				_pipe(b, fin, 0, [Vector3(s * 0.22, 1.10, -0.17), Vector3(s * 0.38, 1.37, -0.24),
					Vector3(s * 0.36, 1.72, -0.26), Vector3(s * 0.10, 1.93, -0.24)],
					[0.075, 0.067, 0.060, 0.035], 7)
				_pipe(b, fin, 2, [Vector3(s * 0.25, 1.17, -0.10), Vector3(s * 0.40, 1.38, -0.17),
					Vector3(s * 0.37, 1.70, -0.18), Vector3(s * 0.12, 1.90, -0.19)], [0.014, 0.016, 0.015, 0.008], 5)
				_motif(b, fin, skin, Vector3(s * 0.36, 1.55, -0.17), 0.14, 0.25, Vector3.ZERO)
				_motif(b, "body", skin, Vector3(s * 0.21, 1.22, 0.155), 0.16, 0.23, Vector3(0, s * 0.20, 0))

## Additional carved structures. These are geometry, not painted decals, so
## their shadows and silhouettes remain readable in moving close-ups.
static func _quarry_details(b: Dictionary, role: String) -> void:
	# Masonry courses and inset chips on the flanks of the basalt cuirass.
	for s: float in [-1.0, 1.0]:
		for k in range(3):
			var y := 0.96 + float(k) * 0.105
			_pipe(b, "body", 0, [Vector3(s * 0.13, y, 0.172), Vector3(s * 0.24, y + 0.012, 0.165),
				Vector3(s * 0.33, y - 0.016, 0.095)], [0.010, 0.012, 0.007], 5)
			_pipe(b, "body", 2, [Vector3(s * 0.24, y + 0.012, 0.174),
				Vector3(s * (0.25 + float(k % 2) * 0.03), y + 0.049, 0.162)], [0.006, 0.002], 5)
		var fin := "fin_l" if s < 0 else "fin_r"
		# Quarry fins have chisel-cut ribs; their stone strata catch a grazing light.
		for k in range(3):
			var y := 1.20 + float(k) * 0.11
			_plate(b, fin, 1, Vector3(s * (0.29 + float(k) * 0.026), y, -0.084),
				SHIELD, 0.16 - float(k) * 0.018, 0.12, 0.045, Vector3(0, s * 0.38, -s * 0.22))
		var g := "left" if s < 0 else "right"
		_ring(b, g, 0, Vector3(s * 0.49, 0.94, 0.135), Vector3.BACK, 0.074, 0.042, 0.044, 7)
		_plate(b, g, 2, Vector3(s * 0.49, 0.94, 0.158), GEM, 0.043, 0.066, 0.028)
	# Rank-specific masonry crowns, from a single keystone to a double arch.
	var count: int = {"P": 1, "N": 2, "B": 3, "R": 4, "Q": 5, "K": 6}.get(role, 1)
	for k in range(count):
		var x := (float(k) - float(count - 1) * 0.5) * 0.044
		_plate(b, "head", 0, Vector3(x, 1.63 + 0.015 * cos(float(k) * 1.9), 0.106),
			SHIELD, 0.043, 0.083, 0.043, Vector3(0, x * 2.0, x))

## Living timber has growth rings, shelf fungi and trailing tendrils.
static func _grove_details(b: Dictionary, role: String) -> void:
	for s: float in [-1.0, 1.0]:
		var fin := "fin_l" if s < 0 else "fin_r"
		var g := "left" if s < 0 else "right"
		# Shelf fungi grow out from alternating sides of the bark.
		for k in range(3):
			var pos := Vector3(s * (0.43 + float(k % 2) * 0.04), 0.86 + float(k) * 0.12, 0.115)
			_loft(b, g, 2, pos, [Vector3(0, 0.032, 0.024), Vector3(0.018, 0.072, 0.051)], 8)
			_loft(b, g, 1, pos, [Vector3(0.018, 0.075, 0.052), Vector3(0.039, 0.062, 0.041),
				Vector3(0.052, 0.027, 0.021)], 8, 0.04)
		var root := Vector3(s * 0.19, 1.11, -0.19)
		var tip := Vector3(s * 0.42, 1.52, -0.27)
		_pipe(b, fin, 1, [root, Vector3(s * 0.35, 1.26, -0.28), Vector3(s * 0.39, 1.43, -0.29), tip],
			[0.045, 0.036, 0.021, 0.009], 7)
		for k in range(3):
			_leaf(b, fin, Vector3(s * (0.34 + float(k) * 0.035), 1.28 + float(k) * 0.11, -0.225),
				0.10, 0.17, Vector3(-0.15, s * 0.65, -s * 0.60))
		# Nested growth rings are visible on exposed shoulder cross sections.
		for k in range(3):
			var r := 0.065 - float(k) * 0.017
			_ring(b, g, 2, Vector3(s * 0.43, 1.24, 0.13 + float(k) * 0.002),
				Vector3.BACK, r, r * 0.78, 0.010, 12)
	var leaves: int = {"P": 1, "N": 2, "B": 3, "R": 4, "Q": 5, "K": 6}.get(role, 1)
	for k in range(leaves):
		var a := TAU * float(k) / float(leaves)
		_leaf(b, "head", Vector3(cos(a) * 0.10, 1.64 + sin(a) * 0.025, sin(a) * 0.09),
			0.057, 0.115, Vector3(-0.28, 0, cos(a) * 0.55))

## Forged guardians expose working pressure lines and nested valve seats.
static func _furnace_details(b: Dictionary, role: String) -> void:
	for s: float in [-1.0, 1.0]:
		var g := "left" if s < 0 else "right"
		var fin := "fin_l" if s < 0 else "fin_r"
		_pipe(b, "body", 0, [Vector3(s * 0.13, 0.92, 0.17), Vector3(s * 0.29, 1.02, 0.17),
			Vector3(s * 0.31, 1.22, 0.13)], [0.031, 0.034, 0.026], 8)
		_pipe(b, "body", 2, [Vector3(s * 0.13, 0.92, 0.19), Vector3(s * 0.29, 1.02, 0.195),
			Vector3(s * 0.31, 1.22, 0.15)], [0.014, 0.014, 0.012], 7)
		for k in range(3):
			_ring(b, g, 2, Vector3(s * 0.47, 0.71 + float(k) * 0.055, 0.04), Vector3.UP,
				0.145, 0.125, 0.018, 10)
		# Offset pressure gauges with a visible raised pointer.
		var gauge := Vector3(s * 0.28, 1.26, 0.19)
		_ring(b, "body", 2, gauge, Vector3.BACK, 0.061, 0.043, 0.027, 12)
		_pipe(b, "body", 3, [gauge + Vector3(0, 0, 0.017), gauge + Vector3(s * 0.027, 0.025, 0.017)],
			[0.008, 0.003], 5)
		for k in range(2):
			var y := 1.27 + float(k) * 0.15
			_ring(b, fin, 2, Vector3(s * 0.30, y, -0.24), Vector3.UP, 0.10, 0.075, 0.026, 10)
	var vents: int = {"P": 2, "N": 3, "B": 4, "R": 5, "Q": 6, "K": 7}.get(role, 2)
	for k in range(vents):
		var x := (float(k) - float(vents - 1) * 0.5) * 0.034
		_pipe(b, "head", 2, [Vector3(x, 1.63, -0.055), Vector3(x, 1.68 + absf(x) * 0.08, -0.07)],
			[0.012, 0.009], 6)

## Ice is cut as nested crystalline plates with branching frost veins.
static func _frost_details(b: Dictionary, role: String) -> void:
	for s: float in [-1.0, 1.0]:
		var g := "left" if s < 0 else "right"
		var fin := "fin_l" if s < 0 else "fin_r"
		for k in range(3):
			var y := 0.98 + float(k) * 0.11
			var x := s * (0.13 + float(k) * 0.038)
			_pipe(b, "body", 2, [Vector3(x, y, 0.17), Vector3(x + s * 0.06, y + 0.05, 0.16),
				Vector3(x + s * 0.09, y + 0.095, 0.13)], [0.008, 0.010, 0.003], 5)
			_pipe(b, "body", 2, [Vector3(x + s * 0.06, y + 0.05, 0.16),
				Vector3(x + s * 0.10, y + 0.047, 0.145)], [0.006, 0.002], 5)
		for k in range(3):
			_shard(b, fin, Vector3(s * (0.25 + float(k) * 0.055), 1.19 + float(k) * 0.05, -0.20),
				0.24 + float(k) * 0.045, 0.047, Vector2(s * (0.5 + float(k) * 0.22), -0.3))
		_ring(b, g, 2, Vector3(s * 0.47, 0.94, 0.12), Vector3.BACK, 0.064, 0.048, 0.035, 6)
	var points: int = {"P": 3, "N": 4, "B": 5, "R": 6, "Q": 7, "K": 8}.get(role, 3)
	for k in range(points):
		var a := TAU * float(k) / float(points)
		var p := Vector3(cos(a) * 0.085, 1.625, sin(a) * 0.080)
		_shard(b, "head", p, 0.084, 0.026, Vector2(cos(a) * 0.42, sin(a) * 0.42))

## Clockwork assemblies show an escapement, connecting rods and screw heads.
static func _escapement_details(b: Dictionary, role: String) -> void:
	for s: float in [-1.0, 1.0]:
		var g := "left" if s < 0 else "right"
		var fin := "fin_l" if s < 0 else "fin_r"
		_pipe(b, "body", 2, [Vector3(s * 0.13, 0.92, 0.185), Vector3(s * 0.21, 1.01, 0.205),
			Vector3(s * 0.26, 1.19, 0.19)], [0.018, 0.022, 0.015], 7)
		for k in range(3):
			var p := Vector3(s * (0.19 + float(k) * 0.027), 1.01 + float(k) * 0.10, 0.207)
			_ring(b, "body", 2, p, Vector3.BACK, 0.026, 0.016, 0.020, 8)
			_pipe(b, "body", 0, [p + Vector3(-0.012, -0.009, 0.012), p + Vector3(0.012, 0.009, 0.012)],
				[0.004, 0.004], 5)
		# A braced linkage connects the rear flywheel to a secondary pinion.
		_gear(b, fin, Vector3(s * 0.24, 1.25, -0.155), 0.065, 8, 2)
		_pipe(b, fin, 2, [Vector3(s * 0.24, 1.25, -0.13), Vector3(s * 0.34, 1.47, -0.17)],
			[0.016, 0.016], 6)
		for k in range(3):
			_ring(b, g, 2, Vector3(s * 0.47, 0.76 + float(k) * 0.046, 0.04),
				Vector3.UP, 0.13, 0.113, 0.014, 10)
	var teeth: int = {"P": 5, "N": 7, "B": 9, "R": 11, "Q": 13, "K": 15}.get(role, 5)
	for k in range(teeth):
		var a := TAU * float(k) / float(teeth)
		_pipe(b, "head", 2, [Vector3(cos(a) * 0.11, 1.64, sin(a) * 0.10),
			Vector3(cos(a) * 0.11, 1.67, sin(a) * 0.10)], [0.012, 0.010], 5)

## Source entry point for the deterministic offline bake.
static func build_parts(skin: String, role: String) -> Node3D:
	var batches: Dictionary = {"_role": role}
	match skin:
		"stone":
			_stone_body(batches)
			_stone_head(batches, role)
			_stone_limbs(batches)
		"forest":
			_forest_body(batches)
			_forest_head(batches, role)
			_forest_limbs(batches)
		"forge":
			_forge_body(batches)
			_forge_head(batches, role)
			_forge_limbs(batches)
		"winter":
			_winter_body(batches)
			_winter_head(batches, role)
			_winter_limbs(batches)
		"clockwork":
			_clockwork_body(batches)
			_clockwork_head(batches, role)
			_clockwork_limbs(batches)
	_rank_details(batches, skin, role)
	match skin:
		"stone": _quarry_details(batches, role)
		"forest": _grove_details(batches, role)
		"forge": _furnace_details(batches, role)
		"winter": _frost_details(batches, role)
		"clockwork": _escapement_details(batches, role)
	var root := Node3D.new()
	root.name = "SculptedGuardian"
	for group: String in batches:
		if group == "_role":
			continue
		var mesh := ArrayMesh.new()
		var channels: Dictionary = batches[group]
		for ink: int in range(4):
			if not channels.has(ink):
				continue
			var tool: SurfaceTool = channels[ink]
			tool.index()
			tool.commit(mesh)
			mesh.surface_set_name(mesh.get_surface_count() - 1, str(ink))
		var part := MeshInstance3D.new()
		part.name = group
		part.mesh = mesh
		if group == "body__inset":
			part.position = INSET - Vector3(JOINTS["body"])
		root.add_child(part)
		part.owner = root
	return root
