extends "res://cinematics/world_base.gd"
## Wurzelgewölbe. All coordinates are local to the clearing.

const Batch = preload("res://cinematics/world_material_tools.gd")
const RoomReveal := preload("res://cinematics/world_sff_reveal.gd")
var room_reveal: RoomReveal

var clearing: Node3D
var actor: Node3D
var other: Node3D
var partner: Node3D
var mote_batch: MultiMesh
var fronds: Array[Node3D] = []
var fragments: Array[Node3D] = []
var shoots: Array[Node3D] = []
var root_springs: Array[Node3D] = []
var action_roots: Array = []
var root_leaves: Array = []
var ray_light: OmniLight3D
var vine_crowns: Array[Node3D] = []
var _twig_mesh: CylinderMesh
var _leaf_mesh: SphereMesh
var _stipule_mesh: ArrayMesh
var bark: Material
var heart: Material
var moss: Material
var leaf: Material
var bloom: Material
var spore: Material
var bough_batches: Dictionary = {}
var collecting_boughs := false
var canopy_buds: Array[Node3D] = []
var canopy_valves: Array[Array] = []
var canopy_seeds: Array[Node3D] = []
var shoot_base: Node3D
var shoot_joints: Array[Node3D] = []
var shoot_tip: Node3D
var flower_hinges: Array[Node3D] = []
var flower_seeds: Array[Node3D] = []
var _woodland_shader: Shader

const WOODLAND_SHADER_CODE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform vec4 low : source_color;
uniform vec4 high : source_color;
uniform bool bark_mode;
varying vec3 world_p;
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i), hash21(i+vec2(1,0)), f.x),
		mix(hash21(i+vec2(0,1)), hash21(i+vec2(1,1)), f.x), f.y);
}
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = bark_mode ? vec2(world_p.x + world_p.z * 0.73, world_p.y * 0.19) : world_p.xz;
	float broad = noise21(q * 1.7);
	float grain = noise21(q * (bark_mode ? 17.0 : 28.0));
	float medium = noise21(q * 6.0 + broad * 1.8);
	float value = clamp(broad * 0.57 + medium * 0.28 + grain * 0.15, 0.0, 1.0);
	ALBEDO = mix(low.rgb, high.rgb, value);
	ROUGHNESS = 0.76 + grain * 0.21;
	float height = medium * 0.65 + grain * 0.35;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 rx = cross(dy, NORMAL);
	vec3 ry = cross(NORMAL, dx);
	float determinant = dot(dx, rx);
	vec3 gradient = sign(determinant) * (dFdx(height)*rx + dFdy(height)*ry);
	NORMAL = normalize(abs(determinant)*NORMAL - gradient*(bark_mode ? 0.022 : 0.013));
}
"""

func woodland_surface(low: Color, high: Color, is_bark: bool) -> ShaderMaterial:
	# Share the program within this room. Colours and bark mode remain per material.
	if _woodland_shader == null:
		_woodland_shader = Shader.new()
		_woodland_shader.code = WOODLAND_SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = _woodland_shader
	material.set_shader_parameter("low", low)
	material.set_shader_parameter("high", high)
	material.set_shader_parameter("bark_mode", is_bark)
	return material

func add_litter(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Thousands of fallen leaves share three instance batches.
	for tone in range(3):
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _leaf_mesh
		instances.instance_count = 440
		for i in range(instances.instance_count):
			var a := rng.randf_range(0, TAU)
			var r := sqrt(rng.randf()) * 14.5
			var t := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled_local(Vector3(
				rng.randf_range(0.055, 0.15), 0.014, rng.randf_range(0.035, 0.085)))
			instances.set_instance_transform(i, Transform3D(t, Vector3(cos(a)*r, 0.035, sin(a)*r)))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = instances
		batch.material_override = [leaf, heart, moss][tone]
		parent.add_child(batch)

func branch(parent: Node3D, a: Vector3, b: Vector3, radius: float, surface: Material) -> void:
	var d := b - a
	if d.length_squared() < 0.00001:
		return
	var piece := mesh(parent, _twig_mesh, (a + b) * 0.5, surface)
	piece.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(radius, d.length(), radius))

func curved_root(parent: Node3D, a: Vector3, bend: Vector3, tip: Vector3, width: float, surface: Material) -> void:
	var previous := a
	for step in range(4):
		var t := float(step + 1) / 4.0
		var next := a * (1.0-t)*(1.0-t) + bend * (2.0*(1.0-t)*t) + tip * t*t
		branch(parent, previous, next, width * (1.0 - t * 0.76), surface)
		previous = next

func leaf_blade(parent: Node3D, at: Vector3, size: Vector3, surface: Material, tilt: float) -> void:
	var blade := mesh(parent, _leaf_mesh, at, surface)
	blade.scale = size
	blade.rotation.z = tilt

func _build_scene() -> void:
	set_atmosphere(Color("#17221a"), Color("#c2c1a0"), 0.48, 0.015)
	var daylight := sun(Vector3(-0.45, -1.0, -0.3), Color("#e6f4bd"), 0.86)
	daylight.shadow_enabled = lights_enabled
	daylight.directional_shadow_max_distance = 22.0
	_twig_mesh = CylinderMesh.new()
	_twig_mesh.top_radius = 0.64
	_twig_mesh.bottom_radius = 1.0
	_twig_mesh.height = 1.0
	_twig_mesh.radial_segments = 8
	_twig_mesh.rings = 1
	_leaf_mesh = SphereMesh.new()
	_leaf_mesh.radius = 1.0
	_leaf_mesh.height = 2.0
	_leaf_mesh.radial_segments = 8
	_leaf_mesh.rings = 4
	bark = woodland_surface(Color("#241711"), Color("#775335"), true)
	heart = woodland_surface(Color("#50321f"), Color("#946338"), true)
	moss = woodland_surface(Color("#17231a"), Color("#475338"), false)
	leaf = mat(Color("#61733e"), 0.0, 0.81)
	bloom = mat(Color("#b2775f"), 0.02, 0.64, 0.05)
	spore = mat(Color("#738c55"), 0.0, 0.63, 0.08)
	for surface in [leaf, bloom, spore]:
		(surface as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	clearing = group(self)
	cylinder(clearing, 18.0, 18.5, 0.9, Vector3(0, -0.49, 0), bark, 48)
	cylinder(clearing, 17.9, 17.9, 0.12, Vector3(0, -0.04, 0), moss, 48)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41091
	add_litter(clearing, rng)
	# Leaning trunks and roots form a high, irregular vault around the clearing.
	collecting_boughs = true
	for i in range(19):
		var angle := TAU * float(i) / 19.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var tangent := Vector3(-sin(angle), 0, cos(angle))
		var root := radial * rng.randf_range(12.5, 16.5)
		var knee := root + tangent * rng.randf_range(-1.5, 1.5) + Vector3.UP * 4.0
		var crown := radial * rng.randf_range(8.0, 11.0) + tangent * rng.randf_range(-2.0, 2.0) + Vector3.UP * rng.randf_range(10.0, 15.0)
		carved_bough(clearing, root, knee + tangent * 1.5, crown, rng.randf_range(1.35, 2.1), 0.56, bark)
		carved_bough(clearing, knee, crown + tangent, crown - radial * 3.5 + Vector3.UP * 2.0, 0.62, 0.12, bark)
		carved_bough(clearing, knee + Vector3.UP, crown - tangent * 1.8, crown - tangent * 3.0, 0.42, 0.08, bark)
		leaf_blade(clearing, crown, Vector3(3.1, 1.7, 3.3), moss, 0.0)
		for j in range(rng.randi_range(2, 4)):
			var end := root - radial * rng.randf_range(2.0, 6.0) + tangent * rng.randf_range(-3.0, 3.0)
			end.y = 0.05
			var bend := root.lerp(end, 0.5) + tangent * rng.randf_range(-1.0, 1.0) + Vector3.UP * rng.randf_range(0.15, 0.65)
			carved_bough(clearing, root + Vector3.UP * 0.9, bend, end, 0.42, 0.045, bark)
			carved_bough(clearing, bend, end + tangent * 0.8, end + tangent * 1.4, 0.16, 0.018, bark)
		for j in range(2):
			var top := crown + tangent * (float(j) - 0.5) * 2.2
			var tip := top - Vector3.UP * rng.randf_range(3.2, 6.8) - radial * 0.4
			carved_bough(clearing, top, top.lerp(tip, 0.5) + tangent * 0.8, tip, 0.1, 0.025, moss)
	collecting_boughs = false
	for surface: Material in bough_batches:
		var builder: SurfaceTool = bough_batches[surface]
		builder.generate_normals()
		mesh(clearing, builder.commit(), Vector3.ZERO, surface)
	bough_batches.clear()
	# Fern fans and clusters of shelf mushrooms.
	var mushroom_group := group(self)
	for i in range(32):
		var a := TAU * float(i) / 32.0
		var r := rng.randf_range(7.5, 12.5)
		var patch := group(mushroom_group if i % 3 == 0 else self, Vector3(cos(a) * r, 0.03, sin(a) * r))
		patch.rotation.y = a
		if i % 3 == 0:
			for j in range(3):
				var at := Vector3(float(j - 1) * 0.38, 0.0, rng.randf_range(-0.3, 0.3))
				var h := rng.randf_range(0.35, 0.85)
				branch(patch, at, at + Vector3.UP * h, 0.095, heart)
				leaf_blade(patch, at + Vector3.UP * h, Vector3(0.37, 0.13, 0.37), bloom, 0.0)
		else:
			fronds.append(patch)
			for j in range(5):
				var tilt := float(j - 2) * 0.32
				leaf_blade(patch, Vector3(sin(tilt) * 0.45, cos(tilt) * 0.42, 0), Vector3(0.11, 0.59, 0.14), leaf, -tilt)
			# The fan rotates as a unit, so its five leaves can share a draw.
			Batch.batch_static(patch)
			for part: MeshInstance3D in patch.get_children():
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lights_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Mushrooms never move. Bake them across patches, retaining their shadows.
	Batch.batch_static(mushroom_group)
	for part: MeshInstance3D in mushroom_group.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lights_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mote_shape := SphereMesh.new()
	mote_shape.radius = 0.07
	mote_shape.height = 0.14
	mote_shape.radial_segments = 16
	mote_shape.rings = 8
	mote_batch = MultiMesh.new()
	mote_batch.transform_format = MultiMesh.TRANSFORM_3D
	mote_batch.mesh = mote_shape
	mote_batch.instance_count = 44
	# All animated motes stay inside this bound; avoid recalculating it per frame.
	mote_batch.custom_aabb = AABB(Vector3(-4.1, 0, -4.1), Vector3(8.2, 4.9, 8.2))
	var mote_instances := MultiMeshInstance3D.new()
	mote_instances.multimesh = mote_batch
	mote_instances.material_override = spore
	mote_instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mote_instances)
	batch_static(clearing)
	actor = guardian(attacker, white)
	var captured_kind := victim if not victim.is_empty() else ("R" if event == "capture_rook" else "Q")
	other = guardian("K" if event == "mate" else captured_kind, not white)
	partner = guardian("R", white) if event == "castle" else guardian(promotion if not promotion.is_empty() else "Q", white)
	ray_light = point(self, Vector3(0, 5, 0), Color("#e8f4a0"), 2.0, 12.0)
	_build_canopy_buds()
	for i in range(24):
		var fragment := group(self)
		leaf_blade(fragment, Vector3.ZERO, Vector3(0.075, 0.16, 0.035), leaf if i % 2 else bloom, 0.0)
		fragments.append(fragment)
	for i in range(9):
		var a := float(i) * 2.39996 + rng.randf_range(-0.2, 0.2)
		var radius := rng.randf_range(2.3, 4.6)
		var shoot := group(self, Vector3(cos(a) * radius, 0.02, sin(a) * radius))
		shoot.rotation.y = -a
		branch(shoot, Vector3.ZERO, Vector3(0.16, 0.59, 0), 0.06, heart)
		leaf_blade(shoot, Vector3(0.2, 0.57, 0), Vector3(0.12, 0.25, 0.1), leaf, -0.5)
		shoots.append(shoot)
	# Hinged root arches rise from the perimeter of the clearing. Each arch is
	# one static batch, with a different fork and a moss-lined growing tip.
	for i in range(6):
		var side := -1.0 if i < 3 else 1.0
		var rank := float(i % 3)
		var root := group(self, Vector3(side * (5.0 + rank * 0.6), 0.025, -2.0 - rank * 1.6))
		root.set_meta("side", side)
		root_springs.append(root)
		var tip := Vector3(-side * (1.3 + rank * 0.23), 0.26 + rank * 0.12, -0.5)
		var elbow := Vector3(-side * 0.45, 1.15 + rank * 0.24, -0.10)
		carved_bough(root, Vector3.ZERO, elbow, tip, 0.24, 0.045, bark)
		carved_bough(root, elbow * 0.52, elbow + Vector3(0, 0.05, 0.32),
			tip + Vector3(side * 0.35, 0.16, 0.52), 0.095, 0.018, heart)
		leaf_blade(root, tip + Vector3.UP * 0.06, Vector3(0.10, 0.25, 0.10), leaf, side * 0.65)
		batch_static(root)
	for guardian_root in [actor, other, partner]:
		_vine_collar(guardian_root)
		for part in guardian_root.find_children("*", "MeshInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lights_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_action_roots()
	_build_striking_flower()
	register_identity(actor, attacker, white)
	if event == "castle":
		register_identity(partner, "R", white)
	elif event == "promotion":
		register_identity(partner, promotion if not promotion.is_empty() else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		register_identity(other, "K" if event == "mate" else captured_kind, not white)
	room_reveal = RoomReveal.new()
	add_child(room_reveal)
	room_reveal.configure("forest", event, int(data.get("film_variant", 0)), [bark, heart, moss, leaf, bloom, spore], lights_enabled)

## A living tendril unfolds from the guardian and carries a hinged flower.
## The stem bends at its nodes; petals open only when it reaches the target.
func _build_striking_flower() -> void:
	shoot_base = group(actor, Vector3(0.13, 0.94, 0.08))
	var parent := shoot_base
	for i in 3:
		var joint := group(parent, Vector3.ZERO if i == 0 else Vector3(0.48, 0.04, 0))
		shoot_joints.append(joint)
		carved_bough(joint, Vector3.ZERO, Vector3(0.22, 0.09, 0.03),
			Vector3(0.48, 0.04, 0), 0.10 - float(i) * 0.022, 0.065 - float(i) * 0.018, heart)
		leaf_blade(joint, Vector3(0.22, 0.13, 0.04), Vector3(0.09, 0.20, 0.05), leaf, 0.5)
		Batch.batch_static(joint)
		parent = joint
	shoot_tip = group(parent, Vector3(0.48, 0.04, 0))
	shoot_tip.rotation.z = -PI * 0.5
	sphere(shoot_tip, 0.15, Vector3(0, 0.07, 0), spore)
	for i in 6:
		var radial := group(shoot_tip)
		radial.rotation.y = TAU * float(i) / 6.0
		var hinge := group(radial, Vector3(0, 0.01, 0.075))
		flower_hinges.append(hinge)
		folded_blade(hinge, 0.41, 0.12, bloom if i % 2 else leaf, heart)
		Batch.batch_static(hinge)
		var seed := group(radial)
		flower_seeds.append(seed)
		sphere(seed, 0.037, Vector3.ZERO, spore)

func _sample_striking_flower(p: float) -> void:
	var hit := contact_beat(event, "forest")
	var growth := phase(p, 0.17, 0.40) * (1.0 - phase(p, 0.76, 0.96))
	var coil := pulse(p, 0.22, 0.39, hit)
	var open := phase(p, hit - 0.015, hit + 0.075) * (1.0 - phase(p, 0.74, 0.93))
	shoot_base.visible = growth > 0.001
	shoot_base.scale = Vector3.ONE * maxf(0.001, growth)
	var direction := 1.0
	var sweep := 0.35
	var rise := 0.65
	match attacker:
		"N":
			direction = -1.0
			sweep = 0.46
			rise = 1.18
		"B":
			sweep = 0.85
			rise = 0.56
		"Q":
			direction = -1.0
			sweep = 1.15
			rise = 0.82
		"R":
			sweep = 0.08
			rise = 0.28
	shoot_base.rotation = Vector3(0, direction * coil * sweep, rise * coil - open * 0.18)
	for i in shoot_joints.size():
		var curl := coil * (0.65 - float(i) * 0.16)
		shoot_joints[i].rotation = Vector3(0, direction * curl, -curl * 0.55 + open * 0.06)
	for i in flower_hinges.size():
		flower_hinges[i].rotation.x = 0.08 + open * (1.12 + 0.09 * sin(float(i) * 2.0))
		var seed := flower_seeds[i]
		seed.visible = open > 0.001
		seed.position = Vector3(0, 0.13 + open * 0.32, 0.09 + open * 0.26)
		seed.scale = Vector3.ONE * maxf(0.001, open)

## Twining rootlets form a movable collar around each carved heartwood core.
func _vine_collar(root: Node3D) -> void:
	var collar := group(root, Vector3(0, 0.26, 0))
	vine_crowns.append(collar)
	var previous := Vector3(0.30, 0, 0)
	for i in range(1, 13):
		var t := float(i) / 12.0
		var a := t * TAU * 1.15
		var next := Vector3(cos(a) * (0.30 - t * 0.08), t * 0.67, sin(a) * (0.30 - t * 0.08))
		branch(collar, previous, next, 0.034 - t * 0.012, heart)
		if i % 4 == 0:
			var leaf_tip := group(collar, next)
			leaf_tip.rotation.y = -a
			leaf_tip.rotation.z = -0.65
			leaf_blade(leaf_tip, Vector3(0.05, 0.10, 0), Vector3(0.08, 0.19, 0.06), leaf, 0)
		previous = next
	batch_static(collar)

## Swept, tapered wood follows a quadratic curve. The rings share normals.
func carved_bough(parent: Node3D, a: Vector3, bend: Vector3, tip: Vector3, base: float, end: float, surface: Material) -> void:
	var st: SurfaceTool
	if collecting_boughs and bough_batches.has(surface):
		st = bough_batches[surface]
	else:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		if collecting_boughs:
			bough_batches[surface] = st
	var rings: Array[PackedVector3Array] = []
	for n in range(9):
		var t := float(n) / 8.0
		var center := a * (1.0-t)*(1.0-t) + bend * (2.0*(1.0-t)*t) + tip * t*t
		var tangent := ((bend-a)*(1.0-t) + (tip-bend)*t).normalized()
		var side := tangent.cross(Vector3.FORWARD).normalized()
		if side.length_squared() < 0.1:
			side = tangent.cross(Vector3.RIGHT).normalized()
		var up := tangent.cross(side).normalized()
		var radius := lerpf(base, end, t)
		var ring_points := PackedVector3Array()
		for j in range(8):
			var angle := TAU * float(j) / 8.0
			var fluting := 1.0 + 0.14 * cos(angle * 3.0 + t * 1.5)
			ring_points.append(center + (side * cos(angle) + up * sin(angle)) * radius * fluting)
		rings.append(ring_points)
	for n in range(8):
		for j in range(8):
			var k := (j + 1) % 8
			for v in [rings[n][j], rings[n][k], rings[n+1][j], rings[n][k], rings[n+1][k], rings[n+1][j]]:
				st.add_vertex(v)
	if not collecting_boughs:
		st.generate_normals()
		mesh(parent, st.commit(), Vector3.ZERO, surface)

## A folded blade with a raised midrib and serrated edges.
func folded_blade(parent: Node3D, length: float, width: float, surface: Material, vein: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for n in range(9):
		var t := float(n) / 8.0
		var w := sin(t * PI) * width * (1.0 if n % 2 else 0.78)
		var z := sin(t * PI * 0.75) * length * 0.24
		rows.append(PackedVector3Array([
			Vector3(-w, t*length, z), Vector3(0, t*length, z+width*0.36*sin(t*PI)),
			Vector3(w, t*length, z)]))
	for n in range(8):
		for j in range(2):
			for v in [rows[n][j], rows[n+1][j], rows[n][j+1], rows[n][j+1], rows[n+1][j], rows[n+1][j+1]]:
				st.add_vertex(v)
	st.generate_normals()
	mesh(parent, st.commit(), Vector3.ZERO, surface)
	carved_bough(parent, Vector3.ZERO, Vector3(0, length*0.52, length*0.2), Vector3(0, length, length*0.16), 0.025, 0.003, vein)
	var ribs := SurfaceTool.new()
	ribs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in range(1, 6):
		for side in [0, 2]:
			var start := rows[n][1] + Vector3(0, 0, 0.008)
			var finish := rows[n+2][side].lerp(rows[n+2][1], 0.12) + Vector3(0, 0, 0.008)
			var mid := start.lerp(finish, 0.55) + Vector3(0, length*0.016, 0.004)
			var delta := Vector3(0, length*0.009, 0)
			for v in [start-delta, mid-delta*0.6, start+delta, start+delta, mid-delta*0.6, mid+delta*0.6,
				mid-delta*0.6, finish, mid+delta*0.6]:
				ribs.add_vertex(v)
	ribs.generate_normals()
	mesh(parent, ribs.commit(), Vector3.ZERO, vein)

## Shared folded leaflets protect the buds. Their midrib is a raised edge.
func _stipule(parent: Node3D, at: Vector3, tilt: float, surface: Material) -> void:
	if _stipule_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array[PackedVector3Array] = []
		for i in range(6):
			var t := float(i) / 5.0
			var w := sin(t * PI) * (0.78 if i % 2 == 0 else 1.0)
			rows.append(PackedVector3Array([Vector3(-w, t, t*t),
				Vector3(0, t, t*t + w * 0.22), Vector3(w, t, t*t)]))
		for i in range(5):
			for j in range(2):
				for v in [rows[i][j], rows[i+1][j], rows[i][j+1], rows[i][j+1], rows[i+1][j], rows[i+1][j+1]]:
					st.add_vertex(v)
		st.generate_normals()
		_stipule_mesh = st.commit()
	var leaf_part := mesh(parent, _stipule_mesh, at, surface)
	leaf_part.scale = Vector3(0.055, 0.27, 0.065)
	leaf_part.rotation.z = tilt

func guardian(kind: String, pale: bool) -> Node3D:
	var g := group(self)
	var trunk := group(g)
	var wood := heart if pale else bark
	var accent := leaf if pale else moss
	var petal := bloom if pale else spore
	# Buttress roots join two twisting stems.
	for i in range(5):
		var angle := float(i) * 2.39996
		var tip := Vector3(cos(angle)*0.86, 0.025, sin(angle)*0.86)
		var bend := Vector3(cos(angle+0.5)*0.48, 0.22, sin(angle+0.5)*0.48)
		carved_bough(trunk, Vector3(0, 0.78, 0), bend, tip, 0.19, 0.025, wood)
	carved_bough(trunk, Vector3(0, 0.12, 0), Vector3(-0.3, 0.85, 0.07), Vector3(0.08, 1.48, 0), 0.29, 0.12, wood)
	carved_bough(trunk, Vector3(-0.1, 0.2, 0.1), Vector3(0.22, 0.75, -0.12), Vector3(0.05, 1.48, 0), 0.13, 0.04, wood)
	# Raised vines wind around the heartwood and climb into the crown.
	for i in range(3):
		var a := TAU * float(i) / 3.0
		carved_bough(trunk, Vector3(cos(a)*0.22, 0.23, sin(a)*0.22),
			Vector3(cos(a+0.9)*0.34, 0.84, sin(a+0.9)*0.34),
			Vector3(cos(a+1.9)*0.14, 1.41, sin(a+1.9)*0.14), 0.045, 0.013, accent)
	if kind == "N":
		carved_bough(trunk, Vector3(0,1.12,0), Vector3(0.03,1.67,0), Vector3(0.47,1.64,0),
			0.19, 0.11, wood)
		carved_bough(trunk, Vector3(0.34,1.65,0), Vector3(0.62,1.65,0), Vector3(0.72,1.49,0),
			0.12, 0.035, wood)
		for z in [-0.13, 0.13]:
			sphere(trunk, 0.05, Vector3(0.31,1.64,z), petal)
			carved_bough(trunk, Vector3(0.02,1.55,z), Vector3(-0.25,1.88,z*2.0), Vector3(-0.2,2.18,z*2.8),
				0.07, 0.006, wood)
			carved_bough(trunk, Vector3(-0.16,1.82,z*1.6), Vector3(-0.36,1.91,z*2.0), Vector3(-0.46,2.06,z*2.3),
				0.045, 0.005, wood)
	Batch.batch_static(trunk)
	var buds: Array[Node3D] = []
	var count := 3 if kind == "P" or kind == "B" else 6
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var bud := group(g, Vector3(0.06, 1.31, 0))
		bud.rotation.y = angle
		match kind:
			"N":
				carved_bough(bud, Vector3.ZERO, Vector3(0.25, 0.53, 0), Vector3(0.5, 0.66, 0), 0.11, 0.018, wood)
				carved_bough(bud, Vector3(0.2, 0.4, 0), Vector3(0.05, 0.7, 0), Vector3(0.12, 0.94, 0), 0.055, 0.005, wood)
			"R":
				carved_bough(bud, Vector3.ZERO, Vector3(0.32, 0.14, 0), Vector3(0.43, 0.42, 0), 0.11, 0.06, wood)
				var tip := group(bud, Vector3(0.43, 0.29, 0))
				tip.rotation.z = -0.35
				folded_blade(tip, 0.42, 0.13, accent, petal)
			"K":
				carved_bough(bud, Vector3.ZERO, Vector3(0.46, 0.26, 0), Vector3(0.32, 0.84, 0), 0.11, 0.012, wood)
				var tip := group(bud, Vector3(0.32, 0.63, 0))
				tip.rotation.z = -0.3
				folded_blade(tip, 0.38, 0.11, petal, accent)
			"B":
				var blade := group(bud, Vector3(0.05, 0.0, 0))
				blade.rotation.z = -0.18
				folded_blade(blade, 0.88, 0.23, accent, petal)
			"Q":
				var blade := group(bud, Vector3(0.07, 0.0, 0))
				blade.rotation.z = -0.72
				folded_blade(blade, 0.78, 0.23, petal, wood)
			_:
				var blade := group(bud, Vector3(0.05, 0.0, 0))
				blade.rotation.z = -0.42
				folded_blade(blade, 0.58, 0.17, accent, petal)
		# Paired, serrated stipules branch off each crown bud. These are
		# collected with the bud's existing static batches.
		for side in [-1.0, 1.0]:
			var base := Vector3(0.10, 0.19 + float(i % 2) * 0.035, side * 0.055)
			branch(bud, Vector3(0.03, 0.07, 0), base, 0.024, wood)
			_stipule(bud, base, side * 0.72, accent)
		bud.set_meta("azimuth", angle)
		Batch.batch_static(bud)
		buds.append(bud)
	g.set_meta("buds", buds)
	g.set_meta("kind", kind)
	return g
func unfold(g: Node3D, amount: float) -> void:
	var buds: Array[Node3D] = g.get_meta("buds")
	var kind := String(g.get_meta("kind"))
	for i in buds.size():
		var bud := buds[i]
		var lag := float(i % 3) * 0.065
		var unfurl := smoothstep(lag, 1.0, amount)
		bud.rotation = Vector3(0, float(bud.get_meta("azimuth")), 0)
		bud.scale = Vector3.ONE * (0.32 + unfurl * 0.68)
		bud.rotate_object_local(Vector3.FORWARD, (1.0 - unfurl) * 0.78)
		bud.rotate_object_local(Vector3.UP, sin(unfurl * PI) * (0.26 if kind == "Q" else 0.12))

## Each root is a three-joint chain. New growth starts at the soil and travels
## to the tip; the leaf hinges are separate from the batched wooden segments.
func _build_action_roots() -> void:
	for i in 6:
		var a := TAU * float(i) / 6.0
		var center := Vector3.ZERO
		if event.begins_with("capture") or event == "mate":
			center.x = 1.15
		var radial := Vector3(cos(a), 0, sin(a))
		var start := center + radial * 2.15
		var direction := (-radial + Vector3(-radial.z, 0, radial.x) * 0.52).normalized()
		if event == "castle":
			start = Vector3(-2.2 + float(i % 3) * 0.45, 0, -1.35 if i < 3 else 1.35)
			direction = Vector3(1, 0, 0.12 if i < 3 else -0.12).normalized()
		elif event == "capture_rook":
			start = Vector3(-0.2 + float(i % 3) * 0.55, 0, -1.75 if i < 3 else 1.75)
			direction = Vector3(0.24, 0, 1 if i < 3 else -1).normalized()
		var anchor := group(self, start)
		anchor.rotation.y = atan2(-direction.z, direction.x)
		var joints: Array[Node3D] = []
		var leaves: Array[Node3D] = []
		var parent := anchor
		for j in 3:
			var joint := group(parent, Vector3.ZERO if j == 0 else Vector3(0.55, 0.13, 0))
			joints.append(joint)
			carved_bough(joint, Vector3.ZERO, Vector3(0.26, 0.03, 0.05), Vector3(0.55, 0.13, 0),
				0.115 - j * 0.022, 0.09 - j * 0.022, heart if j else bark)
			carved_bough(joint, Vector3(0.22, 0.04, 0), Vector3(0.34, 0.14, 0.13),
				Vector3(0.48, 0.21, 0.22), 0.046, 0.012, bark)
			Batch.batch_static(joint)
			var leaf_hinge := group(joint, Vector3(0.46, 0.20, 0.20))
			leaf_blade(leaf_hinge, Vector3(0, 0.12, 0), Vector3(0.10, 0.23, 0.08), leaf, -0.35)
			Batch.batch_static(leaf_hinge)
			leaves.append(leaf_hinge)
			parent = joint
		action_roots.append(joints)
		root_leaves.append(leaves)

func _sample_action_roots(p: float) -> void:
	for i in action_roots.size():
		var joints: Array[Node3D] = action_roots[i]
		var leaves: Array[Node3D] = root_leaves[i]
		var start := 0.20
		var stagger := 0.019
		match event:
			"capture_rook":
				start = 0.36
				stagger = 0.013
			"capture_queen":
				start = 0.31
				stagger = 0.025
			"castle":
				start = 0.18
				stagger = 0.012
			"promotion":
				start = 0.20
				stagger = 0.018
			_:
				start = 0.37
				stagger = 0.018
		for j in joints.size():
			var onset := start + float(i) * stagger + float(j) * 0.050
			var growth := phase(p, onset, onset + 0.14) * (1.0 - phase(p, 0.75 + float(2 - j) * 0.035, 0.98))
			joints[j].visible = growth > 0.001
			joints[j].scale = Vector3.ONE * maxf(0.001, growth)
			var curl := sin(growth * PI)
			joints[j].rotation = Vector3(0, curl * (0.55 if i % 2 else -0.55), curl * 0.24)
			leaves[j].rotation = Vector3(0, 0, (1.0 - growth) * (0.9 if i % 2 else -0.9))

## Hanging seed capsules open from their hinges. Their veins and stems remain
## attached as the valves turn, unlike the roots that travel along the floor.
func _build_canopy_buds() -> void:
	for i in 3:
		var side := float(i - 1)
		var base := Vector3(side * 4.4, 2.35 + (0.32 if i == 1 else 0.0), -6.5 - float(i % 2) * 0.8)
		var branch_root := group(self)
		carved_bough(branch_root, base + Vector3(-0.9, 3.2, -0.5),
			base + Vector3(0.35, 1.65, -0.1), base, 0.13, 0.045, bark)
		carved_bough(branch_root, base + Vector3(-0.12, 0.8, 0),
			base + Vector3(-0.48, 1.08, 0.10), base + Vector3(-0.72, 1.35, 0.12), 0.065, 0.018, heart)
		batch_static(branch_root)
		var pod := group(self, base)
		canopy_buds.append(pod)
		var valves: Array[Node3D] = []
		for j in 5:
			var radial := group(pod)
			radial.rotation.y = TAU * float(j) / 5.0 + float(i) * 0.47
			var hinge := group(radial, Vector3(0, 0.04, 0.10))
			valves.append(hinge)
			folded_blade(hinge, 0.91 + float(i % 2) * 0.12, 0.22, bloom if j % 2 else leaf, heart)
			batch_static(hinge)
		canopy_valves.append(valves)
		var seed := group(pod, Vector3(0, 0.42, 0))
		canopy_seeds.append(seed)
		var kernel := sphere(seed, 0.14, Vector3.ZERO, spore)
		kernel.scale = Vector3(0.72, 1.65, 0.72)
		var rim := ring(seed, 0.135, 0.018, Vector3(0, 0.02, 0), heart)
		rim.rotation.z = 0.25

func _sample_canopy_buds(p: float) -> void:
	var hit := contact_beat(event, "forest")
	for i in canopy_buds.size():
		var order := float(i)
		match event:
			"castle":
				order = absf(float(i - 1)) * 0.8
			"promotion":
				order = 0.5 if i != 1 else 0.0
			"capture_rook":
				order = float(2 - i) * 0.50
			"capture_queen":
				order = float(i) * 0.65
			_:
				order = float(i) * 0.40
		var onset := 0.20 + order * 0.07 if event in ["castle", "promotion"] else hit - 0.09 + order * 0.025
		var opening := phase(p, onset, onset + (0.20 if event == "promotion" else 0.12))
		opening *= 1.0 - phase(p, 0.76 + order * 0.025, 0.98)
		var valves: Array = canopy_valves[i]
		for j in valves.size():
			var hinge := valves[j] as Node3D
			var petal := opening * (0.91 + 0.07 * sin(float(j) * 2.1))
			hinge.rotation.x = 0.12 + petal * 1.12
		canopy_seeds[i].position.y = 0.42 + opening * (0.23 + 0.06 * sin(p * TAU * 2.0 + float(i)))
		canopy_seeds[i].rotation.y = opening * (p - onset) * TAU * 0.8
		canopy_buds[i].rotation.z = sin(p * TAU * 1.5 + float(i)) * opening * 0.045

func _sample_scene(p: float) -> void:
	if is_instance_valid(room_reveal):
		room_reveal.sample(p, contact_beat(event, "forest"), _target_landmark)
	_sample_striking_flower(p)
	_sample_canopy_buds(p)
	_sample_action_roots(p)
	var rise := phase(p, 0.0, 0.12)
	var hit_time := 0.60 if event == "capture_queen" else (0.54 if event == "capture_rook" else 0.64)
	var wind := pulse(p, 0.25, 0.39, 0.46)
	var drive := phase(p, 0.43, hit_time)
	var impact := pulse(p, hit_time - 0.018, hit_time + 0.025, 0.86)
	var recoil := sin(phase(p, hit_time, 0.84) * PI) * (1.0 - phase(p, 0.74, 0.88))
	var opened := phase(p, 0.24, 0.44) * (1.0 - phase(p, 0.73, 0.91))
	for i in root_springs.size():
		var side := float(root_springs[i].get_meta("side"))
		var lag := float(i % 3) * 0.04
		var growth := phase(p, 0.09 + lag, 0.36 + lag) * (1.0 - phase(p, 0.76, 0.98))
		root_springs[i].visible = growth > 0.001
		root_springs[i].scale = Vector3.ONE * maxf(0.001, growth)
		root_springs[i].rotation.z = side * (growth * 0.14 - impact * 0.09)
	unfold(actor, opened)
	unfold(other, 1.0 - impact * 0.65)
	unfold(partner, opened)
	actor.visible = true
	other.visible = (event.begins_with("capture") and p < 0.84) or event == "mate"
	partner.visible = event == "castle" or event == "promotion"
	if event == "promotion":
		# Transfer the silhouette at the bud's opening, while the two forms
		# occupy the same position. The chosen piece remains full-sized.
		actor.visible = p < 0.60
		partner.visible = p >= 0.60
	actor.rotation = Vector3.ZERO
	other.rotation = Vector3.ZERO
	partner.rotation = Vector3.ZERO
	actor.scale = Vector3.ONE
	other.scale = Vector3.ONE
	partner.scale = Vector3.ONE
	match event:
		"castle":
			var king_t := phase(p, 0.39, 0.61)
			var rook_t := pow(phase(p, 0.46, 0.69), 1.3)
			actor.position = Vector3(lerpf(-2.0, 0.1, king_t), 0.08 + sin(king_t * PI) * 0.35,
				0.25 + sin(king_t * PI) * 0.38)
			partner.position = Vector3(lerpf(2.6, -1.15, rook_t), 0.08 + sin(rook_t * PI) * 0.46,
				-0.6 - sin(rook_t * PI) * 0.45)
			actor.rotation.y = sin(king_t * PI) * 0.32
			partner.rotation.y = -sin(rook_t * PI) * 0.26
		"promotion":
			var bud_t := phase(p, 0.25, 0.62)
			actor.position = Vector3(-0.3 + sin(bud_t * PI) * 0.18, 0.08 + sin(bud_t * PI) * 0.35, 0)
			actor.rotation.y = sin(bud_t * PI) * 0.65
			partner.position = Vector3(0, 0.08 + sin(drive * PI) * 0.35, 0)
			partner.scale = Vector3.ONE
			partner.rotation.y = (1.0 - drive) * -0.7
		"mate":
			var mate_t := pow(drive, 1.45)
			actor.position = Vector3(lerpf(-2.0, 0.42, mate_t), 0.08 + sin(mate_t * PI) * 0.3,
				sin(mate_t * PI) * 0.58)
			actor.rotation.y = sin(mate_t * PI) * 0.55
			actor.scale.y = 1.0 + sin(phase(p, 0.28, 0.74) * PI) * 0.18
			other.position = Vector3(1.40, 0.08, -0.30)
			var bow := phase(p, 0.55, 0.82)
			other.rotation.z = -bow * 0.30
			other.scale = Vector3.ONE * (1.0 - bow * 0.28)
		"capture_rook":
			var root_t := pow(drive, 1.75)
			actor.position = Vector3(lerpf(-2.6, 0.65, root_t), 0.08 + sin(root_t * PI) * 0.14, 0)
			actor.rotation.z = -sin(root_t * PI) * 0.28
			other.position = Vector3(0.85, 0.08, 0)
			var sink := phase(p, hit_time, 0.82)
			other.position.y -= sink * 2.4
			other.rotation.z = -sink * 0.70
		"capture_queen":
			var sweep_t := pow(drive, 1.45)
			actor.position = Vector3(lerpf(-2.6, 0.18, sweep_t), 0.08 + sin(sweep_t * PI) * 0.72,
				sin(sweep_t * PI) * 0.95)
			actor.rotation.y = sin(sweep_t * PI) * 0.8
			actor.rotation.z = -sin(sweep_t * PI) * 0.46
			other.position = Vector3(0.85, 0.08, 0)
			var bend_back := phase(p, hit_time, 0.83)
			other.position += Vector3(0.48 * bend_back, -2.4 * bend_back, 0.22 * bend_back)
			other.rotation.y = bend_back * 2.8
	if event.begins_with("capture") or event == "castle":
		actor.position.x -= wind * 0.28 + recoil * 0.10
		actor.rotation.z += wind * 0.16 - recoil * 0.08
	if event.begins_with("capture") or event == "mate":
		# Follow a curved root through the clearing, with a second, smaller
		# bend as it unwinds. Endpoints remain fixed at the contact pose.
		var arc := sin(drive * PI)
		var bend := sin(drive * TAU) * arc
		match attacker:
			"N":
				actor.position.y += 0.52 * arc
				actor.position.z -= 0.30 * arc + bend * 0.18
			"B":
				actor.position.z += 0.58 * arc + bend * 0.32
				actor.rotation.y += 0.46 * arc - bend * 0.14
			"Q":
				actor.position.z -= 0.46 * arc + bend * 0.30
				actor.rotation.y -= 0.42 * arc + bend * 0.24
			"K":
				actor.rotation.z -= 0.10 * arc
			_:
				actor.rotation.z += 0.08 * arc
	for i in range(vine_crowns.size()):
		vine_crowns[i].rotation.y = opened * (0.32 + float(i) * 0.07) - wind * 0.12
		vine_crowns[i].position.y = 0.26 + opened * 0.08
	for i in range(mote_batch.instance_count):
		var t := float(i) * 2.39996
		var r := 1.1 + float(i % 9) * 0.32
		var spin := t + p * (3.0 if event == "promotion" else 1.6)
		var at := Vector3(cos(spin) * r, 0.2 + fposmod(float(i) * 0.37 + p * (2.3 + impact * 2.0), 4.5), sin(spin) * r)
		var size := (0.65 + 0.35 * sin(t + p * 8.0)) * (1.0 if i % 3 == 0 else 0.045 / 0.07)
		mote_batch.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
	for i in range(fronds.size()):
		fronds[i].rotation.z = sin(float(i) * 1.7 + p * 4.0) * (0.04 + impact * 0.1)
	for i in range(shoots.size()):
		var size := phase(p, 0.18 + float(i % 4) * 0.035, 0.57 + float(i % 4) * 0.035)
		shoots[i].scale = Vector3.ONE * maxf(0.001, size)
	var scattered := phase(p, 0.62, 0.96)
	for i in range(fragments.size()):
		var a := float(i) * 2.39996
		fragments[i].visible = event.begins_with("capture") and p > 0.62
		fragments[i].position = Vector3(0.85 + cos(a) * scattered * 1.35,
			0.8 + sin(scattered * PI) * (0.6 + float(i % 4) * 0.2) - scattered * 0.65,
			sin(a) * scattered * 1.3)
		fragments[i].rotation = Vector3(a * scattered, scattered * 2.0, scattered * 4.0)
		fragments[i].scale = Vector3.ONE * maxf(0.001, sin(scattered * PI))
	if is_instance_valid(ray_light):
		ray_light.position = Vector3(-1.1 + opened * 1.8, 5.0 + wind * 0.4, -0.7)
		ray_light.light_energy = (2.0 + impact * 2.0 + wind * 0.35) * (1.0 if lights_enabled else 0.36)
	var sweep := p * (1.7 if event == "castle" else 2.25 if event == "capture_queen" else 1.15)
	# The queen's longer orbit needs a longer return. Starting the lift during
	# the follow-through avoids a fast whip back to the opening position.
	var return_start := 0.72 if event == "capture_queen" else 0.88
	var orbit := lerpf(sweep, 0.0, phase(p, return_start, 1.0))
	# Turn toward the side of the clearing during contact. Both silhouettes
	# remain separated as the figures cross, before the orbit resumes.
	var contact_view := pulse(p, 0.29, hit_time, 0.86)
	orbit = lerpf(orbit, 0.18, contact_view * 0.86)
	var distance := 6.7 - pulse(p, 0.12, 0.52, 0.91) * 1.5
	cam_at(Vector3(sin(orbit) * distance, 2.45 + cos(p * TAU) * 0.65, cos(orbit) * distance), Vector3(0, 0.95 + rise * 0.15, 0), 43.0 - impact * 3.0)
