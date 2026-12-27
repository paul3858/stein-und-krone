extends SceneTree
## Film-only GLB coverage and deterministic articulated motion.
## Run after the species GLBs have been imported by Godot.
const Species := preload("res://cinematics/film_species.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const JOINTS := ["Left", "Right", "Crest", "Tail"]
var failures := 0
var cases := 0
var meshes := 0
var joints := 0
var moving_joints := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 30:
			push_error("SPECIES motion " + label)

func _geometry(model: Node3D, label: String) -> void:
	var nodes: Array[Node] = [model]
	var model_meshes := 0
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		if node is Node3D:
			var spatial := node as Node3D
			_check(spatial.transform.is_finite() and spatial.global_transform.is_finite(),
				label + " finite transform " + String(node.name))
		if node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			_check(mesh != null, label + " mesh resource")
			if mesh != null:
				var bounds := mesh.get_aabb()
				_check(bounds.position.is_finite() and bounds.size.is_finite() and
					bounds.size.length_squared() > 0.000001, label + " mesh bounds")
				_check(mesh.get_surface_count() > 0, label + " mesh surface")
				model_meshes += 1
		for child: Node in node.get_children():
			nodes.append(child)
	_check(model_meshes > 0, label + " has geometry")
	meshes += model_meshes

func _pose(pivots: Dictionary) -> Dictionary:
	var result := {}
	for key: String in pivots:
		var entry: Array = pivots[key]
		var pivot := entry[0] as Node3D
		if is_instance_valid(pivot):
			result[key] = pivot.transform
	return result

func _run() -> void:
	var paths := {}
	for skin: String in SKINS:
		for role: String in ROLES:
			var path := Manifest.species_path(skin, role)
			_check(not path.is_empty() and not paths.has(path), skin + "/" + role + " unique path")
			paths[path] = true
			_check(not Species.form_name(skin, role).is_empty(), skin + "/" + role + " name")
			for light_side: bool in [true, false]:
				var label := "%s/%s/%s" % [skin, role, str(light_side)]
				var form := Node3D.new()
				root.add_child(form)
				var attached := Species.attach(form, skin, role, light_side)
				_check(attached, label + " GLB attached")
				if not attached:
					form.free()
					continue
				var model := form.get_node_or_null("SpeciesModel") as Node3D
				_check(model != null, label + " model")
				if model == null:
					form.free()
					continue
				_geometry(model, label)
				_check(form.has_meta(&"species_pivots"), label + " pivot metadata")
				var pivots: Dictionary = form.get_meta(&"species_pivots", {})
				for key: String in JOINTS:
					var actual := model.find_child(key, true, false) as Node3D
					_check((actual != null) == pivots.has(key), label + " pivot binding " + key)
				Species.sample(form, skin, 0.35, 0.18, 0.21)
				var first := _pose(pivots)
				Species.sample(form, skin, 1.0, 0.82, 0.63)
				var active := _pose(pivots)
				for key: String in first:
					var a: Transform3D = first[key]
					var b: Transform3D = active[key]
					_check(a.is_finite() and b.is_finite(), label + " finite joint " + key)
					joints += 1
					if not a.is_equal_approx(b):
						moving_joints += 1
				if not pivots.is_empty():
					var changed := false
					for key: String in first:
						if not (first[key] as Transform3D).is_equal_approx(active[key]):
							changed = true
					_check(changed, label + " articulated motion")
				Species.sample(form, skin, 0.35, 0.18, 0.21)
				var repeat := _pose(pivots)
				_check(first.size() == repeat.size(), label + " repeat count")
				for key: String in first:
					_check(repeat.has(key) and (first[key] as Transform3D).is_equal_approx(repeat[key]),
						label + " deterministic seek " + key)
				form.free()
				cases += 1
	_check(cases == SKINS.size() * ROLES.size() * 2, "complete side coverage")
	print("SPECIES motion cases=", cases, " meshes=", meshes, " joints=", joints,
		" moving=", moving_joints, " failures=", failures)
	quit(1 if failures else 0)
