extends Node3D
## Temporary mechanical board fittings. All geometry is local to the game board.

const BOARD_Y := 0.015
const DEBRIS_COUNT := 22
const MAX_HATCHES := 3

static var gear_mesh: ArrayMesh
static var dial_mesh: ArrayMesh
static var architecture: Array[Mesh] = []
static var hatch_ornament: ArrayMesh
static var trace_mesh: ArrayMesh

var brass: StandardMaterial3D
var bronze: StandardMaterial3D
var recess: StandardMaterial3D
var accent: StandardMaterial3D
var tile_mats: Array[StandardMaterial3D] = []
var hatches: Array[Dictionary] = []
var debris: MultiMeshInstance3D
var particles: Array[Dictionary] = []
var dial: Node3D
var dial_face: MeshInstance3D
var hands: Array[Node3D] = []
var dial_material: StandardMaterial3D
var lit := true
var kind := "capture"
var focus := Vector3.ZERO
var trace: Node3D
var arch: Node3D
var arch_gears: Array[Node3D] = []
var pendulum: Node3D
var seals: Array[MeshInstance3D] = []
var arch_hands: Array[Node3D] = []

func configure(action: String, spec: Dictionary) -> void:
	kind = action
	lit = bool(spec.get("intense_lights", true))
	var colors: PackedColorArray = spec.get("colors", PackedColorArray([Color("#d0a669"), Color("#fff0c8")]))
	var warm := colors[0] if colors.size() > 0 else Color("#d0a669")
	var bright := colors[1] if colors.size() > 1 else Color("#fff0c8")
	brass = _material(warm.lerp(Color("#b48545"), 0.27), 0.75, 0.30)
	bronze = _material(Color("#78543a"), 0.68, 0.42)
	recess = _material(Color("#211d1a"), 0.48, 0.52)
	accent = _material(bright, 0.57, 0.29)
	if lit:
		accent.emission_enabled = true
		accent.emission = bright
		accent.emission_energy_multiplier = 0.42
	var tile_colors: PackedColorArray = spec.get("tile_colors", PackedColorArray())
	for i in range(2):
		var color := tile_colors[i] if tile_colors.size() > i else (warm if i == 0 else Color("#72563d"))
		tile_mats.append(_material(color, 0.35, 0.43))
	if gear_mesh == null:
		gear_mesh = _make_gear()
	if dial_mesh == null:
		dial_mesh = _make_dial()
	var target: Vector3 = spec.get("target", Vector3.ZERO)
	var source: Vector3 = spec.get("source", target)
	focus = source.lerp(target, 0.67)
	_make_hatches(spec, source, target)
	_make_debris()
	_make_seals(source, target)
	if action in ["mate", "promotion", "castle"] or String(spec.get("victim_symbol", "")).to_lower() == "q":
		_make_dial_at(target)
	if action == "mate":
		_make_trace(spec)
	if action == "mate" or (action == "capture" and String(spec.get("victim_symbol", "")).to_lower() == "q"):
		_make_arch(spec)
	hide()

func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _mesh(parent: Node3D, shape: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.position = at
	parent.add_child(item)
	return item

func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _square(point: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(point.x + 3.5), 0, 7), clampi(roundi(point.z + 3.5), 0, 7))

func _center(square: Vector2i) -> Vector3:
	return Vector3(float(square.x) - 3.5, BOARD_Y, float(square.y) - 3.5)

func _make_hatches(spec: Dictionary, source: Vector3, target: Vector3) -> void:
	if hatch_ornament == null:
		hatch_ornament = _make_hatch_ornament()
	var blocked := {}
	for point: Vector3 in [source, target]:
		blocked[_square(point)] = true
	for key: String in ["capture_position", "rook_source", "rook_target", "king_position"]:
		var point: Vector3 = spec.get(key, Vector3.INF)
		if point.is_finite():
			blocked[_square(point)] = true
	var occupied: PackedVector3Array = spec.get("occupied", PackedVector3Array())
	for point: Vector3 in occupied:
		if point.is_finite():
			blocked[_square(point)] = true
	var choices: Array[Dictionary] = []
	for x in range(8):
		for z in range(8):
			var square := Vector2i(x, z)
			if not blocked.has(square):
				var point := _center(square)
				choices.append({"square": square, "distance": Vector2(point.x - focus.x, point.z - focus.z).length_squared()})
	choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.distance) < float(b.distance))
	var well := _box(Vector3(0.97, 0.012, 0.97))
	var lid := _box(Vector3(0.455, 0.021, 0.91))
	var rail_x := _box(Vector3(0.97, 0.028, 0.025))
	var rail_z := _box(Vector3(0.025, 0.028, 0.97))
	for i in range(mini(MAX_HATCHES, choices.size())):
		var square: Vector2i = choices[i].square
		var holder := Node3D.new()
		add_child(holder)
		holder.position = _center(square)
		_mesh(holder, well, recess, Vector3(0, 0.008, 0))
		for sign_value: float in [-1.0, 1.0]:
			_mesh(holder, rail_x, brass, Vector3(0, 0.024, sign_value * 0.473))
			_mesh(holder, rail_z, brass, Vector3(sign_value * 0.473, 0.024, 0))
		var gear := _mesh(holder, gear_mesh, brass, Vector3(-0.14, 0.030, -0.07))
		gear.scale = Vector3(0.29, 0.19, 0.29)
		var pinion := _mesh(holder, gear_mesh, bronze, Vector3(0.23, 0.032, 0.12))
		pinion.scale = Vector3(0.16, 0.19, 0.16)
		var lids: Array[Node3D] = []
		for side: float in [-1.0, 1.0]:
			var hinge := Node3D.new()
			holder.add_child(hinge)
			hinge.position = Vector3(side * 0.464, 0.052, 0)
			var panel := Node3D.new()
			hinge.add_child(panel)
			panel.position = Vector3(-side * 0.229, 0, 0)
			_mesh(panel, lid, tile_mats[(square.x + square.y) % 2], Vector3.ZERO)
			var trim := _mesh(panel, hatch_ornament, brass, Vector3.ZERO)
			trim.visible = false
			panel.set_meta("trim", trim)
			lids.append(hinge)
		hatches.append({"holder": holder, "gear": gear, "pinion": pinion, "lids": lids, "index": i})

func _make_debris() -> void:
	var mesh := _box(Vector3(1.0, 0.32, 0.65))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = DEBRIS_COUNT
	multi.visible_instance_count = 0
	debris = MultiMeshInstance3D.new()
	debris.multimesh = multi
	debris.material_override = brass
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	debris.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 12, 24))
	add_child(debris)
	var rng := RandomNumberGenerator.new()
	rng.seed = 27031
	for i in range(DEBRIS_COUNT):
		var angle := TAU * float(i) / DEBRIS_COUNT + rng.randf_range(-0.15, 0.15)
		var velocity := Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.55, 1.7)
		velocity.y = rng.randf_range(1.1, 2.7)
		particles.append({"velocity": velocity, "spin": Vector3(rng.randf_range(-7, 7), rng.randf_range(-7, 7), rng.randf_range(-7, 7)),
			"offset": Vector3(0, rng.randf_range(0.15, 1.35), 0), "size": rng.randf_range(0.055, 0.14)})

func _make_dial_at(target: Vector3) -> void:
	dial = Node3D.new()
	add_child(dial)
	var radius := 3.64 if kind == "mate" else 1.52
	var center := Vector3.ZERO if kind == "mate" else Vector3(clampf(target.x, -2.05, 2.05), 0, clampf(target.z, -2.05, 2.05))
	dial.position = Vector3(center.x, BOARD_Y + 0.009, center.z)
	dial_face = _mesh(dial, dial_mesh, brass, Vector3.ZERO)
	dial_face.scale = Vector3(radius, 1, radius)
	for i in range(2):
		var pivot := Node3D.new()
		dial.add_child(pivot)
		pivot.position.y = 0.004 + float(i) * 0.003
		var length := radius * (0.50 if i == 0 else 0.75)
		_mesh(pivot, _box(Vector3(radius * (0.022 if i == 0 else 0.012), 0.005, length)),
			accent if i == 1 else bronze, Vector3(0, 0, length * 0.5))
		hands.append(pivot)

func _make_seals(source: Vector3, target: Vector3) -> void:
	for point: Vector3 in [source, target]:
		var seal := _mesh(self, gear_mesh, accent if lit else brass, Vector3(point.x, BOARD_Y + 0.024, point.z))
		seals.append(seal)

func _make_trace(spec: Dictionary) -> void:
	var from: Vector3 = spec.get("attack_position", spec.get("target", Vector3.ZERO))
	var to: Vector3 = spec.get("king_position", Vector3.INF)
	if not from.is_finite() or not to.is_finite():
		return
	var direction := to - from
	direction.y = 0
	if direction.length_squared() < 0.01:
		return
	if trace_mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(24):
			var z := float(i) / 24.0
			_quad(surface, Vector3(-0.012, 0, z), Vector3(0.012, 0, z),
				Vector3(0.012, 0, z + 0.026), Vector3(-0.012, 0, z + 0.026))
		surface.generate_normals()
		trace_mesh = surface.commit()
	trace = _mesh(self, trace_mesh, accent if lit else brass, Vector3(from.x, BOARD_Y + 0.018, from.z))
	trace.rotation.y = atan2(direction.x, direction.z)
	trace.scale.z = direction.length()

## The clock hall rises beyond the far edge of the board. Its static structure
## is combined into three material meshes; only the gears and pendulum move.
func _make_arch(spec: Dictionary) -> void:
	if architecture.is_empty():
		architecture = _make_architecture()
	arch = Node3D.new()
	add_child(arch)
	var view: Vector3 = spec.get("camera_position", Vector3(0, 0, 1))
	view.y = 0
	if view.length_squared() < 0.01:
		view = Vector3.BACK
	var source: Vector3 = spec.get("source", Vector3.ZERO)
	var target: Vector3 = spec.get("target", Vector3.ZERO)
	var travel := target - source
	var side := signf(travel.x) if absf(travel.x) > 0.01 else signf(travel.z)
	if side == 0.0:
		side = 1.0
	# Match the camera's peak orbit so the hall is centred in the actual shot.
	var yaw := atan2(view.x, view.z) + side * deg_to_rad(52.0 if kind == "mate" else 38.0)
	view = Vector3(sin(yaw), 0, cos(yaw))
	arch.position = Vector3(-view.x * 6.45, -1.72, -view.z * 6.45)
	arch.rotation.y = atan2(view.x, view.z)
	var enamel := _material(Color("#283c46"), 0.62, 0.37)
	_mesh(arch, architecture[0], enamel, Vector3.ZERO)
	_mesh(arch, architecture[1], bronze, Vector3.ZERO)
	_mesh(arch, architecture[2], brass, Vector3.ZERO)
	# The dial is a real mounted face, in front of the recessed enamel wall.
	var face := _mesh(arch, dial_mesh, accent if lit else brass, Vector3(0, 2.52, 0.39))
	face.rotation.x = PI * 0.5
	face.scale = Vector3(1.34, 1.0, 1.34)
	for i in range(6):
		var mount := Node3D.new()
		arch.add_child(mount)
		mount.position = _arch_gear_positions()[i] + Vector3(0, 0, 0.47)
		mount.rotation.x = PI * 0.5
		var gear := _mesh(mount, gear_mesh, brass if i % 2 == 0 else bronze, Vector3.ZERO)
		gear.scale = Vector3.ONE * (0.71 if i % 3 == 0 else (0.53 if i % 3 == 1 else 0.44))
		arch_gears.append(gear)
	for i in range(2):
		var hand := Node3D.new()
		arch.add_child(hand)
		hand.position = Vector3(0, 2.52, 0.43 + float(i) * 0.012)
		_mesh(hand, _box(Vector3(0.055 if i == 0 else 0.027, 0.83 if i == 0 else 1.07, 0.035)),
			brass if i == 0 else accent, Vector3(0, 0.42 if i == 0 else 0.54, 0))
		arch_hands.append(hand)
	pendulum = Node3D.new()
	arch.add_child(pendulum)
	pendulum.position = Vector3(1.86, 4.17, 0.53)
	_mesh(pendulum, _box(Vector3(0.068, 1.84, 0.055)), brass, Vector3(0, -0.92, 0))
	var bob := _mesh(pendulum, gear_mesh, brass, Vector3(0, -1.85, 0))
	bob.rotation.x = PI * 0.5
	bob.scale = Vector3.ONE * 0.27

func _arch_gear_positions() -> Array[Vector3]:
	return [Vector3(-3.5, 2.65, 0), Vector3(-4.42, 1.52, 0), Vector3(-2.70, 1.45, 0),
		Vector3(3.5, 2.65, 0), Vector3(4.42, 1.52, 0), Vector3(2.70, 1.45, 0)]

## progress is absolute. Sampling backwards produces the same visual state.
func sample(progress: float, break_at: Vector3, dismantle: bool) -> void:
	var p := clampf(progress, 0.0, 1.0)
	var opened := smoothstep(0.0, 0.22, p) * (1.0 - smoothstep(0.80, 1.0, p))
	visible = opened > 0.001
	for hatch: Dictionary in hatches:
		var index := int(hatch.index)
		var stagger := clampf((p - float(index) * 0.024) / (1.0 - float(index) * 0.024), 0.0, 1.0)
		# Swing the covers upright, then slide them down into the edge slots.
		# They stay below the surface through contact and return in reverse.
		var amount := smoothstep(0.0, 0.13, stagger) * (1.0 - smoothstep(0.86, 1.0, stagger))
		var stow := smoothstep(0.12, 0.28, stagger) * (1.0 - smoothstep(0.72, 0.88, stagger))
		var lids: Array = hatch.lids
		lids[0].rotation.z = amount * 1.47
		lids[1].rotation.z = -amount * 1.47
		for lid: Node3D in lids:
			lid.position.y = 0.052 - 0.57 * stow
			var panel: Node3D = lid.get_child(0)
			(panel.get_meta("trim") as MeshInstance3D).visible = amount > 0.075
		var gear: MeshInstance3D = hatch.gear
		gear.rotation.y = (1.0 if index % 2 == 0 else -1.0) * p * TAU * 1.5
		var pinion: MeshInstance3D = hatch.pinion
		pinion.rotation.y = -(1.0 if index % 2 == 0 else -1.0) * p * TAU * 2.72
	for i in range(seals.size()):
		var pulse := (smoothstep(0.025, 0.15, p) * (1.0 - smoothstep(0.26, 0.38, p)) if i == 0 else
			smoothstep(0.76, 0.88, p) * (1.0 - smoothstep(0.94, 1.0, p)))
		seals[i].visible = pulse > 0.005
		seals[i].scale = Vector3(0.48 + 0.31 * pulse, 0.025, 0.48 + 0.31 * pulse)
		seals[i].rotation.y = p * TAU * 1.25
	if is_instance_valid(trace):
		trace.visible = p >= 0.53 and p <= 0.94
	if is_instance_valid(arch):
		var rise := smoothstep(0.06, 0.36, p) * (1.0 - smoothstep(0.75, 0.99, p))
		arch.visible = rise > 0.01
		arch.position.y = -1.72 - 5.2 * (1.0 - rise)
		for i in range(arch_gears.size()):
			arch_gears[i].rotation.y = p * TAU * (1.1 if i % 2 == 0 else -1.45)
		pendulum.rotation.z = sin(p * TAU * 2.0) * 0.24 * rise
		for i in range(arch_hands.size()):
			arch_hands[i].rotation.z = -p * TAU * (0.8 if i == 0 else 2.4)
	if is_instance_valid(dial):
		dial.visible = opened > 0.02
		dial.scale = Vector3(maxf(opened, 0.001), 1.0, maxf(opened, 0.001))
		for i in range(hands.size()):
			hands[i].rotation.y = p * TAU * (1.15 if i == 0 else 3.7) + float(i) * 1.4
	if is_instance_valid(debris):
		var t := clampf((p - 0.52) / 0.27, 0.0, 1.0)
		var count := DEBRIS_COUNT if dismantle and t > 0.0 and t < 1.0 else 0
		debris.multimesh.visible_instance_count = count
		for i in range(count):
			var part: Dictionary = particles[i]
			var velocity: Vector3 = part.velocity
			var seconds := t * 0.72
			var pos: Vector3 = break_at + Vector3(part.offset) + velocity * seconds - Vector3.UP * 4.905 * seconds * seconds
			pos.y = maxf(BOARD_Y + 0.025, pos.y)
			var size := float(part.size) * (1.0 - smoothstep(0.61, 1.0, t))
			var basis := Basis.from_euler(Vector3(part.spin) * seconds).scaled(Vector3.ONE * maxf(0.001, size))
			debris.multimesh.set_instance_transform(i, Transform3D(basis, pos))

func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point: Vector3 in [a, b, c, a, c, d]:
		surface.add_vertex(point)

func _polar(radius: float, angle: float, y: float = 0.0) -> Vector3:
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

func _make_gear() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 96
	for i in range(count):
		var a := TAU * float(i) / count
		var b := TAU * float(i + 1) / count
		var ra := 1.0 if i % 8 in [2, 3, 4, 5] else 0.82
		var rb := 1.0 if (i + 1) % 8 in [2, 3, 4, 5] else 0.82
		_quad(surface, _polar(0.65, a, 0.10), _polar(ra, a, 0.10), _polar(rb, b, 0.10), _polar(0.65, b, 0.10))
		_quad(surface, _polar(ra, a, -0.10), _polar(rb, b, -0.10), _polar(rb, b, 0.10), _polar(ra, a, 0.10))
		_quad(surface, _polar(0.23, a, 0.10), _polar(0.36, a, 0.10), _polar(0.36, b, 0.10), _polar(0.23, b, 0.10))
	for i in range(6):
		var a := TAU * float(i) / 6.0
		_quad(surface, _polar(0.32, a - 0.15, 0.1), _polar(0.68, a - 0.09, 0.1),
			_polar(0.68, a + 0.09, 0.1), _polar(0.32, a + 0.15, 0.1))
	surface.generate_normals()
	return surface.commit()

func _make_dial() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for radius: float in [0.98, 0.91, 0.74, 0.23]:
		for i in range(128):
			var a := TAU * float(i) / 128.0
			var b := TAU * float(i + 1) / 128.0
			_quad(surface, _polar(radius - 0.004, a), _polar(radius + 0.004, a),
				_polar(radius + 0.004, b), _polar(radius - 0.004, b))
	for i in range(60):
		var a := TAU * float(i) / 60.0
		var inner := 0.77 if i % 5 == 0 else 0.86
		var width := 0.016 if i % 5 == 0 else 0.004
		_quad(surface, _polar(inner, a - width), _polar(0.895, a - width),
			_polar(0.895, a + width), _polar(inner, a + width))
	surface.generate_normals()
	return surface.commit()

func _add_box(surface: SurfaceTool, size: Vector3, pos: Vector3, rotation := Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var basis := Basis.from_euler(rotation).scaled_local(size)
	surface.append_from(box, 0, Transform3D(basis, pos))

func _add_disc(surface: SurfaceTool, radius: float, depth: float, pos: Vector3) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = depth
	disc.radial_segments = 48
	disc.rings = 1
	surface.append_from(disc, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos))

func _add_rim(surface: SurfaceTool, radius: float, pos: Vector3) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = radius * 0.94
	rim.outer_radius = radius
	rim.rings = 48
	rim.ring_segments = 6
	surface.append_from(rim, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos))

## Inlays are visible on both sides when a hatch rises. All fine trim on a
## panel is a single shared mesh rather than dozens of individual draw calls.
func _make_hatch_ornament() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: float in [-0.014, 0.014]:
		for x: float in [-0.196, 0.196]:
			_add_box(s, Vector3(0.019, 0.008, 0.855), Vector3(x, y, 0))
		for z: float in [-0.413, 0.413]:
			_add_box(s, Vector3(0.39, 0.008, 0.021), Vector3(0, y, z))
		for z: float in [-0.27, 0.27]:
			_add_box(s, Vector3(0.105, 0.009, 0.105), Vector3(0, y, z), Vector3(0, PI * 0.25, 0))
		for z: float in [-0.14, 0.0, 0.14]:
			_add_box(s, Vector3(0.25, 0.009, 0.016), Vector3(0, y, z), Vector3(0, -0.32, 0))
	return s.commit()

## Recessed enamel, heavy bronze supports and brass fittings share one mesh
## per material. The wall is deep enough to read as architecture in a close shot.
func _make_architecture() -> Array[Mesh]:
	var enamel := SurfaceTool.new()
	var metal := SurfaceTool.new()
	var gold := SurfaceTool.new()
	for s: SurfaceTool in [enamel, metal, gold]:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Back wall, layered footings and a projecting cornice.
	_add_box(enamel, Vector3(11.9, 4.95, 0.36), Vector3(0, 2.48, -0.66))
	_add_box(metal, Vector3(12.6, 0.26, 1.85), Vector3(0, 0.13, -0.03))
	_add_box(metal, Vector3(12.1, 0.25, 1.38), Vector3(0, 0.37, -0.06))
	_add_box(gold, Vector3(12.25, 0.065, 1.48), Vector3(0, 0.50, -0.05))
	_add_box(metal, Vector3(12.2, 0.30, 1.05), Vector3(0, 4.88, -0.27))
	_add_box(gold, Vector3(12.3, 0.07, 1.10), Vector3(0, 4.72, -0.24))
	for x: float in [-5.62, -2.02, 2.02, 5.62]:
		_add_box(metal, Vector3(0.50, 4.20, 0.88), Vector3(x, 2.57, -0.13))
		_add_box(gold, Vector3(0.12, 3.68, 0.07), Vector3(x, 2.58, 0.33))
		for y: float in [0.65, 4.42]:
			_add_box(metal, Vector3(0.80, 0.28, 1.08), Vector3(x, y, -0.10))
			_add_box(gold, Vector3(0.84, 0.06, 1.11), Vector3(x, y + 0.12, -0.10))
	# Vertical dial mounted on a thick central hub.
	_add_disc(metal, 1.56, 0.70, Vector3(0, 2.52, -0.08))
	_add_disc(enamel, 1.43, 0.07, Vector3(0, 2.52, 0.30))
	_add_rim(gold, 1.57, Vector3(0, 2.52, 0.31))
	_add_rim(gold, 1.40, Vector3(0, 2.52, 0.35))
	_add_disc(gold, 0.14, 0.12, Vector3(0, 2.52, 0.44))
	# Each moving gear sits on a visible axle and a deep, ringed bearing.
	var gear_positions := _arch_gear_positions()
	for i in range(gear_positions.size()):
		var point := gear_positions[i]
		var radius := 0.71 if i % 3 == 0 else (0.53 if i % 3 == 1 else 0.44)
		_add_disc(metal, radius * 1.24, 0.63, point + Vector3(0, 0, -0.02))
		_add_disc(enamel, radius * 1.08, 0.04, point + Vector3(0, 0, 0.31))
		_add_rim(gold, radius * 1.21, point + Vector3(0, 0, 0.31))
		_add_disc(gold, radius * 0.17, 0.20, point + Vector3(0, 0, 0.43))
	# Ribbed spandrels link the pillars and recessed gear housings.
	for side: float in [-1.0, 1.0]:
		for i in range(6):
			var x := side * (2.43 + float(i) * 0.54)
			_add_box(gold, Vector3(0.045, 0.48, 0.05), Vector3(x, 4.42, 0.05))
		_add_box(metal, Vector3(1.30, 0.13, 0.35), Vector3(side * 4.42, 0.77, 0.14))
		_add_box(gold, Vector3(1.24, 0.035, 0.38), Vector3(side * 4.42, 0.85, 0.14))
	return [enamel.commit(), metal.commit(), gold.commit()]
