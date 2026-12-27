extends "res://cinematics/world_base.gd"
const RoomVariants := preload("res://cinematics/world_pja_variants_047.gd")
var film_room_variant: RoomVariants
## A suspended palace of carved jade. The pieces become folding seal stones.

const BATCH := preload("res://cinematics/world_material_tools.gd")
const Grounding := preload("res://cinematics/film_grounding.gd")
var stone: Material
var pale: Material
var edge: Material
var dark: Material
var red: StandardMaterial3D
var gold: StandardMaterial3D
var light: StandardMaterial3D
var actors: Array[Dictionary] = []
var seals: Array[Node3D] = []
var gong: Node3D
var shutters: Array[Node3D] = []
var ripples: Array[Node3D] = []
var chips: Array[MeshInstance3D] = []
var seals_in_flight: Array[Node3D] = []
var gong_waves: Array[Node3D] = []
var gate_leaves: Array[Node3D] = []
var terrace_seals: Array[Node3D] = []
var seal_dials: Array[Node3D] = []
var gleam: OmniLight3D
var jade_shader: Shader
var contact_mat: ShaderMaterial
var pyramid: ArrayMesh
var inverted_pyramid: ArrayMesh
var plate_mesh: ArrayMesh
var line_mesh: CylinderMesh
var stud_mesh: CylinderMesh
var film := 0.0

func _build_scene() -> void:
	set_atmosphere(Color("#18332f"), Color("#cad6c9"), 0.32, 0.010)
	var key := sun(Vector3(-0.65, -1.0, -0.5), Color("#ffe4bb"), 0.67)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	sun(Vector3(0.7, -0.40, 0.55), Color("#95d7c6"), 0.28)
	stone = _jade_material(Color("#25876a"))
	pale = _jade_material(Color("#80c6a0"))
	edge = _jade_material(Color("#145443"))
	dark = _jade_material(Color("#173b33"))
	red = mat(Color("#a34431"), 0.38, 0.35)
	gold = mat(Color("#d8ad67"), 0.70, 0.28)
	light = mat(Color("#78bf99"), 0.18, 0.24, 0.17)
	contact_mat = _contact_material()
	plate_mesh = _carved_plate()
	line_mesh = CylinderMesh.new()
	line_mesh.top_radius = 0.012
	line_mesh.bottom_radius = 0.012
	line_mesh.height = 0.52
	line_mesh.radial_segments = 8
	stud_mesh = CylinderMesh.new()
	stud_mesh.top_radius = 0.045
	stud_mesh.bottom_radius = 0.045
	stud_mesh.height = 0.035
	stud_mesh.radial_segments = 4
	_palace()
	_moving_palace()
	_build_seal_dials()
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	actors.append(_seal_body(kind, white))
	if event == "castle":
		actors.append(_seal_body("R", white))
	elif event in ["capture_rook", "capture_queen", "mate"]:
		var target := "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q"))
		actors.append(_seal_body(target, not white))
	elif event == "promotion":
		actors.append(_seal_body(promotion if promotion in ["Q", "R", "B", "N"] else "Q", white))
	_gong_and_effects()
	register_identity(actors[0].root, kind, white)
	if event == "castle":
		register_identity(actors[1].root, "R", white)
	elif event == "promotion":
		register_identity(actors[1].root, promotion if promotion in ["Q", "R", "B", "N"] else "Q", white)
	elif event in ["capture_rook", "capture_queen", "mate"]:
		register_identity(actors[1].root, "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q")), not white)
	_build_pja_seal_lock()
	var style := int(data.get("film_variant", 0))
	if style > 0:
		film_room_variant = RoomVariants.new()
		add_child(film_room_variant)
		film_room_variant.configure("jade", event, style)

## Carved seal dials are nested jade squares. Their separate stone layers
## rotate around a vermilion core, exposing different cuts as they interlock.
func _build_seal_dials() -> void:
	for side: float in [-1.0, 1.0]:
		var dial := group(self, Vector3(side * 5.3, 0.02, -7.6))
		dial.set_meta("side", side)
		seal_dials.append(dial)
		var foot := group(dial)
		cylinder(foot, 0.84, 1.0, 0.28, Vector3(0, 0.14, 0), edge, 8)
		cylinder(foot, 0.67, 0.81, 0.10, Vector3(0, 0.32, 0), gold, 8)
		box(foot, Vector3(0.36, 1.08, 0.35), Vector3(0, 0.86, 0), stone)
		box(foot, Vector3(1.95, 1.95, 0.22), Vector3(0, 1.86, 0), edge)
		box(foot, Vector3(1.68, 1.68, 0.08), Vector3(0, 1.86, 0.14), dark)
		BATCH.batch_static(foot)
		var outer := group(dial, Vector3(0, 1.86, 0.23))
		outer.name = "Outer"
		for i in range(4):
			var corner := group(outer)
			corner.rotation.z = PI * 0.5 * float(i)
			box(corner, Vector3(1.57, 0.19, 0.12), Vector3(0, 0.73, 0), stone)
			rod(corner, Vector3(-0.74, 0.83, 0.07), Vector3(0.74, 0.83, 0.07), 0.025, gold)
			rod(corner, Vector3(-0.54, 0.64, 0.07), Vector3(-0.54, 0.44, 0.07), 0.035, pale)
			rod(corner, Vector3(-0.54, 0.44, 0.07), Vector3(-0.30, 0.44, 0.07), 0.035, pale)
		BATCH.batch_static(outer)
		var inner := group(dial, Vector3(0, 1.86, 0.34))
		inner.name = "Inner"
		for i in range(4):
			var cut := group(inner)
			cut.rotation.z = PI * 0.5 * float(i) + PI * 0.25
			box(cut, Vector3(0.095, 0.52, 0.075), Vector3(0, 0.37, 0), pale)
			box(cut, Vector3(0.23, 0.08, 0.08), Vector3(0.07, 0.59, 0.01), gold)
		BATCH.batch_static(inner)
		var core := _diamond(dial, Vector3(0, 1.86, 0.42), 0.0, 0.20, 0.15, red)
		core.name = "Core"
		core.rotation.x = PI * 0.5

func _sample_seal_dials(p: float) -> void:
	for dial: Node3D in seal_dials:
		var side := float(dial.get_meta("side"))
		var outer := dial.get_node("Outer") as Node3D
		var inner := dial.get_node("Inner") as Node3D
		var core := dial.get_node("Core") as Node3D
		var order := 0.0
		var turn := 0.0
		match event:
			"castle":
				order = 0.12 if side < 0.0 else 0.0
				turn = side * PI * 0.5
			"promotion":
				turn = PI * 0.75
			"capture_rook":
				order = 0.12 if side < 0.0 else 0.0
				turn = PI * 0.5
			"capture_queen":
				order = 0.12 if side > 0.0 else 0.0
				turn = -side * PI
			"mate":
				turn = -side * PI * 0.5
		var unlock := phase(p, 0.21 + order, 0.55 + order) * (1.0 - phase(p, 0.73, 0.99))
		var inset := phase(p, 0.30 + order, 0.55 + order) * (1.0 - phase(p, 0.76, 0.98))
		outer.rotation.z = turn * unlock
		inner.rotation.z = -turn * 1.5 * unlock
		inner.position.z = 0.34 + inset * 0.075
		core.position.z = 0.42 + inset * (0.18 if event == "promotion" else 0.08)

func _jade_material(color: Color, floor_finish := false) -> ShaderMaterial:
	if jade_shader == null:
		jade_shader = Shader.new()
		jade_shader.code = """
shader_type spatial;
uniform vec4 base_color : source_color;
uniform float roughness_offset = 0.0;
uniform float surface_metalness = 0.30;
varying vec3 world_pos;
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 q = world_pos.xz * 0.9 + world_pos.y * vec2(0.7,1.4);
	float n = noise2(q)*0.66 + noise2(q*2.7)*0.34;
	float veins = 1.0-smoothstep(0.018,0.07,abs(n-0.49));
	ALBEDO = base_color.rgb * (0.87 + n*0.20 + veins*0.075);
	METALLIC = surface_metalness;
	ROUGHNESS = 0.25 + 0.19*n + roughness_offset;
}
"""
	var material := ShaderMaterial.new()
	material.shader = jade_shader
	material.set_shader_parameter("base_color", color)
	if floor_finish:
		material.set_shader_parameter("roughness_offset", 0.32)
		material.set_shader_parameter("surface_metalness", 0.12)
	return material

func _contact_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	ALBEDO = vec3(0.012,0.038,0.026);
	ALPHA = (1.0-smoothstep(0.26,1.0,d))*0.56;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _diamond(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, material: Material) -> MeshInstance3D:
	var n: MeshInstance3D
	if top == 0.0 or bottom == 0.0:
		if pyramid == null:
			pyramid = _pyramid(false)
			inverted_pyramid = _pyramid(true)
		var radius := maxf(top, bottom)
		var key := "pyramid" + str(top, bottom, height)
		if not _mesh_cache.has(key):
			var shaped := SurfaceTool.new()
			shaped.begin(Mesh.PRIMITIVE_TRIANGLES)
			shaped.append_from(pyramid if top == 0.0 else inverted_pyramid, 0,
				Transform3D(Basis.from_scale(Vector3(radius, height, radius)), Vector3.ZERO))
			_mesh_cache[key] = shaped.commit()
		n = mesh(parent, _mesh_cache[key], at, material)
	else:
		n = cylinder(parent, top, bottom, height, at, material, 4)
	n.rotation.y = PI * 0.25
	return n

func _pyramid(inverted: bool) -> ArrayMesh:
	# Explicit triangles keep the tip free of zero-area cylinder faces.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var y := 0.5 if inverted else -0.5
	var tip := Vector3(0, -y, 0)
	var center := Vector3(0, y, 0)
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var b := TAU * float(i + 1) / 4.0
		var va := Vector3(sin(a), y, cos(a))
		var vb := Vector3(sin(b), y, cos(b))
		var vertices := [tip, va, vb, va, center, vb] if inverted else [va, tip, vb, va, vb, center]
		for v: Vector3 in vertices:
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _carved_plate() -> ArrayMesh:
	# Raised ridge, bevel and underside of a hand-cut seal leaf.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var rim := [Vector3(0, 0, 0), Vector3(-0.15, 0.32, 0), Vector3(0, 0.72, 0),
		Vector3(0.15, 0.32, 0)]
	for i in range(4):
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 4]
		for v: Vector3 in [a, b, Vector3(0, 0.34, 0.075), b, a, Vector3(0, 0.34, -0.045)]:
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _fold_batch(parent: Node3D, shape: Mesh, material: Material, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return batch

func _outline(parent: Node3D, radius: float, height: float, width: float, material: Material) -> void:
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var b := TAU * float(i + 1) / 4.0
		rod(parent, Vector3(sin(a) * radius, height, cos(a) * radius),
			Vector3(sin(b) * radius, height, cos(b) * radius), width, material)

## The paired inner doors swing into the passage. Their ornaments are batched
## with each leaf, so opening the palace costs only two moving transforms.
func _moving_palace() -> void:
	for side: float in [-1.0, 1.0]:
		var hinge := group(self, Vector3(side * 3.15, -0.35, -10.3))
		gate_leaves.append(hinge)
		var leaf := group(hinge)
		var inward := -side
		box(leaf, Vector3(3.0, 5.2, 0.20), Vector3(inward * 1.5, 2.6, 0), red)
		box(leaf, Vector3(2.70, 4.86, 0.12), Vector3(inward * 1.5, 2.6, 0.13), edge)
		for y: float in [0.20, 1.28, 3.95, 5.0]:
			box(leaf, Vector3(2.90, 0.075, 0.12), Vector3(inward * 1.5, y, 0.23), gold)
		for x: float in [0.12, 2.88]:
			box(leaf, Vector3(0.075, 4.82, 0.12), Vector3(inward * x, 2.6, 0.23), gold)
		for y: float in [0.74, 4.48]:
			for j in range(5):
				var stud := _diamond(leaf, Vector3(inward * (0.42 + j * 0.54), y, 0.25), 0.10, 0.10, 0.075, pale)
				stud.rotation.x = PI * 0.5
		var seal := group(leaf, Vector3(inward * 1.5, 2.62, 0.24))
		seal.rotation.x = PI * 0.5
		_outline(seal, 0.98, 0, 0.075, gold)
		_outline(seal, 0.65, 0.025, 0.055, pale)
		_diamond(seal, Vector3.ZERO, 0.0, 0.27, 0.25, light)
		BATCH.batch_static(leaf)
	# Incised terraces rise in sequence around the action. The center stays clear.
	for i in range(8):
		var a := TAU * float(i) / 8.0 + PI * 0.125
		var terrace := group(self, Vector3(sin(a) * 3.35, -0.12, cos(a) * 3.35))
		terrace.rotation.y = a
		var tile := group(terrace)
		box(tile, Vector3(1.05, 0.11, 0.68), Vector3.ZERO, stone if i % 2 else edge)
		var seal := group(tile, Vector3(0, 0.065, 0))
		_outline(seal, 0.26, 0, 0.022, gold)
		_diamond(seal, Vector3.ZERO, 0.0, 0.095, 0.07, light)
		BATCH.batch_static(tile)
		terrace_seals.append(tile)

func _palace() -> void:
	var hall := group(self)
	var floor_dark := _jade_material(Color("#173b33"), true)
	var floor_stone := _jade_material(Color("#25876a"), true)
	var floor_edge := _jade_material(Color("#145443"), true)
	# A lower terrace carries the receding galleries, leaving the central seal suspended.
	box(hall, Vector3(38, 0.36, 36), Vector3(0, -2.15, -8), floor_dark)
	for i in range(7):
		var z := -5.0 - i * 3.4
		for side: float in [-1.0, 1.0]:
			var x := side * (6.6 + i * 0.36)
			box(hall, Vector3(2.1, 0.17, 3.0), Vector3(x, -1.88, z), floor_edge)
			box(hall, Vector3(0.055, 0.025, 2.8), Vector3(x - side * 0.92, -1.78, z), gold)
	# A distant carved screen gives the gate passage a visible end.
	box(hall, Vector3(38, 11, 0.8), Vector3(0, 3.2, -26.0), edge)
	for i in range(13):
		var x := (float(i) - 6.0) * 2.7
		box(hall, Vector3(0.15, 8.5, 0.18), Vector3(x, 3.0, -25.52), gold)
		var seal := _diamond(hall, Vector3(x + 1.3, 3.7, -25.35), 0.72, 0.72, 0.12, stone)
		seal.rotation.x = PI * 0.5
		box(hall, Vector3(2.5, 0.10, 0.14), Vector3(x + 1.3, 1.3, -25.49), gold)
		# Layered relief surrounds the recessed lozenges on the rear screen.
		for y: float in [0.2, 1.7, 5.7, 6.05]:
			box(hall, Vector3(2.48, 0.075, 0.22), Vector3(x + 1.3, y, -25.45), stone if y < 5.0 else gold)
		var relief := group(hall, Vector3(x + 1.3, 3.7, -25.20))
		relief.rotation.x = PI * 0.5
		_outline(relief, 0.88, 0, 0.048, gold)
		_outline(relief, 0.43, 0.025, 0.035, pale)
	# The central floating seal has a pointed underside and layered carved rims.
	_diamond(hall, Vector3(0, -1.65, 0), 5.0, 0.65, 2.0, edge)
	_diamond(hall, Vector3(0, -0.53, 0), 5.25, 5.15, 0.23, gold)
	# The seal's walkable surfaces are satin cut jade. Keep the carved veins
	# while broadening and dimming the direct light reflection on the floor.
	_diamond(hall, Vector3(0, -0.34, 0), 5.05, 5.25, 0.20, floor_stone)
	_diamond(hall, Vector3(0, -0.17, 0), 4.95, 4.95, 0.10, floor_dark)
	for r: float in [1.0, 2.75, 4.35, 4.67]:
		_outline(hall, r, -0.105, 0.024 if r < 4.5 else 0.052, gold if r > 4.5 else edge)
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var pt := Vector3(sin(a) * 4.85, -0.08, cos(a) * 4.85)
		_diamond(hall, pt, 0.13, 0.28, 0.18, pale)
	# Interrupted engraved lines form a seal around the empty action space.
	for i in range(16):
		var a := TAU * float(i) / 16.0
		var motif := group(hall, Vector3(sin(a) * 3.55, -0.105, cos(a) * 3.55))
		motif.rotation.y = a
		var lo := Vector3(0, 0, -0.24)
		var le := Vector3(-0.15, 0, 0)
		var hi := Vector3(0, 0, 0.28)
		var ri := Vector3(0.15, 0, 0)
		for pair: Array in [[lo, le], [le, hi], [hi, ri], [ri, lo]]:
			rod(motif, pair[0], pair[1], 0.014, gold if i % 4 == 0 else edge)
		rod(motif, Vector3(0, 0, -0.09), Vector3(0, 0, 0.12), 0.014, stone)
	# Successive gates frame a deep passage; their roofs rise in stepped tiers.
	for j in range(3):
		var z := -7.5 - j * 5.8
		var width := 5.9 + j * 1.0
		var top := 6.7 + j * 0.85
		for side: float in [-1.0, 1.0]:
			var x := side * width
			box(hall, Vector3(1.00, 0.28, 1.20), Vector3(x, -0.63, z), gold)
			box(hall, Vector3(0.65, top + 0.5, 0.78), Vector3(x, top * 0.5 - 0.4, z), red)
			box(hall, Vector3(0.12, top - 0.6, 0.08), Vector3(x - side * 0.27, top * 0.5, z + 0.41), gold)
			for y: float in [0.15, top - 0.7, top - 0.35]:
				box(hall, Vector3(0.89, 0.16, 0.98), Vector3(x, y, z), gold)
			for y: float in [1.0, 2.4, 3.8, 5.2]:
				var inset := _diamond(hall, Vector3(x, y, z + 0.43), 0.19, 0.19, 0.08, stone)
				inset.rotation.x = PI * 0.5
				box(hall, Vector3(0.035, 0.82, 0.05), Vector3(x + side * 0.22, y, z + 0.41), gold)
		box(hall, Vector3(width * 2.0 + 1.1, 0.52, 1.0), Vector3(0, top, z), stone)
		for k in range(3):
			var y := top + 0.42 + k * 0.29
			box(hall, Vector3(width * 2.0 + 1.8 - k * 0.95, 0.25, 1.7 - k * 0.35),
				Vector3(0, y, z), edge if k != 1 else gold)
		for side: float in [-1.0, 1.0]:
			var tip := box(hall, Vector3(1.1, 0.24, 1.2), Vector3(side * (width + 0.8), top + 0.65, z), pale)
			tip.rotation.z = side * 0.31
	# Side terraces and hanging lamps, outside the camera's central path.
	for i in range(8):
		var z := 4.0 - i * 2.9
		for side: float in [-1.0, 1.0]:
			var x := side * (9.0 + i * 0.25)
			box(hall, Vector3(2.2, 0.24, 2.7), Vector3(x, -1.3, z), floor_edge)
			_diamond(hall, Vector3(x, -0.92, z), 0.58, 0.90, 0.35, stone)
			rod(hall, Vector3(x, -0.7, z), Vector3(x, 1.5, z), 0.065, gold)
			_diamond(hall, Vector3(x, 1.5, z), 0.0, 0.34, 0.70, light)
			_diamond(hall, Vector3(x, 1.15, z), 0.34, 0.0, 0.22, gold)
	BATCH.batch_static(hall)
	for i in range(3):
		var root := group(self, Vector3((i - 1) * 4.8, 3.0 + (i % 2) * 1.4, -12.0 - i * 1.6))
		seals.append(root)
		var ornament := group(root)
		ornament.rotation.x = PI * 0.5
		_outline(ornament, 0.92, 0.0, 0.075, gold)
		_outline(ornament, 0.57, 0.0, 0.055, pale)
		_diamond(ornament, Vector3.ZERO, 0.32, 0.32, 0.20, light)
		BATCH.batch_static(ornament)

func _seal_body(kind: String, light_side: bool) -> Dictionary:
	var root := group(self)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.65, 1.65)
	var contact := mesh(self, quad, Vector3.ZERO, contact_mat)
	contact.rotation.x = -PI * 0.5
	var base := group(root)
	var top := group(root)
	var flying := group(root)
	var folds: Array[MultiMesh] = []
	var fold_angles: Array[float] = []
	var pendants: Array[Node3D] = []
	var body_mat := pale if light_side else stone
	var trim := gold if light_side else red
	_diamond(base, Vector3(0, -0.53, 0), 0.40, 0.26, 0.22, edge)
	_diamond(base, Vector3(0, -0.39, 0), 0.43, 0.43, 0.08, trim)
	# A carved collar and four inset seal corners anchor the moving tablets.
	_outline(base, 0.39, -0.35, 0.019, gold)
	for i in range(4):
		var a := TAU * float(i) / 4.0
		var corner := group(base, Vector3(sin(a) * 0.32, -0.27, cos(a) * 0.32))
		corner.rotation.y = a
		_diamond(corner, Vector3.ZERO, 0.0, 0.069, 0.15, body_mat)
		_diamond(corner, Vector3(0, 0.01, 0.034), 0.0, 0.027, 0.065, light).rotation.x = PI * 0.5
	match kind:
		"P":
			_diamond(top, Vector3(0, 0.04, 0), 0.0, 0.32, 0.75, body_mat)
			_diamond(flying, Vector3(0, 0.49, 0), 0.0, 0.10, 0.20, light)
		"N":
			for i in range(3):
				var blade := _diamond(top, Vector3(-0.28 + i * 0.22, 0.08 + i * 0.13, 0), 0.0, 0.19, 0.84 - i * 0.09, body_mat)
				blade.rotation.z = -0.58
				# Nested ridges follow each swept seal blade.
				var rib := group(top, Vector3(-0.28 + i * 0.22, 0.08 + i * 0.13, 0.09))
				rib.rotation.z = -0.58
				rod(rib, Vector3(0, -0.28, 0.04), Vector3(0, 0.26 - i * 0.035, 0.02), 0.020, trim)
				for y: float in [-0.16, 0.02]:
					rod(rib, Vector3(-0.072, y + 0.04, 0.02), Vector3(0, y, 0.04), 0.013, gold)
			_outline(flying, 0.51, 0.0, 0.035, trim)
		"B":
			for s: float in [-1.0, 1.0]:
				var blade := _diamond(top, Vector3(s * 0.19, 0.12, 0), 0.0, 0.20, 0.94, body_mat)
				blade.rotation.z = s * 0.29
				rod(top, Vector3(s * 0.19, -0.10, 0.11), Vector3(s * 0.30, 0.35, 0.055), 0.018, gold)
			box(top, Vector3(0.39, 0.07, 0.14), Vector3(0, 0.15, 0), trim)
			_outline(flying, 0.52, 0.0, 0.04, trim)
		"R":
			for i in range(3):
				_diamond(top, Vector3(0, -0.13 + i * 0.23, 0), 0.43 - i * 0.045, 0.48 - i * 0.045, 0.16, body_mat)
				_diamond(top, Vector3(0, -0.04 + i * 0.23, 0), 0.45 - i * 0.045, 0.45 - i * 0.045, 0.05, trim)
			for i in range(4):
				var a := TAU * float(i) / 4.0
				var crenel := group(top, Vector3(sin(a) * 0.26, 0.34, cos(a) * 0.26))
				crenel.rotation.y = a
				box(crenel, Vector3(0.19, 0.22, 0.16), Vector3.ZERO, body_mat)
				box(crenel, Vector3(0.21, 0.045, 0.18), Vector3(0, 0.12, 0), gold)
			_diamond(flying, Vector3(0, 0.59, 0), 0.0, 0.17, 0.28, light)
		"Q":
			_diamond(top, Vector3(0, 0.1, 0), 0.11, 0.34, 0.74, body_mat)
			for i in range(6):
				var a := TAU * float(i) / 6.0
				var petal := _diamond(flying, Vector3(sin(a) * 0.39, 0.13, cos(a) * 0.39), 0.0, 0.15, 0.57, trim)
				petal.rotation = Vector3(cos(a) * 0.5, 0, -sin(a) * 0.5)
				var socket := group(flying, Vector3(sin(a) * 0.39, -0.08, cos(a) * 0.39))
				socket.rotation.y = a
				_diamond(socket, Vector3.ZERO, 0.0, 0.085, 0.14, pale)
			_diamond(top, Vector3(0, 0.57, 0), 0.0, 0.16, 0.27, light)
		_:
			_diamond(top, Vector3(0, 0.03, 0), 0.25, 0.36, 0.66, body_mat)
			_diamond(top, Vector3(0, 0.35, 0), 0.39, 0.25, 0.14, trim)
			_diamond(top, Vector3(0, 0.57, 0), 0.11, 0.15, 0.36, body_mat)
			box(top, Vector3(0.44, 0.10, 0.10), Vector3(0, 0.63, 0), trim)
			for x: float in [-0.17, 0.17]:
				_diamond(top, Vector3(x, 0.63, 0.06), 0.0, 0.075, 0.12, light).rotation.x = PI * 0.5
			_outline(flying, 0.56, 0.1, 0.045, trim)
	# Incised lozenges repeat on the four faces of each carved seal.
	if kind in ["B", "Q", "K"]:
		for i in range(4):
			var face := group(top)
			face.rotation.y = TAU * float(i) / 4.0
			var lo := Vector3(0, -0.17, 0.29)
			var le := Vector3(-0.13, 0.06, 0.30)
			var hi := Vector3(0, 0.29, 0.27)
			var ri := Vector3(0.13, 0.06, 0.30)
			for pair: Array in [[lo, le], [le, hi], [hi, ri], [ri, lo]]:
				rod(face, pair[0], pair[1], 0.018, trim)
			_diamond(face, Vector3(0, 0.06, 0.31), 0.065, 0.065, 0.035, light).rotation.x = PI * 0.5
	# Hinged jade leaves expose their gilded ridges when the seal opens.
	var count := 3 if kind == "P" or kind == "N" else (2 if kind == "B" else (6 if kind == "Q" else 4))
	folds.append(_fold_batch(root, plate_mesh, body_mat, count))
	folds.append(_fold_batch(root, line_mesh, trim, count))
	folds.append(_fold_batch(root, stud_mesh, light, count))
	for i in range(count):
		var a := TAU * float(i) / float(count)
		if kind == "N":
			a = -0.9 + float(i) * 0.55
		fold_angles.append(a)
	# Suspended seal tablets swing from the carved base as the jade opens.
	for i in range(4):
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var hinge := group(root, Vector3(sin(a) * 0.37, -0.37, cos(a) * 0.37))
		hinge.rotation.y = a
		var link := ring(hinge, 0.058, 0.016, Vector3.ZERO, trim)
		link.rotation.x = PI * 0.5
		rod(hinge, Vector3(0, -0.03, 0), Vector3(0, -0.16, 0), 0.018, trim)
		_diamond(hinge, Vector3(0, -0.24, 0), 0.0, 0.085, 0.23, body_mat)
		_diamond(hinge, Vector3(0, -0.23, 0.035), 0.0, 0.038, 0.12, light)
		BATCH.batch_static(hinge)
		pendants.append(hinge)
	BATCH.batch_static(base)
	BATCH.batch_static(top)
	BATCH.batch_static(flying)
	for layer in [base, top, flying]:
		for part in layer.get_children():
			if part is MeshInstance3D:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return {"root": root, "top": top, "fly": flying, "contact": contact, "folds": folds, "angles": fold_angles, "pendants": pendants, "kind": kind}

func _gong_and_effects() -> void:
	# The gong hangs from a stepped lintel by two alternating jade links.
	var frame := group(self)
	for side: float in [-1.0, 1.0]:
		var x := side * 1.62
		box(frame, Vector3(0.20, 6.9, 0.34), Vector3(x, 1.60, -8.2), red)
		box(frame, Vector3(0.055, 6.3, 0.06), Vector3(x, 1.6, -8.01), gold)
		for i in range(7):
			var link := ring(frame, 0.11, 0.023, Vector3(side * 0.62, 4.26 + i * 0.23, -8.0), gold)
			link.rotation = Vector3(PI * 0.5, (PI * 0.5 if i % 2 else 0.0), 0)
	box(frame, Vector3(3.75, 0.28, 0.52), Vector3(0, 5.86, -8.2), stone)
	box(frame, Vector3(3.95, 0.10, 0.64), Vector3(0, 6.04, -8.2), gold)
	BATCH.batch_static(frame)
	gong = group(self, Vector3(0, 3.3, -8.0))
	var disk := cylinder(gong, 1.05, 1.05, 0.14, Vector3.ZERO, gold, 32)
	disk.rotation.x = PI * 0.5
	var rim := ring(gong, 1.07, 0.075, Vector3.ZERO, red)
	rim.rotation.x = PI * 0.5
	var boss := cylinder(gong, 0.17, 0.25, 0.14, Vector3(0, 0, 0.15), pale, 16)
	boss.rotation.x = PI * 0.5
	var stud := cylinder(gong, 0.085, 0.10, 0.05, Vector3(0, 0, 0.24), gold, 12)
	stud.rotation.x = PI * 0.5
	for r: float in [0.39, 0.72, 0.88]:
		var line := ring(gong, r, 0.022, Vector3(0, 0, 0.087), red if r == 0.72 else pale)
		line.rotation.x = PI * 0.5
	for i in range(24):
		var a := TAU * float(i) / 24.0
		var mark := _diamond(gong, Vector3(sin(a) * 0.80, cos(a) * 0.80, 0.10), 0.045, 0.045, 0.05, red)
		mark.rotation.x = PI * 0.5
	BATCH.batch_static(gong)
	# A brief concentric vibration travels across the gong face after contact.
	for i in range(2):
		var wave := group(gong, Vector3(0, 0, 0.20 + i * 0.015))
		var line := ring(wave, 1.0, 0.014, Vector3.ZERO, light if i else gold)
		line.rotation.x = PI * 0.5
		gong_waves.append(wave)
	for i in range(4):
		var root := group(self)
		shutters.append(root)
		box(root, Vector3(0.16, 1.6, 0.19), Vector3(0, 0.12, 0), gold)
		var tip := _diamond(root, Vector3(0, 1.0, 0), 0.0, 0.23, 0.34, pale)
		tip.rotation.y = PI * 0.25
	for i in range(3):
		var root := group(self)
		ripples.append(root)
		_outline(root, 1.0, 0.0, 0.022, gold if i % 2 else light)
		BATCH.batch_static(root)
	for i in range(32):
		chips.append(_diamond(self, Vector3.ZERO, 0.0, 0.13, 0.34, pale if i % 3 else gold))
	for i in range(8):
		var seal := group(self)
		_diamond(seal, Vector3.ZERO, 0.0, 0.13, 0.31, gold if i % 2 else pale)
		seals_in_flight.append(seal)
	gleam = point(self, Vector3.ZERO, Color("#a3f4bf"), 2.0, 5.0)

func _pose(a: Dictionary, pos: Vector3, amount: float, twist: float, unfold: float) -> void:
	var root: Node3D = a.root
	# The original chess silhouette stands on the top of the seal. As the
	# guardian unfolds it lifts into the authored action path, then settles
	# back onto the stone during the reverse fold.
	var opening := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
	var ground_weight := 1.0 - smoothstep(0.06, 0.80, opening)
	var sole_y := -0.105 + maxf(0.0, pos.y - 0.85)
	root.position = pos - Vector3.UP * 0.22
	root.position.y = lerpf(root.position.y, sole_y, ground_weight)
	root.scale = Vector3.ONE * maxf(0.001, amount)
	for i in range(_identities.size()):
		if _identities[i].get_parent() == root:
			Grounding.plant_original(root, _identities[i].guardian,
				identity_amount(film, event, "jade", i), -0.105)
			break
	var contact: MeshInstance3D = a.contact
	contact.position = Vector3(pos.x, -0.09, pos.z)
	contact.visible = amount > 0.03
	contact.scale = Vector3.ONE * maxf(0.001, amount * (1.0 + unfold * 0.2))
	root.rotation.y = twist * 0.4
	(a.top as Node3D).rotation.y = twist * 0.25
	(a.top as Node3D).position.y = unfold * 0.16
	(a.fly as Node3D).rotation.y = -twist
	(a.fly as Node3D).position.y = unfold * 0.12
	var open := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
	var turn := phase(film, 0.19, 0.78)
	var contact_time := contact_beat(event, "jade")
	var elapsed := maxf(0.0, film - contact_time)
	var recoil := sin(elapsed * 86.0) * exp(-elapsed * 17.0)
	var pendants: Array = a.pendants
	for i in range(pendants.size()):
		var lag := phase(maxf(0.0, film - float(i) * 0.007), 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
		(pendants[i] as Node3D).rotation = Vector3(lag * 0.52 + recoil * 0.8, TAU * float(i) / 4.0 + PI * 0.25, sin(turn * TAU + float(i)) * lag * 0.14)
	var folds: Array = a.folds
	var angles: Array = a.angles
	for i in range(angles.size()):
		var angle: float = angles[i]
		var ripple := sin(turn * TAU + float(i) * 1.2) * open
		var hinge := Transform3D(Basis.from_euler(Vector3(0.12 + open * 0.82 + ripple * 0.26, angle + turn * 0.20, 0)),
			Vector3(sin(angle) * (0.25 + open * 0.10), -0.24 + ripple * 0.055, cos(angle) * (0.25 + open * 0.10)))
		var leaf := Transform3D(Basis.from_scale(Vector3(0.70, 0.76 if a.kind == "P" else 1.0, 1.0)), Vector3.ZERO)
		var line := Transform3D(Basis.IDENTITY, Vector3(0, 0.34, 0.018))
		var stud := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.31, 0.079))
		(folds[0] as MultiMesh).set_instance_transform(i, hinge * leaf)
		(folds[1] as MultiMesh).set_instance_transform(i, hinge * leaf * line)
		(folds[2] as MultiMesh).set_instance_transform(i, hinge * leaf * stud)

func _sample_scene(p: float) -> void:
	if is_instance_valid(film_room_variant):
		film_room_variant.sample(p, contact_beat(event, "jade"))
	_sample_pja_seal_lock(p)
	_sample_seal_dials(p)
	film = p
	var contact_time := contact_beat(event, "jade")
	# The seal travels slowly at first and snaps into its socket at contact.
	var start := 0.35 if event == "capture_rook" else 0.39
	var t := pow(clampf((p - start) / (contact_time - start), 0.0, 1.0), 2.25)
	var charge := pulse(p, 0.20, start + 0.01, start + 0.13)
	var open := phase(p, 0.22, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var impact := pulse(p, contact_time - 0.045, contact_time, contact_time + 0.20)
	var after := maxf(0.0, p - contact_time)
	var rebound := sin(after * 60.0) * exp(-after * 13.0)
	var arc := sin(t * PI)
	var pos := Vector3(-2.2, 0.85, 0).lerp(Vector3(0.18, 0.85, 0), t)
	# The moving seals lead the attack through the palace. Low slides, oblique
	# diagonals and the springer's lifted path retain the attacking piece's character.
	match attacker:
		"P": pos.y += arc * 0.20
		"N":
			pos.y += arc * 1.12
			pos.z += arc * 0.58
		"B":
			pos.y += arc * 0.48
			pos.z -= arc * 0.82
		"R": pos.y += arc * 0.10
		"Q":
			pos.y += arc * 0.65
			pos.z += arc * 0.72
		_: pos.y += arc * 0.34
	if event == "capture_rook":
		# A low, straight slide drives the slab back into its socket.
		pos.y = 0.85 + arc * 0.06
		pos.z = 0.0
		pos.x -= charge * 0.42 + rebound * 0.64
	elif event == "capture_queen":
		# The attacking seal sweeps around the outside of the target.
		pos.z += arc * 0.66
		pos.x -= charge * 0.36 + rebound * 0.45
	elif event == "mate":
		pos.z += arc * 0.52
		pos.x += 0.32 * t - charge * 0.26 - rebound * 0.30
	var gate_open := phase(p, 0.10, 0.44) * (1.0 - phase(p, 0.73, 0.98))
	for i in range(gate_leaves.size()):
		var side := -1.0 if i == 0 else 1.0
		var stagger := phase(maxf(0.0, p - float(i) * 0.025), 0.10, 0.44) * (1.0 - phase(p, 0.73, 0.98))
		var opening := 1.06 if event == "mate" else (1.34 if event == "capture_queen" else 0.88)
		var latch := pulse(p, contact_time - 0.02 + i * 0.018,
			contact_time + 0.06 + i * 0.018, 0.90)
		gate_leaves[i].rotation.y = -side * (opening * stagger
			- latch * (0.32 if event == "mate" else -0.12))
	for i in range(terrace_seals.size()):
		var delay := float(i % 4) * 0.013
		var rise := phase(maxf(0.0, p - delay), 0.20, 0.46) * (1.0 - phase(p, 0.74, 0.96))
		var tile := terrace_seals[i]
		# Raised seal tiles carry the contact around the terrace in sequence.
		var wave_index := float(i if event != "capture_rook" else 7 - i)
		var wave := pulse(p, contact_time - 0.025 + wave_index * 0.012,
			contact_time + 0.035 + wave_index * 0.012, 0.91)
		tile.position.y = rise * (0.28 if event == "mate" else 0.17) + wave * 0.14
		tile.rotation.z = sin(float(i) * PI * 0.5) * rise * 0.055 + wave * 0.09
	for i in range(seals.size()):
		seals[i].rotation.y = gate_open * (0.85 if i % 2 else -0.85) + p * (0.24 if i % 2 else -0.24)
	if event == "castle":
		var king_t := phase(p, 0.32, contact_time - 0.025)
		var rook_t := pow(clampf((p - 0.40) / (contact_time + 0.065 - 0.40), 0.0, 1.0), 1.7)
		var k := Vector3(-1.55, 0.85, 0).lerp(Vector3(0.55, 0.85, 0), king_t)
		k.y += sin(king_t * PI) * 0.85
		var r := Vector3(1.65, 0.85, 0).lerp(Vector3(-1.0, 0.85, 0), rook_t)
		r.z -= sin(rook_t * PI) * 1.15
		_pose(actors[0], k, 1.0, king_t * PI * 0.5, open)
		_pose(actors[1], r, 1.0, -rook_t * PI * 0.5, open)
	elif event == "promotion":
		var change := phase(p, 0.54, 0.70)
		pos = Vector3(0, 0.85, 0)
		_pose(actors[0], pos - Vector3.UP * change * 0.55, 1.0 - change, change * PI, open)
		_pose(actors[1], pos + Vector3.UP * sin(change * PI) * 0.92, change, (1.0 - change) * PI, open)
	else:
		pos.x -= charge * 0.29
		_pose(actors[0], pos, 1.0, t * PI + rebound * 0.35, open)
		var loss := phase(p, contact_time, contact_time + 0.15)
		var push := Vector3(0.64, 0.10, 0.0) if event == "capture_rook" else Vector3(0.36, 0.45, -0.35)
		if event == "mate":
			# The king remains in view while four shutters close around it.
			push = Vector3(0.0, -0.08, 0.0)
		_pose(actors[1], Vector3(1.45, 0.85, 0) + push * loss,
			1.0 if event == "mate" else 1.0 - loss, -t * PI, open)
	gong.rotation.y = sin(maxf(0.0, p - contact_time) * 85.0) * exp(-maxf(0.0, p - contact_time) * 14.0) * 0.13
	gong.rotation.z = sin(p * TAU) * 0.012 + gate_open * 0.035
	for i in range(gong_waves.size()):
		var f := clampf((p - contact_time - i * 0.035) / 0.25, 0.0, 1.0)
		gong_waves[i].visible = f > 0.0 and f < 1.0
		gong_waves[i].scale = Vector3.ONE * maxf(0.001, 0.12 + f * 0.84)
	var center := Vector3(0, -0.075, 0) if event in ["castle", "promotion"] else Vector3(1.45, -0.075, 0)
	for i in range(shutters.size()):
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var close := phase(p, contact_time - 0.035 + i * 0.008,
			contact_time + 0.10 + i * 0.008) * (1.0 - phase(p, 0.81, 0.98))
		var r := lerpf(2.5, 0.80, close)
		shutters[i].visible = event == "mate" and close > 0.001
		shutters[i].position = center + Vector3(sin(a) * r, 0.80, cos(a) * r)
		shutters[i].rotation.y = a
		shutters[i].scale = Vector3.ONE * maxf(0.001, close)
	for i in range(ripples.size()):
		var f := clampf((p - contact_time - i * 0.025) / 0.30, 0.0, 1.0)
		ripples[i].visible = f > 0.0 and f < 1.0
		ripples[i].position = center + Vector3.UP * 0.03
		ripples[i].scale = Vector3.ONE * maxf(0.001, 0.55 + f * 1.7)
	for i in range(chips.size()):
		var f := clampf((p - contact_time - 0.01) / 0.24, 0.0, 1.0)
		var a := TAU * BATCH.noise(i + 400)
		var d := Vector3(cos(a), BATCH.noise(i + 500) * 1.6 + 0.25, sin(a))
		chips[i].visible = event in ["capture_rook", "capture_queen", "promotion"] and f > 0.0 and f < 1.0
		chips[i].position = center + Vector3.UP * 0.85 + d * f * 2.4 - Vector3.UP * f * f
		chips[i].rotation = Vector3(f * 3.0, a, f * 5.0)
		chips[i].scale = Vector3.ONE * maxf(0.001, 1.0 - f)
	for i in range(seals_in_flight.size()):
		var f := phase(p, contact_time + i * 0.006, 0.90)
		var a := TAU * float(i) / float(seals_in_flight.size())
		var n := seals_in_flight[i]
		n.visible = event in ["capture_rook", "capture_queen", "promotion"] and f > 0.0 and f < 1.0
		if event == "capture_rook":
			n.position = Vector3(1.45 + f * 0.28, 0.55, sin(a) * f * 2.4)
		elif event == "capture_queen":
			n.position = Vector3(1.45 + cos(a + f * 3.2) * f * 1.5, 0.55 + f * 1.8, sin(a + f * 3.2) * f * 1.5)
		else:
			n.position = Vector3(cos(a + f * 2.8) * 0.7, 0.2 + f * 2.1, sin(a + f * 2.8) * 0.7)
		n.rotation.y = a + f * PI
		n.scale = Vector3.ONE * maxf(0.001, sin(f * PI))
	gleam.position = center + Vector3.UP * 1.8
	gleam.light_energy = (0.3 + impact * 1.65) * (1.0 if lights_enabled else 0.2)
	gleam.light_color = Color("#a3f4bf").lerp(Color("#ffdb8d"), impact * 0.55)
	var angle := -0.62 + phase(p, 0.20, 0.43) * 0.16 + t * 1.20 - phase(p, 0.75, 0.98) * 0.32
	var distance := 6.6 - impact * 0.9
	if event == "capture_rook":
		angle = 0.74 - phase(p, 0.22, 0.43) * 0.19 - t * 0.92 + phase(p, 0.76, 0.99) * 0.21
	elif event == "capture_queen":
		angle = -0.45 + phase(p, 0.22, 0.43) * 0.22 + t * 0.91 - phase(p, 0.75, 0.99) * 1.13
	elif event == "mate":
		angle = lerpf(-0.85, 0.12, smoothstep(0.0, 1.0, p))
	elif event == "promotion":
		distance -= sin(p * PI) * 0.3
	var focus := Vector3.ZERO
	focus.y = 1.40
	if event in ["capture_rook", "capture_queen", "mate"]:
		focus.x = lerpf(-0.85, 1.12, t) * 0.74
		focus.z = pos.z * 0.22
	elif event == "castle":
		focus.z = -sin(t * PI) * 0.20
	else:
		focus.y += sin(phase(p, 0.48, 0.78) * PI) * 0.32
	cam_at(Vector3(sin(angle) * distance, 2.45 + cos(p * PI) * 0.55, cos(angle) * distance),
		focus, 46.0 - impact * 3.5)

## Four carved L-shaped keys slide into a square socket. Each key carries
## layered inlay and moves on its own rail rather than rotating as a single ring.
var pja_keys: Array[Node3D] = []
var pja_rails: Array[Node3D] = []

func _build_pja_seal_lock() -> void:
	for i in range(4):
		var rail := group(self)
		pja_rails.append(rail)
		box(rail, Vector3(0.13, 0.055, 1.05), Vector3(0, 0, 0.48), edge)
		rod(rail, Vector3(0, 0.04, 0.08), Vector3(0, 0.04, 0.96), 0.018, gold)
		BATCH.batch_static(rail)
		var key := group(self)
		pja_keys.append(key)
		box(key, Vector3(0.86, 0.23, 0.22), Vector3(0.31, 0.13, 0), stone)
		box(key, Vector3(0.22, 0.23, 0.86), Vector3(0, 0.13, 0.31), stone)
		box(key, Vector3(0.74, 0.025, 0.036), Vector3(0.31, 0.255, 0), gold)
		box(key, Vector3(0.036, 0.025, 0.74), Vector3(0, 0.255, 0.31), gold)
		for j in range(3):
			var q := float(j) * 0.20 + 0.10
			box(key, Vector3(0.10, 0.035, 0.10), Vector3(q, 0.26, 0), pale)
			box(key, Vector3(0.10, 0.035, 0.10), Vector3(0, 0.26, q), pale)
		BATCH.batch_static(key)

func _sample_pja_seal_lock(p: float) -> void:
	var hit := contact_beat(event, "jade")
	var center := Vector3.ZERO if event in ["castle", "promotion"] else Vector3(1.45, 0, 0)
	for i in range(4):
		var angle := TAU * float(i) / 4.0 + PI * 0.25
		var dir := Vector3(sin(angle), 0, cos(angle))
		var open := phase(p, 0.19 + i * 0.015, 0.43 + i * 0.015) * (1.0 - phase(p, 0.77, 0.98))
		var order := float(i)
		if event == "capture_rook":
			order = float((i + 2) % 4)
		elif event == "mate":
			order = float(3 - i)
		var lock := phase(p, hit - 0.05 + order * 0.012, hit + 0.045 + order * 0.012)
		lock *= 1.0 - phase(p, 0.74, 0.94)
		var radius := 0.78 + open * 1.25 - lock * 0.92
		var key := pja_keys[i]
		key.visible = open > 0.005
		key.position = center + dir * radius + Vector3.UP * (0.055 + lock * 0.10)
		key.rotation.y = angle + PI * 0.5
		key.scale = Vector3.ONE * maxf(0.001, open)
		var rail := pja_rails[i]
		rail.visible = open > 0.005
		rail.position = center + dir * 0.75 + Vector3.UP * 0.02
		rail.rotation.y = angle
		rail.scale = Vector3.ONE * maxf(0.001, open)
