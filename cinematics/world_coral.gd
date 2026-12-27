extends "res://cinematics/world_base.gd"

const WCAArchitecture := preload("res://cinematics/world_wca_architecture.gd")
var wca_architecture: WCAArchitecture
## A submerged reef grotto, with drifting polyps and branching coral.

const BATCH := preload("res://cinematics/world_material_tools.gd")
var reef: Node3D
var swimmer: Node3D
var prey: Node3D
var companion: Node3D
var current_tips: Array[Node3D] = []
var bubbles: Array[Node3D] = []
var fish: Array[Node3D] = []
var chips: Array[Node3D] = []
var glow: OmniLight3D
var branch_mesh: CylinderMesh
var pebble_mesh: SphereMesh
var limestone: Material
var red: Material
var orange: Material
var turquoise: Material
var pearl: Material
var dark: Material
var seabed: ShaderMaterial
var living_spines: Array[Node3D] = []
var pressure_rims: Array[Node3D] = []
var current_fronds: Array[Node3D] = []
var filter_fans: Array[Node3D] = []
var valve_root: Node3D
var valve_blades: Array[Node3D] = []

## The reef's articulated branches are hinged at the seabed. Each complete
## branch is batched, so the room can grow without animating hundreds of meshes.
func _build_living_spines() -> void:
	for i in range(7):
		var x := -5.7 + float(i) * 1.9
		var spine := group(self, Vector3(x, 0.03, -4.6 - cos(float(i) * 0.8) * 0.7))
		living_spines.append(spine)
		var side := -1.0 if i < 3 else 1.0
		var h := 2.0 + sin(float(i) * 1.2) * 0.38
		corallite(spine, [Vector3.ZERO, Vector3(side * 0.13, h * 0.35, 0),
			Vector3(side * 0.42, h * 0.72, -0.10), Vector3(side * 0.72, h, 0)],
			[0.24, 0.19, 0.13, 0.065], red if i % 2 else orange)
		for j in range(3):
			var f := 0.30 + float(j) * 0.20
			var start := Vector3(side * f * 0.52, h * f, -0.05)
			var tip := start + Vector3(-side * (0.50 + float(j) * 0.10), h * 0.24, 0.10)
			corallite(spine, [start, start.lerp(tip, 0.55) - Vector3.UP * 0.09, tip],
				[0.10, 0.073, 0.045], orange)
			var lip := ring(spine, 0.09, 0.025, tip, pearl)
			lip.rotation.z = side * 0.6
		BATCH.batch_static(spine)
	# Pressure fronts follow the impact along the bottom, never through actors.
	for i in range(3):
		var front := group(self, Vector3(0, 0.055 + float(i) * 0.008, 0))
		pressure_rims.append(front)
		var line := ring(front, 1.0, 0.012, Vector3.ZERO, turquoise)
		line.scale.y = 0.32
		for j in range(16):
			var a := TAU * float(j) / 16.0
			pebble(front, Vector3(cos(a), 0.01, sin(a)), Vector3(0.026, 0.012, 0.026), pearl)
		BATCH.batch_static(front)

const POROUS_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color;
uniform vec4 rim_color : source_color;
uniform bool stone;
varying vec3 world_p;
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 p = world_p;
	float ridges = 0.5 + 0.5 * sin(p.y*23.0 + sin(p.x*7.0 + p.z*4.0)*2.8);
	vec2 cells = p.xz * (stone ? 8.0 : 25.0) + p.y * vec2(3.2, 5.1);
	vec2 id = floor(cells);
	vec2 jitter = fract(sin(vec2(dot(id,vec2(17.1,91.7)),dot(id,vec2(73.5,23.1))))*43758.5);
	vec2 cell = fract(cells) - 0.5 + (jitter-0.5)*0.34;
	float footprint = max(fwidth(cells.x), fwidth(cells.y));
	float pores = (1.0 - smoothstep(0.10, 0.32, length(cell))) * (1.0-smoothstep(0.16,0.65,footprint));
	float patch = 0.5 + 0.5 * sin(p.x*3.1 + sin(p.z*4.0) + p.y*2.7);
	ALBEDO = mix(base_color.rgb, rim_color.rgb, 0.2 + patch*0.32 + ridges*0.18);
	ALBEDO *= 1.0 - pores * (stone ? 0.10 : 0.13);
	ROUGHNESS = 0.70 + pores * 0.20;
	float height = ridges*0.28 - pores*0.72;
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 tx = cross(sy, NORMAL);
	vec3 ty = cross(NORMAL, sx);
	float det = dot(sx, tx);
	vec3 slope = sign(det) * (dFdx(height)*tx + dFdy(height)*ty);
	NORMAL = normalize(abs(det)*NORMAL - slope * 0.0016);
}
"""
var _porous_shader: Shader

func porous_surface(base: Color, rim: Color, stone: bool) -> ShaderMaterial:
	# Share the program within this room. Colours and stone mode remain per material.
	if _porous_shader == null:
		_porous_shader = Shader.new()
		_porous_shader.code = POROUS_SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = _porous_shader
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("rim_color", rim)
	material.set_shader_parameter("stone", stone)
	return material

func reef_rock(seed: float) -> Mesh:
	var sphere_shape := SphereMesh.new()
	sphere_shape.radius = 1.0
	sphere_shape.height = 2.0
	sphere_shape.radial_segments = 20
	sphere_shape.rings = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for vertex in sphere_shape.get_faces():
		var v: Vector3 = vertex
		var lobe := sin(v.x*8.0 + v.y*3.0 + seed) * cos(v.z*7.0 - v.y*4.0)
		var shelf := sin(v.y*14.0 + sin(v.x*5.0 + seed)*1.5)
		st.add_vertex(v * (0.96 + lobe*0.095 + shelf*0.055))
	st.generate_normals()
	return st.commit()

func reef_floor() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform float progress = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float grain = fract(sin(dot(floor(p * 34.0), vec2(127.1, 311.7))) * 43758.5453);
	float bed = sin(p.x*1.6 + sin(p.y*1.2)) * cos(p.y*1.9 + p.x*0.42);
	float a = sin(p.x*3.1 + sin(p.y*2.7 + progress*2.0) + progress*2.2);
	float b = sin(p.y*3.5 + cos(p.x*2.1 - progress*1.5));
	float caustic = pow(clamp(1.0 - abs(a + b)*0.82, 0.0, 1.0), 9.0);
	ALBEDO = mix(vec3(0.018,0.038,0.034), vec3(0.13,0.17,0.105), 0.45 + bed*0.23 + grain*0.12);
	ALBEDO += vec3(0.035,0.063,0.050) * caustic * (0.65 + grain*0.35);
	ROUGHNESS = 0.91;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func coral_limb(parent: Node3D, a: Vector3, b: Vector3, width: float, surface: Material) -> void:
	var direction := b - a
	if direction.length_squared() < 0.00001:
		return
	var limb := mesh(parent, branch_mesh, (a + b) * 0.5, surface)
	limb.basis = Basis(Quaternion(Vector3.UP, direction.normalized())).scaled_local(Vector3(width, direction.length(), width))

func pebble(parent: Node3D, at: Vector3, scale_value: Vector3, surface: Material) -> MeshInstance3D:
	var piece := mesh(parent, pebble_mesh, at, surface)
	piece.scale = scale_value
	return piece

func fan(parent: Node3D, at: Vector3, height: float, surface: Material) -> Node3D:
	var stem := group(parent, at)
	for k in range(5):
		var x := float(k - 2) * 0.32 * height
		var joint := Vector3(x * 0.42, height * 0.55, float(k % 2) * 0.16)
		var tip := Vector3(x, height * (1.0 - absf(float(k - 2)) * 0.13), joint.z)
		var bend := joint * 0.5 + Vector3(-height * 0.08, 0, height * 0.04)
		coral_limb(stem, Vector3.ZERO, bend, height * 0.095, surface)
		coral_limb(stem, bend, joint, height * 0.075, surface)
		var elbow := joint.lerp(tip, 0.58) + Vector3(-height * 0.06, 0, height * 0.05)
		coral_limb(stem, joint, elbow, height * 0.055, surface)
		coral_limb(stem, elbow, tip, height * 0.038, surface)
		coral_limb(stem, elbow, tip + Vector3(height * 0.14, 0.08, -0.07), height * 0.032, surface)
	return stem

func _build_scene() -> void:
	set_atmosphere(Color("#12323c"), Color("#92bbc1"), 0.47, 0.035)
	var daylight := sun(Vector3(-0.2, -1.0, -0.45), Color("#97f4e3"), 0.88)
	daylight.shadow_enabled = lights_enabled
	daylight.directional_shadow_max_distance = 20.0
	branch_mesh = CylinderMesh.new()
	branch_mesh.height = 1.0
	branch_mesh.bottom_radius = 1.0
	branch_mesh.top_radius = 0.62
	branch_mesh.radial_segments = 8
	branch_mesh.rings = 1
	pebble_mesh = SphereMesh.new()
	pebble_mesh.radius = 1.0
	pebble_mesh.height = 2.0
	pebble_mesh.radial_segments = 8
	pebble_mesh.rings = 4
	limestone = porous_surface(Color("#273b37"), Color("#556653"), true)
	red = porous_surface(Color("#743c49"), Color("#bd6870"), false)
	orange = porous_surface(Color("#875039"), Color("#d19259"), false)
	turquoise = mat(Color("#348c84"), 0.12, 0.52)
	pearl = mat(Color("#6fb5aa"), 0.12, 0.42, 0.12)
	dark = mat(Color("#123b4c"), 0.0, 0.8)
	reef = group(self)
	seabed = reef_floor()
	cylinder(reef, 22.0, 23.0, 1.0, Vector3(0, -0.52, 0), seabed, 48)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61138
	var rocks: Array[Mesh] = [reef_rock(0.5), reef_rock(2.4), reef_rock(5.1)]
	# Uneven reef shelves frame a clear water column.
	for i in range(28):
		var a := TAU * float(i) / 28.0 + rng.randf_range(-0.06, 0.06)
		var radial := Vector3(cos(a), 0, sin(a))
		var at := radial * rng.randf_range(11.0, 17.0)
		var rock := mesh(reef, rocks[i % rocks.size()], at + Vector3.UP * 0.3, dark if i % 2 else limestone)
		rock.scale = Vector3(rng.randf_range(1.3, 2.8), rng.randf_range(0.7, 2.4), rng.randf_range(1.5, 2.6))
		rock.rotation.y = a
		if i % 3 != 0:
			var growth := fan(self, at + Vector3.UP * 0.65, rng.randf_range(1.9, 4.0), red if i % 2 else orange)
			growth.rotation.y = a
			current_tips.append(growth)
		else:
			# Hollow tube sponges have a visible lip and a dark recessed throat.
			for j in range(3):
				var center := at + Vector3(float(j - 1) * 0.56, 1.2 + float(j % 2) * 0.28, 0)
				cylinder(reef, 0.26, 0.35, 1.45, center, orange, 10)
				ring(reef, 0.25, 0.065, center + Vector3.UP * 0.73, red)
				cylinder(reef, 0.17, 0.17, 0.015, center + Vector3.UP * 0.733, dark, 10)
	# Distant arches built from coral limbs.
	for i in range(5):
		var a := TAU * float(i) / 5.0 + 0.3
		var at := Vector3(cos(a), 0, sin(a)) * 18.0
		var arch := group(reef, at)
		arch.rotation.y = -a + PI * 0.5
		corallite(arch, [Vector3(-3,0,0), Vector3(-2.7,3.8,0.2), Vector3(-1.5,6.6,0.3),
			Vector3(0.5,7.1,0), Vector3(2.5,5.6,-0.2), Vector3(3.2,0,0)],
			[0.95,0.78,0.65,0.54,0.65,0.92], red)
		for j in range(3):
			var start := Vector3(-2.3 + float(j)*1.2, 4.5 + float(j)*0.7, 0)
			corallite(arch, [start, start + Vector3(0.1,0.7,0.25), start + Vector3(0.5,1.3,0.3)],
				[0.23,0.17,0.045], orange)
	for i in range(40):
		var a := TAU * float(i) / 40.0
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(6.7, 10.5)
		pebble(reef, at + Vector3.UP * 0.1, Vector3(0.23, rng.randf_range(0.12, 0.4), 0.23), turquoise)
		pebble(reef, at + Vector3.UP * 0.36, Vector3(0.07, 0.09, 0.07), pearl)
	# Fractured rubble breaks up the sandy foreground, leaving the action clear.
	for i in range(120):
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(3.0, 15.0)
		var rock := pebble(reef, Vector3(cos(a)*r, -0.01, sin(a)*r),
			Vector3(rng.randf_range(0.08, 0.42), rng.randf_range(0.03, 0.16), rng.randf_range(0.07, 0.34)),
			limestone if i % 3 else dark)
		rock.rotation.y = a
	for i in range(38):
		var bubble := group(self)
		sphere(bubble, 0.045 if i % 4 else 0.095, Vector3.ZERO, pearl)
		bubbles.append(bubble)
	# Small distant schools use a single pivot per fish.
	for i in range(14):
		var f := group(self)
		pebble(f, Vector3.ZERO, Vector3(0.25, 0.11, 0.09), turquoise)
		var tail := cylinder(f, 0.015, 0.12, 0.19, Vector3(-0.24, 0, 0), orange, 3)
		tail.rotation.z = PI * 0.5
		fish.append(f)
	batch_static(reef)
	_build_living_spines()
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	var target := "K" if event == "mate" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q"))
	swimmer = polyp(kind, white)
	prey = polyp(target, not white)
	companion = polyp("R" if event == "castle" else (promotion if not promotion.is_empty() else "Q"), white)
	for i in range(20):
		var chip := group(self)
		pebble(chip, Vector3.ZERO, Vector3(0.09, 0.16, 0.075), orange if i % 2 else pearl)
		chips.append(chip)
	glow = point(self, Vector3(0, 3.5, 0), Color("#72e9dc"), 2.0, 10.0)
	_build_current_fronds()
	_build_filter_fans()
	_build_pressure_valve()
	wca_architecture = WCAArchitecture.new()
	add_child(wca_architecture)
	wca_architecture.setup("coral", int(data.get("film_variant", 0)), event, lights_enabled)
	register_identity(swimmer, kind, white)
	if event == "castle":
		register_identity(companion, "R", white)
	elif event == "promotion":
		register_identity(companion, promotion if promotion in ["Q", "R", "B", "N"] else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		register_identity(prey, target, not white)

## The reef has a pair of articulated feeding fans. Unlike a particle burst,
## these ribbed membranes visibly flex around the impact and spring apart.
func _build_pressure_valve() -> void:
	valve_root = group(self)
	var tissue := mat(Color("#e78665"), 0.02, 0.65, 0.12).duplicate() as StandardMaterial3D
	tissue.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lamella := _filter_lamella()
	for side: float in [-1.0, 1.0]:
		var base := group(valve_root, Vector3(side * 0.83, 0.035, -0.10))
		corallite(base, [Vector3.ZERO, Vector3(side * 0.06, 0.16, 0), Vector3(0, 0.32, 0)],
			[0.16, 0.12, 0.09], red)
		BATCH.batch_static(base)
		for j in range(3):
			var blade := group(base, Vector3(0, 0.27, (float(j) - 1.0) * 0.16))
			blade.set_meta("side", side)
			blade.set_meta("rank", j)
			valve_blades.append(blade)
			var membrane := mesh(blade, lamella, Vector3.ZERO, tissue)
			membrane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			coral_limb(blade, Vector3.ZERO, Vector3(0, 0.77, 0.17), 0.027, orange)
			coral_limb(blade, Vector3(0, 0.77, 0.17), Vector3(0, 1.10, 0.05), 0.018, pearl)
			BATCH.batch_static(blade)

func _sample_pressure_valve(p: float, hit: float) -> void:
	if not is_instance_valid(valve_root):
		return
	valve_root.position = Vector3(0.0 if event in ["castle", "promotion"] else (1.35 if event == "mate" else 0.92), 0, 0)
	for blade in valve_blades:
		var side := float(blade.get_meta("side"))
		var rank := float(blade.get_meta("rank"))
		var lag := rank * 0.012
		var rise := phase(p, 0.23 + lag, 0.43 + lag) * (1.0 - phase(p, 0.79 + lag, 0.98))
		var close := phase(p, hit - 0.065 + lag, hit + lag)
		var spring := sin(phase(p, hit + lag, 0.91) * PI)
		if event == "promotion":
			close = 1.0 - phase(p, 0.47 + lag, 0.66 + lag)
		elif event == "castle":
			close = 0.22 * sin(phase(p, 0.40 + lag, 0.76 + lag) * PI)
		elif event == "mate":
			close = phase(p, 0.40 + lag, 0.69 + lag)
		blade.visible = rise > 0.001
		blade.rotation = Vector3((rank - 1.0) * rise * 0.19, side * spring * 0.10,
			side * rise * (0.50 - close * 1.17 + spring * 0.23))
		blade.scale = Vector3.ONE * maxf(0.001, rise)

## Flexible fronds respond to the passing pressure front. Their stalks are
## batched independently so each rooted silhouette can bend without new meshes.
func _build_current_fronds() -> void:
	for i in range(6):
		var frond := group(self)
		var side := -1.0 if i < 3 else 1.0
		var height := 1.12 + float(i % 3) * 0.17
		corallite(frond, [Vector3.ZERO, Vector3(side * 0.17, height * 0.34, 0),
			Vector3(side * 0.39, height * 0.73, 0.08), Vector3(side * 0.35, height, 0.12)],
			[0.10, 0.075, 0.045, 0.018], red if i % 2 else orange)
		for j in range(3):
			var start := Vector3(side * (0.10 + float(j) * 0.10), height * (0.27 + float(j) * 0.20), 0.03)
			var tip := start + Vector3(-side * 0.26, 0.26, 0.08 if j % 2 else -0.08)
			corallite(frond, [start, start.lerp(tip, 0.55) - Vector3.UP * 0.04, tip],
				[0.043, 0.033, 0.018], orange)
			var lip := ring(frond, 0.048, 0.012, tip, pearl)
			lip.rotation.z = side * 0.6
		BATCH.batch_static(frond)
		frond.set_meta("side", side)
		current_fronds.append(frond)

## Broad, ribbed filter fans catch the passing current. Each lamella has a
## shallow folded membrane and a raised vein, anchored to a shared stalk.
func _filter_lamella() -> ArrayMesh:
	var key := "coral_filter_lamella"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var left := [Vector3(0, 0, 0), Vector3(-0.15, 0.39, 0.025), Vector3(-0.27, 0.78, 0.08), Vector3(0, 1.12, 0.05)]
	var right := [Vector3(0, 0, 0), Vector3(0.15, 0.39, 0.025), Vector3(0.27, 0.78, 0.08), Vector3(0, 1.12, 0.05)]
	var spine := [Vector3(0, 0, 0), Vector3(0, 0.39, 0.12), Vector3(0, 0.78, 0.18), Vector3(0, 1.12, 0.05)]
	for i in range(3):
		for v: Vector3 in [left[i], spine[i], spine[i+1], left[i], spine[i+1], left[i+1],
				spine[i], right[i], right[i+1], spine[i], right[i+1], spine[i+1]]:
			st.add_vertex(v)
	st.generate_normals()
	var result := st.commit()
	_mesh_cache[key] = result
	return result

func _build_filter_fans() -> void:
	var membrane := mat(Color("#599b94"), 0.08, 0.68, 0.035).duplicate() as StandardMaterial3D
	membrane.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lamella := _filter_lamella()
	for side in [-1.0, 1.0]:
		for tier in range(2):
			var root := group(self, Vector3(side * (4.4 + float(tier) * 2.0), 0.04, -6.1 - float(tier) * 1.6))
			root.set_meta("side", side)
			root.set_meta("tier", tier)
			filter_fans.append(root)
			corallite(root, [Vector3.ZERO, Vector3(side * 0.10, 0.36, 0.02), Vector3(0, 0.69, 0)],
				[0.19, 0.13, 0.09], red if tier else orange)
			for j in range(5):
				var blade := group(root, Vector3(0, 0.63, 0))
				blade.set_meta("rank", j - 2)
				var sheet := mesh(blade, lamella, Vector3.ZERO, membrane)
				sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				coral_limb(blade, Vector3.ZERO, Vector3(0, 0.77, 0.17), 0.027, pearl)
				coral_limb(blade, Vector3(0, 0.77, 0.17), Vector3(0, 1.10, 0.05), 0.019, pearl)
				BATCH.batch_static(blade)

func _sample_filter_fans(p: float) -> void:
	for root: Node3D in filter_fans:
		var side := float(root.get_meta("side"))
		var tier := float(root.get_meta("tier"))
		var hit := contact_beat(event, "coral")
		var after := maxf(0.0, p - hit)
		var current := sin(after * 48.0) * exp(-after * 13.0) if after > 0.0 else 0.0
		root.rotation.z = side * (sin(p * 7.0 + tier) * 0.07 + current * 0.29)
		root.rotation.y = side * sin(p * 5.0 + tier) * 0.12
		for child: Node in root.get_children():
			if not child is Node3D or not child.has_meta("rank"):
				continue
			var blade := child as Node3D
			var rank := float(blade.get_meta("rank"))
			var order := (rank + 2.0) / 4.0
			var spread := 0.0
			match event:
				"castle":
					order = absf(rank) * 0.5
					spread = 0.52
				"promotion":
					order = absf(rank) * 0.5
					spread = 0.95
				"capture_rook":
					order = (rank + 2.0) / 4.0 if side > 0.0 else (2.0 - rank) / 4.0
					spread = 0.42
				"capture_queen":
					order = (2.0 - rank) / 4.0 if side > 0.0 else (rank + 2.0) / 4.0
					spread = 0.94
				"mate":
					order = 1.0 - absf(rank) * 0.5
					spread = 0.68
			var open := phase(p, 0.21 + order * 0.08 + tier * 0.02, 0.43 + order * 0.08) \
				* (1.0 - phase(p, 0.74, 0.98))
			blade.rotation.z = rank * (0.18 + open * spread * 0.35) + current * (0.14 + rank * 0.03)
			blade.rotation.y = sin(p * 6.0 + rank * 0.65 + tier) * (0.07 + open * 0.09)

## Sweeps a lumpy corallite along a Catmull-Rom spine.
func corallite(parent: Node3D, knots: Array[Vector3], radii: Array[float], surface: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings: Array[PackedVector3Array] = []
	for n in range((knots.size() - 1) * 4 + 1):
		var segment := mini(floori(float(n) * 0.25), knots.size() - 2)
		var t := float(n - segment * 4) * 0.25
		var p0 := knots[maxi(0, segment - 1)]
		var p1 := knots[segment]
		var p2 := knots[segment + 1]
		var p3 := knots[mini(knots.size() - 1, segment + 2)]
		var center := p1.cubic_interpolate(p2, p0, p3, t)
		var ahead := p1.cubic_interpolate(p2, p0, p3, minf(1.0, t + 0.01))
		var behind := p1.cubic_interpolate(p2, p0, p3, maxf(0.0, t - 0.01))
		var axis := (ahead - behind).normalized()
		var u := axis.cross(Vector3.FORWARD).normalized()
		if u.length_squared() < 0.1:
			u = axis.cross(Vector3.RIGHT).normalized()
		var v := axis.cross(u).normalized()
		var r := lerpf(radii[segment], radii[segment+1], t)
		var vertices := PackedVector3Array()
		for j in range(9):
			var a := TAU * float(j) / 9.0
			var ridges := 1.0 + 0.11*cos(a*3.0 + float(n)*0.45)
			vertices.append(center + (u*cos(a) + v*sin(a))*r*ridges)
		rings.append(vertices)
	for n in range(rings.size() - 1):
		for j in range(9):
			var k := (j + 1) % 9
			for vertex in [rings[n][j], rings[n][k], rings[n+1][j], rings[n][k], rings[n+1][k], rings[n+1][j]]:
				st.add_vertex(vertex)
	st.generate_normals()
	mesh(parent, st.commit(), Vector3.ZERO, surface)

## Small calices have a scalloped lip and a recessed, darker throat.
func calyx_mesh(throat: bool) -> ArrayMesh:
	var key := "calyx_throat" if throat else "calyx_lip"
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var profiles: Array[Vector2] = [Vector2(0.032, 0.0), Vector2(0.049, 0.038),
		Vector2(0.046, 0.052), Vector2(0.032, 0.040)]
	if throat:
		profiles = [Vector2(0.032, 0.040), Vector2(0.018, 0.018), Vector2(0.001, 0.016)]
	var rings: Array[PackedVector3Array] = []
	for profile: Vector2 in profiles:
		var points := PackedVector3Array()
		for i in range(28):
			var a := TAU * float(i) / 28.0
			var lobe := cos(a * 7.0)
			var r := profile.x * (1.0 + lobe * 0.06)
			var y := profile.y + lobe * 0.0018 * smoothstep(0.02, 0.05, profile.y)
			points.append(Vector3(cos(a) * r, y, sin(a) * r))
		rings.append(points)
	for row in range(rings.size() - 1):
		for i in range(28):
			var j := (i + 1) % 28
			for vertex: Vector3 in [rings[row][i], rings[row][j], rings[row + 1][i],
					rings[row][j], rings[row + 1][j], rings[row + 1][i]]:
				st.add_vertex(vertex)
	st.generate_normals()
	_mesh_cache[key] = st.commit()
	return _mesh_cache[key]

func trunk_calices(parent: Node3D, pale: bool) -> void:
	var details := group(parent)
	var rim_mesh := calyx_mesh(false)
	var throat_mesh := calyx_mesh(true)
	var lip := mat(Color("#bd9270") if pale else Color("#b77877"), 0.06, 0.60)
	var throat := mat(Color("#714834") if pale else Color("#69434b"), 0.0, 0.82)
	for row in range(3):
		var y := 0.25 + float(row) * 0.22
		var center := Vector3([-0.10, 0.015, 0.115][row], y, 0.02 - float(row) * 0.01)
		var radius := [0.155, 0.155, 0.12][row] as float
		for i in range(6):
			var a := TAU * float(i) / 6.0 + float(row) * 1.7
			var radial := Vector3(cos(a), 0.0, sin(a))
			var at := center + radial * radius
			var orientation := Basis(Quaternion(Vector3.UP, (radial + Vector3.UP * 0.28).normalized()))
			var size := 0.76 + float((i + row * 2) % 4) * 0.12
			var rim := mesh(details, rim_mesh, at, lip)
			rim.basis = orientation.scaled_local(Vector3.ONE * size)
			var cup := mesh(details, throat_mesh, at, throat)
			cup.basis = rim.basis
	batch_static(details)

## Small articulated feeding crowns follow the larger corallite's motion.
func siphon_crowns(parent: Node3D, pale: bool) -> Array[Node3D]:
	var crowns: Array[Node3D] = []
	var lip := pearl if pale else turquoise
	var stem := orange if pale else red
	for i in range(5):
		var angle := TAU * float(i) / 5.0 + 0.38
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var socket := group(parent, Vector3(0.03, 0.49 + float(i % 3) * 0.12, 0.0) + radial * 0.14)
		socket.basis = Basis(Quaternion(Vector3.UP, (radial + Vector3.UP * 0.58).normalized()))
		cylinder(socket, 0.055, 0.035, 0.16, Vector3.UP * 0.08, stem, 10)
		var crown := group(socket, Vector3.UP * 0.16)
		ring(crown, 0.055, 0.013, Vector3.ZERO, lip)
		for j in range(5):
			var a := TAU * float(j) / 5.0
			var d := Vector3(cos(a), 0.0, sin(a))
			var end := d * 0.098 + Vector3.UP * 0.095
			rod(crown, d * 0.047, end, 0.009, lip)
			sphere(crown, 0.018, end, lip)
		BATCH.batch_static(crown)
		crowns.append(crown)
	return crowns

func polyp(kind: String, pale: bool) -> Node3D:
	var root := group(self)
	var skin := orange if pale else red
	var tip := pearl if pale else turquoise
	# Irregular encrustation and a sinuous common holdfast.
	pebble(root, Vector3(0, 0.08, 0), Vector3(0.45, 0.12, 0.35), skin)
	corallite(root, [Vector3(-0.2,0.07,0.05), Vector3(-0.04,0.38,0.03), Vector3(0.13,0.72,0), Vector3(0,1.08,0)],
		[0.18,0.21,0.15,0.13], skin)
	trunk_calices(root, pale)
	root.set_meta("siphons", siphon_crowns(root, pale))
	var branches: Array[Node3D] = []
	match kind:
		"N":
			corallite(root, [Vector3(0,0.67,0),Vector3(-0.2,1.13,0),Vector3(-0.06,1.54,0),Vector3(0.39,1.68,0),Vector3(0.52,1.57,0)],
				[0.15,0.2,0.18,0.13,0.055], skin)
			for i in range(3):
				var frond := group(root, Vector3(-0.11, 1.24 + float(i)*0.14, 0))
				corallite(frond, [Vector3.ZERO,Vector3(-0.22,0.1,0),Vector3(-0.32,0.35,0.05)], [0.07,0.05,0.014], tip)
				branches.append(frond)
		"R":
			for i in range(5):
				var a := TAU * float(i) / 5.0
				var frond := group(root, Vector3(0,0.5,0))
				var end := Vector3(cos(a)*0.45,0.86 + float(i%2)*0.2,sin(a)*0.45)
				corallite(frond,[Vector3.ZERO,end*0.52+Vector3.UP*0.14,end], [0.15,0.13,0.15],skin)
				var lip := ring(frond,0.145,0.035,end,tip)
				lip.rotation.z = -cos(a)*0.4
				branches.append(frond)
		"B":
			for i in range(3):
				var frond := group(root,Vector3(0,0.72,0))
				frond.rotation.y = TAU*float(i)/3.0
				corallite(frond,[Vector3.ZERO,Vector3(0.28,0.45,0),Vector3(0.18,0.98,0)], [0.12,0.16,0.035],tip)
				branches.append(frond)
		"Q", "K":
			var count := 7 if kind == "Q" else 4
			for i in range(count):
				var a := TAU * float(i) / float(count)
				var frond := group(root, Vector3(0,0.94,0))
				frond.rotation.y = a
				var spread := 0.67 if kind == "Q" else 0.42
				var end := Vector3(spread,0.55 + float(i%3)*0.13,0.06)
				corallite(frond,[Vector3.ZERO,Vector3(spread*0.24,0.32,-0.05),Vector3(spread*0.76,0.43,0),end],
					[0.10,0.09,0.065,0.022],skin)
				corallite(frond,[Vector3(spread*0.43,0.37,-0.02),Vector3(spread*0.5,0.62,0.04),Vector3(spread*0.68,0.75,0.08)],
					[0.052,0.04,0.012],tip)
				pebble(frond,end,Vector3(0.045,0.065,0.045),tip)
				branches.append(frond)
		_:
			for i in range(3):
				var a := TAU*float(i)/3.0
				var frond := group(root,Vector3(0,0.82,0))
				frond.rotation.y = a
				corallite(frond,[Vector3.ZERO,Vector3(0.22,0.27,0),Vector3(0.26,0.53,0)], [0.095,0.08,0.02],skin)
				branches.append(frond)
	root.set_meta("branches", branches)
	# Folded gill fans grow from the holdfast. A rib, two branches and an
	# open calyx form one reusable piece, hinged independently of the crown.
	var gills: Array[Node3D] = []
	var gill_count := 5 if kind == "Q" else (4 if kind in ["R", "K"] else 3)
	var template: Node3D
	for i in range(gill_count):
		var a := TAU * float(i) / float(gill_count) + 0.22
		var socket := group(root, Vector3(sin(a) * 0.40, 0.38 + float(i % 2) * 0.18, cos(a) * 0.40))
		socket.rotation.y = a - PI * 0.5
		var gill: Node3D
		if i == 0:
			gill = group(socket)
			corallite(gill, [Vector3.ZERO, Vector3(0.20, 0.13, 0), Vector3(0.35, 0.36, 0)],
				[0.065, 0.050, 0.025], skin)
			for j in range(2):
				var start := Vector3(0.12 + float(j) * 0.09, 0.09 + float(j) * 0.11, 0)
				var end := start + Vector3(0.08, 0.14, 0.05 if j else -0.05)
				corallite(gill, [start, start.lerp(end, 0.6), end], [0.026, 0.020, 0.012], tip)
			var lip := ring(gill, 0.045, 0.014, Vector3(0.35, 0.36, 0), tip)
			lip.rotation.z = -0.5
			BATCH.batch_static(gill)
			template = gill
		else:
			gill = template.duplicate() as Node3D
			socket.add_child(gill)
		gills.append(gill)
	root.set_meta("gills", gills)
	return root
## The reef current bends the trajectory. The exact endpoint is shared by the
## actor and the pressure front at contact, including when seeking backwards.
func _swim_route(t: float, kind: String, queen_hit: bool) -> Vector3:
	var arc := sin(t * PI)
	var offset := Vector3.ZERO
	match kind:
		"N":
			offset = Vector3(0, 0.96, -0.56)
			arc *= 1.0 + 0.19 * sin(t * TAU)
		"B": offset = Vector3(0, 0.24, 0.88)
		"R": offset = Vector3(0, -0.06, 0.08)
		"Q": offset = Vector3(0, 0.48, -1.02)
		"K": offset = Vector3(0, 0.12, 0.26)
		_: offset = Vector3(0, 0.28, -0.20)
	return Vector3(-2.6, 0.1, 0).lerp(Vector3(0.43, 0.1, 0), t) + offset * arc * (1.14 if queen_hit else 0.88)

func _sample_scene(p: float) -> void:
	wca_architecture.sample(p, contact_beat(event, "coral"))
	_sample_pressure_valve(p, contact_beat(event, String(data.get("skin_id", "coral"))))
	_sample_filter_fans(p)
	var appear := phase(p, 0.0, 0.22)
	if seabed != null:
		seabed.set_shader_parameter("progress", p)
	var contact_time := contact_beat(event, String(data.get("skin_id", "coral")))
	var hit := pulse(p, contact_time - 0.045, contact_time, contact_time + 0.19)
	var charge := pulse(p, 0.23, 0.39, 0.49)
	var travel := pow(phase(p, 0.39, contact_time), 1.65 if event == "capture_rook" else 1.30)
	var settle := maxf(0.0, p - contact_time)
	var ripple := sin(settle * 88.0) * exp(-settle * 18.0)
	var finish := phase(p, 0.75, 1.0)
	for root in [swimmer, prey, companion]:
		if root.has_meta("branches"):
			var branches: Array[Node3D] = root.get_meta("branches")
			for i in range(branches.size()):
				var unfurl := phase(p, 0.22 + float(i % 3) * 0.018, 0.43 + float(i % 3) * 0.012) * (1.0 - phase(p, 0.73, 0.90))
				branches[i].scale = Vector3(0.72 + unfurl*0.28, 0.74 + unfurl*0.26 + hit*0.12, 0.72 + unfurl*0.28)
				branches[i].rotation.z = -charge * 0.22 + unfurl * sin(float(i)*0.7 + p*6.0)*0.17 + ripple * 0.42
		if root.has_meta("siphons"):
			var crowns: Array[Node3D] = root.get_meta("siphons")
			for i in range(crowns.size()):
				var lag := phase(maxf(0.0, p - float(i) * 0.008), 0.22, 0.43) * (1.0 - phase(p, 0.73, 0.90))
				crowns[i].rotation.y = lag * (0.6 + float(i) * 0.2) + ripple * 0.36
				crowns[i].scale = Vector3(0.78 + lag * 0.22, 0.74 + lag * 0.26 + hit * 0.18, 0.78 + lag * 0.22)
		if root.has_meta("tentacles"):
			var tips: Node3D = root.get_meta("tentacles")
			tips.scale = Vector3(0.62 + appear * 0.42, 0.72 + hit * 0.4, 0.62 + appear * 0.42)
			tips.rotation.y = sin(p * 4.0) * 0.22
		if root.has_meta("gills"):
			var gills: Array[Node3D] = root.get_meta("gills")
			for i in range(gills.size()):
				var unfurl := phase(p, 0.20 + float(i) * 0.013, 0.42 + float(i) * 0.013) \
					* (1.0 - phase(p, 0.73, 0.91))
				gills[i].rotation.z = -0.62 + unfurl * 0.92 + ripple * 0.27
	swimmer.visible = true
	prey.visible = event == "mate" or (event.begins_with("capture") and p < contact_time + 0.24)
	companion.visible = event == "castle" or event == "promotion"
	swimmer.rotation = Vector3.ZERO
	prey.rotation = Vector3.ZERO
	companion.rotation = Vector3.ZERO
	swimmer.scale = Vector3.ONE
	prey.scale = Vector3.ONE
	companion.scale = Vector3.ONE
	match event:
		"castle":
			var king_t := phase(p, 0.38, contact_time)
			var rook_t := phase(p, 0.44, 0.74)
			swimmer.position = Vector3(-2.2, 0.1, 0.32).lerp(Vector3(0.1, 0.1, 0.32), king_t) \
				+ Vector3(0, 0.65, 0.38) * sin(king_t * PI)
			companion.position = Vector3(2.5, 0.1, -0.72).lerp(Vector3(-1.25, 0.1, -0.72), rook_t) \
				+ Vector3(0, 0.18, -0.72) * sin(rook_t * PI)
			swimmer.rotation.z = -sin(king_t * PI) * 0.46
			companion.rotation.y = sin(rook_t * PI) * 0.8
		"promotion":
			var turn := phase(p, 0.50, 0.72)
			swimmer.position = Vector3(0, 0.1 - turn * 1.9, 0)
			swimmer.rotation.y = turn * PI
			swimmer.visible = turn < 0.999
			companion.position = Vector3(0, 0.1 - (1.0 - turn) * 1.9 + sin(turn * PI) * 0.24, 0)
			companion.rotation.y = (1.0 - turn) * -PI * 0.8
		"mate":
			swimmer.position = Vector3(0, 0.1 + phase(p, 0.23, 0.43) * 0.8 - finish * 0.6, 0)
			swimmer.rotation.y = sin(p * PI) * 1.4
			prey.position = Vector3(1.35, 0.1, -0.30)
			var close := phase(p, 0.55, 0.82)
			prey.rotation.z = -close * 0.28
			prey.position.z -= sin(close * PI) * 0.15
		_:
			swimmer.position = _swim_route(travel, attacker, event == "capture_queen")
			swimmer.rotation.z = -sin(travel * PI) * (0.25 if event == "capture_rook" else 0.65)
			prey.position = Vector3(0.92, 0.1, 0)
			var drift := phase(p, contact_time, contact_time + 0.24)
			prey.position += Vector3(0.34, -1.8, -0.10 if event == "capture_rook" else -0.55) * drift
			prey.rotation.y = drift * (0.4 if event == "capture_rook" else 2.8)
	if event != "promotion":
		swimmer.position.x -= charge * (0.35 if event == "capture_queen" else 0.20)
		swimmer.rotation.z += charge * 0.18 + ripple * 0.25
	# A swimmer's approach follows its own buoyancy and turning radius.
	# At the contact instant both paths end at the same authored position.
	if event.begins_with("capture") or event == "mate":
		var arc := sin(travel * PI)
		match attacker:
			"N":
				swimmer.rotation.z -= arc * 0.38
			"B":
				swimmer.rotation.y += arc * 0.55
			"R":
				swimmer.rotation.z -= arc * 0.10
			"Q":
				swimmer.rotation.y -= arc * 0.72
			"K":
				swimmer.rotation.z -= arc * 0.12
	# Pressure bends rooted coral in sequence. Castling carries two opposing
	# currents, while mate closes the fronds toward the centre.
	for i in range(current_fronds.size()):
		var frond := current_fronds[i]
		var side := float(frond.get_meta("side"))
		var rank := float(i % 3)
		var front := pulse(p, contact_time - 0.035 + rank * 0.012,
			contact_time + 0.045 + rank * 0.014, 0.94)
		var rise := phase(p, 0.19 + rank * 0.025, 0.41 + rank * 0.025) \
			* (1.0 - phase(p, 0.77 + rank * 0.02, 0.99))
		var direction := 1.0 if event == "mate" else -1.0
		if event == "castle":
			front = pulse(p, 0.40 + rank * 0.025, 0.50 + rank * 0.03, 0.85)
		elif event == "promotion":
			front = pulse(p, 0.43 + (2.0 - rank) * 0.025, 0.59 + (2.0 - rank) * 0.025, 0.87)
		frond.position = Vector3(side * (0.84 + rank * 0.65), 0.035, -1.55 - rank * 0.29)
		frond.rotation.z = side * (0.10 * rise + direction * front * 1.02)
		frond.rotation.x = rise * 0.12 * sin(p * 7.0 - rank) + front * 0.20
		frond.scale = Vector3.ONE * maxf(0.001, rise)
		frond.visible = rise > 0.001
	var reef_open := phase(p, 0.18, 0.45) * (1.0 - phase(p, 0.76, 0.99))
	for i in range(living_spines.size()):
		var delay := absf(float(i) - 3.0) * 0.017
		var growth := phase(p, 0.18 + delay, 0.43 + delay) * (1.0 - phase(p, 0.76, 0.97))
		var side := -1.0 if i < 3 else 1.0
		living_spines[i].rotation.z = side * (1.15 * (1.0 - growth) - hit * 0.20)
		living_spines[i].rotation.x = 0.12 * sin(p * 5.0 + float(i)) * growth
	for i in range(pressure_rims.size()):
		var front := pressure_rims[i]
		var age := clampf((p - contact_time + 0.012 - float(i) * 0.027) / 0.24, 0.0, 1.0)
		var wave := sin(age * PI) * reef_open
		front.visible = wave > 0.001 and event != "castle"
		front.position.x = 0.0 if event == "promotion" else 0.9
		var radius := 0.25 + pow(age, 0.65) * (4.4 if event == "capture_queen" else 3.0)
		front.scale = Vector3(radius, 1.0, radius) * maxf(0.001, wave)
	for i in range(bubbles.size()):
		var a := float(i) * 2.39996 + p * 0.75
		var r := 2.0 + float(i % 8) * 0.92
		bubbles[i].position = Vector3(cos(a) * r + sin(p * 4.0 + float(i)) * 0.25, fposmod(float(i) * 0.47 + p * 5.0, 11.0), sin(a) * r)
	for i in range(current_tips.size()):
		current_tips[i].rotation.z = sin(p * 4.0 + float(i) * 0.6) * (0.045 + hit * 0.08)
	for i in range(fish.size()):
		var t := float(i)
		fish[i].position = Vector3(-11.0 + fposmod(t * 0.62 + p * 5.0, 22.0), 3.7 + sin(t * 1.2 + p * 3.0) * 0.65, -8.0 - cos(t * 0.8) * 1.4)
		fish[i].rotation.y = sin(t + p * 5.0) * 0.12
	for i in range(chips.size()):
		var scatter := clampf((p - contact_time - float(i % 5) * 0.004) / 0.32, 0.0, 1.0)
		var drift := 1.0 - exp(-3.0 * scatter)
		chips[i].visible = event.begins_with("capture") and scatter > 0.0 and scatter < 1.0
		var a := float(i) * 2.39996
		chips[i].position = Vector3(0.9 + cos(a) * drift * (1.1 + float(i % 4) * 0.32),
			0.85 + sin(scatter * PI) * (0.5 + float(i % 5) * 0.23) + scatter * 0.20,
			sin(a) * drift * (1.7 if event == "capture_queen" else 0.9))
		chips[i].scale = Vector3.ONE * maxf(0.001, sin(scatter * PI))
		chips[i].rotation = Vector3(scatter * a, scatter * 2.0, scatter * 3.0)
	glow.light_energy = (2.0 + hit * 2.4) * (1.0 if lights_enabled else 0.36)
	glow.light_color = Color("#72e9dc").lerp(Color("#ffe2a4"), hit * 0.38)
	var sweep := 1.55 if event == "capture_queen" else 0.88
	var angle := -0.65 + phase(p, 0.20, 0.43) * 0.35 + travel * sweep - phase(p, 0.76, 0.99) * (0.35 + sweep)
	var radius := 6.2 - pulse(p, 0.29, contact_time, 0.90) * 1.25
	cam_at(Vector3(sin(angle) * radius, 2.0 + cos(p * TAU) * 0.65, cos(angle) * radius), Vector3(0, 1.0 + appear * 0.1, 0), 46.0 - hit * 4.0)
