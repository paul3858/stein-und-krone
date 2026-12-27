extends "res://cinematics/world_base.gd"
const RoomVariants := preload("res://cinematics/world_pja_variants_047.gd")
var film_room_variant: RoomVariants
## An open glacial basin beneath layered, drifting magnetic curtains.

const BATCH := preload("res://cinematics/world_material_tools.gd")
const Grounding := preload("res://cinematics/film_grounding.gd")
var frost: StandardMaterial3D
var blue: StandardMaterial3D
var rock: StandardMaterial3D
var seam: StandardMaterial3D
var mint: StandardMaterial3D
var lilac: StandardMaterial3D
var shard_mesh: ArrayMesh
var curtains: Array[Node3D] = []
var actors: Array[Dictionary] = []
var snow: Array[Node3D] = []
var fractures: Array[Node3D] = []
var splinters: Array[MeshInstance3D] = []
var magnetics: Array[Node3D] = []
var traces: Array[MeshInstance3D] = []
var ribbons: Array[Node3D] = []
var ice_shelves: Array[Node3D] = []
var flux_spires: Array[Node3D] = []
var beacon: OmniLight3D
var crown: Node3D
var contact_mat: ShaderMaterial
var ice_pale: ShaderMaterial
var ice_dark: ShaderMaterial
var film := 0.0
static var strand_texture: ImageTexture

func _build_scene() -> void:
	set_atmosphere(Color("#10233f"), Color("#b5def1"), 0.27, 0.007)
	var key := sun(Vector3(-0.45, -0.75, -0.65), Color("#e0f6ff"), 0.55)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	sun(Vector3(0.5, -0.35, 0.6), Color("#9ae7ce"), 0.20)
	frost = mat(Color("#829eaf"), 0.12, 0.52)
	blue = mat(Color("#326887"), 0.28, 0.26)
	rock = mat(Color("#293e5b"), 0.28, 0.44)
	seam = mat(Color("#82cbdc"), 0.24, 0.28, 0.26)
	mint = mat(Color("#59bfae"), 0.22, 0.22, 0.09)
	lilac = mat(Color("#8976c7"), 0.20, 0.23, 0.12)
	shard_mesh = _make_shard()
	contact_mat = _contact_material()
	var crystal_shader := _crystal_shader()
	ice_pale = _crystal_material(crystal_shader, Color("#91b8cb"))
	ice_dark = _crystal_material(crystal_shader, Color("#326887"))
	_land()
	_ice_shelves()
	_magnetosphere()
	_build_flux_spires()
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	actors.append(_ice_body(kind, white))
	if event == "castle":
		actors.append(_ice_body("R", white))
	elif event in ["capture_rook", "capture_queen", "mate"]:
		var target := "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q"))
		actors.append(_ice_body(target, not white))
	elif event == "promotion":
		actors.append(_ice_body(promotion if promotion in ["Q", "R", "B", "N"] else "Q", white))
	_fractures()
	register_identity(actors[0].root, kind, white)
	if event == "castle":
		register_identity(actors[1].root, "R", white)
	elif event == "promotion":
		register_identity(actors[1].root, promotion if promotion in ["Q", "R", "B", "N"] else "Q", white)
	elif event in ["capture_rook", "capture_queen", "mate"]:
		register_identity(actors[1].root, "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q")), not white)
	_build_pja_flux_front()
	var style := int(data.get("film_variant", 0))
	if style > 0:
		film_room_variant = RoomVariants.new()
		add_child(film_room_variant)
		film_room_variant.configure("aurora", event, style)

## Mineral spires conduct the magnetic curtains. Linked, faceted ice segments
## bend in a travelling wave, each pivot carrying the next segment.
func _build_flux_spires() -> void:
	for side: float in [-1.0, 1.0]:
		for row in range(2):
			var root := group(self, Vector3(side * (5.4 + float(row) * 2.2), 0.02, -7.7 - float(row) * 2.0))
			root.set_meta("side", side)
			root.set_meta("row", row)
			flux_spires.append(root)
			cylinder(root, 0.32, 0.53, 0.32, Vector3(0, 0.16, 0), rock, 8)
			ring(root, 0.30, 0.035, Vector3(0, 0.31, 0), seam)
			var parent := group(root, Vector3(0, 0.29, 0))
			parent.name = "Base"
			for j in range(5):
				var segment := group(parent)
				segment.name = "Segment"
				segment.set_meta("rank", j)
				var reach := Vector3(side * (0.18 + float(j) * 0.055), 0.68 - float(row) * 0.04, 0.05)
				var shard_piece := _shard(segment, reach * 0.5, Vector3(0.16, reach.length() * 0.69, 0.11),
					Vector3.ZERO, mint if j % 2 == 0 else blue)
				shard_piece.basis = Basis(Quaternion(Vector3.UP, reach.normalized())).scaled_local(shard_piece.scale)
				var vein := _shard(segment, reach * 0.52 + Vector3(0, 0, 0.085),
					Vector3(0.035, reach.length() * 0.47, 0.035), Vector3.ZERO, seam if j % 2 == 0 else lilac)
				vein.basis = Basis(Quaternion(Vector3.UP, reach.normalized())).scaled_local(vein.scale)
				if j in [1, 3]:
					_shard(segment, reach * 0.42 + Vector3(-side * 0.15, 0.06, 0.01),
						Vector3(0.08, 0.29, 0.06), Vector3(0, 0, side * 0.50), lilac)
				BATCH.batch_static(segment)
				parent = group(segment, reach)
				parent.name = "Joint"

func _sample_flux_spires(p: float) -> void:
	for root: Node3D in flux_spires:
		var side := float(root.get_meta("side"))
		var row := float(root.get_meta("row"))
		var segment := root.get_node("Base/Segment") as Node3D
		for j in range(5):
			if segment == null:
				break
			var order := float(j) / 4.0
			var bend := 0.0
			match event:
				"castle":
					bend = side * 0.19
				"promotion":
					bend = -side * 0.27
				"capture_rook":
					bend = -0.22
					order = 1.0 - order
				"capture_queen":
					bend = side * (0.33 if j % 2 == 0 else -0.13)
				"mate":
					bend = -side * 0.18
					order = absf(order - 0.5) * 2.0
			var wave := phase(p, 0.19 + order * 0.14 + row * 0.025, 0.43 + order * 0.14) \
				* (1.0 - phase(p, 0.74, 0.99))
			segment.rotation.z = bend * wave + sin(p * 7.0 - float(j) * 0.7 + row) * wave * 0.035
			var joint := segment.get_node("Joint") as Node3D
			segment = joint.get_node_or_null("Segment") as Node3D

func _make_shard() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var sides := 5
	for i in range(sides):
		var a := TAU * float(i) / float(sides)
		var b := TAU * float(i + 1) / float(sides)
		var lo_a := Vector3(sin(a) * 0.68, -0.65, cos(a) * 0.68)
		var lo_b := Vector3(sin(b) * 0.68, -0.65, cos(b) * 0.68)
		var hi_a := Vector3(sin(a) * 0.56 + 0.14, 0.34, cos(a) * 0.56)
		var hi_b := Vector3(sin(b) * 0.56 + 0.14, 0.34, cos(b) * 0.56)
		var tip := Vector3(0.42, 1.0, -0.13)
		for v: Vector3 in [lo_a, hi_a, hi_b, lo_a, hi_b, lo_b, hi_a, tip, hi_b, Vector3(0, -0.7, 0), lo_a, lo_b]:
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _shard(parent: Node3D, at: Vector3, size: Vector3, tilt: Vector3, material: Material) -> MeshInstance3D:
	var n := mesh(parent, shard_mesh, at, material)
	n.scale = size
	n.rotation = tilt
	return n

func _n(i: int) -> float:
	return BATCH.noise(i)

func _height(x: float, z: float) -> float:
	var distance := Vector2(x, z).length()
	var rise := smoothstep(7.0, 20.0, distance)
	var ridge := absf(sin(x * 0.29 + z * 0.12) * cos(z * 0.24 - x * 0.08))
	return -0.35 + sin(x * 0.57 + z * 0.21) * 0.045 + rise * (ridge * ridge * 5.2 - 1.0)

func _land() -> void:
	# Triangulated terrain has a quiet, level basin and tall irregular distant ridges.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var step := 1.35
	for ix in range(52):
		for iz in range(52):
			# The two cut banks are covered by hinged ice slabs. Removing these
			# cells exposes the deeper blue fissure as the slabs lift.
			if iz >= 22 and iz <= 26:
				var row := iz - 22
				if ix == _shelf_column(-1.0, row) or ix == _shelf_column(1.0, row):
					continue
			var x := (float(ix) - 26.0) * step
			var z := (float(iz) - 26.0) * step
			var a := Vector3(x, _height(x, z), z)
			var b := Vector3(x + step, _height(x + step, z), z)
			var c := Vector3(x, _height(x, z + step), z + step)
			var d := Vector3(x + step, _height(x + step, z + step), z + step)
			for v: Vector3 in [a, b, c, b, d, c]:
				var altitude := v.y
				var tint := Color("#536d89").lerp(Color("#879bb5"), clampf((altitude + 0.45) * 0.30, 0.0, 1.0))
				s.set_color(tint)
				s.add_vertex(v)
	s.generate_normals()
	var terrain_mat := _terrain_material()
	mesh(self, s.commit(), Vector3.ZERO, terrain_mat)
	var outcrop := group(self)
	# Diagonal, wind-sheared glacier clusters frame the central action.
	for i in range(42):
		var ang := TAU * float(i) / 42.0
		var r := 11.0 + _n(i + 10) * 11.0
		var x := sin(ang) * r
		var z := cos(ang) * r
		if z > 1.0 and absf(x) < 8.0:
			continue
		var y := _height(x, z) - 0.15
		for j in range(3):
			var k := i * 7 + j
			var h := (0.65 + _n(k + 500) * 1.5) * (1.0 if j == 0 else 0.68)
			_shard(outcrop, Vector3(x + j * 0.30, y, z + j * 0.22),
				Vector3(0.42 + h * 0.16, h, 0.46 + h * 0.1),
				Vector3(0.15, ang, -0.40 - _n(k + 700) * 0.2), blue if j else rock)
	# Crevasse seams follow a broken radial pattern at the basin rim.
	for i in range(36):
		var a := TAU * float(i) / 36.0 + _n(i + 920) * 0.1
		var r := 5.5 + _n(i + 940) * 4.5
		var n := box(outcrop, Vector3(0.022, 0.014, 0.45 + _n(i + 960) * 1.1),
			Vector3(sin(a) * r, _height(sin(a) * r, cos(a) * r) + 0.025, cos(a) * r), seam)
		n.rotation.y = a + 0.24
	# Fractured shelf ice frames the valley without entering the central camera path.
	for side: float in [-1.0, 1.0]:
		for i in range(5):
			var x := side * (7.5 + float(i) * 0.75)
			var z := 1.5 - float(i) * 3.1
			var y := _height(x, z)
			_shard(outcrop, Vector3(x, y - 0.15, z), Vector3(0.95, 1.55, 0.58),
				Vector3(0.12, side * 0.28, side * 0.78), blue)
			_shard(outcrop, Vector3(x - side * 0.42, y - 0.05, z + 0.25), Vector3(0.37, 0.92, 0.28),
				Vector3(0.1, side * 0.28, side * 0.72), seam)
	# Wind-carved snow ridges have a raised crest and taper at both ends.
	for i in range(30):
		var a := TAU * float(i) / 30.0
		var r := 4.7 + _n(i + 2650) * 5.2
		var center := Vector3(sin(a) * r, 0, cos(a) * r)
		_snow_ridge(outcrop, center, a + 0.7, 0.6 + _n(i + 2700) * 1.0)
	# Thin, branching crevasses catch the blue beneath the wind-packed surface.
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector2] = []
		for i in range(8):
			var z := 5.2 - float(i) * 0.95
			var x := side * (2.05 + float(i) * 0.52 + (_n(i + 3100) - 0.5) * 0.75)
			line.append(Vector2(x, z))
		_crevasse(outcrop, line, 0.070)
		_crevasse(outcrop, [line[2], line[2] + Vector2(side * 0.6, -0.10),
			line[2] + Vector2(side * 1.15, -0.65), line[2] + Vector2(side * 1.65, -0.73)], 0.039)
		_crevasse(outcrop, [line[5], line[5] + Vector2(-side * 0.5, -0.27),
			line[5] + Vector2(-side * 0.8, -0.81)], 0.032)
	BATCH.batch_static(outcrop)
	# Moving snow is two inexpensive batched layers.
	for j in range(2):
		var layer := group(self)
		snow.append(layer)
		for i in range(70):
			var k := i + j * 100
			var x := (_n(k + 1010) - 0.5) * 32.0
			var y := _n(k + 1220) * 8.0 - 0.1
			var z := -3.0 - _n(k + 1450) * 18.0
			_shard(layer, Vector3(x, y, z), Vector3(0.014, 0.035, 0.014), Vector3(0, 0, -0.45), frost)
		BATCH.batch_static(layer)

## A pair of broken glacier shelves. Hinged slabs expose a recessed channel;
## the stagger follows the pressure wave out from the action.
func _shelf_column(side: float, row: int) -> int:
	# Offset successive breaks so the crevasse follows a jagged glacial fault.
	var offsets: Array = [1, 0, 0, 1, 1] if side < 0.0 else [0, 0, 1, 1, 0]
	return 23 - int(offsets[row]) if side < 0.0 else 28 + int(offsets[row])

func _ice_shelves() -> void:
	var slabs := [_shelf_mesh(0), _shelf_mesh(1), _shelf_mesh(2)]
	var bed := group(self)
	for side: float in [-1.0, 1.0]:
		for j in range(5):
			var column := _shelf_column(side, j)
			var center_x := (float(column) - 25.5) * 1.35
			var z := (float(j) - 2.0) * 1.35 - 2.025
			box(bed, Vector3(1.36, 0.15, 1.36), Vector3(center_x, -0.79, z), rock)
			# Narrow veins remain deep in the fissure until a slab tilts away.
			var x := center_x + side * (_n(j + 511) - 0.5) * 0.28
			var a := Vector3(x, -0.68, z - 0.65)
			var b := Vector3(x + side * 0.16, -0.66, z + 0.10)
			var c := Vector3(x - side * 0.12, -0.68, z + 0.64)
			rod(bed, a, b, 0.034, seam)
			rod(bed, b, c, 0.026, mint)
			rod(bed, b, b + Vector3(side * 0.40, 0, 0.27), 0.019, seam)
	BATCH.batch_static(bed)
	for side: float in [-1.0, 1.0]:
		for j in range(5):
			var z := (float(j) - 2.0) * 1.35 - 2.025
			var column := _shelf_column(side, j)
			var outer_x := float(column - 26 + (1 if side > 0.0 else 0)) * 1.35
			var hinge := group(self, Vector3(outer_x, -0.34, z))
			hinge.rotation.y = 0.0 if side > 0.0 else PI
			var plate := group(hinge)
			mesh(plate, slabs[j % slabs.size()], Vector3.ZERO, frost)
			# Broken blue lenses sit under the ragged inner lip.
			for k in range(3):
				var z_lens := (float(k) - 1.0) * 0.40
				_shard(plate, Vector3(-1.30, -0.075, z_lens),
					Vector3(0.055, 0.070 + _n(j * 3 + k + 600) * 0.035, 0.22),
					Vector3(0.08, float(k) * 0.18, -0.18), blue)
			BATCH.batch_static(plate)
			for part: Node in plate.get_children():
				if part is MeshInstance3D and (part as MeshInstance3D).material_override == frost and lights_enabled:
					(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			ice_shelves.append(plate)

func _shelf_mesh(variant: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rim: Array[Vector3] = [
		Vector3(-1.35, 0.0, -0.64), Vector3(-0.76, 0.025, -0.675),
		Vector3(0.0, 0.015, -0.675), Vector3(0.0, 0.0, 0.675),
		Vector3(-0.59, 0.020, 0.675), Vector3(-1.35, 0.0, 0.62),
		Vector3(-1.31, 0.015, 0.05)]
	rim[6].x += float(variant) * 0.023
	rim[1].z += float(variant) * 0.008
	var top := Vector3(-0.74 + float(variant) * 0.11, 0.055, float(variant - 1) * 0.10)
	var bottom := Vector3(-0.66, -0.16, 0.0)
	for i in range(rim.size()):
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var lo_a := Vector3(a.x, -0.16, a.z)
		var lo_b := Vector3(b.x, -0.16, b.z)
		for v: Vector3 in [top, a, b, a, lo_a, b, b, lo_a, lo_b, bottom, lo_b, lo_a]:
			surface.add_vertex(v)
	surface.generate_normals()
	return surface.commit()

func _snow_ridge(parent: Node3D, center: Vector3, angle: float, length: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var axis := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-axis.z, 0, axis.x)
	for i in range(6):
		var t := float(i) / 6.0
		var u := float(i + 1) / 6.0
		var a := center + axis * (t - 0.5) * length
		var b := center + axis * (u - 0.5) * length
		var wa := sin(t * PI) * 0.13
		var wb := sin(u * PI) * 0.13
		var av := Vector3(a.x, _height(a.x, a.z) + 0.02 + wa * 0.65, a.z)
		var bv := Vector3(b.x, _height(b.x, b.z) + 0.02 + wb * 0.65, b.z)
		for signum: float in [-1.0, 1.0]:
			var ae := a + side * wa * signum
			var be := b + side * wb * signum
			ae.y = _height(ae.x, ae.z) + 0.018
			be.y = _height(be.x, be.z) + 0.018
			var vertices: Array = []
			if i == 0:
				vertices = [av, bv, be] if signum > 0 else [av, be, bv]
			elif i == 5:
				vertices = [av, bv, ae] if signum > 0 else [av, ae, bv]
			else:
				vertices = [av, bv, ae, ae, bv, be] if signum > 0 else [av, ae, bv, ae, be, bv]
			for v: Vector3 in vertices:
				s.add_vertex(v)
	s.generate_normals()
	mesh(parent, s.commit(), Vector3.ZERO, frost)

func _crevasse(parent: Node3D, points: Array[Vector2], width: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var axis := (b - a).normalized()
		var side := Vector2(-axis.y, axis.x)
		var w0 := width * (0.25 + 0.75 * sin(PI * (float(i) + 0.2) / float(points.size())))
		var w1 := width * (0.25 + 0.75 * sin(PI * (float(i) + 1.2) / float(points.size())))
		var coords := [a - side * w0, a + side * w0, b - side * w1, b + side * w1]
		for j: int in [0, 2, 1, 1, 2, 3]:
			var q: Vector2 = coords[j]
			s.add_vertex(Vector3(q.x, _height(q.x, q.y) + 0.034, q.y))
	s.generate_normals()
	mesh(parent, s.commit(), Vector3.ZERO, rock)

func _terrain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_pos;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=world_pos.xz;
	float n=noise2(p*vec2(0.30,0.70))*0.60+noise2(p*2.6)*0.27+noise2(p*9.0)*0.13;
	float striae=pow(0.5+0.5*sin(p.x*3.4+p.y*7.0+n*8.0),7.0);
	float near_detail=1.0-smoothstep(5.0,18.0,length(VERTEX));
	ALBEDO=COLOR.rgb*(0.89+n*0.18+striae*0.075*near_detail);
	NORMAL=normalize(NORMAL+vec3(dFdx(striae),dFdy(striae),0.0)*0.10*near_detail);
	METALLIC=0.16;
	ROUGHNESS=0.40+n*0.28;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _contact_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float d=length(UV-vec2(0.5))*2.0;
	ALBEDO=vec3(0.025,0.054,0.09);
	ALPHA=(1.0-smoothstep(0.20,1.0,d))*0.58;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _crystal_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 base_color : source_color;
uniform float glow;
varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
void fragment() {
	vec3 p=local_pos;
	float layer=abs(fract(p.y*4.3+p.x*2.2+p.z*1.5)-0.5);
	float vein=(1.0-smoothstep(0.012,0.055,layer)) *
		smoothstep(-0.2,0.7,sin(p.x*19.0-p.z*11.0+p.y*5.0));
	float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	ALBEDO=base_color.rgb*(0.89+0.20*vein+0.12*rim);
	METALLIC=0.28;
	ROUGHNESS=0.17+0.15*(1.0-vein);
	EMISSION=base_color.rgb*glow*(vein+rim*0.35);
}
"""
	return shader

func _crystal_material(shader: Shader, color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("glow", 0.20 if lights_enabled else 0.0)
	return material

func _magnetosphere() -> void:
	# Curtains are translucent vertex-coloured ribbons. Their hems fade into the sky.
	if strand_texture == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_octaves = 3
		var image := Image.create_empty(1024, 4, false, Image.FORMAT_RGB8)
		for x in range(1024):
			var broad := noise.get_noise_2d(float(x) * 0.017, 8.0) * 0.5 + 0.5
			var fine := noise.get_noise_2d(float(x) * 0.18, 19.0) * 0.5 + 0.5
			var detail := noise.get_noise_2d(float(x) * 0.41, 31.0) * 0.5 + 0.5
			for y in range(4):
				image.set_pixel(x, y, Color(broad, fine, detail))
		strand_texture = ImageTexture.create_from_image(image)
	var veil_shader := Shader.new()
	veil_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D strand_map : filter_linear, repeat_disable;
void fragment() {
	float u=clamp(UV.x+sin(UV.y*2.0+UV.x*18.0)*0.0015,0.0,1.0);
	vec3 n=texture(strand_map,vec2(u,0.5)).rgb;
	float strand=n.g*n.g*n.b;
	ALBEDO=COLOR.rgb*(0.76+0.32*n.r+0.34*strand);
	ALPHA=COLOR.a*(0.75+0.32*n.r+0.18*strand);
}
"""
	var veil := ShaderMaterial.new()
	veil.shader = veil_shader
	veil.set_shader_parameter("strand_map", strand_texture)
	for j in range(3):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(80):
			for side: int in [0, 1]:
				var k := i + side
				var x := -34.0 + float(k) * 0.85
				var z := -15.0 - j * 5.5 + sin(x * 0.19 + j) * 2.4
				var y := 1.7 + j * 1.15 + sin(x * 0.22 + j * 1.8) * 1.65
				var col := Color("#4af0af") if j == 0 else (Color("#60b9e8") if j == 1 else Color("#ae79ed"))
				var edge_fade := smoothstep(0.0, 0.15, float(k) / 80.0) * (1.0 - smoothstep(0.85, 1.0, float(k) / 80.0))
				var strength := (0.43 + 0.16 * sin(x * 1.2 + j)) * edge_fade * (1.0 if lights_enabled else 0.5)
				var bot := Vector3(x, y, z)
				var mid := Vector3(x + 0.45, y + 1.8 + sin(x * 0.35) * 0.5, z + 0.45)
				var top := Vector3(x + 1.05, y + 5.2, z - 0.7)
				var vertices := [bot, mid, top]
				var colors := [Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, strength), Color(col.r, col.g, col.b, 0.0)]
				# Store adjacent columns and emit once both have been computed.
				if side == 0:
					_veil_column = vertices
					_veil_colors = colors
				else:
					for row in range(2):
						for idx: Vector2i in [Vector2i(0, row), Vector2i(1, row), Vector2i(0, row + 1),
								Vector2i(0, row + 1), Vector2i(1, row), Vector2i(1, row + 1)]:
							s.set_color(_veil_colors[idx.y] if idx.x == 0 else colors[idx.y])
							var v: Vector3 = _veil_column[idx.y] if idx.x == 0 else vertices[idx.y]
							s.set_uv(Vector2((v.x + 34.0) / 68.0, float(idx.y) * 0.5))
							s.add_vertex(v)
		var root := group(self)
		curtains.append(root)
		mesh(root, s.commit(), Vector3.ZERO, veil)

var _veil_column: Array = []
var _veil_colors: Array = []

func _ice_body(kind: String, light_side: bool) -> Dictionary:
	var root := group(self)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	var contact := mesh(self, quad, Vector3.ZERO, contact_mat)
	contact.rotation.x = -PI * 0.5
	var pieces: Array[Node3D] = []
	var rest: Array[Vector3] = []
	var spurs: Array[Node3D] = []
	var col := ice_pale if light_side else ice_dark
	var lum := mint if light_side else lilac
	var count := 3
	match kind:
		"P": count = 3
		"N": count = 4
		"B": count = 2
		"R": count = 5
		"Q": count = 7
		"K": count = 3
	for i in range(count):
		var part := group(root)
		var at := Vector3.ZERO
		var sc := Vector3(0.32, 0.73, 0.32)
		var tilt := Vector3(0.0, 0.0, -0.24)
		match kind:
			"P":
				if i != 0:
					at = Vector3((1.0 if i == 1 else -1.0) * 0.17, -0.25, 0)
					sc = Vector3(0.10, 0.33, 0.10)
					tilt.z = (1.0 if i == 1 else -1.0) * -0.62
			"N":
				at = Vector3(-0.28 + i * 0.19, 0.05 + i * 0.08, 0)
				sc = Vector3(0.15, 0.67 - i * 0.06, 0.23)
				tilt.z = -0.72
			"B":
				at = Vector3((float(i) * 2.0 - 1.0) * 0.19, 0, 0)
				sc = Vector3(0.18, 0.91, 0.23)
				tilt.z = (float(i) * 2.0 - 1.0) * 0.32
			"R":
				var a := TAU * float(i) / 5.0
				at = Vector3(sin(a) * 0.28, -0.08, cos(a) * 0.28)
				sc = Vector3(0.21, 0.61 + _n(i + 301) * 0.17, 0.21)
				tilt.z = -0.22
			"Q":
				if i == 0:
					sc = Vector3(0.31, 0.87, 0.31)
				else:
					var a := TAU * float(i - 1) / 6.0
					at = Vector3(sin(a) * 0.34, 0.05, cos(a) * 0.34)
					sc = Vector3(0.12, 0.52, 0.12)
					tilt = Vector3(cos(a) * 0.55, a, -sin(a) * 0.55)
			"K":
				at = Vector3((float(i) - 1.0) * 0.28, 0, 0)
				sc = Vector3(0.20, 0.91 if i == 1 else 0.56, 0.20)
				tilt.z = (float(i) - 1.0) * -0.18
		part.position = at
		_shard(part, Vector3.ZERO, sc, tilt, col)
		# Growth bands follow the crystal facets rather than floating around them.
		# The bands turn with each independently moving crystal during the action.
		var inclusions := group(part)
		inclusions.rotation = tilt
		inclusions.scale = sc
		rod(inclusions, Vector3(0, -0.51, 0.67), Vector3(0.06, 0.04, 0.61), 0.023, lum)
		rod(inclusions, Vector3(0.06, 0.04, 0.61), Vector3(0.24, 0.46, 0.40), 0.018, lum)
		if i == 0 or kind in ["B", "K"]:
			rod(inclusions, Vector3(0.06, 0.04, 0.61), Vector3(-0.25, 0.23, 0.53), 0.017, lum)
			for k in range(5):
				var a := TAU * float(k) / 5.0
				var b := TAU * float(k + 1) / 5.0
				var start := Vector3(sin(a) * 0.65, -0.35, cos(a) * 0.65)
				var end := Vector3(sin(b) * 0.65, -0.35, cos(b) * 0.65)
				rod(inclusions, start, end, 0.015, seam)
		# Smaller intergrown needles make each moving facet a volume with a root.
		if kind != "P" or i == 0:
			_shard(part, Vector3(0.11, -0.24, 0.05), Vector3(0.075, 0.30, 0.075),
				Vector3(0.08, float(i) * 1.8, -0.55), lum)
			_shard(part, Vector3(-0.09, -0.27, -0.04), Vector3(0.060, 0.22, 0.060),
				Vector3(-0.1, float(i) * 1.2, 0.54), col)
		BATCH.batch_static(part)
		for facet in part.get_children():
			if facet is MeshInstance3D:
				facet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pieces.append(part)
		rest.append(at)
	# Small intergrown hoarfrost fans turn away from the core under pressure.
	for i in range(3):
		var a := TAU * float(i) / 3.0 + 0.38
		var hinge := group(root, Vector3(sin(a) * 0.28, -0.31, cos(a) * 0.28))
		hinge.rotation.y = a
		for j in range(3):
			var tilt := Vector3(0.35 + float(j) * 0.12, 0, (float(j) - 1.0) * 0.40)
			_shard(hinge, Vector3((float(j) - 1.0) * 0.09, 0.12 + float(j % 2) * 0.06, 0.04),
				Vector3(0.045, 0.26 + float(j % 2) * 0.10, 0.045), tilt, col if j != 1 else lum)
		BATCH.batch_static(hinge)
		spurs.append(hinge)
	return {"root": root, "parts": pieces, "rest": rest, "spurs": spurs, "contact": contact, "kind": kind}

func _ribbon_mesh(winding: float, thin := false) -> ArrayMesh:
	# A broad translucent, twisted sheet follows the magnetic field around the ice.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(56):
		for cell: int in [0, 1]:
			var corners: Array[Vector2i] = []
			if i > 0:
				corners.append_array([Vector2i(i, cell), Vector2i(i + 1, cell), Vector2i(i, cell + 1)])
			if i < 55:
				corners.append_array([Vector2i(i, cell + 1), Vector2i(i + 1, cell), Vector2i(i + 1, cell + 1)])
			for uv: Vector2i in corners:
				var t := float(uv.x) / 56.0
				var across := float(uv.y) - 1.0
				var a := winding * t * TAU + 0.35
				var radius := 0.85 + t * 0.70 + (0.09 if thin else 0.0)
				var width := sin(t * PI) * (0.035 if thin else 0.18 + 0.12 * t)
				var v := Vector3(sin(a) * radius, -0.95 + t * 2.25 + across * width, cos(a) * radius)
				var col := Color("#38c99e").lerp(Color("#8665db"), t)
				col.a = (1.0 - absf(across)) * sin(t * PI) * ((0.96 if thin else 0.76) if lights_enabled else 0.22)
				s.set_color(col)
				s.add_vertex(v)
	return s.commit()

func _make_ribbons() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
void fragment() {
	ALBEDO=COLOR.rgb*0.95;
	ALPHA=COLOR.a;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	for winding: float in [1.12, -0.85]:
		var pivot := group(self)
		mesh(pivot, _ribbon_mesh(winding), Vector3.ZERO, material)
		mesh(pivot, _ribbon_mesh(winding, true), Vector3.ZERO, material)
		ribbons.append(pivot)

func _fractures() -> void:
	_make_ribbons()
	for j in range(3):
		var root := group(self)
		fractures.append(root)
		# A broken, jagged ice front spreads out across the snow.
		for i in range(16):
			if i % 4 == 0:
				continue
			var a := TAU * float(i) / 16.0
			var r := 1.0 + _n(i + 20) * 0.14
			var n := _shard(root, Vector3(sin(a) * r, 0.12, cos(a) * r),
				Vector3(0.085, 0.32, 0.085), Vector3(cos(a) * 0.55, a, -sin(a) * 0.55), seam if j else mint)
			n.scale *= 1.0 - j * 0.12
		BATCH.batch_static(root)
	for i in range(30):
		splinters.append(_shard(self, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, mint if i % 3 else frost))
	for i in range(8):
		var arc := group(self)
		_shard(arc, Vector3.ZERO, Vector3(0.065, 0.24, 0.065), Vector3.ZERO, lilac if i % 2 else mint)
		magnetics.append(arc)
	for i in range(20):
		traces.append(_shard(self, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, seam if i % 2 else mint))
	crown = group(self)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		_shard(crown, Vector3(sin(a) * 0.85, 0.25, cos(a) * 0.85),
			Vector3(0.11, 0.83, 0.11), Vector3(cos(a) * 0.2, a, -sin(a) * 0.2), lilac)
	beacon = point(self, Vector3.ZERO, Color("#6efbd1"), 2.0, 5.0)

func _pose(a: Dictionary, pos: Vector3, amount: float, spin: float, spread: float) -> void:
	var root: Node3D = a.root
	var open := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
	var ground_weight := 1.0 - smoothstep(0.06, 0.80, open)
	# The basin is gently uneven. Match the sole to the local ice height
	# while the chess piece is visible, preserving the guardian's action arc.
	var sole_y := _height(pos.x, pos.z) + 0.015 + maxf(0.0, pos.y - 0.60)
	root.position = pos - Vector3.UP * 0.35
	root.position.y = lerpf(root.position.y, sole_y, ground_weight)
	root.scale = Vector3.ONE * maxf(0.001, amount)
	for i in range(_identities.size()):
		if _identities[i].get_parent() == root:
			Grounding.plant_original(root, _identities[i].guardian,
				identity_amount(film, event, "aurora", i), _height(pos.x, pos.z) + 0.015)
			break
	var contact: MeshInstance3D = a.contact
	contact.position = Vector3(pos.x, _height(pos.x, pos.z) + 0.025, pos.z)
	contact.scale = Vector3.ONE * maxf(0.001, amount)
	contact.visible = amount > 0.03
	root.rotation.y = spin * 0.4
	var parts: Array = a.parts
	var rest: Array = a.rest
	var turn := phase(film, 0.18, 0.79)
	var contact_time := contact_beat(event, "aurora")
	var elapsed := maxf(0.0, film - contact_time)
	var recoil := sin(elapsed * 88.0) * exp(-elapsed * 17.0)
	var spurs: Array = a.spurs
	for i in range(spurs.size()):
		var lag := phase(maxf(0.0, film - float(i) * 0.009), 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
		(spurs[i] as Node3D).rotation = Vector3(lag * 0.58 + recoil * 0.7, TAU * float(i) / 3.0 + 0.38, recoil * 0.28)
	for i in range(parts.size()):
		var n: Node3D = parts[i]
		var at: Vector3 = rest[i]
		var dir := Vector3(sin(float(i) * 2.4), 0.25, cos(float(i) * 2.4))
		if a.kind == "P" and i == 0:
			dir = Vector3.ZERO
		var flex := open * (0.75 + 0.25 * sin(turn * TAU + float(i) * 1.3))
		n.position = at + dir * (spread * 0.20 + flex * 0.37)
		n.rotation = Vector3(dir.z * flex * 0.74, spin * 0.16 + dir.x * flex * 0.38, -dir.x * flex * 0.92)

func _sample_scene(p: float) -> void:
	if is_instance_valid(film_room_variant):
		film_room_variant.sample(p, contact_beat(event, "aurora"))
	_sample_pja_flux_front(p)
	_sample_flux_spires(p)
	film = p
	var contact_time := contact_beat(event, "aurora")
	# Slow ice compression gives way to a fast, descending light stroke.
	var launch := 0.36 if event == "capture_rook" else 0.40
	var t := pow(clampf((p - launch) / (contact_time - launch), 0.0, 1.0), 2.35)
	var charge := pulse(p, 0.21, launch, launch + 0.11)
	var impact := pulse(p, contact_time - 0.045, contact_time, contact_time + 0.20)
	var after := maxf(0.0, p - contact_time)
	var recoil := sin(after * 53.0) * exp(-after * 13.0)
	var pos := Vector3(-2.2, 0.60, 0).lerp(Vector3(0.18, 0.60, 0), t)
	var arc := sin(t * PI)
	match attacker:
		"P": pos.y += arc * 0.20
		"N":
			pos.y += arc * 1.15
			pos.z -= arc * 0.60
		"B":
			pos.y += arc * 0.54
			pos.z += arc * 0.84
		"R": pos.y += arc * 0.08
		"Q":
			pos.y += arc * 0.68
			pos.z -= arc * 0.74
		_: pos.y += arc * 0.36
	if event == "capture_rook":
		# The rook capture skims the frozen surface and pushes a straight crack.
		pos.y = 0.60 + arc * 0.07
		pos.z = 0.0
		pos.x -= charge * 0.40 + recoil * 0.70
	elif event == "capture_queen":
		# A broad S-curve crosses the light ribbons before striking.
		pos.z += arc * 0.82 * cos(t * PI)
		pos.y += arc * 0.24
		pos.x -= charge * 0.34 + recoil * 0.42
	elif event == "mate":
		pos.x += t * 0.27 - charge * 0.24 - recoil * 0.30
		pos.z += arc * 0.46
	var field := phase(p, 0.12, 0.45) * (1.0 - phase(p, 0.76, 0.98))
	for i in range(ice_shelves.size()):
		var distance := absf(float(i % 5) - 2.0)
		var delay := distance * 0.022 + (0.018 if i >= 5 else 0.0)
		var lift := phase(maxf(0.0, p - delay), 0.19, 0.43) * (1.0 - phase(p, 0.76, 0.98))
		var hit_age := maxf(0.0, p - contact_time - delay * 0.4)
		var shiver := sin(hit_age * 62.0) * exp(-hit_age * 15.0)
		var wave_delay := float(i % 5) * 0.012 if event == "capture_rook" else distance * 0.017
		var wave := pulse(p, contact_time - 0.025 + wave_delay,
			contact_time + 0.055 + wave_delay, 0.94)
		var angle := (0.64 if event == "mate" else (0.48 if event == "capture_queen" else 0.30))
		angle *= 0.83 + _n(i + 3190) * 0.33
		ice_shelves[i].rotation.z = -maxf(0.0, lift * angle + shiver * 0.10 + wave * 0.24)
		ice_shelves[i].rotation.x = lift * (_n(i + 3210) - 0.5) * 0.065 + wave * (0.08 if i % 2 else -0.08)
	for j in range(curtains.size()):
		var sweep := phase(p, 0.16 + j * 0.035, 0.50 + j * 0.035) * (1.0 - phase(p, 0.76, 0.98))
		curtains[j].position.x = sin(p * TAU * 0.55 + j) * (1.0 + j * 0.30) + sweep * (1.5 + j * 0.52)
		curtains[j].position.y = field * (0.22 + float(j) * 0.08)
		curtains[j].rotation.z = sin(p * PI + j) * 0.025 + sweep * (0.06 if j % 2 else -0.06)
	for j in range(snow.size()):
		snow[j].position = Vector3(p * (0.7 + j * 0.4), -p * (0.4 + j * 0.3), 0)
	if event == "castle":
		# The king follows the high aurora arc. The rook slides along a
		# lower, delayed ice shelf and lands after the king.
		var king_t := phase(p, 0.31, contact_time - 0.025)
		var rook_t := pow(clampf((p - 0.41) / (contact_time + 0.065 - 0.41), 0.0, 1.0), 1.8)
		var k := Vector3(-1.6, 0.60, 0).lerp(Vector3(0.55, 0.60, 0), king_t)
		k.y += sin(king_t * PI) * 1.05
		var r := Vector3(1.65, 0.60, 0).lerp(Vector3(-1.1, 0.60, 0), rook_t)
		r.z -= sin(rook_t * PI) * 1.15
		_pose(actors[0], k, 1.0, king_t * 2.0, sin(king_t * PI))
		_pose(actors[1], r, 1.0, -rook_t * 2.0, sin(rook_t * PI))
	elif event == "promotion":
		var change := phase(p, 0.54, 0.70)
		pos = Vector3(0, 0.60, 0)
		_pose(actors[0], pos - Vector3.UP * change * 0.48, 1.0 - change, change * PI, change)
		_pose(actors[1], pos + Vector3.UP * sin(change * PI) * 1.02, change,
			(1.0 - change) * PI, 1.0 - change)
	else:
		pos.x -= charge * (0.34 if event == "capture_queen" else 0.19)
		_pose(actors[0], pos, 1.0, t * PI * 0.8 + recoil * 0.40, arc * 0.5)
		var loss := phase(p, contact_time, contact_time + 0.15)
		var push := Vector3(0.67, 0.02, 0.0) if event == "capture_rook" else Vector3(0.30, 0.40, -0.32)
		if event == "mate":
			push = Vector3.ZERO
		_pose(actors[1], Vector3(1.48, 0.60, 0) + push * loss,
			1.0 if event == "mate" else 1.0 - loss, -t * PI, loss)
	var center := Vector3(0, -0.20, 0) if event in ["castle", "promotion"] else Vector3(1.48, -0.20, 0)
	var open_field := phase(p, 0.24, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var orbit_turn := phase(p, 0.16, 0.83)
	for i in range(ribbons.size()):
		var ribbon := ribbons[i]
		var actor_index := 0 if i == 0 else 1
		var actor_root: Node3D = actors[actor_index].root
		ribbon.visible = open_field > 0.01 and (i == 0 or event in ["castle", "promotion", "capture_queen", "mate"])
		ribbon.position = actor_root.position
		ribbon.rotation = Vector3(sin(orbit_turn * PI) * (0.55 if i else -0.42),
			orbit_turn * TAU * (-1.0 if i else 1.0), cos(orbit_turn * PI) * 0.32)
		ribbon.scale = Vector3.ONE * maxf(0.001, open_field * (1.12 if i else 1.0))
	for j in range(fractures.size()):
		var f := clampf((p - contact_time - j * 0.025) / 0.28, 0.0, 1.0)
		fractures[j].visible = f > 0.0 and f < 1.0
		fractures[j].position = center
		fractures[j].rotation.y = j * 0.23
		fractures[j].scale = Vector3.ONE * maxf(0.001, 0.45 + f * 1.65)
	for i in range(splinters.size()):
		var f := clampf((p - contact_time - 0.015) / 0.22, 0.0, 1.0)
		var a := TAU * _n(i + 2200)
		var d := Vector3(cos(a), 0.6 + _n(i + 2300) * 1.6, sin(a))
		splinters[i].visible = event in ["capture_rook", "capture_queen", "promotion"] and f > 0.0 and f < 1.0
		splinters[i].position = center + Vector3.UP * 0.75 + d * f * 1.8 - Vector3.UP * f * f
		splinters[i].rotation = Vector3(f * 3.0, a, f * 6.0)
		splinters[i].scale = Vector3(0.065, 0.19, 0.065) * maxf(0.001, 1.0 - f)
	for i in range(magnetics.size()):
		var f := smoothstep(0.54 + i * 0.008, 0.83, p)
		var a := TAU * float(i) / float(magnetics.size())
		var n := magnetics[i]
		n.visible = event in ["capture_queen", "promotion"] and f > 0.0 and f < 1.0
		n.position = center + Vector3(cos(a + f * 4.0) * (0.45 + f), 0.55 + f * 2.2, sin(a + f * 4.0) * (0.45 + f))
		n.rotation = Vector3(f * 2.0, a + f * 4.0, -0.35)
		n.scale = Vector3.ONE * maxf(0.001, sin(f * PI))
	for i in range(traces.size()):
		var tail := float(i + 1) / float(traces.size())
		var f := smoothstep(0.18, 0.62, maxf(0.0, p - tail * 0.13))
		var second := i % 2 == 1
		traces[i].visible = event == "castle" and t > 0.0 and t < 1.0
		if second:
			traces[i].position = Vector3(1.65, 0.60, 0).lerp(Vector3(-1.1, 0.60, 0), f) + Vector3(0, 0, -sin(f * PI) * 0.95)
		else:
			traces[i].position = Vector3(-1.6, 0.60, 0).lerp(Vector3(0.55, 0.60, 0), f) + Vector3.UP * sin(f * PI) * 0.82
		traces[i].rotation.z = PI * 0.5
		traces[i].scale = Vector3(0.025, 0.11, 0.025) * (1.0 - tail * 0.8)
	crown.visible = event == "mate" and p > 0.57
	crown.position = Vector3(1.48, 0.55, 0)
	crown.rotation.y = p * 0.7
	crown.scale = Vector3.ONE * maxf(0.001, smoothstep(0.57, 0.76, p))
	beacon.position = center + Vector3.UP * 1.45
	beacon.light_energy = (0.13 + impact * 0.50) * (1.0 if lights_enabled else 0.2)
	beacon.light_color = Color("#6efbd1").lerp(Color("#b69aff"), impact * 0.60)
	var angle := -0.78 + phase(p, 0.22, 0.43) * 0.22 + t * 1.14 - phase(p, 0.75, 0.98) * 0.38
	var distance := 6.8 - impact * 0.8
	if event == "capture_rook":
		angle = 0.75 - phase(p, 0.22, 0.43) * 0.18 - t * 0.89 + phase(p, 0.75, 0.98) * 0.18
	elif event == "capture_queen":
		angle = -0.65 + phase(p, 0.22, 0.43) * 0.22 + t * 1.18 - phase(p, 0.75, 0.98) * 0.42
	elif event == "mate":
		angle = lerpf(-0.80, 0.05, smoothstep(0.0, 1.0, p))
	elif event == "promotion":
		distance -= sin(p * PI) * 0.25
	var focus := Vector3(0, 1.32, -0.35)
	if event in ["capture_rook", "capture_queen", "mate"]:
		focus.x = lerpf(-0.88, 1.15, t) * 0.72
		focus.z += pos.z * 0.22
	elif event == "promotion":
		focus.y += sin(phase(p, 0.48, 0.78) * PI) * 0.34
	cam_at(Vector3(sin(angle) * distance, 2.05 + sin(p * PI) * 0.40, cos(angle) * distance),
		focus, 46.0 - impact * 3.0)

## The magnetic front lifts narrow ice blades from the basin. Segments carry
## a luminous vein; successive blades respond to the impact with a time delay.
var pja_flux_blades: Array[Node3D] = []

func _build_pja_flux_front() -> void:
	for i in range(11):
		var blade := group(self)
		pja_flux_blades.append(blade)
		var height := 0.48 + sin(float(i) / 10.0 * PI) * 0.96
		_shard(blade, Vector3(0, height * 0.46, 0), Vector3(0.13, height * 0.59, 0.085),
			Vector3(0, 0, -0.22), ice_pale if i % 2 else ice_dark)
		_shard(blade, Vector3(0.045, height * 0.47, 0.06), Vector3(0.023, height * 0.48, 0.025),
			Vector3(0, 0, -0.22), mint if i % 3 else lilac)
		BATCH.batch_static(blade)

func _sample_pja_flux_front(p: float) -> void:
	var hit := contact_beat(event, "aurora")
	var center := Vector3.ZERO if event in ["castle", "promotion"] else Vector3(1.48, 0, 0)
	for i in range(pja_flux_blades.size()):
		var f := float(i) / 10.0
		var delay := f * 0.075
		var rise := phase(p, 0.18 + delay, 0.42 + delay) * (1.0 - phase(p, 0.76 + f * 0.025, 0.98))
		var wave := pulse(p, hit - 0.035 + delay * 0.5, hit + 0.025 + delay * 0.5, 0.91)
		var a := -1.26 + f * 2.52
		if event == "capture_rook":
			a = -0.65 + f * 1.30
		elif event in ["promotion", "mate"]:
			a = -PI * 0.5 + f * PI
		var radius := 0.65 + rise * 0.72 + wave * 0.36
		var blade := pja_flux_blades[i]
		blade.visible = rise > 0.005
		blade.position = center + Vector3(sin(a) * radius, 0.025 + wave * 0.09, -cos(a) * radius)
		blade.rotation = Vector3(-rise * 0.22, -a, -rise * 0.30 - wave * 0.48)
		blade.scale = Vector3.ONE * maxf(0.001, rise)
