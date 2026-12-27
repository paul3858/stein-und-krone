extends Node3D
## Film-space material reactions. All poses are functions of the film clock.
## Two MultiMeshes carry the fragments, with no physics bodies or emitters.

const DURATIONS := {"castle": 12.0, "promotion": 15.0, "capture_rook": 13.0,
	"capture_queen": 16.0, "mate": 19.0}
const Trajectory := preload("res://cinematics/fragment_trajectory.gd")
## Air resistance and settling friction vary with the material. Fluid scenes
## keep their drifting motion longer than rigid stone and metal fragments.
const DRAG := {
	"stone": Vector2(0.35, 3.8), "forest": Vector2(1.05, 2.1),
	"forge": Vector2(0.25, 3.2), "winter": Vector2(0.42, 3.4),
	"clockwork": Vector2(0.30, 2.9), "coral": Vector2(1.40, 1.8),
	"astral": Vector2(0.95, 1.7), "porcelain": Vector2(0.40, 3.3),
	"jade": Vector2(0.32, 3.6), "aurora": Vector2(1.15, 1.9),
}
const EVENT_BIAS := {"capture_queen": 0.24, "capture_rook": 0.16, "mate": 0.28,
	"castle": 0.04, "promotion": 0.0}
const PROFILES := {
	"clockwork": {"body": "gear", "spark": "spark", "wave": "teeth", "base": "#b17c42", "edge": "#ffd98b", "light": "#ffc173", "speed": 2.35, "lift": 1.65, "gravity": 8.8, "bounce": 0.34, "spin": 8.0, "count": 22, "size": 0.18},
	"stone": {"body": "rock", "spark": "chip", "wave": "fault", "base": "#777b78", "edge": "#c5a977", "light": "#ffd39c", "speed": 2.20, "lift": 2.45, "gravity": 10.4, "bounce": 0.22, "spin": 4.0, "count": 26, "size": 0.23},
	"forest": {"body": "leaf", "spark": "seed", "wave": "roots", "base": "#79954b", "edge": "#e0bc69", "light": "#b9e583", "speed": 1.55, "lift": 1.35, "gravity": 3.8, "bounce": 0.12, "spin": 4.8, "count": 24, "size": 0.22},
	"forge": {"body": "slag", "spark": "spark", "wave": "press", "base": "#a65a32", "edge": "#ffe294", "light": "#ffae57", "speed": 3.10, "lift": 2.85, "gravity": 10.0, "bounce": 0.24, "spin": 5.2, "count": 20, "size": 0.19},
	"winter": {"body": "crystal", "spark": "chip", "wave": "frost", "base": "#93c6dc", "edge": "#e3f7ff", "light": "#a6dcff", "speed": 2.55, "lift": 2.05, "gravity": 7.0, "bounce": 0.18, "spin": 5.8, "count": 22, "size": 0.24},
	"coral": {"body": "polyp", "spark": "seed", "wave": "tide", "base": "#d27d85", "edge": "#a9f1d9", "light": "#8ce9df", "speed": 1.28, "lift": 1.00, "gravity": 1.25, "bounce": 0.05, "spin": 2.8, "count": 20, "size": 0.23},
	"astral": {"body": "star", "spark": "spark", "wave": "orbit", "base": "#9686ce", "edge": "#e4d7ff", "light": "#c3aeff", "speed": 1.80, "lift": 2.05, "gravity": 2.0, "bounce": 0.10, "spin": 3.4, "count": 18, "size": 0.22},
	"porcelain": {"body": "ceramic", "spark": "chip", "wave": "scallop", "base": "#bcc8e2", "edge": "#eacb87", "light": "#f8dca9", "speed": 2.10, "lift": 1.75, "gravity": 7.4, "bounce": 0.38, "spin": 7.4, "count": 22, "size": 0.22},
	"jade": {"body": "seal", "spark": "chip", "wave": "octagon", "base": "#69ad87", "edge": "#d5e7a5", "light": "#a7edba", "speed": 2.00, "lift": 1.70, "gravity": 8.0, "bounce": 0.25, "spin": 3.6, "count": 20, "size": 0.21},
	"aurora": {"body": "ribbon", "spark": "spark", "wave": "stream", "base": "#74b4c6", "edge": "#b9f4dc", "light": "#89f4d0", "speed": 1.75, "lift": 1.60, "gravity": 2.4, "bounce": 0.08, "spin": 3.0, "count": 20, "size": 0.25},
}
static var _forms: Dictionary = {}

var skin_id := "stone"
var event := "capture_queen"
var _profile: Dictionary
var _batches: Array[MultiMesh] = []
var _batch_nodes: Array[MultiMeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []
var _waves: Array[MeshInstance3D] = []
var _wave_materials: Array[StandardMaterial3D] = []
var _flashes: Array[MeshInstance3D] = []
var _flash_material: StandardMaterial3D
var _key: OmniLight3D
var _fill: OmniLight3D
var _last_lights := true

## Can be called before or after add_child. The owner configures one instance
## per film. Reconfiguration also releases the old local resources.
func configure(id: String, kind: String) -> void:
	for child: Node in get_children():
		child.free()
	_batches.clear()
	_batch_nodes.clear()
	_materials.clear()
	_waves.clear()
	_wave_materials.clear()
	_flashes.clear()
	skin_id = id if PROFILES.has(id) else "stone"
	event = kind
	_profile = PROFILES[skin_id]
	_last_lights = true
	var base := Color(String(_profile.base))
	var edge := Color(String(_profile.edge))
	for i in range(2):
		var material := StandardMaterial3D.new()
		material.albedo_color = base if i == 0 else edge
		material.roughness = 0.70 if skin_id in ["stone", "forest"] else 0.34
		material.metallic = 0.62 if skin_id in ["clockwork", "forge", "jade"] else 0.10
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.emission_enabled = i == 1
		material.emission = edge
		material.emission_energy_multiplier = 0.32 if skin_id in ["forge", "astral", "aurora"] else 0.12
		_materials.append(material)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _form(String(_profile.body if i == 0 else _profile.spark))
		batch.instance_count = int(_profile.count) if i == 0 else 12
		batch.custom_aabb = AABB(Vector3(-32, -4, -32), Vector3(64, 18, 64))
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_batches.append(batch)
		_batch_nodes.append(node)
	var wave_mesh := _wave(String(_profile.wave))
	for i in range(3):
		var wave := MeshInstance3D.new()
		wave.mesh = wave_mesh
		var wave_material := _materials[1 if i == 0 else 0].duplicate() as StandardMaterial3D
		wave_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wave_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_wave_materials.append(wave_material)
		wave.material_override = wave_material
		wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wave)
		_waves.append(wave)
	_key = _make_light(Color(String(_profile.light)), 5.0)
	_fill = _make_light(edge, 3.2)
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var flash_mesh := _contact_form(skin_id)
	for i in range(2):
		var flash := MeshInstance3D.new()
		flash.mesh = flash_mesh
		flash.material_override = _flash_material
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash.visible = false
		add_child(flash)
		_flashes.append(flash)
	visible = false

func _make_light(tint: Color, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.omni_range = radius
	light.shadow_enabled = false
	light.light_energy = 0.0
	add_child(light)
	return light

## source and target are fixed landmarks in the parent's coordinate space.
## A brief gathering light precedes impact; material motion begins at contact.
func sample_impact(p: float, source: Vector3, target: Vector3, contact: float, lights_enabled: bool,
		view_position: Vector3 = Vector3.INF) -> void:
	if _batches.is_empty():
		return
	var seconds := float(DURATIONS.get(event, 16.0))
	var age := (p - contact) * seconds
	var lead := smoothstep(-1.25, -0.32, age) * (1.0 - smoothstep(-0.25, 0.08, age))
	var after := maxf(age, 0.0)
	visible = age > -1.25 and age < 2.35
	if lights_enabled != _last_lights:
		_last_lights = lights_enabled
		_materials[1].emission_enabled = lights_enabled
		_wave_materials[0].emission_enabled = lights_enabled
	# Sample the hidden nodes too so seeking back across contact restores
	# their transforms. Fragment buffers are still skipped before impact.
	var center := target
	if event == "promotion":
		center = source
	elif event == "castle":
		center = source.lerp(target, 0.5)
	var intensity := 0.72 if event in ["castle", "promotion"] else (1.12 if event == "mate" else 1.0)
	var direction := target - source
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = Vector3.RIGHT
	direction = direction.normalized()
	var side := Vector3(-direction.z, 0.0, direction.x)
	var hit := (1.0 - exp(-maxf(0.0, age) * 70.0)) * exp(-maxf(0.0, age) * 5.5) if age >= 0.0 else 0.0
	var tail := exp(-after * 2.7) * smoothstep(0.0, 0.045, after)
	_key.position = center + Vector3.UP * 0.82
	_fill.position = source + Vector3.UP * 0.9
	# Pale polished surfaces retain their relief in the contact light.
	var exposure := 0.45 if skin_id == "aurora" else (0.60 if skin_id in ["jade", "porcelain", "winter"] else 1.0)
	_key.light_energy = (hit * 4.8 + tail * 0.48) * intensity * exposure if lights_enabled else 0.0
	_fill.light_energy = lead * 0.85 * intensity if lights_enabled else 0.0
	_key.visible = lights_enabled
	_fill.visible = lights_enabled
	# Two intersecting, faceted material shapes give the brief contact a
	# readable silhouette even when the floor is seen from a low angle.
	var flash_amount := smoothstep(0.0, 0.018, after) * (1.0 - smoothstep(0.075, 0.48, after))
	var flash_color := Color(String(_profile.edge)).lerp(Color(String(_profile.light)), 0.45)
	flash_color.a = flash_amount * 0.72
	_flash_material.albedo_color = flash_color
	var normal := side
	if view_position.is_finite() and view_position.distance_squared_to(center) > 0.001:
		normal = (view_position - center).normalized()
	var face := Basis(Quaternion(Vector3.BACK, normal))
	for i in range(_flashes.size()):
		var flash := _flashes[i]
		flash.visible = lights_enabled and flash_amount > 0.001
		# Put the leading face at the contact surface, where the receiving
		# figure cannot hide the entire brief silhouette.
		flash.position = center + Vector3.UP * 0.92 + normal * (0.62 + float(i) * 0.025) - direction * 0.12
		var radius := (0.40 + (1.0 - exp(-after * 8.0)) * 1.03) * intensity
		flash.basis = (face * Basis(Vector3.UP, float(i) * 0.70)).scaled_local(
			Vector3(radius, radius * (0.62 if skin_id in ["stone", "forge"] else 0.90), radius))
	for i in range(_waves.size()):
		var wave := _waves[i]
		var t := clampf((age - float(i) * 0.105) / (0.72 + float(i) * 0.21), 0.0, 1.0)
		wave.visible = t > 0.0 and t < 1.0
		var spread := 0.20 + (1.0 - pow(1.0 - t, 2.0)) * (1.58 + float(i) * 0.27) * intensity
		var fade := 1.0 - smoothstep(0.55, 1.0, t)
		var tint := _wave_materials[i].albedo_color
		tint.a = fade * 0.74
		_wave_materials[i].albedo_color = tint
		wave.position = Vector3(center.x, maxf(0.15, center.y + 0.025) + float(i) * 0.014, center.z)
		wave.rotation.y = float(i) * 0.18 + (t * 0.18 if skin_id in ["coral", "astral", "aurora"] else 0.0)
		wave.scale = Vector3(spread, 1.0, spread)
	for node: MultiMeshInstance3D in _batch_nodes:
		node.visible = age > 0.0
	if age <= 0.0:
		return
	# Fill each GPU buffer once. Flight and settling are evaluated analytically,
	# so seeks never depend on the previous frame.
	for group in range(_batches.size()):
		var batch := _batches[group]
		var buffer := PackedFloat32Array()
		buffer.resize(batch.instance_count * 12)
		for i in range(batch.instance_count):
			var pose := _fragment(i, group, age, center, direction, side, intensity)
			_write_transform(buffer, i * 12, pose)
		batch.buffer = buffer

func _fragment(i: int, group: int, age: float, center: Vector3, direction: Vector3, side: Vector3, intensity: float) -> Transform3D:
	var seed := float(i + group * 71 + 1)
	var a := TAU * _noise(seed * 1.7)
	var radial := direction * cos(a) + side * sin(a)
	var tangent := -direction * sin(a) + side * cos(a)
	var delay := _noise(seed * 2.9) * (0.045 if group == 0 else 0.085)
	var t := maxf(0.0, age - delay)
	var velocity := float(_profile.speed) * (0.52 + _noise(seed * 3.1) * 0.64) * intensity
	var lift := float(_profile.lift) * (0.54 + _noise(seed * 4.7) * 0.75)
	var gravity := float(_profile.gravity)
	var bounce := float(_profile.bounce)
	var drift := radial
	if skin_id == "clockwork":
		# Small tangential component from the released escapement.
		drift = (radial + tangent * 0.28 + direction * 0.12).normalized()
	elif skin_id in ["forest", "coral", "aurora"]:
		drift = (radial + tangent * 0.48).normalized()
	elif skin_id == "forge":
		drift = (radial + direction * 0.30).normalized()
	# Capture, ceremony and promotion release material in different directions.
	# The bias stays small enough to preserve a clear contact center.
	var bias := float(EVENT_BIAS.get(event, 0.0))
	drift = (drift + direction * bias).normalized()
	var drag: Vector2 = DRAG.get(skin_id, DRAG.stone)
	var y := Trajectory.height(t, lift, gravity, bounce)
	var distance := Trajectory.distance(t, lift, gravity, velocity, drag.x, drag.y)
	var curl := 0.0
	if skin_id in ["forest", "coral", "astral", "aurora"]:
		curl = sin(t * (2.4 + _noise(seed) * 1.4) + a) * t * 0.18
	var at := center + drift * (0.16 + distance) + tangent * curl
	at.y = maxf(0.15, center.y + 0.12) + maxf(0.0, y)
	var spin := float(_profile.spin) * (0.45 + _noise(seed * 5.3) * 0.8)
	var turn := Trajectory.spin_time(t, lift, gravity, drag.y) * spin
	var rotation := Basis.from_euler(Vector3(a + turn, a * 0.7 + turn * 0.62, a * 1.3 - turn * 0.4))
	var size := float(_profile.size) * (0.57 + _noise(seed * 6.1) * 0.68)
	if group == 1:
		size *= 0.48
	var fade := smoothstep(0.0, 0.035, age - delay) * (1.0 - smoothstep(1.05, 2.30, t)) if age > delay else 0.0
	var scale := Vector3(size, size, size) * maxf(0.00001, fade)
	return Transform3D(rotation.scaled_local(scale), at)

static func _noise(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.0)

## A broken, solid-edged contact shape. Each material family has its own
## number of rays and outline, with a second plane for depth.
static func _contact_form(id: String) -> Mesh:
	var key := "contact_" + id
	if _forms.has(key):
		return _forms[key]
	var counts := {"stone": 11, "forest": 9, "forge": 14, "winter": 12,
		"clockwork": 16, "coral": 10, "astral": 8, "porcelain": 13, "jade": 8, "aurora": 9}
	var count := int(counts.get(id, 10))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# Mechanical and polished materials break into thin curved segments.
	# The clockwork outline has alternating teeth and missing sections.
	if id in ["clockwork", "jade", "astral", "porcelain"]:
		var segments := 64
		for i in range(segments):
			var sector := i % (16 if id == "clockwork" else 13)
			if sector in [0, 1, 2]:
				continue
			var a := TAU * float(i) / float(segments)
			var b := TAU * float(i + 1) / float(segments)
			var ra := 0.70
			var rb := 0.70
			if id == "clockwork":
				ra += 0.095 if i % 4 in [1, 2] else 0.0
				rb += 0.095 if (i + 1) % 4 in [1, 2] else 0.0
			elif id == "jade":
				ra = 0.68 / maxf(absf(cos(a)), absf(sin(a)))
				rb = 0.68 / maxf(absf(cos(b)), absf(sin(b)))
			else:
				ra += sin(a * (6.0 if id == "astral" else 9.0)) * 0.055
				rb += sin(b * (6.0 if id == "astral" else 9.0)) * 0.055
			var va := Vector3(cos(a), sin(a), 0.0)
			var vb := Vector3(cos(b), sin(b), 0.0)
			var width := 0.046 if id == "clockwork" else 0.035
			var ridge := (va * ra + vb * rb) * 0.5 + Vector3.BACK * 0.035
			_tri(surface, va * (ra - width), vb * (rb - width), ridge)
			_tri(surface, vb * (rb - width), vb * (rb + width), ridge)
			_tri(surface, vb * (rb + width), va * (ra + width), ridge)
			_tri(surface, va * (ra + width), va * (ra - width), ridge)
		surface.generate_normals()
		var curved := surface.commit()
		_forms[key] = curved
		return curved
	for i in range(count):
		var a := TAU * (float(i) + _noise(float(i) + 1.0) * 0.52) / float(count)
		var radial := Vector3(cos(a), sin(a), 0.0)
		var tangent := Vector3(-sin(a), cos(a), 0.0)
		var reach := 0.52 + _noise(float(i) * 2.7 + 4.0) * 0.42
		if id == "clockwork" or id == "jade":
			reach = 0.88 if i % 2 == 0 else 0.68
		elif id in ["forest", "coral", "aurora"]:
			tangent *= 1.35
		var base := radial * (0.23 + _noise(float(i) + 2.0) * 0.12)
		var tip := radial * reach + tangent * (0.06 if id in ["forest", "coral", "aurora"] else 0.0)
		var ridge := radial * (reach * 0.62) + Vector3.BACK * 0.045
		var width := 0.055 if id in ["clockwork", "jade", "stone"] else 0.038
		_tri(surface, base - tangent * width, tip, ridge)
		_tri(surface, tip, base + tangent * width, ridge)
		_tri(surface, base + tangent * width, base - tangent * width, ridge)
	surface.generate_normals()
	var mesh := surface.commit()
	_forms[key] = mesh
	return mesh

static func _write_transform(data: PackedFloat32Array, k: int, pose: Transform3D) -> void:
	var b := pose.basis
	var p := pose.origin
	data[k] = b.x.x
	data[k+1] = b.y.x
	data[k+2] = b.z.x
	data[k+3] = p.x
	data[k+4] = b.x.y
	data[k+5] = b.y.y
	data[k+6] = b.z.y
	data[k+7] = p.y
	data[k+8] = b.x.z
	data[k+9] = b.y.z
	data[k+10] = b.z.z
	data[k+11] = p.z

## Faceted meshes are shared across scenes. Shape, rather than color alone,
## distinguishes a brass wheel, a leaf, ceramic glaze and a crystal.
static func _form(id: String) -> Mesh:
	if _forms.has(id):
		return _forms[id]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	match id:
		"gear", "seal":
			var count := 48 if id == "gear" else 8
			for i in range(count):
				var j := (i + 1) % count
				var a := TAU * float(i) / float(count)
				var b := TAU * float(j) / float(count)
				var ra := (0.50 if i % 4 in [1, 2] else 0.39) if id == "gear" else 0.50
				var rb := (0.50 if j % 4 in [1, 2] else 0.39) if id == "gear" else 0.50
				var oa := Vector3(cos(a) * ra, sin(a) * ra, 0.10)
				var ob := Vector3(cos(b) * rb, sin(b) * rb, 0.10)
				var ia := Vector3(cos(a) * 0.20, sin(a) * 0.20, 0.10)
				var ib := Vector3(cos(b) * 0.20, sin(b) * 0.20, 0.10)
				var back := Vector3(0, 0, -0.20)
				_quad(s, oa, ob, ib, ia)
				_quad(s, ia + back, ib + back, ob + back, oa + back)
				_quad(s, oa + back, ob + back, ob, oa)
				_quad(s, ia, ib, ib + back, ia + back)
		"leaf":
			var base := Vector3(0, 0, -0.50)
			var tip := Vector3(0, 0.06, 0.50)
			var ridge := Vector3(0, 0.18, 0.02)
			var l := Vector3(-0.43, 0, 0.03)
			var r := Vector3(0.43, 0, 0.03)
			_tri(s, base, l, ridge)
			_tri(s, l, tip, ridge)
			_tri(s, tip, r, ridge)
			_tri(s, r, base, ridge)
		"ribbon":
			for i in range(10):
				var t0 := float(i) / 10.0
				var t1 := float(i + 1) / 10.0
				var a := Vector3(sin(t0 * TAU) * 0.16, sin(t0 * PI) * 0.12, t0 - 0.5)
				var b := Vector3(sin(t1 * TAU) * 0.16, sin(t1 * PI) * 0.12, t1 - 0.5)
				var w0 := Vector3.RIGHT * (0.025 + sin(t0 * PI) * 0.17)
				var w1 := Vector3.RIGHT * (0.025 + sin(t1 * PI) * 0.17)
				_quad(s, a - w0, b - w1, b + Vector3.UP * 0.06, a + Vector3.UP * 0.06)
				_quad(s, a + Vector3.UP * 0.06, b + Vector3.UP * 0.06, b + w1, a + w0)
		"ceramic":
			# Curved, asymmetric glazed fragments with a raised ridge.
			var a := Vector3(-0.42, 0.0, -0.38)
			var b := Vector3(0.35, 0.02, -0.47)
			var c := Vector3(0.48, 0.07, 0.10)
			var d := Vector3(0.11, 0.12, 0.49)
			var e := Vector3(-0.36, 0.06, 0.32)
			var mid := Vector3(0.02, 0.23, 0.00)
			_tri(s, a, b, mid)
			_tri(s, b, c, mid)
			_tri(s, c, d, mid)
			_tri(s, d, e, mid)
			_tri(s, e, a, mid)
		"star", "polyp":
			var petals := 5 if id == "star" else 6
			for i in range(petals):
				var a := TAU * float(i) / float(petals)
				var b := TAU * (float(i) + 0.5) / float(petals)
				var c := TAU * (float(i) - 0.5) / float(petals)
				var tip := Vector3(cos(a) * 0.50, sin(a) * 0.50, 0.10 if id == "star" else 0.26)
				var l := Vector3(cos(c) * 0.18, sin(c) * 0.18, 0)
				var r := Vector3(cos(b) * 0.18, sin(b) * 0.18, 0)
				var ridge := Vector3(cos(a) * 0.27, sin(a) * 0.27, 0.15)
				_tri(s, Vector3.ZERO, l, ridge)
				_tri(s, l, tip, ridge)
				_tri(s, tip, r, ridge)
				_tri(s, r, Vector3.ZERO, ridge)
		"crystal":
			# Frost grows into a hexagonal prism with a tapered crown.
			for i in range(6):
				var a := TAU * float(i) / 6.0
				var b := TAU * float(i + 1) / 6.0
				var u := Vector3(cos(a), sin(a), 0.0) * 0.27
				var v := Vector3(cos(b), sin(b), 0.0) * 0.27
				var low := Vector3(0, 0, -0.5)
				var high := Vector3(0, 0, 0.20)
				_quad(s, u + low, v + low, v + high, u + high)
				_tri(s, u + high, v + high, Vector3(0, 0, 0.50))
				_tri(s, v + low, u + low, low)
		"chip":
			# Thin chips present a broad fractured face and a chipped edge.
			var rim: Array[Vector3] = [Vector3(-0.45, 0, -0.38), Vector3(0.31, 0, -0.50),
				Vector3(0.48, 0, -0.03), Vector3(0.12, 0, 0.50), Vector3(-0.29, 0, 0.17)]
			for i in range(rim.size()):
				var j := (i + 1) % rim.size()
				_tri(s, rim[i], rim[j], Vector3(0.04, 0.15, -0.05))
				_tri(s, rim[j], rim[i], Vector3(0.0, -0.06, 0.0))
		"slag":
			# Crushed forge scale has a heavier, uneven faceted silhouette.
			var top: Array[Vector3] = [Vector3(-0.40, 0.18, -0.40), Vector3(0.17, 0.32, -0.50),
				Vector3(0.50, 0.10, -0.14), Vector3(0.34, 0.23, 0.38), Vector3(-0.23, 0.13, 0.47)]
			for i in range(top.size()):
				var j := (i + 1) % top.size()
				_tri(s, top[i], top[j], Vector3(-0.02, 0.38, 0.01))
				_tri(s, top[j], top[i], Vector3(0.03, -0.32, -0.02))
		_:
			# Irregular stone, elongated sparks, crystalline frost and seeds.
			var sides := 5 if id == "rock" else 6
			var rows: Array = []
			for row in range(3):
				var points: Array[Vector3] = []
				var radius: float = [0.23, 0.50, 0.28][row]
				if id == "spark":
					radius *= 0.40
				elif id == "seed":
					radius *= 0.76
				for j in range(sides):
					var a := TAU * float(j) / float(sides) + float(row) * (0.17 if id == "rock" else 0.0)
					var z: float = [-0.38, -0.05, 0.28][row]
					points.append(Vector3(cos(a) * radius, sin(a) * radius, z))
				rows.append(points)
			for row in range(2):
				for j in range(sides):
					var k := (j + 1) % sides
					_quad(s, rows[row][j], rows[row][k], rows[row + 1][k], rows[row + 1][j])
			for j in range(sides):
				var k := (j + 1) % sides
				_tri(s, rows[2][j], rows[2][k], Vector3(0.08 if id == "rock" else 0.0, 0, 0.50))
				_tri(s, rows[0][k], rows[0][j], Vector3(0, 0, -0.50))
	s.generate_normals()
	var mesh := s.commit()
	_forms[id] = mesh
	return mesh

## Broken floor markings use world-specific profiles and gaps. All are built
## on the XZ plane so they can spread without a camera-facing billboard.
static func _wave(id: String) -> Mesh:
	var key := "wave_" + id
	if _forms.has(key):
		return _forms[key]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var count := 96
	for i in range(count):
		var j := i + 1
		var a := TAU * float(i) / float(count)
		var b := TAU * float(j) / float(count)
		var gap := false
		var width := 0.025
		match id:
			"fault":
				gap = i % 16 in [0, 1, 2, 8, 9]
				width = 0.055
			"roots":
				gap = i % 24 in [0, 1, 2, 3]
				width = 0.040
			"teeth":
				gap = i % 32 in [0, 1, 2]
				width = 0.045
			"frost":
				gap = i % 12 in [0, 1]
				width = 0.035
			"orbit":
				gap = i % 32 in [0, 1, 2, 3, 4]
			"tide", "stream":
				gap = i % 48 in [0, 1, 2]
			"scallop":
				gap = i % 24 in [0, 1]
			"octagon":
				gap = i % 12 in [0, 1]
			"press":
				gap = i % 24 in [0, 1, 2, 3, 4]
		if gap:
			continue
		var ra := _wave_radius(id, a, i)
		var rb := _wave_radius(id, b, j)
		var va := Vector3(cos(a), 0, sin(a))
		var vb := Vector3(cos(b), 0, sin(b))
		_quad(s, va * (ra - width), vb * (rb - width), vb * (rb + width), va * (ra + width))
	if id in ["fault", "roots", "frost"]:
		# Radial offshoots tie the outer edge to the place of impact.
		# Angular stone cracks, curved roots and branching ice differ in shape.
		for i in range(6):
			var angle := TAU * float(i) / 6.0 + 0.11
			var last := Vector3(cos(angle), 0, sin(angle)) * 0.28
			for j in range(1, 5):
				var bend := (0.08 if id == "roots" else 0.04) * sin(float(j) * 2.1 + float(i))
				var a := angle + bend * float(j)
				var next := Vector3(cos(a), 0, sin(a)) * (0.28 + float(j) * 0.16)
				var width := 0.014 if id == "fault" else 0.009
				var edge := Vector3(-sin(a), 0, cos(a)) * width
				_quad(s, last - edge, next - edge, next + edge, last + edge)
				if j == 2 and id != "fault":
					var fork := Vector3(cos(a + 0.25), 0, sin(a + 0.25)) * 0.86
					_tri(s, last - edge, fork, last + edge)
				last = next
	s.generate_normals()
	var mesh := s.commit()
	_forms[key] = mesh
	return mesh

static func _wave_radius(id: String, a: float, i: int) -> float:
	match id:
		"fault":
			return 0.88 + 0.11 * sin(a * 7.0) + 0.07 * (1.0 if i % 2 == 0 else -1.0)
		"roots":
			return 0.91 + 0.13 * sin(a * 6.0 + 0.35 * sin(a * 3.0))
		"teeth":
			return 0.94 + (0.06 if i % 4 in [1, 2] else -0.04)
		"frost":
			return 0.91 + 0.10 * cos(a * 12.0)
		"tide":
			return 0.91 + 0.10 * sin(a * 5.0)
		"orbit":
			return 0.95 + 0.045 * cos(a * 2.0)
		"scallop":
			return 0.94 + 0.06 * cos(a * 8.0)
		"octagon":
			var sector := fposmod(a + PI / 8.0, PI / 4.0) - PI / 8.0
			return cos(PI / 8.0) / cos(sector)
		"stream":
			return 0.93 + 0.075 * sin(a * 3.0 + 0.6)
		"press":
			return 0.95
	return 1.0

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)

static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(s, a, b, c)
	_tri(s, a, c, d)
