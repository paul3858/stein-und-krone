extends "res://cinematics/world_base.gd"
## A foundry casts the moving pieces in liquid metal and closes its dies.

const Batch = preload("res://cinematics/world_material_tools.gd")
const MeltShader = preload("res://cinematics/world_forge_melt.gdshader")
const RoomReveal := preload("res://cinematics/world_sff_reveal.gd")
var room_reveal: RoomReveal
var actors: Array[Node3D] = []
var fins: Array = []
var hammers: Array[Node3D] = []
var sparks: Array[Node3D] = []
var shadows: Array[MeshInstance3D] = []
var spirals: Array[Node3D] = []
var crowns: Array[Node3D] = []
var forms: Array[String] = []
var manipulators: Array = []
var gears: Array[Node3D] = []
var furnace_doors: Array[Node3D] = []
var crucible: Node3D
var armor: Array[Node3D] = []
var vent_rows: Array = []
var jackets: Array[Node3D] = []
var furnace_light: OmniLight3D
var melt: ShaderMaterial
var pour_melt: ShaderMaterial
var pour: MeshInstance3D
var iron: Material
var steel: Material
var copper: Material
var hot: Material
var core: Material
var die_jaws: Array[Node3D] = []
var die_bases: Array[Vector3] = []
var die_inward: Array[Vector3] = []
var die_angles: Array[float] = []
var quench_fins: Array[Node3D] = []
var cooling_slugs: Array[Node3D] = []
var cooling_lanes: Array[Node3D] = []
var quenched_glow: StandardMaterial3D
var press_mount: Node3D
var press_wheel: Node3D
var press_ram: Node3D
var press_link: Node3D
var press_head: Node3D

func _build_scene() -> void:
	set_atmosphere(Color("#211b1a"), Color("#c1a68d"), 0.68, 0.013)
	iron = mat(Color("#42494f"), 0.55, 0.54)
	steel = mat(Color("#737c80"), 0.62, 0.36)
	copper = mat(Color("#b8794a"), 0.65, 0.32)
	hot = mat(Color("#e95a17"), 0.54, 0.3, 0.65)
	core = mat(Color("#ffb64a"), 0.42, 0.25, 0.85)
	melt = ShaderMaterial.new()
	melt.shader = MeltShader
	melt.set_shader_parameter("glow", 1.0 if lights_enabled else 0.35)
	sun(Vector3(-0.4, -0.85, -0.45), Color("#ffd39c"), 1.25)
	sun(Vector3(0.65, -0.4, 0.4), Color("#a3c8d7"), 0.8)
	furnace_light = point(self, Vector3(0, 1.8, 0), Color("#ff7026"), 4.0, 8.0)
	point(self, Vector3(0, 5, -5), Color("#ff812e"), 3.0, 12.0)
	var scenery := group(self)
	box(scenery, Vector3(40, 0.6, 40), Vector3(0, -0.36, 0), iron)
	# Recessed casting channels radiate from the central crucible.
	cylinder(scenery, 3.7, 3.7, 0.08, Vector3(0, -0.04, 0), steel, 32)
	cylinder(scenery, 3.52, 3.52, 0.09, Vector3(0, 0.01, 0), iron, 32)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var channel := group(scenery)
		channel.rotation.y = a
		box(channel, Vector3(0.68, 0.05, 7.6), Vector3(0, 0.0, -7.5), copper)
		box(channel, Vector3(0.42, 0.055, 7.6), Vector3(0, 0.026, -7.5), melt)
		for j in 3:
			box(channel, Vector3(1.0, 0.09, 0.14), Vector3(0, 0.05, -5.3 - j * 2.4), steel)
	# Foundry walls and suspended pipework, with a large open furnace mouth.
	for i in 9:
		var x := -14.0 + i * 3.5
		box(scenery, Vector3(3.35, 12.0, 1.3), Vector3(x, 5.8, -15), iron)
		box(scenery, Vector3(0.24, 11.6, 0.6), Vector3(x - 1.45, 5.8, -14.25), steel)
		for j in 3:
			box(scenery, Vector3(2.6, 0.13, 0.22), Vector3(x, 2.3 + j * 3.2, -14.2), copper)
	for side in [-1, 1]:
		for i in 5:
			var z: float = -10.0 + i * 4.0
			var x: float = side * 11.0
			box(scenery, Vector3(1.4, 11.0, 2.0), Vector3(x, 5.5, z), iron)
			rod(scenery, Vector3(x - side * 0.9, 0.5, z), Vector3(x - side * 0.9, 10.5, z), 0.32, steel)
			for j in 3:
				cylinder(scenery, 0.44, 0.44, 0.18, Vector3(x - side * 0.9, 1.5 + j * 4.2, z), copper, 12)
	# Behind the action, the crucible has ribs and an open lip.
	crucible = group(self, Vector3(0, 0.35, -9.0))
	cylinder(crucible, 3.05, 2.15, 3.3, Vector3(0, 1.65, 0), iron, 16)
	ring(crucible, 3.0, 0.19, Vector3(0, 3.33, 0), copper)
	cylinder(crucible, 2.82, 2.82, 0.08, Vector3(0, 3.33, 0), melt, 16)
	for i in 12:
		var a := TAU * i / 12.0
		rod(crucible, Vector3(cos(a) * 2.18, 0.2, sin(a) * 2.18),
			Vector3(cos(a) * 3.05, 3.17, sin(a) * 3.05), 0.095, steel)
	Batch.batch_static(crucible)
	# Paired flywheels drive the presses through the foundry walls.
	for side in [-1, 1]:
		var gear := group(self, Vector3(side * 5.7, 3.2, -7.2))
		gears.append(gear)
		var rim := ring(gear, 1.58, 0.22, Vector3.ZERO, steel)
		rim.rotation.x = PI * 0.5
		var hub := cylinder(gear, 0.41, 0.41, 0.65, Vector3.ZERO, copper, 12)
		hub.rotation.x = PI * 0.5
		for i in 12:
			var a := TAU * float(i) / 12.0
			var tooth := box(gear, Vector3(0.39, 0.48, 0.47), Vector3(cos(a) * 1.79, sin(a) * 1.79, 0), copper)
			tooth.rotation.z = a - PI * 0.5
			if i % 2 == 0:
				rod(gear, Vector3.ZERO, Vector3(cos(a) * 1.52, sin(a) * 1.52, 0), 0.09, steel)
		Batch.batch_static(gear)
	Batch.batch_static(scenery)
	# Riveted furnace leaves turn on upright hinges, exposing the hot chamber.
	# Their inlays are batched per leaf so the reveal stays inexpensive.
	for side in [-1.0, 1.0]:
		var door := group(self, Vector3(side * 9.0, 0.1, -12.9))
		furnace_doors.append(door)
		box(door, Vector3(3.0, 6.3, 0.32), Vector3(-side * 1.5, 3.15, 0), iron)
		for j in range(5):
			var y := 0.75 + float(j) * 1.18
			box(door, Vector3(2.72, 0.13, 0.19), Vector3(-side * 1.5, y, 0.22), steel)
			for k in [-1.0, 1.0]:
				var stud := cylinder(door, 0.13, 0.16, 0.16, Vector3(-side * 1.5 + k * 1.15, y, 0.32), copper, 8)
				stud.rotation.x = PI * 0.5
		Batch.batch_static(door)
	# Independent overhead presses, with pistons and die heads.
	for side in [-1, 1]:
		var press := group(self, Vector3(side * 2.4, 0, -0.2))
		hammers.append(press)
		cylinder(press, 0.32, 0.32, 4.3, Vector3(0, 6.3, 0), steel, 12)
		cylinder(press, 0.68, 0.68, 0.5, Vector3(0, 4.5, 0), copper, 12)
		box(press, Vector3(1.65, 0.65, 1.65), Vector3(0, 4.06, 0), iron)
		box(press, Vector3(1.42, 0.12, 1.42), Vector3(0, 3.7, 0), copper)
	var captured_kind := victim if not victim.is_empty() else ("R" if event == "capture_rook" else "Q")
	var symbols := [attacker, captured_kind if event.begins_with("capture") else ("R" if event == "castle" else ("P" if event == "promotion" else "K")), promotion if event == "promotion" and promotion != "" else "Q"]
	for sym in symbols:
		var actor := group(self)
		actors.append(actor)
		shadows.append(Batch.contact_shadow(self))
		var blades: Array[Node3D] = []
		fins.append(blades)
		_make_cast(actor, String(sym), blades)
	var dark := {copper: mat(Color("#665048"), 0.76, 0.36), steel: mat(Color("#353b3e"), 0.78, 0.38)}
	if not white:
		Batch.replace_materials(actors[0], dark)
		Batch.replace_materials(actors[2], dark)
	if (white and (event.begins_with("capture") or event == "mate")) or (not white and event == "castle"):
		Batch.replace_materials(actors[1], dark)
	for i in 30:
		var spark := group(self)
		sparks.append(spark)
		var droplet := sphere(spark, 0.046 + Batch.noise(i + 8) * 0.035, Vector3.ZERO, core if i % 3 else hot)
		droplet.scale.y = 2.6
	# A continuous molten stream arcs from the crucible to the casting die.
	pour_melt = melt.duplicate() as ShaderMaterial
	pour_melt.set_shader_parameter("flow_mask", true)
	pour = _make_pour()
	for i in actors.size():
		var pale_actor := white if i != 1 or event == "castle" else not white
		_cooling_jacket(actors[i], copper if pale_actor else steel)
	_build_dies()
	_build_mobile_press()
	_build_quench_lanes()
	register_identity(actors[0], attacker, white)
	if event == "castle":
		register_identity(actors[1], "R", white)
	elif event == "promotion":
		register_identity(actors[2], promotion if not promotion.is_empty() else "Q", white)
	elif event.begins_with("capture") or event == "mate":
		register_identity(actors[1], "K" if event == "mate" else captured_kind, not white)
	room_reveal = RoomReveal.new()
	add_child(room_reveal)
	room_reveal.configure("forge", event, int(data.get("film_variant", 0)), [iron, steel, copper, hot, core], lights_enabled)

## Two sloping, iron-sided cooling channels run out from the crucible. Hinged
## fins and separate moving pools expose the heat travelling through the metal.
func _build_quench_lanes() -> void:
	quenched_glow = mat(Color("#ff8732"), 0.42, 0.30, 0.72)
	for side: float in [-1.0, 1.0]:
		var lane := group(self, Vector3(side * 4.65, 0.11, -6.45))
		lane.rotation.y = side * 0.29
		cooling_lanes.append(lane)
		var casing := group(lane)
		box(casing, Vector3(1.05, 0.18, 5.2), Vector3(0, -0.02, 0), iron)
		for flank: float in [-1.0, 1.0]:
			box(casing, Vector3(0.13, 0.33, 5.2), Vector3(flank * 0.49, 0.10, 0), steel)
			for j in 5:
				cylinder(casing, 0.075, 0.075, 0.08,
					Vector3(flank * 0.49, 0.29, -2.05 + float(j) * 1.02), copper, 8)
		box(casing, Vector3(0.76, 0.035, 4.98), Vector3(0, 0.085, 0), melt)
		batch_static(casing)
		for j in 4:
			var z := -1.78 + float(j) * 1.18
			var fin := group(lane, Vector3(side * 0.55, 0.18, z))
			fin.set_meta("side", side)
			quench_fins.append(fin)
			box(fin, Vector3(0.73, 0.065, 0.72), Vector3(side * 0.35, 0.0, 0), steel)
			for rib in 3:
				box(fin, Vector3(0.62, 0.055, 0.09),
					Vector3(side * 0.35, 0.05, -0.23 + float(rib) * 0.23), copper)
			batch_static(fin)
			var slug := group(lane)
			slug.set_meta("slot", j)
			cooling_slugs.append(slug)
			var bead := sphere(slug, 0.16, Vector3.ZERO, quenched_glow)
			bead.scale = Vector3(1.55, 0.21, 2.45)

func _sample_quench_lanes(p: float) -> void:
	var hit := contact_beat(event, "forge")
	for i in quench_fins.size():
		var fin := quench_fins[i]
		var side := float(fin.get_meta("side"))
		var slot := float(i % 4)
		var start := 0.24
		var extent := 0.65
		match event:
			"castle":
				start += absf(slot - 1.5) * 0.055
			"promotion":
				start += slot * 0.055
				extent = 0.93
			"capture_rook":
				start = hit - 0.045 + slot * 0.018
				extent = 0.48
			"capture_queen":
				start = hit - 0.08 + (3.0 - slot) * 0.022
				extent = 1.05
			_:
				start = 0.38 + slot * 0.046
				extent = 0.78
		var lift := phase(p, start, start + 0.12) * (1.0 - phase(p, 0.78 + slot * 0.018, 0.99))
		fin.rotation.z = side * lift * extent
		var slug := cooling_slugs[i]
		var flow := phase(p, 0.19 + slot * 0.025, minf(0.94, hit + 0.24 + slot * 0.012))
		if event == "castle" or event == "promotion":
			flow = phase(p, 0.19 + slot * 0.035, 0.75 + slot * 0.035)
		slug.position = Vector3(0, 0.124, lerpf(-2.06, 2.06, flow))
		var fade := sin(clampf(flow, 0.0, 1.0) * PI)
		slug.visible = fade > 0.001
		slug.scale = Vector3.ONE * maxf(0.001, fade)
	if lights_enabled:
		quenched_glow.emission_energy_multiplier = 0.35 + pulse(p, hit - 0.14, hit, hit + 0.22) * 0.80

## An eccentric flywheel drives a sliding press mounted on the lead casting.
## The guide rails stay fixed while the carriage and connecting link move.
func _build_mobile_press() -> void:
	press_mount = group(actors[0], Vector3(0.13, 0.91, 0.16))
	box(press_mount, Vector3(0.38, 0.50, 0.52), Vector3.ZERO, iron)
	for side: float in [-1.0, 1.0]:
		box(press_mount, Vector3(0.91, 0.095, 0.09), Vector3(0.43, side * 0.19, 0), steel)
		var bolt := cylinder(press_mount, 0.10, 0.10, 0.14, Vector3(0.12, side * 0.19, 0.12), copper, 10)
		bolt.rotation.x = PI * 0.5
	press_wheel = group(press_mount, Vector3(0.17, 0.02, 0.26))
	ring(press_wheel, 0.25, 0.048, Vector3.ZERO, copper).rotation.x = PI * 0.5
	for i in 4:
		var angle := TAU * float(i) / 4.0
		rod(press_wheel, Vector3.ZERO, Vector3(cos(angle) * 0.24, sin(angle) * 0.24, 0), 0.036, steel)
	var pin := cylinder(press_wheel, 0.075, 0.075, 0.12, Vector3(0.13, 0, 0.03), hot, 10)
	pin.rotation.x = PI * 0.5
	Batch.batch_static(press_wheel)
	press_ram = group(press_mount)
	box(press_ram, Vector3(0.50, 0.23, 0.28), Vector3.ZERO, copper)
	press_head = group(press_ram, Vector3(0.25, 0, 0))
	box(press_head, Vector3(0.18, 0.57, 0.57), Vector3.ZERO, steel)
	for i in 3:
		box(press_head, Vector3(0.075, 0.12, 0.50), Vector3(0.10, -0.17 + float(i) * 0.17, 0), hot)
	Batch.batch_static(press_head)
	press_link = group(press_mount)
	rod(press_link, Vector3.ZERO, Vector3.RIGHT, 0.052, copper)
	Batch.batch_static(press_link)

func _sample_mobile_press(p: float) -> void:
	var hit := contact_beat(event, "forge")
	var unfold := phase(p, 0.17, 0.38) * (1.0 - phase(p, 0.77, 0.96))
	var charge := phase(p, 0.25, hit - 0.06)
	var release := phase(p, hit - 0.06, hit)
	var retract := phase(p, hit + 0.045, 0.88)
	var stroke := (0.18 * charge + 0.82 * release) * (1.0 - retract)
	press_mount.visible = unfold > 0.001
	press_mount.scale = Vector3.ONE * maxf(0.001, unfold)
	press_mount.rotation = Vector3(0, 0, 0.64 * unfold if event == "promotion" else (0.32 * unfold if event == "castle" else 0.0))
	press_wheel.rotation.z = charge * TAU + release * PI - retract * PI * 0.5
	press_ram.position = Vector3(0.48 + stroke * 0.64, 0, 0)
	# The link tracks the eccentric pin and moving carriage in mount space.
	var pin := Vector3(0.17 + cos(press_wheel.rotation.z) * 0.13,
		0.02 + sin(press_wheel.rotation.z) * 0.13, 0.29)
	var end := press_ram.position + Vector3(0, 0, 0.15)
	press_link.position = pin
	press_link.quaternion = Quaternion(Vector3.RIGHT, (end - pin).normalized())
	press_link.scale = Vector3((end - pin).length(), 1, 1)

## Hinged casting dies move as solid assemblies. Each carries its own cooled
## ribs and hot contact face, so the movement remains legible in silhouette.
func _build_dies() -> void:
	for i in 8:
		var a := TAU * float(i) / 8.0
		var radial := Vector3(cos(a), 0, sin(a))
		var center := Vector3.ZERO
		if event.begins_with("capture") or event == "mate":
			center.x = 1.55
		var base := center + radial * 2.0
		var inward := -radial
		if event == "castle":
			base = Vector3(-1.65 + float(i % 4) * 1.1, 0, -1.6 if i < 4 else 1.6)
			inward = Vector3(0, 0, 1 if i < 4 else -1)
		var angle := atan2(-inward.z, inward.x)
		var jaw := group(self)
		die_jaws.append(jaw)
		die_bases.append(base)
		die_inward.append(inward)
		die_angles.append(angle)
		box(jaw, Vector3(0.94, 0.22, 0.48), Vector3(0.30, 0.07, 0), iron)
		box(jaw, Vector3(0.17, 0.27, 0.45), Vector3(0.79, 0.10, 0), copper)
		for rib in 3:
			box(jaw, Vector3(0.10, 0.08, 0.45), Vector3(0.04 + float(rib) * 0.24, 0.21, 0), steel)
		var pin := cylinder(jaw, 0.13, 0.13, 0.60, Vector3(0, 0.03, 0), copper, 10)
		pin.rotation.x = PI * 0.5
		Batch.batch_static(jaw)

func _sample_dies(p: float) -> void:
	for i in die_jaws.size():
		var delay := float(i) * 0.012
		var lift := 0.0
		var close := 0.0
		var hinge := 0.0
		match event:
			"capture_rook":
				# Opposing banks clamp once, just as the heavy die lands.
				delay = float(i % 2) * 0.012
				lift = phase(p, 0.31 + delay, 0.46 + delay) * (1.0 - phase(p, 0.74, 0.96))
				close = phase(p, 0.47 + delay, 0.54 + delay) * (1.0 - phase(p, 0.62, 0.86))
				hinge = 0.21
			"capture_queen":
				# A rotating iris closes in sequence and releases in reverse.
				lift = phase(p, 0.21 + delay, 0.39 + delay) * (1.0 - phase(p, 0.76 + delay * 0.5, 0.98))
				close = phase(p, 0.48 + delay * 0.6, 0.60 + delay * 0.5) * (1.0 - phase(p, 0.68 + delay, 0.95))
				hinge = 0.38
			"castle":
				delay = float(i % 4) * 0.022 + (0.045 if i >= 4 else 0.0)
				lift = phase(p, 0.18 + delay, 0.34 + delay) * (1.0 - phase(p, 0.73 + delay * 0.4, 0.98))
				close = phase(p, 0.37 + delay, 0.53 + delay) * (1.0 - phase(p, 0.66 + delay, 0.94))
				hinge = 0.10
			"promotion":
				lift = phase(p, 0.16 + delay, 0.38 + delay) * (1.0 - phase(p, 0.75 + delay * 0.4, 0.98))
				close = phase(p, 0.32 + delay, 0.57 + delay) * (1.0 - phase(p, 0.69, 0.94))
				hinge = 0.52
			_:
				lift = phase(p, 0.28 + delay, 0.47 + delay) * (1.0 - phase(p, 0.79 + delay * 0.3, 0.99))
				close = phase(p, 0.48 + delay, 0.64 + delay * 0.5) * (1.0 - phase(p, 0.73 + delay, 0.97))
				hinge = 0.29
		var jaw := die_jaws[i]
		jaw.visible = lift > 0.001
		jaw.position = die_bases[i] + die_inward[i] * (close * 0.67) + Vector3.DOWN * (0.40 * (1.0 - lift))
		jaw.rotation = Vector3(0, die_angles[i], close * hinge)

## Slotted cooling plates pivot around the casting die.
func _cooling_jacket(actor: Node3D, trim: Material) -> void:
	var jacket := group(actor, Vector3(0, 0.47, 0))
	jackets.append(jacket)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var panel := group(jacket, Vector3(sin(a) * 0.49, 0, cos(a) * 0.49))
		panel.rotation.y = a
		box(panel, Vector3(0.13, 0.30, 0.065), Vector3.ZERO, trim)
		box(panel, Vector3(0.035, 0.19, 0.073), Vector3(0, 0, 0.008), iron)
		for y: float in [-0.12, 0.12]:
			var stud := cylinder(panel, 0.04, 0.04, 0.075, Vector3(0, y, 0.01), steel, 8)
			stud.rotation.x = PI * 0.5
	Batch.batch_static(jacket)

func _make_pour() -> MeshInstance3D:
	var surface_builder := SurfaceTool.new()
	surface_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for j in 8:
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1),
					Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t := float(i + int(corner.x)) / 24.0
				var a := TAU * float(j + int(corner.y)) / 8.0
				var center := Vector3(0, 3.8 * (1.0 - t * t) + 0.3 * t, -5.8 * (1.0 - t))
				var tangent := Vector3(0, -7.6 * t + 0.3, 5.8).normalized()
				var side := tangent.cross(Vector3.RIGHT).normalized()
				var normal := Vector3.RIGHT * cos(a) + side * sin(a)
				surface_builder.set_normal(normal)
				surface_builder.set_uv(Vector2(t, float(j) / 8.0))
				surface_builder.add_vertex(center + normal * (0.13 + 0.035 * sin(t * PI)))
	# The stream is visible from either side of the arc.
	var shape := surface_builder.commit()
	return mesh(self, shape, Vector3.ZERO, pour_melt)

func _make_cast(actor: Node3D, symbol: String, blades: Array[Node3D]) -> void:
	forms.append(symbol)
	var arms: Array[Node3D] = []
	manipulators.append(arms)
	# A cast iron cuirass and rotating furnace visor replace the small die profile.
	var shell := group(actor, Vector3(0, 0.82, 0))
	armor.append(shell)
	var chest := cylinder(shell, 0.67, 0.37, 0.66, Vector3(0, 0.38, 0), steel, 8)
	chest.scale.z = 0.78
	var lip := cylinder(shell, 0.67, 0.67, 0.085, Vector3(0, 0.70, 0), copper, 8)
	lip.scale.z = 0.79
	cylinder(shell, 0.2, 0.26, 0.22, Vector3(0, 0.83, 0), copper, 12)
	var helm := cylinder(shell, 0.29, 0.37, 0.52, Vector3(0, 1.15, 0), iron, 8)
	helm.scale.z = 1.1
	box(shell, Vector3(0.59, 0.19, 0.18), Vector3(0, 1.21, 0.29), copper)
	box(shell, Vector3(0.46, 0.075, 0.025), Vector3(0, 1.22, 0.39), hot)
	for side in [-1, 1]:
		var collar := cylinder(shell, 0.13, 0.26, 0.46, Vector3(side * 0.38, 1.03, 0), copper, 8)
		collar.rotation.z = -side * 0.35
		for i in 3:
			var rib := box(shell, Vector3(0.085, 0.39, 0.075), Vector3(side * (0.12 + i * 0.14), 0.41, 0.38), copper)
			rib.rotation.z = -side * 0.26
	var crest := cylinder(shell, 0.06, 0.17, 0.28, Vector3(0, 1.53, 0), copper, 8)
	crest.scale.z = 1.8
	match symbol:
		"N":
			box(shell, Vector3(0.48, 0.19, 0.31), Vector3(0.35, 1.06, 0.02), steel).rotation.z = -0.25
			for j in 3:
				box(shell, Vector3(0.1, 0.26, 0.28), Vector3(-0.22 - j * 0.1, 1.42 + j * 0.06, 0), copper).rotation.z = 0.3
		"B":
			for side in [-1, 1]:
				cylinder(shell, 0.035, 0.17, 0.69, Vector3(side * 0.24, 1.46, 0), steel, 8).rotation.z = -side * 0.23
		"R":
			for j in 3:
				box(shell, Vector3(0.19, 0.32, 0.38), Vector3((j - 1) * 0.25, 1.51, 0), copper)
		"Q":
			for j in 5:
				var vane := group(shell, Vector3(0, 1.34, -0.09))
				vane.rotation.z = (j - 2) * 0.27
				box(vane, Vector3(0.1, 0.52, 0.24), Vector3(0, 0.26, 0), copper)
		"K":
			box(shell, Vector3(0.17, 0.59, 0.26), Vector3(0, 1.49, 0), steel)
			box(shell, Vector3(0.6, 0.13, 0.27), Vector3(0, 1.58, 0), copper)
	Batch.batch_static(shell)
	# Heat vents hinge open on the breastplate before the press stroke.
	var vents: Array[Node3D] = []
	vent_rows.append(vents)
	for j in 3:
		var vent := group(shell, Vector3(0, 0.22 + j * 0.13, 0.43))
		box(vent, Vector3(0.30, 0.065, 0.07), Vector3(0, 0, 0.025), iron)
		for side in [-1.0, 1.0]:
			box(vent, Vector3(0.045, 0.075, 0.085), Vector3(side * 0.13, 0, 0.026), copper)
		Batch.batch_static(vent)
		vents.append(vent)
	cylinder(actor, 0.71, 0.84, 0.2, Vector3(0, 0.1, 0), iron, 12)
	ring(actor, 0.64, 0.075, Vector3(0, 0.22, 0), copper)
	cylinder(actor, 0.32, 0.55, 1.13, Vector3(0, 0.81, 0), copper, 12)
	ring(actor, 0.4, 0.065, Vector3(0, 1.3, 0), hot)
	var crown := group(actor, Vector3(0, 1.3, 0))
	crowns.append(crown)
	var head := group(crown, Vector3(0, -1.3, 0))
	cylinder(actor, 0.13, 0.15, 0.68, Vector3(0, 1.36, 0), steel, 12)
	match symbol:
		"N":
			for i in 5:
				var bead := sphere(head, 0.26, Vector3(i * i * 0.027 - 0.15, 1.48 + i * 0.22, 0), copper)
				bead.scale = Vector3(1.0, 1.1, 1.2)
			var muzzle := sphere(head, 0.29, Vector3(0.62, 2.28, 0), steel)
			muzzle.scale = Vector3(1.75, 0.7, 0.8)
		"B":
			for side in [-1, 1]:
				var spike := cylinder(head, 0.025, 0.23, 1.02, Vector3(side * 0.21, 1.87, 0), copper, 10)
				spike.rotation.z = side * 0.25
		"R":
			cylinder(head, 0.58, 0.39, 0.38, Vector3(0, 1.52, 0), steel, 12)
			for i in 4:
				var a := TAU * i / 4.0
				box(head, Vector3(0.36, 0.42, 0.36), Vector3(cos(a) * 0.42, 1.89, sin(a) * 0.42), copper)
		"Q":
			cylinder(head, 0.55, 0.3, 0.35, Vector3(0, 1.48, 0), copper, 12)
			for i in 5:
				var a := TAU * i / 5.0
				rod(head, Vector3(cos(a) * 0.4, 1.55, sin(a) * 0.4), Vector3(cos(a) * 0.58, 2.19, sin(a) * 0.58), 0.09, copper)
				sphere(head, 0.12, Vector3(cos(a) * 0.58, 2.2, sin(a) * 0.58), core)
		"K":
			cylinder(head, 0.19, 0.43, 0.55, Vector3(0, 1.6, 0), copper, 12)
			box(head, Vector3(0.19, 0.72, 0.22), Vector3(0, 2.09, 0), steel)
			box(head, Vector3(0.66, 0.17, 0.22), Vector3(0, 2.19, 0), copper)
		_:
			sphere(head, 0.35, Vector3(0, 1.56, 0), copper)
			ring(head, 0.28, 0.045, Vector3(0, 1.58, 0), hot)
	for i in 6:
		var a := TAU * i / 6.0
		var vane := group(actor, Vector3(cos(a) * 0.4, 0.75, sin(a) * 0.4))
		vane.rotation.y = -a
		var fin := box(vane, Vector3(0.15, 0.87, 0.34), Vector3(0.08, 0, 0), steel)
		fin.rotation.z = -0.18
		blades.append(vane)
	# A molten seam winds up each die, following its tapered wall.
	var spiral := group(actor)
	spirals.append(spiral)
	for i in 16:
		var a := TAU * float(i) / 8.0
		var b := TAU * float(i + 1) / 8.0
		var r := 0.56 - float(i) * 0.014
		var s := 0.56 - float(i + 1) * 0.014
		rod(spiral, Vector3(cos(a) * r, 0.29 + i * 0.062, sin(a) * r),
			Vector3(cos(b) * s, 0.29 + (i + 1) * 0.062, sin(b) * s), 0.032, melt)
	Batch.batch_static(spiral)
	# Hinged casting arms expose their steel joints and telescoping dies.
	for side in [-1, 1]:
		var arm := group(actor, Vector3(side * 0.26, 1.04, 0))
		arms.append(arm)
		var hinge := cylinder(arm, 0.22, 0.22, 0.44, Vector3.ZERO, copper, 12)
		hinge.rotation.x = PI * 0.5
		box(arm, Vector3(0.6, 0.33, 0.39), Vector3(side * 0.35, 0, 0), steel)
		var joint := group(arm, Vector3(side * 0.62, 0, 0))
		arm.set_meta("joint", joint)
		var pin := cylinder(joint, 0.18, 0.18, 0.46, Vector3.ZERO, copper, 12)
		pin.rotation.x = PI * 0.5
		rod(joint, Vector3.ZERO, Vector3(side * 0.54, 0, 0), 0.11, steel)
		box(joint, Vector3(0.4, 0.48, 0.49), Vector3(side * 0.64, 0, 0), copper)
		Batch.batch_static(joint)

func _sample_scene(p: float) -> void:
	if is_instance_valid(room_reveal):
		room_reveal.sample(p, contact_beat(event, "forge"), _target_landmark)
	_sample_mobile_press(p)
	_sample_quench_lanes(p)
	_sample_dies(p)
	melt.set_shader_parameter("progress", p)
	pour_melt.set_shader_parameter("progress", p)
	pour_melt.set_shader_parameter("flow_front", phase(p, 0.12, 0.47) * (1.0 - phase(p, 0.83, 0.98)))
	pour.visible = event == "promotion" or event == "mate"
	var cast := phase(p, 0.24, 0.43) * (1.0 - phase(p, 0.73, 0.90))
	var hit_time := 0.60 if event == "capture_queen" else (0.54 if event == "capture_rook" else 0.64)
	var wind := pulse(p, 0.25, 0.39, 0.46)
	var press := pulse(p, hit_time - 0.018, hit_time + 0.025, 0.86)
	var recoil := sin(phase(p, hit_time, 0.84) * PI) * (1.0 - phase(p, 0.74, 0.88))
	var travel := phase(p, 0.43, hit_time)
	var capture := event.begins_with("capture")
	var castle := event == "castle"
	var promotion_event := event == "promotion"
	var unfold := cast
	# Doors lead the pour and settle in sequence after the press has released.
	for i in furnace_doors.size():
		var side := -1.0 if i == 0 else 1.0
		var open := phase(p, 0.08 + i * 0.045, 0.35 + i * 0.045) * (1.0 - phase(p, 0.76, 0.98))
		furnace_doors[i].rotation.y = side * open * (1.02 if event == "mate" else 0.78)
	crucible.rotation.x = -unfold * (0.25 if promotion_event else 0.08)
	for i in gears.size():
		gears[i].rotation.z = (1 if i == 0 else -1) * p * TAU * (1.25 if event == "capture_queen" else 0.65)
	actors[0].position = Vector3(-2.0 + (3.35 if capture else 1.2) * travel, 0.04, 0.72 * sin(travel * PI) if castle else 0.0)
	if castle:
		actors[0].position.x = -2.0 + 2.85 * phase(p, 0.40, 0.63)
	if capture or castle:
		actors[0].position.x -= wind * 0.30 + recoil * 0.12
	actors[0].rotation.y = press * (2.1 if event == "capture_queen" else 0.35)
	actors[0].rotation.z = wind * 0.16 - recoil * 0.08
	if event == "capture_queen":
		actors[0].position.z = -sin(travel * PI) * 0.9
	actors[0].visible = true
	if event == "mate":
		actors[0].position.x = -2.0 + 3.35 * pow(travel, 1.65)
	if capture or event == "mate":
		# The press builds pressure, releases quickly and stops at the die.
		var release_stroke := pow(travel, 1.65)
		if capture:
			actors[0].position.x += (release_stroke - travel) * 3.35
		var arc := sin(release_stroke * PI)
		match attacker:
			"N":
				actors[0].position.y += arc * 0.36
				actors[0].rotation.z -= arc * 0.22
			"B":
				actors[0].position.z += arc * 0.28
				actors[0].rotation.z -= arc * 0.12
			"Q":
				actors[0].position.z -= arc * 0.32
				actors[0].rotation.y -= arc * 0.78
			"K":
				actors[0].rotation.z -= arc * 0.14
			_:
				actors[0].rotation.z -= arc * 0.20
	actors[0].scale = Vector3.ONE
	actors[1].visible = not promotion_event and (not capture or p < 0.84)
	if castle:
		actors[1].position = Vector3(1.8 - 3.4 * phase(p, 0.45, 0.69), 0.04, -1.35)
		actors[1].rotation.y = cast * 0.45
	else:
		var intake := phase(p, hit_time, 0.83) if capture else 0.0
		actors[1].position = Vector3(2.0 + intake * 0.55, 0.04 - intake * 2.45,
			intake * (0.32 if event == "capture_queen" else 0.0))
		actors[1].rotation.z = -intake * (0.85 if event == "capture_rook" else 0.32)
		actors[1].rotation.y = intake * (1.7 if event == "capture_queen" else 0.0)
	actors[1].scale = Vector3.ONE
	if promotion_event:
		var cast_t := phase(p, 0.23, 0.63)
		actors[0].position = Vector3(-0.15 * sin(cast_t * PI), 0.04 + sin(cast_t * PI) * 0.30, 0)
		actors[0].rotation.y = sin(cast_t * PI) * 0.48
		actors[0].visible = p < 0.60
	actors[2].visible = promotion_event and p >= 0.60
	actors[2].position = Vector3(0, 0.04 + (1.0 - phase(p, 0.58, 0.80)) * 0.6, 0)
	actors[2].scale = Vector3.ONE
	for n in actors.size():
		jackets[n].rotation.y = cast * (0.55 if forms[n] == "Q" else 0.22) - wind * 0.08
		jackets[n].position.y = 0.47 + cast * 0.07
		Batch.place_shadow(shadows[n], actors[n], 0.063)
		spirals[n].rotation.y = cast * (3.0 if event == "capture_queen" else 0.8)
		var crown := crowns[n]
		crown.position = Vector3(0, 1.3, 0)
		crown.rotation = Vector3.ZERO
		match forms[n]:
			"N":
				crown.rotation.z = -cast * 0.42
			"B":
				crown.position.y += cast * 0.32
				crown.rotation.y = cast * 0.4
			"R":
				crown.position.y += cast * 0.38
			"Q":
				crown.rotation.y = cast * 1.5
			"K":
				crown.position.y += press * 0.35
			_:
				crown.rotation.y = cast * 0.6
		crown.scale = Vector3.ONE * maxf(0.07, 1.0 - unfold * 0.93)
		armor[n].visible = unfold > 0.005
		armor[n].scale = Vector3.ONE * maxf(0.001, unfold)
		armor[n].rotation.y = press * (0.75 if event == "capture_queen" else 0.12)
		armor[n].rotation.z = -unfold * (0.32 if forms[n] == "N" else 0.02)
		for j in vent_rows[n].size():
			var vent: Node3D = vent_rows[n][j]
			var open := phase(cast, float(j) * 0.10, 0.92)
			vent.rotation.x = -open * (0.60 if forms[n] == "Q" else 0.42) - press * 0.14
		for i in manipulators[n].size():
			var arm: Node3D = manipulators[n][i]
			var side := -1.0 if i == 0 else 1.0
			arm.visible = unfold > 0.005
			arm.scale = Vector3.ONE * maxf(0.001, unfold)
			var tension := pulse(p, 0.26 + float(i) * 0.025, 0.39 + float(i) * 0.02, 0.49)
			var return_stroke := sin(phase(p, hit_time, 0.88) * PI) * (1.0 - phase(p, 0.78, 0.94))
			arm.rotation.y = side * (0.2 + (press * 1.1 if event == "capture_queen" else 0.0) + tension * 0.28)
			arm.rotation.z = side * (unfold * 0.5 + tension * 0.35 - return_stroke * 0.18
				- (press * 0.85 if event == "capture_rook" else 0.0))
			var joint: Node3D = arm.get_meta("joint")
			joint.rotation.z = -side * (unfold * (0.9 if forms[n] == "N" else 0.3) + tension * 0.32
				- press * (0.24 if event == "capture_rook" else 0.10))
		for i in fins[n].size():
			var fin: Node3D = fins[n][i]
			fin.rotation.z = -cast * (0.55 + 0.15 * sin(float(i)))
			fin.position.y = 0.75 + cast * 0.18
	for i in hammers.size():
		var hammer := hammers[i]
		var stroke := press if not castle else pulse(p, 0.23 + i * 0.18, 0.50 + i * 0.15, 0.79 + i * 0.18)
		if event == "mate":
			stroke = pulse(p, 0.24, 0.62, 0.94)
		if event == "capture_rook":
			stroke = press if i == 1 else press * 0.2
		elif event == "capture_queen":
			stroke = pulse(p, 0.30 + i * 0.08, 0.60 + i * 0.04, 0.91) * 0.5
		hammer.position.y = -stroke * (1.8 if event == "mate" else 1.2)
		var closing := 1.3 if event == "mate" else 2.4
		hammer.position.x = (-1 if i == 0 else 1) * closing
		if event == "capture_queen":
			hammer.rotation.y = (-1 if i == 0 else 1) * press * 0.4
	for i in sparks.size():
		var q := pulse(p, hit_time + Batch.noise(i + 71) * 0.04, hit_time + 0.13, 0.98)
		var a := TAU * Batch.noise(i + 30)
		if event == "capture_rook":
			a = -0.6 + Batch.noise(i + 30) * 1.2
		elif event == "capture_queen":
			a += q * 2.5
		sparks[i].visible = q > 0.001
		sparks[i].position = Vector3((1.5 if capture else 0.0) + cos(a) * q * 2.7,
			0.2 + q * (0.6 + Batch.noise(i + 4) * 2.8), sin(a) * q * 2.0)
		sparks[i].rotation.z = a + q * 2.0
		sparks[i].scale = Vector3.ONE * maxf(0.001, q)
	furnace_light.position = Vector3(0, 1.8 + wind * 0.35, -0.3 + press * 0.45)
	furnace_light.light_energy = (4.0 + press * 2.2 + wind * 0.5) * (1.0 if lights_enabled else 0.72)
	var angle := -0.85 + p * 1.7
	var eye := Vector3(sin(angle) * 9.0, 2.9 + (1.0 - press) * 2.2, cos(angle) * 9.0)
	match event:
		"castle":
			eye = Vector3(-6.0 + p * 12.0, 5.4, 8.5)
		"promotion":
			eye = Vector3(3.2, 1.4 + p * 4.5, 8.3 - press)
		"mate":
			eye = Vector3(0.0, 2.0 + (1.0 - press) * 2.8, 8.8 - press * 1.1)
		"capture_rook":
			eye = Vector3(-5.0 + 8.0 * p, 2.0, 8.5)
		"capture_queen":
			eye = Vector3(8.5 * cos(p * 2.0 + 0.9), 3.0 + press * 2.0, 8.5 * sin(p * 2.0 + 0.9))
	cam_at(eye, Vector3(0, 1.75, -0.5), 39.0 - 4.0 * press)
