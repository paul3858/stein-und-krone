extends "res://cinematics/world_base.gd"
const RoomVariants := preload("res://cinematics/world_pja_variants_047.gd")
var film_room_variant: RoomVariants
## Glazed vessels unfold beneath the pavilion's painted folding fan.

const Batch = preload("res://cinematics/world_material_tools.gd")
const GlazeShader = preload("res://cinematics/world_porcelain_glaze.gdshader")
var vessels: Array[Node3D] = []
var petals: Array = []
var ribs: Array[Node3D] = []
var shards: Array[Node3D] = []
var shadows: Array[MeshInstance3D] = []
var crowns: Array[Node3D] = []
var forms: Array[String] = []
var wings: Array = []
var lanterns: Array[Node3D] = []
var screens: Array[Node3D] = []
var birds: Array[Node3D] = []
var collars: Array[Node3D] = []
var folding_screens: Array[Node3D] = []
var vessel_handles: Array = []
var porcelain: Material
var cobalt: Material
var gold: Material
var celadon: Material
var ink: Material
var glaze_light: OmniLight3D
var windbells: Array[Node3D] = []

## Six hinged lacquer panels unfold in two chains. Each panel is batched before
## its neighbour is attached, preserving the physical hinge hierarchy.
func _build_folding_screens() -> void:
	for side: float in [-1.0, 1.0]:
		var direction := -side
		var parent := group(self, Vector3(side * 5.9, 0.06, -4.7))
		for i in range(3):
			var panel := group(parent, Vector3(direction * 1.05, 0, 0) if i else Vector3.ZERO)
			folding_screens.append(panel)
			var x := direction * 0.525
			box(panel, Vector3(1.02, 2.85, 0.075), Vector3(x, 1.53, 0), porcelain)
			for edge: float in [0.0, 1.05]:
				cylinder(panel, 0.055, 0.055, 3.14, Vector3(direction * edge, 1.57, 0), gold, 8)
			for y: float in [0.13, 2.95]:
				box(panel, Vector3(1.07, 0.075, 0.12), Vector3(x, y, 0), cobalt)
			# Hand-painted stems and asymmetric leaves on both faces.
			for face: float in [-1.0, 1.0]:
				var z := face * 0.054
				var base := Vector3(x - direction * 0.20, 0.42, z)
				var bend := Vector3(x + direction * 0.02, 1.40, z)
				var tip := Vector3(x + direction * 0.22, 2.58, z)
				rod(panel, base, bend, 0.018, ink)
				rod(panel, bend, tip, 0.014, cobalt)
				for j in range(4):
					var stem := base.lerp(tip, 0.29 + float(j) * 0.17)
					var leaf := sphere(panel, 0.085, stem + Vector3(direction * (0.10 if j % 2 else -0.10), 0.08, 0), cobalt)
					leaf.scale = Vector3(0.52, 2.05, 0.12)
					leaf.rotation.z = direction * (0.66 if j % 2 else -0.66)
			Batch.batch_static(panel)
			parent = panel

func _build_scene() -> void:
	set_atmosphere(Color("#354952"), Color("#d6c6b0"), 0.29, 0.008)
	porcelain = _glaze(Color("#e6e2d3"))
	cobalt = mat(Color("#225382"), 0.14, 0.26)
	gold = mat(Color("#b99351"), 0.67, 0.31)
	celadon = mat(Color("#87aaa8"), 0.22, 0.26)
	ink = mat(Color("#283e57"), 0.05, 0.64)
	sun(Vector3(-0.45, -0.8, -0.42), Color("#ffe4c3"), 0.66)
	sun(Vector3(0.65, -0.4, 0.5), Color("#b4dbf2"), 0.28)
	point(self, Vector3(0, 4.5, -2.5), Color("#ffe3a8"), 0.85, 12.0)
	glaze_light = point(self, Vector3(0, 3.2, 1.0), Color("#ffe2ae"), 0.3, 5.0)
	var scenery := group(self)
	var floor_stone := mat(Color("#53696e"), 0.06, 0.82)
	# A satin finish keeps direct light from washing out the floor rosettes.
	# The vessels and screens retain their polished glaze.
	var floor_glaze := mat(Color("#718b8c"), 0.10, 0.62)
	floor_glaze.normal_scale = 0.18
	floor_glaze.clearcoat_enabled = true
	floor_glaze.clearcoat = 0.10
	floor_glaze.clearcoat_roughness = 0.55
	box(scenery, Vector3(40, 0.5, 40), Vector3(0, -0.35, 0), floor_stone)
	cylinder(scenery, 6.5, 6.7, 0.22, Vector3(0, -0.08, 0), floor_glaze, 48)
	ring(scenery, 6.22, 0.07, Vector3(0, 0.04, 0), gold)
	ring(scenery, 5.8, 0.045, Vector3(0, 0.04, 0), cobalt)
	for radius: float in [2.85, 3.9, 5.2]:
		ring(scenery, radius, 0.012, Vector3(0, 0.038, 0), celadon)
	# Tall pavilion columns and fretwork screens surround the glazed dais.
	for i in 12:
		var a := TAU * float(i) / 12.0
		var x := cos(a) * 9.0
		var z := sin(a) * 9.0
		if z > 3.5:
			continue
		cylinder(scenery, 0.26, 0.34, 7.7, Vector3(x, 3.8, z), porcelain, 16)
		cylinder(scenery, 0.49, 0.58, 0.38, Vector3(x, 0.19, z), cobalt, 16)
		for y in [0.48, 1.0, 6.9, 7.35]:
			cylinder(scenery, 0.36, 0.36, 0.1, Vector3(x, y, z), gold, 16)
		cylinder(scenery, 0.52, 0.29, 0.48, Vector3(x, 7.5, z), cobalt, 12)
	# Stepped overhanging glazed roof, open to the camera in front.
	for level in 4:
		var radius := 13.0 - level * 1.15
		var roof := cylinder(scenery, radius - 1.3, radius, 0.45, Vector3(0, 7.7 + level * 0.5, 0), cobalt if level % 2 == 0 else celadon, 4)
		roof.rotation.y = PI / 4.0
		var rim := cylinder(scenery, radius, radius, 0.085, Vector3(0, 7.46 + level * 0.5, 0), gold, 4)
		rim.rotation.y = PI / 4.0
	for j in 9:
		var x := -12.0 + j * 3.0
		var screen := group(scenery, Vector3(x, 0, -11.0))
		box(screen, Vector3(2.85, 0.3, 0.2), Vector3(0, 0.3, 0), cobalt)
		box(screen, Vector3(2.85, 0.16, 0.2), Vector3(0, 5.8, 0), gold)
		for k in 5:
			box(screen, Vector3(0.065, 5.4, 0.12), Vector3(-1.22 + k * 0.61, 3.0, 0), cobalt)
		for k in 6:
			box(screen, Vector3(2.7, 0.065, 0.12), Vector3(0, 0.8 + k * 0.92, 0), cobalt)
	# Painted rosettes sit on the floor, away from the vessel silhouettes.
	for i in 14:
		var a := TAU * float(i) / 14.0
		var rosette := group(scenery, Vector3(cos(a) * 4.75, 0.048, sin(a) * 4.75))
		for k in 5:
			var b := TAU * float(k) / 5.0
			var stroke := sphere(rosette, 0.12, Vector3(cos(b) * 0.23, 0, sin(b) * 0.23), cobalt)
			stroke.scale = Vector3(1.7, 0.11, 0.7)
			stroke.rotation.y = -b
	Batch.batch_static(scenery)
	_build_folding_screens()
	_build_windbells()
	# Hinged screens and suspended porcelain lanterns frame the pavilion.
	for side in [-1, 1]:
		var screen := group(self, Vector3(side * 7.3, 0, -6.0))
		screens.append(screen)
		for i in 7:
			box(screen, Vector3(0.08, 4.7, 0.13), Vector3(-side * i * 0.42, 2.45, 0), cobalt)
		for i in 6:
			box(screen, Vector3(2.65, 0.08, 0.16), Vector3(-side * 1.26, 0.32 + i * 0.88, 0), gold)
		Batch.batch_static(screen)
		for j in 2:
			var lantern := group(self, Vector3(side * (4.6 + j * 2.1), 7.3, -5.8 - j * 0.9))
			lanterns.append(lantern)
			rod(lantern, Vector3.ZERO, Vector3(0, -1.6, 0), 0.027, gold)
			_lathe(lantern, [Vector2(0.1, -2.72), Vector2(0.35, -2.59), Vector2(0.43, -2.17),
				Vector2(0.34, -1.85), Vector2(0.13, -1.67)], porcelain)
			ring(lantern, 0.34, 0.045, Vector3(0, -2.59, 0), cobalt)
			ring(lantern, 0.31, 0.045, Vector3(0, -1.85, 0), gold)
			rod(lantern, Vector3(0, -2.7, 0), Vector3(0, -3.2, 0), 0.035, cobalt)
			Batch.batch_static(lantern)
	# The fan stands off the action axis so pale figures remain readable.
	for i in 13:
		var rib := group(self, Vector3(-3.6, 0.6, -6.8))
		rib.scale = Vector3.ONE * 0.78
		ribs.append(rib)
		var panel := _fan_panel(rib, i)
		panel.position.z = -float(i) * 0.012
		rod(rib, Vector3.ZERO, Vector3(0, 4.7, 0), 0.035, gold)
	sphere(self, 0.16, Vector3(-3.6, 0.6, -6.69), gold)
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else attacker)
	var target := "K" if event == "mate" else ("R" if event == "castle" else ("P" if event == "promotion" else (victim if victim in ["P", "N", "B", "R", "Q", "K"] else ("R" if event == "capture_rook" else "Q"))))
	var symbols := [kind, target, promotion if event == "promotion" and promotion != "" else "Q"]
	for sym in symbols:
		var vessel := group(self)
		vessels.append(vessel)
		shadows.append(Batch.contact_shadow(self))
		var leaves: Array[Node3D] = []
		petals.append(leaves)
		_make_vessel(vessel, String(sym), leaves)
	var dark := {porcelain: _glaze(Color("#355878")), cobalt: mat(Color("#a9c1cc"), 0.18, 0.25)}
	if not white:
		Batch.replace_materials(vessels[0], dark)
		Batch.replace_materials(vessels[2], dark)
	if (white and (event.begins_with("capture") or event == "mate")) or (not white and event == "castle"):
		Batch.replace_materials(vessels[1], dark)
	for i in 26:
		var shard := group(self)
		shards.append(shard)
		var fragment := cylinder(shard, 0.07, 0.28 + Batch.noise(i + 14) * 0.14, 0.07,
			Vector3.ZERO, porcelain if i % 3 else cobalt, 3)
		fragment.scale.z = 1.4
		var glaze := cylinder(shard, 0.065, 0.24, 0.012, Vector3(0, 0.042, 0), cobalt, 3)
		glaze.scale.z = 1.4
	register_identity(vessels[0], kind, white)
	if event == "castle":
		register_identity(vessels[1], "R", white)
	elif event == "promotion":
		register_identity(vessels[2], promotion if promotion in ["Q", "R", "B", "N"] else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		register_identity(vessels[1], target, not white)
	_build_pja_painted_stroke()
	var style := int(data.get("film_variant", 0))
	if style > 0:
		film_room_variant = RoomVariants.new()
		add_child(film_room_variant)
		film_room_variant.configure("porcelain", event, style)

## Glazed windbells hang below the pavilion eaves. The clapper has its own
## hinge, so it follows the bell with a visible delay after each impulse.
func _build_windbells() -> void:
	for side in [-1.0, 1.0]:
		for row in range(2):
			var bell := group(self, Vector3(side * (3.4 + float(row) * 2.0), 6.7 - float(row) * 0.3, -8.7 - float(row) * 0.9))
			bell.set_meta("side", side)
			bell.set_meta("row", row)
			windbells.append(bell)
			var shell := group(bell)
			rod(shell, Vector3.ZERO, Vector3(0, -0.78, 0), 0.027, gold)
			_lathe(shell, [Vector2(0.52, -1.91), Vector2(0.49, -1.79), Vector2(0.35, -1.52),
				Vector2(0.29, -1.12), Vector2(0.17, -0.91), Vector2(0.05, -0.83)], porcelain)
			ring(shell, 0.50, 0.035, Vector3(0, -1.89, 0), gold)
			ring(shell, 0.40, 0.026, Vector3(0, -1.62, 0), cobalt)
			ring(shell, 0.24, 0.025, Vector3(0, -1.04, 0), gold)
			for j in range(8):
				var a := TAU * float(j) / 8.0
				var mark := sphere(shell, 0.065, Vector3(cos(a) * 0.33, -1.40, sin(a) * 0.33), cobalt)
				mark.scale = Vector3(0.7, 1.55, 0.7)
			Batch.batch_static(shell)
			var clapper := group(bell, Vector3(0, -1.10, 0))
			clapper.name = "Clapper"
			rod(clapper, Vector3.ZERO, Vector3(0, -0.80, 0), 0.022, gold)
			sphere(clapper, 0.14, Vector3(0, -0.78, 0), cobalt)
			rod(clapper, Vector3(0, -0.87, 0), Vector3(0, -1.18, 0), 0.018, gold)
			var drop := sphere(clapper, 0.10, Vector3(0, -1.19, 0), celadon)
			drop.scale = Vector3(0.7, 1.5, 0.4)
			Batch.batch_static(clapper)

func _sample_windbells(p: float) -> void:
	for bell: Node3D in windbells:
		var side := float(bell.get_meta("side"))
		var row := float(bell.get_meta("row"))
		var order := row * 0.35
		var direction := side
		match event:
			"castle":
				order += 0.15 if side < 0.0 else 0.0
			"promotion":
				direction = -side
			"capture_rook":
				order += 0.35 if side < 0.0 else 0.0
				direction = -1.0
			"capture_queen":
				order += 0.35 if side > 0.0 else 0.0
				direction = -side
			"mate":
				order = (1.0 - row) * 0.35
		var wind := pulse(p, 0.20 + order * 0.09, 0.39 + order * 0.09, 0.72 + order * 0.10)
		var after := maxf(0.0, p - contact_beat(event, "porcelain") - order * 0.02)
		var swing := sin(after * 58.0) * exp(-after * 13.0) if after > 0.0 else 0.0
		bell.rotation.z = direction * (wind * 0.28 + swing * 0.20)
		bell.rotation.x = sin(p * 5.0 + row) * wind * 0.08
		var clapper := bell.get_node("Clapper") as Node3D
		clapper.rotation.z = -direction * (wind * 0.39 + swing * 0.68)

func _glaze(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GlazeShader
	material.set_shader_parameter("glaze_color", color)
	return material

func _fan_panel(parent: Node3D, index: int) -> MeshInstance3D:
	# Two angled faces create a physical crease in each porcelain pleat.
	var key := "fan_pleat"
	if not _mesh_cache.has(key):
		var surface_builder := SurfaceTool.new()
		surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3.ZERO
		var b := Vector3(-0.36, 4.62, 0)
		var c := Vector3(0, 4.78, 0.17)
		var d := Vector3(0.36, 4.62, 0)
		for v in [a, b, c, a, c, d]:
			surface_builder.add_vertex(v)
		surface_builder.generate_normals()
		_mesh_cache[key] = surface_builder.commit()
	var fan_glaze := mat(Color("#587589") if index % 2 else Color("#6d8d90"), 0.18, 0.42)
	var panel := mesh(parent, _mesh_cache[key], Vector3.ZERO, fan_glaze)
	# A broad painted stroke follows the outside of each fold.
	var mark := sphere(parent, 0.17, Vector3(0, 4.23, 0.18), cobalt)
	mark.scale = Vector3(0.55, 1.8, 0.24)
	# Cobalt brushwork is raised only enough to stay clear of the glaze.
	var stem := rod(parent, Vector3(-0.02, 2.45, 0.13), Vector3(0.02, 3.65, 0.15), 0.025, ink)
	stem.scale.z *= 0.7
	for i in 3:
		var leaf := sphere(parent, 0.13, Vector3((-1 if i % 2 else 1) * 0.10, 2.8 + i * 0.25, 0.17), cobalt)
		leaf.scale = Vector3(0.55, 1.65, 0.25)
		leaf.rotation.z = (-1 if i % 2 else 1) * 0.55
	return panel

func _lathe(parent: Node3D, profile: Array, material: Material) -> void:
	var key := "porcelain_lathe" + str(profile)
	if not _mesh_cache.has(key):
		var surface_builder := SurfaceTool.new()
		surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface_builder.set_smooth_group(0)
		for row in profile.size() - 1:
			var a: Vector2 = profile[row]
			var b: Vector2 = profile[row + 1]
			for i in 24:
				var u := TAU * float(i) / 24.0
				var v := TAU * float(i + 1) / 24.0
				var p0 := Vector3(cos(u) * a.x, a.y, sin(u) * a.x)
				var p1 := Vector3(cos(v) * a.x, a.y, sin(v) * a.x)
				var p2 := Vector3(cos(v) * b.x, b.y, sin(v) * b.x)
				var p3 := Vector3(cos(u) * b.x, b.y, sin(u) * b.x)
				for vert in [p0, p1, p2, p0, p2, p3]:
					surface_builder.add_vertex(vert)
		surface_builder.generate_normals()
		_mesh_cache[key] = surface_builder.commit()
	mesh(parent, _mesh_cache[key], Vector3.ZERO, material)

func _make_vessel(vessel: Node3D, symbol: String, leaves: Array[Node3D]) -> void:
	forms.append(symbol)
	var feathers: Array[Node3D] = []
	wings.append(feathers)
	var bird := group(vessel, Vector3(0, 1.5, 0))
	birds.append(bird)
	_crane_neck(bird)
	var bird_head := sphere(bird, 0.22, Vector3(0.62, 1.04, 0), porcelain)
	bird_head.scale = Vector3(1.35, 0.86, 0.92)
	var beak := cylinder(bird, 0.012, 0.105, 0.43, Vector3(0.96, 1.01, 0), gold, 8)
	beak.rotation.z = -PI * 0.5
	for side in [-1, 1]:
		sphere(bird, 0.05, Vector3(0.71, 1.10, side * 0.17), ink)
		var plume := sphere(bird, 0.12, Vector3(0.47, 1.23, side * 0.08), cobalt)
		plume.scale = Vector3(0.55, 2.3, 0.55)
		plume.rotation.z = 0.68
	Batch.batch_static(bird)
	cylinder(vessel, 0.74, 0.82, 0.13, Vector3(0, 0.065, 0), cobalt, 24)
	ring(vessel, 0.69, 0.045, Vector3(0, 0.15, 0), gold)
	_lathe(vessel, [Vector2(0.39, 0.15), Vector2(0.45, 0.22), Vector2(0.42, 0.38),
		Vector2(0.57, 0.65), Vector2(0.59, 0.92), Vector2(0.48, 1.17),
		Vector2(0.29, 1.4), Vector2(0.27, 1.56), Vector2(0.34, 1.62)], porcelain)
	ring(vessel, 0.43, 0.035, Vector3(0, 0.32, 0), cobalt)
	ring(vessel, 0.33, 0.038, Vector3(0, 1.62, 0), gold)
	# A carved, gilded band of overlapping scales turns beneath the glaze.
	var collar := group(vessel, Vector3(0, 0.48, 0))
	collars.append(collar)
	ring(collar, 0.49, 0.021, Vector3.ZERO, gold)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var scale_root := group(collar, Vector3(sin(a) * 0.49, 0, cos(a) * 0.49))
		scale_root.rotation.y = a
		var enamel := sphere(scale_root, 0.09, Vector3(0, 0.09, 0.01), cobalt)
		enamel.scale = Vector3(0.65, 1.5, 0.22)
		enamel.rotation.z = -0.42
		rod(scale_root, Vector3(-0.035, 0.015, 0.028), Vector3(0.035, 0.18, 0.028), 0.009, gold)
	Batch.batch_static(collar)
	# Gilded phoenix handles hinge out from the vase's shoulder. Their hollow
	# scrolls, small enamel scales and pendant rings remain genuine geometry.
	var handles: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var handle := group(vessel, Vector3(side * 0.45, 1.13, 0))
		handles.append(handle)
		var knots := [Vector3.ZERO, Vector3(side * 0.27, 0.16, 0),
			Vector3(side * 0.47, 0.04, 0), Vector3(side * 0.51, -0.22, 0),
			Vector3(side * 0.33, -0.46, 0), Vector3(side * 0.08, -0.52, 0)]
		for j in range(knots.size() - 1):
			rod(handle, knots[j], knots[j + 1], 0.055 if j < 3 else 0.038, porcelain)
			sphere(handle, 0.057 if j < 3 else 0.041, knots[j + 1], gold)
		for j in range(3):
			var enamel := sphere(handle, 0.065, Vector3(side * (0.29 + float(j) * 0.07),
				0.10 - float(j) * 0.13, 0.044), cobalt)
			enamel.scale = Vector3(0.52, 1.4, 0.28)
			enamel.rotation.z = side * 0.52
		var pendant := ring(handle, 0.085, 0.018, Vector3(side * 0.34, -0.49, 0), gold)
		pendant.rotation.x = PI * 0.5
		Batch.batch_static(handle)
	vessel_handles.append(handles)
	# Brush-painted blossom clusters wrap around the vessel.
	for i in 5:
		var a := TAU * float(i) / 5.0
		var flower := group(vessel, Vector3(cos(a) * 0.58, 0.83, sin(a) * 0.58))
		flower.rotation.y = -a
		for j in 5:
			var b := TAU * float(j) / 5.0
			var mark := sphere(flower, 0.068, Vector3(0, cos(b) * 0.12, sin(b) * 0.12), cobalt)
			mark.scale = Vector3(0.17, 1.1, 0.5)
			mark.rotation.x = b
	var crown := group(vessel, Vector3(0, 1.62, 0))
	crowns.append(crown)
	var head_parts := group(crown, Vector3(0, -1.62, 0))
	cylinder(vessel, 0.13, 0.17, 0.55, Vector3(0, 1.69, 0), porcelain, 16)
	match symbol:
		"N":
			for i in 5:
				var bead := sphere(head_parts, 0.2, Vector3(i * i * 0.027 - 0.15, 1.76 + i * 0.18, 0), porcelain)
				bead.scale.z = 1.35
			var head := sphere(head_parts, 0.23, Vector3(0.54, 2.4, 0), cobalt)
			head.scale = Vector3(1.5, 0.8, 0.9)
		"B":
			for side in [-1, 1]:
				var spike := cylinder(head_parts, 0.015, 0.22, 0.95, Vector3(side * 0.19, 2.01, 0), porcelain, 12)
				spike.rotation.z = side * 0.18
		"R":
			cylinder(head_parts, 0.53, 0.31, 0.3, Vector3(0, 1.79, 0), cobalt, 16)
			for i in 4:
				var a := TAU * i / 4.0
				box(head_parts, Vector3(0.3, 0.39, 0.3), Vector3(cos(a) * 0.37, 2.06, sin(a) * 0.37), porcelain)
		"Q":
			cylinder(head_parts, 0.44, 0.28, 0.28, Vector3(0, 1.77, 0), cobalt, 16)
			for i in 5:
				var a := TAU * i / 5.0
				var leaf := sphere(head_parts, 0.18, Vector3(cos(a) * 0.4, 2.13, sin(a) * 0.4), porcelain)
				leaf.scale = Vector3(0.7, 2.1, 0.7)
				leaf.rotation.z = -cos(a) * 0.4
			sphere(head_parts, 0.15, Vector3(0, 2.21, 0), gold)
		"K":
			cylinder(head_parts, 0.16, 0.39, 0.42, Vector3(0, 1.84, 0), porcelain, 16)
			box(head_parts, Vector3(0.17, 0.7, 0.2), Vector3(0, 2.29, 0), cobalt)
			box(head_parts, Vector3(0.61, 0.15, 0.2), Vector3(0, 2.39, 0), gold)
		_:
			sphere(head_parts, 0.27, Vector3(0, 1.83, 0), porcelain)
			ring(head_parts, 0.24, 0.035, Vector3(0, 1.86, 0), cobalt)
	# Hinged lids open like glazed petals during the transformation.
	for i in 5:
		var a := TAU * float(i) / 5.0
		var petal := group(vessel, Vector3(cos(a) * 0.37, 1.3, sin(a) * 0.37))
		petal.rotation.y = -a
		var leaf := sphere(petal, 0.18, Vector3(0.02, 0.14, 0), porcelain)
		leaf.scale = Vector3(0.42, 1.45, 0.85)
		leaves.append(petal)
	# The painted petals unfold into broad, folded ceramic feathers.
	for side in [-1, 1]:
		for i in 3:
			var feather := group(vessel, Vector3(side * 0.25, 1.18 - i * 0.13, -0.22))
			feathers.append(feather)
			_feather(feather)
			rod(feather, Vector3(0, 0.12, 0.055), Vector3(0.05, 0.72, 0.21), 0.018, cobalt)
			rod(feather, Vector3(0.05, 0.72, 0.21), Vector3(0.12, 1.28, 0.06), 0.014, cobalt)
			Batch.batch_static(feather)

func _feather(parent: Node3D) -> void:
	const KEY := "porcelain_feather"
	if not _mesh_cache.has(KEY):
		var surface_builder := SurfaceTool.new()
		surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface_builder.set_smooth_group(0)
		for row in 10:
			for col in 4:
				for corner in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0),
						Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
					var t := float(row + int(corner.x)) / 10.0
					var u := float(col + int(corner.y)) / 2.0 - 1.0
					var width := 0.30 * pow(maxf(0.001, sin(t * PI)), 0.7)
					surface_builder.add_vertex(Vector3(0.12 * t * t + u * width, t * 1.35,
						(1.0 - absf(u)) * 0.12 + sin(t * PI) * 0.08))
		surface_builder.set_smooth_group(1)
		for row in 10:
			for col in 4:
				for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1),
						Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var t := float(row + int(corner.x)) / 10.0
					var u := float(col + int(corner.y)) / 2.0 - 1.0
					var width := 0.30 * pow(maxf(0.001, sin(t * PI)), 0.7)
					surface_builder.add_vertex(Vector3(0.12 * t * t + u * width, t * 1.35,
						-0.045 + sin(t * PI) * 0.08))
		surface_builder.generate_normals()
		_mesh_cache[KEY] = surface_builder.commit()
	var edge := mesh(parent, _mesh_cache[KEY], Vector3(0, 0, -0.045), cobalt)
	edge.scale = Vector3(1.08, 1.012, 1.0)
	mesh(parent, _mesh_cache[KEY], Vector3.ZERO, porcelain)

func _crane_neck(parent: Node3D) -> void:
	# Overlapping tapered segments follow the curved ceramic neck.
	for i in 10:
		var t0 := float(i) / 10.0
		var t1 := float(i + 1) / 10.0
		var start := Vector3(0.62 * t0 * t0, 1.04 * t0, 0)
		var end := Vector3(0.62 * t1 * t1, 1.04 * t1, 0)
		var direction := end - start
		var segment := cylinder(parent, 0.19 - 0.08 * t1, 0.19 - 0.08 * t0,
			direction.length() + 0.025, (start + end) * 0.5, porcelain, 16)
		segment.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))

func _sample_scene(p: float) -> void:
	if is_instance_valid(film_room_variant):
		film_room_variant.sample(p, contact_beat(event, "porcelain"))
	_sample_pja_painted_stroke(p)
	_sample_windbells(p)
	var bloom := phase(p, 0.22, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var contact_time := contact_beat(event, String(data.get("skin_id", "porcelain")))
	var contact := pulse(p, contact_time - 0.045, contact_time, contact_time + 0.20)
	# The painted pavilion opens slowly, then the vessel sweeps into contact.
	# Use a ballistic stroke with nonzero speed at contact rather than easing
	# every part to a stop just before the impact.
	var charge := pulse(p, 0.22, 0.38, 0.49)
	var stroke_start := 0.36 if event == "capture_rook" else 0.40
	var travel := pow(clampf((p - stroke_start) / (contact_time - stroke_start), 0.0, 1.0), 2.15)
	var settle := maxf(0.0, p - contact_time)
	var recoil := sin(settle * 88.0) * exp(-settle * 18.0)
	var capture := event.begins_with("capture")
	var castle := event == "castle"
	var promotion_event := event == "promotion"
	var spring := sin(settle * 58.0) * exp(-settle * 11.0)
	var arc := sin(travel * PI)
	vessels[0].visible = true
	vessels[0].rotation = Vector3.ZERO
	vessels[1].rotation = Vector3.ZERO
	vessels[0].scale = Vector3.ONE
	vessels[0].position = Vector3(-2.0 + 3.15 * travel - charge * 0.38 - spring * 0.56, 0.05, 0)
	vessels[1].visible = not promotion_event
	vessels[1].position = Vector3(2.0, 0.05, 0)
	vessels[1].scale = Vector3.ONE
	if castle:
		# Two separate folds of the screen guide the king and rook in opposite
		# directions. The rook follows the king and lands a little later.
		var king_t := phase(p, 0.34, contact_time - 0.015)
		var rook_t := phase(p, 0.41, contact_time + 0.07)
		vessels[0].position = Vector3(-2.0 + 2.85 * king_t - charge * 0.18,
			0.05 + sin(king_t * PI) * 0.75, sin(king_t * PI) * 0.56)
		vessels[0].rotation.y = sin(king_t * PI) * 0.72 - spring * 0.15
		vessels[1].position = Vector3(1.8 - 3.4 * rook_t,
			0.05 + sin(rook_t * PI) * 0.44, -1.35 - sin(rook_t * PI) * 0.4)
		vessels[1].rotation.y = -sin(rook_t * PI) * 0.50
	elif promotion_event:
		vessels[0].position = Vector3(0, 0.05, 0)
	elif capture or event == "mate":
		# The crane's flight changes with the attacking piece.
		match attacker:
			"N":
				vessels[0].position += Vector3(0, arc * 1.20, -arc * 0.62)
				vessels[0].rotation.z = -arc * 0.60
			"B":
				vessels[0].position += Vector3(0, arc * 0.46, arc * 1.12)
				vessels[0].rotation.y = arc * 0.80
			"R":
				vessels[0].position.y += arc * 0.08
				vessels[0].rotation.z = -arc * 0.12
			"Q":
				vessels[0].position += Vector3(0, arc * 0.67, -arc * 1.22)
				vessels[0].rotation.z = -arc * 0.38
			"K":
				vessels[0].position.y += arc * 0.16
				vessels[0].rotation.z = -arc * 0.18
			_:
				vessels[0].position.y += arc * 0.30
		if event == "capture_queen":
			vessels[0].position.z -= arc * 0.78
			vessels[0].rotation.y += contact * 0.82
		elif event == "mate":
			vessels[0].position.x = -2.0 + 2.85 * travel - charge * 0.34 - spring * 0.38
			vessels[0].position.z += arc * 0.60
		var reaction := phase(p, contact_time, contact_time + 0.12)
		vessels[1].position += Vector3(reaction * (0.65 if event == "capture_rook" else 0.38),
			sin(reaction * PI) * 0.25, reaction * 0.16)
		vessels[1].rotation.z = -reaction * (0.85 if event == "capture_rook" else 0.27)
		vessels[1].rotation.y = reaction * (1.7 if event == "capture_queen" else 0.22)
		if capture:
			vessels[1].scale = Vector3.ONE * maxf(0.001, 1.0 - phase(p, contact_time, contact_time + 0.20))
	if promotion_event:
		vessels[0].position.x = 0
		vessels[0].scale = Vector3.ONE * maxf(0.001, 1.0 - phase(p, 0.54, 0.70))
	else:
		vessels[0].scale = Vector3.ONE
	vessels[2].visible = promotion_event
	vessels[2].position = Vector3(0, 0.05 + sin(phase(p, 0.54, 0.73) * PI) * 0.6, 0)
	vessels[2].scale = Vector3.ONE * maxf(0.001, phase(p, 0.56, 0.73))
	for n in vessels.size():
		Batch.place_shadow(shadows[n], vessels[n], 0.04)
		var crown := crowns[n]
		crown.position = Vector3(0, 1.62, 0)
		crown.rotation = Vector3.ZERO
		match forms[n]:
			"N":
				crown.rotation.z = -bloom * 0.48
			"B":
				crown.rotation.y = bloom * 0.5
				crown.position.y += bloom * 0.2
			"R":
				crown.position.y += bloom * 0.3
			"Q":
				crown.rotation.y = bloom * 0.8
			"K":
				crown.position.y += contact * 0.3
			_:
				crown.rotation.y = bloom * 0.35
		var unfolded := phase(p, 0.22, 0.43) * (1.0 - phase(p, 0.73, 0.90))
		# Each wing catches the stroke at a different instant. A second,
		# smaller stroke carries the impulse back into the folded feathers.
		var beat_delay := float(n) * 0.014
		var wing_stroke := pulse(p, 0.34 + beat_delay, 0.47 + beat_delay, 0.57 + beat_delay)
		wing_stroke -= pulse(p, 0.56 + beat_delay, 0.64 + beat_delay, 0.77 + beat_delay) * 0.72
		if event == "promotion":
			wing_stroke = pulse(p, 0.48 + beat_delay, 0.65 + beat_delay, 0.82 + beat_delay)
		elif event == "mate":
			wing_stroke = -pulse(p, 0.43 + beat_delay, contact_time, 0.83 + beat_delay)
		elif event == "capture_rook":
			wing_stroke *= 0.55
		collars[n].rotation.y = unfolded * (0.32 if n % 2 else -0.32) + recoil * 0.44
		collars[n].position.y = 0.48 + unfolded * 0.055
		for side_index in range(2):
			var handle: Node3D = vessel_handles[n][side_index]
			var side := -1.0 if side_index == 0 else 1.0
			handle.rotation.z = side * (-unfolded * 0.38 + recoil * 0.16)
		crown.scale = Vector3.ONE * maxf(0.07, 1.0 - unfolded * 0.93)
		birds[n].visible = unfolded > 0.005
		var bird_scale := Vector3.ONE
		match forms[n]:
			"N": bird_scale = Vector3(1.25, 1.0, 1.0)
			"B": bird_scale = Vector3(0.74, 1.24, 1.0)
			"R": bird_scale = Vector3(0.86, 0.84, 1.0)
			"Q": bird_scale = Vector3(1.08, 1.12, 1.0)
			"K": bird_scale = Vector3(0.95, 1.18, 1.0)
		birds[n].scale = bird_scale * maxf(0.001, unfolded)
		birds[n].rotation.y = contact * (0.8 if event == "capture_queen" else 0.16)
		birds[n].rotation.z = -unfolded * (0.35 if forms[n] == "N" else 0.04)
		for i in petals[n].size():
			var petal: Node3D = petals[n][i]
			petal.rotation.z = -bloom * (0.62 + float(i % 3) * 0.08) + recoil * 0.28
		for i in wings[n].size():
			var feather: Node3D = wings[n][i]
			var side := -1.0 if i < 3 else 1.0
			var rank := float(i % 3)
			feather.visible = unfolded > 0.005
			feather.scale = Vector3.ONE * maxf(0.001, unfolded * (1.0 - rank * 0.13))
			var wing_angle := 0.65 + rank * 0.31
			if forms[n] == "B":
				wing_angle += 0.22
			elif forms[n] == "K" or forms[n] == "R":
				wing_angle *= 0.52
			var feather_lag := pulse(p, 0.35 + rank * 0.012, 0.48 + rank * 0.012,
				0.62 + rank * 0.012)
			feather.rotation.z = -side * (wing_angle * unfolded + wing_stroke * 0.46)
			feather.rotation.y = side * (contact * (0.48 if event == "capture_queen" else 0.06)
				+ feather_lag * (0.22 if event == "capture_queen" else 0.07))
	for i in lanterns.size():
		lanterns[i].rotation.z = sin(p * TAU * 1.5 + i * 0.7) * pulse(p, 0.05, 0.48, 0.99) * 0.22
	for i in screens.size():
		var side := -1.0 if i == 0 else 1.0
		screens[i].rotation.y = side * contact * (0.55 if castle else 0.3)
	# A travelling fold reveals the painted panels, then draws them back into
	# the pavilion. Mate folds inward, while promotion opens from the centre.
	for i in range(folding_screens.size()):
		var panel_index := i % 3
		var direction := 1.0 if i < 3 else -1.0
		var order := float(panel_index) / 3.0
		if event == "mate":
			order = 1.0 - order
		elif promotion_event:
			order = absf(float(panel_index) - 1.0) * 0.33
		var open := phase(p, 0.15 + order * 0.06, 0.40 + order * 0.06) \
			* (1.0 - phase(p, 0.74 + order * 0.025, 0.99))
		var fold := (1.12 * (1.0 - open) + 0.13) * direction
		# The contact rolls out through the painted screens in sequence.
		var response := pulse(p, contact_time - 0.03 + order * 0.02,
			contact_time + 0.035 + order * 0.02, 0.87 + order * 0.02)
		if event == "capture_queen":
			fold += direction * response * 0.38
		elif event == "mate":
			fold -= direction * response * 0.46
		elif event == "castle":
			fold += direction * response * (0.24 if i < 3 else -0.24)
		folding_screens[i].rotation.y = fold * (1.0 if panel_index == 0 else (-2.0 if panel_index == 1 else 2.0))
	for i in ribs.size():
		var offset := float(i - 6) / 6.0
		var wave := pulse(p, contact_time - 0.04 + absf(offset) * 0.025,
			contact_time + 0.03 + absf(offset) * 0.035, 0.90)
		var spread := 0.28 + bloom * 0.8
		match event:
			"castle":
				spread = 0.4 + pulse(p, 0.1 + absf(offset) * 0.12, 0.56, 0.98) * 0.74
			"promotion":
				spread = 0.2 + phase(p, 0.18, 0.63) * (1.0 - phase(p, 0.86, 1.0)) * 0.95
			"mate":
				spread = 0.95 - contact * 0.65
			"capture_rook":
				spread = 0.6 + contact * 0.47
			"capture_queen":
				spread = 0.35 + bloom * 0.8
		ribs[i].rotation.z = offset * (spread + wave * (0.22 if event == "capture_queen" else 0.10))
		ribs[i].rotation.y = contact * offset * 0.3 if event == "capture_queen" else 0.0
	for i in shards.size():
		var age := clampf((p - contact_time - Batch.noise(i + 1) * 0.018) / 0.31, 0.0, 1.0)
		var q := sin(age * PI)
		shards[i].visible = q > 0.001 and (capture or promotion_event or event == "mate")
		var a := TAU * Batch.noise(i + 30)
		if event == "capture_rook":
			a = -0.7 + Batch.noise(i + 30) * 1.4
		elif event == "capture_queen":
			a += q * 2.5
		shards[i].position = Vector3((1.7 if capture or event == "mate" else 0.0) + cos(a) * age * 2.5,
			0.8 + age * (2.7 + Batch.noise(i + 55) * 2.4) - age * age * 3.3, sin(a) * age * 1.6)
		shards[i].rotation = Vector3(age * i, a + age * 3.0, age * i * 0.6)
		shards[i].scale = Vector3.ONE * maxf(0.001, q)
	var angle := -0.9 + phase(p, 0.22, 0.43) * 0.25 + travel * 1.15 - phase(p, 0.75, 0.98) * 0.45
	var eye := Vector3(sin(angle) * 9.0, 3.0 + (1.0 - contact) * 2.2, cos(angle) * 9.0)
	match event:
		"castle":
			eye = Vector3(-6.0 + 12.0 * travel, 4.4 + bloom * 0.6, 8.5)
		"promotion":
			eye = Vector3(3.0 - bloom * 2.0, 1.4 + bloom * 3.2, 8.4 - contact)
		"mate":
			eye = Vector3(0.0, 2.0 + (1.0 - contact) * 2.8, 8.8 - contact)
		"capture_rook":
			eye = Vector3(-5.0 + travel * 8.0, 2.2 + charge * 0.4, 8.5)
		"capture_queen":
			var orbit := 0.9 + phase(p, 0.22, 0.43) * 0.28 + travel * 1.35 - phase(p, 0.75, 0.98) * 0.42
			eye = Vector3(8.5 * cos(orbit), 3.0 + contact * 2.0, 8.5 * sin(orbit))
	var focus := Vector3(0, 1.7, -0.65)
	if event in ["capture_rook", "capture_queen", "mate"]:
		focus.x = lerpf(-0.85, 0.90, travel) * 0.66
		focus.z -= arc * 0.22
	elif castle:
		focus.x = sin(p * TAU) * 0.35
	elif promotion_event:
		focus.y += bloom * 0.32
	glaze_light.position = Vector3(focus.x * 1.5, 3.0 + bloom * 0.35, 1.2 - arc * 0.5)
	glaze_light.light_energy = (0.18 + contact * 0.32) if lights_enabled else 0.0
	glaze_light.light_color = Color("#ffe2ae").lerp(Color("#b2e4ff"), contact * 0.58)
	cam_at(eye, focus, 43.0 - contact * 5.0)

## Hinged glazed feathers carry a travelling painted stroke across the floor.
var pja_stroke: Array[Node3D] = []

func _build_pja_painted_stroke() -> void:
	for i in range(13):
		var hinge := group(self)
		pja_stroke.append(hinge)
		var length := 0.38 + sin(float(i) / 12.0 * PI) * 0.34
		var leaf := sphere(hinge, 0.17, Vector3(0, length * 0.48, 0), porcelain)
		leaf.scale = Vector3(0.58, length / 0.34, 0.18)
		rod(hinge, Vector3(0, 0.04, 0.029), Vector3(0, length * 0.86, 0.029), 0.012, cobalt)
		for j in range(2):
			var y := 0.17 + float(j) * 0.12
			rod(hinge, Vector3(0, y, 0.03), Vector3(0.065 * (1 if j else -1), y + 0.07, 0.03), 0.009, gold)
		Batch.batch_static(hinge)

func _sample_pja_painted_stroke(p: float) -> void:
	var hit := contact_beat(event, String(data.get("skin_id", "porcelain")))
	var origin := Vector3(0, 0.10, 0) if event in ["castle", "promotion"] else Vector3(1.45, 0.10, 0)
	for i in range(pja_stroke.size()):
		var f := float(i) / 12.0
		var open := phase(p, 0.23 + f * 0.09, 0.43 + f * 0.07) * (1.0 - phase(p, 0.73 + f * 0.04, 0.96))
		var strike := pulse(p, hit - 0.10 + f * 0.045, hit + f * 0.025, 0.88)
		var angle := -1.18 + f * 2.36
		if event == "capture_rook":
			angle = -0.65 + f * 1.30
		elif event == "mate":
			angle = -1.58 + f * 3.16
		elif event == "promotion":
			angle = f * TAU
		var radius := 0.34 + open * (1.15 if event == "capture_queen" else 0.88)
		var h := pja_stroke[i]
		h.visible = open > 0.005
		h.position = origin + Vector3(sin(angle) * radius, 0.06 + strike * 0.15, -cos(angle) * radius)
		h.rotation = Vector3(0.0, -angle, (0.32 + open * 0.80 + strike * 0.46) * (1.0 if event != "mate" else -1.0))
		h.scale = Vector3.ONE * maxf(0.001, open)
