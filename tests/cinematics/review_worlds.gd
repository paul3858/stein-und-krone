extends SceneTree
## Independent checks for CINEMATIC-028. Run headless with --script.
## Geometry checks are structural and cannot establish rendered image quality.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
const KINDS := ["P", "N", "B", "R", "Q", "K"]
const PROMOTIONS := ["Q", "R", "B", "N"]

var failures := 0
var cases := 0
var signatures: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 80:
			push_error("CINEMATIC-028 " + label)

func _walk(node: Node, result: Array) -> void:
	for child in node.get_children():
		result.append(child)
		_walk(child, result)

func _snapshot(world: Node3D, label: String) -> Array:
	var nodes: Array = []
	_walk(world, nodes)
	var values: Array = []
	var meshes := 0
	var bounds := AABB()
	var kinds: Dictionary = {}
	for n: Node in nodes:
		if n is Node3D:
			var spatial := n as Node3D
			_check(spatial.transform.is_finite(), label + " finite transform " + str(n.get_path()))
			values.append([str(world.get_path_to(n)), spatial.transform, spatial.visible])
		if n is MeshInstance3D:
			var instance := n as MeshInstance3D
			_check(instance.mesh != null, label + " mesh exists")
			if instance.mesh != null:
				var aabb := instance.mesh.get_aabb()
				_check(aabb.position.is_finite() and aabb.size.is_finite(), label + " finite mesh bounds")
				if aabb.size.length_squared() > 0.000001:
					meshes += 1
					var local_to_world := world.global_transform.affine_inverse() * instance.global_transform
					var transformed: AABB = local_to_world * aabb
					bounds = transformed if meshes == 1 else bounds.merge(transformed)
					kinds[instance.mesh.get_class()] = true
	_check(meshes >= 5, label + " meaningful geometry: " + str(meshes))
	_check(bounds.size.length() > 3.0, label + " scene bounds")
	if not signatures.has(label.split("/")[0]):
		signatures[label.split("/")[0]] = [meshes, bounds.size, kinds.keys()]
	return values

func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i][0] != b[i][0] or a[i][2] != b[i][2]:
			return false
		var ta: Transform3D = a[i][1]
		var tb: Transform3D = b[i][1]
		if not ta.is_equal_approx(tb):
			return false
	return true

func _mesh_pose(world: Node3D) -> Array:
	var nodes: Array = []
	_walk(world, nodes)
	var poses: Array = []
	for node: Node in nodes:
		if node is MeshInstance3D:
			poses.append([str(world.get_path_to(node)), node.global_transform, node.is_visible_in_tree()])
	return poses

func _case(id: String, event: String, attacker: String, victim: String, promotion: String, white: bool) -> int:
	var label := "%s/%s/%s/%s/%s/%s" % [id, event, attacker, victim, promotion, white]
	var path := "res://cinematics/world_%s.gd" % id
	var script = load(path)
	_check(script != null, label + " script")
	if script == null:
		return 0
	var world = script.new()
	root.add_child(world)
	var context := {"skin_id": id, "event": event, "attacker": attacker, "victim": victim,
		"promotion": promotion, "white": white, "intense_lights": white, "screen_shake": white}
	world.configure(context)
	_check(is_instance_valid(world.camera) and world.camera is Camera3D, label + " camera")
	world.sample(0.37)
	var first := _snapshot(world, label)
	var first_meshes := _mesh_pose(world)
	world.sample(0.91)
	var last := _snapshot(world, label)
	_check(not _same(first, last), label + " visible sequence changes")
	var last_meshes := _mesh_pose(world)
	var moving := false
	if first_meshes.size() == last_meshes.size():
		for i in range(first_meshes.size()):
			var a: Transform3D = first_meshes[i][1]
			var b: Transform3D = last_meshes[i][1]
			if (first_meshes[i][2] or last_meshes[i][2]) and (
					first_meshes[i][2] != last_meshes[i][2] or not a.is_equal_approx(b)):
				moving = true
				break
	_check(moving, label + " visible geometry moves independently of camera")
	for p: float in [0.0, 0.12, 0.5, 0.75, 1.0, -0.5, 1.5]:
		world.sample(p)
		_check(world.camera.transform.is_finite() and is_finite(world.camera.fov), label + " finite camera")
	world.sample(0.37)
	_check(_same(first, _snapshot(world, label)), label + " deterministic sample after seeks")
	var mesh_ref: WeakRef = null
	var nodes: Array = []
	_walk(world, nodes)
	var geometry_hash := 0
	for n: Node in nodes:
		if n is MeshInstance3D and n.mesh != null:
			if mesh_ref == null:
				mesh_ref = weakref(n.mesh)
			geometry_hash = hash([geometry_hash, n.mesh.get_class(), n.mesh.get_aabb(), n.transform])
	nodes.clear()
	var world_ref: WeakRef = weakref(world)
	world.free()
	_check(world_ref.get_ref() == null, label + " world released")
	if mesh_ref != null:
		_check(mesh_ref.get_ref() == null, label + " mesh released")
	cases += 1
	return geometry_hash

func _run() -> void:
	var skip_id := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skip="):
			skip_id = arg.trim_prefix("--skip=")
	# One complete skin/event matrix, with both colors and light settings represented.
	for id: String in IDS:
		if id == skip_id:
			continue
		for i in range(EVENTS.size()):
			var event: String = EVENTS[i]
			var victim := "R" if event == "capture_rook" else ("Q" if event == "capture_queen" else "")
			var attacker: String = ["K", "P", "Q", "N", "B"][i]
			_case(id, event, attacker, victim, "Q" if event == "promotion" else "", i % 2 == 0)
		# Exercise underpromotions and all attacker shapes in each world.
		for promotion: String in ["R", "B", "N"]:
			_case(id, "promotion", "P", "", promotion, false)
		var kinds_seen := {}
		for kind: String in KINDS:
			kinds_seen[_case(id, "capture_queen", kind, "Q", "", true)] = true
		_check(kinds_seen.size() >= 3, id + " distinct attacker geometry")
	_check(signatures.size() == IDS.size() - (1 if IDS.has(skip_id) else 0), "all requested worlds represented")
	var unique: Dictionary = {}
	for id: String in signatures:
		unique[str(signatures[id])] = true
	_check(unique.size() >= 5, "worlds have varied scene geometry")
	print("CINEMATIC-028 worlds cases=", cases, " geometry_signatures=", unique.size(), " failures=", failures)
	quit(1 if failures else 0)
