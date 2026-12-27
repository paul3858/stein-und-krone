extends RefCounted

## Raised, faceted ornament for the five original sets. One mesh per figure.
static func decorate(model: Node3D, symbol: String, trim: Material, style: String) -> void:
	var kind := symbol.to_lower()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := {"p": 0.337, "n": 0.250, "b": 0.408, "r": 0.423, "q": 0.439, "k": 0.476}[kind] as float
	var count: int = 4 if kind in ["r", "k"] else 3
	if style == "clock":
		for angle: float in [0.0, PI]:
			_gear(surface, angle, center, kind, 0.089 if kind == "p" else 0.105)
			if kind in ["q", "k", "r"]:
				_gear(surface, angle + 0.64, center + 0.105, kind, 0.057)
	else:
		for i in range(count):
			var angle := TAU * float(i) / count + (0.32 if kind == "n" else 0.0)
			match style:
				"stone":
					_plate(surface, angle, center - 0.056, kind, [Vector2(-0.085,-0.047), Vector2(0.085,-0.047), Vector2(0.074,0.037), Vector2(0,0.062), Vector2(-0.074,0.037)], 0.029)
					_plate(surface, angle, center + 0.063, kind, [Vector2(-0.060,-0.030), Vector2(0,-0.043), Vector2(0.060,-0.030), Vector2(0.037,0.030), Vector2(-0.037,0.030)], 0.021)
				"forest":
					_plate(surface, angle, center, kind, [Vector2(-0.040,-0.139), Vector2(0.012,-0.092), Vector2(0.065,0.037), Vector2(0.035,0.115), Vector2(-0.013,0.155), Vector2(-0.056,0.051), Vector2(-0.053,-0.043)], 0.035)
					_plate(surface, angle + 0.46, center - 0.050, kind, [Vector2(-0.036,-0.070), Vector2(0.025,-0.025), Vector2(0.052,0.054), Vector2(-0.010,0.020)], 0.024)
				"forge":
					for row in range(2):
						_plate(surface, angle, center - 0.059 + row * 0.099, kind, [Vector2(-0.078,0.026), Vector2(0,-0.035), Vector2(0.078,0.026), Vector2(0.069,0.058), Vector2(0,0.008), Vector2(-0.069,0.058)], 0.037)
				"winter":
					_plate(surface, angle, center, kind, [Vector2(-0.056,-0.101), Vector2(0,-0.145), Vector2(0.056,-0.101), Vector2(0.046,0.053), Vector2(0,0.149), Vector2(-0.046,0.053)], 0.047)
					_plate(surface, angle + 0.54, center - 0.023, kind, [Vector2(-0.028,-0.073), Vector2(0.027,-0.056), Vector2(0.040,0.020), Vector2(-0.019,0.083)], 0.027)
	var part := MeshInstance3D.new()
	part.name = "Figurenrelief"
	part.mesh = surface.commit()
	part.material_override = trim
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(part)

static func _radius(y: float, kind: String) -> float:
	var r := {"p": 0.118, "n": 0.198, "b": 0.108, "r": 0.208, "q": 0.149, "k": 0.153}[kind] as float
	if kind == "n":
		return maxf(0.155, 0.212 - (y - 0.20) * 0.32)
	return maxf(0.09, r + ({"p": -0.22, "b": -0.18, "r": -0.04, "q": -0.20, "k": -0.20}[kind] as float) * (y - {"p": 0.337, "b": 0.408, "r": 0.423, "q": 0.439, "k": 0.476}[kind] as float))

static func _point(angle: float, x: float, y: float, depth: float, kind: String) -> Vector3:
	var r := _radius(y, kind)
	var a := angle + x / r
	return Vector3(sin(a), 0, cos(a)) * (r + 0.012 + depth) + Vector3.UP * y

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for p: Vector3 in [a, c, b]:
		s.set_normal(normal)
		s.add_vertex(p)

static func _plate(s: SurfaceTool, angle: float, y: float, kind: String, outline: Array, height: float) -> void:
	if kind == "n":
		outline = outline.map(func(p: Vector2) -> Vector2: return Vector2(p.x, p.y * 0.45))
		height *= 0.72
	var middle := Vector2.ZERO
	for p: Vector2 in outline:
		middle += p
	middle /= float(outline.size())
	var peak := _point(angle, middle.x, y + middle.y, height, kind)
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		_tri(s, _point(angle, a.x, y + a.y, 0, kind), _point(angle, b.x, y + b.y, 0, kind), peak)

static func _gear(s: SurfaceTool, angle: float, y: float, kind: String, radius: float) -> void:
	var teeth := 10
	for i in range(teeth * 4):
		var a := TAU * float(i) / (teeth * 4)
		var b := TAU * float(i + 1) / (teeth * 4)
		var ra := radius * (1.0 if i % 4 in [1, 2] else 0.81)
		var rb := radius * (1.0 if (i + 1) % 4 in [1, 2] else 0.81)
		var p := _point(angle, cos(a) * ra, y + sin(a) * ra, 0.015, kind)
		var q := _point(angle, cos(b) * rb, y + sin(b) * rb, 0.015, kind)
		var u := _point(angle, cos(a) * radius * 0.48, y + sin(a) * radius * 0.48, 0.026, kind)
		var v := _point(angle, cos(b) * radius * 0.48, y + sin(b) * radius * 0.48, 0.026, kind)
		_tri(s, p, q, v)
		_tri(s, p, v, u)
	for i in range(3):
		var a := TAU * float(i) / 3.0
		var d := Vector2(cos(a), sin(a))
		var t := Vector2(-d.y, d.x)
		_plate(s, angle, y, kind, [t * radius * 0.15, d * radius * 0.60 + t * radius * 0.12, d * radius * 0.60 - t * radius * 0.12, -t * radius * 0.15], 0.038)
