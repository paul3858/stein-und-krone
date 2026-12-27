extends Node3D
## Geology, woodland and foundry room mechanisms. Absolute-time sampling keeps
## scrubbing and repeated playback identical. No gameplay objects are owned here.

const Batch := preload("res://cinematics/world_material_tools.gd")
var parts: Array[Dictionary] = []
var mats: Array = []
var world := ""
var event := ""
var variant := 0
var lamp: OmniLight3D
var _meshes: Dictionary = {}

func configure(skin: String, kind: String, film_variant: int, materials: Array, lighting: bool) -> void:
	world = skin
	event = kind
	variant = posmod(film_variant, 3)
	mats = materials
	match world:
		"stone": _stone()
		"forest": _forest()
		"forge": _forge()
	_event_details()
	if lighting:
		lamp = OmniLight3D.new()
		lamp.position = Vector3(0, 4.5, -4.5)
		lamp.light_color = {"stone": Color("#ffd199"), "forest": Color("#a6edac"), "forge": Color("#ff782c")}[world]
		lamp.omni_range = 10.0
		lamp.shadow_enabled = false
		lamp.light_energy = 0.0
		add_child(lamp)
	sample(0.0, 0.58)

func _mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		var shape: PrimitiveMesh
		match kind:
			"box": shape = BoxMesh.new()
			"round":
				var sphere := SphereMesh.new()
				sphere.radial_segments = 8
				sphere.rings = 4
				shape = sphere
			_:
				var cone := CylinderMesh.new()
				cone.radial_segments = 6 if kind == "crystal" else 8
				cone.rings = 1
				cone.top_radius = 0.18 if kind == "crystal" else 0.32
				cone.bottom_radius = 0.5
				shape = cone
		_meshes[kind] = shape
	return _meshes[kind]

func _piece(parent: Node3D, kind: String, at: Vector3, size: Vector3, material: int, tilt := Vector3.ZERO) -> void:
	var item := MeshInstance3D.new()
	item.mesh = _mesh(kind)
	item.material_override = mats[material]
	item.position = at
	item.scale = size
	item.rotation = tilt
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)

func _joint(at: Vector3, mode: String, delay: float, side: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	parts.append({"node": n, "base": at, "mode": mode, "delay": delay, "side": side})
	return n

func _finish(n: Node3D) -> void:
	Batch.batch_static(n)

func _event_details() -> void:
	# A second wake marks the rook's route. Promotion instead lifts the
	# material's own crown from below the pawn, with a different profile.
	if event != "castle" and event != "promotion" and event != "mate":
		return
	var count := 4 if event == "castle" else 6
	for i in count:
		var a := TAU * float(i) / float(count)
		var n := _joint(Vector3(1.5 + cos(a) * 0.95, -0.10, sin(a) * 0.95), "special", float(i % 3) * 0.012, a)
		match world:
			"stone":
				_piece(n, "crystal", Vector3.ZERO, Vector3(0.26, 0.9 if event == "promotion" else 0.42, 0.26), 0, Vector3(0, 0, 0.23))
				_piece(n, "box", Vector3(0, 0.08, 0), Vector3(0.34, 0.09, 0.34), 3)
			"forest":
				_piece(n, "stem", Vector3(0, 0.18, 0), Vector3(0.14, 0.7, 0.14), 0, Vector3(0.24, 0, 0))
				_piece(n, "round", Vector3(0, 0.48, 0), Vector3(0.32, 0.16, 0.32), 4)
			"forge":
				_piece(n, "box", Vector3.ZERO, Vector3(0.3, 0.5, 0.3), 1)
				_piece(n, "box", Vector3(0, 0.26, 0), Vector3(0.25, 0.045, 0.25), 4)
		_finish(n)

func _stone() -> void:
	# Three geological mechanisms: lifting strata, lateral faults and an
	# unfolding crystal vault. Each has a different silhouette and travel axis.
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var k := float(i % 4)
		var at := Vector3(side * (4.0 + k * 1.25), 0, -6.2 - k * 0.45)
		var n := _joint(at, "rock", 0.012 * k, side)
		if variant == 0:
			for j in 4:
				var y := 0.55 + j * 0.95
				_piece(n, "box", Vector3(side * j * 0.11, y, -j * 0.12), Vector3(1.7, 0.86, 1.5), 1 if j % 2 else 2, Vector3(0, 0, side * 0.025))
				_piece(n, "box", Vector3(side * j * 0.11, y + 0.45, -j * 0.12), Vector3(1.6, 0.045, 1.45), 3)
		elif variant == 1:
			_piece(n, "box", Vector3(0, 2.0, 0), Vector3(1.45, 4.0 + k * 0.35, 1.8), 2)
			for j in 4:
				_piece(n, "box", Vector3(0, 0.7 + j * 1.0, 0.04), Vector3(1.5, 0.1, 1.85), 3, Vector3(0, 0, side * 0.12))
		else:
			for j in 3:
				_piece(n, "crystal", Vector3((j - 1) * 0.45, 1.6 + j * 0.45, 0), Vector3(0.9, 3.2 + j * 0.9, 1.0), 0 if j % 2 else 2, Vector3(0, 0, side * 0.12))
		_finish(n)
	# Radial fractured plates respond to the contact, well below the pieces.
	for i in 7:
		var a := TAU * float(i) / 7.0
		var n := _joint(Vector3(1.5 + cos(a) * 0.68, -0.07, sin(a) * 0.68), "impact", 0.008 * float(i % 3), a)
		_piece(n, "crystal", Vector3.ZERO, Vector3(0.25, 0.55, 0.34), 0 if i % 2 else 2, Vector3(0, a, 0.3))
		_finish(n)
	# A split capstone exposes the mineral strata in the roof of the cavern.
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var k := float(i % 3)
		var n := _joint(Vector3(side * (0.9 + k * 1.9), 6.7 - k * 0.34, -8.0), "roof", k * 0.015, side)
		_piece(n, "box", Vector3.ZERO, Vector3(2.0, 0.75, 2.6), 2)
		_piece(n, "box", Vector3(0, -0.39, 0), Vector3(1.85, 0.08, 2.4), 3)
		_piece(n, "crystal", Vector3(0, -0.63, 0), Vector3(0.45, 0.7, 0.5), 0, Vector3(PI, 0, 0))
		_finish(n)

func _forest() -> void:
	# Roots climb, boughs cross, or flowers unfurl according to the selected film.
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var k := float(i % 4)
		var n := _joint(Vector3(side * (3.8 + k * 1.2), 0, -6.4 - k * 0.5), "growth", k * 0.016, side)
		if variant == 0:
			for j in 4:
				var z := float(j)
				_piece(n, "stem", Vector3(-side * z * 0.35, 0.7 + z * 1.05, 0), Vector3(0.72 - z * 0.09, 1.6, 0.72 - z * 0.09), 0, Vector3(0, 0, side * 0.32))
				_piece(n, "round", Vector3(-side * z * 0.35, 1.45 + z * 1.02, 0), Vector3(1.1, 0.52, 1.05), 2)
		elif variant == 1:
			for j in 4:
				var x := float(j)
				_piece(n, "stem", Vector3(-side * x * 0.48, 0.9 + x * 0.88, 0), Vector3(0.42, 1.8, 0.42), 0, Vector3(0, 0, side * 0.52))
				_piece(n, "round", Vector3(-side * x * 0.48, 1.6 + x * 0.9, 0), Vector3(1.45, 0.65, 1.2), 2)
		else:
			_piece(n, "stem", Vector3(0, 1.8, 0), Vector3(0.46, 3.6, 0.46), 0)
			for j in 5:
				var a := TAU * float(j) / 5.0
				_piece(n, "round", Vector3(cos(a) * 0.6, 3.65, sin(a) * 0.6), Vector3(0.75, 0.38, 0.75), 4)
			_piece(n, "round", Vector3(0, 3.7, 0), Vector3(0.48, 0.46, 0.48), 5)
		_finish(n)
	for i in 7:
		var a := TAU * float(i) / 7.0
		var n := _joint(Vector3(1.5 + cos(a) * 0.7, -0.10, sin(a) * 0.7), "impact", 0.008 * float(i % 3), a)
		_piece(n, "stem", Vector3(0, 0.23, 0), Vector3(0.19, 0.6, 0.19), 0, Vector3(sin(a) * 0.32, 0, cos(a) * 0.32))
		_piece(n, "round", Vector3(0, 0.5, 0), Vector3(0.37, 0.2, 0.37), 4 if variant == 2 else 2)
		_finish(n)
	# Hanging seed clusters and interwoven boughs form the moving canopy.
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var k := float(i % 3)
		var n := _joint(Vector3(side * (0.8 + k * 1.8), 6.0 - k * 0.38, -8.2), "canopy", k * 0.018, side)
		_piece(n, "stem", Vector3.ZERO, Vector3(0.44, 2.5, 0.44), 0, Vector3(0, 0, PI * 0.5))
		for j in 3:
			var x := float(j - 1) * 0.72
			_piece(n, "round", Vector3(x, 0.15, 0), Vector3(0.95, 0.43, 0.85), 2 if j % 2 else 3)
			_piece(n, "stem", Vector3(x, -0.38, 0), Vector3(0.06, 0.8, 0.06), 0)
			_piece(n, "crystal", Vector3(x, -0.84, 0), Vector3(0.22, 0.38, 0.22), 4)
		_finish(n)

func _forge() -> void:
	# Sliding dies, a descending press, and hinged casting troughs.
	for i in 8:
		var side := -1.0 if i < 4 else 1.0
		var k := float(i % 4)
		var n := _joint(Vector3(side * (3.7 + k * 1.25), 0, -6.5 - k * 0.4), "machine", k * 0.012, side)
		if variant == 0:
			_piece(n, "box", Vector3(0, 2.4, 0), Vector3(1.25, 4.8, 1.1), 0)
			for j in 5:
				_piece(n, "box", Vector3(0, 0.55 + j * 0.9, 0.57), Vector3(1.15, 0.13, 0.16), 2)
				_piece(n, "round", Vector3(0, 0.72 + j * 0.9, 0.62), Vector3(0.22, 0.22, 0.18), 1)
		elif variant == 1:
			_piece(n, "stem", Vector3(0, 2.5, 0), Vector3(0.65, 5.0, 0.65), 1)
			for j in 4:
				_piece(n, "box", Vector3(0, 0.6 + j * 1.15, 0), Vector3(1.3, 0.3, 1.2), 0)
				_piece(n, "box", Vector3(0, 0.8 + j * 1.15, 0), Vector3(1.2, 0.07, 1.15), 3)
		else:
			_piece(n, "box", Vector3(0, 1.6, 0), Vector3(1.4, 3.2, 1.1), 0)
			_piece(n, "box", Vector3(0, 3.28, 0), Vector3(1.55, 0.2, 1.45), 2)
			_piece(n, "box", Vector3(0, 3.39, 0), Vector3(1.12, 0.08, 1.0), 4)
		_finish(n)
	for i in 7:
		var a := TAU * float(i) / 7.0
		var n := _joint(Vector3(1.5 + cos(a) * 0.7, -0.09, sin(a) * 0.7), "impact", 0.008 * float(i % 3), a)
		_piece(n, "box", Vector3(0, 0.12, 0), Vector3(0.28, 0.25, 0.42), 1, Vector3(0, a, 0))
		_piece(n, "box", Vector3(0, 0.255, 0), Vector3(0.18, 0.035, 0.28), 4, Vector3(0, a, 0))
		_finish(n)
	# Suspended press crossheads and their copper-guided rams.
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var k := float(i % 3)
		var n := _joint(Vector3(side * (1.0 + k * 2.1), 6.5, -8.6), "press", k * 0.014, side)
		_piece(n, "box", Vector3.ZERO, Vector3(1.9, 0.65, 2.2), 0)
		_piece(n, "stem", Vector3(0, -0.68, 0), Vector3(0.46, 1.2, 0.46), 1)
		_piece(n, "box", Vector3(0, -1.3, 0), Vector3(1.25, 0.3, 1.4), 2)
		_piece(n, "box", Vector3(0, -1.47, 0), Vector3(0.95, 0.07, 1.1), 3)
		_finish(n)

func sample(p: float, contact: float, target := Vector3(1.5, 0, 0)) -> void:
	for part in parts:
		var n: Node3D = part["node"]
		var base: Vector3 = part["base"]
		var delay: float = part["delay"]
		var side: float = part["side"]
		var opening := smoothstep(0.18 + delay, 0.43 + delay, p) * (1.0 - smoothstep(0.77 + delay, 0.99, p))
		var hit := smoothstep(contact - 0.035 + delay, contact + 0.025 + delay, p) * (1.0 - smoothstep(contact + 0.07 + delay, minf(1.0, contact + 0.24 + delay), p))
		var force := 0.65 if event == "capture_rook" else (1.15 if event == "capture_queen" or event == "mate" else 0.40)
		# Castling opens the two sides together; coronation lifts the vault.
		var lift := opening * (1.55 if event == "promotion" else (0.65 if event == "castle" else 1.0))
		n.position = base
		n.rotation = Vector3.ZERO
		n.scale = Vector3.ONE
		match String(part["mode"]):
			"rock":
				if variant == 0:
					n.position.y += lift * 0.7
				elif variant == 1:
					n.position.x += side * lift * 0.85
					n.rotation.z = side * opening * 0.12
				else:
					n.rotation.z = side * opening * 0.18
					n.position.y += opening * 0.35
			"growth":
				n.scale.y = 0.78 + opening * 0.40
				n.rotation.z = side * opening * (0.20 if variant == 1 else 0.07)
			"machine":
				if variant == 0:
					n.position.x += side * opening * 0.8
				elif variant == 1:
					n.position.y -= opening * 0.55 + hit * 0.18
				else:
					n.rotation.z = side * opening * 0.24
			"impact":
				n.position.x += target.x - 1.5
				n.position.z += target.z
				n.position.y += hit * force * 0.23
				n.scale = Vector3.ONE * maxf(0.001, hit * force)
			"special":
				n.position.x += target.x - 1.5
				n.position.z += target.z
				if event == "castle":
					n.position.x -= 2.5
					n.position.z -= 1.35
				var crown := smoothstep(contact - 0.09 + delay, contact + 0.02 + delay, p) * (1.0 - smoothstep(0.77 + delay, 0.98, p))
				n.scale = Vector3.ONE * maxf(0.001, crown)
				n.rotation.y = side * crown * (0.25 + 0.17 * variant)
			"roof":
				n.position.y += lift * 0.55
				n.rotation.z = side * opening * (0.08 + 0.04 * variant)
			"canopy":
				n.position.y += lift * 0.24
				n.rotation.z = side * opening * (0.12 + 0.05 * variant)
			"press":
				n.position.y -= lift * 0.45 + hit * force * 0.25
				n.rotation.z = side * opening * 0.035 * variant
	if is_instance_valid(lamp):
		var pulse := smoothstep(contact - 0.09, contact + 0.015, p) * (1.0 - smoothstep(contact + 0.03, minf(1.0, contact + 0.21), p))
		lamp.light_energy = pulse * (2.1 if world == "forge" else 1.3)
