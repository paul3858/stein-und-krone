extends SceneTree
## Every film creature has an authored profile, finite weapon and deterministic
## movement. Run after importing the project in Godot.

const Combat := preload("res://cinematics/species_combat.gd")
const Action := preload("res://cinematics/species_combat_action.gd")
var failures := 0
var cases := 0
var signatures := {}
var phrases := {}
var geometry := {}
var movement := {}
var reactions := {}

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 25:
			push_error("SPECIES COMBAT " + label)

func _run() -> void:
	var materials: Array[StandardMaterial3D] = []
	for i in range(3):
		materials.append(StandardMaterial3D.new())
	for world: String in Combat.WORLDS:
		for role: String in Combat.ROLES:
			var label := world + "/" + role
			var data := Combat.profile(world, role)
			check(not data.is_empty(), label + " profile")
			if data.is_empty():
				continue
			check(Combat.SHAPES.has(data.shape) and Combat.MOTIONS.has(data.motion)
				and Combat.IMPACTS.has(data.impact), label + " vocabulary")
			check(not String(data.weapon).is_empty() and not String(data.name).is_empty(), label + " names")
			var phrase := String(data.phrase)
			check(phrase.length() == 3 and Combat.PREP.has(phrase.substr(0, 1))
				and Combat.STROKE.has(phrase.substr(1, 1)) and Combat.RECOVER.has(phrase.substr(2, 1)),
				label + " choreography")
			check(not phrases.has(phrase), label + " distinct choreography")
			phrases[phrase] = true
			var movement_samples: Array = []
			var reaction_samples: Array = []
			for sample: float in [0.34, 0.43, 0.49, 0.55, 0.62, 0.68, 0.74]:
				movement_samples.append(Combat.body_pose(data, sample, 0.60))
				reaction_samples.append(Combat.reaction(data, sample, 0.60))
			var movement_hash := hash(movement_samples)
			var reaction_hash := hash(reaction_samples)
			check(not movement.has(movement_hash), label + " distinct body movement")
			check(not reactions.has(reaction_hash), label + " distinct response")
			movement[movement_hash] = true
			reactions[reaction_hash] = true
			var signature := "%s/%s/%s/%s" % [data.shape, data.motion, data.arc, data.size]
			check(not signatures.has(signature), label + " unique design")
			signatures[signature] = true
			var action := Action.new()
			root.add_child(action)
			action.configure(world, role, materials)
			check(action._weapon != null and action._weapon.mesh != null, label + " weapon")
			if action._weapon != null:
				check(action._weapon.mesh.get_surface_count() >= 1 and
					action._weapon.mesh.get_aabb().size.length_squared() > 0.01, label + " geometry")
				var mesh: ArrayMesh = action._weapon.mesh
				check(mesh.get_surface_count() == 3, label + " material surfaces")
				var fingerprint := hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
				check(not geometry.has(fingerprint), label + " distinct weapon geometry")
				geometry[fingerprint] = true
			var source := Vector3(-1.4, 0, 0.2)
			var target := Vector3(1.2, 0, -0.3)
			var contact := 0.60
			var variants := {}
			for variant in range(3):
				var preview := Combat.weapon_pose(data, 0.52, contact, source, target, Vector3.ZERO, variant)
				var key := hash(preview.transform)
				check(not variants.has(key), label + " repeat variation")
				variants[key] = true
				var hit := Combat.weapon_pose(data, contact, contact, source, target, Vector3.ZERO, variant)
				var baseline := Combat.weapon_pose(data, contact, contact, source, target)
				check((hit.transform as Transform3D).is_equal_approx(baseline.transform), label + " same contact")
			action.sample(0.52, source, target, contact)
			var first: Transform3D = action._weapon.transform
			for p: float in [0.0, 0.34, 0.44, 0.52, 0.60, 0.65, 0.76, 1.0]:
				action.sample(p, source, target, contact)
				var pose := Combat.weapon_pose(data, p, contact, source, target)
				var body := Combat.body_pose(data, p, contact)
				var reply := Combat.reaction(data, p, contact)
				check((pose.transform as Transform3D).is_finite()
					and (body.shift as Vector3).is_finite() and (body.turn as Vector3).is_finite()
					and (reply.shift as Vector3).is_finite() and (reply.turn as Vector3).is_finite(),
					label + " finite pose")
			action.sample(0.52, source, target, contact)
			check(first.is_equal_approx(action._weapon.transform), label + " seek")
			action.sample(1.0, source, target, contact)
			check(not action.visible, label + " cleanup")
			action.free()
			cases += 1
	check(cases == 60, "coverage")
	print("SPECIES COMBAT cases=", cases, " signatures=", signatures.size(), " failures=", failures)
	quit(1 if failures else 0)
