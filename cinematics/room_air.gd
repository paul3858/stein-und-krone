extends Node3D
## World-space light and drifting material. The same progress always gives the same pose.

const BEAM_SHADER := preload("res://cinematics/room_light.gdshader")
const BUBBLE_SHADER := preload("res://cinematics/room_bubble.gdshader")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const COLORS := [
	Color("#e3b67c"), Color("#e6d793"), Color("#ff7430"), Color("#a1dcff"), Color("#e9ad5b"),
	Color("#68ddd5"), Color("#a996ff"), Color("#f3d9ae"), Color("#80d6ad"), Color("#75ead2")
]
## The floor and source of each shaft are composed for the individual room.
const BEAMS := [
	[[Vector3(-5, 0, -3), Vector3(-2, 9, -5), 1.00, 0.075], [Vector3(4, 0, -5), Vector3(6, 8, -6), 0.72, 0.060]],
	[[Vector3(-4, 0, -2), Vector3(0, 9, -6), 1.30, 0.115], [Vector3(3, 0, -4), Vector3(5, 9, -7), 1.05, 0.090], [Vector3(-1, 0, -6), Vector3(2, 8, -8), 0.55, 0.070]],
	[[Vector3(-5, 0, -5), Vector3(-4, 5, -7), 0.65, 0.085], [Vector3(5, 0, -4), Vector3(3, 6, -7), 0.65, 0.095]],
	[[Vector3(-4, 0, -5), Vector3(-2, 8, -7), 0.56, 0.090], [Vector3(4, 0, -4), Vector3(5, 9, -6), 0.85, 0.095]],
	[[Vector3(-5, 0, -4), Vector3(-1, 8, -7), 0.72, 0.075], [Vector3(4, 0, -4), Vector3(2, 8, -7), 0.60, 0.065]],
	[[Vector3(-3, 0, -3), Vector3(-1, 9, -6), 1.15, 0.110], [Vector3(4, 0, -4), Vector3(6, 9, -7), 0.85, 0.095]],
	[[Vector3(-5, 0, -6), Vector3(-1, 8, -8), 0.68, 0.055], [Vector3(5, 0, -5), Vector3(2, 8, -8), 0.70, 0.065]],
	[[Vector3(-5, 0, -4), Vector3(-1, 9, -7), 1.05, 0.080], [Vector3(4, 0, -4), Vector3(5, 9, -6), 0.72, 0.075]],
	[[Vector3(-4, 0, -5), Vector3(-3, 8, -8), 0.55, 0.065], [Vector3(4, 0, -5), Vector3(2, 8, -8), 0.60, 0.070]],
	[[Vector3(-5, 0, -5), Vector3(-2, 9, -8), 0.83, 0.090], [Vector3(4, 0, -5), Vector3(5, 9, -8), 1.10, 0.100]]
]
const COUNTS := [55, 78, 82, 88, 52, 48, 72, 54, 60, 90]

var style := 0
var event_strength := 1.0
var beams: Array[MeshInstance3D] = []
var beam_data: Array = []
var particles: MultiMeshInstance3D
var seeds: Array[Vector4] = []

func _noise(n: float) -> float:
	return fposmod(sin(n * 127.1 + 31.7) * 43758.5453, 1.0)

func configure(id: String, event: String, lighting: bool) -> void:
	style = maxi(0, IDS.find(id))
	event_strength = 1.3 if event == "mate" else (1.15 if event == "capture_queen" or event == "promotion" else 0.85)
	if lighting:
		for i in range(BEAMS[style].size()):
			var spec: Array = BEAMS[style][i]
			var shape := CylinderMesh.new()
			shape.top_radius = 0.22
			shape.bottom_radius = 1.0
			shape.height = 1.0
			shape.radial_segments = 24
			var material := ShaderMaterial.new()
			material.shader = BEAM_SHADER
			material.set_shader_parameter("beam_color", COLORS[style])
			material.set_shader_parameter("strength", float(spec[3]) * event_strength)
			material.set_shader_parameter("pattern", style)
			material.set_shader_parameter("variation", float(i) * 2.7 + style)
			var beam := MeshInstance3D.new()
			beam.mesh = shape
			beam.material_override = material
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(beam)
			beams.append(beam)
			beam_data.append(spec)
	_make_particles(lighting)
	sample(0.0)

func _crystal() -> ArrayMesh:
	var points := [
		Vector3(0, 1, 0), Vector3(0.5, 0, 0), Vector3(0, 0, 0.5),
		Vector3(-0.5, 0, 0), Vector3(0, 0, -0.5), Vector3(0, -1, 0)
	]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a: Vector3 = points[1 + i]
		var b: Vector3 = points[1 + (i + 1) % 4]
		for v: Vector3 in [points[0], b, a, points[5], a, b]:
			tool.add_vertex(v)
	tool.generate_normals()
	return tool.commit()

func _make_particles(lighting: bool) -> void:
	var count: int = COUNTS[style] if lighting else int(COUNTS[style] / 2.0)
	var shape: Mesh
	if style == 5:
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		shape = sphere
	else:
		shape = _crystal()
	var material: Material
	if style == 5:
		var bubble := ShaderMaterial.new()
		bubble.shader = BUBBLE_SHADER
		material = bubble
	else:
		var flat := StandardMaterial3D.new()
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if style in [2, 4, 6, 8] else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		flat.roughness = 0.78
		flat.vertex_color_use_as_albedo = true
		material = flat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = shape
	multi.instance_count = count
	for i in range(count):
		var n := float(i + style * 313)
		seeds.append(Vector4(_noise(n + 1), _noise(n + 12), _noise(n + 39), _noise(n + 77)))
		var tint: Color = Color(COLORS[style]).lerp(Color.WHITE, _noise(n + 94) * 0.22)
		tint.a = 1.0
		multi.set_instance_color(i, tint)
	particles = MultiMeshInstance3D.new()
	particles.multimesh = multi
	particles.material_override = material
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)

func sample(p: float) -> void:
	for i in range(beams.size()):
		var spec: Array = beam_data[i]
		var bottom: Vector3 = spec[0]
		var top: Vector3 = spec[1]
		top.x += sin(p * TAU * 0.55 + i + style) * 0.32
		top.z += cos(p * TAU * 0.38 + i) * 0.16
		var axis := top - bottom
		var node := beams[i]
		node.position = (bottom + top) * 0.5
		node.basis = Basis(Quaternion(Vector3.UP, axis.normalized())).scaled_local(Vector3(float(spec[2]), axis.length(), float(spec[2])))
		(node.material_override as ShaderMaterial).set_shader_parameter("progress", p)
	if not is_instance_valid(particles):
		return
	var multi := particles.multimesh
	for i in range(seeds.size()):
		var s := seeds[i]
		var u := fposmod(s.w + p * (0.32 + s.z * 0.25) * event_strength, 1.0)
		var angle := s.x * TAU
		var radius := 2.0 + s.y * 5.3
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var y := 0.2
		var stretch := Vector3.ONE
		match style:
			0: # Falling mineral dust
				y = 6.0 - 5.8 * u * u
				x += u * 0.65
				stretch = Vector3(0.8, 1.1, 0.8)
			1: # Drifting pollen and leaflets
				y = 0.15 + u * 4.7
				x += sin(u * TAU * 1.4 + angle) * 0.55
				z += cos(u * TAU + angle) * 0.40
				stretch = Vector3(1.5, 0.42, 0.8)
			2: # Buoyant, turbulent embers
				y = 0.2 + u * 6.0
				x += sin(u * 15.0 + angle) * u * 0.62
				z += cos(u * 11.0 + angle) * 0.38
				stretch = Vector3(0.65, 2.3, 0.65)
			3: # Windblown ice crystals
				y = 6.0 - u * 5.8
				x += u * 2.3
				z += sin(u * TAU + angle) * 0.32
				stretch = Vector3(0.6, 1.8, 0.6)
			4: # Sparks travel along elliptical gear paths
				var a := angle + u * TAU
				x = cos(a) * radius
				z = sin(a) * radius * 0.72
				y = 0.55 + s.z * 3.8 + sin(a * 2.0) * 0.18
				stretch = Vector3(0.7, 1.5, 0.7)
			5: # Expanding rising bubbles
				y = 0.12 + u * 6.2
				x += sin(u * 8.0 + angle) * 0.48
				z += cos(u * 8.0 + angle) * 0.48
				stretch = Vector3(1.0, 0.90 + u * 0.12, 1.0) * (0.65 + u * 0.8)
			6: # Slow stellar orbits
				var a := angle + u * TAU * 1.5
				x = cos(a) * radius
				z = sin(a) * radius
				y = 2.1 + sin(a * 2.0 + s.z) * 1.8
				stretch = Vector3(0.8, 1.9, 0.8)
			7: # Glaze flakes turn in an updraft
				y = 0.2 + u * 4.3
				x += sin(u * 9.0 + angle) * 0.48
				stretch = Vector3(1.5, 0.40, 0.9)
			8: # Incense spirals upward
				var a := angle + u * TAU * 2.0
				x = cos(a) * radius * 0.68
				z = sin(a) * radius * 0.68
				y = 0.18 + u * 5.3
				stretch = Vector3(0.65, 1.7, 0.65)
			9: # Fine snow carried along the aurora wind
				y = 5.8 - u * 5.5
				x += u * 3.1
				z += sin(u * 6.0 + angle) * 0.28
				stretch = Vector3(0.65, 1.4, 0.65)
		var fade := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.85, 1.0, u))
		var size := (0.014 + s.z * (0.043 if style == 5 else 0.025)) * fade
		var rot := Vector3(angle + u * 2.0, angle * 0.6 + u, s.z * TAU + u * 3.0)
		var transform := Transform3D(Basis.from_euler(rot).scaled_local(stretch * maxf(0.0001, size)), Vector3(x, y, z))
		multi.set_instance_transform(i, transform)
