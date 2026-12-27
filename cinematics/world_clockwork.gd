extends "res://cinematics/world_base.gd"
## A suspended escapement hall. All poses are functions of absolute film time.
## The floor is a circular machine housing and carries no chess coordinates.

const SURFACE := preload("res://cinematics/world_clockwork_surface.gdshader")
const Escapement := preload("res://cinematics/clockwork_escapement.gd")
const FilmAssets := preload("res://cinematics/film_asset_manifest.gd")
const StrikeAssembly := preload("res://cinematics/clockwork_strike_assembly.gd")
const RoleMechanism := preload("res://cinematics/clockwork_role_mechanism.gd")
const HALL_BAKE_DIR := "res://cinematics/baked/clockwork_hall"
const HALL_BAKE_VERSION := 1
# Generated with tools/bake_clockwork_hall.gd. Each group lists the finishes
# used by one _emit call in _hall_geometry. The regression test compares the
# resulting geometry with the procedural source.
const HALL_BAKE_LAYOUT := [
	["brass", "copper", "iron", "glass", "enamel"],
	["copper", "iron"], ["copper", "iron"], ["copper", "iron"],
	["iron", "brass", "copper"], ["iron", "copper"]
]
var _hall_bake_enabled := true
## Keep the old mechanism available for incomplete installations and comparisons.
## The sculpted guardian owns all visible geometry when its scene is present.
var _sculpted_guardians_enabled := true
var _hall_bake_active := false
var _hall_bake_index := 0
var _hall_bake_failed := false
var _hall_bake_meshes: Dictionary = {}
var iron: Material
var enamel: Material
var brass: Material
var copper: Material
var glass: StandardMaterial3D
var pale: Material
var dark: Material
var gear_shape: ArrayMesh
var hull_shape: ArrayMesh
var cube := BoxMesh.new()
var disc := CylinderMesh.new()
var hall_gears: Array[Node3D] = []
var hall_pinions: Array[Node3D] = []
var hall_rings: Array[Node3D] = []
var actors: Array[Dictionary] = []
var wave_rings: Array[Node3D] = []
var chips: Array[Dictionary] = []
var flash: OmniLight3D
var sweep_light: SpotLight3D
var impact_point := Vector3.ZERO
var origin := Vector3(-1.65, 0.13, 0)
var destination := Vector3(1.45, 0.13, 0)
var drive_rig: Node3D
var drive_carriages: Array[Dictionary] = []
var drive_rotors: Array[Node3D] = []
var drive_petals: Array[Node3D] = []
var dial_windows: Array[Dictionary] = []
var drive_links: Array[Dictionary] = []
var strike_assembly: StrikeAssembly
var role_mechanisms: Array[RoleMechanism] = []
var hall_shutters: Array[Dictionary] = []
var _film_variant := 0

func _build_scene() -> void:
	iron = _metal(Color("#52636b"), 0.75, 0.36)
	enamel = _metal(Color("#304852"), 0.48, 0.39)
	brass = _metal(Color("#dfaa60"), 0.78, 0.29)
	copper = _metal(Color("#a86e4c"), 0.72, 0.33)
	glass = mat(Color("#58c3c6"), 0.40, 0.23, 0.32)
	pale = _metal(Color("#e4c99c"), 0.58, 0.33)
	dark = _metal(Color("#1f3038"), 0.38, 0.47)
	set_atmosphere(Color("#30434a"), Color("#d0dcd2"), 0.78, 0.014)
	var key := sun(Vector3(-0.4, -1.0, -0.5), Color("#ffe0a6"), 1.15)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 30.0
	sun(Vector3(0.7, -0.35, 0.6), Color("#86cddd"), 0.70)
	cube.size = Vector3.ONE
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 1.0
	disc.radial_segments = 12
	disc.rings = 1
	gear_shape = _make_gear()
	hull_shape = _make_hull()
	_hall()
	_build_dial_windows()
	_film_variant = posmod(int(data.get("film_variant", 0)), 3)
	_build_hall_shutters()
	var a_kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	actors.append(_guardian(a_kind, white))
	if event == "castle":
		actors.append(_guardian("R", white))
	elif event in ["capture_rook", "capture_queen", "mate"]:
		var v_kind := "R" if event == "capture_rook" else ("Q" if event == "capture_queen" else "K")
		actors.append(_guardian(v_kind, not white))
	elif event == "promotion":
		var target := promotion if promotion in ["Q", "R", "B", "N"] else "Q"
		actors.append(_guardian(target, white))
	_effects()
	_build_drive_rig()
	_build_linkage_stations()
	register_identity(actors[0].root, String(actors[0].kind), white)
	if event == "castle" or event == "promotion":
		register_identity(actors[1].root, String(actors[1].kind), white)
	elif event in ["capture_rook", "capture_queen", "mate"]:
		register_identity(actors[1].root, "K" if event == "mate" else (victim if not victim.is_empty() else String(actors[1].kind)), not white)
	if _film_variant == 0 and (event in ["capture_rook", "capture_queen"] or (event == "mate" and bool(data.get("mate_capture", false)))):
		strike_assembly = StrikeAssembly.new()
		(actors[0].root as Node3D).add_child(strike_assembly)
		strike_assembly.build(event == "capture_queen" or (event == "mate" and attacker == "Q"), brass, iron, copper, attacker)
	for actor: Dictionary in actors:
		var mechanism := RoleMechanism.new()
		(actor.root as Node3D).add_child(mechanism)
		mechanism.build(String(actor.kind), _film_variant, brass, iron, copper, glass)
		role_mechanisms.append(mechanism)

func _metal(color: Color, metallic: float, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("metal_color", color)
	material.set_shader_parameter("metalness", metallic)
	material.set_shader_parameter("surface_roughness", roughness)
	material.set_shader_parameter("grain_amount", 0.12)
	return material

## Static architecture is collected by material into a few meshes.
func _stamp(batch: Dictionary, material: Material, shape: Mesh, pos: Vector3,
		size: Vector3, rot := Vector3.ZERO) -> void:
	if _hall_bake_active:
		batch[material] = true
		return
	if not batch.has(material):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[material] = surface
	var local_frame := Basis.from_euler(rot).scaled_local(size)
	(batch[material] as SurfaceTool).append_from(shape, 0, Transform3D(local_frame, pos))

func _beam(batch: Dictionary, material: Material, a: Vector3, b: Vector3, width: float) -> void:
	var d := b - a
	if d.length_squared() < 0.00001:
		return
	if _hall_bake_active:
		batch[material] = true
		return
	var local_frame := Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(width, d.length(), width))
	if not batch.has(material):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[material] = surface
	(batch[material] as SurfaceTool).append_from(cube, 0, Transform3D(local_frame, (a + b) * 0.5))

func _emit(parent: Node3D, batch: Dictionary) -> void:
	if _hall_bake_active:
		if _hall_bake_index >= HALL_BAKE_LAYOUT.size() or batch.size() != HALL_BAKE_LAYOUT[_hall_bake_index].size():
			_hall_bake_failed = true
			_hall_bake_index += 1
			return
		for material: Material in batch:
			var key := "%02d-%s" % [_hall_bake_index, _hall_material_name(material)]
			if not _hall_bake_meshes.has(key):
				_hall_bake_failed = true
			else:
				mesh(parent, _hall_bake_meshes[key], Vector3.ZERO, material)
		_hall_bake_index += 1
		return
	for material: Material in batch:
		mesh(parent, (batch[material] as SurfaceTool).commit(), Vector3.ZERO, material)

func _hall_material_name(material: Material) -> String:
	if material == iron: return "iron"
	if material == enamel: return "enamel"
	if material == brass: return "brass"
	if material == copper: return "copper"
	if material == glass: return "glass"
	if material == pale: return "pale"
	if material == dark: return "dark"
	return "unknown"

## Load the complete set before starting. Missing resources leave the original
## procedural hall available, including in an incomplete development checkout.
func _load_hall_bake() -> Dictionary:
	return _load_hall_bake_from(HALL_BAKE_DIR)

func _load_hall_bake_from(directory: String) -> Dictionary:
	var result := {}
	for group in range(HALL_BAKE_LAYOUT.size()):
		for finish: String in HALL_BAKE_LAYOUT[group]:
			var key := "%02d-%s" % [group, finish]
			var path := "%s/%s.res" % [directory, key]
			if not ResourceLoader.exists(path):
				return {}
			var shape := ResourceLoader.load(path) as ArrayMesh
			if (shape == null or shape.get_surface_count() == 0
					or shape.get_meta("clockwork_hall_bake", {}) != {
						"version": HALL_BAKE_VERSION, "group": group, "finish": finish}):
				return {}
			result[key] = shape
	return result

func _polar(r: float, a: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)

func _hall() -> void:
	_hall_bake_index = 0
	_hall_bake_failed = false
	_hall_bake_meshes = _load_hall_bake() if _hall_bake_enabled else {}
	_hall_bake_active = not _hall_bake_meshes.is_empty()
	var prior_children: Array = get_children() if _hall_bake_active else []
	_hall_geometry()
	if _hall_bake_active and (_hall_bake_failed or _hall_bake_index != HALL_BAKE_LAYOUT.size()):
		# A changed hall layout can invalidate an old bake. Rebuild the whole
		# hall procedurally so no partial or incorrectly assigned meshes remain.
		for child: Node in get_children():
			if child not in prior_children:
				child.free()
		hall_gears.clear()
		hall_pinions.clear()
		hall_rings.clear()
		_hall_bake_active = false
		_hall_geometry()
	_hall_bake_active = false
	_hall_bake_meshes.clear()

func _hall_geometry() -> void:
	cylinder(self, 15.0, 15.0, 0.32, Vector3(0, -0.61, 0), dark, 48)
	# Broad spot reflections on the platform obscure its engraved markings.
	# Keep polished trim and machinery bright while the cast floor stays legible.
	var floor_cast := _metal(Color("#52636b"), 0.55, 0.58)
	var floor_enamel := _metal(Color("#304852"), 0.32, 0.64)
	cylinder(self, 4.2, 4.55, 0.34, Vector3(0, -0.13, 0), floor_cast, 48)
	cylinder(self, 4.03, 4.03, 0.08, Vector3(0, 0.065, 0), floor_enamel, 48)
	for r: float in [0.62, 2.28, 2.65, 3.75, 4.13, 6.2, 9.5, 12.5]:
		ring(self, r, 0.025 if r < 5.0 else 0.07, Vector3(0, 0.115 if r < 5.0 else -0.40, 0), brass if r < 5.0 else copper)
	if _hall_bake_active:
		_emit_hall_baked(self, 0)
	else:
		_hall_static_marks()
	for spec: Array in [[12.4, 5.3], [10.3, 9.5], [6.6, 12.0], [2.5, 13.0]]:
		ring(self, spec[0], 0.16, Vector3(0, spec[1], 0), iron)
	# Suspended rotating annuli and meshing perimeter pinions.
	for i in range(3):
		var r := [8.9, 8.8, 2.7][i] as float
		var rotor := group(self, Vector3(0, [4.6, 10.1, 12.8][i], 0))
		hall_rings.append(rotor)
		ring(rotor, r, 0.105, Vector3.ZERO, brass)
		if _hall_bake_active:
			_emit_hall_baked(rotor, i + 1)
		else:
			var rb := {}
			for j in range(24):
				var a := TAU * float(j) / 24.0
				_stamp(rb, copper, cube, _polar(r, a, 0), Vector3(0.21, 0.22, 0.52), Vector3(0, a, 0))
				if j % 3 == 0:
					_beam(rb, iron, _polar(r, a, 0), _polar(r * 0.73, a + 0.12, 0), 0.12)
			_emit(rotor, rb)
	# A slow turntable below the moving guardians. The flush plates expose
	# the direction of rotation without interrupting the circular floor.
	var turntable := group(self, Vector3(0, 0.112, 0))
	hall_rings.append(turntable)
	if _hall_bake_active:
		_emit_hall_baked(turntable, 4)
	else:
		var track := {}
		for i in range(36):
			var a := TAU * float(i) / 36.0
			_stamp(track, iron, cube, _polar(1.70, a, 0), Vector3(0.18, 0.010, 0.24), Vector3(0, a, 0))
			_stamp(track, copper if i % 3 else brass, cube, _polar(1.70, a, 0.008),
				Vector3(0.095, 0.008, 0.025), Vector3(0, a + 0.25, 0))
		_emit(turntable, track)
	var supports := {}
	for i in range(12):
		var a := TAU * float(i) / 12.0
		if not _hall_bake_active:
			# Wall-mounted bearings and braces support the exposed perimeter wheels.
			_stamp(supports, iron, disc, _polar(10.85, a, 3.7), Vector3(1.95, 0.22, 1.95),
				Vector3(PI * 0.5, a, 0))
			_beam(supports, copper, _polar(10.85, a, 3.7), _polar(12.4, a, 5.3), 0.17)
		var mount := group(self, _polar(10.6, a, 3.7))
		mount.rotation.y = a
		var wheel := group(mount)
		wheel.rotation.x = PI * 0.5
		var spin := group(wheel)
		hall_gears.append(spin)
		var radius := 0.90 if i % 2 == 0 else 0.63
		mesh(spin, gear_shape, Vector3.ZERO, brass if i % 2 == 0 else copper).scale = Vector3.ONE * radius
		cylinder(spin, 0.18, 0.18, 0.32, Vector3.ZERO, iron, 12)
		var pinion := group(wheel, Vector3(radius * 1.26, 0, radius * 0.61))
		hall_pinions.append(pinion)
		mesh(pinion, gear_shape, Vector3.ZERO, copper).scale = Vector3.ONE * radius * 0.50
	if _hall_bake_active:
		_emit_hall_baked(self, 5)
	else:
		_emit(self, supports)

## The baked hall already contains these marks. Keep their source available
## for rebuilding and for installations without a complete bake.
func _hall_static_marks() -> void:
	var b := {}
	for i in range(72):
		var a := TAU * float(i) / 72.0
		_stamp(b, brass if i % 3 == 0 else copper, cube, _polar(3.43, a, 0.113),
			Vector3(0.055 if i % 3 else 0.11, 0.022, 0.22 if i % 3 else 0.42), Vector3(0, a, 0))
	for i in range(48):
		var a := TAU * float(i) / 48.0
		_stamp(b, iron, cube, _polar(2.46, a, 0.114), Vector3(0.19, 0.016, 0.23), Vector3(0, a, 0))
		_stamp(b, copper, cube, _polar(2.46, a, 0.126), Vector3(0.11, 0.012, 0.026), Vector3(0, a + 0.35, 0))
	for i in range(24):
		var a := TAU * float(i) / 24.0
		_stamp(b, iron, cube, _polar(7.7, a, -0.42), Vector3(0.15, 0.09, 6.5), Vector3(0, a, 0))
		_stamp(b, brass, disc, _polar(4.0, a, 0.15), Vector3(0.12, 0.055, 0.12))
	# Twelve ribs curve over the camera, with inset contrasting braces.
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var rib := [_polar(12.4, a, -0.4), _polar(12.4, a, 5.3),
			_polar(10.3, a, 9.5), _polar(6.6, a, 12.0), _polar(2.5, a, 13.0)]
		for j in range(rib.size() - 1):
			_beam(b, iron, rib[j], rib[j + 1], 0.50 if j < 2 else 0.32)
			_beam(b, copper, rib[j] + _polar(0.30, a + PI * 0.5, 0), rib[j + 1] + _polar(0.30, a + PI * 0.5, 0), 0.085)
		_stamp(b, brass, disc, _polar(12.4, a, 5.3), Vector3(0.75, 0.45, 0.75))
		_beam(b, iron, _polar(12.4, a, 1.0), _polar(12.4, a + TAU / 12.0, 4.7), 0.18)
		_stamp(b, glass, disc, _polar(12.1, a, 2.3), Vector3(0.30, 0.90, 0.30))
		# The inner arcade is visible from the low camera. Its arched lintels
		# carry the upper dome and leave the centre of the machine open.
		for j in range(8):
			var t0 := float(j) / 8.0
			var t1 := float(j + 1) / 8.0
			var a0 := a + TAU / 12.0 * t0
			var a1 := a + TAU / 12.0 * t1
			var p0 := _polar(9.4 - 0.75 * sin(t0 * PI), a0, 3.2 + 2.25 * sin(t0 * PI))
			var p1 := _polar(9.4 - 0.75 * sin(t1 * PI), a1, 3.2 + 2.25 * sin(t1 * PI))
			_beam(b, iron, p0, p1, 0.23)
			_beam(b, brass, p0 + Vector3.DOWN * 0.13, p1 + Vector3.DOWN * 0.13, 0.055)
		_beam(b, copper, _polar(9.4, a, 3.2), _polar(12.4, a, 5.3), 0.15)
		_stamp(b, glass, disc, _polar(9.4, a, 3.15), Vector3(0.23, 0.37, 0.23))
		# Deep enamel panels close the distant shell behind the moving arcade.
		var panel_a := a + TAU / 24.0
		_stamp(b, iron, cube, _polar(12.65, panel_a, 2.3), Vector3(6.10, 4.8, 0.35), Vector3(0, panel_a, 0))
		_stamp(b, enamel, cube, _polar(12.42, panel_a, 2.3), Vector3(5.62, 3.95, 0.12), Vector3(0, panel_a, 0))
		for y: float in [0.48, 4.12]:
			_stamp(b, copper, cube, _polar(12.31, panel_a, y), Vector3(5.68, 0.10, 0.10), Vector3(0, panel_a, 0))
		for j in range(5):
			var q := (float(j) - 2.0) * 0.085
			_beam(b, iron, _polar(12.28, panel_a + q, 0.65),
				_polar(12.28, panel_a + q + 0.035, 3.92), 0.065)
	_emit(self, b)

## Attach only the meshes for a baked group. No per-mark transforms or
## procedural shape work are needed to load the already baked hall.
func _emit_hall_baked(parent: Node3D, index: int) -> void:
	var finishes := {"brass": brass, "copper": copper, "iron": iron,
		"glass": glass, "enamel": enamel, "pale": pale, "dark": dark}
	var batch := {}
	for finish: String in HALL_BAKE_LAYOUT[index]:
		batch[finishes[finish]] = true
	_emit(parent, batch)

## Tooth faces and spokes are a shared mesh, lying in the XZ plane.
func _make_gear() -> ArrayMesh:
	# A solid rounded rim, twelve teeth and six spokes share one mesh.
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.62
	rim.outer_radius = 0.86
	rim.rings = 32
	rim.ring_segments = 6
	s.append_from(rim, 0, Transform3D.IDENTITY)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		s.append_from(cube, 0, Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(0.19, 0.17, 0.25)),
			_polar(0.89, a, 0)))
	for i in range(6):
		var a := TAU * float(i) / 6.0
		s.append_from(cube, 0, Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(0.13, 0.12, 0.61)), _polar(0.37, a, 0)))
	return s.commit()

## Cast shell with narrow bevels at its foot, shoulder and crown.
func _make_hull() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var profiles := [
		[-0.50, 0.22, 0.23, -0.07], [-0.47, 0.28, 0.29, -0.07],
		[-0.33, 0.42, 0.42, -0.04], [-0.28, 0.45, 0.45, -0.03],
		[0.13, 0.50, 0.50, 0.00], [0.18, 0.49, 0.49, 0.01],
		[0.45, 0.26, 0.33, 0.08], [0.50, 0.21, 0.27, 0.09]]
	var sections: Array = []
	for pr: Array in profiles:
		var y: float = pr[0]
		var x: float = pr[1]
		var z: float = pr[2]
		var off: float = pr[3]
		sections.append([
			Vector3(-x * 0.62, y, z + off), Vector3(x * 0.62, y, z + off),
			Vector3(x, y, z * 0.55 + off), Vector3(x, y, -z * 0.55 + off),
			Vector3(x * 0.62, y, -z + off), Vector3(-x * 0.62, y, -z + off),
			Vector3(-x, y, -z * 0.55 + off), Vector3(-x, y, z * 0.55 + off)])
	for j in range(sections.size() - 1):
		for i in range(8):
			var n := (i + 1) % 8
			_hull_quad(s, sections[j][i], sections[j + 1][i], sections[j + 1][n], sections[j][n])
	for i in range(1, 7):
		for v: Vector3 in [sections[0][0], sections[0][i], sections[0][i + 1],
				sections[-1][0], sections[-1][i + 1], sections[-1][i]]:
			s.add_vertex(v)
	s.generate_normals()
	return s.commit()

func _hull_quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		s.add_vertex(v)

## The outer gallery contains six independently indexed iris clocks. Their
## moving vanes sit in the wall, well outside the camera and action area.
## Each set of vanes uses two instance batches rather than separate nodes.
func _build_dial_windows() -> void:
	for i in range(6):
		var angle := TAU * (float(i) + 0.5) / 6.0
		var mount := group(self, _polar(10.05, angle, 1.94))
		mount.rotation.y = angle
		var frame := {}
		# An octagonal housing, with a second inset rim and engraved ticks.
		for j in range(24):
			var a := TAU * float(j) / 24.0
			var b := TAU * float(j + 1) / 24.0
			var outer_a := Vector3(cos(a) * 1.20, sin(a) * 1.20, 0.0)
			var outer_b := Vector3(cos(b) * 1.20, sin(b) * 1.20, 0.0)
			_beam(frame, iron, outer_a, outer_b, 0.18)
			_beam(frame, brass, Vector3(cos(a) * 1.08, sin(a) * 1.08, -0.10),
				Vector3(cos(b) * 1.08, sin(b) * 1.08, -0.10), 0.045)
			var tick := Vector3(cos(a), sin(a), 0.0)
			_beam(frame, copper if j % 3 else pale, tick * (0.92 if j % 3 else 0.82) + Vector3.BACK * -0.13,
				tick * 1.02 + Vector3.BACK * -0.13, 0.025 if j % 3 else 0.045)
		for j in range(4):
			var a := TAU * (float(j) + 0.5) / 4.0
			var u := Vector3(cos(a), sin(a), 0.0)
			_beam(frame, iron, u * 1.15, u * 1.43 + Vector3(0, -0.08, 0.08), 0.12)
		_emit(mount, frame)
		var backing := mesh(mount, disc, Vector3(0, 0, 0.10), dark)
		backing.rotation.x = PI * 0.5
		backing.scale = Vector3(2.12, 0.09, 2.12)
		var vanes := _dial_batch(mount, hull_shape, copper, 6)
		var inlays := _dial_batch(mount, cube, brass, 6)
		var hand := group(mount, Vector3(0, 0, -0.23))
		var hand_shape := {}
		_beam(hand_shape, brass, Vector3(0, -0.23, 0), Vector3(0, 0.70, 0), 0.055)
		_beam(hand_shape, glass, Vector3(0, 0.38, 0), Vector3(0, 0.70, 0), 0.035)
		_emit(hand, hand_shape)
		var hub := mesh(mount, disc, Vector3(0, 0, -0.25), brass)
		hub.rotation.x = PI * 0.5
		hub.scale = Vector3(0.19, 0.08, 0.19)
		dial_windows.append({"vanes": vanes, "inlays": inlays, "hand": hand})

func _dial_batch(parent: Node3D, shape: Mesh, material: Material, count: int) -> MultiMesh:
	var instances := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = count
	instances.multimesh = batch
	instances.material_override = material
	instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instances)
	return batch

func _sample_dial_windows(p: float) -> void:
	# The event selects the mechanical coupling. At either endpoint the irises
	# return to their resting pose, so scrubbing cannot accumulate rotation.
	var active := phase(p, 0.08, 0.25) * (1.0 - phase(p, 0.87, 0.99))
	var hit := contact_beat(event, "clockwork")
	for i in range(dial_windows.size()):
		var window: Dictionary = dial_windows[i]
		var order := float(i) / float(dial_windows.size() - 1)
		var opening := 0.0
		var hand_angle := 0.0
		match event:
			"castle":
				var pair := float(i % 2)
				opening = phase(p, 0.24 + pair * 0.12, 0.45 + pair * 0.12) * active
				hand_angle = (1.0 if i % 2 == 0 else -1.0) * opening * 0.95
			"promotion":
				opening = phase(p, 0.27 + order * 0.10, hit + order * 0.10) * active
				hand_angle = opening * TAU * 0.31
			"capture_rook":
				opening = pulse(p, hit - 0.12 + order * 0.045, hit + order * 0.045,
					minf(0.91, hit + 0.19 + order * 0.045)) * active
				hand_angle = -opening * 0.84
			"capture_queen":
				var delay := absf(order - 0.5) * 0.08
				opening = phase(p, hit - 0.13 + delay, hit + 0.03 + delay) * (1.0 - phase(p, 0.79, 0.96))
				hand_angle = -opening * TAU * 0.23
			_:
				opening = (1.0 - phase(p, 0.76, 0.95)) * phase(p, 0.36 + order * 0.035, hit + order * 0.025)
				hand_angle = opening * (0.75 + order * 0.40)
		(window.hand as Node3D).rotation.z = hand_angle
		var vanes: MultiMesh = window.vanes
		var inlays: MultiMesh = window.inlays
		for j in range(6):
			var a := TAU * float(j) / 6.0
			var radial := Basis(Vector3.BACK, a)
			var pos := radial * Vector3(0, 0.55 + opening * 0.20, -0.10)
			var blade := radial * Basis(Vector3.BACK, opening * 0.50)
			vanes.set_instance_transform(j, Transform3D(blade.scaled_local(Vector3(0.32, 0.72, 0.17)), pos))
			inlays.set_instance_transform(j, Transform3D(blade.scaled_local(Vector3(0.026, 0.42, 0.026)),
				pos + Vector3(0, 0, -0.055)))

## Four exposed spring stations couple the centre to the surrounding clock.
## The slider and pinion move together, so the movement has a visible cause.
## Eight radial bays turn the hall itself into an opening mechanical vault.
## Repeated meshes are shared; only the paired louvers and escapements move.
func _build_hall_shutters() -> void:
	var prototype: Node3D
	for i in range(4):
		var bay: Node3D
		if i == 0:
			bay = group(self)
			var frame := {}
			for x: float in [-1.72, 1.72]:
				_stamp(frame, iron, cube, Vector3(x, 2.85, 0), Vector3(0.23, 5.7, 0.30))
				_stamp(frame, brass, cube, Vector3(x, 2.85, -0.17), Vector3(0.065, 5.6, 0.045))
				for y: float in [0.20, 1.6, 3.2, 4.8, 5.6]:
					_stamp(frame, copper, disc, Vector3(x, y, -0.20), Vector3(0.17, 0.08, 0.17),
						Vector3(PI * 0.5, 0, 0))
			for y: float in [0.12, 5.65]:
				_stamp(frame, iron, cube, Vector3(0, y, 0), Vector3(3.65, 0.22, 0.33))
				_stamp(frame, brass, cube, Vector3(0, y, -0.18), Vector3(3.50, 0.055, 0.04))
			_emit(bay, frame)
			var wheel_mount := group(bay, Vector3(0, 2.9, 0.48))
			wheel_mount.name = "WheelMount"
			wheel_mount.rotation.x = PI * 0.5
			var wheel := group(wheel_mount)
			wheel.name = "Wheel"
			mesh(wheel, gear_shape, Vector3.ZERO, copper).scale = Vector3.ONE * 1.05
			cylinder(wheel, 0.24, 0.24, 0.22, Vector3.ZERO, brass, 16)
			for side: float in [-1.0, 1.0]:
				var hinge := group(bay, Vector3(side * 1.63, 0.22, -0.04))
				hinge.name = "Left" if side < 0 else "Right"
				var leaf := {}
				var inward := -side
				for x: float in [0.02, 1.54]:
					_stamp(leaf, iron, cube, Vector3(inward * x, 2.65, 0), Vector3(0.12, 5.3, 0.16))
				for j in range(9):
					var y := 0.12 + float(j) * 0.64
					_stamp(leaf, enamel, cube, Vector3(inward * 0.78, y, 0), Vector3(1.48, 0.47, 0.11))
					_stamp(leaf, copper, cube, Vector3(inward * 0.78, y - 0.23, -0.07),
						Vector3(1.48, 0.035, 0.035))
					_stamp(leaf, brass, cube, Vector3(inward * 0.78, y, -0.08),
						Vector3(0.12, 0.12, 0.035), Vector3(0, 0, PI * 0.25))
				_emit(hinge, leaf)
			prototype = bay
		else:
			bay = prototype.duplicate() as Node3D
			add_child(bay)
		var angle := TAU * (float(i) + 0.5) / 4.0
		bay.position = _polar(9.15, angle, -0.36)
		bay.rotation.y = angle
		hall_shutters.append({"left": bay.get_node("Left"), "right": bay.get_node("Right"),
			"wheel": bay.get_node("WheelMount/Wheel")})

func _sample_hall_shutters(p: float) -> void:
	var hit := contact_beat(event, "clockwork")
	for i in range(hall_shutters.size()):
		var delay := 0.0
		var open := 0.0
		match event:
			"castle":
				delay = float(i % 4) * 0.028
				open = phase(p, 0.12 + delay, 0.35 + delay) * (1.0 - phase(p, 0.76 + delay * 0.3, 0.98))
			"promotion":
				delay = float(i % 2) * 0.08
				open = phase(p, 0.21 + delay, 0.49 + delay) * (1.0 - phase(p, 0.74 + delay * 0.3, 0.97))
			"capture_rook":
				delay = float(i) * 0.009
				open = phase(p, 0.16 + delay, 0.37 + delay) * (1.0 - phase(p, hit + 0.08 + delay, 0.98))
			"capture_queen":
				delay = float(i % 4) * 0.016
				open = phase(p, 0.10 + delay, 0.39 + delay) * (1.0 - phase(p, 0.77 + delay, 0.98))
			_:
				delay = float(i % 2) * 0.045
				open = phase(p, 0.12 + delay, 0.40 + delay) * (1.0 - phase(p, 0.80 + delay, 0.99))
		var bay: Dictionary = hall_shutters[i]
		# Open almost edge-on so the shutters frame the action without
		# masking the silhouettes and weapon contact in the centre.
		(bay.left as Node3D).rotation.y = open * 1.55
		(bay.right as Node3D).rotation.y = -open * 1.55
		(bay.wheel as Node3D).rotation.y = (open * 0.65 + p * 0.16) * TAU * (1 if i % 2 == 0 else -1)

func _build_linkage_stations() -> void:
	var centre := Vector3.ZERO if event in ["castle", "promotion"] else destination
	for i in range(4):
		var mount := group(self, Vector3(centre.x, 0.15, centre.z))
		mount.rotation.y = TAU * (float(i) + 0.5) / 4.0
		var bed := {}
		_stamp(bed, iron, cube, Vector3(0, 0.01, 1.63), Vector3(0.44, 0.055, 0.76))
		for side: float in [-1.0, 1.0]:
			_stamp(bed, brass, cube, Vector3(side * 0.18, 0.055, 1.63), Vector3(0.055, 0.07, 0.70))
			for z: float in [1.32, 1.92]:
				_stamp(bed, copper, disc, Vector3(side * 0.18, 0.10, z), Vector3(0.075, 0.035, 0.075))
		for j in range(7):
			_stamp(bed, copper, cube, Vector3(0.12, 0.05, 1.36 + float(j) * 0.085), Vector3(0.07, 0.025, 0.035))
		_emit(mount, bed)
		var slider := group(mount, Vector3(0, 0.09, 1.58))
		var carriage := {}
		_stamp(carriage, enamel, cube, Vector3.ZERO, Vector3(0.27, 0.10, 0.26))
		_stamp(carriage, brass, cube, Vector3(0, 0.055, 0), Vector3(0.22, 0.025, 0.22))
		_emit(slider, carriage)
		var pinion := group(slider, Vector3(0, 0.09, 0))
		mesh(pinion, gear_shape, Vector3.ZERO, copper).scale = Vector3.ONE * 0.13
		mesh(pinion, disc, Vector3(0, 0.02, 0), glass).scale = Vector3(0.085, 0.035, 0.085)
		drive_links.append({"slider": slider, "pinion": pinion})

func _sample_linkage_stations(p: float) -> void:
	var hit := contact_beat(event, "clockwork")
	for i in range(drive_links.size()):
		var shift := float(i) * 0.018
		var travel := 0.0
		match event:
			"castle":
				# Opposing pairs engage on alternate tracks.
				shift = float(i % 2) * 0.10
				travel = phase(p, 0.27 + shift, 0.46 + shift) * (1.0 - phase(p, 0.76 + shift * 0.5, 0.94))
			"promotion":
				travel = phase(p, 0.30 + shift, hit + shift) * (1.0 - phase(p, 0.77 + shift, 0.96))
			"capture_rook":
				# A heavy compression travels around the four bearings.
				travel = pulse(p, hit - 0.09 + shift, hit + shift, 0.84 + shift * 0.5)
			"capture_queen":
				# Opposite banks open together, then release in two steps.
				shift = float(i % 2) * 0.028
				travel = phase(p, hit - 0.10 + shift, hit + shift) * (1.0 - phase(p, 0.73 + shift, 0.92))
			_:
				travel = phase(p, 0.36 + shift, hit + shift) * (1.0 - phase(p, 0.80 + shift, 0.98))
		var link: Dictionary = drive_links[i]
		(link.slider as Node3D).position.z = 1.58 + travel * 0.21
		(link.pinion as Node3D).rotation.y = -travel * 0.21 / 0.13

## Each guardian has a stationary housing and radial hinged assemblies.
## Parts are batched by finish, with only the hinges and wheel animated.
func _guardian(symbol: String, light_side: bool) -> Dictionary:
	var kind := symbol if symbol in ["P", "N", "B", "R", "Q", "K"] else "P"
	if _sculpted_guardians_enabled:
		var path := FilmAssets.sculpture_path("clockwork", kind)
		if not path.is_empty() and ResourceLoader.exists(path):
			# register_identity replaces all legacy children with the sculpted
			# guardian. Avoid constructing and animating those hidden meshes.
			return {"root": group(self), "kind": kind, "sculpted_only": true}
	var root := group(self)
	var body := {}
	var shell := pale if light_side else iron
	var width: float = {"P": 0.70, "N": 0.67, "B": 0.52, "R": 0.97, "Q": 0.74, "K": 0.79}[kind]
	var height: float = {"P": 0.59, "N": 0.85, "B": 1.00, "R": 0.67, "Q": 0.93, "K": 1.10}[kind]
	_stamp(body, dark, disc, Vector3(0, 0.08, 0), Vector3(width + 0.32, 0.16, width + 0.32))
	_stamp(body, brass, disc, Vector3(0, 0.17, 0), Vector3(width + 0.27, 0.045, width + 0.27))
	_stamp(body, shell, disc, Vector3(0, 0.24, 0), Vector3(width + 0.14, 0.11, width + 0.14))
	# The narrow spine leaves the mechanism exposed between the cast cheek plates.
	_stamp(body, dark, disc, Vector3(0, 0.31 + height * 0.5, 0), Vector3(width * 0.40, height, width * 0.40))
	var cheeks: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		# Each cast cheek opens on a low hinge, revealing the drive train.
		var cheek := group(root, Vector3(side * width * 0.28, 0.32, -0.055))
		cheeks.append(cheek)
		var plate := {}
		_stamp(plate, shell, hull_shape, Vector3(0, height * 0.52, 0),
			Vector3(width * 0.28, height * 0.93, width * 0.72), Vector3(-0.10, 0, side * -0.06))
		_stamp(plate, copper, hull_shape, Vector3(0, height * 0.50, -width * 0.25),
			Vector3(width * 0.20, height * 0.73, width * 0.21), Vector3(-0.12, 0, 0))
		# Recessed fluting, edge strips and slotted fasteners are part of the cast.
		var outer := side * width * 0.145
		for j in range(3):
			var z := (float(j) - 1.0) * width * 0.14
			_stamp(plate, dark, cube, Vector3(outer, height * 0.50, z),
				Vector3(0.012, height * 0.38, 0.026), Vector3(0.10, 0, 0))
		for y: float in [0.23, 0.78]:
			_stamp(plate, brass, disc, Vector3(outer, height * y, -0.025),
				Vector3(0.070, 0.033, 0.070), Vector3(0, 0, PI * 0.5))
			_stamp(plate, dark, cube, Vector3(outer + side * 0.019, height * y, -0.025),
				Vector3(0.010, 0.012, 0.044), Vector3(0.35, 0, 0))
		_stamp(plate, brass, disc, Vector3.ZERO, Vector3(0.17, 0.11, 0.17), Vector3(0, 0, PI * 0.5))
		_emit(cheek, plate)
		for part_node in cheek.get_children():
			if part_node is MeshInstance3D:
				(part_node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_stamp(body, copper, disc, Vector3(0, 0.33 + height, 0), Vector3(width * 0.62, 0.10, width * 0.62))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		_stamp(body, brass, cube, _polar(width * 0.39, a, 0.31 + height * 0.48),
			Vector3(0.048, height * 0.79, 0.052), Vector3(0, a, 0))
		_stamp(body, glass if i % 2 == 0 else brass, disc, _polar((width + 0.20) * 0.5, a, 0.20),
			Vector3(0.065, 0.055, 0.065))
	var top := 0.38 + height
	# Inner piston stays visible as the crown assembly rises.
	_stamp(body, copper, disc, Vector3(0, top + 0.02, 0), Vector3(width * 0.39, 0.35, width * 0.39))
	_stamp(body, brass, disc, Vector3(0, top + 0.18, 0), Vector3(width * 0.42, 0.045, width * 0.42))
	# Radial ribs and bolt heads give each housing a machined edge.
	for i in range(8):
		var a := TAU * float(i) / 8.0
		if i % 2 == 0:
			_stamp(body, copper, cube, _polar(width * 0.34, a, 0.32 + height * 0.28),
				Vector3(0.075, height * 0.23, 0.06), Vector3(0, a, 0))
		_stamp(body, brass, disc, _polar(width * 0.42, a, top - 0.09), Vector3(0.08, 0.06, 0.08))
	var head := {}
	var head_root := group(root)
	# The upper piston moves with the crown and telescopes into the fixed sleeve.
	_stamp(head, copper, disc, Vector3(0, top - 0.20, 0), Vector3(width * 0.28, 0.88, width * 0.28))
	for y: float in [-0.50, -0.37, -0.24, -0.11]:
		_stamp(head, brass, disc, Vector3(0, top + y, 0), Vector3(width * 0.32, 0.027, width * 0.32))

	match kind:
		"P":
			# Low, rounded surveying pod with a forward aperture.
			_stamp(head, shell, hull_shape, Vector3(0, top + 0.08, 0), Vector3(0.56, 0.24, 0.56))
			_stamp(head, glass, disc, Vector3(0, top + 0.18, 0), Vector3(0.29, 0.09, 0.29))
			_stamp(head, dark, cube, Vector3(0, top - 0.12, width * 0.39), Vector3(0.32, 0.19, 0.12))
			_stamp(head, glass, cube, Vector3(0, top - 0.10, width * 0.47), Vector3(0.21, 0.07, 0.04))
		"N":
			# An offset sloping snout and swept dorsal comb.
			_stamp(head, shell, hull_shape, Vector3(0, top + 0.08, 0.14), Vector3(0.42, 0.66, 0.34), Vector3(PI * 0.5 - 0.25, 0, 0))
			_stamp(head, brass, cube, Vector3(0, top - 0.01, 0.43), Vector3(0.36, 0.11, 0.18))
			_stamp(head, glass, cube, Vector3(0, top + 0.10, 0.40), Vector3(0.28, 0.07, 0.10))
			for j in range(4):
				_stamp(head, copper, cube, Vector3(0, top + 0.12 + j * 0.035, -0.13 - j * 0.095),
					Vector3(0.08, 0.27, 0.08), Vector3(-0.35, 0, 0))
		"B":
			# Open fork around a suspended, diamond-shaped escapement.
			for side: float in [-1.0, 1.0]:
				_stamp(head, shell, hull_shape, Vector3(side * 0.23, top + 0.28, 0), Vector3(0.15, 0.66, 0.20),
					Vector3(0, 0, -side * 0.33))
				_stamp(head, brass, disc, Vector3(side * 0.30, top + 0.59, 0), Vector3(0.13, 0.11, 0.13))
			_stamp(head, brass, cube, Vector3(0, top + 0.32, 0), Vector3(0.22, 0.22, 0.22), Vector3(0, 0, PI / 4))
			_stamp(head, glass, cube, Vector3(0, top + 0.32, 0.12), Vector3(0.12, 0.12, 0.045), Vector3(0, 0, PI / 4))
		"R":
			# Heavy octagonal bastion with deeply inset embrasures.
			_stamp(head, shell, hull_shape, Vector3(0, top + 0.10, 0), Vector3(1.02, 0.34, 1.02))
			for j in range(8):
				var a := TAU * float(j) / 8.0
				_stamp(head, brass, cube, _polar(0.42, a, top + 0.27), Vector3(0.22, 0.25, 0.20), Vector3(0, a, 0))
		"Q":
			# The crown collar carries a separate opening turbine.
			_stamp(head, shell, disc, Vector3(0, top + 0.10, 0), Vector3(0.43, 0.22, 0.43))
			_stamp(head, glass, disc, Vector3(0, top + 0.26, 0), Vector3(0.20, 0.22, 0.20))
		"K":
			# Paired towers and a transverse crown, with a luminous central pin.
			for side: float in [-1.0, 1.0]:
				_stamp(head, shell, hull_shape, Vector3(side * 0.24, top + 0.23, 0), Vector3(0.19, 0.52, 0.27),
					Vector3(0, 0, -side * 0.20))
				_stamp(head, brass, cube, Vector3(side * 0.24, top + 0.49, 0), Vector3(0.21, 0.10, 0.28))
			_stamp(head, brass, cube, Vector3(0, top + 0.52, 0), Vector3(0.61, 0.085, 0.19))
			_stamp(head, glass, cube, Vector3(0, top + 0.63, 0), Vector3(0.16, 0.16, 0.16), Vector3(0, 0, PI / 4))
	_emit(head_root, head)
	var crown_drive: Node3D
	var crown_instances: Array[MultiMesh] = []
	if kind == "Q":
		crown_drive = group(head_root, Vector3(0, top + 0.16, 0))
		var vanes := {}
		_stamp(vanes, copper, disc, Vector3.ZERO, Vector3(0.11, 0.10, 0.11), Vector3(0, 0, PI * 0.5))
		_beam(vanes, brass, Vector3.ZERO, Vector3(0.035, 0.39, 0), 0.045)
		_stamp(vanes, shell, hull_shape, Vector3(0.02, 0.28, 0), Vector3(0.19, 0.42, 0.10),
			Vector3(0, 0, -0.16))
		_stamp(vanes, brass, hull_shape, Vector3(-0.035, 0.29, 0.045), Vector3(0.045, 0.31, 0.04),
			Vector3(0, 0, -0.16))
		_stamp(vanes, glass, disc, Vector3(0.045, 0.47, 0), Vector3(0.065, 0.050, 0.065))
		for material: Material in vanes:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = (vanes[material] as SurfaceTool).commit()
			mm.instance_count = 6
			var blade_batch := MultiMeshInstance3D.new()
			blade_batch.multimesh = mm
			blade_batch.material_override = material
			blade_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			crown_drive.add_child(blade_batch)
			crown_instances.append(mm)
	_emit(root, body)
	for surface: Node in root.get_children():
		if surface is MeshInstance3D:
			(surface as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# The front bearing carries a separate, articulated precision mechanism.
	var axle := group(root, Vector3(0, 0.34 + height * 0.53, width * 0.41))
	axle.rotation.x = PI * 0.5
	cylinder(axle, 0.085, 0.085, 0.09, Vector3(0, 0.025, 0), glass, 12)
	var mid_y := 0.34 + height * 0.53
	# Mount the exposed train on the near front quarter, visible in profile too.
	var flank := -1.0 if actors.is_empty() else 1.0
	var mechanism_at := Vector3(flank * width * 0.40, mid_y, width * 0.40 + 0.06)
	var mount_basis := Basis(Vector3.UP, flank * PI * 0.25)
	var mounts := {}
	for side: float in [-1.0, 1.0]:
		for y: float in [-0.24, 0.24]:
			var end := mechanism_at + mount_basis * Vector3(side * 0.24, y, -0.025)
			_beam(mounts, iron, Vector3(side * width * 0.16, mid_y + y * 0.78, width * 0.10), end, 0.045)
			_stamp(mounts, brass, disc, end, Vector3(0.072, 0.045, 0.072),
				Vector3(PI * 0.5, flank * PI * 0.25, 0))
	_emit(root, mounts)
	var mechanism := Escapement.new()
	root.add_child(mechanism)
	mechanism.position = mechanism_at
	mechanism.basis = mount_basis
	mechanism.setup(kind)
	var tracer := group(axle, Vector3(0, 0.075, 0))
	var tracer_parts := {}
	var tracer_radius := (0.25 if kind in ["R", "K"] else 0.20) * 1.24
	for arc in range(3):
		for tick in range(4):
			var a := TAU * float(arc) / 3.0 + float(tick) * 0.11
			_stamp(tracer_parts, glass, cube, _polar(tracer_radius, a, 0),
				Vector3(0.030, 0.014, 0.018), Vector3(0, a, 0))
	_emit(tracer, tracer_parts)
	var side_wheels: Array[Node3D] = []
	var pinions: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var bearing := group(root, Vector3(side * width * 0.46, 0.34 + height * 0.48, -0.07))
		bearing.rotation.z = -side * PI * 0.5
		var spin := group(bearing)
		side_wheels.append(spin)
		var toothed := mesh(spin, gear_shape, Vector3.ZERO, brass)
		var gear_radius := minf(width * 0.28, height * 0.23)
		toothed.scale = Vector3.ONE * gear_radius
		cylinder(bearing, 0.055, 0.055, 0.09, Vector3(0, 0.02, 0), copper, 12)
		var pinion := group(bearing, Vector3(gear_radius * 1.16, 0, gear_radius * 0.87))
		pinions.append(pinion)
		mesh(pinion, gear_shape, Vector3.ZERO, copper).scale = Vector3.ONE * gear_radius * 0.49
		cylinder(pinion, 0.033, 0.033, 0.065, Vector3(0, 0.01, 0), glass, 10)
	var limbs: Array[Node3D] = []
	var limb_count: int = {"P": 3, "N": 4, "B": 2, "R": 4, "Q": 6, "K": 4}[kind]
	for i in range(limb_count):
		var mount := group(root)
		mount.rotation.y = TAU * float(i) / float(limb_count) + (PI / 4 if kind == "K" else 0.0)
		var hinge := group(mount, Vector3(0, 0.36 + height * 0.28, width * 0.35))
		limbs.append(hinge)
		var part := {}
		var reach: float = {"P": 0.55, "N": 0.94, "B": 0.89, "R": 0.70, "Q": 1.04, "K": 0.84}[kind]
		var breadth: float = {"P": 0.15, "N": 0.13, "B": 0.10, "R": 0.34, "Q": 0.23, "K": 0.16}[kind]
		_stamp(part, brass, disc, Vector3.ZERO, Vector3(0.20, 0.16, 0.20), Vector3(0, 0, PI * 0.5))
		_beam(part, copper, Vector3.ZERO, Vector3(0, reach * 0.57, 0), 0.075)
		_stamp(part, shell, hull_shape, Vector3(0, reach * 0.49, 0), Vector3(breadth * 1.30, reach * 0.68, 0.15),
			Vector3(0.08 if kind == "Q" else 0.0, 0, 0))
		_stamp(part, brass, cube, Vector3(0, reach * 0.52, 0.055), Vector3(0.036, reach * 0.48, 0.035))
		if kind in ["P", "N", "K"]:
			var drop := 0.43 if kind != "K" else 0.31
			_beam(part, brass, Vector3(0, reach * 0.75, 0), Vector3(0, reach * 0.94, drop), 0.065)
			_stamp(part, copper, disc, Vector3(0, reach * 0.94, drop * 0.56),
				Vector3(0.13, 0.13, 0.13), Vector3(0, 0, PI * 0.5))
			_stamp(part, dark, cube, Vector3(0, reach * 0.94, drop), Vector3(breadth * 1.4, 0.15, 0.12))
			_stamp(part, brass, cube, Vector3(0, reach * 0.94, drop + 0.06), Vector3(breadth * 1.2, 0.11, 0.035))
		elif kind == "B":
			_beam(part, brass, Vector3(0, reach * 0.62, 0), Vector3(0, reach, 0.20), 0.05)
			_beam(part, brass, Vector3(0, reach * 0.62, 0), Vector3(0, reach, -0.20), 0.05)
			_stamp(part, glass, cube, Vector3(0, reach, 0), Vector3(0.12, 0.18, 0.12), Vector3(0, 0, PI / 4))
		elif kind == "R":
			_stamp(part, copper, cube, Vector3(0, reach * 0.87, 0), Vector3(breadth * 1.16, 0.19, 0.15))
			for j in range(3):
				_stamp(part, brass, cube, Vector3((float(j) - 1.0) * breadth * 0.38, reach * 0.99, 0),
					Vector3(0.055, 0.12, 0.16))
		else:
			_stamp(part, glass, cube, Vector3(0, reach, 0), Vector3(0.13, 0.19, 0.10), Vector3(0, 0, PI / 4))
			_stamp(part, copper, cube, Vector3(breadth * 0.38, reach * 0.66, 0), Vector3(0.055, reach * 0.43, 0.11))
		_emit(hinge, part)
	# A weighted rear escapement swings independently of the face wheel.
	var regulator := group(root, Vector3(0, top + 0.06, -width * 0.43))
	var pendulum := {}
	_stamp(pendulum, brass, disc, Vector3.ZERO, Vector3(0.13, 0.12, 0.13), Vector3(PI / 2, 0, 0))
	_beam(pendulum, copper, Vector3.ZERO, Vector3(0, -height * 0.66, 0), 0.037)
	_stamp(pendulum, brass, hull_shape, Vector3(0, -height * 0.66, 0),
		Vector3(0.19, height * 0.23, 0.12), Vector3(0, 0, PI))
	_stamp(pendulum, glass, cube, Vector3(0, -height * 0.66, -0.07),
		Vector3(0.085, 0.085, 0.035), Vector3(0, 0, PI / 4))
	_emit(regulator, pendulum)
	var spark := MultiMeshInstance3D.new()
	var spark_mesh := MultiMesh.new()
	spark_mesh.transform_format = MultiMesh.TRANSFORM_3D
	spark_mesh.mesh = cube
	spark_mesh.instance_count = 16
	spark_mesh.visible_instance_count = 0
	spark.multimesh = spark_mesh
	spark.material_override = glass
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spark)
	var velocity: Array[Vector3] = []
	for i in range(16):
		var a := float(i) * 2.39996323
		velocity.append(Vector3(cos(a) * (0.5 + _noise(i + 12)), 0.65 + _noise(i + 41),
			sin(a) * (0.5 + _noise(i + 23))))
	return {"root": root, "limbs": limbs, "escapement": mechanism, "side_wheels": side_wheels,
		"pinions": pinions, "cheeks": cheeks, "head": head_root, "tracer": tracer,
		"regulator": regulator,
		"crown_drive": crown_drive, "crown_instances": crown_instances,
		"spark": spark, "velocity": velocity, "width": width, "height": height, "kind": kind}

func _pose_guardian(actor: Dictionary, unfold: float, action: float, p: float) -> void:
	if bool(actor.get("sculpted_only", false)):
		return
	var limbs: Array = actor.limbs
	var kind: String = actor.kind
	(actor.regulator as Node3D).rotation.z = (sin(p * TAU * (2.5 if kind == "N" else 1.6)) * 0.22
		+ action * 0.34) * unfold
	for i in range(limbs.size()):
		var hinge: Node3D = limbs[i]
		var alternation := 1.0 if i % 2 == 0 else -1.0
		var sweep: float = {"P": 1.52, "N": 1.55, "B": 1.38, "R": 1.50, "Q": 2.05, "K": 1.55}[kind]
		var stagger := smoothstep(float(i) * 0.035, 0.76 + float(i) * 0.035, unfold)
		hinge.rotation.x = 0.08 + stagger * sweep + action * unfold * alternation * (0.16 if kind in ["R", "K"] else 0.32)
		hinge.rotation.z = unfold * (0.12 if kind == "Q" else 0.0)
		if kind == "N":
			hinge.rotation.x += action * sin(p * TAU * 3.0 + float(i) * PI) * 0.23
	var angle := p * TAU * (2.8 if kind in ["Q", "N"] else 1.5) + action * TAU * 0.35
	(actor.escapement as Node3D).call("sample", unfold, action, p)
	var sides: Array = actor.side_wheels
	for i in range(sides.size()):
		(sides[i] as Node3D).rotation.y = -angle * (1.0 if i == 0 else -1.0)
		(actor.pinions[i] as Node3D).rotation.y = (sides[i] as Node3D).rotation.y * -2.0 + PI / 12.0
	var cheeks: Array = actor.cheeks
	for i in range(cheeks.size()):
		var side := -1.0 if i == 0 else 1.0
		(cheeks[i] as Node3D).rotation.z = -side * unfold * (0.83 + action * 0.07)
	var head: Node3D = actor.head
	head.position.y = unfold * (0.47 if kind in ["B", "Q", "K"] else 0.26)
	head.rotation.y = action * (0.38 if kind == "N" else (0.55 if kind == "Q" else 0.15))
	if kind == "Q":
		(actor.crown_drive as Node3D).rotation.y = p * TAU * 0.72 + action * 0.65
		var batches: Array = actor.crown_instances
		for i in range(6):
			var radial := Basis(Vector3.UP, TAU * float(i) / 6.0)
			var opening := 0.08 + unfold * (0.93 + 0.055 * sin(p * TAU * 3.0 + float(i)))
			var blade_pose := Transform3D(radial * Basis(Vector3.RIGHT, opening), radial * Vector3(0, 0, 0.19))
			for mm: MultiMesh in batches:
				mm.set_instance_transform(i, blade_pose)
	var tracer: Node3D = actor.tracer
	tracer.visible = unfold > 0.10
	tracer.rotation.y = -angle * 0.42
	_sample_sparks(actor, unfold, action, p)

func _sample_sparks(actor: Dictionary, unfold: float, action: float, p: float) -> void:
	var spark: MultiMeshInstance3D = actor.spark
	var mm := spark.multimesh
	var power := clampf(sin(unfold * PI) + action * unfold * 0.35, 0.0, 1.0)
	mm.visible_instance_count = 16 if lights_enabled and power > 0.015 else 0
	if mm.visible_instance_count == 0:
		return
	var velocities: Array = actor.velocity
	var width: float = actor.width
	var height: float = actor.height
	for i in range(mm.visible_instance_count):
		var t := fposmod(p * 4.0 + float(i) * 0.6180339, 1.0)
		var velocity: Vector3 = velocities[i]
		var start := Vector3(signf(velocity.x) * width * 0.30, 0.35 + height * (0.35 + 0.35 * float(i % 3) / 2.0), -0.03)
		var pos := start + velocity * t * 0.35 - Vector3.UP * 0.32 * t * t
		var size := power * sin(t * PI) * (0.018 + float(i % 3) * 0.004)
		var frame := Basis(Quaternion(Vector3.UP, velocity.normalized())).scaled_local(Vector3(size, size * 3.5, size))
		mm.set_instance_transform(i, Transform3D(frame, pos))

var cage: Node3D
var cage_arms: Array[Node3D] = []
var debris: Array[MultiMeshInstance3D] = []

func _effects() -> void:
	for i in range(3):
		var node := group(self)
		wave_rings.append(node)
		ring(node, 1.0, 0.023 if i == 0 else 0.013, Vector3.ZERO, glass if i == 0 else brass)
		# Broken outer rim of the pressure wave.
		var marks := {}
		for j in range(24):
			var a := TAU * float(j) / 24.0
			_stamp(marks, brass, cube, _polar(1.08, a, 0), Vector3(0.035, 0.025, 0.10), Vector3(0, a, 0))
		_emit(node, marks)
	cage = group(self)
	ring(cage, 0.88, 0.035, Vector3(0, 0.07, 0), brass)
	for i in range(6):
		var mount := group(cage)
		mount.rotation.y = TAU * float(i) / 6.0
		var arm := group(mount, Vector3(0, 0.10, 0.88))
		cage_arms.append(arm)
		var bars := {}
		_beam(bars, copper, Vector3.ZERO, Vector3(0, 0.83, 0.035), 0.055)
		_beam(bars, copper, Vector3(0, 0.83, 0.035), Vector3(0, 1.60, 0), 0.055)
		_beam(bars, brass, Vector3(0, 1.60, 0), Vector3(0, 1.93, -0.65), 0.065)
		_beam(bars, brass, Vector3(0.035, 0.15, 0), Vector3(0.035, 1.48, 0), 0.018)
		for y: float in [0.18, 0.78, 1.48]:
			_stamp(bars, iron, disc, Vector3(0, y, 0), Vector3(0.12, 0.11, 0.12))
			_stamp(bars, brass, disc, Vector3(0, y + 0.045, 0), Vector3(0.13, 0.025, 0.13))
		_stamp(bars, iron, hull_shape, Vector3(0, 1.89, -0.59), Vector3(0.13, 0.26, 0.14),
			Vector3(-0.9, 0, 0))
		_stamp(bars, glass, disc, Vector3.ZERO, Vector3(0.17, 0.10, 0.17), Vector3(0, 0, PI / 2))
		_emit(arm, bars)
	flash = point(self, Vector3(0, 1.2, 0), Color("#71e8e3"), 1.0, 5.0)
	sweep_light = SpotLight3D.new()
	add_child(sweep_light)
	sweep_light.light_color = Color("#ffc87d")
	sweep_light.light_energy = 2.4 if lights_enabled else 0.0
	sweep_light.spot_range = 14.0
	sweep_light.spot_angle = 27.0
	sweep_light.spot_angle_attenuation = 0.75
	sweep_light.shadow_enabled = false
	# Two material batches keep the ballistic fragments inexpensive.
	for j in range(2):
		var inst := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = 28
		mm.visible_instance_count = 0
		inst.multimesh = mm
		inst.material_override = brass if j == 0 else iron
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)
		debris.append(inst)
		for k in range(28):
			var n := j * 28 + k
			var a := float(n) * 2.39996323
			var speed := 0.75 + 1.45 * _noise(n + 11)
			chips.append({
				"velocity": Vector3(cos(a) * speed, 1.4 + _noise(n + 83) * 2.6, sin(a) * speed),
				"spin": Vector3(1.0 + _noise(n + 5), 1.6 + _noise(n + 9), 2.0) * (3.0 + _noise(n + 17) * 6.0),
				"size": 0.045 + _noise(n + 29) * 0.095
			})

func _noise(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898 + 4.1414) * 43758.5453, 1.0)

## The drive is built once. Its motion is a function of film time, including
## when the director seeks or skips a scene.
func _build_drive_rig() -> void:
	drive_rig = group(self)
	if event == "castle" or event == "capture_rook":
		var tracks: Array[float] = []
		if event == "castle":
			tracks.assign([-0.45, 0.45])
		else:
			tracks.append(0.0)
		for z: float in tracks:
			var rail := {}
			for side: float in [-1.0, 1.0]:
				var edge := z + side * 0.31
				_stamp(rail, iron, cube, Vector3(-0.25, 0.15, edge), Vector3(4.55, 0.09, 0.12))
				_stamp(rail, brass, cube, Vector3(-0.25, 0.20, edge), Vector3(4.55, 0.025, 0.065))
				for j in range(25):
					var x := -2.40 + float(j) * 0.18
					_stamp(rail, copper, cube, Vector3(x, 0.20, edge + side * 0.07),
						Vector3(0.065, 0.07, 0.13))
			_emit(drive_rig, rail)
			var carriage := group(drive_rig)
			var frame := {}
			_stamp(frame, iron, cube, Vector3(0, 0.205, 0), Vector3(0.77, 0.09, 0.71))
			_stamp(frame, brass, cube, Vector3(0, 0.255, 0), Vector3(0.69, 0.025, 0.58))
			_emit(carriage, frame)
			var wheels: Array[Node3D] = []
			for x: float in [-0.27, 0.27]:
				for side: float in [-1.0, 1.0]:
					var mount := group(carriage, Vector3(x, 0.22, side * 0.36))
					mount.rotation.x = PI * 0.5
					var wheel := group(mount)
					mesh(wheel, gear_shape, Vector3.ZERO, copper).scale = Vector3.ONE * 0.09
					wheels.append(wheel)
			drive_carriages.append({"node": carriage, "wheels": wheels})
	elif event in ["capture_queen", "promotion", "mate"]:
		var centre := destination if event != "promotion" else Vector3(0, 0.13, 0)
		var collar := group(drive_rig, centre)
		drive_rotors.append(collar)
		var rim := {}
		for i in range(24):
			var a := TAU * float(i) / 24.0
			_stamp(rim, brass if i % 3 == 0 else copper, cube, _polar(0.91, a, 0.045),
				Vector3(0.12, 0.07, 0.26), Vector3(0, a, 0))
		_emit(collar, rim)
		ring(collar, 0.77, 0.033, Vector3(0, 0.05, 0), brass)
		var inner := group(collar)
		drive_rotors.append(inner)
		ring(inner, 0.58, 0.035, Vector3(0, 0.10, 0), copper)
		for i in range(6):
			var a := TAU * float(i) / 6.0
			var mount := group(inner)
			mount.rotation.y = a
			var hinge := group(mount, Vector3(0, 0.10, 0.68))
			drive_petals.append(hinge)
			var plate := {}
			_stamp(plate, iron, cube, Vector3(0, 0.09, 0), Vector3(0.22, 0.18, 0.19))
			_beam(plate, brass, Vector3.ZERO, Vector3(0, 0.54, -0.10), 0.065)
			_stamp(plate, copper, hull_shape, Vector3(0, 0.40, -0.07), Vector3(0.19, 0.45, 0.12))
			_stamp(plate, glass, disc, Vector3(0, 0.58, -0.10), Vector3(0.13, 0.08, 0.13))
			_emit(hinge, plate)

func _sample_drive_rig(p: float) -> void:
	if not is_instance_valid(drive_rig):
		return
	var engage := phase(p, 0.19, 0.34) * (1.0 - phase(p, 0.83, 0.97))
	drive_rig.visible = engage > 0.001
	drive_rig.position.y = -0.62 * (1.0 - engage)
	for i in range(drive_carriages.size()):
		var carriage: Node3D = drive_carriages[i].node
		var actor: Node3D = actors[mini(i, actors.size() - 1)].root
		carriage.position = Vector3(actor.position.x, 0, -0.45 if event == "castle" and i == 0 else (0.45 if event == "castle" else 0.0))
		for wheel: Node3D in drive_carriages[i].wheels:
			wheel.rotation.y = -(carriage.position.x + 2.40) / 0.09
	if drive_rotors.is_empty():
		return
	var outer: Node3D = drive_rotors[0]
	var inner: Node3D = drive_rotors[1]
	var lock := phase(p, 0.39, 0.65) * (1.0 - phase(p, 0.79, 0.94))
	var turn := phase(p, 0.27, 0.78)
	var direction := -1.0 if event == "capture_queen" else 1.0
	outer.rotation.y = direction * turn * TAU * 0.28
	inner.rotation.y = -direction * turn * TAU * 0.55
	if event == "promotion":
		outer.position.y = 0.13 + sin(lock * PI) * 0.18
	for i in range(drive_petals.size()):
		var petal := drive_petals[i]
		var stagger := phase(p, 0.34 + float(i) * 0.018, 0.60 + float(i) * 0.018)
		var release := 1.0 - phase(p, 0.77 + float(i) * 0.009, 0.93)
		if event == "mate":
			petal.rotation.x = (1.0 - stagger * release) * 1.32
		else:
			petal.rotation.x = stagger * release * (0.90 if event == "promotion" else -1.18)

## Accelerate into contact. Unlike smoothstep, the last frame still carries
## velocity, which is taken up by the separate recoil after the impact.
func _burst(p: float, start: float, end: float, power := 2.0) -> float:
	return pow(clampf((p - start) / maxf(end - start, 0.001), 0.0, 1.0), power)

func _place(actor: Dictionary, pos: Vector3, heading: Vector3, unfold: float, action: float, p: float,
		rise: float, tilt := 0.0) -> void:
	var root: Node3D = actor.root
	root.visible = rise > 0.001
	root.position = pos - Vector3.UP * 3.0 * (1.0 - rise)
	root.rotation = Vector3(0, atan2(heading.x, heading.z), 0)
	root.rotate_object_local(Vector3.RIGHT, tilt)
	root.scale = Vector3.ONE
	_pose_guardian(actor, unfold, action, p)

func _sample_scene(p: float) -> void:
	var rise := phase(p, 0.0, 0.08) * (1.0 - phase(p, 0.96, 1.0))
	var unfold := phase(p, 0.24, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var wind := pulse(p, 0.23, 0.39, 0.47)
	var impact := 0.0
	impact_point = destination + Vector3.UP * 0.75
	var camera_focus := Vector3(0, 1.28, 0)
	var orbit := 0.70
	match event:
		"castle":
			# The king unlocks the far carriage. The rook passes on the near
			# track, then both brakes engage at different times.
			var k := _burst(p, 0.40, 0.62, 1.55 if _film_variant == 0 else 2.0)
			var r := _burst(p, 0.46, 0.69, 1.85 if _film_variant == 0 else 1.40)
			var k_brake := pulse(p, 0.62, 0.66, 0.73)
			var r_brake := pulse(p, 0.69, 0.73, 0.79)
			var king_pos := origin.lerp(Vector3(0.90, 0.13, -0.45), k)
			king_pos += Vector3(k_brake * 0.10 - wind * 0.37, 0.16 * sin(k * PI), -0.45 * sin(k * PI))
			var rook_pos := destination.lerp(Vector3(-0.95, 0.13, 0.45), r)
			rook_pos += Vector3(-r_brake * 0.13, 0, 0.45 * sin(r * PI))
			if _film_variant == 1:
				# The near track rises in a shallow arc as the king releases it.
				rook_pos.y += sin(r * PI) * 0.23
				king_pos.z -= sin(k * PI) * 0.20
			_place(actors[0], king_pos, Vector3.RIGHT, unfold, sin(k * PI) + k_brake * 0.3,
				p, rise, wind * 0.26 - k_brake * 0.12)
			_place(actors[1], rook_pos, Vector3.LEFT, phase(p, 0.27, 0.45) * (1.0 - phase(p, 0.74, 0.91)),
				sin(r * PI) + r_brake * 0.3, p, rise, -r_brake * 0.18)
			impact = pulse(p, 0.55, 0.64, 0.80)
			impact_point = Vector3(0, 0.23, 0)
			orbit = 0.75 - 1.40 * phase(p, 0.12, 0.88)
		"promotion":
			# The pawn winds the spindle before the selected form rises.
			var lift := pulse(p, 0.32, 0.44, 0.53)
			var sink := phase(p, 0.45, 0.58)
			var emerge := _burst(p, 0.50, 0.70, 1.55)
			var latch := pulse(p, 0.70, 0.73, 0.79)
			impact_point = Vector3(0, 0.70, 0)
			_place(actors[0], Vector3(0, 0.13 + lift * 0.26, 0) - Vector3.UP * sink * 2.7, Vector3.BACK,
				phase(p, 0.10, 0.37) * (1.0 - sink), lift + sin(sink * PI), p, rise, lift * 0.13)
			_place(actors[1], Vector3(0, 0.13, 0) - Vector3.UP * (1.0 - emerge) * 2.3, Vector3.BACK,
				emerge * (1.0 - phase(p, 0.75, 0.94)), sin(emerge * PI), p, rise)
			if _film_variant == 1:
				# A second spindle cycle before the selected figure locks in.
				actors[1].root.rotate_object_local(Vector3.UP, sin(emerge * PI) * 0.55)
			impact = maxf(pulse(p, 0.48, 0.62, 0.81), latch)
			camera_focus = Vector3(0, 1.28 + 0.25 * impact, 0)
			orbit = -0.75 + 2.8 * phase(p, 0.10, 0.91)
		"capture_rook", "capture_queen":
			var queen_hit := event == "capture_queen"
			var hit := contact_beat(event, "clockwork")
			var strike := _burst(p, 0.43, hit, 2.45 if queen_hit else 2.1)
			var kind := String(actors[0].kind)
			var attacker_pos := origin.lerp(destination - Vector3(1.22, 0, 0), strike)
			attacker_pos += _approach_arc(strike, kind, queen_hit)
			var follow := phase(p, hit, hit + 0.045)
			var recoil := phase(p, hit + 0.045, hit + 0.13)
			# The heavy carriage compresses and releases in a straight line. The
			# crown sequence winds around the target before its longer return.
			var compression := follow * (1.0 - recoil)
			attacker_pos.x += compression * (0.24 if queen_hit else 0.15) - wind * 0.52
			attacker_pos.z += sin(recoil * PI) * (-0.18 if queen_hit else 0.045)
			attacker_pos.z += sin(strike * PI) * (-0.62 if queen_hit else 0.0)
			var recoil_arc := sin(recoil * PI)
			var breakage := phase(p, hit, 0.79)
			_place(actors[0], attacker_pos, Vector3.RIGHT, unfold,
				pulse(p, 0.43, hit, 0.77), p, rise, wind * 0.30 - follow * 0.19 + recoil * 0.19 + recoil_arc * 0.08)
			var victim_pos := destination + Vector3(0.32 * breakage, 0, (-0.26 if queen_hit else 0.0) * breakage)
			_place(actors[1], victim_pos, Vector3.LEFT, unfold * (1.0 - breakage),
				1.0 - breakage, p, rise * (1.0 - breakage), (1.0 if queen_hit else -1.0) * breakage * 1.3)
			impact = pulse(p, hit - 0.035, hit, 0.78)
			camera_focus = Vector3(0, 1.02, 0).lerp(destination + Vector3(-0.3, 0.85, 0), strike * 0.70)
			orbit = (1.20 if queen_hit else -0.85) + (-2.4 if queen_hit else 1.9) * phase(p, 0.12, 0.89)
		_:
			# The king is caught inside a closing six-arm escapement.
			var strike := _burst(p, 0.43, 0.65, 1.85)
			var is_capture := bool(data.get("mate_capture", false))
			var path := origin.lerp(destination - Vector3(1.0 if is_capture else 1.85, 0, 0), strike)
			path.x -= wind * 0.25
			path.z += 0.85 * sin(strike * PI)
			_place(actors[0], path, Vector3.RIGHT, unfold, pulse(p, 0.43, 0.64, 0.79), p, rise, wind * 0.18)
			var surrender := phase(p, 0.58, 0.77)
			_place(actors[1], destination, Vector3.LEFT, unfold * (1.0 - surrender * 0.82),
				1.0 - surrender, p, rise, (-0.24 if is_capture else -0.08) * surrender)
			impact = maxf(pulse(p, 0.54, 0.66, 0.81), pulse(p, 0.69, 0.73, 0.80) * 0.45)
			camera_focus = Vector3(0.45, 1.35, 0)
			orbit = -0.75 + 1.50 * phase(p, 0.12, 0.89)
	_sample_drive_rig(p)
	_sample_dial_windows(p)
	_sample_linkage_stations(p)
	_sample_hall_shutters(p)
	for i in range(role_mechanisms.size()):
		var active := i == 0 and (event in ["capture_rook", "capture_queen"] or
			(event == "mate" and bool(data.get("mate_capture", false))))
		var opening := unfold
		if event == "castle" and i == 1:
			opening = phase(p, 0.27, 0.45) * (1.0 - phase(p, 0.74, 0.91))
		elif event == "promotion":
			if i == 0:
				opening = phase(p, 0.10, 0.37) * (1.0 - phase(p, 0.45, 0.58))
			else:
				opening = _burst(p, 0.50, 0.70, 1.55) * (1.0 - phase(p, 0.75, 0.94))
		elif i == 1 and event in ["capture_rook", "capture_queen"]:
			opening *= 1.0 - phase(p, contact_beat(event, "clockwork"), 0.79)
		elif i == 1 and event == "mate":
			opening *= 1.0 - phase(p, 0.58, 0.77) * 0.82
		role_mechanisms[i].sample(p, opening, contact_beat(event, "clockwork"), active, active and _film_variant != 0)
	if strike_assembly != null:
		strike_assembly.sample(p, contact_beat(event, "clockwork"), actors[0].root, unfold)
	cage.visible = event == "mate" and rise > 0.001
	cage.position = Vector3(destination.x, destination.y - (1.0 - rise) * 2.0, destination.z)
	for i in range(cage_arms.size()):
		var arm: Node3D = cage_arms[i]
		arm.rotation.x = (1.0 - phase(p, 0.43 + float(i) * 0.009, 0.69 + float(i) * 0.009)
			* (1.0 - phase(p, 0.78, 0.93))) * 1.48
	for i in range(wave_rings.size()):
		var wave: Node3D = wave_rings[i]
		var start := (0.63 if event == "castle" else (0.59 if event == "capture_queen" else (0.55 if event == "capture_rook" else 0.60))) + float(i) * 0.036
		var t := clampf((p - start) / 0.25, 0.0, 1.0)
		wave.visible = t > 0.0 and t < 1.0
		wave.position = Vector3(impact_point.x, 0.17 + float(i) * 0.035, impact_point.z)
		var radius := 0.23 + t * (2.0 + float(i) * 0.28)
		wave.scale = Vector3(radius, 1.0, radius)
	for i in range(hall_gears.size()):
		var escapement := p + sin(p * TAU * 8.0) * 0.008
		hall_gears[i].rotation.y = escapement * TAU * (1.5 if i % 2 == 0 else -2.05)
		hall_pinions[i].rotation.y = -hall_gears[i].rotation.y * 2.0 + PI / 12.0
	var hall_open := phase(p, 0.10, 0.38) * (1.0 - phase(p, 0.79, 0.99))
	for i in range(hall_rings.size()):
		hall_rings[i].rotation.y = p * TAU * [0.18, -0.12, 0.28, -0.10][i]
		if i < 3:
			# The vault's suspended rings lift apart as the bay shutters open.
			hall_rings[i].position.y = [4.6, 10.1, 12.8][i] + hall_open * [0.62, 0.85, 0.36][i]
	_sample_debris(p)
	flash.position = impact_point + Vector3.UP * 0.28
	flash.light_energy = (0.3 + impact * 2.0) if lights_enabled else 0.0
	var sweep_angle := -1.2 + phase(p, 0.12, 0.89) * 3.7
	sweep_light.position = _polar(6.7, sweep_angle, 4.5)
	var aim := Vector3(0, 0.9, 0).lerp(impact_point, impact * 0.65)
	sweep_light.basis = Basis.looking_at((aim - sweep_light.position).normalized(), Vector3.UP)
	sweep_light.light_energy = (2.4 + impact * 0.7 + wind * 0.25) if lights_enabled else 0.0
	if lights_enabled:
		var dial_glint := pulse(p, contact_beat(event, "clockwork") - 0.025,
			contact_beat(event, "clockwork") + 0.012, 0.83)
		glass.emission_energy_multiplier = 0.32 + sin(unfold * PI) * 0.22 + impact * 0.30 + dial_glint * 0.18
	# Approach the mechanism, follow its travel from low down, then lift away
	# for the return. The contact remains in view during the fastest movement.
	var approach := pulse(p, 0.13, 0.36, 0.51)
	var close_view := pulse(p, 0.43, contact_beat(event, "clockwork"), 0.83)
	var pullback := phase(p, 0.77, 0.97)
	var shot_side := -1.0 if event in ["castle", "capture_rook"] else 1.0
	orbit += shot_side * (0.24 * approach - 0.32 * close_view + 0.16 * pullback)
	var distance := 5.75 - 0.48 * approach - 1.02 * close_view + 0.55 * pullback
	var camera_height := 1.35 + 0.85 * (1.0 - rise) + 0.52 * approach - 0.28 * close_view + 0.45 * pullback
	if event == "promotion":
		distance -= 1.35 * rise
		camera_focus.y = 0.92 + 0.55 * phase(p, 0.42, 0.70)
		camera_height += 0.32 * phase(p, 0.42, 0.70)
	elif event == "castle":
		# A slightly wider two-subject view keeps the crossing paths readable.
		distance += 0.27 * pulse(p, 0.36, 0.64, 0.85)
		camera_focus.z = 0.10 * pulse(p, 0.40, 0.62, 0.83)
	elif event == "capture_rook":
		camera_height -= 0.10 * pulse(p, 0.40, 0.55, 0.76)
	elif event == "capture_queen":
		camera_height += 0.16 * pulse(p, 0.38, 0.59, 0.81)
	elif event == "mate":
		distance += 0.30 * pulse(p, 0.49, 0.68, 0.92)
		camera_focus.y += 0.12 * pulse(p, 0.49, 0.68, 0.92)
	var eye := Vector3(sin(orbit) * distance, camera_height, cos(orbit) * distance)
	cam_at(eye, camera_focus, 44.0 - 2.0 * impact)

## The mechanism's mass changes the path. The endpoint stays fixed so the
## visible contact and the sound meet even on a seek or a skipped film.
func _approach_arc(t: float, kind: String, queen_hit: bool) -> Vector3:
	var arc := sin(t * PI)
	var height: float = {"P": 0.06, "N": 0.48, "B": 0.31, "R": 0.04, "Q": 0.32, "K": 0.12}.get(kind, 0.1)
	var side: float = {"P": 0.16, "N": 0.78, "B": -0.46, "R": 0.08, "Q": -0.85, "K": 0.22}.get(kind, 0.0)
	var curve := side * (1.0 if queen_hit else 0.58) * arc
	if kind == "N":
		curve += sin(t * TAU) * arc * 0.22
	if _film_variant == 1:
		# The second style vaults around the target, then dives in. The endpoint
		# remains fixed at the audible contact.
		height *= 1.65 if kind in ["N", "B"] else 0.55
		curve = -curve * 1.55 + arc * (0.32 if kind in ["P", "R"] else -0.20)
		return Vector3(0, height * arc, curve)
	if _film_variant == 2:
		# An escapement-like double arc: wind, turn, then commit to the strike.
		return Vector3(0, height * arc * 1.12, curve + sin(t * TAU) * arc * 0.38)
	return Vector3(0, height * arc, curve)

func _sample_debris(p: float) -> void:
	var enabled := event in ["capture_rook", "capture_queen", "promotion"]
	var start := 0.55 if event == "capture_rook" else (0.59 if event == "capture_queen" else 0.51)
	var t := clampf((p - start) / 0.29, 0.0, 1.0)
	for j in range(debris.size()):
		var mm := debris[j].multimesh
		mm.visible_instance_count = 28 if enabled and t > 0.0 and t < 1.0 else 0
		for k in range(mm.visible_instance_count):
			var chip: Dictionary = chips[j * 28 + k]
			var seconds := t * 0.62
			var pos: Vector3 = impact_point + Vector3(chip.velocity) * seconds - Vector3.UP * 4.905 * seconds * seconds
			if pos.y < 0.16:
				pos.y = 0.16 + absf(sin((0.16 - pos.y) * 5.0)) * 0.06
			var size: float = float(chip.size) * (1.0 - phase(t, 0.64, 1.0))
			var local_frame := Basis.from_euler(Vector3(chip.spin) * seconds).scaled_local(Vector3(size, size * 0.62, size * 1.4))
			mm.set_instance_transform(k, Transform3D(local_frame, pos))
