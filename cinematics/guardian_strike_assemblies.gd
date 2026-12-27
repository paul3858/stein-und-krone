extends Node3D
## A weapon is assembled in the lead actor's grip, in local +Z.
## All moving joints are sampled from film time; the meshes are shared.
const BATCH := preload("res://cinematics/world_material_tools.gd")
const VARIATIONS := preload("res://cinematics/guardian_weapon_variants_047.gd")
static var _cache: Dictionary = {}
var pivots: Array[Node3D] = []
var weapon: Node3D
var style := ""
var film_variant := 0

func configure(theme: String, materials: Array[StandardMaterial3D], variant: int = 0) -> void:
	if is_instance_valid(weapon):
		weapon.free()
	pivots.clear()
	style = theme
	film_variant = clampi(variant, 0, 2)
	weapon = Node3D.new()
	add_child(weapon)
	var fixed := Node3D.new()
	weapon.add_child(fixed)
	var body: Material = materials[1]
	var trim: Material = materials[2]
	var dark: Material = materials[0]
	# The grip and its ferrules provide a clear attachment to the hand.
	_rod(fixed, Vector3(0, 0, -0.48), Vector3(0, 0, 0.40), 0.072, dark)
	for z in [-0.46, -0.27, -0.08, 0.12, 0.34]:
		_rod(fixed, Vector3(0, 0, z - 0.025), Vector3(0, 0, z + 0.025), 0.088, trim)
	if film_variant != 0:
		VARIATIONS.build(self, fixed, style, film_variant, body, trim, dark)
	else:
		_build_standard(fixed, body, trim, dark)
	BATCH.batch_static(fixed)
	for joint in pivots:
		BATCH.batch_static(joint)

func _build_standard(fixed: Node3D, body: Material, trim: Material, dark: Material) -> void:
	match style:
		"winter":
			# Ice glaive, with a crystalline ridge and two hinged guard hooks.
			_blade(fixed, [Vector2(-0.15, 0.27), Vector2(-0.31, 0.65), Vector2(0, 1.46),
				Vector2(0.31, 0.65), Vector2(0.15, 0.27)], 0.105, body)
			_rod(fixed, Vector3(0, 0.12, 0.36), Vector3(0, 0.07, 1.31), 0.025, trim)
			for z: float in [0.61, 0.85, 1.07]:
				for s: float in [-1.0, 1.0]:
					_rod(fixed, Vector3(0, 0.115, z), Vector3(s * 0.17, 0.105, z - 0.10), 0.012, dark)
			for s: float in [-1.0, 1.0]:
				var hinge := _pivot(Vector3(s * 0.08, 0, 0.28))
				_blade(hinge, [Vector2(0, 0), Vector2(s * 0.39, 0.02),
					Vector2(s * 0.49, 0.27), Vector2(s * 0.17, 0.13)], 0.06, body)
		"coral":
			# Two jointed, asymmetric living pincers with pearl-lined jaws.
			for s: float in [-1.0, 1.0]:
				var jaw := _pivot(Vector3(s * 0.08, 0, 0.30))
				_blade(jaw, [Vector2(0, 0), Vector2(s * 0.43, 0.24), Vector2(s * 0.48, 0.71),
					Vector2(s * 0.13, 1.06), Vector2(s * 0.25, 0.62), Vector2(s * 0.14, 0.29)], 0.12, body)
				for k in range(3):
					var z := 0.27 + float(k) * 0.19
					_rod(jaw, Vector3(s * 0.34, 0.06, z), Vector3(s * 0.20, 0.06, z + 0.08), 0.025, trim)
		"astral":
			# A faceted stellar lance held in an open, hinged armillary cage.
			_blade(fixed, [Vector2(-0.18, 0.62), Vector2(0, 0.48), Vector2(0.18, 0.62),
				Vector2(0, 1.52)], 0.14, body)
			_rod(fixed, Vector3(0, 0.15, 0.61), Vector3(0, 0.045, 1.42), 0.022, trim)
			for s: float in [-1.0, 1.0]:
				var arm := _pivot(Vector3(s * 0.06, 0, 0.30))
				_rod(arm, Vector3.ZERO, Vector3(s * 0.35, 0, 0.32), 0.045, trim)
				_rod(arm, Vector3(s * 0.35, 0, 0.32), Vector3(s * 0.19, 0, 0.70), 0.034, body)
		"porcelain":
			# A hinged porcelain war fan, individual glazed leaves and gilt ribs.
			for i in range(5):
				var leaf := _pivot(Vector3(0, 0, 0.26))
				leaf.set_meta("fan_index", i)
				_blade(leaf, [Vector2(0, 0), Vector2(-0.105, 0.57), Vector2(-0.07, 0.91),
					Vector2(0.07, 0.91), Vector2(0.105, 0.57)], 0.035, body)
				_rod(leaf, Vector3(0, 0.045, 0.05), Vector3(0, 0.045, 0.79), 0.018, trim)
				for z: float in [0.43, 0.62, 0.78]:
					_rod(leaf, Vector3(-0.07, 0.044, z - 0.05), Vector3(0.06, 0.044, z), 0.014, dark)
		"jade":
			# Carved jade guandao with an asymmetric crescent cutting edge.
			_rod(fixed, Vector3(0, 0, 0.23), Vector3(0, 0, 0.61), 0.095, trim)
			_blade(fixed, [Vector2(-0.10, 0.46), Vector2(0.27, 0.52), Vector2(0.42, 0.82),
				Vector2(0.29, 1.14), Vector2(-0.09, 1.48), Vector2(0.04, 1.02), Vector2(-0.12, 0.72)], 0.095, body)
			_rod(fixed, Vector3(0, 0.10, 0.54), Vector3(0.14, 0.07, 1.13), 0.025, trim)
			for z: float in [0.69, 0.89, 1.09]:
				var points := [Vector3(0.10, 0.105, z - 0.065), Vector3(0.19, 0.105, z),
					Vector3(0.10, 0.105, z + 0.065), Vector3(0.04, 0.105, z)]
				for k in range(4):
					_rod(fixed, points[k], points[(k + 1) % 4], 0.014, dark)
			var hook := _pivot(Vector3(-0.03, 0, 0.45))
			_rod(hook, Vector3.ZERO, Vector3(-0.30, 0, 0.17), 0.045, trim)
		"aurora":
			# Swept, crystalline northern-light scythe with two floating vanes.
			_blade(fixed, [Vector2(-0.11, 0.32), Vector2(0.25, 0.36), Vector2(0.49, 0.66),
				Vector2(0.50, 0.92), Vector2(0.31, 1.19), Vector2(0.02, 1.48),
				Vector2(0.15, 0.95), Vector2(-0.11, 0.63)], 0.085, body)
			_rod(fixed, Vector3(0.03, 0.09, 0.47), Vector3(0.23, 0.06, 1.15), 0.025, trim)
			_rod(fixed, Vector3(0.26, 0.09, 0.57), Vector3(0.39, 0.09, 0.87), 0.018, dark)
			_rod(fixed, Vector3(0.39, 0.09, 0.87), Vector3(0.20, 0.09, 1.24), 0.018, dark)
			for s: float in [-1.0, 1.0]:
				var vane := _pivot(Vector3(0, s * 0.08, 0.34))
				_blade(vane, [Vector2(0, 0), Vector2(-0.11, 0.34), Vector2(0.08, 0.72),
					Vector2(0.09, 0.29)], 0.035, trim)
		_:
			_blade(fixed, [Vector2(-0.13, 0.29), Vector2(-0.22, 0.65),
				Vector2(0, 1.39), Vector2(0.22, 0.65), Vector2(0.13, 0.29)], 0.11, body)

func _pivot(at: Vector3) -> Node3D:
	var joint := Node3D.new()
	weapon.add_child(joint)
	joint.position = at
	pivots.append(joint)
	return joint

func _hinge(at: Vector3, axis: Vector3, folded: float, recoil: float, lag: float = 0.0) -> Node3D:
	var joint := _pivot(at)
	joint.set_meta("axis", axis)
	joint.set_meta("folded", folded)
	joint.set_meta("recoil", recoil)
	joint.set_meta("lag", lag)
	return joint

func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var key := "rod"
	if not _cache.has(key):
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 1.0
		cylinder.bottom_radius = 1.0
		cylinder.height = 1.0
		cylinder.radial_segments = 8
		_cache[key] = cylinder
	var direction := b - a
	var item := MeshInstance3D.new()
	item.mesh = _cache[key]
	item.material_override = material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.position = (a + b) * 0.5
	item.basis = Basis(Quaternion(Vector3.UP, direction.normalized())).scaled_local(Vector3(radius, direction.length(), radius))

func _blade(parent: Node3D, outline: Array, thickness: float, material: Material) -> void:
	var key := str(outline) + str(thickness)
	if not _cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var points := PackedVector2Array()
		for p: Vector2 in outline:
			points.append(p)
		var triangles := Geometry2D.triangulate_polygon(points)
		for index in range(0, triangles.size(), 3):
			for top in [true, false]:
				var order := [triangles[index], triangles[index + 1], triangles[index + 2]]
				if not top:
					order.reverse()
				for n: int in order:
					var v := points[n]
					st.add_vertex(Vector3(v.x, thickness if top else -thickness, v.y))
		for i in range(points.size()):
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			var v := Vector3(a.x, thickness, a.y)
			var w := Vector3(b.x, thickness, b.y)
			var x := Vector3(b.x, -thickness, b.y)
			var y := Vector3(a.x, -thickness, a.y)
			for vertex: Vector3 in [v, w, x, v, x, y]:
				st.add_vertex(vertex)
		st.generate_normals()
		_cache[key] = st.commit()
	var item := MeshInstance3D.new()
	item.mesh = _cache[key]
	item.material_override = material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)

func sample_strike(p: float, source: Vector3, target: Vector3, contact: float, direction: Vector3, side: Vector3, variant: int = 0) -> void:
	if not is_instance_valid(weapon):
		return
	var deploy := smoothstep(0.28, 0.39, p) * (1.0 - smoothstep(contact + 0.06, 0.91, p))
	var wind := smoothstep(0.29, 0.385, p) * (1.0 - smoothstep(0.40, contact, p))
	var hit := smoothstep(0.40, contact, p)
	var follow := smoothstep(contact, contact + 0.045, p) * (1.0 - smoothstep(contact + 0.06, 0.86, p))
	# Keep the hilt by the actor; the tip swings into the target at contact.
	weapon.position = source + Vector3.UP * 0.86 + side * 0.20
	var strike_point := target + Vector3.UP * 0.86
	var aim := strike_point - weapon.position
	if aim.length_squared() < 0.0001:
		aim = direction
	var frame := Basis.looking_at(-aim.normalized(), Vector3.UP)
	var selected := film_variant if variant == 0 else clampi(variant, 0, 2)
	var lift := -wind * (1.20 if style in ["winter", "jade"] else 0.84) + follow * 0.26
	var sweep := 0.0
	if style in ["jade", "aurora", "porcelain"]:
		sweep = wind * (0.72 if style == "aurora" else -0.52) - follow * 0.24
	if film_variant != 0 and selected == film_variant:
		var profile := VARIATIONS.motion(style, selected)
		lift = -wind * profile.x + follow * profile.y
		sweep = wind * profile.z - follow * profile.z * 0.35
	weapon.basis = frame * Basis(Vector3.UP, sweep) * Basis(Vector3.RIGHT, lift) * Basis(Vector3.BACK, wind * (0.32 if style == "aurora" else 0.08))
	# The porcelain fan has a shorter centre than the spear heads. At the
	# contact beat its leading edge must still meet the target landmark.
	var tip_length := 1.48
	if style == "coral":
		tip_length = 1.36 if film_variant == 0 else (1.44 if film_variant == 1 else 1.50)
	elif style == "porcelain":
		tip_length = 1.17 if film_variant != 2 else 1.43
	elif style == "astral":
		tip_length = 1.53
	var length_scale := clampf(aim.length() / tip_length, 0.60, 4.20)
	weapon.scale = Vector3(maxf(0.001, deploy), maxf(0.001, deploy), maxf(0.001, deploy) * length_scale)
	for i in range(pivots.size()):
		var joint := pivots[i]
		var side_sign := -1.0 if i % 2 == 0 else 1.0
		if joint.has_meta("axis"):
			var lag := float(joint.get_meta("lag"))
			var unfold := smoothstep(0.27 + lag, 0.39 + lag, p)
			var fold := smoothstep(contact + 0.06, 0.91, p)
			var rebound := smoothstep(contact, contact + 0.025 + lag, p) * (1.0 - smoothstep(contact + 0.04, 0.86, p))
			var angle := float(joint.get_meta("folded")) * (1.0 - unfold + fold * unfold)
			angle += float(joint.get_meta("recoil")) * rebound
			angle += float(joint.get_meta("splay", 0.0)) * unfold * (1.0 - fold)
			joint.basis = Basis(joint.get_meta("axis") as Vector3, angle)
		elif style == "porcelain":
			var fan := 0.16 + hit * 0.18
			joint.rotation.y = (float(i) - 2.0) * fan
		elif style == "coral":
			joint.rotation.y = side_sign * (wind * 0.34 - hit * 0.15 + follow * 0.13)
		else:
			joint.rotation.y = side_sign * wind * 0.16

