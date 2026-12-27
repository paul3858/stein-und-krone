extends RefCounted
## Static, batched ornament for the stone menu composition only.

static func add_details(parent: Node3D, king: Node3D) -> void:
	var cloth := _surface()
	var brass := _surface()
	var enamel := _surface()
	var glaze := _surface()
	for x: float in [-8.04, -4.02, 4.02, 8.04]:
		_banner(cloth, brass, enamel, Vector3(x, 3.60, -13.91))
	_board_border(brass)
	_arch_inlays(glaze, brass)
	var fabric := _material(Color("#246066"), 0.05, 0.73)
	fabric.emission_enabled = true
	fabric.emission = Color("#246066")
	fabric.emission_energy_multiplier = 0.055
	_add_mesh(parent, cloth, fabric, "Königliche Banner")
	_add_mesh(parent, enamel, _material(Color("#163538"), 0.18, 0.39), "Wappenschmelz")
	var turquoise := _material(Color("#367e81"), 0.22, 0.42)
	turquoise.emission_enabled = true
	turquoise.emission = Color("#298689")
	turquoise.emission_energy_multiplier = 0.22
	_add_mesh(parent, glaze, turquoise, "Türkise Bogeneinlagen")
	var gold := _material(Color("#d1a85f"), 0.72, 0.28)
	gold.emission_enabled = true
	gold.emission = Color("#b88943")
	gold.emission_energy_multiplier = 0.10
	_add_mesh(parent, brass, gold, "Goldarbeiten")
	var inlays := _surface()
	_king_inlays(inlays)
	_add_mesh(king, inlays, gold, "Goldene Einlagen")


static func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


static func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = rough
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _add_mesh(parent: Node3D, surface: SurfaceTool, material: Material, label: String) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = surface.commit()
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


static func _triangle(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(facing) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for point: Vector3 in [a, b, c]:
		s.set_normal(normal)
		s.add_vertex(point)


static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	_triangle(s, a, b, c, facing)
	_triangle(s, a, c, d, facing)


static func _cloth(at: Vector3, u: float, v: float) -> Vector3:
	var edge := absf(2.0 * u - 1.0) * smoothstep(0.76, 1.0, v) * 0.52
	var fold := sin(u * TAU * 3.0 + v * 0.45) * sin(PI * u) * 0.048
	return at + Vector3((u - 0.5) * 1.92, -v * 3.55 + edge, fold)


static func _banner(cloth: SurfaceTool, brass: SurfaceTool, enamel: SurfaceTool, at: Vector3) -> void:
	for row in range(20):
		for col in range(16):
			var u := float(col) / 16.0
			var v := float(row) / 20.0
			_quad(cloth, _cloth(at, u, v), _cloth(at, u + 1.0 / 16.0, v),
				_cloth(at, u + 1.0 / 16.0, v + 1.0 / 20.0), _cloth(at, u, v + 1.0 / 20.0), Vector3.BACK)
	# Paired woven gold hems follow the folds and pointed edge.
	for u: float in [0.026, 0.061, 0.923, 0.958]:
		for row in range(20):
			var v := float(row) / 20.0
			var lift := Vector3.BACK * 0.009
			_quad(brass, _cloth(at, u, v) + lift, _cloth(at, u + 0.012, v) + lift,
				_cloth(at, u + 0.012, v + 0.05) + lift, _cloth(at, u, v + 0.05) + lift, Vector3.BACK)
	for col in range(16):
		var u := float(col) / 16.0
		var lift := Vector3.BACK * 0.009
		_quad(brass, _cloth(at, u, 0.961) + lift, _cloth(at, u + 1.0 / 16.0, 0.961) + lift,
			_cloth(at, u + 1.0 / 16.0, 0.973) + lift, _cloth(at, u, 0.973) + lift, Vector3.BACK)
	# Raised shield and crown, with leaf-shaped metalwork on either side.
	var center := at + Vector3(0, -1.80, 0.085)
	var shield := [Vector2(-0.43, 0.45), Vector2(0.43, 0.45), Vector2(0.40, -0.02),
		Vector2(0.25, -0.32), Vector2(0, -0.54), Vector2(-0.25, -0.32), Vector2(-0.40, -0.02)]
	_polygon(brass, center, shield, 1.0)
	_polygon(enamel, center + Vector3.BACK * 0.014, shield, 0.89)
	var crown := [Vector2(-0.26, 0.10), Vector2(-0.20, -0.13), Vector2(0.20, -0.13), Vector2(0.26, 0.10),
		Vector2(0.12, 0.01), Vector2(0, 0.23), Vector2(-0.12, 0.01)]
	_polygon(brass, center + Vector3(0, 0.03, 0.028), crown, 0.85)
	_leaf(brass, center + Vector3(0, -0.31, 0.031), Vector2(0, 0.10), 0.056)
	for side: float in [-1.0, 1.0]:
		for index in range(5):
			var y := -0.48 + float(index) * 0.18
			var px := side * (0.50 + 0.18 * sin(PI * float(index) / 5.0))
			_leaf(brass, center + Vector3(px, y, 0.01), Vector2(side * 0.13, 0.16), 0.050)


static func _polygon(s: SurfaceTool, at: Vector3, outline: Array, scale: float) -> void:
	for i in range(outline.size()):
		var a: Vector2 = outline[i] * scale
		var b: Vector2 = outline[(i + 1) % outline.size()] * scale
		_triangle(s, at, at + Vector3(a.x, a.y, 0), at + Vector3(b.x, b.y, 0), Vector3.BACK)


static func _leaf(s: SurfaceTool, at: Vector3, direction: Vector2, width: float) -> void:
	var side := Vector2(-direction.y, direction.x).normalized() * width
	var mid := direction * 0.47
	var left := mid + side
	var right := mid - side
	var a := at + Vector3(direction.x, direction.y, 0)
	var l := at + Vector3(left.x, left.y, 0)
	var r := at + Vector3(right.x, right.y, 0)
	var ridge := at + Vector3(mid.x, mid.y, width * 0.28)
	for edge: Array in [[at, l], [l, a], [a, r], [r, at]]:
		_triangle(s, edge[0], edge[1], ridge, Vector3.BACK)


static func _board_border(s: SurfaceTool) -> void:
	# The coordinate labels at 4.27 remain clear.
	for side in range(4):
		var rotation := Basis(Vector3.UP, PI * float(side) * 0.5)
		for step in range(17):
			var x := -4.0 + float(step) * 0.5
			var center := Vector3(x, -0.008, 4.46)
			var pts := [center + Vector3(0.056, 0, 0), center + Vector3(0, 0, 0.029),
				center + Vector3(-0.056, 0, 0), center + Vector3(0, 0, -0.029)]
			_quad(s, rotation * pts[0], rotation * pts[1], rotation * pts[2], rotation * pts[3], Vector3.UP)


static func _arch_inlays(glaze: SurfaceTool, gold: SurfaceTool) -> void:
	# Glazed strips sit on the back arcade, far behind the playing surface.
	for x: float in [-8.04, -4.02, 0.0, 4.02, 8.04]:
		var center := Vector3(x, -1.10, -14.12)
		for i in range(16):
			var a := PI * (float(i) + 0.07) / 16.0
			var b := PI * (float(i) + 0.93) / 16.0
			_quad(glaze, center + _arch_point(a, 1.58), center + _arch_point(b, 1.58),
				center + _arch_point(b, 1.70), center + _arch_point(a, 1.70), Vector3.BACK)
			_quad(gold, center + _arch_point(a, 1.72), center + _arch_point(b, 1.72),
				center + _arch_point(b, 1.738), center + _arch_point(a, 1.738), Vector3.BACK)


static func _arch_point(angle: float, radius: float) -> Vector3:
	return Vector3(cos(angle) * radius, sin(angle) * radius * 0.88, 0.0)


static func _radius(y: float) -> float:
	var profile := [Vector2(0.237, 0.18), Vector2(0.201, 0.238), Vector2(0.146, 0.336),
		Vector2(0.124, 0.506), Vector2(0.176, 0.593), Vector2(0.230, 0.619)]
	for i in range(1, profile.size()):
		var a: Vector2 = profile[i - 1]
		var b: Vector2 = profile[i]
		if y <= b.y:
			return lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, y), 0, 1))
	return profile[-1].x


static func _king_point(angle: float, y: float, lift: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle)) * (_radius(y) + lift) + Vector3.UP * y


static func _king_inlays(s: SurfaceTool) -> void:
	_crown_bands(s)
	for y: float in [0.244, 0.258, 0.572, 0.586]:
		for i in range(64):
			var a := TAU * float(i) / 64.0
			var b := TAU * float(i + 1) / 64.0
			_quad(s, _king_point(a, y, 0.0025), _king_point(b, y, 0.0025),
				_king_point(b, y + 0.004, 0.0025), _king_point(a, y + 0.004, 0.0025),
				Vector3(sin((a + b) * 0.5), 0, cos((a + b) * 0.5)))
	for stem in range(4):
		var angle := TAU * (float(stem) + 0.5) / 4.0
		for i in range(15):
			var t := float(i) / 15.0
			var u := float(i + 1) / 15.0
			var a := angle + sin(t * TAU * 0.8) * 0.20
			var b := angle + sin(u * TAU * 0.8) * 0.20
			var y := lerpf(0.278, 0.553, t)
			var z := lerpf(0.278, 0.553, u)
			_quad(s, _king_point(a - 0.018, y, 0.003), _king_point(a + 0.018, y, 0.003),
				_king_point(b + 0.018, z, 0.003), _king_point(b - 0.018, z, 0.003),
				Vector3(sin(angle), 0, cos(angle)))
		for i in range(4):
			var y := 0.31 + float(i) * 0.057
			var sign_side := 1.0 if i % 2 == 0 else -1.0
			var a := angle + sin((y - 0.278) / 0.275 * TAU * 0.8) * 0.20
			var root := _king_point(a, y, 0.003)
			var tip := _king_point(a + sign_side * 0.23, y + 0.032, 0.003)
			var left := _king_point(a + sign_side * 0.07, y + 0.026, 0.003)
			var right := _king_point(a + sign_side * 0.16, y + 0.007, 0.003)
			var ridge := _king_point(a + sign_side * 0.11, y + 0.018, 0.006)
			var face := Vector3(sin(a), 0, cos(a))
			for edge: Array in [[root, left], [left, tip], [tip, right], [right, root]]:
				_triangle(s, edge[0], edge[1], ridge, face)


static func _crown_bands(s: SurfaceTool) -> void:
	# Four slender metal ribs follow the dome toward the existing cross.
	for rib in range(4):
		var angle := PI / 8.0 + TAU * float(rib) / 4.0
		for step in range(20):
			var t := float(step) / 20.0
			var u := float(step + 1) / 20.0
			var a := _crown_center(angle, t)
			var b := _crown_center(angle, u)
			var tangent := (b - a).normalized()
			var side := Vector3(cos(angle), 0.0, -sin(angle))
			var up := tangent.cross(side).normalized()
			var thickness := lerpf(0.0075, 0.0055, t)
			for edge in range(8):
				var first := TAU * float(edge) / 8.0
				var next := TAU * float(edge + 1) / 8.0
				var v := (side * cos(first) + up * sin(first)) * thickness
				var w := (side * cos(next) + up * sin(next)) * thickness
				_quad(s, a + v, b + v, b + w, a + w, (v + w).normalized())


static func _crown_center(angle: float, t: float) -> Vector3:
	var y := lerpf(0.864, 1.050, t)
	var profile := [Vector2(0.244, 0.851), Vector2(0.225, 0.903), Vector2(0.196, 0.943),
		Vector2(0.092, 0.977), Vector2(0.038, 1.050)]
	var radius := 0.038
	for i in range(1, profile.size()):
		var a: Vector2 = profile[i - 1]
		var b: Vector2 = profile[i]
		if y <= b.y:
			radius = lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, y), 0.0, 1.0))
			break
	return Vector3(sin(angle), 0.0, cos(angle)) * (radius + 0.003) + Vector3.UP * y
