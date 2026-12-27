extends Node3D
## Symbolic office visualization. Status is supplied by the dashboard.

signal agent_selected(id: String)

const IDS := ["manager", "entwickler", "pruefer", "technical_artist", "game_designer", "ui_designer", "asset_creator"]
const TITLES := ["Manager", "Entwickler", "QA · Prüfer", "Technical Artist", "Game Designer", "UI / UX", "Asset Creator"]
const POSITIONS := [
	Vector3(-4.65, 0, -3.55), Vector3(0, 0, -3.75), Vector3(4.65, 0, -3.55),
	Vector3(-4.65, 0, 0), Vector3(4.65, 0, 0),
	Vector3(-4.15, 0, 3.75), Vector3(4.15, 0, 3.75)
]
const SEATS := [
	Vector3(-1.4, 0, -0.65), Vector3(0, 0, -0.85), Vector3(1.4, 0, -0.65),
	Vector3(-1.65, 0, 0.6), Vector3(1.65, 0, 0.6),
	Vector3(-0.9, 0, 1.6), Vector3(0.9, 0, 1.6)
]
const ACCENTS := [
	Color("#e9b85d"), Color("#56b9ee"), Color("#67d7a4"), Color("#c18bff"),
	Color("#f28b75"), Color("#68dce0"), Color("#e59dcb")
]
const SKINS := [
	Color("#d99b73"), Color("#a96d48"), Color("#e7b994"), Color("#8d543c"),
	Color("#d99b76"), Color("#f0c4a0"), Color("#b87954")
]

var camera: Camera3D
var agents: Dictionary = {}
var palette: Dictionary = {}
var meshes: Dictionary = {}
var orbit_yaw := 0.56
var orbit_pitch := 0.84
var zoom := 1.0
var dragging := false
var press_at := Vector2.ZERO
var drag_distance := 0.0
var elapsed := 0.0
var selected_id := ""
var rear_wall: Node3D
var side_wall: Node3D

func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_make_palette()
	_environment()
	_build_floor()
	_build_meeting()
	for i in IDS.size():
		_build_station(i)
	_batch_static()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.near = 0.1
	camera.far = 100
	add_child(camera)
	get_viewport().size_changed.connect(_update_camera)
	_update_camera()

## Merge immutable geometry by material and shadow mode. Characters and the
## independently visible cutaway walls remain separate.
func _batch_static() -> void:
	var skip: Dictionary = {rear_wall: true, side_wall: true}
	for id in agents:
		skip[agents[id].node] = true
	_merge_group(self, skip)
	_merge_group(rear_wall, {})
	_merge_group(side_wall, {})

func _merge_group(parent: Node3D, skip: Dictionary) -> void:
	var sources: Array[MeshInstance3D] = []
	_collect_static(parent, skip, sources)
	var groups: Dictionary = {}
	for source in sources:
		if source.mesh == null or source.material_override == null:
			continue
		var key := str(source.material_override.get_instance_id()) + ":" + str(source.cast_shadow)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(source)
	var inverse := parent.global_transform.affine_inverse()
	for key in groups:
		var group: Array = groups[key]
		if group.size() < 2:
			continue
		var first: MeshInstance3D = group[0]
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for source: MeshInstance3D in group:
			var transform_in_parent := inverse * source.global_transform
			for index in source.mesh.get_surface_count():
				surface.append_from(source.mesh, index, transform_in_parent)
		surface.set_material(first.material_override)
		var combined := surface.commit()
		var instance := MeshInstance3D.new()
		instance.mesh = combined
		instance.cast_shadow = first.cast_shadow
		parent.add_child(instance)
		for source: MeshInstance3D in group:
			source.free()

func _collect_static(node: Node, skip: Dictionary, result: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if skip.has(child):
			continue
		if child is MeshInstance3D:
			result.append(child)
		else:
			_collect_static(child, skip, result)

func _make_palette() -> void:
	_mat("floor", Color("#15292d"), 0.15, 0.62)
	_mat("tile", Color("#192f34"), 0.12, 0.58)
	_mat("tile2", Color("#1c3236"), 0.10, 0.64)
	_mat("wall", Color("#23393e"), 0.18, 0.62)
	_mat("panel", Color("#30494c"), 0.20, 0.50)
	_mat("dark", Color("#101d24"), 0.22, 0.50)
	_mat("gold", Color("#a97c3b"), 0.68, 0.34)
	_mat("wood", Color("#594030"), 0.12, 0.49)
	_mat("wood2", Color("#806049"), 0.08, 0.45)
	_mat("seat", Color("#32464e"), 0.18, 0.52)
	_mat("leaf", Color("#326f5d"), 0.08, 0.68)
	_mat("leaf2", Color("#57977a"), 0.07, 0.65)
	_mat("light", Color("#75dddb"), 0.2, 0.3, 1.6)
	_mat("screen", Color("#102c36"), 0.05, 0.28, 0.28)
	_mat("hair", Color("#25202a"), 0.05, 0.7)
	_mat("white", Color("#e2d9bf"), 0.04, 0.7)

func _mat(key: String, color: Color, metal: float, rough: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	if glow > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	palette[key] = m
	return m

func _box_mesh(size: Vector3) -> Mesh:
	var key := "b" + str(size)
	if not meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		meshes[key] = m
	return meshes[key]

func _sphere_mesh(radius: float, height: float) -> Mesh:
	var key := "s" + str(radius) + ":" + str(height)
	if not meshes.has(key):
		var m := SphereMesh.new()
		m.radius = radius
		m.height = height
		m.radial_segments = 12
		m.rings = 6
		meshes[key] = m
	return meshes[key]

func _cyl_mesh(top: float, bottom: float, height: float, sides := 16) -> Mesh:
	var key := "c" + str(top) + ":" + str(bottom) + ":" + str(height) + ":" + str(sides)
	if not meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = height
		m.radial_segments = sides
		m.rings = 1
		meshes[key] = m
	return meshes[key]

func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

func _shape(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func _box(parent: Node3D, pos: Vector3, size: Vector3, key: String) -> MeshInstance3D:
	return _shape(parent, _box_mesh(size), pos, palette[key])

func _sphere(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	return _shape(parent, _sphere_mesh(radius, height), pos, mat)

func _environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c171c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b3d5d9")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-57, -31, 0)
	sun.light_color = Color("#ffdfae")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 36
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.light_color = Color("#71cddd")
	fill.light_energy = 0.45
	add_child(fill)

func _build_floor() -> void:
	_box(self, Vector3(0, -0.32, 0), Vector3(14.1, 0.5, 11.6), "dark")
	_box(self, Vector3(0, -0.13, 0), Vector3(14.18, 0.035, 11.68), "gold")
	_box(self, Vector3(0, -0.07, 0), Vector3(14, 0.12, 11.5), "floor")
	for x in 14:
		for z in 11:
			_box(self, Vector3(x - 6.5, 0.001, z - 5), Vector3(0.985, 0.015, 0.985), "tile" if (x + z) % 2 == 0 else "tile2")
	# Only the rear walls rise above desk height, keeping the interior visible.
	rear_wall = _node(self, Vector3.ZERO)
	side_wall = _node(self, Vector3.ZERO)
	_box(rear_wall, Vector3(0, 0.94, -5.66), Vector3(14, 1.9, 0.14), "wall")
	_box(side_wall, Vector3(-6.94, 0.53, 0), Vector3(0.14, 1.08, 11.5), "wall")
	_box(rear_wall, Vector3(0, 1.9, -5.66), Vector3(14.1, 0.045, 0.18), "gold")
	_box(side_wall, Vector3(-6.94, 1.09, 0), Vector3(0.18, 0.04, 11.5), "gold")
	for x in range(-6, 7, 2):
		_box(rear_wall, Vector3(x, 1.05, -5.55), Vector3(1.8, 1.35, 0.05), "panel")
		_box(rear_wall, Vector3(x, 1.69, -5.51), Vector3(1.55, 0.025, 0.035), "light")
		# Framed geometric reliefs on the rear wall.
		_box(rear_wall, Vector3(x, 1.03, -5.50), Vector3(1.34, 0.81, 0.025), "dark")
		for k in 4:
			_box(rear_wall, Vector3(x - 0.43 + k * 0.28, 0.76 + 0.065 * k, -5.475),
				Vector3(0.10, 0.20 + 0.07 * k, 0.025), "gold" if k == 3 else "panel")
	for z in [-3.6, 0.1, 3.8]:
		_box(side_wall, Vector3(-6.82, 0.63, z), Vector3(0.045, 0.73, 2.9), "panel")
	# Low partitions define departments without obscuring characters.
	for x in [-2.4, 2.4]:
		_box(self, Vector3(x, 0.20, -3.65), Vector3(0.075, 0.4, 3.45), "wall")
		_box(self, Vector3(x, 0.41, -3.65), Vector3(0.095, 0.035, 3.45), "gold")
	for x in [-6.25, 6.25]:
		for z in [-4.7, 2.1, 5.0]:
			_plant(Vector3(x, 0.02, z))

func _plant(pos: Vector3) -> void:
	var p := _node(self, pos)
	_shape(p, _cyl_mesh(0.20, 0.15, 0.34), Vector3(0, 0.17, 0), palette["wood"])
	_shape(p, _cyl_mesh(0.215, 0.215, 0.045), Vector3(0, 0.33, 0), palette["gold"])
	_shape(p, _cyl_mesh(0.018, 0.025, 0.55), Vector3(0, 0.58, 0), palette["leaf"])
	for i in 6:
		var a := TAU * float(i) / 6.0
		var leaf := _sphere(p, Vector3(cos(a) * 0.15, 0.60 + 0.09 * (i % 3), sin(a) * 0.15), 0.085, 0.34, palette["leaf2"] if i % 2 else palette["leaf"])
		leaf.rotation = Vector3(sin(a) * 0.65, 0, -cos(a) * 0.65)

func _build_meeting() -> void:
	var m := _node(self, Vector3(0, 0.02, 0.35))
	_box(m, Vector3(0, 0.02, 0), Vector3(3.9, 0.035, 3.2), "dark")
	_shape(m, _cyl_mesh(0.40, 0.48, 0.10, 24), Vector3(0, 0.10, 0), palette["gold"])
	_shape(m, _cyl_mesh(0.19, 0.27, 0.64), Vector3(0, 0.42, 0), palette["dark"])
	var rim := _shape(m, _cyl_mesh(1.22, 1.22, 0.13, 32), Vector3(0, 0.79, 0), palette["gold"])
	rim.scale = Vector3(1.1, 1, 0.72)
	var top := _shape(m, _cyl_mesh(1.20, 1.20, 0.055, 32), Vector3(0, 0.875, 0), palette["wood"])
	top.scale = Vector3(1.1, 1, 0.72)
	_shape(m, _cyl_mesh(0.24, 0.24, 0.03), Vector3(0, 0.91, 0), palette["gold"])
	_shape(m, _cyl_mesh(0.18, 0.18, 0.025), Vector3(0, 0.935, 0), palette["screen"])
	for p in SEATS:
		var chair := _node(self, p)
		_shape(chair, _cyl_mesh(0.10, 0.18, 0.32), Vector3(0, 0.19, 0), palette["dark"])
		_box(chair, Vector3(0, 0.42, 0), Vector3(0.40, 0.13, 0.40), "seat")
		_box(chair, Vector3(0, 0.65, -0.19), Vector3(0.40, 0.36, 0.08), "seat")
		chair.rotation.y = atan2(-p.x, 0.35 - p.z)

func _build_station(i: int) -> void:
	var pos: Vector3 = POSITIONS[i]
	var station := _node(self, pos)
	var accent := _mat("accent" + str(i), ACCENTS[i], 0.28, 0.36, 0.45)
	_box(station, Vector3(0, 0.024, 0.1), Vector3(2.85, 0.025, 2.5), "dark")
	_shape(station, _box_mesh(Vector3(2.7, 0.012, 0.018)), Vector3(0, 0.042, 1.31), accent)
	# Desk legs, inset edging, keyboard and screen.
	for x in [-0.88, 0.88]:
		_box(station, Vector3(x, 0.39, 0.58), Vector3(0.12, 0.72, 0.57), "dark")
	_box(station, Vector3(0, 0.77, 0.57), Vector3(2.25, 0.15, 0.91), "gold")
	_box(station, Vector3(0, 0.86, 0.57), Vector3(2.22, 0.09, 0.89), "wood").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_box(station, Vector3(0.18, 0.925, 0.38), Vector3(0.70, 0.035, 0.23), "dark")
	for k in 5:
		_box(station, Vector3(-0.09 + k * 0.13, 0.946, 0.38), Vector3(0.085, 0.012, 0.14), "panel")
	var screen := _node(station, Vector3(-0.63, 0.92, 0.65))
	screen.rotation.y = -0.22
	_box(screen, Vector3(0, 0.08, 0), Vector3(0.10, 0.16, 0.12), "dark")
	_box(screen, Vector3(0, 0.38, 0), Vector3(0.70, 0.48, 0.085), "dark")
	_shape(screen, _box_mesh(Vector3(0.62, 0.39, 0.012)), Vector3(0, 0.38, 0.049), palette["screen"])
	# Both screen and rear badge read from the orbit camera.
	_shape(screen, _box_mesh(Vector3(0.18, 0.06, 0.012)), Vector3(0, 0.38, -0.049), accent)
	for line in 3:
		_shape(screen, _box_mesh(Vector3(0.22 + 0.11 * (line % 2), 0.017, 0.012)), Vector3(-0.08, 0.49 - line * 0.09, 0.058), accent)
	_station_detail(station, i, accent)
	var seat := _node(station, Vector3(0, 0, -0.35))
	_shape(seat, _cyl_mesh(0.08, 0.23, 0.29), Vector3(0, 0.17, 0), palette["dark"])
	_box(seat, Vector3(0, 0.43, 0), Vector3(0.49, 0.13, 0.48), "seat")
	_box(seat, Vector3(0, 0.69, -0.21), Vector3(0.48, 0.46, 0.11), "seat")
	_build_person(i, pos + Vector3(0, 0, -0.34), accent)

func _station_detail(station: Node3D, i: int, accent: Material) -> void:
	var d := _node(station, Vector3(0.83, 0.925, 0.59))
	match i:
		0: # Manager's crown award
			_shape(d, _cyl_mesh(0.12, 0.15, 0.045), Vector3(0, 0.025, 0), palette["dark"])
			_shape(d, _cyl_mesh(0.11, 0.075, 0.11, 8), Vector3(0, 0.10, 0), palette["gold"])
			for j in 4:
				var a := TAU * j / 4.0
				_shape(d, _cyl_mesh(0.008, 0.035, 0.10, 6), Vector3(cos(a)*0.08, 0.19, sin(a)*0.08), palette["gold"])
		1: # Secondary development display
			_box(d, Vector3(0, 0.15, 0), Vector3(0.04, 0.30, 0.04), "dark")
			_box(d, Vector3(0, 0.33, 0), Vector3(0.39, 0.28, 0.06), "dark")
			for j in 3:
				_shape(d, _box_mesh(Vector3(0.22 - j * 0.035, 0.018, 0.012)), Vector3(-0.02, 0.41 - j*0.075, 0.04), accent)
		2: # QA checklist
			_box(d, Vector3(0, 0.015, 0), Vector3(0.27, 0.03, 0.36), "wood2")
			_box(d, Vector3(0, 0.035, 0), Vector3(0.23, 0.012, 0.30), "white")
			for j in 3:
				_shape(d, _box_mesh(Vector3(0.13, 0.01, 0.018)), Vector3(0.025, 0.045, -0.08 + j*0.07), accent)
		3: # Material swatches
			_shape(d, _cyl_mesh(0.16, 0.16, 0.04), Vector3(0, 0.02, 0), palette["dark"])
			_sphere(d, Vector3(0, 0.17, 0), 0.13, 0.26, accent)
			_sphere(d, Vector3(0.13, 0.08, 0.11), 0.06, 0.12, palette["gold"])
		4: # Game board prototype
			_box(d, Vector3(0, 0.02, 0), Vector3(0.34, 0.04, 0.34), "wood2")
			for x in 3:
				for z in 3:
					if (x + z) % 2 == 0:
						_box(d, Vector3((x-1)*0.10, 0.045, (z-1)*0.10), Vector3(0.09, 0.012, 0.09), "dark")
			_shape(d, _cyl_mesh(0.018, 0.04, 0.12, 8), Vector3(0, 0.11, 0), accent)
		5: # UI palette cards
			for j in 3:
				_box(d, Vector3(-0.08 + j*0.07, 0.018 + j*0.012, 0), Vector3(0.16, 0.025, 0.29), "panel")
				_shape(d, _box_mesh(Vector3(0.08, 0.012, 0.11)), Vector3(-0.08 + j*0.07, 0.04 + j*0.012, 0), accent)
		6: # Miniature sculpture on a turntable
			_shape(d, _cyl_mesh(0.17, 0.17, 0.055), Vector3(0, 0.03, 0), palette["gold"])
			var sculpture := _shape(d, _cyl_mesh(0.0, 0.11, 0.28, 5), Vector3(0, 0.19, 0), accent)
			sculpture.rotation.y = 0.5

func _build_person(i: int, pos: Vector3, accent: Material) -> void:
	var person := _node(self, pos)
	var skin := _mat("skin" + str(i), SKINS[i], 0, 0.68)
	var jacket := _mat("jacket" + str(i), ACCENTS[i].darkened(0.53), 0.12, 0.57)
	_shape(person, _cyl_mesh(0.19, 0.22, 0.46, 12), Vector3(0, 0.78, 0), jacket).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_shape(person, _box_mesh(Vector3(0.08, 0.27, 0.035)), Vector3(0, 0.84, 0.18), accent)
	for side in [-1, 1]:
		_box(person, Vector3(side * 0.10, 0.40, 0.12), Vector3(0.15, 0.23, 0.32), "dark")
		_box(person, Vector3(side * 0.10, 0.18, 0.24), Vector3(0.14, 0.32, 0.15), "dark")
		_box(person, Vector3(side * 0.10, 0.055, 0.30), Vector3(0.15, 0.10, 0.27), "dark")
	var head := _node(person, Vector3(0, 1.09, 0))
	_sphere(head, Vector3(0, 0.12, 0.015), 0.19, 0.37, skin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var hair := _sphere(head, Vector3(0, 0.25, -0.035), 0.197, 0.18, palette["hair"])
	hair.scale.z = 1.08
	if i % 3 == 1:
		_sphere(head, Vector3(0, 0.16, -0.17), 0.12, 0.30, palette["hair"])
	if i == 0 or i == 2:
		for side in [-1, 1]:
			_box(head, Vector3(side * 0.08, 0.13, 0.17), Vector3(0.12, 0.055, 0.035), "gold")
	else:
		for side in [-1, 1]:
			_sphere(head, Vector3(side * 0.066, 0.14, 0.18), 0.022, 0.04, palette["dark"])
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var arm := _node(person, Vector3(side * 0.19, 0.95, 0))
		_shape(arm, _cyl_mesh(0.075, 0.065, 0.30, 10), Vector3(0, -0.14, 0.05), jacket)
		_shape(arm, _cyl_mesh(0.06, 0.055, 0.23, 10), Vector3(0, -0.24, 0.22), jacket).rotation.x = PI / 2.0
		_sphere(arm, Vector3(0, -0.24, 0.34), 0.062, 0.10, skin)
		arms.append(arm)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.38
	ring_mesh.outer_radius = 0.41
	var ring := _shape(person, ring_mesh, Vector3(0, 0.05, 0), accent)
	var select_mesh := TorusMesh.new()
	select_mesh.inner_radius = 0.47
	select_mesh.outer_radius = 0.49
	var selection := _shape(person, select_mesh, Vector3(0, 0.055, 0), palette["light"])
	selection.visible = false
	var label := Label3D.new()
	label.text = TITLES[i] + "\nUnbekannt"
	label.font_size = 34
	label.pixel_size = 0.0065
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = ACCENTS[i].lightened(0.22)
	label.outline_modulate = Color("#0b171b")
	label.outline_size = 9
	label.no_depth_test = true
	label.position = Vector3(0, 1.78, 0)
	person.add_child(label)
	agents[IDS[i]] = {"node": person, "head": head, "arms": arms, "ring": ring, "label": label, "selection": selection,
		"status": "unknown", "stale": false, "home": pos, "seat": SEATS[i], "index": i,
		"phase": float(i) * 1.9}

func set_selected_agent(id: String) -> void:
	selected_id = id if agents.has(id) else ""
	for agent_id in agents:
		agents[agent_id].selection.visible = agent_id == selected_id

func set_agent_state(id: String, status: String, stale: bool, revision: String = "", handoff_to: String = "") -> void:
	if not agents.has(id):
		return
	var a: Dictionary = agents[id]
	if a.status == status and a.stale == stale and a.get("revision", "") == revision and a.get("handoff_to", "") == handoff_to:
		return
	a.revision = revision
	a.handoff_to = handoff_to
	a.status = status
	a.stale = stale
	a.phase = 0.0
	var words := {"working": "Arbeitet", "waiting": "Wartet", "meeting": "Übergabe",
		"done": "Fertig", "problem": "Problem", "unknown": "Unbekannt"}
	var suffix: String = words.get(status, "Unbekannt")
	if stale:
		suffix += " · alt"
	a.label.text = TITLES[a.index] + "\n" + suffix
	a.label.modulate = Color("#9aa7a7") if stale or status == "unknown" else (Color("#ff8b79") if status == "problem" else ACCENTS[a.index].lightened(0.22))

func _process(delta: float) -> void:
	elapsed += delta
	# Only a fresh, explicitly reported handoff brings its recipient to the table.
	var recipients := {}
	for id in agents:
		var sender: Dictionary = agents[id]
		var recipient: String = sender.get("handoff_to", "")
		if sender.status == "meeting" and not sender.stale and agents.has(recipient):
			recipients[recipient] = true
	for id in agents:
		var a: Dictionary = agents[id]
		a.phase += delta
		var person: Node3D = a.node
		var active: String = a.status if not a.stale else "unknown"
		if recipients.has(id):
			active = "meeting"
		var target: Vector3 = a.seat if active == "meeting" else a.home
		person.position = person.position.move_toward(target, delta * 3.0)
		var yaw := 0.0
		if active == "meeting":
			var toward := Vector3(0, 0, 0.35) - target
			yaw = atan2(toward.x, toward.z)
		person.rotation.y = lerp_angle(person.rotation.y, yaw, minf(1, delta * 5))
		var phase: float = elapsed * 7.0 + float(a.index) * 1.9
		a.head.rotation.y = sin(elapsed * (2.1 if active == "meeting" else 0.8) + float(a.index)) * 0.17 if active != "unknown" else 0.0
		a.head.rotation.x = sin(phase) * 0.08 if active == "working" else 0
		for j in 2:
			var arm: Node3D = a.arms[j]
			arm.rotation.x = sin(phase + j * 2.5) * 0.20 if active == "working" else 0
			if active == "done" and a.phase < 2.0:
				arm.rotation.z = (1 if j == 0 else -1) * sin(a.phase * 6) * (1.0 - a.phase / 2.0) * 0.8
			else:
				arm.rotation.z = 0
		a.ring.visible = active != "unknown" or a.stale

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	var focus := Vector3(0, 0.15, 0)
	var direction := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), cos(orbit_yaw) * cos(orbit_pitch))
	camera.position = focus + direction * 25
	camera.look_at(focus, Vector3.UP)
	# Hide the nearer cutaway wall when orbiting behind the office.
	if is_instance_valid(rear_wall):
		rear_wall.visible = direction.z >= -0.02
	if is_instance_valid(side_wall):
		side_wall.visible = direction.x >= -0.02
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(0.35, viewport_size.x / maxf(1, viewport_size.y))
	camera.size = maxf(15.6, 20.0 / aspect) * zoom

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(camera):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = clampf(zoom * 0.88, 0.55, 1.8)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = clampf(zoom / 0.88, 0.55, 1.8)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				dragging = true
				press_at = event.position
				drag_distance = 0
			else:
				if dragging and event.button_index == MOUSE_BUTTON_LEFT and drag_distance < 5:
					_pick(event.position)
				dragging = false
	elif event is InputEventMouseMotion and dragging:
		drag_distance += event.relative.length()
		orbit_yaw -= event.relative.x * 0.008
		orbit_pitch = clampf(orbit_pitch + event.relative.y * 0.006, 0.40, 1.28)
		_update_camera()

func _pick(point: Vector2) -> void:
	var nearest := 42.0
	var picked := ""
	for id in IDS:
		var person: Node3D = agents[id].node
		if camera.is_position_behind(person.global_position + Vector3.UP):
			continue
		var screen := camera.unproject_position(person.global_position + Vector3.UP * 1.05)
		var distance := screen.distance_to(point)
		if distance < nearest:
			nearest = distance
			picked = id
	if picked != "":
		set_selected_agent(picked)
		agent_selected.emit(picked)
