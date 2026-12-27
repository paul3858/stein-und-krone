extends Node3D
class_name CinematicGuardianActions
## Film-only, articulated manifestations. Every transform is sampled from film
## time, so seeking and skipping never leave a partially deployed effect.

const PALETTES := {
	"stone": [Color("#656d72"), Color("#aab0ad"), Color("#f0c77b")],
	"forest": [Color("#513a28"), Color("#798345"), Color("#b5c775")],
	"forge": [Color("#493932"), Color("#c46a38"), Color("#ffcf72")],
	"winter": [Color("#507c98"), Color("#9fc9dd"), Color("#e0f6ff")],
	"clockwork": [Color("#554639"), Color("#aa8050"), Color("#f2c87e")],
	"coral": [Color("#39777a"), Color("#c37879"), Color("#a9ece0")],
	"astral": [Color("#48406c"), Color("#837ab5"), Color("#d8caff")],
	"porcelain": [Color("#50668b"), Color("#a9bfd5"), Color("#eed6a1")],
	"jade": [Color("#346657"), Color("#6aab88"), Color("#d4e5ac")],
	"aurora": [Color("#456d87"), Color("#74b4c6"), Color("#b9f4dc")],
}
const MOTIFS := {
	"stone": "stone_slab", "forest": "leaf", "forge": "stone_slab",
	"winter": "shard", "clockwork": "gear", "coral": "leaf",
	"astral": "ring", "porcelain": "leaf", "jade": "seal", "aurora": "stream",
}
## Acceleration exponent, wind-up distance, follow-through and rebound.
## Heavy stone and forge forms carry farther; fluid forms recoil sideways.
const KINETICS := {
	"stone": Vector4(2.15, 0.24, 0.34, 0.13),
	"forest": Vector4(1.65, 0.16, 0.22, 0.10),
	"forge": Vector4(2.30, 0.20, 0.26, 0.12),
	"winter": Vector4(2.00, 0.15, 0.18, 0.09),
	"clockwork": Vector4(2.40, 0.22, 0.30, 0.10),
	"coral": Vector4(1.55, 0.13, 0.25, 0.15),
	"astral": Vector4(1.80, 0.18, 0.20, 0.12),
	"porcelain": Vector4(1.90, 0.16, 0.19, 0.09),
	"jade": Vector4(2.10, 0.20, 0.23, 0.11),
	"aurora": Vector4(1.50, 0.17, 0.29, 0.16),
}
## Lateral and vertical offsets vary with the original chess figure.
const ROLE_ARCS := {
	"P": Vector2(0.06, 0.02), "N": Vector2(-0.43, 0.37),
	"B": Vector2(0.28, 0.12), "R": Vector2(0.02, -0.18),
	"Q": Vector2(-0.34, 0.19), "K": Vector2(0.11, -0.04),
}
const ROLE_SPEED := {"P": 0.98, "N": 0.86, "B": 1.04, "R": 1.16, "Q": 0.91, "K": 1.08}
## Lateral bend, vertical arc and twist of each manifestation.
const ARCS := {
	"stone": Vector3(0.06, 0.64, 0.0),
	"forest": Vector3(0.65, 0.31, 1.6),
	"forge": Vector3(-0.15, 0.48, 0.4),
	"winter": Vector3(-0.42, 0.77, -0.5),
	"clockwork": Vector3(0.15, 0.25, 0.0),
	"coral": Vector3(0.76, 0.35, 2.2),
	"astral": Vector3(-0.62, 0.90, 2.8),
	"porcelain": Vector3(0.52, 0.70, -1.4),
	"jade": Vector3(-0.10, 0.33, 0.0),
	"aurora": Vector3(-0.72, 0.64, -2.0),
}
static var _meshes: Dictionary = {}
const StrikeAssemblies := preload("res://cinematics/guardian_strike_assemblies.gd")
const SpeciesAction := preload("res://cinematics/species_combat_action.gd")
var strike_assembly: Node3D
var _species_action: SpeciesAction

var skin := "stone"
var event := ""
var attacker := "P"
var film_variant := 0
## Set immediately after create_action for a mate that includes a capture.
var mate_capture := false:
	set(value):
		if mate_capture == value:
			return
		mate_capture = value
		if event == "mate" and not _parts.is_empty():
			for child: Node in get_children():
				child.free()
			_parts.clear()
			_batches.clear()
			_materials.clear()
			_build()
var _batches: Dictionary = {}
var _parts: Array[Dictionary] = []
var _materials: Array[StandardMaterial3D] = []
var _last_lights := true

static func create_action(skin_id: String, kind: String, symbol: String, variant := 0) -> Node3D:
	# Loading the current script also works before the editor has populated
	# the global class cache on a fresh checkout.
	var action = load("res://cinematics/guardian_actions.gd").new()
	action.skin = skin_id if PALETTES.has(skin_id) else "stone"
	action.event = kind
	action.attacker = symbol
	action.film_variant = posmod(variant, 3)
	action._build()
	return action

func _build() -> void:
	_last_lights = true
	strike_assembly = null
	if _meshes.is_empty():
		_make_meshes()
	var colors: Array = PALETTES[skin]
	for i in range(3):
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[i]
		material.metallic = 0.54 if skin in ["clockwork", "forge", "jade"] else 0.12
		material.roughness = 0.34 if skin in ["winter", "porcelain", "aurora"] else 0.66
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if i == 2:
			material.emission_enabled = true
			material.emission = colors[i]
			material.emission_energy_multiplier = 0.06 if skin in ["stone", "forest"] else 0.18
		_materials.append(material)
	# All ten worlds have film creatures. Their authored weapon and motion
	# replace the older shared strike rig; ceremonies remain unchanged.
	if event in ["capture_rook", "capture_queen", "mate"]:
		_species_action = SpeciesAction.new()
		_species_action.configure(skin, attacker, _materials, film_variant)
		add_child(_species_action)
		visible = false
		return
	var capture := _is_capture()
	if capture and skin in ["winter", "coral", "astral", "porcelain", "jade", "aurora"]:
		strike_assembly = StrikeAssemblies.new()
		strike_assembly.configure(skin, _materials, film_variant)
		add_child(strike_assembly)
	if capture and skin == "stone":
		_add_parts("stone_arm", 7, "stone_slab", 1)
		_add_parts("stone_joint", 7, "rock", 0)
		_add_parts("stone_palm", 2, "stone_slab", 1)
		_add_parts("stone_finger", 4, "stone_slab", 1)
		_add_parts("stone_knuckle", 4, "rock", 0)
		_add_parts("stone_tip", 4, "stone_slab", 1)
		_add_parts("stone_thumb", 2, "stone_slab", 1)
		_add_parts("stone_thumb_joint", 1, "rock", 0)
		_add_parts("stone_fault", 16, "stone_slab", 0)
		_add_parts("stone_splinter", 10, "rock", 1)
		_add_parts("stone_chip", 12, "shard", 2)
		_add_parts("stone_grip", 1, "stone_slab", 0)
		_add_parts("stone_binding", 4, "disc", 2)
		_add_parts("stone_guard", 3, "stone_slab", 1)
		_add_parts("stone_blade", 3, "stone_blade", 1)
		_add_parts("stone_point", 1, "stone_point", 1)
	elif capture and skin == "forest":
		_add_parts("root_trunk", 24, "root_segment", 0)
		_add_parts("root_branch", 12, "root_segment", 1)
		_add_parts("root_leaf", 6, "leaf", 2)
		_add_parts("root_claw", 16, "root_segment", 1)
		_add_parts("root_tip", 4, "leaf", 2)
	elif capture:
		_build_theme_parts()
	else:
		_add_parts("ceremony_face", 8, MOTIFS[skin], 1)
		_add_parts("ceremony_trace", 6, "shard" if skin == "winter" else MOTIFS[skin], 2)
		_add_parts("ceremony_echo", 2, MOTIFS[skin], 0)
	if capture:
		_add_parts("charge_form", 3, MOTIFS[skin], 1)
	# Share draw calls for repeated parts with the same mesh and material.
	var groups: Dictionary = {}
	for part: Dictionary in _parts:
		var key := "%s_%d" % [part.shape, part.tone]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for key: String in groups:
		var items: Array = groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _meshes[items[0].shape]
		batch.instance_count = items.size()
		batch.custom_aabb = AABB(Vector3(-32, -12, -32), Vector3(64, 36, 64))
		for i in range(items.size()):
			items[i]["slot"] = i
			items[i]["batch"] = batch
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = _materials[int(items[0].tone)]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_batches[key] = batch
	visible = false

func _is_capture() -> bool:
	return event in ["capture_rook", "capture_queen"] or (event == "mate" and mate_capture)

func _build_theme_parts() -> void:
	match skin:
		"forge":
			_add_parts("forge_plate", 5, "stone_slab", 1)
			_add_parts("forge_rim", 2, "ring", 2)
			_add_parts("forge_heat", 8, "shard", 2)
		"winter":
			_add_parts("ice_ground", 5, "shard", 1)
			_add_parts("ice_glint", 5, "shard", 2)
		"clockwork":
			_add_parts("clock_rail", 2, "stone_slab", 1)
			_add_parts("clock_body", 2, "stone_slab", 0)
			_add_parts("clock_wheel", 4, "gear", 1)
			_add_parts("clock_hub", 4, "disc", 2)
			_add_parts("clock_pawl", 2, "stone_slab", 1)
			_add_parts("clock_cam", 2, "seal", 0)
			_add_parts("clock_tie", 8, "stone_slab", 0)
		"coral":
			_add_parts("reef_branch", 8, "root_segment", 1)
			_add_parts("reef_polyp", 8, "leaf", 2)
		"astral":
			_add_parts("star_light", 8, "shard", 2)
		"porcelain":
			pass # The hinged fan is carried by the lead actor.
		"jade":
			_add_parts("jade_mark", 5, "shard", 2)
		"aurora":
			_add_parts("aurora_glint", 7, "shard", 2)

func _add_parts(role: String, count: int, shape: String, tone: int) -> void:
	for i in range(count):
		_parts.append({"role": role, "index": i, "shape": shape, "tone": tone})

## Coordinates are in the parent's space. Source and target are fixed board
## landmarks in the film room, independent of the actors' animated poses.
func sample_action(p: float, source: Vector3, target: Vector3, contact: float,
		lights_enabled: bool, aim: Vector3 = Vector3.ZERO) -> void:
	if is_instance_valid(_species_action):
		if lights_enabled != _last_lights:
			_last_lights = lights_enabled
			_materials[2].emission_enabled = lights_enabled
		_species_action.sample(p, source, target, contact, aim)
		visible = _species_action.visible
		return
	var capture := _is_capture()
	var start := 0.27 if capture else 0.26
	var end := minf(0.96, contact + (0.27 if capture else 0.29))
	if p <= start or p >= end:
		visible = false
		return
	visible = true
	if lights_enabled != _last_lights:
		_last_lights = lights_enabled
		_materials[2].emission_enabled = lights_enabled
	var direction := target - source
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = Vector3.RIGHT
	else:
		direction = direction.normalized()
	var side := Vector3(-direction.z, 0, direction.x)
	if is_instance_valid(strike_assembly):
		strike_assembly.sample_strike(p, source, target, contact, direction, side)
	var arc: Vector3 = ARCS[skin]
	var kinetics: Vector4 = KINETICS[skin]
	var fold := smoothstep(contact + 0.045, end, p)
	var charge := smoothstep(start, 0.385, p) * (1.0 - fold)
	# All motion is evaluated on the absolute film clock. The contact is
	# exactly extension 1, with a short, damped follow-through after it.
	var t := clampf((p - 0.40) / maxf(0.05, contact - 0.40), 0.0, 1.0)
	var role_speed: float = ROLE_SPEED.get(attacker, 1.0)
	var event_speed := 0.94 if event == "capture_queen" else 1.0
	var extension := pow(t, kinetics.x * role_speed * event_speed) * (1.0 - pow(fold, 0.78))
	var wind := smoothstep(0.27, 0.385, p) * (1.0 - smoothstep(0.40, 0.48, p))
	var follow := smoothstep(contact, contact + 0.035, p) * (1.0 - smoothstep(contact + 0.04, contact + 0.13, p))
	var rebound := smoothstep(contact + 0.065, contact + 0.12, p) * (1.0 - smoothstep(contact + 0.12, contact + 0.22, p))
	if capture:
		_sample_charge(p, source, direction, side, wind, follow, rebound)
		source -= direction * wind * kinetics.y
		# The mechanism carries past the contact, recoils, then settles. Keep the
		# destination fixed so floor fractures and debris retain their origin.
		extension += follow * kinetics.z * 0.18 - rebound * kinetics.w * 0.12
	else:
		_sample_ceremony(p, source, target, contact, end, direction, side, kinetics)
		return
	if capture and skin == "stone":
		_sample_stone(p, source, target, contact, extension, charge, direction, side, arc, follow, rebound)
		return
	if capture and skin == "forest":
		_sample_roots(p, source, target, extension, charge, direction, side)
		return
	if capture:
		_sample_theme(p, source, target, extension, charge, direction, side, follow, rebound)
		return

## Gathering forms compress behind the lead before release.
func _sample_charge(p: float, source: Vector3, direction: Vector3, side: Vector3,
		wind: float, follow: float, rebound: float) -> void:
	var gather := smoothstep(0.27, 0.38, p) * (1.0 - smoothstep(0.40, 0.49, p))
	var after := maxf(follow * 0.70, rebound * 0.35)
	for part: Dictionary in _parts:
		if part.role != "charge_form":
			continue
		var i: int = part.index
		var angle := TAU * float(i) / 3.0 + wind * (0.9 + float(ARCS[skin].z) * 0.22)
		var radius := 0.36 * (1.0 - wind * 0.52) + after * 0.09
		var at := source + Vector3.UP * 0.87 - direction * (wind * 0.22 - after * 0.12)
		at += side * cos(angle) * radius + Vector3.UP * sin(angle) * radius
		var basis := _facing(direction) * Basis(Vector3.BACK, angle + wind * PI)
		_put(part, at, basis, Vector3(0.20, 0.20, 0.30), gather)

func _ceremony_basis(axis: Vector3, twist: float) -> Basis:
	var frame := _facing(axis) * Basis(Vector3.BACK, twist)
	if skin == "astral":
		frame = frame * Basis(Vector3.RIGHT, PI * 0.5)
	return frame

## Special moves have a preparation, decisive connection and delayed settle.
## These patterns follow the figures without making a false strike.
func _sample_ceremony(p: float, source: Vector3, target: Vector3, contact: float, end: float,
		direction: Vector3, side: Vector3, kinetics: Vector4) -> void:
	var t := clampf((p - 0.38) / maxf(0.05, contact - 0.38), 0.0, 1.0)
	var drive := pow(t, 0.70 + kinetics.x * 0.38)
	var fold := smoothstep(contact + 0.07, end, p)
	drive *= 1.0 - pow(fold, 0.82)
	var grow := smoothstep(0.26, 0.37, p) * (1.0 - smoothstep(contact + 0.10, end, p))
	var wind := smoothstep(0.27, 0.38, p) * (1.0 - smoothstep(0.39, contact, p))
	var kick := smoothstep(contact, contact + 0.04, p) * (1.0 - smoothstep(contact + 0.04, contact + 0.16, p))
	var settle := smoothstep(contact + 0.07, contact + 0.13, p) * (1.0 - smoothstep(contact + 0.13, end, p))
	var shift: float = ARCS[skin].z
	for part: Dictionary in _parts:
		var i: int = part.index
		var role: String = part.role
		var at := source
		var basis := _facing(direction)
		var size := Vector3(0.25, 0.25, 0.35)
		var weight := grow
		match event:
			"castle":
				# Linked patterns at both figures exchange a shallow signal.
				if role == "ceremony_face":
					var anchor := source if i < 4 else target
					var a := TAU * float(i % 4) / 4.0 + drive * (0.8 + shift * 0.16)
					var r := 0.78 - drive * 0.18 + kick * 0.12 - settle * 0.04
					at = anchor + Vector3(cos(a) * r, 0.16 + sin(a * 2.0) * 0.06, sin(a) * r)
					basis = _ceremony_basis(Vector3(cos(a), 0.32 + wind * 0.35, sin(a)).normalized(), a)
					size = Vector3(0.27, 0.22, 0.50)
				elif role == "ceremony_trace":
					var u := clampf(drive * 1.35 - float(i) * 0.07, 0.0, 1.0)
					at = source.lerp(target, u) + Vector3.UP * (0.18 + sin(u * PI) * (0.34 + kick * 0.08))
					at += side * sin(u * TAU + float(i) * 0.5) * 0.10
					basis = _ceremony_basis(direction, float(i) * 0.45 + drive * TAU)
					size = Vector3(0.12, 0.12, 0.30)
					weight *= smoothstep(0.0, 0.18, u)
				else:
					at = source.lerp(target, float(i)) + Vector3.UP * 0.14
					basis = _ceremony_basis(Vector3.UP, drive * TAU * (1.0 if i == 0 else -1.0))
					size = Vector3.ONE * (0.57 + kick * 0.11)
			"promotion":
				# Ascending petals open to the crown and fold down in order.
				var a := TAU * float(i % 8) / 8.0 + drive * (1.5 + shift * 0.32)
				var radial := Vector3(cos(a), 0, sin(a))
				var lift := smoothstep(float(i % 4) * 0.035, 1.0, drive)
				var r := 0.21 + sin(lift * PI) * 0.52 + kick * 0.09
				if role == "ceremony_face":
					at = source + radial * r + Vector3.UP * (0.20 + lift * 2.08)
					basis = _ceremony_basis((radial * (0.28 + wind * 0.30) + Vector3.UP).normalized(), a)
					size = Vector3(0.27, 0.22, 0.61)
				elif role == "ceremony_trace":
					at = source + radial * (0.26 + lift * 0.16) + Vector3.UP * (0.17 + lift * 1.92)
					basis = _ceremony_basis(Vector3.UP, a)
					size = Vector3(0.12, 0.12, 0.31)
					weight *= lift
				else:
					at = source + Vector3.UP * (0.18 + drive * (1.45 + float(i) * 0.55))
					basis = _ceremony_basis(Vector3.UP, drive * TAU * (1.0 if i == 0 else -1.0))
					size = Vector3.ONE * (0.45 + sin(drive * PI) * 0.18)
			_:
				# Checkmate closes a pattern around the king in delayed sectors.
				if role == "ceremony_face":
					var a := TAU * float(i) / 8.0 + wind * 0.15 + drive * shift * 0.08
					var radial := Vector3(cos(a), 0, sin(a))
					var local := smoothstep(float(i % 4) * 0.035, 1.0, drive)
					var r := lerpf(1.38, 0.61, local) + kick * 0.11 - settle * 0.045
					at = target + radial * r + Vector3.UP * (0.15 + (1.0 - local) * 0.85)
					basis = _ceremony_basis((-radial + Vector3.UP * (0.22 + local * 0.38)).normalized(), a)
					size = Vector3(0.29, 0.23, 0.63)
				elif role == "ceremony_trace":
					var u := clampf(drive * 1.30 - float(i) * 0.065, 0.0, 1.0)
					at = source.lerp(target, u) + Vector3.UP * (0.73 + sin(u * PI) * 0.72)
					at += side * sin(u * TAU + float(i) * 0.7) * 0.14
					basis = _ceremony_basis(direction, u * TAU + float(i))
					size = Vector3(0.11, 0.11, 0.29)
					weight *= smoothstep(0.0, 0.18, u)
				else:
					at = target + Vector3.UP * (0.12 + float(i) * 1.37)
					basis = _ceremony_basis(Vector3.UP, drive * TAU * (1.0 if i == 0 else -1.0))
					size = Vector3.ONE * (0.62 + (1.0 - drive) * 0.24 + kick * 0.10)
		_put(part, at, basis, size, weight)

func _put(part: Dictionary, pos: Vector3, basis: Basis, size: Vector3, weight: float) -> void:
	var pose := Transform3D(basis.scaled_local(size * maxf(0.00001, weight)), pos)
	(part.batch as MultiMesh).set_instance_transform(int(part.slot), pose)

func _slab_between(part: Dictionary, a: Vector3, b: Vector3, width: float, height: float, weight: float) -> void:
	var d := b - a
	var frame := _facing(d.normalized() if d.length_squared() > 0.000001 else Vector3.BACK)
	_put(part, (a + b) * 0.5, frame, Vector3(width, height, d.length() * 0.94), weight)

## A fracture raises the arm. The fingers close around a hilt, and three
## interlocking plates and a point assemble into a blade before the strike.
func _sample_stone(p: float, source: Vector3, target: Vector3, contact: float, extension: float,
		charge: float, direction: Vector3, side: Vector3, _arc: Vector3, follow: float, rebound: float) -> void:
	var rise := smoothstep(0.53, 0.81, extension) if p < contact else 1.0
	var slam := smoothstep(0.81, 1.0, extension) if p < contact else 1.0
	var sink := smoothstep(contact + 0.045, contact + 0.22, p)
	# The arm is attached to the moving lead, not to the victim's square.
	# Keep its volume while it withdraws into the lead's shoulder.
	var hand := charge
	var distance_to_target := Vector2(target.x - source.x, target.z - source.z).length()
	# The target is often closer than a straight blade's length. Swing from
	# the near side of the body so the grip stays beside the lead's torso.
	var blade_horizontal := 1.65 * cos(0.15)
	var forward := clampf(distance_to_target - 0.18, 0.15, blade_horizontal)
	var lateral := sqrt(maxf(0.0, blade_horizontal * blade_horizontal - forward * forward))
	var blade_forward := (direction * forward - side * lateral).normalized()
	var sword_angle := lerpf(2.12 if film_variant == 0 else (1.45 if film_variant == 1 else 0.48), -0.15, slam)
	var sweep := side * (0.45 * sin(slam * PI) if film_variant == 1 else 0.0)
	var axis := (blade_forward * cos(sword_angle) + Vector3.UP * sin(sword_angle) + sweep).normalized()
	var sword_frame := _facing(axis) * Basis(Vector3.BACK, 0.28 if film_variant == 1 else 0.0)
	# The grip runs across the curled fingers, perpendicular to their length.
	var frame := sword_frame * Basis(Vector3.UP, -PI * 0.5)
	var grip_offset := frame * Vector3(0, -0.10, 0.12)
	var contact_center := target + Vector3.UP * 1.08 - axis * 1.65 - grip_offset
	var raised := source + direction * lerpf(0.08, 0.42 if film_variant != 2 else -0.28, rise)
	raised += Vector3.UP * lerpf(1.03, 2.15 if film_variant != 2 else 1.45, rise)
	# Clear the lead's head before lifting the blade. The hand travels
	# outside the shoulder rather than through the face on its way up.
	var shoulder_clearance := smoothstep(0.27, 0.40, p)
	raised += side * (0.18 + shoulder_clearance * 0.70)
	var center := raised.lerp(contact_center, slam)
	center += direction * follow * 0.12 + Vector3.UP * rebound * 0.19
	var tucked := source + direction * 0.08 + Vector3.UP * 1.03 + side * 0.18
	center = center.lerp(tucked, sink)
	var grip := center + grip_offset * hand
	var root := source + direction * 0.06 + Vector3.UP * 1.07 + side * 0.20
	var wrist := center - frame * Vector3(0, 0, 0.30) * hand
	var elbow_bend := side * 0.12 - Vector3.UP * 0.18
	var curl := smoothstep(0.32, 0.52, p) * (1.0 - sink)
	for part: Dictionary in _parts:
		var i: int = part.index
		# The new stone creatures have different anatomies. Only the upright
		# monarch uses a hand; the others project the mineral blade directly.
		# Keep the body and its silhouette clear during the strike.
		if attacker != "K" and String(part.role) in [
				"stone_arm", "stone_joint", "stone_palm", "stone_finger",
				"stone_knuckle", "stone_tip", "stone_thumb", "stone_thumb_joint"]:
			_put(part, Vector3.ZERO, Basis.IDENTITY, Vector3.ONE, 0.0)
			continue
		match String(part.role):
			"stone_grip":
				_put(part, grip, sword_frame, Vector3(0.13, 0.13, 0.85), hand)
			"stone_binding":
				var at := grip + axis * ((-0.31 + float(i) * 0.19) * hand)
				_put(part, at, sword_frame * Basis(Vector3.RIGHT, PI * 0.5),
					Vector3(0.17, 0.055, 0.17), hand)
			"stone_guard":
				var across := sword_frame * Vector3.RIGHT
				var offset := float(i - 1) * 0.20
				var at := grip + (axis * 0.43 + across * offset) * hand
				var size := Vector3(0.24, 0.18, 0.21) if i == 1 else Vector3(0.22, 0.15, 0.17)
				_put(part, at, sword_frame * Basis(Vector3.BACK, offset * 0.8), size, hand)
			"stone_blade", "stone_point":
				# Plates grow in order from the guard and separate in reverse.
				var segment := i if part.role == "stone_blade" else 3
				var born := smoothstep(0.30 + float(segment) * 0.018, 0.385 + float(segment) * 0.018, p)
				var release := 1.0 - smoothstep(contact + 0.07 + float(3 - segment) * 0.012,
					contact + 0.18 + float(3 - segment) * 0.012, p)
				var ready := hand * born * release
				var distance := 0.52 + float(segment) * 0.27
				var at := grip + axis * ((distance + 0.135) * ready)
				var role_width := {"P": 0.72, "N": 0.83, "B": 0.92, "R": 1.18, "Q": 1.05, "K": 1.0}
				var width := (0.34 if film_variant == 0 else (0.40 if film_variant == 1 else 0.25)) * (1.0 - float(segment) * 0.12) * float(role_width.get(attacker, 1.0))
				_put(part, at, sword_frame, Vector3(width, 0.105, 0.29), ready)
			"stone_arm", "stone_joint":
				var u0 := float(i) / 7.0
				var u1 := float(i + 1) / 7.0
				var a := root.lerp(wrist, u0) + elbow_bend * sin(u0 * PI)
				var b := root.lerp(wrist, u1) + elbow_bend * sin(u1 * PI)
				var d := b - a
				var basis := _facing(d.normalized() if d.length_squared() > 0.000001 else direction)
				var girth := 0.48 - float(i) * 0.018
				if part.role == "stone_arm":
					# Alternating plates expose the dark joint between them.
					basis = basis * Basis(Vector3.BACK, (0.055 if i % 2 == 0 else -0.055))
					_put(part, (a + b) * 0.5, basis,
						Vector3(girth, girth * 0.89, d.length() * 0.92), hand)
				else:
					_put(part, b, basis, Vector3(girth * 0.77, girth * 0.70, 0.20), hand)
			"stone_palm":
				var x := (-0.19 if i == 0 else 0.19)
				_put(part, center + frame * Vector3(x, 0.015, -0.05) * hand, frame,
					Vector3(0.43, 0.39, 0.49), hand)
			"stone_finger", "stone_knuckle", "stone_tip":
				var x := (float(i) - 1.5) * 0.215
				var spread := 1.0 + (1.0 - curl) * 0.28
				var base := center + frame * Vector3(x, 0.16, 0.05) * hand
				var joint := center + frame * Vector3(x * spread, 0.08, 0.32) * hand
				var tip := center + frame * Vector3(x * spread, lerpf(0.04, -0.21, curl), lerpf(0.53, 0.14, curl)) * hand
				if part.role == "stone_finger":
					_slab_between(part, base, joint, 0.195, 0.20, hand)
				elif part.role == "stone_knuckle":
					_put(part, joint, frame, Vector3(0.21, 0.21, 0.20), hand)
				else:
					_slab_between(part, joint, tip, 0.18, 0.18, hand)
			"stone_thumb":
				var a := center + frame * (Vector3(-0.43, 0.0, -0.08) if i == 0 else Vector3(-0.49, -0.13, 0.12)) * hand
				var b := center + frame * (Vector3(-0.49, -0.13, 0.12) if i == 0 else Vector3(-0.12, -0.19, 0.21)) * hand
				_slab_between(part, a, b, 0.21, 0.21, hand)
			"stone_thumb_joint":
				_put(part, center + frame * Vector3(-0.49, -0.13, 0.12) * hand, frame,
					Vector3(0.23, 0.23, 0.23), hand)
			"stone_fault", "stone_splinter":
				var u := (float(i) + 0.5) / (16.0 if part.role == "stone_fault" else 10.0)
				var grow := charge * smoothstep(u - 0.12, u + 0.05, extension)
				var at := source.lerp(target, u)
				at.y = 0.025
				at += side * sin(float(i) * 2.4) * (0.10 if part.role == "stone_fault" else 0.44)
				var basis := _facing(direction + side * sin(float(i) * 1.7) * 0.32)
				var length := maxf(0.07, source.distance_to(target) / 16.0)
				_put(part, at, basis, Vector3(0.12, 0.07, length) if part.role == "stone_fault"
					else Vector3(0.15, 0.11, 0.20), grow)
			"stone_chip":
				# Chips follow ballistic arcs after the impact, with varied spin.
				var dt := maxf(0.0, p - contact) * 9.0
				var angle := float(i) * 2.4
				var radial := direction * cos(angle) + side * sin(angle)
				var at := target + radial * (0.25 + dt * (0.55 + float(i % 3) * 0.23))
				at.y = maxf(0.03, 0.55 + dt * (1.6 + float(i % 4) * 0.30) - 2.8 * dt * dt)
				var burst := smoothstep(contact - 0.025, contact + 0.012, p) * (1.0 - sink)
				_put(part, at, Basis(Vector3.UP, angle + dt * 3.0), Vector3(0.065, 0.075, 0.16), burst)

func _root_point(u: float, lane: float, source: Vector3, target: Vector3, side: Vector3) -> Vector3:
	var envelope := sin(u * PI)
	var role_arc: Vector2 = ROLE_ARCS.get(attacker, Vector2.ZERO)
	var bend := envelope * (lane * 0.55 + sin(u * TAU * 1.6 + lane * 1.8) * 0.19)
	var lift := 0.88 + envelope * (0.18 + sin(u * TAU * 1.25 + lane * 1.9) * 0.19 + role_arc.y)
	return source.lerp(target, u) + side * (bend + envelope * role_arc.x) + Vector3.UP * lift

func _root_segment_pose(part: Dictionary, a: Vector3, b: Vector3, width: float, weight: float) -> void:
	var d := b - a
	var basis := Basis(Quaternion(Vector3.UP, d.normalized())) if d.length_squared() > 0.000001 else Basis.IDENTITY
	_put(part, (a + b) * 0.5, basis, Vector3(width, d.length() * 1.04, width), weight)

func _root_claw_point(t: float, branch: int, extension: float, source: Vector3, target: Vector3,
		direction: Vector3, side: Vector3) -> Vector3:
	var center := _root_point(extension, 0.0, source, target, side)
	var anchor := _root_point(maxf(0.0, extension - 0.17), 0.0, source, target, side)
	var angle := TAU * float(branch) / 4.0 + t * (0.55 + extension * 0.75)
	var radius := sin(t * PI * 0.73) * lerpf(0.86, 0.62, smoothstep(0.65, 1.0, extension))
	var end := center + side * cos(angle) * radius + Vector3.UP * sin(angle) * radius * 0.85
	end += direction * (t * 0.27)
	return anchor.lerp(end, smoothstep(0.0, 0.30, t))

## Three irregular roots split into smaller twigs. Four living tips curl
## around the target, and leaves follow the growing branches.
func _sample_roots(p: float, source: Vector3, target: Vector3, extension: float, charge: float,
		direction: Vector3, side: Vector3) -> void:
	for part: Dictionary in _parts:
		var i: int = part.index
		match String(part.role):
			"root_trunk":
				var lane := float(int(i / 8) - 1)
				var seg := i % 8
				var u0 := extension * float(seg) / 8.0
				var u1 := extension * float(seg + 1) / 8.0
				var a := _root_point(u0, lane, source, target, side)
				var b := _root_point(u1, lane, source, target, side)
				var width := (0.21 if lane == 0.0 else 0.16) * (1.0 - 0.40 * u0)
				_root_segment_pose(part, a, b, width, charge * smoothstep(0.0, 0.09, extension))
			"root_branch", "root_leaf":
				# Two segments per twig, growing from alternating trunk lanes.
				var branch := int(i / 2) if part.role == "root_branch" else i
				var segment := i % 2 if part.role == "root_branch" else 1
				var u := 0.18 + float(branch) * 0.105
				var lane := float((branch % 3) - 1)
				var sign_side := -1.0 if branch % 2 == 0 else 1.0
				var a := _root_point(u, lane, source, target, side)
				var mid := a + side * sign_side * 0.19 + Vector3.UP * 0.12 + direction * 0.12
				var b := mid + side * sign_side * 0.22 + Vector3.UP * (0.12 if branch % 3 else -0.14) + direction * 0.19
				var grow := charge * smoothstep(u - 0.06, u + 0.10, extension)
				if part.role == "root_branch":
					_root_segment_pose(part, a if segment == 0 else mid, mid if segment == 0 else b,
						0.105 if segment == 0 else 0.070, grow)
				else:
					var leaf_dir := (b - mid).normalized()
					var frame := _facing(leaf_dir) * Basis(Vector3.BACK, sign_side * (0.50 + sin(p * TAU) * 0.08))
					_put(part, b + leaf_dir * 0.07, frame, Vector3(0.20, 0.17, 0.38), grow)
			"root_claw", "root_tip":
				var branch := int(i / 4) if part.role == "root_claw" else i
				var seg := i % 4 if part.role == "root_claw" else 3
				var t0 := float(seg) / 4.0
				var t1 := float(seg + 1) / 4.0
				var a := _root_claw_point(t0, branch, extension, source, target, direction, side)
				var b := _root_claw_point(t1, branch, extension, source, target, direction, side)
				var grow := charge * smoothstep(0.05, 0.36, extension)
				if part.role == "root_claw":
					_root_segment_pose(part, a, b, 0.13 * (1.0 - t0 * 0.64), grow)
				else:
					var d := b - a
					var frame := _facing(d.normalized() if d.length_squared() > 0.000001 else direction)
					_put(part, b, frame, Vector3(0.14, 0.12, 0.24), grow)

## Each world has its own main silhouette. These forms share only placement
## helpers and the material batches, not a chain of interchangeable parts.
func _sample_theme(p: float, source: Vector3, target: Vector3, extension: float, charge: float,
		direction: Vector3, side: Vector3, follow: float, rebound: float) -> void:
	var begin := source + Vector3.UP * 0.88
	var end := _path(extension, source, target, side, ARCS[skin], true)
	var delta := end - begin
	var span := maxf(delta.length(), 0.001)
	var frame := _facing(delta.normalized() if delta.length_squared() > 0.000001 else direction)
	var grow := charge * smoothstep(0.01, 0.23, extension)
	var side_frame := _facing(side)
	for part: Dictionary in _parts:
		var i: int = part.index
		match String(part.role):
			"forge_plate":
				# A descending press closes in layers over the target.
				var at := target + Vector3.UP * (0.78 + (1.0 - extension) * 1.65 + float(i) * 0.25)
				var twist := Basis(Vector3.UP, (float(i) - 2.0) * (1.0 - extension) * 0.22)
				_put(part, at, twist * Basis(Vector3.RIGHT, PI * 0.5),
					Vector3(0.84 - float(i) * 0.07, 0.84 - float(i) * 0.07, 0.22), grow)
			"forge_rim":
				var r := 0.67 + float(i) * 0.22
				var at := target + Vector3.UP * (0.10 + float(i) * 0.035)
				_put(part, at, Basis(Vector3.UP, p * TAU), Vector3(r, 0.14, r),
					grow * (0.75 + 0.25 * sin(p * PI)))
			"forge_heat":
				var angle := TAU * float(i) / 8.0 + p * 0.6
				var at := target + Vector3(cos(angle), 0.0, sin(angle)) * (0.46 + extension * 0.35)
				at.y += 0.24 + (1.0 - extension) * (0.4 + float(i % 3) * 0.15)
				_put(part, at, _facing(Vector3.UP), Vector3(0.08, 0.08, 0.32), grow)
			"ice_ground":
				var u := clampf(extension - float(i) * 0.105, 0.0, 1.0)
				var at := source.lerp(target, u) + side * (float(i % 2) - 0.5) * 0.20 + Vector3.UP * 0.12
				var d := (direction + Vector3.UP * 0.18 + side * (float(i % 2) - 0.5) * 0.24).normalized()
				_put(part, at, _facing(d), Vector3(0.25, 0.19, 0.82), grow * smoothstep(0.0, 0.13, u))
			"ice_fan":
				var f := (float(i) - 3.0) / 3.0
				var d := (Vector3.UP * (1.0 - absf(f) * 0.20) + side * f * 0.95 + direction * 0.24).normalized()
				var h := 0.76 + (1.0 - absf(f)) * 0.75
				var at := end - Vector3.UP * 0.63 + d * h * 0.48
				_put(part, at, _facing(d), Vector3(0.26, 0.25, h), grow)
			"ice_glint":
				var f := (float(i) - 2.0) / 2.0
				var d := (Vector3.UP + side * f * 0.7 - direction * 0.12).normalized()
				var at := end - Vector3.UP * 0.55 + d * (0.57 + 0.22 * (1.0 - absf(f)))
				_put(part, at, _facing(d), Vector3(0.085, 0.085, 0.60), grow)
			"clock_rail":
				# The carriage runs on floor-mounted rails, leaving the
				# silhouette of the lifting hammer unobstructed.
				var offset := side * (0.38 if i == 0 else -0.38) + Vector3.UP * 0.08
				var tip := source.lerp(target, extension)
				_slab_between(part, source + offset, tip + offset, 0.11, 0.10, grow)
			"clock_body":
				var carriage := source.lerp(target, extension)
				var at := carriage - direction * (0.13 + float(i) * 0.24) + Vector3.UP * (0.22 + float(i) * 0.11)
				_put(part, at, frame, Vector3(0.88 - float(i) * 0.15, 0.18, 0.48), grow)
			"clock_wheel":
				var at := source.lerp(target, extension) - direction * (0.12 + float(i % 2) * 0.40)
				at += side * (0.44 if i < 2 else -0.44) + Vector3.UP * 0.27
				# Meshed wheels turn in opposite directions and carry a short
				# escapement oscillation after the carriage locks.
				var turn := extension * TAU * 1.45 + follow * 0.27 - rebound * 0.18
				var wheel := side_frame * Basis(Vector3.BACK, turn * (1.0 if i % 2 == 0 else -1.0))
				_put(part, at, wheel, Vector3(0.33, 0.33, 0.35), grow)
			"clock_hub":
				var at := source.lerp(target, extension) - direction * (0.12 + float(i % 2) * 0.40)
				at += side * (0.48 if i < 2 else -0.48) + Vector3.UP * 0.27
				_put(part, at, side_frame * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.12, 0.11, 0.12), grow)
			"clock_pawl":
				var sign_side := 1.0 if i == 0 else -1.0
				var hinge := source.lerp(target, extension) - direction * 0.27 + side * sign_side * 0.32 + Vector3.UP * 0.43
				var latch := (direction * -0.75 + side * sign_side * (0.45 - follow * 0.40) + Vector3.UP * rebound * 0.22).normalized()
				_put(part, hinge + latch * 0.20, _facing(latch), Vector3(0.12, 0.10, 0.48), grow)
			"clock_cam":
				var at := source.lerp(target, extension) - direction * (0.12 + float(i) * 0.32) + Vector3.UP * 0.43
				var cam := frame * Basis(Vector3.BACK, (extension * TAU + follow * 0.18) * (1.0 if i == 0 else -1.0))
				_put(part, at, cam, Vector3(0.23, 0.23, 0.12), grow)
			"clock_tie":
				var u := float(i + 1) / 9.0
				var at := source.lerp(target, extension * u) + Vector3.UP * 0.045
				_put(part, at, _facing(side), Vector3(0.12, 0.09, 0.77), grow)
			"reef_flow", "aurora_band":
				var f := float(i) - 1.0
				var roll := p * TAU * (0.38 if skin == "coral" else 0.80) + float(i) * TAU / 3.0
				var at := (begin + end) * 0.5 + side * f * 0.14 + Vector3.UP * f * 0.09
				var wide := 0.54 if skin == "coral" else 0.86
				_put(part, at, frame * Basis(Vector3.BACK, roll),
					Vector3(wide, 0.75, span), grow)
			"reef_branch", "reef_polyp":
				var angle := TAU * float(i) / 8.0 + p * TAU * 0.35
				var d := (side * cos(angle) * 0.72 + Vector3.UP * sin(angle) * 0.72 + direction * 0.30).normalized()
				var a := end - direction * 0.24
				var b := a + d * (0.36 + float(i % 2) * 0.16)
				if part.role == "reef_branch":
					_root_segment_pose(part, a, b, 0.11, grow)
				else:
					_put(part, b + d * 0.10, _facing(d), Vector3(0.23, 0.20, 0.40), grow)
			"star_orbit":
				var tilt := Basis(Vector3.RIGHT, 0.40 + float(i) * PI / 3.0 + p * 0.34)
				tilt = Basis(Vector3.UP, p * TAU * (0.25 + float(i) * 0.10)) * tilt
				var r := 0.61 + float(i) * 0.14
				_put(part, end, frame * tilt, Vector3(r, 0.31, r), grow)
			"star_light":
				var angle := TAU * float(i) / 8.0 + p * TAU * 1.8
				var at := end + side * cos(angle) * 0.78 + Vector3.UP * sin(angle) * 0.78
				_put(part, at, frame * Basis(Vector3.BACK, angle), Vector3(0.09, 0.09, 0.27), grow)
			"porcelain_leaf", "porcelain_inlay":
				var f := (float(i) - 3.0) / 3.0
				var angle := f * lerpf(0.28, 1.12, extension)
				var local := Vector3(sin(angle), cos(angle), -0.52).normalized()
				var d := frame * local
				var hinge := end - direction * 0.18 - Vector3.UP * 0.32
				var leaf_frame := Basis.looking_at(-d, frame * Vector3.BACK)
				var is_inlay: bool = part.role == "porcelain_inlay"
				var at := hinge + d * (0.47 if is_inlay else 0.50)
				if is_inlay:
					at += leaf_frame * Vector3(0, 0.04, 0)
				_put(part, at, leaf_frame, Vector3(0.13, 0.09, 0.55) if is_inlay else Vector3(0.39, 0.23, 1.14), grow)
			"porcelain_hinge":
				var at := end - direction * (0.15 + float(i) * 0.11) - Vector3.UP * 0.31
				_put(part, at, frame * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.24, 0.14, 0.24), grow)
			"jade_seal":
				var u := extension * (0.22 + float(i) * 0.18)
				var at := begin.lerp(end, u) + side * (float(i % 2) - 0.5) * 0.09
				var spin := Basis(Vector3.BACK, (1.0 - extension) * PI * float(i + 1) * 0.20)
				var r := 0.48 + float(i) * 0.055
				_put(part, at, frame * spin, Vector3(r, r, 0.17), grow)
			"jade_mark":
				var u := extension * (0.22 + float(i) * 0.18)
				var at := begin.lerp(end, u) + frame * Vector3(0, 0, 0.13)
				_put(part, at, frame, Vector3(0.13, 0.13, 0.18), grow)
			"aurora_glint":
				var angle := float(i) * 1.8 + p * TAU
				var at := begin.lerp(end, float(i + 1) / 8.0)
				at += side * cos(angle) * 0.39 + Vector3.UP * sin(angle) * 0.32
				_put(part, at, frame * Basis(Vector3.BACK, angle), Vector3(0.08, 0.07, 0.28), grow)

func _path(u: float, source: Vector3, target: Vector3, side: Vector3, arc: Vector3, capture: bool) -> Vector3:
	if event == "promotion":
		return source + Vector3.UP * (0.38 + u * 2.05) + side * sin(u * TAU) * 0.20
	if event == "castle":
		# Two linked, shallow arcs suggest synchronized movement.
		return source.lerp(target, u) + Vector3.UP * (0.33 + sin(u * PI) * 0.45)
	var height := 0.88 + sin(u * PI) * arc.y
	var curve := side * sin(u * PI) * arc.x
	var role_arc: Vector2 = ROLE_ARCS.get(attacker, Vector2.ZERO)
	height += sin(u * PI) * role_arc.y
	curve += side * sin(u * PI) * role_arc.x
	match skin:
		"forest":
			curve += side * sin(u * TAU) * 0.30
		"coral":
			curve += side * sin(u * TAU) * 0.44
			height += sin(u * TAU) * 0.16
		"astral":
			curve += side * sin(u * TAU) * 0.38
			height += sin(u * TAU) * 0.35
		"porcelain":
			height += sin(u * PI) * 0.22
		"aurora":
			curve += side * sin(u * TAU * 1.5) * 0.48
			height += sin(u * TAU * 1.5) * 0.26
	if not capture:
		# The king's closing pattern descends around the target.
		height += sin(u * PI) * 0.60
	return source.lerp(target, u) + curve + Vector3.UP * height

func _path_basis(u: float, source: Vector3, target: Vector3, side: Vector3, arc: Vector3, capture: bool, fallback: Vector3) -> Basis:
	var before := _path(maxf(0.0, u - 0.01), source, target, side, arc, capture)
	var after := _path(minf(1.0, u + 0.01), source, target, side, arc, capture)
	var d := after - before
	return _facing(d.normalized() if d.length_squared() > 0.000001 else fallback)

func _facing(direction: Vector3) -> Basis:
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.94 else Vector3.UP
	return Basis.looking_at(-direction, up)

static func _make_meshes() -> void:
	var slab := BoxMesh.new()
	slab.size = Vector3.ONE
	_meshes["slab"] = slab
	var stem := CylinderMesh.new()
	stem.top_radius = 0.40
	stem.bottom_radius = 0.50
	stem.height = 1.0
	stem.radial_segments = 8
	stem.rings = 1
	_meshes["stem"] = stem
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 1.0
	disc.radial_segments = 12
	disc.rings = 1
	_meshes["disc"] = disc
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.76
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 6
	_meshes["ring"] = ring_mesh
	_meshes["shard"] = _crystal(false)
	_meshes["rock"] = _crystal(true)
	_meshes["stone_slab"] = _stone_slab()
	_meshes["stone_blade"] = _stone_blade(false)
	_meshes["stone_point"] = _stone_blade(true)
	_meshes["root_segment"] = _root_segment()
	_meshes["stream"] = _stream()
	_meshes["seal"] = _seal()
	_meshes["leaf"] = _leaf()
	_meshes["gear"] = _gear()

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)

static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(s, a, b, c)
	_tri(s, a, c, d)

static func _finish(s: SurfaceTool) -> ArrayMesh:
	s.generate_normals()
	return s.commit()

## Diamond-section basalt plates. A ridge catches the light on either face;
## the pointed final plate closes the silhouette at the end of the blade.
static func _stone_blade(point: bool) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var ring: Array[Vector3] = [
		Vector3(-0.5, 0, -0.5), Vector3(0, 0.5, -0.5),
		Vector3(0.5, 0, -0.5), Vector3(0, -0.5, -0.5),
	]
	var end: Array[Vector3] = [
		Vector3(-0.46, 0, 0.5), Vector3(0, 0.42, 0.5),
		Vector3(0.46, 0, 0.5), Vector3(0, -0.42, 0.5),
	]
	for i in 4:
		var j := (i + 1) % 4
		if point:
			_tri(s, ring[i], ring[j], Vector3(0.06, 0, 0.5))
		else:
			_quad(s, ring[i], ring[j], end[j], end[i])
	_tri(s, ring[0], ring[3], ring[2])
	_tri(s, ring[0], ring[2], ring[1])
	return _finish(s)

## Chipped, beveled masonry. Four octagonal cross sections retain a broad
## planar face while giving the edges a readable fractured highlight.
static func _stone_slab() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var outline := [
		Vector2(-0.36, -0.5), Vector2(0.35, -0.5), Vector2(0.5, -0.32), Vector2(0.5, 0.34),
		Vector2(0.32, 0.5), Vector2(-0.33, 0.5), Vector2(-0.5, 0.32), Vector2(-0.5, -0.30),
	]
	var rows: Array = []
	for row in range(4):
		var row_points: Array[Vector3] = []
		var radius: float = [0.83, 1.0, 0.97, 0.82][row]
		var z: float = [-0.50, -0.37, 0.35, 0.50][row]
		for v: Vector2 in outline:
			row_points.append(Vector3(v.x * radius, v.y * radius, z))
		rows.append(row_points)
	for row in range(3):
		for i in range(8):
			var j := (i + 1) % 8
			_quad(s, rows[row][i], rows[row][j], rows[row + 1][j], rows[row + 1][i])
	for i in range(8):
		var j := (i + 1) % 8
		_tri(s, rows[0][j], rows[0][i], Vector3(0, 0, -0.5))
		_tri(s, rows[3][i], rows[3][j], Vector3(0, 0, 0.5))
	return _finish(s)

## Bark ridges run along each tapered root segment. The local Y axis follows
## the segment, so the narrow end always points toward the growing tip.
static func _root_segment() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var rows: Array = []
	for row in range(3):
		var points: Array[Vector3] = []
		var y: float = [-0.5, 0.0, 0.5][row]
		var radius: float = [0.50, 0.46, 0.39][row]
		for i in range(8):
			var a := TAU * float(i) / 8.0
			var r := radius * (1.0 if i % 2 == 0 else 0.82)
			points.append(Vector3(cos(a) * r, y, sin(a) * r))
		rows.append(points)
	for row in range(2):
		for i in range(8):
			var j := (i + 1) % 8
			_quad(s, rows[row][i], rows[row][j], rows[row + 1][j], rows[row + 1][i])
	return _finish(s)

## One continuous ridged ribbon. Each ribbon can rotate around the action
## axis, creating a flowing sheet rather than a row of individual particles.
static func _stream() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var rows: Array = []
	for i in range(17):
		var t := float(i) / 16.0
		var z := t - 0.5
		var x := sin(t * TAU * 1.25) * 0.13
		var y := sin(t * TAU * 1.75 + 0.3) * 0.24
		var width := 0.035 + sin(t * PI) * 0.19
		rows.append([
			Vector3(x - width, y, z), Vector3(x, y + width * 0.28, z),
			Vector3(x + width, y, z), Vector3(x, y - width * 0.16, z),
		])
	for i in range(16):
		for j in range(4):
			var k := (j + 1) % 4
			_quad(s, rows[i][j], rows[i][k], rows[i + 1][k], rows[i + 1][j])
	return _finish(s)

## A square jade seal with stepped corners and a real open center.
static func _seal() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var outer: Array[Vector2] = [
		Vector2(-0.38, -0.5), Vector2(0.38, -0.5), Vector2(0.5, -0.38), Vector2(0.5, 0.38),
		Vector2(0.38, 0.5), Vector2(-0.38, 0.5), Vector2(-0.5, 0.38), Vector2(-0.5, -0.38),
	]
	for i in range(8):
		var j := (i + 1) % 8
		var a := Vector3(outer[i].x, outer[i].y, 0.5)
		var b := Vector3(outer[j].x, outer[j].y, 0.5)
		var c := Vector3(outer[j].x * 0.60, outer[j].y * 0.60, 0.5)
		var d := Vector3(outer[i].x * 0.60, outer[i].y * 0.60, 0.5)
		var back := Vector3(0, 0, -1.0)
		_quad(s, a, b, c, d)
		_quad(s, d + back, c + back, b + back, a + back)
		_quad(s, a + back, b + back, b, a)
		_quad(s, d, c, c + back, d + back)
	return _finish(s)

## Faceted stone and ice use asymmetric cross sections.
static func _crystal(rock: bool) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var rows: Array = []
	for row in range(3):
		var points: Array[Vector3] = []
		var radius: float = [0.34, 0.50, 0.30][row] if rock else [0.24, 0.50, 0.30][row]
		var z: float = [-0.50, -0.12, 0.27][row]
		for i in range(5):
			var a := TAU * float(i) / 5.0 + float(row) * (0.20 if rock else 0.0)
			points.append(Vector3(cos(a) * radius, sin(a) * radius, z))
		rows.append(points)
	for row in range(2):
		for i in range(5):
			var j := (i + 1) % 5
			_quad(s, rows[row][i], rows[row][j], rows[row + 1][j], rows[row + 1][i])
	for i in range(5):
		var j := (i + 1) % 5
		_tri(s, rows[2][i], rows[2][j], Vector3(0.09 if rock else 0.0, 0, 0.50))
		_tri(s, rows[0][j], rows[0][i], Vector3(0, 0, -0.50))
	return _finish(s)

static func _leaf() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var base := Vector3(0, 0, -0.5)
	var tip := Vector3(0, 0.12, 0.5)
	var ridge := Vector3(0, 0.19, 0.03)
	var left := Vector3(-0.45, 0, -0.02)
	var right := Vector3(0.45, 0, -0.02)
	_tri(s, base, left, ridge)
	_tri(s, left, tip, ridge)
	_tri(s, tip, right, ridge)
	_tri(s, right, base, ridge)
	return _finish(s)

## A toothed annulus, with a genuine open centre.
static func _gear() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var count := 48
	for i in range(count):
		var j := (i + 1) % count
		var a := TAU * float(i) / float(count)
		var b := TAU * float(j) / float(count)
		var ra := 0.50 if i % 4 in [1, 2] else 0.40
		var rb := 0.50 if j % 4 in [1, 2] else 0.40
		var oa := Vector3(cos(a) * ra, sin(a) * ra, 0.10)
		var ob := Vector3(cos(b) * rb, sin(b) * rb, 0.10)
		var ia := Vector3(cos(a) * 0.20, sin(a) * 0.20, 0.10)
		var ib := Vector3(cos(b) * 0.20, sin(b) * 0.20, 0.10)
		var down := Vector3(0, 0, -0.20)
		_quad(s, oa, ob, ib, ia)
		_quad(s, ia + down, ib + down, ob + down, oa + down)
		_quad(s, oa + down, ob + down, ob, oa)
		_quad(s, ia, ib, ib + down, ia + down)
	return _finish(s)
