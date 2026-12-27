extends "res://cinematics/world_base.gd"
## Frosted orangery. Glass ribs, porcelain beds and growing ice flowers.

const WCAArchitecture := preload("res://cinematics/world_wca_architecture.gd")
var wca_architecture: WCAArchitecture

var house: Node3D
var figure: Node3D
var target: Node3D
var second: Node3D
var flowers: Array[Node3D] = []
var frost: Array[Node3D] = []
var splinters: Array[Node3D] = []
var panel_mesh: ArrayMesh
var shard_mesh: ArrayMesh
var square_mesh: BoxMesh
var iron: Material
var ceramic: Material
var ice: Material
var green: Material
var gilt: Material
var frost_light: OmniLight3D
var refraction_fans: Array[Node3D] = []
var glass_leaves: Array[Node3D] = []
var action_panes: Array[Node3D] = []
var hanging_prisms: Array[Node3D] = []
var fracture_fins: Array[Node3D] = []
var fracture_core: Node3D

func spar(parent: Node3D, a: Vector3, b: Vector3, thickness: float, surface: Material) -> void:
	var direction := b - a
	if direction.length_squared() < 0.00001:
		return
	var piece := mesh(parent, square_mesh, (a + b) * 0.5, surface)
	piece.basis = Basis(Quaternion(Vector3.UP, direction.normalized())).scaled_local(Vector3(thickness, direction.length(), thickness))

func shard(parent: Node3D, at: Vector3, size: Vector3, surface: Material) -> MeshInstance3D:
	var piece := mesh(parent, shard_mesh, at, surface)
	piece.scale = size
	return piece

func ice_flower(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var flower := group(parent, at)
	for j in range(6):
		var petal := group(flower)
		petal.rotation.y = TAU * float(j) / 6.0
		var point_piece := shard(petal, Vector3(0, size * 0.17, size * 0.42), Vector3(size * 0.16, size * 0.6, size * 0.16), ice)
		point_piece.rotation.x = PI * 0.34
	shard(flower, Vector3(0, size * 0.32, 0), Vector3(size * 0.22, size * 0.62, size * 0.22), gilt)
	return flower

func make_shard_mesh() -> ArrayMesh:
	# Two offset tips and a six-sided belt give each shard sharp planar facets.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.18, 1.0, -0.07)
	var bottom := Vector3(-0.06, -1.0, 0.02)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var b := TAU * float(i + 1) / 6.0
		var v := Vector3(cos(a), 0.13, sin(a))
		var w := Vector3(cos(b), 0.13, sin(b))
		for p in [top, w, v, bottom, v, w]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()

func add_glazing() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-18.0, 18.0]:
		# End walls are framed by the same ribs as the roof.
		var a := Vector3(-10, 0, z)
		var b := Vector3(10, 0, z)
		var c := Vector3(10, 3, z)
		var d := Vector3(-10, 3, z)
		for p in [a, b, c, a, c, d]:
			st.add_vertex(p)
	for i in range(14):
		var a := PI * float(i) / 14.0
		var b := PI * float(i + 1) / 14.0
		var v := Vector3(10.0 * cos(a), 3.0 + 7.0 * sin(a), -18)
		var w := Vector3(10.0 * cos(b), 3.0 + 7.0 * sin(b), -18)
		var x := Vector3(w.x, w.y, 18)
		var y := Vector3(v.x, v.y, 18)
		for p in [v, w, x, v, x, y]:
			st.add_vertex(p)
	for x in [-10.0, 10.0]:
		var a := Vector3(x, 0, -18)
		var b := Vector3(x, 3, -18)
		var c := Vector3(x, 3, 18)
		var d := Vector3(x, 0, 18)
		for p in [a, b, c, a, c, d]:
			st.add_vertex(p)
	st.generate_normals()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.40, 0.75, 0.85, 0.085)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.12
	mesh(house, st.commit(), Vector3.ZERO, glass)

func tiled_floor() -> void:
	# Group the glazed tiles into two instanced batches.
	var tile := BoxMesh.new()
	tile.size = Vector3(0.97, 0.09, 0.97)
	for color_index in range(2):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tile
		mm.instance_count = 360
		var n := 0
		for x in range(20):
			for z in range(36):
				if (x + z) % 2 != color_index:
					continue
				mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(float(x) - 9.5, -0.025, float(z) - 17.5)))
				n += 1
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.material_override = ceramic if color_index == 0 else mat(Color("#526d70"), 0.12, 0.52)
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.add_child(batch)

func _build_scene() -> void:
	set_atmosphere(Color("#354d5b"), Color("#a5bdc6"), 0.38, 0.015)
	var daylight := sun(Vector3(-0.5, -1.0, 0.35), Color("#e3f5ff"), 0.62)
	daylight.shadow_enabled = lights_enabled
	daylight.directional_shadow_max_distance = 22.0
	shard_mesh = make_shard_mesh()
	square_mesh = BoxMesh.new()
	square_mesh.size = Vector3.ONE
	iron = mat(Color("#35535a"), 0.65, 0.42)
	ceramic = mat(Color("#718581"), 0.15, 0.47)
	ice = mat(Color("#78aab7"), 0.22, 0.24, 0.025)
	green = mat(Color("#477966"), 0.03, 0.72)
	gilt = mat(Color("#e0bd79"), 0.48, 0.29, 0.12)
	house = group(self)
	box(house, Vector3(20.3, 0.35, 36.2), Vector3(0, -0.24, 0), iron)
	tiled_floor()
	# Arched iron ribs and longitudinal rails define the winter garden.
	for j in range(10):
		var z := -18.0 + float(j) * 4.0
		for side in [-10.0, 10.0]:
			spar(house, Vector3(side, 0, z), Vector3(side, 3, z), 0.15, iron)
		for i in range(14):
			var a := PI * float(i) / 14.0
			var b := PI * float(i + 1) / 14.0
			spar(house, Vector3(10 * cos(a), 3 + 7 * sin(a), z), Vector3(10 * cos(b), 3 + 7 * sin(b), z), 0.12, iron)
	for i in range(9):
		var a := PI * float(i) / 8.0
		var x := 10.0 * cos(a)
		var y := 3.0 + 7.0 * sin(a)
		spar(house, Vector3(x, y, -18), Vector3(x, y, 18), 0.075, iron)
	for x in [-10.0, 10.0]:
		for y in [0.3, 1.6]:
			spar(house, Vector3(x, y, -18), Vector3(x, y, 18), 0.075, iron)
		# Slender diagonal glazing bars catch the light beneath the eaves.
		for j in range(9):
			var z := -18.0 + float(j) * 4.0
			spar(house, Vector3(x, 1.6, z), Vector3(x, 3.0, z + 2.0), 0.045, iron)
			spar(house, Vector3(x, 3.0, z + 2.0), Vector3(x, 1.6, z + 4.0), 0.045, iron)
	for z in [-18.0, 18.0]:
		for x in [-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0]:
			var top := 3.0 + 7.0 * sqrt(1.0 - (x*x)/100.0)
			spar(house, Vector3(x, 0.0, z), Vector3(x, top, z), 0.07, iron)
		for y in [1.5, 3.0, 5.0]:
			spar(house, Vector3(-8.0, y, z), Vector3(8.0, y, z), 0.07, iron)
		# A glazed rose window marks each end of the conservatory.
		var rose := ring(house, 2.2, 0.11, Vector3(0, 5.5, z), iron)
		rose.rotation.x = PI * 0.5
		for i in range(12):
			var angle := TAU * float(i) / 12.0
			var direction := Vector3(cos(angle), sin(angle), 0)
			var middle := Vector3(0, 5.5, z)
			spar(house, middle + direction * 0.36, middle + direction * 2.2, 0.048, iron)
			var pane := shard(house, middle + direction * 1.48, Vector3(0.18, 0.52, 0.10), ice)
			pane.rotation.z = angle - PI * 0.5
	add_glazing()
	# Porcelain beds flank the central aisle. Each plant has an icy flower.
	for side in [-1.0, 1.0]:
		for j in range(7):
			var z := -15.0 + float(j) * 5.0
			var bed := group(house, Vector3(side * 7.7, 0, z))
			box(bed, Vector3(2.8, 0.46, 3.8), Vector3(0, 0.23, 0), ceramic)
			box(bed, Vector3(2.55, 0.06, 3.52), Vector3(0, 0.47, 0), green)
			for k in range(4):
				var at := Vector3(float(k % 2) * 1.1 - 0.55, 0.48, floorf(float(k) * 0.5) * 1.7 - 0.85)
				spar(bed, at, at + Vector3.UP * 0.63, 0.055, green)
				var f := ice_flower(self, bed.position + at + Vector3.UP * 0.65, 0.47 + float((j + k) % 3) * 0.09)
				flowers.append(f)
	batch_static(house)
	# Two folding glass fans stand behind the aisle. Each leaf pivots around
	# its gilded socket and is batched independently for the opening movement.
	for side in [-1.0, 1.0]:
		var socket := Vector3(side * 4.7, 0.06, -4.8)
		cylinder(self, 0.48, 0.62, 0.22, socket + Vector3.UP * 0.10, ceramic, 12)
		cylinder(self, 0.40, 0.40, 0.07, socket + Vector3.UP * 0.23, gilt, 12)
		for i in range(5):
			var leaf := group(self, socket + Vector3.UP * 0.25)
			leaf.set_meta("side", side)
			leaf.set_meta("rank", float(i - 2))
			var pane := shard(leaf, Vector3(0, 1.02, 0), Vector3(0.20, 1.04, 0.10), ice)
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spar(leaf, Vector3.ZERO, Vector3(0, 1.93, 0.02), 0.025, gilt)
			var tip := shard(leaf, Vector3(0, 1.99, 0), Vector3(0.072, 0.16, 0.07), gilt)
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch_static(leaf)
			glass_leaves.append(leaf)
	figure = sculpture(attacker, white)
	target = sculpture(victim if not victim.is_empty() else ("K" if event == "mate" else "P"), not white)
	second = sculpture("R" if event == "castle" else (promotion if not promotion.is_empty() else "Q"), white)
	for i in range(18):
		# Keep frost along the rear arc. Foreground growth previously obscured
		# the figures and the moving glass at the moment of contact.
		var angle := PI + PI * float(i) / 17.0
		var growth := group(self)
		var radius := 2.25 + float(i % 3) * 0.34
		var center := Vector3(cos(angle) * radius, 0.02, sin(angle) * radius)
		growth.position = center
		growth.rotation.y = -angle
		growth.set_meta("delay", float(i % 3) * 0.022 + absf(cos(angle)) * 0.032)
		shard(growth, Vector3(0, 0.36, 0), Vector3(0.14, 0.53, 0.14), ice)
		var small := shard(growth, Vector3(0.2, 0.22, 0), Vector3(0.1, 0.35, 0.1), ice)
		small.rotation.z = -0.52
		var fork := shard(growth, Vector3(-0.15, 0.24, 0.03), Vector3(0.085, 0.29, 0.08), ice)
		fork.rotation.z = 0.62
		var vein := shard(growth, Vector3(-0.26, 0.36, 0.03), Vector3(0.045, 0.16, 0.04), gilt)
		vein.rotation.z = 0.72
		frost.append(growth)
	for i in range(22):
		var splinter := group(self)
		shard(splinter, Vector3.ZERO, Vector3(0.075, 0.19, 0.075), ice if i % 2 else gilt)
		splinters.append(splinter)
	frost_light = point(self, Vector3(0, 3.5, 0), Color("#c8f2ff"), 2.0, 10.0)
	for root in [figure, target, second]:
		_rime_fan(root)
		for part in root.find_children("*", "MeshInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lights_enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	register_identity(figure, attacker, white)
	if event == "castle":
		register_identity(second, "R", white)
	elif event == "promotion":
		register_identity(second, promotion if not promotion.is_empty() else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		var captured_kind := victim if not victim.is_empty() else ("R" if event == "capture_rook" else "Q")
		register_identity(target, "K" if event == "mate" else captured_kind, not white)
	_build_action_panes()
	_build_suspended_prisms()
	_build_fracture_flower()
	wca_architecture = WCAArchitecture.new()
	add_child(wca_architecture)
	wca_architecture.setup("winter", int(data.get("film_variant", 0)), event, lights_enabled)

## The impact lifts hinged plates out of the tiled ice. Each plate has a
## raised central vein and a gilt hinge, so it reads as fractured glazing.
func _build_fracture_flower() -> void:
	fracture_core = group(self)
	for i in range(10):
		var az := TAU * float(i) / 10.0
		var mount := group(fracture_core)
		mount.rotation.y = az
		var fin := group(mount, Vector3(0, 0.055, 0.42))
		fin.set_meta("rank", i)
		fracture_fins.append(fin)
		var length := 0.59 + float(i % 3) * 0.19
		var plate := shard(fin, Vector3(0, 0.015, length * 0.45),
			Vector3(0.20 + float(i % 2) * 0.04, length * 0.62, 0.085), ice)
		plate.rotation.x = PI * 0.5
		spar(fin, Vector3(0, 0.065, 0), Vector3(0, 0.045, length * 0.95), 0.018, gilt)
		var pin := shard(fin, Vector3.ZERO, Vector3(0.085, 0.065, 0.085), gilt)
		pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch_static(fin)

func _sample_fracture_flower(p: float, hit_time: float) -> void:
	if not is_instance_valid(fracture_core):
		return
	fracture_core.position = Vector3(0, 0.02, 0) if event == "promotion" else Vector3(0.95, 0.02, 0)
	if event == "castle":
		fracture_core.position.x = -0.5
	elif event == "mate":
		fracture_core.position.x = 1.42
	for fin in fracture_fins:
		var i := int(fin.get_meta("rank"))
		var delay := float(i % 5) * 0.009
		var begin := hit_time - 0.015 + delay
		if event == "promotion":
			begin = 0.46 + absf(float(i) - 4.5) * 0.012
		elif event == "castle":
			begin = 0.42 + float(i % 5) * 0.018
		var lift := phase(p, begin, begin + 0.065)
		var fold := phase(p, 0.76 + delay, 0.94 + delay)
		var rebound := sin(phase(p, begin + 0.06, begin + 0.25) * PI)
		var amount := lift * (1.0 - fold)
		fin.visible = amount > 0.001
		fin.rotation.x = -amount * (0.78 if event == "capture_rook" else 1.18) + rebound * 0.19
		fin.scale = Vector3.ONE * maxf(0.001, amount)

## Suspended conservatory prisms bend the light in a different pattern for each
## event. Their hinges sit behind the playing area, below the iron roof ribs.
func _build_suspended_prisms() -> void:
	for side in [-1.0, 1.0]:
		for row in range(2):
			var mount := Vector3(side * (4.4 + float(row) * 2.0), 4.7 - float(row) * 0.6, -8.5 - float(row) * 1.8)
			spar(self, mount, mount + Vector3.UP * 1.5, 0.045, iron)
			var collar := ring(self, 0.24, 0.035, mount, gilt)
			collar.rotation.x = PI * 0.5
			var cluster := group(self, mount)
			cluster.set_meta("side", side)
			cluster.set_meta("row", row)
			hanging_prisms.append(cluster)
			for j in range(5):
				var vane := group(cluster)
				vane.set_meta("azimuth", TAU * float(j) / 5.0)
				var crystal := shard(vane, Vector3(0, -0.65, 0), Vector3(0.13, 0.61, 0.075), ice)
				crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				spar(vane, Vector3.ZERO, Vector3(0, -0.38, 0), 0.025, gilt)
				var cap := shard(vane, Vector3(0, -1.26, 0), Vector3(0.047, 0.11, 0.047), gilt)
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				batch_static(vane)

func _sample_suspended_prisms(p: float) -> void:
	for cluster: Node3D in hanging_prisms:
		var side := float(cluster.get_meta("side"))
		var row := float(cluster.get_meta("row"))
		for j in range(cluster.get_child_count()):
			var vane := cluster.get_child(j) as Node3D
			var a := float(vane.get_meta("azimuth"))
			var rank := float(j) / 4.0
			var tilt := 0.0
			var order := rank
			match event:
				"castle":
					order = row * 0.3 + absf(cos(a)) * 0.7
					tilt = side * 0.72
				"promotion":
					order = row * 0.35 + rank * 0.65
					tilt = -0.90
				"capture_rook":
					order = row * 0.25 + rank * 0.55
					tilt = 0.95 * side
				"capture_queen":
					order = (1.0 - rank) * 0.75 + row * 0.25
					tilt = 0.78 if j % 2 == 0 else -0.78
				"mate":
					order = row * 0.3 + (1.0 - rank) * 0.7
					tilt = 0.48 * side
			var open := phase(p, 0.20 + order * 0.12, 0.43 + order * 0.10) * (1.0 - phase(p, 0.73, 0.99))
			var after := maxf(0.0, p - contact_beat(event, "winter"))
			var sway := sin(after * 63.0 - row) * exp(-after * 19.0) if after > 0.0 else 0.0
			vane.rotation = Vector3(0, a, 0)
			vane.rotate_object_local(Vector3.RIGHT, 0.12 + open * tilt + sway * 0.22)

## The near glass ribs have visible hinges. They open from the floor and fold
## back after the event; the distant greenhouse stays static and inexpensive.
func _build_action_panes() -> void:
	for i in range(7):
		var offset := float(i - 3)
		var pane := group(self, Vector3(0, 0.08, 0))
		var surface := shard(pane, Vector3(0, 0.64, 0), Vector3(0.16, 0.63, 0.075), ice)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spar(pane, Vector3.ZERO, Vector3(0, 1.24, 0), 0.018, gilt)
		for j in range(2):
			var y := 0.40 + float(j) * 0.32
			spar(pane, Vector3(0, y, 0), Vector3(0.105, y + 0.17, 0), 0.012, gilt)
			var vein := shard(pane, Vector3(-0.09, y + 0.11, 0), Vector3(0.032, 0.14, 0.035), ice)
			vein.rotation.z = 0.58
		batch_static(pane)
		pane.set_meta("offset", offset)
		action_panes.append(pane)

## Faceted rime grows from an octagonal gilded socket.
func _rime_fan(root: Node3D) -> void:
	var fan := group(root, Vector3(0, 0.39, 0))
	refraction_fans.append(fan)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		var mount := group(fan)
		mount.rotation.y = a
		var crystal := shard(mount, Vector3(0, 0.17, 0.33), Vector3(0.055, 0.25, 0.06), ice)
		crystal.rotation.x = PI * 0.31
		var vein := shard(mount, Vector3(0, 0.13, 0.39), Vector3(0.018, 0.16, 0.021), gilt)
		vein.rotation.x = PI * 0.39
	batch_static(fan)

## An articulated porcelain-and-ice sculpture. Each fin unfolds at its root.
func sculpture(kind: String, pale: bool) -> Node3D:
	var root := group(self)
	var surface := ice if pale else ceramic
	var trim := gilt if pale else green
	# Octagonal ceramic foot, inset fillet and narrow raised collar.
	cylinder(root, 0.43, 0.65, 0.19, Vector3(0, 0.11, 0), ceramic, 8)
	cylinder(root, 0.47, 0.47, 0.055, Vector3(0, 0.23, 0), trim, 8)
	cylinder(root, 0.31, 0.44, 0.15, Vector3(0, 0.33, 0), surface, 8)
	var trunk := shard(root, Vector3(-0.04, 0.83, 0), Vector3(0.23, 0.53, 0.23), surface)
	trunk.rotation.z = 0.16
	var fins: Array[Node3D] = []
	var count := 3 if kind == "P" or kind == "B" else 6
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var hinge := group(root, Vector3(-0.04, 1.0, 0))
		hinge.rotation.y = angle
		var fin := group(hinge, Vector3(0.09, 0, 0))
		var extent := 0.65
		var spread := 0.48
		match kind:
			"P":
				extent = 0.40
				spread = 0.22
			"B":
				extent = 0.82
				spread = 0.12
			"N":
				extent = 0.55 + float(i % 2)*0.13
				spread = 0.47
			"R":
				extent = 0.49
				spread = 0.25
			"Q":
				extent = 0.58 + float(i % 2)*0.12
				spread = 0.62
			_:
				extent = 0.73
				spread = 0.40
		var tip := Vector3(spread, extent, 0)
		var plate := shard(fin, tip * 0.5, Vector3(0.14, tip.length() * 0.57, 0.115), surface)
		plate.basis = Basis(Quaternion(Vector3.UP, tip.normalized())).scaled_local(Vector3(0.14, tip.length()*0.57, 0.115))
		spar(fin, Vector3.ZERO, tip*0.83, 0.018, trim)
		var barb := shard(fin, tip*0.63 + Vector3(0.11,0,0), Vector3(0.065,0.22,0.07), surface)
		barb.rotation.z = -0.5
		# The glass is reinforced by paired gilded veins. Their raised ridges
		# catch light when each fin turns toward the camera.
		for side in [-1.0, 1.0]:
			var join := tip * 0.39 + Vector3(0, 0, 0.085)
			var fork := tip * 0.67 + Vector3(side * 0.065, 0, 0.08)
			spar(fin, join, fork, 0.018, trim)
		var glint := shard(fin, tip * 0.85 + Vector3(0, 0, 0.05), Vector3(0.036, 0.11, 0.04), trim)
		glint.rotation.z = -atan2(tip.x, tip.y)
		batch_static(fin)
		hinge.set_meta("azimuth", angle)
		fins.append(hinge)
	root.set_meta("fins", fins)
	root.set_meta("kind", kind)
	if kind == "N":
		var neck := shard(root, Vector3(0.15,1.42,0), Vector3(0.20,0.43,0.19), surface)
		neck.rotation.z = -0.72
		var muzzle := shard(root, Vector3(0.4,1.57,0), Vector3(0.13,0.29,0.15), trim)
		muzzle.rotation.z = -1.18
	elif kind == "K" or kind == "R":
		shard(root, Vector3(0,1.46,0), Vector3(0.14,0.43,0.14), trim)
	return root
## The route is a continuous arc with a fixed contact endpoint. Its lateral
## bend and height are determined by the acting piece, not the victim.
func _frost_route(t: float, kind: String, end: Vector3, start: Vector3) -> Vector3:
	var arc := sin(t * PI)
	var offset := Vector3.ZERO
	match kind:
		"N":
			offset = Vector3(0, 0.72, -0.46)
			arc *= 1.0 + 0.17 * sin(t * TAU)
		"B": offset = Vector3(0, 0.24, 0.72)
		"R": offset = Vector3(0, 0.025, 0.06)
		"Q": offset = Vector3(0, 0.48, -0.85)
		"K": offset = Vector3(0, 0.13, 0.18)
		_: offset = Vector3(0, 0.13, -0.12)
	return start.lerp(end, t) + offset * arc

func _sample_scene(p: float) -> void:
	wca_architecture.sample(p, contact_beat(event, "winter"))
	_sample_suspended_prisms(p)
	_sample_fracture_flower(p, contact_beat(event, String(data.get("skin_id", "winter"))))
	var grow := phase(p, 0.24, 0.44) * (1.0 - phase(p, 0.73, 0.90))
	var hit_time := contact_beat(event, String(data.get("skin_id", "winter")))
	var wind := pulse(p, 0.23, 0.38, 0.47)
	var travel := pow(phase(p, 0.39, hit_time), 1.38)
	var impact := pulse(p, hit_time - 0.018, hit_time + 0.025, 0.86)
	var recoil := sin(phase(p, hit_time, 0.84) * PI) * (1.0 - phase(p, 0.74, 0.88))
	var release := phase(p, hit_time + 0.01, hit_time + 0.24)
	# A travelling opening runs through the hinged glass leaves. For mate the
	# sequence closes from both ends instead of opening toward the impact.
	for i in range(action_panes.size()):
		var pane := action_panes[i]
		var offset := float(pane.get_meta("offset"))
		var rank := absf(offset) / 3.0
		var order := float(i) / float(action_panes.size() - 1)
		var opening := phase(p, 0.20 + order * 0.035, 0.40 + order * 0.035)
		var fold := 1.0 - phase(p, 0.77 + order * 0.025, 0.98)
		var center := 0.85
		var tilt := -0.82 * opening * fold
		match event:
			"castle":
				center = 0.0
				opening = phase(p, 0.23 + rank * 0.10, 0.42 + rank * 0.10)
				tilt = signf(offset) * opening * fold * 0.95
			"promotion":
				center = 0.0
				opening = phase(p, 0.22 + rank * 0.07, 0.43 + rank * 0.07)
				tilt = signf(offset) * opening * fold * 0.74
			"capture_rook":
				opening = phase(p, hit_time - 0.06 + order * 0.018, hit_time + 0.07 + order * 0.018)
				tilt = (-0.20 - opening * 0.93) * fold
			"capture_queen":
				opening = phase(p, 0.30 + order * 0.045, 0.49 + order * 0.045)
				tilt = (-0.28 + opening * (0.65 if i % 2 else -0.65)) * fold
			"mate":
				opening = phase(p, 0.40 + rank * 0.065, 0.62 + rank * 0.065)
				tilt = -signf(offset) * opening * fold * 0.68
		pane.visible = opening * fold > 0.001
		pane.position = Vector3(center + offset * 0.44, 0.08, -1.32 + rank * 0.27)
		pane.rotation = Vector3(0, 0, tilt + recoil * fold * (0.13 if i % 2 else -0.13))
		pane.scale = Vector3.ONE * maxf(0.001, opening * fold)
	# The glass leaves unfold in alternating waves, then close after the action.
	for leaf in glass_leaves:
		var side := float(leaf.get_meta("side"))
		var rank := float(leaf.get_meta("rank"))
		var delay := absf(rank) * 0.018
		var open := phase(p, 0.07 + delay, 0.35 + delay) * (1.0 - phase(p, 0.75, 0.98))
		leaf.rotation.z = rank * (0.055 + open * (0.31 if event == "promotion" else 0.25)) - side * open * 0.10
	for root in [figure, target, second]:
		var fins: Array[Node3D] = root.get_meta("fins")
		var kind := String(root.get_meta("kind"))
		for i in fins.size():
			var fin := fins[i]
			var azimuth := float(fin.get_meta("azimuth"))
			var delayed := smoothstep(float(i % 3) * 0.07, 1.0, grow)
			fin.rotation = Vector3(0, azimuth, 0)
			fin.rotate_object_local(Vector3.FORWARD, (1.0-delayed)*0.72 - impact*0.18)
			fin.rotate_object_local(Vector3.UP, sin(delayed * PI) * (0.25 if kind == "Q" else 0.10))
			fin.scale = Vector3.ONE * (0.45 + delayed*0.55)
	figure.visible = true
	target.visible = event == "mate" or (event.begins_with("capture") and p < hit_time + 0.24)
	second.visible = event == "castle" or event == "promotion"
	figure.rotation = Vector3.ZERO
	target.rotation = Vector3.ZERO
	second.rotation = Vector3.ZERO
	figure.scale = Vector3.ONE
	target.scale = Vector3.ONE
	second.scale = Vector3.ONE
	match event:
		"castle":
			var king_t := phase(p, 0.38, hit_time)
			var rook_t := phase(p, 0.45, 0.74)
			figure.position = _frost_route(king_t, "K", Vector3(0.15, 0.05, 0.32), Vector3(-2.2, 0.05, 0.32))
			second.position = _frost_route(rook_t, "R", Vector3(-1.2, 0.05, -0.55), Vector3(2.6, 0.05, -0.55))
			figure.rotation.y = sin(king_t * PI) * 0.46
			second.rotation.z = sin(rook_t * PI) * 0.12
		"promotion":
			var change := phase(p, 0.51, 0.73)
			figure.position = Vector3(0, 0.05 - change * 1.8, 0)
			figure.rotation.y = change * PI * 0.5
			figure.visible = change < 0.999
			second.position = Vector3(0, 0.05 - (1.0 - change) * 1.8, 0)
			second.rotation.y = (1.0 - change) * -PI * 0.5
		"mate":
			figure.position = _frost_route(travel, attacker, Vector3(0.25, 0.05, 0.15), Vector3(-2.2, 0.05, 0.15))
			figure.rotation.y = sin(travel * PI) * 0.75 - recoil * 0.12
			target.position = Vector3(1.42, 0.05, -0.25)
			var bow := phase(p, 0.55, 0.82)
			target.rotation.z = -bow * 0.24
		_:
			figure.position = _frost_route(travel, attacker, Vector3(0.46, 0.05, 0), Vector3(-2.5, 0.05, 0))
			figure.rotation.z = -sin(travel * PI) * (0.16 if event == "capture_rook" else 0.42)
			target.position = Vector3(0.95, 0.05, 0)
			if event == "capture_rook":
				target.position += Vector3(0.40, -1.9, -0.12) * release
				target.rotation.z = -sin(release * PI) * 0.50
			else:
				target.position += Vector3(0.35, -1.9, -0.45) * release
				target.rotation.y = release * 1.75 + impact * 0.18
	if event.begins_with("capture") or event == "castle":
		figure.position.x -= wind * 0.24 + recoil * 0.10
		figure.rotation.z += wind * 0.14 - recoil * 0.07
	if event.begins_with("capture") or event == "mate":
		var arc := sin(travel * PI)
		match attacker:
			"N":
				figure.rotation.y -= arc * 0.22
			"B":
				figure.rotation.y += arc * 0.40
			"Q":
				figure.rotation.y -= arc * 0.48
			_:
				figure.rotation.z -= arc * 0.08
	for i in range(refraction_fans.size()):
		refraction_fans[i].rotation.y = grow * (0.32 + float(i) * 0.06) - wind * 0.09
		refraction_fans[i].position.y = 0.39 + grow * 0.035
	for i in range(frost.size()):
		var delay := float(frost[i].get_meta("delay"))
		var amount := phase(p, 0.24 + delay, 0.46 + delay)
		# A delayed wave runs outward through the ice after the contact.
		var ripple := pulse(p, hit_time + float(i) * 0.0015 - 0.018,
			hit_time + float(i) * 0.002 + 0.025, 0.88)
		var melt := 1.0 - phase(p, 0.83, 0.99)
		frost[i].scale = Vector3(maxf(0.001, amount * melt),
			maxf(0.001, amount * melt * (1.0 + ripple * 0.45)), maxf(0.001, amount * melt))
	for i in range(flowers.size()):
		flowers[i].rotation.y = float(i) * 0.37 + sin(p * PI) * 0.12
	var scatter := phase(p, hit_time, 0.96)
	for i in range(splinters.size()):
		var angle := float(i) * 2.39996
		splinters[i].visible = event != "castle" and p > hit_time
		splinters[i].position = Vector3(0.6 + cos(angle) * scatter * (0.7 + float(i % 4) * 0.3), 0.7 + sin(scatter * PI) * (0.4 + float(i % 5) * 0.18), sin(angle) * scatter)
		splinters[i].rotation = Vector3(angle * scatter, scatter * 2.0, scatter * 3.0)
		splinters[i].scale = Vector3.ONE * maxf(0.001, sin(scatter * PI))
	frost_light.position = Vector3(-0.7 + grow * 1.2, 3.5 + wind * 0.3, -0.5)
	frost_light.light_energy = (2.0 + impact * 2.0 + wind * 0.25) * (1.0 if lights_enabled else 0.36)
	var a := lerpf(-0.9 + p * (1.7 if event == "castle" else 1.25), -0.9, phase(p, 0.88, 1.0))
	var distance := 6.5 - impact * 1.1
	cam_at(Vector3(sin(a) * distance, 2.3 + cos(p * TAU) * 0.5, cos(a) * distance), Vector3(0, 1.0, 0), 43.0 - impact * 2.0)
