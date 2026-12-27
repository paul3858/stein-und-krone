extends Node3D
## Film-only telescoping mechanism. Poses are seekable and never affect the board.

var _ram := Node3D.new()
var _rotor := Node3D.new()
var _ready_to_sample := false
var _queen := false
var _role := "R"

func build(queen: bool, brass: Material, iron: Material, copper: Material, role: String = "R") -> void:
	_queen = queen
	_role = role
	# All fixed pieces are merged by finish. The moving head and rotor stay separate.
	var fixed := Node3D.new()
	add_child(fixed)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var ring := TorusMesh.new()
	ring.inner_radius = 0.70
	ring.outer_radius = 1.0
	ring.rings = 12
	ring.ring_segments = 6
	var axial := Basis(Vector3.RIGHT, PI / 2.0)
	var batches := {}
	for side in [-1.0, 1.0]:
		_stamp(batches, iron, box, Vector3(side * 0.24, 0.62, 0.29), Vector3(0.10, 0.12, 0.62))
		_stamp(batches, brass, box, Vector3(side * 0.24, 0.69, 0.30), Vector3(0.035, 0.035, 0.60))
	_stamp(batches, copper, ring, Vector3(0, 0.62, 0.14), Vector3(0.31, 0.08, 0.31), axial)
	_emit(fixed, batches)
	add_child(_ram)
	_ram.add_child(_rotor)
	batches = {}
	_stamp(batches, iron, box, Vector3(0, 0, -0.22), Vector3(0.19, 0.19, 0.66))
	_stamp(batches, brass, box, Vector3(0, 0, 0.03), Vector3(0.28, 0.27, 0.15))
	if _queen:
		# A crown of angled teeth closes around the contact axis.
		for i in range(6):
			var angle := TAU * float(i) / 6.0
			var radial := Vector3(cos(angle), sin(angle), 0)
			var blade := Basis(Vector3.FORWARD, angle) * Basis(Vector3.UP, -0.42)
			_stamp(batches, brass, box, radial * 0.22 + Vector3(0, 0, 0.10),
				Vector3(0.075, 0.075, 0.36), blade)
	elif _role in ["P", "N", "B", "K"]:
		# Distinct heads retain each chess role's silhouette at contact.
		match _role:
			"P":
				_stamp(batches, brass, box, Vector3(0, 0, 0.19), Vector3(0.25, 0.18, 0.25))
			"N":
				_stamp(batches, brass, box, Vector3(0, 0.04, 0.22), Vector3(0.20, 0.23, 0.39),
					Basis(Vector3.RIGHT, -0.25))
				_stamp(batches, copper, box, Vector3(0, 0.19, 0.15), Vector3(0.09, 0.22, 0.14))
			"B":
				_stamp(batches, brass, box, Vector3(0, 0, 0.22), Vector3(0.085, 0.32, 0.48),
					Basis(Vector3.BACK, PI * 0.25))
			_:
				_stamp(batches, brass, box, Vector3(0, 0, 0.19), Vector3(0.34, 0.34, 0.22))
				_stamp(batches, copper, ring, Vector3(0, 0, 0.23), Vector3(0.22, 0.08, 0.22), axial)
	else:
		# The rook head has a broad striking face and three machined ribs.
		_stamp(batches, iron, box, Vector3(0, 0, 0.13), Vector3(0.53, 0.32, 0.20))
		for i in range(3):
			_stamp(batches, brass, box, Vector3((i - 1) * 0.17, 0, 0.24), Vector3(0.10, 0.26, 0.06))
	_emit(_ram, batches)
	batches = {}
	_stamp(batches, copper, ring, Vector3.ZERO, Vector3(0.20, 0.055, 0.20), axial)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var radial := Vector3(cos(a), sin(a), 0)
		_stamp(batches, brass, box, radial * 0.19, Vector3(0.075, 0.075, 0.065),
			Basis(Vector3.BACK, a))
	_emit(_rotor, batches)
	_rotor.position = Vector3(0, 0, -0.12)
	_ready_to_sample = true
	visible = false

func sample(p: float, hit: float, actor: Node3D, unfold: float) -> void:
	if not _ready_to_sample:
		return
	visible = actor.visible and unfold > 0.001
	# The assembly is parented to the actual lead, including later staging turns.
	transform = Transform3D.IDENTITY
	scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.28, unfold))
	# Wind up, accelerate into contact, then release the stored movement.
	var wind := smoothstep(0.28, 0.43, p) * (1.0 - smoothstep(0.43, hit, p))
	var drive := pow(clampf((p - 0.43) / maxf(hit - 0.43, 0.001), 0.0, 1.0), 2.5)
	var retract := smoothstep(hit + 0.025, 0.80, p)
	var extension := drive * (1.0 - retract)
	var lateral := 0.0
	var lift := 0.0
	match _role:
		"N":
			lateral = sin(drive * PI) * 0.18
			lift = sin(drive * PI) * 0.16
		"B":
			lateral = sin(drive * PI) * -0.16
			lift = sin(drive * PI) * 0.10
		"K":
			lift = wind * 0.10
	_ram.position = Vector3(lateral, 0.62 + lift, 0.40 + extension * (0.50 if _queen else 0.54) - wind * 0.09)
	_rotor.rotation.z = (wind * 0.75 + drive * 1.7 + retract * 0.35) * TAU * (1.0 if _queen else -1.0)

func _stamp(batches: Dictionary, material: Material, shape: Mesh, pos: Vector3,
		size: Vector3, basis := Basis.IDENTITY) -> void:
	if not batches.has(material):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[material] = surface
	(batches[material] as SurfaceTool).append_from(shape, 0,
		Transform3D(basis.scaled_local(size), pos))

func _emit(parent: Node3D, batches: Dictionary) -> void:
	for material: Material in batches:
		var instance := MeshInstance3D.new()
		instance.mesh = (batches[material] as SurfaceTool).commit()
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
