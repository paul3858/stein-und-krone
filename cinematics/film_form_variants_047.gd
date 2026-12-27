extends RefCounted
## Film-only accessory sculptures. Coordinates are those of the existing Rig.
## Three separately articulated batches keep each variant cheap to instance.

const THEMES := {
	"stone": [Color("#545655"), Color("#a49b85"), Color("#e0b66c")],
	"forest": [Color("#4b3426"), Color("#637c41"), Color("#b7ba71")],
	"forge": [Color("#443333"), Color("#ac5432"), Color("#ffc46a")],
	"winter": [Color("#456477"), Color("#8ab7ce"), Color("#dbf1ff")],
	"coral": [Color("#37576a"), Color("#c07873"), Color("#8ce5cc")],
	"astral": [Color("#373453"), Color("#8271ae"), Color("#c6b8f5")],
	"porcelain": [Color("#516782"), Color("#e0d4bd"), Color("#bf975a")],
	"jade": [Color("#285447"), Color("#5b9c78"), Color("#c5d595")],
	"aurora": [Color("#426280"), Color("#78aebe"), Color("#a4f0dc")],
}
## Outlines for the two hand-shaped silhouettes in each material.
## Coordinates are in the local XY plane, with the tip pointing up.
const CRESTS := {
	"stone": [
		[Vector2(0, -0.10), Vector2(-0.15, 0.02), Vector2(-0.12, 0.25), Vector2(-0.02, 0.19), Vector2(0.06, 0.37), Vector2(0.16, 0.12)],
		[Vector2(0, -0.12), Vector2(-0.20, 0.04), Vector2(-0.16, 0.14), Vector2(0, 0.45), Vector2(0.19, 0.15), Vector2(0.16, -0.01)]],
	"forest": [
		[Vector2(0, -0.10), Vector2(-0.16, 0.01), Vector2(-0.23, 0.23), Vector2(-0.07, 0.14), Vector2(0, 0.40), Vector2(0.10, 0.15), Vector2(0.22, 0.22), Vector2(0.15, 0.01)],
		[Vector2(0, -0.10), Vector2(-0.13, 0.04), Vector2(-0.09, 0.24), Vector2(0, 0.49), Vector2(0.12, 0.24), Vector2(0.15, 0.06)]],
	"forge": [
		[Vector2(-0.14, -0.10), Vector2(-0.17, 0.13), Vector2(-0.09, 0.31), Vector2(0.11, 0.31), Vector2(0.17, 0.10), Vector2(0.13, -0.10)],
		[Vector2(-0.18, -0.09), Vector2(-0.20, 0.05), Vector2(-0.06, 0.42), Vector2(0.07, 0.42), Vector2(0.20, 0.05), Vector2(0.13, -0.10)]],
	"winter": [
		[Vector2(0, -0.11), Vector2(-0.16, 0.07), Vector2(-0.09, 0.20), Vector2(0, 0.42), Vector2(0.13, 0.17), Vector2(0.15, 0.04)],
		[Vector2(0, -0.12), Vector2(-0.21, 0.05), Vector2(-0.16, 0.29), Vector2(-0.04, 0.17), Vector2(0.08, 0.37), Vector2(0.19, 0.08)]],
	"coral": [
		[Vector2(0, -0.10), Vector2(-0.16, 0.03), Vector2(-0.22, 0.21), Vector2(-0.12, 0.19), Vector2(-0.08, 0.31), Vector2(0, 0.21), Vector2(0.13, 0.34), Vector2(0.20, 0.12), Vector2(0.12, -0.04)],
		[Vector2(0, -0.10), Vector2(-0.14, 0.03), Vector2(-0.12, 0.23), Vector2(0.02, 0.43), Vector2(0.15, 0.20), Vector2(0.18, 0.04)]],
	"astral": [
		[Vector2(0, -0.12), Vector2(-0.10, 0.04), Vector2(-0.21, 0.15), Vector2(-0.07, 0.17), Vector2(0, 0.43), Vector2(0.08, 0.17), Vector2(0.21, 0.15), Vector2(0.10, 0.04)],
		[Vector2(0, -0.13), Vector2(-0.15, 0.10), Vector2(0, 0.46), Vector2(0.15, 0.10)]],
	"porcelain": [
		[Vector2(-0.12, -0.10), Vector2(-0.22, 0.13), Vector2(-0.07, 0.29), Vector2(0.06, 0.34), Vector2(0.18, 0.20), Vector2(0.12, -0.10)],
		[Vector2(0, -0.11), Vector2(-0.18, 0.03), Vector2(-0.12, 0.27), Vector2(0.03, 0.43), Vector2(0.15, 0.19), Vector2(0.15, 0.04)]],
	"jade": [
		[Vector2(-0.13, -0.10), Vector2(-0.18, 0.12), Vector2(0, 0.34), Vector2(0.18, 0.12), Vector2(0.13, -0.10)],
		[Vector2(0, -0.12), Vector2(-0.20, 0.08), Vector2(-0.15, 0.30), Vector2(0.02, 0.39), Vector2(0.18, 0.19), Vector2(0.17, 0.01)]],
	"aurora": [
		[Vector2(0, -0.10), Vector2(-0.14, 0.03), Vector2(-0.17, 0.20), Vector2(-0.04, 0.34), Vector2(0.12, 0.45), Vector2(0.06, 0.21), Vector2(0.16, 0.06)],
		[Vector2(0, -0.10), Vector2(-0.20, 0.05), Vector2(-0.13, 0.20), Vector2(0.02, 0.30), Vector2(0.18, 0.42), Vector2(0.12, 0.13)]],
}
## Shoulder / mantle outline, from the socket toward the outside.
const MANTLES := {
	"stone": [[Vector2(0, -0.10), Vector2(0.20, -0.16), Vector2(0.46, 0.02), Vector2(0.37, 0.20), Vector2(0.12, 0.23)], [Vector2(0, -0.10), Vector2(0.29, -0.12), Vector2(0.57, 0.06), Vector2(0.30, 0.15), Vector2(0.12, 0.30)]],
	"forest": [[Vector2(0, -0.10), Vector2(0.24, -0.04), Vector2(0.47, 0.30), Vector2(0.23, 0.16), Vector2(0.10, 0.22)], [Vector2(0, -0.11), Vector2(0.30, -0.08), Vector2(0.52, 0.10), Vector2(0.36, 0.11), Vector2(0.30, 0.31), Vector2(0.10, 0.16)]],
	"forge": [[Vector2(0, -0.14), Vector2(0.37, -0.14), Vector2(0.43, 0.15), Vector2(0.29, 0.22), Vector2(0.08, 0.22)], [Vector2(0, -0.12), Vector2(0.40, -0.16), Vector2(0.53, 0.13), Vector2(0.34, 0.11), Vector2(0.21, 0.27), Vector2(0.06, 0.17)]],
	"winter": [[Vector2(0, -0.10), Vector2(0.21, -0.16), Vector2(0.49, 0.04), Vector2(0.37, 0.12), Vector2(0.32, 0.31), Vector2(0.08, 0.20)], [Vector2(0, -0.09), Vector2(0.25, -0.13), Vector2(0.55, 0.24), Vector2(0.28, 0.12), Vector2(0.15, 0.29)]],
	"coral": [[Vector2(0, -0.12), Vector2(0.23, -0.08), Vector2(0.43, 0.08), Vector2(0.47, 0.24), Vector2(0.31, 0.17), Vector2(0.25, 0.29), Vector2(0.07, 0.17)], [Vector2(0, -0.10), Vector2(0.34, -0.10), Vector2(0.55, 0.15), Vector2(0.36, 0.10), Vector2(0.20, 0.24)]],
	"astral": [[Vector2(0, -0.10), Vector2(0.27, -0.12), Vector2(0.50, 0.17), Vector2(0.20, 0.12), Vector2(0.08, 0.21)], [Vector2(0, -0.10), Vector2(0.27, -0.09), Vector2(0.53, 0.11), Vector2(0.33, 0.17), Vector2(0.22, 0.32), Vector2(0.09, 0.16)]],
	"porcelain": [[Vector2(0, -0.10), Vector2(0.25, -0.10), Vector2(0.49, 0.15), Vector2(0.38, 0.23), Vector2(0.17, 0.19), Vector2(0.06, 0.12)], [Vector2(0, -0.10), Vector2(0.29, -0.08), Vector2(0.53, 0.25), Vector2(0.27, 0.13), Vector2(0.10, 0.20)]],
	"jade": [[Vector2(0, -0.10), Vector2(0.34, -0.10), Vector2(0.45, 0.06), Vector2(0.32, 0.22), Vector2(0.10, 0.21)], [Vector2(0, -0.10), Vector2(0.31, -0.12), Vector2(0.52, 0.08), Vector2(0.39, 0.21), Vector2(0.15, 0.26)]],
	"aurora": [[Vector2(0, -0.10), Vector2(0.22, -0.12), Vector2(0.44, 0.04), Vector2(0.54, 0.27), Vector2(0.32, 0.17), Vector2(0.09, 0.19)], [Vector2(0, -0.10), Vector2(0.28, -0.08), Vector2(0.48, 0.12), Vector2(0.56, 0.32), Vector2(0.28, 0.19), Vector2(0.11, 0.21)]],
}
## Core height, shoulder breadth, appendage length, detail repetitions.
const ROLES := {
	"P": Vector4(0.76, 0.75, 0.65, 2), "N": Vector4(1.02, 0.94, 1.12, 3),
	"B": Vector4(1.16, 0.76, 1.22, 4), "R": Vector4(0.91, 1.27, 0.90, 3),
	"Q": Vector4(1.12, 1.14, 1.28, 5), "K": Vector4(1.20, 1.12, 1.05, 4),
}
static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _rod: CylinderMesh
static var _orb: SphereMesh

## Variant 0 is the existing sculpture. Variants 1 and 2 add separate forms.
static func attach(form: Node3D, skin: String, role: String, variant: int, light_side := true) -> Node3D:
	var key_role := role.to_upper()
	if variant <= 0 or not THEMES.has(skin) or not ROLES.has(key_role):
		return null
	var rig := form.get_node_or_null("Rig") as Node3D
	if rig == null:
		return null
	var v := clampi(variant, 1, 2) - 1
	var key := "%s_%s_%d" % [skin, key_role, v]
	if not _meshes.has(key):
		_meshes[key] = _make(skin, key_role, v)
	var root := Node3D.new()
	root.name = "FilmVariant"
	rig.add_child(root)
	var pivots: Array[Node3D] = []
	var origins := [Vector3(0, 1.40, 0), Vector3(-0.33, 1.23, 0), Vector3(0.33, 1.23, 0)]
	var shapes: Array = _meshes[key]
	for i in range(3):
		var pivot := Node3D.new()
		pivot.position = origins[i]
		root.add_child(pivot)
		pivots.append(pivot)
		for finish in range(3):
			var shape: ArrayMesh = shapes[i][finish]
			if shape == null:
				continue
			var part := MeshInstance3D.new()
			part.mesh = shape
			part.material_override = _inks(skin, light_side)[finish]
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(part)
	root.set_meta("pivots", pivots)
	root.set_meta("skin", skin)
	root.set_meta("variant", v)
	# Only hide visible film-sculpture meshes on the beast's replaced joints.
	# The original board model belongs to FilmIdentity's separate normal anchor.
	if key_role == "N" and v == 1:
		var replaced: Array[MeshInstance3D] = []
		for joint: String in ["body", "left", "right"]:
			var socket := rig.get_node_or_null(joint)
			if socket == null:
				continue
			for child: Node in socket.get_children():
				if child is MeshInstance3D and (child as MeshInstance3D).visible:
					replaced.append(child as MeshInstance3D)
		root.set_meta("replaced", replaced)
	sample(root, 0.0, 0.0, 0.0)
	return root

## All poses are absolute, including the hidden pose, for seek and replay.
static func sample(root: Node3D, opened: float, motion: float, progress: float) -> void:
	if not is_instance_valid(root):
		return
	var aperture := clampf(opened, 0.0, 1.0)
	var force := clampf(motion, 0.0, 1.0)
	var variant: int = root.get_meta("variant", 0)
	var skin: String = root.get_meta("skin", "stone")
	var rate := {"stone": 0.7, "forest": 1.8, "forge": 2.4, "winter": 1.2,
		"coral": 1.5, "astral": 2.8, "porcelain": 1.1, "jade": 0.9, "aurora": 2.2}
	var ripple := sin(progress * TAU * float(rate.get(skin, 1.0))) * aperture
	root.visible = aperture > 0.001
	root.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.36, aperture))
	for part: MeshInstance3D in root.get_meta("replaced", []):
		if is_instance_valid(part):
			part.visible = aperture < 0.30
	var pivots: Array = root.get_meta("pivots", [])
	if pivots.size() != 3:
		return
	var crest: Node3D = pivots[0]
	crest.rotation = Vector3(-aperture * force * 0.025,
		ripple * (0.012 if skin in ["stone", "jade"] else 0.025), 0)
	for i in range(1, 3):
		var side := -1.0 if i == 1 else 1.0
		var pivot: Node3D = pivots[i]
		pivot.rotation = Vector3(-aperture * force * (0.40 if variant == 0 else 0.76),
			side * (aperture * 0.08 + ripple * 0.025),
			side * (1.0 - aperture) * (0.42 if variant == 0 else 0.65))

static func _inks(skin: String, light_side: bool) -> Array:
	var key := skin + ("_light" if light_side else "_dark")
	if _materials.has(key):
		return _materials[key]
	var result: Array[StandardMaterial3D] = []
	for i in range(3):
		var ink := StandardMaterial3D.new()
		var tint := Color(THEMES[skin][i])
		if i < 2:
			tint = tint.lerp(Color("#e8d7ba") if light_side else Color("#202636"), 0.10 if light_side else 0.52)
		ink.albedo_color = tint
		ink.roughness = 0.82 if skin in ["stone", "forest"] else (0.27 if skin in ["winter", "porcelain", "jade"] else 0.43)
		ink.metallic = 0.55 if i == 2 or skin == "forge" else 0.12
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		if i == 2 and skin in ["forge", "winter", "astral", "aurora", "coral"]:
			ink.emission_enabled = true
			ink.emission = THEMES[skin][i]
			ink.emission_energy_multiplier = 0.10
		result.append(ink)
	_materials[key] = result
	return result

static func _make(skin: String, role: String, v: int) -> Array:
	_primitives()
	var profile: Vector4 = ROLES[role]
	var result: Array = []
	for group in range(3):
		var batch := [null, null, null]
		var surfaces: Array = [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
		for surface: SurfaceTool in surfaces:
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var counts := [0, 0, 0]
		if group == 0:
			# Crown/crest is modelled in head-local space.
			var crest: Array = CRESTS[skin][v]
			var shape := Vector3(0.75 + profile.y * 0.25, profile.x, 1.0)
			_plate(surfaces, counts, 0, crest, Vector3(0, 0.12, -0.04), shape, 0.085)
			_plate(surfaces, counts, 2, crest, Vector3(0, 0.14, 0.055), shape * Vector3(0.50, 0.66, 0.50), 0.028)
			# A narrow raised spine and role-dependent crown points.
			_rod_between(surfaces, counts, 1, Vector3(0, 0.14, 0.09), Vector3(0, 0.34 * profile.x + 0.12, 0.08), 0.017)
			for j in range(int(profile.w)):
				var x := (float(j) - (profile.w - 1.0) * 0.5) * 0.075
				_orb_at(surfaces, counts, 2, Vector3(x, 0.19 + (1.0 - absf(x)) * 0.04, 0.09), 0.022)
			_head_form(surfaces, counts, role, v, profile)
			_body_form(surfaces, counts, skin, role, v, profile)
		else:
			var side := -1.0 if group == 1 else 1.0
			var outline: Array = MANTLES[skin][v]
			var scale3 := Vector3(side * profile.y, profile.x, 1.0)
			_plate(surfaces, counts, 0, outline, Vector3(0, 0, -0.13), scale3, 0.11)
			_plate(surfaces, counts, 1, outline, Vector3(side * 0.015, 0.015, -0.006),
				scale3 * Vector3(0.82, 0.76, 1.0), 0.045)
			for j in range(int(profile.w)):
				var x := side * (0.10 + float(j) * 0.065) * profile.y
				var tip := Vector3(x + side * 0.035, 0.09 + float(j % 2) * 0.035, 0.063)
				_rod_between(surfaces, counts, 2, Vector3(x, -0.055, 0.063), tip, 0.012)
			# The right arm carries a different articulated implement in each
			# variant. The left arm keeps the asymmetrical guard visible.
			if group == 2:
				if role == "N" and v == 1:
					# The beast strikes with its own foreclaws.
					for j in range(3):
						var x := (float(j) - 1.0) * 0.085
						_rod_between(surfaces, counts, 1, Vector3(x, -0.02, 0.02),
							Vector3(x * 1.18, -0.12, 0.24), 0.047)
						_rod_between(surfaces, counts, 2, Vector3(x * 1.18, -0.12, 0.24),
							Vector3(x * 1.10, -0.20, 0.37), 0.025)
				else:
					_weapon(surfaces, counts, skin, v, profile.z)
			else:
				_rod_between(surfaces, counts, 1, Vector3(-0.08, -0.08, -0.07),
					Vector3(-0.25 * profile.y, -0.12, -0.28 * profile.z), 0.035)
				if v == 0:
					# A forward-facing shield, with a raised border and boss.
					var shield := [Vector2(0, -0.28), Vector2(-0.19, -0.08),
						Vector2(-0.18, 0.18), Vector2(0, 0.24), Vector2(0.18, 0.18), Vector2(0.19, -0.08)]
					_plate(surfaces, counts, 0, shield, Vector3(-0.10, -0.01, 0.21), Vector3.ONE, 0.055)
					_plate(surfaces, counts, 2, shield, Vector3(-0.10, -0.01, 0.27), Vector3(0.73, 0.73, 0.50), 0.02)
					_orb_at(surfaces, counts, 1, Vector3(-0.10, 0.02, 0.30), 0.075)
				else:
					# Three separate claws trail the guard in the beast form.
					for j in range(3):
						var z := -0.14 - float(j) * 0.14
						var x := -0.12 - float(j) * 0.055
						_rod_between(surfaces, counts, 1, Vector3(x, -0.05, z),
							Vector3(x - 0.13, -0.19, z + 0.10), 0.036)
						_rod_between(surfaces, counts, 2, Vector3(x - 0.13, -0.19, z + 0.10),
							Vector3(x - 0.16, -0.23, z + 0.22), 0.022)
		for finish in range(3):
			if counts[finish] > 0:
				batch[finish] = surfaces[finish].commit()
		result.append(batch)
	return result

## Extend the existing torso along the ground plane. The original joints remain
## visible, and the added silhouette is anchored to the head/core batch.
static func _body_form(st: Array, count: Array, skin: String, role: String, v: int, profile: Vector4) -> void:
	match role:
		"N":
			if v == 1:
				# Four-legged hunter: chest, spine, haunches, articulated-looking
				# forelegs and rear hocks. The original head remains the lead.
				_ellipsoid(st, count, 0, Vector3(0, -1.37, -0.29), Vector3(0.43, 0.07, 0.88))
				_ellipsoid(st, count, 0, Vector3(0, -0.57, -0.39), Vector3(0.28, 0.34, 0.72))
				_ellipsoid(st, count, 1, Vector3(0, -0.48, -0.73), Vector3(0.26, 0.28, 0.39))
				for s in [-1.0, 1.0]:
					for leg in range(2):
						var z := 0.03 if leg == 0 else -0.83
						var hip := Vector3(s * 0.20, -0.56, z)
						var knee := Vector3(s * (0.27 if leg == 0 else 0.30), -0.94,
							z + (0.14 if leg == 0 else -0.14))
						var ankle := Vector3(s * 0.27, -1.30, z + (0.16 if leg == 0 else 0.02))
						_rod_between(st, count, 1, hip, knee, 0.093)
						_ellipsoid(st, count, 2, knee, Vector3(0.073, 0.073, 0.073))
						_rod_between(st, count, 0, knee, ankle, 0.066)
						_ellipsoid(st, count, 1, ankle + Vector3(0, -0.025, 0.065), Vector3(0.10, 0.068, 0.17))
					for j in range(3):
						_rod_between(st, count, 2, Vector3(s * 0.21, -0.24, -0.18 - j * 0.23),
							Vector3(s * 0.11, -0.10, -0.24 - j * 0.23), 0.028)
				_species_form(st, count, skin)
			else:
				# An upright hunter's breastplate and a sweeping dorsal crest.
				_chest(st, count, 0.25, 0.49)
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 1, Vector3(s * 0.20, -0.25, -0.15),
						Vector3(s * 0.30, -0.10, -0.55), 0.064)
		"R":
			# A broad stepped fortress base and crenellated parapets.
			var width := 0.42 if v == 0 else 0.53
			_ellipsoid(st, count, 0, Vector3(0, -1.18, -0.18), Vector3(width, 0.20, width * 1.18))
			for j in range(3):
				var y := -1.02 + float(j) * 0.23
				_plate(st, count, 1, [Vector2(-1, -0.35), Vector2(-1, 0.35), Vector2(1, 0.35), Vector2(1, -0.35)],
					Vector3(0, y, -0.10 - float(j) * 0.05), Vector3(width - j * 0.045, 0.29, 1), 0.19)
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 2, Vector3(s * width * 0.82, y, 0.07),
						Vector3(s * width * 0.82, y + 0.075, 0.07), 0.035)
			if v == 1:
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 0, Vector3(s * 0.32, -0.38, -0.10),
						Vector3(s * 0.48, -1.20, -0.32), 0.12)
					_ellipsoid(st, count, 1, Vector3(s * 0.46, -1.19, -0.31), Vector3(0.18, 0.16, 0.23))
		"Q":
			_chest(st, count, 0.30, 0.55)
			# Layered mantle fans trail behind the queen's shoulders.
			for s in [-1.0, 1.0]:
				for j in range(3):
					var x: float = float(s) * (0.15 + float(j) * (0.12 if v == 0 else 0.17))
					var y := -0.42 - float(j) * 0.15
					var z := -0.30 - float(j) * 0.12
					_plate(st, count, 1 if j % 2 == 0 else 0,
						[Vector2(0, 0.38), Vector2(-0.15, 0.12), Vector2(-0.12, -0.34),
						 Vector2(0.10, -0.26), Vector2(0.16, 0.13)],
						Vector3(x, y, z), Vector3(0.90, 1.15, 1), 0.044)
					_rod_between(st, count, 2, Vector3(x, y + 0.30, z + 0.055),
						Vector3(x - s * 0.07, y - 0.27, z + 0.055), 0.014)
			if v == 1:
				# High throne-back silhouette behind the crown.
				_rod_between(st, count, 0, Vector3(-0.36, -0.35, -0.44), Vector3(-0.44, 0.38, -0.44), 0.055)
				_rod_between(st, count, 0, Vector3(0.36, -0.35, -0.44), Vector3(0.44, 0.38, -0.44), 0.055)
				_rod_between(st, count, 2, Vector3(-0.44, 0.38, -0.44), Vector3(0.44, 0.38, -0.44), 0.045)
		"P":
			_chest(st, count, 0.19, 0.34)
			if v == 1:
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 1, Vector3(s * 0.14, -0.39, -0.15),
						Vector3(s * 0.22, -0.72, -0.35), 0.065)
		"B":
			_chest(st, count, 0.20, 0.52)
			# Long diagonal mantle ribs distinguish the bishop's silhouette.
			for s in [-1.0, 1.0]:
				for j in range(2 if v == 0 else 3):
					_rod_between(st, count, 1, Vector3(s * 0.12, -0.25 - j * 0.09, -0.12),
						Vector3(s * (0.26 + j * 0.08), -0.74 - j * 0.13, -0.34 - j * 0.10), 0.048)
		"K":
			_chest(st, count, 0.31, 0.52)
			# A royal collar and tall back support.
			for s in [-1.0, 1.0]:
				_rod_between(st, count, 2, Vector3(s * 0.18, -0.26, -0.19),
					Vector3(s * 0.37, 0.15, -0.29), 0.055)
				_ellipsoid(st, count, 1, Vector3(s * 0.32, -0.18, -0.23), Vector3(0.10, 0.22, 0.13))
	_material_motif(st, count, skin, role, v)

static func _chest(st: Array, count: Array, width: float, height: float) -> void:
	_ellipsoid(st, count, 0, Vector3(0, -0.51, 0), Vector3(width, height * 0.56, 0.18))
	_plate(st, count, 1, [Vector2(0, -0.51), Vector2(-1, -0.05), Vector2(-0.80, 0.44),
		Vector2(0, 0.54), Vector2(0.80, 0.44), Vector2(1, -0.05)],
		Vector3(0, -0.49, 0.14), Vector3(width, height, 1), 0.065)
	_orb_at(st, count, 2, Vector3(0, -0.39, 0.22), 0.055)

## A distinctive dorsal silhouette on each four-legged hunter.
static func _species_form(st: Array, count: Array, skin: String) -> void:
	match skin:
		"stone":
			for j in range(4):
				var z := -0.18 - float(j) * 0.22
				_plate(st, count, 1, [Vector2(-0.09, -0.04), Vector2(-0.11, 0.08),
					Vector2(0, 0.26), Vector2(0.10, 0.06), Vector2(0.08, -0.04)],
					Vector3(0, -0.19, z), Vector3.ONE, 0.06)
		"forest":
			for s: float in [-1.0, 1.0]:
				var a := Vector3(s * 0.11, 0.12, -0.08)
				var b := Vector3(s * 0.32, 0.42, -0.28)
				var c := Vector3(s * 0.45, 0.52, -0.54)
				_rod_between(st, count, 1, a, b, 0.065)
				_rod_between(st, count, 1, b, c, 0.045)
				for j in range(3):
					var p := b.lerp(c, float(j) / 3.0)
					_rod_between(st, count, 2, p, p + Vector3(s * 0.035, 0.16, -0.06), 0.023)
		"forge":
			for s: float in [-1.0, 1.0]:
				var base := Vector3(s * 0.19, -0.23, -0.52)
				var top := Vector3(s * 0.22, 0.17, -0.64)
				_rod_between(st, count, 0, base, top, 0.085)
				_rod_between(st, count, 2, top - Vector3.UP * 0.07, top, 0.102)
				_ellipsoid(st, count, 1, base, Vector3(0.12, 0.10, 0.15))
		"winter":
			for j in range(4):
				var z := -0.16 - float(j) * 0.22
				for s: float in [-1.0, 1.0]:
					_rod_between(st, count, 1, Vector3(s * 0.05, -0.20, z),
						Vector3(s * 0.18, 0.04 - j * 0.045, z - 0.15), 0.052)
		"coral":
			for s: float in [-1.0, 1.0]:
				for j in range(3):
					var a := Vector3(s * 0.16, -0.27, -0.22 - j * 0.23)
					var b := a + Vector3(s * 0.17, 0.21, -0.10)
					_rod_between(st, count, 1, a, b, 0.042)
					_ellipsoid(st, count, 2, b, Vector3(0.055, 0.075, 0.055))
		"astral":
			for j in range(2):
				var z := -0.36 - float(j) * 0.40
				for k in range(12):
					var a := TAU * float(k) / 12.0
					var b := TAU * float(k + 1) / 12.0
					_rod_between(st, count, 2, Vector3(cos(a) * 0.32, -0.48 + sin(a) * 0.39, z),
						Vector3(cos(b) * 0.32, -0.48 + sin(b) * 0.39, z), 0.020)
		"porcelain":
			# Overlapping feather fans rise from the lion's haunches.
			for s: float in [-1.0, 1.0]:
				for j in range(4):
					var x := s * (0.12 + j * 0.075)
					_plate(st, count, 1, [Vector2(0, -0.04), Vector2(-0.055, 0.12),
						Vector2(0, 0.34), Vector2(0.055, 0.12)],
						Vector3(x, -0.22, -0.77 - j * 0.03), Vector3.ONE, 0.032)
		"jade":
			for s: float in [-1.0, 1.0]:
				for j in range(3):
					var z := -0.19 - float(j) * 0.25
					_rod_between(st, count, 2, Vector3(s * 0.23, -0.31, z),
						Vector3(s * 0.31, -0.55, z - 0.13), 0.032)
		"aurora":
			for s: float in [-1.0, 1.0]:
				for j in range(2):
					for k in range(5):
						var t := float(k) / 5.0
						var u := float(k + 1) / 5.0
						var a := Vector3(s * (0.13 + 0.15 * sin(t * PI)), -0.19 + t * 0.22, -0.20 - t * 0.94 - j * 0.10)
						var b := Vector3(s * (0.13 + 0.15 * sin(u * PI)), -0.19 + u * 0.22, -0.20 - u * 0.94 - j * 0.10)
						_rod_between(st, count, 1 if j == 0 else 2, a, b, 0.042 - t * 0.021)

## Material-specific details on the rear silhouette.
static func _material_motif(st: Array, count: Array, skin: String, role: String, v: int) -> void:
	var amount := 4 if role in ["Q", "K", "R"] else 3
	for j in range(amount):
		var y := -0.32 - float(j) * 0.17
		match skin:
			"stone":
				_plate(st, count, j % 2, [Vector2(-0.24, -0.04), Vector2(-0.21, 0.09),
					Vector2(0.08, 0.13), Vector2(0.25, 0.04), Vector2(0.20, -0.08)],
					Vector3(0, y, -0.20 - j * 0.025), Vector3.ONE, 0.055)
			"forest":
				for s in [-1.0, 1.0]:
					var a := Vector3(s * 0.09, y, -0.19)
					var b := Vector3(s * (0.25 + j * 0.035), y + 0.13, -0.31 - j * 0.04)
					_rod_between(st, count, 1, a, b, 0.038)
					_rod_between(st, count, 2, b, b + Vector3(s * 0.08, 0.12, -0.03), 0.019)
			"forge":
				_rod_between(st, count, 0, Vector3(-0.22, y, -0.20), Vector3(0.22, y, -0.20), 0.065)
				_rod_between(st, count, 2, Vector3(-0.12, y, -0.25), Vector3(0.12, y, -0.25), 0.030)
			"winter":
				_plate(st, count, 1, [Vector2(-0.10, -0.10), Vector2(-0.13, 0.03), Vector2(0, 0.28), Vector2(0.13, 0.03), Vector2(0.10, -0.10)],
					Vector3((j % 2 - 0.5) * 0.24, y, -0.24), Vector3.ONE, 0.055)
			"coral":
				for s in [-1.0, 1.0]:
					var a := Vector3(s * 0.08, y, -0.19)
					var b := Vector3(s * 0.26, y + 0.15, -0.27 - j * 0.03)
					_rod_between(st, count, 1, a, b, 0.045)
					_ellipsoid(st, count, 2, b, Vector3(0.046, 0.070, 0.045))
			"astral":
				# Crossed meridians, built from short segments.
				for k in range(8):
					var a := TAU * float(k) / 8.0
					var b := TAU * float(k + 1) / 8.0
					_rod_between(st, count, 2, Vector3(cos(a) * 0.24, y + sin(a) * 0.055, -0.23),
						Vector3(cos(b) * 0.24, y + sin(b) * 0.055, -0.23), 0.015)
			"porcelain":
				for s in [-1.0, 1.0]:
					_plate(st, count, 1, [Vector2(0, 0), Vector2(s * 0.19, 0.03),
						Vector2(s * 0.24, 0.16), Vector2(s * 0.04, 0.09)],
						Vector3(0, y, -0.23), Vector3.ONE, 0.035)
			"jade":
				_plate(st, count, 1, [Vector2(-0.20, -0.08), Vector2(-0.20, 0.08), Vector2(0.20, 0.08), Vector2(0.20, -0.08)],
					Vector3(0, y, -0.24), Vector3.ONE, 0.06)
				_orb_at(st, count, 2, Vector3(0, y, -0.17), 0.038)
			"aurora":
				var x := sin(float(j) * 1.7 + v) * 0.13
				_plate(st, count, 1, [Vector2(-0.07, -0.12), Vector2(-0.11, 0.04),
					Vector2(0.04, 0.22), Vector2(0.10, 0.03), Vector2(0.06, -0.10)],
					Vector3(x, y, -0.23), Vector3.ONE, 0.035)

## Role-specific masks make the two versions read as different creatures.
static func _head_form(st: Array, count: Array, role: String, v: int, profile: Vector4) -> void:
	if v == 0:
		match role:
			"N":
				# Hunter's visor and two swept ears.
				_plate(st, count, 0, [Vector2(-0.18, 0.06), Vector2(-0.12, 0.16),
					Vector2(0.12, 0.16), Vector2(0.18, 0.06), Vector2(0, -0.02)],
					Vector3(0, 0.02, 0.18), Vector3.ONE, 0.045)
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 1, Vector3(s * 0.13, 0.10, -0.08),
						Vector3(s * 0.23, 0.41, -0.22), 0.042)
			"B":
				# Tall mitre with a split central opening.
				for s in [-1.0, 1.0]:
					_rod_between(st, count, 1, Vector3(s * 0.13, 0.13, 0),
						Vector3(s * 0.055, 0.45, -0.03), 0.042)
			"R":
				for j in range(4):
					var x := (float(j) - 1.5) * 0.10
					_plate(st, count, 1, [Vector2(-0.042, 0), Vector2(-0.042, 0.13),
						Vector2(0.042, 0.13), Vector2(0.042, 0)], Vector3(x, 0.19, -0.01), Vector3.ONE, 0.08)
			"Q", "K":
				var points := 5 if role == "Q" else 3
				for j in range(points):
					var x := (float(j) - float(points - 1) * 0.5) * 0.09
					_rod_between(st, count, 2, Vector3(x, 0.20, -0.02),
						Vector3(x * 1.18, 0.30 + (0.11 if j == points / 2 else 0.0), -0.04), 0.027)
			_:
				_orb_at(st, count, 1, Vector3(0, 0.12, 0.13), 0.075)
	else:
		# A forward-projecting animal mask, armored jaw and trailing horns.
		var jaw := 0.20 * profile.x
		_rod_between(st, count, 0, Vector3(0, 0.05, 0.06), Vector3(0, -0.01, 0.16 + jaw), 0.10 * profile.y)
		_plate(st, count, 1, [Vector2(-0.12, 0.02), Vector2(-0.08, 0.12),
			Vector2(0, 0.16), Vector2(0.08, 0.12), Vector2(0.12, 0.02), Vector2(0, -0.04)],
			Vector3(0, -0.03, 0.18 + jaw), Vector3.ONE, 0.04)
		var horns := 3 if role in ["Q", "K"] else 2
		for s in [-1.0, 1.0]:
			for j in range(horns):
				var t := float(j) / float(horns)
				var a := Vector3(s * (0.08 + t * 0.06), 0.10 + t * 0.06, -0.04)
				var b := Vector3(s * (0.20 + t * 0.13), 0.22 + t * 0.19, -0.22 - t * 0.12)
				_rod_between(st, count, 1, a, b, 0.047 - t * 0.017)
				_orb_at(st, count, 2, b, 0.028)

static func _weapon(st: Array, count: Array, skin: String, v: int, length_scale: float) -> void:
	# All implements project forward from the right socket. Individual
	# materials have different cutting profiles, not just different colors.
	var reach := 0.76 * length_scale
	_rod_between(st, count, 0, Vector3(0, -0.05, -0.16), Vector3(0, -0.05, reach), 0.036)
	for j in range(3):
		var z := reach * (0.15 + float(j) * 0.19)
		_rod_between(st, count, 2, Vector3(0, -0.05, z), Vector3(0, -0.05, z + 0.025), 0.052)
	var blade: Array
	match skin:
		"stone":
			blade = [Vector2(-0.10, 0), Vector2(-0.20, 0.19), Vector2(0.02, 0.46), Vector2(0.16, 0.25), Vector2(0.10, 0)]
		"forest":
			blade = [Vector2(-0.05, 0), Vector2(-0.19, 0.12), Vector2(-0.13, 0.29), Vector2(0.09, 0.46), Vector2(0.03, 0.22), Vector2(0.10, 0.08)]
		"forge":
			blade = [Vector2(-0.17, 0), Vector2(-0.22, 0.24), Vector2(-0.10, 0.33), Vector2(0.18, 0.33), Vector2(0.22, 0.16), Vector2(0.14, 0)]
		"winter":
			blade = [Vector2(-0.12, 0), Vector2(-0.17, 0.17), Vector2(0, 0.51), Vector2(0.17, 0.17), Vector2(0.10, 0)]
		"coral":
			blade = [Vector2(-0.08, 0), Vector2(-0.22, 0.17), Vector2(-0.17, 0.40), Vector2(-0.05, 0.25), Vector2(0, 0.47), Vector2(0.13, 0.22), Vector2(0.18, 0.08)]
		"astral":
			blade = [Vector2(0, 0), Vector2(-0.19, 0.20), Vector2(0, 0.50), Vector2(0.19, 0.20)]
		"porcelain":
			blade = [Vector2(-0.06, 0), Vector2(-0.23, 0.18), Vector2(-0.15, 0.34), Vector2(0, 0.40), Vector2(0.17, 0.31), Vector2(0.20, 0.16)]
		"jade":
			blade = [Vector2(-0.06, 0), Vector2(0.19, 0.11), Vector2(0.24, 0.29), Vector2(0.09, 0.47), Vector2(-0.03, 0.28), Vector2(-0.12, 0.14)]
		_:
			blade = [Vector2(-0.08, 0), Vector2(-0.19, 0.15), Vector2(-0.10, 0.31), Vector2(0.15, 0.49), Vector2(0.08, 0.21), Vector2(0.12, 0.08)]
	# Variant 2 rotates the blade onto a transverse striking face.
	var angle := PI / 2.0 if v == 0 else PI * 0.28
	var turn := Basis(Vector3.UP, angle)
	_plate(st, count, 1, blade, Vector3(0, -0.05, reach * 0.79), Vector3(0.90, 0.90, 1), 0.055, turn)
	_rod_between(st, count, 2, Vector3(0, 0.015, reach * 0.81),
		Vector3(0, 0.015, reach * 0.81) + turn * Vector3(0, 0.30, 0), 0.013)

static func _primitives() -> void:
	if _rod != null:
		return
	_rod = CylinderMesh.new()
	_rod.top_radius = 1.0
	_rod.bottom_radius = 1.0
	_rod.height = 1.0
	_rod.radial_segments = 8
	_rod.rings = 1
	_orb = SphereMesh.new()
	_orb.radius = 1.0
	_orb.height = 2.0
	_orb.radial_segments = 8
	_orb.rings = 4

static func _append(st: Array, count: Array, finish: int, mesh: Mesh, basis: Basis, pos: Vector3) -> void:
	(st[finish] as SurfaceTool).append_from(mesh, 0, Transform3D(basis, pos))
	count[finish] += 1

static func _rod_between(st: Array, count: Array, finish: int, a: Vector3, b: Vector3, radius: float) -> void:
	var delta := b - a
	if delta.length_squared() < 0.000001:
		return
	var basis := Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(radius, delta.length(), radius))
	_append(st, count, finish, _rod, basis, (a + b) * 0.5)

static func _orb_at(st: Array, count: Array, finish: int, pos: Vector3, radius: float) -> void:
	_append(st, count, finish, _orb, Basis.IDENTITY.scaled_local(Vector3.ONE * radius), pos)

static func _ellipsoid(st: Array, count: Array, finish: int, pos: Vector3, radii: Vector3) -> void:
	_append(st, count, finish, _orb, Basis.IDENTITY.scaled_local(radii), pos)

## Closed, UV-mapped faceted plates. Negative X mirrors the left socket.
static func _plate(st: Array, count: Array, finish: int, outline: Array, at: Vector3,
		scale3: Vector3, depth: float, basis := Basis.IDENTITY) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in outline:
		points.append(p)
	var indices := Geometry2D.triangulate_polygon(points)
	if indices.is_empty():
		return
	var surface: SurfaceTool = st[finish]
	var frame := basis.scaled_local(scale3)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		var normal := (frame.inverse().transposed() * (b - a).cross(c - a)).normalized()
		for item: Array in [[a, ua], [b, ub], [c, uc]]:
			surface.set_normal(normal)
			surface.set_uv(item[1])
			surface.add_vertex(at + frame * Vector3(item[0]))
	for k in range(0, indices.size(), 3):
		for front in [true, false]:
			var a: Vector2 = points[indices[k]]
			var b: Vector2 = points[indices[k + (1 if front else 2)]]
			var c: Vector2 = points[indices[k + (2 if front else 1)]]
			var z := depth if front else -depth
			tri.call(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), a, b, c)
	for k in range(points.size()):
		var a := points[k]
		var b := points[(k + 1) % points.size()]
		var af := Vector3(a.x, a.y, depth)
		var bf := Vector3(b.x, b.y, depth)
		var ab := Vector3(a.x, a.y, -depth)
		var bb := Vector3(b.x, b.y, -depth)
		tri.call(af, ab, bb, Vector2.ZERO, Vector2.DOWN, Vector2.ONE)
		tri.call(af, bb, bf, Vector2.ZERO, Vector2.ONE, Vector2.RIGHT)
	count[finish] += 1
