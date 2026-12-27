extends "res://cinematics/world_base.gd"

const WCAArchitecture := preload("res://cinematics/world_wca_architecture.gd")
var wca_architecture: WCAArchitecture
## The actors become stellar bodies suspended inside a moving ephemeris.

const BATCH := preload("res://cinematics/world_material_tools.gd")
var gold: StandardMaterial3D
var dim_gold: StandardMaterial3D
var ice: StandardMaterial3D
var amber: StandardMaterial3D
var deep: StandardMaterial3D
var wave_mat: StandardMaterial3D
static var cloud_texture: ImageTexture
var crystal := ArrayMesh.new()
var actors: Array[Dictionary] = []
var orbits: Array[Node3D] = []
var waves: Array[Node3D] = []
var debris: Array[MeshInstance3D] = []
var trail: Array[MeshInstance3D] = []
var fields: Array[Node3D] = []
var flare: OmniLight3D
var cage: Node3D
var film := 0.0
var arc_shape: ArrayMesh
var aperture_leaves: Array[Node3D] = []
var aperture_center: Node3D
var transit_arms: Array[Node3D] = []
var ephemerides: Array[Node3D] = []
var focal_lens: Node3D
var focal_layers: Array[Node3D] = []
var photons: Array[Node3D] = []

## The observatory's rear instrument is a ten-leaf eclipse shutter. Hinges
## stay fixed on its rim while the engraved leaves sweep toward the centre.
func _build_eclipse_shutter() -> void:
	var frame := group(self, Vector3(-4.2, 4.3, -8.5))
	frame.scale = Vector3.ONE * 0.76
	var rim := ring(frame, 2.65, 0.065, Vector3.ZERO, gold)
	rim.rotation.x = PI * 0.5
	var inner := ring(frame, 2.48, 0.022, Vector3(0, 0, 0.035), dim_gold)
	inner.rotation.x = PI * 0.5
	aperture_center = group(frame, Vector3(0, 0, -0.12))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var ray := _star(aperture_center, Vector3(cos(a), sin(a), 0) * 0.46,
			Vector3(0.055, 0.19, 0.055), ice if i % 2 else amber)
		ray.rotation.z = a - PI * 0.5
	_star(aperture_center, Vector3.ZERO, Vector3(0.26, 0.40, 0.20), amber)
	BATCH.batch_static(aperture_center)
	var blade := _shutter_blade()
	for i in range(10):
		var a := TAU * float(i) / 10.0
		var mount := group(frame, Vector3(cos(a) * 2.58, sin(a) * 2.58, 0.06))
		mount.rotation.z = a
		var leaf := group(mount)
		aperture_leaves.append(leaf)
		mesh(leaf, blade, Vector3.ZERO, deep)
		rod(leaf, Vector3(-0.05, 0.04, 0.045), Vector3(-1.88, 0.02, 0.045), 0.018, gold)
		rod(leaf, Vector3(-0.06, 1.27, 0.045), Vector3(-1.72, 0.31, 0.045), 0.012, dim_gold)
		_star(leaf, Vector3(-0.34, 0.40, 0.07), Vector3(0.075, 0.10, 0.055), ice)
		BATCH.batch_static(leaf)

func _shutter_blade() -> ArrayMesh:
	var key := "astral_eclipse_blade"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var outline := [Vector3(0, -0.06, 0), Vector3(-0.08, 1.34, 0),
		Vector3(-1.84, 0.33, 0), Vector3(-1.94, -0.02, 0)]
	var ridge := Vector3(-0.75, 0.46, 0.035)
	var back := Vector3(-0.75, 0.46, -0.035)
	for i in range(outline.size()):
		var a: Vector3 = outline[i]
		var b: Vector3 = outline[(i + 1) % outline.size()]
		for vertex: Vector3 in [a, b, ridge, b, a, back]:
			surface.add_vertex(vertex)
	surface.generate_normals()
	var result := surface.commit()
	_mesh_cache[key] = result
	return result

func _build_scene() -> void:
	set_atmosphere(Color("#090f24"), Color("#b5cafa"), 0.62, 0.005)
	sun(Vector3(-0.5, -0.8, -0.6), Color("#ffe4b2"), 1.2)
	sun(Vector3(0.7, -0.2, 0.6), Color("#92caff"), 0.68)
	gold = mat(Color("#e0ad5d"), 0.78, 0.25, 0.20)
	dim_gold = mat(Color("#725c48"), 0.66, 0.41)
	ice = mat(Color("#72bbdf"), 0.30, 0.22, 0.30)
	amber = mat(Color("#e89e4a"), 0.35, 0.22, 0.26)
	deep = mat(Color("#222d50"), 0.20, 0.72)
	wave_mat = mat(Color("#527fa4"), 0.45, 0.32, 0.12)
	crystal = _octahedron()
	arc_shape = _make_arc()
	_sky()
	_build_eclipse_shutter()
	_build_star_charts()
	wca_architecture = WCAArchitecture.new()
	add_child(wca_architecture)
	wca_architecture.setup("astral", int(data.get("film_variant", 0)), event, lights_enabled)
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	actors.append(_body(kind, white))
	if event == "castle":
		actors.append(_body("R", white))
	elif event in ["capture_rook", "capture_queen", "mate"]:
		var target := "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q"))
		actors.append(_body(target, not white))
	elif event == "promotion":
		actors.append(_body(promotion if promotion in ["Q", "R", "B", "N"] else "Q", white))
	_effects()
	_build_focal_instrument()
	register_identity(actors[0].root, kind, white)
	if event == "castle":
		register_identity(actors[1].root, "R", white)
	elif event == "promotion":
		register_identity(actors[1].root, promotion if promotion in ["Q", "R", "B", "N"] else "Q", white)
	elif event in ["capture_rook", "capture_queen", "mate"]:
		register_identity(actors[1].root, "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q")), not white)

## The observatory projects a measured constellation through three independently
## rotating brass lenses. Geometry is built once; sampling only moves pivots.
func _build_focal_instrument() -> void:
	focal_lens = group(self)
	for layer in range(3):
		var frame := group(focal_lens, Vector3(0, 0, float(layer - 1) * 0.11))
		focal_layers.append(frame)
		var radius := 0.67 + float(layer) * 0.10
		var rim := ring(frame, radius, 0.016 if layer != 1 else 0.028, Vector3.ZERO, gold)
		rim.rotation.x = PI * 0.5
		for i in range(8):
			var a := TAU * float(i) / 8.0 + float(layer) * 0.19
			var d := Vector3(cos(a), sin(a), 0)
			rod(frame, d * (radius - 0.10), d * radius, 0.012, dim_gold)
			var star := _star(frame, d * radius, Vector3(0.032, 0.06, 0.026), ice if i % 2 else amber)
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		BATCH.batch_static(frame)
	for i in range(9):
		var photon := group(self)
		_star(photon, Vector3.ZERO, Vector3(0.038, 0.095, 0.038), ice if i % 3 else amber)
		_star(photon, Vector3.ZERO, Vector3(0.075, 0.028, 0.028), gold)
		BATCH.batch_static(photon)
		photons.append(photon)

func _sample_focal_instrument(p: float, hit: float) -> void:
	if not is_instance_valid(focal_lens):
		return
	var center := Vector3(0, 1.25, 0) if event in ["castle", "promotion"] else Vector3(1.75, 1.25, 0)
	var open := phase(p, 0.23, 0.43) * (1.0 - phase(p, 0.77, 0.98))
	var pulse_out := sin(phase(p, hit, 0.94) * PI)
	focal_lens.position = center
	focal_lens.visible = open > 0.001
	focal_lens.rotation.y = (0.28 if event == "capture_queen" else -0.18) * open
	for i in range(focal_layers.size()):
		var frame := focal_layers[i]
		var direction := 1.0 if i % 2 else -1.0
		var align := phase(p, 0.24 + float(i) * 0.025, 0.45 + float(i) * 0.025)
		frame.rotation.z = direction * (align * PI * (0.8 if event == "mate" else 0.46) + pulse_out * 0.28)
		frame.rotation.y = direction * (1.0 - align) * open * 0.58
		frame.scale = Vector3.ONE * maxf(0.001, open * (1.0 + pulse_out * (0.30 + float(i) * 0.12)))
	var lead: Node3D = actors[0].root
	for i in range(photons.size()):
		var photon := photons[i]
		var lag := float(i) * 0.010
		var flight := phase(p, 0.34 + lag, hit + lag)
		var life := sin(flight * PI) if event in ["capture_rook", "capture_queen", "mate"] else 0.0
		photon.visible = life > 0.001
		var start := lead.position + Vector3.UP * 0.18
		var bend := Vector3(0, 0.18, sin(float(i) * 2.4) * 0.30) * sin(flight * PI)
		photon.position = start.lerp(center, flight) + bend
		photon.rotation.z = float(i) * 0.7 + flight * PI
		photon.scale = Vector3.ONE * maxf(0.001, life)

## Two brass star charts turn inside fixed meridian rims. Connected points are
## authored as a constellation, rather than a cloud of interchangeable sparks.
func _build_star_charts() -> void:
	var points := [
		Vector3(-0.88, 0.22, 0.04), Vector3(-0.40, 0.78, 0.04),
		Vector3(0.13, 0.36, 0.04), Vector3(0.76, 0.70, 0.04),
		Vector3(0.57, -0.12, 0.04), Vector3(0.09, -0.78, 0.04),
		Vector3(-0.54, -0.44, 0.04)]
	var links := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 0], [6, 2]]
	for side in [-1.0, 1.0]:
		var frame := group(self, Vector3(side * 7.1, 3.5, -8.7))
		frame.set_meta("side", side)
		ephemerides.append(frame)
		var rim := ring(frame, 1.46, 0.055, Vector3.ZERO, gold)
		rim.rotation.x = PI * 0.5
		var inset := ring(frame, 1.30, 0.018, Vector3.ZERO, dim_gold)
		inset.rotation.x = PI * 0.5
		for i in range(16):
			var a := TAU * float(i) / 16.0
			var d := Vector3(cos(a), sin(a), 0)
			rod(frame, d * 1.31, d * 1.43, 0.022 if i % 4 == 0 else 0.012, gold)
		var chart := group(frame)
		chart.name = "Chart"
		for pair: Array in links:
			rod(chart, points[int(pair[0])], points[int(pair[1])], 0.015, dim_gold)
		BATCH.batch_static(chart)
		for i in range(points.size()):
			var star := group(chart, points[i])
			star.name = "Star%d" % i
			_star(star, Vector3.ZERO, Vector3(0.055, 0.14, 0.045), ice if i % 2 else amber)
			_star(star, Vector3.ZERO, Vector3(0.11, 0.045, 0.035), gold)
			BATCH.batch_static(star)

func _sample_star_charts(p: float) -> void:
	for frame: Node3D in ephemerides:
		var side := float(frame.get_meta("side"))
		var chart := frame.get_node("Chart") as Node3D
		var turn := phase(p, 0.19, 0.64) * (1.0 - phase(p, 0.74, 0.99))
		var arc := 0.0
		match event:
			"castle": arc = side * PI * 0.42
			"promotion": arc = PI * 0.82
			"capture_rook": arc = side * PI * 0.28
			"capture_queen": arc = -side * PI * 0.96
			"mate": arc = -side * PI * 0.64
		chart.rotation.z = turn * arc
		chart.rotation.y = side * sin(turn * PI) * (0.32 if event == "capture_queen" else 0.13)
		for i in range(7):
			var star := chart.get_node("Star%d" % i) as Node3D
			var order := float(i) / 6.0
			if event in ["promotion", "mate"]:
				order = absf(order - 0.5) * 2.0
			elif side < 0.0:
				order = 1.0 - order
			var glint := pulse(p, 0.25 + order * 0.18, 0.37 + order * 0.18, 0.67 + order * 0.12)
			star.scale = Vector3.ONE * (0.85 + glint * 0.65)

func _octahedron() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var belt := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for i in range(4):
		var a: Vector3 = belt[i]
		var b: Vector3 = belt[(i + 1) % 4]
		for v: Vector3 in [Vector3.UP, b, a, Vector3.DOWN, a, b]:
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _star(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var n := mesh(parent, crystal, at, material)
	n.scale = size
	return n

func _make_arc() -> ArrayMesh:
	# Bevelled, tapering pieces of an instrument's interrupted brass rim.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var profile := [Vector2(-0.070, 0), Vector2(-0.048, 0.040), Vector2(0.048, 0.040),
		Vector2(0.070, 0), Vector2(0.048, -0.040), Vector2(-0.048, -0.040)]
	for i in range(24):
		var a := float(i) / 24.0 * 1.48
		var b := float(i + 1) / 24.0 * 1.48
		for j in range(profile.size()):
			var q: Vector2 = profile[j]
			var r: Vector2 = profile[(j + 1) % profile.size()]
			var aa := Vector3(sin(a) * (0.88 + q.x), q.y, cos(a) * (0.88 + q.x))
			var ab := Vector3(sin(a) * (0.88 + r.x), r.y, cos(a) * (0.88 + r.x))
			var ba := Vector3(sin(b) * (0.88 + q.x), q.y, cos(b) * (0.88 + q.x))
			var bb := Vector3(sin(b) * (0.88 + r.x), r.y, cos(b) * (0.88 + r.x))
			for v: Vector3 in [aa, ba, ab, ab, ba, bb]:
				s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _noise(i: int) -> float:
	return BATCH.noise(i)

func _sky() -> void:
	# All immobile stars, the lower rim and the distant observatory share a handful of surfaces.
	var static_sky := group(self)
	# A dark, engraved celestial chart anchors the suspended instruments.
	cylinder(static_sky, 13.0, 13.4, 0.30, Vector3(0, -1.60, 0), deep, 64)
	for r: float in [2.4, 4.8, 7.2, 10.1, 12.7]:
		ring(static_sky, r, 0.022, Vector3(0, -1.43, 0), dim_gold)
	for i in range(32):
		var a := TAU * float(i) / 32.0
		rod(static_sky, Vector3(sin(a) * 4.9, -1.42, cos(a) * 4.9),
			Vector3(sin(a) * 7.1, -1.42, cos(a) * 7.1), 0.015, dim_gold)
		# Each chart division terminates in an engraved star and a second hairline.
		_star(static_sky, Vector3(sin(a) * 7.1, -1.40, cos(a) * 7.1),
			Vector3(0.09, 0.035, 0.09), gold if i % 4 == 0 else dim_gold)
		if i % 4 == 0:
			rod(static_sky, Vector3(sin(a + 0.025) * 7.3, -1.42, cos(a + 0.025) * 7.3),
				Vector3(sin(a + 0.025) * 9.9, -1.42, cos(a + 0.025) * 9.9), 0.012, dim_gold)
	for i in range(185):
		var a := _noise(i * 3 + 1) * TAU
		var h := _noise(i * 3 + 2) * 25.0 - 8.0
		var r := 22.0 + _noise(i * 3 + 3) * 18.0
		var q := Vector3(sin(a) * r, h, cos(a) * r)
		var size := 0.025 + pow(_noise(i + 770), 5.0) * 0.20
		_star(static_sky, q, Vector3(size, size * 1.65, size), ice if i % 4 else amber)
	# A broken meridian below the bodies leaves the center open.
	for i in range(64):
		var a := TAU * float(i) / 64.0
		var r := 8.6
		var n := box(static_sky, Vector3(0.11, 0.08, 0.52 if i % 4 else 0.94),
			Vector3(sin(a) * r, -1.35, cos(a) * r), gold if i % 4 == 0 else dim_gold)
		n.rotation.y = a
	# Distant supporting observatory arches and narrow engraved meridians.
	for i in range(9):
		var x := lerpf(-17.0, 17.0, float(i) / 8.0)
		var height := 4.0 + (1.0 - absf(x) / 18.0) * 4.0
		rod(static_sky, Vector3(x, -2.0, -15.0), Vector3(x, height, -15.0), 0.12, dim_gold)
		_star(static_sky, Vector3(x, height, -15.0), Vector3(0.25, 0.52, 0.25), gold)
		if i < 8:
			var last := Vector3(x, height - 1.4, -15.0)
			for j in range(1, 7):
				var f := float(j) / 6.0
				var next := Vector3(x + 4.25 * f, height - 1.4 + sin(f * PI) * 1.2, -15.0)
				rod(static_sky, last, next, 0.055, dim_gold)
				last = next
		# Two inset collars and a faceted foot give the distant supports weight.
		cylinder(static_sky, 0.32, 0.42, 0.23, Vector3(x, -1.36, -15.0), dim_gold, 8)
		cylinder(static_sky, 0.19, 0.19, 0.13, Vector3(x, height - 1.55, -15.0), gold, 8)
	# A constellation crosses the rear gallery at a separate depth.
	for i in range(22):
		var a := Vector3(-15.0 + float(i) * 1.4, 3.2 + sin(float(i) * 1.7) * 2.0, -19.0)
		var b := Vector3(-15.0 + float(i + 1) * 1.4, 3.2 + sin(float(i + 1) * 1.7) * 2.0, -19.0)
		rod(static_sky, a, b, 0.018, dim_gold)
		_star(static_sky, a, Vector3(0.12, 0.19, 0.12), ice)
	BATCH.batch_static(static_sky)
	_nebula()
	# Two independent armillary systems occupy different depths.
	for i in range(3):
		var pivot := group(self, Vector3(0, 4.5 + float(i) * 0.28, -8.0 - float(i) * 1.5))
		orbits.append(pivot)
		pivot.rotation = Vector3(0.5 + i * 0.48, i * 0.62, 0.18)
		ring(pivot, 3.4 + i * 0.65, 0.035 + i * 0.012, Vector3.ZERO, gold if i == 0 else dim_gold)
		for j in range(8):
			var a := TAU * float(j) / 8.0
			_star(pivot, Vector3(sin(a), 0, cos(a)) * (3.4 + i * 0.65),
				Vector3(0.10, 0.18, 0.10), ice)
		# Raised graduations on each meridian turn with the instrument.
		for j in range(40):
			var a := TAU * float(j) / 40.0
			var r := 3.4 + i * 0.65
			rod(pivot, Vector3(sin(a) * r, 0.035, cos(a) * r),
				Vector3(sin(a) * (r + (0.21 if j % 5 == 0 else 0.10)), 0.035,
				cos(a) * (r + (0.21 if j % 5 == 0 else 0.10))), 0.018, gold if j % 5 == 0 else dim_gold)
		# This whole pivot is rigid; merging it keeps the moving scene inexpensive.
		BATCH.batch_static(pivot)

func _nebula() -> void:
	# A softly edged, layered noise field avoids opaque cards in the star map.
	if cloud_texture == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.026
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		noise.fractal_octaves = 5
		var image := Image.create_empty(256, 128, false, Image.FORMAT_L8)
		for y in range(128):
			for x in range(256):
				var value := noise.get_noise_2d(float(x) * 0.65, float(y) * 1.15) * 0.5 + 0.5
				image.set_pixel(x, y, Color(value, value, value))
		cloud_texture = ImageTexture.create_from_image(image)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D cloud_map : filter_linear, repeat_disable;
void fragment() {
	float n = texture(cloud_map, UV).r;
	float center = 0.52 + 0.15*sin(UV.x*8.0) + 0.10*sin(UV.x*17.0);
	float band = 1.0-smoothstep(0.02, 0.38, abs(UV.y-center));
	float edge = smoothstep(0.0,0.12,UV.x) * (1.0-smoothstep(0.88,1.0,UV.x));
	ALBEDO = mix(vec3(0.07,0.16,0.34), vec3(0.34,0.15,0.43), n);
	ALPHA = band * edge * smoothstep(0.17,0.78,n) * 0.85;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("cloud_map", cloud_texture)
	var plane := QuadMesh.new()
	plane.size = Vector2(62, 18)
	mesh(self, plane, Vector3(0, 5.2, -27.0), material)

func _body(kind: String, light_side: bool) -> Dictionary:
	var root := group(self)
	var core := group(root)
	var orbit := group(root)
	var fins := group(root)
	var shell := group(root)
	var lum := ice if light_side else amber
	var frame := gold if light_side else dim_gold
	var r := 0.42
	match kind:
		"P":
			_star(core, Vector3.ZERO, Vector3(0.34, 0.56, 0.34), lum)
			r = 0.63
		"N":
			_star(core, Vector3.ZERO, Vector3(0.30, 0.68, 0.32), lum).rotation.z = -0.43
			for j in range(3):
				var f := _star(fins, Vector3(-0.46 - j * 0.18, 0.25 - j * 0.20, 0),
					Vector3(0.17, 0.73 - j * 0.12, 0.15), frame)
				f.rotation.z = -0.72
			r = 0.69
		"B":
			for signum: float in [-1.0, 1.0]:
				var n := _star(core, Vector3(signum * 0.20, 0, 0), Vector3(0.16, 0.80, 0.22), lum)
				n.rotation.z = signum * 0.22
			r = 0.71
		"R":
			cylinder(core, 0.37, 0.48, 0.68, Vector3.ZERO, deep, 6)
			_star(core, Vector3(0, 0.18, 0), Vector3(0.26, 0.57, 0.26), lum)
			for j in range(6):
				var a := TAU * float(j) / 6.0
				var n := _star(fins, Vector3(sin(a) * 0.48, 0.20, cos(a) * 0.48),
					Vector3(0.12, 0.48, 0.12), frame)
				n.rotation.z = sin(a) * 0.3
			r = 0.78
		"Q":
			_star(core, Vector3.ZERO, Vector3(0.40, 0.62, 0.40), lum)
			for j in range(7):
				var a := TAU * float(j) / 7.0
				var n := _star(fins, Vector3(sin(a) * 0.56, cos(a) * 0.56, 0),
					Vector3(0.11, 0.34, 0.14), frame)
				n.rotation.z = -a
			r = 0.78
		_:
			_star(core, Vector3.ZERO, Vector3(0.34, 0.79, 0.34), lum)
			var n := ring(fins, 0.61, 0.055, Vector3.ZERO, frame)
			n.rotation.x = PI * 0.5
			_star(fins, Vector3(0, 0.87, 0), Vector3(0.12, 0.24, 0.12), frame)
			r = 0.78
	var belt := ring(orbit, r, 0.028, Vector3.ZERO, frame)
	belt.rotation.x = 0.55
	for j in range(3):
		var a := TAU * float(j) / 3.0
		_star(orbit, Vector3(sin(a) * r, 0, cos(a) * r), Vector3(0.065, 0.11, 0.065), lum)
	# Fine nested meridians and three separated rim segments unfold like instruments.
	var segment_count := 3
	if kind in ["N", "B"]:
		segment_count = 2
	elif kind == "R":
		segment_count = 4
	elif kind == "P":
		segment_count = 1
	for j in range(segment_count):
		var mount := group(shell)
		mount.rotation.y = TAU * float(j) / float(segment_count)
		if kind in ["N", "B"]:
			mount.rotation.x = 0.28 if j % 2 else -0.28
		mesh(mount, arc_shape, Vector3.ZERO, frame)
		_star(mount, Vector3(sin(0.74) * 0.88, 0.045, cos(0.74) * 0.88),
			Vector3(0.055, 0.10, 0.055), lum)
		for k in range(9):
			var a := 0.08 + float(k) * 0.165
			var mark := box(mount, Vector3(0.012, 0.012, 0.078 if k % 3 == 0 else 0.045),
				Vector3(sin(a) * 0.88, 0.044, cos(a) * 0.88), dim_gold if light_side else gold)
			mark.rotation.y = a
	for j in range(8):
		var a := TAU * float(j) / 8.0
		rod(core, Vector3(sin(a) * 0.20, -0.40, cos(a) * 0.20),
			Vector3(sin(a) * 0.13, 0.40, cos(a) * 0.13), 0.014, frame)
	BATCH.batch_static(shell)
	BATCH.batch_static(orbit)
	BATCH.batch_static(core)
	# Split armillary arcs and a suspended index star move on separate axes.
	var gimbal := group(root)
	for j in range(3):
		var arc := group(gimbal)
		arc.rotation.y = TAU * float(j) / 3.0
		var strip := mesh(arc, arc_shape, Vector3.ZERO, frame)
		var radius := 0.60 if kind == "P" else 0.68
		strip.scale = Vector3(radius / 0.88, 1.0, radius / 0.88)
		_star(arc, Vector3(0, 0.07, 0.61), Vector3(0.038, 0.078, 0.038), lum)
	BATCH.batch_static(gimbal)
	var index_star := group(root)
	_star(index_star, Vector3(0, 0.79, 0), Vector3(0.068, 0.16, 0.068), lum)
	rod(index_star, Vector3(-0.15, 0.76, 0), Vector3(0.15, 0.76, 0), 0.012, frame)
	rod(index_star, Vector3(0, 0.76, -0.15), Vector3(0, 0.76, 0.15), 0.012, frame)
	BATCH.batch_static(index_star)
	# Graduated linear sights ride on the outside of each armillary. Their
	# movable carriages carry a small faceted index, separate from the rails.
	var carriages: Array[Node3D] = []
	var sight_count := 4 if kind in ["Q", "K"] else (3 if kind == "R" else 2)
	for j in range(sight_count):
		var a := TAU * float(j) / float(sight_count) + 0.26
		var mount := group(root, Vector3(sin(a) * 0.57, -0.37, cos(a) * 0.57))
		mount.rotation.y = a
		var rail := group(mount)
		for side: float in [-1.0, 1.0]:
			rod(rail, Vector3(side * 0.085, 0, 0), Vector3(side * 0.085, 0.67, 0), 0.016, frame)
		for tick in range(5):
			box(rail, Vector3(0.13 if tick % 2 else 0.19, 0.018, 0.035),
				Vector3(0, 0.06 + float(tick) * 0.14, 0), dim_gold)
		BATCH.batch_static(rail)
		var carriage := group(mount)
		box(carriage, Vector3(0.22, 0.085, 0.10), Vector3.ZERO, frame)
		_star(carriage, Vector3(0, 0.04, 0.065), Vector3(0.052, 0.11, 0.05), lum)
		BATCH.batch_static(carriage)
		carriages.append(carriage)
	return {"root": root, "core": core, "orbit": orbit, "fins": fins, "shell": shell,
		"gimbal": gimbal, "index_star": index_star, "carriages": carriages, "kind": kind}

func _effects() -> void:
	for i in range(3):
		var n := group(self)
		ring(n, 1.0, 0.014, Vector3.ZERO, wave_mat)
		waves.append(n)
	for i in range(32):
		debris.append(_star(self, Vector3.ZERO, Vector3.ONE, ice if i % 3 else amber))
	for i in range(12):
		trail.append(_star(self, Vector3.ZERO, Vector3.ONE, ice if white else amber))
	for i in range(2):
		var field := group(self)
		fields.append(field)
		mesh(field, _filament(1.0 if i == 0 else -1.0), Vector3.ZERO, ice if i == 0 else amber)
		for j in range(7):
			var t := float(j + 1) / 8.0
			var a := (1.0 if i == 0 else -1.0) * t * TAU
			var r := 1.20 + t * 0.32
			_star(field, Vector3(sin(a) * r, -0.78 + t * 1.56, cos(a) * r),
				Vector3(0.035, 0.075, 0.035), gold if i == 0 else ice)
		BATCH.batch_static(field)
	cage = group(self)
	for i in range(3):
		var n := ring(cage, 0.95 + i * 0.08, 0.028, Vector3.ZERO, gold)
		n.rotation = Vector3(float(i) * PI / 3.0, 0, float(i) * PI / 3.0)
	flare = point(self, Vector3.ZERO, Color("#9bdbff"), 2.0, 5.0)
	_build_transit_arms()

## The six independently hinged arms form the observatory's near instrument.
## Engraved rails and index stars are batched at each hinge.
func _build_transit_arms() -> void:
	for i in range(6):
		var mount := group(self)
		var arm := group(mount)
		rod(arm, Vector3.ZERO, Vector3(-0.74, 0.10, 0), 0.033, gold)
		rod(arm, Vector3(-0.10, 0.04, 0.10), Vector3(-0.64, 0.13, 0.10), 0.015, dim_gold)
		for j in range(3):
			var x := -0.22 - float(j) * 0.19
			_star(arm, Vector3(x, 0.06, 0.0), Vector3(0.035, 0.065, 0.035), ice)
		_star(arm, Vector3(-0.77, 0.12, 0), Vector3(0.072, 0.14, 0.072), amber)
		BATCH.batch_static(arm)
		mount.set_meta("hinge", arm)
		transit_arms.append(mount)

func _filament(winding: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	for i in range(48):
		for j in range(6):
			for uv: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1),
					Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1)]:
				var t := float(uv.x) / 48.0
				var a := winding * t * TAU
				var b := float(uv.y) / 6.0 * TAU
				var thickness := 0.018 * maxf(0.02, sin(t * PI))
				var r := 1.20 + t * 0.32 + cos(b) * thickness
				s.add_vertex(Vector3(sin(a) * r, -0.78 + t * 1.56 + sin(b) * thickness, cos(a) * r))
	s.generate_normals()
	return s.commit()

func _pose(a: Dictionary, pos: Vector3, size: float, spin: float) -> void:
	var root: Node3D = a.root
	root.position = pos
	root.scale = Vector3.ONE * maxf(0.001, size)
	var deploy := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
	var contact_time := contact_beat(event, String(data.get("skin_id", "astral")))
	var turn := pow(phase(film, 0.31, 0.77), 0.70 if a.kind == "N" else 1.20)
	var sense := -1.0 if a.kind in ["B", "N"] else 1.0
	var inertia := 0.45 if a.kind == "R" else (1.32 if a.kind == "Q" else 1.0)
	var orbit: Node3D = a.orbit
	orbit.rotation = Vector3(spin * 0.63 + 0.2 + deploy * 0.45, spin * 1.7, spin * 0.31)
	orbit.scale = Vector3.ONE * (1.0 + deploy * 0.20)
	orbit.position.y = sin(turn * PI * 2.0) * deploy * 0.27
	var shell: Node3D = a.shell
	shell.rotation = Vector3(deploy * 0.92, sense * turn * TAU * inertia,
		sin(turn * TAU) * deploy * 0.62 * inertia)
	shell.scale = Vector3(1.0 + deploy * 0.30, 1.0, 1.0 + deploy * 0.30)
	var fins: Node3D = a.fins
	fins.rotation = Vector3(sin(turn * PI) * 0.35, spin * 0.25 + sense * turn * 1.1, deploy * 0.28)
	fins.scale = Vector3(1.0 + deploy * 0.38, 1.0 + deploy * 0.18, 1.0 + deploy * 0.25)
	var core: Node3D = a.core
	core.rotation.y = spin * 0.42
	core.scale = Vector3(1.0 - deploy * 0.12, 1.0 + deploy * 0.20, 1.0 - deploy * 0.12)
	var gimbal: Node3D = a.gimbal
	var index_star: Node3D = a.index_star
	var aftershock := maxf(0.0, film - contact_time)
	var ring_down := sin(aftershock * 95.0) * exp(-aftershock * 19.0)
	gimbal.rotation = Vector3(deploy * 0.82, sense * turn * TAU, ring_down * 0.48)
	index_star.rotation.y = sense * (turn * TAU * 1.8 + ring_down * 0.8)
	index_star.position.y = deploy * 0.14 + ring_down * 0.08
	var carriages: Array[Node3D] = a.carriages
	for i in range(carriages.size()):
		var order := float(i) / float(carriages.size())
		var lift := phase(film, 0.22 + order * 0.025, 0.43 + order * 0.025) \
			* (1.0 - phase(film, 0.73, 0.90))
		carriages[i].position.y = 0.13 + lift * (0.32 if i % 2 else 0.47) + ring_down * 0.045

## The different bodies travel along distinct orbital arcs. The end points
## stay fixed so every contact can be sampled or skipped deterministically.
func _approach(t: float, kind: String) -> Vector3:
	var arc := sin(t * PI)
	var pos := Vector3(-2.2, 1.25, 0).lerp(Vector3(0.65, 1.25, 0), t)
	match kind:
		"N":
			pos.y += arc * 1.10
			pos.z -= arc * 0.48
		"B":
			pos.y += arc * 0.25
			pos.z += arc * 0.84
		"R":
			pos.y -= arc * 0.14
		"Q":
			pos.y += arc * 0.78
			pos.z -= arc * 0.83
		"K":
			pos.y += arc * 0.16
		_:
			pos.y += arc * 0.42
	return pos

func _sample_scene(p: float) -> void:
	wca_architecture.sample(p, contact_beat(event, "astral"))
	_sample_star_charts(p)
	film = p
	var contact_time := contact_beat(event, String(data.get("skin_id", "astral")))
	var charge := pulse(p, 0.23, 0.40, 0.50)
	var travel := pow(phase(p, 0.39, contact_time), 1.60 if event == "capture_rook" else 1.24)
	var strike := pulse(p, contact_time - 0.05, contact_time, contact_time + 0.19)
	var pos := _approach(travel, attacker)
	pos.x -= charge * (0.33 if event == "capture_queen" else 0.19)
	var spin := phase(p, 0.34, 0.76) * TAU
	for i in range(orbits.size()):
		var alignment := phase(p, 0.16 + float(i) * 0.035, 0.43 + float(i) * 0.035)
		alignment *= 1.0 - phase(p, 0.75 + float(i) * 0.025, 0.98)
		orbits[i].rotation.y = float(i) * 0.62 + p * (0.32 if i % 2 else -0.32) \
			+ alignment * (0.75 if i % 2 else -0.75)
	var align := phase(p, 0.18, 0.46) * (1.0 - phase(p, 0.73, 0.98))
	for i in range(aperture_leaves.size()):
		var order := float(i) / float(aperture_leaves.size())
		if event == "promotion":
			order = absf(order - 0.5) * 2.0
		elif event == "mate":
			order = 1.0 - order
		var leaf_open := phase(p, 0.17 + order * 0.055, 0.40 + order * 0.055) \
			* (1.0 - phase(p, 0.74 + order * 0.02, 0.97))
		aperture_leaves[i].rotation.z = -1.12 * (1.0 - leaf_open) \
			+ strike * (0.12 if event == "capture_queen" else -0.06)
	aperture_center.rotation.z = align * (1.4 if event == "mate" else 0.65)
	aperture_center.scale = Vector3.ONE * (0.72 + align * (0.50 if event == "promotion" else 0.22))
	if event == "castle":
		var king_t := phase(p, 0.38, contact_time)
		var rook_t := phase(p, 0.45, 0.76)
		var king_arc := Vector3(0, sin(king_t * PI) * 0.75, sin(king_t * PI) * 0.32)
		var rook_arc := Vector3(0, -sin(rook_t * PI) * 0.16, -sin(rook_t * PI) * 0.92)
		_pose(actors[0], Vector3(-1.7, 1.25, 0).lerp(Vector3(0.45, 1.25, 0), king_t) + king_arc, 1.0, spin)
		_pose(actors[1], Vector3(1.7, 1.25, 0).lerp(Vector3(-1.15, 1.25, 0), rook_t) + rook_arc, 1.0, -spin)
	elif event == "promotion":
		pos = Vector3(0, 1.25, 0)
		# The old constellation contracts at the centre, then the new one
		# gathers just below it. Moving a full-size figure through the floor
		# exposed its crown at the bottom of the frame during the close-up.
		var old_size := 1.0 - phase(p, 0.51, 0.67)
		var new_size := phase(p, 0.60, 0.77)
		_pose(actors[0], pos - Vector3.UP * (1.0 - old_size) * 0.12, old_size, spin)
		_pose(actors[1], pos - Vector3.UP * (1.0 - new_size) * 0.30, new_size, -spin)
		var old_root: Node3D = actors[0].root
		var new_root: Node3D = actors[1].root
		old_root.visible = old_size > 0.001
		new_root.visible = new_size > 0.001
	else:
		# At impact the body overshoots, then follows a damped return. A queen
		# capture bends around the focus; a rook capture travels a low straight arc.
		var recoil := sin(phase(p, contact_time, 0.87) * PI) * (1.0 - phase(p, 0.76, 0.94))
		pos.x -= recoil * (0.32 if event == "capture_rook" else 0.15)
		pos.z += recoil * (0.34 if event == "capture_queen" else 0.08)
		_pose(actors[0], pos, 1.0, spin)
		var loss := phase(p, contact_time, 0.89)
		var victim_pos := Vector3(1.75, 1.25, 0)
		if event == "mate":
			victim_pos.y -= loss * 0.20
		else:
			victim_pos += Vector3(0.74, -3.1, -0.22 if event == "capture_rook" else -0.92) * loss
		_pose(actors[1], victim_pos, 1.0, -spin)
		var victim_root: Node3D = actors[1].root
		victim_root.visible = event == "mate" or loss < 0.999
	# Seeking back from a completed promotion or capture restores both roots.
	if event != "promotion":
		var lead_root: Node3D = actors[0].root
		lead_root.visible = true
	if event == "castle":
		var rook_root: Node3D = actors[1].root
		rook_root.visible = true
	var effect_at := Vector3(0, 1.3, 0) if event in ["castle", "promotion"] else Vector3(1.75, 1.3, 0)
	cage.visible = event == "mate" and p > 0.43 and p < 0.98
	cage.position = Vector3(1.75, 1.25, 0)
	cage.rotation.y = spin * 0.45
	cage.scale = Vector3.ONE * maxf(0.001, phase(p, 0.43, contact_time) * (1.0 - phase(p, 0.79, 0.98)))
	# Near meridians turn into the action, with the eclipse closing inward for
	# mate and opening outward for promotion. Hinges settle in sequence.
	for i in range(transit_arms.size()):
		var mount := transit_arms[i]
		var angle := TAU * float(i) / float(transit_arms.size())
		var order := float(i) / float(transit_arms.size() - 1)
		var open := phase(p, 0.18 + order * 0.045, 0.39 + order * 0.045) \
			* (1.0 - phase(p, 0.77 + order * 0.02, 0.99))
		var turn_in := pulse(p, contact_time - 0.07 + order * 0.012,
			contact_time + order * 0.012, 0.95)
		if event == "promotion":
			open = phase(p, 0.20 + absf(order - 0.5) * 0.12, 0.44 + absf(order - 0.5) * 0.12) \
				* (1.0 - phase(p, 0.77, 0.99))
		var radius := 1.82 if event == "mate" else 1.55
		mount.position = Vector3(effect_at.x + cos(angle) * radius, 0.10, sin(angle) * radius)
		mount.rotation.y = -angle
		var arm: Node3D = mount.get_meta("hinge")
		arm.rotation.z = -(open * 0.30 + turn_in * (0.78 if event == "mate" else -0.35))
		arm.rotation.y = open * (0.32 if i % 2 else -0.32)
		mount.visible = open > 0.001
	for i in range(waves.size()):
		var t := clampf((p - (0.48 + i * 0.035)) / 0.32, 0.0, 1.0)
		waves[i].visible = t > 0.0 and t < 1.0
		waves[i].position = effect_at
		waves[i].rotation = Vector3(0.0, 0, 0) if event != "capture_queen" else Vector3(0.35 + i * 0.35, 0, i * 0.2)
		waves[i].position.y = 0.18 + i * 0.025 if event != "capture_queen" else effect_at.y
		waves[i].scale = Vector3.ONE * maxf(0.001, 0.4 + t * (1.8 if event != "capture_rook" else 1.35))
	for i in range(debris.size()):
		var t := clampf((p - contact_time - float(i % 4) * 0.004) / 0.28, 0.0, 1.0)
		var a := _noise(i + 1000) * TAU
		var d := Vector3(cos(a), _noise(i + 1100) * 1.5 - 0.4, sin(a)).normalized()
		debris[i].visible = t > 0.0 and t < 1.0 and event != "castle"
		debris[i].position = effect_at + d * t * (1.5 + _noise(i + 1200) * 2.0) - Vector3.UP * t * t * 1.3
		debris[i].rotation = Vector3(t * 5.0, a, t * 7.0)
		debris[i].scale = Vector3(0.07, 0.18, 0.07) * maxf(0.001, 1.0 - t)
	flare.position = effect_at + Vector3.UP * 0.8
	flare.light_energy = (0.4 + strike * 2.4) * (1.0 if lights_enabled else 0.20)
	var field_open := phase(p, 0.24, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	for i in range(fields.size()):
		var root: Node3D = actors[i].root
		fields[i].visible = field_open > 0.01 and (i == 0 or event in ["castle", "promotion", "capture_queen", "mate"])
		fields[i].position = root.position
		fields[i].rotation = Vector3(sin(p * PI) * (0.40 if i else -0.40), p * TAU * (1.2 if i else -1.2), 0.22)
		fields[i].scale = Vector3.ONE * maxf(0.001, field_open * minf(root.scale.x, 1.0))
	for i in range(trail.size()):
		var tail := float(i + 1) / float(trail.size())
		var previous := pow(phase(p - tail * 0.08, 0.39, contact_time), 1.25)
		trail[i].visible = event in ["castle", "capture_rook", "capture_queen", "mate"] and travel > 0.0 and travel < 1.0
		trail[i].position = _approach(previous, attacker)
		trail[i].scale = Vector3(0.075, 0.075, 0.075) * (1.0 - tail * 0.9)
	var angle := lerpf(-0.68, 0.82, smoothstep(0.0, 1.0, p))
	var distance := 6.9 - strike * 1.2
	_sample_focal_instrument(p, contact_time)
	if event == "capture_rook":
		angle = lerpf(0.80, -0.22, smoothstep(0.0, 1.0, p))
	elif event == "capture_queen":
		angle = sin(p * PI) * 0.78 - 0.35
	elif event == "mate":
		angle = lerpf(-0.72, 0.10, smoothstep(0.18, 0.82, p))
	elif event == "promotion":
		distance -= sin(p * PI) * 0.45
	cam_at(Vector3(sin(angle) * distance, 2.45 + cos(p * PI) * 0.58, cos(angle) * distance),
		Vector3(pos.x * 0.48, 1.5, -0.2), 42.0 - strike * 4.0)
