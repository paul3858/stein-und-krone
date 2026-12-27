extends RefCounted
## Film-only carved chess pieces. Dimensions are measured from the plinth at y=0.
## +Z is the front. Geometry and materials are shared between instances.

const PALETTE := {
	"stone": [Color("#d6c6a9"), Color("#35454e"), Color("#b08c54"), Color("#748c91")],
	"forest": [Color("#dfbf85"), Color("#334c35"), Color("#b39553"), Color("#75a56b")],
	"forge": [Color("#e2b78a"), Color("#493b3b"), Color("#bf7445"), Color("#eb8c43")],
	"winter": [Color("#e0eef0"), Color("#3d596b"), Color("#85b7c8"), Color("#9bdff3")],
	"clockwork": [Color("#e1c994"), Color("#37484e"), Color("#bb8949"), Color("#66bac1")],
	"coral": [Color("#ead0b8"), Color("#355c63"), Color("#bd8977"), Color("#69c8b3")],
	"astral": [Color("#e3d6c1"), Color("#393450"), Color("#a897d5"), Color("#90a9e3")],
	"porcelain": [Color("#e9dfc8"), Color("#344769"), Color("#6289b1"), Color("#cb925e")],
	"jade": [Color("#d9d7af"), Color("#33574d"), Color("#91ad78"), Color("#d0ae62")],
	"aurora": [Color("#d8e6e1"), Color("#365660"), Color("#77a8ac"), Color("#92e8bd")],
}

const BASE := [
	Vector2(0.001, 0), Vector2(0.216, 0), Vector2(0.240, 0.012),
	Vector2(0.248, 0.029), Vector2(0.248, 0.046), Vector2(0.238, 0.058),
	Vector2(0.228, 0.068), Vector2(0.225, 0.081), Vector2(0.238, 0.092),
	Vector2(0.239, 0.108), Vector2(0.225, 0.121), Vector2(0.206, 0.134),
	Vector2(0.192, 0.153), Vector2(0.178, 0.173), Vector2(0.163, 0.193),
	Vector2(0.154, 0.211), Vector2(0.150, 0.229),
]

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}

static func create(kind: String, skin: String, light_side: bool) -> Node3D:
	var k := kind.to_upper()
	if not k in ["P", "N", "B", "R", "Q", "K"]:
		k = "P"
	var theme := skin if PALETTE.has(skin) else "stone"
	var key := k + "|" + theme
	if not _meshes.has(key):
		var path := "res://cinematics/sculptures/%s_%s.res" % [theme, k.to_lower()]
		var baked := ResourceLoader.load(path) as ArrayMesh if ResourceLoader.exists(path) else null
		# The procedural fallback supports editing and regenerating the assets.
		_meshes[key] = baked if baked != null else _build(k, theme)
	var mats := _get_materials(theme, light_side)
	var root := Node3D.new()
	root.name = "FilmPiece" + k
	var cached: Variant = _meshes[key]
	if cached is ArrayMesh:
		var baked := cached as ArrayMesh
		var part := MeshInstance3D.new()
		part.name = "Carving"
		part.mesh = baked
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var names := ["Carving", "Inlay", "Recess", "Setting"]
		for i in range(baked.get_surface_count()):
			var slot := names.find(baked.surface_get_name(i))
			if slot >= 0:
				part.set_surface_override_material(i, mats[slot])
		root.add_child(part)
		return root
	var shapes: Array = cached
	for i in range(shapes.size()):
		var shape: Mesh = shapes[i]
		if shape == null or shape.get_surface_count() == 0:
			continue
		var part := MeshInstance3D.new()
		part.name = ["Carving", "Inlay", "Recess", "Setting"][i]
		part.mesh = shape
		part.material_override = mats[i]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(part)
	return root

static func _get_materials(theme: String, light_side: bool) -> Array:
	var key := theme + ("|light" if light_side else "|dark")
	if _materials.has(key):
		return _materials[key]
	var colors: Array = PALETTE[theme]
	var body := StandardMaterial3D.new()
	body.albedo_color = colors[0] if light_side else colors[1]
	body.metallic = 0.57 if theme in ["clockwork", "forge", "stone", "jade"] else 0.29
	body.roughness = 0.30 if theme in ["porcelain", "winter", "jade"] else 0.43
	# Existing local surface maps add fine detail in the close-up.
	var normal_path := "res://cinematics/surfaces/%s_normal.png" % theme
	# The clockwork map contains parallel grooves which alias into scanlines on
	# small polished pieces. Its machined relief is already modelled in geometry.
	if theme != "clockwork" and ResourceLoader.exists(normal_path):
		body.normal_enabled = true
		body.normal_texture = load(normal_path) as Texture2D
		body.normal_scale = 0.23
		body.uv1_triplanar = true
		body.uv1_scale = Vector3.ONE * 2.8
	var inlay := StandardMaterial3D.new()
	inlay.albedo_color = colors[2].lightened(0.13) if not light_side else colors[2]
	inlay.metallic = 0.72 if theme != "forest" else 0.41
	inlay.roughness = 0.30
	var recess := StandardMaterial3D.new()
	recess.albedo_color = Color("#283136") if light_side else Color("#1b272d")
	recess.metallic = 0.38
	recess.roughness = 0.48
	var gem := StandardMaterial3D.new()
	gem.albedo_color = colors[3]
	gem.metallic = 0.48
	gem.roughness = 0.21
	var result := [body, inlay, recess, gem]
	_materials[key] = result
	return result

static func _surface() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func _build(kind: String, theme: String) -> Array:
	var body := _surface()
	var inlay := _surface()
	var recess := _surface()
	var gem := _surface()
	var profile: Array = BASE.duplicate()
	match kind:
		"P":
			profile.append_array([Vector2(0.129,0.250),Vector2(0.110,0.285),Vector2(0.090,0.350),
				Vector2(0.085,0.445),Vector2(0.094,0.522),Vector2(0.121,0.574),
				Vector2(0.153,0.592),Vector2(0.155,0.611),Vector2(0.123,0.631),Vector2(0.074,0.640)])
		"N":
			profile.append_array([Vector2(0.139,0.244),Vector2(0.145,0.263),Vector2(0.137,0.286),
				Vector2(0.109,0.299),Vector2(0.101,0.323),Vector2(0.100,0.352),Vector2(0.001,0.354)])
		"B":
			profile.append_array([Vector2(0.128,0.252),Vector2(0.098,0.321),Vector2(0.076,0.440),
				Vector2(0.079,0.550),Vector2(0.105,0.617),Vector2(0.143,0.634),
				Vector2(0.148,0.653),Vector2(0.123,0.673),Vector2(0.080,0.690),
				Vector2(0.107,0.732),Vector2(0.115,0.776),Vector2(0.095,0.822),
				Vector2(0.057,0.878),Vector2(0.018,0.930),Vector2(0.001,0.942)])
		"R":
			profile.append_array([Vector2(0.141,0.247),Vector2(0.135,0.282),Vector2(0.128,0.345),
				Vector2(0.125,0.546),Vector2(0.130,0.648),Vector2(0.159,0.681),
				Vector2(0.173,0.704),Vector2(0.176,0.727),Vector2(0.162,0.743),
				Vector2(0.167,0.788),Vector2(0.165,0.809),Vector2(0.105,0.811),Vector2(0.001,0.810)])
		"Q":
			profile.append_array([Vector2(0.132,0.250),Vector2(0.105,0.314),Vector2(0.078,0.440),
				Vector2(0.082,0.566),Vector2(0.104,0.642),Vector2(0.141,0.664),
				Vector2(0.147,0.685),Vector2(0.134,0.702),Vector2(0.113,0.724),
				Vector2(0.127,0.770),Vector2(0.157,0.810),Vector2(0.159,0.833),
				Vector2(0.118,0.839),Vector2(0.001,0.839)])
		"K":
			profile.append_array([Vector2(0.134,0.249),Vector2(0.105,0.315),Vector2(0.082,0.441),
				Vector2(0.087,0.575),Vector2(0.114,0.650),Vector2(0.149,0.672),
				Vector2(0.152,0.692),Vector2(0.130,0.713),Vector2(0.109,0.728),
				Vector2(0.132,0.759),Vector2(0.142,0.794),Vector2(0.120,0.825),
				Vector2(0.076,0.844),Vector2(0.001,0.846)])
	_lathe(body, profile, 32)
	# Crisp mouldings follow the silhouette, with distinct metallic collars.
	for band: Array in [[0.238,0.051,0.008],[0.229,0.088,0.006],[0.229,0.116,0.005],
			[0.161,0.207,0.005],[0.150,0.231,0.006]]:
		_ring(inlay, float(band[0]), float(band[1]), float(band[2]), 32)
	_ring(recess, 0.225, 0.075, 0.004, 32)
	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var mark := _radial(0.237, angle, 0.037)
		_oval(inlay, mark, Vector3(0.011,0.010,0.011))
	_match_top(kind, body, inlay, recess, gem)
	_theme_marks(inlay, gem, theme)
	if kind != "N":
		_body_carving(inlay, gem, profile, kind, theme)
	return [body.commit(), inlay.commit(), recess.commit(), gem.commit()]

static func _match_top(kind: String, body: SurfaceTool, inlay: SurfaceTool,
		recess: SurfaceTool, gem: SurfaceTool) -> void:
	match kind:
		"P":
			_ring(inlay, 0.139, 0.606, 0.008, 32)
			_oval(body, Vector3(0,0.787,0), Vector3(0.321,0.324,0.321))
			_ring(inlay, 0.087, 0.645, 0.006, 24)
		"B":
			_ring(inlay, 0.143, 0.650, 0.007, 32)
			_ring(inlay, 0.085, 0.689, 0.005, 24)
			# An oblique dark inlay describes the mitre's split.
			_stroke(recess, [Vector3(-0.066,0.758,0.089),Vector3(-0.028,0.792,0.104),
				Vector3(0.015,0.830,0.083),Vector3(0.047,0.859,0.050)], 0.009)
			_oval(inlay, Vector3(0,0.945,0), Vector3(0.052,0.061,0.052))
		"R":
			_ring(inlay, 0.169, 0.730, 0.008, 32)
			_ring(inlay, 0.158, 0.803, 0.006, 32)
			for i in range(6):
				var a := TAU * float(i) / 6.0
				_sector(body, 0.110, 0.166, 0.804, 0.968, a - 0.26, a + 0.26, 4)
				_sector(inlay, 0.113, 0.168, 0.947, 0.960, a - 0.25, a + 0.25, 4)
		"Q":
			_ring(inlay, 0.146, 0.689, 0.009, 32)
			_ring(inlay, 0.150, 0.824, 0.007, 32)
			for i in range(8):
				var a := TAU * float(i) / 8.0
				var p0 := _radial(0.122, a, 0.828)
				var p1 := _radial(0.161, a, 0.929)
				_stroke(body, [p0, p1], 0.019)
				_oval(inlay, p1, Vector3.ONE * 0.048)
				_oval(gem, p1 + Vector3.UP * 0.010, Vector3.ONE * 0.026)
			_oval(body, Vector3(0,0.866,0), Vector3(0.092,0.080,0.092))
		"K":
			_ring(inlay, 0.149, 0.694, 0.008, 32)
			_ring(inlay, 0.134, 0.790, 0.006, 32)
			_oval(inlay, Vector3(0,0.845,0), Vector3(0.091,0.074,0.091))
			_cube(body, Vector3(0,0.921,0), Vector3(0.038,0.151,0.043))
			_cube(body, Vector3(0,0.933,0), Vector3(0.126,0.038,0.043))
			_oval(gem, Vector3(0,0.933,0.023), Vector3(0.028,0.028,0.013))
		"N":
			_ring(inlay, 0.140, 0.265, 0.007, 32)
			_horse(body, inlay, recess, gem)

static func _horse(body: SurfaceTool, inlay: SurfaceTool, recess: SurfaceTool, gem: SurfaceTool) -> void:
	# Monotonic cross sections avoid the folds produced by bending a thick
	# swept tube through the angle between the neck and muzzle.
	# Sections are axis position, centre on the other axis, width and depth.
	_loft(body, [
		[0.322,-0.025,0.104,0.104], [0.453,-0.050,0.106,0.106],
		[0.590,-0.060,0.098,0.100], [0.690,-0.035,0.090,0.091],
		[0.750,0.004,0.080,0.080], [0.792,0.028,0.046,0.049],
		[0.808,0.034,0.002,0.003]], true)
	_loft(body, [
		[-0.083,0.720,0.018,0.020], [-0.040,0.748,0.075,0.073],
		[0.020,0.766,0.084,0.079], [0.070,0.771,0.081,0.081],
		[0.125,0.761,0.071,0.071], [0.185,0.740,0.060,0.057],
		[0.225,0.720,0.044,0.043], [0.242,0.719,0.019,0.024],
		[0.247,0.720,0.001,0.002]], false)
	for sign_value: float in [-1.0,1.0]:
		var s := sign_value
		# Rounded cheek and lower jaw overlap the neck and taper into the muzzle.
		_oval(body, Vector3(s*0.042,0.724,0.047), Vector3(0.074,0.121,0.123))
		_sweep(body, [Vector3(s*0.022,0.704,0.075),Vector3(s*0.024,0.694,0.148),
			Vector3(s*0.018,0.704,0.218)], [Vector2(0.040,0.035),Vector2(0.033,0.030),Vector2(0.018,0.014)], 10, 3)
		_sweep(body, [Vector3(s*0.044,0.809,0.042),Vector3(s*0.055,0.894,0.041),
			Vector3(s*0.052,0.979,0.068)], [Vector2(0.033,0.044),Vector2(0.025,0.031),Vector2(0.002,0.003)], 10, 3)
		_stroke(inlay, [Vector3(s*0.067,0.836,0.064),Vector3(s*0.071,0.894,0.065),
			Vector3(s*0.056,0.949,0.071)], 0.005)
		# Raised orbital rim, enamel iris and inset nostrils on both sides.
		_oval(inlay, Vector3(s*0.075,0.776,0.087), Vector3(0.027,0.062,0.071))
		_oval(recess, Vector3(s*0.086,0.776,0.090), Vector3(0.020,0.041,0.050))
		_oval(gem, Vector3(s*0.095,0.777,0.094), Vector3(0.013,0.024,0.029))
		_oval(recess, Vector3(s*0.046,0.735,0.202), Vector3(0.017,0.025,0.040))
		_stroke(inlay, [Vector3(s*0.081,0.798,0.060),Vector3(s*0.087,0.808,0.090),
			Vector3(s*0.077,0.797,0.119)], 0.008)
		_stroke(recess, [Vector3(s*0.054,0.696,0.173),Vector3(s*0.052,0.692,0.203),
			Vector3(s*0.026,0.695,0.224)], 0.004)
		_stroke(inlay, [Vector3(s*0.083,0.746,0.039),Vector3(s*0.090,0.727,0.060),
			Vector3(s*0.080,0.709,0.087),Vector3(s*0.071,0.703,0.109)], 0.005)
	# Overlapping, curved locks form a sculpted mane along the back of the neck.
	for i in range(7):
		var t := float(i) / 6.0
		var y := lerpf(0.408,0.790,t)
		var z := lerpf(-0.126,-0.007,t) - sin(t * PI) * 0.030
		_sweep(body, [Vector3(0,y+0.026,z+0.015),Vector3(-0.012,y+0.018,z-0.037),
			Vector3(-0.022,y-0.032,z-0.064)], [Vector2(0.034,0.022),Vector2(0.029,0.021),Vector2(0.003,0.004)], 8, 2)
		_stroke(inlay, [Vector3(0.020,y+0.030,z+0.002),Vector3(0.016,y+0.011,z-0.034),
			Vector3(-0.012,y-0.024,z-0.058)], 0.004)

static func _loft(s: SurfaceTool, sections: Array, vertical: bool) -> void:
	var positions: Array = []
	var sides := 20
	var steps := 3
	for j in range(sections.size()-1):
		var p0: Array = sections[maxi(j-1,0)]
		var p1: Array = sections[j]
		var p2: Array = sections[j+1]
		var p3: Array = sections[mini(j+2,sections.size()-1)]
		for k in range(steps):
			var t := float(k)/float(steps)
			var axis := lerpf(float(p1[0]),float(p2[0]),t)
			var centre := _cubic(float(p0[1]),float(p1[1]),float(p2[1]),float(p3[1]),t)
			var width := maxf(0.001,_cubic(float(p0[2]),float(p1[2]),float(p2[2]),float(p3[2]),t))
			var depth := maxf(0.001,_cubic(float(p0[3]),float(p1[3]),float(p2[3]),float(p3[3]),t))
			positions.append(_loft_ring(axis,centre,width,depth,vertical,sides))
	var end: Array = sections[-1]
	positions.append(_loft_ring(float(end[0]),float(end[1]),float(end[2]),float(end[3]),vertical,sides))
	var rings: Array = []
	for j in range(positions.size()):
		var ring: Array = []
		var current: Array = positions[j]
		var before: Array = positions[maxi(0,j-1)]
		var after: Array = positions[mini(positions.size()-1,j+1)]
		for i in range(sides):
			var along: Vector3 = after[i] - before[i]
			var around: Vector3 = current[(i+1)%sides] - current[(i+sides-1)%sides]
			var normal := -along.cross(around).normalized()
			ring.append([current[i],normal])
		rings.append(ring)
	for j in range(rings.size()-1):
		for i in range(sides):
			var next := (i+1)%sides
			_smooth_quad(s,rings[j][i],rings[j+1][i],rings[j+1][next],rings[j][next],
				float(i)/sides,float(i+1)/sides)

static func _loft_ring(axis: float, centre: float, width: float, depth: float, vertical: bool, sides: int) -> Array:
	var ring := []
	for i in range(sides):
		var a := TAU * float(i)/float(sides)
		var x := sin(a)*width
		var other := cos(a)*depth
		ring.append(Vector3(x,axis,centre+other) if vertical else Vector3(x,centre-other,axis))
	return ring

static func _cubic(a: float, b: float, c: float, d: float, t: float) -> float:
	return b + 0.5*t*(c-a + t*(2.0*a-5.0*b+4.0*c-d + t*(3.0*(b-c)+d-a)))

static func _lathe(s: SurfaceTool, profile: Array, segments: int) -> void:
	var count := profile.size()
	for j in range(count - 1):
		for i in range(segments):
			var a0 := TAU * float(i) / float(segments)
			var a1 := TAU * float(i+1) / float(segments)
			var p0: Vector2 = profile[j]
			var p1: Vector2 = profile[j+1]
			var n0 := _profile_normal(profile, j)
			var n1 := _profile_normal(profile, j+1)
			var v0 := _lathe_vertex(p0, n0, a0)
			var v1 := _lathe_vertex(p1, n1, a0)
			var v2 := _lathe_vertex(p1, n1, a1)
			var v3 := _lathe_vertex(p0, n0, a1)
			_smooth_quad(s, v0, v1, v2, v3, float(i)/segments, float(i+1)/segments)

static func _profile_normal(profile: Array, index: int) -> Vector2:
	var point: Vector2 = profile[index]
	var prev: Vector2 = profile[maxi(0,index-1)]
	var next: Vector2 = profile[mini(profile.size()-1,index+1)]
	var a := (point-prev).normalized()
	var b := (next-point).normalized()
	var tangent := (a+b).normalized()
	return Vector2(tangent.y, -tangent.x).normalized()

static func _lathe_vertex(p: Vector2, n: Vector2, a: float) -> Array:
	return [Vector3(sin(a)*p.x,p.y,cos(a)*p.x), Vector3(sin(a)*n.x,n.y,cos(a)*n.x)]

static func _vertex(s: SurfaceTool, v: Array, uv: Vector2) -> void:
	s.set_normal(v[1])
	s.set_uv(uv)
	s.add_vertex(v[0])

static func _smooth_quad(s: SurfaceTool, a: Array, b: Array, c: Array, d: Array, u0 := 0.0, u1 := 1.0) -> void:
	_vertex(s,a,Vector2(u0,0)); _vertex(s,b,Vector2(u0,1)); _vertex(s,c,Vector2(u1,1))
	_vertex(s,a,Vector2(u0,0)); _vertex(s,c,Vector2(u1,1)); _vertex(s,d,Vector2(u1,0))

static func _radial(r: float, a: float, y: float) -> Vector3:
	return Vector3(sin(a)*r, y, cos(a)*r)

static func _ring(s: SurfaceTool, radius: float, y: float, thickness: float, segments: int) -> void:
	var profile := []
	for i in range(9):
		var a := TAU * float(i) / 8.0
		profile.append(Vector2(radius + cos(a)*thickness, y + sin(a)*thickness))
	_lathe(s, profile, segments)

static func _oval(s: SurfaceTool, pos: Vector3, size: Vector3) -> void:
	# Keep the surface unindexed. Mixing append_from's indexed primitives with
	# manually emitted vertices would otherwise discard the carved profile.
	var segments := 20 if size.length() > 0.25 else 10
	var rings := 12 if size.length() > 0.25 else 6
	var radius := size * 0.5
	for j in range(rings):
		var lat0 := -PI * 0.5 + PI * float(j) / float(rings)
		var lat1 := -PI * 0.5 + PI * float(j + 1) / float(rings)
		for i in range(segments):
			var a0 := TAU * float(i) / float(segments)
			var a1 := TAU * float(i + 1) / float(segments)
			var v0 := _oval_vertex(pos, radius, lat0, a0)
			var v1 := _oval_vertex(pos, radius, lat1, a0)
			var v2 := _oval_vertex(pos, radius, lat1, a1)
			var v3 := _oval_vertex(pos, radius, lat0, a1)
			_smooth_quad(s, v0, v1, v2, v3, float(i)/segments, float(i+1)/segments)

static func _oval_vertex(pos: Vector3, radius: Vector3, lat: float, angle: float) -> Array:
	var d := Vector3(sin(angle)*cos(lat), sin(lat), cos(angle)*cos(lat))
	var normal := Vector3(d.x/radius.x, d.y/radius.y, d.z/radius.z).normalized()
	return [pos + d * radius, normal]

static func _cube(s: SurfaceTool, pos: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	var a := pos + Vector3(-h.x, -h.y, -h.z)
	var b := pos + Vector3(h.x, -h.y, -h.z)
	var c := pos + Vector3(h.x, h.y, -h.z)
	var d := pos + Vector3(-h.x, h.y, -h.z)
	var e := pos + Vector3(-h.x, -h.y, h.z)
	var f := pos + Vector3(h.x, -h.y, h.z)
	var g := pos + Vector3(h.x, h.y, h.z)
	var k := pos + Vector3(-h.x, h.y, h.z)
	_flat(s, a, b, c, d)
	_flat(s, e, k, g, f)
	_flat(s, a, e, f, b)
	_flat(s, d, c, g, k)
	_flat(s, a, d, k, e)
	_flat(s, b, f, g, c)

static func _stroke(s: SurfaceTool, path: Array, radius: float) -> void:
	# Independent overlapping straight sections keep small engraved corners
	# from folding back through themselves at tight bends.
	for j in range(path.size()-1):
		var start: Vector3 = path[j]
		var finish: Vector3 = path[j+1]
		var direction := (finish-start).normalized()
		if direction.length_squared() < 0.5:
			continue
		var axis := Vector3.RIGHT if absf(direction.dot(Vector3.RIGHT)) < 0.85 else Vector3.UP
		var u := (axis-direction*axis.dot(direction)).normalized()
		var v := direction.cross(u).normalized()
		start -= direction * radius * 0.18
		finish += direction * radius * 0.18
		for i in range(6):
			var a := TAU*float(i)/6.0
			var b := TAU*float(i+1)/6.0
			var n0 := u*cos(a)+v*sin(a)
			var n1 := u*cos(b)+v*sin(b)
			_smooth_quad(s,[start+n0*radius,n0],[finish+n0*radius,n0],
				[finish+n1*radius,n1],[start+n1*radius,n1],float(i)/6.0,float(i+1)/6.0)
	for j in range(1,path.size()-1):
		var incoming: Vector3 = (path[j]-path[j-1]).normalized()
		var outgoing: Vector3 = (path[j+1]-path[j]).normalized()
		if incoming.dot(outgoing) < 0.90:
			_joint(s,path[j],radius)

static func _joint(s: SurfaceTool, pos: Vector3, radius: float) -> void:
	var radii := Vector3.ONE*radius
	for j in range(4):
		var a := -PI*0.5+PI*float(j)/4.0
		var b := -PI*0.5+PI*float(j+1)/4.0
		for i in range(6):
			var u := TAU*float(i)/6.0
			var v := TAU*float(i+1)/6.0
			_smooth_quad(s,_oval_vertex(pos,radii,a,u),_oval_vertex(pos,radii,b,u),
				_oval_vertex(pos,radii,b,v),_oval_vertex(pos,radii,a,v),float(i)/6.0,float(i+1)/6.0)

static func _sweep(s: SurfaceTool, path: Array, widths: Array, sides: int, steps: int) -> void:
	var centers: Array[Vector3] = []
	var radii: Array[Vector2] = []
	for j in range(path.size()-1):
		var p0: Vector3 = path[maxi(0,j-1)]
		var p1: Vector3 = path[j]
		var p2: Vector3 = path[j+1]
		var p3: Vector3 = path[mini(path.size()-1,j+2)]
		for k in range(steps):
			var t := float(k)/float(steps)
			centers.append(p1.cubic_interpolate(p2,p0,p3,t))
			var w0: Vector2 = widths[j]
			var w1: Vector2 = widths[j+1]
			radii.append(w0.lerp(w1,t))
	centers.append(path[-1]); radii.append(widths[-1])
	var rings: Array = []
	for j in range(centers.size()):
		var tangent := (centers[mini(j+1,centers.size()-1)] - centers[maxi(0,j-1)]).normalized()
		var axis := Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.90 else Vector3.UP
		var u := (axis - tangent * axis.dot(tangent)).normalized()
		var v := tangent.cross(u).normalized()
		var ring := []
		for i in range(sides):
			var a := TAU * float(i)/float(sides)
			var w: Vector2 = radii[j]
			var p := centers[j] + u*cos(a)*w.x + v*sin(a)*w.y
			var n := (u*cos(a)/maxf(0.001,w.x) + v*sin(a)/maxf(0.001,w.y)).normalized()
			ring.append([p,n])
		rings.append(ring)
	for j in range(rings.size()-1):
		for i in range(sides):
			var k := (i+1)%sides
			_smooth_quad(s, rings[j][i], rings[j+1][i], rings[j+1][k], rings[j][k],
				float(i)/sides, float(i+1)/sides)

static func _sector(s: SurfaceTool, inner: float, outer: float, y0: float, y1: float,
		a0: float, a1: float, steps: int) -> void:
	for i in range(steps):
		var a := lerpf(a0,a1,float(i)/steps)
		var b := lerpf(a0,a1,float(i+1)/steps)
		_flat(s,_radial(outer,a,y0),_radial(outer,a,y1),_radial(outer,b,y1),_radial(outer,b,y0))
		_flat(s,_radial(inner,b,y0),_radial(inner,b,y1),_radial(inner,a,y1),_radial(inner,a,y0))
		_flat(s,_radial(inner,a,y1),_radial(inner,b,y1),_radial(outer,b,y1),_radial(outer,a,y1))
		_flat(s,_radial(outer,a,y0),_radial(outer,b,y0),_radial(inner,b,y0),_radial(inner,a,y0))
	_flat(s,_radial(inner,a0,y0),_radial(inner,a0,y1),_radial(outer,a0,y1),_radial(outer,a0,y0))
	_flat(s,_radial(outer,a1,y0),_radial(outer,a1,y1),_radial(inner,a1,y1),_radial(inner,a1,y0))

static func _flat(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var normal := -(b-a).cross(c-a).normalized()
	var v0 := [a,normal]; var v1 := [b,normal]; var v2 := [c,normal]; var v3 := [d,normal]
	_smooth_quad(s,v0,v1,v2,v3)

static func _theme_marks(inlay: SurfaceTool, gem: SurfaceTool, theme: String) -> void:
	# Each world has its own relief on the curved plinth.
	var marks: Array
	match theme:
		"stone": marks = [[Vector2(-1,-0.4),Vector2(0,0.7),Vector2(1,-0.4)],[Vector2(-0.7,-0.6),Vector2(0,-0.1),Vector2(0.7,-0.6)]]
		"forest": marks = [[Vector2(0,-1),Vector2(-0.7,-0.1),Vector2(-0.5,0.5),Vector2(0,1),Vector2(0.7,0.2),Vector2(0,-1)],[Vector2(0,-0.7),Vector2(0,0.6)]]
		"forge": marks = [[Vector2(-1,0.6),Vector2(-0.2,0),Vector2(0.6,0.6)],[Vector2(-0.7,-0.6),Vector2(0.1,0),Vector2(0.9,-0.6)]]
		"winter": marks = [[Vector2(0,-1),Vector2(-0.7,0),Vector2(0,1),Vector2(0.7,0),Vector2(0,-1)],[Vector2(-0.7,0),Vector2(0.7,0)]]
		"clockwork": marks = [[Vector2(-0.9,0),Vector2(-0.5,0.8),Vector2(0.5,0.8),Vector2(0.9,0),Vector2(0.5,-0.8),Vector2(-0.5,-0.8),Vector2(-0.9,0)],[Vector2(0,-0.8),Vector2(0,0.8)]]
		"coral": marks = [[Vector2(0,-1),Vector2(0,0.9)],[Vector2(-0.9,0.7),Vector2(-0.6,0),Vector2(0,-0.4),Vector2(0.7,0.2),Vector2(0.9,0.8)]]
		"astral": marks = [[Vector2(-1,0),Vector2(-0.4,0.7),Vector2(0.6,0.6),Vector2(1,0),Vector2(0.4,-0.7),Vector2(-0.6,-0.6),Vector2(-1,0)],[Vector2(-0.7,-0.5),Vector2(0.7,0.5)]]
		"porcelain": marks = [[Vector2(0,-1),Vector2(-0.7,0),Vector2(-0.4,0.5),Vector2(0,1),Vector2(0.4,0.5),Vector2(0.7,0),Vector2(0,-1)],[Vector2(0,-0.8),Vector2(0,0.5)]]
		"jade": marks = [[Vector2(-0.8,-0.8),Vector2(-0.8,0.8),Vector2(0.8,0.8),Vector2(0.8,-0.8),Vector2(-0.8,-0.8)],[Vector2(-0.4,0.3),Vector2(0.4,0.3),Vector2(0.4,-0.3),Vector2(-0.4,-0.3)]]
		_: marks = [[Vector2(-1,-0.5),Vector2(-0.5,0.3),Vector2(0,0.7),Vector2(0.5,0.3),Vector2(1,-0.5)],[Vector2(-0.7,-0.8),Vector2(0,-0.1),Vector2(0.7,-0.8)]]
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		for line: Array in marks:
			var points := []
			for uv: Vector2 in line:
				var y := 0.150 + uv.y * 0.023
				var r := _base_radius(y) + 0.0035
				points.append(_radial(r, angle + uv.x*0.20, y))
			_stroke(inlay, points, 0.004)
		_oval(gem, _radial(0.241,angle,0.099), Vector3.ONE * 0.014)

static func _base_radius(y: float) -> float:
	return _profile_radius(BASE,y)

static func _profile_radius(profile: Array, y: float) -> float:
	for i in range(profile.size()-1):
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i+1]
		if y >= a.y and y <= b.y and b.y-a.y > 0.0001:
			return lerpf(a.x,b.x,(y-a.y)/(b.y-a.y))
	return 0.1

static func _body_carving(inlay: SurfaceTool, gem: SurfaceTool, profile: Array, kind: String, theme: String) -> void:
	# Curved inlays follow the actual turned surface. Each world has its own motif.
	var paths: Array
	match theme:
		"stone":
			paths = [[Vector2(-0.7,0),Vector2(-0.7,0.46),Vector2(0,0.60),Vector2(0,1)],
				[Vector2(0.7,0.06),Vector2(0.7,0.43),Vector2(0.1,0.60),Vector2(0.7,0.95)]]
		"forest":
			paths = [[Vector2(0,0),Vector2(-0.30,0.25),Vector2(0.2,0.55),Vector2(-0.12,1)],
				[Vector2(-0.22,0.24),Vector2(-0.85,0.37),Vector2(-0.92,0.57),Vector2(0.15,0.52)],
				[Vector2(0.08,0.49),Vector2(0.80,0.66),Vector2(0.88,0.87),Vector2(0,0.74)]]
		"forge":
			paths = [[Vector2(-0.8,0),Vector2(-0.8,0.25),Vector2(0.7,0.43),Vector2(0.7,0.70),Vector2(-0.7,0.91)],
				[Vector2(-0.35,0.05),Vector2(-0.35,0.23),Vector2(0.85,0.38)],
				[Vector2(-0.8,0.60),Vector2(0.28,0.76),Vector2(0.28,1)]]
		"winter":
			paths = [[Vector2(0,0),Vector2(-0.72,0.35),Vector2(0,0.91),Vector2(0.72,0.35),Vector2(0,0)],
				[Vector2(0,0.17),Vector2(0,0.83),Vector2(0.54,0.56)]]
		"clockwork":
			paths = [[Vector2(-0.65,0),Vector2(-0.65,1)],[Vector2(0.65,0),Vector2(0.65,1)]]
			for tick in range(5):
				var y := 0.10 + float(tick)*0.18
					
				paths.append([Vector2(-0.65,y),Vector2(-0.12 if tick%2 == 0 else 0.12,y)])
		"coral":
			paths = [[Vector2(0,0),Vector2(-0.08,0.30),Vector2(0.10,0.59),Vector2(0,1)],
				[Vector2(0,0.25),Vector2(-0.63,0.45),Vector2(-0.81,0.72)],
				[Vector2(0.04,0.48),Vector2(0.60,0.62),Vector2(0.82,0.91)]]
		"astral":
			paths = [[Vector2(-0.85,0.34),Vector2(-0.45,0.65),Vector2(0.30,0.79),Vector2(0.85,0.68),
				Vector2(0.45,0.39),Vector2(-0.30,0.25),Vector2(-0.85,0.34)],
				[Vector2(0,0.04),Vector2(0,0.98)]]
		"porcelain":
			paths = [[Vector2(0,0),Vector2(-0.71,0.31),Vector2(-0.53,0.62),Vector2(0,0.95),
				Vector2(0.53,0.62),Vector2(0.71,0.31),Vector2(0,0)],
				[Vector2(0,0.10),Vector2(0,0.80)]]
		"jade":
			paths = [[Vector2(-0.75,0),Vector2(-0.75,0.86),Vector2(0.75,0.86),Vector2(0.75,0),Vector2(-0.75,0)],
				[Vector2(-0.40,0.20),Vector2(-0.40,0.62),Vector2(0.40,0.62),Vector2(0.40,0.20)]]
		_:
			paths = []
			for lane in range(2):
				var wave := []
				for step in range(9):
					var t := float(step)/8.0
					wave.append(Vector2(sin(t*TAU*1.1 + float(lane)*PI)*0.58, t))
				paths.append(wave)
	var count := 6 if kind == "R" else 4
	var top := 0.63 if kind == "R" else (0.56 if kind == "P" else 0.61)
	for i in range(count):
		var angle := TAU * float(i)/float(count)
		for path: Array in paths:
			var points := []
			for j in range(path.size()-1):
				var a: Vector2 = path[j]
				var b: Vector2 = path[j+1]
				for k in range(3):
					var uv := a.lerp(b, float(k)/3.0)
					var y := lerpf(0.285,top,uv.y)
					points.append(_radial(_profile_radius(profile,y)+0.003,angle+uv.x*0.37,y))
			var last: Vector2 = path[-1]
			var y := lerpf(0.285,top,last.y)
			points.append(_radial(_profile_radius(profile,y)+0.003,angle+last.x*0.37,y))
			_stroke(inlay,points,0.0045)
		var jewel_y := top + 0.013
		_oval(gem, _radial(_profile_radius(profile,jewel_y)+0.003,angle,jewel_y),Vector3.ONE*0.017)
