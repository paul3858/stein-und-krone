extends SceneTree
## Independent geometry, identity and seek checks for CIN-039.
## Run with Godot --headless --path . --script res://tests/cinematics/film_sculptures_cin039.gd

const Identity := preload("res://cinematics/film_identity.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const JOINTS := ["body", "head", "left", "right", "fin_l", "fin_r"]
const FIRST_WORLDS := ["stone", "forest", "forge", "winter", "clockwork"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 30:
			push_error("CIN-039 sculpture " + label)

## Compare geometry in the form's coordinate system. Ignore material, names,
## colour, object count and overall scale when comparing silhouettes.
func geometry(form: Node3D, label: String) -> Dictionary:
	var bounds := AABB()
	var has_bounds := false
	var parts: Array[MeshInstance3D] = []
	var inverse := form.global_transform.affine_inverse()
	for node: Node in form.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.is_visible_in_tree() or part.mesh == null:
			continue
		var box := (inverse * part.global_transform) * part.mesh.get_aabb()
		if not box.has_volume():
			continue
		bounds = bounds.merge(box) if has_bounds else box
		has_bounds = true
		parts.append(part)
	check(has_bounds and parts.size() >= 3, label + " visible 3D geometry")
	if not has_bounds:
		return {}
	check(bounds.size.is_finite() and bounds.size.y > 0.55 and bounds.size.x > 0.18
		and bounds.size.z > 0.16, label + " finite spatial bounds")
	var cells := {}
	var vertex_count := 0
	for part: MeshInstance3D in parts:
		var to_form := inverse * part.global_transform
		for surface in range(part.mesh.get_surface_count()):
			var arrays := part.mesh.surface_get_arrays(surface)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			vertex_count += vertices.size()
			var stride := maxi(1, ceili(float(vertices.size()) / 180.0))
			for i in range(0, vertices.size(), stride):
				var point := to_form * vertices[i]
				if not point.is_finite():
					check(false, label + " non-finite vertex")
					continue
				var relative := (point - bounds.position) / bounds.size
				var x := clampi(roundi(relative.x * 17.0), 0, 17)
				var y := clampi(roundi(relative.y * 23.0), 0, 23)
				var z := clampi(roundi(relative.z * 17.0), 0, 17)
				cells[x + 18 * (z + 18 * y)] = true
	check(vertex_count >= 100, label + " mesh detail")
	check(cells.size() >= 15, label + " spatial detail")
	return cells

func difference(a: Dictionary, b: Dictionary) -> float:
	var common := 0
	for cell in a:
		if b.has(cell):
			common += 1
	return 1.0 - float(common) / maxf(1.0, float(a.size() + b.size() - common))

func joints(form: Node3D) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for joint: String in JOINTS:
		var node := form.get_node_or_null("Rig/" + joint) as Node3D
		if node != null:
			poses.append(node.transform)
	return poses

func all_poses(form: Node3D) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for node: Node in form.find_children("*", "Node3D", true, false):
		poses.append((node as Node3D).transform)
	return poses

func _run() -> void:
	var shapes := {}
	var cases := 0
	for skin: String in WORLDS:
		for role: String in ROLES:
			var light_shape := {}
			for light: bool in [true, false]:
				var label := "%s/%s/%s" % [skin, role, str(light)]
				var actor := Node3D.new()
				root.add_child(actor)
				var identity := Identity.new()
				identity.setup(actor, role, light, Callable(), skin)
				var style := 1 if skin in FIRST_WORLDS else 2
				check(int(identity.get("_sculpture_style")) == style, label + " baked sculpture integrated")
				var folder := "sculpted_a" if style == 1 else "sculpted_b"
				var asset := "res://cinematics/%s/%s_%s.scn" % [folder, skin, role.to_lower()]
				check(ResourceLoader.exists(asset), label + " exported asset available")
				identity.sample(0.0, 0.0, 0.0)
				check(identity.normal_anchor.is_visible_in_tree() and not identity.themed_form.is_visible_in_tree(),
					label + " opening chess identity")
				identity.sample(1.0, 0.55, 0.48)
				check(identity.themed_form.is_visible_in_tree() and not identity.normal_anchor.is_visible_in_tree(),
					label + " transformed identity")
				var before := joints(identity.themed_form)
				var before_all := all_poses(identity.themed_form)
				check(before.size() == JOINTS.size(), label + " articulated rig")
				var shape := geometry(identity.themed_form, label)
				if light:
					light_shape = shape
					shapes[skin + "/" + role] = shape
				else:
					check(difference(light_shape, shape) < 0.06, label + " side-independent geometry")
				identity.sample(0.0, 0.0, 1.0)
				identity.sample(0.8, 0.9, 0.71)
				var action_pose := joints(identity.themed_form)
				var moved := false
				for i in range(mini(before.size(), action_pose.size())):
					moved = moved or not before[i].is_equal_approx(action_pose[i])
				check(moved, label + " action articulates joints")
				identity.sample(1.0, 0.55, 0.48)
				var after := joints(identity.themed_form)
				check(before.size() == after.size(), label + " joint count on seek")
				for i in range(mini(before.size(), after.size())):
					check(before[i].is_equal_approx(after[i]), label + " deterministic joint " + str(i))
				var after_all := all_poses(identity.themed_form)
				check(before_all.size() == after_all.size(), label + " moving part count on seek")
				for i in range(mini(before_all.size(), after_all.size())):
					check(before_all[i].is_equal_approx(after_all[i]), label + " deterministic part " + str(i))
				actor.free()
				cases += 1
	# Within each world the six roles must have distinct geometry. Likewise each
	# role must have a different silhouette across the ten worlds.
	var closest := 1.0
	for skin: String in WORLDS:
		for i in range(ROLES.size()):
			for j in range(i + 1, ROLES.size()):
				var d := difference(shapes[skin + "/" + ROLES[i]], shapes[skin + "/" + ROLES[j]])
				closest = minf(closest, d)
				check(d > 0.06, "%s distinct roles %s/%s (%.3f)" % [skin, ROLES[i], ROLES[j], d])
	for role: String in ROLES:
		for i in range(WORLDS.size()):
			for j in range(i + 1, WORLDS.size()):
				var d := difference(shapes[WORLDS[i] + "/" + role], shapes[WORLDS[j] + "/" + role])
				closest = minf(closest, d)
				check(d > 0.06, "%s distinct worlds %s/%s (%.3f)" % [role, WORLDS[i], WORLDS[j], d])
	print("CIN-039 sculpture cases=", cases, " closest normalized occupancy difference=", closest,
		" failures=", failures)
	quit(1 if failures or cases != 120 else 0)
