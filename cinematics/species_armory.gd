extends RefCounted
## Film-only procedural weapons. All shapes point along local +Z.
## Three surfaces hold the body, fittings and luminous inlays respectively.

static var _cache: Dictionary = {}

class MeshBuilder extends RefCounted:
	var vertices: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var normals: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]

	# Input winding is counterclockwise in a right-handed coordinate system.
	# Godot's front face winding is clockwise.
	func tri(a: Vector3, b: Vector3, c: Vector3, material: int) -> void:
		var normal := (b - a).cross(c - a)
		if normal.length_squared() < 0.000000001:
			return
		normal = normal.normalized()
		var points: PackedVector3Array = vertices[material]
		var ns: PackedVector3Array = normals[material]
		points.append(a)
		points.append(c)
		points.append(b)
		ns.append(normal)
		ns.append(normal)
		ns.append(normal)
		vertices[material] = points
		normals[material] = ns

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, material: int) -> void:
		tri(a, b, c, material)
		tri(a, c, d, material)

	func rod(a: Vector3, b: Vector3, r0: float, r1: float, material: int, sides: int = 8) -> void:
		var axis := b - a
		if axis.length_squared() < 0.000001:
			return
		axis = axis.normalized()
		var u := axis.cross(Vector3.UP)
		if u.length_squared() < 0.01:
			u = axis.cross(Vector3.RIGHT)
		u = u.normalized()
		var v := axis.cross(u).normalized()
		for i in range(sides):
			var t0 := TAU * float(i) / float(sides)
			var t1 := TAU * float(i + 1) / float(sides)
			var d0 := u * cos(t0) + v * sin(t0)
			var d1 := u * cos(t1) + v * sin(t1)
			var p0 := a + d0 * r0
			var p1 := a + d1 * r0
			var q0 := b + d0 * r1
			var q1 := b + d1 * r1
			quad(p0, p1, q1, q0, material)
			tri(a, p1, p0, material)
			tri(b, q0, q1, material)

	func path(points: Array, radii: Array, material: int, sides: int = 7) -> void:
		for i in range(points.size() - 1):
			rod(points[i], points[i + 1], radii[i], radii[i + 1], material, sides)

	# Faceted diamond-section blade. Each row has a center and two half-widths.
	func blade(rows: Array, material: int) -> void:
		var rings: Array = []
		for row: Array in rows:
			var p: Vector3 = row[0]
			var w: float = row[1]
			var h: float = row[2]
			rings.append([p + Vector3(w, 0, 0), p + Vector3(0, h, 0),
				p - Vector3(w, 0, 0), p - Vector3(0, h, 0)])
		for j in range(rings.size() - 1):
			for i in range(4):
				var k := (i + 1) % 4
				quad(rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i], material)
		quad(rings[0][3], rings[0][2], rings[0][1], rings[0][0], material)
		var end: Array = rings[-1]
		quad(end[0], end[1], end[2], end[3], material)

	# A chamfered rectangular cross section, with a different width per row.
	func block(rows: Array, material: int) -> void:
		var rings: Array = []
		for row: Array in rows:
			var p: Vector3 = row[0]
			var x: float = row[1]
			var y: float = row[2]
			var cut := minf(x, y) * 0.28
			rings.append([p + Vector3(x, y - cut, 0), p + Vector3(x - cut, y, 0),
				p + Vector3(-x + cut, y, 0), p + Vector3(-x, y - cut, 0),
				p + Vector3(-x, -y + cut, 0), p + Vector3(-x + cut, -y, 0),
				p + Vector3(x - cut, -y, 0), p + Vector3(x, -y + cut, 0)])
		for j in range(rings.size() - 1):
			for i in range(8):
				var k := (i + 1) % 8
				quad(rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i], material)
		for i in range(1, 7):
			tri(rings[0][0], rings[0][i + 1], rings[0][i], material)
			var end: Array = rings[-1]
			tri(end[0], end[i], end[i + 1], material)

	# Extruded outline in the X/Z plane.
	func plate(outline: Array, depth: float, material: int) -> void:
		var polygon := PackedVector2Array()
		for p: Vector2 in outline:
			polygon.append(p)
		var area := 0.0
		for i in range(polygon.size()):
			area += polygon[i].cross(polygon[(i + 1) % polygon.size()])
		if area < 0.0:
			polygon.reverse()
		var triangles := Geometry2D.triangulate_polygon(polygon)
		for i in range(0, triangles.size(), 3):
			var a := polygon[triangles[i]]
			var b := polygon[triangles[i + 1]]
			var c := polygon[triangles[i + 2]]
			tri(Vector3(a.x, -depth, a.y), Vector3(b.x, -depth, b.y), Vector3(c.x, -depth, c.y), material)
			tri(Vector3(c.x, depth, c.y), Vector3(b.x, depth, b.y), Vector3(a.x, depth, a.y), material)
		for i in range(polygon.size()):
			var a := polygon[i]
			var b := polygon[(i + 1) % polygon.size()]
			quad(Vector3(a.x, -depth, a.y), Vector3(a.x, depth, a.y),
				Vector3(b.x, depth, b.y), Vector3(b.x, -depth, b.y), material)

	func torus(center: Vector3, axis: Vector3, radius: float, thickness: float,
			material: int, segments: int = 20) -> void:
		var n := axis.normalized()
		var u := n.cross(Vector3.UP)
		if u.length_squared() < 0.01:
			u = n.cross(Vector3.RIGHT)
		u = u.normalized()
		var v := n.cross(u).normalized()
		for i in range(segments):
			for j in range(6):
				var corners: Array[Vector3] = []
				for ij: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j),
						Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var a := TAU * float(ij.x) / float(segments)
					var b := TAU * float(ij.y) / 6.0
					var radial := u * cos(a) + v * sin(a)
					corners.append(center + radial * (radius + thickness * cos(b)) + n * thickness * sin(b))
				quad(corners[0], corners[1], corners[2], corners[3], material)

	func gem(center: Vector3, radius: Vector3, material: int) -> void:
		var top := center + Vector3(0, 0, radius.z)
		var bottom := center - Vector3(0, 0, radius.z)
		var rim: Array[Vector3] = []
		for i in range(6):
			var a := TAU * float(i) / 6.0
			rim.append(center + Vector3(radius.x * cos(a), radius.y * sin(a), 0))
		for i in range(6):
			var k := (i + 1) % 6
			tri(bottom, rim[k], rim[i], material)
			tri(top, rim[i], rim[k], material)

	# Bend the complete assembly together, keeping the contact tip at z=1.
	# The world and role are bounded independently of the caller's index.
	func finish(index: int) -> ArrayMesh:
		var world := posmod(index, 60) / 6
		var role := posmod(index, 6)
		var bend := [-0.070, 0.095, -0.105, 0.045, 0.0, 0.115, -0.085, 0.060, -0.035, 0.080]
		var roll := [0.08, -0.20, 0.24, -0.13, 0.18, -0.24, 0.27, -0.10, 0.15, -0.22]
		var mesh := ArrayMesh.new()
		for material in range(3):
			if (vertices[material] as PackedVector3Array).is_empty():
				continue
			var source: PackedVector3Array = vertices[material]
			var bent := PackedVector3Array()
			var lit := PackedVector3Array()
			for i in range(0, source.size(), 3):
				var triangle: Array[Vector3] = []
				for j in range(3):
					var p := source[i + j]
					var t := clampf((p.z + 1.0) * 0.5, 0.0, 1.0)
					var twist: float = (float(roll[world]) + (float(role) - 2.5) * 0.055) * t
					var xy := Vector2(p.x, p.y).rotated(twist)
					p.x = xy.x + (float(bend[world]) + (float(role) - 2.5) * 0.018) * sin(t * PI)
					p.y = xy.y * (0.92 + float(role) * 0.028)
					triangle.append(p)
				var n := (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
				for p: Vector3 in triangle:
					bent.append(p)
					lit.append(n)
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = bent
			arrays[Mesh.ARRAY_NORMAL] = lit
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_name(mesh.get_surface_count() - 1, ["Körper", "Fassung", "Leuchtkern"][material])
		return mesh

static func _shaft(b: MeshBuilder, end: float = 0.38) -> void:
	b.rod(Vector3(0, 0, -0.96), Vector3(0, 0, end), 0.10, 0.075, 0, 8)
	for z: float in [-0.88, -0.65, -0.43]:
		b.torus(Vector3(0, 0, z), Vector3.BACK, 0.105, 0.028, 1, 12)

static func _leaf(b: MeshBuilder, start: Vector3, tip: Vector3, width: float, material: int) -> void:
	b.blade([[start, 0.012, 0.012], [start.lerp(tip, 0.39), width, width * 0.28],
		[start.lerp(tip, 0.78), width * 0.50, width * 0.17], [tip, 0.001, 0.001]], material)

## World-specific fittings are clustered behind the working end of the weapon.
## This preserves the tip and keeps the added detail attached during motion.
static func _world_fittings(b: MeshBuilder, world: int) -> void:
	match world:
		0: # Stone: stepped cleavage strata.
			for side: float in [-1.0, 1.0]:
				for j in range(3):
					var z := -0.80 + float(j) * 0.15
					b.block([[Vector3(side * 0.19, 0, z), 0.13, 0.07],
						[Vector3(side * (0.22 + 0.025 * j), 0, z + 0.075), 0.10, 0.06]], 1)
		1: # Forest: branching shoots and paired leaf veins.
			for side: float in [-1.0, 1.0]:
				var a := Vector3(side * 0.12, 0, -0.85)
				var q := Vector3(side * 0.32, 0, -0.42)
				b.path([a, Vector3(side * 0.23, 0, -0.65), q], [0.045, 0.035, 0.018], 1)
				_leaf(b, q, Vector3(side * 0.48, 0, -0.20), 0.085, 0)
				b.rod(q, Vector3(side * 0.46, 0, -0.23), 0.015, 0.005, 2, 5)
		2: # Forge: louvered vents with a hot channel.
			for side: float in [-1.0, 1.0]:
				for j in range(4):
					var z := -0.81 + float(j) * 0.14
					b.rod(Vector3(side * 0.14, -0.10, z), Vector3(side * 0.34, -0.10, z + 0.07),
						0.035, 0.024, 1, 6)
			b.rod(Vector3(0, -0.12, -0.85), Vector3(0, -0.12, -0.31), 0.027, 0.027, 2, 6)
		3: # Winter: translucent-looking crystalline spurs.
			for side: float in [-1.0, 1.0]:
				_leaf(b, Vector3(side * 0.10, 0, -0.78), Vector3(side * 0.43, 0, -0.27), 0.10, 0)
				_leaf(b, Vector3(side * 0.16, -0.04, -0.70), Vector3(side * 0.37, -0.04, -0.38), 0.045, 2)
		4: # Clockwork: toothed collar and spokes.
			b.torus(Vector3(0, 0, -0.57), Vector3.BACK, 0.23, 0.036, 1, 16)
			for j in range(8):
				var a := TAU * float(j) / 8.0
				var d := Vector3(cos(a), sin(a), 0)
				b.rod(Vector3(0, 0, -0.57) + d * 0.23, Vector3(0, 0, -0.57) + d * 0.32,
					0.040, 0.032, 1, 5)
		5: # Coral: asymmetric branching polyps.
			for side: float in [-1.0, 1.0]:
				var fork := Vector3(side * 0.29, -0.03, -0.55)
				b.path([Vector3(side * 0.11, 0, -0.86), fork, Vector3(side * 0.38, 0, -0.26)],
					[0.065, 0.050, 0.035], 0)
				b.rod(fork, Vector3(side * 0.48, 0, -0.46), 0.037, 0.03, 1)
				b.torus(Vector3(side * 0.38, 0, -0.26), Vector3.BACK, 0.048, 0.015, 2, 10)
		6: # Astral: inclined orbital cages around the grip.
			b.torus(Vector3(0, 0, -0.58), Vector3(0.55, 0.20, 1), 0.26, 0.025, 1, 18)
			b.torus(Vector3(0, 0, -0.58), Vector3(-0.45, 0.5, 1), 0.22, 0.018, 2, 16)
		7: # Porcelain: overlapping curved, petal-shaped settings.
			for side: float in [-1.0, 1.0]:
				for j in range(3):
					var z := -0.83 + float(j) * 0.16
					_leaf(b, Vector3(side * 0.12, 0, z), Vector3(side * (0.34 + 0.02 * j), 0, z + 0.20),
						0.075, 1 if j == 1 else 0)
		8: # Jade: inset square seals and diagonal borders.
			for side: float in [-1.0, 1.0]:
				b.plate([Vector2(side * 0.12, -0.79), Vector2(side * 0.34, -0.68),
					Vector2(side * 0.34, -0.47), Vector2(side * 0.12, -0.58)], 0.065, 1)
				b.gem(Vector3(side * 0.25, -0.070, -0.63), Vector3(0.06, 0.03, 0.09), 2)
		9: # Aurora: braided ribbons in alternating planes.
			for side: float in [-1.0, 1.0]:
				var pts: Array = []
				var radii: Array = []
				for j in range(7):
					var t := float(j) / 6.0
					pts.append(Vector3(side * (0.13 + sin(t * PI) * 0.18), cos(t * TAU) * 0.055, -0.88 + t * 0.65))
					radii.append(0.025 + sin(t * PI) * 0.024)
				b.path(pts, radii, 1, 6)

## Each chess role has its own fitting arrangement, independent of the world.
static func _role_fittings(b: MeshBuilder, role: int) -> void:
	match role:
		0: # Pawn: three compact studs.
			for i in range(3):
				var a := TAU * float(i) / 3.0
				b.gem(Vector3(cos(a) * 0.17, sin(a) * 0.17, -0.72), Vector3(0.055, 0.055, 0.11), 2)
		1: # Knight: swept paired hooks.
			for s: float in [-1.0, 1.0]:
				b.path([Vector3(s * 0.13, 0, -0.80), Vector3(s * 0.32, 0, -0.64),
					Vector3(s * 0.38, 0, -0.43), Vector3(s * 0.26, 0, -0.34)], [0.048, 0.052, 0.034, 0.006], 1)
		2: # Bishop: diagonal crossed bands.
			b.rod(Vector3(-0.20, -0.10, -0.83), Vector3(0.21, -0.10, -0.43), 0.035, 0.035, 1)
			b.rod(Vector3(0.20, -0.10, -0.83), Vector3(-0.21, -0.10, -0.43), 0.035, 0.035, 1)
		3: # Rook: stacked square braces.
			for z: float in [-0.78, -0.51]:
				b.block([[Vector3(0, 0, z), 0.23, 0.18], [Vector3(0, 0, z + 0.06), 0.23, 0.18]], 1)
		4: # Queen: radial crown setting.
			for i in range(6):
				var a := TAU * float(i) / 6.0
				var d := Vector3(cos(a), sin(a), 0)
				b.rod(d * 0.13 + Vector3(0, 0, -0.76), d * 0.30 + Vector3(0, 0, -0.51), 0.04, 0.008, 1, 5)
		5: # King: a raised cross on the upper grip.
			b.rod(Vector3(0, -0.16, -0.86), Vector3(0, -0.16, -0.38), 0.037, 0.037, 1)
			b.rod(Vector3(-0.15, -0.16, -0.56), Vector3(0.15, -0.16, -0.56), 0.037, 0.037, 1)

static func build(shape: String, variant: int) -> ArrayMesh:
	var key := "%s/%d" % [shape, variant]
	if _cache.has(key):
		return _cache[key] as ArrayMesh
	var b := MeshBuilder.new()
	var variation := posmod(variant, 5)
	match shape:
		"blade":
			_shaft(b, -0.38)
			b.blade([[Vector3(0, 0, -0.42), 0.20, 0.10], [Vector3(0, 0, 0.12), 0.28, 0.12],
				[Vector3(0, 0, 0.65), 0.15, 0.07], [Vector3(0, 0, 1), 0.001, 0.001]], 0)
			b.rod(Vector3(-0.49, 0, -0.42), Vector3(0.49, 0, -0.42), 0.065, 0.065, 1)
			b.gem(Vector3(0, -0.10, -0.28), Vector3(0.085, 0.045, 0.17), 2)
		"hammer":
			_shaft(b, 0.62)
			b.block([[Vector3(-0.02, 0, 0.28), 0.53, 0.25], [Vector3(0, 0, 0.37), 0.76, 0.34],
				[Vector3(0, 0, 0.83), 0.76, 0.34], [Vector3(0, 0, 0.96), 0.57, 0.27]], 0)
			for x: float in [-0.54, 0.54]:
				b.block([[Vector3(x, 0, 0.34), 0.07, 0.35], [Vector3(x, 0, 0.88), 0.07, 0.35]], 1)
			b.gem(Vector3(0, -0.33, 0.61), Vector3(0.15, 0.055, 0.19), 2)
		"spear":
			_shaft(b, 0.48)
			b.blade([[Vector3(0, 0, 0.14), 0.11, 0.09], [Vector3(0, 0, 0.39), 0.33, 0.12],
				[Vector3(0, 0, 1), 0.001, 0.001]], 0)
			b.torus(Vector3(0, 0, 0.18), Vector3.BACK, 0.12, 0.035, 1)
			b.gem(Vector3(0, -0.09, 0.41), Vector3(0.075, 0.035, 0.16), 2)
		"axe":
			_shaft(b, 0.88)
			b.plate([Vector2(-0.16, 0.30), Vector2(0.34, 0.20), Vector2(0.83, 0.38),
				Vector2(0.96, 0.80), Vector2(0.71, 0.98), Vector2(0.40, 0.71), Vector2(-0.16, 0.77)], 0.10, 0)
			b.rod(Vector3(0, 0, 0.42), Vector3(0, 0, 0.83), 0.15, 0.15, 1)
			b.gem(Vector3(0.48, -0.11, 0.57), Vector3(0.13, 0.04, 0.16), 2)
		"claw":
			b.block([[Vector3(0, 0, -0.72), 0.22, 0.12], [Vector3(0, 0, -0.32), 0.44, 0.18]], 1)
			for i in range(3 + variation % 2):
				var count := 3 + variation % 2
				var x := (float(i) - float(count - 1) * 0.5) * 0.30
				b.blade([[Vector3(x * 0.72, 0, -0.37), 0.12, 0.12],
					[Vector3(x, -0.02, 0.17), 0.13, 0.11],
					[Vector3(x * 1.10, -0.12, 0.62), 0.08, 0.08],
					[Vector3(x * 0.94, -0.20, 0.97), 0.001, 0.001]], 0)
			b.gem(Vector3(0, -0.16, -0.49), Vector3(0.13, 0.06, 0.13), 2)
		"ring":
			b.torus(Vector3(0, 0, 0.13), Vector3.BACK, 0.66, 0.09, 0)
			b.torus(Vector3(0, 0, 0.13), Vector3.BACK, 0.48, 0.036, 1)
			for i in range(6 + variation % 3):
				var a := TAU * float(i) / float(6 + variation % 3)
				var d := Vector3(cos(a), sin(a), 0)
				b.rod(Vector3(0, 0, 0.13) + d * 0.46, Vector3(0, 0, 0.13) + d * 0.69, 0.034, 0.04, 1)
				b.gem(Vector3(0, 0, 0.13) + d * 0.68, Vector3(0.065, 0.065, 0.15), 2)
		"fan":
			for i in range(5 + variation % 2):
				var count := 5 + variation % 2
				var x := (float(i) / float(count - 1) - 0.5) * 1.70
				var tip := Vector3(x, 0, 0.94 - absf(x) * 0.36)
				_leaf(b, Vector3(0, 0, -0.67), tip, 0.15, 0)
				b.rod(Vector3(0, -0.09, -0.60), tip.lerp(Vector3(0, -0.03, -0.60), 0.18), 0.025, 0.008, 1, 6)
			b.gem(Vector3(0, -0.10, -0.62), Vector3(0.16, 0.06, 0.17), 2)
		"orb":
			b.gem(Vector3(0, 0, 0.04), Vector3(0.54, 0.54, 0.72), 0)
			b.torus(Vector3(0, 0, 0.04), Vector3.UP, 0.64, 0.07, 1)
			b.torus(Vector3(0, 0, 0.04), Vector3(1, 0.5, 0.6).normalized(), 0.72, 0.037, 1)
			b.gem(Vector3(0, 0, 0.79), Vector3(0.13, 0.13, 0.20), 2)
		"chain":
			for i in range(7):
				var z := -0.80 + float(i) * 0.25
				b.torus(Vector3(0, 0, z), Vector3.RIGHT if i % 2 else Vector3.UP, 0.17, 0.046, 1, 12)
			b.gem(Vector3(0, 0, 0.91), Vector3(0.22, 0.22, 0.18), 0)
			b.gem(Vector3(0, -0.13, 0.90), Vector3(0.08, 0.06, 0.11), 2)
		"ram":
			b.block([[Vector3(0, 0, -0.70), 0.29, 0.20], [Vector3(0, 0, 0.06), 0.36, 0.26]], 0)
			for side: float in [-1.0, 1.0]:
				b.path([Vector3(side * 0.18, 0, -0.16), Vector3(side * 0.54, 0, 0.12),
					Vector3(side * 0.65, 0, 0.49), Vector3(side * 0.52, 0, 0.84),
					Vector3(side * 0.31, 0, 0.94)], [0.20, 0.18, 0.14, 0.09, 0.002], 0)
				b.torus(Vector3(side * 0.52, 0, 0.38), Vector3.BACK, 0.15, 0.027, 1, 12)
			b.gem(Vector3(0, -0.19, -0.03), Vector3(0.13, 0.06, 0.18), 2)
		"wave":
			for strand in range(3):
				var points: Array = []
				var radii: Array = []
				for i in range(8):
					var t := float(i) / 7.0
					points.append(Vector3(sin(t * TAU * 0.86 + float(strand) * 1.4) * (0.25 + 0.08 * strand),
						(float(strand) - 1.0) * 0.14, -0.93 + 1.86 * t))
					radii.append(0.025 + sin(t * PI) * (0.12 if strand == 1 else 0.075))
				b.path(points, radii, 0 if strand == 1 else 1, 6)
			b.gem(Vector3(0, 0, 0.92), Vector3(0.12, 0.12, 0.12), 2)
		"shard":
			b.torus(Vector3(0, 0, -0.53), Vector3.BACK, 0.19, 0.035, 1, 12)
			for i in range(5):
				var a := TAU * float(i) / 5.0
				var x := cos(a) * 0.39
				var y := sin(a) * 0.24
				b.blade([[Vector3(x * 0.5, y * 0.5, -0.70), 0.025, 0.025],
					[Vector3(x, y, -0.15), 0.19, 0.14],
					[Vector3(x * 1.20, y, 0.52 + float(i % 2) * 0.16), 0.11, 0.08],
					[Vector3(x * 1.38, y, 0.95 - float(i % 2) * 0.14), 0.001, 0.001]], 0)
			b.gem(Vector3(0, 0, -0.55), Vector3(0.19, 0.16, 0.22), 2)
		"wing":
			for side: float in [-1.0, 1.0]:
				for i in range(4):
					var t := float(i) / 3.0
					var start := Vector3(side * 0.09, 0, -0.68 + t * 0.54)
					var tip := Vector3(side * (0.96 - t * 0.27), 0, 0.80 - t * 0.80)
					_leaf(b, start, tip, 0.13, 0)
					b.rod(start + Vector3(0, -0.055, 0), tip.lerp(start, 0.13), 0.023, 0.008, 1, 6)
			b.gem(Vector3(0, 0, -0.33), Vector3(0.16, 0.12, 0.30), 2)
		"root":
			b.path([Vector3(0, 0, -0.96), Vector3(-0.08, 0, -0.39), Vector3(0.06, 0, 0.15),
				Vector3(0, 0, 0.82)], [0.18, 0.17, 0.13, 0.02], 0)
			b.torus(Vector3(-0.07, 0, -0.40), Vector3.BACK, 0.17, 0.028, 1, 12)
			for i in range(4):
				var side := -1.0 if i % 2 else 1.0
				var z := -0.37 + float(i) * 0.26
				b.path([Vector3(0, 0, z), Vector3(side * 0.36, 0, z + 0.17),
					Vector3(side * 0.67, -0.05, z + 0.30)], [0.12, 0.083, 0.006], 0)
			b.gem(Vector3(0, -0.13, -0.35), Vector3(0.11, 0.04, 0.19), 2)
		"gear":
			b.torus(Vector3(0, 0, 0.10), Vector3.BACK, 0.49, 0.13, 0)
			b.rod(Vector3(0, 0, -0.06), Vector3(0, 0, 0.25), 0.18, 0.18, 1)
			for i in range(10 + variation % 3):
				var a := TAU * float(i) / float(10 + variation % 3)
				var d := Vector3(cos(a), sin(a), 0)
				b.rod(Vector3(0, 0, 0.10) + d * 0.53, Vector3(0, 0, 0.10) + d * 0.87, 0.11, 0.075, 1, 5)
			b.gem(Vector3(0, 0, 0.28), Vector3(0.11, 0.11, 0.17), 2)
		"lance":
			_shaft(b, 0.37)
			b.block([[Vector3(0, 0, -0.12), 0.30, 0.20], [Vector3(0, 0, 0.15), 0.23, 0.18],
				[Vector3(0, 0, 0.77), 0.10, 0.10], [Vector3(0, 0, 1), 0.001, 0.001]], 0)
			b.torus(Vector3(0, 0, -0.13), Vector3.BACK, 0.26, 0.06, 1)
			b.gem(Vector3(0, -0.17, 0.13), Vector3(0.085, 0.05, 0.19), 2)
		"seal":
			b.rod(Vector3(0, 0, -0.15), Vector3(0, 0, 0.13), 0.68, 0.68, 0, 8)
			b.torus(Vector3(0, 0, 0.14), Vector3.BACK, 0.55, 0.06, 1, 16)
			for i in range(4):
				var a := TAU * float(i) / 4.0
				var d := Vector3(cos(a), sin(a), 0)
				b.rod(d * 0.22 + Vector3(0, 0, 0.19), d * 0.46 + Vector3(0, 0, 0.19), 0.037, 0.025, 1, 6)
			b.gem(Vector3(0, 0, 0.30), Vector3(0.23, 0.23, 0.25), 2)
		"tendril":
			var points: Array = []
			var radii: Array = []
			for i in range(14):
				var t := float(i) / 13.0
				var a := t * TAU * 1.35
				points.append(Vector3(cos(a) * 0.26 * (1.0 - t * 0.4), sin(a) * 0.26 * (1.0 - t * 0.4), -0.95 + 1.90 * t))
				radii.append(0.13 * (1.0 - t) + 0.013)
			b.path(points, radii, 0, 7)
			for i in [3, 6, 9]:
				var p: Vector3 = points[i]
				var tip := p + Vector3(p.x * 1.3, p.y * 1.3, 0.27)
				_leaf(b, p, tip, 0.10, 1)
			b.gem(points[-1], Vector3(0.085, 0.085, 0.12), 2)
		_:
			# Safe fallback for an unknown profile.
			b.gem(Vector3.ZERO, Vector3(0.33, 0.33, 0.92), 0)
			b.torus(Vector3.ZERO, Vector3.BACK, 0.34, 0.05, 1)
			b.gem(Vector3(0, 0, 0.80), Vector3(0.10, 0.10, 0.17), 2)
	_world_fittings(b, posmod(variant, 60) / 6)
	_role_fittings(b, posmod(variant, 6))
	var mesh := b.finish(variant)
	_cache[key] = mesh
	return mesh
