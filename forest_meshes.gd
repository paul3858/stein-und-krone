extends RefCounted

const WOOD = preload("res://forest_wood.gdshader")
const LEAF = preload("res://forest_leaf.gdshader")


static func wood(color: Color, grain := 16.0, rough := 0.66, depth := 0.012, planar := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD
	material.set_shader_parameter("wood_tint", color)
	material.set_shader_parameter("density", grain)
	material.set_shader_parameter("roughness", rough)
	material.set_shader_parameter("depth", depth)
	material.set_shader_parameter("planar", planar)
	return material


static func foliage(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF
	material.set_shader_parameter("tint", color)
	return material


static func branch(points: PackedVector3Array, radii: PackedFloat32Array, sides := 7, bark_phase := -1.0,
		upright_rings := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for index in range(points.size()):
		var tangent := Vector3.UP if upright_rings else (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]).normalized()
		var reference := Vector3.RIGHT if absf(tangent.dot(Vector3.UP)) > 0.84 else Vector3.UP
		var axis := tangent.cross(reference).normalized()
		var across := tangent.cross(axis)
		var ring := PackedVector3Array()
		for side in range(sides):
			var angle := TAU * float(side) / sides
			var radial := axis * cos(angle) + across * sin(angle)
			var shape := 1.0 + 0.095 * sin(angle * 3.0 + index)
			if bark_phase >= 0.0:
				shape = 1.0 + 0.12 * sin(angle * 3.0 + bark_phase + index * 0.29)
				shape += 0.065 * cos(angle * 7.0 + bark_phase * 1.9 - index * 0.46)
			ring.append(points[index] + radial * radii[index] * shape)
		rings.append(ring)
	for index in range(rings.size() - 1):
		for side in range(sides):
			var after := (side + 1) % sides
			var a := rings[index][side]
			var b := rings[index][after]
			var c := rings[index + 1][after]
			var d := rings[index + 1][side]
			for point in [a, d, b, b, d, c]:
				tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


static func stump() -> Array[ArrayMesh]:
	var bark := SurfaceTool.new()
	var cut := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	cut.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 48
	const LEVELS := [Vector2(-0.15, 1.36), Vector2(0.13, 1.30), Vector2(0.38, 1.17),
		Vector2(0.79, 1.04), Vector2(1.09, 1.02), Vector2(1.16, 1.0)]
	for index in range(SIDES):
		var first := TAU * index / SIDES
		var next := TAU * (index + 1) / SIDES
		for level in range(LEVELS.size() - 1):
			var a := _stump_rim(first, LEVELS[level], level)
			var b := _stump_rim(next, LEVELS[level], level)
			var c := _stump_rim(next, LEVELS[level + 1], level + 1)
			var d := _stump_rim(first, LEVELS[level + 1], level + 1)
			for point in [a, d, b, b, d, c]:
				bark.add_vertex(point)
		var outer_a := _stump_rim(first, LEVELS[-1], LEVELS.size() - 1)
		var outer_b := _stump_rim(next, LEVELS[-1], LEVELS.size() - 1)
		var inner_a := outer_a.lerp(Vector3(0, 1.135, 0), 0.11)
		var inner_b := outer_b.lerp(Vector3(0, 1.135, 0), 0.11)
		for point in [outer_a, inner_a, outer_b, outer_b, inner_a, inner_b]:
			bark.add_vertex(point)
		for point in [Vector3(0.06, 1.140, -0.02), inner_b, inner_a]:
			cut.add_vertex(point)
	bark.index()
	bark.generate_normals()
	cut.index()
	cut.generate_normals()
	return [bark.commit(), cut.commit()]


static func _stump_rim(angle: float, level: Vector2, height: int) -> Vector3:
	var irregular := 1.0 + sin(angle * 3.0 + 0.58) * 0.09 + sin(angle * 7.0 - height * 0.14) * 0.049
	irregular += sin(angle * 17.0 + height * 0.51) * 0.023
	var chip := pow(maxf(0.0, cos(angle * 5.0 + 0.44)), 7.0) * 0.087
	var edge := clampf((level.x - 0.9) * 3.8, 0.0, 1.0) * (sin(angle * 11.0) * 0.032 - chip)
	return Vector3(sin(angle) * level.y * irregular, level.x + edge, cos(angle) * level.y * irregular * 0.91)


static func leaf() -> ArrayMesh:
	var tip := Vector3(0.0, 1.0, 0.08)
	var foot := Vector3.ZERO
	var ridge := Vector3(0.0, 0.51, 0.16)
	var left := Vector3(-0.29, 0.43, -0.02)
	var right := Vector3(0.29, 0.43, -0.02)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex: Vector3 in [foot, left, ridge, left, tip, ridge, ridge, tip, right, ridge, right, foot]:
		tool.set_uv(Vector2(vertex.x + 0.5, vertex.y))
		tool.add_vertex(vertex)
	tool.generate_normals()
	return tool.commit()


static func broadleaf() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const WIDTHS := [0.012, 0.145, 0.252, 0.294, 0.262, 0.179, 0.083, 0.002]
	for band in range(WIDTHS.size() - 1):
		var low := float(band) / float(WIDTHS.size() - 1)
		var high := float(band + 1) / float(WIDTHS.size() - 1)
		for side: int in [-1, 1]:
			var a := Vector3(sin(low * PI) * 0.037, low, sin(low * PI) * 0.123 + low * 0.07)
			var b := Vector3(sin(high * PI) * 0.037, high, sin(high * PI) * 0.123 + high * 0.07)
			var edge_a := Vector3(a.x + side * WIDTHS[band], low, a.z - WIDTHS[band] * 0.49)
			var edge_b := Vector3(b.x + side * WIDTHS[band + 1], high, b.z - WIDTHS[band + 1] * 0.48)
			var triangle := [a, b, edge_a, b, edge_b, edge_a] if side > 0 else [a, edge_a, b, b, edge_a, edge_b]
			for point: Vector3 in triangle:
				tool.set_uv(Vector2(point.x - sin(point.y * PI) * 0.037 + 0.5, point.y))
				tool.add_vertex(point)
	tool.index()
	tool.generate_normals()
	return tool.commit()


static func grass_tuft() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(7):
		var yaw := blade * 2.4
		var out := Vector3(cos(yaw), 0.0, sin(yaw))
		var half_width := Vector3(-out.z, 0.0, out.x) * (0.023 + blade * 0.002)
		var start := out * (0.014 + blade * 0.012)
		var elbow := start + Vector3.UP * (0.18 + blade * 0.021) + out * 0.055
		var tip := elbow + Vector3.UP * (0.14 - blade * 0.009) + out * (0.082 + blade * 0.014)
		var points := [start - half_width, start + half_width, elbow - half_width * 0.73,
			start + half_width, elbow + half_width * 0.73, elbow - half_width * 0.73,
			elbow - half_width * 0.73, elbow + half_width * 0.73, tip]
		for point: Vector3 in points:
			tool.set_uv(Vector2(0.5 + (point - start).dot(half_width.normalized()) * 14.0, clampf(point.y / tip.y, 0.0, 1.0)))
			tool.add_vertex(point)
	tool.generate_normals()
	return tool.commit()


static func floor_sprig(leaf_mesh: ArrayMesh) -> ArrayMesh:
	var plant := SurfaceTool.new()
	plant.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stem in range(4):
		var yaw := stem * 2.40 + 0.33
		var outward := Vector3(sin(yaw), 0.0, cos(yaw))
		var height := 0.16 + 0.037 * stem
		var tip := outward * (0.17 + 0.019 * stem) + Vector3.UP * height
		var stalk := branch([Vector3(-0.02, -0.02, 0), tip * 0.54 + Vector3.UP * 0.047, tip],
			[0.011, 0.009, 0.0035], 5)
		plant.append_from(stalk, 0, Transform3D.IDENTITY)
		for hand in range(3):
			var tilt := PI / 2.0 - 0.19 + 0.09 * hand
			var axis := Basis.from_euler(Vector3(tilt, yaw + (hand - 1) * 0.94, 0.0))
			var span := 0.125 if hand == 1 else 0.094
			plant.append_from(leaf_mesh, 0, Transform3D(axis.scaled_local(Vector3.ONE * span), tip))
	return plant.commit()


static func moss_cushion() -> ArrayMesh:
	var lobes := SurfaceTool.new()
	lobes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dome := SphereMesh.new()
	dome.radial_segments = 8
	dome.rings = 4
	for i in range(6):
		var angle := 2.4 * i
		var spread := 0.10 + 0.072 * i
		var center := Vector3(sin(angle) * spread, -0.027, cos(angle) * spread)
		var size := Vector3(0.61 - 0.031 * i, 0.38 + sin(angle) * 0.07, 0.56 - 0.024 * i)
		lobes.append_from(dome, 0, Transform3D(Basis(Vector3.UP, angle).scaled_local(size), center))
	return lobes.commit()


static func frond(leaves: ArrayMesh) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(5):
		var age := float(index) / 5.0
		for side: float in [-1, 1]:
			var leaf_size := Vector3.ONE * lerpf(0.48, 0.16, age)
			var basis := Basis.from_euler(Vector3(age * 0.44, 0.09 * side, side * (1.08 - age * 0.29)))
			var point := Vector3(0, 0.14 + age * 0.76, 0.25 * age * age)
			tool.append_from(leaves, 0, Transform3D(basis.scaled(leaf_size), point))
	tool.append_from(leaves, 0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.32), Vector3(0, 0.86, 0.25)))
	return tool.commit()
