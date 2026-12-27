extends RefCounted
## Film-only sculptures for the reef, celestial, porcelain, jade and aurora worlds.
## Geometry is authored in rig coordinates, baked into six joint meshes per figure.
## The bake is deterministic. +Z is the face, Y is up. Nothing here owns game state.

const JOINTS := {
	"body": Vector3.ZERO, "head": Vector3(0, 1.40, 0),
	"left": Vector3(-0.33, 1.23, 0), "right": Vector3(0.33, 1.23, 0),
	"fin_l": Vector3(-0.20, 1.23, -0.17), "fin_r": Vector3(0.20, 1.23, -0.17),
	"mechanism": Vector3(0, 1.69, -0.055),
}
const SKINS := ["coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
## Base, body, edge, core. Inlays remain separate surfaces in the bake.
const PALETTE := {
	"coral": ["#493b50", "#c77977", "#edb68d", "#65d9c0"],
	"astral": ["#29284b", "#7663ac", "#d2b778", "#83bbff"],
	"porcelain": ["#40546a", "#e4d7bf", "#a97944", "#75b9dd"],
	"jade": ["#203d36", "#539378", "#d1bc77", "#70e1ac"],
	"aurora": ["#30475e", "#669bb0", "#c3c0ec", "#84f2cf"],
}
const CACHE_PATH := "res://cinematics/sculpted_b/%s_%s.scn"
static var _inks: Dictionary = {}
static var _bead: Mesh

static func has_model(skin: String, role: String) -> bool:
	return SKINS.has(skin) and ROLES.has(role.to_upper()) and ResourceLoader.exists(
		CACHE_PATH % [skin, role.to_lower()])

## The rig articulates the sculpted fins and head. Additional mechanisms are
## sampled in local space, with absolute poses for seeking and skipping.
static func sample(form: Node3D, skin: String, opened: float, action: float, progress: float) -> void:
	var mobile := form.get_node_or_null("Rig/head/SculptureMechanism") as Node3D
	if mobile == null:
		return
	var speed: float = {"coral": 0.6, "astral": 2.4, "porcelain": 0.8, "jade": 1.1, "aurora": 1.6}.get(skin, 1.0)
	var phase := progress * TAU * speed
	mobile.rotation = Vector3(sin(phase) * 0.08, phase, cos(phase) * 0.11) * clampf(opened, 0.0, 1.0)
	mobile.rotation.z += clampf(action, 0.0, 1.0) * 0.13

## The original pivots are preserved for the existing animation sampler.
static func attach(form: Node3D, skin: String, role: String, light_side: bool) -> void:
	var key := role.to_upper()
	if not SKINS.has(skin) or not ROLES.has(key):
		return
	var rig := form.get_node_or_null("Rig") as Node3D
	if rig == null:
		return
	var path := CACHE_PATH % [skin, key.to_lower()]
	var packed: PackedScene
	if ResourceLoader.exists(path):
		packed = load(path) as PackedScene
	var source: Node3D = packed.instantiate() as Node3D if packed != null else build(skin, key)
	if source == null:
		return
	var inks := _materials(skin, light_side)
	for joint: String in JOINTS:
		var pivot := rig.get_node_or_null(joint) as Node3D
		var baked := source.get_node_or_null(joint) as MeshInstance3D
		if joint == "mechanism":
			pivot = rig.get_node_or_null("head") as Node3D
		if pivot == null or baked == null or baked.mesh == null:
			continue
		if joint != "mechanism":
			for old: Node in pivot.get_children():
				if old is MeshInstance3D:
					(old as MeshInstance3D).visible = false
		var part := MeshInstance3D.new()
		part.name = "SculptureMechanism" if joint == "mechanism" else "CarvedGuardian"
		if joint == "mechanism":
			part.position = _warp(Vector3(JOINTS["mechanism"]), key) - Vector3(JOINTS["head"])
		part.mesh = baked.mesh
		for i in range(mini(4, part.mesh.get_surface_count())):
			part.set_surface_override_material(i, inks[i] as Material)
		pivot.add_child(part)
	source.free()

static func _materials(skin: String, light_side: bool) -> Array:
	var key := skin + ("_light" if light_side else "_dark")
	if _inks.has(key):
		return _inks[key]
	var result: Array = []
	for i in range(4):
		var material := StandardMaterial3D.new()
		var color := Color(String(PALETTE[skin][i]))
		if i in [0, 1]:
			color = color.lerp(Color("#f1dfbf") if light_side else Color("#202636"),
				0.13 if light_side else (0.56 if i == 0 else 0.46))
		material.albedo_color = color
		material.roughness = [0.61, 0.37, 0.24, 0.30][i]
		material.metallic = [0.14, 0.26, 0.73, 0.18][i]
		if skin in ["coral", "jade"] and i < 2:
			material.roughness = 0.57 if skin == "coral" else 0.30
			material.metallic = 0.08
		if skin in ["porcelain", "aurora"] and i == 1:
			material.roughness = 0.22
		var texture_path := "res://cinematics/surfaces/%s_normal.png" % skin
		if i in [0, 1] and ResourceLoader.exists(texture_path):
			material.normal_enabled = true
			material.normal_texture = load(texture_path) as Texture2D
			material.normal_scale = 0.13 if skin == "porcelain" else 0.19
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 3.2
		if i == 3:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 0.75
		result.append(material)
	_inks[key] = result
	return result

## Used by the local bake tool and as a development fallback when a bake is absent.
static func build(skin: String, role: String) -> Node3D:
	var batches: Dictionary = {}
	match skin:
		"coral": _coral(batches, role)
		"astral": _astral(batches, role)
		"porcelain": _porcelain(batches, role)
		"jade": _jade(batches, role)
		"aurora": _aurora(batches, role)
	_role_relief(batches, skin, role)
	_heritage_relief(batches, skin, role)
	_mechanism(batches, skin, role)
	var root := Node3D.new()
	root.name = "%s_%s" % [skin, role]
	for joint: String in JOINTS:
		var by_ink: Dictionary = batches.get(joint, {})
		var combined := ArrayMesh.new()
		for ink in range(4):
			var tool: SurfaceTool = by_ink.get(ink) as SurfaceTool
			if tool == null:
				# Retain a uniform material index with a small inset in the joint.
				tool = SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.append_from(_unit_bead(), 0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.006), Vector3.ZERO))
			tool.index()
			var mesh := tool.commit()
			if mesh != null and mesh.get_surface_count() > 0:
				var arrays := mesh.surface_get_arrays(0)
				if joint != "mechanism":
					arrays = _warp_arrays(arrays, Vector3(JOINTS[joint]), role)
				combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				combined.surface_set_name(ink, ["Substrate", "Carving", "Inlay", "Core"][ink])
		var node := MeshInstance3D.new()
		node.name = joint
		node.mesh = combined
		root.add_child(node)
		node.owner = root
	return root

static func _unit_bead() -> Mesh:
	if _bead == null:
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 12
		ball.rings = 6
		_bead = ball
	return _bead

static func _batch(b: Dictionary, joint: String, ink: int) -> SurfaceTool:
	if not b.has(joint):
		b[joint] = {}
	var group: Dictionary = b[joint]
	if not group.has(ink):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		group[ink] = tool
	return group[ink] as SurfaceTool

static func _bead_at(b: Dictionary, joint: String, ink: int, p: Vector3, size: Vector3) -> void:
	var transform := Transform3D(Basis.IDENTITY.scaled(size), p - Vector3(JOINTS[joint]))
	_batch(b, joint, ink).append_from(_unit_bead(), 0, transform)

## A swept, tapered section, with a transported frame along a Catmull-Rom curve.
## Longitudinal fluting creates real highlights on the broad carved surfaces.
static func _sweep(b: Dictionary, joint: String, ink: int, points: Array, radii: Array,
		sides := 10, subdivisions := 3, faceted := false, flute := 0.0, lobes := 0, twist := 0.0) -> void:
	if points.size() < 2 or radii.size() != points.size():
		return
	var p: Array[Vector3] = []
	var r: Array[Vector2] = []
	for i in range(points.size() - 1):
		var a: Vector3 = points[maxi(i - 1, 0)]
		var c: Vector3 = points[i]
		var d: Vector3 = points[i + 1]
		var e: Vector3 = points[mini(i + 2, points.size() - 1)]
		for j in range(subdivisions):
			var t := float(j) / float(subdivisions)
			p.append(c.cubic_interpolate(d, a, e, t))
			r.append(Vector2(radii[i]).lerp(Vector2(radii[i + 1]), t))
	p.append(points[-1])
	r.append(radii[-1])
	var rows: Array = []
	var u := Vector3.ZERO
	for i in range(p.size()):
		var tangent := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		if tangent.length_squared() < 0.1:
			tangent = Vector3.UP
		if i == 0:
			var reference := Vector3.BACK if absf(tangent.dot(Vector3.BACK)) < 0.92 else Vector3.UP
			u = tangent.cross(reference).normalized()
		else:
			u = (u - tangent * u.dot(tangent)).normalized()
		if u.length_squared() < 0.1:
			u = tangent.cross(Vector3.RIGHT if absf(tangent.x) < 0.9 else Vector3.UP).normalized()
		var v := u.cross(tangent).normalized()
		var row: Array[Vector3] = []
		var phase := float(i) / float(p.size() - 1)
		for j in range(sides):
			var angle := TAU * float(j) / float(sides) + twist * phase
			var ridge := 1.0 + flute * cos(float(lobes) * angle + phase * 0.6)
			row.append(p[i] + u * cos(angle) * r[i].x * ridge + v * sin(angle) * r[i].y * ridge)
		rows.append(row)
	var normals: Array = []
	for i in range(rows.size()):
		var nr: Array[Vector3] = []
		for j in range(sides):
			var longitudinal: Vector3 = rows[mini(i + 1, rows.size() - 1)][j] - rows[maxi(i - 1, 0)][j]
			var circumferential: Vector3 = rows[i][(j + 1) % sides] - rows[i][(j + sides - 1) % sides]
			nr.append(longitudinal.cross(circumferential).normalized())
		normals.append(nr)
	var tool := _batch(b, joint, ink)
	var origin: Vector3 = JOINTS[joint]
	for i in range(rows.size() - 1):
		for j in range(sides):
			var k := (j + 1) % sides
			for tri: Array in [[[i,j], [i,k], [i+1,j]], [[i,k], [i+1,k], [i+1,j]]]:
				var a: Vector3 = rows[tri[0][0]][tri[0][1]]
				var c: Vector3 = rows[tri[1][0]][tri[1][1]]
				var d: Vector3 = rows[tri[2][0]][tri[2][1]]
				var face := -(c - a).cross(d - a).normalized()
				for ij: Array in tri:
					var n: Vector3 = face if faceted else normals[ij[0]][ij[1]]
					tool.set_normal(n)
					tool.add_vertex(Vector3(rows[ij[0]][ij[1]]) - origin)
	for end in [0, rows.size() - 1]:
		var normal: Vector3 = (p[0] - p[1]).normalized() if end == 0 else (p[-1] - p[-2]).normalized()
		for j in range(sides):
			var k := (j + 1) % sides
			var cap: Array = [p[end], rows[end][k], rows[end][j]] if end == 0 else [p[end], rows[end][j], rows[end][k]]
			for vertex: Vector3 in cap:
				tool.set_normal(normal)
				tool.add_vertex(vertex - origin)

static func _wire(b: Dictionary, joint: String, ink: int, points: Array, radius: float, sides := 7) -> void:
	var radii: Array = []
	for _p: Vector3 in points:
		radii.append(Vector2.ONE * radius)
	_sweep(b, joint, ink, points, radii, sides, 2)

## Elliptical open or complete ring. The plane vectors set its shape and direction.
static func _orbit(b: Dictionary, joint: String, ink: int, center: Vector3, x: Vector3,
		y: Vector3, radius: float, start := 0.0, span := TAU) -> void:
	var points: Array = []
	for i in range(25):
		var a := start + span * float(i) / 24.0
		points.append(center + x * cos(a) + y * sin(a))
	_wire(b, joint, ink, points, radius, 6)

## The six ranks have different weight distributions and posture. This bend is
## continuous across joint boundaries in the rest pose. Normals are transformed
## with the inverse transpose of the local deformation Jacobian during baking.
static func _warp(p: Vector3, role: String) -> Vector3:
	var q := p
	var h := clampf(p.y / 1.26, 0.0, 1.0)
	var mid := sin(PI*h)
	var top := smoothstep(0.75, 1.32, p.y)
	var outboard := smoothstep(0.27, 0.69, absf(p.x)) * smoothstep(0.60, 1.18, p.y)
	match role:
		"P":
			q.x *= 1.0 + 0.19*cos(PI*h) - 0.15*outboard
			q.z *= 1.0 + 0.10*cos(PI*h) - 0.08*outboard
			q.y -= 0.08*outboard
		"N":
			q.x *= 0.91 - 0.12*mid
			q.z += 0.19*top + 0.06*mid + signf(p.x)*0.20*outboard
			q.y -= signf(p.x)*0.055*outboard
		"B":
			q.x *= 0.84 - 0.10*mid - 0.12*outboard
			q.z = p.z*0.90 + 0.025*top - 0.13*outboard
			q.y += 0.15*outboard
		"R":
			q.x *= 1.17 + 0.12*mid + 0.22*outboard
			q.z *= 1.12 + 0.13*outboard
			q.y += 0.04*outboard
		"Q":
			q.x *= 0.91 + 0.26*h*h*h + 0.35*outboard
			q.y += 0.14*outboard
			q.z += 0.08*mid - 0.09*outboard
		"K":
			q.x *= 1.08 + 0.23*mid + 0.12*outboard
			q.z *= 1.18 + 0.16*outboard
			q.y -= 0.045*outboard
	return q

static func _warp_arrays(arrays: Array, origin: Vector3, role: String) -> Array:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var changed := PackedVector3Array()
	var changed_normals := PackedVector3Array()
	changed.resize(vertices.size())
	changed_normals.resize(normals.size())
	const EPS := 0.0005
	for i in range(vertices.size()):
		var p := vertices[i] + origin
		var x := (_warp(p + Vector3.RIGHT*EPS, role) - _warp(p - Vector3.RIGHT*EPS, role)) / (2.0*EPS)
		var y := (_warp(p + Vector3.UP*EPS, role) - _warp(p - Vector3.UP*EPS, role)) / (2.0*EPS)
		var z := (_warp(p + Vector3.BACK*EPS, role) - _warp(p - Vector3.BACK*EPS, role)) / (2.0*EPS)
		var jacobian := Basis(x, y, z)
		changed[i] = _warp(p, role) - origin
		changed_normals[i] = (jacobian.inverse().transposed() * normals[i]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = changed
	arrays[Mesh.ARRAY_NORMAL] = changed_normals
	return arrays

## The reef is grown in successive calcareous chambers. The raised flutes and
## coiled siphons are geometry, not painted lines.
static func _coral(b: Dictionary, role: String) -> void:
	_sweep(b, "body", 0, [Vector3(0,0.015,0), Vector3(0,0.07,0), Vector3(0,0.18,0), Vector3(0,0.24,0)],
		[Vector2(0.39,0.32), Vector2(0.46,0.37), Vector2(0.39,0.32), Vector2(0.27,0.25)], 32, 3, false, 0.06, 16)
	_sweep(b, "body", 1, [Vector3(0,0.16,0), Vector3(0.025,0.43,0), Vector3(-0.02,0.71,0.015), Vector3(0,0.98,0), Vector3(0,1.24,0)],
		[Vector2(0.30,0.25), Vector2(0.34,0.28), Vector2(0.25,0.23), Vector2(0.34,0.25), Vector2(0.19,0.17)], 36, 3, false, 0.12, 12, 0.9)
	for i in range(3):
		var y := 0.24 + 0.10 * float(i)
		_orbit(b, "body", 2, Vector3(0,y,0), Vector3(0.33,0,0), Vector3(0,0,0.27), 0.012)
	# A nacreous eye set inside a real six-lobed shell rosette.
	_bead_at(b, "body", 0, Vector3(0,0.89,0.235), Vector3(0.27,0.31,0.08))
	_bead_at(b, "body", 3, Vector3(0,0.89,0.278), Vector3(0.15,0.19,0.10))
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var d := Vector3(cos(a), sin(a), 0)
		_sweep(b, "body", 2, [Vector3(0,0.89,0.27) + d*0.10, Vector3(0,0.89,0.29) + d*0.17, Vector3(0,0.89,0.26) + d*0.21],
			[Vector2(0.018,0.014), Vector2(0.032,0.020), Vector2(0.005,0.005)], 8, 2)
	for side: int in [-1, 1]:
		var joint := "left" if side < 0 else "right"
		var s := float(side)
		# Paired fan-shaped coral branches, with inset terminal pearls.
		_sweep(b, joint, 0, [Vector3(s*0.28,1.23,0), Vector3(s*0.43,1.06,0.03), Vector3(s*0.50,0.89,0.09)],
			[Vector2(0.14,0.12), Vector2(0.15,0.12), Vector2(0.09,0.09)], 14, 3)
		for i in range(3):
			var end := Vector3(s*(0.47+0.12*float(i)), 0.75+0.07*float(i), 0.10-0.09*float(i))
			_sweep(b, joint, 1, [Vector3(s*0.43,1.05,0.03), Vector3(s*(0.44+0.08*float(i)),0.91,0.06), end],
				[Vector2(0.06,0.06), Vector2(0.055,0.055), Vector2(0.075,0.075)], 10, 3)
			_bead_at(b, joint, 3, end, Vector3.ONE*0.053)
		var fin := "fin_l" if side < 0 else "fin_r"
		for i in range(4):
			_sweep(b, fin, 1 if i%2 == 0 else 2,
				[Vector3(s*0.18,1.21,-0.17), Vector3(s*(0.39+0.07*float(i)),1.26+0.07*float(i),-0.31), Vector3(s*(0.52+0.10*float(i)),1.37+0.11*float(i),-0.38)],
				[Vector2(0.04,0.04), Vector2(0.065,0.035), Vector2(0.006,0.006)], 8, 3)
	# Six distinct crowns grow from the same natural tissue.
	_sweep(b, "head", 1, [Vector3(0,1.19,0), Vector3(0,1.40,0), Vector3(0,1.59,0.015)],
		[Vector2(0.14,0.14), Vector2(0.23,0.20), Vector2(0.13,0.14)], 30, 3, false, 0.11, 10)
	match role:
		"P":
			_bead_at(b, "head", 3, Vector3(0,1.61,0), Vector3(0.19,0.21,0.19))
			for i in range(5):
				var a := TAU*float(i)/5.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "head", 2, [Vector3(0,1.48,0)+d*0.12, Vector3(0,1.61,0)+d*0.24, Vector3(0,1.68,0)+d*0.19],
					[Vector2(0.035,0.035),Vector2(0.044,0.044),Vector2(0.008,0.008)], 8, 3)
		"N":
			# Seahorse-shaped snout and curled dorsal crest.
			_sweep(b, "head", 1, [Vector3(0,1.46,0),Vector3(0,1.64,0.09),Vector3(0,1.57,0.28),Vector3(0,1.48,0.39)],
				[Vector2(0.17,0.16),Vector2(0.18,0.16),Vector2(0.10,0.10),Vector2(0.075,0.07)], 20, 4, false, 0.07, 8)
			_wire(b, "head", 2, [Vector3(0,1.50,-0.14),Vector3(0,1.77,-0.16),Vector3(0,1.83,-0.28),Vector3(0,1.74,-0.32)], 0.035)
		"B":
			_sweep(b, "head", 1, [Vector3(0,1.40,0),Vector3(-0.025,1.68,0),Vector3(0,1.92,-0.04)],
				[Vector2(0.18,0.15),Vector2(0.15,0.16),Vector2(0.015,0.02)], 24, 4, false, 0.15, 8, 1.0)
			_wire(b, "head", 2, [Vector3(-0.13,1.52,0.10),Vector3(0.04,1.70,0.15),Vector3(0,1.90,0)], 0.022)
		"R":
			for x: float in [-0.16, 0.0, 0.16]:
				_sweep(b, "head", 1, [Vector3(x,1.48,0),Vector3(x*1.25,1.70,0),Vector3(x*1.3,1.78,0)],
					[Vector2(0.075,0.075),Vector2(0.075,0.075),Vector2(0.10,0.10)], 12, 3)
			_orbit(b, "head", 2, Vector3(0,1.68,0), Vector3(0.25,0,0), Vector3(0,0,0.11), 0.016)
		"Q":
			for i in range(7):
				var a := TAU*float(i)/7.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "head", 1, [Vector3(0,1.48,0)+d*0.12, Vector3(0,1.71,0)+d*0.25, Vector3(0,1.83+0.04*cos(a*3.0),0)+d*0.33],
					[Vector2(0.053,0.053),Vector2(0.05,0.05),Vector2(0.023,0.023)], 10, 3)
			_bead_at(b, "head", 3, Vector3(0,1.71,0), Vector3.ONE*0.16)
		"K":
			_sweep(b, "head", 0, [Vector3(0,1.43,0),Vector3(0,1.58,0.08),Vector3(0,1.54,0.23)],
				[Vector2(0.19,0.15),Vector2(0.21,0.16),Vector2(0.12,0.07)], 18, 3, false, 0.08, 6)
			for s: float in [-1.0, 0.0, 1.0]:
				_sweep(b, "head", 2, [Vector3(s*0.12,1.54,-0.04),Vector3(s*0.23,1.76,-0.10),Vector3(s*0.24,1.93-absf(s)*0.07,-0.04)],
					[Vector2(0.06,0.06),Vector2(0.051,0.051),Vector2(0.009,0.009)], 10, 3)
	for x: float in [-0.105, 0.105]:
		_bead_at(b, "head", 0, Vector3(x,1.46,0.167), Vector3(0.085,0.085,0.052))
		_bead_at(b, "head", 3, Vector3(x,1.46,0.19), Vector3(0.046,0.046,0.035))

## An armillary sculpture suspended around a many-sided star. Its open rings
## and split pylons are intentionally different from the closed organic forms.
static func _astral_star(b: Dictionary, joint: String, center: Vector3, radius: float, rays: int) -> void:
	_bead_at(b, joint, 3, center, Vector3.ONE * radius * 0.53)
	for i in range(rays):
		var a := TAU*float(i)/float(rays) + PI*0.5
		var d := Vector3(cos(a),sin(a),0)
		var length_factor := 1.0 if i%2 == 0 else 0.67
		_sweep(b, joint, 2, [center+d*radius*0.15, center+d*radius*0.48, center+d*radius*length_factor],
			[Vector2.ONE*radius*0.11, Vector2.ONE*radius*0.16, Vector2.ONE*radius*0.007], 5, 1, true)

static func _astral(b: Dictionary, role: String) -> void:
	_sweep(b, "body", 0, [Vector3(0,0.02,0),Vector3(0,0.06,0),Vector3(0,0.13,0),Vector3(0,0.20,0)],
		[Vector2(0.40,0.33),Vector2(0.45,0.37),Vector2(0.43,0.36),Vector2(0.27,0.23)], 12, 1, true)
	_orbit(b, "body", 2, Vector3(0,0.115,0), Vector3(0.423,0,0), Vector3(0,0,0.354), 0.014)
	# Four swept pylons leave windows through the torso.
	for i in range(4):
		var a := TAU*(float(i)+0.125)/4.0
		var d := Vector3(cos(a),0,sin(a))
		_sweep(b, "body", 1, [Vector3(0,0.15,0)+d*0.27,Vector3(0,0.43,0)+d*0.33,
			Vector3(0,0.86,0)+d*0.24,Vector3(0,1.22,0)+d*0.14],
			[Vector2(0.052,0.045),Vector2(0.055,0.05),Vector2(0.042,0.04),Vector2(0.068,0.06)], 6, 2, true)
	# The faceted central axis catches moving highlights as the body turns.
	_sweep(b, "body", 3, [Vector3(0,0.26,0),Vector3(0,0.54,0),Vector3(0,0.88,0),Vector3(0,1.22,0)],
		[Vector2.ONE*0.025,Vector2(0.145,0.145),Vector2(0.11,0.11),Vector2.ONE*0.015], 6, 1, true, 0, 0, 0.45)
	for i in range(2):
		var y := 0.40 + float(i)*0.54
		_orbit(b, "body", 2, Vector3(0,y,0), Vector3(0.31,0.06,0), Vector3(0,0.02,0.27), 0.018)
	for side: int in [-1, 1]:
		var s := float(side)
		var joint := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_sweep(b, joint, 1, [Vector3(s*0.28,1.22,0),Vector3(s*0.45,1.09,0),Vector3(s*0.49,0.87,0.02)],
			[Vector2.ONE*0.11,Vector2(0.105,0.09),Vector2(0.062,0.062)], 8, 2, true)
		_orbit(b, joint, 2, Vector3(s*0.48,0.91,0.03), Vector3(0.10,0,0), Vector3(0,0.10,0), 0.013)
		_bead_at(b, joint, 3, Vector3(s*0.48,0.91,0.03), Vector3.ONE*0.085)
		# Split elliptical wings, modeled as open orbital arcs.
		_orbit(b, fin, 2, Vector3(s*0.32,1.40,-0.24), Vector3(s*0.25,0.06,-0.10), Vector3(0,0.28,0.04), 0.026, -0.5, PI*1.56)
		_sweep(b, fin, 1, [Vector3(s*0.19,1.23,-0.16),Vector3(s*0.37,1.42,-0.27),Vector3(s*0.56,1.61,-0.35)],
			[Vector2.ONE*0.056,Vector2(0.038,0.025),Vector2.ONE*0.006], 5, 2, true)
	_sweep(b, "head", 1, [Vector3(0,1.18,0),Vector3(0,1.42,0),Vector3(0,1.62,0)],
		[Vector2.ONE*0.085,Vector2(0.22,0.18),Vector2.ONE*0.07], 8, 1, true)
	# Every office in the constellation has a different celestial instrument.
	match role:
		"P":
			_orbit(b, "head", 2, Vector3(0,1.62,0), Vector3(0.17,0,0), Vector3(0,0.10,0.03), 0.016)
			_astral_star(b, "head", Vector3(0,1.71,0.025), 0.10, 4)
		"N":
			_sweep(b, "head", 1, [Vector3(0,1.49,0),Vector3(0,1.67,0.11),Vector3(0,1.61,0.30),Vector3(0,1.55,0.38)],
				[Vector2.ONE*0.12,Vector2(0.14,0.12),Vector2(0.09,0.085),Vector2.ONE*0.028], 7, 2, true)
			_orbit(b, "head", 2, Vector3(0,1.62,-0.09), Vector3(0.18,0,0), Vector3(0,0.18,-0.12), 0.018, 0.2, PI*1.55)
		"B":
			_sweep(b, "head", 3, [Vector3(0,1.53,0),Vector3(0,1.77,0),Vector3(0,2.00,0)],
				[Vector2.ONE*0.07,Vector2(0.105,0.08),Vector2.ONE*0.005], 6, 1, true)
			_orbit(b, "head", 2, Vector3(0,1.69,0), Vector3(0.19,0,0), Vector3(0,0.09,0.08), 0.015)
		"R":
			for x: float in [-0.15, 0.15]:
				_sweep(b, "head", 1, [Vector3(x,1.48,0),Vector3(x,1.70,0),Vector3(x,1.77,0)],
					[Vector2.ONE*0.047,Vector2.ONE*0.061,Vector2.ONE*0.075], 6, 1, true)
			_orbit(b, "head", 2, Vector3(0,1.68,0), Vector3(0.23,0,0), Vector3(0,0,0.13), 0.019)
		"Q":
			_orbit(b, "head", 2, Vector3(0,1.73,0), Vector3(0.28,0,0), Vector3(0,0.24,0.05), 0.018)
			_orbit(b, "head", 2, Vector3(0,1.73,0), Vector3(0.23,0.08,0.10), Vector3(0,0.18,-0.13), 0.012)
			_astral_star(b, "head", Vector3(0,1.74,0.05), 0.15, 8)
		"K":
			_orbit(b, "head", 2, Vector3(0,1.67,0), Vector3(0.26,0,0), Vector3(0,0.08,0.15), 0.022)
			_astral_star(b, "head", Vector3(0,1.83,0), 0.17, 6)
	for x: float in [-0.10, 0.10]:
		_bead_at(b, "head", 3, Vector3(x,1.44,0.155), Vector3(0.058,0.047,0.032))

## The porcelain guardian is a thrown vessel with a crane neck and separately
## modelled layered flight feathers. The gilding follows each feather shaft.
static func _porcelain_feather(b: Dictionary, joint: String, root: Vector3, tip: Vector3, width: float) -> void:
	var delta := tip - root
	var shoulder := root + delta*0.42 + Vector3(0,0.06,0.02)
	var neck := root + delta*0.78 + Vector3(0,0.04,0.015)
	_sweep(b, joint, 1, [root, shoulder, neck, tip],
		[Vector2(0.018,0.014),Vector2(width,0.031),Vector2(width*0.61,0.021),Vector2(0.005,0.005)],
		12, 3, false, 0.045, 3)
	_wire(b, joint, 2, [root+Vector3(0,0,0.02),shoulder+Vector3(0,0,0.032),
		neck+Vector3(0,0,0.021),tip], 0.009, 6)

static func _porcelain(b: Dictionary, role: String) -> void:
	_sweep(b, "body", 1, [Vector3(0,0.02,0),Vector3(0,0.07,0),Vector3(0,0.17,0),
		Vector3(0,0.37,0),Vector3(0,0.65,0),Vector3(0,0.91,0),Vector3(0,1.11,0),Vector3(0,1.23,0)],
		[Vector2(0.34,0.30),Vector2(0.40,0.34),Vector2(0.38,0.32),Vector2(0.29,0.25),
		Vector2(0.32,0.26),Vector2(0.33,0.25),Vector2(0.19,0.16),Vector2(0.12,0.12)],
		64, 3, false, 0.07, 16, 0.18)
	for band: Vector2 in [Vector2(0.08,0.39), Vector2(0.18,0.37), Vector2(0.42,0.30), Vector2(1.11,0.19)]:
		_orbit(b, "body", 2, Vector3(0,band.x,0), Vector3(band.y,0,0), Vector3(0,0,band.y*0.84), 0.014)
	# Underglaze lotus petals stand proud of the curved vessel wall.
	for i in range(10):
		var a := TAU*float(i)/10.0
		var d := Vector3(cos(a),0,sin(a))
		_sweep(b, "body", 2, [Vector3(0,0.48,0)+d*0.27,Vector3(0,0.66,0)+d*0.32,
			Vector3(0,0.84,0)+d*0.30], [Vector2.ONE*0.012,Vector2(0.039,0.018),Vector2.ONE*0.004], 8, 3)
	_bead_at(b, "body", 3, Vector3(0,0.91,0.22), Vector3(0.08,0.11,0.05))
	for side: int in [-1, 1]:
		var s := float(side)
		var joint := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_sweep(b, joint, 1, [Vector3(s*0.28,1.23,0),Vector3(s*0.43,1.05,0.02),Vector3(s*0.49,0.89,0.10)],
			[Vector2(0.105,0.095),Vector2(0.105,0.08),Vector2(0.05,0.05)], 18, 3)
		_orbit(b, joint, 2, Vector3(s*0.47,0.93,0.08), Vector3(0.075,0,0), Vector3(0,0.075,0), 0.012)
		for i in range(5):
			var f := float(i)
			_porcelain_feather(b, fin, Vector3(s*0.17,1.20,-0.17),
				Vector3(s*(0.39+0.068*f),1.27+0.11*f,-0.36-0.045*f), 0.063-0.003*f)
	# A long arched neck continues into a tapered, gilded beak.
	_sweep(b, "head", 1, [Vector3(0,1.15,0),Vector3(0,1.41,-0.05),Vector3(0,1.63,0.02),
		Vector3(0,1.70,0.19),Vector3(0,1.65,0.31)],
		[Vector2(0.11,0.10),Vector2(0.092,0.10),Vector2(0.13,0.13),Vector2(0.15,0.12),Vector2(0.09,0.08)],
		24, 4, false, 0.03, 6)
	_sweep(b, "head", 2, [Vector3(0,1.66,0.27),Vector3(0,1.64,0.41),Vector3(0,1.60,0.52)],
		[Vector2(0.085,0.065),Vector2(0.056,0.043),Vector2.ONE*0.005], 6, 2, true)
	for x: float in [-0.105, 0.105]:
		_bead_at(b, "head", 0, Vector3(x,1.70,0.25), Vector3(0.052,0.065,0.06))
		_bead_at(b, "head", 3, Vector3(x*1.12,1.70,0.26), Vector3(0.032,0.037,0.039))
	match role:
		"P":
			for i in range(3):
				_porcelain_feather(b, "head", Vector3(0,1.67,-0.01), Vector3((float(i)-1.0)*0.07,1.84,-0.09), 0.044)
		"N":
			_sweep(b, "head", 1, [Vector3(0,1.65,0),Vector3(0,1.82,-0.06),Vector3(0,1.91,-0.23)],
				[Vector2.ONE*0.075,Vector2(0.095,0.06),Vector2.ONE*0.006], 14, 4)
			_wire(b, "head", 2, [Vector3(0,1.70,-0.04),Vector3(0,1.83,-0.10),Vector3(0,1.91,-0.23)], 0.012)
		"B":
			for s: float in [-1.0, 1.0]:
				_porcelain_feather(b, "head", Vector3(s*0.04,1.67,-0.04),Vector3(s*0.09,2.01,-0.14),0.065)
		"R":
			for x: float in [-0.11, 0.0, 0.11]:
				_sweep(b, "head", 1, [Vector3(x*0.65,1.69,-0.04),Vector3(x,1.83,-0.09),Vector3(x,1.86,-0.08)],
					[Vector2.ONE*0.035,Vector2.ONE*0.043,Vector2.ONE*0.034], 12, 3)
				_orbit(b, "head", 2, Vector3(x,1.85,-0.08), Vector3(0.04,0,0), Vector3(0,0,0.04), 0.009)
		"Q":
			for i in range(5):
				var t := (float(i)-2.0)/2.0
				_porcelain_feather(b, "head", Vector3(0,1.67,-0.04),Vector3(t*0.25,1.96-absf(t)*0.12,-0.15-absf(t)*0.08),0.055)
		"K":
			for s: float in [-1.0, 1.0]:
				_sweep(b, "head", 2, [Vector3(s*0.07,1.70,-0.04),Vector3(s*0.15,1.86,-0.10),Vector3(s*0.20,1.96,-0.23)],
					[Vector2.ONE*0.038,Vector2(0.049,0.027),Vector2.ONE*0.005], 10, 4)

## A carved jade guardian. Angular shoulders and stepped tablet relief retain
## the weight of the stone. The cloud curls sit above the recessed lattice.
static func _jade_cloud(b: Dictionary, joint: String, center: Vector3, sign_x: float, scale_by: float) -> void:
	var points: Array = []
	for i in range(13):
		var t := float(i)/12.0
		var angle := -PI*0.3 + t*PI*2.15
		var radius := scale_by*(1.0 - t*0.76)
		points.append(center + Vector3(sign_x*cos(angle)*radius, sin(angle)*radius, 0.008*t))
	_wire(b, joint, 2, points, 0.016*scale_by/0.12, 6)
	_bead_at(b, joint, 3, Vector3(points[-1]), Vector3.ONE*0.027)

static func _jade(b: Dictionary, role: String) -> void:
	_sweep(b, "body", 0, [Vector3(0,0.02,0),Vector3(0,0.06,0),Vector3(0,0.16,0),Vector3(0,0.23,0)],
		[Vector2(0.36,0.30),Vector2(0.44,0.37),Vector2(0.43,0.35),Vector2(0.34,0.29)], 8, 1, true)
	_sweep(b, "body", 1, [Vector3(0,0.17,0),Vector3(0,0.39,0),Vector3(0,0.64,0),Vector3(0,0.91,0),Vector3(0,1.14,0),Vector3(0,1.25,0)],
		[Vector2(0.31,0.26),Vector2(0.27,0.24),Vector2(0.31,0.26),Vector2(0.40,0.29),Vector2(0.34,0.26),Vector2(0.18,0.17)],
		8, 1, true, 0.0, 0, PI/16.0)
	# Cut stepped edge lines and interlocked lozenges on the breastplate.
	for y: float in [0.09,0.18]:
		_orbit(b, "body", 2, Vector3(0,y,0), Vector3(0.39,0,0), Vector3(0,0,0.32), 0.015)
	_sweep(b, "body", 0, [Vector3(0,0.45,0.20),Vector3(0,0.66,0.26),Vector3(0,0.97,0.25),Vector3(0,1.11,0.18)],
		[Vector2(0.10,0.035),Vector2(0.19,0.035),Vector2(0.17,0.035),Vector2(0.07,0.025)], 4, 1, true)
	for row in range(3):
		var y := 0.61 + 0.135*float(row)
		for col in range(2):
			var x := (float(col)-0.5)*0.14
			_wire(b, "body", 2, [Vector3(x,y+0.07,0.30),Vector3(x+0.065,y,0.31),
				Vector3(x,y-0.07,0.30),Vector3(x-0.065,y,0.31),Vector3(x,y+0.07,0.30)], 0.011, 5)
	for side: int in [-1, 1]:
		var s := float(side)
		var joint := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_sweep(b, joint, 1, [Vector3(s*0.28,1.24,0),Vector3(s*0.45,1.15,0),Vector3(s*0.52,0.95,0.03),Vector3(s*0.48,0.86,0.06)],
			[Vector2(0.12,0.10),Vector2(0.16,0.12),Vector2(0.12,0.10),Vector2(0.07,0.07)], 6, 1, true)
		_jade_cloud(b, joint, Vector3(s*0.45,1.09,0.12), s, 0.105)
		# Swept-back carved tabs form the silhouette of a ritual collar.
		for i in range(3):
			var t := float(i)
			_sweep(b, fin, 1, [Vector3(s*0.18,1.21,-0.16),Vector3(s*(0.32+t*0.06),1.31+t*0.10,-0.30),
				Vector3(s*(0.42+t*0.09),1.43+t*0.12,-0.39)],
				[Vector2.ONE*0.06,Vector2(0.08,0.045),Vector2.ONE*0.008], 5, 1, true)
			_wire(b, fin, 2, [Vector3(s*0.23,1.25,-0.11),Vector3(s*(0.34+t*0.06),1.34+t*0.10,-0.24),
				Vector3(s*(0.42+t*0.09),1.43+t*0.12,-0.38)], 0.011, 5)
	# Solid mask, pronounced brows, inset eyes and carved muzzle.
	_sweep(b, "head", 1, [Vector3(0,1.20,0),Vector3(0,1.33,0.025),Vector3(0,1.51,0.02),Vector3(0,1.62,-0.02)],
		[Vector2(0.12,0.12),Vector2(0.19,0.16),Vector2(0.23,0.17),Vector2(0.16,0.13)], 8, 1, true)
	for side: int in [-1, 1]:
		var s := float(side)
		_bead_at(b, "head", 0, Vector3(s*0.105,1.47,0.17), Vector3(0.105,0.083,0.045))
		_bead_at(b, "head", 3, Vector3(s*0.105,1.47,0.196), Vector3(0.051,0.049,0.026))
		_sweep(b, "head", 2, [Vector3(s*0.02,1.51,0.18),Vector3(s*0.13,1.56,0.17),Vector3(s*0.24,1.58,0.09)],
			[Vector2(0.025,0.025),Vector2(0.043,0.037),Vector2.ONE*0.009], 6, 2, true)
		_jade_cloud(b, "head", Vector3(s*0.16,1.34,0.14), s, 0.07)
	_sweep(b, "head", 1, [Vector3(0,1.43,0.16),Vector3(0,1.38,0.23),Vector3(0,1.34,0.24)],
		[Vector2(0.07,0.05),Vector2(0.09,0.055),Vector2(0.10,0.045)], 6, 1, true)
	match role:
		"P":
			_sweep(b, "head", 2, [Vector3(0,1.56,0),Vector3(0,1.71,0),Vector3(0,1.78,-0.02)],
				[Vector2.ONE*0.075,Vector2.ONE*0.050,Vector2.ONE*0.005], 5, 1, true)
		"N":
			for s: float in [-1.0,1.0]:
				_sweep(b, "head", 1, [Vector3(s*0.12,1.53,0),Vector3(s*0.18,1.74,0.06),Vector3(s*0.13,1.81,0.23)],
					[Vector2.ONE*0.06,Vector2.ONE*0.05,Vector2.ONE*0.008], 6, 2, true)
		"B":
			_sweep(b, "head", 2, [Vector3(0,1.56,-0.02),Vector3(0,1.79,-0.05),Vector3(0,1.98,-0.11)],
				[Vector2(0.12,0.055),Vector2(0.075,0.045),Vector2.ONE*0.005], 4, 1, true)
		"R":
			for x: float in [-0.15,0.0,0.15]:
				_sweep(b, "head", 1, [Vector3(x,1.55,0),Vector3(x,1.71,-0.01),Vector3(x,1.76,-0.03)],
					[Vector2.ONE*0.05,Vector2.ONE*0.057,Vector2.ONE*0.045], 4, 1, true)
		"Q":
			for i in range(5):
				var x := (float(i)-2.0)*0.09
				_sweep(b, "head", 1, [Vector3(x*0.55,1.55,0),Vector3(x,1.79-absf(x)*0.24,-0.03),Vector3(x*1.14,1.88-absf(x)*0.30,-0.05)],
					[Vector2.ONE*0.05,Vector2.ONE*0.046,Vector2.ONE*0.006], 5, 1, true)
		"K":
			for s: float in [-1.0,1.0]:
				_sweep(b, "head", 1, [Vector3(s*0.10,1.55,0),Vector3(s*0.21,1.73,-0.04),Vector3(s*0.22,1.86,-0.10),Vector3(s*0.12,1.89,-0.13)],
					[Vector2.ONE*0.07,Vector2.ONE*0.06,Vector2.ONE*0.04,Vector2.ONE*0.006], 7, 2, true)
			_jade_cloud(b, "head", Vector3(0,1.68,0.12), 1.0, 0.09)

## The aurora guardian is an ice core held by rising, twisting light sheets.
## Broad ribbons are closed elliptical sections with a luminous raised edge.
static func _aurora(b: Dictionary, role: String) -> void:
	_sweep(b, "body", 0, [Vector3(0,0.02,0),Vector3(0,0.06,0),Vector3(0,0.16,0),Vector3(0,0.22,0)],
		[Vector2(0.35,0.30),Vector2(0.43,0.36),Vector2(0.39,0.32),Vector2(0.26,0.24)], 10, 1, true)
	_sweep(b, "body", 3, [Vector3(0,0.16,0),Vector3(0.035,0.48,0),Vector3(-0.02,0.89,0),Vector3(0,1.24,0)],
		[Vector2.ONE*0.04,Vector2(0.17,0.15),Vector2(0.11,0.12),Vector2.ONE*0.03], 7, 1, true, 0, 0, 0.6)
	# Each blade has its own spiral and a fine seam of light along the edge.
	for i in range(5):
		var phase := TAU*float(i)/5.0
		var pts: Array = []
		var seam: Array = []
		var widths: Array = []
		for j in range(6):
			var t := float(j)/5.0
			var a := phase + t*PI*0.78
			var rad := 0.26 + 0.10*sin(t*PI)
			var d := Vector3(cos(a),0,sin(a))
			var center := Vector3(0,0.20+t*1.03,0) + d*rad
			pts.append(center)
			seam.append(center + Vector3(-sin(a),0,cos(a))*0.038*sin(t*PI))
			widths.append(Vector2(0.015+0.065*sin(t*PI),0.012+0.014*sin(t*PI)))
		_sweep(b, "body", 1, pts, widths, 10, 3, false, 0.045, 3, 0.2)
		_wire(b, "body", 3, seam, 0.009, 5)
	for side: int in [-1, 1]:
		var s := float(side)
		var joint := "left" if side < 0 else "right"
		var fin := "fin_l" if side < 0 else "fin_r"
		_sweep(b, joint, 1, [Vector3(s*0.28,1.24,0),Vector3(s*0.46,1.11,0.025),Vector3(s*0.53,0.91,0.10)],
			[Vector2.ONE*0.11,Vector2(0.10,0.08),Vector2(0.035,0.025)], 7, 2, true)
		# Narrow prisms run past the broad light blades like ice splinters.
		_sweep(b, joint, 3, [Vector3(s*0.39,1.14,0.08),Vector3(s*0.51,1.01,0.11),Vector3(s*0.56,0.88,0.12)],
			[Vector2.ONE*0.025,Vector2.ONE*0.048,Vector2.ONE*0.003], 5, 1, true)
		for i in range(3):
			var t := float(i)
			var path := [Vector3(s*0.17,1.21,-0.17),Vector3(s*(0.30+t*0.06),1.37+t*0.06,-0.26),
				Vector3(s*(0.47+t*0.075),1.60+t*0.10,-0.37),Vector3(s*(0.58+t*0.055),1.67+t*0.13,-0.47)]
			_sweep(b, fin, 1, path, [Vector2(0.02,0.02),Vector2(0.065,0.022),Vector2(0.051,0.015),Vector2.ONE*0.003],
				8, 3, false, 0.04, 2)
			_wire(b, fin, 3, path, 0.009, 5)
	_sweep(b, "head", 1, [Vector3(0,1.19,0),Vector3(0,1.41,0),Vector3(0,1.58,-0.02)],
		[Vector2(0.10,0.10),Vector2(0.20,0.17),Vector2(0.13,0.12)], 7, 1, true)
	for x: float in [-0.08, 0.08]:
		_bead_at(b, "head", 3, Vector3(x,1.46,0.157), Vector3(0.07,0.047,0.035))
	match role:
		"P":
			_sweep(b, "head", 3, [Vector3(0,1.50,0),Vector3(0.02,1.69,0),Vector3(0.04,1.80,0)],
				[Vector2.ONE*0.045,Vector2.ONE*0.067,Vector2.ONE*0.004], 5, 1, true)
		"N":
			_sweep(b, "head", 1, [Vector3(0,1.47,0),Vector3(0,1.66,0.09),Vector3(0,1.62,0.28),Vector3(0,1.54,0.37)],
				[Vector2.ONE*0.10,Vector2(0.14,0.12),Vector2(0.07,0.05),Vector2.ONE*0.007], 7, 2, true)
			_wire(b, "head", 3, [Vector3(0,1.55,-0.04),Vector3(0,1.76,-0.14),Vector3(0,1.83,-0.28)], 0.013)
		"B":
			for s: float in [-1.0, 1.0]:
				_sweep(b, "head", 1, [Vector3(s*0.07,1.52,0),Vector3(s*0.09,1.76,-0.02),Vector3(s*0.035,1.98,-0.11)],
					[Vector2(0.045,0.05),Vector2(0.067,0.053),Vector2.ONE*0.003], 6, 1, true)
		"R":
			for x: float in [-0.14, 0.0, 0.14]:
				_sweep(b, "head", 1, [Vector3(x,1.52,0),Vector3(x,1.70,0),Vector3(x+0.02,1.77,-0.03)],
					[Vector2.ONE*0.045,Vector2.ONE*0.063,Vector2.ONE*0.033], 5, 1, true)
		"Q":
			for i in range(5):
				var t := (float(i)-2.0)/2.0
				_sweep(b, "head", 1, [Vector3(t*0.07,1.54,0),Vector3(t*0.19,1.79,-0.02),
					Vector3(t*0.28,1.98-absf(t)*0.16,-0.12)], [Vector2.ONE*0.037,Vector2(0.06,0.04),Vector2.ONE*0.003], 5, 1, true)
		"K":
			_sweep(b, "head", 3, [Vector3(0,1.53,0),Vector3(0,1.79,-0.02),Vector3(0,2.04,-0.06)],
				[Vector2.ONE*0.05,Vector2.ONE*0.105,Vector2.ONE*0.003], 6, 1, true)
			for s: float in [-1.0, 1.0]:
				_wire(b, "head", 2, [Vector3(s*0.10,1.55,-0.03),Vector3(s*0.22,1.72,-0.07),Vector3(s*0.24,1.89,-0.13)], 0.019)

## A small animated accessory on each head gives the large silhouette a second
## scale of motion. All points below are baked around the mechanism's pivot.
static func _mechanism(b: Dictionary, skin: String, role: String) -> void:
	var center: Vector3 = JOINTS["mechanism"]
	match skin:
		"coral":
			for i in range(3):
				var a := TAU*float(i)/3.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "mechanism", 2, [center+d*0.05, center+d*0.13+Vector3.UP*0.04, center+d*0.15+Vector3.UP*0.09],
					[Vector2.ONE*0.012,Vector2.ONE*0.018,Vector2.ONE*0.005], 7, 3)
				_bead_at(b, "mechanism", 3, center+d*0.15+Vector3.UP*0.09, Vector3.ONE*0.033)
		"astral":
			var radius := 0.25 if role in ["Q", "K"] else 0.20
			_orbit(b, "mechanism", 2, center, Vector3(radius,0,0), Vector3(0,radius*0.45,radius*0.66), 0.014)
			_bead_at(b, "mechanism", 3, center+Vector3(radius,0,0), Vector3.ONE*0.049)
		"porcelain":
			for i in range(4):
				var a := TAU*float(i)/4.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "mechanism", 2, [center+d*0.035,center+d*0.10+Vector3.UP*0.03,center+d*0.16+Vector3.UP*0.06],
					[Vector2.ONE*0.009,Vector2(0.022,0.012),Vector2.ONE*0.004], 8, 3)
		"jade":
			_orbit(b, "mechanism", 2, center, Vector3(0.19,0,0), Vector3(0,0.035,0.14), 0.018)
			for i in range(4):
				var a := TAU*float(i)/4.0
				_bead_at(b, "mechanism", 3, center+Vector3(cos(a)*0.19,0,sin(a)*0.14), Vector3.ONE*0.036)
		"aurora":
			_orbit(b, "mechanism", 2, center, Vector3(0.20,0,0), Vector3(0,0.06,0.15), 0.012, 0.0, PI*1.6)
			for i in range(3):
				var a := TAU*float(i)/3.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "mechanism", 3, [center+d*0.15,center+d*0.20+Vector3.UP*0.035,center+d*0.22+Vector3.UP*0.08],
					[Vector2.ONE*0.012,Vector2.ONE*0.026,Vector2.ONE*0.003], 5, 1, true)

## The ranks add different load-bearing forms to each material family. These
## features are built into the same joints as the sculpture before the pose bend.
static func _role_relief(b: Dictionary, skin: String, role: String) -> void:
	match skin:
		"coral": _reef_rank(b, role)
		"astral": _sky_rank(b, role)
		"porcelain": _crane_rank(b, role)
		"jade": _jade_rank(b, role)
		"aurora": _ice_rank(b, role)

## Large, readable heraldic carvings. Each material family has its own visual
## grammar; the rank changes the motif rather than merely changing its colour.
## All ornaments belong to their parent joint and are baked into its surfaces.
static func _heritage_relief(b: Dictionary, skin: String, role: String) -> void:
	match skin:
		"coral": _reef_crest(b, role)
		"astral": _sky_crest(b, role)
		"porcelain": _porcelain_crest(b, role)
		"jade": _jade_crest(b, role)
		"aurora": _aurora_crest(b, role)

static func _reef_crest(b: Dictionary, role: String) -> void:
	# Living branching coral: a low polyp, a curled seahorse, forked antlers,
	# a reef wall, a sea fan, and a crown of anemone tentacles.
	var count: int = {"P": 2, "N": 3, "B": 4, "R": 5, "Q": 7, "K": 6}[role]
	var height: float = {"P": 0.19, "N": 0.29, "B": 0.38, "R": 0.25, "Q": 0.38, "K": 0.43}[role]
	for i in range(count):
		var t := (float(i) / float(count - 1) - 0.5) * 2.0
		var x := t * (0.16 if role == "P" else 0.23)
		var y := 0.73 + height * (1.0 - absf(t) * 0.40)
		var z := 0.29 - absf(t) * 0.025
		var tip := Vector3(x, y, z)
		_sweep(b, "body", 1, [Vector3(t*0.035,0.65,0.265), Vector3(x*0.64,0.75,z+0.02), tip],
			[Vector2.ONE*0.024, Vector2.ONE*0.030, Vector2.ONE*0.014], 7, 2, false, 0.15, 3)
		_orbit(b, "body", 2, tip, Vector3(0.026,0,0), Vector3(0,0.027,0), 0.009)
		_bead_at(b, "body", 3, tip+Vector3(0,0,0.006), Vector3(0.025,0.025,0.018))

static func _sky_crest(b: Dictionary, role: String) -> void:
	# The body is a precision observatory. Different ranks carry distinct
	# constellations connected by fine engraved trajectories.
	var stars: Array = {
		"P": [Vector2(0,0),Vector2(-0.06,0.09),Vector2(0.06,0.09)],
		"N": [Vector2(-0.15,-0.05),Vector2(-0.04,0.02),Vector2(0.04,0.14),Vector2(0.15,0.17)],
		"B": [Vector2(-0.10,-0.08),Vector2(0,0.03),Vector2(-0.06,0.16),Vector2(0.10,0.18)],
		"R": [Vector2(-0.15,0.12),Vector2(-0.15,-0.08),Vector2(0.15,-0.08),Vector2(0.15,0.12)],
		"Q": [Vector2(0,-0.13),Vector2(-0.16,0),Vector2(0,0.04),Vector2(0.16,0),Vector2(0,0.19)],
		"K": [Vector2(-0.14,-0.10),Vector2(0,-0.15),Vector2(0.14,-0.10),Vector2(0.18,0.08),Vector2(0,0.19),Vector2(-0.18,0.08)],
	}[role]
	var pts: Array = []
	for star: Vector2 in stars:
		var p := Vector3(star.x, 0.84+star.y, 0.30-absf(star.x)*0.12)
		pts.append(p)
		_bead_at(b, "body", 3, p, Vector3(0.045,0.045,0.027))
	if pts.size() > 1:
		_wire(b, "body", 2, pts, 0.010, 5)

static func _porcelain_crest(b: Dictionary, role: String) -> void:
	# Cobalt brushwork and raised gold rims, shaped as plum petals or crane
	# feathers. The blue substrate is intentionally visible on the cream glaze.
	var count: int = {"P": 3, "N": 4, "B": 5, "R": 4, "Q": 7, "K": 6}[role]
	for i in range(count):
		var t := (float(i) / float(count-1) - 0.5) * 2.0
		var root := Vector3(t*0.035,0.67,0.265)
		var tip := Vector3(t*0.20,1.03-absf(t)*0.13,0.27-absf(t)*0.035)
		var mid := root.lerp(tip,0.55)+Vector3(t*0.025,0,0.035)
		_sweep(b, "body", 0, [root,mid,tip],
			[Vector2.ONE*0.009,Vector2(0.027,0.012),Vector2.ONE*0.003], 8, 3, false)
		_wire(b, "body", 2, [root+Vector3.BACK*0.008,mid+Vector3.BACK*0.012,tip], 0.006, 5)
	_bead_at(b, "body", 3, Vector3(0,0.67,0.281), Vector3(0.05,0.05,0.025))

static func _jade_crest(b: Dictionary, role: String) -> void:
	# Chiseled stone seal, with a different cut pattern for every rank.
	var height: float = {"P":0.12, "N":0.18, "B":0.22, "R":0.16, "Q":0.23, "K":0.24}[role]
	var width: float = {"P":0.09, "N":0.12, "B":0.10, "R":0.19, "Q":0.15, "K":0.18}[role]
	var c := Vector3(0,0.85,0.29)
	var outline: Array = [c+Vector3(0,-height,0),c+Vector3(-width,0,0),
		c+Vector3(0,height,0),c+Vector3(width,0,0),c+Vector3(0,-height,0)]
	_wire(b, "body", 2, outline, 0.017, 5)
	_sweep(b, "body", 3, [c+Vector3.DOWN*height*0.7,c+Vector3(0,0,0.018),c+Vector3.UP*height*0.7],
		[Vector2.ONE*0.003,Vector2(width*0.44,0.018),Vector2.ONE*0.003], 4, 1, true)
	var cuts: int = {"P": 1, "N": 2, "B": 3, "R": 4, "Q": 5, "K": 6}[role]
	for i in range(cuts):
		var y := 0.72 + float(i)*0.32 / float(cuts)
		for s: float in [-1.0,1.0]:
			_wire(b, "body", 0, [Vector3(s*0.16,y,0.265),Vector3(s*0.23,y+0.045,0.24)], 0.009, 5)

static func _aurora_crest(b: Dictionary, role: String) -> void:
	# Thin crystalline plates refract the central light; each rank has a
	# different branching arrangement and stepped facet count.
	var count: int = {"P": 1, "N": 3, "B": 2, "R": 4, "Q": 5, "K": 6}[role]
	for i in range(count):
		var t := (float(i) / float(maxi(count-1,1)) - 0.5) * 2.0 if count > 1 else 0.0
		var tip := Vector3(t*0.22,1.10-absf(t)*0.19,0.27)
		var base := Vector3(t*0.035,0.65,0.27)
		var mid := base.lerp(tip,0.53)+Vector3(0,0,0.025)
		_sweep(b, "body", 1, [base,mid,tip],
			[Vector2.ONE*0.005,Vector2(0.037,0.020),Vector2.ONE*0.002], 5, 1, true)
		_wire(b, "body", 3, [base+Vector3.BACK*0.01,mid+Vector3.BACK*0.02,tip], 0.006, 5)

static func _reef_rank(b: Dictionary, role: String) -> void:
	match role:
		"P":
			# Young polyp with a full low bulb and two folded tendrils.
			_sweep(b, "body", 1, [Vector3(0,0.24,0),Vector3(0,0.41,0),Vector3(0,0.57,0)],
				[Vector2(0.20,0.19),Vector2(0.35,0.30),Vector2(0.23,0.20)], 28, 3, false, 0.14, 14)
		"N":
			# The swept-back seahorse tail opens in depth behind the trunk.
			_sweep(b, "body", 1, [Vector3(0,0.82,-0.19),Vector3(0,0.65,-0.39),Vector3(0,0.39,-0.46),
				Vector3(0,0.31,-0.34),Vector3(0,0.42,-0.27)],
				[Vector2(0.12,0.10),Vector2(0.12,0.10),Vector2(0.09,0.08),Vector2(0.06,0.05),Vector2.ONE*0.014], 14, 4, false, 0.1, 7)
		"B":
			# Vertical overlapping valves open into a high split shell.
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				_sweep(b, f, 1, [Vector3(s*0.19,1.20,-0.16),Vector3(s*0.34,1.54,-0.29),Vector3(s*0.35,1.88,-0.36)],
					[Vector2(0.04,0.03),Vector2(0.12,0.05),Vector2.ONE*0.006], 20, 3, false, 0.15, 8)
		"R":
			# Four rigid siphons rise out of broad lateral reefs.
			for s: float in [-1.0, 1.0]:
				var j := "left" if s < 0 else "right"
				for i in range(2):
					var x := s*(0.39+float(i)*0.12)
					_sweep(b, j, 1, [Vector3(x,1.06,0),Vector3(x,1.30,0),Vector3(x,1.45+float(i)*0.06,0)],
						[Vector2.ONE*0.06,Vector2.ONE*0.07,Vector2.ONE*0.09], 14, 3, false, 0.13, 7)
				_orbit(b, j, 2, Vector3(s*0.48,1.15,0), Vector3(0.19,0,0), Vector3(0,0,0.09), 0.014)
		"Q":
			# Open sea-fan wings have branching ribs rather than solid plates.
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				for i in range(4):
					var t := float(i)/3.0
					_sweep(b, f, 1, [Vector3(s*0.19,1.20,-0.17),Vector3(s*(0.40+t*0.08),1.35+t*0.19,-0.34),
						Vector3(s*(0.53+t*0.10),1.40+t*0.29,-0.44)],
						[Vector2.ONE*0.025,Vector2(0.055,0.03),Vector2.ONE*0.007], 9, 3)
		"K":
			# The massive mantle is ribbed with layered reef plates.
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					var y := 0.66+float(i)*0.15
					_sweep(b, "body", 1, [Vector3(s*0.05,y-0.03,0.25),Vector3(s*0.23,y,0.22),Vector3(s*0.37,y+0.07,0.04)],
						[Vector2(0.045,0.03),Vector2(0.072,0.046),Vector2.ONE*0.025], 12, 3, false, 0.10, 5)

static func _sky_rank(b: Dictionary, role: String) -> void:
	match role:
		"P":
			_astral_star(b, "body", Vector3(0,0.57,0.17), 0.12, 4)
		"N":
			# A trailing comet vane bends back from the leading lens.
			_sweep(b, "head", 1, [Vector3(0,1.49,-0.02),Vector3(0,1.65,-0.15),Vector3(0,1.74,-0.35),Vector3(0,1.78,-0.50)],
				[Vector2(0.095,0.075),Vector2(0.12,0.07),Vector2(0.06,0.035),Vector2.ONE*0.005], 6, 2, true)
			_wire(b, "head", 2, [Vector3(0,1.56,-0.05),Vector3(0,1.72,-0.18),Vector3(0,1.79,-0.43)], 0.013)
		"B":
			for s: float in [-1.0, 1.0]:
				_sweep(b, "head", 3, [Vector3(s*0.04,1.52,0),Vector3(s*0.11,1.77,0),Vector3(s*0.04,2.01,-0.08)],
					[Vector2.ONE*0.042,Vector2(0.055,0.04),Vector2.ONE*0.004], 5, 1, true)
		"R":
			for s: float in [-1.0, 1.0]:
				var j := "left" if s < 0 else "right"
				_sweep(b, j, 1, [Vector3(s*0.45,0.90,0.01),Vector3(s*0.45,1.15,0.01),Vector3(s*0.45,1.37,0.01)],
					[Vector2.ONE*0.085,Vector2.ONE*0.09,Vector2.ONE*0.10], 4, 1, true)
				_orbit(b, j, 2, Vector3(s*0.45,1.30,0.01), Vector3(0.10,0,0), Vector3(0,0,0.10), 0.018)
		"Q":
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				_orbit(b, f, 2, Vector3(s*0.48,1.54,-0.32), Vector3(s*0.25,0.04,-0.07), Vector3(0,0.20,0.06), 0.018)
				_bead_at(b, f, 3, Vector3(s*0.68,1.62,-0.36), Vector3.ONE*0.065)
		"K":
			# A double polar axis holds a wider equatorial halo.
			for s: float in [-1.0, 1.0]:
				_sweep(b, "body", 2, [Vector3(s*0.13,0.24,0),Vector3(s*0.32,0.75,0),Vector3(s*0.20,1.22,0)],
					[Vector2.ONE*0.026,Vector2.ONE*0.037,Vector2.ONE*0.024], 5, 1, true)
			_orbit(b, "body", 2, Vector3(0,0.77,0), Vector3(0.36,0,0), Vector3(0,0.10,0.27), 0.021)

static func _crane_rank(b: Dictionary, role: String) -> void:
	match role:
		"P":
			# An unopened plum blossom, close to the vessel.
			for i in range(5):
				var a := TAU*float(i)/5.0
				var d := Vector3(cos(a),0,sin(a))
				_sweep(b, "body", 1, [Vector3(0,0.72,0)+d*0.12,Vector3(0,0.86,0)+d*0.23,Vector3(0,1.01,0)+d*0.12],
					[Vector2.ONE*0.025,Vector2(0.065,0.035),Vector2.ONE*0.005], 12, 3)
		"N":
			# Longer curved neck and a swept feather behind the nape.
			_porcelain_feather(b, "head", Vector3(0,1.65,-0.05),Vector3(0,1.84,-0.53),0.065)
			_porcelain_feather(b, "fin_l", Vector3(-0.19,1.21,-0.17),Vector3(-0.31,1.45,-0.61),0.075)
		"B":
			for s: float in [-1.0, 1.0]:
				_porcelain_feather(b, "head", Vector3(s*0.035,1.64,-0.02),Vector3(s*0.10,2.06,-0.22),0.072)
				var f := "fin_l" if s < 0 else "fin_r"
				_porcelain_feather(b, f, Vector3(s*0.19,1.21,-0.17),Vector3(s*0.44,1.83,-0.48),0.073)
		"R":
			# Angular pagoda rims on the shoulders.
			for s: float in [-1.0, 1.0]:
				var j := "left" if s < 0 else "right"
				_sweep(b, j, 1, [Vector3(s*0.43,1.12,0),Vector3(s*0.43,1.21,0),Vector3(s*0.43,1.31,0)],
					[Vector2(0.11,0.10),Vector2(0.16,0.14),Vector2(0.08,0.08)], 4, 1, true)
				_orbit(b, j, 2, Vector3(s*0.43,1.21,0),Vector3(0.14,0,0),Vector3(0,0,0.12),0.013)
		"Q":
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				for i in range(3):
					var t := float(i)
					_porcelain_feather(b, f, Vector3(s*0.19,1.21,-0.17),
						Vector3(s*(0.47+t*0.08),1.52+t*0.15,-0.48-t*0.06),0.061)
		"K":
			# Symmetric royal breast feathers protect a small cobalt cabochon.
			for s: float in [-1.0, 1.0]:
				for i in range(3):
					var y := 0.65+float(i)*0.14
					_porcelain_feather(b, "body", Vector3(s*0.02,y,0.24),Vector3(s*0.29,y+0.12,0.11),0.045)

static func _jade_rank(b: Dictionary, role: String) -> void:
	match role:
		"P":
			# A single pendant bead, framed by a simple stone clasp.
			_orbit(b, "body", 2, Vector3(0,0.72,0.26),Vector3(0.12,0,0),Vector3(0,0.14,0),0.016)
			_bead_at(b, "body", 3, Vector3(0,0.72,0.27),Vector3(0.13,0.16,0.06))
		"N":
			# A curling qilin mane streams behind the face.
			for s: float in [-1.0, 1.0]:
				_sweep(b, "head", 1, [Vector3(s*0.13,1.53,-0.04),Vector3(s*0.23,1.68,-0.17),Vector3(s*0.24,1.63,-0.36)],
					[Vector2.ONE*0.06,Vector2(0.09,0.045),Vector2.ONE*0.008], 6, 3, true)
				_wire(b, "head", 2, [Vector3(s*0.14,1.56,0),Vector3(s*0.23,1.69,-0.15),Vector3(s*0.24,1.63,-0.34)],0.014)
		"B":
			# A thin chiseled stele runs from the chest into the pointed crest.
			_sweep(b, "body", 2, [Vector3(0,0.45,0.25),Vector3(0,0.88,0.30),Vector3(0,1.19,0.17)],
				[Vector2.ONE*0.025,Vector2(0.09,0.035),Vector2.ONE*0.012], 4, 1, true)
		"R":
			for s: float in [-1.0, 1.0]:
				var j := "left" if s < 0 else "right"
				_sweep(b, j, 1, [Vector3(s*0.45,1.11,0),Vector3(s*0.45,1.22,0),Vector3(s*0.45,1.33,0)],
					[Vector2(0.15,0.11),Vector2(0.16,0.12),Vector2(0.12,0.10)], 4, 1, true)
				_orbit(b, j, 2, Vector3(s*0.45,1.24,0),Vector3(0.13,0,0),Vector3(0,0,0.10),0.016)
		"Q":
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				_jade_cloud(b, f, Vector3(s*0.47,1.47,-0.28),s,0.13)
				_jade_cloud(b, f, Vector3(s*0.62,1.59,-0.35),-s,0.09)
		"K":
			for s: float in [-1.0, 1.0]:
				_jade_cloud(b, "body", Vector3(s*0.16,0.94,0.265),s,0.10)
				_sweep(b, "body", 1, [Vector3(s*0.10,1.11,0.19),Vector3(s*0.26,1.18,0.17),Vector3(s*0.36,1.12,0.04)],
					[Vector2.ONE*0.035,Vector2(0.09,0.06),Vector2.ONE*0.035], 6, 1, true)

static func _ice_rank(b: Dictionary, role: String) -> void:
	match role:
		"P":
			# A compact frozen seed in a low cradle of ice.
			_sweep(b, "body", 3, [Vector3(0,0.44,0.23),Vector3(0,0.69,0.27),Vector3(0,0.92,0.22)],
				[Vector2.ONE*0.008,Vector2(0.075,0.05),Vector2.ONE*0.008], 5, 1, true)
		"N":
			# A refracting, asymmetric comet tail behind the shoulders.
			for i in range(3):
				var f := "fin_l" if i%2 == 0 else "fin_r"
				var t := float(i)
				_sweep(b, f, 1, [Vector3(0,1.22,-0.17),Vector3(-0.15+t*0.13,1.40,-0.44),Vector3(-0.23+t*0.17,1.57,-0.69)],
					[Vector2.ONE*0.022,Vector2(0.055,0.018),Vector2.ONE*0.004], 5, 2, true)
		"B":
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				_sweep(b, f, 1, [Vector3(s*0.19,1.21,-0.17),Vector3(s*0.30,1.51,-0.27),Vector3(s*0.28,1.94,-0.34)],
					[Vector2.ONE*0.03,Vector2(0.075,0.048),Vector2.ONE*0.004], 5, 1, true)
				_wire(b, f, 3, [Vector3(s*0.19,1.21,-0.14),Vector3(s*0.30,1.51,-0.22),Vector3(s*0.28,1.94,-0.34)],0.009)
		"R":
			for s: float in [-1.0, 1.0]:
				var j := "left" if s < 0 else "right"
				for i in range(2):
					var x := s*(0.39+float(i)*0.12)
					_sweep(b, j, 1, [Vector3(x,1.05,0),Vector3(x,1.29,0),Vector3(x,1.40+float(i)*0.05,0)],
						[Vector2.ONE*0.067,Vector2.ONE*0.065,Vector2.ONE*0.05], 5, 1, true)
		"Q":
			for s: float in [-1.0, 1.0]:
				var f := "fin_l" if s < 0 else "fin_r"
				for i in range(3):
					var t := float(i)
					var path := [Vector3(s*0.18,1.21,-0.17),Vector3(s*(0.42+t*0.03),1.45+t*0.10,-0.35),
						Vector3(s*(0.61+t*0.04),1.56+t*0.12,-0.49),Vector3(s*(0.66+t*0.04),1.53+t*0.15,-0.56)]
					_sweep(b, f, 1, path, [Vector2.ONE*0.018,Vector2(0.045,0.018),Vector2(0.035,0.013),Vector2.ONE*0.003], 8, 3)
					_wire(b, f, 3, path, 0.008, 5)
		"K":
			for s: float in [-1.0, 1.0]:
				_sweep(b, "body", 1, [Vector3(s*0.04,0.69,0.25),Vector3(s*0.21,0.91,0.22),Vector3(s*0.32,1.16,0.10)],
					[Vector2.ONE*0.02,Vector2(0.065,0.035),Vector2.ONE*0.018], 5, 1, true)
				_wire(b, "body", 3, [Vector3(s*0.04,0.69,0.27),Vector3(s*0.21,0.91,0.25),Vector3(s*0.32,1.16,0.10)],0.012)

