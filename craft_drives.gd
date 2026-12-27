extends RefCounted

# A hollow toothed wheel with a separate machined axle and room for spokes.
static func gear(radius: float, teeth: int, thickness: float, opening := 0.49) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var half := thickness * 0.5
	var steps := teeth * 6
	for step in range(steps):
		var a := TAU * step / steps
		var b := TAU * (step + 1) / steps
		var outer: Array[float] = [_tooth(step % 6), _tooth((step + 1) % 6)]
		var first := Vector3(cos(a), sin(a), 0.0) * radius
		var next := Vector3(cos(b), sin(b), 0.0) * radius
		var f0 := first * outer[0] + Vector3.BACK * half
		var f1 := next * outer[1] + Vector3.BACK * half
		var i0 := first * opening + Vector3.BACK * half
		var i1 := next * opening + Vector3.BACK * half
		var back := Vector3.FORWARD * thickness
		_quad(mesh, i0, i1, f1, f0)
		_quad(mesh, f0 + back, f1 + back, i1 + back, i0 + back)
		_quad(mesh, f0, f1, f1 + back, f0 + back)
		_quad(mesh, i0 + back, i1 + back, i1, i0)
	mesh.generate_normals()
	return mesh.commit()


static func _tooth(step: int) -> float:
	return 0.84 if step < 2 or step == 5 else 1.0


static func spring() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 42
	const SIDES := 6
	for step in range(STEPS):
		var a := TAU * 2.5 * float(step) / STEPS
		var b := TAU * 2.5 * float(step + 1) / STEPS
		for side in range(SIDES):
			var start := TAU * float(side) / SIDES
			var finish := TAU * float(side + 1) / SIDES
			_quad(mesh, _wire(a, start), _wire(b, start), _wire(b, finish), _wire(a, finish))
	mesh.generate_normals()
	return mesh.commit()


static func _wire(phase: float, angle: float) -> Vector3:
	var radius := 0.66 + cos(angle) * 0.105
	return Vector3(cos(phase) * radius, (phase / (2.5 * TAU) - 0.5) * 1.52 + sin(angle) * 0.105,
		sin(phase) * radius)


static func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		mesh.add_vertex(point)

