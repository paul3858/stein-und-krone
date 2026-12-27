extends Node3D
## Film-only room mechanisms for the imperial, jade and aurora worlds.
## The three worlds use different geometry and movement. All poses are absolute.

var skin := ""
var event := ""
var variant := 0
var _parts: Array[Dictionary] = []
var _inks: Array[Material] = []
var _box := BoxMesh.new()
var _rod := CylinderMesh.new()

func configure(world: String, kind: String, style: int) -> void:
	skin = world
	event = kind
	variant = clampi(style, 0, 2)
	if variant == 0:
		return
	var colors := {
		"porcelain": [Color("#d5cdb8"), Color("#28577e"), Color("#c59a53")],
		"jade": [Color("#367960"), Color("#184b41"), Color("#cfad66")],
		"aurora": [Color("#5c93ac"), Color("#384c79"), Color("#88dec7")],
	}
	if not colors.has(skin):
		return
	for i in range(3):
		var ink := StandardMaterial3D.new()
		ink.albedo_color = colors[skin][i]
		ink.metallic = 0.62 if i == 2 and skin != "aurora" else 0.18
		ink.roughness = 0.26 if skin != "jade" else 0.38
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		if skin == "aurora" and i == 2:
			ink.emission_enabled = true
			ink.emission = colors[skin][i]
			ink.emission_energy_multiplier = 0.34
		_inks.append(ink)
	_box.size = Vector3.ONE
	_rod.top_radius = 0.5
	_rod.bottom_radius = 0.5
	_rod.height = 1.0
	_rod.radial_segments = 8
	match skin:
		"porcelain": _porcelain()
		"jade": _jade()
		"aurora": _aurora()
	sample(0.0, 0.61)

func _part(at: Vector3, delay: float, movement: Vector3, turn: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	node.position = at
	_parts.append({"node": node, "base": at, "delay": delay, "move": movement, "turn": turn})
	return node

func _stamp(batch: Dictionary, ink: int, shape: Mesh, at: Vector3, size: Vector3,
		basis := Basis.IDENTITY) -> void:
	if not batch.has(ink):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[ink] = surface
	(batch[ink] as SurfaceTool).append_from(shape, 0, Transform3D(basis.scaled_local(size), at))

func _rod_between(batch: Dictionary, ink: int, a: Vector3, b: Vector3, width: float) -> void:
	var d := b - a
	if d.length_squared() < 0.00001:
		return
	_stamp(batch, ink, _rod, (a + b) * 0.5, Vector3(width, d.length(), width),
		Basis(Quaternion(Vector3.UP, d.normalized())))

func _finish(node: Node3D, batch: Dictionary) -> void:
	for ink: int in batch:
		var mesh := MeshInstance3D.new()
		mesh.mesh = (batch[ink] as SurfaceTool).commit()
		mesh.material_override = _inks[ink]
		node.add_child(mesh)

## The first design lifts glazed eaves; the second turns suspended medallions.
func _porcelain() -> void:
	if variant == 1:
		_porcelain_eaves()
		return
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			var panel := _part(Vector3(side * (3.9 + i * 0.94), 2.25 + i * 0.28, -5.3 - i * 0.4),
				float(i) * 0.025, Vector3(0, 0.36, 0), Vector3(0, side * 0.70, side * 0.12))
			var batch := {}
			var disk_basis := Basis(Vector3.RIGHT, PI * 0.5)
			_stamp(batch, 0, _rod, Vector3.ZERO, Vector3(0.78, 0.09, 0.78), disk_basis)
			_rod_between(batch, 2, Vector3(0, 0.38, 0), Vector3(0, 0.92, 0), 0.025)
			for j in range(12):
				var a := TAU * float(j) / 12.0
				var b := TAU * float(j + 1) / 12.0
				var rim := Vector3(cos(a) * 0.40, sin(a) * 0.40, 0.05)
				var next := Vector3(cos(b) * 0.40, sin(b) * 0.40, 0.05)
				_rod_between(batch, 2, rim, next, 0.025)
				if j % 2 == 0:
					_rod_between(batch, 1, Vector3(0, 0, 0.07), rim * 0.76 + Vector3(0, 0, 0.025), 0.036)
			_finish(panel, batch)

## Suspended glazed eaves form the first design.
## The roof tiles lift in sequence and the bronze pendants lag below them.
func _porcelain_eaves() -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			var roof := _part(Vector3(side * (3.4 + i * 1.15), 3.65 + i * 0.12, -5.7 - i * 0.22),
				float(i) * 0.035, Vector3(0, 0.72, 0), Vector3(0.08, 0, side * 0.12))
			var batch := {}
			for tile in range(6):
				var x := (float(tile) - 2.5) * 0.19
				var rise := pow(absf(x), 2.0) * 0.30
				_stamp(batch, 0, _rod, Vector3(x, rise, 0), Vector3(0.18, 0.93, 0.18),
					Basis(Vector3.RIGHT, PI * 0.5))
				_stamp(batch, 1, _box, Vector3(x, rise - 0.06, 0.49), Vector3(0.17, 0.12, 0.10))
			_stamp(batch, 2, _box, Vector3(0, -0.13, 0), Vector3(1.25, 0.10, 0.85))
			_finish(roof, batch)
			var bell := _part(roof.position + Vector3(0, -0.20, 0.30),
				0.045 + float(i) * 0.035, Vector3(0, 0.55, 0), Vector3(0, 0, side * 0.20))
			var bell_batch := {}
			_rod_between(bell_batch, 2, Vector3.ZERO, Vector3(0, -0.45, 0), 0.025)
			_stamp(bell_batch, 1, _rod, Vector3(0, -0.55, 0), Vector3(0.23, 0.23, 0.23))
			_stamp(bell_batch, 2, _rod, Vector3(0, -0.68, 0), Vector3(0.27, 0.05, 0.27))
			_finish(bell, bell_batch)

## Jade slabs rise on carved square sockets. The other arrangement rotates
## paired gate leaves around their vertical hinges.
func _jade() -> void:
	if variant == 2:
		_jade_gates()
		return
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			var at := Vector3(side * (4.0 + i * 0.82), 0.08, -3.8 - i * 0.85)
			var slab := _part(at, float(i) * 0.035,
				Vector3(side * 0.12, 0.65 + float(i) * 0.20, -0.10) if variant == 1 else Vector3(0, 0.2, 0),
				Vector3(0, side * (0.16 if variant == 1 else 0.85), 0))
			var batch := {}
			var h := 0.65 + float(i) * 0.35 if variant == 1 else 2.65
			_stamp(batch, 0, _box, Vector3(0, h * 0.5, 0), Vector3(0.79, h, 0.24))
			_stamp(batch, 1, _box, Vector3(0, h * 0.5, 0.13), Vector3(0.60, h * 0.78, 0.035))
			for s: float in [-1.0, 1.0]:
				_rod_between(batch, 2, Vector3(s * 0.26, h * 0.22, 0.16),
					Vector3(0, h * 0.5, 0.16), 0.035)
				_rod_between(batch, 2, Vector3(0, h * 0.5, 0.16),
					Vector3(s * 0.26, h * 0.78, 0.16), 0.035)
			for y: float in [0.06, h - 0.06]:
				_stamp(batch, 2, _box, Vector3(0, y, 0), Vector3(0.85, 0.065, 0.28))
			_finish(slab, batch)

## Carved gate leaves rotate about their outer hinges. A stepped lintel and
## inset bronze fretwork remain visible as the two halves swing apart.
func _jade_gates() -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(2):
			var leaf := _part(Vector3(side * (3.5 + i * 1.9), 0.10, -5.0 - i * 0.75),
				float(i) * 0.04, Vector3.ZERO, Vector3(0, side * 0.88, 0))
			var batch := {}
			var inward := -side
			_stamp(batch, 0, _box, Vector3(inward * 0.48, 1.35, 0), Vector3(0.94, 2.7, 0.20))
			_stamp(batch, 1, _box, Vector3(inward * 0.48, 1.40, 0.12), Vector3(0.75, 2.10, 0.045))
			for y in [0.12, 2.55]:
				_stamp(batch, 2, _box, Vector3(inward * 0.48, y, 0), Vector3(1.02, 0.10, 0.26))
			for tier in range(3):
				_stamp(batch, 0, _box, Vector3(inward * 0.48, 2.70 + tier * 0.10, 0),
					Vector3(0.96 - tier * 0.23, 0.10, 0.20))
			for row in range(3):
				var y := 0.66 + float(row) * 0.68
				for dir: float in [-1.0, 1.0]:
					_rod_between(batch, 2, Vector3(inward * 0.48, y - 0.28, 0.16),
						Vector3(inward * 0.48 + dir * 0.27, y, 0.16), 0.030)
					_rod_between(batch, 2, Vector3(inward * 0.48 + dir * 0.27, y, 0.16),
						Vector3(inward * 0.48, y + 0.28, 0.16), 0.030)
			_finish(leaf, batch)

## Faceted ice ribbons curl around the distant horizon. Their sloping faces
## carry a second narrow illuminated seam, without transparent sorting layers.
func _aurora() -> void:
	if variant == 2:
		_aurora_arches()
		return
	for i in range(6):
		var x := -6.0 + float(i) * 2.4
		var ribbon := _part(Vector3(x, 0.10, -5.8 - absf(x) * 0.22), float(i) * 0.016,
			Vector3(0, 0.2, -0.10), Vector3(0.0, 0.12 if variant == 1 else -0.22, 0.08))
		var batch := {}
		for j in range(7):
			var a := Vector3(sin(float(j) * 0.48 + i * 0.3) * 0.30, float(j) * 0.59, 0)
			var b := Vector3(sin(float(j + 1) * 0.48 + i * 0.3) * 0.30, float(j + 1) * 0.59, 0)
			var d := b - a
			var frame := Basis(Quaternion(Vector3.UP, d.normalized()))
			_stamp(batch, 0 if j % 3 else 1, _box, (a + b) * 0.5,
				Vector3(0.78 if variant == 1 else 0.42, d.length() * 1.03, 0.11), frame)
			_stamp(batch, 2, _box, (a + b) * 0.5 + Vector3(0.19, 0, 0.065),
				Vector3(0.045, d.length() * 1.03, 0.045), frame)
		_finish(ribbon, batch)

## Broken crystal arches interlock above the horizon. Each voussoir has its
## own bevel and a narrow luminous seam, all batched per arch.
func _aurora_arches() -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(2):
			var arch := _part(Vector3(side * (3.9 + i * 1.7), 0.10, -5.0 - i * 1.25),
				float(i) * 0.035, Vector3(0, 0.42, -0.18), Vector3(0, -side * 0.22, side * 0.09))
			var batch := {}
			for j in range(8):
				var a := float(j) / 8.0 * PI
				var b := float(j + 1) / 8.0 * PI
				var start := Vector3(cos(a) * 0.92, sin(a) * 2.85, 0)
				var end := Vector3(cos(b) * 0.92, sin(b) * 2.85, 0)
				var delta := end - start
				var frame := Basis(Quaternion(Vector3.UP, delta.normalized()))
				_stamp(batch, j % 2, _box, (start + end) * 0.5,
					Vector3(0.22, delta.length() * 0.92, 0.27), frame)
				_stamp(batch, 2, _box, (start + end) * 0.5 + Vector3(0, 0, 0.15),
					Vector3(0.055, delta.length() * 0.82, 0.035), frame)
			_finish(arch, batch)

func sample(p: float, contact: float) -> void:
	var accent := smoothstep(contact - 0.06, contact + 0.025, p) * (1.0 - smoothstep(contact + 0.05, 0.91, p))
	for i in range(_parts.size()):
		var part: Dictionary = _parts[i]
		var node: Node3D = part.node
		var lag: float = part.delay
		var wave := smoothstep(0.08 + lag, 0.34 + lag, p) * (1.0 - smoothstep(0.76 + lag, 0.98, p))
		var action := sin(p * TAU * (1.2 if skin == "aurora" else 0.65) + float(i) * 0.6)
		node.visible = wave > 0.001
		node.position = Vector3(part.base) + Vector3(part.move) * (wave + accent * 0.16)
		node.rotation = Vector3(part.turn) * (wave + accent * 0.20) 
		if skin == "aurora":
			node.rotation.z += action * wave * (0.13 if variant == 1 else 0.26)
		elif event == "castle":
			node.rotation.y *= 1.25
		elif event == "promotion":
			node.position.y += accent * 0.24
		elif event == "mate":
			node.rotation.z += accent * 0.07 * (1.0 if i % 2 else -1.0)
