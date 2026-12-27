extends SceneTree
## Geometry and seek checks for the nine supplemental material families.
const Variants := preload("res://cinematics/film_form_variants_047.gd")
const Forms := preload("res://cinematics/guardian_forms.gd")
const SculptureA := preload("res://cinematics/film_guardian_sculpture_a.gd")
const SculptureB := preload("res://cinematics/film_guardian_sculpture_b.gd")
const SKINS := ["stone", "forest", "forge", "winter", "coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FORM 047 " + label)

func _run() -> void:
	var cases := 0
	for skin: String in SKINS:
		for role: String in ROLES:
			var form := Forms.create_form(skin, role, true, false)
			root.add_child(form)
			_check(Variants.attach(form, skin, role, 0) == null, skin + role + " base")
			for variant in [1, 2]:
				var accessory := Variants.attach(form, skin, role, variant)
				_check(accessory != null, skin + role + " attached")
				if accessory == null:
					continue
				Variants.sample(accessory, 1.0, 0.8, 0.54)
				var pivots: Array = accessory.get_meta("pivots")
				var before: Transform3D = pivots[2].transform
				_check(accessory.visible and before.is_finite(), skin + role + " visible")
				for pivot: Node3D in pivots:
					_check(pivot.get_child_count() >= 2, skin + role + " finishes")
					for part: MeshInstance3D in pivot.get_children():
						var arrays := part.mesh.surface_get_arrays(0)
						var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
						var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
						_check(vertices.size() > 0 and vertices.size() == normals.size(),
							skin + role + " vertices and normals")
						_check(part.mesh.get_aabb().size.is_finite(), skin + role + " bounds")
				Variants.sample(accessory, 0.0, 0.0, 0.0)
				_check(not accessory.visible, skin + role + " hidden")
				Variants.sample(accessory, 1.0, 0.8, 0.54)
				_check(before.is_equal_approx(pivots[2].transform), skin + role + " seek")
				cases += 1
			form.free()
		# The beast replaces film sculpture joints only, reversibly.
		var beast_form := Forms.create_form(skin, "N", true, false)
		root.add_child(beast_form)
		if skin in ["stone", "forest", "forge", "winter"]:
			SculptureA.attach(beast_form, skin, "N", true)
		else:
			SculptureB.attach(beast_form, skin, "N", true)
		var beast := Variants.attach(beast_form, skin, "N", 2)
		var replaced: Array = beast.get_meta("replaced", [])
		_check(replaced.size() >= 3, skin + " sculpture joints identified")
		Variants.sample(beast, 1.0, 0.5, 0.5)
		for part: MeshInstance3D in replaced:
			_check(not part.visible, skin + " film joint replaced")
		Variants.sample(beast, 0.0, 0.0, 0.0)
		for part: MeshInstance3D in replaced:
			_check(part.visible, skin + " film joint restored")
		beast_form.free()
	print("FORM 047 cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
