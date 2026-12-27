extends SceneTree
## Run with a graphical renderer. The dummy renderer does not retain
## MultiMesh instance transforms, so it cannot verify visual seek behaviour.

const IMPACT_PATH := "res://cinematics/impact_presentation.gd"
const Base := preload("res://cinematics/world_base.gd")
const FilmAudio := preload("res://cinematics/film_audio.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SOURCE := Vector3(-2, 0, 0)
const TARGET := Vector3(2, 0, 0)

var failures := 0

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		if failures <= 35:
			push_error("IMPACT-034 presentation " + label)

func _walk(node: Node, result: Array[Node]) -> void:
	for child: Node in node.get_children():
		result.append(child)
		_walk(child, result)

func _snapshot(root_node: Node3D) -> Array:
	var nodes: Array[Node] = []
	_walk(root_node, nodes)
	var state: Array = [[root_node.transform, root_node.visible]]
	for node: Node in nodes:
		if node is Node3D:
			var spatial := node as Node3D
			_check(spatial.transform.is_finite(), "finite transform")
			state.append([node.get_class(), spatial.transform, spatial.visible])
		if node is MultiMeshInstance3D:
			var batch := (node as MultiMeshInstance3D).multimesh
			if batch != null:
				state.append(batch.buffer)
		if node is Light3D:
			state.append([(node as Light3D).light_energy, (node as Light3D).light_color])
	return state

func _active_lights(root_node: Node3D) -> int:
	var nodes: Array[Node] = []
	_walk(root_node, nodes)
	var count := 0
	for node: Node in nodes:
		if node is Light3D:
			var light := node as Light3D
			if light.is_visible_in_tree() and light.light_energy > 0.001:
				count += 1
	return count

func _visible_geometry(root_node: Node3D) -> int:
	var nodes: Array[Node] = []
	_walk(root_node, nodes)
	var count := 0
	for node: Node in nodes:
		if node is GeometryInstance3D and (node as GeometryInstance3D).is_visible_in_tree():
			count += 1
	return count

func _geometry_signature(root_node: Node3D) -> int:
	var nodes: Array[Node] = []
	_walk(root_node, nodes)
	var geometry: Array = []
	for node: Node in nodes:
		if node is MultiMeshInstance3D:
			var batch := (node as MultiMeshInstance3D).multimesh
			if batch != null and batch.mesh != null:
				geometry.append([batch.mesh.get_aabb(), batch.buffer])
		elif node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			if mesh != null:
				geometry.append([mesh.get_aabb(), (node as Node3D).transform])
	return hash(geometry)

func _check_ballistics(impact: Node3D, event: String, contact: float, label: String) -> void:
	# The first batch contains the large fragments. Three equal time steps
	# before landing should show downward acceleration and a finite trajectory.
	var batch: MultiMesh = null
	for node: Node in impact.get_children():
		if node is MultiMeshInstance3D:
			batch = (node as MultiMeshInstance3D).multimesh
			break
	_check(batch != null, label + " fragment batch")
	if batch == null:
		return
	var poses: Array[PackedFloat32Array] = []
	for seconds: float in [0.10, 0.125, 0.15]:
		impact.call("sample_impact", contact + seconds / FilmAudio.duration_for(event),
			SOURCE, TARGET, contact, false)
		poses.append(batch.buffer)
	_check(poses[0].size() >= 12 and poses[0].size() == poses[1].size()
		and poses[1].size() == poses[2].size(), label + " fragment buffer")
	if poses[0].size() < 12 or poses[0].size() != poses[1].size() or poses[1].size() != poses[2].size():
		return
	for i in range(0, poses[0].size(), 12):
		var y0 := poses[0][i + 7]
		var y1 := poses[1][i + 7]
		var y2 := poses[2][i + 7]
		var acceleration := (y0 - 2.0 * y1 + y2) / 0.000625
		_check(is_finite(acceleration) and acceleration < -0.5 and acceleration > -15.0,
			label + " gravity " + str(i / 12))

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("IMPACT-034 presentation requires a graphical renderer")
		quit(2)
		return
	var script := load(IMPACT_PATH) as GDScript
	if script == null:
		push_error("IMPACT-034 missing impact presentation")
		quit(1)
		return
	var signatures := {}
	var cases := 0
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var impact := script.new() as Node3D
			root.add_child(impact)
			impact.call("configure", skin, event)
			var contact: float = Base.contact_beat(event, skin)
			impact.call("sample_impact", contact - 0.15, SOURCE, TARGET, contact, true)
			_check(not impact.visible, label + " hidden before impact")
			impact.call("sample_impact", contact + 0.04, SOURCE, TARGET, contact, true)
			_check(impact.visible and _visible_geometry(impact) > 0, label + " visible after contact")
			_check(_active_lights(impact) > 0, label + " lit contact")
			var first := _snapshot(impact)
			impact.call("sample_impact", contact + 0.12, SOURCE, TARGET, contact, false)
			impact.call("sample_impact", contact + 0.04, SOURCE, TARGET, contact, true)
			_check(first == _snapshot(impact), label + " repeatable seek")
			impact.call("sample_impact", contact + 0.04, SOURCE, TARGET, contact, false)
			_check(impact.visible and _visible_geometry(impact) > 0, label + " reduced lights keep shape")
			_check(_active_lights(impact) == 0, label + " reduced lights off")
			if event == "capture_queen":
				# Compare geometry and motion independently of material and light color.
				signatures[_geometry_signature(impact)] = true
			_check_ballistics(impact, event, contact, label)
			impact.call("sample_impact", 1.0, SOURCE, TARGET, contact, true)
			_check(not impact.visible, label + " hidden at end")
			impact.free()
			cases += 1
	_check(signatures.size() == SKINS.size(), "distinct world signatures")
	print("IMPACT-034 presentation cases=", cases, " signatures=", signatures.size(), " failures=", failures)
	quit(1 if failures or cases != SKINS.size() * EVENTS.size() else 0)
