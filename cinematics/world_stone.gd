extends "res://cinematics/world_base.gd"
## Stone vaults rise along geological faults. All motion is sampled from progress.

const Batch = preload("res://cinematics/world_material_tools.gd")
const RockShader = preload("res://stone.gdshader")
const RoomReveal := preload("res://cinematics/world_sff_reveal.gd")
var room_reveal: RoomReveal
var actors: Array[Node3D] = []
var shells: Array = []
var vault: Array[Node3D] = []
var debris: Array[Node3D] = []
var shadows: Array[MeshInstance3D] = []
var crowns: Array[Node3D] = []
var forms: Array[String] = []
var arms: Array = []
var crests: Array = []
var faults: Array[Node3D] = []
var masks: Array[Node3D] = []
var cheek_slabs: Array = []
var double_rock: Shader
var veins: Array[MeshInstance3D] = []
var chalk: Material
var basalt: Material
var strata: Material
var seam: Material
var bright: Material
var relief_pivots: Array[Node3D] = []
var strike_light: OmniLight3D
var fault_steps: Array[Node3D] = []
var fault_bases: Array[Vector3] = []
var fault_outward: Array[Vector3] = []
var pressure_beds: Array[Node3D] = []
var pressure_origins: Array[Vector3] = []
var fault_arm: Node3D
var fault_elbow: Node3D
var fault_fist: Node3D
var fault_scales: Array[Node3D] = []

func _build_scene() -> void:
	set_atmosphere(Color("#26343b"), Color("#c7b69a"), 0.39, 0.009)
	chalk = _rock_material(Color("#a99c83"))
	basalt = _rock_material(Color("#343a3a"))
	strata = _rock_material(Color("#686052"))
	seam = mat(Color("#b18a51"), 0.62, 0.42)
	bright = mat(Color("#eac18a"), 0.22, 0.48, 0.65)
	sun(Vector3(-0.55, -0.8, -0.4), Color("#ffe4bb"), 0.94)
	sun(Vector3(0.7, -0.35, 0.5), Color("#9fc5d2"), 0.42)
	strike_light = point(self, Vector3(0, 3.8, -3), Color("#f0bb78"), 1.4, 13.0)
	var scenery := group(self)
	hewn(scenery, Vector3(42, 0.55, 42), Vector3(0, -0.32, 0), basalt)
	_cliff_face(scenery)
	# Thin mineral seams run through the bedrock under the vault.
	for i in 7:
		var a := TAU * float(i) / 7.0
		var previous := Vector3(cos(a) * 3.5, -0.04, sin(a) * 3.5)
		for j in 5:
			var t := float(j + 1)
			var next := Vector3(cos(a) * (3.5 + t * 1.2) + sin(i + t * 2.0) * 0.28,
				-0.04, sin(a) * (3.5 + t * 1.2) + cos(i + t) * 0.3)
			rod(scenery, previous, next, 0.023, strata if i % 2 else seam)
			previous = next
	Batch.batch_static(scenery)
	# Fractured buttresses can slide independently along the exposed beds.
	for side in [-1, 1]:
		var fault := group(self, Vector3(side * 6.7, 0, -4.4))
		faults.append(fault)
		for layer in 5:
			var slab := hewn(fault, Vector3(2.1 + (4 - layer) * 0.26, 0.94, 2.2),
				Vector3(side * layer * 0.12, 0.5 + layer * 1.0, -layer * 0.14),
				chalk if layer % 3 == 0 else strata)
			slab.rotation.y = side * (layer - 2) * 0.06
			hewn(fault, Vector3(1.7, 0.045, 2.05), Vector3(side * layer * 0.12, 0.98 + layer, -layer * 0.14), seam)
		Batch.batch_static(fault)
	# Five movable voussoirs form the fractured vault.
	for segment in 5:
		var pivot := group(self, Vector3(0, 0, -5.0))
		vault.append(pivot)
		for j in 3:
			var k := segment * 3 + j
			var a := PI * (float(k) + 0.5) / 15.0
			var block := hewn(pivot, Vector3(1.25, 1.05, 1.5),
				Vector3(cos(a) * 5.2, sin(a) * 5.7 + 1.25, 0), chalk if k % 3 else strata)
			block.rotation.z = a - PI * 0.5
			var inset := hewn(pivot, Vector3(0.85, 0.09, 1.55), block.position, seam)
			inset.rotation.z = block.rotation.z
	# Every actor has its own rock profile, including the promoted piece.
	var captured_kind := victim if not victim.is_empty() else ("R" if event == "capture_rook" else "Q")
	var symbols := [attacker, captured_kind if event.begins_with("capture") else ("R" if event == "castle" else ("P" if event == "promotion" else "K")), promotion if event == "promotion" and promotion != "" else "Q"]
	for i in symbols.size():
		var actor := group(self)
		actors.append(actor)
		# The third slot is addressed by the promotion pose. In other events it
		# stays invisible, so an empty placeholder avoids building a full rig.
		if i == 2 and event != "promotion":
			actor.visible = false
			continue
		shadows.append(Batch.contact_shadow(self))
		var plates: Array[Node3D] = []
		shells.append(plates)
		_make_monolith(actor, String(symbols[i]), plates)
	var dark := {chalk: _rock_material(Color("#62645c")), strata: _rock_material(Color("#41443f"))}
	if not white:
		Batch.replace_materials(actors[0], dark)
		if event == "promotion":
			Batch.replace_materials(actors[2], dark)
	if (white and (event.begins_with("capture") or event == "mate")) or (not white and event == "castle"):
		Batch.replace_materials(actors[1], dark)
	for i in 22:
		var shard := group(self)
		debris.append(shard)
		var piece := cylinder(shard, 0.02, 0.15 + Batch.noise(i + 42) * 0.12, 0.35 + Batch.noise(i + 31) * 0.35, Vector3.ZERO, chalk if i % 3 else strata, 5)
		piece.rotation.z = 0.5
	for i in forms.size():
		_carved_ribs(actors[i])
	_build_fault_steps()
	_build_pressure_beds()
	_build_fault_arm()
	register_identity(actors[0], attacker, white)
	if event == "castle":
		register_identity(actors[1], "R", white)
	elif event == "promotion":
		register_identity(actors[2], promotion if not promotion.is_empty() else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		register_identity(actors[1], "K" if event == "mate" else captured_kind, not white)
	room_reveal = RoomReveal.new()
	add_child(room_reveal)
	room_reveal.configure("stone", event, int(data.get("film_variant", 0)), [chalk, basalt, strata, seam, bright], lights_enabled)

## The striking limb grows out of the lead monolith. Each overlapping plate
## retains a chipped face and a mineral seam as the elbow opens.
func _build_fault_arm() -> void:
	fault_arm = group(actors[0], Vector3(0.18, 1.03, 0.12))
	hewn(fault_arm, Vector3(0.48, 0.46, 0.50), Vector3.ZERO, basalt)
	fault_elbow = group(fault_arm, Vector3(0.38, 0, 0))
	hewn(fault_elbow, Vector3(0.64, 0.31, 0.38), Vector3(0.30, 0, 0), strata)
	for i in 3:
		var plate := group(fault_elbow, Vector3(0.10 + float(i) * 0.20, 0.03, 0))
		fault_scales.append(plate)
		hewn(plate, Vector3(0.24, 0.40, 0.45), Vector3.ZERO, chalk if i != 1 else basalt)
		hewn(plate, Vector3(0.035, 0.36, 0.46), Vector3(0.10, 0, 0), seam)
		Batch.batch_static(plate)
	fault_fist = group(fault_elbow, Vector3(0.67, 0, 0))
	hewn(fault_fist, Vector3(0.43, 0.58, 0.60), Vector3(0.14, 0, 0), basalt)
	for i in 3:
		hewn(fault_fist, Vector3(0.20, 0.18, 0.48), Vector3(0.34, -0.19 + float(i) * 0.19, 0),
			chalk if i != 1 else strata)
	Batch.batch_static(fault_fist)

func _sample_fault_arm(p: float) -> void:
	var hit := contact_beat(event, "stone")
	var raised := phase(p, 0.19, 0.40) * (1.0 - phase(p, 0.74, 0.94))
	var coil := pulse(p, 0.27, hit - 0.09, hit)
	var strike := phase(p, hit - 0.09, hit) * (1.0 - phase(p, hit + 0.05, 0.86))
	fault_arm.visible = raised > 0.001
	fault_arm.scale = Vector3.ONE * maxf(0.001, raised)
	if event == "promotion":
		fault_arm.rotation = Vector3(0, p * TAU, raised * 0.85)
	elif event == "castle":
		fault_arm.rotation = Vector3(0, -raised * 0.75, raised * 0.30)
	else:
		# Knight hooks down, bishop cuts diagonally, queen sweeps wide.
		match attacker:
			"N":
				fault_arm.rotation = Vector3(0, coil * 0.24, coil * 1.48 - strike * 0.64)
			"B":
				fault_arm.rotation = Vector3(0, -coil * 0.70, coil * 0.88 - strike * 0.30)
			"Q":
				fault_arm.rotation = Vector3(0, coil * 0.84 - strike * 0.38, coil * 0.78 - strike * 0.38)
			"R":
				fault_arm.rotation = Vector3(0, 0, coil * 0.62 - strike * 0.26)
			_:
				fault_arm.rotation = Vector3(0, -coil * 0.34, coil * 1.10 - strike * 0.46)
	fault_elbow.rotation.z = -coil * 0.58 + strike * 0.38
	fault_fist.rotation.z = -strike * 0.24
	for i in fault_scales.size():
		fault_scales[i].rotation.z = coil * float(i - 1) * 0.13

## Movable beds emerge from beneath the floor. The narrow mineral lips remain
## attached to each slab, so the opening reads as a fracture rather than light.
func _build_fault_steps() -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var radial := Vector3(cos(a), 0.0, sin(a))
		var base := radial * 1.65
		match event:
			"capture_rook":
				# Both fault banks rise behind the strike. A near bank would
				# obscure the lead figure's feet from the low contact camera.
				base = Vector3(-1.75 + float(i % 6) * 0.68, 0, -0.85 if i < 6 else -1.65)
				radial = Vector3(0, 0, -1)
			"castle":
				base = Vector3(-1.8 + float(i % 6) * 0.70, 0, -1.35 if i < 6 else 1.35)
				radial = Vector3(0, 0, -1 if i < 6 else 1)
			"capture_queen":
				base += Vector3(1.0, 0, 0)
			"mate":
				base += Vector3(1.35, 0, 0)
		var step := group(self)
		fault_steps.append(step)
		fault_bases.append(base)
		fault_outward.append(radial)
		var slab := group(step)
		slab.rotation.y = -atan2(radial.z, radial.x)
		hewn(slab, Vector3(0.64, 0.25, 0.74), Vector3(0, 0.05, 0), strata if i % 3 else chalk)
		hewn(slab, Vector3(0.60, 0.045, 0.70), Vector3(0, 0.19, 0), seam)
		hewn(slab, Vector3(0.56, 0.11, 0.66), Vector3(0, 0.26, 0), chalk if i % 2 else strata)
		Batch.batch_static(step)

func _sample_fault_steps(p: float) -> void:
	for i in fault_steps.size():
		var delay := 0.0
		var tilt := 0.0
		var displacement := 0.0
		var height := 0.0
		match event:
			"capture_rook":
				# A narrow fault travels toward the heavy target in two banks.
				delay = float(i % 6) * 0.014 + floorf(float(i) / 6.0) * 0.012
				height = phase(p, 0.47 + delay, 0.55 + delay) * (1.0 - phase(p, 0.73 + delay, 0.96))
				tilt = 0.32
				displacement = 0.20
			"capture_queen":
				# Concentric beds shear around the contact, then settle in order.
				delay = float(i) * 0.008
				height = phase(p, 0.48 + delay, 0.59 + delay) * (1.0 - phase(p, 0.73 + delay, 0.98))
				tilt = 0.42
				displacement = 0.29
			"castle":
				delay = float(i % 6) * 0.022 + floorf(float(i) / 6.0) * 0.10
				height = phase(p, 0.24 + delay, 0.39 + delay) * (1.0 - phase(p, 0.69 + delay * 0.3, 0.96))
				tilt = 0.16
				displacement = 0.10
			"promotion":
				delay = float(i) * 0.009
				height = phase(p, 0.17 + delay, 0.39 + delay) * (1.0 - phase(p, 0.70 + delay * 0.5, 0.97))
				tilt = 0.22
				displacement = -0.24
			_:
				# The vault's closing keystone pulls both banks inward.
				delay = float(i % 6) * 0.012
				height = phase(p, 0.40 + delay, 0.57 + delay) * (1.0 - phase(p, 0.76 + delay, 0.98))
				tilt = 0.28
				displacement = -0.27
		var radial := fault_outward[i]
		fault_steps[i].visible = height > 0.001
		fault_steps[i].position = fault_bases[i] + radial * (height * displacement) + Vector3.DOWN * (0.66 - height * 0.83)
		fault_steps[i].rotation = Vector3(radial.z * height * tilt, 0, -radial.x * height * tilt)

## Broad, layered overhangs frame the rear of the vault. Each has a solid
## foundation, an exposed mineral seam and a cap that can slide under load.
func _build_pressure_beds() -> void:
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var origin := Vector3(side * (4.15 + float(row) * 1.18), 0.0, -3.8 - float(row) * 1.16)
			var bed := group(self, origin)
			pressure_beds.append(bed)
			pressure_origins.append(origin)
			for layer in 3:
				var y := 0.13 + float(layer) * 0.27
				var x := side * float(layer) * 0.13
				var size := Vector3(1.02 - float(layer) * 0.11, 0.23, 1.30 - float(layer) * 0.12)
				var block := hewn(bed, size, Vector3(x, y, -float(layer) * 0.10),
					[chalk, basalt, strata][(layer + row) % 3])
				block.rotation.y = side * (0.06 + float(row) * 0.035)
				hewn(bed, Vector3(size.x * 0.90, 0.034, size.z * 0.90),
					Vector3(x, y + 0.125, -float(layer) * 0.10), seam)
			Batch.batch_static(bed)

## The displacement is keyed to the local rock beds, not to the moving actors.
## A castle slides the two banks together, while a promotion rises in courses.
func _sample_pressure_beds(p: float) -> void:
	var hit := contact_beat(event, "stone")
	for i in pressure_beds.size():
		var side := -1.0 if i < 3 else 1.0
		var row := float(i % 3)
		var load := 0.0
		var shear := 0.0
		var tilt := 0.0
		match event:
			"castle":
				load = phase(p, 0.22 + row * 0.035, 0.44 + row * 0.035)
				shear = -side * 0.38
				tilt = side * 0.06
			"promotion":
				load = phase(p, 0.19 + row * 0.065, 0.41 + row * 0.065)
				shear = side * 0.14
				tilt = side * 0.09
			"capture_rook":
				load = phase(p, hit - 0.035 + row * 0.012, hit + 0.06 + row * 0.012)
				shear = side * 0.12
				tilt = -side * 0.12
			"capture_queen":
				load = phase(p, hit - 0.05 + row * 0.024, hit + 0.08 + row * 0.024)
				shear = side * 0.45
				tilt = side * 0.24
			_:
				load = phase(p, 0.40 + row * 0.042, 0.60 + row * 0.042)
				shear = -side * 0.28
				tilt = -side * 0.13
		load *= 1.0 - phase(p, 0.77 + row * 0.018, 0.99)
		var bed := pressure_beds[i]
		bed.position = pressure_origins[i] + Vector3(shear * load, load * (0.22 + row * 0.16), -load * row * 0.06)
		bed.rotation.z = tilt * load

## Thin strata lift away from the core like hinged slabs.
func _carved_ribs(actor: Node3D) -> void:
	var collar := group(actor, Vector3(0, 0.36, 0))
	relief_pivots.append(collar)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var hinge := group(collar, Vector3(cos(a) * 0.44, 0, sin(a) * 0.44))
		hinge.rotation.y = -a
		for tier in 3:
			var slab := hewn(hinge, Vector3(0.11, 0.17, 0.27 - tier * 0.035),
				Vector3(0.045, 0.13 + tier * 0.19, 0), chalk if tier == 1 else strata)
			slab.rotation.z = -0.10
	Batch.batch_static(collar)

func _rock_material(color: Color, two_sided := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if two_sided:
		if double_rock == null:
			double_rock = Shader.new()
			double_rock.code = RockShader.code.replace("render_mode diffuse_burley,", "render_mode cull_disabled, diffuse_burley,")
		material.shader = double_rock
	else:
		material.shader = RockShader
	material.set_shader_parameter("stone_color", color)
	material.set_shader_parameter("texture_scale", 3.2)
	material.set_shader_parameter("stone_roughness", 0.82)
	material.set_shader_parameter("relief", 0.022)
	material.set_shader_parameter("world_pattern", true)
	return material

func _cliff_face(parent: Node3D) -> void:
	# Continuous eroded beds and embedded spurs are baked in local coordinates.
	# The same mineral finish crosses the rear wall, side walls and loose scree.
	const CLIFF_DIR := "res://cinematics/stone_cliffs_039/meshes/"
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://cinematics/stone_cliffs_039/cliff_surface.gdshader")
	finish.set_shader_parameter("surface_data", load(CLIFF_DIR + "surface_data.res") as Texture2D)
	finish.set_shader_parameter("dark_stone", Color("#403d37"))
	finish.set_shader_parameter("pale_stone", Color("#a39375"))
	var wall := load(CLIFF_DIR + "wall.res") as Mesh
	var scree := load(CLIFF_DIR + "scree.res") as Mesh
	mesh(parent, wall, Vector3(0, 0, -13.3), finish)
	mesh(parent, scree, Vector3(0, 0, -12.1), finish)
	for side: float in [-1.0, 1.0]:
		var side_wall := mesh(parent, wall, Vector3(side * 10.1, 0, 0), finish)
		side_wall.rotation.y = -side * PI * 0.5
		side_wall.scale = Vector3(0.54, 0.84, 0.80)
		var side_scree := mesh(parent, scree, Vector3(side * 9.0, 0, 0), finish)
		side_scree.rotation.y = -side * PI * 0.5
		side_scree.scale.x = 0.54
		for i in range(3):
			_rock_outcrop(parent, Vector3(side * (8.5 + float(i % 2) * 0.45), -0.3,
				-7.5 + float(i) * 7.0), 5.3 + float((i + (1 if side > 0 else 0)) % 3) * 0.72,
				(i + (1 if side > 0 else 0)) % 4, finish)
	for i in range(4):
		var x: float = [-9.0, -5.8, 5.2, 9.2][i]
		var height: float = [6.8, 4.5, 5.7, 7.3][i]
		_rock_outcrop(parent, Vector3(x, -0.3, -10.0 - float(i % 2) * 0.6), height, i, finish)

func _rock_outcrop(parent: Node3D, center: Vector3, height: float, seed: int, finish: Material) -> void:
	var path := "res://cinematics/stone_cliffs_039/meshes/spur_%d.res" % seed
	var spur := mesh(parent, load(path) as Mesh, center, finish)
	spur.scale = Vector3(1.0, height / (4.5 + float(seed) * 0.68), 0.78)
	spur.rotation.y = float(seed) * 0.67


func hewn(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	# A bevelled cube gives the cut blocks a readable light-catching edge.
	const KEY := "hewn_unit"
	if not _mesh_cache.has(KEY):
		var surface_builder := SurfaceTool.new()
		surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var grid := [-0.5, -0.44, 0.44, 0.5]
		for normal in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var n: Vector3 = normal
			var u := n.cross(Vector3.UP).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
			var v := n.cross(u).normalized()
			for row in 3:
				for col in 3:
					for corner in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0),
							Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
						var p: Vector3 = n * 0.5 + u * float(grid[col + int(corner.x)]) + v * float(grid[row + int(corner.y)])
						var q := p.clamp(Vector3.ONE * -0.44, Vector3.ONE * 0.44)
						var edge := (p - q).normalized()
						surface_builder.set_normal(edge)
						surface_builder.add_vertex(q + edge * 0.06)
		_mesh_cache[KEY] = surface_builder.commit()
	var block := mesh(parent, _mesh_cache[KEY], at, material)
	block.scale = size
	return block

func _make_monolith(actor: Node3D, symbol: String, plates: Array[Node3D]) -> void:
	forms.append(symbol)
	var limbs: Array[Node3D] = []
	var fins: Array[Node3D] = []
	arms.append(limbs)
	crests.append(fins)
	var mask := group(actor, Vector3(0, 1.53, 0.08))
	masks.append(mask)
	var cheeks: Array[Node3D] = []
	cheek_slabs.append(cheeks)
	hewn(mask, Vector3(0.42, 0.58, 0.35), Vector3(0, 0.25, 0.02), chalk)
	hewn(mask, Vector3(0.5, 0.10, 0.4), Vector3(0, 0.37, 0.025), basalt)
	hewn(mask, Vector3(0.58, 0.18, 0.42), Vector3(0, 0.48, 0.02), strata)
	for side in [-1, 1]:
		var cheek := hewn(mask, Vector3(0.16, 0.34, 0.27), Vector3(side * 0.23, 0.19, 0), chalk)
		cheek.rotation.z = side * 0.22
	match symbol:
		"N":
			hewn(mask, Vector3(0.52, 0.23, 0.33), Vector3(0.33, 0.24, 0), chalk).rotation.z = -0.22
			for j in 3:
				hewn(mask, Vector3(0.12, 0.40, 0.29), Vector3(-0.15 - j * 0.12, 0.45 + j * 0.08, 0), strata).rotation.z = 0.4
		"B":
			for side in [-1, 1]:
				cylinder(mask, 0.025, 0.13, 0.72, Vector3(side * 0.18, 0.67, 0), chalk, 5).rotation.z = side * -0.22
		"R":
			for j in 3:
				hewn(mask, Vector3(0.16, 0.4, 0.32), Vector3((j - 1) * 0.23, 0.52, 0), chalk)
		"Q":
			for j in 5:
				var ray := group(mask, Vector3(0, 0.43, -0.06))
				ray.rotation.z = (j - 2) * 0.26
				cylinder(ray, 0.015, 0.12, 0.65, Vector3(0, 0.32, 0), chalk, 5)
		"K":
			hewn(mask, Vector3(0.22, 0.65, 0.29), Vector3(0, 0.68, 0), chalk)
			hewn(mask, Vector3(0.7, 0.13, 0.34), Vector3(0, 0.75, 0), seam)
		_:
			cylinder(mask, 0.03, 0.25, 0.52, Vector3(0, 0.54, 0), chalk, 5)
	Batch.batch_static(mask)
	# Keep the moving hinges outside the static face batch.
	for side in [-1, 1]:
		var hinge := group(mask, Vector3(side * 0.19, 0.28, 0.17))
		cheeks.append(hinge)
		hewn(hinge, Vector3(0.16, 0.25, 0.07), Vector3(side * 0.055, -0.07, 0), strata)
		hewn(hinge, Vector3(0.13, 0.035, 0.08), Vector3(side * 0.055, -0.06, 0.025), seam)
		Batch.batch_static(hinge)
	cylinder(actor, 0.74, 0.87, 0.22, Vector3(0, 0.11, 0), basalt, 8)
	cylinder(actor, 0.7, 0.73, 0.1, Vector3(0, 0.26, 0), seam, 8)
	# Exposed mineral cuts follow the six faces of the stacked core.
	var cuts := group(actor)
	for i in 6:
		var cut := group(cuts)
		cut.rotation.y = TAU * float(i) / 6.0
		for j in 3:
			var score := hewn(cut, Vector3(0.055, 0.17, 0.055),
				Vector3(float(j - 1) * 0.085, 0.60 + absf(float(j - 1)) * 0.07, 0.50), seam)
			score.rotation.z = float(j - 1) * 0.55
	Batch.batch_static(cuts)
	for i in 4:
		var r := 0.56 - i * 0.055
		var block := cylinder(actor, r - 0.025, r, 0.28, Vector3(0, 0.45 + i * 0.27, 0), chalk if i % 2 else strata, 6)
		block.rotation.y = i * 0.12
	var top := group(actor, Vector3(0, 1.45, 0))
	crowns.append(top)
	cylinder(actor, 0.16, 0.22, 0.7, Vector3(0, 1.44, 0), strata, 6)
	match symbol:
		"N":
			for i in 5:
				var b := hewn(top, Vector3(0.45, 0.42, 0.53), Vector3(-0.1 + i * i * 0.035, i * 0.25, 0), chalk)
				b.rotation.z = -i * 0.13
			hewn(top, Vector3(0.72, 0.35, 0.52), Vector3(0.72, 1.13, 0), strata).rotation.z = -0.2
		"B":
			for side in [-1, 1]:
				var fin := cylinder(top, 0.02, 0.25, 1.18, Vector3(side * 0.23, 0.53, 0), chalk, 5)
				fin.rotation.z = side * 0.2
		"R":
			cylinder(top, 0.65, 0.46, 0.34, Vector3(0, 0.16, 0), chalk, 8)
			for i in 4:
				var a := TAU * i / 4.0
				hewn(top, Vector3(0.4, 0.46, 0.4), Vector3(cos(a) * 0.45, 0.52, sin(a) * 0.45), strata)
		"Q":
			cylinder(top, 0.64, 0.38, 0.36, Vector3(0, 0.18, 0), chalk, 8)
			for i in 5:
				var a := TAU * i / 5.0
				cylinder(top, 0.025, 0.18, 0.85, Vector3(cos(a) * 0.48, 0.68, sin(a) * 0.48), chalk, 5)
		"K":
			cylinder(top, 0.24, 0.52, 0.62, Vector3(0, 0.3, 0), chalk, 6)
			hewn(top, Vector3(0.23, 0.85, 0.28), Vector3(0, 0.88, 0), chalk)
			hewn(top, Vector3(0.83, 0.22, 0.28), Vector3(0, 1.0, 0), seam)
		_:
			cylinder(top, 0.26, 0.48, 0.34, Vector3(0, 0.16, 0), chalk, 6)
			cylinder(top, 0.15, 0.35, 0.56, Vector3(0, 0.58, 0), chalk, 5)
	# Cleaved plates unfold from the silhouette.
	for i in 6:
		var a := TAU * i / 6.0
		var plate := group(actor, Vector3(cos(a) * 0.43, 0.72, sin(a) * 0.43))
		plate.rotation.y = -a
		var slab := hewn(plate, Vector3(0.16, 0.77, 0.41), Vector3(0.08, 0, 0), strata)
		slab.rotation.z = -0.08
		plates.append(plate)
	# Heavy cleaved arms and the stepped fins of the guardian unfold from the core.
	for side in [-1, 1]:
		var arm := group(actor, Vector3(side * 0.32, 1.12, 0))
		limbs.append(arm)
		hewn(arm, Vector3(0.55, 0.44, 0.68), Vector3(side * 0.26, 0, 0), chalk)
		cylinder(arm, 0.19, 0.19, 0.45, Vector3(side * 0.52, -0.03, 0), seam, 8).rotation.x = PI * 0.5
		var elbow := group(arm, Vector3(side * 0.54, -0.03, 0))
		arm.set_meta("elbow", elbow)
		hewn(elbow, Vector3(0.68, 0.37, 0.51), Vector3(side * 0.35, -0.09, 0), strata)
		hewn(elbow, Vector3(0.39, 0.5, 0.56), Vector3(side * 0.78, -0.12, 0), chalk)
		Batch.batch_static(elbow)
		for j in 2:
			var crest := group(actor, Vector3(side * (0.17 + j * 0.18), 1.2 - j * 0.18, -0.38))
			fins.append(crest)
			for k in 3:
				var blade := hewn(crest, Vector3(0.33 - k * 0.065, 0.56, 0.25 - k * 0.035),
					Vector3(0, 0.28 + k * 0.47, 0), chalk if k % 2 == 0 else strata)
				blade.rotation.z = side * 0.09
			Batch.batch_static(crest)

func _sample_scene(p: float) -> void:
	if is_instance_valid(room_reveal):
		room_reveal.sample(p, contact_beat(event, "stone"), _target_landmark)
	_sample_fault_arm(p)
	_sample_fault_steps(p)
	_sample_pressure_beds(p)
	var emerge := phase(p, 0.24, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var is_capture := event.begins_with("capture")
	var is_castle := event == "castle"
	var is_promo := event == "promotion"
	var hit_time := 0.60 if event == "capture_queen" else (0.54 if event == "capture_rook" else 0.64)
	var wind := pulse(p, 0.25, 0.39, 0.46)
	var hit := pulse(p, hit_time - 0.018, hit_time + 0.025, 0.86)
	var recoil := sin(phase(p, hit_time, 0.84) * PI) * (1.0 - phase(p, 0.74, 0.88))
	var drive := phase(p, 0.43, hit_time)
	# Heavy stone follows a shallow start and a firm stop at the impact point.
	if is_capture or event == "mate":
		drive = pow(drive, 1.28 if attacker in ["R", "K"] else 1.10)
	# The masonry opens along bedding planes. The crown lifts first, then the
	# supporting beds slide apart; a delayed settling wave closes the vault.
	var opening := phase(p, 0.08, 0.34) * (1.0 - phase(p, 0.76, 0.98))
	for i in vault.size():
		var lag := absf(float(i) - 2.0) * 0.025
		var lift := phase(p, 0.08 + lag, 0.34 + lag) * (1.0 - phase(p, 0.75 + lag * 0.3, 0.98))
		var side := float(i) - 2.0
		vault[i].position = Vector3(side * lift * 0.20, lift * (0.50 + (2.0 - absf(side)) * 0.56), -5.0 - lift * 0.45)
		vault[i].rotation.z = side * lift * 0.035
	for i in faults.size():
		var side := -1.0 if i == 0 else 1.0
		var slip := phase(p, 0.18 + i * 0.035, 0.45 + i * 0.035) * (1.0 - phase(p, 0.72, 0.97))
		faults[i].position = Vector3(side * (6.7 + slip * 0.65), slip * 0.18, -4.4 - slip * 0.38)
		faults[i].rotation.y = side * slip * 0.06
	var x := -2.0 + (3.15 if is_capture else 1.15) * drive - wind * 0.28 - recoil * 0.12
	if is_castle:
		x = -2.0 + 2.85 * phase(p, 0.39, 0.63) - wind * 0.16
	if event == "mate":
		x = -2.0 + 3.05 * drive - wind * 0.18 - recoil * 0.14
	if is_promo:
		x = 0.0
	var arc := sin(drive * PI)
	var sidestep := 0.0
	var lift := 0.0
	if is_capture or event == "mate":
		match attacker:
			"N":
				sidestep = -0.72
				lift = 0.48
			"B":
				sidestep = 0.62
				lift = 0.17
			"Q":
				sidestep = -0.85
				lift = 0.24
			"R":
				lift = 0.04
			_:
				lift = 0.10
	# Each silhouette carries a different mass through the approach. A short
	# secondary bend makes the crown follow the body without moving the contact.
	var follow := sin(drive * TAU) * arc
	var sweep := (0.65 if is_castle else sidestep) * arc
	if is_capture or event == "mate":
		sweep += follow * (0.19 if attacker in ["N", "Q"] else 0.07)
		x += arc * (0.13 if attacker in ["B", "Q"] else 0.0)
	actors[0].position = Vector3(x, 0.03 + emerge * 0.10 + lift * arc, sweep)
	actors[0].rotation = Vector3(0, -wind * 0.14 + hit * (0.35 if event == "capture_queen" else 0.08), wind * 0.15 - recoil * 0.07)
	actors[0].scale = Vector3.ONE
	actors[0].visible = not is_promo or p < 0.60
	actors[1].visible = not is_promo and (not is_capture or p < 0.84)
	if is_castle:
		var rook_t := pow(phase(p, 0.47, 0.69), 1.25)
		actors[1].position = Vector3(1.8 - 3.4 * rook_t, 0.03 + sin(rook_t * PI) * 0.10,
			-1.35 - sin(rook_t * PI) * 0.24)
		actors[1].rotation = Vector3(0, PI * hit * 0.25 + sin(rook_t * PI) * 0.12, 0)
	else:
		var settling := phase(p, hit_time, 0.81)
		actors[1].position = Vector3(2.05 + settling * 0.62, 0.03 - settling * (2.35 if is_capture else 0.0),
			settling * (0.38 if event == "capture_queen" else 0.0))
		actors[1].rotation = Vector3(0, settling * (1.9 if event == "capture_queen" else 0.0),
			-settling * (0.85 if event == "capture_rook" else 0.30))
		actors[1].scale = Vector3.ONE * (maxf(0.015, 1.0 - phase(p, 0.63, 0.79)) if is_capture else 1.0)
	actors[2].visible = is_promo and p >= 0.60
	actors[2].position = Vector3(0, 0.03 + (1.0 - phase(p, 0.57, 0.80)) * 0.45, 0)
	actors[2].scale = Vector3.ONE
	# Only constructed rigs have matching shadow, crown and relief entries.
	for n in forms.size():
		relief_pivots[n].rotation.y = emerge * (0.14 + hit * 0.12) - wind * 0.06
		Batch.place_shadow(shadows[n], actors[n], -0.038)
		var crown := crowns[n]
		crown.position = Vector3(0, 1.45, 0)
		crown.rotation = Vector3.ZERO
		crown.scale = Vector3.ONE
		match forms[n]:
			"N":
				crown.rotation.z = -emerge * 0.42
			"B":
				crown.scale = Vector3(1.0 + emerge * 0.5, 1.0 + emerge * 0.2, 1.0)
			"R":
				crown.position.y += (phase(emerge, 0.15, 0.36) + phase(emerge, 0.42, 0.63) + phase(emerge, 0.69, 0.90)) * 0.10
			"Q":
				crown.rotation.y = emerge * 0.75
			"K":
				crown.position.y += emerge * 0.32
			_:
				crown.rotation.y = emerge * 0.4
		crown.scale *= maxf(0.07, 1.0 - emerge * 0.93)
		masks[n].visible = emerge > 0.005
		masks[n].scale = Vector3.ONE * maxf(0.001, emerge)
		masks[n].rotation.y = hit * (0.65 if event == "capture_queen" else 0.18)
		masks[n].rotation.z = -emerge * (0.38 if forms[n] == "N" else 0.04)
		for j in cheek_slabs[n].size():
			var hinge: Node3D = cheek_slabs[n][j]
			var side := -1.0 if j == 0 else 1.0
			var split := phase(emerge, 0.14 + j * 0.07, 0.78)
			hinge.rotation = Vector3(0, side * split * 0.40, side * split * (0.31 if forms[n] == "Q" else 0.18))
		for i in arms[n].size():
			var arm: Node3D = arms[n][i]
			var side := -1.0 if i == 0 else 1.0
			arm.visible = emerge > 0.005
			arm.scale = Vector3.ONE * maxf(0.001, emerge)
			var swing := hit * (0.7 if event == "capture_rook" else 0.25)
			if n == 0:
				swing += recoil * (0.30 if forms[n] in ["R", "K"] else 0.16)
			arm.rotation = Vector3(0, side * (0.18 + (hit * 0.65 if event == "capture_queen" else 0.0)), side * (0.18 + emerge * 0.6 - swing))
			var elbow: Node3D = arm.get_meta("elbow")
			elbow.rotation.z = -side * emerge * (0.72 if forms[n] == "N" else 0.28)
		for i in crests[n].size():
			var crest: Node3D = crests[n][i]
			var side := -1.0 if i < 2 else 1.0
			var rank := float(i % 2)
			crest.visible = emerge > 0.005
			crest.scale = Vector3.ONE * maxf(0.001, emerge * (0.88 + rank * 0.18))
			crest.rotation.z = -side * (0.16 + rank * 0.26 + emerge * (0.42 if forms[n] == "Q" else 0.22))
			crest.rotation.y = side * hit * (0.45 if event == "capture_queen" else 0.08)
		for i in shells[n].size():
			var plate: Node3D = shells[n][i]
			var amount := 0.28 + 0.12 * sin(i * 2.0)
			match forms[n]:
				"N": amount *= 1.9 if i % 2 else 0.55
				"B": amount *= 1.5 if i % 3 else 0.3
				"Q": amount *= 2.0
				"K": amount *= 0.5
			plate.rotation.z = -emerge * amount + recoil * sin(float(i) * 1.7) * 0.08
			plate.position.y = 0.72 + emerge * 0.19
	for i in debris.size():
		var q := pulse(p, hit_time + Batch.noise(i + 8) * 0.035, hit_time + 0.15, 0.98)
		debris[i].visible = q > 0.001 and (is_capture or is_promo or event == "mate")
		var a := TAU * Batch.noise(i + 60)
		if event == "capture_rook":
			a = -0.65 + Batch.noise(i + 60) * 1.3
		elif event == "capture_queen":
			a += q * 1.6
		debris[i].position = Vector3((1.7 if is_capture else 0.0) + cos(a) * q * 1.6, 0.35 + q * (0.5 + Batch.noise(i + 80) * 2.7), sin(a) * q * 1.3)
		debris[i].rotation = Vector3(q * i, q * 2.0, q * i * 0.7)
		debris[i].scale = Vector3.ONE * maxf(0.001, q)
	strike_light.position = Vector3(1.25 if is_capture else 0.0, 3.8 + wind * 0.35, -3.0 + hit * 0.5)
	strike_light.light_energy = (1.4 + hit * 1.55 + wind * 0.25 + opening * 0.2) * (1.0 if lights_enabled else 0.72)
	var eye := Vector3(7.8 * cos(p * TAU * 0.21) - 2.0, 3.2 + 2.5 * (1.0 - hit), 8.6 * sin(p * TAU * 0.21 + 0.86))
	match event:
		"castle":
			eye = Vector3(-6.0 + p * 12.0, 5.1 - hit, 8.5)
		"promotion":
			eye = Vector3(4.5 - p * 3.0, 1.2 + p * 3.8, 8.1 - hit * 0.7)
		"mate":
			eye = Vector3(1.5 * sin(p * PI), 2.2 + (1.0 - hit) * 2.5, 9.0 - hit * 1.5)
		"capture_rook":
			eye = Vector3(-5.0 + p * 7.0, 2.1 + (1.0 - hit) * 2.0, 8.2)
		"capture_queen":
			eye = Vector3(7.5 * cos(p * 2.0 + 1.0), 3.4 + hit * 1.8, 8.5 * sin(p * 2.0 + 1.0))
	cam_at(eye, Vector3(0, 1.8 + hit * 0.30, -0.6), 39.0 - hit * 3.0 + phase(p, 0.86, 1.0) * 3.0)
