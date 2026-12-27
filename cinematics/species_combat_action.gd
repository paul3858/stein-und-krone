extends Node3D
## A film-only weapon, its motion trail and the contact response. All poses
## come from film time, including when a scene is skipped or scrubbed.

const Combat := preload("res://cinematics/species_combat.gd")
const Armory := preload("res://cinematics/species_armory.gd")
static var _weapons: Dictionary = {}
static var _ring: TorusMesh
static var _shard: PrismMesh

var profile: Dictionary
var _weapon: MeshInstance3D
var _trail: MultiMeshInstance3D
var _fragments: MultiMeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _index := 0
var _variant := 0

func configure(world: String, role: String, materials: Array[StandardMaterial3D], variant := 0) -> void:
	_variant = posmod(variant, 3)
	_index = Combat.profile_index(world, role)
	profile = Combat.profile(world, role)
	if profile.is_empty():
		visible = false
		return
	if not _weapons.has(_index):
		_weapons[_index] = Armory.build(String(profile.shape), _index)
	_weapon = MeshInstance3D.new()
	_weapon.mesh = _weapons[_index] as ArrayMesh
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for surface in range(_weapon.mesh.get_surface_count()):
		_weapon.set_surface_override_material(surface, materials[mini(surface, materials.size() - 1)])
	add_child(_weapon)
	if _ring == null:
		_ring = TorusMesh.new()
		_ring.inner_radius = 0.88
		_ring.outer_radius = 1.0
		_ring.rings = 32
		_ring.ring_segments = 6
	if _shard == null:
		_shard = PrismMesh.new()
		_shard.size = Vector3(0.10, 0.10, 0.28)
	for i in range(3):
		var ring := MeshInstance3D.new()
		ring.mesh = _ring
		ring.material_override = materials[2]
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)
	_trail = _batch(_shard, 7, materials[2])
	_fragments = _batch(_shard, 18, materials[1])
	visible = false

func _batch(mesh: Mesh, count: int, material: Material) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	batch.custom_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 24, 64))
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func sample(p: float, source: Vector3, target: Vector3, contact: float,
		aim: Vector3 = Vector3.ZERO) -> void:
	if profile.is_empty():
		return
	visible = p > contact - 0.28 and p < contact + 0.20
	if not visible:
		return
	var pose := Combat.weapon_pose(profile, p, contact, source, target, aim, _variant)
	_weapon.transform = pose.transform
	_weapon.visible = float(pose.growth) > 0.002
	var flight := smoothstep(contact - 0.16, contact - 0.10, p)
	flight *= 1.0 - smoothstep(contact, contact + 0.07, p)
	_trail.visible = flight > 0.001
	for i in range(7):
		var lag := float(i + 1) * 0.006
		var old := Combat.weapon_pose(profile, p - lag, contact, source, target, aim, _variant)
		var shrink := flight * (1.0 - float(i) / 8.0) * 0.75
		var trail_basis: Basis = old.basis
		_trail.multimesh.set_instance_transform(i, Transform3D(
			trail_basis.scaled_local(Vector3(shrink, shrink, shrink)), old.position))
	_sample_impact(p, target, contact, Combat.frame(aim if aim.length_squared() > 0.00001 else target - source))

func _sample_impact(p: float, target: Vector3, contact: float, axes: Basis) -> void:
	var t := clampf((p - contact) / 0.16, 0.0, 1.0)
	var burst := smoothstep(contact - 0.008, contact + 0.018, p) * (1.0 - smoothstep(0.42, 1.0, t))
	var kind := String(profile.impact)
	var center := target + Vector3.UP * 0.88
	for i in range(_rings.size()):
		var ring := _rings[i]
		var delay := float(i) * 0.08
		var r := clampf((t - delay) / (1.0 - delay), 0.0, 1.0)
		var weight := burst * (1.0 - float(i) * 0.18)
		var radius := 0.16 + r * (0.65 + float(i) * 0.14)
		var spin := 0.0
		var squash := Vector3.ONE
		match kind:
			"lock":
				radius = 0.90 - r * 0.42
				spin = r * 1.3
			"spin":
				spin = r * TAU
				squash = Vector3(1.0, 1.0, 0.62)
			"lift":
				squash = Vector3(0.75, 1.25, 1.0)
			"crumble":
				squash = Vector3(1.12, 0.65, 1.0)
		ring.visible = weight > 0.002
		var pos := center + axes.z * (float(i - 1) * 0.10 + r * 0.13)
		if kind == "lift":
			pos.y += r * 0.30
		var orient := axes * Basis(Vector3.BACK, spin) * Basis(Vector3.RIGHT, PI * 0.5)
		ring.transform = Transform3D(orient.scaled_local(squash * radius * maxf(0.001, weight)), pos)
	_fragments.visible = burst > 0.001
	for i in range(18):
		var a := float(i) * 2.39996 + float(_index) * 0.37
		var radial := axes.x * cos(a) + Vector3.UP * sin(a)
		if kind == "spin":
			radial = axes.x * cos(a + t * 3.0) + Vector3.UP * sin(a + t * 3.0)
		var pos := center + radial * t * (0.30 + float(i % 4) * 0.15)
		pos += axes.z * t * (0.10 + float(i % 3) * 0.15)
		if kind == "lift":
			pos.y += t * 0.55
		elif kind == "crumble":
			pos.y -= t * t * 0.65
		var rot := axes * Basis(Vector3.BACK, a + t * (2.0 + float(i % 3)))
		var scale := maxf(0.0001, burst * (0.65 + float(i % 3) * 0.18))
		_fragments.multimesh.set_instance_transform(i, Transform3D(rot.scaled_local(Vector3.ONE * scale), pos))
