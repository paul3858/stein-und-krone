extends SceneTree
## CIN-039: Board originals through the production stage factory and director.
## Run with Godot --headless --path . --script res://tests/cinematics/film_original_fidelity_cin039.gd

const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const Director := preload("res://cinematics/director.gd")
const Stage := preload("res://chess_stage.gd")

var failures := 0
var scenarios := 0
var mesh_checks := 0
var basis_checks := 0
var proxy_checks := 0
var actor_turns := 0
var batch_readback := false
var categories: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, category: String, label: String) -> void:
	if ok:
		return
	failures += 1
	categories[category] = int(categories.get(category, 0)) + 1
	if int(categories[category]) <= 3:
		push_error("CIN-039 original %s %s" % [category, label])

func _material_state(material: Material) -> Array:
	if material == null:
		return []
	var state: Array = [material, material.render_priority, material.next_pass]
	if material is ShaderMaterial:
		var shader_mat := material as ShaderMaterial
		state.append(shader_mat.shader)
		if shader_mat.shader != null:
			for uniform: Dictionary in shader_mat.shader.get_shader_uniform_list():
				var name: String = uniform["name"]
				state.append([name, shader_mat.get_shader_parameter(name)])
	elif material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		state.append_array([base.albedo_color, base.albedo_texture, base.metallic,
			base.roughness, base.normal_enabled, base.normal_texture, base.normal_scale,
			base.emission_enabled, base.emission, base.emission_energy_multiplier,
			base.cull_mode, base.transparency])
	return state

## Snapshot visible source meshes in piece-local space. This includes baked
## static batches and animated child pivots, and resolves surface overrides.
func _snapshot(piece: Node3D) -> Dictionary:
	var result: Dictionary = {}
	var material_states: Dictionary = {}
	var stack: Array = [[piece, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var entry: Array = stack.pop_back()
		var parent := entry[0] as Node3D
		var frame: Transform3D = entry[1]
		for child: Node in parent.get_children():
			var part := child as Node3D
			if part == null or not part.visible:
				continue
			var local := frame * part.transform
			if part is MeshInstance3D and (part as MeshInstance3D).mesh != null:
				var mesh_part := part as MeshInstance3D
				var materials: Array = []
				for surface in range(mesh_part.mesh.get_surface_count()):
					var material := mesh_part.get_active_material(surface)
					if not material_states.has(material):
						material_states[material] = _material_state(material)
					materials.append(material_states[material])
				result[String(piece.get_path_to(part))] = {
					"mesh": mesh_part.mesh, "materials": materials, "local": local,
					"overlay": mesh_part.material_overlay, "layers": mesh_part.layers,
						"shadows": mesh_part.cast_shadow, "batch": [], "batch_resource": null,
				}
			elif part is MultiMeshInstance3D:
				var batch_part := part as MultiMeshInstance3D
				var batch := batch_part.multimesh
				if batch != null and batch.mesh != null:
					var materials: Array = []
					for surface in range(batch.mesh.get_surface_count()):
						var material: Material = batch_part.material_override
						if material == null:
							material = batch.mesh.surface_get_material(surface)
						if not material_states.has(material):
							material_states[material] = _material_state(material)
						materials.append(material_states[material])
					var instances: Array = [batch.instance_count, batch.visible_instance_count,
						batch.transform_format, batch.use_colors, batch.use_custom_data]
					# The headless dummy renderer discards instance buffers.
					# Readbacks are checked when the renderer supports them.
					if DisplayServer.get_name() != "headless":
						for index in range(batch.instance_count):
							instances.append(batch.get_instance_transform(index) if batch.transform_format == MultiMesh.TRANSFORM_3D
								else batch.get_instance_transform_2d(index))
							if batch.use_colors:
								instances.append(batch.get_instance_color(index))
							if batch.use_custom_data:
								instances.append(batch.get_instance_custom_data(index))
					result[String(piece.get_path_to(part))] = {
						"mesh": batch.mesh, "materials": materials, "local": local,
						"overlay": batch_part.material_overlay, "layers": batch_part.layers,
						"shadows": batch_part.cast_shadow, "batch": instances, "batch_resource": batch,
					}
			stack.append([part, local])
	return result

func _compare(piece: Node3D, before: Dictionary, label: String) -> void:
	var after := _snapshot(piece)
	_check(before.size() > 0 and before.size() == after.size(), "mesh_count", label)
	for path: String in before:
		mesh_checks += 1
		if not after.has(path):
			_check(false, "mesh_path", label + " " + path)
			continue
		var a: Dictionary = before[path]
		var b: Dictionary = after[path]
		_check(a.mesh == b.mesh, "mesh", label + " " + path)
		_check(a.materials == b.materials and a.overlay == b.overlay,
			"material", label + " " + path)
		_check((a.local as Transform3D).is_equal_approx(b.local), "local_transform", label + " " + path)
		_check(a.batch == b.batch, "batch_instances", label + " " + path)
		_check(a.batch_resource == b.batch_resource, "batch_resource", label + " " + path)
		_check(a.layers == b.layers and a.shadows == b.shadows, "render_flags", label + " " + path)

func _same_basis(a: Basis, b: Basis) -> bool:
	return a.x.distance_to(b.x) < 0.002 and a.y.distance_to(b.y) < 0.002 and a.z.distance_to(b.z) < 0.002

## Current board pieces use MeshInstance3D static batches. Exercise the
## MultiMesh path as well, in case a future stage batches repeated ornaments.
func _check_batch_snapshot() -> void:
	var piece := Node3D.new()
	root.add_child(piece)
	var part := MultiMeshInstance3D.new()
	part.name = "Batch"
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = BoxMesh.new()
	batch.instance_count = 2
	batch.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3.RIGHT))
	batch.set_instance_color(1, Color.RED)
	batch.set_instance_custom_data(1, Color.BLUE)
	batch_readback = batch.get_instance_transform(1).origin.is_equal_approx(Vector3.RIGHT)
	part.multimesh = batch
	part.material_override = StandardMaterial3D.new()
	piece.add_child(part)
	var before := _snapshot(piece)
	batch.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3.UP))
	var moved := _snapshot(piece)
	_check(before.has("Batch") and moved.has("Batch"), "batch_selftest", "missing")
	if before.has("Batch") and moved.has("Batch"):
		if batch_readback:
			_check(before.Batch.batch != moved.Batch.batch, "batch_selftest", "transform")
		batch.instance_count = 1
		part.material_override = StandardMaterial3D.new()
		var changed := _snapshot(piece)
		_check(moved.Batch.batch != changed.Batch.batch, "batch_selftest", "count")
		_check(moved.Batch.materials != changed.Batch.materials, "batch_selftest", "material")
	piece.free()

func _scenario(stage: Node, skin: String, event: String, lead_symbol: String,
		partner_symbol: String, white: bool) -> void:
	var label := "%s/%s/%s/%s" % [skin, event, lead_symbol, "white" if white else "black"]
	scenarios += 1
	var board := Node3D.new()
	root.add_child(board)
	var pieces: Array[Node3D] = []
	var snapshots: Array[Dictionary] = []
	var transforms: Array[Transform3D] = []
	var bases: Array[Basis] = []
	for i in range(2):
		var symbol: String = lead_symbol if i == 0 else partner_symbol
		var piece: Node3D = stage.call("make_piece", symbol)
		board.add_child(piece)
		piece.position = Stage.square(2 + i * 3, 3)
		# Match the resting board pose before comparing the actual resources.
		piece.rotation.y = 0.0 if symbol == symbol.to_upper() else PI
		piece.call("pose", 0.0, 0.0)
		if event == "promotion" and i == 1:
			piece.hide()
		pieces.append(piece)
		snapshots.append(_snapshot(piece))
		transforms.append(piece.transform)
		bases.append(piece.global_basis)
	var director := Director.new()
	root.add_child(director)
	var context := {"skin_id": skin, "event": event, "attacker": lead_symbol.to_upper(),
		"victim": partner_symbol.to_upper(), "promotion": "Q", "white": white,
		"intense_lights": false, "screen_shake": false,
		"piece_factory": Callable(stage, "make_piece"), "originals": pieces}
	var started := director.play(context, 15.0, 0.0)
	_check(started, "director", label)
	if started:
		for i in range(2):
			var identity = director.world._identities[i]
			_check(identity.original_piece == pieces[i], "binding", label)
			_compare(pieces[i], snapshots[i], label + " bound")
			if not (event == "promotion" and i == 1):
				var proxy := identity._opening_proxy as Node3D
				_check(is_instance_valid(proxy), "proxy", label)
				if is_instance_valid(proxy):
					proxy_checks += 1
					_compare(proxy, snapshots[i], label + " proxy")
					_check(proxy.transform.is_equal_approx(transforms[i]), "proxy_transform", label)
		for p: float in [0.0, 0.13, 0.55, 0.96, 1.0]:
			director.sample(p)
			for i in range(2):
				var identity = director.world._identities[i]
				if identity.amount > 0.001 or not identity.normal_anchor.visible:
					continue
				var actor := identity.get_parent() as Node3D
				if actor.scale.x < 0.99 or not pieces[i].is_visible_in_tree():
					continue
				basis_checks += 1
				var location := "%s p=%.2f actor=%d" % [label, p, i]
				# The original may rotate locally to compensate for the actor's
				# film pose. Its scale and final world-facing must still match.
				_check(pieces[i].basis.get_scale().is_equal_approx(transforms[i].basis.get_scale()),
					"local_scale", location)
				_check(_same_basis(identity.normal_anchor.basis, Basis.IDENTITY), "anchor_basis", location)
				_check(pieces[i].global_basis.get_scale().is_equal_approx(bases[i].get_scale()),
					"world_scale", location)
				if p != 0.55:
					var same := _same_basis(pieces[i].global_basis, bases[i])
					_check(same, "world_basis", location)
					if not same and int(categories.get("world_basis", 0)) <= 10:
						print("CIN-039 world basis detail ", location, " expected=", bases[i],
							" actual=", pieces[i].global_basis, " visible=", pieces[i].is_visible_in_tree(),
							" anchor=", identity.normal_anchor.global_basis, " local=", pieces[i].basis,
							" actor=", actor.global_basis)
				if not _same_basis(actor.global_basis, Basis.IDENTITY):
					actor_turns += 1
				_compare(pieces[i], snapshots[i], location)
		director.return_originals()
		for i in range(2):
			_check(pieces[i].get_parent() == board, "return_parent", label)
			_check(pieces[i].transform.is_equal_approx(transforms[i]), "return_transform", label)
			_compare(pieces[i], snapshots[i], label + " returned")
	director.close()
	director.free()
	board.free()

func _run() -> void:
	_check_batch_snapshot()
	for skin: String in SKINS:
		var pack = load("res://%s_presentation.tres" % skin)
		var stage = pack.stage_script.new()
		stage.palette = pack.palette
		stage.defer_board_setup = true
		root.add_child(stage)
		for white: bool in [true, false]:
			for role: String in ROLES:
				var lead := role if white else role.to_lower()
				var opponent := "r" if white else "R"
				_scenario(stage, skin, "capture_rook", lead, opponent, white)
				await process_frame
			var own := func(role: String) -> String: return role if white else role.to_lower()
			var enemy := func(role: String) -> String: return role.to_lower() if white else role
			_scenario(stage, skin, "castle", own.call("K"), own.call("R"), white)
			await process_frame
			_scenario(stage, skin, "promotion", own.call("P"), own.call("Q"), white)
			await process_frame
			_scenario(stage, skin, "capture_queen", own.call("Q"), enemy.call("Q"), white)
			await process_frame
			_scenario(stage, skin, "mate", own.call("B"), enemy.call("K"), white)
			await process_frame
		stage.free()
	if scenarios != 200 or basis_checks < 300 or proxy_checks < 300 or mesh_checks < 1000:
		_check(false, "coverage", "incomplete")
	# Audio playback is released by the mixer on its own thread after stop().
	# Allow it to drain before the headless process exits.
	await create_timer(0.5, true, false, true).timeout
	await process_frame
	print("CIN-039 original fidelity scenarios=", scenarios, " meshes=", mesh_checks,
		" bases=", basis_checks, " proxies=", proxy_checks, " failures=", failures,
		" actor_turns=", actor_turns, " batch_readback=", batch_readback, " categories=", categories)
	quit(1 if failures else 0)
