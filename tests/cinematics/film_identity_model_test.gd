extends SceneTree
## Film identity is seekable and retains the original actor's animated children.

const Identity := preload("res://cinematics/film_identity.gd")
var failures := 0
var cases := 0
var requested := ""
var signatures: Dictionary = {}
var form_signatures: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("FILM IDENTITY " + label)

func _factory(symbol: String) -> Node3D:
	requested = symbol
	var piece := Node3D.new()
	var visual := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.4, 0.9, 0.4)
	visual.mesh = shape
	visual.position.y = 0.45
	piece.add_child(visual)
	return piece

func _mesh_check(mesh: Mesh, label: String) -> int:
	_check(mesh != null and mesh.get_surface_count() == 1, label + " surface")
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	_check(vertices.size() > 0 and normals.size() == vertices.size() and uv.size() == vertices.size(),
		label + " vertex attributes")
	var valid := true
	for i in range(vertices.size()):
		if not vertices[i].is_finite() or not normals[i].is_finite() or normals[i].length_squared() < 0.8:
			valid = false
			break
	_check(valid, label + " finite geometry and normals")
	return hash(vertices)

func _run() -> void:
	for id: String in Identity.PALETTES:
		for kind: String in Identity.HEIGHTS:
			for light: bool in [true, false]:
				var actor := Node3D.new()
				var pivot := Node3D.new()
				pivot.position = Vector3(0.1, 0.6, -0.2)
				actor.add_child(pivot)
				root.add_child(actor)
				var identity := Identity.new()
				# Both colors use the factory, with a separate fallback sample.
				var use_factory := light or kind in ["P", "N", "B"]
				var factory := Callable(_factory) if use_factory else Callable()
				identity.setup(actor, kind, light, factory, id)
				_check(pivot.get_parent() == identity.legacy_guardian, id + " pivot retained")
				_check(not identity.legacy_guardian.visible and identity.themed_form != null,
					id + " themed form replaces old parts")
				_check(pivot.position.is_equal_approx(Vector3(0.1, 0.6, -0.2)), id + " pivot transform")
				if use_factory:
					_check(requested == (kind if light else kind.to_lower()), id + " factory symbol")
				if kind == "P" and light:
					var signature := _mesh_check(identity.plates.multimesh.mesh, id + " structure")
					_mesh_check(identity.trim.multimesh.mesh, id + " inlay")
					_mesh_check(identity.details.multimesh.mesh, id + " moving detail")
					_check(not signatures.has(signature), id + " distinct structure")
					signatures[signature] = id
					var form_signature := 0
					for part: Node in identity.themed_form.find_children("*", "MeshInstance3D", true, false):
						var shape := (part as MeshInstance3D).mesh
						if shape != null and shape.get_surface_count() > 0:
							form_signature = hash([form_signature, shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]])
					_check(form_signature != 0 and not form_signatures.has(form_signature), id + " distinct form")
					form_signatures[form_signature] = id
				identity.sample(0.0)
				_check(identity.normal_anchor.visible and not identity.guardian.visible, id + " initial identity")
				_check(not identity.plates.visible and not identity.details.visible, id + " no initial plates")
				identity.sample(0.53)
				_check(identity.normal_anchor.visible and identity.guardian.visible and identity.plates.visible, id + " transition")
				var mid: Transform3D = identity.plates.multimesh.get_instance_transform(0)
				identity.sample(1.0)
				_check(not identity.normal_anchor.visible and identity.guardian.visible, id + " guardian identity")
				identity.sample(0.53)
				_check(mid.is_equal_approx(identity.plates.multimesh.get_instance_transform(0)), id + " deterministic seek")
				identity.sample(0.0)
				_check(identity.normal_anchor.visible and not identity.guardian.visible, id + " return")
				actor.free()
				cases += 1
	print("FILM IDENTITY cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
